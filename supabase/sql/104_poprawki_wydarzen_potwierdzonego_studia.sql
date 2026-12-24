-- =====================================================================
-- Aerial · poprawki wydarzeń potwierdzonego studia widać od razu (jak profile w SQL 103)
--
-- Wydarzenie zostaje w kalendarzu po poprawce, jeśli:
--   • było już opublikowane (approved),
--   • odbywa się w potwierdzonym studiu (verified) i poprawia je właściciel tego studia,
--   • po poprawce dalej jest przypisane do tego samego studia.
-- Nowe wydarzenia, zmiana miejsca i wydarzenia innych osób: do sprawdzenia, jak dotąd.
--
-- owner_edited_at: czas takiej poprawki. Osobny wyzwalacz „aerial-events-live” wysyła wtedy
-- (i tylko wtedy) zmianę do aerial-notify, a ta wysyła maila do adminów. Stara funkcja
-- „notify” zostaje bez zmian. Adres i sekret webhooka są kopiowane z wyzwalacza studiów.
--
-- Kolejność: 1) nowa wersja aerial-notify, 2) ten plik, 3) strona.
-- Cofnięcie: drop trigger "aerial-events-live" on public.events; i events_guard z pliku 74.
-- =====================================================================
alter table public.events add column if not exists owner_edited_at timestamptz;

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

  -- przekazanie studia (approve_studio_claim) albo odwołanie (set_event_cancelled):
  -- funkcje same sprawdziły uprawnienia, wydarzenie zostaje opublikowane
  if current_setting('aerial.claim', true) = 'on' or current_setting('aerial.cancel', true) = 'on' then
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
      new.owner_edited_at  := null;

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

    new.owner_edited_at := old.owner_edited_at;

    if not is_adm and old.status = 'approved'
       and new.studio_id is not distinct from old.studio_id
       and exists (select 1 from public.studios s
                    where s.id = old.studio_id and s.created_by = auth.uid() and old.created_by = auth.uid()
                      and s.status = 'approved' and s.verified) then
      -- potwierdzone studio poprawia własne, opublikowane wydarzenie u siebie: zostaje w kalendarzu, admin dostaje maila
      new.status           := old.status;
      new.rejection_reason := old.rejection_reason;
      new.reviewed_at      := old.reviewed_at;
      new.reviewed_by      := old.reviewed_by;
      new.owner_edited_at  := now();
    elsif not is_adm then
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

do $do$
declare
  call text;
begin
  select substring(pg_get_triggerdef(oid) from 'EXECUTE FUNCTION .*$') into call
    from pg_trigger where tgrelid = 'public.studios'::regclass and tgname = 'aerial-studios';
  if call is null then raise exception 'brak wyzwalacza aerial-studios'; end if;
  execute 'drop trigger if exists "aerial-events-live" on public.events';
  execute 'create trigger "aerial-events-live" after update on public.events for each row '
       || 'when (new.owner_edited_at is distinct from old.owner_edited_at) ' || call;
end
$do$;
