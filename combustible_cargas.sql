-- Historial de cargas del reporte de combustible (botón ⛽ de la pestaña Equipos).
-- Una fila por cada carga; la pestaña Combustible muestra la última y el historial.
-- Se puede ejecutar varias veces sin error.
-- Después de ejecutarlo, vuelve a ejecutar pdm_modo_prueba.sql (protege la tabla del modo prueba).

create table if not exists public.combustible_cargas (
  id            bigint generated always as identity primary key,
  creado        timestamptz not null default now(),
  cargado_por   text,
  usuario       uuid default auth.uid(),
  archivo       text,
  desde         date,
  hasta         date,
  filas         integer,
  equipos       integer,
  nuevos        integer,
  corregidos    integer,
  ya_existian   integer,
  repetidos     integer,
  errores       integer,
  galones_nuevos numeric
);
create index if not exists combustible_cargas_creado on public.combustible_cargas (creado desc);

alter table public.combustible_cargas enable row level security;

drop policy if exists comb_cargas_leer on public.combustible_cargas;
create policy comb_cargas_leer on public.combustible_cargas
  for select to authenticated using (true);

drop policy if exists comb_cargas_insertar on public.combustible_cargas;
create policy comb_cargas_insertar on public.combustible_cargas
  for insert to authenticated with check (true);

drop policy if exists comb_cargas_borrar on public.combustible_cargas;
create policy comb_cargas_borrar on public.combustible_cargas
  for delete to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));

grant select, insert, update, delete on public.combustible_cargas to authenticated;
