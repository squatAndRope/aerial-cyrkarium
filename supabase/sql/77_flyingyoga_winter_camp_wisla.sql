-- Aerial Winter Camp 2027 · Wisła, 16–22.01.2027, Klub Sportowy FlyingYoga (flyingyogapl.com).
-- Zimowisko dla dziewczynek: akrobatyka powietrzna + narty. Dodane przez admina, od razu opublikowane.
-- Bez maili i telefonów w opisie. Uruchom raz w SQL Editorze; powtórka nie zdubluje wpisu.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Aerial Winter Camp 2027 · Wisła (akrobatyka powietrzna i narty)', 'camp', 'all', 'kids',
  array['silks','hoop','hammock']::text[], 'Klub Sportowy FlyingYoga',
  date '2027-01-16', date '2027-01-22', 'Wisła', 'Wisła, nocleg w centrum miasta',
  49.6357259, 18.9101831, null::uuid, false, 3090, null, 'https://www.flyingyogapl.com/#oboz-zimowy', '{}'::text[],
  'Zimowy obóz dla dziewczynek w Wiśle, 6 noclegów w centrum miasta. Codziennie 90 minut akrobatyki powietrznej (szarfy, koła, hamaki) i 30 minut stretchingu, a do tego 4 dni nauki jazdy na nartach z karnetem. Nie trzeba mieć doświadczenia ani w akrobatyce, ani w narciarstwie: zajęcia są w małych grupach, dopasowane do poziomu.

W programie także aquapark, lodowisko, bal przebierańców, karaoke, wieczór talentów i pamiątkowa sesja zdjęciowa. Telefony tylko przez godzinę dziennie.

Cena 3090 zł, w promocji świątecznej 2690 zł przy zapisie do 16 grudnia 2026. Cena nie obejmuje dojazdu ani wypożyczenia sprzętu narciarskiego. Zapisy przez formularz na stronie klubu.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.reg_url = 'https://www.flyingyogapl.com/#oboz-zimowy' and e.date_start = date '2027-01-16');

-- kontrola
select title, date_start, date_end, city, price_pln, audience from public.events
where reg_url = 'https://www.flyingyogapl.com/#oboz-zimowy';
