-- Auswertung für Recycling-Chaos (Supabase). Im SQL-Editor eines eigenen Projekts ausführen.
-- Die App darf nur Zeilen anlegen. Lesen dürfen nur Konten, die in "admins" stehen.
create table public.events (
  id bigint generated always as identity primary key,
  player uuid not null,
  at timestamptz not null default now(),
  received timestamptz not null default now(),
  name text not null check (name in ('start','tap','ad_offer','ad_done','ad_cancel','ad_free','buy_offer','buy_done','buy_test','buy_cancel','tour','world')),
  detail text not null default '' check (length(detail) <= 40),
  value numeric not null default 0 check (value between 0 and 1000),
  minute int not null default 0 check (minute between 0 and 1000000),
  world int not null default 0 check (world between 0 and 20),
  quest int not null default 0 check (quest between 0 and 1000000),
  version text not null default '' check (length(version) <= 12)
);
create index events_received on public.events (received);
alter table public.events enable row level security;
revoke all on public.events from anon, authenticated;
grant insert (player, at, name, detail, value, minute, world, quest, version) on public.events to anon;
create policy "App legt an" on public.events for insert to anon with check (at between now() - interval '30 days' and now() + interval '1 day');

create table public.admins (id uuid primary key references auth.users (id) on delete cascade);
alter table public.admins enable row level security;
revoke all on public.admins from anon, authenticated;

create function public.report(days int default 30) returns json
language plpgsql stable security definer set search_path = '' as $$
declare since timestamptz := now() - make_interval(days => least(greatest(days, 1), 400));
begin
  if not exists (select 1 from public.admins a where a.id = auth.uid()) then raise exception 'Kein Zugriff' using errcode = '42501'; end if;
  return (with e as materialized (select * from public.events where received >= since)
  select json_build_object(
    'players', (select count(distinct player) from e),
    'starts', (select count(*) from e where name = 'start'),
    'watchers', (select count(distinct player) from e where name = 'ad_done'),
    'buyers', (select count(distinct player) from e where name = 'buy_done'),
    'euro', (select coalesce(sum(value), 0) from e where name = 'buy_done'),
    'tests', (select count(*) from e where name = 'buy_test'),
    'ads', (select count(*) from e where name = 'ad_done'),
    'taps', (select coalesce(json_agg(q), '[]') from (select detail, count(*) n, count(distinct player) players from e where name = 'tap' group by detail order by n desc limit 25) q),
    'ad_places', (select coalesce(json_agg(q), '[]') from (select detail, count(*) filter (where name = 'ad_offer') offer, count(*) filter (where name = 'ad_done') done, count(*) filter (where name = 'ad_cancel') cancel from e where name in ('ad_offer', 'ad_done', 'ad_cancel') group by detail order by done desc) q),
    'products', (select coalesce(json_agg(q), '[]') from (select detail, count(*) filter (where name = 'buy_offer') offer, count(*) filter (where name = 'buy_done') done, count(*) filter (where name = 'buy_test') test, count(*) filter (where name = 'buy_cancel') cancel, coalesce(sum(value) filter (where name = 'buy_done'), 0) euro from e where name in ('buy_offer', 'buy_done', 'buy_test', 'buy_cancel') group by detail order by euro desc) q),
    'hours', (select json_agg(q order by h) from (select h, count(e.id) filter (where name = 'ad_done') ads, count(e.id) filter (where name = 'buy_done') buys from generate_series(0, 23) h left join e on extract(hour from e.at at time zone 'Europe/Berlin') = h group by h) q),
    'played', (select json_agg(q order by k) from (select k, count(e.id) filter (where name = 'ad_done') ads, count(e.id) filter (where name = 'buy_done') buys from generate_series(0, 6) k left join e on width_bucket(e.minute, array[5, 15, 30, 60, 180, 600]) = k group by k) q),
    'tour', (select coalesce(json_agg(q), '[]') from (select detail, count(distinct player) players from e where name = 'tour' group by detail order by detail) q)
  ));
end $$;
revoke all on function public.report(int) from public, anon;
grant execute on function public.report(int) to authenticated;

-- Danach: unter Authentication ein eigenes Konto anlegen und freischalten:
-- insert into public.admins select id from auth.users where email = 'DEINE-ADRESSE';
-- Alte Zeilen löschen (zum Beispiel monatlich): delete from public.events where received < now() - interval '13 months';
