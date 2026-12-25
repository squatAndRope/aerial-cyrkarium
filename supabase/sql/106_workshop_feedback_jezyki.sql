-- Formularz opinii (cyrkarium.com/feedback/) także po niemiecku i ukraińsku.
-- Zmienia tylko listę dozwolonych języków w workshop_feedback; opinie i uprawnienia bez zmian.
-- Kolejność: ten plik → strona. Można uruchomić ponownie.
alter table public.workshop_feedback drop constraint if exists workshop_feedback_lang_check;
alter table public.workshop_feedback add constraint workshop_feedback_lang_check check (lang in ('pl', 'en', 'de', 'uk'));

-- kontrola
select pg_get_constraintdef(oid) as jezyki from pg_constraint where conname = 'workshop_feedback_lang_check';
