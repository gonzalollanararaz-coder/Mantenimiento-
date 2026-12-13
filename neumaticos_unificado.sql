-- Neumáticos: maestro unificado (13/12/2026, Excel «Maestro_de_Neumaticos» revisado por Gonzalo).
-- Quedan 3 entradas en Datos maestros → Neumáticos:
--   1. Llantas por modelo de equipo  → pdm_neu_equipo (por tipo, marca y modelo del equipo; posición, medida opción 1 y 2,
--      cantidad, torque, cocada de retiro y presión estándar). Ya no lleva código de equipo ni Cód. SAP de la llanta.
--   2. Marcas, modelos y precios por medida → neu_param_marca (medida, marca, modelo, precio, cocada nueva). Sin «h/mm».
--   3. Parámetros generales → neu_parametros (+ tolerancia de presión ± psi).
-- Las listas antiguas (Medidas, Presiones recomendadas, Modelos de llanta, Marcas de llanta de la app) ya no se usan:
-- sus tablas no se borran.
-- La carga del Excel se hace solo la primera vez (mientras la tabla no tenga la columna nueva): luego respeta lo editado.
-- Se puede ejecutar varias veces sin error.

-- ── 1. Llantas por modelo de equipo ──
do $$
begin
  if not exists (select 1 from information_schema.columns
                 where table_schema = 'public' and table_name = 'pdm_neu_equipo' and column_name = 'posicion') then
    alter table public.pdm_neu_equipo add column posicion text;
    alter table public.pdm_neu_equipo add column if not exists medida2   text;
    alter table public.pdm_neu_equipo add column if not exists torque    numeric;
    alter table public.pdm_neu_equipo add column if not exists retiro_mm numeric;
    alter table public.pdm_neu_equipo add column if not exists presion   numeric;
    alter table public.pdm_neu_equipo drop column if exists equipo;
    alter table public.pdm_neu_equipo drop column if exists cod_sap;
    alter table public.pdm_neu_equipo drop column if exists descripcion;
    delete from public.pdm_neu_equipo;
    insert into public.pdm_neu_equipo (tipo_equipo, marca, modelo, posicion, medida, medida2, cant, um, torque, retiro_mm, presion, orden) values
      ('AUTOHORMIGONERA',     'CARMIX',        '5.5XL',                'TODAS',       '18-19.5',     null,       4,  'UND', 300,  null, null, 10),
      ('CARGADOR FRONTAL',    'CATERPILLAR',   '966',                  'TODAS',       '23.5R25',     null,       4,  'UND', null, null, null, 20),
      ('MOTONIVELADORA',      'CATERPILLAR',   '140K',                 'TODAS',       '14.00-24',    null,       4,  'UND', null, null, null, 30),
      ('RETROEXCAVADORA',     'CATERPILLAR',   '420',                  'DELANTERAS',  '12.5/80-18',  null,       2,  'UND', 500,  null, null, 40),
      ('RETROEXCAVADORA',     'CATERPILLAR',   '420',                  'POSTERIORES', '19.5L24',     null,       2,  'UND', 500,  null, null, 50),
      ('RETROEXCAVADORA',     'KOMATSU',       'WB93R-5E0',            'DELANTERAS',  '12.5/80-18',  null,       2,  'UND', 500,  null, null, 60),
      ('RETROEXCAVADORA',     'KOMATSU',       'WB93R-5E0',            'POSTERIORES', '16.9-28',     null,       2,  'UND', 500,  null, null, 70),
      ('RODILLO VIBRATORIO',  'BOMAG',         'BW220-D5',             'POSTERIORES', '23.1X26',     null,       2,  'UND', 680,  null, null, 80),
      ('CAMION GRUA',         'VOLVO',         'FMX8X4 R',             'TODAS',       '325/95R24',   null,       12, 'UND', 680,  5,    null, 90),
      ('CAMION DOBLE CABINA', 'HINO',          'DUTRO 616',            'TODAS',       '7.00R16',     null,       6,  'UND', null, 5,    null, 100),
      ('CAMIÓN LUBRICADOR',   'HINO',          'DUTRO 816',            'TODAS',       '215/75R17.5', null,       6,  'UND', null, 5,    null, 110),
      ('CAMION CISTERNA',     'VOLVO',         'VM 6X4 R',             'TODAS',       '12R22.5',     '12.00R24', 8,  'UND', 680,  5,    null, 120),
      ('CAMION CISTERNA',     'FAW',           'CA3256',               'TODAS',       '12.00R20',    null,       8,  'UND', null, 5,    null, 130),
      ('CAMION VOLQUETE',     'SCANIA',        'G 540 B8x4',           'TODAS',       '325/95R24',   '12.00R24', 12, 'UND', null, 6,    null, 140),
      ('CAMION VOLQUETE',     'FAW',           'CA3256',               'TODAS',       '12.00R20',    null,       12, 'UND', null, 6,    null, 150),
      ('CAMIONETA PICK UP',   'TOYOTA',        'HILUX 4x4 D/C 1GD M/', 'TODAS',       '265/65R17',   null,       4,  'UND', 105,  5,    null, 160),
      ('MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 514CDI/C432', 'TODAS',       '205R16C',     null,       6,  'UND', 180,  5,    null, 170);
  end if;
end $$;
alter table public.pdm_neu_equipo add column if not exists medida2   text;
alter table public.pdm_neu_equipo add column if not exists torque    numeric;
alter table public.pdm_neu_equipo add column if not exists retiro_mm numeric;
alter table public.pdm_neu_equipo add column if not exists presion   numeric;
alter table public.pdm_neu_equipo drop column if exists equipo;
alter table public.pdm_neu_equipo drop column if exists cod_sap;
alter table public.pdm_neu_equipo drop column if exists descripcion;

-- ── 2. Marcas, modelos y precios por medida ──
create table if not exists public.neu_param_marca (
  id           bigint generated always as identity primary key,
  marca        text,
  medida       text,
  precio       numeric,
  cocada_nueva numeric
);
do $$
declare c record;
begin
  if not exists (select 1 from information_schema.columns
                 where table_schema = 'public' and table_name = 'neu_param_marca' and column_name = 'modelo') then
    alter table public.neu_param_marca add column modelo text;
    -- una misma marca puede tener varias medidas y modelos: se quitan las restricciones de valor único (salvo la clave)
    for c in select conname from pg_constraint
             where conrelid = 'public.neu_param_marca'::regclass and contype = 'u' loop
      execute format('alter table public.neu_param_marca drop constraint %I', c.conname);
    end loop;
    for c in select i.relname from pg_index x join pg_class i on i.oid = x.indexrelid
             where x.indrelid = 'public.neu_param_marca'::regclass and x.indisunique and not x.indisprimary loop
      execute format('drop index if exists public.%I', c.relname);
    end loop;
    delete from public.neu_param_marca;
    insert into public.neu_param_marca (medida, marca, modelo, precio, cocada_nueva) values
      ('12.00R24',   'AEOLUS',      null,                 null,  null),
      ('12.00R24',   'BKT',         null,                 null,  null),
      ('325/95R24',  'BRIDGESTONE', null,                 null,  null),
      ('12.5/80-18', 'GALAXY',      'HULK L5',            345,   40),
      ('19.5L24',    'GALAXY',      'JUMBO HULK L4',      795,   null),
      ('12.5/80-18', 'GOODYEAR',    'SGL I-3',            397.5, null),
      ('19.5L24',    'GOODYEAR',    'IT525 R-4',          958.5, null),
      ('205R16C',    'GOODYEAR',    'WORKHORSE AT',       115,   null),
      ('265/65R17',  'GOODYEAR',    'WRANGLER WORKHORSE', 135,   null),
      ('265/65R17',  'GOODYEAR',    'WRANGLER DURATRAC',  140,   null),
      ('325/95R24',  'GOODYEAR',    null,                 530,   null),
      ('265/65R17',  'KUMHO',       'ROAD VENTURE AT52',  122.5, null),
      ('325/95R24',  'MICHELIN',    null,                 687,   null),
      ('325/95R24',  'PIRELLI',     'TQ01',               570,   30),
      ('325/95R24',  'PIRELLI',     'FG88',               525,   null),
      ('12.00R24',   'TECHKING',    'ETOT POST OFF',      405,   null),
      ('12.00R24',   'TECHKING',    'ETOT III POST OFF',  415,   null),
      ('325/95R24',  'TECHKING',    null,                 403,   null),
      ('325/95R24',  'TRIANGLE',    null,                 390,   null),
      ('325/95R24',  'WESTLAKE',    'CM772 MIX',          350.5, null);
  end if;
end $$;
alter table public.neu_param_marca drop column if exists hmm_ref;
grant select, insert, update, delete on public.neu_param_marca to authenticated;
-- la app agrega sola una marca o modelo nuevo que escribe el llantero (con OTRO), siempre sin precio ni cocada
drop policy if exists neu_param_marca_app_ins on public.neu_param_marca;
create policy neu_param_marca_app_ins on public.neu_param_marca for insert to authenticated
  with check (precio is null and cocada_nueva is null);

-- ── 3. Parámetros generales: tolerancia de presión (± psi) sobre la presión estándar del modelo ──
create table if not exists public.neu_parametros (
  id             int primary key,
  retiro_mm_def  numeric,
  dias_rojo      numeric,
  dias_amarillo  numeric,
  dif_duales_mm  numeric,
  presion_activa boolean default false
);
alter table public.neu_parametros add column if not exists presion_tol numeric;
update public.neu_parametros set presion_tol = 5 where id = 1 and presion_tol is null;

-- ── protección del MODO PRUEBA (cuentas DEMO: leen, no escriben) ──
create or replace function public.zz_demo_cuenta()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles p where p.id = auth.uid() and coalesce(p.demo, false));
$$;
grant execute on function public.zz_demo_cuenta() to authenticated;
drop policy if exists zz_demo_neu_param_marca_ins on public.neu_param_marca;
create policy zz_demo_neu_param_marca_ins on public.neu_param_marca as restrictive for insert to authenticated with check (not public.zz_demo_cuenta());
drop policy if exists zz_demo_neu_param_marca_upd on public.neu_param_marca;
create policy zz_demo_neu_param_marca_upd on public.neu_param_marca as restrictive for update to authenticated using (not public.zz_demo_cuenta());
drop policy if exists zz_demo_neu_param_marca_del on public.neu_param_marca;
create policy zz_demo_neu_param_marca_del on public.neu_param_marca as restrictive for delete to authenticated using (not public.zz_demo_cuenta());

-- Revisión:
-- select tipo_equipo, modelo, posicion, medida, medida2, cant, torque, retiro_mm from public.pdm_neu_equipo order by orden;
-- select medida, marca, modelo, precio, cocada_nueva from public.neu_param_marca order by medida, marca, modelo;
