-- =====================================================================
-- „Kogo zaprosić do Polski?”: propozycje warsztatów z cyrkarium.com
--
-- • każdy (bez logowania) może wysłać propozycję; czytają ją tylko admini
-- • miasto, poziom i e-mail są nieobowiązkowe
-- • e-mail służy TYLKO do wiadomości, że ten warsztat powstał (tak obiecuje formularz), nie do reklamy ani newslettera
-- • po zapisie webhook woła aerial-notify: mail do adminów; osoba wysyłająca nie dostaje nic
-- • lista: Supabase → Table Editor → workshop_ideas
--
-- Kolejność: ten plik → funkcja aerial-notify → strona. Można uruchomić ponownie.
-- Nie zmienia żadnej istniejącej tabeli ani danych.
-- Cofnięcie: drop trigger aerial_workshop_ideas on public.workshop_ideas (maile) i usunięcie sekcji ze strony.
-- =====================================================================

-- 1. Tabela
create table if not exists public.workshop_ideas (
  id         uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  idea       text not null check (char_length(btrim(idea)) >= 2 and char_length(idea) <= 200),
  city       text check (char_length(city) <= 60),
  level      text check (level in ('beginner', 'intermediate', 'advanced')),
  email      text check (char_length(email) <= 254 and email ~* '^[^@\s]+@[^@\s]+\.[a-z]{2,}$'),
  lang       text check (lang in ('pl', 'en', 'de', 'uk'))
);
comment on table public.workshop_ideas is 'Propozycje warsztatów z cyrkarium.com. E-mail tylko do wiadomości, że ten warsztat powstał.';

-- 2. Data z serwera i limit (najwyżej 60 propozycji na godzinę, ochrona przed spamem)
create or replace function public.workshop_ideas_guard() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  new.created_at := now();
  if (select count(*) from public.workshop_ideas i where i.created_at > now() - interval '1 hour') >= 60 then
    raise exception using message = 'Za dużo propozycji naraz. Spróbuj za chwilę.', errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke all on function public.workshop_ideas_guard() from public, anon, authenticated;
drop trigger if exists workshop_ideas_guard on public.workshop_ideas;
create trigger workshop_ideas_guard before insert on public.workshop_ideas
  for each row execute function public.workshop_ideas_guard();

-- 3. Kto co może: odwiedzający tylko dodaje, admini czytają i usuwają (np. spam albo na prośbę autora)
alter table public.workshop_ideas enable row level security;
drop policy if exists "workshop_ideas: insert"       on public.workshop_ideas;
drop policy if exists "workshop_ideas: admin read"   on public.workshop_ideas;
drop policy if exists "workshop_ideas: admin delete" on public.workshop_ideas;
create policy "workshop_ideas: insert"       on public.workshop_ideas for insert to anon, authenticated with check (true);
create policy "workshop_ideas: admin read"   on public.workshop_ideas for select to authenticated using ((select public.is_admin()));
create policy "workshop_ideas: admin delete" on public.workshop_ideas for delete to authenticated using ((select public.is_admin()));
revoke all on public.workshop_ideas from anon, authenticated;
grant insert on public.workshop_ideas to anon, authenticated;
grant select, delete on public.workshop_ideas to authenticated;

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
    raise notice 'Brak webhooka na entry_reports – załóż webhook workshop_ideas (INSERT) → aerial-notify ręcznie.';
    return;
  end if;
  execute 'drop trigger if exists aerial_workshop_ideas on public.workshop_ideas';
  execute format('create trigger aerial_workshop_ideas after insert on public.workshop_ideas
                  for each row execute function supabase_functions.http_request(%s)',
                 (select string_agg(quote_literal(a), ', ') from unnest(args) a));
end $$;

-- kontrola: ma być 0 propozycji i dwa wyzwalacze (guard + webhook)
select (select count(*) from public.workshop_ideas) as propozycje,
       string_agg(tgname, ', ' order by tgname) as wyzwalacze
  from pg_trigger where tgrelid = 'public.workshop_ideas'::regclass and not tgisinternal;
