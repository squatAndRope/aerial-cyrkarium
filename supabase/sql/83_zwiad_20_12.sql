-- Z raportu „Zwiad wydarzeń” 20.12.2026, sprawdzone na stronach organizatorów 20.12.2026.
-- 1) II Kurs Sędziowski PFA, Poznań 16.01.2027 (aerialpolska.pl – kalendarz PFA).
-- 2) WCSG Półkolonia Zimowa, Wrocław 25–29.01.2027 (wcsg.pl; panel aerial: szarfy i koła; w dniu sprawdzenia „BRAK MIEJSC”).
--    Cena nie podana: 1199 zł z raportu nie było widać na stronie.
-- 3–4) Cyrk Zodiak, ferie 15–19.02 i 22–26.02.2027 (cyrkzodiak.pl/polkolonie), przypięte do studia Cyrk Zodiak.
-- 5) Flying Rose: Aerial Hoop Basic nie 16–17.01, tylko 30–31.01.2027 (flyingrose.pl – lista terminów) → poprawka daty.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', t.title, t.type, 'all', t.audience, t.disciplines, t.organizer,
  t.date_start, t.date_end, t.city, t.venue, t.lat, t.lng, t.studio_id, false, t.price, null, t.reg_url, '{}'::text[], t.description
from auth.users u,
(values
  ('II Kurs Sędziowski PFA', 'course', 'adults', array[]::text[], 'Polska Federacja Aerialu',
   date '2027-01-16', date '2027-01-16', 'Poznań', null, 52.4006632, 16.9197326, null::uuid, null::int,
   'https://aerialpolska.pl/',
   'Jednodniowe szkolenie dla przyszłych sędziów zawodów aerialowych: system oceniania PFA, technika i wykonanie, trudność, artyzm, potrącenia oraz praktyka sędziowania. Wieczorem egzamin praktyczny. Wybrani absolwenci mogą sędziować I Otwarte Mistrzostwa PFA (5–7 marca 2027, Łódź). Szczegóły i zapisy na stronie Polskiej Federacji Aerialu.'),
  ('Półkolonia Zimowa 2027 w WCSG · akrobatyka i aerial', 'camp', 'kids', array['silks','hoop']::text[], 'WCSG',
   date '2027-01-25', date '2027-01-29', 'Wrocław', 'Park Trampolin GOjump, ul. Jana Długosza 59-75', 51.1358662, 17.0673254, null::uuid, null::int,
   'https://wcsg.pl/formularz-zapisu/',
   'Pięciodniowe zimowe półkolonie dla dzieci w parku trampolin GOjump. Do wyboru dwa panele: akrobatyka sportowa albo aerial (szarfy i koła). Uwaga: 20 grudnia panel aerial miał już komplet miejsc. Cena i szczegóły na stronie WCSG.'),
  ('Ferie w Cyrku Zodiak · warsztaty cyrkowe, turnus I', 'camp', 'kids', array['silks','hoop','trapeze']::text[], 'Cyrk Zodiak',
   date '2027-02-15', date '2027-02-19', 'Szczecin', 'Cyrk Zodiak, ul. Jodłowa 25', 53.4307088, 14.5074919, '321ce1f0-6773-449d-822f-74a6e5ba76ee'::uuid, null::int,
   'https://www.cyrkzodiak.pl/polkolonie',
   'Zimowe półkolonie artystyczno-cyrkowe dla dzieci od 7 lat. Program tworzony codziennie z dziećmi, m.in. akrobatyka powietrzna na chustach, kole i trapezie. Zapisy na pojedyncze dni albo cały tydzień. Drugi turnus: 22–26 lutego 2027.'),
  ('Ferie w Cyrku Zodiak · warsztaty cyrkowe, turnus II', 'camp', 'kids', array['silks','hoop','trapeze']::text[], 'Cyrk Zodiak',
   date '2027-02-22', date '2027-02-26', 'Szczecin', 'Cyrk Zodiak, ul. Jodłowa 25', 53.4307088, 14.5074919, '321ce1f0-6773-449d-822f-74a6e5ba76ee'::uuid, null::int,
   'https://www.cyrkzodiak.pl/polkolonie',
   'Zimowe półkolonie artystyczno-cyrkowe dla dzieci od 7 lat. Program tworzony codziennie z dziećmi, m.in. akrobatyka powietrzna na chustach, kole i trapezie. Zapisy na pojedyncze dni albo cały tydzień. Pierwszy turnus: 15–19 lutego 2027.')
) as t(title, type, audience, disciplines, organizer, date_start, date_end, city, venue, lat, lng, studio_id, price, reg_url, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.date_start = t.date_start and lower(e.title) = lower(t.title));

-- Flying Rose: termin przesunięty z 16–17.01 na 30–31.01.2027
update public.events set date_start = '2027-01-30', date_end = '2027-01-31'
where id = '9702d99f-6414-4ce3-9784-8e1321fdb936' and date_start = '2027-01-16';

-- kontrola
select title, date_start, date_end, city, studio_id from public.events
where (date_start between '2027-01-16' and '2027-02-26')
  and (organizer in ('Polska Federacja Aerialu','WCSG','Cyrk Zodiak') or id = '9702d99f-6414-4ce3-9784-8e1321fdb936')
order by date_start;
