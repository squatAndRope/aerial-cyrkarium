-- =====================================================================
-- Aerial · „To moje studio” · prośby o przejęcie edycji profilu studia
--
-- Osoba zalogowana na profilu studia klika „To moje studio” i pisze krótko, kim
-- jest. Prośba trafia do adminów (mail + zakładka „Przejęcia” w Moich wpisach).
-- Admin klika „Przekaż edycję” i gotowe, bez SQL:
--   • studio dostaje nową osobę do edycji, jest oznaczone jako potwierdzone,
--   • przyszłe wydarzenia przypięte do studia przechodzą na tę osobę,
--   • inne otwarte prośby o to samo studio są zamykane jako odrzucone.
-- Natychmiastowe przejęcie (claim_studio, gdy e-mail konta = e-mail studia) zostaje.
--
-- Webhook do aerial-notify zakłada się sam (kopia ustawień z webhooka zgłoszeń),
-- więc nie trzeba niczego wyklikiwać w Database → Webhooks.
--
-- Uruchom raz w SQL Editorze PRZED wypchnięciem strony. Można uruchomić ponownie.
-- =====================================================================

create table if not exists public.studio_claims (
  id          uuid primary key default gen_random_uuid(),
  studio_id   uuid not null references public.studios (id) on delete cascade,
  user_id     uuid not null references auth.users (id) on delete cascade,
  email       text not null,
  message     text check (char_length(message) <= 1000),
  created_at  timestamptz not null default now(),
  decided_at  timestamptz,
  decision    text check (decision in ('approved', 'rejected'))
);
create unique index if not exists studio_claims_one_open
  on public.studio_claims (studio_id, user_id) where decided_at is null;
create index if not exists studio_claims_open_idx on public.studio_claims (decided_at, created_at);

alter table public.studio_claims enable row level security;

-- czytać: własne prośby albo admin; zmieniać/usuwać: tylko admin. Dodawanie tylko przez request_studio_claim().
drop policy if exists "studio_claims: read" on public.studio_claims;
create policy "studio_claims: read" on public.studio_claims
  for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
drop policy if exists "studio_claims: admin" on public.studio_claims;
create policy "studio_claims: admin" on public.studio_claims
  for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));

revoke all on public.studio_claims from anon;
grant select, update, delete on public.studio_claims to authenticated;
grant select, insert, update, delete on public.studio_claims to service_role;  -- funkcja maili aerial-notify

-- 1. prośba („To moje studio”)
create or replace function public.request_studio_claim(sid uuid, msg text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me text;
  owner uuid;
begin
  if auth.uid() is null then return 'login'; end if;
  select s.created_by into owner from public.studios s where s.id = sid and s.status = 'approved';
  if not found then return 'missing'; end if;
  if owner = auth.uid() then return 'already'; end if;
  if exists (select 1 from public.studio_claims c where c.studio_id = sid and c.user_id = auth.uid() and c.decided_at is null) then
    return 'pending';
  end if;
  if (select count(*) from public.studio_claims c where c.user_id = auth.uid() and c.created_at > now() - interval '1 day') >= 3 then
    return 'too_many';
  end if;
  select lower(email) into me from auth.users where id = auth.uid();
  insert into public.studio_claims (studio_id, user_id, email, message)
  values (sid, auth.uid(), me, nullif(left(trim(coalesce(msg, '')), 1000), ''));
  return 'ok';
end;
$$;
revoke all on function public.request_studio_claim(uuid, text) from public;
grant execute on function public.request_studio_claim(uuid, text) to authenticated;

-- 2. strażnik wydarzeń przepuszcza zmianę autora wykonaną przy przekazaniu studia (flaga aerial.claim,
--    ta sama co w strażniku studiów). Poza tym bez zmian względem 01_schema.sql z Aerial Events.
create or replace function public.events_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_adm boolean;
begin
  new.updated_at := now();

  -- SQL Editor / service_role: zaufane, bez dalszych zmian
  if coalesce(auth.role(), '') not in ('anon', 'authenticated') then
    return new;
  end if;

  -- przekazanie studia (approve_studio_claim sprawdziło już, że robi to admin)
  if current_setting('aerial.claim', true) = 'on' then
    return new;
  end if;

  is_adm := public.is_admin();

  if tg_op = 'INSERT' then
    new.created_at := now();
    if not is_adm then
      new.created_by       := auth.uid();
      new.status           := 'pending';
      new.rejection_reason := null;
      new.reviewed_at      := null;
      new.reviewed_by      := null;

      -- prosty limit antyspamowy
      if (select count(*) from public.events e
          where e.created_by = auth.uid() and e.status = 'pending') >= 10 then
        raise exception using
          message = 'Masz już 10 zgłoszeń czekających na akceptację. / You already have 10 submissions waiting for review.',
          errcode = 'P0001';
      end if;
    end if;

  else -- UPDATE
    new.id         := old.id;
    new.created_by := old.created_by;
    new.created_at := old.created_at;

    if not is_adm then
      -- każda poprawka organizatora wraca do kolejki
      new.status           := 'pending';
      new.rejection_reason := null;
      new.reviewed_at      := null;
      new.reviewed_by      := null;
    elsif new.status is distinct from old.status then
      new.reviewed_at := now();
      new.reviewed_by := auth.uid();
      if new.status <> 'rejected' then
        new.rejection_reason := null;
      end if;
    end if;
  end if;

  if new.is_free then
    new.price_pln := null;
  end if;

  return new;
end;
$$;

-- 3. „Przekaż edycję” (tylko admin)
create or replace function public.approve_studio_claim(cid uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.studio_claims;
begin
  if not public.is_admin() then return 'forbidden'; end if;
  select * into c from public.studio_claims where id = cid;
  if not found then return 'missing'; end if;
  if c.decided_at is not null then return 'decided'; end if;

  perform set_config('aerial.claim', 'on', true);
  update public.studios
     set created_by = c.user_id, submitted_by_owner = true, verified = true
   where id = c.studio_id;
  update public.events
     set created_by = c.user_id
   where studio_id = c.studio_id and date_end >= current_date and created_by is distinct from c.user_id;
  perform set_config('aerial.claim', 'off', true);

  update public.studio_claims set decided_at = now(), decision = 'approved' where id = cid;
  update public.studio_claims set decided_at = now(), decision = 'rejected'
   where studio_id = c.studio_id and decided_at is null and id <> cid;
  return 'ok';
end;
$$;
revoke all on function public.approve_studio_claim(uuid) from public;
grant execute on function public.approve_studio_claim(uuid) to authenticated;

-- 4. webhook do aerial-notify: kopia ustawień (adres + sekret) z webhooka na entry_reports
do $$
declare
  args text[];
begin
  select string_to_array(regexp_replace(encode(t.tgargs, 'escape'), '\\000$', ''), '\000')
    into args
    from pg_trigger t join pg_proc p on p.oid = t.tgfoid
   where t.tgrelid = 'public.entry_reports'::regclass and p.proname = 'http_request' and not t.tgisinternal
   limit 1;
  if args is null then
    raise notice 'Brak webhooka na entry_reports – załóż webhook studio_claims (INSERT, UPDATE) → aerial-notify ręcznie.';
    return;
  end if;
  execute 'drop trigger if exists aerial_studio_claims on public.studio_claims';
  execute format('create trigger aerial_studio_claims after insert or update on public.studio_claims
                  for each row execute function supabase_functions.http_request(%s)',
                 (select string_agg(quote_literal(a), ', ') from unnest(args) a));
end $$;

-- sprzątanie: zamknięte prośby po 180 dniach (dopisane do codziennego aerial-cleanup)
select cron.schedule(
  'aerial-cleanup',
  '15 3 * * *',
  $job$
    delete from public.listing_messages
      where created_at < now() - interval '90 days';
    delete from public.listings
      where (status in ('closed', 'rejected') and updated_at < now() - interval '90 days')
         or expires_at < now() - interval '90 days';
    delete from public.entry_reports
      where (resolved_at is not null and resolved_at < now() - interval '90 days')
         or created_at < now() - interval '180 days';
    delete from public.studio_claims
      where decided_at is not null and decided_at < now() - interval '180 days';
  $job$
);

-- kontrola: tabela, funkcje i webhook
select 'webhook' as co, tgname as nazwa from pg_trigger
 where tgrelid = 'public.studio_claims'::regclass and not tgisinternal
union all
select 'funkcja', proname from pg_proc
 where proname in ('request_studio_claim', 'approve_studio_claim') and pronamespace = 'public'::regnamespace;
