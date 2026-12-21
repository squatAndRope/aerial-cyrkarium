-- AERIALHOLIC Rokietnica 2027: nowy termin 3–4.04.2027 (zamiast 20–21.03).
-- Sprawdzone 21.12.2026 w opisie profilu organizatora na Instagramie (poledanceholic.competition): „AERIALHOLIC 2027 - 3/4.04/2027”.
update public.events
set date_start = '2027-04-03', date_end = '2027-04-04'
where id = '724ed7f9-3479-4256-9bec-cce1e9a7901c' and date_start = '2027-03-20';

-- kontrola
select title, date_start, date_end from public.events where id = '724ed7f9-3479-4256-9bec-cce1e9a7901c';
