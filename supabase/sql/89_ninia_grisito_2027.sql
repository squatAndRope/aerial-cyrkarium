-- Obóz za granicą: Ninia Grisito i Jorge Albuerne, „From Fundamentals to the Infinite”, Oasi Sorgente (Umbria, Włochy).
-- Sprawdzone 21.12.2026 na oasisorgente.com/ninia-grisito-retreat i w poście na Instagramie (niniagrisito):
--   21–28.08.2027 (strona wydarzenia i plakat; lista retreatów podaje 22–29.08 – rozbieżność u organizatora),
--   szarfy, 27,5 h zajęć, wymagane wejścia i odwrócenia; warsztat 550 €, z noclegami i jedzeniem 1220 €.
-- Bez telefonów i maili. Uruchom raz w SQL Editorze; powtórka nic nie zdubluje.

insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, currency, country,
  reg_deadline, reg_url, instructors, description)
select u.id, 'approved', 'From Fundamentals to the Infinite · obóz szarfowy z Ninią Grisito we Włoszech', 'camp', 'intermediate', 'adults',
  array['silks']::text[], 'Oasi Sorgente',
  date '2027-08-21', date '2027-08-28', 'Amelia', 'Oasi Sorgente, Montecampano',
  42.5138324, 12.4288180, null, false, 550, 'EUR', 'IT',
  null, 'https://www.oasisorgente.com/ninia-grisito-retreat', array['Ninia Grisito','Jorge Albuerne']::text[],
  'Tydzień na wsi w Umbrii: 27,5 godziny zajęć na szarfach w sześciu blokach (przejścia z hip key i french key, obroty, pętle, wspinanie na podkolanach, sekwencje i wspólne poszukiwania ruchu). Prowadzi Ninia Grisito (Grisel Salgado), gościnnie Jorge Albuerne (ShortMaltes), który wnosi obecność sceniczną i twórcze ryzyko. Trzeba umieć wejść i odwrócić się w powietrzu. Sam warsztat 550 €, z noclegiem w pokoju wspólnym, wegetariańskim wyżywieniem, wycieczką i dowozem ze stacji 1220 €. Uwaga: lista retreatów na stronie organizatora podaje 22–29 sierpnia, strona wydarzenia i plakat 21–28 sierpnia.'
from auth.users u
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e
                  where e.date_start = date '2027-08-21' and e.organizer = 'Oasi Sorgente');

-- kontrola
select title, date_start, date_end, country, currency, price_pln
from public.events where organizer = 'Oasi Sorgente' order by date_start;
