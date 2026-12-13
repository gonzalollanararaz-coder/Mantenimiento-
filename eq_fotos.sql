-- Fotos de equipos para la Ficha del equipo (app REPORTE y web): una por MARCA + MODELO del maestro.
-- clave = 'MARCA|MODELO' (en mayúsculas, sin tildes). foto = JPEG en base64 (máx. 900 px), mini = miniatura (200 px).
-- autor / licencia / fuente: crédito de la imagen (Wikimedia Commons, Openverse o foto propia).
-- Leen todos los usuarios con sesión; solo el administrador guarda o borra (Configuración → Fotos de equipos).
-- Se puede ejecutar varias veces sin error.

create table if not exists public.eq_fotos (
  clave           text primary key,
  marca           text,
  modelo          text,
  foto            text,
  mini            text,
  autor           text,
  licencia        text,
  fuente          text,
  actualizado     timestamptz not null default now(),
  actualizado_por text
);

alter table public.eq_fotos enable row level security;
grant select, insert, update, delete on public.eq_fotos to authenticated;

drop policy if exists eq_fotos_leer on public.eq_fotos;
create policy eq_fotos_leer on public.eq_fotos for select to authenticated using (true);

drop policy if exists eq_fotos_admin_ins on public.eq_fotos;
create policy eq_fotos_admin_ins on public.eq_fotos for insert to authenticated
  with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists eq_fotos_admin_upd on public.eq_fotos;
create policy eq_fotos_admin_upd on public.eq_fotos for update to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists eq_fotos_admin_del on public.eq_fotos;
create policy eq_fotos_admin_del on public.eq_fotos for delete to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));

-- Modo prueba: una cuenta DEMO ve las fotos pero no las cambia
create or replace function public.zz_demo_cuenta()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles p where p.id = auth.uid() and coalesce(p.demo, false));
$$;
grant execute on function public.zz_demo_cuenta() to authenticated;

drop policy if exists zz_demo_eq_fotos_ins on public.eq_fotos;
create policy zz_demo_eq_fotos_ins on public.eq_fotos
  as restrictive for insert to authenticated with check (not public.zz_demo_cuenta());
drop policy if exists zz_demo_eq_fotos_upd on public.eq_fotos;
create policy zz_demo_eq_fotos_upd on public.eq_fotos
  as restrictive for update to authenticated using (not public.zz_demo_cuenta());
drop policy if exists zz_demo_eq_fotos_del on public.eq_fotos;
create policy zz_demo_eq_fotos_del on public.eq_fotos
  as restrictive for delete to authenticated using (not public.zz_demo_cuenta());
