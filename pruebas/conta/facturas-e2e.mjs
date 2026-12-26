/* facturas-e2e.mjs — la función de borde `facturas` (f10, c11) de punta a
   punta, sin internet: la función contra el banco de pruebas, por la API
   como en Supabase (una PostgREST, un Storage y un Auth de mentira, en
   127.0.0.1, que corren cada llamada EN LA BASE como `authenticated` con los
   claims del JWT de quien llama: las RLS, es_dueno() y las funciones de c11
   son las de verdad), la función `stripe` de p1 de verdad (importada aquí,
   con su base por psql), el Stripe simulado de p1 (stripe-simulado.mjs) con
   un portero delante que sabe restringir los métodos de un Payment Link, y un
   Resend de mentira. Lo que se comprueba:
     · quién puede (sin sesión, sesión mala, sin el código del teléfono, el
       equipo, una acción que no existe, sin documento) y «salud»;
     · el PDF de una factura emitida: el enlace de p1 pedido por la función
       stripe y dejado SOLO por cuenta de banco en Stripe antes de imprimirlo,
       la base que lo da por bueno, el archivo subido al bucket «facturas»
       (con su RLS), registrado con su sha256 y su tamaño, lo que dice el PDF
       por dentro (pdftotext: el número, las fechas, la obra, la retención
       descontada, el total, How to pay, el enlace) y su huella en los
       metadatos; otra vez: el MISMO archivo (no se registra dos veces ni se
       pide otro enlace);
     · el correo: lo que recibe Resend (de, para, copia a Edgar, responder-a,
       asunto, el PDF adjunto que es el registrado, el botón de pago), el
       envío apuntado en la factura; el reenvío; Resend caído; el correo que
       sale y no se apunta (y apuntarlo después con su id de Resend, sin
       volver a mandarlo); que NO escribe en la tabla correos del cartero (en
       producción el dueño solo la lee);
     · Stripe que no deja restringir el enlace (y el PDF sin enlace) y la
       llave sin permiso; el enlace desfasado por un cobro parcial (se pide
       otro y el PDF nuevo es otra versión); la factura de la retención (sin
       enlace); una anulada (ni PDF ni correo); un borrador (no);
     · la función también en Deno (si hay Deno: el binario de DENO, o
       /opt/node22/bin/deno): el mismo PDF, byte a byte, que en Node;
     · ninguna llave en ninguna respuesta;
     · (5-dic, paquete A de C-P3: lo que la auditoría del 5-dic encontró,
       de la F40 a la F46b; fallan con la función de antes) «salud» por GET
       y quién mandaría el correo (sin sesión, un aviso; con la del dueño,
       el de los Ajustes o «falta»); una factura emitida sin el correo de la
       empresa sale cuando el correo se pone DESPUÉS (los Ajustes de hoy), con
       el nombre entre comillas, y FACTURAS_REMITENTE con coma también; uno
       que no vale, CONFIG; el enlace recién creado que Stripe no deja solo
       por cuenta de banco se desactiva (y uno que ya estaba, no); mandarla
       sin enlace; la función stripe sin desplegar es STRIPE_CONFIG; y el
       «Milestone» del PDF es la línea del hito en inglés, también con un
       contenido congelado por la c11 de antes. Y sus retoques (F41b y
       F44d, y la F44c más estricta): salud con la llave anon (un JWT que no
       es una sesión) va por el camino de sin sesión; un enlace que ya
       existía y no se pudo limitar a cuenta de banco no se toca, pero el
       error lo dice («si este enlace aceptaba tarjeta, desactívalo en Cobros
       en línea»).
     · (26-dic, C-P3: la auditoría del 25-dic; de la F47 a la F58; fallan
       con la función de antes, salvo la guarda F56) un Enter en las notas,
       en el «How to pay» o en los términos es un renglón nuevo en el PDF
       (LF y CRLF por la función entera, con unos Ajustes con la forma de
       los de verdad; los otros saltos, con el pintor solo) y no un «?»; lo
       invisible que se cuela al copiar y pegar se quita y los acentos en
       dos piezas salen enteros; los símbolos que la letra de la factura no
       sabe escribir salen «?» y la función AVISA de cuántos y cuáles (un
       «?» escrito no cuenta), también cuando el PDF ya estaba y al enviar,
       sin cambiar la forma de las respuestas; unas notas que no caben en
       una hoja siguen en la siguiente, enteras, con su aviso; «Volver a
       hacer el PDF» de una factura emitida antes con un Enter da un
       archivo limpio (otra versión); y la factura de siempre es el MISMO
       archivo que hacía la función de antes, byte a byte (F56, contra las
       huellas del pintor de antes; y F57 y F57b, contra la función de antes
       de verdad si se le da su carpeta en FACTURAS_ANTES). Y lo que encontró
       la revisión de ese arreglo (F59 y F60; fallan con la función de antes
       y con el arreglo sin estos dos retoques): el selector que el teclado
       del teléfono pega a muchos emojis (U+FE0F, y U+FE0E) se quita sin
       más —el teléfono «☎» con su selector es UN «?» y el aviso dice 1; la
       palomita con el suyo no pinta nada; «©» y «™» salen solos—; y unas
       notas en las que no queda texto (solo lo que se quita, o solo
       espacios) son «sin notas»: el título «Notes» no se pinta.
   Al final deja los PDF y sus páginas en PNG (pdftoppm) en FOTOS_DIR (o en
   el temporal del sistema) para mirarlos.

   Uso: node pruebas/conta/facturas-e2e.mjs [bd=u10e] [plantilla=g9a]
        La base se crea desde la plantilla (la cadena c1..c10 + p1 + s1 ya
        pegada) y se borra al terminar (CONSERVAR=1 la deja). Necesita el
        banco levantado (pruebas/conta/pg17.sh), pdftotext/pdftoppm (poppler)
        y pdf-lib + qrcode: con LIBS=<carpeta con node_modules> los toma de
        ahí; si no, los instala con npm en el temporal del sistema.
        F36 (la función EN DENO, con npm:pdf-lib y npm:qrcode del registro):
        DENO=<ruta del binario de deno> y, detrás de un proxy con su propia
        autoridad, DENO_CERT=<su certificado> (DENO_DIR=<carpeta> para no
        bajarlas cada vez); sin Deno, F36 sale «omitida».
        F57 y F57b (el mismo archivo que la función de antes, factura por
        factura; y «Volver a hacer el PDF» de uno hecho por ella):
        FACTURAS_ANTES=<carpeta con el index.ts y el pdf.ts de antes>, p. ej.
        sacados con git show <commit>:supabase/functions/facturas/…; sin
        ella, salen «omitidas». */
import { spawn, execFileSync } from 'node:child_process';
import http from 'node:http';
import { createRequire } from 'node:module';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import path from 'node:path';
import os from 'node:os';
import { crearSimulador, leerFormulario } from './stripe-simulado.mjs';

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const R = path.resolve(AQUI, '../..');
const BD = process.argv[2] || 'u10e';
const PLANTILLA = process.argv[3] || 'g9a';
const PGPORT = process.env.PGPORT || '5433';
const PG_ENV = { ...process.env, PGHOST: '127.0.0.1', PGPORT, PGPASSWORD: 'editor_sql' };
const P_GW = 8971, P_SIM = 8972, P_STRIPE = 8973, P_RESEND = 8974, P_DENO = 8975;
const LLAVE = 'rk_test_prueba', RESEND_LLAVE = 're_test_llave_de_prueba_u10_0000000000';
const FOTOS = process.env.FOTOS_DIR || path.join(os.tmpdir(), 'mxp-facturas-fotos');
mkdirSync(FOTOS, { recursive: true });
const DENO = process.env.DENO || '/opt/node22/bin/deno';
const HOY = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/New_York', year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date());

const t0 = Date.now();
const log = (m) => console.log(`[${((Date.now() - t0) / 1000).toFixed(1)}s] ${m}`);
const resultados = [], respuestas = [];
function ok(nombre, cond, detalle) {
  resultados.push({ nombre, ok: !!cond });
  console.log(`${cond ? ' ok ' : 'MAL '} ${nombre}${cond ? '' : ' — ' + String(typeof detalle === 'string' ? detalle : JSON.stringify(detalle ?? '')).slice(0, 900)}`);
}

// ---------- las librerías del PDF ----------
function librerias() {
  const probar = (dir) => { try { const rq = createRequire(path.join(dir, 'x.js')); return { PDFLib: rq('pdf-lib'), QRCode: rq('qrcode') }; } catch { return null; } };
  if (process.env.LIBS) { const l = probar(process.env.LIBS); if (l) return l; throw new Error(`LIBS=${process.env.LIBS} no trae pdf-lib y qrcode`); }
  const dir = path.join(os.tmpdir(), 'mxp-facturas-libs');
  let l = probar(dir);
  if (l) return l;
  mkdirSync(dir, { recursive: true });
  if (!existsSync(path.join(dir, 'package.json'))) writeFileSync(path.join(dir, 'package.json'), '{"name":"mxp-facturas-libs","private":true}');
  log(`instalando pdf-lib y qrcode en ${dir} (npm)…`);
  execFileSync('npm', ['install', '--silent', '--no-audit', '--no-fund', 'pdf-lib@1.17.1', 'qrcode@1.5.4'], { cwd: dir, stdio: 'inherit' });
  l = probar(dir);
  if (!l) throw new Error('no pude instalar pdf-lib y qrcode');
  return l;
}

// ---------- la base ----------
const UID = '00000000-0000-4000-a000-000000000001';           // Edgar (el dueño de la semilla del banco)
const CAMPO = '00000000-0000-4000-a000-0000000f1001';          // alguien del equipo (ZZ)
const CORREO_DE = { [UID]: 'zz.edgar@c11-pruebas.invalid', [CAMPO]: 'zz.campo@c11-pruebas.invalid' };
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
const jwt = (sub, aal = 'aal2') => `${b64({ alg: 'HS256', typ: 'JWT' })}.${b64({ sub, role: 'authenticated', aal, exp: 4102444800 })}.firma`;
const carga = (tok) => { try { return JSON.parse(Buffer.from(String(tok).split('.')[1], 'base64url').toString()); } catch { return null; } };
function q(sql) {
  return execFileSync('psql', ['-X', '-At', '-F', '|', '-v', 'ON_ERROR_STOP=1', '-U', 'editor_sql', '-d', BD, '-c', sql], { env: PG_ENV, stdio: ['ignore', 'pipe', 'pipe'] }).toString().trim();
}
function pegar(archivo) {
  execFileSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-U', 'editor_sql', '-d', BD, '-1', '-f', archivo], { env: PG_ENV, stdio: ['ignore', 'pipe', 'pipe'] });
}
function psqlAsync(guion) {
  return new Promise((resolve) => {
    const h = spawn('psql', ['-X', '-q', '-At', '-U', 'editor_sql', '-d', BD, '-f', '-'], { env: PG_ENV });
    let salida = '', error = '';
    h.stdout.on('data', (d) => { salida += d; }); h.stderr.on('data', (d) => { error += d; });
    h.on('close', (codigo) => resolve({ codigo, salida, error }));
    h.stdin.end(guion);
  });
}
const dolar = (s) => { let tag = 'mxp'; while (s.includes(`$${tag}$`)) tag += 'x'; return `$${tag}$${s}$${tag}$`; };
const literal = (v) => v === null || v === undefined ? 'NULL' : typeof v === 'number' || typeof v === 'boolean' ? String(v) : dolar(typeof v === 'string' ? v : JSON.stringify(v));
// una sentencia como quien diga el JWT (authenticated + sus claims), o como el editor (claims vacíos) sin JWT
async function comoQuien(sql, claims) {
  const pre = claims
    ? `select set_config('request.jwt.claims', ${literal(JSON.stringify(claims))}, true) \\gset x_\nset local role authenticated;\n`
    : `select set_config('request.jwt.claims', '', true) as a, set_config('request.jwt.claim.sub', '', true) as b \\gset x_\n`;
  const r = await psqlAsync(`\\set ON_ERROR_STOP 1\n\\set VERBOSITY verbose\nbegin;\n${pre}${sql}\ncommit;\n`);
  if (r.codigo !== 0) {
    const m = r.error.match(/ERROR:\s+([0-9A-Z]{5}):\s+(.*)/);
    const h = r.error.match(/HINT:\s+(.*)/);
    throw Object.assign(new Error(m ? m[2] : r.error.trim().split('\n')[0]), { code: m ? m[1] : 'XX000', hint: h ? h[1] : null });
  }
  return r.salida.trim();
}
const comoEdgar = (sql) => comoQuien(sql, { sub: UID, role: 'authenticated', aal: 'aal2' });
const jsonDe = (t) => { if (!t) return null; try { return JSON.parse(t); } catch { return t; } };

// ---------- la PostgREST, el Storage y el Auth de mentira (SUPABASE_URL) ----------
const objetos = new Map();          // lo que se subió al bucket «facturas»: ruta → bytes
const gw = { rpcFalla: {}, llamadas: [] };
let modStripe = null, modFacturas = null;
const leerCuerpo = (req) => new Promise((ok2) => { const t = []; req.on('data', (d) => t.push(d)); req.on('end', () => ok2(Buffer.concat(t))); });
const JSON_H = { 'Content-Type': 'application/json' };
function errorPostgrest(e) {
  const code = e.code === '42883' ? 'PGRST202' : e.code;
  const estado = code === '42501' ? 403 : code === 'PGRST202' ? 404 : 400;
  return { estado, cuerpo: { code, message: e.message, details: null, hint: e.hint } };
}
async function pasarelaSupabase(req, res) {
  const u = new URL(req.url, `http://127.0.0.1:${P_GW}`);
  const cuerpo = await leerCuerpo(req);
  const tok = String(req.headers.authorization || '').replace(/^Bearer\s+/i, '');
  const c = carga(tok);
  const claims = c && tok.endsWith('.firma') ? { sub: c.sub, role: 'authenticated', aal: c.aal } : null;
  const enviar = (estado, o, cab = JSON_H) => { res.writeHead(estado, cab); res.end(Buffer.isBuffer(o) ? o : JSON.stringify(o)); };
  gw.llamadas.push(`${req.method} ${u.pathname}`);
  try {
    if (u.pathname.startsWith('/sitio/')) {
      const f = path.join(R, u.pathname.slice('/sitio/'.length));
      return existsSync(f) ? enviar(200, readFileSync(f), { 'Content-Type': 'image/png' }) : enviar(404, { error: 'no' });
    }
    if (u.pathname === '/auth/v1/user') {
      if (!claims || !CORREO_DE[claims.sub]) return enviar(401, { code: 401, msg: 'invalid JWT' });
      return enviar(200, { id: claims.sub, email: CORREO_DE[claims.sub], aud: 'authenticated' });
    }
    if (u.pathname === '/functions/v1/stripe') {
      // (5-dic) la función stripe sin desplegar: 404, como Supabase
      if (gw.sinStripe) return enviar(404, { code: 'NOT_FOUND', message: 'Requested function was not found' });
      const r = await modStripe.atender(new Request(`http://127.0.0.1:${P_GW}/functions/v1/stripe`, { method: req.method, headers: { 'Content-Type': 'application/json', Authorization: req.headers.authorization || '' }, body: cuerpo.toString() }));
      return enviar(r.status, Buffer.from(await r.arrayBuffer()));
    }
    if (!claims) return enviar(401, { code: 'PGRST301', message: 'JWT invalid' });
    if (u.pathname.startsWith('/rest/v1/rpc/')) {
      const fn = u.pathname.slice('/rest/v1/rpc/'.length);
      if (!/^[a-z_0-9]+$/.test(fn)) return enviar(404, { code: 'PGRST202', message: 'no' });
      if (gw.rpcFalla[fn]) { const f = gw.rpcFalla[fn]; delete gw.rpcFalla[fn]; return enviar(400, f); }
      const a = JSON.parse(cuerpo.toString() || '{}');
      try {
        const t = await comoQuien(`select (${fn}(${Object.keys(a).map((k) => `${k} => ${literal(a[k])}`).join(', ')}))::text;`, claims);
        return enviar(200, Buffer.from(t || 'null'));
      } catch (e) { const r = errorPostgrest(e); return enviar(r.estado, r.cuerpo); }
    }
    // (5-dic) los Ajustes de hoy (la función lee la empresa de emision_config con la sesión de quien llama: las RLS de verdad)
    if (u.pathname === '/rest/v1/emision_config' && req.method === 'GET') {
      const t = await comoQuien(`select coalesce(json_agg(t), '[]')::text from (select empresa from emision_config where id = 1) t;`, claims);
      return enviar(200, Buffer.from(t));
    }
    if (u.pathname === '/rest/v1/perfiles' && req.method === 'GET') {
      const id = (u.searchParams.get('id') || '').replace(/^eq\./, '');
      const t = await comoQuien(`select coalesce(json_agg(t), '[]')::text from (select rol, activo from perfiles where id::text = ${literal(id)}) t;`, claims);
      return enviar(200, Buffer.from(t));
    }
    if (u.pathname === '/rest/v1/correos' && req.method === 'POST') {
      try {
        await comoQuien(`insert into correos (proyecto_id, para, asunto, tipo, resend_id, enviado_por) select proyecto_id, para, asunto, tipo, resend_id, enviado_por from json_populate_record(null::correos, ${literal(cuerpo.toString())});`, claims);
        return enviar(201, Buffer.from(''));
      } catch (e) { const r = errorPostgrest(e); return enviar(r.estado === 400 && /row-level/.test(e.message) ? 403 : r.estado, r.cuerpo); }
    }
    let m;
    if ((m = u.pathname.match(/^\/storage\/v1\/object\/facturas\/(.+)$/)) && req.method === 'POST') {
      const ruta = decodeURIComponent(m[1]);
      try {
        await comoQuien(`insert into storage.objects (bucket_id, name, owner, metadata) values ('facturas', ${literal(ruta)}, auth.uid(), jsonb_build_object('size', ${cuerpo.length}, 'mimetype', ${literal(String(req.headers['content-type'] || ''))}));`, claims);
      } catch (e) {
        if (e.code === '23505') return enviar(409, { statusCode: '409', error: 'Duplicate', message: 'The resource already exists' });
        return enviar(403, { statusCode: '403', error: 'Unauthorized', message: `new row violates row-level security policy (${e.code})` });
      }
      objetos.set(ruta, cuerpo);
      return enviar(200, { Key: `facturas/${ruta}`, Id: `obj-${objetos.size}` });
    }
    if ((m = u.pathname.match(/^\/storage\/v1\/object\/sign\/facturas\/(.+)$/)) && req.method === 'POST') {
      const ruta = decodeURIComponent(m[1]);
      const t = await comoQuien(`select count(*) from storage.objects where bucket_id = 'facturas' and name = ${literal(ruta)};`, claims);
      if (t !== '1') return enviar(400, { statusCode: '404', error: 'not_found', message: 'Object not found' });
      return enviar(200, { signedURL: `/object/sign/facturas/${m[1]}?token=prueba` });
    }
    return enviar(404, { code: 'PGRST205', message: `no conozco ${req.method} ${u.pathname}` });
  } catch (e) {
    return enviar(500, { message: `pasarela: ${e.message}` });
  }
}

// ---------- Stripe: el simulado de p1 con un portero que sabe restringir los métodos ----------
const sim = crearSimulador({ llave: LLAVE, puerto: P_SIM });
const portero = { restringir: [], falla: null };
async function porteroStripe(req, res) {
  const cuerpo = await leerCuerpo(req);
  const u = new URL(req.url, 'http://x');
  const m = u.pathname.match(/^\/v1\/payment_links\/([^/]+)$/);
  if (req.method === 'POST' && m) {
    const p = leerFormulario(cuerpo.toString());
    if (p.payment_method_types !== undefined) {
      const tipos = [].concat(p.payment_method_types);
      portero.restringir.push({ plink: m[1], tipos, idem: req.headers['idempotency-key'] || null, version: req.headers['stripe-version'] || null });
      if (portero.falla) { const f = portero.falla; portero.falla = null; res.writeHead(f.estado, JSON_H); res.end(JSON.stringify(f.cuerpo)); return; }
      const link = sim.estado.links.get(m[1]);
      if (link && req.headers.authorization === `Bearer ${LLAVE}` && tipos.every((t) => ['us_bank_account', 'card'].includes(t))) link.payment_method_types = tipos;
    }
  }
  const r = await fetch(`http://127.0.0.1:${P_SIM}${req.url}`, { method: req.method, headers: { ...Object.fromEntries(Object.entries(req.headers).filter(([k]) => !['host', 'content-length', 'connection'].includes(k))) }, body: req.method === 'GET' ? undefined : cuerpo });
  res.writeHead(r.status, JSON_H); res.end(Buffer.from(await r.arrayBuffer()));
}

// ---------- Resend de mentira ----------
const rs = { correos: [], idem: new Map(), falla: null, n: 0 };
async function resendFalso(req, res) {
  const cuerpo = await leerCuerpo(req);
  const enviar = (e, o) => { res.writeHead(e, JSON_H); res.end(JSON.stringify(o)); };
  if (req.method !== 'POST' || req.url !== '/emails') return enviar(404, { message: 'not found' });
  if (req.headers.authorization !== `Bearer ${RESEND_LLAVE}`) return enviar(401, { statusCode: 401, name: 'validation_error', message: 'API key is invalid' });
  if (rs.falla) { const f = rs.falla; rs.falla = null; return enviar(f.estado, f.cuerpo); }
  const idem = req.headers['idempotency-key'] || null;
  if (idem && rs.idem.has(idem)) return enviar(200, { id: rs.idem.get(idem) });
  const id = `re_sim_${String(++rs.n).padStart(4, '0')}`;
  rs.correos.push({ id, idem, cuerpo: JSON.parse(cuerpo.toString()) });
  if (idem) rs.idem.set(idem, id);
  return enviar(200, { id });
}

// ---------- la función ----------
const ENTORNO = {
  MXP_BANCO_PRUEBAS: '1', SUPABASE_URL: `http://127.0.0.1:${P_GW}`, SUPABASE_ANON_KEY: 'anon-de-prueba',
  STRIPE_SECRET_KEY: LLAVE, STRIPE_WEBHOOK_SECRET: 'whsec_prueba', STRIPE_RUTINA_SECRETO: 'r'.repeat(40), STRIPE_BASE_URL: `http://127.0.0.1:${P_STRIPE}`,
  MXP_DB_URL: `postgres://editor_sql:editor_sql@127.0.0.1:${PGPORT}/${BD}`,
  RESEND_API_KEY: RESEND_LLAVE, RESEND_BASE_URL: `http://127.0.0.1:${P_RESEND}`,
  FACTURAS_REMITENTE: 'ZZ Electric C11 PRUEBA <billing@c11-pruebas.invalid>', FACTURAS_SITIO: `http://127.0.0.1:${P_GW}/sitio/`,
};
let denoUrl = null;
async function llamar(cuerpo, { tok = jwt(UID), deno = false } = {}) {
  const headers = { 'Content-Type': 'application/json' };
  if (tok) headers.Authorization = `Bearer ${tok}`;
  let r;
  if (deno) r = await fetch(`${denoUrl}/functions/v1/facturas`, { method: 'POST', headers, body: JSON.stringify(cuerpo) });
  else r = await modFacturas.atender(new Request('http://127.0.0.1/functions/v1/facturas', { method: 'POST', headers, body: JSON.stringify(cuerpo) }));
  const texto = await r.text();
  respuestas.push(texto);
  let j = null; try { j = JSON.parse(texto); } catch { /* sin json */ }
  return { estado: r.status, j: j || {} };
}
// la base de la función stripe en este proceso: psql, cada llamada en su transacción, sin claims (como su abrirBase)
const baseStripe = {
  async rpc(fn, args) {
    if (!/^fn_stripe_[a-z_]+$/.test(fn)) throw Object.assign(new Error(`función que no es de p1: ${fn}`), { code: '42501' });
    const t = await comoQuien(`select (${fn}(${Object.keys(args).map((k) => `${k} => ${literal(args[k])}`).join(', ')}))::text;`, null);
    return jsonDe(t);
  },
  async quien(t) {
    const c = carga(t);
    if (!c || !/^[0-9a-f-]{36}$/.test(c.sub ?? '')) return null;
    const r = q(`select rol || '|' || coalesce(activo, true) from perfiles where id = '${c.sub}'`);
    const [rol, activo] = r.split('|');
    return rol ? { id: c.sub, rol, activo: activo === 't' || activo === 'true' } : null;
  },
};

// ---------- utilidades de la escena ----------
const sha = (b) => createHash('sha256').update(b).digest('hex');
const documento = async (id) => jsonDe(await comoEdgar(`select fn_emision_documento(${literal(id)})::text;`));
async function borrador(p) { return jsonDe(await comoEdgar(`select fn_emision_borrador(${literal(p)})::text;`)); }
async function emitir(id, op = {}) {
  const d = await documento(id);
  return jsonDe(await comoEdgar(`select fn_emision_emitir(${literal(id)}, ${literal(d.visto)}, ${literal(op)})::text;`));
}
function textoPdf(bytes, nombre) {
  const f = path.join(FOTOS, `${nombre}.pdf`);
  writeFileSync(f, bytes);
  try { execFileSync('pdftoppm', ['-r', '90', '-png', f, path.join(FOTOS, nombre)], { stdio: 'ignore' }); } catch { /* sin poppler: sin fotos */ }
  try { return execFileSync('pdftotext', ['-layout', f, '-'], { stdio: ['ignore', 'pipe', 'ignore'] }).toString(); } catch { return ''; }
}
const infoPdf = (nombre) => { try { return execFileSync('pdfinfo', [path.join(FOTOS, `${nombre}.pdf`)]).toString(); } catch { return ''; } };
const hijos = [];

// =====================================================================
(async () => {
  // ---- la base ----
  log(`base ${BD} desde ${PLANTILLA}`);
  const crear = () => {
    try { execFileSync('psql', ['-X', '-q', '-U', 'editor_sql', '-d', 'postgres', '-c', `drop database if exists ${BD}`, '-c', `create database ${BD} template ${PLANTILLA} owner editor_sql`], { env: PG_ENV, stdio: 'pipe' }); }
    catch {
      execFileSync('runuser', ['-u', 'postgres', '--', 'psql', '-X', '-q', '-h', '/var/run/postgresql', '-p', PGPORT, '-c', `drop database if exists ${BD}`, '-c', `create database ${BD} template ${PLANTILLA} owner editor_sql`, '-c', `grant create on database ${BD} to editor_sql`], { stdio: 'pipe' });
    }
  };
  crear();
  pegar(path.join(R, 'docs/conta/c11-emision.sql'));
  pegar(path.join(AQUI, 'correos-replica.sql'));
  q(`insert into auth.users (id, email) values ('${CAMPO}', 'zz.campo@c11-pruebas.invalid') on conflict (id) do nothing`);
  q(`insert into perfiles (id, nombre, rol, activo) values ('${CAMPO}', 'Zzcampo C11 PRUEBA', 'campo', true) on conflict (id) do update set rol = 'campo', activo = true`);
  q(`select fn_mapeo_confirmar('tipo_proyecto', null)`);
  q(`update stripe_config set acepta_prueba = true where id = 1`);
  q(`insert into proyectos (id, tipo, nombre, estado, cliente, direccion, cliente_email) values
       ('u10-prueba-a', 'comercial', 'C11 PRUEBA Oficina Uno', 'ejecucion', 'ZZ Cliente Uno', '1 ZZ Test Rd, Testville, FL 00000', 'zz.uno@c11-pruebas.invalid'),
       ('u10-prueba-b', 'residencial', 'C11 PRUEBA Casa Dos', 'ejecucion', 'ZZ Cliente Dos', '2 ZZ Test Rd, Testville, FL 00000', 'zz.dos@c11-pruebas.invalid')`);
  q(`insert into finanzas_proyecto (proyecto_id, contrato) values ('u10-prueba-a', 18500.55), ('u10-prueba-b', 4000.00)`);
  q(`insert into hitos (id, proyecto_id, titulo, condicion, monto, estado, orden, es_deposito) overriding system value values
       (-1010100001, 'u10-prueba-a', 'C11 PRUEBA Rough-in', 'Due upon passing the rough-in inspection', 1234.57, 'pendiente', 1, false),
       (-1010100002, 'u10-prueba-a', 'C11 PRUEBA Trim-out', null, 17265.98, 'pendiente', 2, false),
       (-1010100003, 'u10-prueba-b', 'C11 PRUEBA Deposit', 'Due at contract signing', 1200.00, 'pendiente', 0, true),
       (-1010100004, 'u10-prueba-b', 'C11 PRUEBA Final', null, 2800.00, 'pendiente', 1, false)`);
  // (5-dic, paquete A de C-P3) una obra de servicio con tres hitos para lo nuevo: el remitente, el enlace que no se deja solo por
  // cuenta de banco, y un hito con el título y la condición en español (como los arma la app)
  q(`insert into proyectos (id, tipo, nombre, estado, cliente, direccion, cliente_email) values
       ('u10-prueba-c', 'servicio', 'C11 PRUEBA Taller Tres', 'ejecucion', 'ZZ Cliente Tres', '3 ZZ Test Rd, Testville, FL 00000', 'zz.tres@c11-pruebas.invalid')`);
  q(`insert into hitos (id, proyecto_id, titulo, condicion, monto, estado, orden, es_deposito) overriding system value values
       (-1010100005, 'u10-prueba-c', 'C11 PRUEBA Panel upgrade', null, 640.00, 'pendiente', 1, false),
       (-1010100006, 'u10-prueba-c', 'C11 PRUEBA Service call', null, 185.00, 'pendiente', 2, false),
       (-1010100007, 'u10-prueba-c', 'Pago único al completar', 'Al completar el trabajo', 500.00, 'pendiente', 3, false),
       (-1010100008, 'u10-prueba-c', 'C11 PRUEBA Trip charge', null, 95.00, 'pendiente', 4, false)`);
  await comoEdgar(`select fn_emision_config(${literal({ corte: HOY, empresa: { nombre: 'ZZ Electric C11 PRUEBA, Inc.', licencia: 'ZZ-0000', direccion: '100 ZZ Test Ave, Testville, FL 00000', telefono: '(000) 000-0000', correo: 'billing@c11-pruebas.invalid', web: 'c11-pruebas.invalid' }, como_pagar: 'Check payable to ZZ Electric C11 PRUEBA, Inc. Please write the invoice number on the check.' })});`);
  await comoEdgar(`select fn_emision_obra('{"proyecto_id":"u10-prueba-a","retencion_pct":10}');`);

  // ---- los servidores y la función ----
  Object.assign(process.env, ENTORNO);
  await sim.escuchar();
  const servir = (fn, p) => new Promise((ok2) => { const s = http.createServer(fn); hijos.push({ kill: () => s.close() }); s.listen(p, '127.0.0.1', ok2); });
  await servir(pasarelaSupabase, P_GW); await servir(porteroStripe, P_STRIPE); await servir(resendFalso, P_RESEND);
  const errorOriginal = console.error; let salidaFn = '';
  console.error = (...a) => { salidaFn += a.map(String).join(' ') + '\n'; };
  modStripe = await import(pathToFileURL(path.join(R, 'supabase/functions/stripe/index.ts')).href);
  modStripe.usarBaseDePruebas(baseStripe);
  modFacturas = await import(pathToFileURL(path.join(R, 'supabase/functions/facturas/index.ts')).href);
  modFacturas.usarLibreriasDePruebas(librerias());

  // ---- quién puede ----
  let r = await llamar({ accion: 'salud' }, { tok: null });
  ok('F01 salud sin sesión: ok, con Resend, la llave de Stripe en modo prueba, el sitio y nada que falte', r.estado === 200 && r.j.ok === true && r.j.resend === true && r.j.stripe === 'prueba' && r.j.banco_de_pruebas === true && Array.isArray(r.j.falta) && r.j.falta.length === 0, r.j);
  r = await llamar({ accion: 'pdf', documento: '00000000-0000-4000-8000-000000000000' }, { tok: null });
  ok('F02 sin sesión → 401 SESION', r.estado === 401 && r.j.codigo === 'SESION', r.j);
  r = await llamar({ accion: 'pdf', documento: '00000000-0000-4000-8000-000000000000' }, { tok: jwt(UID).replace(/firma$/, 'mala') });
  ok('F03 una sesión que Auth no reconoce → 401 SESION', r.estado === 401 && r.j.codigo === 'SESION', r.j);
  r = await llamar({ accion: 'pdf', documento: '00000000-0000-4000-8000-000000000000' }, { tok: jwt(UID, 'aal1') });
  ok('F04 sin el código del teléfono (aal1) → 403 MFA, en llano', r.estado === 403 && r.j.codigo === 'MFA' && /código del teléfono/.test(r.j.error), r.j);
  r = await llamar({ accion: 'pdf', documento: '00000000-0000-4000-8000-000000000000' }, { tok: jwt(CAMPO) });
  ok('F05 alguien del equipo (aal2) → 403 NO_DUENO: «solo Edgar»', r.estado === 403 && r.j.codigo === 'NO_DUENO' && /solo Edgar/.test(r.j.error), r.j);
  r = await llamar({ accion: 'borrar', documento: '00000000-0000-4000-8000-000000000000' });
  ok('F06 una acción que no existe → 400 ACCION con las que hay', r.estado === 400 && r.j.codigo === 'ACCION' && /pdf, enviar, ver y salud/.test(r.j.error), r.j);
  r = await llamar({ accion: 'pdf' });
  ok('F07 sin documento → 400 FORMA', r.estado === 400 && r.j.codigo === 'FORMA', r.j);

  // ---- un borrador no tiene PDF ----
  const bA = await borrador({ forma: 'hito', hito_id: -1010100001 });
  const docA = bA.documento.id;
  r = await llamar({ accion: 'pdf', documento: docA });
  ok('F08 un borrador → 409 MX008 «emítela primero»', r.estado === 409 && r.j.codigo === 'MX008' && /Emítela primero/.test(r.j.error), r.j);

  // ---- el PDF de una factura emitida ----
  const eA = await emitir(docA);
  ok('F09 (escena) emitida la del hito: MXP-AAAA-0001, $1,234.57 con 10 % retenido, a pagar $1,111.11', eA.estado === 'emitida' && /^MXP-\d{4}-0001$/.test(eA.numero) && Number(eA.a_pagar) === 1111.11, eA);
  const plinksAntes = sim.estado.links.size;
  r = await llamar({ accion: 'pdf', documento: docA });
  const pA = r.j.pdf || {};
  const dA = await documento(docA);
  const enlA = q(`select id || '|' || plink || '|' || url || '|' || estado || '|' || monto || '|' || con_retencion from stripe_enlaces where factura_id = ${eA.factura_id} order by creado_el desc limit 1`).split('|');
  ok('F10 pdf: ok, registrado (n 1) con su ruta <año>/<número>/<número>-<sha>.pdf, y una dirección firmada para verlo',
    r.estado === 200 && r.j.ok && r.j.ya_estaba === false && pA.n === 1 && new RegExp(`^${HOY.slice(0, 4)}/${eA.numero}/${eA.numero}-[0-9a-f]{12}\\.pdf$`).test(pA.ruta) && /\/storage\/v1\/object\/sign\/facturas\//.test(r.j.url || ''), r.j);
  ok('F11 el enlace lo armó p1 (stripe_enlaces activo, sin retención, por lo que debe el libro: 1111.11) por la función stripe',
    enlA[3] === 'activo' && enlA[4] === '1111.11' && enlA[5] === 'false' && sim.estado.links.size === plinksAntes + 1 && r.j.enlace && r.j.enlace.enlace_id === enlA[0] && r.j.enlace.url === enlA[2], { enlA, enlace: r.j.enlace });
  const linkA = sim.estado.links.get(enlA[1]);
  ok('F12 en Stripe quedó SOLO por cuenta de banco antes de imprimirlo (POST /v1/payment_links/{plink}, con Idempotency-Key y la versión fija)',
    linkA && JSON.stringify(linkA.payment_method_types) === '["us_bank_account"]' && portero.restringir.length === 1 && portero.restringir[0].plink === enlA[1] && /^mxp-facturas-ach-plink_/.test(portero.restringir[0].idem || '') && portero.restringir[0].version === '2026-09-30.endive' && linkA._monto === 111111,
    { tipos: linkA && linkA.payment_method_types, portero: portero.restringir });
  const objA = objetos.get(pA.ruta);
  ok('F13 el archivo está en el bucket «facturas» (insertado con la RLS del dueño), su sha256 y su tamaño son los registrados',
    objA && sha(objA) === pA.sha256 && objA.length === pA.bytes && q(`select (metadata->>'size')::bigint from storage.objects where bucket_id = 'facturas' and name = '${pA.ruta}'`) === String(pA.bytes), pA);
  ok('F14 la base lo apuntó con el enlace impreso (solo us_bank_account) y la huella del documento',
    dA.pdfs.length === 1 && dA.pdfs[0].pago && JSON.stringify(dA.pdfs[0].pago.metodos) === '["us_bank_account"]' && dA.pdfs[0].pago.url === enlA[2] && q(`select huella = (select huella from emision_documentos where id = '${docA}') from emision_pdfs where id = '${pA.id}'`) === 't', dA.pdfs);
  const tA = textoPdf(objA, 'f-hito');
  const lin = tA.replace(/\s+/g, ' ');
  ok('F15 lo que dice el PDF (en inglés): INVOICE, el número, la fecha, Due on receipt, a quién, la obra, la línea del hito, Subtotal $1,234.57, «Less retainage held (10%) -$123.46», «Amount due $1,111.11», How to pay y el enlace con lo que cobra ($1,111.11)',
    /INVOICE/.test(lin) && lin.includes(`No. ${eA.numero}`) && /Date [A-Z][a-z]{2} \d{1,2}, \d{4}/.test(lin) && /Due on receipt/.test(lin) && /ZZ Cliente Uno/.test(lin) && /C11 PRUEBA Oficina Uno/.test(lin) &&
    /C11 PRUEBA Rough-in/.test(lin) && /Subtotal \$1,234\.57/.test(lin) && /Less retainage held \(10%\) -\$123\.46/.test(lin) && /Amount due \$1,111\.11/.test(lin) && /HOW TO PAY/.test(lin) && lin.includes(enlA[2]) && /Pay \$1,111\.11 online by bank transfer \(ACH\)/.test(lin) && !/balance due today/.test(lin) && /Progress billing #1/.test(lin), lin.slice(0, 1500));
  ok('F15b (12-nov) con el enlace dice lo que manda la base del pago en línea («Online payment is by bank account (ACH) only.»), cita su número y NO ofrece tarjeta en ninguna parte',
    /Online payment is by bank account \(ACH\) only\./.test(lin) && lin.includes(`Please reference invoice ${eA.numero}.`) && !/card/i.test(lin), lin.slice(-900));
  ok('F16 los metadatos del PDF: el título «Invoice <número>», en inglés, y la huella del contenido en las palabras clave', (() => { const i = infoPdf('f-hito'); return i.includes(`Invoice ${eA.numero}`) && i.includes(`c11:${dA.huella}`); })(), infoPdf('f-hito'));
  r = await llamar({ accion: 'pdf', documento: docA });
  ok('F17 otra vez: el MISMO archivo (ya_estaba), sin otro registro, sin otro objeto y con el mismo enlace (la restricción es idempotente)',
    r.estado === 200 && r.j.ya_estaba === true && r.j.pdf.id === pA.id && (await documento(docA)).pdfs.length === 1 && objetos.size === 1 && sim.estado.links.size === plinksAntes + 1 && r.j.enlace.url === enlA[2], r.j);
  r = await llamar({ accion: 'ver', documento: docA });
  ok('F18 ver: la dirección firmada del último PDF', r.estado === 200 && r.j.pdf.id === pA.id && /token=/.test(r.j.url || ''), r.j);

  // ---- el correo ----
  r = await llamar({ accion: 'enviar', documento: docA, mensaje: 'The rough-in inspection passed today.' });
  const c1 = rs.correos[0] || { cuerpo: {} };
  const adj = (c1.cuerpo.attachments || [])[0] || {};
  // (5-dic) el remitente de FACTURAS_REMITENTE sale con el nombre entre comillas: «"ZZ Electric C11 PRUEBA" <billing@…>»
  ok('F19 enviar: ok, un correo a Resend: de la casa (FACTURAS_REMITENTE, con el nombre entre comillas), para el cliente de la obra, copia a Edgar (su sesión), responder-a la empresa, asunto «Invoice … from …»',
    r.estado === 200 && r.j.ok && rs.correos.length === 1 && c1.cuerpo.from === '"ZZ Electric C11 PRUEBA" <billing@c11-pruebas.invalid>' && JSON.stringify(c1.cuerpo.to) === '["zz.uno@c11-pruebas.invalid"]' &&
    JSON.stringify(c1.cuerpo.cc) === '["zz.edgar@c11-pruebas.invalid"]' && c1.cuerpo.reply_to === 'billing@c11-pruebas.invalid' && c1.cuerpo.subject === `Invoice ${eA.numero} from ZZ Electric C11 PRUEBA, Inc.`, { r: r.j, correo: { ...c1.cuerpo, html: undefined, text: undefined, attachments: undefined } });
  ok('F20 …con el PDF adjunto («Invoice-<número>.pdf») que es EL REGISTRADO (mismo sha256), y el cuerpo en inglés con el botón de pago y el mensaje de Edgar',
    adj.filename === `Invoice-${eA.numero}.pdf` && sha(Buffer.from(adj.content || '', 'base64')) === pA.sha256 && c1.cuerpo.html.includes(enlA[2]) && /Pay \$1,111\.11 by bank transfer/.test(c1.cuerpo.html) &&
    /The rough-in inspection passed today\./.test(c1.cuerpo.html) && /How to pay/.test(c1.cuerpo.html) && /assets\/membrete-email\.png/.test(c1.cuerpo.html) && /Amount due: \$1,111\.11/.test(c1.cuerpo.text) &&
    /Online payment is by bank account \(ACH\) only\./.test(c1.cuerpo.html) && c1.cuerpo.text.includes(`Please reference invoice ${eA.numero}.`) && !/card/i.test(c1.cuerpo.html + c1.cuerpo.text), c1.cuerpo.text);
  const dA2 = await documento(docA);
  ok('F21 el envío quedó en la factura (n 1, correo, para, cc, asunto, el id de Resend, el PDF), sin avisos',
    dA2.envios.length === 1 && dA2.envios[0].resend_id === c1.id && dA2.envios[0].pdf_id === pA.id && dA2.envios[0].cc === 'zz.edgar@c11-pruebas.invalid' && r.j.envio.n === 1 && r.j.reenvio === false &&
    r.j.avisos.length === 0, { envios: dA2.envios, r: r.j });
  r = await llamar({ accion: 'enviar', documento: docA, para: 'zz.otro@c11-pruebas.invalid', cc: 'zz.pm@c11-pruebas.invalid' });
  ok('F22 reenviar (a otro, con otra copia): otro correo (otra llave de idempotencia), n 2, reenvio = true, el mismo PDF',
    r.estado === 200 && rs.correos.length === 2 && rs.correos[1].idem !== rs.correos[0].idem && r.j.envio.n === 2 && r.j.reenvio === true && JSON.stringify(rs.correos[1].cuerpo.cc) === '["zz.edgar@c11-pruebas.invalid","zz.pm@c11-pruebas.invalid"]' && r.j.pdf.id === pA.id, r.j);
  rs.falla = { estado: 500, cuerpo: { statusCode: 500, name: 'application_error', message: 'Resend simulado: caído a propósito' } };
  r = await llamar({ accion: 'enviar', documento: docA });
  ok('F23 Resend caído: 502 RESEND en llano y no se apunta ningún envío', r.estado === 502 && r.j.codigo === 'RESEND' && (await documento(docA)).envios.length === 2, r.j);
  r = await llamar({ accion: 'enviar', documento: docA, para: 'no-es-un-correo' });
  ok('F24 un «para» que no es un correo: 400 FORMA, sin mandar nada', r.estado === 400 && r.j.codigo === 'FORMA' && rs.correos.length === 2, r.j);
  gw.rpcFalla.fn_emision_envio = { code: '55P03', message: 'canceling statement due to lock timeout', details: null, hint: null };
  r = await llamar({ accion: 'enviar', documento: docA });
  const id3 = r.j.datos && r.j.datos.resend_id;
  ok('F25 el correo sale y no se apunta: 500 SIN_APUNTAR con el id de Resend en datos (para apuntarlo sin volver a mandarlo)', r.estado === 500 && r.j.codigo === 'SIN_APUNTAR' && id3 === rs.correos[2].id && /no se vuelve a mandar/.test(r.j.error), r.j);
  const ap = jsonDe(await comoEdgar(`select fn_emision_envio(${literal(docA)}, ${literal({ medio: 'correo', para: r.j.datos.para, cc: r.j.datos.cc, asunto: r.j.datos.asunto, resend_id: id3, pdf_id: r.j.datos.pdf_id })})::text;`));
  ok('F26 …y apuntarlo con ese id (lo que hace «Apuntar el envío» de la pantalla): n 3, sin otro correo', ap.envio.n === 3 && rs.correos.length === 3, ap);
  r = await llamar({ accion: 'enviar', documento: docA });
  ok('F27 la tabla correos (del cartero, la otra sesión; en producción el dueño solo la lee) no se toca: ninguna llamada a /rest/v1/correos en todos los envíos, 0 filas, y el envío n 4 sin avisos',
    r.estado === 200 && r.j.envio.n === 4 && r.j.avisos.length === 0 && !gw.llamadas.some((l) => /\/rest\/v1\/correos$/.test(l)) && q(`select count(*) from correos`) === '0', { r: r.j, llamadas: gw.llamadas.filter((l) => /correos/.test(l)) });

  // ---- Stripe no deja restringir el enlace; la llave sin permiso ----
  const bB = await borrador({ forma: 'hito', hito_id: -1010100003 });
  const eB = await emitir(bB.documento.id);
  portero.falla = { estado: 400, cuerpo: { error: { type: 'invalid_request_error', message: 'Received unknown parameter: payment_method_types', param: 'payment_method_types' } } };
  r = await llamar({ accion: 'pdf', documento: bB.documento.id });
  ok('F28 Stripe no deja restringir el enlace a cuenta de banco: 502 STRIPE_ACH, en llano, y NO se registra ningún PDF', r.estado === 502 && r.j.codigo === 'STRIPE_ACH' && /solo por cuenta de banco/.test(r.j.error) && (await documento(bB.documento.id)).pdfs.length === 0, r.j);
  r = await llamar({ accion: 'pdf', documento: bB.documento.id, sin_enlace: true });
  const tB = textoPdf(objetos.get(r.j.pdf && r.j.pdf.ruta) || Buffer.alloc(0), 'f-deposito-sin-enlace');
  ok('F29 …el PDF sin enlace (sin_enlace): registrado sin pago en línea, dice «Deposit» y How to pay, ningún buy.stripe ni enlace del simulado, con su aviso',
    r.estado === 200 && r.j.enlace === null && JSON.stringify((await documento(bB.documento.id)).pdfs[0].pago) === '{}' && /Deposit/.test(tB) && /HOW TO PAY/.test(tB) && !/pagar\/plink_/.test(tB) && r.j.avisos.some((a) => /lo pediste así/.test(a)) &&
    !/Online payment is by bank account/.test(tB), r.j);
  sim.estado.sinPermiso.push({ ruta: '/v1/payment_links/', metodo: 'POST', rak: 'rak_payment_link_write' });
  r = await llamar({ accion: 'pdf', documento: bB.documento.id });
  ok('F30 la llave sin permiso de escribir Payment Links: 502 STRIPE_PERMISO en llano', r.estado === 502 && r.j.codigo === 'STRIPE_PERMISO' && /Payment Links: Write/.test(r.j.error), r.j);
  sim.estado.sinPermiso.length = 0;
  r = await llamar({ accion: 'pdf', documento: bB.documento.id });
  ok('F31 con permiso otra vez: PDF nuevo (n 2, otro nombre) con el enlace, solo por cuenta de banco', r.estado === 200 && r.j.pdf.n === 2 && r.j.enlace && JSON.stringify(sim.estado.links.get(q(`select plink from stripe_enlaces where factura_id = ${eB.factura_id} and estado = 'activo'`)).payment_method_types) === '["us_bank_account"]', r.j);

  // ---- el enlace desfasado: un cobro parcial cambia lo que el libro debe ----
  await comoEdgar(`select fn_cobro_registrar(${literal({ fecha: HOY, monto: '100.00', medio: 'cheque', referencia: 'ZZ-U10', aplicaciones: [{ factura_id: eA.factura_id, monto: '100.00' }] })});`);
  r = await llamar({ accion: 'pdf', documento: docA });
  const enlA2 = q(`select plink || '|' || url || '|' || monto from stripe_enlaces where factura_id = ${eA.factura_id} and estado = 'activo'`).split('|');
  ok('F32 tras un cobro de $100.00 el enlace vivo cobraba de más: p1 lo reemplaza (el viejo, inactivo en Stripe), el nuevo cobra 1011.11, solo ACH, y el PDF es otra versión con la nueva dirección',
    r.estado === 200 && r.j.pdf.n === 2 && enlA2[2] === '1011.11' && enlA2[0] !== enlA[1] && sim.estado.links.get(enlA[1]).active === false && JSON.stringify(sim.estado.links.get(enlA2[0]).payment_method_types) === '["us_bank_account"]' &&
    (() => { const t = textoPdf(objetos.get(r.j.pdf.ruta), 'f-hito-v2').replace(/\s+/g, ' '); return t.includes(enlA2[1]) && /Pay \$1,011\.11 online by bank transfer \(ACH\)/.test(t) && /balance due today/.test(t) &&
      /Invoice amount due \$1,111\.11/.test(t) && /Balance due today \$1,011\.11/.test(t) && !/Amount due \$1,111\.11/.test(t); })(), { r: r.j, enlA2 });
  r = await llamar({ accion: 'enviar', documento: docA });
  const cV = rs.correos[rs.correos.length - 1].cuerpo;
  ok('F32b …y el correo: el botón dice lo que cobra el enlace ($1,011.11), que es el saldo de hoy, y la fila grande es «Balance due today» (la factura, «Invoice amount due»)', r.estado === 200 && /Pay \$1,011\.11 by bank transfer/.test(cV.html) && /balance due today/.test(cV.html) && cV.html.includes(enlA2[1]) &&
    /Invoice amount due: \$1,111\.11/.test(cV.text) && /Balance due today: \$1,011\.11/.test(cV.text) && !/^Amount due:/m.test(cV.text), cV.text);

  // ---- la de la retención: sin enlace propio ----
  const bR = await borrador({ forma: 'retencion', proyecto_id: 'u10-prueba-a' });
  const eR = await emitir(bR.documento.id);
  const n0 = portero.restringir.length;
  r = await llamar({ accion: 'pdf', documento: bR.documento.id });
  const tR = textoPdf(objetos.get(r.j.pdf && r.j.pdf.ruta) || Buffer.alloc(0), 'f-retencion');
  ok('F33 la factura de la retención: PDF sin enlace (ni se pide a p1), «Retainage release», «Retainage released $123.46» y el total', r.estado === 200 && r.j.enlace === null && portero.restringir.length === n0 &&
    /Retainage release/.test(tR) && /Retainage released\s+\$123\.46/.test(tR) && /Amount due\s+\$123\.46/.test(tR) && eR.estado === 'emitida', r.j);
  const tRl = tR.replace(/\s+/g, ' ');
  ok('F33a (12-nov) su número es de SU serie (MXP-R-AAAA-0001: no es una fila de facturas) y el PDF cita lo que reclama (la factura del hito), no su propio número; ni pago en línea ni tarjeta',
    /^MXP-R-\d{4}-0001$/.test(eR.numero) && tRl.includes(`No. ${eR.numero}`) && tRl.includes(`Please reference invoice ${eA.numero}.`) && !tRl.includes(`Please reference invoice ${eR.numero}`) && !/Online payment|online by bank transfer|card/i.test(tRl), { numero: eR.numero, texto: tRl.slice(-700) });
  const nCorreos = rs.correos.length;
  r = await llamar({ accion: 'enviar', documento: bR.documento.id });
  const cR = (rs.correos[rs.correos.length - 1] || { cuerpo: {} }).cuerpo;
  ok('F33c …y su correo: sin botón de pago, dice que libera la retención de la factura del hito y que se cite esa',
    r.estado === 200 && rs.correos.length === nCorreos + 1 && !/by bank transfer<\/a>/.test(cR.html || '') && (cR.text || '').includes(`It releases the retainage withheld on invoice ${eA.numero}.`) && (cR.text || '').includes(`Please reference invoice ${eA.numero}.`), cR.text);
  ok('F33b …su «How to pay» (el de la casa, sin hablar de enlaces) sale igual y sin aviso; uno que hablara de «the secure link» avisaría en un PDF sin enlace',
    /Check payable to ZZ Electric C11 PRUEBA, Inc\./.test(tR) && !(r.j.avisos || []).length && modFacturas._probar.hablaDeEnlace('Bank transfer (ACH): use the secure link in the email.') === true &&
    modFacturas._probar.hablaDeEnlace('Pay online with the button') === true && modFacturas._probar.hablaDeEnlace('Check payable to ZZ Electric C11 PRUEBA, Inc. Please write the invoice number on the check.') === false, r.j);

  // ---- anulada: ni PDF ni correo ----
  const bT = await borrador({ forma: 'tm', proyecto_id: 'u10-prueba-b', lineas: [{ descripcion: 'Electrician labor', tipo: 'horas', cantidad: '8', unidad: 'hr', precio: '85.00' }, { descripcion: 'Wire, boxes and connectors', tipo: 'material', cantidad: '1', precio: '412.37', detalle: 'Per supplier receipt' }] });
  const eT = await emitir(bT.documento.id);
  r = await llamar({ accion: 'pdf', documento: bT.documento.id });
  const tT = textoPdf(objetos.get(r.j.pdf.ruta), 'f-tm');
  ok('F34 una T&M: QTY/RATE/AMOUNT con «8 hr» a $85.00 = $680.00, el material y «Time & materials»', r.estado === 200 && /Time & materials/.test(tT) && /8 hr\s+\$85\.00\s+\$680\.00/.test(tT) && /\$412\.37/.test(tT) && /Amount due\s+\$1,092\.37/.test(tT), tT.slice(0, 1200));
  await comoEdgar(`select fn_emision_anular(${literal(bT.documento.id)}, 'ZZ prueba: se facturó a la obra equivocada', null);`);
  r = await llamar({ accion: 'pdf', documento: bT.documento.id });
  const r2 = await llamar({ accion: 'enviar', documento: bT.documento.id });
  ok('F35 una anulada: ni PDF ni correo (409 MX008 con su nota de crédito)', r.estado === 409 && r.j.codigo === 'MX008' && /anulada \(nota de crédito NC-/.test(r.j.error) && r2.estado === 409 && rs.correos.length === 6 && eT.estado === 'emitida', { r: r.j, r2: r2.j });

  // =====================================================================
  // (5-dic, paquete A de C-P3) LO QUE ENCONTRÓ LA AUDITORÍA DEL 5-dic (cp3b, H01 a H17): FALLAN con la función de antes
  // =====================================================================
  const EMPRESA = { nombre: 'ZZ Electric C11 PRUEBA, Inc.', licencia: 'ZZ-0000', direccion: '100 ZZ Test Ave, Testville, FL 00000', telefono: '(000) 000-0000', correo: 'billing@c11-pruebas.invalid', web: 'c11-pruebas.invalid' };
  const { correo: _sinCorreo, ...EMPRESA_SIN_CORREO } = EMPRESA;
  const ajustes = (p) => comoEdgar(`select fn_emision_config(${literal(p)});`);
  const llamarGet = async (qs, tok = null) => {
    const r0 = await modFacturas.atender(new Request(`http://127.0.0.1/functions/v1/facturas${qs}`, { method: 'GET', headers: tok ? { Authorization: `Bearer ${tok}` } : {} }));
    const t = await r0.text(); respuestas.push(t);
    let j = null; try { j = JSON.parse(t); } catch { /* sin json */ }
    return { estado: r0.status, j: j || {}, cors: r0.headers.get('access-control-allow-methods') || '' };
  };
  // ---- «salud» desde el navegador, y quién mandaría el correo ----
  r = await llamarGet('?accion=salud');
  ok('F40 salud también por GET (…/functions/v1/facturas?accion=salud, desde el navegador): 200, la versión de hoy, FACTURAS_REMITENTE «puesto» sin enseñarlo, nada que falte; CORS deja GET',
    r.estado === 200 && r.j.ok === true && r.j.version === 'facturas 2026-12-26.1' && r.j.remitente === 'FACTURAS_REMITENTE (puesto)' && Array.isArray(r.j.falta) && r.j.falta.length === 0 && /GET/.test(r.cors) &&
    !JSON.stringify(r.j).includes('billing@c11-pruebas.invalid'), r);
  delete process.env.FACTURAS_REMITENTE;
  const sinSesion = await llamarGet('?accion=salud');
  const conSesion = await llamar({ accion: 'salud' });
  await ajustes({ empresa: EMPRESA_SIN_CORREO });
  const vacia = await llamar({ accion: 'salud' });
  ok('F41 sin FACTURAS_REMITENTE, salud lo dice: sin sesión, un aviso (sale del correo de la empresa, que sin sesión no se mira); con la sesión de Edgar, el que saldría («"ZZ Electric C11 PRUEBA, Inc." <billing@…>», entre comillas); y con el correo de la empresa vacío, «falta» quién manda el correo (antes: falta [] — H01)',
    (sinSesion.j.falta || []).length === 0 && (sinSesion.j.avisos || []).some((a) => /Sin FACTURAS_REMITENTE/.test(a)) && /sin tu sesión no se puede mirar/.test(sinSesion.j.remitente || '') &&
    conSesion.j.remitente === 'el correo de la empresa (Ajustes): "ZZ Electric C11 PRUEBA, Inc." <billing@c11-pruebas.invalid>' && (conSesion.j.falta || []).length === 0 &&
    vacia.j.remitente === 'ninguno' && (vacia.j.falta || []).some((f) => /quién manda el correo/.test(f)), { sinSesion: sinSesion.j, conSesion: conSesion.j, vacia: vacia.j });
  // (5-dic, retoques) la llave anon clásica ES un JWT (role anon), y la manda supabase-js sin sesión: no es una sesión
  const anon = `${b64({ alg: 'HS256', typ: 'JWT' })}.${b64({ iss: 'supabase', ref: 'zz-c11-pruebas', role: 'anon', iat: 1700000000, exp: 4102444800 })}.firma`;
  const nAuth = gw.llamadas.filter((x) => x === 'GET /auth/v1/user').length;
  const anonGet = await llamarGet('?accion=salud', anon);
  const anonPost = await llamar({ accion: 'salud' }, { tok: anon });
  ok('F41b salud con la llave anon (un JWT que no es una sesión: role anon) toma el camino de sin sesión: el aviso de siempre, sin «no se pudo mirar (La sesión no vale…)», y sin preguntarle a Auth; por GET y por POST',
    [anonGet, anonPost].every((x) => x.estado === 200 && /sin tu sesión no se puede mirar/.test(x.j.remitente || '') && (x.j.avisos || []).some((a) => /Sin FACTURAS_REMITENTE/.test(a)) &&
      !/no se pudo mirar/.test(JSON.stringify(x.j)) && (x.j.falta || []).length === 0) && gw.llamadas.filter((x) => x === 'GET /auth/v1/user').length === nAuth,
    { anonGet: anonGet.j, anonPost: anonPost.j });
  // ---- una factura emitida SIN el correo de la empresa: con el correo puesto DESPUÉS, sale (antes: CONFIG para siempre — H06) ----
  const bX = await borrador({ forma: 'hito', hito_id: -1010100005 });
  const eX = await emitir(bX.documento.id);
  const nX = rs.correos.length;
  r = await llamar({ accion: 'enviar', documento: bX.documento.id });
  const r42a = r;
  await ajustes({ empresa: EMPRESA });
  r = await llamar({ accion: 'enviar', documento: bX.documento.id });
  const cX = (rs.correos[rs.correos.length - 1] || { cuerpo: {} }).cuerpo;
  const congeladoX = (await documento(bX.documento.id)).contenido.empresa;
  ok('F42 una factura emitida sin el correo de la empresa: sin nadie que la mande, 500 CONFIG; puesto el correo en Ajustes DESPUÉS, sale (antes seguía en CONFIG: el remitente era el congelado) «de» la empresa de hoy con el nombre ENTRE COMILLAS (lleva coma: «, Inc.»), y responder-a ese correo; lo congelado no cambia',
    r42a.estado === 500 && r42a.j.codigo === 'CONFIG' && /Falta quién manda el correo/.test(r42a.j.error || '') && r.estado === 200 && rs.correos.length === nX + 1 &&
    cX.from === '"ZZ Electric C11 PRUEBA, Inc." <billing@c11-pruebas.invalid>' && cX.reply_to === 'billing@c11-pruebas.invalid' && !('correo' in congeladoX) && eX.estado === 'emitida',
    { r42a: r42a.j, r: r.j, from: cX.from, reply_to: cX.reply_to, congeladoX });
  // ---- FACTURAS_REMITENTE con una coma y sin comillas; y uno que no vale ----
  process.env.FACTURAS_REMITENTE = 'ZZ Power, Inc. <facturas@c11-pruebas.invalid>';
  r = await llamar({ accion: 'enviar', documento: bX.documento.id });
  const cX2 = (rs.correos[rs.correos.length - 1] || { cuerpo: {} }).cuerpo;
  process.env.FACTURAS_REMITENTE = 'ZZ Power Billing';
  const nMal = rs.correos.length;
  const rMal = await llamar({ accion: 'enviar', documento: bX.documento.id });
  const sMal = await llamarGet('?accion=salud');
  process.env.FACTURAS_REMITENTE = ENTORNO.FACTURAS_REMITENTE;
  ok('F43 FACTURAS_REMITENTE «ZZ Power, Inc. <…>» (coma, sin comillas) sale como «"ZZ Power, Inc." <…>» (antes, tal cual: la coma parte el «From» — H10b); uno sin correo («ZZ Power Billing»): 500 CONFIG en llano, sin mandar nada, y salud lo pone en «falta»',
    r.estado === 200 && cX2.from === '"ZZ Power, Inc." <facturas@c11-pruebas.invalid>' && rMal.estado === 500 && rMal.j.codigo === 'CONFIG' && /no tiene la forma/.test(rMal.j.error || '') &&
    rs.correos.length === nMal && (sMal.j.falta || []).some((f) => /FACTURAS_REMITENTE no tiene la forma/.test(f)) && sMal.j.remitente === 'FACTURAS_REMITENTE (no vale)',
    { from: cX2.from, rMal: rMal.j, sMal: sMal.j });
  const P = modFacturas._probar;
  ok('F43b las piezas: remitenteDe pone el nombre entre comillas y sin comillas ni «<>» dentro; sin nombre, el correo solo; un correo que no vale, nada; remitenteSecreto acepta «"Nombre" <correo>» y el correo solo',
    typeof P.remitenteDe === 'function' && typeof P.remitenteSecreto === 'function' && modFacturas._probar.remitenteDe('A "B", Inc. <x>', 'a@b.co') === '"A B, Inc. x" <a@b.co>' && modFacturas._probar.remitenteDe('', 'a@b.co') === 'a@b.co' &&
    modFacturas._probar.remitenteDe('A', 'no-es') === '' && modFacturas._probar.remitenteSecreto('"ZZ, Inc." <a@b.co>') === '"ZZ, Inc." <a@b.co>' &&
    modFacturas._probar.remitenteSecreto(' a@b.co ') === 'a@b.co' && modFacturas._probar.remitenteSecreto('<no>') === '');
  // ---- si Stripe no deja el enlace solo por cuenta de banco: el recién creado (acepta tarjeta) se desactiva (M4) ----
  const bY = await borrador({ forma: 'hito', hito_id: -1010100006 });
  const eY = await emitir(bY.documento.id);
  portero.falla = { estado: 400, cuerpo: { error: { type: 'invalid_request_error', message: 'Received unknown parameter: payment_method_types', param: 'payment_method_types' } } };
  r = await llamar({ accion: 'pdf', documento: bY.documento.id });
  const enlY = q(`select coalesce(string_agg(estado || ':' || plink, ',' order by creado_el), '') from stripe_enlaces where factura_id = ${eY.factura_id}`);
  const plY = (enlY.split(',')[0] || '').split(':')[1];
  ok('F44 Stripe no deja restringir el enlace que p1 acaba de crear (acepta tarjeta): 502 STRIPE_ACH, y ese enlace queda DESACTIVADO en Stripe y en p1 (antes quedaba vivo, con tarjeta — H08), y lo dice; ningún PDF',
    r.estado === 502 && r.j.codigo === 'STRIPE_ACH' && /quedó desactivado/.test(r.j.error || '') && /^desactivado:plink_/.test(enlY) && !/(^|,)activo:/.test(enlY) && sim.estado.links.get(plY) && sim.estado.links.get(plY).active === false &&
    (await documento(bY.documento.id)).pdfs.length === 0, { r: r.j, enlY });
  const nY = rs.correos.length;
  r = await llamar({ accion: 'enviar', documento: bY.documento.id, mensaje: 'Thank you.', sin_enlace: true });
  const cY = (rs.correos[rs.correos.length - 1] || { cuerpo: {} }).cuerpo;
  ok('F44b …y mandarla SIN enlace (lo que ofrece la pantalla, con el mismo para y mensaje): sale con el PDF y el «How to pay», sin botón de pago (H09)',
    r.estado === 200 && rs.correos.length === nY + 1 && r.j.enlace === null && !/by bank transfer<\/a>/.test(cY.html || '') && /How to pay/.test(cY.html || '') && /Thank you\./.test(cY.html || '') && (r.j.avisos || []).some((a) => /lo pediste así/.test(a)), r.j);
  r = await llamar({ accion: 'pdf', documento: bY.documento.id });
  const plY2 = q(`select plink from stripe_enlaces where factura_id = ${eY.factura_id} and estado = 'activo'`);
  portero.falla = { estado: 500, cuerpo: { error: { type: 'api_error', message: 'Stripe simulado: caído a propósito' } } };
  const r44c = await llamar({ accion: 'pdf', documento: bY.documento.id });
  ok('F44c uno que YA estaba (restringido antes; puede estar en un PDF mandado) no se toca si Stripe falla al volver a restringirlo: STRIPE_CAIDO y sigue activo, solo por cuenta de banco; el error dice que ya existía',
    r.estado === 200 && r.j.enlace && r44c.estado === 502 && r44c.j.codigo === 'STRIPE_CAIDO' && !/desactivado/.test(r44c.j.error || '') && /ya existía/.test(r44c.j.error || '') && !!plY2 &&
    q(`select estado from stripe_enlaces where plink = '${plY2}'`) === 'activo' && sim.estado.links.get(plY2).active !== false && JSON.stringify(sim.estado.links.get(plY2).payment_method_types) === '["us_bank_account"]', { r: r.j, r44c: r44c.j });
  // (5-dic, retoques) uno que YA existía y nunca se limitó a cuenta de banco (lo hizo «Crear enlace» en Cobros en línea, o el
  // barrido de p1): si Stripe no deja restringirlo, no se toca —puede estar en un correo—, pero el error lo dice y dice qué hacer
  const bV = await borrador({ forma: 'hito', hito_id: -1010100008 });
  const eV = await emitir(bV.documento.id);
  const rCrear = await fetch(`http://127.0.0.1:${P_GW}/functions/v1/stripe`, { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${jwt(UID)}` }, body: JSON.stringify({ accion: 'crear_enlace', factura_id: eV.factura_id, con_retencion: false }) });
  const jCrear = await rCrear.json().catch(() => ({}));
  const plV = q(`select plink from stripe_enlaces where factura_id = ${eV.factura_id} and estado = 'activo'`);
  const tiposAntes = plV && sim.estado.links.get(plV) ? JSON.stringify(sim.estado.links.get(plV).payment_method_types) : '';
  portero.falla = { estado: 400, cuerpo: { error: { type: 'invalid_request_error', message: 'Received unknown parameter: payment_method_types', param: 'payment_method_types' } } };
  r = await llamar({ accion: 'pdf', documento: bV.documento.id });
  ok('F44d uno que YA existía y acepta tarjeta (hecho antes, sin limitar): si Stripe no deja dejarlo solo por cuenta de banco, no se toca (sigue activo) pero el error lo dice: «si este enlace aceptaba tarjeta, desactívalo en Cobros en línea»; ningún PDF',
    rCrear.ok && jCrear.nuevo === true && !!plV && /card/.test(tiposAntes) && r.estado === 502 && r.j.codigo === 'STRIPE_ACH' &&
    /ya existía/.test(r.j.error || '') && /si este enlace aceptaba tarjeta, desactívalo en Cobros en línea/.test(r.j.error || '') && !/quedó desactivado/.test(r.j.error || '') &&
    q(`select estado from stripe_enlaces where plink = '${plV}'`) === 'activo' && sim.estado.links.get(plV).active !== false && (await documento(bV.documento.id)).pdfs.length === 0,
    { jCrear, plV, tiposAntes, r: r.j });
  // ---- la función stripe sin desplegar: STRIPE_CONFIG (es del enlace: la factura se hace y se manda sin él) ----
  gw.sinStripe = true;
  r = await llamar({ accion: 'enviar', documento: bY.documento.id });
  const r45b = await llamar({ accion: 'enviar', documento: bY.documento.id, sin_enlace: true });
  gw.sinStripe = false;
  ok('F45 la función stripe sin desplegar: 500 STRIPE_CONFIG (antes CONFIG, como un secreto de esta función: la pantalla no ofrecía mandarla sin enlace), y sin enlace sale',
    r.estado === 500 && r.j.codigo === 'STRIPE_CONFIG' && /no está desplegada/.test(r.j.error || '') && r45b.estado === 200, { r: r.j, r45b: r45b.j });
  // ---- el «Milestone» del recuadro de la obra: la línea del hito, en inglés; nunca el título de la ficha en español ----
  const bW = await borrador({ forma: 'hito', hito_id: -1010100007 });
  await borrador({ documento: bW.documento.id, descripcion: 'Single payment on completion', detalle: 'On completion of the work' });
  const eW = await emitir(bW.documento.id);
  r = await llamar({ accion: 'pdf', documento: bW.documento.id });
  const tW = textoPdf(objetos.get(r.j.pdf && r.j.pdf.ruta) || Buffer.alloc(0), 'f-milestone').replace(/\s+/g, ' ');
  ok('F46 un hito con el título y la condición en español («Pago único al completar»), con su línea escrita en inglés: el PDF dice «Milestone: Single payment on completion» y no lleva «Pago único» ni «Al completar» por ningún sitio',
    r.estado === 200 && eW.estado === 'emitida' && /Milestone: Single payment/.test(tW) && !/Pago único|Pago unico|Al completar/i.test(tW), tW.slice(0, 900));
  const pdfMod = await import(pathToFileURL(path.join(R, 'supabase/functions/facturas/pdf.ts')).href);
  const contViejo = { ...(await documento(bW.documento.id)).contenido };
  contViejo.hito = { ...contViejo.hito, titulo: 'Pago único al completar' };
  const tV = textoPdf(Buffer.from(await pdfMod.pintarFactura(librerias(), contViejo, {})), 'f-milestone-viejo').replace(/\s+/g, ' ');
  ok('F46b con un contenido congelado como lo dejaba la c11 de antes (hito.titulo = el título crudo de la ficha), el PDF dice igual el de la línea: «Milestone: Single payment on completion», sin «Pago único»',
    /Milestone: Single payment/.test(tV) && !/Pago único|Pago unico/i.test(tV), tV.slice(0, 900));

  // =====================================================================
  // (26-dic, C-P3) LOS ENTER, LO INVISIBLE, LOS SÍMBOLOS Y LAS NOTAS LARGAS (la auditoría del 25-dic). De la F47 a la F55, la
  // F58, la F59 y la F60 FALLAN con la función de antes; la F56 es la guarda (la factura de siempre es el mismo archivo: verde
  // con las dos).
  // =====================================================================
  const libs26 = librerias();
  // el pintor con su informe (con el pintor de antes no lo hay: las pruebas salen en rojo, no se cae el arnés)
  const pintar26 = async (cont, op = {}) => typeof pdfMod.pintarFacturaConInforme === 'function'
    ? pdfMod.pintarFacturaConInforme(libs26, cont, op) : { bytes: await pdfMod.pintarFactura(libs26, cont, op), informe: null };
  const avisosDe = (inf) => typeof P.avisosDelPdf === 'function' ? P.avisosDelPdf(inf) : [];
  // los renglones del PDF tal como se pintaron, uno por renglón y en su orden (pdftotext -raw; -layout mezcla las columnas)
  const renglones = (nombre) => {
    try { return execFileSync('pdftotext', ['-raw', path.join(FOTOS, `${nombre}.pdf`), '-'], { stdio: ['ignore', 'pipe', 'ignore'] }).toString().split(/\r?\n|\f/).map((x) => x.trim()).filter(Boolean); }
    catch { return []; }
  };
  const renglonesDe = (bytes, nombre) => { writeFileSync(path.join(FOTOS, `${nombre}.pdf`), bytes); return renglones(nombre); };
  // ¿van debajo de ese título, seguidos y cada uno EMPEZANDO renglón, los renglones que escribió la persona? (uno largo
  // puede doblarse en varios; pegados con «?», o dos en el mismo renglón, no calzan)
  const calza = (ls, titulo, escritos) => {
    let i = ls.indexOf(titulo);
    if (i < 0) return false;
    i++;
    for (const p of escritos) {
      if (i >= ls.length) return false;
      let junto = ls[i++];
      while (junto !== p && i < ls.length && p.startsWith(`${junto} `)) junto += ` ${ls[i++]}`;
      if (junto !== p) return false;
    }
    return true;
  };
  const hojas = (nombre) => Number((/Pages:\s+(\d+)/.exec(infoPdf(nombre)) || [])[1] || 0);
  // unos Ajustes con la forma de los de verdad (inventados): la licencia, la dirección, un «How to pay» de varias frases
  // con la dirección de envío en sus renglones, y los términos en dos párrafos
  const EMPRESA26 = { nombre: 'ZZ Ensayo Electrical Solutions, Inc.', licencia: 'FL EC00000000', direccion: '1000 ZZ 132nd St, Testville, FL 00000', telefono: '(000) 555-0100', correo: 'billing@c11-pruebas.invalid', web: 'c11-pruebas.invalid' };
  const PAGAR26 = ['Please make checks payable to ZZ Ensayo Electrical Solutions, Inc.', 'Mail to:', '1000 ZZ 132nd St', 'Testville, FL 00000', 'For a bank wire, call (000) 555-0100.'];
  const TERM26 = ['Workmanship is warranted for one (1) year from the date of completion.', 'Manufacturer warranties apply to materials and equipment.', '', 'A late fee of 1.5% per month applies to past-due balances.'];
  const NOTAS26 = ['Gate code: 0000', 'Call the site lead before arriving.', '', 'Panel schedule attached.'];
  const TERM26_PDF = [`Payment is due on receipt. ${TERM26[0]}`, TERM26[1], TERM26[3]];
  const LINEAS26 = [{ descripcion: 'Electrician labor', tipo: 'horas', cantidad: '4', unidad: 'hr', precio: '85.00' }, { descripcion: 'Breakers and wire', tipo: 'material', cantidad: '1', precio: '150.00', detalle: 'Per supplier receipt' }];
  q(`insert into proyectos (id, tipo, nombre, estado, cliente, direccion, cliente_email) values
       ('u10-prueba-d', 'servicio', 'C11 PRUEBA Local Cuatro', 'ejecucion', 'ZZ Cliente Cuatro', '4 ZZ Test Rd, Testville, FL 00000', 'zz.cuatro@c11-pruebas.invalid')`);
  // una T&M de la obra Cuatro con esas notas, emitida con los Ajustes del momento, y su PDF hecho por la función
  const factura26 = async (nombre, notas, alEmitir = {}) => {
    const b = await borrador({ forma: 'tm', proyecto_id: 'u10-prueba-d', lineas: LINEAS26, notas });
    const e = await emitir(b.documento.id, alEmitir);
    const r0 = await llamar({ accion: 'pdf', documento: b.documento.id });
    const bytes = objetos.get(r0.j.pdf && r0.j.pdf.ruta) || Buffer.alloc(0);
    return { doc: b.documento.id, e, r: r0, avisos: r0.j.avisos || [], t: textoPdf(bytes, nombre), ls: renglones(nombre) };
  };
  const delPdf = (avisos) => (avisos || []).filter((a) => /«\?»|no caben|no cabe/.test(a));   // los avisos de lo que el PDF no pudo pintar

  // ---- un Enter es un renglón nuevo: en el «How to pay», en los términos y en las notas (LF, como lo deja la pantalla) ----
  await ajustes({ empresa: EMPRESA26, como_pagar: PAGAR26.join('\n'), terminos_texto: TERM26.join('\n') });
  const fLF = await factura26('f-enter-lf', NOTAS26.join('\n'));
  ok('F47 con unos Ajustes como los de verdad (la licencia, un «How to pay» de varias frases con la dirección en sus renglones, los términos en dos párrafos) y unas notas con Enter: en el PDF cada renglón escrito es un renglón, en las tres cajas, sin ningún «?» y sin avisos (antes: «?» en cada Enter y los renglones pegados)',
    fLF.r.estado === 200 && fLF.e.estado === 'emitida' && !fLF.t.includes('?') && calza(fLF.ls, 'HOW TO PAY', PAGAR26) && calza(fLF.ls, 'NOTES', NOTAS26.filter(Boolean)) && calza(fLF.ls, 'TERMS', TERM26_PDF) &&
    fLF.t.includes('Licensed Electrical Contractor · FL EC00000000') && fLF.avisos.length === 0 && hojas('f-enter-lf') === 1, { r: fLF.r.j, renglones: fLF.ls });

  // ---- lo mismo con CRLF (un texto pegado desde Windows, o guardado por un formulario) ----
  await ajustes({ como_pagar: PAGAR26.join('\r\n'), terminos_texto: TERM26.join('\r\n') });
  const fCR = await factura26('f-enter-crlf', NOTAS26.join('\r\n'));
  const cajas26 = (f) => f.ls.slice(f.ls.indexOf('NOTES'), f.ls.findIndex((x) => x.includes('Thank you for your business')));
  ok('F48 lo mismo con CRLF en las tres cajas: los mismos renglones que con LF (antes: «??» en cada Enter), sin «?» y sin avisos; y la base guardó el CRLF tal cual (lo arregla el pintor, no la base)',
    fCR.r.estado === 200 && !fCR.t.includes('?') && calza(fCR.ls, 'HOW TO PAY', PAGAR26) && calza(fCR.ls, 'NOTES', NOTAS26.filter(Boolean)) && calza(fCR.ls, 'TERMS', TERM26_PDF) && fCR.avisos.length === 0 &&
    cajas26(fCR).length > 6 && JSON.stringify(cajas26(fCR)) === JSON.stringify(cajas26(fLF)) && /\r\n/.test((await documento(fCR.doc)).contenido.notas) && /\r\n/.test((await documento(fCR.doc)).contenido.como_pagar), { r: fCR.r.j, renglones: fCR.ls });

  // ---- los otros saltos de renglón, lo invisible que se cuela al copiar y pegar, y los acentos escritos en dos piezas ----
  await ajustes({ como_pagar: 'Please make checks payable to ZZ\u200B Ensayo Electrical Solutions, Inc.\u2028Mail to: 1000 ZZ 132nd St, Testville, FL 00000', terminos_texto: 'Workman\u00ADship is warranted for one (1) year.\u2029Manufacturer warranties apply.' });
  const fInv = await factura26('f-invisibles', 'Pan\u200Bel A\u200C-\u200D1 re\u2060placed\uFEFF.\u2028Cafe\u0301 area: nai\u0308ve fac\u0327ade lighting, 20 A.\u000BThird row.\u000CFourth row.\rFifth row.', { idioma_revisado: true });
  const rInvE = await llamar({ accion: 'enviar', documento: fInv.doc, mensaje: 'First row.\rSecond row.' });
  const hInv = ((rs.correos[rs.correos.length - 1] || { cuerpo: {} }).cuerpo.html || '').replace(/\u200B/g, '');
  ok('F49 los otros saltos (U+2028, U+2029, U+000B, U+000C y un CR suelto) son renglones; lo invisible (U+200B, U+200C, U+200D, U+2060, U+FEFF y el guion blando U+00AD) se quita sin dejar rastro; y los acentos en dos piezas (NFD: «e» + su acento) salen como la letra entera: ningún «?» y ningún aviso. Y en el correo, los mismos saltos son renglones (en el «How to pay» y en el mensaje de Edgar)',
    rInvE.estado === 200 && hInv.includes('Solutions, Inc.<br>Mail to: 1000 ZZ 132nd St') && hInv.includes('First row.<br>Second row.') && fInv.r.estado === 200 && fInv.e.estado === 'emitida' && !fInv.t.includes('?') && fInv.avisos.length === 0 &&
    calza(fInv.ls, 'NOTES', ['Panel A-1 replaced.', 'Caf\u00E9 area: na\u00EFve fa\u00E7ade lighting, 20 A.', 'Third row.', 'Fourth row.', 'Fifth row.']) &&
    calza(fInv.ls, 'HOW TO PAY', ['Please make checks payable to ZZ Ensayo Electrical Solutions, Inc.', 'Mail to: 1000 ZZ 132nd St, Testville, FL 00000']) &&
    calza(fInv.ls, 'TERMS', ['Payment is due on receipt. Workmanship is warranted for one (1) year.', 'Manufacturer warranties apply.']), { r: fInv.r.j, renglones: fInv.ls });

  // ---- los símbolos que la letra de la factura no sabe escribir: salen «?», y la función lo DICE (cuántos y cuáles) ----
  await ajustes({ como_pagar: PAGAR26.join('\n'), terminos_texto: TERM26.join('\n') });
  const fSim = await factura26('f-simbolos', 'Thank you \u{1F64F}\nGround resistance 25 \u2126, 1\u215B in. conduit. Is the gate open? Call first.');
  const avSim = delPdf(fSim.avisos);
  ok('F50 unas notas con un emoji, el signo del ohmio y la fracción de un octavo, y una pregunta escrita: el PDF sale (los tres como «?», y el «?» de la pregunta) y la función avisa UNA vez, en llano: «salen 3 «?»» (el de la pregunta no cuenta), cuáles son, y qué hacer (anularla y hacerla otra vez, o Facturas → Ajustes)',
    fSim.r.estado === 200 && calza(fSim.ls, 'NOTES', ['Thank you ?', 'Ground resistance 25 ?, 1? in. conduit. Is the gate open? Call first.']) && (fSim.t.match(/\?/g) || []).length === 4 &&
    avSim.length === 1 && fSim.avisos.length === 1 && /salen 3 «\?»/.test(avSim[0]) && ['\u{1F64F}', '\u03A9', '\u215B'].every((x) => avSim[0].includes(x)) && /an\u00FAlala y hazla otra vez/.test(avSim[0]) &&
    /Facturas \u2192 Ajustes/.test(avSim[0]) && !/[A-Za-z_]+\(|sin_letra|pdf\.ts/.test(avSim[0]), { avisos: fSim.avisos, renglones: fSim.ls });
  const rSim2 = await llamar({ accion: 'pdf', documento: fSim.doc });
  const nSim = rs.correos.length;
  const rSim3 = await llamar({ accion: 'enviar', documento: fSim.doc });
  const rLF3 = await llamar({ accion: 'enviar', documento: fLF.doc });
  const claves = (o) => JSON.stringify(Object.keys(o || {}).sort());
  ok('F50b el aviso viaja por donde ya viajaban los avisos: otra vez «pdf» (el archivo ya estaba: el mismo aviso) y en «enviar» (el correo sale, con el aviso); y la forma de las respuestas no cambia: las mismas claves que una factura sin símbolos, y los avisos siguen siendo una lista de textos',
    avSim.length === 1 && rSim2.estado === 200 && rSim2.j.ya_estaba === true && JSON.stringify(rSim2.j.avisos) === JSON.stringify(fSim.avisos) && rSim3.estado === 200 && rs.correos.length === nSim + 2 &&
    JSON.stringify(delPdf(rSim3.j.avisos)) === JSON.stringify(avSim) && rLF3.estado === 200 && (rLF3.j.avisos || []).length === 0 && claves(rSim2.j) === claves(fLF.r.j) && claves(rSim3.j) === claves(rLF3.j) &&
    [...fSim.avisos, ...(rSim3.j.avisos || [])].every((a) => typeof a === 'string'), { pdf: rSim2.j, enviar: rSim3.j, sin: rLF3.j });

  // ---- unas notas que no caben en una hoja: siguen en la siguiente, enteras, y la función lo dice ----
  const NOTAS70 = Array.from({ length: 70 }, (_, i) => `Note line ${String(i + 1).padStart(2, '0')}`);
  const fLar = await factura26('f-notas-largas', NOTAS70.join('\n'));
  const leidas = fLar.ls.filter((x) => /^Note line \d\d$/.test(x));
  ok('F51 unas notas de 70 renglones (no caben en una hoja): el PDF tiene 2 hojas, las notas empiezan en la primera y SIGUEN en la segunda («Notes (continued)»), los 70 renglones se leen, en su orden y uno por renglón, ninguno encima del pie ni fuera de la hoja, y la función avisa de que siguen en la hoja siguiente (antes: un solo párrafo con 69 «?»)',
    fLar.r.estado === 200 && hojas('f-notas-largas') === 2 && JSON.stringify(leidas) === JSON.stringify(NOTAS70) && fLar.ls.includes('NOTES') && fLar.ls.includes('NOTES (CONTINUED)') && !fLar.t.includes('?') &&
    fLar.ls.indexOf('NOTES') < fLar.ls.indexOf('Note line 01') && fLar.ls.indexOf('Note line 01') < fLar.ls.indexOf('NOTES (CONTINUED)') && fLar.ls.indexOf('NOTES (CONTINUED)') < fLar.ls.indexOf('Note line 70') &&
    fLar.ls.includes(`Invoice ${fLar.e.numero} (continued)`) && /page 1 of 2/.test(fLar.t) && /page 2 of 2/.test(fLar.t) &&
    fLar.avisos.length === 1 && /Las notas son largas: no caben en una hoja y siguen en la siguiente \(el PDF tiene 2 hojas\)/.test(fLar.avisos[0]), { avisos: fLar.avisos, leidas: leidas.length, hojas: hojas('f-notas-largas') });

  // ---- «Volver a hacer el PDF» de una factura emitida ANTES, con un Enter en sus notas ----
  // Su PDF lo hizo la función de antes: «?» donde iba cada Enter. Aquí se registra ese archivo tal como salía (el mismo
  // contenido con un «?» en cada salto pinta, byte a byte, lo que pintaba el pintor de antes: comprobado contra él) y se pide
  // otra vez: el contenido congelado no cambió, pero el archivo sí; es otra versión (n 2), limpia, y la de antes sigue ahí.
  const bVH = await borrador({ forma: 'tm', proyecto_id: 'u10-prueba-d', lineas: LINEAS26, notas: 'First visit: rough-in.\nSecond visit: trim-out.\nThank you.' });
  const eVH = await emitir(bVH.documento.id);
  const dVH = await documento(bVH.documento.id);
  const conInterrogaciones = (s) => s == null ? s : String(s).replace(/\n/g, '?');
  const contAntes = { ...dVH.contenido, notas: conInterrogaciones(dVH.contenido.notas), como_pagar: conInterrogaciones(dVH.contenido.como_pagar), terminos: { ...dVH.contenido.terminos, texto: conInterrogaciones(dVH.contenido.terminos.texto) } };
  const pdfAntes = Buffer.from(await pdfMod.pintarFactura(libs26, contAntes, { pago: null, logo: new Uint8Array(readFileSync(path.join(R, 'assets/lockup.png'))), huella: dVH.huella }));
  const rutaAntes = `${String(dVH.contenido.fecha).slice(0, 4)}/${eVH.numero}/${eVH.numero}-${sha(pdfAntes).slice(0, 12)}.pdf`;
  const subAntes = await fetch(`http://127.0.0.1:${P_GW}/storage/v1/object/facturas/${rutaAntes}`, { method: 'POST', headers: { Authorization: `Bearer ${jwt(UID)}`, 'Content-Type': 'application/pdf' }, body: pdfAntes });
  const regAntes = jsonDe(await comoEdgar(`select fn_emision_pdf(${literal(bVH.documento.id)}, ${literal({ ruta: rutaAntes, sha256: sha(pdfAntes), bytes: pdfAntes.length, huella: dVH.huella })})::text;`));
  const tAntes = textoPdf(pdfAntes, 'f-volver-antes');
  r = await llamar({ accion: 'pdf', documento: bVH.documento.id, sin_enlace: true });
  const tVH = textoPdf(objetos.get(r.j.pdf && r.j.pdf.ruta) || Buffer.alloc(0), 'f-volver-ahora');
  const dVH2 = await documento(bVH.documento.id);
  ok('F52 «Volver a hacer el PDF» de una factura emitida antes con un Enter en las notas (su PDF de antes decía «rough-in.?Second visit»): sale OTRO archivo (n 2, otro sha256; el de antes sigue en la factura), con cada renglón en el suyo y sin «?», y sin tocar lo congelado (la misma huella)',
    subAntes.ok && regAntes.pdf && regAntes.pdf.n === 1 && /rough-in\.\?Second visit: trim-out\.\?Thank you\./.test(tAntes.replace(/\s+/g, ' ')) && r.estado === 200 && r.j.ya_estaba === false && r.j.pdf.n === 2 && r.j.pdf.sha256 !== sha(pdfAntes) &&
    calza(renglones('f-volver-ahora'), 'NOTES', ['First visit: rough-in.', 'Second visit: trim-out.', 'Thank you.']) && !tVH.includes('?') && delPdf(r.j.avisos).length === 0 && dVH2.pdfs.length === 2 && dVH2.huella === dVH.huella &&
    dVH2.pdfs.some((p) => p.sha256 === sha(pdfAntes)), { reg: regAntes, r: r.j, antes: tAntes.replace(/\s+/g, ' ').slice(-400), ahora: renglones('f-volver-ahora').slice(-12) });
  // lo de la casa, como estaba (lo que sigue —Deno— emite con los Ajustes de siempre)
  await ajustes({ empresa: EMPRESA, como_pagar: 'Check payable to ZZ Electric C11 PRUEBA, Inc. Please write the invoice number on the check.', terminos_texto: '' });

  // ---- el pintor solo, con contenidos fijos (inventados): la regla del texto, salto por salto y caja por caja ----
  const C26 = (extra = {}) => ({ v: 1, forma: 'tm', numero: 'MXP-2027-0002', fecha: '2027-01-02', vence: '2027-02-01', terminos: { dias: 30, etiqueta: 'Net 30', texto: TERM26[0] }, empresa: EMPRESA26,
    cliente: { nombre: 'Test Client LLC', atencion: 'Pat Example', direccion: '1 ZZ Test Rd, Testville, FL 00000', correo: 'zz.dos@c11-pruebas.invalid' }, obra: { id: 'zz', nombre: 'Taller Tres', direccion: '3 ZZ Test Rd, Testville, FL 00000' },
    lineas: [{ n: 1, tipo: 'horas', descripcion: 'Electrician labor', cantidad: '8', unidad: 'hr', precio: '85.00', importe: '680.00' }, { n: 2, tipo: 'material', descripcion: 'Wire, boxes and connectors', detalle: 'Per supplier receipt', cantidad: '1', unidad: null, precio: '412.37', importe: '412.37' }],
    totales: { subtotal: '1092.37', retencion_pct: '0', retencion: '0.00', a_pagar: '1092.37', retenido_a_la_fecha: '0.00' }, como_pagar: PAGAR26[0], ...extra });
  const SALTOS26 = { LF: '\n', CRLF: '\r\n', CR: '\r', 'U+2028': '\u2028', 'U+2029': '\u2029', 'U+000B': '\u000B', 'U+000C': '\u000C' };
  const malos = [];
  for (const [nombre, s] of Object.entries(SALTOS26)) {
    const p = await pintar26(C26({ notas: `Alpha one${s}Bravo two`, como_pagar: `Charlie three${s}Delta four`, terminos: { dias: 30, etiqueta: 'Net 30', texto: `Echo five${s}Foxtrot six` } }));
    const ls = renglonesDe(Buffer.from(p.bytes), `f-salto-${nombre.replace(/\W/g, '')}`);
    if (!(calza(ls, 'NOTES', ['Alpha one', 'Bravo two']) && calza(ls, 'HOW TO PAY', ['Charlie three', 'Delta four']) && calza(ls, 'TERMS', ['Payment is due within 30 days of the invoice date (by Feb 1, 2027). Echo five', 'Foxtrot six']) &&
      !ls.join('\n').includes('?') && p.informe && p.informe.sin_letra === 0 && p.informe.fuera === 0 && p.informe.sigue.length === 0)) malos.push({ nombre, informe: p.informe, ls: ls.slice(-14) });
  }
  const pUno = await pintar26(C26({ terminos: { dias: 30, etiqueta: 'Net\r\n30', texto: null }, empresa: { ...EMPRESA26, nombre: 'ZZ Ensayo, Inc.', web: 'c11-pruebas\n.invalid' }, lineas: [{ n: 1, tipo: 'horas', descripcion: 'Electrician labor', cantidad: '8', unidad: 'hr\u2028', precio: '85.00', importe: '680.00' }] }));
  const lsUno = renglonesDe(Buffer.from(pUno.bytes), 'f-salto-en-un-renglon');
  // un Enter de más al principio o al final (o unas notas de solo Enter) no pinta nada: el MISMO archivo que sin él
  const shaDe = async (extra) => sha(Buffer.from((await pintar26(C26(extra))).bytes));
  const bordes = [
    ['notas con un Enter al final', await shaDe({ notas: 'Alpha one\n' }), await shaDe({ notas: 'Alpha one' })],
    ['notas de solo Enter', await shaDe({ notas: '\n\r\n\n' }), await shaDe({ notas: null })],
    ['«How to pay» con Enter delante y detrás', await shaDe({ como_pagar: `\n${PAGAR26[0]}\n\n` }), await shaDe({ como_pagar: PAGAR26[0] })],
    ['términos con un Enter al final', await shaDe({ terminos: { dias: 30, etiqueta: 'Net 30', texto: `${TERM26[0]}\r\n` } }), await shaDe({})],
  ].filter(([, a, b]) => a !== b).map(([que]) => que);
  ok('F53 el pintor, salto por salto (LF, CRLF, CR, U+2028, U+2029, U+000B, U+000C) y caja por caja (notas, «How to pay», términos): siempre dos renglones y ningún «?»; un salto que llega a algo de un solo renglón (la etiqueta de los términos, la web del pie, la unidad) es un espacio, nunca un «?»; y un Enter de más al principio o al final (o unas notas de solo Enter) no pinta nada: el mismo archivo que sin él',
    malos.length === 0 && bordes.length === 0 && lsUno.some((x) => /Due Feb 1, 2027 \(Net 30\)$/.test(x)) && lsUno.some((x) => /ZZ Ensayo, Inc\. · c11-pruebas \.invalid · FL EC00000000/.test(x)) && lsUno.some((x) => /Electrician labor 8 hr \$85\.00 \$680\.00$/.test(x)) && !lsUno.join('\n').includes('?') &&
    !!pUno.informe && pUno.informe.sin_letra === 0, { malos, bordes, uno: lsUno });

  // ---- qué cuenta como «?» y cómo lo dice el aviso ----
  const pCu = await pintar26(C26({ notas: '\u{1F64F} ok? \u{1F64F}', como_pagar: 'Pay here \u2192 office \u2713 \u2212 1\u20448 \u00D7 2', cliente: { nombre: 'Dvo\u0159\u00E1k & \u0150ri LLC' } }));
  const lsCu = renglonesDe(Buffer.from(pCu.bytes), 'f-cuenta');
  const A1 = avisosDe({ paginas: 1, sin_letra: 1, cuales: ['\u{1F64F}'], sigue: [], fuera: 0 });
  const A2 = avisosDe({ paginas: 1, sin_letra: 4, cuales: ['\u26A1', '\u200E', '\u0001'], sigue: [], fuera: 0 });
  const A3 = avisosDe({ paginas: 3, sin_letra: 0, cuales: [], sigue: ['notas', 'terminos'], fuera: 0 });
  const A4 = avisosDe({ paginas: 2, sin_letra: 0, cuales: [], sigue: ['terminos'], fuera: 0 });
  const pFuera = await pintar26(C26({ como_pagar: Array.from({ length: 80 }, (_, i) => `Pay row ${i + 1}`).join('\n') }));
  const A5 = avisosDe(pFuera.informe);
  ok('F54 lo que se cuenta: cada «?» pintado en lugar de un símbolo (dos emojis iguales: 2, y «cuáles» lo nombra una vez); NO un «?» escrito, ni lo que tiene parecido («→» es «->», «−» es «-», «×» es «x», «✓» se quita), ni una letra con un acento que la letra no tiene (sale sin el acento: «Dvorák», «Ori»). Y el aviso: en singular con uno; los que no se ven, contados aparte; notas y términos largos; sin nada, ninguno; y un «How to pay» de 80 renglones (ahí la hoja no sabe seguir) NO se sale en silencio: avisa de que no cabe',
    !!pCu.informe && pCu.informe.sin_letra === 2 && JSON.stringify(pCu.informe.cuales) === JSON.stringify(['\u{1F64F}']) && calza(lsCu, 'NOTES', ['? ok? ?']) && calza(lsCu, 'HOW TO PAY', ['Pay here -> office - 1/8 x 2']) && lsCu.includes('Dvor\u00E1k & Ori LLC') &&
    A1.length === 1 && /sale 1 «\?» donde hab\u00EDa un s\u00EDmbolo/.test(A1[0]) && A1[0].includes('\u{1F64F}') && /sin \u00E9l\./.test(A1[0]) &&
    A2.length === 1 && /salen 4 «\?»/.test(A2[0]) && A2[0].includes('\u26A1') && /2 que no se ven/.test(A2[0]) && !/[\u200E\u0001]/.test(A2[0]) &&
    A3.length === 1 && /Las notas y los t\u00E9rminos son largos/.test(A3[0]) && /3 hojas/.test(A3[0]) && A4.length === 1 && /^Los t\u00E9rminos son largos/.test(A4[0]) &&
    avisosDe({ paginas: 1, sin_letra: 0, cuales: [], sigue: [], fuera: 0 }).length === 0 && !!pFuera.informe && pFuera.informe.fuera > 0 && A5.length === 1 && /no cabe en la hoja/.test(A5[0]) && /Facturas \u2192 Ajustes/.test(A5[0]),
    { cuenta: pCu.informe, ls: lsCu.slice(0, 40), A1, A2, A3, A4, fuera: pFuera.informe, A5 });

  // ---- las notas y los términos largos, por sus bordes ----
  const largas = [];
  for (const [n, queNotas, queTerm, hojasQ, sigueQ] of [[45, true, false, 2, []], [61, true, false, 2, []], [62, true, false, 2, ['notas']], [130, true, false, 3, ['notas']], [80, false, true, 2, ['terminos']], [70, true, true, 2, ['notas', 'terminos']]]) {
    const filas = (pre) => Array.from({ length: n }, (_, i) => `${pre} row ${String(i + 1).padStart(3, '0')}`);
    const p = await pintar26(C26({ notas: queNotas ? filas('Note').join('\n') : null, terminos: { dias: 0, etiqueta: 'Due on receipt', texto: queTerm ? filas('Term').join('\n') : null } }));
    const nombre = `f-largas-${n}${queNotas ? 'n' : ''}${queTerm ? 't' : ''}`;
    const ls = renglonesDe(Buffer.from(p.bytes), nombre);
    // (el primero de los términos va detrás de «Payment is due on receipt.», en su mismo renglón)
    const bien = (pre) => JSON.stringify(ls.map((x) => x.replace(/^Payment is due on receipt\. /, '')).filter((x) => new RegExp(`^${pre} row \\d{3}$`).test(x))) === JSON.stringify(filas(pre));
    if (!(p.informe && (!queNotas || bien('Note')) && (!queTerm || bien('Term')) && hojas(nombre) === hojasQ && p.informe.paginas === hojasQ && JSON.stringify(p.informe.sigue) === JSON.stringify(sigueQ) && p.informe.fuera === 0 &&
      ls.includes('NOTES (CONTINUED)') === sigueQ.includes('notas') && ls.includes('TERMS (CONTINUED)') === sigueQ.includes('terminos'))) largas.push({ n, queNotas, queTerm, informe: p.informe, hojas: hojas(nombre) });
  }
  ok('F55 los bordes: hasta 61 renglones las notas van enteras a la hoja siguiente, como siempre, sin aviso; con 62 o más (o 130: tres hojas) siguen de hoja en hoja con «Notes (continued)»; los términos igual («Terms (continued)»), y las dos columnas a la vez, cada una en la suya. Siempre se leen todos los renglones y ninguno se pinta encima del pie ni fuera',
    largas.length === 0, largas);

  // =====================================================================
  // (26-dic, ronda 2) LO QUE ENCONTRÓ LA REVISIÓN DEL ARREGLO: el selector de los emojis (M1) y las notas sin texto (M3).
  // La F59 y la F60 fallan con la función de antes y con el arreglo del 26-dic sin estos dos retoques.
  // =====================================================================
  const sinSelectores = (x) => JSON.parse(JSON.stringify(x).replace(/[\uFE0E\uFE0F]/g, ''));
  // ---- el selector que el teclado del teléfono pega a muchos emojis (U+FE0F; el de texto, U+FE0E) se quita sin más ----
  const fTel = await factura26('f-selectores', 'Call \u260E\uFE0F before arriving \u2714\uFE0F\n\u00A9\uFE0F 2027 ZZ Ensayo\u2122\uFE0F');
  const avTel = delPdf(fTel.avisos);
  // el pintor solo, ejemplo por ejemplo: lo escrito, lo que sale, cuántos «?» cuenta y cuáles nombra
  const SEL26 = [
    ['el teléfono', 'Call \u260E\uFE0F first', 'Call ? first', 1, ['\u260E']],
    ['el teléfono con el selector de texto', 'Call \u260E\uFE0E first', 'Call ? first', 1, ['\u260E']],
    ['la palomita', 'Paid \u2714\uFE0F in full', 'Paid in full', 0, []],
    ['el copyright', '\u00A9\uFE0F 2027 ZZ Ensayo', '\u00A9 2027 ZZ Ensayo', 0, []],
    ['la marca', 'ZZ Ensayo\u2122\uFE0F panels', 'ZZ Ensayo\u2122 panels', 0, []],
  ];
  const malSel = [];
  for (const [que, escrito, sale, n, cuales] of SEL26) {
    const pS = await pintar26(C26({ notas: escrito }));
    const lsS = renglonesDe(Buffer.from(pS.bytes), `f-selector-${SEL26.findIndex((x) => x[0] === que) + 1}`);
    const avS = avisosDe(pS.informe || {});
    if (!(calza(lsS, 'NOTES', [sale]) && (lsS.join('\n').match(/\?/g) || []).length === n && pS.informe && pS.informe.sin_letra === n && JSON.stringify(pS.informe.cuales) === JSON.stringify(cuales) &&
      avS.length === (n ? 1 : 0) && (!n || (/sale 1 «\?» donde hab\u00EDa un s\u00EDmbolo/.test(avS[0]) && avS[0].includes(cuales[0]) && !/no se ve/.test(avS[0]))) &&
      sha(Buffer.from(pS.bytes)) === await shaDe({ notas: sinSelectores(escrito) }))) malSel.push({ que, informe: pS.informe, avisos: avS, ls: lsS.slice(lsS.indexOf('NOTES'), lsS.indexOf('NOTES') + 2) });
  }
  // el orden de la regla: PRIMERO la NFC y DESPUÉS se quita el selector. Un selector metido entre una letra y su acento suelto no
  // los deja juntarse: sale «e?» y se cuenta (el acento), igual que avisa la pantalla; si un día se quitara antes de la NFC saldría «é»
  // sin contar, y la pantalla y el PDF dejarían de decir lo mismo
  const pOrden = await pintar26(C26({ notas: 'Caf e\uFE0F\u0301 open' }));
  const lsOrden = renglonesDe(Buffer.from(pOrden.bytes), 'f-selector-orden');
  const ordenBien = calza(lsOrden, 'NOTES', ['Caf e? open']) && !!pOrden.informe && pOrden.informe.sin_letra === 1 && JSON.stringify(pOrden.informe.cuales) === JSON.stringify(['\u0301']);
  // …y en lo demás (el «How to pay», los términos y su etiqueta, el nombre del cliente, la línea, su detalle y su unidad)
  const OTROS26 = { como_pagar: 'Call \u260E\uFE0F to pay', terminos: { dias: 30, etiqueta: 'Net\uFE0F 30', texto: 'All rights reserved \u00A9\uFE0F ZZ Ensayo\u2122\uFE0F' }, cliente: { nombre: 'Test \u2714\uFE0F Client LLC' },
    lineas: [{ n: 1, tipo: 'horas', descripcion: 'Electrician labor \u26A1\uFE0F', detalle: 'Per work order\uFE0E', cantidad: '8', unidad: 'hr\uFE0F', precio: '85.00', importe: '680.00' }] };
  const pOtros = await pintar26(C26(OTROS26));
  ok('F59 el selector que el teclado del teléfono pega a muchos emojis (U+FE0F; y el de texto, U+FE0E) se quita sin más, como lo demás que no se ve: el teléfono «☎» con su selector es UN «?» (antes dos, y el aviso hablaba de «uno que no se ve»), la palomita con el suyo no pinta nada, y «©» y «™» con el suyo salen solos. Por la función entera: unas notas con los cuatro dan 1 «?» en el PDF y el aviso dice «sale 1 «?»» y nombra el teléfono. Y con el pintor solo, ejemplo por ejemplo y campo por campo: el archivo es el MISMO, byte a byte, que el del texto escrito sin el selector. Y el orden: primero la NFC y después se quita el selector (uno metido entre una letra y su acento suelto da «e?», contado)',
    fTel.r.estado === 200 && fTel.e.estado === 'emitida' && calza(fTel.ls, 'NOTES', ['Call ? before arriving', '\u00A9 2027 ZZ Ensayo\u2122']) && (fTel.t.match(/\?/g) || []).length === 1 &&
    fTel.avisos.length === 1 && avTel.length === 1 && /sale 1 «\?» donde hab\u00EDa un s\u00EDmbolo/.test(avTel[0]) && avTel[0].includes('\u260E') && !/no se ve|[\uFE0E\uFE0F]/.test(avTel[0]) &&
    /[\uFE0F]/.test((await documento(fTel.doc)).contenido.notas) && malSel.length === 0 && ordenBien &&
    !!pOtros.informe && pOtros.informe.sin_letra === 2 && JSON.stringify(pOtros.informe.cuales) === JSON.stringify(['\u26A1', '\u260E']) && sha(Buffer.from(pOtros.bytes)) === await shaDe(sinSelectores(OTROS26)),
    { avisos: fTel.avisos, renglones: fTel.ls.slice(fTel.ls.indexOf('NOTES'), fTel.ls.indexOf('NOTES') + 3), malSel, orden: { informe: pOrden.informe, ls: lsOrden.slice(lsOrden.indexOf('NOTES'), lsOrden.indexOf('NOTES') + 2) }, otros: pOtros.informe });

  // ---- unas notas en las que no queda texto son «sin notas»: el bloque no se pinta, ni su título ----
  const tituloNotas = (ls) => ls.some((x) => /\bNOTES\b/.test(x));        // (unas notas vacías dejaban «NOTES TERMS» en un renglón)
  const fVac = await factura26('f-notas-sin-texto', '\u200B\u2060\uFEFF');
  const SIN_TEXTO26 = { 'solo lo que se quita sin más (U+200B, U+2060, U+FEFF)': '\u200B\u2060\uFEFF', 'solo espacios': '   ', 'solo espacios duros y un tabulador': '\u00A0\t\u2009',
    'solo los selectores de los emojis': '\uFE0F\uFE0E', 'una palomita con su selector': '\u2714\uFE0F', 'Enter, espacios y lo que se quita': ' \n\u200B\r\n\t\n\u00AD' };
  const sinNotas26 = await shaDe({ notas: null });
  const malVac = [];
  for (const [que, notas] of Object.entries(SIN_TEXTO26)) {
    const pV = await pintar26(C26({ notas }));
    const lsV = renglonesDe(Buffer.from(pV.bytes), `f-notas-vacias-${Object.keys(SIN_TEXTO26).indexOf(que) + 1}`);
    if (!(sha(Buffer.from(pV.bytes)) === sinNotas26 && !tituloNotas(lsV) && lsV.includes('TERMS') && !lsV.join('\n').includes('?') && pV.informe && pV.informe.sin_letra === 0)) malVac.push({ que, informe: pV.informe, ls: lsV.filter((x) => /NOTES|TERMS/.test(x)) });
  }
  // lo que SÍ son notas: un emoji solo (sale «?»: es texto, y se cuenta) y un renglón con letra entre renglones sin nada; y
  // un renglón en blanco EN MEDIO de unas notas con texto se sigue pintando (separa párrafos: es otro archivo que sin él)
  const pEmo = await pintar26(C26({ notas: '\u200B\u{1F64F}\uFE0F' }));
  const lsEmo = renglonesDe(Buffer.from(pEmo.bytes), 'f-notas-solo-emoji');
  // el «How to pay» y los términos, como estaban: su título sale aunque en su texto no quede nada
  const pCajas = await pintar26(C26({ notas: '\u200B', como_pagar: '\u200B\uFEFF', terminos: { dias: 30, etiqueta: 'Net 30', texto: '\u200B' } }));
  const lsCajas = renglonesDe(Buffer.from(pCajas.bytes), 'f-cajas-sin-texto');
  ok('F60 unas notas en las que ningún renglón conserva texto son «sin notas»: el bloque no se pinta, ni su título (antes, con solo caracteres que no se ven o solo espacios, salía el título «Notes» sin nada debajo). Por la función entera, unas notas de solo invisibles (la base las guarda tal cual): el PDF no dice «NOTES», los términos van en su sitio, sin «?» y sin avisos. Y con el pintor solo: solo lo que se quita, solo espacios (también los duros y el tabulador), solo los selectores, una palomita con el suyo, o eso con Enter, dan el MISMO archivo que sin notas; un emoji solo sí son notas (su «?», contado), y un renglón en blanco en medio de unas notas con texto se sigue pintando; y el «How to pay» y los términos siguen como estaban',
    fVac.r.estado === 200 && fVac.e.estado === 'emitida' && !tituloNotas(fVac.ls) && fVac.ls.includes('TERMS') && !fVac.t.includes('?') && fVac.avisos.length === 0 && hojas('f-notas-sin-texto') === 1 &&
    (await documento(fVac.doc)).contenido.notas === '\u200B\u2060\uFEFF' && malVac.length === 0 &&
    calza(lsEmo, 'NOTES', ['?']) && !!pEmo.informe && pEmo.informe.sin_letra === 1 && JSON.stringify(pEmo.informe.cuales) === JSON.stringify(['\u{1F64F}']) &&
    await shaDe({ notas: '\u200B\nPanel schedule attached.\n\uFEFF' }) === await shaDe({ notas: 'Panel schedule attached.' }) &&
    await shaDe({ notas: 'Alpha one\n\u200B\nBravo two' }) === await shaDe({ notas: 'Alpha one\n\nBravo two' }) && await shaDe({ notas: 'Alpha one\n\nBravo two' }) !== await shaDe({ notas: 'Alpha one\nBravo two' }) &&
    !tituloNotas(lsCajas) && lsCajas.includes('HOW TO PAY') && lsCajas.includes('TERMS') && sha(Buffer.from(pCajas.bytes)) === await shaDe({ notas: null, como_pagar: '', terminos: { dias: 30, etiqueta: 'Net 30', texto: null } }),
    { r: fVac.r.j, titulos: fVac.ls.filter((x) => /NOTES|TERMS/.test(x)), malVac, emoji: pEmo.informe, cajas: lsCajas.filter((x) => /NOTES|TERMS|HOW TO PAY/.test(x)) });

  // ---- LA GUARDA: la factura de siempre (sin Enter, sin símbolos, sin notas largas) es el MISMO archivo que hacía la función de antes ----
  // Las tres huellas (sha256 del archivo entero: bytes, no solo el texto) se calcularon con el pintor de ANTES (el del 5-dic,
  // commit d58dc6c) sobre estos mismos contenidos fijos. Si un día se cambia el pintor A PROPÓSITO (y con él PDF_VERSION), se
  // vuelven a calcular; si cambian sin querer, cada factura ya emitida estrenaría versión al volver a hacer su PDF.
  const HITO26 = { v: 1, forma: 'hito', numero: 'MXP-2027-0001', fecha: '2027-01-02', vence: '2027-01-02', ordinal: 1, terminos: { dias: 0, etiqueta: 'Due on receipt', texto: `${TERM26[0]} ${TERM26[1]}` }, empresa: EMPRESA26,
    cliente: { nombre: 'Test Client LLC', atencion: 'Pat Example', direccion: '1 ZZ Test Rd, Testville, FL 00000', correo: 'zz.uno@c11-pruebas.invalid' }, obra: { id: 'zz', nombre: 'ZZ Ensayo Office Build-out', direccion: '2 ZZ Test Rd, Testville, FL 00000', ref: 'PO 0001' },
    hito: { es_deposito: false }, contrato: { monto: '18500.55', facturado_antes: '0.00', esta: '1234.57', facturado_con_esta: '1234.57', pct: '6.67' },
    lineas: [{ n: 1, tipo: 'hito', descripcion: 'Rough-in complete', detalle: 'Due upon passing the rough-in inspection', cantidad: '1', precio: '1234.57', importe: '1234.57' }],
    totales: { subtotal: '1234.57', retencion_pct: '10', retencion: '123.46', a_pagar: '1111.11', retenido_a_la_fecha: '123.46' }, como_pagar: `${PAGAR26[0]} Mail to: 1000 ZZ 132nd St, Testville, FL 00000.`,
    pago_en_linea: { ach: true, texto: 'Online payment is by bank account (ACH) only.' } };
  const RET26 = { v: 1, forma: 'retencion', numero: 'MXP-R-2027-0001', fecha: '2027-03-15', vence: '2027-03-15', terminos: { dias: 0, etiqueta: 'Due on receipt' }, empresa: EMPRESA26, cliente: { nombre: 'Test Client LLC' },
    obra: { id: 'zz', nombre: 'ZZ Ensayo Office Build-out' }, referencias: ['MXP-2027-0001', 'MXP-2027-0003'], lineas: [{ n: 1, tipo: 'retencion', descripcion: 'Retainage release', cantidad: '1', precio: '123.46', importe: '123.46' }],
    totales: { subtotal: '123.46', retencion_pct: '0', retencion: '0.00', a_pagar: '123.46' }, como_pagar: PAGAR26[0] };
  const GUARDA = [
    ['la del hito, con la retención, el enlace y su QR', HITO26, { pago: { url: 'https://pay.c11-pruebas.invalid/zz/plink_0001', monto: '1111.11' }, huella: 'a'.repeat(64) }, '83bae0cfc0f10dcb5dfb2df7b3fea96943e8459d99428b51121adc24d1083912'],
    ['la T&M a 30 días, con notas de un párrafo y los términos', C26({ notas: 'Thank you for your business. Panel schedule attached.' }), { huella: 'b'.repeat(64) }, '2efd5c18dc4fd2255beaededf88e85eeb541da726723ca79b23c77a5e5bfe67c'],
    ['la de la retención', RET26, {}, 'd9e986b5965fcb3cdcf126f2a3873c63db6a87ceac6dd6f88aba9a59646e7aef'],
  ];
  const guarda = [];
  for (const [que, cont, op, quiero] of GUARDA) { const s = sha(Buffer.from(await pdfMod.pintarFactura(libs26, cont, op))); if (s !== quiero) guarda.push({ que, sale: s, quiero }); }
  ok('F56 la factura de siempre es el MISMO archivo que con la función de antes, byte a byte (el sha256 del archivo entero, que es más que comparar el texto): la del hito con su enlace y su QR, la T&M y la de la retención, contra las huellas del pintor del 5-dic',
    guarda.length === 0, guarda);

  // ---- …y contra la función de antes de verdad, si se le da: FACTURAS_ANTES=<carpeta con su index.ts y su pdf.ts> ----
  if (process.env.FACTURAS_ANTES) {
    const modAntes = await import(pathToFileURL(path.join(process.env.FACTURAS_ANTES, 'index.ts')).href);
    modAntes.usarLibreriasDePruebas(libs26);
    const pedir = async (mod, doc) => {
      const r0 = await mod.atender(new Request('http://127.0.0.1/functions/v1/facturas', { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${jwt(UID)}` }, body: JSON.stringify({ accion: 'pdf', documento: doc }) }));
      const t = await r0.text(); respuestas.push(t);
      return { estado: r0.status, j: jsonDe(t) || {} };
    };
    const docs = q(`select coalesce(string_agg(id::text, ',' order by numero), '') from emision_documentos where estado = 'emitida' and proyecto_id <> 'u10-prueba-d'`).split(',').filter(Boolean);
    const distintos = [], sinPdf = []; let iguales = 0;
    for (const d of docs) {
      const a = await pedir(modAntes, d), b = await pedir(modFacturas, d);
      if (a.estado !== 200 && b.estado === a.estado && b.j.codigo === a.j.codigo && b.j.error === a.j.error) { sinPdf.push(`${a.estado} ${a.j.codigo}`); continue; }   // las dos dicen que no, y lo mismo
      if (a.estado === 200 && b.estado === 200 && b.j.ya_estaba === true && a.j.pdf.sha256 === b.j.pdf.sha256 && a.j.pdf.id === b.j.pdf.id && JSON.stringify(a.j.avisos) === JSON.stringify(b.j.avisos)) iguales++;
      else distintos.push({ d, antes: a.j, ahora: b.j });
    }
    ok(`F57 contra la función de antes (FACTURAS_ANTES), factura por factura de las emitidas en esta corrida sin nada de lo del 26-dic: la de antes hace su PDF y la de ahora dice «ya estaba»: el MISMO archivo (sha256) y los mismos avisos (${iguales} de ${docs.length}${sinPdf.length ? `; a ${sinPdf.length} las dos le dicen que no, con el mismo error: ${sinPdf.join(', ')}` : ''})`,
      distintos.length === 0 && iguales >= 5 && iguales + sinPdf.length === docs.length, { iguales, docs: docs.length, sinPdf, distintos });
    // …y «Volver a hacer el PDF» con la función de antes DE VERDAD: ella hace el PDF de una factura con un Enter en las notas
    // (sale el «?») y la de ahora lo vuelve a hacer: otra versión, limpia. De paso: el archivo de la de antes es, byte a byte,
    // el que la F52 registra como «el de antes» (el mismo contenido con un «?» en cada salto)
    const bVR = await borrador({ forma: 'tm', proyecto_id: 'u10-prueba-d', lineas: LINEAS26, notas: 'First visit: rough-in.\nSecond visit: trim-out.\nThank you.' });
    await emitir(bVR.documento.id);
    const aVR = await pedir(modAntes, bVR.documento.id), nVR = await pedir(modFacturas, bVR.documento.id);
    const dVR = await documento(bVR.documento.id);
    const tAVR = textoPdf(objetos.get(aVR.j.pdf && aVR.j.pdf.ruta) || Buffer.alloc(0), 'f-volver-antes-de-verdad').replace(/\s+/g, ' ');
    const tNVR = textoPdf(objetos.get(nVR.j.pdf && nVR.j.pdf.ruta) || Buffer.alloc(0), 'f-volver-ahora-de-verdad');
    const emulado = Buffer.from(await pdfMod.pintarFactura(libs26, { ...dVR.contenido, notas: conInterrogaciones(dVR.contenido.notas) },
      { pago: aVR.j.enlace ? { url: aVR.j.enlace.url, monto: aVR.j.enlace.monto } : null, logo: new Uint8Array(readFileSync(path.join(R, 'assets/lockup.png'))), huella: dVR.huella }));
    ok('F57b «Volver a hacer el PDF» con la función de antes de verdad: su PDF (n 1) dice «rough-in.?Second visit»; el de ahora es otra versión (n 2) con cada renglón en el suyo y sin «?»; y el archivo de la de antes es, byte a byte, el «de antes» que arma la F52',
      aVR.estado === 200 && aVR.j.pdf.n === 1 && /rough-in\.\?Second visit: trim-out\.\?Thank you\./.test(tAVR) && nVR.estado === 200 && nVR.j.ya_estaba === false && nVR.j.pdf.n === 2 &&
      calza(renglones('f-volver-ahora-de-verdad'), 'NOTES', ['First visit: rough-in.', 'Second visit: trim-out.', 'Thank you.']) && !tNVR.includes('?') && sha(emulado) === aVR.j.pdf.sha256 && dVR.pdfs.length === 2,
      { antes: aVR.j, ahora: nVR.j, emulado: sha(emulado) });
  } else ok('F57 y F57b contra la función de antes: omitidas (FACTURAS_ANTES=<carpeta con el index.ts y el pdf.ts de antes>)', true);

  // ---- Deno: la misma función, el mismo archivo ----
  const deno = [DENO, path.join(os.tmpdir(), 'deno')].find((x) => x && existsSync(x));
  if (deno) {
    const bD = await borrador({ forma: 'hito', hito_id: -1010100004 });
    await emitir(bD.documento.id);
    let salida = '';
    const h = spawn(deno, ['run', '--quiet', '-A', path.join(R, 'supabase/functions/facturas/index.ts')], { stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, ...ENTORNO, MXP_PUERTO: String(P_DENO) } });
    hijos.push(h); h.stdout.on('data', (d) => { salida += d; }); h.stderr.on('data', (d) => { salida += d; });
    denoUrl = `http://127.0.0.1:${P_DENO}`;
    let vivo = false;
    for (let i = 0; i < 240 && !vivo; i++) { try { const s = await fetch(`${denoUrl}/`, { method: 'POST', body: '{"accion":"salud"}' }); vivo = s.ok; } catch { await new Promise((x) => setTimeout(x, 500)); } }
    if (!vivo) ok('F36 en Deno: la función arranca', false, salida.slice(-1500));
    else {
      const rd = await llamar({ accion: 'pdf', documento: bD.documento.id }, { deno: true });
      const rn = await llamar({ accion: 'pdf', documento: bD.documento.id });
      ok('F36 en Deno (npm:pdf-lib y npm:qrcode): el PDF sale y se registra; en Node, el MISMO archivo byte a byte (ya_estaba, mismo sha256)',
        rd.estado === 200 && rd.j.pdf && rd.j.pdf.n === 1 && rn.estado === 200 && rn.j.ya_estaba === true && rn.j.pdf.sha256 === rd.j.pdf.sha256, { deno: rd.j, node: rn.j, salida: salida.slice(-800) });
      const rs2 = await llamar({ accion: 'enviar', documento: bD.documento.id }, { deno: true });
      ok('F37 en Deno: enviar (el correo con su adjunto y el envío apuntado)', rs2.estado === 200 && rs2.j.envio && rs2.j.envio.n === 1, rs2.j);
      // (26-dic) y la de los símbolos: en Deno, el mismo archivo y el mismo aviso; y su «salud» dice la versión de hoy
      const rdS = await llamar({ accion: 'pdf', documento: fSim.doc }, { deno: true });
      const sdS = await fetch(`${denoUrl}/functions/v1/facturas?accion=salud`).then((x) => x.json()).catch(() => ({}));
      // (ronda 2) y la de los selectores y la de las notas sin texto: en Deno, también el mismo archivo y los mismos avisos
      const rdT = await llamar({ accion: 'pdf', documento: fTel.doc }, { deno: true });
      const rdV = await llamar({ accion: 'pdf', documento: fVac.doc }, { deno: true });
      const igualEnDeno = (rd, f) => rd.estado === 200 && rd.j.ya_estaba === true && rd.j.pdf.sha256 === (f.r.j.pdf || {}).sha256 && JSON.stringify(rd.j.avisos) === JSON.stringify(f.avisos);
      ok('F58 en Deno, la factura de los símbolos: el MISMO archivo que hizo Node (ya_estaba, el mismo sha256) y el mismo aviso con su cuenta; y su «salud» dice la versión de hoy. Lo mismo la de los selectores de los emojis y la de las notas sin texto',
        igualEnDeno(rdS, fSim) && fSim.avisos.length === 1 && igualEnDeno(rdT, fTel) && igualEnDeno(rdV, fVac) &&
        sdS.version === 'facturas 2026-12-26.1', { deno: rdS.j, selectores: rdT.j, sinTexto: rdV.j, salud: sdS });
    }
  } else ok('F36 en Deno: omitida (no hay Deno en esta máquina: DENO=<ruta>)', true);

  // ---- ninguna llave ----
  const todo = respuestas.join('\n') + JSON.stringify(rs.correos.map((c) => ({ ...c.cuerpo, attachments: undefined })));
  ok('F38 ninguna llave (Stripe ni Resend) en ninguna respuesta ni en ningún correo', !todo.includes(LLAVE) && !todo.includes(RESEND_LLAVE) && !todo.includes('whsec_prueba'));
  ok('F39 la función no escribió nada raro en la consola', !/facturas:/.test(salidaFn), salidaFn.slice(-600));
  console.error = errorOriginal;

  const mal = resultados.filter((x) => !x.ok).length;
  console.log(`\nfacturas-e2e: ${resultados.length - mal}/${resultados.length} ok · fotos en ${FOTOS}`);
  await fin(mal ? 1 : 0);
})().catch(async (e) => { console.error('El arnés se cayó:', e); await fin(2); });

async function fin(codigo) {
  for (const h of hijos) { try { h.kill(); } catch { /* nada */ } }
  try { sim.servidor.close(); } catch { /* nada */ }
  if (!process.env.CONSERVAR) {
    try { execFileSync('psql', ['-X', '-q', '-U', 'editor_sql', '-d', 'postgres', '-c', `drop database if exists ${BD}`], { env: PG_ENV, stdio: 'pipe' }); }
    catch { try { execFileSync('runuser', ['-u', 'postgres', '--', 'psql', '-X', '-q', '-h', '/var/run/postgresql', '-p', PGPORT, '-c', `drop database if exists ${BD}`], { stdio: 'pipe' }); } catch { /* nada */ } }
  }
  process.exit(codigo);
}
