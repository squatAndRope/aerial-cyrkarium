-- Wydarzenia za granicą: kraj i waluta przy wydarzeniu.
-- country  = kod kraju (PL, DE, IT…), domyślnie PL – wszystkie dotychczasowe wpisy zostają „W Polsce”.
-- currency = waluta ceny; kolumna price_pln trzyma odtąd kwotę w tej walucie (dla PL dalej złotówki).
-- Uruchom raz w SQL Editorze; powtórka nic nie zepsuje.

alter table public.events add column if not exists country text not null default 'PL';
alter table public.events add column if not exists currency text not null default 'PLN';

alter table public.events drop constraint if exists events_country_check;
alter table public.events add constraint events_country_check check (country ~ '^[A-Z]{2}$');

alter table public.events drop constraint if exists events_currency_check;
alter table public.events add constraint events_currency_check
  check (currency in ('PLN', 'EUR', 'GBP', 'CHF', 'CZK', 'HUF', 'SEK', 'NOK', 'DKK', 'UAH', 'USD'));

comment on column public.events.country is 'Kod kraju ISO (PL, DE, IT…). PL = W Polsce, reszta = Za granicą.';
comment on column public.events.currency is 'Waluta ceny z kolumny price_pln (historyczna nazwa).';

create index if not exists events_country_idx on public.events (country);

-- kontrola: wszystkie obecne wydarzenia powinny mieć PL / PLN
select country, currency, count(*) from public.events group by 1, 2;
