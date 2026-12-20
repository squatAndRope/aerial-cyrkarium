-- Świąteczna Sesja Aerialowa · Wrocław, niedziela 13.12.2026, Moje Kadry Fotografia
-- (ogłoszenie w grupie Aerial Hoop Polska; zapisy przez IG/FB Moje Kadry, nie ma strony www).
-- Miejsce, godziny i ceny nie są publiczne → pinezka w centrum Wrocławia, cena pusta.
-- Dodane przez admina, od razu opublikowane. Uruchom raz; powtórka nie zdubluje wpisu.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Świąteczna Sesja Aerialowa na kole', 'photoshoot', 'all', 'all',
  array['hoop']::text[], 'Moje Kadry Fotografia',
  date '2026-12-13', date '2026-12-13', 'Wrocław', null,
  51.1079, 17.0385, null::uuid, false, null, null, 'https://www.instagram.com/mojekadry_fotografia/', '{}'::text[],
  'Świąteczna sesja zdjęciowa na kole we Wrocławiu. Koło ozdobione jak cukrowa laska, lampki, wielki lizak i inne świąteczne dodatki. Fotografka pomaga ustawić figury i dobrać ujęcia, więc sesja jest dla każdego: i dla osób trenujących od lat, i dla zaczynających przygodę z aerial hoop.

Pakiety, ceny, godziny i miejsce: w wiadomości do Moje Kadry na Instagramie lub Facebooku.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.reg_url = 'https://www.instagram.com/mojekadry_fotografia/' and e.date_start = date '2026-12-13');

-- kontrola
select title, date_start, city, type, reg_url from public.events
where reg_url = 'https://www.instagram.com/mojekadry_fotografia/';
