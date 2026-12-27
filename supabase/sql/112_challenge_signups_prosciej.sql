-- Prostszy formularz Aerial Challenges: imię, poziom i „z kim chcesz być w zespole”.
-- Usuwa z tabeli kolumny, których formularz już nie zbiera (role, apparatus, charade, song), i dodaje team_with.
-- Zatrzymuje się, jeśli w tabeli jest coś więcej niż zgłoszenie testowe. Można uruchomić ponownie.
-- Kolejność: ten plik → strona. Uprawnienia bez zmian.
do $$
begin
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'challenge_signups' and column_name = 'role')
     and exists (select 1 from public.challenge_signups where name <> 'TEST (do usunięcia)') then
    raise exception 'W tabeli są prawdziwe zgłoszenia. Najpierw je obejrzyj.';
  end if;
end $$;
alter table public.challenge_signups
  drop column if exists role,
  drop column if exists apparatus,
  drop column if exists charade,
  drop column if exists song,
  add column if not exists team_with text check (char_length(team_with) <= 160);

-- kontrola
select string_agg(column_name, ', ' order by ordinal_position) as kolumny
  from information_schema.columns where table_schema = 'public' and table_name = 'challenge_signups';
