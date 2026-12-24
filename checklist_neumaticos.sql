-- Check list de movilización: código de la hoja «Evaluación de neumáticos» en Datos maestros
-- (24/12/2026). Agrega la fila NEUMATICOS a pdm_check_formato; no es un check list que se elija,
-- solo guarda el Código / Revisión / Fecha que salen en esa hoja del informe PDF.
-- Se puede volver a ejecutar sin error (no cambia la fila si ya existe).
insert into public.pdm_check_formato (formato, nombre, titulo, codigo, revision, fecha_rev, tipos, urea, neumaticos, fotos_oblig, fotos_opc, orden, activo)
values ('NEUMATICOS', 'Evaluación de neumáticos (hoja del informe)', 'EVALUACIÓN DE NEUMÁTICOS', 'Fo.JJC-EQ-01-09', '05', '10.03.2026', '', false, false, '', '', 99, true)
on conflict (formato) do nothing;
