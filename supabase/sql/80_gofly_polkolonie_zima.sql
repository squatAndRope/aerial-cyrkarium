-- Zimowe półkolonie w GoFly Studio, Łódź: I turnus 18–22.01.2027, II turnus 25–29.01.2027 (goflystudio.pl).
-- Z raportu „Zwiad wydarzeń” 12.12.2026, sprawdzone na stronie studia: 1000 zł za turnus
-- („II turnusy: 1900 zł” = oba turnusy razem). Przypięte do studia GoFly. Bez telefonów i maili.
-- Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', t.title, 'camp', 'all', 'kids', array['silks','hoop','hammock']::text[], 'GoFly Studio',
  t.date_start, t.date_end, 'Łódź', 'GoFly Studio, ul. Starorudzka 10b', 51.7150853, 19.4384287,
  '99554ddb-05be-4fc6-a4bf-880e569eab9c'::uuid, false, 1000, null, t.reg_url, '{}'::text[], t.description
from auth.users u,
(values
  ('Zimowe półkolonie akrobatyczne w GoFly · I turnus', date '2027-01-18', date '2027-01-22',
   'https://goflystudio.pl/event/zimowe-polkolonie-akrobatyczno-gimnastyczne-i-turnus/',
   'Pięciodniowe zimowe półkolonie dla dzieci w GoFly Studio, codziennie 8:00–16:00. W programie akrobatyka, trampoliny, szarfy, koła i hamaki, taniec oraz gry i zabawy. Wyżywienie w cenie (śniadanie, obiad, podwieczorek).

1000 zł za turnus, 1900 zł za oba turnusy; zniżka 50 zł za turnus przy zapisie rodzeństwa. Drugi turnus: 25–29 stycznia 2027. Zapisy przez formularz na stronie studia.'),
  ('Zimowe półkolonie akrobatyczne w GoFly · II turnus', date '2027-01-25', date '2027-01-29',
   'https://goflystudio.pl/event/zimowe-polkolonie-gimnastyczno-akrobatyczne-ii-turnus/',
   'Drugi turnus zimowych półkolonii dla dzieci w GoFly Studio, codziennie 8:00–16:00. W programie akrobatyka, trampoliny, szarfy, koła i hamaki, taniec oraz gry i zabawy. Wyżywienie w cenie (śniadanie, obiad, podwieczorek).

1000 zł za turnus, 1900 zł za oba turnusy; zniżka 50 zł za turnus przy zapisie rodzeństwa. Pierwszy turnus: 18–22 stycznia 2027. Zapisy przez formularz na stronie studia.')
) as t(title, date_start, date_end, reg_url, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.reg_url = t.reg_url and e.date_start = t.date_start);

-- kontrola
select title, date_start, date_end, price_pln, studio_id from public.events
where reg_url like 'https://goflystudio.pl/event/zimowe-polkolonie-%';
