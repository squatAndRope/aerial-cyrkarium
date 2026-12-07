-- MO Studio Treningu (Maja Opara), Legionowo – dane ze strony majaopara.pl (oferta, kontakt, aktualności).
-- 1) Studio na mapę („Dodane przez społeczność” do czasu przejęcia przez studio przyciskiem „To moje studio”).
--    Bez telefonu i e-maila: e-mail pokazujemy tylko, gdy studio samo go poda (ze zgodą).
-- 2) Kurs instruktorski Aerial Hamak & Aerial Joga 2027: dwa poziomy jako dwa wpisy, przypięte do studia.
-- Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.studios (created_by, status, verified, name, city, address, lat, lng, disciplines, activities, kids,
  birthdays, description, website_url)
select u.id, 'approved', false, 'MO Studio Treningu', 'Legionowo', 'ul. Zegrzyńska 6 lok. 4', 52.403217, 20.9490717,
  array['hammock', 'aerial_yoga', 'hoop', 'pole']::text[], array['fitness', 'dance']::text[], true, true,
  'Kameralne studio treningu Mai Opary w Legionowie: aerial hamak, aerial joga, aerial hoop i pole dance dla dorosłych, zajęcia aerial dla dzieci (hamak, koło) i urodziny w studiu, a także trening funkcjonalny i personalny. Organizator kursów instruktorskich aerial hamak i aerial jogi.',
  'https://majaopara.pl/'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.studios s where s.city = 'Legionowo' and s.name ilike 'MO Studio%');

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', t.title, 'course', t.level, 'adults', array['hammock']::text[], 'MO Studio Treningu',
  t.date_start, t.date_end, 'Legionowo', 'MO Studio Treningu, ul. Zegrzyńska 6 lok. 4', 52.403217, 20.9490717,
  (select s.id from public.studios s where s.city = 'Legionowo' and s.name ilike 'MO Studio%' limit 1),
  false, 1500, null,
  'https://majaopara.pl/kurs-instruktorski-aerial-hamak-aerial-hammock-aerial-joga-legionowo-warszawa/',
  array['Maja Opara']::text[], t.description
from auth.users u,
(values
  ('Kurs instruktorski Aerial Hamak & Aerial Joga · poziom I', 'all', date '2027-01-08', date '2027-01-10',
   'Autorski kurs instruktorski Mai Opary oparty na 8 latach nauczania dzieci, młodzieży i dorosłych. Poziom I (podstawowy): 18 godzin, ok. 80% praktyki.

W programie figury i pozycje podstawowe na hamaku, wejścia, wyjścia i przejścia, asekuracja i profilaktyka kontuzji, anatomia i biomechanika w akrobatyce powietrznej, rozgrzewka jako nauka figur, metodyka aerial jogi (wysoki i niski hamak, joga regeneracyjna) oraz praca z dziećmi. Materiały szkoleniowe ze spisem figur i certyfikat instruktora.

Poziom II (średniozaawansowany) odbywa się 15–17.01.2027. Cena: 1500 zł za poziom. Zapisy i płatność na stronie studia.'),
  ('Kurs instruktorski Aerial Hamak & Aerial Joga · poziom II', 'intermediate', date '2027-01-15', date '2027-01-17',
   'Autorski kurs instruktorski Mai Opary oparty na 8 latach nauczania dzieci, młodzieży i dorosłych. Poziom II (średniozaawansowany): 18 godzin, ok. 80% praktyki.

W programie figury średniozaawansowane na hamaku, wariacje i przejścia, progresje i regresje, tworzenie choreografii, planowanie zajęć i metodyka nauczania na różnych poziomach, anatomia i biomechanika, aerial joga oraz praca z dziećmi. Materiały szkoleniowe i certyfikat instruktora.

Poziom I (podstawowy) odbywa się 8–10.01.2027. Cena: 1500 zł za poziom. Zapisy i płatność na stronie studia.')
) as t(title, level, date_start, date_end, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.city = 'Legionowo' and e.date_start = t.date_start and e.type = 'course');

-- kontrola
select s.name, s.address, e.title, e.date_start, e.price_pln
  from public.studios s left join public.events e on e.studio_id = s.id
 where s.city = 'Legionowo';
