-- Clave temporal: obliga al usuario a crear su propia clave en su primer ingreso
-- (app REPORTE y web). Se activa sola cuando el administrador crea una cuenta o
-- le pone una "Nueva clave" desde Usuarios.
-- Ejecutar en Supabase → SQL Editor. Se puede re-ejecutar sin error.

-- 1) Marca en el perfil. Las cuentas que ya existen quedan en false (no se les pide nada).
alter table public.profiles
  add column if not exists debe_cambiar_clave boolean not null default false;

-- 2) El propio usuario quita su marca después de cambiar la clave.
--    security definer: solo toca la fila del usuario que llama (auth.uid()).
create or replace function public.pdm_clave_cambiada()
returns void
language sql
security definer
set search_path = public
as $$
  update public.profiles set debe_cambiar_clave = false where id = auth.uid();
$$;

revoke all on function public.pdm_clave_cambiada() from public, anon;
grant execute on function public.pdm_clave_cambiada() to authenticated;

-- 3) Verificación: debe mostrar la columna y la función
select column_name, data_type, column_default from information_schema.columns
 where table_schema = 'public' and table_name = 'profiles' and column_name = 'debe_cambiar_clave';
select proname from pg_proc where proname = 'pdm_clave_cambiada';
