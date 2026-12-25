-- Nowa nazwa i aktualne strony studiów (sprawdzone na ich Facebooku 25.12.2026). Nie wysyła maili.
-- Było:
--   b7ef5052…: name 'Sekcja Akrobatyki Powietrznej', website_url null,
--              facebook_url 'https://www.facebook.com/Sekcja-Akrobatyki-Powietrznej-2337956736524623/'
--   8b8d7b62… i 5186a5a5… (White Swan, Wrocław i Siechnice): website_url 'https://www.studiotancastc.pl/' (nie działa)
--   0606da41… (Naluno): website_url null
with nowe(id, name, website_url, facebook_url) as (values
  ('b7ef5052-fcde-4ce7-8232-998fd4cf1f54'::uuid, 'Flying Stars', 'https://www.flyingstars.pl/', 'https://www.facebook.com/FlyingStarsWroclaw'),
  ('8b8d7b62-c037-436d-989e-c8d91c4d3ddd'::uuid, null, 'https://studiowhiteswan.pl/', null),
  ('5186a5a5-0837-428f-9a16-56da94231db6'::uuid, null, 'https://studiowhiteswan.pl/', null),
  ('0606da41-3cf8-4ef9-9ab6-04c8ec4a21bf'::uuid, null, 'https://naluno.pl/', null))
update public.studios s
   set name = coalesce(n.name, s.name), website_url = n.website_url, facebook_url = coalesce(n.facebook_url, s.facebook_url)
  from nowe n where s.id = n.id and s.owner_edited_at is null
returning s.name, s.city, s.status, s.website_url, s.facebook_url;
