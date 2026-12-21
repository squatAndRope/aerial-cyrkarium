-- Pierwsze wydarzenie za granicą: London Aerial Arts Festival 2027 (Flying Fantastic, Londyn).
-- Sprawdzone 21.12.2026 na flyingfantastic.co.uk/workshops/laaf-2027-102/ i w FAQ:
--   cały luty 2027, studio Flying Fantastic Peckham, intensywy hoop i verticals 1–5.02,
--   potem trzy tygodnie warsztatów i masterclassów z 22 artystami.
--   Ceny: warsztat 2h45 £60, masterclass £105, intensyw tygodniowy £390.
-- YIAKI (8–9.02) z posta na Instagramie, na stronie organizatora skład jeszcze niepodany.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

-- Współrzędne: dla Polski dalej ramka wokół Polski (chroni przed pomyłką wyszukiwarki),
-- dla innych krajów tylko poprawne zakresy (cała Europa i świat).
alter table public.events drop constraint if exists events_coords_ok;
alter table public.events add constraint events_coords_ok check (
  (lat is null and lng is null)
  or (country = 'PL' and lat between 48.5 and 55.5 and lng between 13.5 and 24.5)
  or (country <> 'PL' and lat between -90 and 90 and lng between -180 and 180)
);

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'London Aerial Arts Festival 2027', 'festival', 'all', 'adults',
  array['hoop','silks','rope','straps']::text[], 'Flying Fantastic',
  date '2027-02-01', date '2027-02-28', 'Londyn', 'Flying Fantastic Peckham, 1 Bellenden Road',
  51.4690011, -0.0728267, null, false, 60, 'GBP', 'GB',
  null, 'https://www.flyingfantastic.co.uk/workshops/laaf-2027-102/', array['YIAKI']::text[],
  'Miesiąc warsztatów aerialowych w Londynie. Zaczyna się tygodniem intensywów (koło albo szarfy i lina, 1–5 lutego), potem trzy tygodnie warsztatów i masterclassów z 22 artystami z całego świata. Warsztat 2h45 kosztuje 60 £, masterclass 105 £, tygodniowy intensyw 390 £. Organizator nie zwraca pieniędzy za zapisy. Pełny skład artystów organizator dopiero ogłasza; w programie jest m.in. YIAKI (lina i pasy, 8–9 lutego).'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.date_start = date '2027-02-01' and lower(e.title) = lower('London Aerial Arts Festival 2027'));

-- kontrola
select title, date_start, date_end, city, country, currency, price_pln
from public.events where title = 'London Aerial Arts Festival 2027';
