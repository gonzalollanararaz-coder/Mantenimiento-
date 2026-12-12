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
-- Quién valida: profiles.valida = 'SUPERVISOR' o 'JEFE' (se marca en Usuarios); un administrador valida como SUPERVISOR;
-- el superadministrador puede validar a nombre del supervisor y/o del jefe del proyecto (queda registrado quién lo hizo).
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

-- 4) validar / observar (uno o varios reportes a la vez)
--    Reglas (12/12/2026):
--    · SUPERVISOR: da el V°B° de supervisor; si marca p_jefe, valida también como jefe de equipos (opcional).
--    · JEFE: si el reporte está por validar, valida ambos (supervisor y jefe); si ya tiene el V°B° del supervisor,
--      solo pone el de jefe (sin borrar el del supervisor).
--    · ADMINISTRADOR: valida como supervisor (y como jefe si marca p_jefe).
--    · SUPERADMINISTRADOR: además puede validar a nombre del supervisor (p_como_sup) y/o del jefe (p_como_jefe)
--      del proyecto; queda registrado quién lo hizo ("por").
--    p_accion: VALIDAR | APROBAR (= VALIDAR como jefe) | OBSERVAR
drop function if exists public.pdm_guardar_validacion(uuid[], text, text);
alter table public.pdm_validaciones add column if not exists por text;   -- quién lo hizo cuando fue a nombre de otro
create or replace function public.pdm_guardar_validacion(p_ids uuid[], p_accion text, p_comentario text default null,
  p_jefe boolean default false, p_como_sup uuid default null, p_como_jefe uuid default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  pr record; r record; v_ok int := 0; v_err jsonb := '[]'::jsonb; v_fh text; v_val text; v_super boolean;
  v_acc text := upper(coalesce(p_accion, '')); v_jefe boolean; v_com text := nullif(trim(coalesce(p_comentario, '')), '');
  v_obra text; yo jsonb; s_id jsonb; j_id jsonb; v_sup jsonb; v_jf jsonb; v_est text; v_nivel text;
begin
  select p.id, p.rol, p.valida, p.proyectos, p.firma, p.nombre, coalesce(p.demo, false) as demo, coalesce(p.superadmin, false) as superadmin into pr
    from public.profiles p where p.id = auth.uid();
  if pr is null then raise exception 'NO_VALIDADOR: tu usuario no está habilitado para validar reportes'; end if;
  v_super := pr.superadmin;
  v_val := coalesce(pr.valida, case when pr.rol = 'admin' then 'SUPERVISOR' end);
  if v_val is null then raise exception 'NO_VALIDADOR: tu usuario no está habilitado para validar reportes'; end if;
  if pr.demo then raise exception 'DEMO: las cuentas de prueba no validan reportes'; end if;
  if v_acc = 'APROBAR' then v_acc := 'VALIDAR'; p_jefe := true; end if;
  if v_acc not in ('VALIDAR','OBSERVAR') then raise exception 'ACCION_INVALIDA'; end if;
  if v_acc = 'OBSERVAR' and v_com is null then raise exception 'FALTA_MOTIVO: escribe el motivo de la observación'; end if;
  if (p_como_sup is not null or p_como_jefe is not null) and not v_super then raise exception 'SOLO_SUPERADMIN: solo el superadministrador valida a nombre de otro'; end if;
  v_jefe := coalesce(p_jefe, false) or v_val = 'JEFE' or p_como_jefe is not null;
  v_fh := to_char(now() at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI');

  -- identidad de una persona (nombre y código de colaborador, firma de su perfil)
  yo := (select jsonb_build_object('uid', p.id, 'codigo', coalesce(c.codigo, ''), 'nombre', coalesce(nullif(trim(concat_ws(' ', c.nombres, c.ap_paterno, c.ap_materno)), ''), p.nombre, ''), 'firma', p.firma)
           from public.profiles p left join public.pdm_colaboradores c on c.user_id = p.id where p.id = auth.uid() limit 1);
  select c.obra into v_obra from public.pdm_colaboradores c where c.user_id = auth.uid() limit 1;
  s_id := yo; j_id := yo;
  if p_como_sup is not null then
    s_id := (select jsonb_build_object('uid', p.id, 'codigo', coalesce(c.codigo, ''), 'nombre', coalesce(nullif(trim(concat_ws(' ', c.nombres, c.ap_paterno, c.ap_materno)), ''), p.nombre, ''), 'firma', p.firma)
               from public.profiles p left join public.pdm_colaboradores c on c.user_id = p.id where p.id = p_como_sup and p.valida is not null limit 1);
    if s_id is null then raise exception 'COMO_INVALIDO: esa persona no valida reportes'; end if;
  end if;
  if p_como_jefe is not null then
    j_id := (select jsonb_build_object('uid', p.id, 'codigo', coalesce(c.codigo, ''), 'nombre', coalesce(nullif(trim(concat_ws(' ', c.nombres, c.ap_paterno, c.ap_materno)), ''), p.nombre, ''), 'firma', p.firma)
               from public.profiles p left join public.pdm_colaboradores c on c.user_id = p.id where p.id = p_como_jefe and p.valida = 'JEFE' limit 1);
    if j_id is null then raise exception 'COMO_INVALIDO: esa persona no es jefe de equipos'; end if;
  end if;
  perform set_config('pdm.val', '1', true);

  for r in select * from public.pdm_registros where id = any(p_ids) for update loop
    begin
      if coalesce(r.anulado, false) then raise exception 'anulado'; end if;
      -- obras: las marcadas en «Obras que ve»; sin obras marcadas, o con obra principal UDE, ve todas
      if pr.rol <> 'admin' and r.obra is not null and coalesce(array_length(pr.proyectos, 1), 0) > 0
         and not (r.obra = any(pr.proyectos)) and coalesce(v_obra, '') not in (r.obra, 'UDE') then raise exception 'otra obra (%): márcala en Usuarios → Obras que ve', r.obra; end if;
      if (yo->>'codigo') <> '' and r.registrado_por = yo->>'codigo' then raise exception 'es tu propio reporte'; end if;
      if (s_id->>'codigo') <> '' and r.registrado_por = s_id->>'codigo' and p_como_sup is not null then raise exception 'el supervisor elegido registró el reporte'; end if;
      v_sup := r.val_sup; v_jf := r.val_jefe;
      if v_acc = 'VALIDAR' then
        if r.val_estado = 'POR_VALIDAR' then
          v_sup := (s_id - 'uid') || jsonb_build_object('estado', 'VALIDADO', 'fh', v_fh, 'comentario', v_com, 'por', case when p_como_sup is not null then yo->>'codigo' end);
          if v_jefe then
            v_jf := (j_id - 'uid') || jsonb_build_object('estado', 'APROBADO', 'fh', v_fh, 'comentario', v_com, 'por', case when p_como_jefe is not null then yo->>'codigo' end);
            v_est := 'APROBADO'; v_nivel := 'SUPERVISOR+JEFE';
          else v_est := 'VALIDADO'; v_nivel := 'SUPERVISOR'; end if;
        elsif r.val_estado = 'VALIDADO' and v_jefe then
          v_jf := (j_id - 'uid') || jsonb_build_object('estado', 'APROBADO', 'fh', v_fh, 'comentario', v_com, 'por', case when p_como_jefe is not null then yo->>'codigo' end);
          v_est := 'APROBADO'; v_nivel := 'JEFE';
        elsif r.val_estado = 'VALIDADO' then raise exception 'ya tiene el V°B° del supervisor';
        else raise exception 'no está por validar'; end if;
      else -- OBSERVAR
        if r.val_estado = 'POR_VALIDAR' then
          v_sup := (yo - 'uid') || jsonb_build_object('estado', 'OBSERVADO', 'fh', v_fh, 'comentario', v_com); v_nivel := 'SUPERVISOR';
        elsif r.val_estado = 'VALIDADO' then
          v_jf := (yo - 'uid') || jsonb_build_object('estado', 'OBSERVADO', 'fh', v_fh, 'comentario', v_com); v_nivel := 'JEFE';
        else raise exception 'no se puede observar en este estado'; end if;
        v_est := 'OBSERVADO';
      end if;
      update public.pdm_registros set val_estado = v_est, val_sup = v_sup, val_jefe = v_jf,
        val_obs = case when v_acc = 'OBSERVAR' then v_com else val_obs end
      where id = r.id;
      insert into public.pdm_validaciones (registro, nivel, accion, comentario, codigo, nombre, por)
        values (r.id, v_nivel, case when v_est = 'APROBADO' then 'APROBAR' else v_acc end, v_com,
                coalesce(case when v_nivel = 'JEFE' then j_id else s_id end->>'codigo', ''), coalesce(case when v_nivel = 'JEFE' then j_id else s_id end->>'nombre', ''),
                case when p_como_sup is not null or p_como_jefe is not null then concat_ws(' · ', yo->>'codigo', yo->>'nombre') end);
      v_ok := v_ok + 1;
    exception when others then
      v_err := v_err || jsonb_build_object('id', r.id, 'cod_sap', r.cod_sap, 'motivo', sqlerrm);
    end;
  end loop;
  perform set_config('pdm.val', '', true);
  return jsonb_build_object('ok', v_ok, 'errores', v_err);
end $$;
grant execute on function public.pdm_guardar_validacion(uuid[], text, text, boolean, uuid, uuid) to authenticated;

-- 4b) validadores (para que el superadministrador elija a nombre de quién valida)
create or replace function public.pdm_validadores()
returns table (id uuid, nombre text, codigo text, valida text, proyectos text[], tiene_firma boolean)
language sql security definer set search_path = public stable as $$
  select p.id, coalesce(nullif(trim(concat_ws(' ', c.nombres, c.ap_paterno, c.ap_materno)), ''), p.nombre, ''), c.codigo, p.valida, p.proyectos, p.firma is not null
    from public.profiles p left join public.pdm_colaboradores c on c.user_id = p.id
   where p.valida is not null and coalesce(p.demo, false) = false
     and exists (select 1 from public.profiles q where q.id = auth.uid() and coalesce(q.superadmin, false))
   order by p.valida, 2;
$$;
grant execute on function public.pdm_validadores() to authenticated;

-- 5) el validador guarda su propia firma
create or replace function public.pdm_guardar_firma(p_firma text)
returns void language sql security definer set search_path = public as $$
  update public.profiles set firma = nullif(p_firma, '') where id = auth.uid() and not coalesce(demo, false);
$$;
grant execute on function public.pdm_guardar_firma(text) to authenticated;
