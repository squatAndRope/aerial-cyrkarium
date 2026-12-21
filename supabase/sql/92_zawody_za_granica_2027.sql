-- Zawody za granicą 2027, sprawdzone 21.12.2026 na stronach organizatorów:
-- 1) Aerial Art Championship (Croatian Open), Zagrzeb 13–14.03.2027 – polefreakchampionship.com/aerial.html
--    koło, szarfy, hamak (pole osobno), dzieci–seniorzy, amatorzy i zawodowcy; 50 € solo, 80 € duety; zgłoszenia do 24.12.2026.
-- 2) Czech Aerial Art Championship, Praga 23–25.04.2027 – aerialart.cz (angielska wersja ma literówki „2026”, czeska 2027)
--    koło, szarfy, hamak, własne sprzęty; dzieci, juniorzy, dorośli; wpisowe 500 CZK, zgłoszenia do 15.02.2027.
-- 3) AERIS Aerial Championship, Bruksela 11–12.09.2027 – aerischampionship.wixstudio.com/belgium
--    koło, szarfy, hamak (i pole sport), cztery poziomy; adres hali i cena nie podane – punkt na mapie w centrum Brukseli.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', t.title, 'competition', 'all', 'all', t.disciplines, t.organizer,
  t.date_start, t.date_end, t.city, t.venue, t.lat, t.lng, null, false, t.price, t.currency, t.country,
  t.reg_deadline, t.reg_url, '{}'::text[], t.description
from auth.users u,
(values
  ('Aerial Art Championship 2027 · Croatian Open', array['hoop','silks','hammock']::text[], 'Pole Dance Phoenix',
   date '2027-03-13', date '2027-03-14', 'Zagrzeb', 'Cultural Center Travno, Ul. Božidara Magovca 17', 45.7711710, 15.9950899,
   50, 'EUR', 'HR', date '2026-12-24', 'https://polefreakchampionship.com/aerial.html',
   'Międzynarodowe zawody aerial art w Zagrzebiu: koło, szarfy i hamak (osobno także pole dance). Kategorie wiekowe od dzieci (4–8 lat) po seniorów 40+, duety, podział na amatorów i zawodowców; układy 2–4 minuty. Wpisowe 50 € solo, 80 € duet. Zgłoszenia według organizatora do 24 grudnia 2026.'),
  ('Czech Aerial Art Championship 2027', array['hoop','silks','hammock','other']::text[], 'Czech Aerial Art Championship',
   date '2027-04-23', date '2027-04-25', 'Praga', 'Divadlo BRAVO!, Branická 411/63', 50.0358368, 14.4138350,
   500, 'CZK', 'CZ', date '2027-02-15', 'http://aerialart.cz/',
   'Mistrzostwa Czech w aerial art w Pradze: koło, szarfy, hamak i własne sprzęty powietrzne. Kategorie dla dzieci, juniorów i dorosłych, z podziałem na poziomy; przy dużej liczbie zgłoszeń półfinał na nagraniach. Wpisowe 500 CZK przy zgłoszeniu, opłata finałowa 1200–2000 CZK zależnie od kategorii (do 20 marca). Zgłoszenia do 15 lutego 2027.'),
  ('AERIS Aerial Championship 2027', array['hoop','silks','hammock']::text[], 'AERIS Championship',
   date '2027-09-11', date '2027-09-12', 'Bruksela', null, 50.8467372, 4.3524930,
   null::int, 'EUR', 'BE', null::date, 'https://aerischampionship.wixstudio.com/belgium',
   'Zawody w Brukseli: koło, szarfy i hamak (oraz pole sport). Cztery poziomy, od początkujących po zawodowców; występy solo, a w kole także duety. Organizator nie podał jeszcze hali ani wpisowego, szczegóły w regulaminie na stronie.')
) as t(title, disciplines, organizer, date_start, date_end, city, venue, lat, lng, price, currency, country, reg_deadline, reg_url, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.date_start = t.date_start and lower(e.title) = lower(t.title));

-- kontrola
select title, date_start, city, country, currency, price_pln, reg_deadline
from public.events where country in ('HR','CZ','BE') order by date_start;
