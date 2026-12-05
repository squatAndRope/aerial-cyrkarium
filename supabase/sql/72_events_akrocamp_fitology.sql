-- 1) AkroCamp z Akro Fly 2027, obóz letni dla dzieci 8–17 lat, Piecki (Mazury), 26.07–5.08.2027 (akrofly.pl/akrolato).
-- 2) Szkolenie Aerial Yoga Restorative, Fitology Warszawa, 10.04.2027 (fitology.pl).
-- Dodane przez admina, od razu opublikowane. Bez maili i telefonów w opisie.
-- Uruchom raz w SQL Editorze; powtórka nie zdubluje wpisów.

insert into public.events (created_by, status, title, type, level, audience, disciplines, discipline, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, description)
select u.id, 'approved', t.title, t.type, t.level, t.audience, t.disciplines, t.discipline, t.organizer,
  t.date_start, t.date_end, t.city, t.venue, t.lat, t.lng, t.studio_id, false, t.price_pln, null, t.reg_url, t.description
from auth.users u,
(values
  ('AkroCamp z Akro Fly 2027 · obóz letni na Mazurach', 'camp', 'all', 'kids',
   array['silks','hoop','hammock','straps']::text[], 'silks', 'Klub Sportowy AKRO FLY',
   date '2027-07-26', date '2027-08-05', 'Piecki', 'Ośrodek Sport Promotion, Piecki (okolice Mrągowa)',
   53.7491786, 21.3412199, null::uuid, 3200, 'https://akrofly.pl/akrolato/',
   'Letni obóz sportowo-artystyczny na Mazurach dla dzieci i młodzieży w wieku 8–17 lat, z noclegiem w ośrodku Sport Promotion w Pieckach. W programie szarfy, koło, hamak i pasy aerial, a do tego akrobatyka, stretching, choreografia, stanie na rękach i warsztaty ze strojów i scenografii. Zapraszani są zarówno początkujący, jak i osoby już trenujące.

Wyjazd i powrót autokarem z Poznania. Cena zależy od terminu zgłoszenia: 3200 zł do 20.12.2026, potem 3300 zł, 3400 zł i 3500 zł. Zapisy przez formularz na stronie klubu.'),
  ('Szkolenie Aerial Yoga Restorative', 'course', 'all', 'adults',
   array['hammock']::text[], 'hammock', 'Fitology',
   date '2027-04-10', date '2027-04-10', 'Warszawa', 'Fitology, ul. C.K. Norwida 1',
   52.2333742, 21.0711489, 'eb382dc7-aa98-4636-95ae-12a2cc883299'::uuid, 590,
   'https://fitology.pl/kurs-instruktorski-aerial-joga-restorative/',
   'Czterogodzinne szkolenie (12:00–16:00) z regeneracyjnej jogi na nisko zawieszonym hamaku. Prowadzi Monika Łazuk-Żuk, nauczycielka aerial jogi z 10-letnim stażem. W programie praktyka, teoria (anatomia, przeciwwskazania, zasady bezpieczeństwa, metodyka zajęć grupowych i indywidualnych) oraz masaż w chuście. Każdy uczestnik dostaje manual z blisko 100 pozycjami.

Otwarte dla instruktorów jogi i aerial jogi oraz dla wszystkich, którzy chcą pracować z hamakiem. Koszt 590 zł. Szczegóły i kontakt do zapisów na stronie Fitology.')
) as t(title, type, level, audience, disciplines, discipline, organizer, date_start, date_end, city, venue,
       lat, lng, studio_id, price_pln, reg_url, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.reg_url = t.reg_url and e.date_start = t.date_start);

-- kontrola
select title, date_start, date_end, city, price_pln from public.events
where reg_url in ('https://akrofly.pl/akrolato/', 'https://fitology.pl/kurs-instruktorski-aerial-joga-restorative/');
