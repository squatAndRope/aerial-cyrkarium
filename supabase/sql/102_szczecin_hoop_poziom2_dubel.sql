-- Kurs instruktora aerial hoop, poziom II, Szczecin 23–24.01.2027: ukrycie naszego wpisu, bo organizator dodał własny (1f4ac54f-…).
-- Uruchomione 23.12.2026 przez konektor Supabase, za zgodą Klaudii. Cofnięcie: status = 'approved', rejection_reason = null.
update public.events set status = 'rejected', rejection_reason = 'Dubel wpisu organizatora (1f4ac54f-c2f6-470d-a220-7d29395f5787)'
where id = '1439931a-0204-423f-95d5-cb8b0e3f127b' and status = 'approved'
  and created_by = (select id from auth.users where email = 'admin.aerialevents@cyrkarium.com')
returning id, title, status, rejection_reason;
