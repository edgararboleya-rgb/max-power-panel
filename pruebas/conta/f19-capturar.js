/* f19-capturar.js — LA BASE SIMULADA de la Bandeja nueva (c17) y de las
   cuentas y reportes en inglés (c18) de pruebas/conta/pantalla.js, SACADA
   DEL BANCO.

   Como el tablero (f16): no hay una mentira escrita a mano para lo que la
   base contesta. Cada respuesta que la pantalla recibe en pantalla.js de
   fn_bandeja_* y de fn_fiscal_* es la que dio el banco (Postgres 17 en
   127.0.0.1:5433) a esa misma llamada, como el dueño (authenticated, aal2).
   Este script:
     1. arma <bd> (BORRA la que haya con ese nombre): un clon de la plantilla
        (de fábrica g16a: producción con la lista v305) con las capas del
        árbol que han cambiado desde entonces, en el orden en que las pega
        Edgar (c3, c6 en sus partes, c8, c10, c15, c16), y encima c17-bandeja.sql,
        c18-fiscal.sql y f19-semilla.sql (una Bandeja con veinte movimientos
        inventados: comercios, un prestamista, el depósito de un procesador
        de tarjetas, un Zelle, el cajero, cuotas, intereses);
     2. le pide a la base, como el dueño, lo que la pantalla pide: la
        Bandeja (v_banco_bandeja), fn_bandeja_leer, las facturas por cobrar;
        y, CADA UNO EN UNA TRANSACCIÓN QUE SE DESHACE, lo que contesta cada
        «Así es» que la pantalla prueba y cómo queda la Bandeja después (lo
        que se lee): la recomendación de un gasto, la de un gasto de obra
        (con la obra del día y sin obra), el préstamo, el depósito del
        procesador con sus dos facturas y su comisión, el Zelle de una LLC,
        un pago parcial elegido a mano, dinero del dueño sin y con su
        porqué, los lotes del banco y un grupo; LA CADENA de lo que entra
        solo (un grupo con «que lo siguiente entre solo», llega otro cargo y
        entra solo, se deshace, se apaga, se olvida); lo que el «Dímelo»
        guarda para varias respuestas de la IA (la función de borde no se
        llama aquí: su respuesta va escrita, como la daría el simulador, y lo
        que se captura es lo que la BASE valida y guarda), aprobar y
        rechazar; la propuesta de la IA de c8 aprobada por su puerta; y lo
        fiscal: fn_fiscal_leer, el paquete del año con el 1120 y con el
        1120-S, y la forma confirmada;
        (segunda vuelta) y LOS GUIONES, cada uno en UNA transacción, paso a
        paso como los daría la pantalla: el recibo que llega después de
        registrar su cargo (ninguno se cambia solo: los tres esperan arriba;
        de dos cargos iguales, «es otra compra» con el freno y su porqué, y
        «es su recibo»), una
        decisión por grupo que se deshace entera (su tanda), lo ya
        contestado que se toca otra vez («fuera»), el freno del banco con su
        huella (por «Más opciones» y por el «Dímelo»), el pago a la
        cuadrilla que c10 apunta y no registra («dicho»), una propuesta que
        ya no está pendiente (MX008), el paquete de un año que la app no
        lleva, y los nombres en inglés que traen las vistas de los estados;
        (tercera vuelta) LA LECTURA POR PARTES: la Bandeja leída con el reloj
        corto (lo que no dio tiempo vuelve en «faltan», con su tarjeta
        «pensando») y las partes que la pantalla pide después; en cada acción
        suelta, que lo que la base contesta a {ids: los hermanos de lo
        contestado} es lo que f19-parte.js saca de la lectura entera (con eso
        contesta pantalla.js las lecturas por partes); las tres propuestas de
        la IA de antes (c8) aprobadas por su puerta y ANOTADAS por la Bandeja
        (un gasto, algo personal y un gasto de obra con su obra); deshacer
        una decisión por grupo que dejó «que entre solo» (se apaga, o no, si
        Edgar lo dice) y que el cargo siguiente espera; y la tarifa de un
        procesador que se olvida;
        (cuarta vuelta) seis guiones más —el recibo que llega después EN EL
        OTRO ORDEN («es su recibo» en la primera de dos compras iguales: la
        otra deja de esperar); el pago de la tarjeta con UNA SEGUNDA TARJETA
        del mismo banco dada de alta (la tarjeta pregunta cuál: «elige»); un
        botón de «Lo que dice el banco» validado y registrado POR LA BANDEJA
        (el Zelle que paga entera una factura sin marcar: queda cobrada en
        Proyectos); deshacer para corregir (lo deshecho no se propone otra
        vez) y deshacer olvidando lo recordado; y el depósito y el cargo de
        un PRESTAMISTA (el cargo, registrado como un gasto, frena)—; un guion
        puede cambiar la fila de un movimiento que ya esperaba, así que con
        «conFilas» cada paso guarda las filas de la Bandeja que son nuevas o
        distintas de las del principio; lo registrado por el camino de antes
        («Otra cosa…») y ANOTADO después por la Bandeja (fuente «mas»), y
        deshecho; y el paquete del AÑO SIGUIENTE (la balanza con el renglón
        del resultado de años anteriores y sus totales en cero);
        (sexta vuelta, 6b) y el guion de LA LÍNEA DE CRÉDITO: se da de alta
        una línea de un prestamista inventado y llegan dos pagos y un
        desembolso; el primer pago se registra con sus intereses y el segundo
        por el «Dímelo» (lo que la base guarda dice qué pide, y se aprueba
        con ellos);
     3. revisa que en lo capturado no salga ningún nombre de la semilla de
        siempre (los ids de obra de 02-semilla.sql son inventados y ya son
        públicos: se quitan antes de revisar);
     4. escribe pruebas/conta/pantalla-f19.json, con la huella de c17, de
        c18 y de la semilla (pantalla.js las compara con las del árbol).
   Los números son los del banco el día en que se capturó (las fechas son
   de los doce días anteriores). Si c17, c18 o la semilla cambian, se vuelve
   a correr.

   Uso (solo el banco; nada de red):
     node pruebas/conta/f19-capturar.js <bd> [plantilla=g16a]
   Tarda unos 20 s. La base queda; se borra a mano:
     runuser -u postgres -- psql -X -h /var/run/postgresql -p 5433 -c "drop database <bd>" */
'use strict';
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const { execFileSync } = require('child_process');
const { parteDe, comparable } = require('./f19-parte.js');

const ARGS = process.argv.slice(2).filter(a => !a.startsWith('--'));
const BD = ARGS[0], PLANTILLA = ARGS[1] || 'g16a';
const SAGRADAS = ['g16a', 'g15a', 'g12a', 'g10a', 'g9a', 'g8a', 'f9fix', 'p1fab', 'c9perf', PLANTILLA];
if (!BD || !/^[a-z][a-z0-9_]*$/.test(BD) || SAGRADAS.includes(BD)) {
  console.error('uso: node pruebas/conta/f19-capturar.js <bd nueva> [plantilla=g16a]   (nunca una plantilla)'); process.exit(2);
}
const ROOT = path.resolve(__dirname, '..', '..');
const SALIDA = path.join(__dirname, 'pantalla-f19.json');
const ENV = { ...process.env, PGHOST: '127.0.0.1', PGPORT: '5433', PGPASSWORD: 'editor_sql' };
const DUENO = '00000000-0000-4000-a000-000000000001';
const huella = f => crypto.createHash('sha1').update(fs.readFileSync(path.join(ROOT, f))).digest('hex').slice(0, 12);
// (14-dic, C-F21) las partes de c6, en orden: las que genera pruebas/conta/partir-c6.py (desde ese día, tres)
const PARTES_C6 = fs.readdirSync(path.join(ROOT, 'docs/conta')).map(f => /^c6-banco-parte(\d+)\.sql$/.exec(f)).filter(Boolean)
  .sort((a, b) => Number(a[1]) - Number(b[1])).map(m => 'docs/conta/' + m[0]);
// (5-dic, C-F3: y c8-contador.sql, que desde ese día trae el candado del prestamista que c17 mira en su cuadre 45)
const CAPAS = ['docs/conta/c3-puentes.sql', ...PARTES_C6, 'docs/conta/c8-contador.sql', 'docs/conta/c10-costo-obra.sql',
  'docs/conta/c15-nomina.sql', 'docs/conta/c16-tablero.sql', 'docs/conta/c17-bandeja.sql', 'docs/conta/c18-fiscal.sql'];
const SEMILLA = 'pruebas/conta/f19-semilla.sql';

// ---------- el banco ----------
const su = sql => execFileSync('runuser', ['-u', 'postgres', '--', 'psql', '-X', '-q', '-h', '/var/run/postgresql', '-p', '5433', '-v', 'ON_ERROR_STOP=1', '-c', sql], { stdio: ['ignore', 'pipe', 'pipe'] });
const pegar = (archivo, una = true) => execFileSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-U', 'editor_sql', '-d', BD, ...(una ? ['-1'] : []), '-f', path.join(ROOT, archivo)], { env: ENV, stdio: ['ignore', 'pipe', 'pipe'] });
const psql = sql => execFileSync('psql', ['-X', '-q', '-At', '-v', 'ON_ERROR_STOP=1', '-U', 'editor_sql', '-d', BD, '-f', '-'], { env: ENV, input: sql, stdio: ['pipe', 'pipe', 'pipe'], maxBuffer: 1 << 28 }).toString();
const dolar = s => { let t = 'q'; while (s.includes(`$${t}$`)) t += 'x'; return `$${t}$${s}$${t}$`; };
// Una orden como la pantalla por PostgREST (quien: dueno, con su código del teléfono) o como la función de borde y el SQL
// Editor (quien: editor): la consulta devuelve un jsonb. Un error vuelve como {ERROR, message}. Todas las órdenes de una
// llamada van en UNA transacción que se deshace: lo que una hace lo ve la siguiente, y nada queda
const AYUDA = `
create or replace function pg_temp.pedir(p_sql text, p_quien text default 'dueno') returns jsonb language plpgsql as $f$
declare v jsonb; c text; m text;
begin
  if p_quien = 'dueno' then
    perform set_config('request.jwt.claims', json_build_object('sub', '${DUENO}', 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', '${DUENO}', true);
    execute 'set local role authenticated';
  end if;
  begin
    execute p_sql into v;
  exception when others then
    get stacked diagnostics c = returned_sqlstate, m = message_text;
    v := jsonb_build_object('ERROR', c, 'message', m);
  end;
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
  return v;
end $f$;
-- un cargo más que llega del banco (como en la semilla)
create or replace function pg_temp.llega(p_clave text, p_dias int, p_monto numeric, p_desc text) returns jsonb language plpgsql as $f$
declare v_mov uuid;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', '${DUENO}', 'role', 'authenticated', 'aal', 'aal2')::text, true);
  perform set_config('request.jwt.claim.sub', '${DUENO}', true);
  perform fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '1010', 'nombre', 'Plaid · f19-capturar · ' || p_clave,
    'filas', jsonb_build_array(jsonb_build_object('id', 'ZZ19-' || p_clave, 'fecha', (fn_fecha_miami(now()) - p_dias)::text, 'plaid_monto', (-p_monto)::text,
             'descripcion', p_desc, 'tipo', case when p_monto > 0 then 'CREDIT' else 'DEBIT' end, 'pendiente', false))));
  select m.id into v_mov from movimientos_banco m where m.id_externo = 'ZZ19-' || p_clave order by m.importado_el desc limit 1;
  perform fn_banco_casar(v_mov);
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
  insert into public.f19_semilla (clave, movimiento, nota) values (p_clave, v_mov, p_desc);
  return to_jsonb(v_mov::text);
end $f$;
-- (segunda vuelta) UN GUION: varios pasos seguidos en la misma transacción, cada uno con lo que contesta la base y cómo queda la
-- Bandeja después (lo que lee la pantalla, los movimientos que siguen esperando y si el control del banco dice que hay un gasto dos
-- veces por un recibo que llegó después)
create temp table _guion (n serial, paso text, resp jsonb, leer jsonb, ids jsonb, rojo57 text, filas jsonb) on commit drop;
create or replace function pg_temp.paso(p_nombre text, p_sql text, p_quien text default 'dueno') returns jsonb language plpgsql as $f$
declare r jsonb; l jsonb; i jsonb; k text; f jsonb;
begin
  r := pg_temp.pedir(p_sql, p_quien);
  l := pg_temp.pedir('select fn_bandeja_leer()', 'dueno');
  i := pg_temp.pedir($q$select coalesce(jsonb_agg(b.movimiento_id order by b.fecha, b.movimiento_id), '[]'::jsonb) from v_banco_bandeja b where b.movimiento_id in (select movimiento from public.f19_semilla)$q$, 'dueno');
  k := pg_temp.pedir($q$select to_jsonb((select x.detalle from fn_banco_control('hoy', array['v_banco_bandeja']) x where x.vista = 'cuadre: ningún ticket después de clasificar' and not x.ok))$q$, 'dueno') #>> '{}';
  -- (cuarta vuelta) las filas de la Bandeja de ese momento: un guion puede cambiar lo que el banco propone para un movimiento que
  -- ya esperaba (con una segunda tarjeta dada de alta, el pago de la tarjeta pasa a tener tres opciones)
  f := pg_temp.pedir($q$select coalesce(jsonb_agg(to_jsonb(b) order by b.alarma desc, b.fecha, b.movimiento_id), '[]'::jsonb) from v_banco_bandeja b where b.movimiento_id in (select movimiento from public.f19_semilla)$q$, 'dueno');
  insert into _guion (paso, resp, leer, ids, rojo57, filas) values (p_nombre, r, l, i, k, f);
  return r;
end $f$;
-- (C-F64) lo que la base dice, sin registrar nada, de lo que se va escribiendo en la casilla del reparto: no es un paso (no mueve la Bandeja)
create temp table _vals (n serial, mov uuid, datos jsonb, resp jsonb) on commit drop;
create or replace function pg_temp.vale(p_clave text, p_datos jsonb) returns jsonb language plpgsql as $f$
declare r jsonb; v uuid := (select movimiento from public.f19_semilla where clave = p_clave);
begin
  r := pg_temp.pedir(format('select fn_bandeja_validar(%L, %L, %L)', v, 'compartido', p_datos), 'dueno');
  insert into _vals (mov, datos, resp) values (v, p_datos, r);
  return r;
end $f$;
create or replace function pg_temp.mov(k text) returns uuid language sql as $f$ select movimiento from public.f19_semilla where clave = k $f$;`;
function pedir(ordenes) {
  const sql = ['begin;', AYUDA, ...ordenes.map(o => `select coalesce(pg_temp.pedir(${dolar(o.sql)}, '${o.quien || 'dueno'}')::text, 'null');`), 'rollback;'].join('\n');
  const out = psql(sql).split('\n').filter(l => l.length);
  if (out.length !== ordenes.length) throw new Error(`pedí ${ordenes.length} y contestó ${out.length}`);
  return out.map(l => JSON.parse(l));
}
// un guion: el cuerpo es plpgsql (declarados: r, r2 jsonb; t text) que va llamando a pg_temp.paso(nombre, sql[, quien]); devuelve
// [{paso, resp, despues: {ids, leer, rojo57}}]
// `conFilas`: (cuarta vuelta) cada paso lleva además las filas de la Bandeja de ese momento (despues.filas), cuando el guion cambia
// lo que el banco propone para un movimiento que ya esperaba
const VALS = {};   // (C-F64) por guion, lo de pg_temp.vale
function guion(nombre, cuerpo, conFilas) {
  // (tercera vuelta) y las filas de los movimientos que LLEGARON durante el guion (pg_temp.llega): no están en la Bandeja del
  // principio, y la pantalla las necesita para pintarlos
  const sql = ['begin;', AYUDA, `do $g$\ndeclare r jsonb; r2 jsonb; t text;\nbegin\n${cuerpo}\nend $g$;`,
    `select coalesce(jsonb_agg(jsonb_build_object('mov', mov, 'datos', datos, 'resp', resp) order by n), '[]'::jsonb)::text from _vals;`,
    `select coalesce(jsonb_agg(jsonb_build_object('paso', paso, 'resp', resp, 'leer', leer, 'ids', ids, 'rojo57', rojo57${conFilas ? ", 'filas', filas" : ''}) order by n), '[]'::jsonb)::text from _guion;`,
    `select coalesce(pg_temp.pedir($q$select coalesce(jsonb_agg(to_jsonb(b) order by b.fecha, b.movimiento_id), '[]'::jsonb) from v_banco_bandeja b
       where b.movimiento_id in (select s.movimiento from public.f19_semilla s where s.clave not in (${Object.keys(ids).map(k => `'${k}'`).join(', ')}))$q$, 'dueno'), '[]'::jsonb)::text;`,
    'rollback;'].join('\n');
  const out = psql(sql).split('\n').filter(l => l.length);
  const pasos = JSON.parse(out[out.length - 2]), nuevas = sano(JSON.parse(out[out.length - 1]), `guion ${nombre}: las filas que llegaron`);
  const vals = JSON.parse(out[out.length - 3]); if (vals.length) VALS[nombre] = vals;
  if (!pasos.length) throw new Error(`guion ${nombre}: no dejó ningún paso`);
  return pasos.map(p => { if (p.resp && p.resp.ERROR && !/^MX/.test(p.resp.ERROR)) throw new Error(`guion ${nombre}, ${p.paso}: ${p.resp.ERROR}: ${p.resp.message}`);
    // (con `conFilas`, «nuevas» son las filas de ESE paso que no estaban al principio o que ya no son iguales: pantalla.js las pone
    // encima de las del principio)
    const distintas = conFilas ? sano(p.filas, `guion ${nombre}, ${p.paso}: las filas`).filter(f => JSON.stringify(f) !== FILA0.get(f.movimiento_id)) : nuevas;
    return { paso: p.paso, resp: p.resp, despues: { ids: p.ids, leer: resto(p.leer), rojo57: p.rojo57, ...(distintas.length ? { nuevas: distintas } : {}) } }; });
}
const j = v => `${dolar(JSON.stringify(v))}::jsonb`;
const sano = (r, que) => { if (r && r.ERROR) throw new Error(`${que}: la base contestó ${r.ERROR}: ${r.message}`); return r; };
// las órdenes que más se repiten
const LEER = { sql: 'select fn_bandeja_leer()' };
const IDS = { sql: `select coalesce(jsonb_agg(b.movimiento_id order by b.fecha, b.movimiento_id), '[]'::jsonb) from v_banco_bandeja b where b.movimiento_id in (select movimiento from public.f19_semilla)` };
const FILAS = { sql: `select coalesce(jsonb_agg(to_jsonb(b) order by b.alarma desc, b.fecha, b.movimiento_id), '[]'::jsonb) from v_banco_bandeja b where b.movimiento_id in (select movimiento from public.f19_semilla)` };
const hacer = (mov, accion, datos, op) => ({ sql: `select fn_bandeja_hacer('${mov}', '${accion}', ${j(datos || {})}, ${j(op || {})})` });
const grupo = (clave, accion, datos, op) => ({ sql: `select fn_bandeja_grupo(${dolar(clave)}, ${accion ? `'${accion}'` : 'null'}, ${j(datos || {})}, ${j(op || {})})` });
// lo que queda de fn_bandeja_leer después de una acción: lo que cambia (lo demás es lo del principio)
// (ni lo fijo, ni lo que quedó igual que al principio: pantalla.js lo pone encima de la lectura del principio)
let LEER0 = null;
const resto = l => { const { version, categorias, cuentas_propias, prestamos, cuadrilla, proveedores, ...x } = sano(l, 'fn_bandeja_leer');
  if (LEER0) for (const k of Object.keys(x)) if (JSON.stringify(x[k]) === JSON.stringify(LEER0[k])) delete x[k];
  return x; };

// ---------- 1. armar la base ----------
console.log(`armando ${BD} desde ${PLANTILLA}…`);
su(`drop database if exists ${BD}`);
su(`create database ${BD} template ${PLANTILLA} owner editor_sql`);
su(`grant create on database ${BD} to editor_sql`);
for (const f of CAPAS) pegar(f);
pegar(SEMILLA, false);
console.log('  capas del árbol, c17, c18 y la semilla puestas');

// ---------- 2. lo que la pantalla pide ----------
const ids = Object.fromEntries(psql('select clave, movimiento from public.f19_semilla order by clave').split('\n').filter(Boolean).map(l => l.split('|')));
const propDe = k => psql(`select id from contador_propuestas where movimiento_id = '${ids[k]}' and estado = 'pendiente'`).trim();
const propIA = propDe('fe1');
// (2-ene-2027, C-F64) el año en que EMPIEZA el libro del banco, no el de hoy: la semilla pone sus movimientos en los doce días de antes,
// así que capturando a primeros de enero el año que va a medias —el que esta parte comprueba— es el que acaba de terminar
const anio = Number(psql('select extract(year from min(fecha_contable))::int from asientos').trim());
const [bandeja, leer, facturas, cuentas, proyectos, validar] = pedir([FILAS, LEER, { sql: 'select fn_bandeja_facturas()' },
  { sql: `select jsonb_agg(jsonb_build_object('codigo', c.codigo, 'nombre', c.nombre, 'tipo', c.tipo, 'regla_obra', c.regla_obra) order by c.codigo) from cuentas c where c.imputable and c.activa` },
  { sql: `select jsonb_agg(jsonb_build_object('id', p.id, 'nombre', p.nombre, 'estado', p.estado) order by p.nombre) from proyectos p` },
  { sql: `select fn_bandeja_validar('${ids.hd3}', 'gasto', ${j({ cuenta: '5100', proyecto_id: 'oficina-nch-7xq2' })})` }]).map((r, i) => sano(r, 'lo del principio ' + i));
LEER0 = leer;
// (las filas del principio, para saber cuáles cambia un guion)
const FILA0 = new Map(bandeja.map(f => [f.movimiento_id, JSON.stringify(f)]));
const rec = k => { const t = leer.tarjetas[ids[k]]; if (!t || !t.rec || !t.rec.accion) throw new Error(`la semilla ya no deja una recomendación para «${k}»: ${JSON.stringify(t)}`); return t.rec; };
const sinRec = k => { const t = leer.tarjetas[ids[k]]; if (!t || (t.rec && t.rec.accion)) throw new Error(`«${k}» no debía traer recomendación: ${JSON.stringify(t)}`); };
// lo que la semilla tiene que dejar (si cambia, las comprobaciones de la pantalla dejarían de valer: falla aquí)
const espera = (k, accion, fuente) => { const r = rec(k); if (r.accion !== accion || (fuente && r.fuente !== fuente)) throw new Error(`«${k}» debía recomendarse como ${accion}${fuente ? ' (' + fuente + ')' : ''} y salió ${r.accion} (${r.fuente})`); };
espera('hd1', 'gasto', 'nombre'); espera('hd3', 'gasto', 'nombre'); espera('nf1', 'personal', 'nombre'); espera('ww1', 'gasto', 'nombre');
espera('od1', 'prestamo', 'app'); espera('in1', 'cobro', 'app'); espera('zl1', 'cobro', 'app'); espera('cu1', 'banco', 'banco'); espera('it1', 'banco', 'banco');
// (tercera vuelta) LA PROPUESTA DE LA IA DE ANTES (c8), dicha como las demás: un gasto de su categoría, «es tuyo», o un gasto de
// obra con la obra firme que ella propone; sin códigos de cuenta ni su motivo crudo, y con la propuesta de la que sale
espera('fe1', 'gasto', 'ia'); espera('ia2', 'personal', 'ia'); espera('ia3', 'gasto', 'ia');
for (const k of ['fe1', 'ia2', 'ia3']) {
  const r = rec(k);
  if (r.propuesta_ia !== propDe(k) || /\b\d{4}\b|distribuciones|una ferretería|donde estuvo la cuadrilla/i.test(`${r.texto} ${r.porque || ''}`.replace(/\$[\d,.]+/g, ''))) throw new Error(`la propuesta de c8 de «${k}» debía salir en llano y con su propuesta: ${JSON.stringify(r)}`);
}
if (!/^Es tuyo, no de la empresa/.test(rec('ia2').texto) || rec('ia3').datos.proyecto_id !== 'oficina-nch-7xq2' || rec('ia3').pide_obra) throw new Error('lo personal y el gasto de obra de c8 no salieron como la semilla los monta: ' + JSON.stringify([rec('ia2'), rec('ia3')]));
// (segunda vuelta) el pago de la tarjeta lo reconoce el banco; la comisión del procesador y QuickBooks, cada uno lo suyo; el
// permiso y la luz de la ciudad, también
espera('tj1', 'banco', 'banco'); espera('if1', 'gasto', 'app'); espera('iq1', 'gasto', 'nombre'); espera('co1', 'gasto', 'nombre'); espera('co2', 'gasto', 'nombre');
['at1', 'dp1', 'zp1', 'in2', 'tr1', 'rc1', 'rc2', 'rc3'].forEach(sinRec);
if (rec('tj1').datos.llamar !== 'fn_banco_transferencia' || !rec('tj1').datos.huella || /\d{4}-\d{4}/.test(rec('tj1').texto)) throw new Error('el pago de la tarjeta no salió en llano, por la puerta de las transferencias y con su huella: ' + JSON.stringify(rec('tj1')));
if (rec('co1').datos.cuenta === rec('co2').datos.cuenta) throw new Error('el permiso y la luz de la ciudad debían recomendarse distinto');
if (rec('if1').datos.cuenta === rec('iq1').datos.cuenta || leer.tarjetas[ids.if1].clave === leer.tarjetas[ids.iq1].clave) throw new Error('la comisión del procesador y la suscripción de QuickBooks debían ir cada una por su lado');
if (!(leer.proveedores || []).length) throw new Error('la semilla debía dejar un subcontratista dado de alta');
if (rec('hd1').datos.proyecto_id !== 'casa-perez-k3m9' || !rec('hd3').pide_obra) throw new Error('la obra del día no salió como la semilla la monta');
if ((rec('in1').datos.facturas || []).length !== 2 || !rec('in1').datos.comision) throw new Error('el depósito del procesador no salió con sus dos facturas y su comisión');
const gr = c => { const g = (leer.grupos || []).find(x => x.clave === c); if (!g) throw new Error(`falta el grupo ${c}: ${JSON.stringify((leer.grupos || []).map(x => x.clave))}`); return g; };
gr('C:HOME DEPOT'); gr('C:NETFLIX'); gr('M:cuota_prestamo'); gr('M:interes_tarjeta');
// (segunda vuelta) los grupos son de CARGOS y dicen lo que sus tarjetas: el de la ciudad está mezclado (no propone nada), el de la
// maderera no se sabe, y los depósitos del procesador van juntos pero de uno en uno
if (!gr('C:HOME DEPOT').rec || gr('C:HOME DEPOT').rec.accion !== 'gasto' || !gr('C:NETFLIX').rec || gr('C:NETFLIX').rec.accion !== 'personal') throw new Error('los grupos de Home Depot y de Netflix debían traer la recomendación de sus tarjetas');
// (tercera vuelta) un ayuntamiento cobra cosas distintas con el mismo nombre: el permiso y la luz son contrapartes distintas, cada
// uno con su tarjeta y sin grupo. El grupo «mezclado» es ahora el de la ferretería: la IA de antes manda un cargo a herramienta y
// el otro a una obra, así que el grupo no propone nada
if (leer.tarjetas[ids.co1].clave === leer.tarjetas[ids.co2].clave || (leer.grupos || []).some(g => g.movimientos.includes(ids.co1) || g.movimientos.includes(ids.co2))) throw new Error('el permiso y la luz de la ciudad debían ser contrapartes distintas, sin grupo: ' + JSON.stringify([leer.tarjetas[ids.co1].clave, leer.tarjetas[ids.co2].clave]));
if (!gr(leer.tarjetas[ids.fe1].clave).mixto || gr(leer.tarjetas[ids.fe1].clave).rec || leer.tarjetas[ids.ia3].clave !== leer.tarjetas[ids.fe1].clave) throw new Error('el grupo de la ferretería debía salir mezclado y sin recomendación');
if (gr('C:ZZ MADERAS DEL SUR').rec || gr('C:ZZ MADERAS DEL SUR').mixto) throw new Error('el grupo de la maderera debía salir sin decidir');
if (!gr('P:INTUIT').uno_a_uno || gr('P:INTUIT').rec) throw new Error('los depósitos del procesador debían ir juntos pero de uno en uno');
if ((leer.grupos || []).length !== 7 || (leer.control || []).length) throw new Error(`se esperaban 7 grupos y ningún aviso del control: ${JSON.stringify((leer.grupos || []).map(x => x.clave))} · ${JSON.stringify(leer.control)}`);

// una acción suelta: lo que contesta y cómo queda la Bandeja (en su transacción, que se deshace)
const sueltas = {};
const movsDe = c => gr(c).movimientos;
// (tercera vuelta) `de`: los movimientos que la acción contesta. Después de registrar, la pantalla pide solo las tarjetas de SUS
// HERMANOS (los demás pendientes de la misma contraparte): aquí se le pide eso mismo a la base, en la misma transacción repetida, y
// se comprueba que es lo que f19-parte.js saca de la lectura entera de después (con lo que pantalla.js contesta esas lecturas)
let partesComprobadas = 0;
function suelta(clave, firma, orden, pideHecho, de) {
  const [resp, despues, quedan] = pedir([orden, LEER, IDS]);
  sano(resp, clave);
  if (pideHecho === true && resp.hecho !== true && !(Number(resp.hechos) > 0)) throw new Error(`${clave}: debía registrarse y no: ${JSON.stringify(resp).slice(0, 300)}`);
  if (pideHecho === false && (resp.hecho === true || Number(resp.hechos) > 0)) throw new Error(`${clave}: no debía registrarse y sí`);
  sueltas[clave] = { firma, resp, despues: { ids: sano(quedan, clave), leer: resto(despues) } };
  if (de && (resp.hecho === true || Number(resp.hechos) > 0)) {
    const claves = new Set(de.map(id => (LEER0.tarjetas[id] || {}).clave).filter(Boolean));
    const hermanos = quedan.filter(id => despues.tarjetas[id] && claves.has(despues.tarjetas[id].clave));
    const [, entera, parte] = pedir([orden, LEER, { sql: `select fn_bandeja_leer(${j({ ids: hermanos })})` }]);
    const a = JSON.stringify(comparable(sano(parte, clave + ' por partes'))), b = JSON.stringify(comparable(parteDe(sano(entera, clave), hermanos)));
    // (los instantes —«el»— de lo recién registrado cambian de una transacción a otra: no se comparan)
    const sinHora = t => t.replace(/"(el|creado_el|cambiada_el|ultima_vez)":"[^"]*"/g, '"$1":"…"').replace(/"(hecho_id|tanda|asiento_id|dimelo_id)":"[0-9a-f-]{36}"/g, '"$1":"…"').replace(/asiento \d{4}-\d+/g, 'asiento …').replace(/"asiento":"\d{4}-\d+"/g, '"asiento":"…"');
    if (sinHora(a) !== sinHora(b)) {
      let i = 0; const x = sinHora(a), y = sinHora(b); while (i < x.length && x[i] === y[i]) i++;
      throw new Error(`${clave}: lo que la base contesta a {ids: los ${hermanos.length} hermanos} no es lo que f19-parte.js saca de la lectura entera:\n  base: …${x.slice(Math.max(0, i - 120), i + 200)}\n  proy: …${y.slice(Math.max(0, i - 120), i + 200)}`);
    }
    partesComprobadas += 1;
  }
}
const R = { fuente: 'recomendacion', recordar: true };
// (la firma: la función, el movimiento o el grupo, la acción y lo que distingue una llamada de otra; pantalla.js arma la misma)
suelta('asi_wawa', `hacer|${ids.ww1}|gasto||`, hacer(ids.ww1, 'gasto', rec('ww1').datos, R), true, [ids.ww1]);
suelta('asi_hd_dia', `hacer|${ids.hd1}|gasto|casa-perez-k3m9|`, hacer(ids.hd1, 'gasto', rec('hd1').datos, R), true, [ids.hd1]);
suelta('hd_sin_obra', `hacer|${ids.hd3}|gasto||`, hacer(ids.hd3, 'gasto', { cuenta: '5100' }, R), false);
suelta('asi_hd_obra', `hacer|${ids.hd3}|gasto|oficina-nch-7xq2|`, hacer(ids.hd3, 'gasto', { cuenta: '5100', proyecto_id: 'oficina-nch-7xq2' }, R), true, [ids.hd3]);
suelta('asi_netflix', `hacer|${ids.nf1}|personal||`, hacer(ids.nf1, 'personal', rec('nf1').datos, R), true, [ids.nf1]);
suelta('asi_ondeck', `hacer|${ids.od1}|prestamo||`, hacer(ids.od1, 'prestamo', rec('od1').datos, R), true, [ids.od1]);
suelta('asi_intuit', `hacer|${ids.in1}|cobro||`, hacer(ids.in1, 'cobro', rec('in1').datos, R), true, [ids.in1]);
suelta('asi_zelle_llc', `hacer|${ids.zl1}|cobro||`, hacer(ids.zl1, 'cobro', rec('zl1').datos, R), true, [ids.zl1]);
suelta('asi_cuota', `hacer|${ids.cu1}|banco||`, hacer(ids.cu1, 'banco', rec('cu1').datos, { fuente: 'recomendacion' }), true, [ids.cu1]);
suelta('mas_parcial', `hacer|${ids.dp1}|cobro||`, hacer(ids.dp1, 'cobro', { facturas: [{ id: '-1900004', monto: '1000.00' }] }, { fuente: 'mas' }), true, [ids.dp1]);
suelta('mas_aporte_sin', `hacer|${ids.at1}|aporte||`, hacer(ids.at1, 'aporte', { tipo: 'prestamo_accionista' }, { fuente: 'mas' }), false);
// (segunda vuelta) el banco cree que ese depósito lo explica una factura: la línea que Edgar escribe («de dónde salió») NO apaga ese
// freno; la puerta lo dice y pide su porqué, y solo con él (y la huella de ese freno) entra
suelta('mas_aporte_con', `hacer|${ids.at1}|aporte||m`, hacer(ids.at1, 'aporte', { tipo: 'prestamo_accionista' }, { fuente: 'mas', motivo: 'efectivo mío que metí para cubrir la semana' }), false);
if (!sueltas.mas_aporte_con.resp.freno || sueltas.mas_aporte_con.resp.pide_motivo !== true) throw new Error('el dinero del dueño en un depósito que el banco cree de una factura debía frenar con su huella: ' + JSON.stringify(sueltas.mas_aporte_con.resp));
suelta('mas_aporte_visto', `hacer|${ids.at1}|aporte||mv`, hacer(ids.at1, 'aporte', { tipo: 'prestamo_accionista' },
  { fuente: 'mas', motivo: 'efectivo mío que metí para cubrir la semana. no es de ningún cliente: lo saqué de mi cuenta', visto: sueltas.mas_aporte_con.resp.freno }), true, [ids.at1]);
suelta('mas_anticipo', `hacer|${ids.at1}|anticipo|casa-perez-k3m9|`, hacer(ids.at1, 'anticipo', { proyecto_id: 'casa-perez-k3m9' }, { fuente: 'mas' }), true, [ids.at1]);
// (segunda vuelta) lo que el banco ya reconoce, en llano: el pago de la tarjeta
suelta('asi_tarjeta', `hacer|${ids.tj1}|banco||`, hacer(ids.tj1, 'banco', rec('tj1').datos, { fuente: 'recomendacion' }), true, [ids.tj1]);
// EL FRENO DEL BANCO y su huella: «entre mis cuentas» en algo que el banco no reconoce como traspaso. Sin porqué, la puerta frena y
// lo dice; un porqué SIN la huella de ese freno no lo levanta; con ella, entra
suelta('mas_traspaso_freno', `hacer|${ids.tr1}|traspaso||`, hacer(ids.tr1, 'traspaso', { cuenta: '1030' }, { fuente: 'mas', recordar: true }), false);
if (!sueltas.mas_traspaso_freno.resp.freno || sueltas.mas_traspaso_freno.resp.pide_motivo !== true) throw new Error('el traspaso que el banco no reconoce debía frenar con su huella: ' + JSON.stringify(sueltas.mas_traspaso_freno.resp));
suelta('mas_traspaso_sin_ver', `hacer|${ids.tr1}|traspaso||m`, hacer(ids.tr1, 'traspaso', { cuenta: '1030' }, { fuente: 'mas', recordar: true, motivo: 'lo pasé a la reserva de impuestos' }), false);
suelta('mas_traspaso_visto', `hacer|${ids.tr1}|traspaso||mv`, hacer(ids.tr1, 'traspaso', { cuenta: '1030' }, { fuente: 'mas', recordar: true, motivo: 'lo pasé a la reserva de impuestos', visto: sueltas.mas_traspaso_freno.resp.freno }), true, [ids.tr1]);
// EL PAGO A LA CUADRILLA que c10 apunta y no registra (avisa de algo): «dicho»; la tarjeta pasa a ser la de la mano de obra
suelta('mas_cuadrilla', `hacer|${ids.zp1}|cuadrilla||`, hacer(ids.zp1, 'cuadrilla', { usuario_id: '00000000-0000-4000-a000-000000000002' }, { fuente: 'mas', recordar: true }), false);
if (sueltas.mas_cuadrilla.resp.dicho !== true) throw new Error('el pago a la cuadrilla debía quedar «dicho» (apuntado, sin registrar): ' + JSON.stringify(sueltas.mas_cuadrilla.resp));
// el pago a un subcontratista, con su nombre
suelta('mas_contratista', `hacer|${ids.zp1}|contratista|oficina-nch-7xq2|`, hacer(ids.zp1, 'contratista', { proyecto_id: 'oficina-nch-7xq2', proveedor_id: leer.proveedores[0].proveedor_id }, { fuente: 'mas', recordar: true }), true, [ids.zp1]);
// el préstamo sin dar de alta: registrado, el control de la Bandeja lo dice (en llano) en lo que lee la pantalla
if (!((sueltas.asi_ondeck.despues.leer.control || []).some(k => Number(k.orden) === 70))) throw new Error('tras registrar el préstamo sin alta, la lectura debía traer el aviso 70 del control: ' + JSON.stringify(sueltas.asi_ondeck.despues.leer.control));
suelta('lote_cuotas', 'grupo|M:cuota_prestamo||', grupo('M:cuota_prestamo', null, {}, { movimientos: movsDe('M:cuota_prestamo') }), true, movsDe('M:cuota_prestamo'));
suelta('lote_intereses', 'grupo|M:interes_tarjeta||', grupo('M:interes_tarjeta', null, {}, { movimientos: movsDe('M:interes_tarjeta') }), true, movsDe('M:interes_tarjeta'));
suelta('grupo_hd_dia', 'grupo|C:HOME DEPOT|gasto|', grupo('C:HOME DEPOT', 'gasto', { cuenta: '5100' }, { movimientos: movsDe('C:HOME DEPOT'), recordar: true, solo: false }), true, movsDe('C:HOME DEPOT'));
suelta('grupo_hd_obra', 'grupo|C:HOME DEPOT|gasto|oficina-nch-7xq2', grupo('C:HOME DEPOT', 'gasto', { cuenta: '5100', proyecto_id: 'oficina-nch-7xq2' }, { movimientos: movsDe('C:HOME DEPOT'), recordar: true, solo: false }), true, movsDe('C:HOME DEPOT'));
// (tercera vuelta) el grupo de la ferretería decidido como «Herramienta menor y uniformes»: es LO MISMO que la IA de antes proponía
// para uno de sus dos cargos (el otro lo mandaba a una obra). Las dos propuestas quedan abiertas (propuestas_ia) y la base dice
// cuál proponía lo mismo (propuestas_ia_iguales): la pantalla la cierra sin decir que Edgar contestó otra cosa
suelta('grupo_ferre', 'grupo|C:ZZ FERRETERIA CENTRAL|gasto|', grupo('C:ZZ FERRETERIA CENTRAL', 'gasto', { cuenta: '6400' }, { movimientos: movsDe('C:ZZ FERRETERIA CENTRAL'), recordar: true, solo: false }), true, movsDe('C:ZZ FERRETERIA CENTRAL'));
{
  const r = sueltas.grupo_ferre.resp, todas = r.propuestas_ia || [], iguales = r.propuestas_ia_iguales || [];
  if (Number(r.hechos) !== 2 || todas.length !== 2 || iguales.length !== 1 || iguales[0] !== propDe('fe1') || !todas.includes(propDe('ia3')))
    throw new Error('el grupo de la ferretería como herramienta debía registrar los dos y decir que solo la propuesta de fe1 proponía lo mismo: ' + JSON.stringify(r).slice(0, 500));
}
// (14-dic, C-F30) REPARTIR ENTRE OBRAS y «MATERIAL EN BODEGA», en la compra de Home Depot que pide su obra (hd3): lo que la base
// dice de unas partes que suman el cargo y de otras que no (la pantalla se lo pregunta mientras Edgar escribe), lo que registra
// repartido, y lo que dice y registra a la bodega. La firma de lo registrado lleva detrás las partes o la cuenta de la bodega
// (pantalla.js la arma igual: f30Firma)
const f30Firma = d => d.partes ? `|partes:${d.partes.map(x => `${x.proyecto_id}=${x.monto}`).join(',')}` : /^13/.test(String(d.cuenta || '')) ? `|cuenta:${d.cuenta}` : '';
const F30 = (() => {
  const hd3 = Math.round(Math.abs(Number(bandeja.find(f => f.movimiento_id === ids.hd3).monto)) * 100);
  const usd = c => (c / 100).toFixed(2);
  const partes = [{ proyecto_id: 'casa-perez-k3m9', monto: '300.00' }, { proyecto_id: 'oficina-nch-7xq2', monto: usd(hd3 - 30000) }];
  const cortas = [{ proyecto_id: 'casa-perez-k3m9', monto: '300.00' }, { proyecto_id: 'oficina-nch-7xq2', monto: usd(hd3 - 40000) }];
  const [vOk, vNo, vBod] = pedir([
    { sql: `select fn_bandeja_validar('${ids.hd3}', 'gasto', ${j({ cuenta: '5100', partes })})` },
    { sql: `select fn_bandeja_validar('${ids.hd3}', 'gasto', ${j({ cuenta: '5100', partes: cortas })})` },
    { sql: `select fn_bandeja_validar('${ids.hd3}', 'gasto', ${j({ cuenta: '1300' })})` }]).map((r, i) => sano(r, 'C-F30 validar ' + i));
  if (vOk.ok !== true || !/repartido entre 2 obras/.test(vOk.texto || '') || vNo.ok !== false || !/faltan \$100\.00/.test(vNo.falta || '') || vBod.ok !== true || !/bodega/.test(vBod.texto || ''))
    throw new Error('C-F30: la base debía validar las partes que suman, decir cuánto falta a las que no, y la bodega: ' + JSON.stringify([vOk, vNo, vBod]).slice(0, 600));
  const RR = { fuente: 'recomendacion', recordar: true };
  suelta('repartir_hd3', `hacer|${ids.hd3}|gasto||${f30Firma({ partes })}`, hacer(ids.hd3, 'gasto', { cuenta: '5100', partes }, RR), true, [ids.hd3]);
  suelta('bodega_hd3', `hacer|${ids.hd3}|gasto||${f30Firma({ cuenta: '1300' })}`, hacer(ids.hd3, 'gasto', { cuenta: '1300' }, RR), true, [ids.hd3]);
  if (!/repartido entre 2 obras/.test(sueltas.repartir_hd3.resp.texto || '') || !/bodega/.test(sueltas.bodega_hd3.resp.texto || '')) throw new Error('C-F30: lo registrado debía decir el reparto y la bodega');
  return { partes, cortas, validar: { [JSON.stringify(partes)]: vOk, [JSON.stringify(cortas)]: vNo }, bodega: vBod };
})();
// (segunda vuelta) los depósitos NO se deciden por grupo: la base lo rechaza con su regla (MX008), dicho en llano
const grupoDep = pedir([grupo('P:INTUIT', 'anticipo', { proyecto_id: 'casa-perez-k3m9' }, { movimientos: movsDe('P:INTUIT') })])[0];
if (!grupoDep || grupoDep.ERROR !== 'MX008') throw new Error('decidir por grupo los depósitos del procesador debía rechazarse con MX008: ' + JSON.stringify(grupoDep));
if (partesComprobadas < 12) throw new Error(`solo se comprobó la lectura por partes de ${partesComprobadas} acciones`);
console.log(`  ${Object.keys(sueltas).length} acciones sueltas (la lectura por partes de los hermanos, comprobada contra la base en ${partesComprobadas})`);

// LOS GUIONES (segunda vuelta): varios pasos en una transacción
const guiones = {};
// EL RECIBO QUE LLEGA DESPUÉS. Tres compras con la tarjeta de obra se registran desde la Bandeja (a ZZ Oficina Norte) y DESPUÉS la
// cuadrilla sube sus recibos (a ZZ Casa Roble). (Tercera vuelta) NINGUNO SE CAMBIA SOLO —el banco no deja volver atrás un cambio
// así—: los tres esperan arriba, cada uno con «es su recibo» y «es otra compra». De las dos compras iguales no se sabe de cuál es
// el recibo: a una se le dice «es otra compra» (frena, y con su porqué queda) y a la otra «es su recibo»; y la suelta, «es su recibo»
guiones.recibos = guion('recibos', `
  perform pg_temp.pedir(format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"5100","proyecto_id":"oficina-nch-7xq2"}', '{"fuente":"mas"}')$q$, pg_temp.mov(k))) from unnest(array['rc1','rc2','rc3']) k;
  insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, num_recibo, metodo_pago, ultimos4)
  overriding system value values
    (-1900021, 'casa-perez-k3m9', 'recibos/f19/1900021.jpg', 64.37, 'ZZ MADERAS DEL SUR', 'f19-capturar', 'leido', '${DUENO}', now(), fn_fecha_miami(now()) - 5, 'material', 'ZZ19-R1', 'credito', '9919'),
    (-1900023, 'casa-perez-k3m9', 'recibos/f19/1900023.jpg', 77.31, 'ZZ ELECTRICA TOTAL', 'f19-capturar', 'leido', '${DUENO}', now(), fn_fecha_miami(now()) - 4, 'material', 'ZZ19-R3', 'credito', '9919');
  perform fn_puentes_correr();
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform pg_temp.paso('solo', $q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$);
  r := pg_temp.paso('otra_freno', $q$select fn_bandeja_hacer((fn_bandeja_leer()->'recibos'->0->>'movimiento_id')::uuid, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'recibos'->0->'opciones') o where o->>'es' = 'otra'),
         '{"fuente":"mas"}')$q$);
  perform pg_temp.paso('otra_visto', format($q$select fn_bandeja_hacer(%L, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'recibos'->0->'opciones') o where o->>'es' = 'otra'), %L)$q$,
         r->>'movimiento_id', jsonb_build_object('fuente', 'mas', 'motivo', 'fueron dos compras iguales el mismo día', 'visto', r->>'freno')));
  perform pg_temp.paso('recibo', $q$select fn_bandeja_hacer((fn_bandeja_leer()->'recibos'->0->>'movimiento_id')::uuid, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'recibos'->0->'opciones') o where o->>'es' = 'recibo'),
         '{"fuente":"mas"}')$q$);
  perform pg_temp.paso('recibo_suelto', $q$select fn_bandeja_hacer((fn_bandeja_leer()->'recibos'->0->>'movimiento_id')::uuid, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'recibos'->0->'opciones') o where o->>'es' = 'recibo'),
         '{"fuente":"mas"}')$q$);`);
{
  const g = Object.fromEntries(guiones.recibos.map(p => [p.paso, p])), rs = p => (g[p].despues.leer.recibos || LEER0.recibos || []);
  if (!g.inicio.despues.rojo57 || rs('inicio').length) throw new Error('guion recibos: al principio el control debía decir que hay un gasto dos veces y la Bandeja todavía no saberlo');
  if ('cambiados' in (g.solo.resp.recibos || {}) || g.solo.resp.recibos.esperan !== 3 || rs('solo').length !== 3 || !g.solo.despues.rojo57 || (g.solo.resp.registrados || []).length) throw new Error('guion recibos: la rutina no debía cambiar ninguno, y dejar los tres esperando: ' + JSON.stringify(g.solo.resp));
  // (los dos primeros son las compras iguales —el mismo día, el mismo monto—; el tercero, la suelta)
  if (rs('solo')[0].monto !== rs('solo')[1].monto || rs('solo')[2].monto === rs('solo')[0].monto) throw new Error('guion recibos: se esperaban primero las dos compras iguales y después la suelta: ' + JSON.stringify(rs('solo').map(x => x.monto)));
  if (g.otra_freno.resp.hecho !== false || !g.otra_freno.resp.freno || g.otra_visto.resp.hecho !== true || rs('otra_visto').length !== 2) throw new Error('guion recibos: «es otra compra» debía frenar y, con su porqué leído, quedar: ' + JSON.stringify([g.otra_freno.resp, g.otra_visto.resp]).slice(0, 500));
  if (g.recibo.resp.hecho !== true || rs('recibo').length !== 1 || !g.recibo.despues.rojo57) throw new Error('guion recibos: «es su recibo» debía cambiarlo y dejar el de la compra suelta esperando: ' + JSON.stringify(g.recibo.resp).slice(0, 300));
  if (g.recibo_suelto.resp.hecho !== true || rs('recibo_suelto').length || g.recibo_suelto.despues.rojo57) throw new Error('guion recibos: el último «es su recibo» debía dejar el banco en verde: ' + JSON.stringify(g.recibo_suelto.resp).slice(0, 300));
}
// UNA DECISIÓN POR GRUPO QUE SE DESHACE ENTERA (su tanda)
guiones.tanda = guion('tanda', `
  r := pg_temp.paso('grupo', format($q$select fn_bandeja_grupo('C:HOME DEPOT', 'gasto', '{"cuenta":"5100","proyecto_id":"oficina-nch-7xq2"}', %L)$q$,
         jsonb_build_object('movimientos', (select jsonb_agg(pg_temp.mov(k)) from unnest(array['hd1','hd2','hd3','hd4']) k), 'recordar', true, 'solo', false)));
  perform pg_temp.paso('deshacer_tanda', format($q$select fn_bandeja_deshacer_tanda(%L, 'me equivoqué de obra')$q$, r->>'tanda'));`);
{
  const [a, b] = guiones.tanda;
  if (Number(a.resp.hechos) !== 4 || !a.resp.tanda || (a.despues.leer.tandas || []).length !== 1 || Number(a.despues.leer.tandas[0].n) !== 4) throw new Error('guion tanda: el grupo debía registrar los cuatro con su tanda: ' + JSON.stringify(a.resp).slice(0, 300));
  if (Number(b.resp.deshechos) !== 4 || (b.despues.leer.tandas || LEER0.tandas || []).length || b.resp.solo_apagado) throw new Error('guion tanda: deshacer la tanda debía devolver los cuatro (y no había ninguna regla «que entre solo» que apagar): ' + JSON.stringify(b.resp));
}
// (tercera vuelta) DESHACER LA RESPUESTA QUE PUSO «QUE ENTRE SOLO»: el grupo de Netflix se contesta «es mío» con «que lo siguiente
// entre solo»; al deshacer esa decisión entera, la regla SE APAGA (la base lo hace y dice de quién), y el cargo que llega después
// espera en la Bandeja. Y si Edgar desmarca la casilla (deja_solo: false), la regla sigue y el cargo siguiente entra solo
const NETFLIX_SOLO = `r := pg_temp.paso('grupo_solo', format($q$select fn_bandeja_grupo('C:NETFLIX', 'personal', '{}', %L)$q$,
         jsonb_build_object('movimientos', (select jsonb_agg(pg_temp.mov(k)) from unnest(array['nf1','nf2']) k), 'recordar', true, 'solo', true)));`;
guiones.tanda_solo = guion('tanda_solo', `
  ${NETFLIX_SOLO}
  perform pg_temp.paso('deshacer_tanda', format($q$select fn_bandeja_deshacer_tanda(%L, 'no eran míos: son de la oficina')$q$, r->>'tanda'));
  perform pg_temp.llega('nf5', 1, -15.49, 'NETFLIX.COM');
  perform pg_temp.paso('solo', $q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$);`);
guiones.tanda_deja = guion('tanda_deja', `
  ${NETFLIX_SOLO}
  perform pg_temp.paso('deshacer_tanda', format($q$select fn_bandeja_deshacer_tanda(%L, 'me equivoqué de mes', '{"deja_solo": false}')$q$, r->>'tanda'));`);
{
  const [a, b, c] = guiones.tanda_solo, [, d] = guiones.tanda_deja;
  const regla = l => ((l.memoria || LEER0.memoria || []).find(x => x.clave === 'C:NETFLIX') || {});
  if (Number(a.resp.hechos) !== 2 || !(a.resp.recordado || {}).solo || regla(a.despues.leer).solo !== true || !(a.despues.leer.tandas || [])[0] || a.despues.leer.tandas[0].clave !== 'C:NETFLIX') throw new Error('guion tanda_solo: el grupo debía entrar con «que lo siguiente entre solo» y su tanda traer la clave: ' + JSON.stringify(a.resp).slice(0, 300));
  if (Number(b.resp.deshechos) !== 2 || b.resp.solo_apagado !== 'NETFLIX' || regla(b.despues.leer).solo !== false) throw new Error('guion tanda_solo: deshacer la tanda debía apagar «entra solo» de Netflix: ' + JSON.stringify(b.resp));
  if ((c.resp.registrados || []).length || c.despues.ids.length !== b.despues.ids.length + 1) throw new Error('guion tanda_solo: el cargo que llegó después debía esperar en la Bandeja: ' + JSON.stringify(c.resp));
  if (Number(d.resp.deshechos) !== 2 || d.resp.solo_apagado || regla(d.despues.leer).solo !== true) throw new Error('guion tanda_deja: con deja_solo en falso la regla debía seguir encendida: ' + JSON.stringify(d.resp));
}
// (14-dic, C-F31) «APLICAR A LOS QUE ESPERAN»: llegan dos cargos más de Netflix (uno por encima del tope) y Edgar contesta UNA
// tarjeta (nf1) «es mío» con «que lo siguiente entre solo»: los otros tres ya esperaban y no entran solos. Con su toque en esa
// regla, la base pasa por los que esperan —aquí con «max» 1, como si cada cargo tardara más que el reloj: la primera llamada dice
// «sigue» y la pantalla la llama otra vez con su tanda y desde ahí—, registra los dos que valen en UNA tanda y dice por qué se queda
// el del tope; y la tanda se deshace entera (y la regla deja de entrar sola)
guiones.esperan = guion('esperan', `
  perform pg_temp.llega('nf6', 7, -15.99, 'NETFLIX.COM');
  perform pg_temp.llega('nf7', 6, -612.49, 'NETFLIX.COM');
  perform pg_temp.paso('inicio', format($q$select fn_bandeja_hacer(%L, 'personal', '{}', '{"fuente":"mas","recordar":true,"solo":true}')$q$, pg_temp.mov('nf1')));
  r := pg_temp.paso('esperan', $q$select fn_bandeja_solo('{"clave":"C:NETFLIX","ya_esperaban":true,"corrio":"pantalla","max":1}')$q$);
  r2 := pg_temp.paso('esperan2', format($q$select fn_bandeja_solo(%L)$q$, jsonb_build_object('clave', 'C:NETFLIX', 'ya_esperaban', true,
          'corrio', 'pantalla', 'max', 1, 'tanda', r->>'tanda', 'tras', r->'sigue')));
  perform pg_temp.paso('deshacer_tanda', format($q$select fn_bandeja_deshacer_tanda(%L, 'no eran míos: son de la oficina')$q$, r->>'tanda'));`);
{
  const [i0, a, b, c] = guiones.esperan;
  const regla = l => ((l.memoria || LEER0.memoria || []).find(x => x.clave === 'C:NETFLIX') || {});
  const nf = l => Object.entries(l.tarjetas || {}).filter(([, t]) => t.clave === 'C:NETFLIX').length;
  if (i0.resp.hecho !== true || regla(i0.despues.leer).solo !== true || nf(i0.despues.leer) !== 3) throw new Error('guion esperan: la regla de Netflix debía quedar «que entre solo» con tres cargos esperando: ' + JSON.stringify(i0.resp).slice(0, 300));
  if (Number(a.resp.hechos) !== 1 || a.resp.completo !== false || !a.resp.sigue || !a.resp.tanda) throw new Error('guion esperan: la primera llamada debía registrar uno y decir «sigue»: ' + JSON.stringify(a.resp).slice(0, 400));
  if (Number(b.resp.hechos) !== 1 || b.resp.sigue || b.resp.tanda !== a.resp.tanda || (b.resp.quedan || []).length !== 1 || b.resp.quedan[0].por !== 'tope'
      || !((b.despues.leer.tandas || [])[0] || {}).tanda || b.despues.leer.tandas[0].tanda !== a.resp.tanda || Number(b.despues.leer.tandas[0].n) !== 2)
    throw new Error('guion esperan: la segunda debía registrar el otro, en la misma tanda, y dejar el del tope diciendo por qué: ' + JSON.stringify(b.resp).slice(0, 500));
  if (Number(c.resp.deshechos) !== 2 || c.resp.solo_apagado !== 'NETFLIX' || regla(c.despues.leer).solo !== false) throw new Error('guion esperan: deshacer la tanda debía devolver los dos y apagar la regla: ' + JSON.stringify(c.resp));
}
// (tercera vuelta) LA TARIFA DE UN PROCESADOR, a la vista y con su «Olvidar»: el cobro con comisión que Edgar confirma deja
// confirmada la tarifa que lo explica; olvidarla le quita esa confirmación
guiones.tarifa = guion('tarifa', `
  perform pg_temp.paso('cobro', format($q$select fn_bandeja_hacer(%L, 'cobro', %L, '{"fuente":"recomendacion","recordar":true}')$q$, pg_temp.mov('in1'), ${dolar(JSON.stringify(rec('in1').datos))}));
  perform pg_temp.paso('olvidar', $q$select fn_bandeja_tarifa_olvidar((fn_bandeja_leer()->'tarifas'->0) - 'veces' - 'origen', true)$q$);`);
{
  const [a, b] = guiones.tarifa, ts = a.despues.leer.tarifas || [];
  if (a.resp.hecho !== true || ts.length !== 1 || ts[0].proc !== 'INTUIT' || !(Number(ts[0].veces) > 0)) throw new Error('guion tarifa: el cobro con comisión debía dejar confirmada una tarifa de Intuit: ' + JSON.stringify(ts));
  if (!b.resp || (b.despues.leer.tarifas || []).length) throw new Error('guion tarifa: olvidarla debía quitarla de lo que se lee: ' + JSON.stringify([b.resp, b.despues.leer.tarifas]));
}
// (tercera vuelta) UN GRUPO QUE NO ENTRA ENTERO: los cuatro de Home Depot con «la obra del día de cada uno»: entran los dos del día
// de una sola obra y se quedan dos sin obra. El grupo sigue (con dos), su recomendación dice que a esos les falta la obra (ya no
// ofrece «la del día», que no puede avanzar) y, eligiendo una para los dos, entran
guiones.hd_resto = guion('hd_resto', `
  perform pg_temp.paso('grupo_dia', format($q$select fn_bandeja_grupo('C:HOME DEPOT', 'gasto', '{"cuenta":"5100"}', %L)$q$,
         jsonb_build_object('movimientos', (select jsonb_agg(pg_temp.mov(k)) from unnest(array['hd1','hd2','hd3','hd4']) k), 'recordar', true, 'solo', false)));
  perform pg_temp.paso('grupo_obra', format($q$select fn_bandeja_grupo('C:HOME DEPOT', 'gasto', '{"cuenta":"5100","proyecto_id":"oficina-nch-7xq2"}', %L)$q$,
         jsonb_build_object('movimientos', (select jsonb_agg(pg_temp.mov(k)) from unnest(array['hd3','hd4']) k), 'recordar', true, 'solo', false)));`);
{
  const [a, b] = guiones.hd_resto, g2 = (a.despues.leer.grupos || []).find(x => x.clave === 'C:HOME DEPOT');
  if (Number(a.resp.hechos) !== 2 || (a.resp.quedan || []).length !== 2 || !a.resp.quedan.every(x => x.pide_obra) || (a.resp.registrados || []).length !== 2) throw new Error('guion hd_resto: debían entrar dos y quedarse dos pidiendo la obra: ' + JSON.stringify(a.resp).slice(0, 400));
  if (!g2 || g2.movimientos.length !== 2 || !g2.rec || g2.rec.falta_obra !== true || !/les falta la obra/.test(g2.rec.texto)) throw new Error('guion hd_resto: el grupo que queda debía decir que a los dos les falta la obra: ' + JSON.stringify(g2));
  if (Number(b.resp.hechos) !== 2 || (b.resp.quedan || []).length) throw new Error('guion hd_resto: con la obra para los dos debían entrar: ' + JSON.stringify(b.resp).slice(0, 300));
}
// LO YA CONTESTADO, TOCADO OTRA VEZ (otra pestaña, o la contestación que se perdió): «fuera»
guiones.fuera = guion('fuera', `
  perform pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"6300"}', '{"fuente":"recomendacion","recordar":true}')$q$, pg_temp.mov('ww1')));
  perform pg_temp.paso('otra_vez', format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"6300"}', '{"fuente":"recomendacion","recordar":true}')$q$, pg_temp.mov('ww1')));`);
if (guiones.fuera[0].resp.hecho !== true || guiones.fuera[1].resp.fuera !== true) throw new Error('guion fuera: la segunda vez debía decir «fuera»: ' + JSON.stringify(guiones.fuera[1].resp));
// ---------- (cuarta vuelta) LO QUE ENCONTRÓ LA TERCERA REVISIÓN ----------
const DUENO_ES = `perform set_config('request.jwt.claims', json_build_object('sub', '${DUENO}', 'role', 'authenticated', 'aal', 'aal2')::text, true);
  perform set_config('request.jwt.claim.sub', '${DUENO}', true);`;
const NADIE_ES = `perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);`;
// EL RECIBO QUE LLEGA DESPUÉS, EN EL OTRO ORDEN: de las dos compras iguales con UN recibo, «es su recibo» en la PRIMERA (el botón
// principal de la tarjeta de arriba). Antes la segunda seguía arriba diciendo que su gasto estaba dos veces (ya no era verdad), con
// dos botones que fallaban. Ahora la base lo mira en esa misma llamada: solo queda esperando la compra suelta
guiones.recibos2 = guion('recibos2', `
  perform pg_temp.pedir(format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"5100","proyecto_id":"oficina-nch-7xq2"}', '{"fuente":"mas"}')$q$, pg_temp.mov(k))) from unnest(array['rc1','rc2','rc3']) k;
  insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, num_recibo, metodo_pago, ultimos4)
  overriding system value values
    (-1900021, 'casa-perez-k3m9', 'recibos/f19/1900021.jpg', 64.37, 'ZZ MADERAS DEL SUR', 'f19-capturar', 'leido', '${DUENO}', now(), fn_fecha_miami(now()) - 5, 'material', 'ZZ19-R1', 'credito', '9919'),
    (-1900023, 'casa-perez-k3m9', 'recibos/f19/1900023.jpg', 77.31, 'ZZ ELECTRICA TOTAL', 'f19-capturar', 'leido', '${DUENO}', now(), fn_fecha_miami(now()) - 4, 'material', 'ZZ19-R3', 'credito', '9919');
  perform fn_puentes_correr();
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform pg_temp.paso('solo', $q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$);
  perform pg_temp.paso('recibo', $q$select fn_bandeja_hacer((fn_bandeja_leer()->'recibos'->0->>'movimiento_id')::uuid, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'recibos'->0->'opciones') o where o->>'es' = 'recibo'),
         '{"fuente":"mas"}')$q$);
  perform pg_temp.paso('recibo_suelto', $q$select fn_bandeja_hacer((fn_bandeja_leer()->'recibos'->0->>'movimiento_id')::uuid, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'recibos'->0->'opciones') o where o->>'es' = 'recibo'),
         '{"fuente":"mas"}')$q$);`);
{
  const g = Object.fromEntries(guiones.recibos2.map(p => [p.paso, p])), rs = p => (g[p].despues.leer.recibos || LEER0.recibos || []);
  if (rs('solo').length !== 3 || rs('solo')[0].monto !== rs('solo')[1].monto) throw new Error('guion recibos2: se esperaban los tres esperando, primero las dos compras iguales: ' + JSON.stringify(rs('solo').map(x => x.monto)));
  if (g.recibo.resp.hecho !== true || rs('recibo').length !== 1 || rs('recibo')[0].monto === rs('solo')[0].monto || !g.recibo.despues.rojo57)
    throw new Error('guion recibos2: tras «es su recibo» en la primera de las dos iguales debía quedar esperando SOLO la compra suelta (la otra igual ya no tiene recibo libre): ' + JSON.stringify(rs('recibo').map(x => [x.descripcion, x.monto])));
  if (g.recibo_suelto.resp.hecho !== true || rs('recibo_suelto').length || g.recibo_suelto.despues.rojo57) throw new Error('guion recibos2: el último «es su recibo» debía dejar el banco en verde: ' + JSON.stringify(g.recibo_suelto.resp).slice(0, 300));
}
// EL BANCO LO RECONOCE DE VARIAS FORMAS IGUAL DE VÁLIDAS: con una segunda tarjeta del mismo banco dada de alta, el pago de la tarjeta
// desde el banco ya no se da por hecho con la primera opción (antes: «Es el pago de tu tarjeta Amex Business Blue», la que el banco
// ordena primero). La tarjeta PREGUNTA cuál; la elegida se registra por su huella
guiones.elige = guion('elige', `
  perform fn_tarjeta_alta('2009', '2100-2009', 'f19-capturar: la segunda tarjeta del mismo banco');
  ${DUENO_ES}
  perform fn_banco_casar(pg_temp.mov('tj1'));
  ${NADIE_ES}
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%L, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'tarjetas'->%L->'rec'->'elige') o where o->>'boton' ~ 'Gold'),
         '{"fuente":"recomendacion"}')$q$, pg_temp.mov('tj1'), pg_temp.mov('tj1')::text));`, true);
{
  const [a, b] = guiones.elige, t = a.despues.leer.tarjetas[ids.tj1], f = (a.despues.nuevas || []).find(x => x.movimiento_id === ids.tj1);
  if (!t || !t.rec || t.rec.accion || !Array.isArray(t.rec.elige) || t.rec.elige.length < 2 || t.rec.pill !== 'Pago de la tarjeta' || !/¿De cuál es\?$/.test(t.rec.aviso || '')
      || !t.rec.elige.every(o => o.huella && o.boton && o.texto) || !t.rec.elige.some(o => /Gold/.test(o.boton)) || !t.rec.elige.some(o => /Blue/.test(o.boton)))
    throw new Error('guion elige: con dos tarjetas del mismo banco, el pago de la tarjeta debía PREGUNTAR cuál (elige), no recomendar la primera: ' + JSON.stringify(t).slice(0, 600));
  if (!f || (f.opciones || []).length < 2 || (t.ops || []).length !== f.opciones.length) throw new Error('guion elige: la fila del pago de la tarjeta debía traer las opciones del banco y la tarjeta sus huellas: ' + JSON.stringify([f && f.opciones, t.ops]).slice(0, 400));
  if (b.resp.hecho !== true || !/Amex Business Gold/.test(b.resp.texto || '') || b.despues.ids.includes(ids.tj1)) throw new Error('guion elige: la opción elegida (la Gold) debía registrarse: ' + JSON.stringify(b.resp).slice(0, 300));
}
// UN BOTÓN DE «LO QUE DICE EL BANCO» POR LA BANDEJA: llega el Zelle que paga ENTERA una factura sin marcar en Proyectos. La opción
// del banco («Factura #ZZ-104…») se valida (lo que se va a registrar, en llano) y se registra por fn_bandeja_hacer: la factura queda
// COBRADA EN PROYECTOS y el registro en «Lo que contestaste estos días» (por la puerta de antes, de un toque, nada de eso pasaba)
guiones.boton_banco = guion('boton_banco', `
  perform pg_temp.llega('zf1', 2, 1450.75, 'ZELLE PAYMENT FROM ZZ CLIENTE TALLER 778899');
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform pg_temp.paso('validar', format($q$select fn_bandeja_validar(%L, 'banco', jsonb_build_object('opcion', 0, 'huella', fn_bandeja_leer()->'tarjetas'->%L->'ops'->>0))$q$, pg_temp.mov('zf1'), pg_temp.mov('zf1')::text));
  perform pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%L, 'banco', jsonb_build_object('opcion', 0, 'huella', fn_bandeja_leer()->'tarjetas'->%L->'ops'->>0), '{"fuente":"mas"}')$q$, pg_temp.mov('zf1'), pg_temp.mov('zf1')::text));
  perform pg_temp.paso('proyectos', $q$select jsonb_build_object('pagada', f.pagada, 'cobrado', f.cobrado) from facturas f where f.id = -1900004$q$, 'editor');`, true);
{
  const [a, v, h, pr] = guiones.boton_banco, mov = a.despues.ids.find(id => !Object.values(ids).includes(id)), fila = (a.despues.nuevas || []).find(x => x.movimiento_id === mov);
  const o0 = fila && (fila.opciones || [])[0];
  if (!fila || !o0 || o0.llamar !== 'fn_banco_cobrar' || !/ZZ-104/.test(o0.texto || '')) throw new Error('guion boton_banco: el Zelle que paga la ZZ-104 debía traer esa factura como primera opción del banco: ' + JSON.stringify(fila && fila.opciones).slice(0, 400));
  if (v.resp.ok !== true || !/ZZ-104/.test(v.resp.texto || '') || /\b\d{4}\b/.test(String(v.resp.texto).replace(/\$[\d,.]+/g, '').replace(/#[A-Z0-9-]+/g, ''))) throw new Error('guion boton_banco: la opción debía validarse en llano: ' + JSON.stringify(v.resp).slice(0, 300));
  if (h.resp.hecho !== true || (h.resp.facturas_cobradas || []).length !== 1 || !(h.despues.leer.recientes || []).some(r => r.hecho_id === h.resp.hecho_id) || pr.resp.pagada !== true || Number(pr.resp.cobrado) !== 1450.75)
    throw new Error('guion boton_banco: por la Bandeja, la factura debía quedar cobrada en Proyectos y el registro en lo contestado: ' + JSON.stringify([h.resp, pr.resp]).slice(0, 500));
}
// DESHACER PARA CORREGIR: lo que Edgar deshace no se le recomienda otra vez en la tarjeta que vuelve (se pregunta); y si lo dice
// («y olvida lo que te dije de X»), lo recordado de ese comercio se da de baja en la misma llamada
const WAWA_ASI = `r := pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"6300"}', '{"fuente":"recomendacion","recordar":true}')$q$, pg_temp.mov('ww1')));`;
guiones.deshecha = guion('deshecha', `
  ${WAWA_ASI}
  perform pg_temp.paso('deshacer', format($q$select fn_bandeja_deshacer(%L, 'me equivoqué de categoría')$q$, r->>'hecho_id'));`);
guiones.olvida = guion('olvida', `
  ${WAWA_ASI}
  perform pg_temp.paso('deshacer', format($q$select fn_bandeja_deshacer(%L, 'no es gasolina: es comida', '{"olvida": true}')$q$, r->>'hecho_id'));`);
{
  const [a, b] = guiones.deshecha, [, c] = guiones.olvida, t = b.despues.leer.tarjetas[ids.ww1], t2 = c.despues.leer.tarjetas[ids.ww1];
  const mem = l => (l.memoria || LEER0.memoria || []).find(x => x.clave === 'C:WAWA');
  if (a.resp.hecho !== true || !(a.resp.recordado || {}).nombre || !mem(a.despues.leer)) throw new Error('guion deshecha: el «Así es» debía dejar recordado el comercio: ' + JSON.stringify(a.resp).slice(0, 300));
  if (b.resp.deshecho !== true || b.resp.olvidado || !mem(b.despues.leer) || !t || !t.rec || t.rec.deshecha !== true || t.rec.accion || !/no te lo propongo otra vez/.test(t.rec.aviso || ''))
    throw new Error('guion deshecha: lo deshecho no debía recomendarse otra vez en la tarjeta que vuelve (y lo recordado seguir): ' + JSON.stringify([b.resp, t]).slice(0, 600));
  if (c.resp.deshecho !== true || c.resp.olvidado !== 'WAWA' || mem(c.despues.leer)) throw new Error('guion olvida: con «olvida» lo recordado de ese comercio debía darse de baja: ' + JSON.stringify(c.resp).slice(0, 300));
  if (!t2 || (t2.rec && t2.rec.fuente === 'memoria')) throw new Error('guion olvida: la tarjeta que vuelve no debía recomendar nada de lo recordado: ' + JSON.stringify(t2).slice(0, 300));
}
// LO QUE EL BANCO DICE DE UN PRESTAMISTA: (a) un depósito suyo con facturas mayores abiertas: el banco propone «parte de la factura…»,
// pero la app SABE que es de un prestamista (`sabe`): «Más opciones» no ofrece cobrarlo; (b) un CARGO hacia él es la cuota de un
// préstamo: la tarjeta lo avisa, y registrarlo como un gasto frena (el freno es de esta capa: «propio») y no se recuerda
guiones.prestamista = guion('prestamista', `
  perform pg_temp.llega('od2', 2, 4000.00, 'ORIG CO NAME:ZZLEND CAPITAL ORIG ID:1234567890 DESC DATE:ZZ21');
  perform pg_temp.llega('oc1', 1, -412.33, 'ORIG CO NAME:ZZLEND CAPITAL ORIG ID:1234567890 DESC DATE:ZZ22 DAILY PMT');
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform pg_temp.paso('gasto_freno', format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"7100"}', '{"fuente":"mas"}')$q$, pg_temp.mov('oc1')));`, true);
{
  const [a, b] = guiones.prestamista, nuevas = a.despues.nuevas || [], dep = nuevas.find(x => Number(x.monto) > 0), car = nuevas.find(x => Number(x.monto) < 0);
  const td = dep && a.despues.leer.tarjetas[dep.movimiento_id], tc = car && a.despues.leer.tarjetas[car.movimiento_id];
  if (!dep || !td || td.sabe !== 'prestamista' || !(dep.opciones || []).some(o => o.llamar === 'fn_banco_cobrar') || !td.rec || td.rec.accion !== 'prestamo')
    throw new Error('guion prestamista: el depósito del prestamista debía traer opciones de cobro del banco, saberse de un prestamista y recomendarse como préstamo: ' + JSON.stringify([dep && dep.opciones, td]).slice(0, 600));
  if (!car || !tc || tc.sabe !== 'prestamista' || !tc.rec || tc.rec.accion || !/cuota de un préstamo/i.test(tc.rec.aviso || '') || tc.rec.pill !== 'Cuota de un préstamo') throw new Error('guion prestamista: el cargo hacia el prestamista debía avisarse (es su cuota), sin recomendar un gasto: ' + JSON.stringify(tc).slice(0, 500));
  if (b.resp.hecho !== false || b.resp.propio !== true || !b.resp.freno || b.resp.pide_motivo !== true || !/cuota de un préstamo/.test(b.resp.por_que || '')) throw new Error('guion prestamista: registrarlo como un gasto debía frenar (propio): ' + JSON.stringify(b.resp).slice(0, 400));
}
// (quinta vuelta) EL BOTÓN QUE SE TOCA ES LO QUE SE REGISTRA. El dinero que sale a una cuenta que la app no conoce (cd1): el banco
// guarda cinco opciones y la PRIMERA nombra la cuenta de paso de Stripe, que la pantalla esconde: sus botones quedaban corridos un
// puesto respecto de la base (tocar «Para Edgar…» validaba y registraba «A Reserva de impuestos»). Se captura lo que la base contesta
// a la opción «Para Edgar…» POR SU NÚMERO EN LA BASE: validarla (la distribución al dueño), registrarla (la puerta pide su porqué) y
// registrarla con el porqué leído. Y, aparte (boton_otra), lo que contesta a la opción de al lado («A Reserva…»): con eso pantalla.js
// prueba el segundo candado (si la base valida OTRA opción que la del botón tocado, no se enseña ninguna caja)
const N_OPCION = (clave, donde) => `select (z.n - 1)::text into t from movimientos_banco mb, jsonb_array_elements(mb.propuesta->'opciones') with ordinality z(o, n)
   where mb.id = pg_temp.mov('${clave}') and ${donde} order by z.n limit 1;
  if t is null then raise exception 'f19-capturar: el movimiento ${clave} no trae la opción que el guion busca'; end if;`;
const OPCION_DE = clave => `jsonb_build_object('opcion', %2$s, 'huella', fn_bandeja_leer()->'tarjetas'->%3$L->'ops'->>%2$s)`;
guiones.boton_corrido = guion('boton_corrido', `
  ${N_OPCION('cd1', "z.o->>'texto' ~ '^Para Edgar'")}
  perform pg_temp.paso('inicio', format('select jsonb_build_object(''opcion'', %s)', t));
  perform pg_temp.paso('validar', format($q$select fn_bandeja_validar(%1$L, 'banco', ${OPCION_DE('cd1')})$q$, pg_temp.mov('cd1'), t, pg_temp.mov('cd1')::text));
  r := pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%1$L, 'banco', ${OPCION_DE('cd1')}, '{"fuente":"mas"}')$q$, pg_temp.mov('cd1'), t, pg_temp.mov('cd1')::text));
  perform pg_temp.paso('hacer_motivo', format($q$select fn_bandeja_hacer(%1$L, 'banco', ${OPCION_DE('cd1')},
         jsonb_build_object('fuente', 'mas', 'motivo', 'es mi cuenta personal de siempre', 'visto', %4$L))$q$, pg_temp.mov('cd1'), t, pg_temp.mov('cd1')::text, r->>'freno'));`);
guiones.boton_otra = guion('boton_otra', `
  ${N_OPCION('cd1', "z.o->'args'->>'p_cuenta' = '1030'")}
  perform pg_temp.paso('inicio', format('select jsonb_build_object(''opcion'', %s)', t));
  perform pg_temp.paso('validar', format($q$select fn_bandeja_validar(%1$L, 'banco', ${OPCION_DE('cd1')})$q$, pg_temp.mov('cd1'), t, pg_temp.mov('cd1')::text));`);
{
  const [a, v, h, hm] = guiones.boton_corrido, [oa, ov] = guiones.boton_otra, fila = FILA0.has(ids.cd1) ? JSON.parse(FILA0.get(ids.cd1)) : null, N = a.resp.opcion, M = oa.resp.opcion;
  if (!fila || !Array.isArray(fila.opciones) || fila.opciones.length < 4 || (fila.opciones[0].args || {}).p_cuenta !== '1020' || !/^Para Edgar/.test(fila.opciones[N].texto) || N < 2)
    throw new Error('guion boton_corrido: el dinero a una cuenta que la app no conoce debía traer primero la opción de la cuenta de Stripe (la que la pantalla esconde) y después «Para Edgar…»: ' + JSON.stringify(fila && fila.opciones.map(o => o.texto)).slice(0, 500));
  if (v.resp.ok !== true || !/^Es tuyo, no de la empresa: \$300\.00/.test(v.resp.texto || '') || !v.resp.opcion_banco || v.resp.opcion_banco.llamar !== fila.opciones[N].llamar
      || JSON.stringify(v.resp.opcion_banco.args) !== JSON.stringify(fila.opciones[N].args))
    throw new Error('guion boton_corrido: la opción «Para Edgar…» debía validarse como el retiro del dueño y devolver la opción que validó: ' + JSON.stringify(v.resp).slice(0, 500));
  if (h.resp.hecho !== false || h.resp.pide_motivo !== true || !h.resp.freno || hm.resp.hecho !== true || !/^Es tuyo, no de la empresa/.test(hm.resp.texto || '') || hm.despues.ids.includes(ids.cd1))
    throw new Error('guion boton_corrido: registrarla debía pedir su porqué y, con el porqué leído, entrar: ' + JSON.stringify([h.resp, hm.resp]).slice(0, 500));
  if (M === N || ov.resp.ok !== true || !/Reserva de impuestos/.test(ov.resp.texto || '') || (ov.resp.opcion_banco.args || {}).p_cuenta !== '1030')
    throw new Error('guion boton_otra: la opción de al lado debía ser el traspaso a la reserva: ' + JSON.stringify(ov.resp).slice(0, 400));
}
// (quinta vuelta) «ES OTRO MOVIMIENTO» POR LA BANDEJA: dos peajes iguales el mismo día; el segundo sale como posible duplicado. El botón
// del banco «Es otro movimiento» no registra nada: deja dicho que los dos cuentan. La Bandeja lo dice (anotado, cambio) y la tarjeta
// se lee otra vez (antes: «No se registró: sigue en la Bandeja.», con la respuesta guardada y la tarjeta preguntando lo mismo)
guiones.duplicado = guion('duplicado', `
  perform pg_temp.llega('pj1', 2, -6.50, 'SUNPASS ZZ TOLL 0042 OCALA FL');
  perform pg_temp.llega('pj2', 2, -6.50, 'SUNPASS ZZ TOLL 0042 OCALA FL');
  ${N_OPCION('pj2', "z.o->>'llamar' = 'fn_banco_duplicado' and z.o->'args'->>'p_es_el_mismo' = 'false'")}
  perform pg_temp.paso('inicio', format('select jsonb_build_object(''opcion'', %s)', t));
  perform pg_temp.paso('validar', format($q$select fn_bandeja_validar(%1$L, 'banco', ${OPCION_DE('pj2')})$q$, pg_temp.mov('pj2'), t, pg_temp.mov('pj2')::text));
  perform pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%1$L, 'banco', ${OPCION_DE('pj2')}, '{"fuente":"mas"}')$q$, pg_temp.mov('pj2'), t, pg_temp.mov('pj2')::text));`, true);
{
  const [a, v, h] = guiones.duplicado, nuevas = a.despues.nuevas || [], dup = nuevas.find(x => x.posible_duplicado_de), t0 = dup && a.despues.leer.tarjetas[dup.movimiento_id];
  const f2 = dup && (h.despues.nuevas || []).find(x => x.movimiento_id === dup.movimiento_id), t2 = dup && h.despues.leer.tarjetas[dup.movimiento_id];
  if (!dup || !t0 || !t0.rec || !/^Se parece a otro movimiento/.test(t0.rec.aviso || '') || !(dup.opciones || []).some(o => o.llamar === 'fn_banco_duplicado'))
    throw new Error('guion duplicado: el segundo peaje debía salir como posible duplicado, con sus dos botones: ' + JSON.stringify([dup && dup.opciones, t0]).slice(0, 500));
  if (v.resp.ok !== true || !/^Es otro movimiento/.test(v.resp.texto || '') || h.resp.hecho !== false || h.resp.cambio !== true || h.resp.anotado !== true || !/^Anotado: es otro movimiento/.test(h.resp.por_que || ''))
    throw new Error('guion duplicado: «Es otro movimiento» debía quedar anotado y decirlo (cambio, anotado): ' + JSON.stringify([v.resp, h.resp]).slice(0, 400));
  if (!f2 || f2.motivo === 'posible_duplicado' || (f2.opciones || []).some(o => o.llamar === 'fn_banco_duplicado') || !t2 || (t2.rec && /^Se parece a otro movimiento/.test(t2.rec.aviso || '')))
    throw new Error('guion duplicado: después, el banco ya no debía preguntar si es el mismo: ' + JSON.stringify([f2 && f2.motivo, t2]).slice(0, 400));
}
// (quinta vuelta) EL COBRO ANOTADO «DEPOSITADO NETO DE SU COMISIÓN» NO SE RECOMIENDA SI NO LO DEPOSITA UN PROCESADOR: un cheque anotado
// a mano por la ZZ-104 y, después, el Zelle de otra persona por un 2 % menos. El banco lo propone primero («depositado neto de 29.00 de
// comisión»); la tarjeta PREGUNTA (con el cobro que podría ser y cuánto le falta), y el botón del banco, validado, dice sus montos
guiones.cobro_anotado = guion('cobro_anotado', `
  r := pg_temp.pedir($q$select fn_cobro_registrar(jsonb_build_object('fecha', (fn_fecha_miami(now()) - 3)::text, 'monto', '1450.75', 'medio', 'cheque', 'cuenta', '1010',
         'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -1900004, 'monto', '1450.75'))))$q$, 'dueno');
  if r ? 'ERROR' then raise exception 'f19-capturar: el cobro anotado no entró: %', r; end if;
  perform pg_temp.llega('zc1', 1, 1421.75, 'ZELLE PAYMENT FROM ZZ PERSONA NUEVA 5544');
  ${N_OPCION('zc1', "z.o->>'llamar' = 'fn_banco_casar_con' and z.o->'args'->'p_con' ? 'comision'")}
  perform pg_temp.paso('inicio', format('select jsonb_build_object(''opcion'', %s)', t));
  perform pg_temp.paso('validar', format($q$select fn_bandeja_validar(%1$L, 'banco', ${OPCION_DE('zc1')})$q$, pg_temp.mov('zc1'), t, pg_temp.mov('zc1')::text));`, true);
{
  const [a, v] = guiones.cobro_anotado, f = (a.despues.nuevas || []).find(x => x.motivo === 'deposito_otro_cobro'), t = f && a.despues.leer.tarjetas[f.movimiento_id];
  if (!f || a.resp.opcion !== 0 || !t || !t.rec || t.rec.accion || t.rec.pill !== '¿Cobro que anotaste?'
      || !/^Este depósito \(\$1,421\.75\) puede ser el del cobro de \$1,450\.75 que anotaste el .*: le faltarían \$29\.00\./.test(t.rec.aviso || ''))
    throw new Error('guion cobro_anotado: el Zelle al que le falta poco respecto de un cheque anotado debía PREGUNTAR (no recomendar casarlo): ' + JSON.stringify([f && f.motivo, a.resp, t]).slice(0, 600));
  if (v.resp.ok !== true || !/llegaron \$1,421\.75, y los \$29\.00 que faltan se registran como la comisión del procesador de tarjetas\.$/.test(v.resp.texto || ''))
    throw new Error('guion cobro_anotado: el botón «depositado neto» debía decir sus montos: ' + JSON.stringify(v.resp).slice(0, 400));
}
// (quinta vuelta) UN ABONO EN LA TARJETA (la devolución de una compra, que el banco no dice que sea un pago): el banco ofrece «Fue un
// pago a la tarjeta desde <cuenta>» por cada cuenta propia, también desde la de paso de Stripe (que la pantalla esconde): otro caso de
// botones corridos; y sus botones decían la cuenta por su código («desde 1010»)
guiones.abono = guion('abono', `
  ${DUENO_ES}
  perform fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '2100-2013', 'nombre', 'Plaid · f19-capturar · ab1',
    'filas', jsonb_build_array(jsonb_build_object('id', 'ZZ19-ab1', 'fecha', (fn_fecha_miami(now()) - 1)::text, 'plaid_monto', '-45.10',
             'descripcion', 'ZZ FERRETERIA DEL NORTE #6341 OCALA FL', 'tipo', 'CREDIT', 'pendiente', false))));
  perform fn_banco_casar((select m.id from movimientos_banco m where m.id_externo = 'ZZ19-ab1' order by m.importado_el desc limit 1));
  ${NADIE_ES}
  insert into public.f19_semilla (clave, movimiento, nota)
  select 'ab1', m.id, 'un abono en la tarjeta' from movimientos_banco m where m.id_externo = 'ZZ19-ab1' order by m.importado_el desc limit 1;
  perform pg_temp.paso('inicio', 'select null::jsonb');`, true);
{
  const [a] = guiones.abono, f = (a.despues.nuevas || []).find(x => x.motivo === 'abono_tarjeta'), t = f && a.despues.leer.tarjetas[f.movimiento_id];
  const ops = (f && f.opciones) || [];
  if (!f || !t || ops.length < 3 || !ops.every(o => o.llamar === 'fn_banco_transferencia' && /desde \d{4}/.test(o.texto)) || (ops[1].args || {}).p_cuenta !== '1020' || (t.ops || []).length !== ops.length)
    throw new Error('guion abono: el abono en la tarjeta debía traer «Fue un pago a la tarjeta desde <cuenta>» por cada cuenta propia, con la de Stripe en medio: ' + JSON.stringify([f && f.motivo, ops.map(o => o.texto)]).slice(0, 500));
}
// (22-dic, C-F43) EL CARGO QUE CUADRA CON UN GASTO QUE EDGAR ANOTÓ EN OPERACIONES SIN FOTO. Cuatro guiones; en cada uno el gasto (un
// recibo «sin_foto», con su obra, su CO y su nota) y su cargo nacen dentro del guion: la semilla y la Bandeja del principio no cambian.
//   · sinfoto: UN gasto y su cargo, sin dudas (el banco nombra el comercio): la tarjeta lo recomienda con su obra y su CO; la rutina lo
//     REGISTRA SOLA; «Deshacer» lo devuelve (la rutina corre otra vez y ya no lo toca) y su tarjeta lo ofrece con un botón («Es ese
//     gasto»), que lo registra con su recibo;
//   · sinfoto_cual: DOS gastos del mismo monto en dos obras y un solo cargo: no se elige solo; «¿Cuál es?», un botón por gasto, y el
//     segundo se registra con SU recibo;
//   · sinfoto_mano: el cargo llegó ANTES de que se anotara el gasto (el banco lo sigue teniendo «sin ticket») y el banco no nombra el
//     comercio que dice el gasto: no entra solo, y la tarjeta dice los dos nombres (24-dic); contestado a mano con OTRA obra, la Bandeja frena y pide el porqué; con su
//     «Así es», entra con la obra del gasto;
//   · sinfoto_cambio: el gasto se fechó después del cargo (no entra solo); con la tarjeta ya leída, su total cambia en Operaciones: el
//     «Así es» de lo que se leyó ya no vale (cambio), y la tarjeta pasa a decir qué corregir.
// (23-dic, revisión) Los botones de estos gastos llevan ahora, además del recibo, la cuenta, la obra y el CO que la tarjeta ENSEÑA: la
// base compara lo que se leyó con el gasto como está al tocar. Los pasos que tocan un botón mandan los datos de ESE botón, leídos de la
// tarjeta (como la pantalla), y hay dos guiones más:
//   · sinfoto_obra: con la tarjeta ya leída, la OBRA del gasto cambia en Operaciones (mismo total, misma fecha): el «Así es» de lo que
//     se leyó ya no vale (cambio; antes se registraba a la obra nueva sin avisar), la tarjeta se lee otra vez con la obra nueva y su
//     «Así es» lo registra a esa;
//   · sinfoto_otra: el cargo llegó antes que su gasto y el banco le ve OTRA salida (un cargo de tarjeta con su interés): la tarjeta
//     propone el gasto de Operaciones (no entra solo: hay otra opción) y «Lo que dice el banco» es lo que el banco dice de verdad (que no
//     tiene recibo), con sus botones; no el texto fijo de «espera su recibo», que solo vale cuando el banco dice eso.
const SF_RECIBO = (id, obra, total, prov, nota, dias, co) => `(${id}, '${obra}', null, ${total}, '${prov}', '${nota}', 'sin_foto', '${DUENO}', now() - interval '${dias} days', fn_fecha_miami(now()) - ${dias}, 'material', 'debito', null, ${co ? `'${co}'` : 'null'})`;
const SF_ANOTA = (...filas) => `insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, co)
  overriding system value values ${filas.join(',\n    ')};
  perform fn_puente_recibo(x, 'correr') from unnest(array[${filas.map(f => f.match(/^\((-\d+),/)[1]).join(', ')}]::bigint[]) x;`;
const SF_RUTINA = `pg_temp.paso('solo', $q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$)`;
guiones.sinfoto = guion('sinfoto', `
  ${SF_ANOTA(SF_RECIBO(-1900031, 'casa-perez-k3m9', '143.27', 'ZZ PLOMERIA DELTA', 'Tubería y codos para el baño de arriba', 2, 'CO-2'))}
  perform pg_temp.llega('sf1', 2, -143.27, 'ZZ PLOMERIA DELTA 0031 OCALA FL');
  perform pg_temp.paso('inicio', 'select null::jsonb');
  r := ${SF_RUTINA};
  perform pg_temp.paso('deshacer', format($q$select fn_bandeja_deshacer(%L, 'no era esa compra: la pagué con otra tarjeta')$q$, r->'registrados'->0->>'hecho_id'));
  perform pg_temp.paso('solo2', $q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$);
  perform pg_temp.paso('boton', format($q$select fn_bandeja_hacer(%1$L, 'gasto', fn_bandeja_leer()->'tarjetas'->%2$L->'rec'->'elige'->0->'datos', '{"fuente":"recomendacion"}')$q$, pg_temp.mov('sf1'), pg_temp.mov('sf1')::text));`, true);
guiones.sinfoto_cual = guion('sinfoto_cual', `
  ${SF_ANOTA(SF_RECIBO(-1900032, 'casa-perez-k3m9', '88.40', 'ZZ PINTURAS LAGO', 'Pintura del pasillo', 3, null), SF_RECIBO(-1900033, 'oficina-nch-7xq2', '88.40', 'ZZ PINTURAS LAGO', 'Pintura de la recepción', 2, 'CO-1'))}
  perform pg_temp.llega('sf2', 2, -88.40, 'ZZ PINTURAS LAGO 0032 OCALA FL');
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform ${SF_RUTINA};
  perform pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%1$L, 'gasto', fn_bandeja_leer()->'tarjetas'->%2$L->'rec'->'elige'->1->'datos', '{"fuente":"recomendacion"}')$q$, pg_temp.mov('sf2'), pg_temp.mov('sf2')::text));`, true);
guiones.sinfoto_mano = guion('sinfoto_mano', `
  perform pg_temp.llega('sf3', 1, -61.15, 'POS DEBIT 0034 ZZ FERRE OCALA FL');
  ${SF_ANOTA(SF_RECIBO(-1900034, 'taller-ruiz-5b2n', '61.15', 'ZZ TORNILLERIA SOL', 'Anclas y tornillos', 2, null))}
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform ${SF_RUTINA};
  perform pg_temp.paso('otra_freno', format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"5100","proyecto_id":"oficina-nch-7xq2"}', '{"fuente":"mas","recordar":true}')$q$, pg_temp.mov('sf3')));
  perform pg_temp.paso('asi', format($q$select fn_bandeja_hacer(%1$L, 'gasto', fn_bandeja_leer()->'tarjetas'->%2$L->'rec'->'datos', '{"fuente":"recomendacion"}')$q$, pg_temp.mov('sf3'), pg_temp.mov('sf3')::text));`, true);
guiones.sinfoto_cambio = guion('sinfoto_cambio', `
  ${SF_ANOTA(SF_RECIBO(-1900035, 'oficina-nch-7xq2', '39.90', 'ZZ CERRAJERIA PUERTO', 'Cerradura de la puerta de atrás', 1, null))}
  perform pg_temp.llega('sf4', 2, -39.90, 'ZZ CERRAJERIA PUERTO 0035 OCALA FL');
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform ${SF_RUTINA};
  t := (pg_temp.pedir('select fn_bandeja_leer()')->'tarjetas'->(pg_temp.mov('sf4')::text)->'rec'->'datos')::text;
  update recibos set total = 41.90 where id = -1900035;
  perform fn_puente_recibo(-1900035, 'correr');
  perform pg_temp.paso('asi', format($q$select fn_bandeja_hacer(%L, 'gasto', %L::jsonb, '{"fuente":"recomendacion"}')$q$, pg_temp.mov('sf4'), t));`, true);
guiones.sinfoto_obra = guion('sinfoto_obra', `
  ${SF_ANOTA(SF_RECIBO(-1900036, 'casa-perez-k3m9', '57.35', 'ZZ VIDRIERIA NORTE', 'Vidrio de la ventana del frente', 1, null))}
  perform pg_temp.llega('sf5', 2, -57.35, 'ZZ VIDRIERIA NORTE 0036 OCALA FL');
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform ${SF_RUTINA};
  t := (pg_temp.pedir('select fn_bandeja_leer()')->'tarjetas'->(pg_temp.mov('sf5')::text)->'rec'->'datos')::text;
  update recibos set proyecto_id = 'oficina-nch-7xq2' where id = -1900036;
  perform fn_puente_recibo(-1900036, 'correr');
  -- (la pantalla no valida el «Así es» de una recomendación: va derecho a registrar. La validación se comprueba aquí, sin ser un paso)
  r := pg_temp.pedir(format($q$select fn_bandeja_validar(%L, 'gasto', %L::jsonb)$q$, pg_temp.mov('sf5'), t), 'dueno');
  if r->>'ok' is distinct from 'false' or r->>'cambio' is distinct from 'true' or coalesce(r->>'falta', '') !~ 'obra ZZ Oficina Norte' then
    raise exception 'f19-capturar: con la obra cambiada, validar lo que se leyó debía contestar que falta, con «cambio»: %', r;
  end if;
  perform pg_temp.paso('asi', format($q$select fn_bandeja_hacer(%L, 'gasto', %L::jsonb, '{"fuente":"recomendacion"}')$q$, pg_temp.mov('sf5'), t));
  perform pg_temp.paso('asi2', format($q$select fn_bandeja_hacer(%1$L, 'gasto', fn_bandeja_leer()->'tarjetas'->%2$L->'rec'->'datos', '{"fuente":"recomendacion"}')$q$, pg_temp.mov('sf5'), pg_temp.mov('sf5')::text));`, true);
guiones.sinfoto_otra = guion('sinfoto_otra', `
  perform pg_temp.llega('sf6', 1, -72.60, 'INTUIT *QUICKBOOKS 800-446-8848 CA');
  ${SF_ANOTA(SF_RECIBO(-1900037, 'taller-ruiz-5b2n', '72.60', 'ZZ PROGRAMA DE PLANOS', 'Programa para los planos del taller', 2, null))}
  perform pg_temp.paso('inicio', 'select null::jsonb');
  perform ${SF_RUTINA};`, true);
{
  // (la tarjeta y la fila del cargo que llegó en el guion, como quedan después de un paso)
  const de = (p, desc) => { const f = (p.despues.nuevas || []).find(x => x.descripcion === desc && p.despues.ids.includes(x.movimiento_id)); return { f, t: f && (p.despues.leer.tarjetas || {})[f.movimiento_id] }; };
  const corto = x => JSON.stringify(x).slice(0, 700), TXT = /^Es el gasto que anotaste en Operaciones el \d+ \w+: \$/;
  const solos = p => p.despues.leer.solos || LEER0.solos || [];
  // sinfoto
  { const [a, s, d, s2, b] = guiones.sinfoto, i = de(a, 'ZZ PLOMERIA DELTA 0031 OCALA FL'), reg = (s.resp.registrados || [])[0], v = de(d, 'ZZ PLOMERIA DELTA 0031 OCALA FL'), rec = (v.t || {}).rec || {};
    if (!i.f || i.f.motivo !== 'ticket_en_bandeja' || !i.t || !i.t.rec || i.t.rec.accion !== 'gasto' || i.t.rec.sin_foto !== true || i.t.rec.fuente !== 'app' || !TXT.test(i.t.rec.texto || '')
        || JSON.stringify(i.t.rec.datos) !== JSON.stringify({ co: 'CO-2', cuenta: '5100', exacto: true, recibo: -1900031, proveedor: 'ZZ PLOMERIA DELTA', proyecto_id: 'casa-perez-k3m9' })
        || !/^De Operaciones · \d+ \w+ · ZZ Casa Roble · CO-2 · «Tubería y codos para el baño de arriba» · sin foto\.$/.test(i.t.rec.porque || ''))
      throw new Error('guion sinfoto: la tarjeta debía recomendar el gasto de Operaciones con su recibo, su obra y su CO (y sin «no lo registro solo»): ' + corto(i));
    if ((s.resp.registrados || []).length !== 1 || reg.sin_foto !== true || reg.texto !== i.t.rec.texto || s.despues.ids.includes(i.f.movimiento_id) || solos(s).length !== 1 || solos(s)[0].hecho_id !== reg.hecho_id || solos(s)[0].texto !== reg.texto)
      throw new Error('guion sinfoto: la rutina debía registrarlo sola (sin_foto) y dejarlo en «Registrado solo» con su texto: ' + corto([s.resp, solos(s)]));
    if (d.resp.deshecho !== true || d.resp.solo_apagado || !v.f || !v.t || v.t.deshecho !== true || rec.accion || rec.sin_foto !== true || rec.pill !== 'Lo deshiciste' || !/^Deshiciste el registro de este cargo\. Anotaste en Operaciones un gasto que cuadra con él: /.test(rec.aviso || '')
        || JSON.stringify(rec.elige) !== JSON.stringify([{ boton: 'Es ese gasto', datos: { co: 'CO-2', cuenta: '5100', recibo: -1900031, proveedor: 'ZZ PLOMERIA DELTA', proyecto_id: 'casa-perez-k3m9' }, texto: i.t.rec.texto, accion: 'gasto' }]) || solos(d).length)
      throw new Error('guion sinfoto: deshecho, el cargo debía volver con «Lo deshiciste» y un botón («Es ese gasto») con su acción y con su recibo, su cuenta, su obra y su CO: ' + corto([d.resp, v.t]));
    if ((s2.resp.registrados || []).length || !s2.despues.ids.includes(i.f.movimiento_id)) throw new Error('guion sinfoto: lo deshecho no debía entrar solo otra vez: ' + corto(s2.resp));
    if (b.resp.hecho !== true || b.resp.texto !== i.t.rec.texto || b.despues.ids.includes(i.f.movimiento_id)) throw new Error('guion sinfoto: «Es ese gasto» debía registrarlo con su recibo: ' + corto(b.resp)); }
  // sinfoto_cual
  { const [a, s, h] = guiones.sinfoto_cual, i = de(a, 'ZZ PINTURAS LAGO 0032 OCALA FL'), rec = (i.t || {}).rec || {}, el = rec.elige || [];
    if (!i.f || rec.accion || rec.sin_foto !== true || rec.pill !== '¿Cuál es?' || !/^Anotaste en Operaciones dos gastos de \$88\.40 esos días: uno a ZZ Casa Roble \(.*\) y otro a ZZ Oficina Norte \(.*\)\. ¿Cuál es este cargo\?/.test(rec.aviso || '')
        || el.length !== 2 || !el.every(o => o.accion === 'gasto' && TXT.test(o.texto || '') && !('opcion' in o) && !('huella' in o))
        || JSON.stringify(el[0].datos) !== JSON.stringify({ cuenta: '5100', recibo: -1900032, proyecto_id: 'casa-perez-k3m9' })
        || JSON.stringify(el[1].datos) !== JSON.stringify({ co: 'CO-1', cuenta: '5100', recibo: -1900033, proyecto_id: 'oficina-nch-7xq2' }) || !/^Material · ZZ Casa Roble · /.test(el[0].boton) || !/^Material · ZZ Oficina Norte · CO-1 · /.test(el[1].boton))
      throw new Error('guion sinfoto_cual: dos gastos del mismo monto debían preguntarse («¿Cuál es?») con un botón por gasto, cada uno con su acción y con su recibo, su cuenta, su obra y su CO: ' + corto(i.t));
    if ((s.resp.registrados || []).length || !s.despues.ids.includes(i.f.movimiento_id)) throw new Error('guion sinfoto_cual: con dos gastos la rutina no debía registrar ninguno: ' + corto(s.resp));
    if (h.resp.hecho !== true || h.resp.texto !== el[1].texto || !/ZZ Oficina Norte \(CO-1\)/.test(h.resp.texto) || h.despues.ids.includes(i.f.movimiento_id)) throw new Error('guion sinfoto_cual: el segundo botón debía registrar SU gasto: ' + corto(h.resp)); }
  // sinfoto_mano
  { const [a, s, fr, asi] = guiones.sinfoto_mano, i = de(a, 'POS DEBIT 0034 ZZ FERRE OCALA FL'), rec = (i.t || {}).rec || {};
    if (!i.f || i.f.motivo !== 'sin_ticket' || i.t.clase !== 'comercio' || rec.accion !== 'gasto' || rec.sin_foto !== true || JSON.stringify(rec.datos) !== JSON.stringify({ cuenta: '5100', recibo: -1900034, proyecto_id: 'taller-ruiz-5b2n' })
        || !/· «Anclas y tornillos» · sin foto\. No lo registro solo: el gasto dice «ZZ TORNILLERIA SOL» y el banco escribe «POS DEBIT 0034 ZZ FERRE OCALA FL», y no puedo asegurar que sea el mismo comercio\. Si es la misma compra, toca «Así es»\.$/.test(rec.porque || ''))
      throw new Error('guion sinfoto_mano: el cargo que llegó antes que su gasto debía seguir «sin ticket» en el banco y recomendarse con ese gasto, diciendo por qué no entra solo: ' + corto(i));
    if ((s.resp.registrados || []).length || !s.despues.ids.includes(i.f.movimiento_id)) throw new Error('guion sinfoto_mano: sin nada que lo confirme, la rutina no debía registrarlo: ' + corto(s.resp));
    if (fr.resp.hecho !== false || fr.resp.pide_motivo !== true || !fr.resp.freno || !/^Anotaste en Operaciones un gasto por este mismo monto \(.*, a la obra ZZ Taller Tres, sin foto\)\..* Si de verdad es otra compra, escribe por qué\.$/.test(fr.resp.por_que || '') || !fr.despues.ids.includes(i.f.movimiento_id))
      throw new Error('guion sinfoto_mano: contestado a mano con otra obra debía frenar y pedir el porqué: ' + corto(fr.resp));
    if (asi.resp.hecho !== true || asi.resp.texto !== rec.texto || !/a la obra ZZ Taller Tres\./.test(asi.resp.texto) || asi.despues.ids.includes(i.f.movimiento_id)) throw new Error('guion sinfoto_mano: su «Así es» debía registrarlo con la obra del gasto: ' + corto(asi.resp)); }
  // sinfoto_cambio
  { const [a, s, asi] = guiones.sinfoto_cambio, i = de(a, 'ZZ CERRAJERIA PUERTO 0035 OCALA FL'), rec = (i.t || {}).rec || {}, v = de(asi, 'ZZ CERRAJERIA PUERTO 0035 OCALA FL'), rec2 = (v.t || {}).rec || {};
    if (!i.f || rec.accion !== 'gasto' || rec.sin_foto !== true || JSON.stringify(rec.datos) !== JSON.stringify({ cuenta: '5100', recibo: -1900035, proyecto_id: 'oficina-nch-7xq2' })
        || !/sin foto\. No lo registro solo: el gasto tiene fecha del \d+ \w+ y el cargo es del \d+ \w+, de antes\.$/.test(rec.porque || '') || (s.resp.registrados || []).length)
      throw new Error('guion sinfoto_cambio: el gasto fechado después del cargo debía recomendarse sin entrar solo, y decirlo: ' + corto([i.t, s.resp]));
    if (asi.resp.hecho !== false || asi.resp.cambio !== true || !/^Ese gasto de Operaciones ya no cuadra con este cargo/.test(asi.resp.por_que || '') || !v.f || rec2.accion || rec2.elige || rec2.sin_foto !== true || rec2.pill !== 'Gasto de Operaciones'
        || !/^Anotaste en Operaciones un gasto parecido \(ZZ Oficina Norte, .*\) por \$41\.90, y el banco cobró \$39\.90\. Si es el mismo, corrige el total del gasto en Operaciones/.test(rec2.aviso || ''))
      throw new Error('guion sinfoto_cambio: con el total cambiado en Operaciones, el «Así es» de lo leído debía decir «cambio» y la tarjeta pasar a decir qué corregir: ' + corto([asi.resp, v.t])); }
  // sinfoto_obra (23-dic, revisión): la obra del gasto cambia en Operaciones con la tarjeta ya leída
  { const [a, s, asi, asi2] = guiones.sinfoto_obra, D = 'ZZ VIDRIERIA NORTE 0036 OCALA FL', i = de(a, D), rec = (i.t || {}).rec || {}, v = de(asi, D), rec2 = (v.t || {}).rec || {};
    const CAMBIO = /^Ese gasto cambió en Operaciones después de que abriste esta tarjeta \(ahora dice: «Material», obra ZZ Oficina Norte\)\. No registré nada: mira su tarjeta otra vez\.$/;
    if (!i.f || rec.accion !== 'gasto' || rec.sin_foto !== true || JSON.stringify(rec.datos) !== JSON.stringify({ cuenta: '5100', recibo: -1900036, proyecto_id: 'casa-perez-k3m9' })
        || !/a la obra ZZ Casa Roble\./.test(rec.texto || '') || (s.resp.registrados || []).length)
      throw new Error('guion sinfoto_obra: la tarjeta debía proponer el gasto con la obra con la que se anotó (y no entrar solo: se fechó después del cargo): ' + corto([i.t, s.resp]));
    if (asi.resp.hecho !== false || asi.resp.cambio !== true || !CAMBIO.test(asi.resp.por_que || '') || !asi.despues.ids.includes(i.f.movimiento_id))
      throw new Error('guion sinfoto_obra: con la obra cambiada en Operaciones, el «Así es» de lo leído NO debía registrar nada: debía decir «cambio» y la obra de ahora: ' + corto(asi.resp));
    if (!v.f || rec2.accion !== 'gasto' || rec2.sin_foto !== true || JSON.stringify(rec2.datos) !== JSON.stringify({ cuenta: '5100', recibo: -1900036, proyecto_id: 'oficina-nch-7xq2' }) || !/a la obra ZZ Oficina Norte\./.test(rec2.texto || ''))
      throw new Error('guion sinfoto_obra: leída otra vez, la tarjeta debía proponer el gasto con su obra de ahora: ' + corto(v.t));
    if (asi2.resp.hecho !== true || asi2.resp.texto !== rec2.texto || asi2.despues.ids.includes(i.f.movimiento_id)) throw new Error('guion sinfoto_obra: el «Así es» de la tarjeta al día debía registrarlo a la obra nueva: ' + corto(asi2.resp)); }
  // sinfoto_otra (23-dic, revisión): el banco le ve otra salida al cargo y lo dice, con su botón
  { const [a, s] = guiones.sinfoto_otra, i = de(a, 'INTUIT *QUICKBOOKS 800-446-8848 CA'), rec = (i.t || {}).rec || {}, ops = (i.f && i.f.opciones) || [];
    if (!i.f || i.f.motivo !== 'sin_ticket' || ops.length !== 1 || ops[0].llamar !== 'fn_banco_clasificar' || !/^Suscripción de QuickBooks · /.test(ops[0].texto || '')
        || !/^Suscripción de QuickBooks \(el programa de contabilidad\): va a 6500 /.test(i.f.texto || '') || ((i.t || {}).ops || []).length !== 1)
      throw new Error('guion sinfoto_otra: el banco debía tener el cargo «sin ticket», con su texto y su botón de la suscripción: ' + corto(i.f));
    if (rec.accion !== 'gasto' || rec.sin_foto !== true || JSON.stringify(rec.datos) !== JSON.stringify({ cuenta: '5100', recibo: -1900037, proyecto_id: 'taller-ruiz-5b2n' })
        || !/sin foto\. No lo registro solo: el gasto dice «ZZ PROGRAMA DE PLANOS» y el banco escribe «INTUIT \*QUICKBOOKS 800-446-8848 CA», y no puedo asegurar que sea el mismo comercio\. Si es la misma compra, toca «Así es»\.$/.test(rec.porque || '')
        || (s.resp.registrados || []).length || !s.despues.ids.includes(i.f.movimiento_id))
      throw new Error('guion sinfoto_otra: la tarjeta debía proponer el gasto de Operaciones sin registrarlo sola: ' + corto([i.t, s.resp])); }
}
// (23-dic, C-F44) EL GASTO DE OPERACIONES SIN FOTO CUYO CARGO YA ESTABA REGISTRADO. En cada guion el cargo llega, Edgar lo registra a
// mano por la Bandeja («Más opciones») y DESPUÉS anota el gasto en Operaciones sin foto: nada los unía. «inicio» devuelve el cargo.
//   · enbanco: el registro dice lo mismo que el gasto: la rutina LOS UNE SOLA (sin mover el libro: `unidos`) y el renglón sale en
//     «Registrado solo» con «Separar»; separado (con su porqué), queda dicho «son dos compras» en «Lo que contestaste estos días» con
//     «Quitar», y la rutina ya no los une; «Quitar» lo borra;
//   · enbanco_obra: el registro dice OTRA obra: no se unen solos; sale el aviso con sus tres botones, y «Vale lo del gasto: corrige el
//     registro» deshace el registro y lo registra otra vez con lo del gasto;
//   · enbanco_no: el mismo aviso, contestado «Son dos compras» (con su porqué): ni se unen ni se pregunta otra vez;
//   · enbanco_foto: unido por la rutina, y después el gasto recibe su foto: «Separar» avisa de que entra al libro AHORA, y entra;
//   · enbanco_cual: el gasto cuadra con un cargo YA registrado y con otro PENDIENTE: se pregunta en la tarjeta del pendiente, con dos
//     botones («Es este cargo» · «Es el que ya registré»); el segundo lo une al registrado, y el pendiente se queda sin ese gasto.
const EB_A_MANO = (clave, obra) => `r := pg_temp.pedir(format($q$select fn_bandeja_hacer(%L, 'gasto', '{"cuenta":"5100","proyecto_id":"${obra}"}', '{"fuente":"mas"}')$q$, pg_temp.mov('${clave}')), 'dueno');
  if r->>'hecho' is distinct from 'true' then raise exception 'f19-capturar: el cargo ${clave} no se registró a mano: %', r; end if;`;
const EB_INICIO = clave => `perform pg_temp.paso('inicio', format('select jsonb_build_object(''movimiento'', %L)', pg_temp.mov('${clave}')));`;
const EB_UNIR = (paso, clave, recibo, op) => `perform pg_temp.paso('${paso}', format($q$select fn_bandeja_unir(%L, ${recibo}, '${JSON.stringify(op)}')$q$, pg_temp.mov('${clave}')));`;
const EB_MOTIVO = 'no es esa compra: esa la pagué en efectivo', EB_NO = 'son dos compras: fui dos veces ese día';
guiones.enbanco = guion('enbanco', `
  perform pg_temp.llega('eb1', 2, -96.45, 'ZZ MADERAS RIO 0041 OCALA FL');
  ${EB_A_MANO('eb1', 'casa-perez-k3m9')}
  ${SF_ANOTA(SF_RECIBO(-1900041, 'casa-perez-k3m9', '96.45', 'ZZ MADERAS RIO', 'Tablas para el marco de la puerta', 3, null))}
  ${EB_INICIO('eb1')}
  perform ${SF_RUTINA};
  ${EB_UNIR('separa', 'eb1', -1900041, { separa: true, motivo: EB_MOTIVO })}
  perform pg_temp.paso('solo2', $q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$);
  ${EB_UNIR('quita', 'eb1', -1900041, { quita_no: true })}`, true);
const EB_OTRA_OBRA = `
  perform pg_temp.llega('eb2', 1, -212.80, 'ZZ ELECTRICOS BAHIA 0042 OCALA FL');
  ${EB_A_MANO('eb2', 'oficina-nch-7xq2')}
  ${SF_ANOTA(SF_RECIBO(-1900042, 'casa-perez-k3m9', '212.80', 'ZZ ELECTRICOS BAHIA', 'Cable y cajas para la cocina', 2, null))}
  ${EB_INICIO('eb2')}
  perform ${SF_RUTINA};`;
guiones.enbanco_obra = guion('enbanco_obra', `${EB_OTRA_OBRA}
  ${EB_UNIR('corrige', 'eb2', -1900042, { corrige: 'registro' })}`, true);
guiones.enbanco_no = guion('enbanco_no', `${EB_OTRA_OBRA}
  ${EB_UNIR('no', 'eb2', -1900042, { no: true, motivo: EB_NO })}`, true);
// (23-dic, revisión) enbanco_cambia: unido por la rutina, y DESPUÉS la obra del gasto cambia en Operaciones: ya no dicen lo mismo, y
// la base lo avisa en rojo (el cuadre 26, con su texto); el renglón de esa unión sigue en «Registrado solo», con «Separar», por viejo
// que sea (pantalla.js: con ese aviso el titular de «Registrado solo» ya no dice «en los últimos 14 días»)
guiones.enbanco_cambia = guion('enbanco_cambia', `
  perform pg_temp.llega('eb7', 2, -83.15, 'ZZ CEMENTOS LLANO 0047 OCALA FL');
  ${EB_A_MANO('eb7', 'casa-perez-k3m9')}
  ${SF_ANOTA(SF_RECIBO(-1900047, 'casa-perez-k3m9', '83.15', 'ZZ CEMENTOS LLANO', 'Cemento para el escalón', 3, null))}
  ${EB_INICIO('eb7')}
  perform ${SF_RUTINA};
  update recibos set proyecto_id = 'oficina-nch-7xq2' where id = -1900047;
  perform fn_puente_recibo(-1900047, 'correr');
  perform pg_temp.paso('cambia', 'select null::jsonb');`, true);
// (23-dic, revisión) enbanco_tarde: LA BASE DICE QUE NO. El mismo aviso se contesta en OTRA pestaña («Son dos compras»: no es un paso) y
// en esta, con el aviso viejo todavía a la vista, se toca «Vale lo del gasto: corrige el registro»: la base no hace nada y dice por
// qué; leída otra vez, la Bandeja ya no trae ese aviso (pantalla.js: la pantalla la lee entera y enseña lo que hay)
guiones.enbanco_tarde = guion('enbanco_tarde', `${EB_OTRA_OBRA}
  r := pg_temp.pedir(format($q$select fn_bandeja_unir(%L, -1900042, '${JSON.stringify({ no: true, motivo: EB_NO })}')$q$, pg_temp.mov('eb2')), 'dueno');
  if r->>'hecho' is distinct from 'true' then raise exception 'f19-capturar: en la otra pestaña, «Son dos compras» no se anotó: %', r; end if;
  ${EB_UNIR('tarde', 'eb2', -1900042, { corrige: 'registro' })}`, true);
// (el de la foto, pagado con la tarjeta de obra de la semilla —la 9919, dada de alta—: con su foto y su tarjeta, al gasto no le falta
// nada para entrar al libro; el cargo llega a esa tarjeta)
guiones.enbanco_foto = guion('enbanco_foto', `
  ${DUENO_ES}
  perform fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '2100-9919', 'nombre', 'Plaid · f19-capturar · eb3',
    'filas', jsonb_build_array(jsonb_build_object('id', 'ZZ19-eb3', 'fecha', (fn_fecha_miami(now()) - 1)::text, 'plaid_monto', '58.20',
             'descripcion', 'ZZ HERRAJES COSTA 0043 OCALA FL', 'tipo', 'DEBIT', 'pendiente', false))));
  perform fn_banco_casar((select m.id from movimientos_banco m where m.id_externo = 'ZZ19-eb3' order by m.importado_el desc limit 1));
  ${NADIE_ES}
  insert into public.f19_semilla (clave, movimiento, nota)
  select 'eb3', m.id, 'un cargo en la tarjeta de obra' from movimientos_banco m where m.id_externo = 'ZZ19-eb3' order by m.importado_el desc limit 1;
  ${EB_A_MANO('eb3', 'casa-perez-k3m9')}
  ${SF_ANOTA(SF_RECIBO(-1900043, 'casa-perez-k3m9', '58.20', 'ZZ HERRAJES COSTA', 'Bisagras y jaladeras', 2, null).replace("'debito', null", "'credito', '9919'"))}
  r := pg_temp.pedir($q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$, 'dueno');
  if jsonb_array_length(coalesce(r->'unidos', '[]'::jsonb)) <> 1 then raise exception 'f19-capturar: la rutina debía unir el gasto -1900043: %', r; end if;
  update recibos set ruta = 'recibos/f19/1900043.jpg', estado = 'leido' where id = -1900043;
  perform fn_puente_recibo(-1900043, 'correr');
  ${EB_INICIO('eb3')}
  ${EB_UNIR('separa', 'eb3', -1900043, { separa: true, motivo: EB_NO })}`, true);
guiones.enbanco_cual = guion('enbanco_cual', `
  perform pg_temp.llega('eb5', 2, -74.10, 'ZZ AZULEJOS MAR 0045 OCALA FL');
  ${EB_A_MANO('eb5', 'casa-perez-k3m9')}
  perform pg_temp.llega('eb6', 1, -74.10, 'ZZ AZULEJOS MAR 0046 OCALA FL');
  ${SF_ANOTA(SF_RECIBO(-1900045, 'casa-perez-k3m9', '74.10', 'ZZ AZULEJOS MAR', 'Azulejo del baño', 3, null))}
  ${EB_INICIO('eb5')}
  perform ${SF_RUTINA};
  ${EB_UNIR('une', 'eb5', -1900045, { une: true })}`, true);
{
  const corto = x => JSON.stringify(x).slice(0, 800), lee = (p, k) => p.despues.leer[k] || LEER0[k] || [];
  const avisos = p => ((p.despues.leer.en_banco || LEER0.en_banco || {}).avisos) || [], uni = (p, k, rec) => lee(p, k).filter(x => x.union && x.union.recibo === rec);
  // enbanco
  { const [a, s, sep, s2, qt] = guiones.enbanco, mov = a.resp.movimiento, u = (s.resp.unidos || [])[0], fila = uni(s, 'solos', -1900041)[0], no = uni(sep, 'recientes', -1900041)[0];
    if (a.despues.ids.includes(mov) || avisos(a).length || uni(a, 'solos', -1900041).length) throw new Error('guion enbanco: antes de la rutina el cargo ya debía estar registrado, y nada dicho del gasto: ' + corto(a.despues.leer));
    if ((s.resp.registrados || []).length || (s.resp.unidos || []).length !== 1 || u.recibo !== -1900041 || u.movimiento_id !== mov || Number(u.monto) !== -96.45
        || !/^Gasto de ZZ MADERAS RIO que anotaste en Operaciones el .* \(ZZ Casa Roble\): es el cargo del .* que ya estaba registrado\. No moví el libro; si subes su foto queda como comprobante\.$/.test(u.texto || '')
        || !fila || fila.union.origen !== 'solo' || fila.union.tiene_foto !== false || fila.movimiento_id !== mov || fila.hecho_id || fila.texto !== u.texto)
      throw new Error('guion enbanco: la rutina debía unir el gasto a su cargo ya registrado (unidos, sin registrados) y dejar su renglón en «Registrado solo», con `union` y sin hecho_id: ' + corto([s.resp, fila]));
    if (sep.resp.hecho !== true || sep.resp.que !== 'separa' || sep.resp.texto !== 'Separado: el gasto espera su foto.' || uni(sep, 'solos', -1900041).length || !no || no.union.origen !== 'no'
        || !/^Dijiste que el gasto de ZZ MADERAS RIO del .* y el cargo del .* son dos compras\.$/.test(no.texto || ''))
      throw new Error('guion enbanco: separado, el renglón debía salir de «Registrado solo» y quedar dicho «son dos compras» en lo contestado: ' + corto([sep.resp, no]));
    if ((s2.resp.unidos || []).length || (s2.resp.registrados || []).length) throw new Error('guion enbanco: lo separado no debía unirse solo otra vez: ' + corto(s2.resp));
    if (qt.resp.hecho !== true || qt.resp.que !== 'quita_no' || uni(qt, 'recientes', -1900041).length) throw new Error('guion enbanco: «Quitar» debía borrar el «son dos compras»: ' + corto(qt.resp)); }
  // enbanco_obra y enbanco_no (el mismo principio)
  { const [a, s, co] = guiones.enbanco_obra, [a2, , no] = guiones.enbanco_no, mov = a.resp.movimiento, av = avisos(a)[0], bots = (av && av.botones) || [];
    if (avisos(a).length !== 1 || av.recibo !== -1900042 || av.por !== 'otra_obra'
        || !/^El gasto de ZZ ELECTRICOS BAHIA por \$212\.80 que anotaste en Operaciones el .* \(ZZ Casa Roble\) parece el cargo del .* que ya registraste, pero el gasto dice ZZ Casa Roble y el registro dice ZZ Oficina Norte\.$/.test(av.texto || '')
        || JSON.stringify(bots.map(b => b.boton)) !== JSON.stringify(['Vale lo del gasto: corrige el registro', 'Vale lo registrado: cambia el gasto', 'Son dos compras'])
        || JSON.stringify(bots.map(b => b.op)) !== '[{"corrige":"registro"},{"corrige":"gasto"},{"no":true}]' || bots.some(b => JSON.stringify(b.movimientos) !== JSON.stringify([mov])) || !bots.every(b => b.confirma) || bots[2].pide_motivo !== true)
      throw new Error('guion enbanco_obra: con otra obra en el registro debía salir UN aviso con sus tres botones (cada uno con lo que va a pasar): ' + corto(av));
    if ((s.resp.unidos || []).length || (s.resp.registrados || []).length || avisos(s).length !== 1) throw new Error('guion enbanco_obra: la rutina no debía unir lo que no dice lo mismo: ' + corto(s.resp));
    if (co.resp.hecho !== true || co.resp.que !== 'corrige_registro' || !co.resp.hecho_id || !/^Corregido: el cargo quedó registrado con lo del gasto \(ZZ Casa Roble, «Material»\)\. Lo de antes quedó anulado y escrito\.$/.test(co.resp.texto || '')
        || avisos(co).length || !lee(co, 'recientes').some(h => h.hecho_id === co.resp.hecho_id))
      throw new Error('guion enbanco_obra: «corrige el registro» debía registrar el cargo otra vez con lo del gasto y quitar el aviso: ' + corto([co.resp, avisos(co)]));
    if (a2.resp.movimiento === undefined || no.resp.hecho !== true || no.resp.que !== 'no' || no.resp.texto !== 'Anotado: son dos compras. No los uno ni te lo pregunto otra vez.' || avisos(no).length
        || uni(no, 'recientes', -1900042).length !== 1 || uni(no, 'recientes', -1900042)[0].union.origen !== 'no')
      throw new Error('guion enbanco_no: «Son dos compras» debía quitar el aviso y quedar en lo contestado, con su «Quitar»: ' + corto([no.resp, avisos(no)])); }
  // enbanco_cambia
  { const [a, s, c] = guiones.enbanco_cambia, k = (c.despues.leer.control || []).filter(x => Number(x.orden) === 26), fila = uni(c, 'solos', -1900047)[0];
    if ((s.resp.unidos || []).length !== 1 || (s.despues.leer.control || LEER0.control || []).some(x => Number(x.orden) === 26) || k.length !== 1 || !k[0].texto || /fn_|\bnull\b/.test(k[0].texto) || !fila)
      throw new Error('guion enbanco_cambia: unido el gasto y cambiada después su obra en Operaciones, la base debía avisarlo en rojo (el cuadre 26) y dejar el renglón de la unión en «Registrado solo»: ' + corto([s.resp, c.despues.leer.control, fila])); }
  // enbanco_tarde
  { const [a, s, t] = guiones.enbanco_tarde;
    if (avisos(a).length !== 1 || avisos(s).length !== 1 || t.resp.hecho !== false || !t.resp.por_que || /fn_|\bnull\b/.test(t.resp.por_que) || avisos(t).length || uni(t, 'recientes', -1900042).length !== 1)
      throw new Error('guion enbanco_tarde: contestado ya en otra pestaña, «corrige el registro» no debía hacer nada y decir por qué en llano; y la Bandeja de después, ya sin el aviso: ' + corto([t.resp, avisos(t)])); }
  // enbanco_foto
  { const [a, sep] = guiones.enbanco_foto, fila = uni(a, 'solos', -1900043)[0];
    if (!fila || fila.union.tiene_foto !== true || fila.movimiento_id !== a.resp.movimiento || !/su foto queda como comprobante\.$/.test(fila.texto || ''))
      throw new Error('guion enbanco_foto: el renglón del gasto unido que ya tiene su foto debía decirlo (tiene_foto): ' + corto(fila));
    if (sep.resp.hecho !== true || sep.resp.texto !== 'Separado: el gasto entró al libro como otra compra.' || !(sep.resp.gasto || {}).entro || uni(sep, 'solos', -1900043).length)
      throw new Error('guion enbanco_foto: separado con su foto, el gasto debía entrar al libro como otra compra: ' + corto(sep.resp)); }
  // enbanco_cual
  { const [a, s, un] = guiones.enbanco_cual, mov = a.resp.movimiento, f = (a.despues.nuevas || []).find(x => x.descripcion === 'ZZ AZULEJOS MAR 0046 OCALA FL'), t = f && a.despues.leer.tarjetas[f.movimiento_id], rec = (t || {}).rec || {}, el = rec.elige || [];
    const t2 = f && (un.despues.leer.tarjetas || {})[f.movimiento_id], fila = uni(un, 'recientes', -1900045)[0];
    if (!f || rec.accion || avisos(a).length || el.length !== 2 || el[0].boton !== 'Es este cargo' || el[0].accion !== 'gasto' || el[1].boton !== 'Es el que ya registré' || JSON.stringify(el[1].une) !== JSON.stringify({ recibo: -1900045, movimiento: mov })
        || JSON.stringify(el[1].op) !== '{"une":true}' || el[1].confirma || !/^El gasto queda unido al cargo del .* que ya registraste\. El libro no cambia\.$/.test(el[1].texto || '')
        || !/^El gasto de ZZ AZULEJOS MAR que anotaste en Operaciones el .* \(ZZ Casa Roble\) cuadra con este cargo y con otro del .* que ya registraste\. ¿Cuál es su compra\?$/.test(rec.aviso || ''))
      throw new Error('guion enbanco_cual: el gasto que cuadra con un cargo registrado y con otro pendiente debía preguntarse en la tarjeta del pendiente, con dos botones: ' + corto([avisos(a), t]));
    if ((s.resp.unidos || []).length || (s.resp.registrados || []).length || !s.despues.ids.includes(f.movimiento_id)) throw new Error('guion enbanco_cual: la rutina no debía unir ni registrar nada: ' + corto(s.resp));
    if (un.resp.hecho !== true || un.resp.que !== 'une' || un.resp.texto !== 'Unido: el gasto queda con el cargo que ya estaba registrado. El libro no cambió.' || !fila || fila.union.origen !== 'toque' || fila.movimiento_id !== mov
        || !un.despues.ids.includes(f.movimiento_id) || !t2 || (t2.rec && (t2.rec.sin_foto || t2.rec.elige)))
      throw new Error('guion enbanco_cual: unido al cargo ya registrado, el renglón debía quedar en lo contestado y el cargo pendiente seguir, ya sin ese gasto: ' + corto([un.resp, fila, t2])); }
}
// (24-dic) LO QUE CAMBIÓ CON LA REGLA DEL 24-dic: un cargo entra solo (o se une solo) SOLO si es una compra y el banco nombra el
// comercio que dice el gasto. Lo demás se pregunta con su tarjeta de un toque, que dice por qué. Y lo que pasa al deshacer.
//   · regla_zelle: el gasto cuadra al centavo, pero el dinero salió por un Zelle a esa persona: no entra solo; con su «Así es», entra;
//   · regla_tienda: pagado con la misma tarjeta (sus 4 últimos cuadran), pero el banco escribe OTRO comercio: no entra solo, y la
//     tarjeta dice los dos nombres; con su «Así es», entra;
//   · regla_co: el CO guardado «CO #3» se dice una sola vez; ese sí entra solo;
//   · regla_union: el cargo ya registrado a mano dice lo mismo (obra y cuenta) pero de otro comercio: ya no se une solo, se pregunta
//     arriba con los dos nombres, y «Sí, es este» lo une;
//   · regla_otro_recibo: hay un recibo con su foto de esa tienda, con otro total, esperando su cargo: no entra solo y lo dice; «Así es»
//     lleva apuntado ese recibo (datos.otros_recibos) y entra de un toque;
//   · regla_porque: hay OTRO gasto sin foto por el mismo monto (pagado de otra forma): la tarjeta propone el suyo y avisa de que «Así es»
//     pedirá el porqué; lo pide, y con él entra;
//   · regla_en_libro: hay un recibo con su foto por ESE monto, ya en el libro: la tarjeta no ofrece ningún botón y manda a «Casar otra
//     vez», que lo casa;
//   · regla_foto: entró solo y después al gasto se le subió la foto: «Deshacer» lo deja casado con ese recibo, y no vuelve a la
//     Bandeja; anulado el recibo en Operaciones, con «Casar otra vez» sí vuelve;
//   · regla_otra_foto: registrado a mano, y en el libro hay un recibo con su foto por ese monto que es de OTRA compra de ese comercio: al
//     deshacerlo, el cargo se queda con ese (el banco casa por monto, tarjeta, días y, desde C-F50, 24-dic, el nombre: hasta entonces
//     aquí el recibo era de otro comercio y también se casaba solo. Eso ahora se pregunta: «¿Es su recibo?», en suma47-capturar.js);
//   · regla_volvio: lo registrado a mano se cambió por su recibo («Es su recibo: cámbialo») y ese recibo se anuló: el cargo vuelve sin
//     que Edgar deshiciera nada, y la tarjeta no le dice «lo deshiciste».
const RG_CARGO = (clave, dias, monto, desc) => `
  ${DUENO_ES}
  perform fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '2100-9919', 'nombre', 'Plaid · f19-capturar · ${clave}',
    'filas', jsonb_build_array(jsonb_build_object('id', 'ZZ19-${clave}', 'fecha', (fn_fecha_miami(now()) - ${dias})::text, 'plaid_monto', '${monto}',
             'descripcion', '${desc}', 'tipo', 'DEBIT', 'pendiente', false))));
  perform fn_banco_casar((select m.id from movimientos_banco m where m.id_externo = 'ZZ19-${clave}' order by m.importado_el desc limit 1));
  ${NADIE_ES}
  insert into public.f19_semilla (clave, movimiento, nota)
  select '${clave}', m.id, 'un cargo en la tarjeta de obra' from movimientos_banco m where m.id_externo = 'ZZ19-${clave}' order by m.importado_el desc limit 1;`;
const RG_SF = (...a) => SF_RECIBO(...a).replace("'debito', null", "'credito', '9919'");
const RG_FOTO = (id, obra, total, prov, dias) => `insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, num_recibo, metodo_pago, ultimos4)
  overriding system value values (${id}, '${obra}', 'recibos/f19/${-id}.jpg', ${total}, '${prov}', 'f19-capturar', 'leido', '${DUENO}', now(), fn_fecha_miami(now()) - ${dias}, 'material', 'ZZ19-F${-id}', 'credito', '9919');
  perform fn_puente_recibo(${id}, 'correr');`;
const RG_ANULA = id => `${DUENO_ES}
  perform fn_recibo_anular(${id}, 'f19-capturar: estaba repetido');
  ${NADIE_ES}`;
// («Casar otra vez», el botón de la Bandeja: la base entera, como lo llama la pantalla)
const RG_CASAR = "pg_temp.paso('casar', 'select fn_banco_casar_todo(null)')";
const RG_ASI = clave => `perform pg_temp.paso('asi', format($q$select fn_bandeja_hacer(%1$L, 'gasto', fn_bandeja_leer()->'tarjetas'->%2$L->'rec'->'datos', '{"fuente":"recomendacion"}')$q$, pg_temp.mov('${clave}'), pg_temp.mov('${clave}')::text));`;
const RG_DESHACE = clave => `r := pg_temp.pedir(format($q$select to_jsonb((select h.id from bandeja_hechos h where h.movimiento_id = %L and h.deshecho_el is null))$q$, pg_temp.mov('${clave}')), 'dueno');
  perform pg_temp.paso('inicio', format('select jsonb_build_object(''movimiento'', %L, ''hecho'', %L)', pg_temp.mov('${clave}'), r #>> '{}'));
  perform pg_temp.paso('deshacer', format($q$select fn_bandeja_deshacer(%L, '${RG_MOTIVO}')$q$, r #>> '{}'));`;
const RG_MOTIVO = 'la obra de ese gasto no era la que iba';
guiones.regla_zelle = guion('regla_zelle', `
  ${SF_ANOTA(SF_RECIBO(-1900071, 'casa-perez-k3m9', '185.00', 'ZZ PINTOR LUNA', 'Pintura del cuarto del fondo', 2, null))}
  perform pg_temp.llega('rg1', 1, -185.00, 'ZELLE PAYMENT TO ZZ PINTOR LUNA 7719');
  ${EB_INICIO('rg1')}
  perform ${SF_RUTINA};
  ${RG_ASI('rg1')}`, true);
guiones.regla_tienda = guion('regla_tienda', `
  ${SF_ANOTA(RG_SF(-1900072, 'casa-perez-k3m9', '214.60', 'ZZ FERRETERIA LOMA', 'Tornillos y anclas para el techo', 2, null))}
  ${RG_CARGO('rg2', 1, '214.60', 'ZZ GASOLINERA SUR 0072 OCALA FL')}
  ${EB_INICIO('rg2')}
  perform ${SF_RUTINA};
  ${RG_ASI('rg2')}`, true);
guiones.regla_co = guion('regla_co', `
  ${SF_ANOTA(SF_RECIBO(-1900073, 'oficina-nch-7xq2', '131.45', 'ZZ CERAMICA ALBA', 'Losa de la recepción', 2, 'CO #3'))}
  perform pg_temp.llega('rg3', 1, -131.45, 'ZZ CERAMICA ALBA 0073 OCALA FL');
  ${EB_INICIO('rg3')}
  perform ${SF_RUTINA};`, true);
guiones.regla_union = guion('regla_union', `
  perform pg_temp.llega('rg4', 1, -118.35, 'ZZ MADERAS SOL 0074 OCALA FL');
  ${EB_A_MANO('rg4', 'casa-perez-k3m9')}
  ${SF_ANOTA(SF_RECIBO(-1900074, 'casa-perez-k3m9', '118.35', 'ZZ FERRETERIA LUNA', 'Bisagras de la puerta', 2, null))}
  ${EB_INICIO('rg4')}
  perform ${SF_RUTINA};
  ${EB_UNIR('une', 'rg4', -1900074, { une: true })}`, true);
guiones.regla_otro_recibo = guion('regla_otro_recibo', `
  ${RG_FOTO(-1900079, 'oficina-nch-7xq2', '950.00', 'ZZ GRIFOS MAR', 2)}
  ${SF_ANOTA(RG_SF(-1900080, 'casa-perez-k3m9', '131.20', 'ZZ GRIFOS MAR', 'Llave del fregadero', 2, null))}
  ${RG_CARGO('rg8', 1, '131.20', 'ZZ GRIFOS MAR 0080 OCALA FL')}
  ${EB_INICIO('rg8')}
  perform ${SF_RUTINA};
  ${RG_ASI('rg8')}`, true);
// (dos gastos sin foto por el mismo monto, pagados de dos formas, y un cargo de la tarjeta: la tarjeta propone el suyo y dice que hay otro;
// el primer «Así es» frena y pide el porqué, y el segundo lo lleva, con la huella de ese freno)
const RG_PORQUE = 'este se pagó con la tarjeta y el otro con débito';
guiones.regla_porque = guion('regla_porque', `
  ${SF_ANOTA(RG_SF(-1900083, 'casa-perez-k3m9', '154.70', 'ZZ TEJAS PALMA', 'Cumbrera del techo', 2, null), SF_RECIBO(-1900084, 'oficina-nch-7xq2', '154.70', 'ZZ TEJAS PALMA', 'Canaleta de atrás', 2, null))}
  ${RG_CARGO('rg10', 1, '154.70', 'ZZ TEJAS PALMA 0083 OCALA FL')}
  ${EB_INICIO('rg10')}
  perform ${SF_RUTINA};
  r := ${RG_ASI('rg10').replace('perform ', '').replace("'asi'", "'asi_freno'")}
  perform pg_temp.paso('asi', format($q$select fn_bandeja_hacer(%1$L, 'gasto', fn_bandeja_leer()->'tarjetas'->%2$L->'rec'->'datos', %3$L::jsonb)$q$, pg_temp.mov('rg10'), pg_temp.mov('rg10')::text,
    jsonb_build_object('fuente', 'recomendacion', 'motivo', '${RG_PORQUE}', 'visto', r->>'freno')::text));`, true);
guiones.regla_en_libro = guion('regla_en_libro', `
  ${SF_ANOTA(RG_SF(-1900077, 'casa-perez-k3m9', '207.15', 'ZZ LAMPARAS ESTE', 'Lámparas del pasillo', 2, null))}
  ${RG_CARGO('rg7', 1, '207.15', 'ZZ LAMPARAS ESTE 0077 OCALA FL')}
  ${RG_FOTO(-1900078, 'oficina-nch-7xq2', '207.15', 'ZZ LAMPARAS ESTE', 2)}
  ${EB_INICIO('rg7')}
  perform ${SF_RUTINA};
  perform ${RG_CASAR};`, true);
guiones.regla_foto = guion('regla_foto', `
  ${SF_ANOTA(RG_SF(-1900075, 'casa-perez-k3m9', '176.25', 'ZZ VENTANAS ROCA', 'Vidrio de la ventana del frente', 2, 'CO #3'))}
  ${RG_CARGO('rg5', 1, '176.25', 'ZZ VENTANAS ROCA 0075 OCALA FL')}
  r := pg_temp.pedir($q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$, 'dueno');
  if jsonb_array_length(coalesce(r->'registrados', '[]'::jsonb)) <> 1 then raise exception 'f19-capturar: la rutina debía registrar sola el gasto -1900075: %', r; end if;
  update recibos set ruta = 'recibos/f19/1900075.jpg', estado = 'leido' where id = -1900075;
  perform fn_puente_recibo(-1900075, 'correr');
  ${RG_DESHACE('rg5')}
  ${RG_ANULA(-1900075)}
  perform ${RG_CASAR};`, true);
guiones.regla_otra_foto = guion('regla_otra_foto', `
  ${RG_CARGO('rg6', 1, '98.60', 'ZZ TUBOS VEGA 0076 OCALA FL')}
  ${EB_A_MANO('rg6', 'casa-perez-k3m9')}
  ${RG_FOTO(-1900076, 'oficina-nch-7xq2', '98.60', 'ZZ TUBOS VEGA', 2)}
  ${RG_DESHACE('rg6')}`, true);
guiones.regla_volvio = guion('regla_volvio', `
  ${RG_CARGO('rg9', 1, '66.35', 'ZZ PUERTAS NIEVE 0081 OCALA FL')}
  ${EB_A_MANO('rg9', 'casa-perez-k3m9')}
  ${RG_FOTO(-1900081, 'casa-perez-k3m9', '66.35', 'ZZ PUERTAS NIEVE', 2)}
  ${DUENO_ES}
  perform fn_banco_casar(pg_temp.mov('rg9'));
  ${NADIE_ES}
  r := pg_temp.pedir($q$select fn_bandeja_hacer((fn_bandeja_leer()->'recibos'->0->>'movimiento_id')::uuid, 'banco',
         (select jsonb_build_object('opcion', o->'opcion', 'huella', o->>'huella') from jsonb_array_elements(fn_bandeja_leer()->'recibos'->0->'opciones') o where o->>'es' = 'recibo'),
         '{"fuente":"mas"}')$q$, 'dueno');
  if r->>'hecho' is distinct from 'true' then raise exception 'f19-capturar: «Es su recibo: cámbialo» no cambió lo registrado: %', r; end if;
  ${RG_ANULA(-1900081)}
  perform pg_temp.pedir($q$select fn_banco_casar_todo(null)$q$, 'dueno');
  ${SF_ANOTA(RG_SF(-1900082, 'oficina-nch-7xq2', '66.35', 'ZZ PUERTAS NIEVE', 'Cerradura del baño', 2, null))}
  ${EB_INICIO('rg9')}
  perform ${SF_RUTINA};`, true);
{
  const corto = x => JSON.stringify(x).slice(0, 900), avisos = p => ((p.despues.leer.en_banco || LEER0.en_banco || {}).avisos) || [];
  const REG = p => (p.resp.registrados || []).length + (p.resp.unidos || []).length, por = r => String((r || {}).porque || '').replace(/^.* · sin foto\. ?/, '');
  // los que preguntan con su «Así es»: la razón, a la letra; la rutina no los toca; y el toque los registra con ese gasto
  const PREGUNTA = {
    regla_zelle: ['No lo registro solo: el banco dice que esto es un Zelle, no una compra. Si así pagaste ese gasto, toca «Así es». Además, el gasto dice «ZZ PINTOR LUNA» y el banco escribe «ZELLE PAYMENT TO ZZ PINTOR LUNA 7719», y no puedo asegurar que sea el mismo comercio.'],
    regla_tienda: ['No lo registro solo: el gasto dice «ZZ FERRETERIA LOMA» y el banco escribe «ZZ GASOLINERA SUR 0072 OCALA FL», y no puedo asegurar que sea el mismo comercio. Si es la misma compra, toca «Así es».'],
    regla_otro_recibo: [/^No lo registro solo: hay otro recibo que puede ser de esa tienda esperando su cargo, con otro total \(«ZZ GRIFOS MAR», \$950\.00 del \d+ \w+\)\. Si este cargo es de ese recibo, corrige su total en la app; si es este gasto, toca «Así es»\.$/, [-1900079]],
  };
  for (const [n, [texto, otros]] of Object.entries(PREGUNTA)) { const [a, s, asi] = guiones[n], mov = a.resp.movimiento, rec = (a.despues.leer.tarjetas[mov] || {}).rec || {};
    if (rec.accion !== 'gasto' || rec.sin_foto !== true || !(typeof texto === 'string' ? por(rec) === texto : texto.test(por(rec))) || JSON.stringify(rec.datos.otros_recibos) !== JSON.stringify(otros) || REG(s) || !s.despues.ids.includes(mov))
      throw new Error(`guion ${n}: el cargo debía preguntarse con su «Así es», diciendo por qué no entró solo, y la rutina no debía tocarlo: ` + corto([rec, s.resp]));
    if (asi.resp.hecho !== true || asi.resp.texto !== rec.texto || asi.despues.ids.includes(mov)) throw new Error(`guion ${n}: el «Así es» de su tarjeta debía registrarlo con ese gasto: ` + corto(asi.resp)); }
  // dos gastos del mismo monto: el primer toque frena y pide el porqué (como dice la tarjeta), y con él entra el de la tarjeta
  { const [a, s, f, asi] = guiones.regla_porque, mov = a.resp.movimiento, rec = (a.despues.leer.tarjetas[mov] || {}).rec || {};
    if (rec.accion !== 'gasto' || rec.datos.recibo !== -1900083 || por(rec) !== 'No lo registro solo: hay además otro recibo por ese monto al que le falta un dato (complétalo en Operaciones si este cargo es ese). Si es este gasto, toca «Así es» y te pido que escribas por qué.'
        || REG(s) || f.resp.hecho !== false || f.resp.pide_motivo !== true || !f.resp.freno || !f.despues.ids.includes(mov) || asi.resp.hecho !== true || asi.resp.texto !== rec.texto || asi.despues.ids.includes(mov))
      throw new Error('guion regla_porque: con otro gasto del mismo monto, el «Así es» debía pedir el porqué y entrar con él: ' + corto([rec, s.resp, f.resp, asi.resp])); }
  // el CO se dice una vez, y ese (el banco lo nombra, y es una compra) sí entra solo
  { const [a, s] = guiones.regla_co, rec = (a.despues.leer.tarjetas[a.resp.movimiento] || {}).rec || {}, r = (s.resp.registrados || [])[0] || {};
    if (!/ · ZZ Oficina Norte · CO #3 · «Losa de la recepción» · sin foto\.$/.test(rec.porque || '') || !/a la obra ZZ Oficina Norte \(CO #3\)\./.test(rec.texto || '') || r.movimiento_id !== a.resp.movimiento || r.texto !== rec.texto || /CO CO/.test(corto([rec, r])))
      throw new Error('guion regla_co: el CO debía decirse una vez («CO #3») y el cargo entrar solo: ' + corto([rec, s.resp])); }
  // otra tienda en el cargo ya registrado: se pregunta, con los dos nombres
  { const [a, s, u] = guiones.regla_union, av = avisos(a)[0] || {}, bots = av.botones || [];
    if (avisos(a).length !== 1 || !/^El gasto de ZZ FERRETERIA LUNA por \$118\.35 que anotaste en Operaciones el \d+ \w+ \(ZZ Casa Roble\) parece el cargo del \d+ \w+ que ya registraste, pero el gasto dice «ZZ FERRETERIA LUNA» y el banco escribe «ZZ MADERAS SOL 0074 OCALA FL», y no puedo asegurar que sea el mismo comercio\. ¿Es la misma compra\?$/.test(av.texto || '')
        || JSON.stringify(bots.map(b => [b.boton, b.op])) !== '[["Sí, es este",{"une":true}],["Son dos compras",{"no":true}]]' || REG(s) || avisos(s).length !== 1 || u.resp.hecho !== true || u.resp.que !== 'une' || avisos(u).length)
      throw new Error('guion regla_union: con otro comercio en el banco no debía unirse solo, sino preguntarse arriba con los dos nombres: ' + corto([av, s.resp, u.resp])); }
  // un recibo con su foto por ese monto ya en el libro: sin botones, y «Casar otra vez» lo casa
  { const [a, s, k] = guiones.regla_en_libro, mov = a.resp.movimiento, rec = (a.despues.leer.tarjetas[mov] || {}).rec || {}, f = (a.despues.nuevas || []).find(x => x.movimiento_id === mov) || {};
    if (rec.accion || rec.elige || rec.pill !== 'Antes, su recibo' || f.motivo !== 'ticket_en_bandeja' || REG(s) || Number(k.resp.casados) !== 1 || k.resp.completo !== true || k.despues.ids.includes(mov)
        || !/^Hay un recibo con su foto por este mismo monto \(\$207\.15, del \d+ \w+, ZZ Oficina Norte\) que ya está en el libro y espera su cargo: puede ser este\. Toca «Casar otra vez», arriba: si es de este cargo, queda casado; si puede ser de varios, te pregunto de cuál\. Después te pregunto por el gasto sin foto que anotaste en Operaciones por ese mismo monto\.$/.test(rec.aviso || ''))
      throw new Error('guion regla_en_libro: la tarjeta debía mandar a «Casar otra vez», sin botones, y casarlo: ' + corto([rec, f.motivo, k.resp])); }
  // deshacer con un recibo con su foto en el libro: se queda casado con él (el suyo, o el de otra compra); anulado, vuelve
  { const [a, d, n] = guiones.regla_foto, [, d2] = guiones.regla_otra_foto, mov = a.resp.movimiento;
    if (!a.resp.hecho || d.resp.deshecho !== true || d.resp.estado !== 'casado' || (d.resp.banco || {}).clase !== 'recibo' || d.resp.banco.referencia !== '-1900075' || d.despues.ids.includes(mov) || !n.despues.ids.includes(mov))
      throw new Error('guion regla_foto: deshecho, el cargo debía quedar casado con el recibo de su gasto; y anulado ese recibo, volver a la Bandeja: ' + corto([d.resp, n.despues.ids]));
    if (d2.resp.deshecho !== true || d2.resp.estado !== 'casado' || (d2.resp.banco || {}).referencia !== '-1900076') throw new Error('guion regla_otra_foto: deshecho, el cargo debía quedar casado con el otro recibo de ese monto: ' + corto(d2.resp)); }
  // volvió sin que Edgar deshiciera nada: la tarjeta no se lo achaca, aunque la base marque que hubo un registro deshecho
  { const [a, s] = guiones.regla_volvio, t = a.despues.leer.tarjetas[a.resp.movimiento] || {}, rec = t.rec || {};
    if (t.deshecho !== true || rec.deshecha || rec.pill !== '¿Es este?' || !/^Este cargo ya estuvo en el libro y volvió a la Bandeja \(el recibo con que estaba se anuló o cambió\)\. /.test(rec.aviso || '') || (rec.elige || []).length !== 1 || REG(s))
      throw new Error('guion regla_volvio: el cargo cuyo recibo se anuló debía volver sin decir «lo deshiciste», con su botón: ' + corto([t, s.resp])); }
}
// (23-dic, revisión) LA CASILLA de «que entre solo el cargo que cuadra con un gasto de Operaciones sin foto» (bandeja_config.solo_sin_foto;
// fn_bandeja_config({solo_sin_foto})). Dos guiones, con los pasos EN EL ORDEN EN QUE LA PANTALLA LLAMA (después de guardar la casilla
// lee la Bandeja entera, y antes de leer corre la rutina). En cada uno hay un gasto sin foto con su cargo pendiente, sin dudas (como
// «sinfoto»), POR MÁS QUE EL TOPE de «hasta cuánto cada cargo» (el tope de la semilla es $500), y otro gasto cuyo cargo ya estaba
// registrado a mano (como «enbanco»). «inicio» devuelve los dos cargos.
//   · casilla: con «entra solo» encendido. La casilla se APAGA (la base devuelve la llave): la rutina ya no registra ni une; la tarjeta
//     del cargo lo dice y el otro gasto pasa a preguntarse en su aviso, con un toque. Se ENCIENDE: la rutina registra el cargo con la
//     obra y la cuenta del gasto —aunque pasa del tope— y une el otro sin mover el libro;
//   · casilla_apagada: con «entra solo» APAGADO desde antes (la casilla, encendida, no hace nada: nada entra solo). Se apaga y se
//     enciende la casilla (la base devuelve cómo quedó, y «entra solo» sigue apagado: la rutina no hace nada), y al encender «entra
//     solo» la rutina registra el cargo y une el otro gasto.
const CAS_CFG = (paso, p) => `perform pg_temp.paso('${paso}', $q$select fn_bandeja_config('${JSON.stringify(p)}')$q$);`;
const CAS_SIEMBRA = (n, a, b) => `
  ${SF_ANOTA(SF_RECIBO(-(1900060 + n), 'oficina-nch-7xq2', a, 'ZZ TEJAS VALLE', 'Tejas para el alero', 2, null))}
  perform pg_temp.llega('cs${n}', 2, -${a}, 'ZZ TEJAS VALLE 00${60 + n} OCALA FL');
  perform pg_temp.llega('cs${n + 1}', 2, -${b}, 'ZZ CLAVOS SUR 00${61 + n} OCALA FL');
  ${EB_A_MANO(`cs${n + 1}`, 'casa-perez-k3m9')}
  ${SF_ANOTA(SF_RECIBO(-(1900061 + n), 'casa-perez-k3m9', b, 'ZZ CLAVOS SUR', 'Clavos y grapas', 3, null))}`;
const CAS_INICIO = n => `perform pg_temp.paso('inicio', format('select jsonb_build_object(''cargo'', %L, ''registrado'', %L)', pg_temp.mov('cs${n}'), pg_temp.mov('cs${n + 1}')));`;
guiones.casilla = guion('casilla', `${CAS_SIEMBRA(1, '612.40', '53.75')}
  ${CAS_INICIO(1)}
  ${CAS_CFG('apaga', { solo_sin_foto: false })}
  perform ${SF_RUTINA};
  ${CAS_CFG('enciende', { solo_sin_foto: true })}
  perform ${SF_RUTINA};`, true);
guiones.casilla_apagada = guion('casilla_apagada', `${CAS_SIEMBRA(3, '648.15', '47.60')}
  r := pg_temp.pedir($q$select fn_bandeja_config('{"solo":false}')$q$, 'dueno');
  if r->>'solo' is distinct from 'false' or r ? 'solo_sin_foto' then raise exception 'f19-capturar: «entra solo» no se apagó, o la base devolvió la casilla sin pedírsela: %', r; end if;
  ${CAS_INICIO(3)}
  ${CAS_CFG('apaga', { solo_sin_foto: false })}
  perform ${SF_RUTINA};
  ${CAS_CFG('enciende', { solo_sin_foto: true })}
  perform ${SF_RUTINA};
  ${CAS_CFG('todo', { solo: true })}
  perform ${SF_RUTINA};`, true);
{
  const corto = x => JSON.stringify(x).slice(0, 900), cfg = p => p.despues.leer.config || LEER0.config, avisos = p => ((p.despues.leer.en_banco || LEER0.en_banco || {}).avisos) || [];
  const tj = (p, id) => (p.despues.leer.tarjetas || {})[id] || {}, solos = p => p.despues.leer.solos || LEER0.solos || [];
  const APAGADO = / No entró solo porque lo de «entra solo» está apagado\.$/, TOPE = Number(LEER0.config.solo_tope);
  if (LEER0.config.solo !== true || LEER0.config.solo_sin_foto !== true || !(TOPE > 0)) throw new Error('la casilla: de fábrica, la Bandeja debía leerse con «entra solo» y su casilla encendidos, y con su tope: ' + corto(LEER0.config));
  // lo que la rutina deja cuando por fin registra el cargo y une el otro gasto (lo mismo en los dos guiones)
  const entra = (nombre, s, mov, reg, recibo, monto) => { const r = (s.resp.registrados || [])[0], u = (s.resp.unidos || [])[0], filas = solos(s);
    if ((s.resp.registrados || []).length !== 1 || r.sin_foto !== true || r.movimiento_id !== mov || !(Math.abs(Number(r.monto)) > TOPE) || Math.abs(Number(r.monto)) !== monto || !/a la obra ZZ Oficina Norte\./.test(r.texto || '')
        || (s.resp.unidos || []).length !== 1 || u.movimiento_id !== reg || u.recibo !== recibo || (s.resp.fallidas || []).length || s.despues.ids.includes(mov) || avisos(s).length
        || filas.length !== 2 || !filas.some(x => x.hecho_id === r.hecho_id && !x.union) || !filas.some(x => x.union && x.union.recibo === recibo && !x.hecho_id))
      throw new Error(`guion ${nombre}: con «entra solo» y la casilla encendidos, la rutina debía registrar sola el cargo —aunque pasa del tope de $${TOPE}— con la obra del gasto, y unir el otro gasto sin mover el libro: ` + corto([s.resp, filas])); };
  // casilla
  { const [a, ap, s1, en, s2] = guiones.casilla, { cargo, registrado } = a.resp, t0 = tj(a, cargo), t1 = tj(ap, cargo), av = avisos(ap)[0], bots = (av && av.botones) || [];
    if (!t0.rec || t0.rec.accion !== 'gasto' || t0.rec.sin_foto !== true || t0.rec.datos.exacto !== true || t0.rec.datos.recibo !== -1900061 || /No (lo registro|entró) solo/.test(t0.rec.porque || '') || avisos(a).length || a.despues.ids.includes(registrado) || cfg(a).solo_sin_foto !== true)
      throw new Error('guion casilla: al principio, la tarjeta del cargo debía recomendar su gasto de Operaciones sin ninguna pega, y del otro gasto no decirse nada todavía: ' + corto([t0, avisos(a)]));
    if (JSON.stringify(Object.keys(ap.resp).sort()) !== '["dimelo","solo","solo_sin_foto","solo_tope"]' || ap.resp.solo_sin_foto !== false || ap.resp.solo !== true || cfg(ap).solo_sin_foto !== false || cfg(ap).solo !== true
        || !APAGADO.test(t1.rec.porque || '') || avisos(ap).length !== 1 || av.recibo !== -1900062 || av.por !== 'apagado' || JSON.stringify(bots.map(b => b.boton)) !== '["Sí, es este","Son dos compras"]')
      throw new Error('guion casilla: apagada la casilla, la base debía devolverla apagada; la tarjeta, decir que no entró solo porque está apagado, y el otro gasto, preguntarse con «Sí, es este» y «Son dos compras»: ' + corto([ap.resp, t1.rec, av]));
    if (s1.resp.encendido !== true || (s1.resp.registrados || []).length || (s1.resp.unidos || []).length || !s1.despues.ids.includes(cargo) || avisos(s1).length !== 1)
      throw new Error('guion casilla: con la casilla apagada la rutina no debía registrar ese cargo ni unir el otro gasto: ' + corto(s1.resp));
    if (en.resp.solo_sin_foto !== true || en.resp.solo !== true || cfg(en).solo_sin_foto !== true || APAGADO.test(tj(en, cargo).rec.porque || '') || avisos(en).length)
      throw new Error('guion casilla: encendida otra vez, la base debía devolverla encendida y todo quedar como al principio: ' + corto([en.resp, tj(en, cargo).rec]));
    entra('casilla', s2, cargo, registrado, -1900062, 612.4); }
  // casilla_apagada
  { const [a, ap, s1, en, s2, td, s3] = guiones.casilla_apagada, { cargo, registrado } = a.resp, t0 = tj(a, cargo), av = avisos(a)[0];
    if (cfg(a).solo !== false || cfg(a).solo_sin_foto !== true || !t0.rec || t0.rec.sin_foto !== true || !APAGADO.test(t0.rec.porque || '') || avisos(a).length !== 1 || av.recibo !== -1900064 || av.por !== 'apagado')
      throw new Error('guion casilla_apagada: con «entra solo» apagado y la casilla encendida, la tarjeta debía decir que no entró solo porque está apagado, y el otro gasto preguntarse: ' + corto([cfg(a), t0.rec, av]));
    if (ap.resp.solo !== false || ap.resp.solo_sin_foto !== false || cfg(ap).solo_sin_foto !== false || en.resp.solo !== false || en.resp.solo_sin_foto !== true || cfg(en).solo !== false || cfg(en).solo_sin_foto !== true)
      throw new Error('guion casilla_apagada: la base debía devolver la casilla como quedó, y «entra solo» apagado: ' + corto([ap.resp, en.resp]));
    for (const s of [s1, s2]) if (s.resp.encendido !== false || (s.resp.registrados || []).length || (s.resp.unidos || []).length || !s.despues.ids.includes(cargo))
      throw new Error('guion casilla_apagada: con «entra solo» apagado la rutina no debía registrar ni unir nada, esté como esté la casilla: ' + corto(s.resp));
    if (td.resp.solo !== true || 'solo_sin_foto' in td.resp || cfg(td).solo !== true || cfg(td).solo_sin_foto !== true || APAGADO.test(tj(td, cargo).rec.porque || ''))
      throw new Error('guion casilla_apagada: encendido «entra solo», la base debía devolverlo encendido (sin la casilla: no se le pidió) y la tarjeta dejar de decir que está apagado: ' + corto([td.resp, tj(td, cargo).rec]));
    entra('casilla_apagada', s3, cargo, registrado, -1900064, 648.15); }
}
console.log(`  ${Object.keys(guiones).length} guiones: ${Object.entries(guiones).map(([k, v]) => `${k} (${v.length})`).join(', ')}`);

// (cuarta vuelta) LO QUE SE REGISTRA POR EL CAMINO DE ANTES dentro de «Más opciones» («Otra cosa… → clasificarlo a una cuenta»: la
// puerta de siempre del banco) y la Bandeja ANOTA después (fn_bandeja_anotar con {fuente: "mas"}: no toca el libro): queda en «Lo que
// contestaste estos días», con su texto llano, y se puede deshacer
const masViejo = (() => {
  const [cl, sinRastro, an, l, q, des] = pedir([
    { sql: `select fn_banco_clasificar('${ids.kl1}', '[{"cuenta": "6500"}]'::jsonb, null)` },
    { quien: 'editor', sql: `select to_jsonb((select count(*) from bandeja_hechos h where h.movimiento_id = '${ids.kl1}'))` },
    { sql: `select fn_bandeja_anotar('${ids.kl1}', ${j({ fuente: 'mas' })})` }, LEER, IDS,
    { sql: `select fn_bandeja_deshacer((select h.id from bandeja_hechos h where h.movimiento_id = '${ids.kl1}' and h.deshecho_el is null), 'no era eso')` }]);
  sano(cl, 'el camino de antes: clasificar'); sano(an, 'el camino de antes: anotar'); sano(des, 'el camino de antes: deshacer');
  if (Number(sinRastro) !== 0 || an.hecho !== true || an.recordado || !/^Es un gasto de «Oficina y software»: \$45\.00\.$/.test(an.texto || '') || !(l.recientes || []).some(h => h.hecho_id === an.hecho_id) || q.includes(ids.kl1) || des.deshecho !== true)
    throw new Error('el camino de antes: clasificar no debía dejar rastro en la Bandeja, y anotarlo sí (en llano, y con su «Deshacer»): ' + JSON.stringify([sinRastro, an, des]).slice(0, 500));
  return { movimiento: ids.kl1, clasificar: cl, anotar: an, despues: { ids: q, leer: resto(l) } };
})();
console.log('  el camino de antes («Otra cosa…»), anotado por la Bandeja');

// LA CADENA de lo que entra solo (una sola transacción: cada paso ve lo del anterior)
const cadena = (() => {
  const PASOS = [
    ['grupo_solo', () => grupo('C:NETFLIX', 'personal', {}, { movimientos: movsDe('C:NETFLIX'), recordar: true, solo: true })],
    ['llega', () => ({ sql: `select pg_temp.llega('nf3', 1, -15.49, 'NETFLIX.COM')`, quien: 'editor' })],
    ['entra_solo', () => ({ sql: `select fn_bandeja_solo(${j({ corrio: 'pantalla' })})` })],
    ['deshacer', null],
    // (tercera vuelta) deshacer lo que entró solo APAGA la regla (lo hace la base): el cargo que llega después espera
    ['llega2', () => ({ sql: `select pg_temp.llega('nf4', 1, -15.49, 'NETFLIX.COM')`, quien: 'editor' })],
    ['no_entra', () => ({ sql: `select fn_bandeja_solo(${j({ corrio: 'pantalla' })})` })],
    ['apagar', () => ({ sql: `select fn_bandeja_config(${j({ solo: false })})` })],
    ['olvidar', () => ({ sql: `select fn_bandeja_memoria(${j({ clave: 'C:NETFLIX', activa: false })})` })]];
  // (el paso «deshacer» necesita el registro que dejó «entra_solo»: se saca dentro de la misma transacción)
  const DESHACER = { sql: `select fn_bandeja_deshacer((select h.id from bandeja_hechos h where h.solo and h.deshecho_el is null order by h.el desc limit 1), 'no era mío: fue una compra de la oficina')` };
  const ordenes = [];
  for (const [, f] of PASOS) ordenes.push(f ? f() : DESHACER, LEER, FILAS);
  const out = pedir(ordenes), pasos = [];
  PASOS.forEach(([paso], i) => {
    const resp = sano(out[i * 3], 'cadena ' + paso);
    pasos.push({ paso, resp, despues: { filas: sano(out[i * 3 + 2], paso), leer: resto(out[i * 3 + 1]) } });
  });
  const de = p => pasos.find(x => x.paso === p);
  if (Number(de('grupo_solo').resp.hechos) !== 2 || !(de('grupo_solo').resp.recordado || {}).solo) throw new Error('cadena: el grupo de Netflix no entró con «que lo siguiente entre solo»');
  if ((de('entra_solo').resp.registrados || []).length !== 1) throw new Error('cadena: el cargo que llegó no entró solo: ' + JSON.stringify(de('entra_solo').resp));
  if (de('deshacer').resp.deshecho !== true || de('deshacer').resp.solo_apagado !== 'NETFLIX') throw new Error('cadena: no se deshizo, o no apagó «entra solo» de Netflix: ' + JSON.stringify(de('deshacer').resp));
  if ((de('no_entra').resp.registrados || []).length || de('no_entra').despues.filas.length !== de('deshacer').despues.filas.length + 1) throw new Error('cadena: el cargo que llegó después de deshacer debía esperar: ' + JSON.stringify(de('no_entra').resp));
  return pasos;
})();
console.log(`  la cadena de lo que entra solo: ${cadena.length} pasos`);

// «DÍMELO»: lo que la base guarda para cada respuesta de la IA (la respuesta va escrita, como la del simulador)
const U = { input: 2400, output: 180, cache_creacion: 0, cache_lectura: 1900 };
// (como la función de borde: lo que guarda lleva lo que se le enseñó a la IA de ese movimiento —el contexto de verdad—, que es con lo
// que la base comprueba una opción del banco)
const guardarSql = (mov, frase, respuesta) => `select fn_bandeja_dimelo_guardar('${mov}', '${DUENO}', ${dolar(frase)}, false,
  (select jsonb_build_object('movimiento', k->'movimiento', 'lo_que_dice_edgar', k->'frase') from (select fn_bandeja_dimelo_contexto('${mov}', '${DUENO}', ${dolar(frase)}) as k) z),
  '{}'::jsonb, ${j(respuesta)}, 'claude-opus-5-5', 'medium', 'f19-capturar', ${j(U)})`;
const guardar = (mov, frase, respuesta) => ({ quien: 'editor', sql: guardarSql(mov, frase, respuesta) });
const dimelo = {};
{
  // (a) el efectivo del cajero es el adelanto de una obra: se aprueba
  const frase = 'es un adelanto en efectivo de la casa del roble', ia = { accion: 'anticipo', proyecto_id: 'casa-perez-k3m9', recordar: false, explicacion: 'Un adelanto en efectivo del cliente de ZZ Casa Roble, todavía sin factura.' };
  const [g, l1, a, l2, q] = pedir([guardar(ids.at1, frase, ia), LEER,
    { sql: `select fn_bandeja_aprobar((select id from bandeja_dimelo where movimiento_id = '${ids.at1}' and estado = 'pendiente'), ${j({ recordar: false })})` }, LEER, IDS]);
  if (sano(g, 'dimelo anticipo').estado !== 'pendiente' || sano(a, 'aprobar').hecho !== true) throw new Error('dimelo: el anticipo no quedó pendiente o no se aprobó: ' + JSON.stringify([g, a]).slice(0, 400));
  dimelo.anticipo = { movimiento: ids.at1, frase, ia, guardado: g, leer_pendiente: resto(l1), aprobar: { resp: a, despues: { ids: q, leer: resto(l2) } } };
}
{
  // (b) el Zelle a una persona es el pago a un subcontratista de una obra: «No, es otra cosa»
  const frase = 'es el pago al que puso el tile en la oficina', ia = { accion: 'contratista', proyecto_id: 'oficina-nch-7xq2', recordar: true, explicacion: 'El pago a un subcontratista por la obra ZZ Oficina Norte.' };
  // (y, rechazada —desde otra pestaña, por ejemplo—, su «Así es» ya no vale: la base lo dice con su regla, MX008)
  const [g, r, tarde] = pedir([guardar(ids.zp1, frase, ia), { sql: `select fn_bandeja_rechazar((select id from bandeja_dimelo where movimiento_id = '${ids.zp1}' and estado = 'pendiente'), null)` },
    { sql: `select fn_bandeja_aprobar((select id from bandeja_dimelo where movimiento_id = '${ids.zp1}' order by creado_el desc limit 1), '{}'::jsonb)` }]);
  if (sano(g, 'dimelo contratista').estado !== 'pendiente') throw new Error('dimelo: el pago al subcontratista no quedó pendiente');
  if (!tarde || tarde.ERROR !== 'MX008') throw new Error('dimelo: aprobar una propuesta ya rechazada debía dar MX008: ' + JSON.stringify(tarde));
  dimelo.contratista = { movimiento: ids.zp1, frase, ia, guardado: g, rechazar: sano(r, 'rechazar'), aprobar_tarde: tarde };
}
{
  // (c) la IA no lo encuentra: dice qué le falta
  const frase = 'creo que es de una obra pero no me acuerdo', ia = { accion: 'falta', falta: 'No sé de qué obra es: dime el nombre de la obra o del cliente que lo depositó.', explicacion: '' };
  const [g] = pedir([guardar(ids.dp1, frase, ia)]);
  if (sano(g, 'dimelo falta').estado !== 'sin_propuesta') throw new Error('dimelo: «falta» debía quedar sin propuesta');
  dimelo.falta = { movimiento: ids.dp1, frase, ia, guardado: g };
}
{
  // (d) la IA contesta algo que la base no deja pasar (un sueldo a la cuenta de la nómina): la base lo frena
  const frase = 'ponlo como sueldo', ia = { accion: 'gasto', cuenta: '6000', explicacion: 'Sueldos.' };
  const [g] = pedir([guardar(ids.zp1, frase, ia)]);
  if (sano(g, 'dimelo frenado').estado !== 'sin_propuesta') throw new Error('dimelo: una cuenta prohibida debía quedar sin propuesta: ' + JSON.stringify(g));
  dimelo.frenada = { movimiento: ids.zp1, frase, ia, guardado: g };
}
{
  // (e) el tope del mes gastado: ni un token (lo dice el contexto, antes de llamar a la IA; la función de borde lo devuelve tal cual)
  const [, k] = pedir([{ quien: 'editor', sql: `update contador_config set tope_mes_centavos = 0 where id = 1 returning to_jsonb(tope_mes_centavos)` },
    { quien: 'editor', sql: `select fn_bandeja_dimelo_contexto('${ids.at1}', '${DUENO}', 'da igual lo que diga')` }]);
  if (sano(k, 'dimelo bloqueado').bloqueado !== true) throw new Error('dimelo: con el tope gastado el contexto debía decir «bloqueado»: ' + JSON.stringify(k).slice(0, 300));
  dimelo.bloqueado = { movimiento: ids.at1, contexto: { bloqueado: true, motivo: k.motivo, tope: k.tope } };
}
{
  // (f) EL FRENO DEL BANCO TAMBIÉN POR EL «DÍMELO»: la frase de Edgar no es un motivo. La IA entiende «entre mis cuentas» en algo que
  // el banco no reconoce como traspaso: «Así es» frena y dice por qué; con su porqué escrito DESPUÉS de leerlo (su huella), entra
  const frase = 'lo pasé a la cuenta de la reserva de impuestos', ia = { accion: 'traspaso', cuenta_destino: '1030', recordar: false, explicacion: 'Dinero que pasaste del banco operativo a la reserva de impuestos.' };
  const pasos = guion('dimelo_freno', `
    r := pg_temp.paso('guardar', ${dolar(guardarSql(ids.tr1, frase, ia))}, 'editor');
    r2 := pg_temp.paso('aprobar_freno', format($q$select fn_bandeja_aprobar(%L, '{}'::jsonb)$q$, r->>'dimelo_id'));
    perform pg_temp.paso('aprobar_visto', format($q$select fn_bandeja_aprobar(%L, %L)$q$, r->>'dimelo_id',
              jsonb_build_object('motivo', 'es el apartado de los impuestos del trimestre', 'visto', r2->>'freno')));`);
  const [g, fr, ap] = pasos;
  if (g.resp.estado !== 'pendiente' || g.resp.accion !== 'traspaso') throw new Error('dimelo: el traspaso no quedó pendiente: ' + JSON.stringify(g.resp).slice(0, 300));
  if (fr.resp.hecho !== false || !fr.resp.freno || fr.resp.pide_motivo !== true || ap.resp.hecho !== true) throw new Error('dimelo: el «Así es» debía frenar y, con su porqué leído, entrar: ' + JSON.stringify([fr.resp, ap.resp]).slice(0, 500));
  dimelo.traspaso = { movimiento: ids.tr1, frase, ia, guardado: g.resp, aprobar_freno: fr.resp, aprobar: { resp: ap.resp, despues: ap.despues } };
}
{
  // (g) (tercera vuelta) un comercio cuyo nombre es una sola palabra larguísima: lo que entendió el «Dímelo» lleva ese nombre en
  // sus casillas («Recordarlo: lo próximo de …»), y la tarjeta tiene que caber igual
  const frase = 'son cables y conectores para el taller', ia = { accion: 'gasto', cuenta: '6400', recordar: true, explicacion: 'Una compra a una distribuidora de material eléctrico menor.' };
  const [g] = pedir([guardar(ids.lg1, frase, ia)]);
  if (sano(g, 'dimelo larga').estado !== 'pendiente' || !/^[A-Z]{40,}$/.test(leer.tarjetas[ids.lg1].nombre || '')) throw new Error('dimelo: el comercio de nombre largo debía quedar con su propuesta pendiente: ' + JSON.stringify([g, leer.tarjetas[ids.lg1]]).slice(0, 300));
  dimelo.larga = { movimiento: ids.lg1, frase, ia, guardado: g };
}
{
  // (h) (sexta vuelta, 6b) LA LÍNEA DE CRÉDITO EN LA PANTALLA. En un guion (una transacción que se deshace): se da de alta una línea
  // de crédito de un prestamista inventado («ZZ Banco», que no es de la lista de marcas: lo demás de la semilla no cambia) y llegan
  // dos pagos suyos y un desembolso. La tarjeta del pago dice que es de la línea (`linea`), que no se recuerda (`no_recordar`) y pide
  // sus intereses; los dos pagos NO forman un grupo; el primero se registra con «Así es» y sus intereses; y el segundo por el
  // «Dímelo»: lo que la base guarda dice qué pide (los intereses), también cuando la Bandeja se lee otra vez, y se aprueba con ellos
  const frase = 'es el pago de la linea de credito', ia = { accion: 'prestamo', prestamista: 'ZZ Banco', recordar: true, explicacion: 'Dices que es el pago de la línea de crédito.' };
  const guardarFmt = `select fn_bandeja_dimelo_guardar(%1$L, '${DUENO}', ${dolar(frase)}, false,
    (select jsonb_build_object('movimiento', k->'movimiento', 'lo_que_dice_edgar', k->'frase') from (select fn_bandeja_dimelo_contexto(%1$L, '${DUENO}', ${dolar(frase)}) as k) z),
    '{}'::jsonb, ${j(ia)}, 'claude-opus-5-5', 'medium', 'f19-capturar', ${j(U)})`;
  guiones.linea = guion('linea', `
    perform fn_bandeja_linea('{"nombre": "ZZ Banco", "descriptor": "\\\\mZZBANCO LINEA\\\\M"}');
    perform pg_temp.llega('ln1', 2, -1000.00, 'ACH ZZBANCO LINEA PAGO ZZ31');
    perform pg_temp.llega('ln2', 1, -500.00, 'ACH ZZBANCO LINEA PAGO ZZ32');
    perform pg_temp.llega('ln3', 1, 3000.00, 'ACH ZZBANCO LINEA ADVANCE ZZ33');
    perform pg_temp.paso('inicio', 'select null::jsonb');
    r := pg_temp.pedir(format('select fn_bandeja_recomendar(%L)', pg_temp.mov('ln1')), 'dueno');
    perform pg_temp.paso('hacer', format($q$select fn_bandeja_hacer(%L, 'prestamo', %L::jsonb, '{"fuente":"recomendacion"}')$q$, pg_temp.mov('ln1'),
              (r->'datos') || '{"campos":{"p_interes":"61.37"}}'::jsonb));
    r := pg_temp.paso('guardar', format(${dolar(guardarFmt)}, pg_temp.mov('ln2')), 'editor');
    perform pg_temp.paso('aprobar', format($q$select fn_bandeja_aprobar(%L, '{"campos":{"p_interes":"12.50"}}'::jsonb)$q$, r->>'dimelo_id'));`, true);
  const [a, h, g, ap] = guiones.linea, nuevas = a.despues.nuevas || [], de = n => nuevas.find(x => Number(x.monto) === n);
  const p1 = de(-1000), p2 = de(-500), ds = de(3000), t1 = p1 && a.despues.leer.tarjetas[p1.movimiento_id], td = ds && a.despues.leer.tarjetas[ds.movimiento_id];
  if (!p1 || !p2 || !ds || !t1 || t1.linea !== true || t1.no_recordar !== true || t1.sabe !== 'prestamista' || !t1.rec || t1.rec.accion !== 'prestamo'
      || JSON.stringify(t1.rec.pide) !== '["p_interes"]' || !/^Es un pago a tu línea de crédito de ZZ Banco: \$1,000\.00\. Pon abajo cuánto de este pago fueron intereses/.test(t1.rec.texto || ''))
    throw new Error('guion linea: el pago de la línea debía decirse de la línea (linea, no_recordar), recomendarse y pedir sus intereses: ' + JSON.stringify(t1).slice(0, 600));
  if ((a.despues.leer.grupos || LEER0.grupos || []).some(x => (x.movimientos || []).some(id => id === p1.movimiento_id || id === p2.movimiento_id)))
    throw new Error('guion linea: los dos pagos de la línea no debían formar un grupo: ' + JSON.stringify(a.despues.leer.grupos).slice(0, 500));
  if (!td || td.linea !== true || !td.rec || td.rec.accion !== 'prestamo' || !/^Es dinero de tu línea de crédito de ZZ Banco: \$3,000\.00/.test(td.rec.texto || ''))
    throw new Error('guion linea: el desembolso debía recomendarse como dinero de la línea: ' + JSON.stringify(td).slice(0, 400));
  if (h.resp.hecho !== true || h.resp.texto !== 'Es un pago a tu línea de crédito de ZZ Banco: $1,000.00 ($938.63 bajan lo que debes en la línea y $61.37 son intereses).' || h.resp.recordado)
    throw new Error('guion linea: el pago con sus intereses debía registrarse, y sin recordar nada: ' + JSON.stringify(h.resp).slice(0, 400));
  const dg = g.despues.leer.tarjetas[p2.movimiento_id].dimelo;
  if (g.resp.estado !== 'pendiente' || g.resp.accion !== 'prestamo' || JSON.stringify(g.resp.pide) !== '["p_interes"]' || !dg || JSON.stringify(dg.pide) !== '["p_interes"]')
    throw new Error('guion linea: lo que entendió el «Dímelo» del pago de la línea debía quedar pendiente diciendo qué pide, también al leer otra vez: ' + JSON.stringify([g.resp, dg]).slice(0, 600));
  if (ap.resp.hecho !== true || !/\$487\.50 bajan lo que debes en la línea y \$12\.50 son intereses/.test(ap.resp.texto || ''))
    throw new Error('guion linea: aprobada con sus intereses debía registrarse: ' + JSON.stringify(ap.resp).slice(0, 400));
  dimelo.linea = { movimiento: p2.movimiento_id, frase, ia, guardado: g.resp, aprobar: { resp: ap.resp, despues: ap.despues } };
}
console.log(`  «Dímelo»: ${Object.keys(dimelo).length} casos`);

// (23-dic, C-F45) «ES MÍO, NO DE LA EMPRESA» EN UN DEPÓSITO. Cuatro guiones, cada uno en una transacción que se deshace; «inicio»
// devuelve los movimientos que llegaron. Lo que cada paso manda queda en `cf45.hacer` (pantalla.js comprueba que la pantalla manda eso):
//   · cf45: llegan dos Zelle de una persona y un depósito con nombre de empresa. El primero se registra desde la lista, «Es mío, no
//     de la empresa», con su línea y «Recordarlo»: entra en UNA llamada (el banco solo suponía una parte de una factura mayor). El
//     segundo sale recomendado de memoria como suyo, sin pedir porqué, y entra con un toque;
//   · cf45_exacto: lo de esa persona ya está recordado como suyo, y llega un depósito para el que hay una factura por ese monto exacto
//     fechada DESPUÉS: la tarjeta avisa en vez de proponer; «mío» con su línea frena (el «Ojo» con la factura); leído y con su porqué, entra;
//   · cf45_dimelo: el «Dímelo» que no se pudo dejar listo (la IA pregunta si la casa es suya o de la empresa): la base da las tres
//     respuestas que la tarjeta enseña como botones, también al leer la Bandeja otra vez; elegida «mío», se registra por la lista;
//   · cf45_dev: «La devolución de algo mío», como la manda la pantalla de hoy (con su tipo): sigue como antes, en dos pasos (la
//     puerta frena porque hay facturas mayores por cobrar, y con el porqué leído entra), con su texto de devolución;
//   · cf45_antes: LO QUE MANDA LA PANTALLA DE ANTES (la publicada sin este cambio) con la base de hoy: «personal» sin tipo desde la
//     lista (la devolución, con sus dos pasos: freno y porqué) y, lo siguiente de esa persona, la recomendación de memoria con un toque.
const CF45 = { linea: 'la renta de una propiedad mía', porque: 'esa factura es de otro cliente: esto es mío', frase: 'es la renta de una casa', antes: 'es dinero mío', dev: 'me devolvieron un cargo personal' };
const cf45 = (() => {
  const T8 = n => `Es tuyo, no de la empresa: $${n} que entran y bajan lo que llevas retirado (no es una venta ni un ingreso del negocio).`;
  const corto = x => JSON.stringify(x).slice(0, 900), tj = (p, id) => (p.despues.leer.tarjetas || {})[id] || {};
  // (`op`: un objeto, o —texto— la expresión SQL que lo arma con la huella del freno que acaba de contestar la base)
  const hacerSql = (clave, datos, op) => `format($q$select fn_bandeja_hacer(%L, 'personal', '${JSON.stringify(datos)}', %L)$q$, pg_temp.mov('${clave}'), ${typeof op === 'string' ? op : `'${JSON.stringify(op)}'`})`;
  const MAS = { fuente: 'mas', motivo: CF45.linea, recordar: true }, REC = { fuente: 'recomendacion' }, MIO = { tipo: 'mio' }, MIO_REC = { tipo: 'mio', cuenta: '3200' };
  // la lista: el grupo «Es mío» después de «Cobro de obra», con sus dos opciones, su tipo y su pista
  const cats = leer.categorias || [], gi = cats.findIndex(g => g.clave === 'mio'), gm = cats[gi] || {}, subs = gm.sub || [];
  if (gi < 1 || cats[gi - 1].clave !== 'cobro' || gm.nombre !== 'Es mío' || gm.lado !== 'ingreso' || subs.map(x => `${x.clave}:${x.accion}:${x.tipo}`).join() !== 'mio:personal:mio,devolucion_mia:personal:devolucion'
      || subs.some(x => !x.pista) || cats.some(g => g.clave !== 'mio' && (g.sub || []).some(x => x.clave === 'devolucion_mia')))
    throw new Error('C-F45: la lista debía traer el grupo «Es mío» después de «Cobro de obra», con sus dos opciones (tipo y pista): ' + corto(cats.map(g => [g.clave, (g.sub || []).map(x => x.clave)])));
  // -- cf45
  guiones.cf45 = guion('cf45', `
    perform pg_temp.llega('mi1', 3, 431.20, 'Zelle payment from ZZ INQUILINO ONCE 45000000001');
    perform pg_temp.llega('mi2', 1, 433.20, 'Zelle payment from ZZ INQUILINO ONCE 45000000002');
    perform pg_temp.llega('mi3', 2, 91.20, 'ZZ CASA VERDE ACH CREDIT 45000003');
    perform pg_temp.paso('inicio', format('select jsonb_build_object(''mi1'', %L, ''mi2'', %L, ''mi3'', %L)', pg_temp.mov('mi1'), pg_temp.mov('mi2'), pg_temp.mov('mi3')));
    perform pg_temp.paso('mio', ${hacerSql('mi1', MIO, MAS)});
    perform pg_temp.paso('asi', ${hacerSql('mi2', MIO_REC, REC)});`, true);
  const hacer = {};
  { const [a, m, s] = guiones.cf45, { mi1, mi2, mi3 } = a.resp, t1 = tj(a, mi1), t3 = tj(a, mi3), r2 = tj(m, mi2).rec || {};
    if (t1.clase !== 'zelle_de' || t1.nombre !== 'ZZ Inquilino Once' || (t1.rec && t1.rec.accion) || t3.clase !== 'deposito' || !t3.clave || (tj(a, mi2).rec || {}).accion)
      throw new Error('guion cf45: al principio, dos Zelle de una persona (sin recomendación) y un depósito con nombre de empresa: ' + corto([t1, tj(a, mi2), t3]));
    if (m.resp.hecho !== true || m.resp.texto !== T8('431.20') || (m.resp.recordado || {}).texto !== 'ZZ Inquilino Once → lo que te manda es tuyo, no de la empresa' || m.despues.ids.includes(mi1)
        || !(m.despues.leer.recientes || []).some(h => h.hecho_id === m.resp.hecho_id && h.texto === T8('431.20')))
      throw new Error('guion cf45: «mío» con su línea, desde la lista, debía entrar en UNA llamada y quedar recordado: ' + corto(m.resp));
    if (r2.accion !== 'personal' || r2.fuente !== 'memoria' || JSON.stringify(r2.datos) !== JSON.stringify(MIO_REC) || r2.pide_motivo || r2.texto !== T8('433.20')
        || !/^Ya me lo dijiste antes: ZZ Inquilino Once → lo que te manda es tuyo, no de la empresa\. En el libro queda escrito que es una regla tuya\./.test(r2.porque || ''))
      throw new Error('guion cf45: el siguiente Zelle de esa persona debía salir recomendado de memoria como suyo, sin pedir porqué: ' + corto(r2));
    if (s.resp.hecho !== true || s.resp.texto !== T8('433.20') || s.despues.ids.includes(mi2)) throw new Error('guion cf45: la recomendación de memoria debía entrar con un toque: ' + corto(s.resp));
    hacer.cf45 = { mio: [mi1, 'personal', MIO, MAS], asi: [mi2, 'personal', MIO_REC, REC] }; }
  // -- cf45_exacto (una factura mayor de antes, para que el banco solo suponga una parte; y la exacta, fechada hoy: después del depósito)
  const VISTO = { fuente: 'mas', motivo: `${CF45.linea}. ${CF45.porque}`, recordar: true };
  guiones.cf45_exacto = guion('cf45_exacto', `
    perform pg_temp.llega('mx0', 4, 100.20, 'Zelle payment from ZZ INQUILINO DOCE 45000000010');
    r := pg_temp.pedir(${hacerSql('mx0', MIO, MAS)}, 'dueno');
    if r->>'hecho' is distinct from 'true' then raise exception 'f19-capturar: el primer depósito de esa persona no se registró: %', r; end if;
    perform pg_temp.llega('mx1', 2, 612.45, 'Zelle payment from ZZ INQUILINO DOCE 45000000011');
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion, pagada, cobrada_el) overriding system value
    values (-1900051, 'taller-ruiz-5b2n', 'ZZ-451', fn_fecha_miami(now()), 612.45, 0, false, null);
    perform fn_puentes_correr();
    perform pg_temp.paso('inicio', format('select jsonb_build_object(''movimiento'', %L)', pg_temp.mov('mx1')));
    r := pg_temp.paso('freno', ${hacerSql('mx1', MIO, MAS)});
    perform pg_temp.paso('visto', ${hacerSql('mx1', MIO, `('${JSON.stringify(VISTO)}'::jsonb || jsonb_build_object('visto', r->>'freno'))::text`)});`, true);
  { const [a, f, v] = guiones.cf45_exacto, mov = a.resp.movimiento, rec = tj(a, mov).rec || {};
    if (rec.accion || rec.fuente !== 'memoria' || !/^Lo de ZZ Inquilino Doce me dijiste que es tuyo, pero esta vez la factura #ZZ-451 de ZZ Taller Tres tiene por cobrar justo este monto\. No adivino: si es el pago de un cliente, elige «El pago de una factura»; si es tuyo, elige «Es mío, no de la empresa» y escribe por qué\. Las dos están en «Más opciones»\.$/.test(rec.aviso || ''))
      throw new Error('guion cf45_exacto: con una factura por ese monto exacto, la tarjeta debía AVISAR en vez de proponerlo como suyo: ' + corto(rec));
    if (f.resp.hecho !== false || f.resp.exacto !== true || f.resp.propio !== true || f.resp.pide_motivo !== true || !f.resp.freno || f.resp.flojo
        || f.resp.por_que !== 'Ojo: la factura #ZZ-451 de ZZ Taller Tres tiene por cobrar justo este monto. Si este depósito es el pago de un cliente, regístralo como su cobro (está en «Más opciones»). Si de verdad es tuyo, escribe por qué.')
      throw new Error('guion cf45_exacto: «mío» con su línea debía FRENAR con el «Ojo» y la factura: ' + corto(f.resp));
    if (v.resp.hecho !== true || v.despues.ids.includes(mov)) throw new Error('guion cf45_exacto: leído el freno y con su porqué, debía entrar: ' + corto(v.resp));
    hacer.cf45_exacto = { freno: [mov, 'personal', MIO, MAS], visto: [mov, 'personal', MIO, { ...VISTO, visto: f.resp.freno }] }; }
  // -- cf45_dimelo
  const ia = { accion: 'falta', falta: '¿La casa es tuya o de la empresa?', explicacion: '' }, OP_D = { fuente: 'mas', motivo: CF45.frase, recordar: true };
  const guardarFmt = `select fn_bandeja_dimelo_guardar(%1$L, '${DUENO}', ${dolar(CF45.frase)}, false,
    (select jsonb_build_object('movimiento', k->'movimiento', 'lo_que_dice_edgar', k->'frase') from (select fn_bandeja_dimelo_contexto(%1$L, '${DUENO}', ${dolar(CF45.frase)}) as k) z),
    '{}'::jsonb, ${j(ia)}, 'claude-opus-5-5', 'medium', 'f19-capturar', ${j(U)})`;
  guiones.cf45_dimelo = guion('cf45_dimelo', `
    perform pg_temp.llega('md1', 2, 436.20, 'Zelle payment from ZZ VECINO SESENTA 45000000021');
    perform pg_temp.paso('inicio', format('select jsonb_build_object(''movimiento'', %L)', pg_temp.mov('md1')));
    perform pg_temp.paso('guardar', format(${dolar(guardarFmt)}, pg_temp.mov('md1')), 'editor');
    perform pg_temp.paso('hacer', ${hacerSql('md1', MIO, OP_D)});`, true);
  { const [a, g, h] = guiones.cf45_dimelo, mov = a.resp.movimiento, rs = g.resp.respuestas || [], dl = tj(g, mov).dimelo || {};
    if (g.resp.estado !== 'sin_propuesta' || g.resp.falta !== ia.falta || g.resp.falta_de_la_ia !== true
        || JSON.stringify(rs) !== JSON.stringify([{ k: 'mio/mio', nombre: 'Es mío, no de la empresa' }, { k: 'prestamo/mio_prestado', nombre: 'Se lo presto a la empresa' }, { k: 'ingresos/otro_ingreso', nombre: 'Es de la empresa (otro ingreso del negocio)' }])
        || JSON.stringify((dl.datos || {}).respuestas) !== JSON.stringify(rs) || dl.estado !== 'sin_propuesta' || dl.falta !== ia.falta)
      throw new Error('guion cf45_dimelo: sin propuesta en un depósito, la base debía dar las tres respuestas, también al leer la Bandeja: ' + corto([g.resp, dl]));
    if (h.resp.hecho !== true || h.resp.texto !== T8('436.20') || h.despues.ids.includes(mov)) throw new Error('guion cf45_dimelo: la respuesta elegida debía registrarse por la lista: ' + corto(h.resp));
    dimelo.cf45 = { movimiento: mov, frase: CF45.frase, ia, guardado: g.resp, paso_guion: ['cf45_dimelo', 'guardar'] };
    hacer.cf45_dimelo = { hacer: [mov, 'personal', MIO, OP_D] }; }
  // -- cf45_corto (23-dic, revisión): UNA LÍNEA DE UNA O DOS LETRAS NO ES UN PORQUÉ. La base no registra «mío» con menos de tres
  // letras o cifras en su línea, y lo dice (el paso «corto»: lo que contesta a «ab»); la pantalla lo comprueba ANTES de llamar, con
  // la misma cuenta y las mismas palabras (pantalla.js compara las suyas con `cf45.corto.por_que`). Aquí se comprueba contra la base,
  // sin ser pasos, que cada ejemplo de `cf45.corto.no` se rechaza con esas palabras; y los de `cf45.corto.si` entran (tres depósitos
  // de tres personas: los pasos «abc», «anio» y «num»). El primero es MAYOR que toda factura por cobrar de la semilla: así el banco no
  // supone nada de él y la base contesta su frase a secas. (Con una factura mayor por cobrar —en producción, casi siempre— la base
  // dice lo mismo con otras palabras, delante del freno del banco: «Lo que escribiste es muy corto para un porqué. Hay facturas…».
  // La pantalla no llega a verlo: no llama.)
  const CORTO = { no: ['a', 'ab', '..', 'a b', '12', '?!¡', 'x.'], si: ['abc', 'año', '123'] };
  const conLinea = t => ({ fuente: 'mas', motivo: t, recordar: true });
  guiones.cf45_corto = guion('cf45_corto', `
    perform pg_temp.llega('mc1', 3, 91438.20, 'Zelle payment from ZZ VECINO OCHENTA 45000000051');
    perform pg_temp.llega('mc2', 2, 439.20, 'Zelle payment from ZZ VECINO NOVENTA 45000000052');
    perform pg_temp.llega('mc3', 1, 441.20, 'Zelle payment from ZZ VECINO CIEN 45000000053');
    perform pg_temp.paso('inicio', format('select jsonb_build_object(''mc1'', %L, ''mc2'', %L, ''mc3'', %L)', pg_temp.mov('mc1'), pg_temp.mov('mc2'), pg_temp.mov('mc3')));
    ${CORTO.no.map(t => `r := pg_temp.pedir(${hacerSql('mc1', MIO, conLinea(t))}, 'dueno');
    if r->>'hecho' is distinct from 'false' or r->>'pide_motivo' is distinct from 'true' or r->>'por_que' is distinct from 'Eso es muy corto: escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro).' or r ? 'freno' then
      raise exception 'f19-capturar: «mío» con la línea «${t}» debía rechazarse por corta: %', r; end if;`).join('\n    ')}
    perform pg_temp.paso('corto', ${hacerSql('mc1', MIO, conLinea('ab'))});
    perform pg_temp.paso('abc', ${hacerSql('mc1', MIO, conLinea('abc'))});
    perform pg_temp.paso('anio', ${hacerSql('mc2', MIO, conLinea('año'))});
    perform pg_temp.paso('num', ${hacerSql('mc3', MIO, conLinea('123'))});`, true);
  { const [a, c0, p1, p2, p3] = guiones.cf45_corto, { mc1, mc2, mc3 } = a.resp;
    if (c0.resp.hecho !== false || c0.resp.pide_motivo !== true || !/^Eso es muy corto: /.test(c0.resp.por_que || '') || !c0.despues.ids.includes(mc1))
      throw new Error('guion cf45_corto: «mío» con una línea de dos letras no debía registrarse: ' + corto(c0.resp));
    if (p1.resp.hecho !== true || p1.resp.texto !== T8('91,438.20') || p2.resp.hecho !== true || p2.resp.texto !== T8('439.20') || p3.resp.hecho !== true || p3.resp.texto !== T8('441.20') || [mc1, mc2, mc3].some(id => p3.despues.ids.includes(id)))
      throw new Error('guion cf45_corto: con tres letras o cifras («abc», «año», «123») debía entrar en una llamada: ' + corto([p1.resp, p2.resp, p3.resp]));
    CORTO.por_que = c0.resp.por_que;
    hacer.cf45_corto = { abc: [mc1, 'personal', MIO, conLinea('abc')], anio: [mc2, 'personal', MIO, conLinea('año')], num: [mc3, 'personal', MIO, conLinea('123')] }; }
  // -- cf45_dev: la devolución de algo suyo, con su tipo (la pantalla de hoy)
  const DEV = { tipo: 'devolucion' }, D0 = { fuente: 'mas', recordar: true }, D1 = { fuente: 'mas', motivo: CF45.dev, recordar: true };
  guiones.cf45_dev = guion('cf45_dev', `
    perform pg_temp.llega('mv1', 2, 77.30, 'Zelle payment from ZZ VECINO SETENTA 45000000041');
    perform pg_temp.paso('inicio', format('select jsonb_build_object(''movimiento'', %L)', pg_temp.mov('mv1')));
    r := pg_temp.paso('freno', ${hacerSql('mv1', DEV, D0)});
    perform pg_temp.paso('visto', ${hacerSql('mv1', DEV, `('${JSON.stringify(D1)}'::jsonb || jsonb_build_object('visto', r->>'freno'))::text`)});`, true);
  { const [a, f, v] = guiones.cf45_dev, mov = a.resp.movimiento;
    if (f.resp.hecho !== false || f.resp.pide_motivo !== true || !f.resp.freno || f.resp.exacto || !/^Hay facturas por cobrar mayores que este depósito/.test(f.resp.por_que || ''))
      throw new Error('guion cf45_dev: la devolución de algo suyo, sin porqué, debía frenar y pedirlo, como antes: ' + corto(f.resp));
    if (v.resp.hecho !== true || !/^Es la devolución de algo tuyo \(un cargo personal que te devolvieron\): entran \$77\.30 y baja lo que llevas retirado\./.test(v.resp.texto || '') || v.despues.ids.includes(mov))
      throw new Error('guion cf45_dev: con su porqué leído debía entrar, con el texto de la devolución: ' + corto(v.resp));
    hacer.cf45_dev = { freno: [mov, 'personal', DEV, D0], visto: [mov, 'personal', DEV, { ...D1, visto: f.resp.freno }] }; }
  // -- cf45_antes: la pantalla de antes manda «personal» sin tipo y sin línea; el porqué, después de leer el freno
  const V0 = { fuente: 'mas', recordar: true }, V1 = { fuente: 'mas', motivo: CF45.antes, recordar: true };
  guiones.cf45_antes = guion('cf45_antes', `
    perform pg_temp.llega('ma1', 3, 431.30, 'Zelle payment from ZZ INQUILINO TRECE 45000000031');
    perform pg_temp.llega('ma2', 1, 433.30, 'Zelle payment from ZZ INQUILINO TRECE 45000000032');
    perform pg_temp.paso('inicio', format('select jsonb_build_object(''ma1'', %L, ''ma2'', %L)', pg_temp.mov('ma1'), pg_temp.mov('ma2')));
    r := pg_temp.paso('freno', ${hacerSql('ma1', {}, V0)});
    perform pg_temp.paso('visto', ${hacerSql('ma1', {}, `('${JSON.stringify(V1)}'::jsonb || jsonb_build_object('visto', r->>'freno'))::text`)});
    perform pg_temp.paso('asi', ${hacerSql('ma2', MIO_REC, REC)});`, true);
  { const [a, f, v, s] = guiones.cf45_antes, { ma1, ma2 } = a.resp, r2 = tj(v, ma2).rec || {};
    if (f.resp.hecho !== false || f.resp.pide_motivo !== true || !f.resp.freno || f.resp.flojo !== true || !/^Hay facturas por cobrar mayores que este depósito/.test(f.resp.por_que || ''))
      throw new Error('guion cf45_antes: «personal» sin tipo y sin porqué (lo que manda la pantalla de antes) debía frenar y pedirlo, como antes: ' + corto(f.resp));
    if (v.resp.hecho !== true || !/^Es la devolución de algo tuyo \(un cargo personal que te devolvieron\): entran \$431\.30 y baja lo que llevas retirado\./.test(v.resp.texto || ''))
      throw new Error('guion cf45_antes: con su porqué leído debía entrar, con el texto de la devolución (a lo retirado por el dueño): ' + corto(v.resp));
    if (r2.accion !== 'personal' || r2.fuente !== 'memoria' || JSON.stringify(r2.datos) !== JSON.stringify(MIO_REC) || r2.pide_motivo)
      throw new Error('guion cf45_antes: lo recordado sin tipo de una persona por Zelle debía proponerse como suyo: ' + corto(r2));
    if (s.resp.hecho !== true || s.resp.texto !== T8('433.30')) throw new Error('guion cf45_antes: la recomendación de memoria, reenviada tal cual, debía entrar con un toque: ' + corto(s.resp));
    hacer.cf45_antes = { freno: [ma1, 'personal', {}, V0], visto: [ma1, 'personal', {}, { ...V1, visto: f.resp.freno }], asi: [ma2, 'personal', MIO_REC, REC] }; }
  return { ...CF45, hacer, corto: CORTO };
})();
console.log('  C-F45: «es mío, no de la empresa» (la lista y la memoria, lo exacto que frena, las respuestas del «Dímelo», la pantalla de antes, la línea muy corta)');

// (2-ene-2027, C-F64) EL CARGO QUE ES PARTE DE LA EMPRESA Y PARTE DE EDGAR. Cada guion, en su transacción que se deshace; `vals`: lo que
// la base dice de cada cosa que la escena escribe en la casilla del número (fn_bandeja_validar, sin registrar nada); `hacer` y
// `aprobar`: lo que se mandó, que es lo que la pantalla tiene que mandar, llave por llave:
//   · cf64: EL CASO DEL DUEÑO. «parte empresa parte personal», sin número: queda propuesto y pide el número; con 60 entra, recordado; el
//     del mes siguiente llega ya repartido y entra con un toque;
//   · cf64_num: la frase trae el número (80 %) y Edgar lo cambia a 70 antes del «Así es»;
//   · cf64_antes: el caso como está en los libros: dos meses ya partidos a mano, por otro camino; la frase del tercero, sin número, sale
//     con el de la última vez puesto (60), y se aprueba sin tocarlo: viaja el exacto, el que da esos centavos;
//   · cf64_ya: lo del mes siguiente, con el número cambiado en la tarjeta de memoria (70) y «Recordarlo» marcado;
//   · cf64_ya_solo: lo mismo sin marcarlo: lo recordado sigue en 60;
//   · cf64_mano: el botón de la tarjeta, con dinero suyo y una categoría que lleva obra;
//   · cf64_duda: la frase dice las dos cosas sin decir que es por partes: la base pregunta, con «Parte y parte» entre las respuestas; y
//     la IA escribió más letras de las que caben;
//   · cf64_recibo: a un cargo ya repartido le llega su recibo: la franja dice qué pasaría con la parte suya;
//   · cf64_vieja y cf64_vieja_num: LA PANTALLA DE ANTES aprobando una propuesta sin número (lo escribe en la caja que pinta con el
//     nombre del dato) y otra completa.
const cf64 = (() => {
  const corto = x => JSON.stringify(x).slice(0, 900), tj = (p, id) => (p.despues.leer.tarjetas || {})[id] || {};
  const PCT = n => ({ campos: { 'porcentaje de la empresa': n } }), MIO = n => ({ campos: { 'dinero tuyo': n } }), C = { cuenta: '6300' };
  const F = { sin: 'es del carro, parte empresa parte personal', num: 'es del teléfono, 80% de la empresa', duda: 'es mío, pero es de la empresa' };
  const ia = (cuenta, de, n, explicacion) => ({ accion: 'compartido', cuenta, reparto_de: de, reparto_numero: n, recordar: false, explicacion });
  const IA = { sin: ia('6300', 'nada', '', 'Un pago del carro que se usa para la empresa y para lo personal.'), num: ia('6120', 'pct_empresa', '80', 'El teléfono, que es en parte de la empresa.'),
    duda: { accion: 'gasto', cuenta: '6500', recordar: false, explicacion: 'Una compra de papelería que puede ser de la oficina o de la casa; ' .repeat(12) + 'no queda claro de quién es.' } };
  const pc = t => t.replace(/%/g, '%%');   // (va dentro de un format: su «%» es literal)
  const fmtGuardar = (frase, r) => dolar(`select fn_bandeja_dimelo_guardar(%1$L, '${DUENO}', ${pc(dolar(frase))}, false,
    (select jsonb_build_object('movimiento', k->'movimiento', 'lo_que_dice_edgar', k->'frase') from (select fn_bandeja_dimelo_contexto(%1$L, '${DUENO}', ${pc(dolar(frase))}) as k) z),
    '{}'::jsonb, ${pc(j(r))}, 'claude-opus-5-5', 'medium', 'f19-capturar', ${j(U)})`);
  const guardarP = (k, frase, r) => `r := pg_temp.paso('guardar', format(${fmtGuardar(frase, r)}, pg_temp.mov('${k}')), 'editor');`;
  const aprobarP = (paso, op) => `perform pg_temp.paso('${paso}', format('select fn_bandeja_aprobar(%L, %L)', r->>'dimelo_id', '${JSON.stringify(op)}'));`;
  const hacerP = (paso, k, datos, op) => `perform pg_temp.paso('${paso}', format('select fn_bandeja_hacer(%L, ''compartido'', %L, %L)', pg_temp.mov('${k}'), ${typeof datos === 'string' ? datos : `'${JSON.stringify(datos)}'`}, '${JSON.stringify(op)}'));`;
  const inicio = (...ks) => `perform pg_temp.paso('inicio', $q$select jsonb_object_agg(clave, movimiento) from public.f19_semilla where clave in (${ks.map(k => `'${k}'`).join(', ')})$q$, 'editor');`;
  const vale = (k, ...ds) => ds.map(d => `perform pg_temp.vale('${k}', '${JSON.stringify(d)}');`).join('\n    ');
  const hacer = {}, aprobar = {}, dice = (g, n) => guiones[g].find(p => p.paso === n), ok = (g, n) => { const p = dice(g, n); if (!p || p.resp.hecho !== true) throw new Error(`guion ${g}: «${n}» debía registrarse: ` + corto(p && p.resp)); return p; };
  const dim = (clave, g, frase, r) => { const p = dice(g, 'guardar'), mov = guiones[g][0].resp[clave]; dimelo[g] = { movimiento: mov, frase, ia: r, guardado: p.resp, paso_guion: [g, 'guardar'] }; return p.resp; };
  const A60 = { ...PCT('60'), recordar: true }, REC = { fuente: 'recomendacion' };
  // (la recomendación se lee como el dueño: fuera de él la Bandeja no se abre)
  const leerRec = k => `r2 := pg_temp.pedir($q$select fn_bandeja_leer()$q$) #> array['tarjetas', pg_temp.mov('${k}')::text, 'rec', 'datos'];`;
  // -- cf64
  guiones.cf64 = guion('cf64', `
    perform pg_temp.llega('mp1', 33, -500.13, 'ZZ AUTO FINANCE PMT 0012');
    ${inicio('mp1')}
    ${guardarP('mp1', F.sin, IA.sin)}
    ${vale('mp1', C, { ...C, ...PCT('60') }, { ...C, ...PCT('100') }, { ...C, ...PCT('sesenta') }, { ...C, ...PCT('6') }, { ...C, ...MIO('200.05') }, { ...C, ...MIO('900') }, { ...C, ...PCT('70') })}
    ${aprobarP('aprobar', A60)}
    perform pg_temp.llega('mp2', 2, -510.00, 'ZZ AUTO FINANCE PMT 0013');
    perform pg_temp.paso('llega', $q$select jsonb_build_object('mp2', movimiento) from public.f19_semilla where clave = 'mp2'$q$, 'editor');
    ${leerRec('mp2')}
    ${hacerP('asi', 'mp2', 'r2::text', REC)}`, true);
  { const g = dim('mp1', 'cf64', F.sin, IA.sin), a = ok('cf64', 'aprobar'), l = dice('cf64', 'llega'), rec = tj(l, l.resp.mp2).rec || {}; ok('cf64', 'asi');
    if (g.estado !== 'pendiente' || g.accion !== 'compartido' || g.texto !== 'Es parte de la empresa («Camioneta y gasolina») y parte tuyo.' || g.sugerido || JSON.stringify(g.pide) !== '["porcentaje de la empresa"]') throw new Error('guion cf64: la frase sin número debía quedar propuesta y pedirlo: ' + corto(g));
    if (!/\$300\.08 .*\$200\.05/.test(a.resp.texto) || rec.accion !== 'compartido' || rec.fuente !== 'memoria' || rec.datos.empresa !== '306.00' || rec.datos.mio !== '204.00') throw new Error('guion cf64: con 60 debía entrar 300.08 y 200.05, y el siguiente salir ya repartido: ' + corto([a.resp, rec]));
    aprobar.cf64 = { aprobar: A60 }; hacer.cf64 = { asi: [l.resp.mp2, rec.datos, REC] }; }
  // -- cf64_antes
  const AX = { ...PCT('60.000400'), recordar: true };
  const mano = k => `perform pg_temp.pedir(format('select fn_banco_clasificar(%L, %L, ''f19-capturar: partido a mano'')', pg_temp.mov('${k}'), '[{"cuenta":"6300","monto":"300.08"},{"cuenta":"3200","monto":"200.05"}]'));`;
  guiones.cf64_antes = guion('cf64_antes', `
    perform pg_temp.llega('ma1', 64, -500.13, 'ZZ AUTO FINANCE PMT 0017');
    ${mano('ma1')}
    perform pg_temp.llega('ma2', 33, -500.13, 'ZZ AUTO FINANCE PMT 0018');
    ${mano('ma2')}
    perform pg_temp.llega('ma3', 2, -500.13, 'ZZ AUTO FINANCE PMT 0019');
    ${inicio('ma3')}
    ${guardarP('ma3', F.sin, IA.sin)}
    ${vale('ma3', { ...C, ...PCT('60.000400') })}
    ${aprobarP('aprobar', AX)}`, true);
  { const g = dim('ma3', 'cf64_antes', F.sin, IA.sin), a = ok('cf64_antes', 'aprobar');
    if (!g.sugerido || g.sugerido.pct !== '60.000400' || !/^Te puse lo mismo de la última vez/.test(g.sugerido.texto) || g.recordar !== true || !/\$300\.08 .*\$200\.05/.test(a.resp.texto)) throw new Error('guion cf64_antes: con dos meses ya partidos, la frase sin número debía traer el 60 de la última vez: ' + corto([g, a.resp]));
    aprobar.cf64_antes = { aprobar: AX }; }
  // -- cf64_num
  const A70 = { ...PCT('70'), recordar: false }, T = { cuenta: '6120' };
  guiones.cf64_num = guion('cf64_num', `
    perform pg_temp.llega('mn1', 2, -120.10, 'ZZ MOVIL TEL 0021');
    ${inicio('mn1')}
    ${guardarP('mn1', F.num, IA.num)}
    ${vale('mn1', { ...T, ...PCT('70') }, T, { ...T, ...MIO('20.10') })}
    ${aprobarP('aprobar', A70)}`, true);
  { const g = dim('mn1', 'cf64_num', F.num, IA.num), a = ok('cf64_num', 'aprobar');
    if (g.pide || g.datos.empresa !== '96.08' || g.datos.mio !== '24.02' || !/\$84\.07 .*\$36\.03/.test(a.resp.texto)) throw new Error('guion cf64_num: con el 80 % de la frase debía salir completa, y aprobada con 70 entrar 84.07 y 36.03: ' + corto([g, a.resp]));
    aprobar.cf64_num = { aprobar: A70 }; }
  // -- cf64_ya: lo recordado, y el número cambiado en la tarjeta
  const Y70 = { ...C, ...PCT('70') };
  for (const [g, marca] of [['cf64_ya', true], ['cf64_ya_solo', false]]) {
  const OP = { ...REC, recordar: marca };
  guiones[g] = guion(g, `
    perform pg_temp.llega('my1', 33, -500.13, 'ZZ AUTO FINANCE PMT 0014');
    perform pg_temp.pedir(format('select fn_bandeja_hacer(%L, ''compartido'', %L, %L)', pg_temp.mov('my1'), '${JSON.stringify({ ...C, ...PCT('60') })}', '{"fuente":"mas","recordar":true}'));
    perform pg_temp.llega('my2', 2, -510.00, 'ZZ AUTO FINANCE PMT 0015');
    ${inicio('my2')}
    ${vale('my2', Y70, C)}
    ${hacerP('asi', 'my2', Y70, OP)}`, true);
    const a = ok(g, 'asi'), id = guiones[g][0].resp.my2, rec = tj(guiones[g][0], id).rec || {}, mem = JSON.stringify(a.despues.leer.memoria || a.despues.leer.recordado || []);
    if (!mem.includes(marca ? '70 %' : '60 %')) throw new Error(`guion ${g}: lo recordado debía quedar en ${marca ? 70 : 60}: ` + mem.slice(0, 500));
    if (rec.accion !== 'compartido' || !/\$357\.00 .*\$153\.00/.test(a.resp.texto)) throw new Error(g + ': el 70 escrito debía mandar sobre el 60 recordado: ' + corto([rec, a.resp]));
    hacer[g] = { asi: [id, Y70, OP] }; }
  // -- cf64_mano
  const O = { proyecto_id: 'casa-perez-k3m9' }, M = { cuenta: '5100', ...O, ...MIO('121.09') }, MAS = { fuente: 'mas', recordar: false };
  guiones.cf64_mano = guion('cf64_mano', `
    perform pg_temp.llega('mm1', 2, -321.09, 'ZZ TIENDA MIXTA 0044');
    ${inicio('mm1')}
    ${vale('mm1', {}, { cuenta: '5100' }, { cuenta: '5100', ...O }, M, { cuenta: '5100', ...MIO('121.09') }, { ...MIO('121.09') })}
    ${hacerP('hacer', 'mm1', M, MAS)}`, true);
  { const a = ok('cf64_mano', 'hacer'), id = guiones.cf64_mano[0].resp.mm1;
    if (!/\$200\.00 .*\$121\.09/.test(a.resp.texto) || a.despues.ids.includes(id)) throw new Error('guion cf64_mano: a mano debía entrar 200.00 y 121.09: ' + corto(a.resp));
    hacer.cf64_mano = { hacer: [id, M, MAS] }; }
  // -- cf64_duda
  guiones.cf64_duda = guion('cf64_duda', `
    perform pg_temp.llega('md2', 2, -88.21, 'ZZ PAPELERIA SUR 0045');
    ${inicio('md2')}
    ${guardarP('md2', F.duda, IA.duda)}
    ${vale('md2', {}, { cuenta: '6500' }, { cuenta: '6500', ...PCT('50') })}`, true);
  { const g = dim('md2', 'cf64_duda', F.duda, IA.duda);
    if (g.estado !== 'sin_propuesta' || !(g.respuestas || []).some(x => x.k === 'compartido' && x.nombre === 'Parte y parte') || !(g.respuestas || []).some(x => x.k === 'personal/retiro')) throw new Error('guion cf64_duda: con las dos cosas dichas debía preguntar, con «Parte y parte» entre las respuestas: ' + corto(g)); }
  // -- cf64_largo: la IA escribió 590 letras y pregunta algo
  const largo = ('No alcanzo a saber de qué es este cargo: el nombre del comercio no dice si vende comida, herramienta o combustible, y la frase tampoco. ').repeat(4) + 'Dime qué se compró y para qué.';
  guiones.cf64_largo = guion('cf64_largo', `
    perform pg_temp.llega('ml1', 2, -58.43, 'ZZ COMERCIO LARGO 0046');
    ${inicio('ml1')}
    ${guardarP('ml1', 'no me acuerdo de qué es', { accion: 'falta', falta: largo, explicacion: '' })}`, true);
  { const g = dim('ml1', 'cf64_largo', 'no me acuerdo de qué es', { accion: 'falta' });
    if (g.falta !== largo || largo.length < 500 || largo.length > 600) throw new Error(`guion cf64_largo: las ${largo.length} letras de la IA debían llegar enteras: ` + corto(g)); }
  // -- cf64_recibo
  guiones.cf64_recibo = guion('cf64_recibo', `
    perform pg_temp.pedir(format('select fn_bandeja_hacer(%L, ''compartido'', %L, %L)', pg_temp.mov('rc3'), '${JSON.stringify({ cuenta: '5100', ...O, ...PCT('60') })}', '{"fuente":"mas"}'));
    insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, num_recibo, metodo_pago, ultimos4)
    overriding system value values
      (-1900081, 'casa-perez-k3m9', 'recibos/f19/1900081.jpg', 77.31, 'ZZ ELECTRICA TOTAL', 'f19-capturar', 'leido', '${DUENO}', now(), fn_fecha_miami(now()) - 4, 'material', 'ZZ19-R81', 'credito', '9919');
    perform fn_puentes_correr();
    perform pg_temp.paso('inicio', 'select null::jsonb');
    perform pg_temp.paso('solo', $q$select fn_bandeja_solo('{"corrio":"pantalla"}')$q$);`, true);
  { const rs = dice('cf64_recibo', 'solo').despues.leer.recibos || [];
    if (rs.length !== 1 || !rs[0].otro || !(rs[0].opciones || []).some(o => o.es === 'recibo')) throw new Error('guion cf64_recibo: el recibo que llega después de un cargo repartido debía salir en la franja, con su aviso: ' + corto(rs)); }
  // -- la pantalla de ANTES con la base de hoy
  const V60 = PCT('60');
  guiones.cf64_vieja = guion('cf64_vieja', `
    perform pg_temp.llega('mv2', 2, -500.13, 'ZZ AUTO FINANCE PMT 0016');
    ${inicio('mv2')}
    ${guardarP('mv2', F.sin, IA.sin)}
    ${aprobarP('aprobar', V60)}`, true);
  dim('mv2', 'cf64_vieja', F.sin, IA.sin); ok('cf64_vieja', 'aprobar'); aprobar.cf64_vieja = { aprobar: V60 };
  guiones.cf64_vieja_num = guion('cf64_vieja_num', `
    perform pg_temp.llega('mv3', 2, -120.10, 'ZZ MOVIL TEL 0022');
    ${inicio('mv3')}
    ${guardarP('mv3', F.num, IA.num)}
    ${aprobarP('aprobar', {})}`, true);
  dim('mv3', 'cf64_vieja_num', F.num, IA.num); ok('cf64_vieja_num', 'aprobar'); aprobar.cf64_vieja_num = { aprobar: {} };
  const vals = Object.fromEntries(Object.entries(VALS).filter(([k]) => /^cf64/.test(k)));
  return { frases: F, hacer, aprobar, vals, largo };
})();
console.log(`  C-F64: parte de la empresa y parte de Edgar (${Object.values(cf64.vals).reduce((n, v) => n + v.length, 0)} cuentas de la casilla)`);

// LAS PROPUESTAS DE LA IA DE ANTES (c8), aprobadas por SU puerta (lo que hace la función de borde «contador» con «aprobar») y,
// tercera vuelta, ANOTADAS por la Bandeja (fn_bandeja_anotar, como el dueño): el gasto general, lo personal y el gasto de obra con
// la obra que Edgar deja en la tarjeta. Quedan en «Lo que contestaste estos días», recordadas, y se pueden deshacer (lo aprobado
// por c8 vuelve entonces para caducarlo)
const iaUna = (k, obra, op) => {
  const prop = propDe(k);
  const [a, sinRastro, an, l, q, an2, des, l2] = pedir([
    { quien: 'editor', sql: `select fn_contador_aprobar('${prop}', '${DUENO}', ${obra ? `'${obra}'` : 'null'}, true)` },
    { quien: 'editor', sql: `select to_jsonb((select count(*) from bandeja_hechos h where h.movimiento_id = '${ids[k]}'))` },
    { sql: `select fn_bandeja_anotar('${ids[k]}', ${j(op)})` }, LEER, IDS,
    { sql: `select fn_bandeja_anotar('${ids[k]}', ${j(op)})` },
    { sql: `select fn_bandeja_deshacer((select h.id from bandeja_hechos h where h.movimiento_id = '${ids[k]}' and h.deshecho_el is null), 'no era eso')` }, LEER]);
  sano(a, 'fn_contador_aprobar ' + k); sano(an, 'fn_bandeja_anotar ' + k); sano(des, 'deshacer lo anotado ' + k);
  if (Number(sinRastro) !== 0 || an.hecho !== true || an2.hecho_id !== an.hecho_id || !(l.recientes || []).some(h => h.hecho_id === an.hecho_id)) throw new Error(`c8 ${k}: aprobar no debía dejar rastro en la Bandeja, y anotar sí (una sola vez): ` + JSON.stringify([sinRastro, an, an2]).slice(0, 400));
  if (/\b\d{4}\b/.test(String(an.texto).replace(/\$[\d,.]+/g, '')) || des.deshecho !== true || !(des.ia_caducar || []).includes(prop) || !(l2.ia_caducar || []).includes(prop)) throw new Error(`c8 ${k}: lo anotado debía decirse en llano y, al deshacerlo, devolver la propuesta para caducarla: ` + JSON.stringify([an, des]).slice(0, 400));
  return { clave: k, propuesta: prop, movimiento: ids[k], obra: obra || null, resp: a, anotar: an, despues: { ids: q, leer: resto(l) }, deshacer: { resp: des, leer: resto(l2) } };
};
const iaAprobar = iaUna('fe1', null, { recordar: true, solo: false });
const iaMas = { ia2: iaUna('ia2', null, { recordar: true, solo: true }), ia3: iaUna('ia3', 'oficina-nch-7xq2', { recordar: true, solo: false }) };
if (!(iaMas.ia2.anotar.recordado || {}).solo || !/^Es tuyo, no de la empresa/.test(iaMas.ia2.anotar.texto) || !/ZZ Oficina Norte/.test(iaMas.ia3.anotar.texto)) throw new Error('c8: lo personal debía quedar recordado con «entra solo», y el gasto de obra con su obra: ' + JSON.stringify([iaMas.ia2.anotar, iaMas.ia3.anotar]).slice(0, 500));
console.log('  las tres propuestas de la IA de antes: aprobadas por su puerta, anotadas y deshechas');

// (tercera vuelta) LA BANDEJA LEÍDA POR PARTES: con el reloj corto (aquí, «max»: unas pocas recomendaciones por llamada, que es lo
// que el reloj hace con una Bandeja de cientos) la primera lectura trae unas tarjetas y deja las demás «pensando», en «faltan»; la
// pantalla las pide con {ids: faltan} hasta que no falta ninguna
const partes = (() => {
  const [p0] = pedir([{ sql: `select fn_bandeja_leer(${j({ max: 6 })})` }]);
  sano(p0, 'leer por partes');
  const [p1] = pedir([{ sql: `select fn_bandeja_leer(${j({ ids: p0.faltan, max: 10 })})` }]);
  sano(p1, 'la segunda parte');
  const [p2] = pedir([{ sql: `select fn_bandeja_leer(${j({ ids: p1.faltan })})` }]);
  sano(p2, 'la tercera parte');
  const pens = Object.values(p0.tarjetas).filter(t => t.pensando).length;
  if (p0.parcial !== true || !p0.faltan.length || pens !== p0.faltan.length || !(p0.grupos || []).some(g => g.pendiente) || !(p0.grupos || []).some(g => !g.pendiente && g.rec)) throw new Error('leer por partes: la primera debía traer unas recomendaciones, y lo demás «pensando» y en «faltan», con algún grupo pendiente: ' + JSON.stringify({ parcial: p0.parcial, faltan: p0.faltan.length, pens }));
  if (p1.parte !== true || !p1.faltan.length || p1.faltan.length >= p0.faltan.length || p2.faltan.length || p2.parcial) throw new Error('leer por partes: cada parte debía avanzar y la última no dejar nada: ' + JSON.stringify([p0.faltan.length, p1.faltan.length, p2.faltan.length]));
  // juntas, las tres partes dicen lo mismo que la lectura entera
  const tj = { ...p0.tarjetas, ...p1.tarjetas, ...p2.tarjetas };
  for (const id of Object.keys(leer.tarjetas)) if (JSON.stringify(tj[id]) !== JSON.stringify(leer.tarjetas[id])) throw new Error('leer por partes: la tarjeta de ' + id + ' no quedó como en la lectura entera: ' + JSON.stringify([tj[id], leer.tarjetas[id]]).slice(0, 400));
  return [p0, p1, p2];
})();
console.log(`  la lectura por partes: ${partes.map(p => Object.keys(p.tarjetas).length + ' tarjetas, faltan ' + p.faltan.length).join(' → ')}`);

// lo fiscal (c18)
const fiscal = (() => {
  const [l, p] = pedir([{ sql: 'select fn_fiscal_leer()' }, { sql: `select fn_fiscal_paquete(${anio}, null)` }]);
  const [f, l2, p2] = pedir([{ sql: `select fn_fiscal_forma(${j({ forma: '1120-S' })})` }, { sql: 'select fn_fiscal_leer()' }, { sql: `select fn_fiscal_paquete(${anio}, null)` }]);
  const [c, l3, p3] = pedir([{ sql: `select fn_fiscal_forma(${j({ confirmada: true })})` }, { sql: 'select fn_fiscal_leer()' }, { sql: `select fn_fiscal_paquete(${anio}, null)` }]);
  [l, p, f, l2, p2, c, l3, p3].forEach((x, i) => sano(x, 'fiscal ' + i));
  if (!(p.warnings || []).some(w => /PENDING CONFIRMATION/.test(w)) || (p3.warnings || []).some(w => /PENDING CONFIRMATION/.test(w))) throw new Error('fiscal: el aviso de «pendiente de confirmar» no sale (o no se quita al confirmar)');
  if (p2.entity.form !== '1120-S') throw new Error('fiscal: el paquete no cambió al 1120-S');
  // (segunda vuelta) el año que la app lleva a medias lo dice (el libro del banco empieza dentro del año); el de antes del libro
  // sale vacío y lo dice; y los nombres en inglés que traen las vistas de los estados (para el balance y el flujo de la pantalla)
  const [pf, etq] = pedir([{ sql: `select fn_fiscal_paquete(${anio - 1}, null)` },
    { sql: `select jsonb_object_agg(x.es, x.en) from (
              select distinct etiqueta_es as es, etiqueta_en as en from v_balance_general where periodo = '${anio}' and etiqueta_en is not null and etiqueta_en <> etiqueta_es
              union select distinct etiqueta_es, etiqueta_en from v_flujo_caja where periodo = '${anio}' and etiqueta_en is not null and etiqueta_en <> etiqueta_es
              union select distinct etiqueta_es, etiqueta_en from v_resultados where periodo = '${anio}' and etiqueta_en is not null and etiqueta_en <> etiqueta_es) x` }]);
  sano(pf, 'fiscal fuera'); sano(etq, 'fiscal etiquetas');
  if (p.partial_year !== true || !/^PARTIAL YEAR/.test((p.warnings || [])[0] || '') || /Year-End/.test(p.title)) throw new Error('fiscal: el año que el libro empieza a medias debía salir como parcial, dicho arriba: ' + JSON.stringify([p.title, (p.warnings || [])[0]]));
  if (pf.in_books !== false || !/^NO BOOKS FOR/.test((pf.warnings || [])[0] || '')) throw new Error('fiscal: el año de antes del libro debía salir vacío y dicho: ' + JSON.stringify([pf.title, (pf.warnings || [])[0]]));
  if (!p.retained_earnings || !(p.retained_earnings.rows || []).length || !p.schedule_l || p.schedule_l.balanced !== true) throw new Error('fiscal: el paquete debía traer las utilidades retenidas y el Schedule L cuadrado');
  // (tercera vuelta) LAS COMIDAS: la semilla deja una ya en el libro; el paquete la lleva en su línea (la 26 del 1120, la 20 del
  // 1120-S) al 100 % de libros, con su mitad no deducible dicha en el renglón de la cuenta y en un aviso
  const comida = pq => (pq.tax_lines || []).flatMap(t => (t.accounts || []).map(a => ({ ...a, line: t.line }))).find(a => a.account === '6350');
  for (const [pq, linea] of [[p, '26'], [p2, '20']]) {
    const a = comida(pq);
    if (!a || a.line !== linea || !(Number(a.amount) > 0) || Number(a.deductible) + Number(a.nondeductible) !== Number(a.amount) || !/only 50% is deductible/i.test(a.note || '') || !(pq.warnings || []).some(w => /^MEALS: account 6350/.test(w)))
      throw new Error(`fiscal: las comidas debían salir en la línea ${linea} con su nota y su aviso: ` + JSON.stringify(a));
  }
  if (!etq || Object.keys(etq).length < 5) throw new Error('fiscal: las vistas de los estados debían traer sus nombres en inglés: ' + JSON.stringify(etq));
  // (cuarta vuelta) LA BALANZA DEL SEGUNDO EJERCICIO: el libro no postea asientos de cierre, así que en el año siguiente el resultado
  // de este va en un renglón aparte de la balanza (no es una cuenta), con él la balanza suma 0 y es la de los estados, y el paquete
  // lo explica arriba. Y la balanza de este año, con sus totales
  const [ps] = pedir([{ sql: `select fn_fiscal_paquete(${anio + 1}, null)` }]);
  sano(ps, 'fiscal siguiente');
  const comp = (ps.trial_balance || []).filter(x => !x.account), tt = ps.trial_balance_totals || {}, suma = k => (ps.trial_balance || []).reduce((s2, x) => s2 + Math.round(Number(x[k] || 0) * 100), 0);
  if (!comp.length || !comp.every(x => x.level === 'component' && x.name && x.note && x.tax_line) || tt.balanced !== true || suma('ending') !== 0 || suma('beginning') !== 0 || Number(tt.ending) !== 0
      || !(ps.warnings || []).some(w => /^NO CLOSING ENTRIES ARE POSTED/.test(w)) || (ps.trial_balance || []).filter(x => x.account).reduce((s2, x) => s2 + Math.round(Number(x.ending || 0) * 100), 0) === 0)
    throw new Error('fiscal: el paquete del año siguiente debía traer el renglón del resultado de años anteriores (sin él las cuentas no suman 0), sus totales en cero y su aviso: ' + JSON.stringify([comp, tt]).slice(0, 600));
  if (!p.trial_balance_totals || p.trial_balance_totals.balanced !== true || (p.trial_balance || []).some(x => !x.account)) throw new Error('fiscal: la balanza del primer año debía cuadrar sin renglones de más: ' + JSON.stringify(p.trial_balance_totals));
  return { anio, leer: l, paquete: p, a_1120s: { resp: f, leer: l2, paquete: p2 }, confirmada: { resp: c, leer: l3, paquete: p3 }, fuera: { anio: anio - 1, paquete: pf }, siguiente: { anio: anio + 1, paquete: ps }, etiquetas: etq };
})();
console.log('  lo fiscal: el paquete con el 1120, con el 1120-S y confirmado');

// ---------- 3. que no salga nada de verdad ----------
const out = {
  que: 'La base simulada de la Bandeja nueva (c17) y de las cuentas en inglés (c18), sacada del banco de pruebas por pruebas/conta/f19-capturar.js: cada respuesta es la que dio la base, como el dueño.',
  capturado: psql('select fn_fecha_miami(now())').trim(), plantilla: PLANTILLA,
  huellas: { 'docs/conta/c17-bandeja.sql': huella('docs/conta/c17-bandeja.sql'), 'docs/conta/c18-fiscal.sql': huella('docs/conta/c18-fiscal.sql'), [SEMILLA]: huella(SEMILLA) },
  dueno: DUENO, ids, propuesta_ia: propIA, cuentas, proyectos, bandeja, leer, facturas, validar, f30: F30, sueltas, grupo_depositos: grupoDep, guiones, cadena, dimelo, cf45, ia_aprobar: iaAprobar, ia_mas: iaMas, mas_viejo: masViejo, partes, fiscal, cf64
};
const texto = JSON.stringify(out, null, 1);
const sinIds = texto.replace(/casa-perez-k3m9|oficina-nch-7xq2|taller-ruiz-5b2n/g, '');
const malo = /p[eé]rez|\bnch\b|ruiz|gustavo|\bpedro\b|edgar@|@(?!example\.com)[a-z0-9-]+\.(com|net|org)/i.exec(sinIds);
if (malo) throw new Error(`en lo capturado sale «${malo[0]}»: la semilla tiene que dejarlo todo «ZZ» (${sinIds.slice(Math.max(0, malo.index - 80), malo.index + 80)})`);
fs.writeFileSync(SALIDA, texto + '\n');
console.log(`escrito ${path.relative(ROOT, SALIDA)} (${Math.round(texto.length / 1024)} KB): ${bandeja.length} movimientos, ${Object.keys(sueltas).length} acciones sueltas, ${Object.keys(guiones).length} guiones, ${cadena.length} pasos de la cadena, ${Object.keys(dimelo).length} del «Dímelo»`);
