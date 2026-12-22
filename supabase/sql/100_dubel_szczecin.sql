-- Aerial Hoop Intensive, Szczecin 10.01.2027: ukrycie naszego wpisu, bo organizator dodał własny (435c6068-…).
-- Uruchomione 22.12.2026 przez konektor Supabase, za zgodą Klaudii. Cofnięcie: status = 'approved', rejection_reason = null.
update public.events set status = 'rejected', rejection_reason = 'Dubel wpisu organizatora (435c6068-9c90-4f5e-a70a-1596d6bdc0d2)'
where id = '85401ddb-b9e2-4785-8d1a-9a0b7e89971a' and status = 'approved'
  and created_by = (select id from auth.users where email = 'admin.aerialevents@cyrkarium.com')
returning id, title, status, rejection_reason;
