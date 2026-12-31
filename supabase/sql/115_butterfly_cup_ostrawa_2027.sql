-- Butterfly Cup Ostrava 2027: trzy edycje (13.02, 15–16.05, 29.08), Ostrawa, Czechy.
-- Źródła: publiczny folder organizatorki na Dysku Google (plakat, regulamin, linki do zapisów);
-- terminy zgłoszeń 9.01 i 2.04 z jej posta w grupie Aerial Hoop Polska. Listopad pominięty: brak dokładnej daty.
-- Hala nie jest podana: punkt na mapie w centrum Ostrawy. Status 'approved' przy dodaniu: żaden mail nie wychodzi.
-- Powtórka nic nie zdubluje.
insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer, date_start, date_end,
  city, venue, lat, lng, is_free, price_pln, currency, country, reg_deadline, reg_url, description)
select u.id, 'approved', v.title, 'competition', 'all', 'all', array['hoop','silks','hammock','pole','other'], 'Butterfly Cup Ostrava', v.d1, v.d2,
  'Ostrawa', null, 49.8209, 18.2625, false, 305, 'PLN', 'CZ', v.deadline, v.url,
  'Międzynarodowe zawody w Ostrawie, blisko polskiej granicy: koło, szarfy, hamak, flying pole i freestyle (np. trapez, pasy, lina). Kategorie sport i art, solo, duety i grupy, dla dzieci i dorosłych, od debiutu po zawodowców. Wpisowe za układ: dzieci i juniorzy 305 zł, młodzież i dorośli 325 zł, duet 450 zł, grupa 540 zł. '
  || v.extra || ' Adresu hali jeszcze nie znamy, szczegóły u organizatora.'
from auth.users u cross join (values
  ('Butterfly Cup Ostrava 2027 · Winter Cup', date '2027-02-13', date '2027-02-13', date '2027-01-09',
   'https://rgform.eu/event.php?id_prop=11607', 'Zgłoszenia do 9 stycznia 2027.'),
  ('Butterfly Cup Ostrava 2027 · Spring Cup', date '2027-05-15', date '2027-05-16', date '2027-04-02',
   'https://rgform.eu/event.php?id_prop=11771', 'Zgłoszenia do 2 kwietnia 2027.'),
  ('Butterfly Cup Ostrava 2027 · Summer Cup', date '2027-08-29', date '2027-08-29', null::date,
   'https://rgform.eu/event.php?id_prop=11772', 'Termin zgłoszeń poda organizator.')
) as v(title, d1, d2, deadline, url, extra)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.date_start = v.d1 and e.city in ('Ostrawa','Ostrava'))
returning title, date_start, date_end, reg_deadline, status;
