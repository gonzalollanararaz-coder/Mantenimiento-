/* ═══════════════════════════════════════════════════════════════════════
   MODO PRUEBA (demo) — web y app REPORTE
   · Lee los datos reales en vivo (siempre al día).
   · Todo lo que se guarda, edita o borra se SIMULA: nunca llega a Supabase.
   · Lo guardado en el navegador durante la prueba vive aparte (…__demo)
     y se borra al salir o al "Reiniciar".
   · Solo el SUPERADMIN puede entrar/salir; las cuentas DEMO quedan siempre
     en modo prueba (y la base también les impide escribir).
   Se carga en cada página justo después de supabase.js.
   ═══════════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  var K = 'gllr_demo', KN = 'gllr_demo_n';
  var S = window.localStorage, P = Storage.prototype;
  var get0 = P.getItem, set0 = P.setItem, del0 = P.removeItem;
  function leer(k) { try { return get0.call(S, k); } catch (_) { return null; } }
  function poner(k, v) { try { set0.call(S, k, v); } catch (_) {} }
  function quitar(k) { try { del0.call(S, k); } catch (_) {} }
  var activo = function () { return leer(K) === '1'; };
  var ON = activo();                     // decide el "espacio" del navegador al cargar
  var ARRIBA = (function () { try { return window.top === window; } catch (_) { return false; } })();
  var LIBRE = function (k) { return k === K || k === KN || k === 'gllr_sbcfg' || /^sb-/.test(String(k)); };

  /* 1) espacio aparte en el navegador mientras dura la prueba */
  if (ON) {
    P.getItem = function (k) {
      if (this === S && !LIBRE(k)) {
        var v = get0.call(this, 'demo__' + k); if (v !== null) return v;
        if (get0.call(this, 'demo__x__' + k) !== null) return null;
      }
      return get0.call(this, k);
    };
    P.setItem = function (k, v) {
      if (this === S && !LIBRE(k)) { del0.call(this, 'demo__x__' + k); return set0.call(this, 'demo__' + k, v); }
      return set0.call(this, k, v);
    };
    P.removeItem = function (k) {
      if (this === S && !LIBRE(k)) { del0.call(this, 'demo__' + k); return set0.call(this, 'demo__x__' + k, '1'); }
      return del0.call(this, k);
    };
    try {
      var open0 = IDBFactory.prototype.open, delDb0 = IDBFactory.prototype.deleteDatabase;
      var nd = function (n) { n = String(n); return /__demo$/.test(n) ? n : n + '__demo'; };
      IDBFactory.prototype.open = function (n, v) { return v === undefined ? open0.call(this, nd(n)) : open0.call(this, nd(n), v); };
      IDBFactory.prototype.deleteDatabase = function (n) { return delDb0.call(this, nd(n)); };
    } catch (_) {}
  }

  /* 2) escrituras simuladas */
  var contar = function () { var n = (+leer(KN) || 0) + 1; poner(KN, String(n)); pintarPill(); };
  var idFalso = function () { return -(Date.now() % 1e9) - Math.floor(Math.random() * 1000); };
  function cadena(filas, op) {
    var uno = false;
    var resp = function () {
      var d = filas;
      if (op === 'delete' && !uno) d = filas && filas.length ? filas : null;
      if (uno) d = Array.isArray(filas) ? (filas[0] === undefined ? null : filas[0]) : filas;
      return { data: d, error: null, count: Array.isArray(filas) ? filas.length : null, status: 200, statusText: 'OK (modo prueba)' };
    };
    var p = new Proxy(function () {}, {
      get: function (t, k) {
        if (k === 'then') return function (a, b) { return Promise.resolve(resp()).then(a, b); };
        if (k === 'catch') return function (b) { return Promise.resolve(resp()).catch(b); };
        if (k === 'finally') return function (f) { return Promise.resolve(resp()).finally(f); };
        if (k === 'single' || k === 'maybeSingle') return function () { uno = true; return p; };
        return function (c, v) {
          if (k === 'eq' && Array.isArray(filas) && typeof c === 'string') filas.forEach(function (r) { if (r && r[c] === undefined) r[c] = v; });
          return p;
        };
      }
    });
    return p;
  }
  var RPC_ESCRIBE = /admin_|agregar|borrar|fusionar|vincular|aprobar|bloquear|clave|eliminar|guardar|actualizar|cerrar|crear|insert|update|delete|set_|registrar/i;

  function envolver(c) {
    if (!c || c.__demo) return c; c.__demo = true;
    var from0 = c.from.bind(c);
    c.from = function (t) {
      var b = from0(t);
      return new Proxy(b, {
        get: function (o, k) {
          if (activo() && (k === 'insert' || k === 'upsert' || k === 'update' || k === 'delete')) {
            return function (dato) {
              contar();
              var filas = k === 'delete' ? [] : (Array.isArray(dato) ? dato : [dato || {}]).map(function (x) { return Object.assign({}, x); });
              if (k === 'insert' || k === 'upsert') filas.forEach(function (r) { if (r.id == null) r.id = idFalso(); });
              return cadena(filas, k);
            };
          }
          var v = o[k]; return typeof v === 'function' ? v.bind(o) : v;
        }
      });
    };
    var rpc0 = c.rpc.bind(c);
    c.rpc = function (n, a, op) { if (activo() && RPC_ESCRIBE.test(n)) { contar(); return cadena(null, 'rpc'); } return rpc0(n, a, op); };
    // archivos (fotos)
    try {
      var d = Object.getOwnPropertyDescriptor(Object.getPrototypeOf(c), 'storage');
      var st = d && d.get ? function () { return d.get.call(c); } : (function () { var s = c.storage; return function () { return s; }; })();
      Object.defineProperty(c, 'storage', {
        configurable: true, get: function () {
          var s = st();
          return new Proxy(s, {
            get: function (o, k) {
              if (k === 'from') return function (bk) {
                var x = o.from(bk);
                return new Proxy(x, {
                  get: function (oo, kk) {
                    if (activo() && ['upload', 'update', 'remove', 'move', 'copy'].indexOf(kk) >= 0)
                      return function (ruta) { contar(); return Promise.resolve({ data: { path: typeof ruta === 'string' ? ruta : 'prueba', id: 'prueba' }, error: null }); };
                    var v = oo[kk]; return typeof v === 'function' ? v.bind(oo) : v;
                  }
                });
              };
              var v = o[k]; return typeof v === 'function' ? v.bind(o) : v;
            }
          });
        }
      });
    } catch (_) {}
    // cuentas: no se crean ni se cambian claves en modo prueba
    try {
      var au = c.auth;
      ['signUp', 'updateUser', 'resetPasswordForEmail'].forEach(function (m) {
        if (typeof au[m] !== 'function') return; var f0 = au[m].bind(au);
        au[m] = function () {
          if (!activo()) return f0.apply(null, arguments);
          contar(); return Promise.resolve({ data: { user: { id: 'prueba-' + Date.now(), identities: [{}] }, session: null }, error: null });
        };
      });
    } catch (_) {}
    return c;
  }

  /* 3) quién es: superadmin / cuenta demo */
  var INFO = null, revisado = false;
  function revisar(c) {
    if (revisado) return; revisado = true;
    c.auth.getSession().then(function (r) {
      var u = r && r.data && r.data.session && r.data.session.user;
      if (!u) { revisado = false; pintarPill(); return; }
      return c.from('profiles').select('superadmin,demo,demo_hasta').eq('id', u.id).maybeSingle().then(function (x) {
        INFO = (x && !x.error && x.data) || {};
        window.GLLR_DEMO.info = INFO;
        if (!ARRIBA) return;
        var hoy = new Date().toISOString().slice(0, 10);
        if (INFO.demo) {
          if (INFO.demo_hasta && INFO.demo_hasta < hoy) {
            var ya = false; try { ya = sessionStorage.getItem('gllr_demo_venc') === '1'; sessionStorage.setItem('gllr_demo_venc', '1'); } catch (_) {}
            if (!ya) alert('Tu cuenta de prueba venció el ' + INFO.demo_hasta.split('-').reverse().join('/') + '. Pide acceso al administrador.');
            limpiar().then(function () { quitar(K); return c.auth.signOut(); }).then(function () { if (!ya) location.reload(); }); return;
          }
          if (!ON) { poner(K, '1'); location.reload(); return; }
        } else if (activo() && !INFO.superadmin) { salir(); return; }
        pintarPill();
      });
    }).catch(function () { revisado = false; });
    try { c.auth.onAuthStateChange(function (ev) { if (ev === 'SIGNED_IN') { revisado = false; setTimeout(function () { revisar(c); }, 300); } if (ev === 'SIGNED_OUT') { INFO = null; pintarPill(); } }); } catch (_) {}
  }

  /* 4) entrar / salir / reiniciar */
  function limpiar() {
    var ks = []; for (var i = 0; i < S.length; i++) { var k = S.key(i); if (/^demo__/.test(k)) ks.push(k); }
    ks.forEach(quitar); quitar(KN);
    // los nombres ya terminan en __demo (el parche no lo vuelve a agregar)
    var borrar = function (n) { return new Promise(function (ok) { try { var q = indexedDB.deleteDatabase(n); q.onsuccess = q.onerror = q.onblocked = function () { ok(); }; setTimeout(ok, 1500); } catch (_) { ok(); } }); };
    if (indexedDB.databases) return indexedDB.databases().then(function (L) { return Promise.all((L || []).filter(function (d) { return /__demo$/.test(d.name || ''); }).map(function (d) { return borrar(d.name); })); }).catch(function () {});
    return Promise.all(['gllr_campo__demo', 'gllr__demo', 'gllr_db__demo', 'gllr_pms__demo'].map(borrar));
  }
  function entrar() {
    if (!INFO || !INFO.superadmin) return alert('Solo el superadministrador puede usar el modo prueba.');
    if (!confirm('¿Entrar al MODO PRUEBA?\nVerás datos reales; nada se guardará.')) return;
    limpiar().then(function () { poner(K, '1'); location.reload(); });
  }
  function salir() { limpiar().then(function () { quitar(K); location.reload(); }); }
  function reiniciar() { if (!confirm('¿Reiniciar la prueba?')) return; limpiar().then(function () { location.reload(); }); }

  /* 5) aviso visible (solo en la ventana principal) */
  var esApp = /campo\.html/.test(location.pathname);
  function css() {
    if (document.getElementById('demoCss')) return;
    var s = document.createElement('style'); s.id = 'demoCss';
    s.textContent = '#demoPill{position:fixed;left:10px;bottom:' + (esApp ? '84px' : '12px') + ';z-index:99990;font:700 12.5px/1.2 -apple-system,"Segoe UI",Roboto,sans-serif;border-radius:999px;box-shadow:0 4px 16px rgba(0,0,0,.35);display:flex;align-items:center;gap:6px;padding:6px 8px 6px 12px}'
      + '#demoPill.on{background:#7c2d12;color:#fff;border:2px solid #FFC20E}#demoPill.off{background:#1f2937;color:#FFC20E;border:1px solid #374151;cursor:pointer;padding:6px 12px;opacity:.85}#demoPill.off:hover{opacity:1}'
      + '#demoPill button{border:none;border-radius:999px;padding:4px 9px;font-weight:700;font-size:11.5px;font-family:inherit;cursor:pointer;background:#FFC20E;color:#1c1500}#demoPill button.s{background:#fff;color:#7c2d12}'
      + '#demoPill small{font-weight:500;opacity:.85}'
      + '#demoChip{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-shrink:0;background:#1c232b;border-bottom:1px solid #FFC20E;color:#FFC20E;padding:4px 12px;font:800 12.5px/1.2 -apple-system,"Segoe UI",Roboto,sans-serif;letter-spacing:.03em}'
      + '#demoChip.off{display:inline-flex;margin-left:auto;margin-right:2px;background:#232930;border:1px solid #39414a;border-radius:999px;padding:4px 7px;font-size:14px;cursor:pointer;opacity:.85}'
      + '#demoChip.off+#net{margin-left:0}'
      + '#demoChip button{border:1px solid #39414a;background:#232930;color:#e9ecef;border-radius:999px;padding:3px 12px;font-weight:700;font-size:12px;font-family:inherit;cursor:pointer}'
      + 'html.demo-on body::after{content:"";position:fixed;inset:0;border:1.5px dashed #FFC20E;pointer-events:none;z-index:99980}';
    document.head.appendChild(s);
  }
  /* en la app: chip dentro de la barra superior (no flota sobre los campos) */
  function chipApp() {
    var h = document.querySelector('header'); if (!h) return false;
    var p = document.getElementById('demoChip');
    var visible = activo() || (INFO && INFO.superadmin);
    if (!visible) { if (p) p.remove(); document.documentElement.classList.remove('demo-on'); return true; }
    var enBarra = activo();
    if (p && (p.parentNode === h) === enBarra) { p.remove(); p = null; }   // cambia de lugar según el estado
    if (!p) { p = document.createElement(enBarra ? 'div' : 'span'); p.id = 'demoChip';
      if (enBarra) h.parentNode.insertBefore(p, h.nextSibling); else h.insertBefore(p, document.getElementById('net') || null); }
    if (activo()) {
      document.documentElement.classList.add('demo-on');
      var cta = INFO && INFO.demo;
      p.className = 'on'; p.onclick = null; p.title = cta ? 'Cuenta de prueba' : 'Modo prueba';
      p.innerHTML = '<span>🧪 ' + (cta ? 'CUENTA DEMO' : 'MODO PRUEBA') + '</span>' + (cta ? '' : '<button>Salir</button>');
      var b = p.querySelector('button'); if (b) b.onclick = function (e) { e.stopPropagation(); if (confirm('¿Salir del MODO PRUEBA?')) salir(); };
    } else {
      document.documentElement.classList.remove('demo-on');
      p.className = 'off'; p.innerHTML = '🧪'; p.title = 'Entrar al modo prueba'; p.onclick = entrar;
    }
    return true;
  }
  function pintarPill() {
    if (!ARRIBA || !document.body) return;
    css();
    if (esApp && chipApp()) return;
    var p = document.getElementById('demoPill');
    var visible = activo() || (INFO && INFO.superadmin);
    if (!visible) { if (p) p.remove(); document.documentElement.classList.remove('demo-on'); return; }
    if (!p) { p = document.createElement('div'); p.id = 'demoPill'; document.body.appendChild(p); }
    if (activo()) {
      document.documentElement.classList.add('demo-on');
      var n = +leer(KN) || 0, cta = INFO && INFO.demo;
      p.className = 'on';
      p.innerHTML = '🧪 MODO PRUEBA <small>· nada se guarda' + (n ? ' · ' + n + ' cambio' + (n === 1 ? '' : 's') + ' simulado' + (n === 1 ? '' : 's') : '') + (cta && INFO.demo_hasta ? ' · vence ' + INFO.demo_hasta.split('-').reverse().join('/') : '') + '</small>'
        + '<button title="Descartar lo hecho en la prueba">↺ Reiniciar</button>' + (cta ? '' : '<button class="s" title="Volver a los datos reales">Salir</button>');
      var b = p.querySelectorAll('button'); b[0].onclick = reiniciar; if (b[1]) b[1].onclick = function () { if (confirm('¿Salir del MODO PRUEBA?')) salir(); };
    } else {
      document.documentElement.classList.remove('demo-on');
      p.className = 'off'; p.title = 'Entrar al modo prueba (solo superadministrador)'; p.innerHTML = '🧪 Prueba'; p.onclick = entrar;
    }
  }

  /* 6) conectar con supabase.js */
  window.GLLR_DEMO = { activo: activo, entrar: entrar, salir: salir, reiniciar: reiniciar, info: null };
  try {
    var sbx = window.supabase, cc = sbx && sbx.createClient;
    if (cc) {
      var nuevo = function () { var c = cc.apply(this, arguments); envolver(c); try { revisar(c); } catch (_) {} return c; };
      try { sbx.createClient = nuevo; } catch (_) {}
      if (window.supabase.createClient !== nuevo) window.supabase = Object.assign({}, sbx, { createClient: nuevo });
    }
  } catch (_) {}
  if (ON) { var marca = function () { document.documentElement.classList.add('demo-on'); pintarPill(); }; if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', marca); else marca(); }
})();
