-- Ajustes generales de la web y la app (clave → valor). Primer uso: LOGO de la empresa
-- (imagen PNG en base64, "data:image/png;base64,…") que sale en el Informe PDF del reporte y en otros formatos.
-- Leen todos los usuarios con sesión; solo el administrador guarda o borra (Configuración → Logo de la empresa).
-- Se puede ejecutar varias veces sin error.

create table if not exists public.gllr_ajustes (
  clave           text primary key,
  valor           text,
  actualizado     timestamptz not null default now(),
  actualizado_por text
);

alter table public.gllr_ajustes enable row level security;
grant select, insert, update, delete on public.gllr_ajustes to authenticated;

drop policy if exists gllr_ajustes_leer on public.gllr_ajustes;
create policy gllr_ajustes_leer on public.gllr_ajustes for select to authenticated using (true);

drop policy if exists gllr_ajustes_admin_ins on public.gllr_ajustes;
create policy gllr_ajustes_admin_ins on public.gllr_ajustes for insert to authenticated
  with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists gllr_ajustes_admin_upd on public.gllr_ajustes;
create policy gllr_ajustes_admin_upd on public.gllr_ajustes for update to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists gllr_ajustes_admin_del on public.gllr_ajustes;
create policy gllr_ajustes_admin_del on public.gllr_ajustes for delete to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));

-- Modo prueba: una cuenta DEMO lee los ajustes pero no los cambia
create or replace function public.zz_demo_cuenta()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles p where p.id = auth.uid() and coalesce(p.demo, false));
$$;
grant execute on function public.zz_demo_cuenta() to authenticated;

drop policy if exists zz_demo_gllr_ajustes_ins on public.gllr_ajustes;
create policy zz_demo_gllr_ajustes_ins on public.gllr_ajustes
  as restrictive for insert to authenticated with check (not public.zz_demo_cuenta());
drop policy if exists zz_demo_gllr_ajustes_upd on public.gllr_ajustes;
create policy zz_demo_gllr_ajustes_upd on public.gllr_ajustes
  as restrictive for update to authenticated using (not public.zz_demo_cuenta());
drop policy if exists zz_demo_gllr_ajustes_del on public.gllr_ajustes;
create policy zz_demo_gllr_ajustes_del on public.gllr_ajustes
  as restrictive for delete to authenticated using (not public.zz_demo_cuenta());
