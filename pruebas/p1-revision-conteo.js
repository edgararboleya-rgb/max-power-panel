/* P1 · Revisión del conteo con Claude (P1, 17/12) — la puerta, el cinturón y la tarjeta.
   Claude revisa el conteo que mandó Planos y le da a Edgar un bloque MXP-REVISION v1 para pegar en
   la tarjeta «Revisión del conteo (Claude)» del estimado. Aquí se comprueba, sin nube (la base es
   una de mentira dentro de la página, y MXP_DB se cambia por ella):
     1. LA PUERTA: lo que pasa (sleeve, core drill, firestop con su alias viejo, H-frame) y lo que sale
        como duda con su dueño (regla, red de palabras, tubo, caja, alias, horas del proyecto, Otros
        gastos, ya contado, familia que no existe, nombre que no le toca, luces), también con la tabla
        de consumibles cambiada;
     2. NO CHOCAN: los automáticos y las horas del proyecto no se mueven al añadir lo aceptado, y el
        cinturón (un renglón «revision-conteo» con nombre de regla no mueve nada);
     3. LA BASE: qué la deja vieja y qué no («12.50» = 12.5);
     4. EL DINERO: el precio del bloque no se usa; con pareja, el del catálogo; sin pareja, $0 «Sin catálogo»;
     5. cero_notas: guardar no borra las «S:…» y marcar una sección cotizada no borra la revisión;
     6. SOLO LECTURA (congelado por estado o por bid_final) y modo rápido;
     7. un R:conteo roto solo tumba su tarjeta;
     8. EL BLOQUE MALO se rechaza entero, con su código y su campo;
     9. LA TARJETA DE LA REVISIÓN NO MUEVE NINGÚN ESTIMADO (los números de la v319, sacados antes del cambio, sin
        revisión y con una guardada; y un renglón con otro nombre que un automático, que F26 descuenta a propósito);
    10. lo pegado sale escapado; 11. el doble toque no duplica; 12. el premarcado del chat;
    13. los arreglos de la revisión adversaria (17/12): rp3 (guardar lo que dice la caja), rp4 (lo ya pagado fuera
        de los renglones, lo que no incluye, grúa y x-ray en Otros gastos), rp5 (la pareja de una prueba especial),
        la medida, rp1 («¿Ya va en …?» de las pruebas), rp2 (dos aparatos), la hora local y la letra del selector;
        y (ronda 4) el aviso «allowance» con palabra entera: sin frenos falsos por STAND, FRAME, RACK ni THROUGH.
   El contrato es docs/DUENOS-CONTEO.md (max-power-app).
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/p1-revision-conteo.js            */
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..');
const RevisionConteo = require(path.join(ROOT, 'js', 'revision.js'));   // el módulo es UMD: también corre en Node
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webmanifest': 'application/json' };
const srv = http.createServer((req, res) => {
  let p = req.url.split('?')[0]; if (p === '/') p = '/index.html';
  fs.readFile(path.join(ROOT, p), (e, d) => {
    if (e) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(p)] || 'application/octet-stream' }); res.end(d);
  });
});
const R = []; const ok = (n, c, d) => R.push((c ? '  ✓ ' : '  ✗ ') + n + (d !== undefined ? '   [' + d + ']' : ''));
const sec = t => R.push('— ' + t);

// ---- (P1, 17/12) Los datos de prueba: nombres del catálogo y alias reales (SELECT del 17/12), cantidades inventadas ----
const C = (id, item, seccion, unidad, precio, horas_unidad, codigo) => ({ id, item, seccion, unidad, precio, horas_unidad, codigo: codigo || '09-COND', orden: id });
const CAT = [
  C(1, '3/4"       EMT CONDUIT', 'RACEWAY', 'LF', 0.95, 0.035), C(2, '2"           EMT CONDUIT', 'RACEWAY', 'LF', 4.20, 0.07),
  C(3, '3"           EMT CONDUIT', 'RACEWAY', 'LF', 8.90, 0.10),
  C(4, '3/4"       EMT S.S. D/C COUPLING', 'RACEWAY', 'E', 0.4336, 0.045), C(5, '2"           EMT S.S. D/C COUPLING', 'RACEWAY', 'E', 1.6629, 0.08),
  C(6, '3"           EMT S.S. D/C COUPLING', 'RACEWAY', 'E', 4.7883, 0.1), C(48, '1"           EMT S.S.D/C  COUPLING', 'RACEWAY', 'E', 0.5454, 0.05),
  C(7, '3/4"       EMT S.S. D/C CONNECTOR', 'RACEWAY', 'E', 0.5, 0.05), C(8, '2"           EMT S.S. D/C CONNECTOR', 'RACEWAY', 'E', 2.5, 0.1),
  C(9, '3"           EMT S.S. D/C CONNECTOR', 'RACEWAY', 'E', 6, 0.15), C(10, '3/4" EMT STRAP 1 HOLE', 'RACEWAY', 'E', 0.2, 0.03),
  C(11, 'TAPCON 1/4" x 1-1/4"', 'RACEWAY', 'E', 0.35, 0.008), C(12, 'JB 1900 BOX', 'RACEWAY', 'E', 1.04, 0.25),
  C(13, '4"X4" BLANK COVER', 'RACEWAY', 'E', 0.804, 0.07), C(14, '3/4" UNISTRUT', 'RACEWAY', 'LF', 2.0, 0.1),
  C(15, '1-5/8"    UNISTRUT', 'RACEWAY', 'LF', 3.175, 0.15), C(16, '2" EMT UNISTRUT STRAP', 'RACEWAY', 'E', 1.2, 0.05),
  C(17, '3" EMT UNISTRUT STRAP', 'RACEWAY', 'E', 1.8, 0.06), C(18, '3/4" EMT UNISTRUT STRAP', 'RACEWAY', 'E', 0.9, 0.04),
  C(19, '1/4" ALL-THREAD', 'RACEWAY', 'LF', 0.5, 0.01), C(20, '1/4" HEX NUT', 'RACEWAY', 'E', 0.06, 0.01),
  C(21, '1/4" FLAT WASHER', 'RACEWAY', 'E', 0.03, 0.005), C(22, '1/4" CONCRETE ANCHOR (DROP-IN)', 'RACEWAY', 'E', 0.55, 0.08),
  C(23, '2"           EMT ELBOW', 'RACEWAY', 'E', 11.32, 0.19), C(24, '3"           EMT ELBOW', 'RACEWAY', 'E', 43.27, 0.25),
  C(25, '16"x16"x16" PULL BOX NEMA-1', 'RACEWAY', 'EA', 131.74, 1.5), C(26, '24"x24"x24" PULL BOX NEMA-1', 'RACEWAY', 'E', 324.87, 2),
  C(27, 'ELECTRICAL TAPE 3/4" x 66FT', 'MISCELLANEOUS', 'E', 1.5, 0, '20-MISC'), C(28, 'WIRE PULLING LUBRICANT 1 QT', 'MISCELLANEOUS', 'E', 9, 0, '20-MISC'),
  C(29, 'WIRE MARKER BOOK', 'MISCELLANEOUS', 'E', 12, 0, '20-MISC'), C(30, '#12 THHN', 'WIRING', 'MLF', 150, 6, '06-WIRE'),
  C(31, '4"           PVC  SLEEVE', 'UNDERGROUND', 'E', 2.5, 0.2, '03-UG'), C(32, '2" CORE DRILLING', 'MISCELLANEOUS', 'E', 5, 0, '20-MISC'),
  C(33, 'RED FIRE CAULK 10.3 OZ TUBE', 'MISCELLANEOUS', 'E', 14.63, 0.1, '20-MISC'), C(34, 'CHILLER CONNECTION', 'SWITCHGEAR', 'E', 0, 6, '05-PANEL'),
  C(35, 'GROUND TESTING', 'LIGHTNING PROTECTION & GROUNDING', 'EA', 0, 2, '07-GND'), C(36, 'DEMO - Receptacles', 'DEMOLITION', 'EA', 0, 0.15, '01-DEMO'),
  C(37, 'AS-BUILT, PRUEBAS Y CIERRE (por proyecto)', 'LABOR', 'E', 0, 8, '20-MISC'),
  C(38, 'LIFT O ANDAMIO — MONTAJE Y MOVIMIENTO (por día)', 'LABOR', 'E', 0, 1, '19-EQUIP'),
  C(39, 'MEGGER TEST FEEDER (per feeder)', 'LABOR', 'EA', 0, 1.5, '05-PANEL'),
  C(40, 'PUESTA EN MARCHA DIMMER 0-10V / SENSOR (por unidad)', 'LABOR', 'E', 0, 0.25, '11-LIGHT'),
  C(41, 'As-Built Drawings', 'PROJECT GENERAL', 'EA', 250, 2, '20-MISC'),
  C(42, 'TERMINACIÓN DE CIRCUITO EN PANEL (por ckt)', 'LABOR', 'E', 0, 0.25, '20-MISC'),
  C(43, 'ROTULADO DE CIRCUITO Y DIRECTORIO DE PANEL (por ckt)', 'LABOR', 'E', 0, 0.1, '20-MISC'),
  C(44, 'BARRERA ICRA / CONTENCIÓN DE POLVO (por barrera)', 'LABOR', 'E', 0, 2, '20-MISC'),
  C(45, '1P 20A BREAKER', 'BREAKERS', 'E', 12, 0.3, '05-PANEL'), C(46, 'DUPLEX RECEPTACLE 20A', 'WIRING DEVICES', 'E', 2.5, 0.3, '10-DEV'),
  C(47, 'DEMO - Light Fixtures', 'DEMOLITION', 'EA', 0, 0.3, '01-DEMO'), C(49, '3/4"       EMT ELBOW', 'RACEWAY', 'E', 1.27, 0.09)
];
const ALIAS = [
  { alias: 'FIRE -STOPPING  SEAL CAULKING', item: 'RED FIRE CAULK 10.3 OZ TUBE', factor: 1 },
  { alias: 'DEMO - Receptacles', item: 'DEMO - Receptacles', factor: 1 }, { alias: 'DEMO - Switches', item: 'DEMO - Switches', factor: 1 },
  { alias: 'CHILLER CONNECTION', item: 'CHILLER CONNECTION', factor: 1 }, { alias: 'GROUND TESTING', item: 'GROUND TESTING', factor: 1 },
  { alias: 'FIRE ALARM TESTING', item: 'FIRE ALARM TESTING', factor: 1 }, { alias: 'MOTOR CONNECTION (3/4-5) HP', item: 'MOTOR CONNECTION (3/4-5) HP', factor: 1 },
  { alias: '12"x48" LED Troffer (recessed)', item: '12"X48" LED TROFFER (RECESSED)', factor: 1 }
];
const ESC = [{ id: 'B', nombre: 'Base', foreman: 45, journeyman: 35, helper: 20, pct_foreman: .2, pct_journeyman: .4, pct_helper: .4,
               benefits: .25, tax_material: .07, overhead_hh: 48, profit: .12 }];
const CFG = { misc_pct: 0.03 };
const NOTAS_S = { 'S:SWITCHGEAR': { d: 'cotizado', f: '2026-10-06' }, 'S:LIGHTING': { d: 'cotizado', f: '2026-10-06' },
  'S:WIRING DEVICES': { d: 'cotizado', f: '2026-10-07' }, 'S:FIRE ALARM': { d: 'cotizado', f: '2026-10-07' }, 'S:GENERATOR': { d: 'cotizado', f: '2026-10-08' } };
// un renglón de Planos (con su partida: Planos siempre la manda)
const T = (id, est, item, cantidad, precio, horas, unidad, extra) => Object.assign({ id, estimado_id: est, item, cantidad, precio, horas, unidad,
  origen: 'takeoff', codigo: '09-COND', orden: id }, extra || {});
const itemsDe = (est, d) => [
  T(d + 0, est, '3/4"       EMT CONDUIT', 300, 0.95, 0.035, 'LF'), T(d + 1, est, '2"           EMT CONDUIT', 200, 4.20, 0.07, 'LF'),
  T(d + 2, est, 'JB 1900 BOX', 10, 1.04, 0.25, 'E'), T(d + 3, est, 'CHILLER CONNECTION', 2, 0, 6, 'E', { codigo: '05-PANEL' }),
  T(d + 4, est, 'MEGGER TEST FEEDER (per feeder)', 5, 0, 1.5, 'EA', { codigo: '05-PANEL' }), T(d + 5, est, '#12 THHN', 2.5, 150, 6, 'MLF', { codigo: '06-WIRE' }),
  T(d + 6, est, '3"           EMT CONDUIT', 150, 8.90, 0.10, 'LF'),
  T(d + 7, est, 'AS-BUILT, PRUEBAS Y CIERRE (por proyecto)', 1, 0, 8, 'E', { origen: 'horas-proyecto', codigo: '20-MISC' })
];
const EST = [
  { id: 47, nombre: '#47 Mariners Hospital Chillers Replacement [EST-2026-047]', cliente: 'Baptist Health', escenario: 'B', modo: 'planos', estado: 'borrador',
    factor: 1, soporte: 'pared', pct_rack: 0, bid_final: null, cero_notas: NOTAS_S, corridas: { '2"           EMT CONDUIT': [120, 80], '3"           EMT CONDUIT': [150] } },
  { id: 48, nombre: '#48 Mariners (unistrut)', cliente: 'Baptist Health', escenario: 'B', modo: 'planos', estado: 'borrador',
    factor: 1, soporte: 'unistrut', pct_rack: 0.5, bid_final: null, cero_notas: {}, corridas: { '2"           EMT CONDUIT': [120, 80] } },
  { id: 49, nombre: '#49 Cocina (remodelación)', cliente: 'Casa', escenario: 'B', modo: 'remodelacion', estado: 'borrador',
    factor: 1, soporte: 'pared', pct_rack: 0, bid_final: null, cero_notas: null }
];
const ITEMS = itemsDe(47, 300).concat(itemsDe(48, 400)).concat([
  Object.assign(T(500, 49, '1P 20A BREAKER', 12, 12, 0.3, 'E'), { origen: 'manual', codigo: null }),
  Object.assign(T(501, 49, 'DUPLEX RECEPTACLE 20A', 20, 2.5, 0.3, 'E'), { origen: 'manual', codigo: null }),
  Object.assign(T(502, 49, '3/4"       EMT CONDUIT', 100, 0.95, 0.035, 'LF'), { origen: 'manual', codigo: null })
]);
const DATOS = () => JSON.parse(JSON.stringify({ catalogo: CAT, alias: ALIAS, escenarios: ESC, config: CFG, estimados: EST, items: ITEMS,
  ensambles: [], ensambleItems: [], estEnsambles: [], generales: [], horasTodas: [], recetas: [] }));

// (P1, 17/12) un estimado de prueba SIN los renglones de la tabla de la puerta (§4.5): si no, saldrían «ya contado»
EST.push({ id: 50, nombre: '#50 Prueba de la puerta', cliente: 'Prueba', escenario: 'B', modo: 'planos', estado: 'borrador', factor: 1,
           soporte: 'pared', pct_rack: 0, bid_final: null, cero_notas: {} });
ITEMS.push(T(600, 50, '#12 THHN', 1, 150, 6, 'MLF', { codigo: '06-WIRE' }));

// Los números de la v319 (antes de este cambio) de los estimados 47, 48 y 49: el bid, las horas, el material,
// los automáticos y las horas del proyecto propuestas. Sacados con la app de la rama ANTES de tocar nada.
const V319 = {"47":{"bid":15401.93,"horas":107.74,"mat":4405.02,"autos":["3/4\" EMT S.S. D/C COUPLING|30|0.4336|coupling","2\" EMT S.S. D/C COUPLING|20|1.6629|coupling","3\" EMT S.S. D/C COUPLING|15|4.7883|coupling","3/4\" EMT S.S. D/C CONNECTOR|20|0.5|conector","2\" EMT S.S. D/C CONNECTOR|4|2.5|conector","3\" EMT S.S. D/C CONNECTOR|2|6|conector","4\"X4\" BLANK COVER|3|0.804|tapaciega","16\"x16\"x16\" PULL BOX NEMA-1|1|131.74|pullbox","24\"x24\"x24\" PULL BOX NEMA-1|1|324.87|pullbox","2\" EMT ELBOW|4|11.32|emt90G","3\" EMT ELBOW|2|43.27|emt90G","3/4\" EMT STRAP 1 HOLE|30|0.2|strap1h","2\" EMT UNISTRUT STRAP|22|1.2|ustrapG","3\" EMT UNISTRUT STRAP|16|1.8|ustrapG","TAPCON 1/4\" x 1-1/4\"|136|0.35|tapcon+tapconG","3/4\" UNISTRUT|22|2|strutFino","1-5/8\" UNISTRUT|16|3.175|strutDeep","ELECTRICAL TAPE 3/4\" x 66FT|5|1.5|tape","WIRE PULLING LUBRICANT 1 QT|3|9|grasa","WIRE MARKER BOOK|1|12|libreta"],"horasProp":["terminacion:0:0","rotulado:0:0","arranque:0:0","icra:1:0","cierre:1:1"]},"48":{"bid":17267.2,"horas":126.33,"mat":4458.36,"autos":["3/4\" EMT S.S. D/C COUPLING|30|0.4336|coupling","2\" EMT S.S. D/C COUPLING|20|1.6629|coupling","3\" EMT S.S. D/C COUPLING|15|4.7883|coupling","3/4\" EMT S.S. D/C CONNECTOR|20|0.5|conector","2\" EMT S.S. D/C CONNECTOR|4|2.5|conector","3\" EMT S.S. D/C CONNECTOR|2|6|conector","4\"X4\" BLANK COVER|3|0.804|tapaciega","16\"x16\"x16\" PULL BOX NEMA-1|1|131.74|pullbox","2\" EMT ELBOW|4|11.32|emt90G","3\" EMT ELBOW|2|43.27|emt90G","3/4\" EMT UNISTRUT STRAP|18|0.9|ustrap","2\" EMT UNISTRUT STRAP|23|1.2|ustrap+ustrapG","3\" EMT UNISTRUT STRAP|17|1.8|ustrap+ustrapG","3/4\" UNISTRUT|11|2|strutFino","1-5/8\" UNISTRUT|90|3.175|strutDeep+strut","TAPCON 1/4\" x 1-1/4\"|37|0.35|tapconG","1/4\" ALL-THREAD|244|0.5|varilla","1/4\" HEX NUT|163|0.06|tuerca","1/4\" FLAT WASHER|163|0.03|arandela","1/4\" CONCRETE ANCHOR (DROP-IN)|82|0.55|ancla","ELECTRICAL TAPE 3/4\" x 66FT|5|1.5|tape","WIRE PULLING LUBRICANT 1 QT|3|9|grasa","WIRE MARKER BOOK|1|12|libreta"],"horasProp":["terminacion:0:0","rotulado:0:0","arranque:0:0","icra:1:0","cierre:1:1"]},"49":{"bid":1767.77,"horas":14.33,"mat":335.24,"autos":["3/4\" EMT S.S. D/C COUPLING|10|0.4336|coupling","JB 1900 BOX|1|1.04|cajapaso","4\"X4\" BLANK COVER|1|0.804|tapaciega","3/4\" EMT STRAP 1 HOLE|10|0.2|strap1h","TAPCON 1/4\" x 1-1/4\"|20|0.35|tapcon"],"horasProp":["terminacion:12:0","rotulado:12:0","demo:20:0","demo_luz:0:0","arranque:0:0","icra:1:0","cierre:1:0"]}};

// ---- el bloque del ejemplo 1 de DUENOS-CONTEO.md §9, con la base del #47 de esta prueba ----
const BASE47 = { filas: '300:300,301:200,302:10,303:2,304:5,305:2.5,306:150', recetas: '' };
const P = (id, familia, nombre, extra) => Object.assign({ id, familia, nombre, catalogo: null, unidad: 'E', cantidad: 1, horas: 1,
  razon: 'Lo pide la hoja.', donde: 'E-201', confianza: 0.7, chat: null, nota_anterior: null }, extra || {});
const bloque1 = () => ({
  formato: 'mxp-revision', v: 1, estimado: 47, el: '2026-12-18T15:04Z', por: 'claude-code', hojas: ['E-001', 'E-101', 'E-201', 'E-501'],
  nota: 'Leí #47 Mariners Hospital Chillers Replacement, 7 renglones de Planos, sin recetas.',
  base: Object.assign({}, BASE47),
  propuestas: [
    P('r1', 'firestop', 'RED FIRE CAULK 10.3 OZ TUBE', { catalogo: 'RED FIRE CAULK 10.3 OZ TUBE', cantidad: 6, horas: 0.1, chat: 'si',
      razon: 'Los 2 feeders nuevos cruzan el muro de 2 h del cuarto eléctrico.', donde: 'E-201, nota 7: muro rated 2 h' }),
    P('r2', 'perforacion', '4" CORE DRILLING', { cantidad: 4, horas: 1.5, chat: 'si', razon: 'El tubo de 3-1/2" pide un hueco de 4".', donde: 'E-201, detalle 3' }),
    P('r3', 'sleeve', '4" PVC SLEEVE', { catalogo: '4" PVC SLEEVE', cantidad: 4, horas: 0.2, chat: 'no', donde: 'E-201, detalle 3' }),
    P('r4', 'soporte_especial', 'H-FRAME FOR DISCONNECT (ROOF)', { cantidad: 2, horas: 4, donde: 'E-501, detalle 5' }),
    P('r5', 'prueba_especial', 'INFRARED SCAN (NETA)', { cantidad: 1, horas: 4, donde: 'E-001, nota general 12' })
  ],
  dudas: [
    { id: 'd1', tipo: 'conteo', texto: 'En E-101 veo 3 disconnects de 600 A y el conteo tiene 2.', donde: 'E-101, techo' },
    { id: 'd2', tipo: 'entrada', texto: 'El soporte es pared y los feeders del techo van en trapecio: ¿subes el % en trapecio?', donde: 'E-201' },
    { id: 'd3', tipo: 'alcance', texto: 'La nota 12 pide la termografía con reporte NETA: ¿la hace un tercero?', donde: 'E-001' }
  ]
});
const texto = b => 'MXP-REVISION v1 — copia el bloque entero y pégalo en «Revisión del conteo (Claude)» del estimado #' + b.estimado + '.\n```json\n'
  + JSON.stringify(b, null, 2) + '\n```\n';

(async () => {
  await new Promise(r => srv.listen(8896, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block' });
  try { await ctx.grantPermissions(['clipboard-read', 'clipboard-write'], { origin: 'http://localhost:8896' }); } catch { /* sin permisos: se prueba la caja */ }
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 200)));
  p.on('dialog', d => d.accept());   // confirmar(): con un robot, son los cuadros del navegador
  await p.goto('http://localhost:8896/index.html'); await p.waitForTimeout(500);
  const DATOS = () => JSON.parse(JSON.stringify({ catalogo: CAT, alias: ALIAS, escenarios: ESC, config: CFG, estimados: EST, items: ITEMS,
    ensambles: [], ensambleItems: [], estEnsambles: [], generales: [], horasTodas: [], recetas: [] }));
  // la base de mentira: MXP_DB contesta desde window.__bd (nada sale a la nube)
  const ponBase = d => p.evaluate(d => {
    const copia = o => JSON.parse(JSON.stringify(o));
    window.__bd = d; window.__llamadas = { crear: [], cambiar: [] };
    let seq = 9900;
    Object.assign(window.MXP_DB, {
      cargarEstimador: async () => copia(window.__bd),
      cargarPropuestas: async () => ({ propuestas: [], opciones: [] }),
      crearItemEstimado: async fila => {
        await new Promise(r => setTimeout(r, 40));
        const r = Object.assign({ id: ++seq }, copia(fila)); window.__bd.items.push(r); window.__llamadas.crear.push(copia(r)); return [copia(r)];
      },
      cambiarEstimado: async (id, cambios) => {
        const e = window.__bd.estimados.find(x => x.id === id); Object.assign(e, copia(cambios)); window.__llamadas.cambiar.push(copia(cambios)); return [copia(e)];
      },
      eliminarItemEstimado: async id => { window.__bd.items = window.__bd.items.filter(i => String(i.id) !== String(id)); return null; },
      cambiarItemEstimado: async (id, c) => { const i = window.__bd.items.find(x => String(x.id) === String(id)); Object.assign(i, copia(c)); return [copia(i)]; },
      cambiarItemCatalogo: async () => null,
      // (P1, 17/12, rp2) lo que se relee de la base justo antes de escribir; window.__falla.leer = true hace que falle
      leerNotasEstimado: async id => { if ((window.__falla || {}).leer) throw new Error('sin red'); const e = window.__bd.estimados.find(x => x.id === id); return e ? copia({ id: e.id, cero_notas: e.cero_notas }) : null; },
      itemsRevisionDe: async id => { if ((window.__falla || {}).leer) throw new Error('sin red'); return copia(window.__bd.items.filter(i => i.estimado_id === id && i.origen === 'revision-conteo')); }
    });
    window.__falla = {};
    window.MXP_PRUEBA.revision.olvida();
    window.MXP_PRUEBA.e0.datos(copia(d));
  }, d);
  // el panel del estimador no está a la vista en la prueba: se fuerza (como en e42), para pulsar y escribir como lo haría Edgar
  const abre = id => p.evaluate(id => {
    window.MXP_PRUEBA.e0.editor(id);
    const pan = document.getElementById('estimador-panel');
    document.querySelectorAll('body > *').forEach(x => { if (!x.contains(pan) && x.tagName !== 'DIALOG') x.style.display = 'none'; });
    let e = pan; while (e && e !== document.body) { e.hidden = false; e.style.display = 'block'; e.style.visibility = 'visible'; e.style.opacity = 1; e = e.parentElement; }
  }, id);
  const espera = async (fn, arg) => { await p.waitForFunction(fn, arg, { timeout: 6000 }); await p.waitForTimeout(150); };
  const bd = () => p.evaluate(() => JSON.parse(JSON.stringify(window.__bd)));
  const htmlDe = sel => p.evaluate(s => { const e = document.querySelector(s); return e ? e.outerHTML : null; }, sel);
  const textoDe = sel => p.evaluate(s => { const e = document.querySelector(s); return e ? e.innerText : null; }, sel);
  const hay = sel => p.evaluate(s => !!document.querySelector(s), sel);
  // la caja de pegar va plegada («Pegar la revisión de Claude» / «Pegar otra revisión»): se abre como la abriría Edgar
  const abrePegar = () => p.evaluate(() => { const b = document.getElementById('btn-rev-caja'); if (b) b.click(); document.querySelectorAll('#rev-otra').forEach(d => { d.open = true; }); });

  ok('el módulo RevisionConteo está en la página (js/revision.js antes de app.js) y en Node (UMD)',
    await p.evaluate(() => window.MXP_PRUEBA.revision.modulo() && typeof window.RevisionConteo.lee === 'function') && typeof RevisionConteo.guardia === 'function');

  /* ===================== 1. LA PUERTA ===================== */
  sec('1 · La puerta (DUENOS-CONTEO.md §4.5), con las reglas de la v319 y los alias reales');
  const CASOS = [
    // [familia, nombre, estimado, paso|'pasa', dueno, trozo del porque]
    ['sleeve', '4" PVC SLEEVE', 50, 'pasa'],
    ['perforacion', '2" CORE DRILLING', 50, 'pasa'],
    ['firestop', 'RED FIRE CAULK 10.3 OZ TUBE', 50, 'pasa'],
    ['soporte_especial', 'H-FRAME FOR DISCONNECT', 50, 'pasa'],
    ['firestop', '1" EMT COUPLING', 50, 3, 'regla', 'regla «Acoples»'],
    ['sleeve', 'SET SCREW COUPLING', 50, 3, 'regla', 'red de palabras «COUPLING»'],
    ['soporte_especial', '1-5/8" UNISTRUT', 50, 3, 'regla', 'regla «Unistrut deep por apoyo (EMT 3" a 4")»'],
    ['soporte_especial', 'JB 1900 BOX', 50, 3, 'regla', 'regla «Cajas de paso»'],
    ['soporte_especial', '4 SQ BOX', 50, 3, 'planos', 'caja'],
    ['perforacion', '3/4" EMT CONDUIT', 50, 3, 'planos', 'tubo'],
    ['soporte_especial', 'DEMO - Receptacles', 50, 5, 'planos', 'alias de Bluebeam'],
    ['prueba_especial', 'CHILLER CONNECTION', 50, 5, 'planos', 'alias de Bluebeam («CHILLER CONNECTION»)'],
    ['prueba_especial', 'GROUND TESTING', 50, 5, 'planos', 'alias de Bluebeam («GROUND TESTING»)'],
    ['prueba_especial', 'AS-BUILT, PRUEBAS Y CIERRE', 50, 4, 'horas', 'AS-BUILT, PRUEBAS Y CIERRE'],
    ['soporte_especial', 'LIFT O ANDAMIO', 50, 4, 'otros-gastos', 'Otros gastos'],
    ['prueba_especial', 'MEGGER TEST FEEDER', 47, 2, 'planos', 'ya contado (Planos), renglón 304'],
    ['demolicion', 'DEMO - Switches', 50, 1, 'no-ia', 'no está en la lista blanca'],
    ['firestop', '4" PVC SLEEVE', 50, 6, 'nombre', 'no tiene ninguna palabra de «Firestop»'],
    ['soporte_especial', 'LED TROFFER SEISMIC SUPPORT', 50, 5, 'planos', 'luces («TROFFER»)'],
    ['soporte_especial', 'SEISMIC BRACING KIT W/ CONCRETE ANCHOR', 50, 3, 'regla', 'regla «Anclas 1/4»'],
    ['prueba_especial', 'PUESTA EN MARCHA DIMMER 0-10V', 50, 4, 'horas', 'PUESTA EN MARCHA'],
    ['soporte_especial', 'ROOF BLOCKS FOR CONDUIT', 50, 3, 'planos', 'tubo']
  ];
  const correPuerta = async (cfgCons) => {
    const d = DATOS(); if (cfgCons !== undefined) d.config = Object.assign({}, d.config, { consumibles: cfgCons });
    await ponBase(d);
    return p.evaluate(casos => casos.map(([familia, nombre, estId]) => {
      const f = window.MXP_PRUEBA.revision.prepara({ propuestas: [{ id: 'r1', familia, nombre, catalogo: null, unidad: 'E', cantidad: 2, horas: 1, chat: null }] }, estId)[0];
      return { ok: f.ok, paso: f.paso, dueno: f.dueno, porque: f.porque, pareja: f.pareja ? f.pareja.item : null, precio: f.precio, horas: f.horas,
               avisos: f.avisos, sug: f.sugerencias };
    }), CASOS);
  };
  const res1 = await correPuerta();
  CASOS.forEach(([familia, nombre, , paso, dueno, trozo], i) => {
    const r = res1[i];
    if (paso === 'pasa') ok(`pasa: ${nombre} (${familia})`, r.ok, r.ok ? (r.pareja || 'sin pareja') : r.paso + ' ' + r.dueno + ' ' + r.porque);
    else ok(`${nombre} (${familia}) → paso ${paso}, ${dueno}`, !r.ok && r.paso === paso && r.dueno === dueno && r.porque.indexOf(trozo) >= 0,
      r.ok ? 'pasó' : r.paso + ' ' + r.dueno + ' · ' + r.porque);
  });
  const rs = res1[0], rc = res1[1], rf = res1[2], rh = res1[3];
  ok('4" PVC SLEEVE casa con «4"  PVC  SLEEVE» del catálogo (los espacios no importan)', rs.pareja && rs.pareja.replace(/\s+/g, ' ') === '4" PVC SLEEVE', rs.pareja);
  ok('2" CORE DRILLING casa con su fila del catálogo y lleva sus 0 h (las horas del catálogo mandan) con el aviso horas_catalogo',
    rc.pareja === '2" CORE DRILLING' && rc.horas === 0 && rc.avisos.some(a => a.tipo === 'horas_catalogo' && a.catalogo === 0 && a.claude === 1), JSON.stringify(rc.avisos));
  ok('RED FIRE CAULK pasa con el aviso del alias viejo de Bluebeam («FIRE -STOPPING  SEAL CAULKING»)',
    rf.avisos.some(a => a.tipo === 'alias' && a.alias === 'FIRE -STOPPING  SEAL CAULKING'), JSON.stringify(rf.avisos));
  ok('H-FRAME FOR DISCONNECT: sin pareja en el catálogo → $0 con las horas de Claude, y ninguna sugerencia que no pase la puerta',
    rh.pareja === null && rh.precio === 0 && rh.horas === 1 && rh.sug.length === 0, JSON.stringify(rh));
  // (P1, 17/12, arreglo de la medida) antes «4" CORE DRILLING» sugería «2" CORE DRILLING»: es OTRA medida y ya no se ofrece
  const sug4 = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [{ id: 'r1', familia: 'perforacion', nombre: '4" CORE DRILLING', catalogo: null, unidad: 'E', cantidad: 4, horas: 1.5 }] }, 50)[0]);
  ok('4" CORE DRILLING: sin pareja y SIN sugerencias (el único core drill del catálogo es de 2": otra medida; las de 4" que no son core drill no pasarían)',
    sug4.ok && !sug4.pareja && sug4.sugerencias.length === 0, JSON.stringify(sug4.sugerencias));
  const sug2 = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [{ id: 'r1', familia: 'perforacion', nombre: '2" CORE DRILL', catalogo: null, unidad: 'E', cantidad: 4, horas: 1.5 }] }, 50)[0]);
  ok('…y «2" CORE DRILL» (la misma medida) sí sugiere «2" CORE DRILLING»', sug2.ok && !sug2.pareja && JSON.stringify(sug2.sugerencias) === JSON.stringify(['2" CORE DRILLING']), JSON.stringify(sug2.sugerencias));
  const parecido = await p.evaluate(() => {
    const d = window.MXP_PRUEBA.revision;
    return d.prepara({ propuestas: [{ id: 'r1', familia: 'firestop', nombre: 'FIRESTOP SEALANT 3M CP25', catalogo: null, unidad: 'E', cantidad: 1, horas: 0.1 }] }, 50)[0];
  });
  ok('un firestop nuevo pasa, sin pareja (otro firestop → $0 por cotizar) y con «¿es lo mismo?» si ya hay otro firestop en el estimado',
    parecido.ok && !parecido.pareja, parecido.porque || 'pasa');
  // con un firestop en el estimado: aviso de parecido
  const parec2 = await p.evaluate(() => {
    const d = JSON.parse(JSON.stringify(window.__bd));
    d.items.push({ id: 601, estimado_id: 50, item: 'RED FIRE CAULK 10.3 OZ TUBE', cantidad: 3, precio: 14.63, horas: 0.1, unidad: 'E', origen: 'manual', codigo: null });
    window.MXP_PRUEBA.e0.datos(d);
    return window.MXP_PRUEBA.revision.prepara({ propuestas: [{ id: 'r1', familia: 'firestop', nombre: 'FIRESTOP SEALANT 3M CP25', catalogo: null, unidad: 'E', cantidad: 1, horas: 0.1 },
      { id: 'r2', familia: 'firestop', nombre: 'RED FIRE CAULK 10.3 OZ TUBE', catalogo: null, unidad: 'E', cantidad: 1, horas: 0.1 }] }, 50);
  });
  ok('…y con un RED FIRE CAULK puesto a mano, el FIRESTOP SEALANT sale con «¿es lo mismo que «RED FIRE CAULK…» (renglón 601)?»',
    parec2[0].ok && parec2[0].avisos.some(a => a.tipo === 'parecido' && a.fila === 601), JSON.stringify(parec2[0].avisos));
  ok('…y el mismo RED FIRE CAULK otra vez sale «Ya está (renglón 601)»', !parec2[1].ok && parec2[1].paso === 2 && parec2[1].dueno === 'ya-esta' && /renglón 601/.test(parec2[1].porque), parec2[1].porque);
  // la pareja también pasa por la puerta: un catálogo «de mentira» de Claude no cuela una pieza de regla
  await ponBase(DATOS());
  const parejaMala = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [
    { id: 'r1', familia: 'sleeve', nombre: '4" SLEEVE', catalogo: '3/4"       EMT S.S. D/C COUPLING', unidad: 'E', cantidad: 1, horas: 0.2 },
    { id: 'r2', familia: 'sleeve', nombre: '4" SLEEVE', catalogo: 'NO EXISTE EN EL CATALOGO', unidad: 'E', cantidad: 1, horas: 0.2 }] }, 50));
  ok('la pareja que da Claude también pasa la puerta: un sleeve con pareja «EMT COUPLING» sale con la regla «Acoples»',
    !parejaMala[0].ok && parejaMala[0].dueno === 'regla' && /Acoples/.test(parejaMala[0].porque), parejaMala[0].porque);
  ok('una pareja que no está en el catálogo deja el aviso catalogo_no_esta y se busca por el nombre',
    parejaMala[1].ok && parejaMala[1].avisos.some(a => a.tipo === 'catalogo_no_esta'), JSON.stringify(parejaMala[1].avisos));
  // lo mismo con la tabla de consumibles cambiada (config_estimador.consumibles), como objeto y como texto JSON
  for (const forma of ['objeto', 'texto']) {
    const cons = { coupling: { nom: 'Coples EMT', busca: ['EMT', 'CPLG'] } };
    const res2 = await correPuerta(forma === 'texto' ? JSON.stringify(cons) : cons);
    const iguales = CASOS.every(([, nombre, , paso, dueno], i) => {
      const r = res2[i];
      if (paso === 'pasa') return r.ok;
      return !r.ok && r.paso === paso && r.dueno === dueno;
    });
    ok(`tabla de consumibles cambiada (${forma}): todos los casos salen con el mismo paso y el mismo dueño`, iguales);
    const cplg = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [{ id: 'r1', familia: 'soporte_especial', nombre: '1" EMT CPLG', catalogo: null, unidad: 'E', cantidad: 1, horas: 0.1 }] }, 50)[0]);
    ok(`…y «1" EMT CPLG» sale con la regla que puso Edgar: «Coples EMT» (${forma})`, !cplg.ok && cplg.paso === 3 && cplg.dueno === 'regla' && /regla «Coples EMT»/.test(cplg.porque), cplg.porque);
  }

  /* ===================== 2. NO CHOCAN (y el cinturón) ===================== */
  sec('2 · No chocan: los automáticos y las horas del proyecto no se mueven al añadir lo aceptado');
  await ponBase(DATOS());
  const choque = await p.evaluate(() => {
    const M = window.MXP_PRUEBA, Rv = window.RevisionConteo;
    const r2 = v => Math.round(v * 100) / 100;
    const firma = c => c.autos.map(a => [a.item.replace(/\s+/g, ' ').trim(), r2(a.cantidad), a.precio, (a.reglaIds || []).join('+')].join('|')).join('\n');
    const out = {};
    for (const estId of [47, 48]) {
      const d = JSON.parse(JSON.stringify(window.__bd));
      M.e0.datos(d);
      const est = d.estimados.find(e => e.id === estId);
      const antes = M.e0.calcula(est);
      const hAntes = JSON.stringify(M.e0.horas(antes.items, est, d.config).filas);
      // lo aceptado: firestop con pareja, core drill sin pareja, sleeve con pareja, H-frame sin pareja
      const filas = M.revision.prepara({ propuestas: [
        { id: 'r1', familia: 'firestop', nombre: 'RED FIRE CAULK 10.3 OZ TUBE', catalogo: null, unidad: 'E', cantidad: 6, horas: 0.1 },
        { id: 'r2', familia: 'perforacion', nombre: '4" CORE DRILLING', catalogo: null, unidad: 'E', cantidad: 4, horas: 1.5 },
        { id: 'r3', familia: 'sleeve', nombre: '4" PVC SLEEVE', catalogo: null, unidad: 'E', cantidad: 4, horas: 0.2 },
        { id: 'r4', familia: 'soporte_especial', nombre: 'H-FRAME FOR DISCONNECT', catalogo: null, unidad: 'E', cantidad: 2, horas: 4 }] }, estId);
      const nuevos = filas.map((f, k) => Object.assign({ id: 7000 + k }, Rv.renglon(f, f.prop.cantidad, estId)));
      d.items = d.items.concat(nuevos); M.e0.datos(d);
      const despues = M.e0.calcula(est);
      const hDespues = JSON.stringify(M.e0.horas(despues.items, est, d.config).filas);
      const sumaMat = nuevos.reduce((t, x) => t + x.cantidad * x.precio, 0), sumaH = nuevos.reduce((t, x) => t + x.cantidad * x.horas, 0);
      out[estId] = { pasan: filas.every(f => f.ok), autosIguales: firma(antes) === firma(despues), nAutos: antes.autos.length,
        horasIguales: hAntes === hDespues, dMat: r2(despues.matPropio - antes.matPropio), sumaMat: r2(sumaMat),
        dH: r2(despues.horasBase - antes.horasBase), sumaH: r2(sumaH), sube: despues.bid > antes.bid,
        avisosIguales: JSON.stringify(antes.consAvisos) === JSON.stringify(despues.consAvisos) };
    }
    return out;
  });
  for (const [estId, nom] of [[47, 'soporte de pared'], [48, 'unistrut con 50 % en trapecio']]) {
    const x = choque[estId];
    ok(`#${estId} (${nom}): las 4 aceptadas pasan la puerta`, x.pasan);
    ok(`#${estId} (${nom}): los ${x.nAutos} automáticos salen idénticos (mismas reglas, cantidades y precios)`, x.autosIguales && x.avisosIguales);
    ok(`#${estId} (${nom}): las horas del proyecto propuestas no se mueven`, x.horasIguales);
    ok(`#${estId} (${nom}): el material sube solo por lo aceptado (${x.dMat} = ${x.sumaMat}) y las horas igual (${x.dH} = ${x.sumaH})`,
      x.dMat === x.sumaMat && x.dH === x.sumaH && x.sube);
  }
  const cinturon = await p.evaluate(() => {
    const M = window.MXP_PRUEBA;
    const firma = c => c.autos.map(a => a.item + '|' + a.cantidad + '|' + a.precio).join('\n');
    const d0 = JSON.parse(JSON.stringify(window.__bd));
    const corre = (estId, fila) => {
      const d = JSON.parse(JSON.stringify(d0)); if (fila) d.items.push(fila); M.e0.datos(d);
      const est = d.estimados.find(e => e.id === estId), c = M.e0.calcula(est);
      return { autos: firma(c), horas: JSON.stringify(M.e0.horas(c.items, est, d.config).filas) };
    };
    const cpl = origen => ({ id: 7100, estimado_id: 47, item: '3/4"       EMT S.S. D/C COUPLING', cantidad: 10, precio: 0.4336, horas: 0.045, unidad: 'E', origen, codigo: null });
    const cpl1 = origen => ({ id: 7101, estimado_id: 47, item: '1" EMT COUPLING', cantidad: 10, precio: 0, horas: 0.05, unidad: 'E', origen, codigo: null });
    const brk = origen => ({ id: 7102, estimado_id: 49, item: '1P 20A BREAKER', cantidad: 10, precio: 12, horas: 0.3, unidad: 'E', origen, codigo: null });
    const cierre = origen => ({ id: 7103, estimado_id: 49, item: 'AS-BUILT, PRUEBAS Y CIERRE (por proyecto)', cantidad: 1, precio: 0, horas: 8, unidad: 'E', origen, codigo: null });
    const b47 = corre(47), b49 = corre(49);
    return {
      cplRev: corre(47, cpl('revision-conteo')).autos === b47.autos, cplMano: corre(47, cpl('manual')).autos === b47.autos,
      cpl1Rev: corre(47, cpl1('revision-conteo')).autos === b47.autos,
      brkRev: corre(49, brk('revision-conteo')).horas === b49.horas, brkMano: corre(49, brk('manual')).horas === b49.horas,
      cierreRev: corre(49, cierre('revision-conteo')).horas === b49.horas, cierreMano: corre(49, cierre('manual')).horas === b49.horas,
      directo: M.revision.paraReglas([{ origen: 'revision-conteo' }, { origen: 'takeoff' }, { origen: null }, null]).length,
      motor: M.e0.consumibles([{ item: '3/4"       EMT CONDUIT', cantidad: 100, unidad: 'LF', origen: 'takeoff' },
        { item: '3/4"       EMT S.S. D/C COUPLING', cantidad: 10, unidad: 'E', origen: 'revision-conteo' }], { soporte: 'pared' }, {})
        .autos.filter(a => /COUPLING/.test(a.item)).map(a => a.cantidad).join(',')
    };
  });
  ok('el cinturón: un «3/4" EMT COUPLING» forzado con origen revision-conteo NO mueve los automáticos', cinturon.cplRev);
  ok('…(la prueba muerde: el mismo renglón puesto a mano SÍ los mueve: descuenta los acoples)', !cinturon.cplMano);
  ok('…y el «1" EMT COUPLING» del diseño, forzado como revision-conteo, tampoco', cinturon.cpl1Rev);
  ok('el cinturón: 10 breakers forzados como revision-conteo NO mueven las horas propuestas (terminación, rotulado)', cinturon.brkRev);
  ok('…(y puestos a mano, sí)', !cinturon.brkMano);
  ok('…y un «AS-BUILT» forzado como revision-conteo no cuenta como «ya está» en las horas del proyecto (a mano, sí)', cinturon.cierreRev && !cinturon.cierreMano);
  ok('el filtro del cinturón es uno: deja fuera solo el origen «revision-conteo»', cinturon.directo === 3, cinturon.directo);
  ok('el motor llamado directo (autosConsumibles) también lo aplica: 100 ft de 3/4" siguen pidiendo sus 10 acoples', cinturon.motor === '10', cinturon.motor);

  /* ===================== 3. LA BASE ===================== */
  sec('3 · La base: qué deja la revisión vieja y qué no');
  ok('la base del #47 es la del SELECT: id:cantidad de Planos, sin el renglón horas-proyecto',
    JSON.stringify(await p.evaluate(() => window.MXP_PRUEBA.revision.base(47))) === JSON.stringify(BASE47));
  // #40 de DUENOS-CONTEO.md §8.5, desordenado y con un manual, un revision-conteo y un origen null de más
  const F40 = '214:27.774,215:6039,216:95,217:47,218:7,219:7,220:31,221:7,222:2,223:162,224:25,225:23,226:20,227:3';
  const items40 = F40.split(',').map(x => { const [id, q] = x.split(':'); return { id: Number(id), cantidad: id === '215' ? '6039.00' : Number(q), origen: id === '216' ? 'takeoff-receta' : id === '217' ? 'cotizacion-cuota' : 'takeoff' }; })
    .reverse().concat([{ id: 230, cantidad: 3, origen: 'manual' }, { id: 231, cantidad: 2, origen: 'revision-conteo' }, { id: 232, cantidad: 1, origen: null }, { id: 233, cantidad: 1, origen: 'horas-proyecto' }]);
  const b40 = RevisionConteo.baseDe(items40, [{ id: 8, cantidad: 3, pies: null, sin_lineales: false }, { id: 7, cantidad: '68.00', pies: null, sin_lineales: false }]);
  ok('baseDe con los renglones del #40 (desordenados, con manual, revision-conteo, horas-proyecto y origen null de más) da lo mismo que el SELECT',
    b40.filas === F40 && b40.recetas === '7:68::0,8:3::0', b40.filas.slice(0, 40) + '… / ' + b40.recetas);
  const CB = RevisionConteo.comparaBase, f = (x, y) => ({ filas: x, recetas: y || '' });
  ok('comparaBase: «12.50» = 12.5', CB(f('1:12.50'), f('1:12.5')));
  ok('comparaBase: el orden no importa', CB(f('1:12,2:3'), f('2:3,1:12')));
  ok('comparaBase: pies vacíos = 0 («7:68::0» = «7:68:0:0»), y sin_lineales cuenta («7:68::0» ≠ «7:68::1»)',
    CB(f('', '7:68::0'), f('', '7:68:0:0')) && !CB(f('', '7:68::0'), f('', '7:68::1')));
  ok('comparaBase: un id de más o de menos → distinta; forma rara («1:12;») → distinta; id repetido → distinta',
    !CB(f('1:12'), f('1:12,2:3')) && !CB(f('1:12,2:3'), f('1:12')) && !CB(f('1:12;'), f('1:12;')) && !CB(f('1:1,1:1'), f('1:1,1:1')));
  // con un R:conteo guardado en el #47: qué lo deja viejo
  const guardado = await (async () => { await ponBase(DATOS()); return p.evaluate(t => window.MXP_PRUEBA.revision.guardable(t, 47, '2026-12-18T15:41:00Z'), texto(bloque1())); })();
  ok('lo que se guardaría: el bloque leído + guardado + rechazadas + decisiones (r3 «no» del chat)',
    guardado.formato === 'mxp-revision' && guardado.guardado === '2026-12-18T15:41Z' && Array.isArray(guardado.rechazadas) && guardado.rechazadas.length === 0
    && guardado.decisiones.r3 && guardado.decisiones.r3.d === 'no' && guardado.decisiones.r3.de === 'chat' && Object.keys(guardado.decisiones).length === 1,
    JSON.stringify(guardado.decisiones));
  const conRev = (cambia) => { const d = DATOS(); d.estimados.find(e => e.id === 47).cero_notas = Object.assign({}, NOTAS_S, { 'R:conteo': guardado }); if (cambia) cambia(d); return d; };
  const vieja = async (cambia, estId) => { await ponBase(conRev(cambia)); return p.evaluate(id => { const r = window.MXP_PRUEBA.revision.resumen(id); return r ? { vieja: r.vieja, porque: r.porque_vieja, n: r.porDecidir } : null; }, estId || 47); };
  const v0 = await vieja();
  ok('recién guardada, al día: 4 por decidir (r1, r2, r4 y r5; r3 va a «No va»)', v0 && !v0.vieja && v0.n === 4, JSON.stringify(v0));
  const VIEJAS = [
    ['una cantidad de Planos cambiada', d => { d.items.find(i => i.id === 300).cantidad = 310; }],
    ['un renglón de Planos borrado', d => { d.items = d.items.filter(i => i.id !== 302); }],
    ['un renglón de Planos añadido', d => { d.items.push(T(320, 47, '1P 20A BREAKER', 4, 12, 0.3, 'E')); }],
    ['una receta añadida', d => { d.estEnsambles.push({ id: 9, estimado_id: 47, ensamble_id: 1, cantidad: 2, pies: null, sin_lineales: true }); }]
  ];
  for (const [nom, cambia] of VIEJAS) { const v = await vieja(cambia); ok(`con ${nom} → vieja`, v && v.vieja && /el conteo cambió/.test(v.porque), JSON.stringify(v)); }
  const conReceta = d => d.estEnsambles.push({ id: 9, estimado_id: 47, ensamble_id: 1, cantidad: 2, pies: null, sin_lineales: true });
  const revConReceta = JSON.parse(JSON.stringify(guardado)); revConReceta.base.recetas = '9:2::1';
  await ponBase((() => { const d = conRev(conReceta); d.estimados.find(e => e.id === 47).cero_notas['R:conteo'] = revConReceta; return d; })());
  ok('con una receta en la base, la misma receta → al día', !(await p.evaluate(() => window.MXP_PRUEBA.revision.resumen(47))).vieja);
  await ponBase((() => { const d = conRev(conReceta); d.estimados.find(e => e.id === 47).cero_notas['R:conteo'] = revConReceta; d.estEnsambles[0].pies = 40; return d; })());
  ok('…y con los pies de esa receta cambiados → vieja', (await p.evaluate(() => window.MXP_PRUEBA.revision.resumen(47))).vieja);
  const AL_DIA = [
    ['un renglón manual añadido', d => { d.items.push({ id: 330, estimado_id: 47, item: 'WIRE MARKER BOOK', cantidad: 1, precio: 12, horas: 0, unidad: 'E', origen: 'manual', codigo: null }); }],
    ['un renglón horas-proyecto añadido', d => { d.items.push({ id: 331, estimado_id: 47, item: 'BARRERA ICRA / CONTENCIÓN DE POLVO (por barrera)', cantidad: 1, precio: 0, horas: 2, unidad: 'E', origen: 'horas-proyecto', codigo: null }); }],
    ['un renglón revision-conteo añadido', d => { d.items.push({ id: 332, estimado_id: 47, item: 'RED FIRE CAULK 10.3 OZ TUBE', cantidad: 6, precio: 14.63, horas: 0.1, unidad: 'E', origen: 'revision-conteo', codigo: null }); }],
    ['el soporte cambiado (y el % en trapecio)', d => { const e = d.estimados.find(x => x.id === 47); e.soporte = 'unistrut'; e.pct_rack = 0.4; }],
    ['una cantidad escrita «300.00» en vez de 300', d => { d.items.find(i => i.id === 300).cantidad = '300.00'; }]
  ];
  for (const [nom, cambia] of AL_DIA) { const v = await vieja(cambia); ok(`con ${nom} → sigue al día`, v && !v.vieja, JSON.stringify(v)); }
  // otro estimado (un duplicado que arrastra el R:conteo con otros ids)
  await ponBase((() => { const d = conRev(); d.estimados.find(e => e.id === 48).cero_notas = { 'R:conteo': guardado }; return d; })());
  const v48 = await p.evaluate(() => window.MXP_PRUEBA.revision.resumen(48));
  ok('el R:conteo del #47 en otro estimado (un duplicado) → vieja, «es del estimado #47»', v48 && v48.vieja && /#47/.test(v48.porque_vieja), v48 && v48.porque_vieja);
  // vieja en la tarjeta: no deja añadir
  await ponBase(conRev(VIEJAS[0][1])); await abre(47);
  ok('vieja en la tarjeta: dice «Vieja», sin «Añadir» ni casillas', await hay('#rev-vieja') && !(await hay('#btn-rev-anadir')) && !(await hay('#rev-card .rev-chk')));
  ok('…y arriba la cifra dice «Vieja»', /Vieja/.test(await textoDe('#est-stat-rev') || ''), await textoDe('#est-stat-rev'));

  /* ===================== 12, 5, 4, 11, 10 · LA TARJETA DE PUNTA A PUNTA ===================== */
  sec('12 · 5 · 4 · 11 — la tarjeta de punta a punta: pegar, revisar, guardar, premarcado, añadir y el dinero');
  await ponBase(DATOS()); await abre(47);
  ok('sin revisión guardada, la tarjeta sale justo debajo de «Ítems» y antes de «Consumibles automáticos»', await p.evaluate(() => {
    const cards = [...document.querySelectorAll('#estimador-panel .cal-panel-card')];
    const i = cards.findIndex(c => /^Ítems/.test((c.querySelector('.cal-form-titulo') || {}).innerText || ''));
    const r = cards.findIndex(c => c.id === 'rev-card');
    const k = cards.findIndex(c => /^Consumibles automáticos/.test((c.querySelector('.cal-form-titulo') || {}).innerText || ''));
    return i >= 0 && r === i + 1 && k === r + 1;
  }));
  ok('sin revisión, la tarjeta es chica: su título y dos botones, «Pegar» y «Escribirlo a mano» (sin la caja hasta que se pide)',
    await p.evaluate(() => { const c = document.getElementById('rev-card'); return !!c && !!document.getElementById('btn-rev-pegar') && !!document.getElementById('btn-rev-caja') && !document.getElementById('rev-texto') && c.textContent.replace(/\s+/g, ' ').trim().length < 80; }));
  // «Pegar» del portapapeles
  // 4 · el bloque trae precio (r1 a $99 y un «total» arriba): se tira con aviso y no se usa
  const B1 = texto((() => { const x = bloque1(); x.propuestas[0].precio = 99; x.total = 1234; return x; })());
  const pegado = await p.evaluate(async t => {
    try { await navigator.clipboard.writeText(t); } catch { return 'sin-portapapeles'; }
    document.getElementById('btn-rev-pegar').click();
    await new Promise(r => setTimeout(r, 200));
    return document.getElementById('rev-texto').value === t ? 'ok' : 'distinto';
  }, B1);
  if (pegado === 'sin-portapapeles') { await abrePegar(); await p.fill('#rev-texto', B1); }
  ok('«Pegar» trae el bloque del portapapeles a la caja (o se pega en la caja a mano)', pegado === 'ok' || (await p.inputValue('#rev-texto')) === B1, pegado);
  await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(150);
  const previa = await textoDe('#rev-previa');
  ok('«Revisar lo pegado»: mismo estimado y mismo conteo, 5 propuestas que pasan y 3 dudas de Claude, con «Guardar en este estimado»',
    /mismo estimado y mismo conteo/.test(previa) && /5 propuestas: 5 pasan/.test(previa) && /3 dudas de Claude/.test(previa) && await hay('#btn-rev-guardar'), previa.slice(0, 160));
  ok('…y el aviso del alias viejo del firestop sale en el resumen', /alias viejo de Bluebeam/.test(previa));
  ok('4 · …y el resumen avisa que el precio del bloque no se usa («total» y «propuestas[0].precio»)', /traía precio \(«total»\)/.test(previa) && /traía precio \(«propuestas\[0\]\.precio»\)/.test(previa));
  await p.click('#btn-rev-guardar');
  await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo']);
  let base = await bd();
  let notas = base.estimados.find(e => e.id === 47).cero_notas;
  ok('5 · guardar escribe cero_notas["R:conteo"] y conserva las 5 claves «S:…» de las secciones cotizadas',
    !!notas['R:conteo'] && Object.keys(NOTAS_S).every(k => JSON.stringify(notas[k]) === JSON.stringify(NOTAS_S[k])) && Object.keys(notas).length === 6, Object.keys(notas).join(', '));
  ok('…se escribe con UNA llamada que lleva las «S:…» dentro (Object.assign sobre el estimado vivo, nunca un objeto nuevo)',
    await p.evaluate(() => { const c = window.__llamadas.cambiar; const u = c[c.length - 1].cero_notas; return Object.keys(u).filter(k => k.startsWith('S:')).length === 5; }));
  const rvG = notas['R:conteo'];
  ok('lo guardado no tiene ningún campo de precio (ni arriba ni en las propuestas)',
    !/"(precio|price|costo|monto|total)"/i.test(JSON.stringify(rvG)) && rvG.propuestas.every(x => Object.keys(x).join(',') === 'id,familia,nombre,catalogo,unidad,cantidad,horas,razon,donde,confianza,chat,nota_anterior'));
  ok('12 · premarcado: r3 (chat «no») queda guardado como decisión «no» de: chat', rvG.decisiones.r3 && rvG.decisiones.r3.d === 'no' && rvG.decisiones.r3.de === 'chat');
  const marcas = await p.evaluate(() => [...document.querySelectorAll('#rev-card .rev-chk')].map(x => x.dataset.id + ':' + (x.checked ? 'si' : 'no')).join(' '));
  ok('12 · premarcado: r1 y r2 (chat «si») llegan marcadas; r4 y r5 (sin chat) sin marcar', marcas === 'r1:si r2:si r4:no r5:no', marcas);
  const tarjeta = await textoDe('#rev-card');
  ok('12 · …con la etiqueta «dijiste sí en el chat» en las dos, y r3 en «Ya decidido · No va · lo dijiste en el chat»',
    (tarjeta.match(/dijiste sí en el chat/g) || []).length === 2 && await p.evaluate(() => { const e = document.querySelector('#rev-card .rev-no[data-id="r3"]'); return !!e && /No va/.test(e.innerText) && /lo dijiste en el chat/.test(e.innerText); }));
  ok('el botón dice las horas de lo marcado: r1 6 × 0.1 h (catálogo) + r2 4 × 1.5 h (Claude) = 6.6 h', (await textoDe('#btn-rev-anadir')).indexOf('(6.6 h)') >= 0, await textoDe('#btn-rev-anadir'));
  ok('las 3 dudas de Claude se ven solo para leer (sin botones)', await p.evaluate(() => document.querySelectorAll('#rev-card .rev-pregunta').length === 3 && !document.querySelector('#rev-card .rev-pregunta button')));
  ok('la cifra de arriba: «Revisión 4 por decidir»', /Revisión\s*4\s*por decidir/.test((await textoDe('#est-stat-rev')) || ''), await textoDe('#est-stat-rev'));
  ok('y la línea en «Por decidir antes de ofertar»', /Revisión del conteo \(Claude\)[^]*4 propuestas por decidir/.test((await textoDe('#rev-decidir')) || ''), await textoDe('#rev-decidir'));
  ok('r2 (4" CORE DRILLING) sin pareja: no ofrece «2" CORE DRILLING» (otra medida), así que no sale el selector',
    await p.evaluate(() => !!document.querySelector('#rev-card .rev-fila[data-id="r2"]') && !document.querySelector('#rev-card .rev-pareja[data-id="r2"]')));
  // 11 · el doble toque: dos clics seguidos y un tercero cuando ya terminó
  const antesCrear = (await bd()).items.length;
  await p.evaluate(() => { const bt = document.getElementById('btn-rev-anadir'); bt.click(); bt.click(); });
  await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo'].decisiones.r2);
  await p.evaluate(() => { const bt = document.getElementById('btn-rev-anadir'); if (bt) bt.click(); });
  await p.waitForTimeout(400);
  base = await bd();
  const nuevos = base.items.filter(i => i.origen === 'revision-conteo');
  ok('11 · doble toque en «Añadir»: se crean 2 renglones (r1 y r2), ni uno más', base.items.length - antesCrear === 2 && nuevos.length === 2, (base.items.length - antesCrear) + ' nuevos');
  const n1 = nuevos.find(i => /FIRE CAULK/.test(i.item)), n2 = nuevos.find(i => /CORE/.test(i.item));
  ok('4 · r1 con pareja: precio y horas DEL CATÁLOGO ($14.63 y 0.1 h, no los $99 del bloque), cantidad 6, origen revision-conteo, sin código, orden 900',
    n1 && n1.precio === 14.63 && n1.horas === 0.1 && n1.cantidad === 6 && n1.origen === 'revision-conteo' && n1.codigo === null && n1.orden === 900, JSON.stringify(n1));
  ok('4 · r2 sin pareja: «4" CORE DRILLING» en $0 con las 1.5 h de Claude (supuesto), orden 901',
    n2 && n2.item === '4" CORE DRILLING' && n2.precio === 0 && n2.horas === 1.5 && n2.cantidad === 4 && n2.orden === 901, JSON.stringify(n2));
  notas = base.estimados.find(e => e.id === 47).cero_notas;
  const dec = notas['R:conteo'].decisiones;
  ok('las decisiones guardan el renglón creado: {d:"si", fila, item, cant, f, de:"tarjeta"}',
    dec.r1.d === 'si' && dec.r1.fila === n1.id && dec.r1.item === n1.item && dec.r1.cant === 6 && /^\d{4}-\d{2}-\d{2}$/.test(dec.r1.f) && dec.r1.de === 'tarjeta' && dec.r2.fila === n2.id);
  ok('5 · …y las «S:…» siguen ahí después de decidir', Object.keys(NOTAS_S).every(k => !!notas[k]));
  ok('la tarjeta enseña r1 y r2 como «Añadida» y la cifra baja a 2 por decidir',
    await p.evaluate(() => document.querySelectorAll('#rev-card .rev-anadida').length === 2) && /Revisión\s*2\s*por decidir/.test((await textoDe('#est-stat-rev')) || ''), await textoDe('#est-stat-rev'));
  const ed = await textoDe('#estimador-panel');
  ok('los renglones añadidos dicen «— de la revisión» en la lista de ítems', (ed.match(/— de la revisión/g) || []).length === 2);
  const grupos = await p.evaluate(() => window.MXP_PRUEBA.agrupaMateriales([
    { item: 'X', precio: 1, horas: 0, cantidad: 2, origen: 'revision-conteo', id: 1 }, { item: 'X', precio: 1, horas: 0, cantidad: 3, origen: 'manual', id: 2 }])[0]);
  ok('agrupaMateriales: la parte de la revisión sale con su etiqueta «de la revisión»', grupos.partes['de la revisión'] === 2 && grupos.partes['contadas aparte'] === 3, JSON.stringify(grupos.partes));
  // 4 · el $0 sin pareja: «Sin catálogo» y en «Por decidir antes de ofertar»
  const cero2 = await p.evaluate(id => { const d = window.__bd; const est = d.estimados.find(e => e.id === 47); const l = d.items.find(i => i.id === id); return window.MXP_PRUEBA.e0.cero(l, est).est; }, n2.id);
  ok('4 · r2 en $0: ceroDe da «huerfano» (Sin catálogo)', cero2 === 'huerfano', cero2);
  ok('4 · …y sale en «Por decidir antes de ofertar» (SIN CATÁLOGO)', /Por decidir antes de ofertar[^]*SIN CATÁLOGO/.test(ed));
  // 2 · y los automáticos del #47 no se movieron
  const autosAhora = await p.evaluate(() => { const r2 = v => Math.round(v * 100) / 100; const est = window.__bd.estimados.find(e => e.id === 47);
    return window.MXP_PRUEBA.e0.calcula(est).autos.map(a => [a.item.replace(/\s+/g, ' ').trim(), r2(a.cantidad), a.precio, (a.reglaIds || []).join('+')].join('|')); });
  ok('2 · después de añadir desde la tarjeta, los automáticos del #47 son los mismos de la v319', JSON.stringify(autosAhora) === JSON.stringify(V319[47].autos));
  // «No va» en r4
  await p.click('#rev-card .rev-nova[data-id="r4"]');
  await espera(() => (window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo'].decisiones.r4 || {}).d === 'no');
  base = await bd(); notas = base.estimados.find(e => e.id === 47).cero_notas;
  ok('«No va» en r4: decisión {d:"no", de:"tarjeta"} y pasa a «Ya decidido»', notas['R:conteo'].decisiones.r4.de === 'tarjeta'
    && await p.evaluate(() => !!document.querySelector('#rev-card .rev-no[data-id="r4"]') && !document.querySelector('#rev-card .rev-chk[data-id="r4"]')));
  // 5 · marcar una sección como cotizada conserva R:conteo (el selector «¿por qué $0?» de CHILLER CONNECTION)
  await p.evaluate(() => { const s = document.querySelector('.sel-cero[data-item="CHILLER CONNECTION"]'); s.value = '__cot'; s.dispatchEvent(new Event('change')); });
  await espera(() => !!window.__bd.estimados.find(e => e.id === 47).cero_notas['S:SWITCHGEAR'] && window.__bd.estimados.find(e => e.id === 47).cero_notas['S:SWITCHGEAR'].f !== '2026-10-06');
  base = await bd(); notas = base.estimados.find(e => e.id === 47).cero_notas;
  ok('5 · marcar SWITCHGEAR como cotizada (otra vez) conserva la revisión con sus decisiones', notas['R:conteo'] && notas['R:conteo'].decisiones.r1 && notas['R:conteo'].decisiones.r4, Object.keys(notas).join(', '));
  // elegir la pareja de una sugerencia: r5 no tiene; se prueba con una revisión nueva de un core drill
  // «Quitada después»: se borra el renglón de r1
  await p.evaluate(id => window.MXP_DB.eliminarItemEstimado(id), n1.id);
  await p.evaluate(() => window.MXP_PRUEBA.e0.datos(JSON.parse(JSON.stringify(window.__bd))));
  await abre(47);
  ok('si Edgar borra después el renglón de r1, la tarjeta dice «Quitada después» y no lo vuelve a ofrecer',
    await p.evaluate(() => !!document.querySelector('#rev-card .rev-quitada[data-id="r1"]') && !document.querySelector('#rev-card .rev-chk[data-id="r1"]')));
  // 11 · si la decisión ya tiene renglón, no lo vuelve a crear (la pantalla vieja todavía ofrece r5; la base ya lo decidió)
  const rvAhora = (await bd()).estimados.find(e => e.id === 47).cero_notas['R:conteo'];
  await p.evaluate(() => { const c = document.querySelector('#rev-card .rev-chk[data-id="r5"]'); c.checked = true; c.dispatchEvent(new Event('change')); });
  await p.evaluate(() => {   // otra pestaña ya añadió r5: el estado vivo lo dice, la pantalla todavía no se repintó
    const d = JSON.parse(JSON.stringify(window.__bd)); const e = d.estimados.find(x => x.id === 47);
    e.cero_notas['R:conteo'].decisiones.r5 = { d: 'si', fila: 9999, item: 'INFRARED SCAN (NETA)', cant: 1, f: '2026-12-18', de: 'tarjeta' };
    window.MXP_PRUEBA.e0.datos(d);
  });
  const crearAntes = await p.evaluate(() => window.__llamadas.crear.length);
  await p.click('#btn-rev-anadir'); await p.waitForTimeout(500);
  ok('11 · con la decisión de r5 ya guardada (con su renglón), «Añadir» no crea otro', (await p.evaluate(() => window.__llamadas.crear.length)) === crearAntes);
  // 10 · escapado
  sec('10 · Lo pegado sale escapado');
  const malo = bloque1();
  malo.nota = '<script>window.__xss = 1</script>nota';
  malo.propuestas[3].nombre = 'H-FRAME <img src=x onerror="window.__xss=2"> FOR DISCONNECT';
  malo.propuestas[3].razon = '<b>negrita</b> y "comillas" & más';
  malo.propuestas[4].donde = '<img src=x onerror="window.__xss=3">';
  malo.dudas[0].texto = '<img src=x onerror="window.__xss=4">duda';
  await ponBase(DATOS()); await abre(47);
  await abrePegar(); await p.fill('#rev-texto', texto(malo)); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(150);
  const prevMala = await htmlDe('#rev-previa');
  ok('el resumen de lo pegado escapa los nombres (&lt;img…)', /&lt;img src=x onerror=/.test(prevMala) && !/<img/i.test(prevMala));
  await p.click('#btn-rev-guardar');
  await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo']);
  const cardMala = await htmlDe('#rev-card');
  ok('la tarjeta escapa nombre, razón, dónde, nota y dudas: ni un <img>, ni un <script>, ni un <b> de lo pegado',
    !/<img/i.test(cardMala) && !/<script/i.test(cardMala) && !/<b>negrita/.test(cardMala) && /&lt;b&gt;negrita&lt;\/b&gt;/.test(cardMala) && /&lt;script&gt;/.test(cardMala));
  await p.waitForTimeout(200);
  ok('…y nada de lo pegado se ejecutó', await p.evaluate(() => window.__xss === undefined));
  // elegir la pareja de las sugerencias
  sec('La pareja elegida de las sugerencias');
  await ponBase(DATOS()); await abre(47);
  // (medida) la pareja se elige para un core drill de la MISMA medida que el del catálogo (2")
  const soloCore = bloque1(); soloCore.propuestas = [Object.assign({}, soloCore.propuestas[1], { nombre: '2" CORE DRILL' })]; soloCore.dudas = [];
  await abrePegar(); await p.fill('#rev-texto', texto(soloCore)); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100); await p.click('#btn-rev-guardar');
  await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo']);
  await p.selectOption('#rev-card .rev-pareja[data-id="r2"]', '2" CORE DRILLING'); await p.waitForTimeout(200);
  const conPareja = await textoDe('#rev-card .rev-fila[data-id="r2"]');
  ok('al elegir «2" CORE DRILLING», la fila dice el precio y las horas del catálogo ($5 y 0 h) y el aviso de que el catálogo manda',
    /\$5\.00 y 0 h/.test(conPareja) && /El catálogo manda: 0 h \(Claude decía 1.5 h\)/.test(conPareja), conPareja.replace(/\s+/g, ' ').slice(0, 200));
  await p.click('#btn-rev-anadir');
  await espera(() => window.__bd.items.some(i => i.origen === 'revision-conteo'));
  const conP = (await bd()).items.find(i => i.origen === 'revision-conteo');
  ok('…y se escribe con la pareja: «2" CORE DRILLING», $5 y 0 h (el precio sale solo del catálogo)', conP.item === '2" CORE DRILLING' && conP.precio === 5 && conP.horas === 0 && conP.cantidad === 4, JSON.stringify(conP));
  // guardar otra revisión encima pide permiso (y Quitar la revisión deja las S:)
  await p.evaluate(() => { const d = document.getElementById('rev-otra'); if (d) d.open = true; });   // «Pegar otra revisión»
  await abrePegar(); await p.fill('#rev-texto', texto(bloque1())); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  const dialogos = []; const oyente = d => dialogos.push(d.message()); p.on('dialog', oyente);
  await p.click('#btn-rev-guardar');
  await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo'].propuestas.length === 5);
  p.off('dialog', oyente);
  ok('guardar encima de una revisión pide permiso: «Ya hay una revisión guardada (1 añadida, 0 que no van)…»', dialogos.some(m => /Ya hay una revisión guardada \(1 añadida, 0 que no van\)/.test(m)), dialogos.join(' | '));
  await p.click('#btn-rev-quitar');
  await espera(() => !window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo']);
  notas = (await bd()).estimados.find(e => e.id === 47).cero_notas;
  ok('«Quitar la revisión» borra solo «R:conteo»: las 5 «S:…» se quedan, y lo añadido sigue como renglón normal',
    Object.keys(notas).length === 5 && Object.keys(NOTAS_S).every(k => !!notas[k]) && (await bd()).items.some(i => i.origen === 'revision-conteo'));

  /* ===================== 6. SOLO LECTURA y modo rápido ===================== */
  sec('6 · Solo lectura (congelado) y modo rápido');
  const conGuardada = cambia => { const d = conRev(); cambia(d.estimados.find(e => e.id === 47)); return d; };
  for (const [nom, cambia] of [['estado congelado', e => { e.estado = 'congelado'; e.bid_final = 15401.93; }], ['borrador con bid_final', e => { e.bid_final = 15401.93; }],
                               ['convertido', e => { e.estado = 'convertido'; }]]) {
    await ponBase(conGuardada(cambia)); await abre(47);
    const sinBotones = await p.evaluate(() => { const c = document.getElementById('rev-card'); return !!c && !c.querySelector('button, input, textarea, select:not([disabled])'); });
    ok(`${nom}: la tarjeta sale de solo lectura, sin un botón ni una casilla`, sinBotones && /solo se lee/.test(await textoDe('#rev-card')));
    ok(`${nom}: …y sin la cifra de arriba ni la línea de «Por decidir» (ahí ya no se decide nada)`, !(await hay('#est-stat-rev')) && !(await hay('#rev-decidir')));
  }
  await ponBase((() => { const d = DATOS(); d.estimados.find(e => e.id === 47).estado = 'congelado'; return d; })()); await abre(47);
  ok('congelado y sin revisión: no hay tarjeta (no hay nada que leer)', !(await hay('#rev-card')));
  await ponBase(conGuardada(e => { e.modo = 'rapido'; })); await abre(47);
  ok('modo rápido: la tarjeta no sale (aunque haya revisión), ni su cifra arriba', !(await hay('#rev-card')) && !(await hay('#est-stat-rev')) && !(await hay('#rev-decidir')));
  const rap = await p.evaluate(() => window.MXP_PRUEBA.revision.tarjeta(47));
  ok('…y la tarjeta pintada directo en modo rápido es vacía', rap === '');

  /* ===================== 7. R:conteo roto ===================== */
  sec('7 · Un R:conteo roto solo tumba su tarjeta');
  for (const [nom, raro] of [['un texto con JSON raro', '{"formato":"mxp-revision", roto'], ['otro formato', { formato: 'otro', v: 1 }],
                             ['sin propuestas', { formato: 'mxp-revision', v: 1, base: { filas: '', recetas: '' } }], ['una lista', [1, 2]]]) {
    await ponBase((() => { const d = DATOS(); d.estimados.find(e => e.id === 47).cero_notas = Object.assign({}, NOTAS_S, { 'R:conteo': raro }); return d; })());
    const errAntes = errs.length;
    await abre(47);
    const t = await textoDe('#estimador-panel');
    ok(`R:conteo con ${nom}: «Una tarjeta nueva falló — La revisión guardada no se entiende: quítala», y el resto del estimado se pinta`,
      /Una tarjeta nueva falló/.test(t) && /La revisión guardada no se entiende: quítala/.test(t) && /Resumen — fórmula Max Power/.test(t) && /Consumibles automáticos/.test(t)
      && errs.length === errAntes && !(await hay('#est-stat-rev')));
  }
  await p.click('#btn-rev-quitar');
  await espera(() => !('R:conteo' in window.__bd.estimados.find(e => e.id === 47).cero_notas));
  notas = (await bd()).estimados.find(e => e.id === 47).cero_notas;
  ok('…y su botón «Quitar la revisión guardada» la quita sin tocar las «S:…»', Object.keys(notas).length === 5);

  /* ===================== 8. EL BLOQUE MALO ===================== */
  sec('8 · El bloque malo se rechaza entero, con su código y su campo (DUENOS-CONTEO.md §10)');
  const lee = t => RevisionConteo.lee(t);
  const con = cambia => { const x = bloque1(); cambia(x); return texto(x); };
  const larga = n => 'x'.repeat(n);
  const MALOS = [
    ['"formato": "mxp-scope"', con(x => { x.formato = 'mxp-scope'; }), 'formato', 'formato'],
    ['"v": 2', con(x => { x.v = 2; }), 'formato', 'v'],
    ['sin «donde» en r2', con(x => { delete x.propuestas[1].donde; }), 'campo', 'propuestas[1].donde'],
    ['«razon» en blanco en r1', con(x => { x.propuestas[0].razon = '  '; }), 'campo', 'propuestas[0].razon'],
    ['cantidad 0', con(x => { x.propuestas[0].cantidad = 0; }), 'campo', 'propuestas[0].cantidad'],
    ['cantidad en texto «6»', con(x => { x.propuestas[0].cantidad = '6'; }), 'campo', 'propuestas[0].cantidad'],
    ['horas 81', con(x => { x.propuestas[0].horas = 81; }), 'campo', 'propuestas[0].horas'],
    ['chat «sí» con acento', con(x => { x.propuestas[0].chat = 'sí'; }), 'campo', 'propuestas[0].chat'],
    ['estimado en texto «47»', con(x => { x.estimado = '47'; }), 'campo', 'estimado'],
    ['una duda de tipo «precio»', con(x => { x.dudas[0].tipo = 'precio'; }), 'campo', 'dudas[0].tipo'],
    ['61 propuestas', con(x => { x.propuestas = Array.from({ length: 61 }, (_, i) => P('r' + (i + 1), 'sleeve', 'SLEEVE ' + i)); }), 'tope', 'propuestas'],
    ['41 dudas', con(x => { x.dudas = Array.from({ length: 41 }, (_, i) => ({ id: 'd' + (i + 1), tipo: 'conteo', texto: 'Duda ' + i, donde: null })); }), 'tope', 'dudas'],
    ['una razón de 401 letras', con(x => { x.propuestas[0].razon = larga(401); }), 'tope', 'propuestas[0].razon'],
    ['r2 con el id «r1»', con(x => { x.propuestas[1].id = 'r1'; }), 'id', 'propuestas[1].id'],
    ['«filas» con «;»', con(x => { x.base.filas = '300:1;301:1'; }), 'base', 'base'],
    ['60 propuestas con razón y dónde de 399 letras (más de 30 KB)', con(x => { x.propuestas = Array.from({ length: 60 }, (_, i) => P('r' + (i + 1), 'sleeve', 'SLEEVE ' + i, { razon: larga(399), donde: larga(399) })); }), 'grande', null],
    ['40 propuestas con razón y dónde de 399 letras (el JSON pasa de 30 KB; el texto no llega a 60)', con(x => { x.propuestas = Array.from({ length: 40 }, (_, i) => P('r' + (i + 1), 'sleeve', 'SLEEVE ' + i, { razon: larga(399), donde: larga(399) })); }), 'grande', null],
    ['el texto cortado a la mitad', B1.slice(0, Math.floor(B1.length / 2)), 'cortado', null],
    ['«hola»', 'hola', 'sin_json', null],
    ['nada', '   ', 'vacio', null],
    ['JSON roto (una coma de más)', '{"formato":"mxp-revision","v":1,}', 'json', null],
    ['más de 60 KB de texto', 'x'.repeat(62000) + B1, 'grande', null],
    ['«el» sin la forma de hora UTC', con(x => { x.el = '18/12/2026 15:04'; }), 'campo', 'el'],
    ['«por» de otro', con(x => { x.por = 'cerebro'; }), 'campo', 'por'],
    ['sin hojas', con(x => { x.hojas = []; }), 'campo', 'hojas'],
    ['confianza 1.5', con(x => { x.propuestas[0].confianza = 1.5; }), 'campo', 'propuestas[0].confianza'],
    ['un id «p1»', con(x => { x.propuestas[0].id = 'p1'; }), 'id', 'propuestas[0].id'],
    ['una familia con mayúsculas', con(x => { x.propuestas[0].familia = 'Firestop'; }), 'campo', 'propuestas[0].familia']
  ];
  for (const [nom, t, codigo, campo] of MALOS) {
    const r = lee(t);
    ok(`${nom} → ${codigo}${campo ? ' / ' + campo : ''}, con mensaje`, !r.ok && r.codigo === codigo && (campo === null || r.campo === campo) && !!r.mensaje && !r.bloque, r.ok ? 'ok' : r.codigo + ' / ' + r.campo + ' · ' + r.mensaje);
  }
  const m30 = lee(con(x => { x.propuestas = Array.from({ length: 40 }, (_, i) => P('r' + (i + 1), 'sleeve', 'SLEEVE ' + i, { razon: larga(399), donde: larga(399) })); })).mensaje;
  ok('el JSON de más de 30 KB lo dice así: «El bloque pasa de 30 KB…»', /^El bloque pasa de 30 KB/.test(m30), m30);
  const msgDonde = lee(con(x => { delete x.propuestas[1].donde; })).mensaje;
  ok('el mensaje dice cuál y qué: «La propuesta r2 no trae «donde» (la hoja y el sitio).»', msgDonde === 'La propuesta r2 no trae «donde» (la hoja y el sitio).', msgDonde);
  const conPrecio = lee(con(x => { x.total = 1234; x.propuestas[1].precio = 5; x.propuestas[1].razon = 'unos $5 cada uno'; x.propuestas[0].foo = 1; }));
  ok('un bloque con precio NO se rompe: tira «total» y «propuestas[1].precio» con el aviso de precio, avisa del $ en la razón y tira «foo»',
    conPrecio.ok && conPrecio.avisos.some(a => a.tipo === 'precio' && a.campo === 'total') && conPrecio.avisos.some(a => a.tipo === 'precio' && a.campo === 'propuestas[1].precio')
    && conPrecio.avisos.some(a => a.tipo === 'dinero' && a.campo === 'propuestas[1].razon') && conPrecio.avisos.some(a => a.tipo === 'campo' && a.campo === 'propuestas[0].foo')
    && !('precio' in conPrecio.bloque.propuestas[1]) && !('total' in conPrecio.bloque), JSON.stringify(conPrecio.avisos));
  ok('lee recorta los textos y pone los opcionales que faltan en null', (() => { const r = lee(con(x => { x.propuestas[0].nombre = '  RED FIRE CAULK 10.3 OZ TUBE  '; delete x.propuestas[3].confianza; })); return r.ok && r.bloque.propuestas[0].nombre === 'RED FIRE CAULK 10.3 OZ TUBE' && r.bloque.propuestas[3].confianza === null; })());
  ok('lee saca el JSON aunque venga entre ``` y con llaves dentro de un texto', lee('hola\n```json\n' + JSON.stringify(Object.assign(bloque1(), { nota: 'con } y { y \\" dentro' })) + '\n```\nadiós').ok);
  ok('una familia que no está en la lista blanca NO rompe el bloque (la puerta la saca en el paso 1)', lee(con(x => { x.propuestas[0].familia = 'demolicion'; })).ok);
  // en la tarjeta: el mensaje claro y nada que guardar
  await ponBase(DATOS()); await abre(47);
  await abrePegar(); await p.fill('#rev-texto', con(x => { x.propuestas[0].cantidad = 0; })); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  ok('en la tarjeta, un bloque malo sale con su mensaje y SIN «Guardar en este estimado»', /no trae|tiene mal/.test((await textoDe('#rev-previa-error')) || '') && !(await hay('#btn-rev-guardar')), await textoDe('#rev-previa-error'));
  const otroEst = await p.evaluate(t => window.MXP_PRUEBA.revision.alPegar(t, 48), B1);
  ok('el bloque del #47 pegado en el #48 → otro_estimado: «Este bloque es del estimado #47 y estás en el #48: pégalo en el #47.»',
    !otroEst.ok && otroEst.codigo === 'otro_estimado' && otroEst.mensaje === 'Este bloque es del estimado #47 y estás en el #48: pégalo en el #47.', otroEst.mensaje);
  await ponBase((() => { const d = DATOS(); d.items.find(i => i.id === 301).cantidad = 210; return d; })()); await abre(47);
  await abrePegar(); await p.fill('#rev-texto', B1); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  ok('con un renglón de Planos cambiado → base_distinta, y no se puede guardar',
    /El estimado cambió desde que Claude lo leyó/.test((await textoDe('#rev-previa-error')) || '') && !(await hay('#btn-rev-guardar')));
  ok('…y no se escribió nada en el estimado', (await p.evaluate(() => window.__llamadas.cambiar.length)) === 0);

  /* ===================== 13. LOS ARREGLOS DE LA REVISIÓN (17/12) ===================== */
  // (P1, 17/12) Un caso por cada arreglo de la revisión adversaria: cada uno falla con la 0e0a619 y pasa ahora
  // (salvo los que dicen «como antes», que vigilan que no se rompa lo que ya funcionaba). DUENOS-CONTEO.md §4.3, §7.2 y §12.
  const toast = () => p.evaluate(() => { const t = document.getElementById('toast'); return t && !t.hidden ? t.textContent : ''; });
  const limpiaToast = () => p.evaluate(() => { const t = document.getElementById('toast'); if (t) { t.hidden = true; t.textContent = ''; } });

  sec('13a · rp3: «Guardar en este estimado» guarda lo que dice la caja, no lo revisado antes');
  const v1 = texto(bloque1());
  const v2 = texto((() => { const x = bloque1(); x.el = '2026-12-18T16:20Z'; x.propuestas[1].cantidad = 6; return x; })());
  await ponBase(DATOS()); await abre(47);
  await abrePegar(); await p.fill('#rev-texto', v1); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  const conGuardar = await hay('#btn-rev-guardar');
  await p.fill('#rev-texto', v2); await p.waitForTimeout(100);
  ok('rp3 · revisado el v1 y pegado el v2 encima (escribiendo en la caja): se va «Guardar en este estimado» y lo revisado se borra',
    conGuardar && !(await hay('#btn-rev-guardar')) && ((await textoDe('#rev-previa')) || '').trim() === '');
  await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  if (await hay('#btn-rev-guardar')) {
    await p.click('#btn-rev-guardar');
    await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo']);
  }
  const gv2 = (await bd()).estimados.find(e => e.id === 47).cero_notas['R:conteo'] || {};
  ok('rp3 · …y con «Revisar lo pegado» otra vez se guarda el v2 (16:20Z, core drill ×6), no el v1', gv2.el === '2026-12-18T16:20Z' && gv2.propuestas[1].cantidad === 6, gv2.el);
  // con «Pegar» (el portapapeles)
  await ponBase(DATOS()); await abre(47);
  await abrePegar(); await p.fill('#rev-texto', v1); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  const viaPegar = await p.evaluate(async t => {
    try { await navigator.clipboard.writeText(t); } catch { return 'sin-portapapeles'; }
    document.getElementById('btn-rev-pegar').click(); await new Promise(r => setTimeout(r, 250));
    return document.getElementById('rev-texto').value === t ? 'ok' : 'distinto';
  }, v2);
  ok('rp3 · …lo mismo con el botón «Pegar»: el v2 en la caja y sin «Guardar» hasta revisarlo', viaPegar === 'ok' && !(await hay('#btn-rev-guardar')), viaPegar);
  // la caja cambiada sin el evento «input»: revGuardar mira la caja
  await ponBase(DATOS()); await abre(47); await limpiaToast();
  await abrePegar(); await p.fill('#rev-texto', v1); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  await p.evaluate(t => { document.getElementById('rev-texto').value = t; }, v2);
  await p.click('#btn-rev-guardar'); await p.waitForTimeout(300);
  ok('rp3 · si la caja ya no dice lo revisado (aunque no llegue el «input»), «Guardar» no guarda nada y pide revisar otra vez',
    (await p.evaluate(() => window.__llamadas.cambiar.length)) === 0 && !(await bd()).estimados.find(e => e.id === 47).cero_notas['R:conteo']
    && /Revisar lo pegado/.test(await toast()), await toast());

  sec('13b · rp4: lo ya pagado fuera de los renglones (líneas a mano, Otros gastos) y lo que el estimado no incluye');
  const conPagado = () => {
    const d = DATOS(), e = d.estimados.find(x => x.id === 47);
    e.lineas_material = [
      { desc: 'Hilti firestop system (FS-ONE MAX / FS-601 + mineral wool) — 8 penetrations (allowance $600)', tipo: 'allow', monto: 600 },
      { desc: 'SS hardware & anchors (racks de los switches y soportes)', tipo: 'allow', monto: 450.25 },
      { desc: 'CED quote — 2 switches 600A fused NEMA 4X ($11,297.00)', tipo: 'cot', monto: 38143.01 }];
    e.gastos_generales = { hotel: 1500, otros: 3800, lift_dias: 10, comida: 0 };
    e.no_incluye_extra = 'Electrical permit (by GC).\nNETA acceptance testing and infrared scan by the owner\'s testing agency.';
    return d;
  };
  await ponBase(conPagado());
  const ctxP = await p.evaluate(() => { const c = window.MXP_PRUEBA.revision.ctx(47); return { lineas: c.lineas, gastos: c.gastos, noIncluye: c.noIncluye }; });
  const ctxTxt = JSON.stringify(ctxP);
  ok('rp4 · el ctx de la puerta lleva las líneas a mano (tipo y descripción), el nombre de los Otros gastos con valor y lo que no incluye',
    Array.isArray(ctxP.lineas) && ctxP.lineas.length === 3 && ctxP.lineas[0].tipo === 'allow' && /^Hilti firestop system/.test(ctxP.lineas[0].desc)
    && JSON.stringify(ctxP.gastos) === JSON.stringify(['Renta de lift', 'Hotel', 'Otros gastos']) && /NETA acceptance testing/.test(ctxP.noIncluye || ''), ctxTxt.slice(0, 300));
  ok('rp4 · …y NUNCA un monto: ni el campo «monto», ni un «$», ni las cifras (600, 450.25, 11,297, 38143.01, 1500, 3800)',
    ctxP.lineas && !/monto|\$|\$600|450\.25|11,297|38143|1500|3800/.test(ctxTxt) && !/allowance \$?600/.test(ctxTxt), ctxTxt);
  const pag = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [
    { id: 'r1', familia: 'firestop', nombre: 'RED FIRE CAULK 10.3 OZ TUBE', catalogo: 'RED FIRE CAULK 10.3 OZ TUBE', unidad: 'E', cantidad: 8, horas: 0.1, chat: 'si' },
    { id: 'r2', familia: 'soporte_especial', nombre: 'H-FRAME FOR 600A DISCONNECT (SS)', catalogo: null, unidad: 'E', cantidad: 2, horas: 4, chat: 'si' },
    { id: 'r3', familia: 'prueba_especial', nombre: 'INFRARED SCAN (NETA)', catalogo: null, unidad: 'E', cantidad: 1, horas: 4, chat: 'si' },
    { id: 'r4', familia: 'perforacion', nombre: '4" CORE DRILLING', catalogo: null, unidad: 'E', cantidad: 4, horas: 1.5, chat: 'si' }] }, 47)
    .map(f => ({ id: f.id, ok: f.ok, marcada: f.marcada, frenada: f.frenada, avisos: f.avisos.map(a => a.tipo), txt: f.avisos.map(a => window.RevisionConteo.textoAviso(a)) })));
  const PG = id => pag.find(x => x.id === id);
  ok('rp4 · el firestop pasa con «allowance»: «¿Ya va en «Hilti firestop system…»?», sin «$»',
    PG('r1').ok && PG('r1').avisos.includes('allowance') && PG('r1').txt.some(t => /^¿Ya va en «Hilti firestop system \(FS-ONE MAX/.test(t) && !/\$/.test(t)), JSON.stringify(PG('r1').txt));
  ok('rp4 · el H-frame pasa con «allowance» de «SS hardware & anchors (racks de los switches y soportes)» (y no con la cotización de los switches)',
    PG('r2').ok && PG('r2').txt.includes('¿Ya va en «SS hardware & anchors (racks de los switches y soportes)»?') && !PG('r2').txt.some(t => /CED quote/.test(t)), JSON.stringify(PG('r2').txt));
  ok('rp4 · la termografía NETA pasa con «excluido»: «El estimado dice que no incluye «NETA acceptance testing…»»',
    PG('r3').ok && PG('r3').avisos.includes('excluido') && PG('r3').txt.some(t => /^El estimado dice que no incluye «NETA acceptance testing/.test(t)), JSON.stringify(PG('r3').txt));
  ok('rp4 · con «allowance» o «excluido» llegan SIN marcar aunque el chat diga «si»; el core drill, sin choque, sigue marcado',
    !PG('r1').marcada && PG('r1').frenada && !PG('r2').marcada && !PG('r3').marcada && PG('r4').marcada && !PG('r4').frenada && !PG('r4').avisos.includes('allowance'),
    pag.map(x => x.id + ':' + x.marcada).join(' '));
  // en la tarjeta: sin marcar, con el aviso junto a su casilla
  const bPag = bloque1(); bPag.propuestas[3].chat = 'si'; bPag.propuestas[4].chat = 'si';
  await ponBase(conPagado()); await abre(47);
  await abrePegar(); await p.fill('#rev-texto', texto(bPag)); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100);
  if (await hay('#btn-rev-guardar')) { await p.click('#btn-rev-guardar'); await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo']); }
  const marcasP = await p.evaluate(() => [...document.querySelectorAll('#rev-card .rev-chk')].map(x => x.dataset.id + ':' + (x.checked ? 'si' : 'no')).join(' '));
  const frenos = await p.evaluate(() => ['r1', 'r4', 'r5'].map(id => { const f = document.querySelector(`#rev-card .rev-fila[data-id="${id}"]`);
    const e = f && f.querySelector('.rev-frena'); return !!e && !!f.querySelector('.rev-chk') && /sin marcar: mira el aviso/.test(f.innerText); }));
  ok('rp4 · en la tarjeta: firestop, H-frame y NETA («si» en el chat) llegan sin marcar; el core drill sí: «r1:no r2:si r4:no r5:no»', marcasP === 'r1:no r2:si r4:no r5:no', marcasP);
  ok('rp4 · …y cada una enseña su aviso junto a la casilla, con «dijiste sí en el chat · sin marcar: mira el aviso»', frenos.every(Boolean), JSON.stringify(frenos));
  // grúa y x-ray/GPR: Otros gastos
  await ponBase(DATOS());
  const og = await p.evaluate(() => [['soporte_especial', 'CRANE PICK FOR ROOFTOP H-FRAME'], ['perforacion', 'X-RAY / GPR SCAN BEFORE CORE DRILLING'],
    ['soporte_especial', 'GRÚA PARA EL H-FRAME'], ['perforacion', 'GPR SCAN (CORE DRILL LAYOUT)'], ['perforacion', 'XRAY OF SLAB AT CORE DRILL']].map(([familia, nombre]) => {
    const f = window.MXP_PRUEBA.revision.prepara({ propuestas: [{ id: 'r1', familia, nombre, catalogo: null, unidad: 'E', cantidad: 1, horas: 1 }] }, 50)[0];
    return f.ok ? 'pasa' : f.paso + ' ' + f.dueno + ' ' + f.porque; }));
  ok('rp4 · grúa y x-ray/GPR son de Otros gastos: CRANE, X-RAY, GRÚA, GPR y XRAY salen en el paso 4 (otros-gastos)', og.every(x => /^4 otros-gastos/.test(x)), og.join(' | '));

  sec('13i · rp4 sin frenos falsos (ronda 4): las palabras fuertes y las del núcleo, con palabra entera');
  // en Node (revision.js es UMD): cada línea a mano sola, contra seis propuestas que Edgar aprobó en el chat
  const PROPS_FR = [['hf', 'soporte_especial', 'H-FRAME FOR 600A DISCONNECT (SS)'], ['rs', 'soporte_especial', 'ROOFTOP SUPPORT FOR CONDUIT (DURA BLOK)'],
    ['cd', 'perforacion', '4" CORE DRILLING THROUGH SLAB'], ['sl', 'sleeve', '4" SLEEVE THROUGH RATED WALL'], ['ir', 'prueba_especial', 'INFRARED SCAN (NETA)'],
    ['fs', 'firestop', 'RED FIRE CAULK 10.3 OZ TUBE']].map(([id, familia, nombre]) => ({ id, familia, nombre, catalogo: null, unidad: 'E', cantidad: 1, horas: 1, chat: 'si' }));
  const frenaLinea = desc => RevisionConteo.prepara({ propuestas: PROPS_FR.map(x => Object.assign({}, x)) },
    { reglas: [], catalogo: [], alias: [], items: [], lineas: [{ desc, tipo: 'allow' }], gastos: [], noIncluye: '' })
    .filter(f => f.frenada).map(f => f.id + '(' + f.avisos.filter(a => a.tipo === 'allowance').map(a => a.palabra).join(',') + ')').join(' ');
  const falsos = ['Generac standby generator 150 kW + ATS (quote)', 'Standard lighting package per fixture schedule (Acuity quote)',
    'Pass-through: utility company fees', 'Thru-wall utility fees (allowance)', 'Switchgear frame 2000A (CED quote)',
    'Data racks by owner IT vendor (allowance)', 'UL rated assemblies submittal (allowance)'];
  const fr = falsos.map(d => [d, frenaLinea(d)]);
  ok('ronda 4 · «standby», «Standard», «Pass-through», «Thru-wall», «Switchgear frame», «Data racks» y «rated» ya no frenan nada (antes: STAND, THROUGH, FRAME, RACK)',
    fr.every(([, f]) => f === ''), fr.filter(([, f]) => f).map(([d, f]) => d + ' → ' + f).join(' | ') || 'ninguna');
  // (ronda 5, R4-V1) palabra entera O su plural (W+S, W+ES), menos RACK; la palabra del aviso es la de FUERTES (sin la S)
  const buenos = [['SS hardware & anchors (racks de los switches y soportes)', 'hf(SOPORTE) rs(SOPORTE)'],
    ['H-frames for the disconnects (allowance)', 'hf(H FRAME)'], ['Unistrut supports for rooftop conduit (allowance)', 'hf(SUPPORT) rs(SUPPORT)'],
    ['Equipment stands for the chillers', 'hf(STAND) rs(STAND)'], ['Hilti firestop + caulking (allowance)', 'fs(FIRESTOP)'],
    ['Core drilling by GC', 'cd(CORE DRILL)'], ['NETA acceptance testing by third party', 'ir(NETA)'],
    ['Marcos H para los 2 desconectivos (allowance)', 'hf(MARCO) rs(MARCO)'], ['Soportería de acero inoxidable para los switches', 'hf(SOPORTERIA) rs(SOPORTERIA)'],
    ['Unistrut racking for the disconnects (allowance)', 'hf(RACKING) rs(RACKING)'], ['Unistrut frames for the 2 disconnects (allowance)', 'hf(UNISTRUT FRAME) rs(UNISTRUT FRAME)'],
    ['Supporting steel for the switches', 'hf(SUPPORTING) rs(SUPPORTING)'], ['Linkseals at the foundation wall', 'sl(LINKSEAL)'],
    ['Caulked penetrations by others', 'fs(CAULKED)']];
  const bu = buenos.map(([d, esperado]) => [d, esperado, frenaLinea(d)]);
  ok('ronda 4/5 · …y lo que sí es lo mismo sigue frenando: «soportes», «H-frames», «supports», «stands», Hilti, core drilling, NETA, «Marcos H», «Soportería», «racking», «Unistrut frames», «Supporting», «Linkseals» y «Caulked»',
    bu.every(([, e, f]) => e === f), bu.map(([d, e, f]) => (e === f ? '' : '✗ ') + d + ' → ' + (f || 'nada')).join(' | '));
  ok('ronda 4 · THROUGH, THRU, RATED, STANDARD y FRAME están en PALABRAS_VACIAS; FRAME y RACKS no son fuertes del soporte especial',
    ['THROUGH', 'THRU', 'RATED', 'STANDARD', 'FRAME'].every(w => RevisionConteo.PALABRAS_VACIAS.includes(w))
    && !RevisionConteo.FUERTES.soporte_especial.includes('FRAME') && !RevisionConteo.FUERTES.soporte_especial.includes('RACKS'));

  sec('13c · rp5: la pareja de una prueba especial necesita una palabra fuerte (TEST o PRUEBA solas no bastan)');
  await ponBase((() => { const d = DATOS(); d.catalogo.push(C(60, 'SOUND SETUP & TESTING', 'CLOCK + INTERCOM + SOUND', 'E', 0, 8, '14-LV')); return d; })());
  const rp5 = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [
    { id: 'r1', familia: 'prueba_especial', nombre: 'NETA ACCEPTANCE TESTING', catalogo: null, unidad: 'E', cantidad: 1, horas: 4 },
    { id: 'r2', familia: 'prueba_especial', nombre: 'SOUND SYSTEM TESTING', catalogo: 'SOUND SETUP & TESTING', unidad: 'E', cantidad: 1, horas: 4 },
    { id: 'r3', familia: 'prueba_especial', nombre: 'NETA ACCEPTANCE TESTING', catalogo: null, unidad: 'E', cantidad: 1, horas: 4 }] }, 50, { r3: 'SOUND SETUP & TESTING' }));
  ok('rp5 · «NETA ACCEPTANCE TESTING» ya no sugiere «SOUND SETUP & TESTING» (solo comparten TEST)', rp5[0].ok && rp5[0].sugerencias.length === 0, JSON.stringify(rp5[0].sugerencias));
  ok('rp5 · …y esa pareja, dada por Claude o elegida, sale en el paso 6 (dueño «nombre»): «TEST o PRUEBA solas no bastan»',
    !rp5[1].ok && rp5[1].paso === 6 && rp5[1].dueno === 'nombre' && /TEST o PRUEBA solas no bastan/.test(rp5[1].porque) && !rp5[2].ok && rp5[2].paso === 6,
    (rp5[1].porque || 'pasó') + ' / ' + (rp5[2].porque || 'pasó'));

  sec('13d · La medida: no se sugiere otra medida, y emparejada a mano avisa');
  await ponBase(DATOS());
  const med = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [
    { id: 'r1', familia: 'perforacion', nombre: '5" CORE DRILLING', catalogo: null, unidad: 'E', cantidad: 4, horas: 1.5 },
    { id: 'r2', familia: 'perforacion', nombre: '5" CORE DRILLING', catalogo: '2" CORE DRILLING', unidad: 'E', cantidad: 4, horas: 1.5 },
    { id: 'r3', familia: 'perforacion', nombre: '2" CORE DRILL', catalogo: '2" CORE DRILLING', unidad: 'E', cantidad: 4, horas: 1.5 }] }, 50)
    .map(f => ({ ok: f.ok, sug: f.sugerencias, pareja: f.pareja && f.pareja.item, avisos: f.avisos.map(a => a.tipo), txt: f.avisos.map(a => window.RevisionConteo.textoAviso(a)) })));
  ok('medida · «5" CORE DRILLING» ya no sugiere «2" CORE DRILLING»', med[0].ok && med[0].sug.length === 0, JSON.stringify(med[0].sug));
  ok('medida · emparejado a mano (campo «catalogo») con «2" CORE DRILLING»: pasa, pero con el aviso «medida»',
    med[1].ok && med[1].pareja === '2" CORE DRILLING' && med[1].avisos.includes('medida') && /otra medida/.test(med[1].txt.join(' ')), JSON.stringify(med[1].txt));
  ok('medida · …y con la misma medida (2" contra 2"), sin aviso', med[2].ok && !med[2].avisos.includes('medida'), JSON.stringify(med[2].avisos));
  const MD = RevisionConteo.medidaDistinta;
  ok('medida · se leen pulgadas, amperes y mm: 600A ≠ 400A, 1-1/4" = 1 1/4", 25MM ≠ 32MM; si uno no lleva medida, no cuenta',
    typeof MD === 'function' && MD('H-FRAME FOR 600A DISCONNECT', 'H-FRAME 400A') && !MD('1-1/4" SLEEVE', '1 1/4"  SLEEVE') && MD('25MM SLEEVE', '32MM SLEEVE')
    && !MD('INFRARED SCAN (NETA)', '2" CORE DRILLING') && !MD('RED FIRE CAULK 10.3 OZ TUBE', 'RED FIRE CAULK 10.3 OZ TUBE'));

  sec('13e · rp1: una prueba especial con pruebas o cierre ya en el estimado avisa «¿Ya va en …?» (solo aviso)');
  await ponBase(DATOS());
  const rp1 = await p.evaluate(() => window.MXP_PRUEBA.revision.prepara({ propuestas: [
    { id: 'r1', familia: 'prueba_especial', nombre: 'INSULATION RESISTANCE TEST - NEW FEEDERS', catalogo: null, unidad: 'E', cantidad: 1, horas: 2, chat: 'si' },
    { id: 'r2', familia: 'prueba_especial', nombre: 'GROUND RESISTANCE TEST', catalogo: null, unidad: 'E', cantidad: 1, horas: 2 }] }, 47)
    .map(f => ({ ok: f.ok, marcada: f.marcada, txt: f.avisos.filter(a => a.tipo === 'parecido').map(a => window.RevisionConteo.textoAviso(a)) })));
  ok('rp1 · «INSULATION RESISTANCE TEST - NEW FEEDERS» en el #47 pasa (no se rechaza) con «¿Ya va en «MEGGER TEST FEEDER (per feeder)» (renglón 304)?»',
    rp1[0].ok && rp1[0].txt.includes('¿Ya va en «MEGGER TEST FEEDER (per feeder)» (renglón 304)?'), JSON.stringify(rp1[0].txt));
  ok('rp1 · «GROUND RESISTANCE TEST» también avisa, también con el «AS-BUILT, PRUEBAS Y CIERRE» (renglón 307)',
    rp1[1].ok && rp1[1].txt.length >= 2 && rp1[1].txt.includes('¿Ya va en «AS-BUILT, PRUEBAS Y CIERRE (por proyecto)» (renglón 307)?'), JSON.stringify(rp1[1].txt));
  ok('rp1 · …y es solo un aviso: con «si» en el chat sigue llegando marcada', rp1[0].marcada === true);

  sec('13f · rp2: dos aparatos — cero_notas se relee de la base antes de escribir, y «Añadir» no duplica');
  // A · el iPad marcó una sección cotizada después de que este cargó: aquí «No va» no la borra
  await ponBase(conRev()); await abre(47);
  await p.evaluate(() => { const e = window.__bd.estimados.find(x => x.id === 47); e.cero_notas = Object.assign({}, e.cero_notas, { 'S:WIRING': { d: 'cotizado', f: '2026-12-18' } }); });
  await p.click('#rev-card .rev-nova[data-id="r5"]');
  await espera(() => ((window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo'].decisiones || {}).r5 || {}).d === 'no');
  let nb = (await bd()).estimados.find(e => e.id === 47).cero_notas;
  ok('rp2 · «No va» aquí no borra la sección que el otro aparato marcó cotizada después («S:WIRING» sigue, y las 5 de antes)',
    !!nb['S:WIRING'] && Object.keys(NOTAS_S).every(k => !!nb[k]) && nb['R:conteo'].decisiones.r5.d === 'no', Object.keys(nb).join(', '));
  // B · el otro aparato guardó la revisión: aquí (sin recargar) «ya lo cotizé» no la borra
  await ponBase(DATOS()); await abre(47);
  await p.evaluate(rev => { const e = window.__bd.estimados.find(x => x.id === 47); e.cero_notas = Object.assign({}, e.cero_notas, { 'R:conteo': rev }); }, guardado);
  await p.evaluate(() => { const s = document.querySelector('.sel-cero[data-item="CHILLER CONNECTION"]'); s.value = '__cot'; s.dispatchEvent(new Event('change')); });
  await espera(() => { const n = window.__bd.estimados.find(e => e.id === 47).cero_notas; return n['S:SWITCHGEAR'] && n['S:SWITCHGEAR'].f !== '2026-10-06'; });
  nb = (await bd()).estimados.find(e => e.id === 47).cero_notas;
  ok('rp2 · «ya lo cotizé» aquí no borra la revisión que el otro aparato guardó después («R:conteo» sigue)', !!nb['R:conteo'] && nb['R:conteo'].el === guardado.el, Object.keys(nb).join(', '));
  // C · si la base no contesta: la tarjeta no escribe nada y lo dice; «ya lo cotizé» sigue como antes
  await ponBase(conRev()); await abre(47); await limpiaToast();
  await p.evaluate(() => { window.__falla.leer = true; });
  await p.click('#rev-card .rev-nova[data-id="r5"]'); await p.waitForTimeout(400);
  const tC = await toast();
  ok('rp2 · sin poder leer la base, «No va» no escribe nada y avisa «No se pudo leer el estimado; inténtalo otra vez»',
    (await p.evaluate(() => window.__llamadas.cambiar.length)) === 0 && tC === 'No se pudo leer el estimado; inténtalo otra vez', tC);
  await limpiaToast();
  await p.click('#btn-rev-anadir'); await p.waitForTimeout(600);   // r1 y r2 llegan marcadas (chat «si»)
  ok('rp2 · …ni «Añadir» crea un renglón ni escribe la decisión', (await p.evaluate(() => window.__llamadas.crear.length + window.__llamadas.cambiar.length)) === 0
    && (await toast()) === 'No se pudo leer el estimado; inténtalo otra vez', await toast());
  await p.evaluate(() => { const s = document.querySelector('.sel-cero[data-item="CHILLER CONNECTION"]'); s.value = '__cot'; s.dispatchEvent(new Event('change')); });
  await p.waitForTimeout(400);
  nb = (await bd()).estimados.find(e => e.id === 47).cero_notas;
  ok('rp2 · …y «ya lo cotizé», sin poder leer la base, sigue como antes: escribe su «S:…» sobre lo de este aparato (como antes)',
    (await p.evaluate(() => window.__llamadas.cambiar.length)) === 1 && nb['S:SWITCHGEAR'].f !== '2026-10-06' && !!nb['R:conteo']);
  await p.evaluate(() => { window.__falla.leer = false; });
  // D · «Añadir» desde dos aparatos: el segundo (con la pantalla de antes) no crea otro renglón
  const marcaYAnade = async id => {
    await p.evaluate(id => { document.querySelectorAll('#rev-card .rev-chk').forEach(c => { c.checked = c.dataset.id === id; c.dispatchEvent(new Event('change')); }); }, id);
    await p.click('#btn-rev-anadir');
    await p.waitForFunction(() => !document.querySelector('#btn-rev-anadir[disabled]'), null, { timeout: 6000 });
    await p.waitForTimeout(400);
  };
  await ponBase(conRev()); await abre(47);
  const memoriaVieja = await bd();
  await marcaYAnade('r4');
  const n1D = (await bd()).items.filter(i => i.origen === 'revision-conteo').length;
  await p.evaluate(v => { window.MXP_PRUEBA.revision.olvida(); window.MXP_PRUEBA.e0.datos(JSON.parse(JSON.stringify(v))); }, memoriaVieja);   // el otro aparato
  await abre(47); await limpiaToast();
  const veR4 = await hay('#rev-card .rev-chk[data-id="r4"]');
  await marcaYAnade('r4');
  const filasD = (await bd()).items.filter(i => i.origen === 'revision-conteo');
  ok('rp2 · «Añadir» r4 en un aparato y luego en otro que no recargó (y todavía la ofrece): un solo renglón, y el aviso lo dice',
    n1D === 1 && veR4 && filasD.length === 1 && /ya estaba decidida/.test(await toast()), filasD.length + ' renglón(es) · ' + (await toast()));
  // E · el otro aparato creó el renglón y no alcanzó a guardar la decisión: aquí no se crea otro
  await ponBase(conRev()); await abre(47); await limpiaToast();
  await p.evaluate(() => { window.__bd.items.push({ id: 9800, estimado_id: 47, item: 'H-FRAME FOR DISCONNECT (ROOF)', cantidad: 2, precio: 0, horas: 4, unidad: 'E', origen: 'revision-conteo', codigo: null, orden: 903 }); });
  await marcaYAnade('r4');
  ok('rp2 · si la base ya tiene un renglón de la revisión con ese nombre (sin su decisión), «Añadir» no crea otro y dice cuál es',
    (await p.evaluate(() => window.__llamadas.crear.length)) === 0 && /ya está en el estimado \(renglón 9800\)/.test(await toast()), await toast());

  sec('13g · La hora de la tarjeta, en la hora del aparato (Edgar está en UTC−5); lo guardado sigue en UTC');
  const ctxNY = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block', timezoneId: 'America/New_York' });
  const pNY = await ctxNY.newPage(); pNY.on('pageerror', e => errs.push(String(e).slice(0, 200)));
  await pNY.goto('http://localhost:8896/index.html'); await pNY.waitForTimeout(400);
  const leida = await pNY.evaluate(d => { window.MXP_PRUEBA.e0.datos(d); const div = document.createElement('div'); div.innerHTML = window.MXP_PRUEBA.revision.tarjeta(47); return div.textContent.replace(/\s+/g, ' '); }, conRev());
  ok('«Leída el 18/12/2026 10:04» (las 15:04 UTC del bloque, en Nueva York), sin «UTC»', /Leída el 18\/12\/2026 10:04 ·/.test(leida) && !/UTC/.test(leida), leida.slice(0, 120));
  ok('…y lo guardado sigue en UTC («el» y «guardado» con su Z)', guardado.el === '2026-12-18T15:04Z' && /Z$/.test(guardado.guardado));
  await ctxNY.close();

  sec('13h · El selector «Pareja del catálogo», con la letra del resto de la tarjeta');
  await ponBase(DATOS()); await abre(47);
  const soloCore2 = bloque1(); soloCore2.propuestas = [Object.assign({}, soloCore2.propuestas[1], { nombre: '2" CORE DRILL' })]; soloCore2.dudas = [];
  await abrePegar(); await p.fill('#rev-texto', texto(soloCore2)); await abrePegar(); await p.click('#btn-rev-revisar'); await p.waitForTimeout(100); await p.click('#btn-rev-guardar');
  await espera(() => window.__bd.estimados.find(e => e.id === 47).cero_notas['R:conteo']);
  const letra = await p.evaluate(() => {
    const fila = document.querySelector('#rev-card .rev-fila[data-id="r2"]'), sel = fila && fila.querySelector('.rev-pareja');
    const ref = fila && fila.querySelector('.alcance-estado'), lab = sel && sel.closest('label');
    if (!sel || !ref || !lab) return null;
    const cs = e => getComputedStyle(e);
    return { sel: cs(sel).fontSize + ' ' + cs(sel).fontFamily, lab: cs(lab).fontSize + ' ' + cs(lab).fontFamily, ref: cs(ref).fontSize + ' ' + cs(ref).fontFamily,
             alto: Math.round(sel.getBoundingClientRect().height) };
  });
  // (el alto: el mínimo para tocar, 44 px, y no el campo de escribir de 54 px)
  ok('el selector y su etiqueta llevan la letra del texto de la fila (tamaño y familia), no la del campo grande de los formularios',
    !!letra && letra.sel === letra.ref && letra.lab === letra.ref && letra.alto <= 44, JSON.stringify(letra));

  /* ===================== 9. LA TARJETA NO MUEVE NINGÚN ESTIMADO ===================== */
  /* (ronda 4, 17/12) Antes decía «ningún estimado existente se mueve ni un centavo»: con F26 (lo que ya hay cuenta
     por clase de pieza) el #47 y el #38 reales SÍ cambian. Lo que se comprueba aquí es que LA TARJETA no mueve
     nada: sin revisión y con una revisión guardada (sin añadir nada), los números son los mismos. Y, a propósito,
     un #47 con un renglón de OTRO nombre que un automático (5 acoples de compresión de 3" contra el automático
     «3" EMT S.S. D/C COUPLING»): F26 lo descuenta (15 → 10), con la tarjeta y sin ella. */
  sec('9 · La tarjeta de la revisión no mueve ningún estimado (como en e13)');
  const CPL3_COMPR = T(399, 47, '3"           EMT STEEL COMPR. COUPLING', 5, 10.5, 0.12, 'E');
  const mideCon = async (conR, conCompr) => {
    await ponBase((() => { const d = DATOS();
      if (conCompr) d.items.push(JSON.parse(JSON.stringify(CPL3_COMPR)));
      if (conR) d.estimados.forEach(e => { e.cero_notas = Object.assign({}, e.cero_notas || {}, { 'R:conteo': guardado }); });
      return d; })());
    return p.evaluate(d => {
      const r2 = v => Math.round(v * 100) / 100, o = {};
      for (const est of d.estimados.filter(e => e.id !== 50)) {
        const c = window.MXP_PRUEBA.e0.calcula(est);
        o[est.id] = { bid: r2(c.bid), horas: r2(c.horas), mat: r2(c.totalMaterial),
          autos: c.autos.map(a => [a.item.replace(/\s+/g, ' ').trim(), r2(a.cantidad), a.precio, (a.reglaIds || []).join('+')].join('|')),
          motCpl3: (c.autos.find(a => a.item.replace(/\s+/g, ' ').trim() === '3" EMT S.S. D/C COUPLING') || {}).auto || '',
          horasProp: window.MXP_PRUEBA.e0.horas(c.items, est, d.config).filas.map(f => f.id + ':' + f.cantidad + ':' + f.ya) };
      }
      return o;
    }, await bd());
  };
  const igual9 = (a, v) => a.bid === v.bid && a.horas === v.horas && a.mat === v.mat && JSON.stringify(a.autos) === JSON.stringify(v.autos)
    && JSON.stringify(a.horasProp) === JSON.stringify(v.horasProp);
  // a) los datos de siempre: sin revisión (la tarjeta vacía) y con una guardada, idénticos a la v319
  for (const conR of [false, true]) {
    const ahora = await mideCon(conR, false);
    for (const id of ['47', '48', '49']) {
      const a = ahora[id], v = V319[id];
      ok(`#${id}${conR ? ' (con un R:conteo guardado)' : ' (sin revisión: la tarjeta vacía)'}: bid, horas, material, automáticos y horas del proyecto idénticos a la v319`,
        igual9(a, v), `$${a.bid} vs $${v.bid}`);
    }
  }
  // b) el #47 con 5 acoples de compresión de 3" (otro nombre que el automático): F26 los descuenta, con la tarjeta y sin ella
  const sinT9 = await mideCon(false, true), conT9 = await mideCon(true, true);
  const autosF26 = V319['47'].autos.map(x => x.indexOf('3" EMT S.S. D/C COUPLING|') === 0 ? x.replace('|15|', '|10|') : x);
  ok('F26 a propósito: el #47 con 5 «3" EMT STEEL COMPR. COUPLING» lleva 10 acoples automáticos de 3" (no 15) y lo dice («ya venían 5»); lo demás, como en la v319',
    JSON.stringify(sinT9['47'].autos) === JSON.stringify(autosF26) && /ya venían 5/.test(sinT9['47'].motCpl3)
    && JSON.stringify(sinT9['47'].horasProp) === JSON.stringify(V319['47'].horasProp) && sinT9['47'].bid !== V319['47'].bid,
    sinT9['47'].autos.filter(x => /^3" EMT S.S. D\/C COUPLING/.test(x)).join(' ') + ' · ' + sinT9['47'].motCpl3 + ` · $${sinT9['47'].bid}`);
  ok('…y la tarjeta no lo mueve: sin revisión y con una revisión guardada, el #47 (con ese renglón), el #48 y el #49 dan los mismos números',
    ['47', '48', '49'].every(id => igual9(conT9[id], sinT9[id])) && igual9(sinT9['48'], V319['48']) && igual9(sinT9['49'], V319['49']),
    ['47', '48', '49'].map(id => `#${id} $${sinT9[id].bid} / $${conT9[id].bid}`).join(' · '));
  // el editor entero de cada estimado se pinta sin errores
  await ponBase(DATOS());
  const errAntes = errs.length;
  const pintados = await p.evaluate(() => [47, 48, 49, 50].map(id => { try { const r = window.MXP_PRUEBA.e0.editor(id); return /Resumen — fórmula Max Power/.test(r.txt) && r.ids.indexOf('rev-card') >= 0; } catch (e) { return String(e); } }));
  ok('el editor de los 4 estimados de prueba se pinta entero, con la tarjeta y sin errores', pintados.every(x => x === true) && errs.length === errAntes, JSON.stringify(pintados));

  ok('ningún error de la página en toda la prueba', errs.length === 0, errs.join(' | '));
  console.log(R.join('\n'));
  const fallan = R.filter(x => x.startsWith('  ✗')).length, total = R.filter(x => /^  [✓✗]/.test(x)).length;
  console.log(`\n${total - fallan}/${total} ok`);
  await b.close(); srv.close();
  process.exit(fallan ? 1 : 0);
})().catch(e => { console.error(e); process.exit(2); });
