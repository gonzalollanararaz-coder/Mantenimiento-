# Mantenimiento UDE — contexto para Claude

Web y app de la **Unidad de Equipos (UDE) de JJC Contratistas Generales**. Dueño: Gonzalo (superadmin).
**Responder siempre en español**, breve en lo práctico y estructurado en lo formal.

## Arquitectura
- HTML/CSS/JS puro, sin build. Publicado en GitHub Pages: https://gonzalollanararaz-coder.github.io/Mantenimiento-/
- Base de datos y usuarios: **Supabase** (`supabase.js` local). Las credenciales se guardan en `localStorage.gllr_sbcfg` desde `index.html`/`campo.html`; las demás páginas las leen de ahí.
- `index.html`: página principal (pestaña Equipos = maestro de equipos). Las demás pestañas se cargan en **iframes** (`IFRAME_PAGINAS`): `tablero.html`, `pms.html`, `combustible.html`, `sos.html`, `neumaticos.html`, `pdm.html` (Parte diario mecánico), `usuarios.html`, `config.html` (Configuración). `pendientes.html` abre en ventana aparte.
- Funciones del padre usadas desde los iframes: `irConfig(id)`, `irPestana(t, fn)`.
- **App móvil REPORTE** = `campo.html` (PWA, manifest `campo.webmanifest`, scope `./campo`). Web y app se instalan por separado (manifest `manifest.json` con scope `./index.html`).
- `sw.js`: service worker network-first; precarga páginas. **Subir el número de `CACHE` al cambiar archivos precargados.** Nunca debe reemplazar una página por otra.
- `demo.js`: **modo prueba** (se carga en todas las páginas justo después de `supabase.js`). Lee datos reales; simula toda escritura (insert/update/upsert/delete, rpc de escritura, storage, signUp); guarda en el navegador con sufijo `__demo` / prefijo `demo__`. Solo el **superadmin** entra/sale; las **cuentas DEMO** quedan siempre en prueba (y la base les bloquea escrituras con políticas restrictivas `zz_demo_*`). En la app el aviso va en una franja bajo el encabezado.
- `desfase.js`: corrección de horómetros con desfase de panel.
- **Ficha SOS** (`sos.html`, `fichaSOS()`): **1 sola hoja A4 vertical** (793 × 1122 px), igual en pantalla y al imprimir. Orden: encabezado + estado · datos del equipo / comentario lab / recomendaciones · 4 gráficos 2×2 · comparativa con historial (últimas 6 muestras) en 2 columnas. No lleva tabla "Resultados de análisis" (la comparativa ya muestra la muestra actual en verde). **Comentario de laboratorio y Recomendaciones se leen completos** (`distribuir()`): si no entran, crecen (Recomendaciones puede pasar a todo el ancho) quitando alto primero a la comparativa (mín. 300 px) y luego a los gráficos (mín. 340 px); solo al final baja su letra (10 → 7 pt, extremo 6 pt). Las demás cajas que no entran achican su letra (`encajarTexto`). Bordes de los rectángulos lo más finos posibles (0.5px); tablas (datos del equipo y comparativa) con borde de **puntos finos** (`0.5px dotted`, como el borde "fino punteado" de Excel); las líneas de los gráficos se mantienen.
- **Usuarios** (`usuarios.html`, solo admin): lista **agrupada por obra principal** (`obraDe()`: obra del colaborador; si es solo cuenta, su única obra, o UDE si es admin/ve todas); "Por aprobar" siempre arriba. Nombres de obra desde `sos_altitud_obra`. **Filtro inteligente** con fichas (obra, estado, puesto, nombre, código, correo, texto): mismo tipo = O, tipos distintos = Y. **Carga masiva**: botón ⬇ Plantilla (hojas Usuarios / Instrucciones / Listas) y ⬆ Carga masiva (vista previa → crear → Excel de resultado con claves). Solo crea: si existe el mismo nombre completo o correo, la fila se omite. CORREO/CLAVE/PERFIL/OBRAS_QUE_VE solo aplican con CREAR_ACCESO = SI; clave vacía = generada. Perfil **Oficina / planner** puede llevar además la **App REPORTE** (planner que reporta por sus técnicos): en la ficha se marca la app sin perder el perfil; en la plantilla, PERFIL = `OFICINA + APP`.
- **UDE** = Unidad de Equipos (oficina): se elige como obra principal (`pdm_colaboradores.obra = 'UDE'`) pero no es un proyecto con equipos; quien la tiene ve todas las obras. En la app, si la obra principal no tiene equipos se usa la primera obra con equipos.
- **Clave temporal (cambio obligatorio):** quien ingresa con **`123456789`** (clave por defecto) siempre debe crear una clave propia antes de continuar, sea cuenta nueva o antigua y aunque no exista la columna (marca local `localStorage.gllr_clave_tmp` = id del usuario, se mantiene al recargar hasta que la cambie). Además, toda clave que pone el admin (crear cuenta, carga masiva o "Nueva clave") marca `profiles.debe_cambiar_clave = true`. Al ingresar (app `campo.html` y web `index.html`) se pide crear una clave propia (mín. 6, distinta de la temporal y de `123456789`) antes de continuar; luego `sb.auth.updateUser` + RPC `pdm_clave_cambiada()` apaga la marca. Las cuentas DEMO no lo piden. Si falla la RPC no bloquea: la clave ya cambió (ver `clave_temporal.sql`).
- **Análisis de falla (Mecánico):** campos opcionales **Modo de falla** (cómo falló) y **Causa raíz** (por qué falló), listas `pdm_maestros` tipo `MODO_FALLA` y `CAUSA_RAIZ` (Configuración → Mantenimiento; si están vacías la app usa `MODOS_F`/`CAUSAS_R`). Se guardan en `pdm_registros.detalle.modo_falla` / `detalle.causa_raiz` (sin columnas nuevas). Se ven y editan en `pdm.html` (columnas, detalle, edición y Excel) y salen en WhatsApp y en el PDF. Carga inicial: `modo_causa_falla.sql`. Base para los KPIs de confiabilidad (Pareto, MTBF/MTTR).
- **Informe PDF del reporte** (`campo.html`, `armarPDF()`): tercera forma de enviar (además de WhatsApp y la web). Botón "Informe PDF" en la pantalla de registro guardado y en Envíos. Hoja A4: encabezado oscuro con línea amarilla y logo, Datos del equipo, Detalle del trabajo, Cierre, Firma y hasta 3 fotos (guardadas en el celular). Usa jsPDF 2.5.1 (jsdelivr, precargado en `sw.js` para usarlo sin señal). Se prepara por adelantado al abrir el registro; se comparte con el menú del celular (`navigator.share`) o se descarga. El contenido sale de `itemsInf(r)`, la misma fuente que el mensaje de WhatsApp (`textoWA`).
- **Retirado (07/12/2026):** "Partes Diarios de Trabajo" (`partes.html`, tablas `partes`/`parte_repuestos`, bucket `partes`) era la idea inicial del Parte diario; quedó reemplazada por `pdm.html` y se eliminó (ver `retirar_partes.sql`). No volver a usarlo.

## Convenciones
- Cada página tiene `<meta name="gllr-version" content="V.DDMMAA-n">`: **subirla en cada cambio** de esa página.
- Entregar/cambiar **solo los archivos necesarios**.
- Interfaz de la app: tema oscuro "estilo C", amarillo `#FFC20E`, chips neón; códigos de equipo = Cód. SAP (ej. ECV148).
- **Íconos de la app** (estilo 3D moderno): carpeta `iconos/` (WebP 192 px, fondo transparente, precargados en `sw.js`), mapa `ICO` en `campo.html`. `pendiente.webp` (un tablero) = registrar un Pendiente (grupo REGISTRAR); `pendientes.webp` (varios tableros) = lista de Pendientes (grupo CONSULTAR). Otros: mecanico, lubricacion, llantas, gets, pm, ficha, inoperativos, seguimiento, envios.
- Equipos visibles en la app: solo status **Movilizado** o **Por movil.** (en tránsito).
- Formularios: no usar nombres reales de mecánicos de ejemplo.
- No generar costos (sin servicios de pago).
- **Tablas nuevas en Supabase necesitan GRANT explícito** (`grant select, insert, update, delete on ... to authenticated`) y luego volver a ejecutar `pdm_modo_prueba.sql` para protegerlas del modo demo.

## Tablas principales (Supabase)
- `maestro` (equipos), `profiles` (usuarios: `rol` admin/usuario, `estado`, `paginas[]`, `proyectos[]`, `superadmin`, `demo`, `demo_hasta`).
- Parte diario: `pdm_registros` (un registro por trabajo; `modulo` MECANICO/LUBRICACION/LLANTAS/GETS/MNTTO_PREV/PENDIENTE; `detalle` jsonb; `anulado` = borrado lógico), `pdm_colaboradores` (código = inicial nombre + ap. paterno, ej. GLLANA), `pdm_maestros` (listas: SISTEMA, TRABAJO, REPUESTO, INSUMO, FRENTE, ORIGEN, ESPECIALIDAD = puestos de trabajo, GET por familia, etc.), `pdm_paradas` (horas inoperativas: inicio/fin, turnos, motivo; 8 h efectivas por turno de 12 h).
- Otras: `sos_*` (análisis de aceite), `neu_*` (neumáticos: `neu_param_marca`, `neu_param_medida`, `neu_param_modelo`), `combustible`, `benchmark`, `pm_prog`, `pendientes`, `desfase_horometro`.
- Fotos: bucket privado `pdm-fotos`.
- RPC: `pdm_admin_*` (solo admin), `pdm_obras_activas`, `pdm_puestos`, `pdm_codigo_libre`, `pdm_agregar_maestro`, `pdm_es_super`, `pdm_es_demo`, `pdm_clave_cambiada` (apaga `debe_cambiar_clave` del propio usuario).

## Flujo de trabajo con GitHub
- Trabajar en una rama `claude/...`, subir y **crear Pull Request**; Gonzalo revisa y hace Merge a `main` (que publica la web).
- Los `.sql` se entregan aparte: Gonzalo los ejecuta en Supabase → SQL Editor. Deben poder re-ejecutarse sin error.

## Mantener este archivo
- Al terminar cada cambio importante (nueva pestaña, tabla, regla o decisión),
  actualiza este CLAUDE.md en la misma rama y en el mismo Pull Request.
