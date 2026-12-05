-- =====================================================================
-- Aerial · „Odwołane” zamiast usuwania wydarzenia
--
-- Odwołane wydarzenie zostaje w kalendarzu (przekreślone, z plakietką „Odwołane”
-- i krótką notką), więc kto ma link albo zapisaną datę, zobaczy, co się stało,
-- a Google dostaje eventStatus = EventCancelled zamiast pustej strony.
--
-- Odwołać (i przywrócić) może autor wydarzenia albo admin, przyciskiem w
-- „Moich wydarzeniach” / panelu admina. Wydarzenie NIE wraca do kolejki.
--
-- Uruchom raz w SQL Editorze PRZED wypchnięciem strony. Można uruchomić ponownie.
-- =====================================================================

alter table public.events add column if not exists cancelled_at timestamptz;
alter table public.events add column if not exists cancel_note text;
alter table public.events drop constraint if exists events_cancel_note_len;
alter table public.events add constraint events_cancel_note_len check (char_length(cancel_note) <= 300);

-- strażnik wydarzeń: przepuszcza też zmianę z set_event_cancelled (flaga aerial.cancel)
create or replace function public.events_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_adm boolean;
begin
  new.updated_at := now();

  -- SQL Editor / service_role: zaufane, bez dalszych zmian
  if coalesce(auth.role(), '') not in ('anon', 'authenticated') then
    return new;
  end if;

  -- przekazanie studia (approve_studio_claim) albo odwołanie (set_event_cancelled):
  -- funkcje same sprawdziły uprawnienia, wydarzenie zostaje opublikowane
  if current_setting('aerial.claim', true) = 'on' or current_setting('aerial.cancel', true) = 'on' then
    return new;
  end if;

  is_adm := public.is_admin();

  if tg_op = 'INSERT' then
    new.created_at := now();
    if not is_adm then
      new.created_by       := auth.uid();
      new.status           := 'pending';
      new.rejection_reason := null;
      new.reviewed_at      := null;
      new.reviewed_by      := null;

      -- prosty limit antyspamowy
      if (select count(*) from public.events e
          where e.created_by = auth.uid() and e.status = 'pending') >= 10 then
        raise exception using
          message = 'Masz już 10 zgłoszeń czekających na akceptację. / You already have 10 submissions waiting for review.',
          errcode = 'P0001';
      end if;
    end if;

  else -- UPDATE
    new.id         := old.id;
    new.created_by := old.created_by;
    new.created_at := old.created_at;

    if not is_adm then
      -- każda poprawka organizatora wraca do kolejki
      new.status           := 'pending';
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

  if new.is_free then
    new.price_pln := null;
  end if;

  return new;
end;
$$;

create or replace function public.set_event_cancelled(eid uuid, cancelled boolean, note text default null)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  author uuid;
begin
  if auth.uid() is null then return 'login'; end if;
  select e.created_by into author from public.events e where e.id = eid;
  if not found then return 'missing'; end if;
  if author is distinct from auth.uid() and not public.is_admin() then return 'forbidden'; end if;
  perform set_config('aerial.cancel', 'on', true);
  update public.events
     set cancelled_at = case when cancelled then coalesce(cancelled_at, now()) end,
         cancel_note  = case when cancelled then nullif(left(trim(coalesce(note, '')), 300), '') end
   where id = eid;
  perform set_config('aerial.cancel', 'off', true);
  return 'ok';
end;
$$;
revoke all on function public.set_event_cancelled(uuid, boolean, text) from public;
grant execute on function public.set_event_cancelled(uuid, boolean, text) to authenticated;

-- kontrola
select column_name from information_schema.columns
 where table_schema = 'public' and table_name = 'events' and column_name in ('cancelled_at', 'cancel_note');
