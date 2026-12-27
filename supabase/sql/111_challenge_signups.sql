-- =====================================================================
-- Wstępne zapisy na Aerial Challenges (New Year Aerial Meeting, 3.01.2027) z cyrkarium.com/challenges/
--
-- • każdy (bez logowania) może wysłać zgłoszenie; czytają je tylko admini
-- • bez adresów e-mail i bez powiadomień: ta tabela nie wysyła żadnych maili
-- • zapisy zamykają się same 3.01.2027 o 15:00 (tak samo na stronie)
-- • lista: Supabase → Table Editor → challenge_signups
-- • formularz obiecuje usunięcie zgłoszeń do 11.01.2027
--
-- Kolejność: ten plik → strona. Można uruchomić ponownie.
-- Nie zmienia żadnej istniejącej tabeli ani danych.
-- =====================================================================

-- 1. Tabela
create table if not exists public.challenge_signups (
  id         uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  name       text not null check (char_length(btrim(name)) >= 1 and char_length(name) <= 80),
  role       text not null check (role in ('air', 'ground', 'later')),
  apparatus  text[] not null default '{}' check (apparatus <@ array['silks', 'rope', 'hoop'] and cardinality(apparatus) <= 3),
  level      text check (level in ('beginner', 'intermediate', 'advanced')),
  charade    text check (char_length(charade) <= 120),
  song       text check (char_length(song) <= 160),
  lang       text check (lang in ('pl', 'en'))
);
comment on table public.challenge_signups is 'Zapisy na Aerial Challenges, NYAM 3.01.2027. Usunąć do 11.01.2027 (obietnica z formularza).';

-- 2. Data z serwera, zamknięcie zapisów i limit (najwyżej 60 zgłoszeń na godzinę, ochrona przed spamem)
create or replace function public.challenge_signups_guard() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  new.created_at := now();
  if now() >= timestamptz '2027-01-03 15:00:00+01' then
    raise exception using message = 'Zapisy są już zamknięte.', errcode = 'P0001';
  end if;
  if (select count(*) from public.challenge_signups s where s.created_at > now() - interval '1 hour') >= 60 then
    raise exception using message = 'Za dużo zgłoszeń naraz. Spróbuj za chwilę.', errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke all on function public.challenge_signups_guard() from public, anon, authenticated;
drop trigger if exists challenge_signups_guard on public.challenge_signups;
create trigger challenge_signups_guard before insert on public.challenge_signups
  for each row execute function public.challenge_signups_guard();

-- 3. Kto co może: odwiedzający tylko dodaje, admini czytają i usuwają
alter table public.challenge_signups enable row level security;
drop policy if exists "challenge_signups: insert"       on public.challenge_signups;
drop policy if exists "challenge_signups: admin read"   on public.challenge_signups;
drop policy if exists "challenge_signups: admin delete" on public.challenge_signups;
create policy "challenge_signups: insert"       on public.challenge_signups for insert to anon, authenticated with check (true);
create policy "challenge_signups: admin read"   on public.challenge_signups for select to authenticated using ((select public.is_admin()));
create policy "challenge_signups: admin delete" on public.challenge_signups for delete to authenticated using ((select public.is_admin()));
revoke all on public.challenge_signups from anon, authenticated;
grant insert on public.challenge_signups to anon, authenticated;
grant select, delete on public.challenge_signups to authenticated;

-- kontrola: ma być 0 zgłoszeń i jeden wyzwalacz (guard)
select (select count(*) from public.challenge_signups) as zgloszenia,
       string_agg(tgname, ', ' order by tgname) as wyzwalacze
  from pg_trigger where tgrelid = 'public.challenge_signups'::regclass and not tgisinternal;
