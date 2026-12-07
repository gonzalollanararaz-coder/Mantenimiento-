-- Retirar "Partes Diarios de Trabajo" (idea inicial, reemplazada por el Parte diario mecánico / pdm_*)
-- Ejecutar en Supabase → SQL Editor. Se puede re-ejecutar sin error.
-- ATENCIÓN: borra para siempre los datos de las tablas partes y parte_repuestos.
--           Si quieres un respaldo, primero exporta ambas tablas a CSV desde Table Editor.

-- 1) Tablas (primero la hija). CASCADE quita también sus políticas (incl. zz_demo_*),
--    índices, llaves foráneas y vistas que dependan de ellas.
drop table if exists public.parte_repuestos cascade;
drop table if exists public.partes cascade;

-- 2) Quitar 'partes' de las páginas asignadas a cada usuario
update public.profiles
   set paginas = array_remove(paginas, 'partes')
 where 'partes' = any(paginas);

-- 3) Verificación: las tres consultas deben devolver 0
select count(*) as tablas_restantes from information_schema.tables
 where table_schema = 'public' and table_name in ('partes','parte_repuestos');
select count(*) as usuarios_con_partes from public.profiles where 'partes' = any(paginas);
select count(*) as fotos_en_bucket_partes from storage.objects where bucket_id = 'partes';

-- 4) Fotos: Supabase no permite borrarlas por SQL. Ir a Storage → bucket "partes"
--    → seleccionar todo y borrar (Empty bucket) → luego Delete bucket.
