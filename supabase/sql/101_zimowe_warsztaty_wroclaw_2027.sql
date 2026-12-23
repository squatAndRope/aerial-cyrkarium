-- Zimowe warsztaty z akrobatyką powietrzną, Akademia Akrobatyki Powietrznej, Wrocław: dwa turnusy.
-- Źródło: plakat na Instagramie akademia.powietrzna (bez numeru telefonu). Punkt na mapie z profilu studia.
-- Powtórka nic nie zmieni. Status 'approved' przy dodaniu: żaden mail nie wychodzi.
insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer, date_start, date_end,
  city, venue, lat, lng, is_free, price_pln, currency, country, reg_url, description)
select u.id, 'approved', v.title, 'camp', 'all', 'kids', array['silks'], 'Akademia Akrobatyki Powietrznej', v.d1, v.d2,
  'Wrocław', 'Akademia Akrobatyki Powietrznej, ul. Przedwiośnie 5A', 51.1612846, 17.1167448, false, 800, 'PLN', 'PL',
  'https://www.instagram.com/akademia.powietrzna/',
  'Ferie dla dzieci z akrobatyką powietrzną. W programie także akrobatyka sportowa, warsztaty kreatywne, wycieczki oraz gry i zabawy. Cena obejmuje ubezpieczenie, wejściówki na atrakcje, opiekę trenerską, obiad, podwieczorek, wodę i przekąski. Zapisy przez profil organizatora na Instagramie.'
from auth.users u cross join (values
  ('Zimowe warsztaty z akrobatyką powietrzną · I turnus', date '2027-01-18', date '2027-01-22'),
  ('Zimowe warsztaty z akrobatyką powietrzną · II turnus', date '2027-01-25', date '2027-01-29')
) as v(title, d1, d2)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.date_start = v.d1 and e.title = v.title)
returning id, title, date_start, date_end, city, status;
