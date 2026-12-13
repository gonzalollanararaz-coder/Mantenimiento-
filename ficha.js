/* ═══ Ficha del equipo (app REPORTE y web) ═══
   Misma ficha en campo.html (Consultar → Ficha) y en index.html (Equipos → 📇).
   Secciones con franja amarilla: Estado actual · Identificación · Especificaciones · Movilización · Documentos.
   Foto del equipo: tabla eq_fotos (una por MARCA + MODELO, se elige en Configuración → Fotos de equipos);
   si no hay, una silueta según el tipo de equipo. */
(function(){
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const nrm=s=>String(s??'').normalize('NFD').replace(/[̀-ͯ]/g,'').toUpperCase().replace(/\s+/g,' ').trim();
const clave=(marca,modelo)=>nrm(marca)+'|'+nrm(modelo);
const n0=v=>v==null||v===''||isNaN(+v)?null:(+v).toLocaleString('es-PE',{maximumFractionDigits:0});
const fd=v=>{const m=/^(\d{4})-(\d{2})-(\d{2})/.exec(String(v||''));return m?`${m[3]}/${m[2]}/${m[1]}`:(v?String(v):'');};
const num=v=>/^\s*\d+([.,]\d+)?\s*$/.test(String(v??''));
const conU=(v,u)=>v==null||v===''?'':num(v)?String(v).trim()+' '+u:String(v);

/* tipo de equipo → silueta */
function tipo(e){const t=nrm((e&&e.equipo)||'');
  if(/RETRO/.test(t))return 'retro';if(/EXCAVADORA/.test(t))return 'exc';if(/CARGADOR/.test(t))return 'carg';
  if(/TRACTOR SOBRE|TRACTOR DE ORUGA|BULLDOZER|^TRACTOR/.test(t))return 'trac';if(/MOTONIVELADORA/.test(t))return 'moto';
  if(/RODILLO|COMPACTADOR/.test(t))return 'rod';if(/CAMIONETA|PICK ?UP|AUTOMOVIL|MINIVAN|MINIBUS|OMNIBUS/.test(t))return 'cmta';
  if(/GRUA|MONTACARGA/.test(t))return 'grua';if(/CISTERNA|LUBRICADOR|HORMIGONERA|MIXER/.test(t))return 'cist';
  if(/VOLQUETE|CAMION|TRACTO|CAMABAJA/.test(t))return 'volq';return 'gen';}
const W=(cx,r)=>`<circle cx="${cx}" cy="${118-r}" r="${r}"/><circle cx="${cx}" cy="${118-r}" r="${r*.42}" fill="#e9ecef"/>`;
const SIL={
 exc:`<rect x="20" y="96" width="150" height="24" rx="12"/><rect x="40" y="66" width="112" height="28" rx="4"/><rect x="96" y="36" width="46" height="34" rx="4"/><path d="M146 60 216 16l9 12-63 46z"/><path d="M213 16l50 42-10 10-46-36z"/><path d="M250 56l36 12-10 34-32-16z"/>`,
 retro:`<rect x="70" y="58" width="120" height="34" rx="4"/><rect x="118" y="28" width="46" height="32" rx="3"/><path d="M190 64h40l18 30h-14l-14-18h-30z"/><path d="M70 66 34 34l-10 8 30 34z"/><path d="M26 38 10 80l12 6 14-40z"/>${W(98,24)}${W(218,18)}`,
 carg:`<rect x="70" y="56" width="130" height="36" rx="5"/><rect x="150" y="24" width="44" height="34" rx="3"/><path d="M70 62 40 50l-6 10 32 14z"/><path d="M14 44h30l6 44H8z"/>${W(92,26)}${W(206,26)}`,
 trac:`<rect x="50" y="94" width="190" height="24" rx="12"/><rect x="70" y="60" width="150" height="34" rx="4"/><rect x="150" y="28" width="50" height="34" rx="3"/><path d="M70 72 44 70v12l26 4z"/><path d="M14 46h20l10 70H8z"/><path d="M240 80l26 20-6 8-24-18z"/>`,
 moto:`<rect x="20" y="62" width="250" height="14" rx="4"/><rect x="200" y="30" width="44" height="34" rx="3"/><rect x="236" y="50" width="42" height="26" rx="3"/><path d="M110 78h70l-6 18h-58z"/>${W(40,20)}${W(214,20)}${W(258,20)}`,
 rod:`<rect x="20" y="62" width="78" height="56" rx="28"/><rect x="96" y="58" width="130" height="30" rx="4"/><rect x="170" y="26" width="46" height="34" rx="3"/>${W(218,28)}`,
 volq:`<path d="M20 40h170l-10 50H28z"/><rect x="196" y="34" width="54" height="56" rx="4"/><path d="M250 50h24l8 20v20h-32z"/><rect x="20" y="88" width="262" height="10"/>${W(60,20)}${W(104,20)}${W(250,20)}`,
 cist:`<rect x="20" y="40" width="174" height="50" rx="25"/><rect x="200" y="34" width="50" height="56" rx="4"/><path d="M250 50h24l8 20v20h-32z"/><rect x="20" y="88" width="262" height="10"/>${W(60,20)}${W(104,20)}${W(250,20)}`,
 grua:`<rect x="20" y="70" width="210" height="24" rx="4"/><rect x="230" y="50" width="46" height="44" rx="4"/><path d="M60 70 200 14l6 12L72 80z"/><rect x="196" y="14" width="4" height="40"/>${W(60,22)}${W(110,22)}${W(250,22)}`,
 cmta:`<path d="M30 70h80l30-30h60l26 30h40l6 26H24z"/>${W(84,22)}${W(234,22)}`,
 gen:`<rect x="40" y="36" width="210" height="62" rx="8"/><rect x="60" y="48" width="70" height="30" rx="3" fill="#e9ecef"/><rect x="18" y="80" width="30" height="8"/>${W(90,20)}${W(210,20)}`};
const silueta=e=>`<svg viewBox="0 0 300 130" class="gf-sil" aria-hidden="true"><g fill="#2b3138">${SIL[tipo(e)]||SIL.gen}</g></svg>`;

/* documentos: mismas reglas que el maestro (≤7 días = vencido/rojo, ≤15 = próximo/amarillo) */
const DOCS=[['certif_operat','Certificado de operatividad'],['soat','SOAT'],['poliza','Póliza de seguro'],['rev_tec','Revisión técnica'],['tarjeta_circ','Tarjeta de circulación']];
function docEst(v){if(!v)return {c:'na',t:'—'};if(String(v).toUpperCase()==='N.A.')return {c:'na',t:'No aplica'};
  const d=new Date(String(v).slice(0,10)+'T00:00:00');if(isNaN(d))return {c:'na',t:esc(v)};
  const h=new Date();h.setHours(0,0,0,0);const n=Math.round((d-h)/86400000);
  if(n<0)return {c:'bad',t:'Vencido · '+fd(v)};if(n<=7)return {c:'bad',t:'Vence '+fd(v)};if(n<=15)return {c:'warn',t:'Vence '+fd(v)};return {c:'ok',t:'Vigente · '+fd(v)};}

const CSS=`
.gf{color:#e8eaed;font-family:inherit}
.gf-top{background:linear-gradient(135deg,#FFC20E,#f0a800);color:#111;border-radius:16px 16px 0 0;padding:12px 14px 12px;position:relative}
.gf-top .k{font:800 11px/1 Arial,sans-serif;letter-spacing:.2em;opacity:.72}
.gf-top .m{font:900 32px/1.05 Arial,sans-serif;letter-spacing:-.01em;margin-top:4px}
.gf-top .e{font-weight:800;font-size:14px;line-height:1.25;text-transform:uppercase}
.gf-chip{display:inline-block;margin-top:7px;background:#111;color:#39ff88;font:800 11.5px Arial,sans-serif;padding:4px 10px;border-radius:20px;letter-spacing:.04em}
.gf-chip.ino{color:#ff6b6b}
.gf-img{background:linear-gradient(#f4f5f7,#dfe3e8);height:190px;display:flex;align-items:center;justify-content:center;position:relative;overflow:hidden;border-radius:0 0 16px 16px}
.gf-img img{max-width:100%;max-height:100%;object-fit:contain}
.gf-sil{width:78%;max-width:330px;opacity:.9}
.gf-img .cr{position:absolute;right:6px;bottom:4px;font-size:9.5px;color:#4b5563;background:#ffffffcc;padding:1px 5px;border-radius:4px;max-width:92%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.gf-img .cr a{color:inherit}
.gf-img .gen{position:absolute;left:8px;bottom:6px;font-size:10px;color:#6b7280}
.gf-ids{display:flex;flex-wrap:wrap;gap:6px;margin:10px 0 2px}
.gf-ids span{background:#1b1f26;border:1px solid #2a303a;border-radius:8px;padding:5px 9px;font-size:12px;color:#9aa3ae}.gf-ids b{color:#fff}
.gf-h{background:#FFC20E;color:#111;font:900 12px/1 Arial,sans-serif;letter-spacing:.14em;padding:7px 12px;border-radius:7px;margin:16px 0 8px;text-transform:uppercase}
.gf-kpi{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.gf-t{background:#161a20;border:1px solid #262c35;border-radius:12px;padding:9px 11px}
.gf-t.tap{cursor:pointer}.gf-t.tap:after{content:"›";float:right;margin-top:-22px;color:#6b7480;font-size:18px}
.gf-t.abierto{border-color:#FFC20E}
.gf-t>span{display:block;font-size:11px;color:#8a93a0;text-transform:uppercase;letter-spacing:.06em}
.gf-t b{display:block;font-size:20px;color:#fff;line-height:1.2}
.gf-t>small,.gf-t b small{display:block;font-size:12px;color:#9aa3ae;margin-top:1px;font-weight:400;text-transform:none;letter-spacing:0}
.gf-bar{height:6px;background:#2a303a;border-radius:4px;margin-top:5px}.gf-bar i{display:block;height:100%;border-radius:4px}
.gf-tb{width:100%;border-collapse:collapse}
.gf-tb td{padding:7px 2px;border-bottom:1px dotted #333a44;font-size:14px;vertical-align:top}
.gf-tb td:first-child{color:#8a93a0;width:46%}.gf-tb td:last-child{text-align:right;font-weight:700;color:#fff}
.gf-tb .vac{color:#5b6470;font-weight:400}
.gf-d{display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;font-weight:800}
.gf-d.ok{background:#14532d;color:#86efac}.gf-d.warn{background:#713f12;color:#fde68a}.gf-d.bad{background:#7f1d1d;color:#fecaca}.gf-d.na{background:transparent;color:#6b7480;font-weight:400}
`;
function css(){if(document.getElementById('gfCss'))return;const s=document.createElement('style');s.id='gfCss';s.textContent=CSS;document.head.appendChild(s);}

const fila=(k,v)=>`<tr><td>${k}</td><td>${v==null||v===''?'<span class="vac">—</span>':v}</td></tr>`;
/* tarjetas de Estado actual (ids cqSos / cqPend: los llena quien llama) */
function kpis(e,o){o=o||{};const u=e.contador==='Km'?'km':'h',fr=+e.frecuencia||0;
  const prox=fr?(+e.hrkm_ult_mntto||0)+fr:null,rest=prox!=null&&e.hrkm_actual!=null&&e.hrkm_actual!==''?prox-(+e.hrkm_actual):null;
  const col=rest==null?'#fff':rest<0?'#f87171':rest<fr*0.1?'#fbbf24':'#4ade80',pct=rest==null?0:Math.max(0,Math.min(100,100-rest/fr*100));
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
  <div class="gf-img" id="gfImg">${silueta(e)}<span class="gen">Imagen referencial</span></div>
  <div class="gf-ids"><span>Proyecto <b>${esc(e.cod_proyec||'—')}</b></span><span>Serie / Placa <b>${esc(e.serie_placa||'—')}</b></span><span>Año <b>${esc(e.anio||'—')}</b></span><span>Status <b>${esc(e.status||'—')}</b></span></div>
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
  </div>`;}

/* foto por marca + modelo: primero la guardada en el equipo (localStorage), luego la de la base */
const LS='gllr_eqf_';
function pintarFoto(f,e){const b=document.getElementById('gfImg');if(!b)return;
  if(!f||!f.foto){b.innerHTML=silueta(e)+'<span class="gen">Imagen referencial</span>';return;}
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

window.GLLR_FICHA={css,html,kpis,foto,pintarFoto,silueta,tipo,clave,docEst,DOCS};
})();
