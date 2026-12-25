-- =====================================================================
-- Opinie po warsztatach z cyrkarium.com/feedback/ (jeden formularz na wszystkie wydarzenia)
--
-- • każdy (bez logowania) może wysłać opinię; czytają ją tylko admini
-- • imię i e-mail są nieobowiązkowe; can_quote = zgoda na cytowanie na stronie i Instagramie
-- • po zapisie webhook woła aerial-notify: mail do adminów (Odpowiedz = do autora, jeśli podał e-mail)
-- • lista opinii: Supabase → Table Editor → workshop_feedback
--
-- Kolejność: ten plik → funkcja aerial-notify → strona. Można uruchomić ponownie.
-- Nie zmienia żadnej istniejącej tabeli ani danych.
-- =====================================================================

-- 1. Tabela
create table if not exists public.workshop_feedback (
  id           uuid primary key default gen_random_uuid(),
  created_at   timestamptz not null default now(),
  event        text not null check (char_length(event) between 2 and 120),
  rating       int  not null check (rating between 1 and 5),
  rating_teach int  check (rating_teach between 1 and 5),
  rating_org   int  check (rating_org between 1 and 5),
  level_fit    text check (level_fit in ('easy', 'right', 'hard')),
  liked        text check (char_length(liked) <= 2000),
  improve      text check (char_length(improve) <= 2000),
  next_wish    text check (char_length(next_wish) <= 1000),
  name         text check (char_length(name) <= 80),
  email        text check (char_length(email) <= 254 and email ~* '^[^@\s]+@[^@\s]+\.[a-z]{2,}$'),
  can_quote    boolean not null default false,
  lang         text check (lang in ('pl', 'en'))
);
comment on table public.workshop_feedback is 'Opinie po warsztatach z cyrkarium.com/feedback/';

-- 2. Data z serwera i limit (najwyżej 60 opinii na godzinę, ochrona przed spamem)
create or replace function public.workshop_feedback_guard() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  new.created_at := now();
  if (select count(*) from public.workshop_feedback f where f.created_at > now() - interval '1 hour') >= 60 then
    raise exception using message = 'Za dużo opinii naraz. Spróbuj za chwilę.', errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke all on function public.workshop_feedback_guard() from public, anon, authenticated;
drop trigger if exists workshop_feedback_guard on public.workshop_feedback;
create trigger workshop_feedback_guard before insert on public.workshop_feedback
  for each row execute function public.workshop_feedback_guard();

-- 3. Kto co może: odwiedzający tylko dodaje, admini czytają i usuwają (np. spam albo na prośbę autora)
alter table public.workshop_feedback enable row level security;
drop policy if exists "workshop_feedback: insert"       on public.workshop_feedback;
drop policy if exists "workshop_feedback: admin read"   on public.workshop_feedback;
drop policy if exists "workshop_feedback: admin delete" on public.workshop_feedback;
create policy "workshop_feedback: insert"       on public.workshop_feedback for insert to anon, authenticated with check (true);
create policy "workshop_feedback: admin read"   on public.workshop_feedback for select to authenticated using ((select public.is_admin()));
create policy "workshop_feedback: admin delete" on public.workshop_feedback for delete to authenticated using ((select public.is_admin()));
revoke all on public.workshop_feedback from anon, authenticated;
grant insert on public.workshop_feedback to anon, authenticated;
grant select, delete on public.workshop_feedback to authenticated;

-- 4. Webhook do aerial-notify: kopia ustawień (adres + sekret) z webhooka na entry_reports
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
    raise notice 'Brak webhooka na entry_reports – załóż webhook workshop_feedback (INSERT) → aerial-notify ręcznie.';
    return;
  end if;
  execute 'drop trigger if exists aerial_workshop_feedback on public.workshop_feedback';
  execute format('create trigger aerial_workshop_feedback after insert on public.workshop_feedback
                  for each row execute function supabase_functions.http_request(%s)',
                 (select string_agg(quote_literal(a), ', ') from unnest(args) a));
end $$;

-- kontrola: ma być 0 opinii i dwa wyzwalacze (guard + webhook)
select (select count(*) from public.workshop_feedback) as opinie,
       string_agg(tgname, ', ' order by tgname) as wyzwalacze
  from pg_trigger where tgrelid = 'public.workshop_feedback'::regclass and not tgisinternal;
