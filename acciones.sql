-- Acciones de "Trabajo realizado" (reporte mecánico de la app REPORTE).
-- Carga la lista ACCION en pdm_maestros para administrarla en Configuración.
-- Se puede ejecutar varias veces: solo agrega las que falten.
insert into pdm_maestros (tipo, valor, orden, activo)
select 'ACCION', v.valor, v.orden, true
from (values
  ('CAMBIO',1),('REPARACIÓN',2),('AJUSTE / REGULACIÓN',3),('SOLDADURA',4),('LIMPIEZA',5),
  ('INSPECCIÓN',6),('DIAGNÓSTICO',7),('RELLENO DE FLUIDO',8),('CALIBRACIÓN',9),('INSTALACIÓN',10)
) as v(valor, orden)
where not exists (select 1 from pdm_maestros m where m.tipo = 'ACCION' and m.valor = v.valor);
