-- Wydarzenie za granicą: Aerial Straps Meet, Circus Factory, Cork (Irlandia), 8–10.01.2027.
-- Sprawdzone 21.12.2026 na circusfactorycork.com/event/aerial-straps-workshop/:
--   piątek wieczorem wspólny trening, sobota i niedziela warsztaty; Aisling Ní Cheallaigh i Amelia Thornton;
--   średniozaawansowani na pasach albo zawodowcy z innego sprzętu, 18+; cały weekend 120 €.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'Aerial Straps Meet w Cork', 'meetup', 'intermediate', 'adults',
  array['straps']::text[], 'Circus Factory',
  date '2027-01-08', date '2027-01-10', 'Cork', 'Circus Factory, Centre Park Road',
  51.8973455, -8.4559213, null, false, 120, 'EUR', 'IE',
  null, 'https://circusfactorycork.com/event/aerial-straps-workshop/', array['Aisling Ní Cheallaigh','Amelia Thornton']::text[],
  'Weekend dla osób trenujących na pasach. W piątek wieczorem wspólny trening, w sobotę i niedzielę warsztaty z Aisling Ní Cheallaigh i Amelią Thornton. Dla średniozaawansowanych na pasach albo zawodowców z innego sprzętu powietrznego: trzeba umieć odwrócić się na dwóch rękach w obrocie i zrobić co najmniej jedno podciągnięcie. Od 18 lat. Cały weekend 120 €, możliwe raty.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.date_start = date '2027-01-08' and e.organizer = 'Circus Factory');

-- kontrola
select title, date_start, date_end, city, country, currency, price_pln
from public.events where organizer = 'Circus Factory';
