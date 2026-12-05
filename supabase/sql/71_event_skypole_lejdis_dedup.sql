-- 1) Świąteczne warsztaty w Skypole Aerial Studio, Pszczółki, 19.12.2026 (z Instagrama).
--    Choreografia na kole + nagrywki, 19:00–20:30, 90 zł. Dodane przez admina, od razu opublikowane.
-- 2) Studio dostaje link do Instagrama.
-- 3) Lejdis dodało sesję mikołajkową samo (z ceną i zapisami) – usuwamy nasz dubel.
-- Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, discipline, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, description)
select u.id, 'approved', 'Świąteczne warsztaty w Skypole Aerial Studio', 'workshop', 'all', 'all',
  array['hoop']::text[], 'hoop', 'Skypole Dance Studio', date '2026-12-19', date '2026-12-19', 'Pszczółki',
  'Skypole Aerial Studio, ul. Sportowa 57', 54.1723418, 18.6754957, 'ea51c156-f765-45d1-a2a7-bd39ea05b0d8',
  false, 90, null, 'https://www.instagram.com/skypole.dance.studio/',
  'Świąteczne warsztaty z choreografii na kole (aerial hoop) połączone z nagrywkami. 19 grudnia, 19:00–20:30.

Cena: 90 zł. Zapisy przez Instagram studia.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.studio_id = 'ea51c156-f765-45d1-a2a7-bd39ea05b0d8' and e.date_start = date '2026-12-19');

update public.studios set instagram_url = 'https://www.instagram.com/skypole.dance.studio/'
where id = 'ea51c156-f765-45d1-a2a7-bd39ea05b0d8' and instagram_url is null;

delete from public.events where id = '6b7484af-c96e-44bf-b82d-873cccdc4954';

-- kontrola
select title, date_start, city, price_pln from public.events
where studio_id = 'ea51c156-f765-45d1-a2a7-bd39ea05b0d8' or (city = 'Łódź' and date_start = date '2026-12-19');
