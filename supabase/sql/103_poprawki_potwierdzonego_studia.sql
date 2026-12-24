-- =====================================================================
-- Aerial · poprawki potwierdzonego studia widać od razu
--
-- Do tej pory każda poprawka właściciela cofała profil do kolejki, więc studio
-- znikało z mapy do czasu zatwierdzenia. Teraz profil zostaje na mapie, jeśli:
--   • był już opublikowany (approved),
--   • jest potwierdzony (verified), czyli właściciela sprawdził admin albo e-mail studia,
--   • poprawia go osoba, do której profil należy.
-- Nowe studia, profile niepotwierdzone, producenci i wydarzenia: bez zmian.
--
-- owner_edited_at: czas ostatniej takiej poprawki. Po nim funkcja aerial-notify wie,
-- że ma wysłać adminom maila ze zmianami. Ustawia go tylko strażnik.
--
-- Kolejność: 1) nowa wersja aerial-notify, 2) ten plik, 3) strona.
-- Cofnięcie: uruchom studios_guard z pliku 36 (kolumna może zostać).
-- =====================================================================
alter table public.studios add column if not exists owner_edited_at timestamptz;

create or replace function public.studios_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_adm boolean;
begin
  new.updated_at := now();

  if coalesce(auth.role(), '') not in ('anon', 'authenticated') then
    return new;
  end if;

  -- przejęcie profilu przez właściciela (funkcja claim_studio sprawdziła już e-mail)
  if current_setting('aerial.claim', true) = 'on' then
    return new;
  end if;

  is_adm := public.is_admin();

  if tg_op = 'INSERT' then
    new.created_at := now();
    if not is_adm then
      new.created_by       := auth.uid();
      new.status           := 'pending';
      new.verified         := false;
      new.rejection_reason := null;
      new.reviewed_at      := null;
      new.reviewed_by      := null;
      new.owner_edited_at  := null;

      -- prosty limit antyspamowy
      if (select count(*) from public.studios s
          where s.created_by = auth.uid() and s.status = 'pending') >= 5 then
        raise exception using
          message = 'Masz już 5 studiów czekających na akceptację. / You already have 5 studios waiting for review.',
          errcode = 'P0001';
      end if;
    end if;

  else -- UPDATE
    new.id         := old.id;
    new.created_by := old.created_by;
    new.created_at := old.created_at;
    new.owner_edited_at := old.owner_edited_at;

    if not is_adm and old.status = 'approved' and old.verified and old.created_by = auth.uid() then
      -- potwierdzone studio poprawia własny, opublikowany profil: zostaje na mapie, admin dostaje maila
      new.status           := old.status;
      new.verified         := old.verified;
      new.rejection_reason := old.rejection_reason;
      new.reviewed_at      := old.reviewed_at;
      new.reviewed_by      := old.reviewed_by;
      new.owner_edited_at  := now();
    elsif not is_adm then
      new.status           := 'pending';
      new.verified         := old.verified;
      new.rejection_reason := null;
      new.reviewed_at      := null;
      new.reviewed_by      := null;
    elsif new.status is distinct from old.status then
      new.reviewed_at := now();
      new.reviewed_by := auth.uid();
      if new.status <> 'rejected' then
        new.rejection_reason := null;
      end if;
    end if;
  end if;

  return new;
end;
$$;
