-- Zawody za granicą: Grand Fest Pole & Fly, Odessa 9–10.01.2027.
-- Sprawdzone 21.12.2026 w regulaminie organizatora („Положення фестивалю GrandFest 2027”, Google Docs w folderze z profilu grand_fest_fly)
-- i w opisie profilu na Instagramie (adres: вулиця Грецька, 48A). Edycja w Hiszpanii (kwiecień 2027) bez dokładnej daty – pominięta.
-- Bez telefonów, maili i numeru konta. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Grand Fest Pole & Fly 2027 · Odessa', 'competition', 'all', 'all',
  array['silks','hammock','hoop']::text[], 'Grand Fest',
  date '2027-01-09', date '2027-01-10', 'Odessa', 'ul. Grecka 48A', 46.4833386, 30.7336255,
  null, false, 2200, 'UAH', 'UA',
  date '2027-01-07', 'https://www.instagram.com/grand_fest_fly/', '{}'::text[],
  'Festiwal-zawody w Odessie: szarfy, hamak i koło (art i sport), pokazy aerial, obok pole, akrobatyki i tańca. Kategorie od Debut i Beginners po Professional i Elite, do tego klasa hobby bez oceny; dzieci do 16 lat ze zgodą rodziców, wymagane ubezpieczenie sportowe. Ocena w systemie punktowym, więc miejsca na podium może zająć kilka osób. Wpisowe solo 2200 UAH do 26 grudnia, potem 2500 UAH; duety i grupy taniej od osoby. Zapisy do 7 stycznia 2027, regulamin i formularz w linku na profilu organizatora. Widzowie: bilet 300 UAH, bez numerowanych miejsc (strefy, kto pierwszy).'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.date_start = date '2027-01-09' and e.organizer = 'Grand Fest');

-- kontrola
select title, date_start, date_end, city, country, currency, price_pln, reg_deadline
from public.events where organizer = 'Grand Fest';
