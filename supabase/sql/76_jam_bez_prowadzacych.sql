-- Świąteczne Jam Session (ZuZu SPOT): w polu „prowadzący” był opis zamiast nazwisk
-- („Wydarzenie otwarte”, „budujemy je wspólnie…”). Jam nie ma prowadzących, więc czyścimy pole,
-- żeby nie powstały strony instruktorów o takich nazwach.
update public.events
set instructors = '{}'
where id = '3684b432-5ff0-4491-a2bf-3c4f9f7c3f61';

select id, title, instructors from public.events where id = '3684b432-5ff0-4491-a2bf-3c4f9f7c3f61';
