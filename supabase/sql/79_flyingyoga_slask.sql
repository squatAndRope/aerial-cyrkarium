-- Klub Sportowy FlyingYoga (flyingyogapl.com): akrobatyka powietrzna dla dzieci i młodzieży, 6 lokalizacji
-- na Śląsku (sale gimnastyczne szkół). Jedna pinezka na lokalizację, jak Vertykalna.
-- „Dodane przez społeczność” (verified=false) do czasu przejęcia przyciskiem „To moje studio”.
-- Bez telefonów i e-maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.studios (created_by, status, verified, name, city, address, lat, lng, disciplines, activities, kids,
  birthdays, description, website_url)
select u.id, 'approved', false, 'FlyingYoga · ' || t.city, t.city, t.address, t.lat, t.lng,
  array['silks', 'hoop', 'hammock', 'other']::text[], array[]::text[], true, false,
  'Klub Sportowy FlyingYoga: akrobatyka powietrzna dla dzieci i młodzieży – szarfa, hamak, koło i aerial bungee. '
  || 'Grupy 4–8 lat, 6–8 lat i 9+, od podstaw do średniozaawansowanych. ' || t.note
  || ' Klub prowadzi też zajęcia w Lędzinach, Skoczowie, Ustroniu, Łaziskach Górnych, Mikołowie i Bieruniu oraz zimowe i letnie obozy. Grafik i zapisy na stronie klubu.',
  'https://www.flyingyogapl.com/'
from auth.users u,
(values
  ('Lędziny', 'ul. Hołdunowska 72 (SP nr 2)', 50.150381, 19.136102, 'W Lędzinach zajęcia w poniedziałki w sali gimnastycznej Szkoły Podstawowej nr 2.'),
  ('Skoczów', 'ul. Morcinka 20 (SP nr 8)', 49.7935779, 18.7807067, 'W Skoczowie zajęcia we wtorki w dużej sali gimnastycznej Szkoły Podstawowej nr 8.'),
  ('Ustroń', 'ul. Polańska 25 (SP nr 3)', 49.6922821, 18.8374472, 'W Ustroniu zajęcia w środy w sali gimnastycznej Szkoły Podstawowej nr 3.'),
  ('Łaziska Górne', 'ul. Ogrodowa 48 (SP nr 3)', 50.1531958, 18.8454906, 'W Łaziskach Górnych zajęcia w czwartki w sali gimnastycznej Szkoły Podstawowej nr 3.'),
  ('Mikołów', 'ul. Katowicka 24 (SP nr 5)', 50.1740622, 18.9066101, 'W Mikołowie zajęcia w piątki w sali gimnastycznej Szkoły Podstawowej nr 5.'),
  ('Bieruń', 'ul. Licealna 17 (LO)', 50.0926104, 19.0866618, 'W Bieruniu zajęcia w piątki w sali gimnastycznej LO im. Powstańców Śląskich.')
) as t(city, address, lat, lng, note)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.studios s where s.name = 'FlyingYoga · ' || t.city);

-- kontrola
select name, city, address, kids from public.studios where name like 'FlyingYoga ·%' order by city;
