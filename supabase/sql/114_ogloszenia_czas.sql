-- Ogłoszenia: autor wybiera, jak długo ogłoszenie wisi (30, 60, 90, 180 dni albo na stałe).
-- duration_days = null znaczy „na stałe” (expires_at dostaje wtedy datę 2999-12-31,
-- więc zasady odczytu, wiadomości i nocne sprzątanie działają bez zmian).
-- Zmiana samego czasu przy ogłoszeniu, które już było zatwierdzone, nie wraca do moderacji.
begin;

alter table public.listings add column if not exists duration_days smallint default 60;
alter table public.listings drop constraint if exists listings_duration_check;
alter table public.listings add constraint listings_duration_check
  check (duration_days is null or duration_days in (30, 60, 90, 180));

create or replace function public.listing_expiry(days smallint)
returns timestamptz language sql stable set search_path = '' as $$
  select case when days is null then timestamptz '2999-12-31 00:00:00+00'
              else now() + make_interval(days => days::integer) end;
$$;

create or replace function public.listings_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_adm boolean;
  skip constant text[] := array['duration_days', 'expires_at', 'updated_at'];
begin
  new.updated_at := now();

  if coalesce(auth.role(), '') not in ('anon', 'authenticated') then
    return new;
  end if;

  is_adm := public.is_admin();

  if tg_op = 'INSERT' then
    new.created_at := now();
    new.expires_at := public.listing_expiry(new.duration_days);
    if not is_adm then
      new.created_by       := auth.uid();
      new.status           := 'pending';
      new.rejection_reason := null;
      new.reviewed_at      := null;
      new.reviewed_by      := null;

      if (select count(*) from public.listings l
          where l.created_by = auth.uid()
            and (l.status = 'pending' or (l.status = 'approved' and l.expires_at > now()))) >= 5 then
        raise exception using
          message = 'Masz już 5 aktywnych ogłoszeń. Zamknij któreś, żeby dodać nowe. / You already have 5 active listings. Close one to add another.',
          errcode = 'P0001';
      end if;
    end if;

  else -- UPDATE
    new.id         := old.id;
    new.created_by := old.created_by;
    new.created_at := old.created_at;
    new.expires_at := old.expires_at;

    if not is_adm and new.status = 'closed' then
      -- zamknięcie: zostawiamy resztę bez zmian
      new := old;
      new.status := 'closed';
      new.updated_at := now();
    elsif old.status = 'approved' and to_jsonb(new) - skip = to_jsonb(old) - skip then
      -- zmienia się tylko czas: treść była już sprawdzona, więc bez moderacji
      new.expires_at := public.listing_expiry(new.duration_days);
    elsif not is_adm then
      new.status           := 'pending';
      new.rejection_reason := null;
      new.reviewed_at      := null;
      new.reviewed_by      := null;
    else
      if new.status is distinct from old.status then
        new.reviewed_at := now();
        new.reviewed_by := auth.uid();
        if new.status <> 'rejected' then
          new.rejection_reason := null;
        end if;
      end if;
      -- czas liczy się od publikacji (i od nowa, gdy admin zmieni długość)
      if new.status = 'approved' and (old.status <> 'approved' or new.duration_days is distinct from old.duration_days) then
        new.expires_at := public.listing_expiry(new.duration_days);
      end if;
    end if;
  end if;

  return new;
end;
$$;

-- Cyrk Zodiak (wynajem sal, Szczecin): na stałe. Miało zniknąć 10.01.2027.
-- Cofnięcie: duration_days = 60, expires_at = '2027-01-10 12:22:17.315094+00'
update public.listings set duration_days = null, expires_at = public.listing_expiry(null)
where id = '27bb31d3-e09e-4d0c-a0b2-2b505026f8fa' and status = 'approved';

commit;

select title, status, duration_days, expires_at from public.listings;
