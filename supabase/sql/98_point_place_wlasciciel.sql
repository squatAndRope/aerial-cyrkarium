-- Point Place: szkolenie hoop advanced (17–18.04.2027) przypisane do konta, z którego zgłoszono studio,
-- żeby organizator sam mógł je edytować. Uruchomione 22.12.2026 przez konektor Supabase, za zgodą Klaudii.
-- Bez zmiany statusu, więc żaden mail nie wychodzi. Powtórka nic nie zmieni.
update public.events e set created_by = s.created_by
from public.studios s
where s.id = 'c9f093bb-185a-42d2-841e-bd533d1bb6d3' and e.studio_id = s.id
  and e.date_start = date '2027-04-17' and e.title = 'Szkolenie instruktorskie - AERIAL HOOP (advanced)'
  and e.created_by = (select id from auth.users where email = 'admin.aerialevents@cyrkarium.com')
returning e.title, e.date_start, e.status, e.created_by = s.created_by as konto_point_place;
