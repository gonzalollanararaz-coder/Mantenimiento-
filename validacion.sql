-- ════════════════════════════════════════════════════════════════════════════
-- VALIDACIÓN DE REPORTES (Supervisor de equipos → Jefe de equipos)
-- Ejecutar en Supabase → SQL Editor. Se puede ejecutar varias veces sin error.
--
-- Estados (pdm_registros.val_estado):
--   NULL          = reporte anterior al sistema de validación ("Sin validación")
--   POR_VALIDAR   = el técnico lo guardó y firmó
--   OBSERVADO     = el supervisor o el jefe lo devolvió con un comentario (val_obs)
--   VALIDADO      = V°B° del supervisor (el reporte queda cerrado)
--   APROBADO      = aprobación del jefe de equipos (opcional)
-- Quién valida: profiles.valida = 'SUPERVISOR' o 'JEFE' (se marca en Usuarios); un administrador valida como SUPERVISOR.
-- La firma del validador se guarda una vez en profiles.firma.
-- ════════════════════════════════════════════════════════════════════════════

-- 1) columnas nuevas
alter table public.pdm_registros add column if not exists val_estado text;
alter table public.pdm_registros add column if not exists val_sup    jsonb;   -- {estado,nombre,codigo,fh,firma,comentario}
alter table public.pdm_registros add column if not exists val_jefe   jsonb;
alter table public.pdm_registros add column if not exists val_obs    text;    -- último motivo de observación
create index if not exists pdm_registros_val_estado on public.pdm_registros (val_estado) where val_estado is not null;

alter table public.profiles add column if not exists valida text;   -- 'SUPERVISOR' | 'JEFE' | null
alter table public.profiles add column if not exists firma  text;   -- firma dibujada ("x,y x,y|…" en 300×200)

-- 2) historial de validaciones
create table if not exists public.pdm_validaciones (
  id          bigint generated always as identity primary key,
  registro    uuid not null,
  nivel       text not null,          -- SUPERVISOR | JEFE
  accion      text not null,          -- VALIDAR | APROBAR | OBSERVAR
  comentario  text,
  usuario     uuid default auth.uid(),
  codigo      text,
  nombre      text,
  creado      timestamptz not null default now()
);
create index if not exists pdm_validaciones_registro on public.pdm_validaciones (registro, creado desc);
alter table public.pdm_validaciones enable row level security;
drop policy if exists pdm_val_leer on public.pdm_validaciones;
create policy pdm_val_leer on public.pdm_validaciones for select to authenticated using (true);
grant select on public.pdm_validaciones to authenticated;     -- se escribe solo con la función pdm_guardar_validacion

-- 3) protección: nadie cambia el estado de validación a mano (solo la función);
--    un reporte VALIDADO / APROBADO ya no lo puede reenviar el técnico (sí lo puede corregir un administrador)
create or replace function public.pdm_val_proteger()
returns trigger language plpgsql security definer set search_path = public as $$
declare es_admin boolean;
begin
  if coalesce(current_setting('pdm.val', true), '') = '1' then return new; end if;   -- cambio hecho por la función de validación
  if tg_op = 'INSERT' then
    new.val_sup := null; new.val_jefe := null; new.val_obs := null;
    new.val_estado := 'POR_VALIDAR';                       -- todo reporte nuevo entra a validación
    return new;
  end if;
  new.val_sup := old.val_sup; new.val_jefe := old.val_jefe; new.val_obs := old.val_obs;
  if new.val_estado is distinct from old.val_estado then
    select coalesce(p.rol = 'admin', false) into es_admin from public.profiles p where p.id = auth.uid();
    if new.val_estado = 'POR_VALIDAR' and old.val_estado in ('VALIDADO','APROBADO') and not coalesce(es_admin, false) then
      raise exception 'REPORTE_VALIDADO: el reporte ya fue validado y no se puede modificar';
    elsif new.val_estado = 'POR_VALIDAR' and old.val_estado = 'OBSERVADO' then
      new.val_sup := null; new.val_jefe := null;            -- corregido por el técnico: empieza un nuevo ciclo
    elsif new.val_estado is null or new.val_estado <> 'POR_VALIDAR' then
      new.val_estado := old.val_estado;                    -- no se puede validar ni observar a mano
    end if;
  end if;
  return new;
end $$;
drop trigger if exists pdm_val_proteger on public.pdm_registros;
create trigger pdm_val_proteger before insert or update on public.pdm_registros
  for each row execute function public.pdm_val_proteger();

-- 4) validar / aprobar / observar (uno o varios reportes a la vez)
create or replace function public.pdm_guardar_validacion(p_ids uuid[], p_accion text, p_comentario text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  pr record; col record; r record; v_nivel text; v_obj jsonb; v_ok int := 0; v_err jsonb := '[]'::jsonb;
  v_nombre text; v_codigo text; v_fh text; v_val text; v_acc text := upper(coalesce(p_accion, ''));
begin
  select p.rol, p.valida, p.proyectos, p.firma, p.nombre, coalesce(p.demo, false) as demo into pr
    from public.profiles p where p.id = auth.uid();
  -- el administrador valida como supervisor aunque no tenga marcado 'Valida reportes como'
  v_val := coalesce(pr.valida, case when pr.rol = 'admin' then 'SUPERVISOR' end);
  if pr is null or v_val is null then raise exception 'NO_VALIDADOR: tu usuario no está habilitado para validar reportes'; end if;
  if pr.demo then raise exception 'DEMO: las cuentas de prueba no validan reportes'; end if;
  if v_acc not in ('VALIDAR','APROBAR','OBSERVAR') then raise exception 'ACCION_INVALIDA'; end if;
  if v_acc = 'OBSERVAR' and coalesce(trim(p_comentario), '') = '' then raise exception 'FALTA_MOTIVO: escribe el motivo de la observación'; end if;
  if v_acc = 'APROBAR' and v_val <> 'JEFE' then raise exception 'SOLO_JEFE: solo el jefe de equipos aprueba'; end if;

  select c.codigo, trim(concat_ws(' ', c.nombres, c.ap_paterno, c.ap_materno)) as nom into col
    from public.pdm_colaboradores c where c.user_id = auth.uid() limit 1;
  v_codigo := coalesce(col.codigo, '');
  v_nombre := coalesce(nullif(col.nom, ''), pr.nombre, '');
  v_fh := to_char(now() at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI');
  perform set_config('pdm.val', '1', true);

  for r in select * from public.pdm_registros where id = any(p_ids) for update loop
    begin
      if coalesce(r.anulado, false) then raise exception 'anulado'; end if;
      if pr.rol <> 'admin' and r.obra is not null and not (r.obra = any(coalesce(pr.proyectos, '{}'::text[]))) then raise exception 'otra obra'; end if;
      if v_codigo <> '' and r.registrado_por = v_codigo then raise exception 'es tu propio reporte'; end if;
      -- nivel según la acción y el estado del reporte
      if v_acc = 'APROBAR' then
        if coalesce(r.val_estado, '') not in ('VALIDADO','POR_VALIDAR') then raise exception 'no está por aprobar'; end if;
        v_nivel := 'JEFE';
      elsif v_acc = 'VALIDAR' then
        if coalesce(r.val_estado, '') <> 'POR_VALIDAR' then raise exception 'no está por validar'; end if;
        v_nivel := 'SUPERVISOR';
      else -- OBSERVAR
        if r.val_estado = 'POR_VALIDAR' then v_nivel := 'SUPERVISOR';
        elsif r.val_estado = 'VALIDADO' and v_val = 'JEFE' then v_nivel := 'JEFE';
        else raise exception 'no se puede observar en este estado'; end if;
      end if;
      v_obj := jsonb_build_object('estado', case v_acc when 'VALIDAR' then 'VALIDADO' when 'APROBAR' then 'APROBADO' else 'OBSERVADO' end,
                                  'nombre', v_nombre, 'codigo', v_codigo, 'fh', v_fh, 'firma', pr.firma,
                                  'comentario', nullif(trim(coalesce(p_comentario, '')), ''));
      update public.pdm_registros set
        val_estado = case v_acc when 'VALIDAR' then 'VALIDADO' when 'APROBAR' then 'APROBADO' else 'OBSERVADO' end,
        val_sup  = case when v_nivel = 'SUPERVISOR' then v_obj else val_sup end,
        val_jefe = case when v_nivel = 'JEFE' then v_obj else val_jefe end,
        val_obs  = case when v_acc = 'OBSERVAR' then trim(p_comentario) else val_obs end
      where id = r.id;
      insert into public.pdm_validaciones (registro, nivel, accion, comentario, codigo, nombre)
        values (r.id, v_nivel, v_acc, nullif(trim(coalesce(p_comentario, '')), ''), v_codigo, v_nombre);
      v_ok := v_ok + 1;
    exception when others then
      v_err := v_err || jsonb_build_object('id', r.id, 'cod_sap', r.cod_sap, 'motivo', sqlerrm);
    end;
  end loop;
  perform set_config('pdm.val', '', true);
  return jsonb_build_object('ok', v_ok, 'errores', v_err);
end $$;
grant execute on function public.pdm_guardar_validacion(uuid[], text, text) to authenticated;

-- 5) el validador guarda su propia firma
create or replace function public.pdm_guardar_firma(p_firma text)
returns void language sql security definer set search_path = public as $$
  update public.profiles set firma = nullif(p_firma, '') where id = auth.uid() and not coalesce(demo, false);
$$;
grant execute on function public.pdm_guardar_firma(text) to authenticated;
