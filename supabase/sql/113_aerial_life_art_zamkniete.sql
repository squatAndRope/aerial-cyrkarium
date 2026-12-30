-- Aerial Life Art (Wrocław, Bałtycka 15/1) już nie działa: informacja od Aerial Paradise, 30.12.2026.
-- Ukrycie, nie kasowanie. Cofnięcie: status = 'approved', rejection_reason = null.
update public.studios set status = 'rejected', rejection_reason = 'Studio już nie działa (informacja od Aerial Paradise, 30.12.2026)'
where id = 'fc4a9a1d-76bd-496e-9f96-abb658c0385b' and status = 'approved'
returning name, status;
