/* E46 · F13, F14 y F15 (03/12/2026) — tres fallos viejos de los consumibles automáticos.
   · F13: con trapecio, la regla «Unistrut (pies)» buscaba «UNISTRUT 1-5/8» y el catálogo
     lo llama «1-5/8" UNISTRUT»: el trapecio salía sin canal.
   · F14: los conectores «por caja» se repartían entre TODAS las tallas por pies: un feeder
     de 3" sin cajas se llevaba conectores de 3" por las cajas de los circuitos de 1/2".
     Ahora las cajas reparten solo al EMT de 1" para abajo, y el de 1-1/4" y más lleva 2 por
     tirada (las de Planos; sin ellas, cada renglón cuenta como una).
   · F15: la JB 1900 y su tapa salían por cada 100 ft de TODO el EMT, también en feeders de
     2" a 4" (una caja de 4" no recibe ese tubo). Ahora van con el EMT de 1" para abajo, y el
     grande lleva su pull box NEMA-1 del NEC 314.28 (8 veces la talla), una por cada 100 ft
     de cada tirada de Planos pasados los primeros 100 (sin tiradas, avisa: no adivina).
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e46.js            */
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
// los nombres TAL CUAL el catálogo de Edgar (espacios raros incluidos)
const CAT = [
  { item: '1/2"     EMT CONDUIT',                 unidad: 'LF', precio: 0.6124, horas_unidad: 0.03,  codigo: '09-COND' },
  { item: '1/2"       EMT S.S. D/C COUPLING',     unidad: 'E',  precio: 0.4529, horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '1/2"       EMT S.S. D/C CONNECTOR',    unidad: 'E',  precio: 1.1679, horas_unidad: 0.06,  codigo: '09-COND' },
  { item: '1/2"      EMT STRAP 1 HOLE STRAP',     unidad: 'E',  precio: 0.1459, horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '1/2"  EMT UNISTRUT STRAP',             unidad: 'E',  precio: 0.60,   horas_unidad: 0.03,  codigo: '09-COND' },
  { item: 'TAPCON 1/4" x 1-1/4"',                 unidad: 'E',  precio: 0.35,   horas_unidad: 0.01,  codigo: '09-COND' },
  { item: 'JB 1900 BOX',                          unidad: 'E',  precio: 1.04,   horas_unidad: 0.25,  codigo: '09-COND' },
  { item: '4"X4" BLANK COVER',                    unidad: 'E',  precio: 0.804,  horas_unidad: 0.07,  codigo: '09-COND' },
  { item: '1 1/4"    EMT S.S. D/C CONNECTOR',     unidad: 'E',  precio: 0.53,   horas_unidad: 0.085, codigo: '09-COND' },
  { item: '2"           EMT S.S. D/C  CONNECTOR', unidad: 'E',  precio: 1.9153, horas_unidad: 0.1,   codigo: '09-COND' },
  { item: '3"           EMT S.S. D/C CONNECTOR',  unidad: 'E',  precio: 7.4747, horas_unidad: 0.2,   codigo: '09-COND' },
  { item: '3 1/2"    EMT S.S. D/C CONNECTOR',     unidad: 'E',  precio: 3.31,   horas_unidad: 0.25,  codigo: '09-COND' },
  { item: '4"           EMT S.S. D/C  CONNECTOR', unidad: 'E',  precio: 4.19,   horas_unidad: 0.3,   codigo: '09-COND' },
  { item: '3/4"       UNISTRUT',                  unidad: 'LF', precio: 2.805,  horas_unidad: 0.15,  codigo: '09-COND' },
  { item: '1-5/8"    UNISTRUT',                   unidad: 'LF', precio: 3.175,  horas_unidad: 0.15,  codigo: '09-COND' },
  { item: 'ALL-THREAD ROD 1/4"',                  unidad: 'LF', precio: 0.85,   horas_unidad: 0.03,  codigo: '09-COND' },
  // las pull box del catálogo de Edgar (NEMA-1 y NEMA-3R)
  { item: '6"x6"x6" PULL BOX NEMA-1',             unidad: 'E',  precio: 9.083,  horas_unidad: 0.5,   codigo: '09-COND' },
  { item: '8"x8"x8" PULL BOX NEMA-1',             unidad: 'E',  precio: 10.5,   horas_unidad: 0.8,   codigo: '09-COND' },
  { item: '10"x10"x10" PULL BOX NEMA-1',          unidad: 'E',  precio: 11.55,  horas_unidad: 1,     codigo: '09-COND' },
  { item: '12"x12"x12" PULL BOX NEMA-1',          unidad: 'E',  precio: 14.7,   horas_unidad: 1.25,  codigo: '09-COND' },
  { item: '18"x18"x18" PULL BOX NEMA-1',          unidad: 'E',  precio: 36.75,  horas_unidad: 1.5,   codigo: '09-COND' },
  { item: '24"x24"x24" PULL BOX NEMA-1',          unidad: 'E',  precio: 42,     horas_unidad: 2,     codigo: '09-COND' },
  { item: '36"x36"x36" PULL BOX NEMA-1',          unidad: 'E',  precio: 100,    horas_unidad: 3,     codigo: '09-COND' },
  { item: '24"x24"x24" PULL BOX NEMA-3R',         unidad: 'E',  precio: 80.787, horas_unidad: 3,     codigo: '09-COND' },
  { item: '16"x16"x16" PULL BOX NEMA-1',          unidad: 'EA', precio: 185,    horas_unidad: 1.5,   codigo: '09-COND' }
];
const it = (item, cantidad, unidad, deEnsamble, codigo) => Object.assign({ item, cantidad, unidad, precio: 0, horas: 0, deEnsamble: deEnsamble || '', sinLineales: false, origen: 'takeoff' }, codigo !== undefined ? { codigo } : {});
const T12 = '1/2"     EMT CONDUIT', T114 = '1-1/4"  EMT CONDUIT', T2 = '2"   EMT CONDUIT', T3 = '3"   EMT CONDUIT', T35 = '3-1/2"  EMT CONDUIT', T4 = '4"   EMT CONDUIT';
const CON = '1/2" EMT S.S. D/C CONNECTOR', CON2 = '2" EMT S.S. D/C CONNECTOR', CON3 = '3" EMT S.S. D/C CONNECTOR';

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
    return { avisos: (r.avisos || []).concat(r.avisosCorridas || []), autos: r.autos.map(a => ({ item: a.item.replace(/\s+/g, ' ').trim(), q: a.cantidad, motivo: a.auto, porRegla: a.porRegla || {} })) };
  }, [base, est, cfg || {}]);
  // el nombre exacto primero: «2" EMT … CONNECTOR» está DENTRO de «1/2" EMT … CONNECTOR»
  const busca = (r, frag) => r.autos.find(x => x.item === frag) || r.autos.find(x => x.item.includes(frag));
  const q = (r, frag) => { const a = busca(r, frag); return a ? a.q : 0; };
  const mot = (r, frag) => { const a = busca(r, frag); return a ? a.motivo : ''; };
  const lista = r => r.autos.map(a => a.q + ' ' + a.item).join(' | ');

  /* === F13 · el canal del trapecio === */
  const trap = await corre([it(T12, 160, 'LF')], { soporte: 'unistrut', pct_rack: 0.5 });
  const strut = trap.autos.find(a => a.item === '1-5/8" UNISTRUT');
  ok('F13: con trapecio al 50 % de 160 ft (10 trapecios, uno cada 8 ft) salen 20 ft de «1-5/8" UNISTRUT», 2 por trapecio',
    !!strut && strut.porRegla.strut === 20, strut ? JSON.stringify(strut.porRegla) : lista(trap));
  ok('F13: y ya no avisa que «Unistrut (pies)» no encontró su pieza', !trap.avisos.some(a => /Unistrut \(pies\)/.test(a)), trap.avisos.join(' | '));
  ok('F13: el canal del trapecio no se confunde con el strap ni con el fino', !!strut && !trap.autos.some(a => a.item === '3/4" UNISTRUT'), lista(trap));

  /* === F14 · los conectores de las cajas, solo al EMT de 1" para abajo === */
  // el ejemplo de la revisión: un feeder de 3" con 2 tiradas, y circuitos de 1/2" con 40 cajas
  const f14 = await corre([it(T12, 400, 'LF'), it('JB 1900 BOX', 40, 'E'), it(T3, 200, 'LF')], { soporte: 'pared', corridas: { [T3]: [100, 100] } });
  ok('F14: feeder de 3" con 2 tiradas → 4 conectores de 3" (antes 27, por las cajas de 1/2")', q(f14, CON3) === 4, q(f14, CON3) + ' · ' + mot(f14, CON3));
  ok('F14: y las 40 cajas llevan sus 80 conectores todos en 1/2" (antes 53)', q(f14, CON) === 80, q(f14, CON));
  ok('F14: el renglón del 3" dice por qué: 2 por tirada, el EMT grande no va por caja',
    /2 por tirada \(punta A y punta B\) en 3": de 1-1\/4" en adelante no van por caja · 2 corrida\(s\) medida\(s\) en Planos/.test(mot(f14, CON3)), mot(f14, CON3));
  // sin corridas de Planos (estimado viejo o renglón a mano): cada renglón del feeder cuenta como una tirada
  const sinRuns = await corre([it(T12, 100, 'LF'), it('JB 1900 BOX', 10, 'E'), it(T2, 150, 'LF'), it(T2, 90, 'LF')], { soporte: 'pared' });
  ok('F14: sin corridas, dos renglones de 2" → 4 conectores de 2" (una tirada cada uno), y los 20 de las cajas en 1/2"',
    q(sinRuns, CON2) === 4 && q(sinRuns, CON) === 20, q(sinRuns, CON2) + ' / ' + q(sinRuns, CON) + ' · ' + mot(sinRuns, CON2));
  // un trabajo de solo feeder, sin cajas ni corridas: antes no sacaba ni un conector
  const soloFeeder = await corre([it(T2, 80, 'LF')], { soporte: 'pared' });
  ok('F14: solo un feeder de 2" a mano, sin cajas ni corridas → 2 conectores (antes 0)', q(soloFeeder, CON2) === 2, lista(soloFeeder));
  // lo puesto a mano en ese renglón se descuenta
  const aMano = await corre([it(T3, 200, 'LF'), it('3"           EMT S.S. D/C CONNECTOR', 3, 'E')], { soporte: 'pared', corridas: { [T3]: [100, 100] } });
  ok('F14: 2 tiradas de 3" con 3 conectores puestos a mano → sale 1 más', q(aMano, CON3) === 1, q(aMano, CON3) + ' · ' + mot(aMano, CON3));
  // con partidas: un renglón del feeder con sus tiradas y otro puesto a mano en el panel (sin partida)
  const part = await corre([it(T3, 200, 'LF', '', '06-FEED'), it(T3, 60, 'LF', '', null)], { soporte: 'pared', corridas: { [T3]: { '06-FEED': [100, 100] } } });
  ok('F14: con partidas, 2 tiradas de Planos + un renglón de 3" puesto a mano → 6 conectores', q(part, CON3) === 6, q(part, CON3) + ' · ' + mot(part, CON3));
  // si la regla está en 0 (apagada), tampoco va por tirada
  const apagada = await corre([it(T3, 200, 'LF')], { soporte: 'pared', corridas: { [T3]: [100, 100] } }, { consumibles: '{"conector":0}' });
  ok('F14: con «Conectores» en 0 no sale ninguno', q(apagada, CON3) === 0, lista(apagada));

  /* === F15 · la caja de paso con el EMT chico; la pull box con el grande === */
  const f15 = await corre([it(T12, 300, 'LF'), it(T3, 450, 'LF')], { soporte: 'pared', corridas: { [T3]: [250, 200] } });
  ok('F15: 300 ft de 1/2" + 450 ft de 3" → 3 JB 1900 y 3 tapas (solo el 1/2"; antes 8 y 8)',
    q(f15, 'JB 1900 BOX') === 3 && q(f15, 'BLANK COVER') === 3, q(f15, 'JB 1900 BOX') + ' / ' + q(f15, 'BLANK COVER'));
  ok('F15: tiradas de 3" de 250 y 200 ft → 2 + 1 = 3 pull box de 24" (8 × 3"), NEMA-1',
    q(f15, '24"x24"x24" PULL BOX NEMA-1') === 3 && !q(f15, 'NEMA-3R'), lista(f15));
  ok('F15: el renglón dice el tamaño y de dónde sale', /3" → 24" \(NEC 314\.28: 8 veces la talla en tiro recto\) · 2 corrida\(s\) medida\(s\) en Planos/.test(mot(f15, 'PULL BOX')), mot(f15, 'PULL BOX'));
  const corta = await corre([it(T3, 200, 'LF')], { soporte: 'pared', corridas: { [T3]: [100, 100] } });
  ok('F15: dos tiradas de 100 ft → ninguna pull box (las puntas van al panel o al equipo)', !q(corta, 'PULL BOX'), lista(corta));
  const justo = await corre([it(T3, 101, 'LF')], { soporte: 'pared', corridas: { [T3]: [101] } });
  ok('F15: una tirada de 101 ft → 1', q(justo, 'PULL BOX') === 1, lista(justo));
  // el tamaño por talla (una tirada de 150 ft en cada una → 1 caja)
  const tam = await corre([it(T114, 150, 'LF'), it(T2, 150, 'LF'), it(T35, 150, 'LF'), it(T4, 150, 'LF')], { soporte: 'pared', corridas: { [T114]: [150], [T2]: [150], [T35]: [150], [T4]: [150] } });
  ok('F15: 1-1/4" → la de 10"; 2" → la de 16" (la más chica que cabe, no la de 18")', q(tam, '10"x10"x10" PULL BOX') === 1 && q(tam, '16"x16"x16" PULL BOX') === 1 && !q(tam, '18"x18"x18"'), lista(tam));
  ok('F15: 3-1/2" y 4" piden 28" y 32" → las dos la de 36", en un renglón que nombra las dos tallas',
    q(tam, '36"x36"x36" PULL BOX NEMA-1') === 2 && /3-1\/2", 4" → 36"/.test(mot(tam, '36"x36"x36"')), q(tam, '36"x36"x36"') + ' · ' + mot(tam, '36"x36"x36"'));
  /* sin tiradas de Planos NO se adivina: un renglón de 600 ft de 2" pueden ser 6 feeders de 100 ft
     (ninguna caja) o uno de 600 (cinco cajas de $185). Se avisa con los pies y la caja que tocaría */
  const sinTir = await corre([it(T2, 220, 'LF'), it(T3, 80, 'LF')], { soporte: 'pared' });
  ok('F15: sin tiradas de Planos no sale ninguna pull box (no se adivina cuántos feeders hay en un renglón)', !q(sinTir, 'PULL BOX'), lista(sinTir));
  ok('F15: y se avisa con los pies y la caja que tocaría (solo el de 220 ft: 80 ft no llevan)',
    sinTir.avisos.some(a => /^Pull box NEC 314\.28 \(EMT 1-1\/4" y más\): 220 ft de 2" EMT sin tiradas de Planos .* ponla a mano \(la de 16"\)$/.test(a)) && !sinTir.avisos.some(a => /ft de 3" EMT sin tiradas/.test(a)),
    sinTir.avisos.join(' | '));
  // con partidas: la tirada de Planos saca su caja, el renglón puesto a mano solo avisa
  const mixto = await corre([it(T3, 250, 'LF', '', '06-FEED'), it(T3, 300, 'LF', '', null)], { soporte: 'pared', corridas: { [T3]: { '06-FEED': [250] } } });
  ok('F15: tirada de 250 ft de Planos → 2 cajas; el renglón de 300 ft puesto a mano no suma, avisa',
    q(mixto, 'PULL BOX') === 2 && mixto.avisos.some(a => /300 ft de 3" EMT sin tiradas/.test(a)), q(mixto, 'PULL BOX') + ' · ' + mixto.avisos.join(' | '));
  ok('F15: con solo EMT grande no sale ninguna JB 1900 ni tapa', !q(tam, 'JB 1900') && !q(tam, 'BLANK COVER'), lista(tam));
  const mia = await corre([it(T3, 250, 'LF'), it('24"x24"x24" PULL BOX NEMA-1', 1, 'E')], { soporte: 'pared', corridas: { [T3]: [250] } });
  ok('F15: una pull box de 24" puesta a mano se descuenta (250 ft piden 2 → sale 1)', q(mia, '24"x24"x24" PULL BOX NEMA-1') === 1, lista(mia));
  const cada50 = await corre([it(T3, 250, 'LF')], { soporte: 'pared', corridas: { [T3]: [250] } }, { consumibles: '{"pullbox":2}' });
  ok('F15: si Edgar pone 2 (una cada 50 ft), 250 ft → 4', q(cada50, 'PULL BOX') === 4, lista(cada50));
  const off = await corre([it(T3, 250, 'LF')], { soporte: 'pared', corridas: { [T3]: [250] } }, { consumibles: '{"pullbox":0}' });
  ok('F15: en 0 está apagada', !q(off, 'PULL BOX'), lista(off));
  // sin pull box en el catálogo: avisa con la talla
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT.filter(c => !/PULL BOX/.test(c.item)));
  const sinPB = await corre([it(T3, 250, 'LF')], { soporte: 'pared', corridas: { [T3]: [250] } });
  ok('F15: sin pull box en el catálogo lo dice, con la talla', sinPB.avisos.some(a => /Pull box NEC 314\.28 .*no encuentro «3" PULL BOX NEMA-1»/.test(a)), sinPB.avisos.join(' | '));
  ok('cero errores de página', errs.length === 0, errs.join(' | '));

  /* === En inglés (el botón de idioma del panel) === */
  const pe = await (await b.newContext({ serviceWorkers: 'block' })).newPage();
  const errsE = []; pe.on('pageerror', e => errsE.push(String(e).slice(0, 160)));
  await pe.addInitScript(() => { try { localStorage.setItem('mxp_idioma', 'en'); } catch (e) {} });
  await pe.goto('http://localhost:8869/index.html'); await pe.waitForTimeout(1200);
  const casos = [mot(f14, CON3), mot(f15, 'PULL BOX'), mot(sinRuns, CON2), mot(tam, '36"x36"x36"'), mot(mia, '24"x24"x24"'),
    sinTir.avisos.find(a => /sin tiradas de Planos/.test(a)) || 'falta el aviso',
    'por cada 100 ft de tubo · siempre, EMT hasta 1" (una caja de 4" no recibe tubo más grueso) · aquí puso',
    'por cada caja del estimado, por talla de tubo · siempre, por caja el EMT hasta 1" (de 1-1/4" en adelante, 2 por tirada) · aquí puso',
    'por cada 100 ft de cada tirada, pasados los primeros 100, por talla de tubo · siempre, EMT de 1-1/4" en adelante · aquí no puso nada',
    'Pull box NEC 314.28 (EMT 1-1/4" y más)', 'Cajas de paso'];
  const en = await pe.evaluate(cs => cs.map(c => window.MXP_I18N.traducir(c)), casos);
  const enEsp = en.filter(o => /[áéíóúñ]|regla:|tirada|corrida|renglón|siempre|por caja|aquí|y más|Cajas de paso|falta el aviso|ponla/.test(o));
  ok('en inglés: los motivos y la tabla nuevos salen traducidos, sin nada en español', enEsp.length === 0, enEsp.join(' ‖ ') || en.join(' ‖ '));
  ok('en inglés: la JB 1900 ya no se llama «Pull boxes» (esa es la pull box de verdad)', en[10] === 'Junction boxes (JB 1900)', en[10]);
  ok('cero errores de página en inglés', errsE.length === 0, errsE.join(' | '));

  await b.close(); srv.close();
  console.log('E46 · F13 (canal del trapecio), F14 (conectores del EMT grande) y F15 (cajas de paso y pull box)'); console.log(R.join('\n'));
  const mal = R.filter(l => l.startsWith('  ✗')).length;
  console.log(mal ? `FALLA (${mal})` : `TODO BIEN (${R.length})`);
  process.exit(mal ? 1 : 0);
})();
