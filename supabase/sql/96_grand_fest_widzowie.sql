-- Grand Fest Odessa 2027: dopisanie informacji dla widzów (regulamin organizatora, sprawdzone 21.12.2026).
update public.events
set description = description || ' Widzowie: bilet 300 UAH, bez numerowanych miejsc (strefy, kto pierwszy).'
where organizer = 'Grand Fest' and date_start = '2027-01-09' and description not like '%Widzowie:%';

-- kontrola
select right(description, 120) from public.events where organizer = 'Grand Fest';
