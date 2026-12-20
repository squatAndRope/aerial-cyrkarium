-- =====================================================================
-- Zamówienia skarpetek z cyrkarium.com (zamiast Formularza Google)
--
-- • każdy (bez logowania) może złożyć zamówienie; nikt poza adminami go nie odczyta
-- • po zapisie webhook woła aerial-notify: mail do adminów (Odpowiedz = do kupującego)
--   i potwierdzenie do kupującego z kwotą, numerem konta i tytułem przelewu
-- • status zamówienia admin zmienia w Supabase: Table Editor → sock_orders
--   (new → paid → sent, albo cancelled)
-- • cena za parę jest tutaj (price_pln, domyślnie 30), żeby kwota w mailu była zawsze taka jak w bazie
--
-- Uruchom w SQL Editorze PRZED wypchnięciem strony i PRZED wgraniem nowej wersji aerial-notify
-- (kolejność: ten plik → funkcja → strona). Można uruchomić ponownie.
-- =====================================================================

-- 1. Tabela
create table if not exists public.sock_orders (
  id               uuid primary key default gen_random_uuid(),
  created_at       timestamptz not null default now(),
  name             text not null check (char_length(name) between 2 and 80),
  email            text not null check (char_length(email) <= 254 and email ~* '^[^@\s]+@[^@\s]+\.[a-z]{2,}$'),
  qty_classic      int  not null default 0 check (qty_classic between 0 and 20),
  qty_odlot        int  not null default 0 check (qty_odlot between 0 and 20),
  price_pln        int  not null default 30,
  delivery         text not null check (delivery in ('workshop', 'label', 'other')),
  delivery_details text check (char_length(delivery_details) <= 300),
  note             text check (char_length(note) <= 1000),
  lang             text check (lang in ('pl', 'en', 'de', 'uk')),
  consent          boolean not null check (consent),
  status           text not null default 'new' check (status in ('new', 'paid', 'sent', 'cancelled')),
  admin_note       text,
  constraint sock_orders_some check (qty_classic + qty_odlot >= 1)
);
create index if not exists sock_orders_created_idx on public.sock_orders (created_at desc);

-- 2. Strażnik: odwiedzający nie ustawi ceny ani statusu; hamulec na zalew zamówień (boty)
create or replace function public.sock_orders_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.created_at := now();
    if coalesce(auth.role(), '') in ('anon', 'authenticated') and not public.is_admin() then
      new.status := 'new'; new.price_pln := 30; new.admin_note := null;
      if (select count(*) from public.sock_orders o where o.created_at > now() - interval '1 hour') >= 30 then
        raise exception using message = 'Za dużo zamówień naraz. Spróbuj za chwilę.', errcode = 'P0001';
      end if;
    end if;
  else
    new.id := old.id; new.created_at := old.created_at;
  end if;
  return new;
end;
$$;
drop trigger if exists sock_orders_guard on public.sock_orders;
create trigger sock_orders_guard before insert or update on public.sock_orders
  for each row execute function public.sock_orders_guard();

-- 3. Kto co może: odwiedzający tylko dodaje, admini czytają i zmieniają
alter table public.sock_orders enable row level security;
drop policy if exists "sock_orders: insert"       on public.sock_orders;
drop policy if exists "sock_orders: admin read"   on public.sock_orders;
drop policy if exists "sock_orders: admin update" on public.sock_orders;
drop policy if exists "sock_orders: admin delete" on public.sock_orders;
create policy "sock_orders: insert"       on public.sock_orders for insert to anon, authenticated with check (status = 'new' or (select public.is_admin()));
create policy "sock_orders: admin read"   on public.sock_orders for select to authenticated using ((select public.is_admin()));
create policy "sock_orders: admin update" on public.sock_orders for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "sock_orders: admin delete" on public.sock_orders for delete to authenticated using ((select public.is_admin()));
grant insert on public.sock_orders to anon, authenticated;
grant select, update, delete on public.sock_orders to authenticated;
grant select on public.sock_orders to service_role;  -- funkcja maili aerial-notify

-- 4. Webhook do aerial-notify: kopia ustawień (adres + sekret) z webhooka na entry_reports
do $$
declare
  args text[];
begin
  select string_to_array(regexp_replace(encode(t.tgargs, 'escape'), '\\000$', ''), '\000')
    into args
    from pg_trigger t join pg_proc p on p.oid = t.tgfoid
   where t.tgrelid = 'public.entry_reports'::regclass and p.proname = 'http_request' and not t.tgisinternal
   limit 1;
  if args is null then
    raise notice 'Brak webhooka na entry_reports – załóż webhook sock_orders (INSERT) → aerial-notify ręcznie.';
    return;
  end if;
  execute 'drop trigger if exists aerial_sock_orders on public.sock_orders';
  execute format('create trigger aerial_sock_orders after insert on public.sock_orders
                  for each row execute function supabase_functions.http_request(%s)',
                 (select string_agg(quote_literal(a), ', ') from unnest(args) a));
end $$;

-- kontrola: tabela jest, webhook jest
select count(*) as zamowienia from public.sock_orders;
select tgname as webhook from pg_trigger where tgrelid = 'public.sock_orders'::regclass and not tgisinternal;
