# Adding events & studios

## Content rules (Klaudia)
- No pole-dance-only events/courses. Mixed pole + aerial OK: only aerial disciplines in `disciplines`, pole mentioned in description.
- Studio email only via `studio_emails` (studio consent). `has_contact()` blocks contacts in studios/listings.
- Cancelled event: **don't delete** – set `cancelled_at = now()`, `cancel_note` (or "Odwołaj" button).

## Event checklist
1. Dupes: same city+date, same `reg_url`, same organizer/studio (`title.ilike`, `organizer.ilike`). Organizers often add their own.
2. Studio on map? (`studios?name=ilike.*…*`) → `studio_id`, venue, studio lat/lng. Else Nominatim, UA `calendar-geocode/1.0`.
3. Confirm data on organizer's site (curl + strip HTML). FB/IG via in-app browser only.
4. Several dates/levels = separate rows.

## Event SQL (published immediately, idempotent)
```sql
insert into public.events (created_by, status, title, type, level, audience, disciplines, organizer,
  date_start, date_end, city, venue, lat, lng, studio_id, is_free, price_pln, reg_deadline, reg_url, instructors, description)
select u.id, 'approved', … from auth.users u [, (values …) as t(…)]
where u.email = 'admin.aerialevents@cyrkarium.com' and not exists (select 1 from public.events e where …);
-- kontrola
select …;
```
- Abroad: `country` (ISO, default `PL`) + `currency` (default `PLN`); `price_pln` = amount in that currency. Calendar toggle W Polsce / Za granicą; hub and old ICS feeds show PL only, `abroad.ics` is separate.
- `type`: competition, workshop, course, festival, camp, meetup, show, photoshoot (NO `other`).
- `level`: all, beginner, intermediate, advanced. `audience`: all, adults, kids.
- `disciplines`: rope, silks, hoop, trapeze, straps, hammock, hair, other, mixed (`discipline` = legacy, skip).
- Description: Polish, own words, **no emails/phones**; mail signup → "Zapisy i kontakt na stronie organizatora".
- `reg_url`: strip `fbclid`/`utm_*`; Google Forms `/viewform`, not `/edit`.

## Studio SQL
- Pattern: `supabase/sql/75_mo_studio_legionowo.sql` (`verified=false`, website/IG/FB only, no contacts).
- `disciplines` + `aerial_yoga`, `pole`; `activities` ⊂ stretching, yoga, pilates, dance, acro, fitness; `kids`, `birthdays` booleans.
- Ownership: studio clicks "To moje studio" → Klaudia "Przekaż edycję" (Moje wpisy → Przejęcia). Instant `claim_studio` if account email = studio email.
