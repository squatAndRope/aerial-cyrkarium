-- Warsztaty Aerial & Gym, nowa edycja · Katowice, 20.12.2026, 18:00–20:30 (Ewo Gim / Uni Gim).
-- Z plakatu i posta Jadwigi Krowiak na FB. Poprzednia edycja (14.11) już jest w kalendarzu.
-- Ceny w poście nie było → pole puste. Uruchom raz; powtórka nie zdubluje wpisu.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Warsztaty Aerial & Gym · szarfa od zera i dla ćwiczących', 'workshop', 'all', 'adults',
  array['silks','other']::text[], 'Uni Gim',
  date '2026-12-20', date '2026-12-20', 'Katowice', 'Sala gimnastyczna Ewo Gim (Basen Brynów), ul. Kościuszki 104',
  50.2598987, 19.0215852, null::uuid, false, null, null, 'https://unigim.pl/ewo-gim/grafik-zajec-dla-doroslych/',
  array['Jadwiga Krowiak', 'Patryk Rabstajn']::text[],
  'Nowa edycja przedświątecznych warsztatów na szarfie połączonych z przygotowaniem gimnastycznym, 18:00–20:30. Dwa poziomy: od zera dla początkujących oraz dla osób średniozaawansowanych, które już ćwiczą. Baza gimnastyczna pomaga bezpiecznie przygotować ciało do ewolucji w powietrzu.

Prowadzą Jadwiga Krowiak i Patryk Rabstajn. Zapisy i szczegóły u organizatora.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.reg_url = 'https://unigim.pl/ewo-gim/grafik-zajec-dla-doroslych/' and e.date_start = date '2026-12-20');

-- kontrola
select title, date_start, city, instructors from public.events
where reg_url = 'https://unigim.pl/ewo-gim/grafik-zajec-dla-doroslych/' order by date_start;
