/* ═══ Ficha del equipo (app REPORTE y web) ═══
   Ficha de la app (campo.html, Consultar → Ficha).
   Secciones con franja amarilla: Estado actual · Identificación · Especificaciones · Movilización · Documentos.
   Foto del equipo: tabla eq_fotos (una por MARCA + MODELO, se elige en Configuración → Fotos de equipos);
   si no hay foto, no se muestra imagen. Fondo claro. */
(function(){
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const nrm=s=>String(s??'').normalize('NFD').replace(/[̀-ͯ]/g,'').toUpperCase().replace(/\s+/g,' ').trim();
const clave=(marca,modelo)=>nrm(marca)+'|'+nrm(modelo);
const n0=v=>v==null||v===''||isNaN(+v)?null:(+v).toLocaleString('es-PE',{maximumFractionDigits:0});
const fd=v=>{const m=/^(\d{4})-(\d{2})-(\d{2})/.exec(String(v||''));return m?`${m[3]}/${m[2]}/${m[1]}`:(v?String(v):'');};
const num=v=>/^\s*\d+([.,]\d+)?\s*$/.test(String(v??''));
const conU=(v,u)=>v==null||v===''?'':num(v)?String(v).trim()+' '+u:String(v);

/* documentos: mismas reglas que el maestro (≤7 días = vencido/rojo, ≤15 = próximo/amarillo) */
const DOCS=[['certif_operat','Certificado de operatividad'],['soat','SOAT'],['poliza','Póliza de seguro'],['rev_tec','Revisión técnica'],['tarjeta_circ','Tarjeta de circulación']];
function docEst(v){if(!v)return {c:'na',t:'—'};if(String(v).toUpperCase()==='N.A.')return {c:'na',t:'No aplica'};
  const d=new Date(String(v).slice(0,10)+'T00:00:00');if(isNaN(d))return {c:'na',t:esc(v)};
  const h=new Date();h.setHours(0,0,0,0);const n=Math.round((d-h)/86400000);
  if(n<0)return {c:'bad',t:'Vencido · '+fd(v)};if(n<=7)return {c:'bad',t:'Vence '+fd(v)};if(n<=15)return {c:'warn',t:'Vence '+fd(v)};return {c:'ok',t:'Vigente · '+fd(v)};}

const CSS=`
.gf{background:#fff;color:#1f2937;border-radius:14px;overflow:hidden;padding-bottom:10px;font-family:inherit}
.gf-top{background:linear-gradient(135deg,#FFC20E,#f0a800);color:#111;padding:10px 12px}
.gf-top .k{font:800 10px/1 Arial,sans-serif;letter-spacing:.2em;opacity:.72}
.gf-top .m{font:900 28px/1.05 Arial,sans-serif;letter-spacing:-.01em;margin-top:3px}
.gf-top .e{font-weight:800;font-size:13px;line-height:1.25;text-transform:uppercase}
.gf-chip{display:inline-block;margin-top:5px;background:#111;color:#39ff88;font:800 11px Arial,sans-serif;padding:3px 9px;border-radius:20px;letter-spacing:.04em}
.gf-chip.ino{color:#ff6b6b}
.gf-img{background:#f3f4f6;height:180px;display:flex;align-items:center;justify-content:center;position:relative;overflow:hidden;border-bottom:1px solid #e5e7eb}
.gf-img img{max-width:100%;max-height:100%;object-fit:contain}
.gf-img .cr{position:absolute;right:6px;bottom:4px;font-size:9.5px;color:#4b5563;background:#ffffffcc;padding:1px 5px;border-radius:4px;max-width:92%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.gf-img .cr a{color:inherit}
.gf-in{padding:0 10px}
.gf-ids{display:flex;flex-wrap:wrap;gap:4px;margin:8px 0 0}
.gf-ids span{background:#f3f4f6;border:1px solid #e5e7eb;border-radius:7px;padding:3px 8px;font-size:12px;color:#6b7280}.gf-ids b{color:#111}
.gf-h{background:#FFC20E;color:#111;font:900 11.5px/1 Arial,sans-serif;letter-spacing:.14em;padding:6px 10px;border-radius:6px;margin:10px 0 4px;text-transform:uppercase}
.gf-kpi{display:grid;grid-template-columns:1fr 1fr;gap:6px;margin-top:6px}
.gf-t{background:#f8fafc;border:1px solid #e5e7eb;border-radius:10px;padding:6px 9px}
.gf-t.tap{cursor:pointer}.gf-t.tap:after{content:"›";float:right;margin-top:-20px;color:#9ca3af;font-size:18px}
.gf-t.abierto{border-color:#f0a800;background:#fffbeb}
.gf-t>span{display:block;font-size:10.5px;color:#6b7280;text-transform:uppercase;letter-spacing:.06em}
.gf-t b{display:block;font-size:18px;color:#111;line-height:1.2}
.gf-t>small,.gf-t b small{display:block;font-size:11.5px;color:#6b7280;margin-top:1px;font-weight:400;text-transform:none;letter-spacing:0}
.gf-bar{height:5px;background:#e5e7eb;border-radius:4px;margin-top:4px}.gf-bar i{display:block;height:100%;border-radius:4px}
.gf-tb{width:100%;border-collapse:collapse}
.gf-tb td{padding:3px 2px;border-bottom:1px dotted #cbd5e1;font-size:13.5px;line-height:1.3;vertical-align:top}
.gf-tb td:first-child{color:#6b7280;width:46%}.gf-tb td:last-child{text-align:right;font-weight:700;color:#111}
.gf-tb .vac{color:#9ca3af;font-weight:400}
.gf-d{display:inline-block;padding:1px 7px;border-radius:10px;font-size:11.5px;font-weight:800}
.gf-d.ok{background:#dcfce7;color:#166534}.gf-d.warn{background:#fef3c7;color:#92400e}.gf-d.bad{background:#fee2e2;color:#b91c1c}.gf-d.na{background:transparent;color:#9ca3af;font-weight:400}
.gf .parbx.rojo{background:#fef2f2;border:1px solid #fecaca;color:#7f1d1d;border-radius:10px;padding:7px 10px;margin-top:6px;font-size:13.5px}.gf .parbx.rojo b{color:#b91c1c}
.gf .dcard{background:#f8fafc;border:1px solid #e5e7eb;color:#1f2937;border-radius:10px;padding:8px 10px;margin-top:6px}.gf .dcard h5{color:#92400e;font-size:13px}
.gf .dcard b{color:#111!important}.gf .sosi,.gf .prow{border-top-color:#e5e7eb}.gf .sosi p{color:#374151}.gf .dim,.gf .prow small,.gf .sosi .q{color:#6b7280}
.gf .tlx{border-left-color:#e5e7eb;color:#1f2937;margin-left:6px;padding-left:12px}.gf .tlx>div{padding-bottom:6px;font-size:13.5px}.gf .tlx>div:before{left:-18px;top:4px;width:10px;height:10px}.gf .tlx small{color:#6b7280;font-size:12px}
`;
function css(){if(document.getElementById('gfCss'))return;const s=document.createElement('style');s.id='gfCss';s.textContent=CSS;document.head.appendChild(s);}

const fila=(k,v)=>`<tr><td>${k}</td><td>${v==null||v===''?'<span class="vac">—</span>':v}</td></tr>`;
/* tarjetas de Estado actual (ids cqSos / cqPend: los llena quien llama) */
function kpis(e,o){o=o||{};const u=e.contador==='Km'?'km':'h',fr=+e.frecuencia||0;
  const prox=fr?(+e.hrkm_ult_mntto||0)+fr:null,rest=prox!=null&&e.hrkm_actual!=null&&e.hrkm_actual!==''?prox-(+e.hrkm_actual):null;
  const col=rest==null?'#111':rest<0?'#dc2626':rest<fr*0.1?'#d97706':'#16a34a',pct=rest==null?0:Math.max(0,Math.min(100,100-rest/fr*100));
  return `<div class="gf-kpi">
   <div class="gf-t"><span>${e.contador==='Km'?'Kilometraje':'Horómetro'}</span><b>${n0(e.hrkm_actual)!=null?n0(e.hrkm_actual)+' '+u:'—'}</b><small>Lectura: ${e.fecha_lectura?fd(e.fecha_lectura):'—'}${+e.hr_dia?' · '+n0(e.hr_dia)+' '+u+'/día':''}</small>${o.dsf?'<small style="color:#fbbf24">⟲ con desfase de panel</small>':''}</div>
   <div class="gf-t"><span>Próximo PM</span><b style="color:${col}">${rest==null?'—':rest<0?'Vencido '+n0(-rest)+' '+u:'Faltan '+n0(rest)+' '+u}</b>${rest==null?'':`<div class="gf-bar"><i style="width:${pct}%;background:${col}"></i></div>`}<small>${prox!=null?'A las '+n0(prox)+' '+u+' · último '+(n0(e.hrkm_ult_mntto)??'—'):'Sin frecuencia de PM'}</small></div>
   <div class="gf-t ${o.onSos?'tap':''} ${o.abierto==='sos'?'abierto':''}" ${o.onSos?`onclick="${o.onSos}"`:''}><span>Aceite (SOS)</span><b id="cqSos">…</b></div>
   <div class="gf-t ${o.onPend?'tap':''} ${o.abierto==='pend'?'abierto':''}" ${o.onPend?`onclick="${o.onPend}"`:''}><span>Pendientes</span><b id="cqPend">…</b></div></div>`;}

/* ficha completa. o = {estado (html extra bajo las tarjetas), historial (html), inop (bool), kpi (opciones de kpis)} */
function html(e,o){o=o||{};css();const u=e.contador==='Km'?'km':'h';
  const ing=e.hrkm_ingreso!=null&&e.hrkm_ingreso!==''&&e.hrkm_actual!=null&&e.hrkm_actual!==''?(+e.hrkm_actual)-(+e.hrkm_ingreso):null;
  const D=DOCS.map(([k,l])=>{const d=docEst(e[k]);return fila(l,`<span class="gf-d ${d.c}">${d.t}</span>`);}).join('');
  return `<div class="gf">
  <div class="gf-top"><div class="k">FICHA DEL EQUIPO</div><div class="m">${esc(e.cod_sap||'')}</div>
   <div class="e">${esc(e.equipo||'')}${e.marca||e.modelo?'<br>'+esc([e.marca,e.modelo].filter(Boolean).join(' · ')):''}</div>
   <span class="gf-chip ${o.inop?'ino':''}">● ${o.inop?'INOPERATIVO':'OPERATIVO'}</span></div>
  <div class="gf-img" id="gfImg" style="display:none"></div>
  <div class="gf-in"><div class="gf-ids"><span>Proyecto <b>${esc(e.cod_proyec||'—')}</b></span><span>Serie / Placa <b>${esc(e.serie_placa||'—')}</b></span><span>Año <b>${esc(e.anio||'—')}</b></span><span>Status <b>${esc(e.status||'—')}</b></span></div>
  <div class="gf-h">Estado actual</div>${kpis(e,o.kpi)}${o.estado||''}
  <div class="gf-h">Identificación</div><table class="gf-tb">
   ${fila('Cód. SAP',esc(e.cod_sap))}${fila('Equipo',esc(e.equipo))}${fila('Marca',esc(e.marca))}${fila('Modelo',esc(e.modelo))}
   ${fila('Serie / Placa',esc(e.serie_placa))}${fila('Año de fabricación',esc(e.anio))}${fila('Color',esc(e.color))}
   ${fila('Proyecto',esc(e.cod_proyec))}${fila('Propietario',esc(e.propietario))}${fila('Status',esc(e.status))}</table>
  <div class="gf-h">Especificaciones</div><table class="gf-tb">
   ${fila('Potencia',esc(conU(e.potencia,'HP')))}${fila('Capacidad',esc(e.capacidad))}${fila('Peso bruto',esc(conU(e.peso_bruto,'t')))}
   ${fila('Tanque de combustible',esc(conU(e.tanque_comb,'gal')))}${fila('Medición',e.contador==='Km'?'Kilometraje (km)':'Horómetro (h)')}
   ${fila('Frecuencia de PM',+e.frecuencia?n0(e.frecuencia)+' '+u:'')}${fila('Uso promedio',+e.hr_dia?n0(e.hr_dia)+' '+u+'/día':'')}</table>
  <div class="gf-h">Movilización</div><table class="gf-tb">
   ${fila('Ingreso a obra',fd(e.fecha_ingreso))}${fila((u==='km'?'Km':'Hr')+' al ingreso',n0(e.hrkm_ingreso)!=null?n0(e.hrkm_ingreso)+' '+u:'')}
   ${fila((u==='km'?'Km recorridos':'Horas trabajadas')+' en obra',ing!=null&&ing>=0?n0(ing)+' '+u:'')}
   ${e.fecha_desmov?fila('Desmovilización',fd(e.fecha_desmov)):''}</table>
  <div class="gf-h">Documentos</div><table class="gf-tb">${D}</table>
  ${o.historial!=null?`<div class="gf-h">Últimos trabajos</div>${o.historial}`:''}
  </div></div>`;}

/* foto por marca + modelo: primero la guardada en el equipo (localStorage), luego la de la base */
const LS='gllr_eqf_';
function pintarFoto(f,e){const b=document.getElementById('gfImg');if(!b)return;
  if(!f||!f.foto){b.innerHTML='';b.style.display='none';return;}
  b.style.display='';
  const cr=[f.autor,f.licencia].filter(Boolean).join(' · ');
  b.innerHTML=`<img src="${f.foto}" alt="${esc((e.marca||'')+' '+(e.modelo||''))}">${cr||f.fuente?`<span class="cr">Foto: ${f.fuente?`<a href="${esc(f.fuente)}" target="_blank" rel="noopener">${esc(cr||'fuente')}</a>`:esc(cr)}</span>`:''}`;}
async function foto(sb,e){const k=clave(e.marca,e.modelo);if(k==='|')return null;let f=null;
  try{f=JSON.parse(localStorage.getItem(LS+k)||'null');}catch(_){}
  pintarFoto(f,e);
  if(!sb||navigator.onLine===false)return f;
  try{const {data,error}=await sb.from('eq_fotos').select('foto,autor,licencia,fuente,actualizado').eq('clave',k).maybeSingle();
    if(error)return f;
    if(!data){try{localStorage.removeItem(LS+k);}catch(_){}if(f)pintarFoto(null,e);return null;}
    if(!f||f.actualizado!==data.actualizado){try{localStorage.setItem(LS+k,JSON.stringify(data));}catch(_){}pintarFoto(data,e);}
    return data;}catch(_){return f;}}

window.GLLR_FICHA={css,html,kpis,foto,pintarFoto,clave,docEst,DOCS};
})();
