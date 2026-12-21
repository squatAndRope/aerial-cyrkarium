-- Zawody za granicą 2027, druga partia. Każde sprawdzone 21.12.2026 na stronie organizatora (lead: polecamps.com).
-- Dodane tylko te z datą potwierdzoną u organizatora i z konkurencjami na sprzęcie powietrznym (nie samo pole).
-- Pominięte (data niepotwierdzona albo samo pole): Lwów (Olympia), Elite Aerial Champs, Szwecja, Turku (samo pole),
-- CSEN spirala (tylko 22.05), Aerial Sports France (tylko 9.04), WDM (strona zablokowana).
-- Maxéville, Cesena: punkt w centrum miasta (wyszukiwarka nie znalazła hali).
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', t.title, 'competition', 'all', 'all', t.disciplines, t.organizer,
  t.date_start, t.date_end, t.city, t.venue, t.lat, t.lng, null, false, t.price, t.currency, t.country,
  t.reg_deadline, t.reg_url, '{}'::text[], t.description
from auth.users u,
(values
  ('Championnat de France Pole & Aérien Sport 2027', array['hoop','hammock']::text[], 'Championnat de France Pole Sport',
   date '2027-02-27', date '2027-02-28', 'Maxéville', 'Gymnase Marie Marvingt, rue de Solvay', 48.7119046, 6.1641314,
   45, 'EUR', 'FR', null::date, 'https://www.championnatdefrancepolesport.fr',
   'Mistrzostwa Francji w pole sport i aerialu (koło, hamak). Kategorie: Junior A i B, Senior, Master 40 i 50, poziom amatorski i wyczynowy, solo i duety. Wpisowe 45 € solo, 70 € duet; wymagana licencja francuskiej federacji FFD. Organizator podaje termin zgłoszeń z literówką (20/12/2027), więc prawdopodobnie zapisy już się zamknęły – warto sprawdzić na stronie.'),
  ('ButterflyEvolution Aerial Hoop & Silks 2027', array['hoop','silks']::text[], 'Pole Acrobatic Studio',
   date '2027-03-14', date '2027-03-14', 'Cesena', 'Teatro Bogart', 44.1363520, 12.2422442,
   null::int, 'EUR', 'IT', null::date, 'https://www.poleacrobaticstudio.net/butterfly-evolution',
   'Jednodniowe zawody na kole i szarfach w teatrze w Cesenie, dla amatorów i zawodowców, także z zagranicy. Udział wymaga członkostwa w stowarzyszeniu organizatora. Zgłoszenia otwarte od 10 listopada; wpisowego organizator nie podał.'),
  ('Aerial Amity Art 2027', array['hoop','other']::text[], 'Aerial Amity Art',
   date '2027-04-02', date '2027-04-04', 'Eppelheim', 'Rudolf-Wild-Halle, Schulstraße 6', 49.4027998, 8.6289073,
   null::int, 'EUR', 'DE', null::date, 'https://aerial-amity-art.de/veranstaltung/',
   'Zawody pole i aerial pod Heidelbergiem: koło solo i w duecie oraz otwarta kategoria aerial show (obok konkurencji pole). W piątek dzień dzieci (6–12 lat), w sobotę i niedzielę nastolatki i dorośli, poziomy od amatorów po elitę i kategorie 30+/40+. Uwaga: wszystkie miejsca dla startujących są już zajęte, dostępne bilety dla widzów.'),
  ('Soul on Pole & Aerial 2027', array['other']::text[], 'Be Art Studio',
   date '2027-04-16', date '2027-04-18', 'Saronno', 'Teatro Giuditta Pasta, Via 1° Maggio', 45.6255875, 9.0274276,
   97, 'EUR', 'IT', null::date, 'https://www.soulonpole.com/',
   'Trzydniowe zawody artystyczne pod Mediolanem, w teatrze: pole i aerial (art i storytelling), z podziałem na wiek i poziom. Zgłoszenie od 97 € (solo) do 630 € (grupa do 9 osób), limit 240 występów. Jakie sprzęty powietrzne – w regulaminie na stronie.'),
  ('Swiss Pole & Aerial Championships 2027', array['hoop','silks']::text[], 'Swiss Pole Sports Federation',
   date '2027-05-06', date '2027-05-08', 'Genewa', 'Centre sportif de Lancy, 7 Av. Louis-Bertrand', 46.1901137, 6.1168456,
   null::int, 'CHF', 'CH', date '2027-02-28', 'https://www.swisspolesportsfederation.com/spac/?lang=en',
   'Mistrzostwa Szwajcarii: obok konkurencji pole także aerial hoop sport, artistic aerial hoop i artistic aerial silks. Zapisy przez platformę Aeriall; dla zawodników spoza Szwajcarii od 15 stycznia 2027. Według Aeriall lista jest już pełna i działa lista rezerwowa. Organizator podaje koniec zapisów 28 lutego albo 1 marca 2027.'),
  ('Deutsche Pole & Aerial Meisterschaft 2027', array['hoop','silks']::text[], 'ODPS',
   date '2027-05-07', date '2027-05-09', 'Hagen', 'Sportzentrum Helfe, Am Bügel 20', 51.3978261, 7.4781857,
   null::int, 'EUR', 'DE', date '2027-01-31', 'https://odps.de/meisterschaft/',
   'Mistrzostwa Niemiec: obok pole także aerial hoop (sport i artistic, od amatorów po elitę) i artistic aerial silks (tylko zawodowcy). Zawodnicy spoza Niemiec startują jako open athletes w najwyższych dywizjach. Zapisy online w styczniu 2027, tylko indywidualnie.'),
  ('London Aerial Championships 2027', array['hoop','silks','straps','other']::text[], 'London Aerial Championships',
   date '2027-05-29', date '2027-05-30', 'Londyn', 'Jacksons Lane, 269A Archway Rd', 51.5765908, -0.1453704,
   null::int, 'GBP', 'GB', date '2027-01-31', 'https://www.londonaerialchampionships.co.uk/competition',
   'Zawody aerial w Londynie: koło, szarfy i otwarta kategoria sprzętów (m.in. pasy, sling, web, flying pole). 29 maja finały dzieci (6–9), juniorów (10–13) i grup, 30 maja nastolatków (14–17) i dorosłych, od początkujących po zawodowców; także duety i grupy. Eliminacje na nagraniach: 4–31 stycznia 2027.'),
  ('Kalamata Aerial Dance Cup 2027', array['silks','hoop','trapeze','rope','straps','other']::text[], 'Kalamata Dance Cup',
   date '2027-06-19', date '2027-06-20', 'Kalamata', 'Kalamata Seaside Indoor Stadium', 37.0372714, 22.1107070,
   30, 'EUR', 'GR', date '2027-05-25', 'https://www.kalamatadancecup.com/index.php/en/kalamata-dance-challenge/aerialarts-edition',
   'Ósma edycja zawodów aerial w Kalamacie nad morzem: szarfy, sling, koło, trapez, lina i pasy; solo, duety i grupy, dzieci, amatorzy i zawodowcy. Wpisowe 40 € za pierwszą kategorię solo (dzieci 30 €, early bird 35 € do 19 kwietnia), duety i grupy 25 € od osoby. Zapisy od 1 marca do 25 maja 2027.')
) as t(title, disciplines, organizer, date_start, date_end, city, venue, lat, lng, price, currency, country, reg_deadline, reg_url, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.date_start = t.date_start and lower(e.title) = lower(t.title));

-- kontrola
select title, date_start, city, country, currency, price_pln, reg_deadline
from public.events where country not in ('PL') and type = 'competition' order by date_start;
