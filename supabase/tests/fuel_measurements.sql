begin;

insert into auth.users (id) values
  ('10000000-0000-0000-0000-000000000001'),
  ('10000000-0000-0000-0000-000000000002');

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);

insert into public.fuel_measurements (account_id, id, method, distance_km, liters)
values ('10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'manual', 152.4, 12.7)
on conflict (account_id, id) do nothing;

insert into public.fuel_measurements (account_id, id, method, distance_km, liters)
values ('10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'manual', 152.4, 12.7)
on conflict (account_id, id) do nothing;

do $$
begin
  if (select count(*) from public.fuel_measurements where km_per_liter = 12) <> 1 then
    raise exception 'A conta titular deve encontrar a medição com 12 km/L';
  end if;

  begin
    insert into public.fuel_measurements (account_id, id, method, distance_km, liters)
    values ('10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', 'manual', 152.4, 0);
    raise exception 'O banco aceitou litros zerados';
  exception when check_violation or division_by_zero then
    null;
  end;
end $$;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);

do $$
begin
  if exists (select 1 from public.fuel_measurements) then
    raise exception 'Outra conta conseguiu ler a medição';
  end if;

  begin
    insert into public.fuel_measurements (account_id, id, method, distance_km, liters)
    values ('10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'manual', 152.4, 12.7)
    on conflict (account_id, id) do nothing;
    raise exception 'Outra conta conseguiu inserir em nome da conta titular';
  exception when insufficient_privilege then
    null;
  end;
end $$;

set local role anon;

do $$
begin
  begin
    perform 1 from public.fuel_measurements;
    raise exception 'A sessão anônima conseguiu consultar a tabela';
  exception when insufficient_privilege then
    null;
  end;
end $$;

rollback;
