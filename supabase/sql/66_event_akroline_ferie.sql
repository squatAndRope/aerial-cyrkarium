-- Ferie zimowe 2027 w AKROline Studio (KolekTYw, Gdańsk), 8–12.02.2027, dzieci 8–16 lat (z Instagrama akro_line_studio).
-- Dodane przez admina, od razu opublikowane. Uruchom raz w SQL Editorze; powtórka nie zdubluje wpisu.

insert into public.events (created_by, status, title, type, level, audience, disciplines, discipline, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, description)
select u.id, 'approved', 'Ferie zimowe 2027 w AKROline Studio · szarfy i koła dla dzieci', 'camp', 'all', 'kids',
  array['silks', 'hoop']::text[], 'mixed', 'AKROline Studio', date '2027-02-08', date '2027-02-12', 'Gdańsk',
  'AKROline Studio · KolekTYw, ul. Malarzy 86B (stocznia)', 54.3644556, 18.6443724, '08a00a86-cc9e-42a3-9a07-442b0f4c45be',
  false, null, null, 'https://www.instagram.com/akro_line_studio/',
  'Zimowe półkolonie dla dzieci i młodzieży w wieku 8–16 lat: 45 godzin opieki, w tym ponad 10 godzin zajęć w powietrzu na szarfach i kołach. Do tego taniec, muzyka oraz ninja i parkour w KolekTYw ninja na terenie stoczni.

Zapisy mailowo lub telefonicznie, dane kontaktowe w poście na Instagramie studia.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.studio_id = '08a00a86-cc9e-42a3-9a07-442b0f4c45be' and e.date_start = '2027-02-08');

-- kontrola
select title, date_start, date_end, city from public.events
 where studio_id = '08a00a86-cc9e-42a3-9a07-442b0f4c45be' and date_start = '2027-02-08';
