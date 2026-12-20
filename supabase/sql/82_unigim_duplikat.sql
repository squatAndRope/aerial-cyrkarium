-- Aerial & Gym 20.12.2026, Katowice: organizator dodał własny wpis („Aerial & Gym”, 249 zł) kilka godzin po naszym (plik 81).
-- Zostaje wpis organizatora (może go sam edytować); usuwamy nasz duplikat.
-- W wpisie organizatora dwoje prowadzących było wpisanych jako jedna osoba → rozdzielamy (strony instruktorów).

delete from public.events where id = 'c3411715-538e-4465-b441-b22d4d7325d7';

update public.events
set instructors = array['Jadwiga Krowiak', 'Patryk Rabstajn']::text[]
where id = '77f5a5b7-5c31-4c91-acfc-000f960e8a22';

-- kontrola
select title, date_start, price_pln, instructors from public.events
where city = 'Katowice' and date_start = date '2026-12-20';
