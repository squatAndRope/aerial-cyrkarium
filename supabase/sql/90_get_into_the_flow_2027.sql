-- Obóz za granicą: Get Into The Flow – Silks & Rope Meeting, 21–24.10.2027, Oasi Sorgente (Umbria, Włochy).
-- Sprawdzone 21.12.2026 na oasisorgente.com/get-into-the-flow i w poście silks_rope_meeting na Instagramie:
--   Ninia Grisito i Roque Bisciotti, szarfy i lina, wymagane wejścia i odwrócenia;
--   warsztat 350 €, z 3 noclegami i jedzeniem 600 €.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Get Into The Flow · Silks & Rope Meeting we Włoszech', 'camp', 'intermediate', 'adults',
  array['silks','rope']::text[], 'Oasi Sorgente',
  date '2027-10-21', date '2027-10-24', 'Amelia', 'Oasi Sorgente, Montecampano',
  42.5138324, 12.4288180, null, false, 350, 'EUR', 'IT',
  null, 'https://www.oasisorgente.com/get-into-the-flow', array['Ninia Grisito','Roque Bisciotti']::text[],
  'Czterodniowy intensyw na szarfach i linie w Umbrii, od czwartku po południu do niedzieli po obiedzie. Roque Bisciotti (lina, m.in. Cirque du Soleil) prowadzi przygotowanie, dynamiczne bujania i triki łączone w sekwencję; Ninia Grisito pracuje nad przejściami i własnymi sekwencjami. Ćwiczenia dynamiczne można robić na linie albo na szarfach. Trzeba umieć wejść i odwrócić się w powietrzu. Sam warsztat 350 €, z trzema noclegami w pokoju wspólnym i wegetariańskim jedzeniem 600 €.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.date_start = date '2027-10-21' and e.organizer = 'Oasi Sorgente');

-- kontrola
select title, date_start, date_end, country, currency, price_pln
from public.events where organizer = 'Oasi Sorgente' order by date_start;
