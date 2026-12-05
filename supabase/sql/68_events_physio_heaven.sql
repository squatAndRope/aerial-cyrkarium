-- Trzy wydarzenia na kole: dwa szkolenia Pole & Physio w Szczecinie (Euforia Pole Dance) i świąteczne warsztaty w HEAVEN Kraków.
-- Dodane przez admina, od razu opublikowane. Uruchom raz w SQL Editorze; powtórka nie zdubluje wpisów.

insert into public.events (created_by, status, title, type, level, audience, disciplines, discipline, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', t.title, t.type, t.level, 'adults', array['hoop']::text[], 'hoop', t.organizer,
  t.d1, t.d2, t.city, t.venue, t.lat, t.lng, t.studio_id, false, t.price, null, t.url, t.instructors, t.description
from auth.users u,
  (values
    ('Aerial Hoop Intensive · warsztaty z Anną Fysz', 'workshop', 'intermediate', 'Pole & Physio Szkolenia',
     date '2027-01-10', date '2027-01-10', 'Szczecin', 'Euforia Pole Dance, ul. Grodzka 7', 53.4285, 14.5528,
     '89782600-6d63-4760-a9b0-252b4fcc67e6'::uuid, 800,
     'https://www.polephysioszkolenia.pl/pl/p/Aerial-hoop-intensive-warsztaty-800-zl-10.01.-Szczecin-/93',
     array['Anna Fysz']::text[],
     'Jednodniowe warsztaty na kole dla kursantów i instruktorów szukających inspiracji, niedziela 10:00–18:00:
• tricki i kombinacje: dropy, rolki, połączenia,
• shapes, czyli piękne pozycje i ciekawe figury,
• szpagaty i gięcia,
• zabawy w pasie,
• low hoop choreo.

Wymagane m.in. wejście na górną obręcz, star on the bar, open V i wymyk. Pełna lista na stronie zapisów. Cena 800 zł, przy zapisie zadatek 300 zł.'),
    ('Kurs instruktora aerial hoop · poziom II', 'course', 'advanced', 'Pole & Physio Szkolenia',
     date '2027-01-23', date '2027-01-24', 'Szczecin', 'Euforia Pole Dance, ul. Grodzka 7', 53.4285, 14.5528,
     '89782600-6d63-4760-a9b0-252b4fcc67e6'::uuid, 1500,
     'https://www.polephysioszkolenia.pl/pl/p/Kurs-instruktora-aerial-hoop-poziom-II-23-24.01.-Szczecin-1500-zl-/94',
     array['Anna Fysz']::text[],
     'Dwudniowe szkolenie teoretyczno-praktyczne dla instruktorów: jak uczyć akrobatyki na kole na wyższych poziomach zaawansowania. Prowadzi Anna Fysz (@anna_aerial_art), autorka Katalogu figur aerial hoop.

W programie: katalog figur, anatomia, prewencja urazów, technika zwisów i zaawansowanych figur na górnej obręczy, tricki, dropy i przechwyty, progresje figur siłowych, asekuracja i rotacja. Jedyny termin w pierwszym półroczu 2027. Cena 1500 zł, przy zapisie zadatek 400 zł.'),
    ('Świąteczne warsztaty aerial w HEAVEN', 'workshop', 'all', 'HEAVEN Aerial Dance Studio',
     date '2026-12-13', date '2026-12-13', 'Kraków', 'HEAVEN Aerial Dance Studio', 50.0619474, 19.9368564,
     'a96297c3-5152-4451-b542-12297c4764c5'::uuid, 160,
     'https://www.instagram.com/heaven.aerialsports/',
     array[]::text[],
     'Świąteczny dzień warsztatów: trzy bloki po 90 minut, można wybrać jeden, dwa albo wszystkie.
• 10:00–11:30 · Stretching w parach (bez koła)
• 12:00–13:30 · Aerial Hoop Duo, poziom intermediate+
• 14:15–15:45 · Aerial Hoop Spin Choreo, open: choreografia solo na kole kręcącym się

Cena za blok: 160 zł przy jednym, 150 zł przy dwóch, 140 zł przy trzech (taniej z aktywnym karnetem HEAVEN). Zapisy mailowo, adres w poście na Instagramie studia. Miejsc jest niewiele.')
  ) as t(title, type, level, organizer, d1, d2, city, venue, lat, lng, studio_id, price, url, instructors, description)
where u.email = 'admin.aerialevents@cyrkarium.com'
  and not exists (select 1 from public.events e where e.reg_url = t.url and e.date_start = t.d1);

-- kontrola
select title, date_start, date_end, city, price_pln from public.events
 where (organizer = 'Pole & Physio Szkolenia' and date_start in ('2027-01-10', '2027-01-23'))
    or (studio_id = 'a96297c3-5152-4451-b542-12297c4764c5' and date_start = '2026-12-13');
