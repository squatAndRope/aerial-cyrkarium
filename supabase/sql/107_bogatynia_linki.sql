-- Pilates/Joga Padula-Wielgus Katarzyna (Bogatynia): nowa strona www i Facebook.
-- Stara strona nie działa; nowy adres jest podany na Facebooku studia. Nie wysyła maili.
-- Było: website_url = 'https://ekokawiarniabogatynia.com', facebook_url = null
update public.studios
   set website_url = 'https://holistycznaprzestrzen.pl', facebook_url = 'https://www.facebook.com/ekokawiarnia/'
 where id = 'ec5d6cf6-d4c5-45e4-9a1e-1671ceb59e31' and website_url = 'https://ekokawiarniabogatynia.com' and facebook_url is null
returning name, status, website_url, facebook_url;
