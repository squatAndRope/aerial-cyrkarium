-- IX Artystyczny Turniej Aerialowy (Projekt Gimnastyka, Łódź): ruszyły zapisy. Uzupełnienie z ogłoszenia na Instagramie.
-- PRO to jeden dzień (22.05), BASIC dwa (12–13.06). Miejsce jak w VIII edycji. Uruchom raz w SQL Editorze.

update public.events
   set venue = 'Projekt Gimnastyka, ul. Siewna 15 (Vera Sport, I piętro)', lat = 51.7592, lng = 19.456,
       reg_url = 'https://www.projektgimnastyka.pl/artystyczny-turniej-aerialowy/',
       date_end = case when id = '43823f2b-9be4-47ae-8fbe-1146c81d267d' then date '2027-05-22' else date '2027-06-13' end,
       description = (case when id = '43823f2b-9be4-47ae-8fbe-1146c81d267d' then 'Turniej w kategorii PRO.' else 'Turniej w kategorii BASIC.' end) || ' Jeden z pierwszych turniejów w nowym systemie punktacji PFA. Poziom startu ustalany jest na podstawie karty występu: wybierasz ART albo SPORT i wpisujesz planowane figury. Punkty z trzech startów w sezonie decydują o kategorii na wrześniowych II Mistrzostwach PFA.

Mogą startować zawodnicy zrzeszeni w PFA (miejsca gwarantowane) i niezrzeszeni (w miarę wolnych miejsc).

Zapisy wyłącznie przez panel.aerialpolska.pl. Regulamin i komunikat organizacyjny na stronie turnieju, zasady oceniania na aerialpolska.pl/dokumenty.'
 where id in ('43823f2b-9be4-47ae-8fbe-1146c81d267d', '509f4b10-caff-4605-aacc-1269a59787f5');

-- kontrola
select title, date_start, date_end, venue from public.events
 where id in ('43823f2b-9be4-47ae-8fbe-1146c81d267d', '509f4b10-caff-4605-aacc-1269a59787f5');
