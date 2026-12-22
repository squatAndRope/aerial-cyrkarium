-- Point Place Wrocław: szkolenie instruktorskie Aerial Hoop, poziom drugi (advanced), 17–18.04.2027.
-- Źródło: plakat z posta na Facebooku (Jakub Miłosek, grupa „Aerial Hoop, Pole Dance i Stretch - Polska”), 22.12.2026.
-- Dwa pozostałe szkolenia z posta (6–7.02 i 20–21.03) już są w kalendarzu.
-- Cena nieznana: na zrzucie dół plakatu jest ucięty. Prowadzący: wpisany tylko autor posta.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Szkolenie instruktorskie - AERIAL HOOP (advanced)', 'course', 'advanced', 'adults',
  array['hoop']::text[], 'Point Place Wrocław',
  date '2027-04-17', date '2027-04-18', s.city, s.name || ', ' || s.address, s.lat, s.lng, s.id,
  false, null, 'PLN', 'PL',
  null, 'https://www.instagram.com/pointplace.wroclaw/', array['Jakub Miłosek']::text[],
  'Drugi poziom szkolenia instruktorskiego Aerial Hoop w Point Place. W programie m.in. zaawansowana biomechanika, przygotowanie motoryczne i testy sprawnościowe, beaty, swingi i flare, front lever, back lever, planche i meathook oraz elbow rolls i lion rolls. Cena i zapisy na profilu organizatora.'
from auth.users u, public.studios s
where u.email = 'admin.aerialevents@cyrkarium.com'
  and s.id = 'c9f093bb-185a-42d2-841e-bd533d1bb6d3'
  and not exists (select 1 from public.events e
                  where e.date_start = date '2027-04-17' and e.studio_id = s.id);

-- kontrola: powinny być trzy szkolenia
select title, date_start, date_end, venue, price_pln
from public.events where organizer = 'Point Place Wrocław' and type = 'course' order by date_start;
