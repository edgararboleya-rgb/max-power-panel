/* E49 · F3 (14/12/2026) — los 90s del EMT de 1-1/4" y más (feeders).
   El PVC y el GRS ya llevaban 3 codos por tirada, y el EMT chico trae los suyos en las
   recetas (o se dobla en obra). El EMT grande salía SIN codos. Ahora: 2 por tirada
   (la entrada y la salida; pregunta 3.6, opción a), contando las tiradas como los
   conectores del EMT grande: las que mandó Planos, y cada renglón sin tiradas como una.
   Se descuentan los 90s contados en Planos o puestos a mano, no los de las recetas
   completas. El número se cambia en la tabla de consumibles (0 = apagada).
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e49.js            */
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..');
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webmanifest': 'application/json' };
const srv = http.createServer((req, res) => {
  let p = req.url.split('?')[0]; if (p === '/') p = '/index.html';
  fs.readFile(path.join(ROOT, p), (e, d) => {
    if (e) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(p)] || 'application/octet-stream' }); res.end(d);
  });
});
const R = []; const ok = (n, c, d) => R.push((c ? '  ✓ ' : '  ✗ ') + n + (d !== undefined ? '   [' + d + ']' : ''));
// los nombres como están en el catálogo de Edgar («1 1/4"» con espacio, columnas con espacios)
const CAT = [
  { item: '3/4"       EMT CONDUIT',               unidad: 'LF', precio: 0.95,  horas_unidad: 0.035, codigo: '09-COND' },
  { item: '1 1/4"    EMT CONDUIT',                unidad: 'LF', precio: 2.10,  horas_unidad: 0.05,  codigo: '09-COND' },
  { item: '2"           EMT CONDUIT',             unidad: 'LF', precio: 4.20,  horas_unidad: 0.07,  codigo: '09-COND' },
  { item: '3"           EMT CONDUIT',             unidad: 'LF', precio: 8.90,  horas_unidad: 0.10,  codigo: '09-COND' },
  { item: '3/4"       EMT ELBOW',                 unidad: 'E',  precio: 1.27,  horas_unidad: 0.09,  codigo: '09-COND' },
  { item: '1 1/4"    EMT ELBOW',                  unidad: 'E',  precio: 2.55,  horas_unidad: 0.13,  codigo: '09-COND' },
  { item: '2"           EMT ELBOW',               unidad: 'E',  precio: 11.32, horas_unidad: 0.19,  codigo: '09-COND' },
  { item: '3"           EMT ELBOW',               unidad: 'E',  precio: 43.27, horas_unidad: 0.25,  codigo: '09-COND' },
  { item: '2"         PVC  ELBOW',                unidad: 'E',  precio: 1.70,  horas_unidad: 0.3,   codigo: '09-COND' },
  { item: '2"         PVC CONDUIT',               unidad: 'LF', precio: 1.10,  horas_unidad: 0.05,  codigo: '09-COND' },
  { item: '2"           EMT S.S. D/C CONNECTOR',  unidad: 'E',  precio: 2.50,  horas_unidad: 0.1,   codigo: '09-COND' },
  { item: '2"           GRS 90 D.ELBOW',          unidad: 'E',  precio: 9.63,  horas_unidad: 0.6,   codigo: '09-COND' }
];
const it = (item, cantidad, unidad, deEnsamble) => ({ item, cantidad, unidad, precio: 0, horas: 0, deEnsamble: deEnsamble || '', sinLineales: false, origen: 'takeoff' });
const T2 = '2"           EMT CONDUIT', T3 = '3"           EMT CONDUIT', T114 = '1 1/4"    EMT CONDUIT', T34 = '3/4"       EMT CONDUIT';
const E2 = '2" EMT ELBOW', E3 = '3" EMT ELBOW', E114 = '1 1/4" EMT ELBOW', E34 = '3/4" EMT ELBOW';

(async () => {
  await new Promise(r => srv.listen(8869, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block' });
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 160)));
  await p.goto('http://localhost:8869/index.html'); await p.waitForTimeout(500);
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT);
  const corre = (base, est, cfg) => p.evaluate(([base, est, cfg]) => {
    const r = window.MXP_PRUEBA.e0.consumibles(base, est, cfg);
    return { avisos: r.avisos || [], autos: r.autos.map(a => ({ item: a.item.replace(/\s+/g, ' ').trim(), q: a.cantidad, motivo: a.auto, porRegla: a.porRegla || {} })) };
  }, [base, est, cfg || {}]);
  const norm = s => s.replace(/\s+/g, ' ').trim();
  const busca = (r, frag) => r.autos.find(x => x.item === norm(frag));
  const q = (r, frag) => { const a = busca(r, frag); return a ? a.q : 0; };
  const mot = (r, frag) => { const a = busca(r, frag); return a ? a.motivo : ''; };

  // 1 · 2 tiradas de 2" que mandó Planos → 4 codos de 2"
  const dos = await corre([it(T2, 200, 'LF')], { soporte: 'pared', corridas: { [T2]: [120, 80] } });
  ok('2 tiradas de 2" (Planos) → 4 codos de 2"', q(dos, E2) === 4, q(dos, E2) + ' · ' + mot(dos, E2));
  ok('el motivo dice 2 por tirada, entrada y salida, y las corridas de Planos', /2 por tirada en 2" EMT \(entrada y salida\)/.test(mot(dos, E2)) && /2 corrida\(s\) medida\(s\) en Planos/.test(mot(dos, E2)), mot(dos, E2));
  // 2 · un renglón sin tiradas cuenta como una tirada
  const sinT = await corre([it(T2, 150, 'LF')], { soporte: 'pared' });
  ok('150 ft de 2" sin tiradas de Planos → una tirada → 2 codos', q(sinT, E2) === 2 && /1 renglón\(es\) sin corridas/.test(mot(sinT, E2)), q(sinT, E2) + ' · ' + mot(sinT, E2));
  // 3 · el EMT chico no lleva (sus codos vienen en las recetas o se dobla)
  const chico = await corre([it(T34, 300, 'LF')], { soporte: 'pared', corridas: { [T34]: [100, 100, 100] } });
  ok('EMT de 3/4" (3 tiradas) → ningún codo automático', q(chico, E34) === 0, q(chico, E34));
  // 4 · tallas por separado, cada una con su codo (y el nombre «1 1/4"» del catálogo)
  const mix = await corre([it(T114, 90, 'LF'), it(T3, 300, 'LF')], { soporte: 'pared', corridas: { [T114]: [45, 45], [T3]: [150, 150] } });
  ok('1-1/4" (2 tiradas) y 3" (2 tiradas) → 4 y 4, cada talla con su codo', q(mix, E114) === 4 && q(mix, E3) === 4, q(mix, E114) + ' / ' + q(mix, E3));
  // 5 · los contados en Planos o puestos a mano se descuentan
  const mano = await corre([it(T2, 200, 'LF'), it('2"           EMT ELBOW', 3, 'E')], { soporte: 'pared', corridas: { [T2]: [100, 100] } });
  ok('3 codos de 2" ya contados en Planos → la regla pone solo 1', q(mano, E2) === 1 && /ya venían 3/.test(mot(mano, E2)), q(mano, E2) + ' · ' + mot(mano, E2));
  const masMano = await corre([it(T2, 200, 'LF'), it('2"           EMT ELBOW', 6, 'E')], { soporte: 'pared', corridas: { [T2]: [100, 100] } });
  ok('6 codos a mano (la regla pedía 4) → ninguno más', q(masMano, E2) === 0, q(masMano, E2));
  // 6 · los de una receta completa son de SU tubo: no se descuentan
  const rec = await corre([it(T2, 200, 'LF'), it('2"           EMT ELBOW', 2, 'E', 'FEEDER 2" — RECETA')], { soporte: 'pared', corridas: { [T2]: [100, 100] } });
  ok('2 codos de una receta completa no se descuentan → siguen los 4', q(rec, E2) === 4, q(rec, E2));
  // 7 · se cambia en la tabla: 3 por tirada, o 0 = apagada
  const tres = await corre([it(T2, 200, 'LF')], { soporte: 'pared', corridas: { [T2]: [120, 80] } }, { consumibles: { emt90G: 3 } });
  const cero = await corre([it(T2, 200, 'LF')], { soporte: 'pared', corridas: { [T2]: [120, 80] } }, { consumibles: JSON.stringify({ emt90G: 0 }) });
  ok('en la tabla: 3 por tirada → 6; en 0 → ninguno (apagada)', q(tres, E2) === 6 && q(cero, E2) === 0, q(tres, E2) + ' / ' + q(cero, E2));
  // 8 · sin el codo en el catálogo: se avisa con la talla
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT.filter(c => !/^2"\s+EMT ELBOW$/.test(c.item)));
  const falta = await corre([it(T2, 200, 'LF')], { soporte: 'pared', corridas: { [T2]: [120, 80] } });
  const av = falta.avisos.find(a => /90s por tirada/.test(a)) || '';
  ok('sin «2" EMT ELBOW» en el catálogo → aviso con la talla, y ningún codo de otra talla', /no encuentro «2" EMT ELBOW»/.test(av) && q(falta, E3) === 0 && q(falta, E114) === 0, av);
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT);
  // 9 · lo demás sigue igual: el PVC con sus 3 por tirada y los conectores del EMT grande
  const pvc = await corre([it('2"         PVC CONDUIT', 100, 'LF'), it(T2, 200, 'LF')], { soporte: 'pared', corridas: { '2"         PVC CONDUIT': [100], [T2]: [120, 80] } });
  ok('PVC de 2" (1 tirada) sigue con 3 codos de PVC, y el EMT 2" con sus 4 y sus 4 conectores', q(pvc, '2" PVC ELBOW') === 3 && q(pvc, E2) === 4 && q(pvc, '2" EMT S.S. D/C CONNECTOR') === 4,
    [q(pvc, '2" PVC ELBOW'), q(pvc, E2), q(pvc, '2" EMT S.S. D/C CONNECTOR')].join(' / '));
  ok('ningún codo de GRS sale del EMT', q(pvc, '2" GRS 90 D.ELBOW') === 0, q(pvc, '2" GRS 90 D.ELBOW'));
  ok('cero errores de página', errs.length === 0, errs.join(' | '));

  // en inglés
  const pe = await (await b.newContext({ serviceWorkers: 'block' })).newPage();
  await pe.addInitScript(() => { try { localStorage.setItem('mxp_idioma', 'en'); } catch (e) {} });
  await pe.goto('http://localhost:8869/index.html'); await pe.waitForTimeout(1200);
  const en = await pe.evaluate(s => window.MXP_I18N.traducir(s), q(mano, E2) + ' E · ' + mot(mano, E2));
  ok('en inglés: el motivo entero', /EMT 1-1\/4" and up: 90s per run — 2 per run on 2" EMT \(in and out\)/.test(en) && /run\(s\) measured in Planos/.test(en) && !/tirada|venían/.test(en), en);
  const tabla = await pe.evaluate(() => window.MXP_I18N.traducir('por cada tirada de ese tubo que mandó Planos, por talla de tubo · siempre, EMT de 1-1/4" en adelante · aquí puso'));
  ok('en inglés: la fila de la tabla', /per run of that conduit sent by Planos/.test(tabla) && /1-1\/4"/.test(tabla) && !/siempre|tirada/.test(tabla), tabla);

  await b.close(); srv.close();
  console.log('E49 · F3: los 90s del EMT de 1-1/4" y más (2 por tirada)'); console.log(R.join('\n'));
  const mal = R.filter(l => l.startsWith('  ✗')).length;
  console.log(mal ? `FALLA (${mal})` : `TODO BIEN (${R.length})`);
  process.exit(mal ? 1 : 0);
})();
