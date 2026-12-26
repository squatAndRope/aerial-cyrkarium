-- Siedem wydarzeń ze zwiadu, sprawdzone 26.12.2026 na stronach organizatorów (2 w Polsce, 5 za granicą).
-- Pominięty drugi tydzień rejsu w Chorwacji: jest tylko lista rezerwowa.
-- Bez telefonów i maili. Status 'approved' przy dodaniu: żaden mail nie wychodzi. Powtórka nic nie zdubluje.
-- Cofnięcie: ukryć po tytule i dacie (status 'rejected'), nie kasować.
insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, is_free, price_pln, currency, country, reg_url, description)
select u.id, 'approved', t.title, t.type, t.level, t.audience, t.disciplines, t.organizer,
  t.d1, t.d2, t.city, t.venue, t.lat, t.lng, false, t.price, t.currency, t.country, t.reg_url, t.description
from auth.users u cross join (values
  ('Ferie w powietrzu w Akademii Sztukmistrzów', 'workshop', 'beginner', 'kids', array['silks','hoop','trapeze']::text[], 'Fundacja Sztukmistrze',
   date '2027-02-01', date '2027-02-05', 'Lublin', 'Centrum Spotkania Kultur, Sala Baletowa (II piętro)', 51.2466690, 22.5483886,
   300, 'PLN', 'PL', 'https://sztukmistrze.pl/ferie-w-powietrzu-w-akademii-sztukmistrzow/',
   'Pięć popołudni z akrobatyką powietrzną dla dzieci: szarfy, koła i trapezy. Grupa 9–12 lat ćwiczy w godz. 16:00–17:30, grupa 6–8 lat 17:40–19:10. Cena 300 zł za cały cykl. Grupy do 12 osób, zajęcia ruszają od 8 zapisanych. Miejsce gwarantuje wpłata zaliczki.'),
  ('Ferie w krainie Królowej Śniegu · taniec, akrobatyka i aerial', 'camp', 'all', 'kids', array['other']::text[], 'Szkoła Baletowa Anny Niedźwiedź',
   date '2027-02-15', date '2027-02-19', 'Poznań', 'ul. Petera Mansfelda 4, wejście A', 52.4131214, 16.9076415,
   990, 'PLN', 'PL', 'https://szkolabaletowa.poznan.pl/ferie-w-krainie-krolowej-sniegu',
   'Półkolonie dla dzieci w wieku 6–13 lat: taniec, warsztaty akrobatyczne i aerial, kulisy teatru, makijaż sceniczny i przygotowanie własnego występu. Zajęcia 9:00–15:00, opieka 8:00–16:00, w cenie obiad i ubezpieczenie. Cena 990 zł, dla uczniów szkoły 940 zł, drugie dziecko z rodzeństwa 50 zł taniej. Bezzwrotna wpłata rezerwacyjna 300 zł.'),
  ('Elite Aerial Champs 2027', 'competition', 'all', 'all', array['hoop','hammock']::text[], 'Elite Pole Champs',
   date '2027-02-20', date '2027-02-20', 'Potters Bar', 'XPOLE Academy', 51.7057324, -0.2030316,
   null::int, 'GBP', 'GB', 'https://elitepolechamps.com/aerialchampionships',
   'Finał na żywo zawodów aerial pod Londynem: koło i hamak jednopunktowy (oraz flying pole). Start od 10 lat, kategorie dla juniorów, amatorów, półzawodowców i zawodowców. Zgłoszenia wideo są zamknięte, ale organizator ma jeszcze pojedyncze wolne miejsca w finale: trzeba do niego napisać.'),
  ('OriginAria Festival 2027', 'festival', 'all', 'all', array['other','pole']::text[], 'OriginAria Festival',
   date '2027-02-26', date '2027-02-28', 'Modena', 'Female Arts Studio, Via Pico della Mirandola 40/e', 44.6561320, 10.9264155,
   null, 'EUR', 'IT', 'https://www.originariafestival.com',
   'Trzydniowy festiwal w Modenie: akrobatyka powietrzna i pole dance, a do tego stanie na rękach, taniec, trening i stretching. Plan układasz samodzielnie z pojedynczych lekcji, które można filtrować według dyscypliny i poziomu. Cena zależy od wybranych zajęć.'),
  ('U Can Fly Aerial Retreat Kalamata 2027 · sesja 1', 'camp', 'all', 'all', array['silks','hoop']::text[], 'U Can Fly / Orbsoul',
   date '2027-06-04', date '2027-06-10', 'Kalamata', null, 37.0372714, 22.1107070,
   1950, 'EUR', 'GR', 'https://www.orbsoul.com/pages/aerial-retreat-greece',
   'Tydzień z szarfami i kołem nad morzem w Grecji. Prowadzi Sasha Selenkova, mistrzyni świata w gimnastyce powietrznej. W programie dynamika, zrzuty i stretching, a także rejs, wycieczki i sesja zdjęciowa. Dwie grupy: początkująca i zaawansowana, ale w obu trzeba umieć się wspinać i odwracać. Cena 1950 € obejmuje nocleg i posiłki, bez przelotu.'),
  ('U Can Fly Aerial Retreat Kalamata 2027 · sesja 2', 'camp', 'all', 'all', array['silks','hoop']::text[], 'U Can Fly / Orbsoul',
   date '2027-09-04', date '2027-09-10', 'Kalamata', null, 37.0372714, 22.1107070,
   1950, 'EUR', 'GR', 'https://www.orbsoul.com/pages/aerial-retreat-greece',
   'Wrześniowy tydzień z szarfami i kołem nad morzem w Grecji. Prowadzi Sasha Selenkova, mistrzyni świata w gimnastyce powietrznej. W programie dynamika, zrzuty i stretching, a także rejs, wycieczki i sesja zdjęciowa. Dwie grupy: początkująca i zaawansowana, ale w obu trzeba umieć się wspinać i odwracać. Cena 1950 € obejmuje nocleg i posiłki, bez przelotu.'),
  ('Aerial Cruise Croatia 2027 · akrobatyka na jachcie', 'camp', 'intermediate', 'all', array['silks','hammock','other']::text[], 'Aerial Cruise Croatia',
   date '2027-08-14', date '2027-08-21', 'Sukošan', null, 44.0533321, 15.3271133,
   2190, 'EUR', 'HR', 'https://www.aerialcruisecroatia.com/',
   'Tydzień na jachcie wśród chorwackich wysp i ponad 20 godzin treningu nad morzem: szarfy, hamak i siatka. Najwyżej 14 osób. Trzeba umieć pływać, wspinać się i utrzymać kilka minut w powietrzu. Cena 2190 € obejmuje miejsce w dwuosobowej kabinie, jedzenie na pokładzie i dwa warsztaty; cztery kolacje na lądzie i dojazd osobno. Na drugi termin, 21–28 sierpnia, jest lista rezerwowa.')
) as t(title, type, level, audience, disciplines, organizer, d1, d2, city, venue, lat, lng, price, currency, country, reg_url, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.date_start = t.d1 and lower(e.title) = lower(t.title))
returning title, date_start, date_end, city, price_pln, currency, status;
