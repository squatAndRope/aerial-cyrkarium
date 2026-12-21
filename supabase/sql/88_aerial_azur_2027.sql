-- Obóz za granicą: Aerial Azur's Umbrian Escape, 20–27.09.2027, Amelia (Umbria, Włochy).
-- Sprawdzone 21.12.2026 na oasisorgente.com/aerial-azur-retreat:
--   szarfy (+ pasy na rozgrzewkę), prowadzi Hanne Coeckelberghs, min. rok doświadczenia,
--   1900 € (early bird 1700 € do 15.12 – już minął), w cenie wyżywienie, zajęcia, wycieczki, transfer ze stacji.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Aerial Azur''s Umbrian Escape · obóz szarfowy we Włoszech', 'camp', 'intermediate', 'adults',
  array['silks','straps']::text[], 'Oasi Sorgente',
  date '2027-09-20', date '2027-09-27', 'Amelia', 'Oasi Sorgente, Montecampano',
  42.5138324, 12.4288180, null, false, 1900, 'EUR', 'IT',
  null, 'https://www.oasisorgente.com/aerial-azur-retreat', array['Hanne Coeckelberghs']::text[],
  'Tydzień na wsi w Umbrii z ponad 20 godzinami zajęć na szarfach z Hanne Coeckelberghs. Na start rozgrzewka na pasach i podstawy dynamiki, potem dynamika na szarfach (m.in. windmille, hip rolle); można zgłosić własne triki. Wymagany co najmniej rok doświadczenia, wejścia i odwrócenia bez problemu. W cenie: noclegi w pokojach wspólnych, wyżywienie, zajęcia, wycieczki (wodospady Marmore, Carsulae, kąpiel w Le Mole di Narni) i dowóz ze stacji kolejowej. Na koniec jam z oświetleniem scenicznym i sesja zdjęciowa. Płatność: 50% zaliczki, możliwe raty.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.date_start = date '2027-09-20' and e.organizer = 'Oasi Sorgente');

-- kontrola
select title, date_start, date_end, city, country, currency, price_pln
from public.events where organizer = 'Oasi Sorgente';
