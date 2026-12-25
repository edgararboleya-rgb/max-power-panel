/* suma47-capturar.js — LA BASE SIMULADA de la escena de C-F47 a C-F50 de
   pruebas/conta/pantalla.js (un cargo que es la suma de varios gastos, la
   factura anotada entera y por partes, y el recibo que el banco no nombra),
   SACADA DEL BANCO. Es hermano de f19-capturar.js: aquí tampoco hay una
   mentira escrita a mano. TODO es inventado.

   Este script:
     1. arma <bd> (BORRA la que haya con ese nombre): un clon de la plantilla
        con las capas del árbol (las de f19-capturar.js), y siembra gastos de
        Operaciones y cargos del banco POR LAS PUERTAS DE LA APP (recibos,
        fn_banco_importar_filas, «Casar otra vez», la rutina), cada paso en
        su transacción, como en producción;
     2. deja SEIS ETAPAS y de cada una guarda lo que la pantalla lee (las
        filas de v_banco_bandeja y fn_bandeja_leer), como el dueño:
          · tarjetas: ocho cargos pendientes. Un toque con 2, 6 y 12 gastos;
            «¿Son esos?» con 2 y con 6; «¿Cuáles son?» con más de seis
            maneras (siete botones); «¿Entera o por partes?»; y «¿Es su
            recibo?» (C-F50);
          · una: lo mismo y UN aviso de los de antes (un gasto, no una suma);
          · aviso: lo mismo y UN cargo ya registrado a mano que es una suma;
          · avisos: además, uno que ya está dos veces en el libro, uno con
            varias maneras, uno con la factura también entera, y el de antes;
          · factura: las tarjetas y TRES COMPRAS DE VERDAD con el mismo número de
            factura, una igual a las otras dos juntas ($110.40 = $65.25 + $45.15), con
            sus fotos y su cargo de $220.80: el aviso rojo que pregunta, con su
            botón «Son 3 gastos distintos», y la tarjeta «¿Son distintos?»;
          · antes: la MISMA siembra entera con las capas de ANTES de C-F47
            (las del commit ANTES, que saca de git): lo que lee la app con la
            base de hoy, hasta que se pegue el arreglo;
     3. le pide a la base, CADA CAMINO EN UNA TRANSACCIÓN QUE SE DESHACE, lo
        que contesta a cada toque que la escena da (`toques`: la función, sus
        argumentos tal cual los manda la pantalla, la respuesta y lo que la
        Bandeja lee después). Los argumentos se arman como los arma
        js/conta.js con lo que la base mandó; pantalla.js exige que lo que
        sale del navegador sea IGUAL;
     4. comprueba que cada cosa salió como la escena la necesita (si no, falla
        aquí y dice qué), que no salga ningún nombre de la semilla de siempre,
        y escribe pruebas/conta/pantalla-suma47.json con la huella de c17 y la
        de este archivo (pantalla.js las compara con las del árbol).

   Si c17 cambia, se vuelve a correr.

   Uso (solo el banco; nada de red):
     node pruebas/conta/suma47-capturar.js <bd> [plantilla=g16a] [opciones]
       --lista=<bd nueva>,<bd antes>   bases que ya tienen las capas puestas
                                       (se clonan, no se escriben): no pega nada
       --encima=<a.sql>,<b.sql>        se pegan encima de las capas del árbol, en
                                       una transacción (un arreglo por probar); queda
                                       dicho en el archivo, y pantalla.js lo avisa
   Las bases que arma se borran al terminar (con --deja, se quedan). */
'use strict';
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const { execFileSync } = require('child_process');

const ARGS = process.argv.slice(2).filter(a => !a.startsWith('--'));
const OPC = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, ...v] = a.slice(2).split('='); return [k, v.length ? v.join('=') : true]; }));
const BD = ARGS[0], PLANTILLA = ARGS[1] || 'g16a';
const lista = OPC.lista ? String(OPC.lista).split(',') : null, encima = OPC.encima ? String(OPC.encima).split(',') : [];
if (!BD || !/^[a-z][a-z0-9_]*$/.test(BD) || [PLANTILLA, ...(lista || [])].includes(BD) || /(^|_)g\d+a$|^p24_/.test(BD) || (lista && lista.length !== 2)) {
  console.error('uso: node pruebas/conta/suma47-capturar.js <bd nueva> [plantilla=g16a] [--lista=nueva,antes] [--encima=a.sql,b.sql] [--deja]   (nunca una plantilla)'); process.exit(2);
}
const ROOT = path.resolve(__dirname, '..', '..');
const SALIDA = path.join(__dirname, 'pantalla-suma47.json');
const ENV = { ...process.env, PGHOST: '127.0.0.1', PGPORT: '5433', PGPASSWORD: 'editor_sql' };
const DUENO = '00000000-0000-4000-a000-000000000001';
const huella = f => crypto.createHash('sha1').update(fs.readFileSync(path.join(ROOT, f))).digest('hex').slice(0, 12);
const CAPAS = ['c3-puentes', 'c6-banco', 'c8-contador', 'c10-costo-obra', 'c15-nomina', 'c16-tablero', 'c17-bandeja'].map(c => `docs/conta/${c}.sql`);
// el último commit con las tres capas de antes de C-F47 (marca 2026122301)
const ANTES = '1f18c67', HUELLAS = ['docs/conta/c17-bandeja.sql', 'pruebas/conta/suma47-capturar.js'];

// ---------- el banco ----------
const su = sql => execFileSync('runuser', ['-u', 'postgres', '--', 'psql', '-X', '-q', '-h', '/var/run/postgresql', '-p', '5433', '-v', 'ON_ERROR_STOP=1', '-c', sql], { cwd: '/', stdio: ['ignore', 'pipe', 'pipe'] });
const correr = (bd, sql, una) => execFileSync('psql', ['-X', '-q', '-At', '-v', 'ON_ERROR_STOP=1', '-U', 'editor_sql', '-d', bd, ...(una ? ['-1'] : []), '-f', '-'], { env: ENV, input: sql, stdio: ['pipe', 'pipe', 'pipe'], maxBuffer: 1 << 28 }).toString();
const hechas = [];
const clonar = (de, a) => { su(`drop database if exists ${a} with (force)`); su(`create database ${a} template ${de} owner editor_sql`); su(`alter database ${a} set search_path = "$user", public, extensions`); su(`grant create on database ${a} to editor_sql`); hechas.push(a); };
const dolar = s => { let t = 'q'; while (s.includes(`$${t}$`)) t += 'x'; return `$${t}$${s}$${t}$`; };
const j = v => `${dolar(JSON.stringify(v))}::jsonb`;
const corto = x => JSON.stringify(x).slice(0, 900);
const exige = (si, que, x) => { if (!si) throw new Error(`suma47-capturar: ${que}${x === undefined ? '' : ': ' + corto(x)}`); };

// (pg_temp vive lo que la conexión: va delante de cada guion)
const AYUDA = `
set client_min_messages = error;
create function pg_temp.d() returns date language sql stable as $f$ select greatest(fn_fecha_miami(now()) - 3, date_trunc('month', fn_fecha_miami(now()))::date) $f$;
create function pg_temp.yo() returns void language plpgsql as $f$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', '${DUENO}', 'role', 'authenticated', 'aal', 'aal2')::text, true);
  perform set_config('request.jwt.claim.sub', '${DUENO}', true);
  execute 'set local role authenticated';
end $f$;
-- como la pantalla por PostgREST: un error vuelve como {ERROR, message}
create function pg_temp.pedir(p_sql text) returns jsonb language plpgsql as $f$
declare v jsonb; c text; m text;
begin
  perform pg_temp.yo();
  begin
    execute p_sql into v;
  exception when others then
    get stacked diagnostics c = returned_sqlstate, m = message_text;
    v := jsonb_build_object('ERROR', c, 'message', m);
  end;
  execute 'reset role';
  return v;
end $f$;
-- OPERACIONES: un gasto anotado (sin foto, o con ella), y la foto que llega después
create function pg_temp.gasto(p_id bigint, p_obra text, p_total numeric, p_prov text, p_num text default null, p_cat text default 'material', p_dias int default 0, p_co text default null, p_ruta text default null) returns void language plpgsql as $f$
begin
  perform pg_temp.yo();
  insert into recibos (id, proyecto_id, ruta, total, proveedor, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, num_recibo, co)
  overriding system value
  values (p_id, p_obra, p_ruta, p_total, p_prov, case when p_ruta is null then 'sin_foto' else 'leido' end, auth.uid(),
          (pg_temp.d() - p_dias + time '12:00') at time zone 'America/New_York', pg_temp.d() - p_dias, p_cat, 'credito', case when p_ruta is null then null else '9947' end, p_num, p_co);
end $f$;
create function pg_temp.foto(p_id bigint) returns void language plpgsql as $f$
begin
  perform pg_temp.yo();
  update recibos set ruta = 'recibos/zz47/' || p_id || '.jpg', estado = 'leido', ultimos4 = '9947' where id = p_id;
end $f$;
-- EL BANCO: un cargo que llega, «Casar otra vez» y abrir la Bandeja (la rutina)
create function pg_temp.cargo(p_id text, p_monto numeric, p_desc text) returns void language plpgsql as $f$
begin
  perform pg_temp.yo();
  perform fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '2100-9947', 'nombre', 'Plaid · suma47 · ' || p_id,
    'filas', jsonb_build_array(jsonb_build_object('id', 'ZZ47-' || p_id, 'fecha', pg_temp.d()::text, 'plaid_monto', p_monto::text, 'descripcion', p_desc, 'tipo', 'DEBIT', 'pendiente', false))));
end $f$;
create function pg_temp.mov(p_id text) returns uuid language sql stable as $f$ select m.id from movimientos_banco m where m.id_externo = 'ZZ47-' || p_id order by m.importado_el desc limit 1 $f$;
create function pg_temp.casar() returns void language plpgsql as $f$ begin perform pg_temp.yo(); perform fn_banco_casar_todo(); perform fn_bandeja_solo('{}'); end $f$;
-- registrar un cargo a mano, por «Más opciones»
create function pg_temp.mano(p_id text, p_obra text) returns void language plpgsql as $f$
declare r jsonb;
begin
  perform pg_temp.yo();
  r := fn_bandeja_hacer(pg_temp.mov(p_id), 'gasto', jsonb_build_object('cuenta', '5100', 'proyecto_id', p_obra), '{"fuente": "mas"}');
  if not (r->>'hecho')::boolean then raise exception 'registrar % a mano: %', p_id, r; end if;
end $f$;
`;

// ---------- 1. las bases con las capas ----------
const [CON, SIN] = lista || [`${BD}_con`, `${BD}_sin`];
if (!lista) {
  const capaDe = { [CON]: f => fs.readFileSync(path.join(ROOT, f), 'utf8'), [SIN]: f => execFileSync('git', ['show', `${ANTES}:${f}`], { cwd: ROOT, maxBuffer: 1 << 28 }).toString() };
  for (const bd of [CON, SIN]) {
    clonar(PLANTILLA, bd);
    for (const f of CAPAS) correr(bd, capaDe[bd](f), true);
    if (bd === CON && encima.length) correr(bd, encima.map(f => fs.readFileSync(f, 'utf8')).join('\n'), true);
    console.log(`  ${bd}: ${bd === CON ? `las capas del árbol${encima.length ? ` y encima ${encima.map(f => path.basename(f)).join(', ')}` : ''}` : `las capas de antes (${ANTES})`}`);
  }
}
const marcas = bd => JSON.parse(correr(bd, `select jsonb_build_object('c3', fn_puente_version(), 'c6', fn_banco_version(), 'c17', fn_bandeja_version())`).trim());

// ---------- 2. la siembra ----------
// Las obras (nombres largos a propósito: son los que se salen de un teléfono), una tarjeta y las reglas de siempre
const A = 'zz47-casa-roble', B = 'zz47-oficina-norte', C = 'zz47-los-almendros', D = 'zz47-plaza-central';
const CATALOGO = `
insert into proyectos (id, tipo, nombre, cliente, estado) values
  ('${A}', 'residencial', 'ZZ Casa Roble', 'ZZ Cliente Uno LLC', 'ejecucion'), ('${B}', 'residencial', 'ZZ Oficina Norte', 'ZZ Cliente Dos Inc', 'ejecucion'),
  ('${C}', 'residencial', 'ZZ Residencia Los Almendros de la Colina', 'ZZ Cliente Tres Inc', 'ejecucion'), ('${D}', 'residencial', 'ZZ Local 12 Plaza Central', 'ZZ Cliente Cuatro LLC', 'ejecucion');
insert into cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
values ('2100-9947', 'Tarjeta de prueba 9947', 'Test card 9947', 'pasivo', 'haber', true, 'prohibida', 'prohibida') on conflict (codigo) do nothing;
select fn_tarjeta_alta('9947', '2100-9947', 'Tarjeta de prueba 9947');
select fn_mapeo_categoria('material', '5100'), fn_mapeo_categoria('herramienta', '6400'), fn_mapeo_metodo_pago('credito', 'tarjeta');`;
const G = (id, obra, total, prov, num, mas = '') => `select pg_temp.gasto(${id}, '${obra}', ${total}, '${prov}', ${num ? `'${num}'` : 'null'}${mas});`;
const CARGO = (id, monto, desc) => `select pg_temp.cargo('${id}', ${monto}, '${desc}');`;
const obras = [A, B, C, D];
// los doce de una factura, y los seis (con un CO y con dos categorías: la cuenta no es una sola)
const DOCE = Array.from({ length: 12 }, (_, i) => [47301 + i, obras[i % 4], (21.35 + i * 7.4).toFixed(2)]);
const SEIS = [[47201, A, '61.20'], [47202, B, '35.15', `, p_co => 'CO-2'`], [47203, C, '48.90', `, 'herramienta'`], [47204, D, '27.45'], [47205, A, '19.99', `, 'herramienta'`], [47206, B, '88.10']];
const DUDA = [[47451, A, '31.15'], [47452, B, '42.35'], [47453, C, '53.55'], [47454, D, '64.75'], [47455, A, '75.95'], [47456, B, '87.15']];
const suma = xs => xs.reduce((s, x) => s + Math.round(Number(x[2]) * 100), 0) / 100;
const TARJETAS = [
  G(47101, A, 120.10, 'Zzbreaker Supply', 'F-5601'), G(47102, B, 80.25, 'Zzbreaker Supply', 'F-5601'), CARGO('dos', 200.35, 'ZZBREAKER SUPPLY 0042 OCALA FL'),
  ...SEIS.map(([id, o, t, mas]) => G(id, o, t, 'Zzconduit Depot', 'F-7706', mas || '')), CARGO('seis', suma(SEIS), 'ZZCONDUIT DEPOT 0042 OCALA FL'),
  ...DOCE.map(([id, o, t]) => G(id, o, t, 'Zzlampara Supply', 'F-1212')), CARGO('doce', suma(DOCE), 'ZZLAMPARA SUPPLY 0042 OCALA FL'),
  // el banco escribe otra tienda, y además hay otro gasto de ese proveedor ese día: se pregunta
  G(47401, A, 44.40, 'Zzalambre Centro', null), G(47402, C, 55.65, 'Zzalambre Centro', null), CARGO('duda', 100.05, 'ZZTACOS EL PRIMO 0042 OCALA FL'),
  ...DUDA.map(([id, o, t]) => G(id, o, t, 'Zzpanel Centro', 'F-4545')), CARGO('duda6', suma(DUDA), 'ZZPANADERIA LUNA 0042 OCALA FL'),
  // ocho gastos de un mismo día y muchas maneras de sumar 60.00
  ...Array.from({ length: 8 }, (_, i) => G(47501 + i, obras[(i + 1) % 3], (10 * (1 + ((i + 1) % 4))).toFixed(2), 'Zzmany Supply', null)), CARGO('cuales', 60.00, 'ZZMANY SUPPLY OCALA FL'),
  // la misma factura, entera y por partes
  G(47601, A, 71.10, 'Zzxilofon Supply', 'F-9002'), G(47602, B, 50.20, 'Zzxilofon Supply', 'F-9002'), G(47603, A, 121.30, 'Zzxilofon Supply', 'F-9002'), CARGO('partes', 121.30, 'ZZXILOFON SUPPLY 0042 OCALA FL'),
  // (C-F50) el recibo con su foto, y el banco escribe otra tienda
  `select pg_temp.gasto(47701, '${A}', 47.77, 'Zzferreteria Sol', 'F-7001', p_ruta => 'recibos/zz47/47701.jpg');`, CARGO('nombre', 47.77, 'ZZMARISCOS DEL PUERTO 0042 OCALA FL'),
  'select pg_temp.casar();', 'select pg_temp.casar();'];
// UN aviso de los de antes: un gasto suelto y su cargo registrado a mano en OTRA obra
const UNA = [CARGO('una', 64.30, 'ZZTIMBAL SUPPLY 0042 OCALA FL'), 'select pg_temp.casar();', `select pg_temp.mano('una', '${B}');`, G(47801, A, 64.30, 'Zztimbal Supply', 'F-8801'), 'select pg_temp.casar();'];
// UN cargo registrado a mano, y después los dos gastos que lo suman
const AVISO = [CARGO('mano', 121.80, 'ZZGAITA SUPPLY 0042 OCALA FL'), 'select pg_temp.casar();', `select pg_temp.mano('mano', '${D}');`, G(47811, A, 71.35, 'Zzgaita Supply', 'F-9005'), G(47812, B, 50.45, 'Zzgaita Supply', 'F-9005'), 'select pg_temp.casar();'];
const AVISOS = [
  // el que ya está dos veces: la foto de uno entró cuando el otro todavía no estaba anotado
  CARGO('doble', 122.90, 'ZZOBOE SUPPLY 0042 OCALA FL'), 'select pg_temp.casar();', `select pg_temp.mano('doble', '${D}');`, G(47821, A, 71.45, 'Zzoboe Supply', 'F-9006'), 'select pg_temp.foto(47821);', 'select pg_temp.casar();', G(47822, B, 51.45, 'Zzoboe Supply', 'F-9006'),
  // el de varias maneras
  CARGO('maneras', 97.30, 'ZZWATT SUPPLY OCALA FL'), 'select pg_temp.casar();', `select pg_temp.mano('maneras', '${D}');`, ...[1, 2, 3, 4].map(i => G(47830 + i, i % 2 ? B : A, 48.65, 'Zzwatt Supply', null)),
  // el de la factura entera y sus partes
  CARGO('entera', 121.90, 'ZZFLAUTA SUPPLY 0042 OCALA FL'), 'select pg_temp.casar();', `select pg_temp.mano('entera', '${D}');`, G(47841, A, 71.40, 'Zzflauta Supply', 'F-9007'), G(47842, B, 50.50, 'Zzflauta Supply', 'F-9007'), G(47843, A, 121.90, 'Zzflauta Supply', 'F-9007'),
  'select pg_temp.casar();'];
// tres compras distintas con el mismo número de factura, y una es igual a las otras dos juntas: parece «entera y por partes», y no lo es
const FACTURA = [...[[47901, A, 110.40], [47902, B, 65.25], [47903, C, 45.15]].flatMap(([id, o, t]) => [G(id, o, t, 'Zzviolin Supply', 'F-9100'), `select pg_temp.foto(${id});`]), 'select pg_temp.casar();',
  CARGO('factura', 220.80, 'ZZVIOLIN SUPPLY 0042 OCALA FL'), 'select pg_temp.casar();', 'select pg_temp.casar();'];
const sembrar = (bd, pasos) => correr(bd, AYUDA + pasos.join('\n'));

// ---------- 3. lo que la pantalla lee, y lo que contesta a cada toque ----------
const FIJO = ['categorias', 'cuentas_propias', 'prestamos', 'cuadrilla', 'proveedores', 'version', 'tarifas'];
const limpio = l => { exige(!l.ERROR, 'fn_bandeja_leer no contestó', l); return Object.fromEntries(Object.entries(l).filter(([k]) => !FIJO.includes(k))); };
const SQL_LEER = `select fn_bandeja_leer('{}')`, SQL_FILAS = `select coalesce(jsonb_agg(to_jsonb(b) order by b.alarma desc, b.fecha, b.movimiento_id), '[]'::jsonb) from v_banco_bandeja b`;
const pide = sql => `select coalesce(pg_temp.pedir(${dolar(sql)})::text, 'null');`;
const pedir = (bd, sqls) => { const out = correr(bd, ['begin;', AYUDA, ...sqls, 'rollback;'].join('\n')).split('\n').filter(l => l.length); return out.map(l => JSON.parse(l)); };
const etapa = bd => { const [leer, filas, ids] = pedir(bd, [pide(SQL_LEER), pide(SQL_FILAS), `select jsonb_object_agg(substr(m.id_externo, 6), m.id)::text from movimientos_banco m where m.id_externo like 'ZZ47-%';`]);
  exige(Array.isArray(filas), 'v_banco_bandeja no contestó', filas); return { ids, filas, leer: limpio(leer) }; };
// un camino: varios toques seguidos en la misma transacción (que se deshace). `cambia`: solo lo que quedó distinto de la etapa
const toques = {};
const camino = (nombre, bd, et, pasos) => {
  const sqls = [];
  for (const p of pasos) sqls.push(pide(p.fn === 'fn_bandeja_hacer' ? `select fn_bandeja_hacer('${p.args.p_movimiento}', '${p.args.p_accion}', ${j(p.args.p_datos)}, ${j(p.args.p_opciones)})`
    : `select fn_bandeja_unir(${p.args.p_mov === null ? 'null' : `'${p.args.p_mov}'`}, ${p.args.p_recibo}, ${j(p.args.p_op)})`),
    // (lo que la base comprueba al cerrar la transacción —que el asiento cuadre—, aquí mismo: esta se deshace)
    'set constraints all immediate; set constraints all deferred;', pide(SQL_LEER), pide(SQL_FILAS));
  const r = pedir(bd, sqls);
  toques[nombre] = pasos.map((p, i) => { const [resp, leer, filas] = r.slice(i * 3, i * 3 + 3); exige(!resp.ERROR, `${nombre}, toque ${i + 1}: la base dijo que no`, resp);
    const l = limpio(leer); return { fn: p.fn, args: p.args, resp, despues: { filas, leer: Object.fromEntries(Object.keys({ ...et.leer, ...l }).filter(k => JSON.stringify(l[k]) !== JSON.stringify(et.leer[k])).map(k => [k, l[k] === undefined ? null : l[k]])) } }; });
  return toques[nombre];
};
// los argumentos, como los arma js/conta.js: «Así es» de una recomendación (o de un botón con su acción) y los botones de `une`
const asi = (mov, x) => ({ fn: 'fn_bandeja_hacer', args: { p_movimiento: mov, p_accion: x.accion || 'banco', p_datos: x.accion ? x.datos : { opcion: Number(x.opcion), huella: x.huella }, p_opciones: { fuente: 'recomendacion' } } });
const une = (mov, recibo, op) => ({ fn: 'fn_bandeja_unir', args: { p_mov: mov, p_recibo: recibo, p_op: op } });

console.log('sembrando…');
const NUM = [`${BD}_t`, `${BD}_u`, `${BD}_a`, `${BD}_v`, `${BD}_s`, `${BD}_f`];
clonar(CON, NUM[0]); sembrar(NUM[0], [CATALOGO, ...TARJETAS]);
clonar(NUM[0], NUM[1]); sembrar(NUM[1], UNA);
clonar(NUM[0], NUM[2]); sembrar(NUM[2], AVISO);
clonar(NUM[2], NUM[3]); sembrar(NUM[3], [...UNA, ...AVISOS]);
clonar(NUM[0], NUM[5]); sembrar(NUM[5], FACTURA);
clonar(SIN, NUM[4]); sembrar(NUM[4], [CATALOGO, ...TARJETAS, ...AVISO, ...UNA, ...AVISOS]);
const etapas = { tarjetas: etapa(NUM[0]), una: etapa(NUM[1]), aviso: etapa(NUM[2]), avisos: etapa(NUM[3]), factura: etapa(NUM[5]), antes: etapa(NUM[4]) };

// ---------- 4. que salió como la escena lo necesita ----------
const T = etapas.tarjetas, rec = (k, e = T) => (e.leer.tarjetas[e.ids[k]] || {}).rec || {}, av = e => ((e.leer.en_banco || {}).avisos) || [];
exige(['dos', 'seis', 'doce'].every(k => rec(k).accion === 'gasto' && !rec(k).elige) && [2, 6, 12].every((n, i) => rec(['dos', 'seis', 'doce'][i]).datos.recibos.length === n), 'los tres de un toque', ['dos', 'seis', 'doce'].map(k => rec(k)));
exige(rec('dos').datos.cuenta === '5100' && rec('seis').datos.cuenta === '', 'la cuenta: la suya si es una sola, vacía si hay varias', [rec('dos').datos.cuenta, rec('seis').datos.cuenta]);
exige(['duda', 'duda6'].every(k => rec(k).pill === '¿Son esos?' && rec(k).elige.length === 2 && rec(k).elige[1].op.no === true && /Ojo: /.test(rec(k).aviso)), '«¿Son esos?»', [rec('duda'), rec('duda6')]);
exige(rec('cuales').pill === '¿Cuáles son?' && rec('cuales').elige.length === 7 && /Aquí van 6/.test(rec('cuales').aviso), '«¿Cuáles son?» con siete botones', rec('cuales'));
exige(rec('partes').pill === '¿Entera o por partes?' && rec('partes').elige.length === 3 && rec('partes').elige[2].op.recibos.length === 3, '«¿Entera o por partes?»', rec('partes'));
exige(rec('nombre').pill === '¿Es su recibo?' && rec('nombre').elige.length === 2 && rec('nombre').elige[1].op.no === true, '«¿Es su recibo?»', rec('nombre'));
exige(Object.values(T.leer.tarjetas).every(t => ((t.rec || {}).elige || []).every(o => !(o.op && o.op.no) || /^Voy a /.test(o.confirma || ''))), 'todo «no» lleva lo que se lee antes de guardar, en futuro');
exige(av(T).length === 0 && av(etapas.una).length === 1 && av(etapas.una)[0].por !== 'suma' && av(etapas.aviso).length === 1 && av(etapas.aviso)[0].por === 'suma', 'los avisos de cada etapa', [av(T), av(etapas.una), av(etapas.aviso)]);
const AV = av(etapas.avisos);
exige(AV.length === 5 && AV.filter(a => a.por === 'suma').length === 4 && AV.some(a => /ese dinero está dos veces en el libro/.test(a.texto)) && AV.some(a => /^Hay 3 maneras/.test(a.texto)) && AV.some(a => /además entera/.test(a.texto)), 'los cinco avisos', AV);
// (la base de antes: el del gasto en otra obra y el de la factura entera; del que ya está dos veces o de varias maneras, ni una palabra)
exige(av(etapas.antes).length === 2 && av(etapas.antes).every(a => a.por !== 'suma') && !/"sumas?"|¿Son esos|¿Cuáles son|por partes/.test(JSON.stringify(etapas.antes.leer)), 'la base de antes no sabe nada de sumas', av(etapas.antes).map(a => [a.por, a.recibo, a.texto]));

const id = k => T.ids[k], unir = o => une(o.une.movimiento, o.une.recibo, o.op);
for (const k of ['dos', 'seis', 'doce']) { const [t] = camino(k, NUM[0], T, [asi(id(k), rec(k))]); exige(t.resp.hecho === true && !t.despues.filas.some(f => f.movimiento_id === id(k)), `«Así es» de ${k}`, t.resp); }
for (const [k, n] of [['duda_si', 'duda'], ['cuales_una', 'cuales'], ['partes_partes', 'partes']]) { const [t] = camino(k, NUM[0], T, [asi(id(n), rec(n).elige[0])]); exige(t.resp.hecho === true, k, t.resp); }
{ const [t] = camino('partes_entera', NUM[0], T, [asi(id('partes'), rec('partes').elige[1])]); exige(t.resp.hecho === true, 'la factura entera', t.resp); }
for (const [k, n] of [['cuales_no', 'cuales'], ['partes_no', 'partes'], ['nombre_no', 'nombre']]) { const e = rec(n).elige; const [t] = camino(k, NUM[0], T, [unir(e[e.length - 1])]);
  exige(t.resp.hecho === true && t.despues.filas.some(f => f.movimiento_id === id(n)) && !((t.despues.leer.tarjetas || T.leer.tarjetas)[id(n)].rec || {}).elige, `${k}: el cargo sigue en la Bandeja y ya no pregunta`, [t.resp, ((t.despues.leer.tarjetas || {})[id(n)] || {}).rec]); }
{ const [t] = camino('nombre_si', NUM[0], T, [asi(id('nombre'), rec('nombre').elige[0])]); exige(t.resp.hecho === true && !t.despues.filas.some(f => f.movimiento_id === id('nombre')), '«Sí, es su recibo»', t.resp); }
// el «no» de «¿Son esos?», un renglón con su «Quitar», y al quitarlo la pregunta vuelve
{ const no = rec('duda').elige[1], [a, b] = camino('duda_no', NUM[0], T, [unir(no), une(no.une.movimiento, no.une.recibo, { quita_no: true })]);
  const suyos = (a.despues.leer.recientes || []).filter(r => r.union);
  exige(suyos.length === 1 && suyos[0].union.origen === 'no' && suyos[0].union.recibo === no.une.recibo && /no es de estos gastos/.test(suyos[0].texto), 'un renglón para los dos gastos', suyos);
  exige(b.resp.hecho === true && b.despues.leer.tarjetas === undefined, 'al quitarlo la pregunta vuelve igual', [b.resp, Object.keys(b.despues.leer)]); }
// el aviso del cargo ya registrado: «Sí» y «No» (con su porqué), y quitar ese «no»
{ const E = etapas.aviso, a = av(E)[0], MOT = 'son dos compras: fui dos veces ese día';
  const [s] = camino('aviso_si', NUM[2], E, [une(a.botones[0].movimientos[0], a.recibo, a.botones[0].op)]);
  const [n] = camino('aviso_no', NUM[2], E, [une(a.botones[1].movimientos[0], a.recibo, { ...a.botones[1].op, motivo: MOT })]);
  exige([s, n].every(t => t.resp.hecho === true && ((t.despues.leer.en_banco || {}).avisos || []).length === 0), 'contestado, el aviso se va', [s.resp, n.resp]); }

// tres compras distintas con el mismo número: el rojo PREGUNTA y trae su botón; la tarjeta de su cargo pregunta lo mismo. Dicho por
// cualquiera de los dos sitios, el rojo se va, entra la que esperaba y la tarjeta propone los tres con un toque
{ const E = etapas.factura, k28 = (E.leer.control || []).find(k => k.orden === 28), tj = E.ids.factura, r0 = rec('factura', E), sinRojo = t => !((t.despues.leer.control === undefined ? E.leer.control : t.despues.leer.control) || []).some(k => k.orden === 28);
  exige(k28 && (k28.botones || []).length === 1 && k28.botones[0].boton === 'Son 3 gastos distintos' && k28.botones[0].op.recibos.length === 3 && /F-9100/.test(k28.texto), 'el rojo de la factura, con su botón', k28);
  exige(r0.pill === '¿Son distintos?' && r0.elige.length === 2 && r0.elige[0].op.distintas === true && r0.elige[1].op.no === true, '«¿Son distintos?»', r0);
  const b = k28.botones[0], di = une(null, b.recibo, b.op), rd = t => ((t.despues.leer.tarjetas || {})[tj] || {}).rec || {}, tres = t => t.resp.hecho === true && sinRojo(t) && rd(t).accion === 'gasto' && (rd(t).datos.recibos || []).length === 3 && !rd(t).elige;
  const [d] = camino('factura_distintas', NUM[5], E, [di]); exige(tres(d), 'dicho en el rojo, la tarjeta propone los tres', [d.resp, rd(d), d.despues.leer.control]);
  const [, y] = camino('factura_distintas', NUM[5], E, [di, asi(tj, rd(d))]); exige(y.resp.hecho === true && !y.despues.filas.some(f => f.movimiento_id === tj) && sinRojo(y), '…y «Así es» registra el cargo', y.resp);
  const [s] = camino('factura_si', NUM[5], E, [unir(r0.elige[0])]); exige(tres(s), 'dicho en la tarjeta', [s.resp, rd(s)]);
  const [n] = camino('factura_no', NUM[5], E, [unir(r0.elige[1])]); exige(n.resp.hecho === true && n.despues.filas.some(f => f.movimiento_id === tj) && !rd(n).elige && !sinRojo(n), '«No son esos»: el cargo sigue y el rojo también', [n.resp, rd(n)]); }

// ---------- 5. que no salga nada de verdad ----------
const out = {
  que: 'La base simulada de la escena de C-F47 a C-F50 (un cargo que es la suma de varios gastos), sacada del banco de pruebas por pruebas/conta/suma47-capturar.js: cada respuesta es la que dio la base, como el dueño. Todo inventado.',
  capturado: correr(NUM[0], 'select fn_fecha_miami(now())').trim(), marcas: marcas(CON), marcas_antes: marcas(SIN), ...(encima.length || lista ? { encima: encima.length ? encima.map(f => path.basename(f)) : ['--lista'] } : {}),
  huellas: Object.fromEntries(HUELLAS.map(f => [f, huella(f)])), etapas, toques };
const texto = JSON.stringify(out, null, 1), malo = /p[eé]rez|\bnch\b|ruiz|gustavo|\bpedro\b|edgar@|@(?!example\.com)[a-z0-9-]+\.(com|net|org)/i.exec(texto);
if (malo) throw new Error(`en lo capturado sale «${malo[0]}»: ${texto.slice(Math.max(0, malo.index - 120), malo.index + 80)}`);
fs.writeFileSync(SALIDA, texto + '\n');
if (!OPC.deja) for (const b of hechas) su(`drop database if exists ${b} with (force)`);
console.log(`escrito ${path.relative(ROOT, SALIDA)} (${Math.round(texto.length / 1024)} KB): ${Object.keys(etapas).length} etapas, ${Object.keys(toques).length} caminos, capas ${JSON.stringify(out.marcas)}`);
