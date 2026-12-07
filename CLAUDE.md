# CLAUDE.md · aerial.cyrkarium.com

Krótka ściąga dla Claude'a, żeby nie odkrywać wszystkiego od nowa. Szczegóły są w `readme.md` i nagłówkach plików SQL.

Ogólne zasady (język, pytanie przed pushem, hasła, prywatność) są w globalnym `~/.claude/CLAUDE.md`. Tu: push na `main` = publikacja na żywo (Hostinger).

## Repo i wdrożenie
- `~/Desktop/aerial-cyrkarium` (GitHub squatAndRope/aerial-cyrkarium). Kalendarz to folder `calendar/` (nie repo aerial-events).
- Po zmianie JS/CSS podbij `?v=` w `index.html` lub `calendar/index.html`.
- Push: `git -c http.postBuffer=157286400 push`.
- GitHub Action `.github/workflows/pages.yml` (co 6 h i po pushu) uruchamia `tools/sitemap.py`, `tools/prerender.py` (p/studios, p/events, p/og), `tools/ics.py` (p/ics, kalendarz do subskrypcji) i sam commituje. Ręcznie nie trzeba.
- Sprawdzenie po pushu: `curl -s https://aerial.cyrkarium.com/calendar/ | grep -o 'app.js?v=[0-9]*'` (deploy trwa ok. 20–60 s). Status Action: `curl -s "https://api.github.com/repos/squatAndRope/aerial-cyrkarium/actions/runs?per_page=2"`.
- Podgląd lokalny: `python3 -m http.server 8765` w katalogu repo; hub ma tryb `?demo=1` (udaje adminkę, nic nie zapisuje). Kalendarz nie ma demo.
- Adresy: `/studios/<slug>`, `/board/…`, `/makers/…`, `/account/`, wydarzenie `/calendar/?e=<slug-tytułu>-<id8>`, subskrypcja `/calendar/feed/<plik>.ics`.

## Supabase (projekt ggggimsfdusczeorobpm, wspólny z kalendarzem)
- Odczyt do weryfikacji (klucz publiczny):
  `curl -s -G "https://ggggimsfdusczeorobpm.supabase.co/rest/v1/events" --data-urlencode "select=..." --data-urlencode "<kolumna>=eq.<wartość>" -H "apikey: sb_publishable_4n51q63NUKKytiPWOX-UJg_ijE64Euu"`
- Zapisy robi Klaudia: ja piszę `supabase/sql/NN_opis.sql` (kolejny numer, `ls supabase/sql | tail`), ona uruchamia w SQL Editorze i odpisuje „Uruchomione”, potem weryfikuję przez REST.
- Nowe tabele potrzebują jawnych GRANT (authenticated, a dla funkcji maili także service_role).
- Strażniki `studios_guard`/`events_guard` przepuszczają SQL Editor; w funkcjach RPC zmiany autora/statusu idą przez flagi `aerial.claim` / `aerial.cancel`.
- Edge Function `aerial-notify` (maile huba) Klaudia wkleja ręcznie w dashboardzie; kalendarz ma osobną `notify` (reaguje tylko na zmianę statusu).

## Dodawanie wydarzeń (najczęstsze zadanie)
1. Sprawdź duble w bazie: po mieście+dacie, po `reg_url`, po organizatorze/studiu (`title.ilike`, `organizer.ilike`). Organizatorzy często dodają swoje wydarzenia sami.
2. Sprawdź studio na mapie (`studios?name=ilike.*…*`) → `studio_id`, venue, lat/lng studia. Inaczej geokoduj Nominatim z UA `calendar-geocode/1.0`.
3. Dane potwierdź na stronie organizatora (curl + strip HTML). Facebook/Instagram tylko przez przeglądarkę w aplikacji; nie obchodź blokad (bez podszywania się pod crawlery).
4. Wzór SQL (od razu opublikowane, idempotentny):
   ```sql
   insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
     date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
   select u.id, 'approved', ... from auth.users u [, (values ...) as t(...)]
   where u.email = 'admin.aerialevents@cyrkarium.com' and not exists (select 1 from public.events e where ...);
   -- kontrola
   select ...;
   ```
   - `type`: competition, workshop, course, festival, camp, meetup, show, photoshoot (NIE ma `other`).
   - `level`: all, beginner, intermediate, advanced. `audience`: all, adults, kids.
   - `disciplines`: rope, silks, hoop, trapeze, straps, hammock, hair, other, mixed (`discipline` to stare pole, pomijaj).
   - Opis po polsku, własnymi słowami, **bez e-maili i telefonów**; zapisy mailowe → „Zapisy i kontakt na stronie organizatora”.
   - `reg_url` bez `fbclid`/`utm_*`; formularz Google `/viewform`, nie `/edit`.
   - Kilka terminów/poziomów = osobne wpisy.
5. Odwołane wydarzenie: **nie usuwaj**, ustaw `cancelled_at = now()` i `cancel_note` (albo przycisk „Odwołaj” w panelu).

## Zasady treści (decyzje Klaudii, oprócz globalnych)
- Bez wydarzeń i kursów tylko z pole dance; mieszane pole + aerial OK (w kalendarzu tylko dyscypliny aerial, pole w opisie).
- E-mail studia tylko przez `studio_emails` (zgoda studia). `has_contact()` blokuje kontakty w studiach/ogłoszeniach.

## Studia
- Nowe studio: insert jak w `49_studio_space_gym_aerial.sql` (`verified=false`, tylko strona/IG/FB, bez kontaktów). `activities` ⊂ stretching, yoga, pilates, dance, acro, fitness; `disciplines` jak wyżej plus `aerial_yoga`, `pole`.
- Przejęcie profilu: studio klika „To moje studio” → Klaudia „Przekaż edycję” w Moje wpisy → Przejęcia (SQL 73). Natychmiastowe `claim_studio` działa, gdy e-mail konta = e-mail studia.

## Inne
- Cotygodniowy raport wydarzeń: zadanie w chmurze „Zwiad wydarzeń aerial” (soboty 7:55). Instrukcji nie zmieniaj przez API (konfiguracja ~190 KB) – daj Klaudii tekst do wklejenia.
