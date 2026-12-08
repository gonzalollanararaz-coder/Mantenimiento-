-- =====================================================================
-- Modo de falla y Causa raíz (reporte Mecánico de la App REPORTE)
-- Carga las 2 listas nuevas en pdm_maestros. Se puede ejecutar varias veces:
-- solo agrega los valores que falten (no duplica ni borra nada).
-- Después se editan en Configuración → Mantenimiento.
-- Los valores elegidos se guardan en pdm_registros.detalle (modo_falla, causa_raiz):
-- no hace falta crear columnas nuevas.
-- =====================================================================
insert into public.pdm_maestros (tipo, valor, orden, activo)
select v.tipo, v.valor, v.orden, true
from (values
  ('MODO_FALLA','DESGASTE',1),
  ('MODO_FALLA','FUGA',2),
  ('MODO_FALLA','ROTURA / FRACTURA',3),
  ('MODO_FALLA','FISURA / DEFORMACIÓN',4),
  ('MODO_FALLA','RECALENTAMIENTO',5),
  ('MODO_FALLA','FALLA ELÉCTRICA',6),
  ('MODO_FALLA','DESAJUSTE / AFLOJAMIENTO',7),
  ('MODO_FALLA','OBSTRUCCIÓN / CONTAMINACIÓN',8),
  ('MODO_FALLA','CORROSIÓN',9),
  ('MODO_FALLA','RUIDO / VIBRACIÓN',10),
  ('MODO_FALLA','NO ENCIENDE / NO FUNCIONA',11),
  ('CAUSA_RAIZ','DESGASTE NORMAL (FIN DE VIDA ÚTIL)',1),
  ('CAUSA_RAIZ','FALTA O DEFICIENCIA DE MANTENIMIENTO',2),
  ('CAUSA_RAIZ','LUBRICACIÓN DEFICIENTE',3),
  ('CAUSA_RAIZ','CONTAMINACIÓN (POLVO / AGUA)',4),
  ('CAUSA_RAIZ','OPERACIÓN INCORRECTA',5),
  ('CAUSA_RAIZ','CONDICIONES DE TRABAJO SEVERAS',6),
  ('CAUSA_RAIZ','DEFECTO DE FÁBRICA / MONTAJE',7),
  ('CAUSA_RAIZ','REPUESTO DE MALA CALIDAD',8),
  ('CAUSA_RAIZ','ACCIDENTE / GOLPE',9)
) as v(tipo, valor, orden)
where not exists (
  select 1 from public.pdm_maestros m
  where m.tipo = v.tipo and upper(m.valor) = upper(v.valor)
);

-- Verificación
select tipo, count(*) as valores from public.pdm_maestros
where tipo in ('MODO_FALLA','CAUSA_RAIZ') group by tipo order by tipo;
