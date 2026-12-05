-- AkroSPOT dodał sam swoje wydarzenie „🎄 Mikołajkowy Aerial Meeting” (6.12.2026), z pełniejszym opisem i formularzem zapisów.
-- 1. Usuwamy nasz wcześniejszy wpis o tym samym spotkaniu (dubel).
-- 2. W ich wpisie link do formularza Google kończy się na /edit (to link do edycji formularza, nie do wypełniania),
--    więc zamieniamy go na /viewform.
-- Uruchom raz w SQL Editorze.

delete from public.events where id = 'f77123a7-1652-4e15-b315-a7b7cce53ba0';

update public.events
   set reg_url = regexp_replace(reg_url, '/edit([?#].*)?$', '/viewform')
 where id = 'e5bd9e8d-1b6c-4e9a-91a1-47ee0d480f43' and reg_url ~ '/edit([?#].*)?$';

-- kontrola: zostaje jeden wpis, z linkiem /viewform
select title, date_start, reg_url from public.events
 where studio_id = 'abbae687-08f4-4de2-b695-833eeda24e3f' and date_start = '2026-12-06';
