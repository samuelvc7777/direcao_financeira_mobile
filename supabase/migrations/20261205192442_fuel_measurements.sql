create table public.fuel_measurements (
  id uuid not null,
  account_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  method text not null check (method in ('manual', 'gps')),
  distance_km numeric not null check (distance_km > 0 and distance_km < 'Infinity'::numeric),
  liters numeric not null check (liters > 0 and liters < 'Infinity'::numeric),
  km_per_liter numeric generated always as (distance_km / liters) stored,
  primary key (account_id, id)
);

create index fuel_measurements_account_history_idx
  on public.fuel_measurements (account_id, created_at desc, id desc);

alter table public.fuel_measurements enable row level security;
revoke all on table public.fuel_measurements from public, anon, authenticated;
grant select on table public.fuel_measurements to authenticated;
grant insert (account_id, id, method, distance_km, liters)
  on table public.fuel_measurements to authenticated;

create policy fuel_measurements_select_own on public.fuel_measurements
  for select to authenticated using (account_id = (select auth.uid()));

create policy fuel_measurements_insert_own on public.fuel_measurements
  for insert to authenticated with check (account_id = (select auth.uid()));
