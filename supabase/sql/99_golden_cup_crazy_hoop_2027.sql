-- Golden Cup Poland (Wiśniowa, 9–10.01.2027) i Crazy Hoop po polsku II (Opole, 6.02.2027).
-- Źródła: Puls Podkarpacia i aerialo (Golden Cup); regulamin w opisie wydarzenia na stayhappening i aerialo (Crazy Hoop).
-- Zapisy do obu są zamknięte. Powtórka nic nie zmieni. Status 'approved' przy dodaniu: żaden mail nie wychodzi.
insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer, date_start, date_end,
  city, venue, lat, lng, is_free, price_pln, currency, country, reg_deadline, reg_url, description)
select u.id, 'approved', v.title, 'competition', 'all', 'all', v.disciplines, v.organizer, v.d1, v.d2,
  v.city, v.venue, v.lat, v.lng, false, null, 'PLN', 'PL', v.deadline, v.url, v.descr
from auth.users u cross join (values
  ('Golden Cup Poland 2027', array['hoop','silks','hammock'], 'KS Lady Fitness Myślenice i PZAF', date '2027-01-09', date '2027-01-10',
   'Wiśniowa', 'Hala Sportowa, Wiśniowa 701', 49.7874867, 20.1213473, date '2026-12-01',
   'https://zapisy.pzaf.pl/zawody/6cbe06f3-e7bf-4d54-a470-f1450cf023dd',
   'Zawody w Wiśniowej koło Myślenic: koło, szarfa i hamak. To też kwalifikacje do Mistrzostw Europy IBFF Fit Kids. Zapisy zawodników zamknięto 1 grudnia 2026.'),
  ('Crazy Hoop po polsku · II edycja', array['hoop','silks','trapeze','straps'], 'Crazy Hoop and more', date '2027-02-06', date '2027-02-06',
   'Opole', null, 50.6667, 17.9236, date '2026-11-30',
   'https://www.facebook.com/events/929838293509333',
   'Zawody aerial hoop dla dzieci, juniorów i dorosłych, solo i w duetach. Są też kategorie dla profesjonalistów na szarfie, trapezie i pasach. Bilety dla widzów na miejscu: 100 zł, ulgowy 50 zł. Zapisy zawodników zamknięto 30 listopada 2026. Adres hali poda organizator.')
) as v(title, disciplines, organizer, d1, d2, city, venue, lat, lng, deadline, url, descr)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.date_start = v.d1 and e.city = v.city)
returning title, date_start, date_end, city, status;
