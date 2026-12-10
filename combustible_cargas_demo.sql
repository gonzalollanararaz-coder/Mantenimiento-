-- Protege la tabla combustible_cargas del MODO PRUEBA (cuentas DEMO).
-- Equivale al paso "volver a ejecutar pdm_modo_prueba.sql" solo para esta tabla.
-- Una cuenta DEMO (profiles.demo = true) puede LEER el historial, pero no anotar,
-- cambiar ni borrar cargas. Se puede ejecutar varias veces sin error.

create or replace function public.zz_demo_cuenta()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles p where p.id = auth.uid() and coalesce(p.demo, false));
$$;
grant execute on function public.zz_demo_cuenta() to authenticated;

drop policy if exists zz_demo_combustible_cargas_ins on public.combustible_cargas;
create policy zz_demo_combustible_cargas_ins on public.combustible_cargas
  as restrictive for insert to authenticated with check (not public.zz_demo_cuenta());

drop policy if exists zz_demo_combustible_cargas_upd on public.combustible_cargas;
create policy zz_demo_combustible_cargas_upd on public.combustible_cargas
  as restrictive for update to authenticated using (not public.zz_demo_cuenta());

drop policy if exists zz_demo_combustible_cargas_del on public.combustible_cargas;
create policy zz_demo_combustible_cargas_del on public.combustible_cargas
  as restrictive for delete to authenticated using (not public.zz_demo_cuenta());
