-- FlyingYoga (6 lokalizacji na Śląsku) – ponowna próba po pliku 79, który nic nie dodał.
-- Dodaje studia PO JEDNYM; jeśli któreś się nie uda, zapisuje powód zamiast przerywać całość.
-- Wynik na końcu: tabela z kolumną „wynik” (dodane / już było / BŁĄD: …). Wklej ją Claude'owi, jeśli są błędy.
-- Uruchom cały plik naraz w SQL Editorze; powtórka nic nie zdubluje.

create temp table if not exists fy_log (miasto text, wynik text);
truncate fy_log;

do $$
declare
  admin_id uuid;
  r record;
begin
  select id into admin_id from auth.users where email = 'admin.aerialevents@cyrkarium.com';
  if admin_id is null then
    insert into fy_log values ('-', 'BŁĄD: nie ma konta admin.aerialevents@cyrkarium.com');
    return;
  end if;

  for r in select * from (values
    ('Lędziny', 'ul. Hołdunowska 72 (SP nr 2)', 50.150381, 19.136102, 'W Lędzinach zajęcia w poniedziałki w sali gimnastycznej Szkoły Podstawowej nr 2.'),
    ('Skoczów', 'ul. Morcinka 20 (SP nr 8)', 49.7935779, 18.7807067, 'W Skoczowie zajęcia we wtorki w dużej sali gimnastycznej Szkoły Podstawowej nr 8.'),
    ('Ustroń', 'ul. Polańska 25 (SP nr 3)', 49.6922821, 18.8374472, 'W Ustroniu zajęcia w środy w sali gimnastycznej Szkoły Podstawowej nr 3.'),
    ('Łaziska Górne', 'ul. Ogrodowa 48 (SP nr 3)', 50.1531958, 18.8454906, 'W Łaziskach Górnych zajęcia w czwartki w sali gimnastycznej Szkoły Podstawowej nr 3.'),
    ('Mikołów', 'ul. Katowicka 24 (SP nr 5)', 50.1740622, 18.9066101, 'W Mikołowie zajęcia w piątki w sali gimnastycznej Szkoły Podstawowej nr 5.'),
    ('Bieruń', 'ul. Licealna 17 (LO)', 50.0926104, 19.0866618, 'W Bieruniu zajęcia w piątki w sali gimnastycznej LO im. Powstańców Śląskich.')
  ) as t(city, address, lat, lng, note)
  loop
    if exists (select 1 from public.studios s where s.name = 'FlyingYoga · ' || r.city) then
      insert into fy_log values (r.city, 'już było');
      continue;
    end if;
    begin
      insert into public.studios (created_by, status, verified, name, city, address, lat, lng, disciplines, activities, kids,
        birthdays, description, website_url)
      values (admin_id, 'approved', false, 'FlyingYoga · ' || r.city, r.city, r.address, r.lat, r.lng,
        array['silks', 'hoop', 'hammock', 'other']::text[], array[]::text[], true, false,
        'Klub Sportowy FlyingYoga: akrobatyka powietrzna dla dzieci i młodzieży – szarfa, hamak, koło i aerial bungee. '
        || 'Grupy 4–8 lat, 6–8 lat i 9+, od podstaw do średniozaawansowanych. ' || r.note
        || ' Klub prowadzi też zajęcia w Lędzinach, Skoczowie, Ustroniu, Łaziskach Górnych, Mikołowie i Bieruniu oraz zimowe i letnie obozy. Grafik i zapisy na stronie klubu.',
        'https://www.flyingyogapl.com/');
      insert into fy_log values (r.city, 'dodane');
    exception when others then
      insert into fy_log values (r.city, 'BŁĄD: ' || sqlerrm);
    end;
  end loop;
end $$;

select * from fy_log;
