/* E47 · F4 (09/12/2026) — los consumibles que no descontaban lo ya puesto.
   Los tapcons, el unistrut (fino, deep y el del trapecio), la varilla, las tuercas,
   arandelas y anclas, el tape, la grasa y la libreta NO descontaban nada: si Edgar
   ponía 15 tapcons o 4 rollos de tape a mano, la regla los volvía a poner. Ahora
   descuentan lo puesto a mano o contado en Planos, pero no lo que traen las recetas
   (los tapcons de una receta serían para fijar SUS cajas). Y los tapcons salían de
   los straps que PIDE la regla, no de los que HAY: con más straps a mano que los que
   pide la regla, esos straps se quedaban sin tapcons.
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e47.js            */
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
const CAT = [
  { item: '1/2"     EMT CONDUIT',                 unidad: 'LF', precio: 0.6124, horas_unidad: 0.03,  codigo: '09-COND' },
  { item: '1/2"       EMT S.S. D/C COUPLING',     unidad: 'E',  precio: 0.4529, horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '1/2"       EMT S.S. D/C CONNECTOR',    unidad: 'E',  precio: 1.1679, horas_unidad: 0.06,  codigo: '09-COND' },
  { item: '1/2"      EMT STRAP 1 HOLE STRAP',     unidad: 'E',  precio: 0.1459, horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '1/2"  EMT UNISTRUT STRAP',             unidad: 'E',  precio: 0.60,   horas_unidad: 0.03,  codigo: '09-COND' },
  { item: 'TAPCON 1/4" x 1-1/4"',                 unidad: 'E',  precio: 0.35,   horas_unidad: 0.008, codigo: '09-COND' },
  { item: '1-5/8"    UNISTRUT',                   unidad: 'LF', precio: 3.175,  horas_unidad: 0.15,  codigo: '09-COND' },
  { item: 'ALL-THREAD ROD 1/4"',                  unidad: 'LF', precio: 0.85,   horas_unidad: 0.03,  codigo: '09-COND' },
  { item: '# 12      THHN STRANDED CU.',          unidad: 'MLF', precio: 272.6, horas_unidad: 6,     codigo: '08-ROUGH' },
  { item: 'ELECTRICAL TAPE 3/4" x 66FT',          unidad: 'E',  precio: 1.50,   horas_unidad: 0,     codigo: '20-MISC' },
  { item: 'WIRE PULLING LUBRICANT 1 QT',          unidad: 'E',  precio: 9.00,   horas_unidad: 0,     codigo: '20-MISC' },
  // (revisión 09/12) el tornillo a metal, y el unistrut del EMT de 1-1/4"
  { item: 'SELF-DRILLING SCREW #10',              unidad: 'E',  precio: 0.05,   horas_unidad: 0.01,  codigo: '09-COND' },
  { item: '1-1/4"  EMT UNISTRUT STRAP',           unidad: 'E',  precio: 4.51,   horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '3/4"       UNISTRUT',                  unidad: 'LF', precio: 2.805,  horas_unidad: 0.15,  codigo: '09-COND' }
];
const it = (item, cantidad, unidad, deEnsamble) => ({ item, cantidad, unidad, precio: 0, horas: 0, deEnsamble: deEnsamble || '', sinLineales: false, origen: 'takeoff' });
const T12 = '1/2"     EMT CONDUIT', TAP = 'TAPCON 1/4" x 1-1/4"', STR = '1/2"      EMT STRAP 1 HOLE STRAP', TAPE = 'ELECTRICAL TAPE 3/4" x 66FT', CAB = '# 12      THHN STRANDED CU.';

(async () => {
  await new Promise(r => srv.listen(8870, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block' });
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 160)));
  await p.goto('http://localhost:8870/index.html'); await p.waitForTimeout(500);
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT);
  const corre = (base, est, cfg) => p.evaluate(([base, est, cfg]) => {
    const r = window.MXP_PRUEBA.e0.consumibles(base, est, cfg);
    return { avisos: r.avisos || [], autos: r.autos.map(a => ({ item: a.item.replace(/\s+/g, ' ').trim(), q: a.cantidad, motivo: a.auto, porRegla: a.porRegla || {} })) };
  }, [base, est, cfg || {}]);
  const norm = s => s.replace(/\s+/g, ' ').trim();
  const busca = (r, frag) => r.autos.find(x => x.item === norm(frag)) || r.autos.find(x => x.item.includes(norm(frag)));
  const q = (r, frag) => { const a = busca(r, frag); return a ? a.q : 0; };
  const mot = (r, frag) => { const a = busca(r, frag); return a ? a.motivo : ''; };

  // 100 ft de 1/2" en pared: 10 straps y 20 tapcons (lo de siempre)
  const base = await corre([it(T12, 100, 'LF')], { soporte: 'pared' });
  ok('base: 100 ft de 1/2" → 10 one-hole y 20 tapcons', q(base, STR) === 10 && q(base, TAP) === 20, q(base, STR) + ' / ' + q(base, TAP));
  // 15 tapcons puestos a mano → solo faltan 5
  const mano = await corre([it(T12, 100, 'LF'), it(TAP, 15, 'E')], { soporte: 'pared' });
  ok('15 tapcons puestos a mano → la regla pone solo los 5 que faltan (antes 20 más)', q(mano, TAP) === 5 && /ya venían 15 puestos a mano/.test(mot(mano, TAP)), q(mano, TAP) + ' · ' + mot(mano, TAP));
  // 15 tapcons de una receta (para sus cajas) → no cuentan para los straps del tubo
  const rec = await corre([it(T12, 100, 'LF'), it(TAP, 15, 'E', 'CAJA EN BLOQUE — EMT')], { soporte: 'pared' });
  ok('15 tapcons de una receta (son de sus cajas) no se descuentan: siguen los 20', q(rec, TAP) === 20, q(rec, TAP));
  // más straps a mano que los que pide la regla: cada uno lleva sus 2 tapcons
  const masStr = await corre([it(T12, 100, 'LF'), it(STR, 30, 'E')], { soporte: 'pared' });
  ok('30 straps a mano (la regla pedía 10): ningún strap más y 60 tapcons, 2 por cada strap que HAY (antes 20)', q(masStr, STR) === 0 && q(masStr, TAP) === 60, q(masStr, STR) + ' / ' + q(masStr, TAP));
  // tape: 5,000 ft de cable → 10 rollos; 4 a mano → 6
  const cable = [it(T12, 100, 'LF'), it(CAB, 5, 'MLF')];
  const tape0 = await corre(cable, { soporte: 'pared' });
  const tape4 = await corre(cable.concat([it(TAPE, 4, 'E')]), { soporte: 'pared' });
  ok('tape: 5,000 ft de cable → 10 rollos; con 4 a mano, 6', q(tape0, TAPE) === 10 && q(tape4, TAPE) === 6, q(tape0, TAPE) + ' → ' + q(tape4, TAPE));
  // trapecio: 160 ft al 50 % → 20 ft de canal; 12 ft a mano → 8
  const trap0 = await corre([it(T12, 160, 'LF')], { soporte: 'unistrut', pct_rack: 0.5 });
  const trap12 = await corre([it(T12, 160, 'LF'), it('1-5/8"    UNISTRUT', 12, 'LF')], { soporte: 'unistrut', pct_rack: 0.5 });
  ok('trapecio: 20 ft de canal; con 12 ft puestos a mano, 8', q(trap0, '1-5/8" UNISTRUT') === 20 && q(trap12, '1-5/8" UNISTRUT') === 8, q(trap0, '1-5/8" UNISTRUT') + ' → ' + q(trap12, '1-5/8" UNISTRUT'));
  // lo puesto a mano se reparte una sola vez entre las dos reglas de tapcons (straps y unistrut)
  const dos = await corre([it(T12, 100, 'LF'), it('1-1/4"  EMT CONDUIT', 100, 'LF'), it(TAP, 25, 'E')], { soporte: 'pared' });
  const tapTot = q(dos, TAP), pr = (busca(dos, TAP) || {}).porRegla || {};
  ok('25 tapcons a mano con las dos reglas de tapcons (straps y unistrut): se descuentan una sola vez', tapTot === (20 + 20) - 25 /* 20 de los 10 straps de 1/2" + 20 de los 10 apoyos del 1-1/4" (sin tiradas, 10 por 100 ft) */, tapTot + ' · ' + JSON.stringify(pr));
  /* (revisión 09/12) lo que la primera vuelta de F4 se dejó */
  const rack4 = await corre([it(T12, 160, 'LF'), it('1/2"  EMT UNISTRUT STRAP', 4, 'E')], { soporte: 'unistrut', pct_rack: 0.5 });
  ok('#10 · el unistrut strap del trapecio descuenta lo puesto a mano: 10 → 6', q(rack4, '1/2" EMT UNISTRUT STRAP') === 6, q(rack4, '1/2" EMT UNISTRUT STRAP'));
  const met = await corre([it(T12, 100, 'LF'), it('SELF-DRILLING SCREW #10', 4, 'E')], { soporte: 'metal' });
  ok('#10 · el tornillo a metal también: 10 → 6', q(met, 'SELF-DRILLING SCREW') === 6, q(met, 'SELF-DRILLING SCREW'));
  const metRuns = await corre([it(T12, 100, 'LF'), it('SELF-DRILLING SCREW #10', 4, 'E')], { soporte: 'metal', corridas: { [T12]: [50, 50] } });
  ok('#10 · y por corrida (2 de 50 ft → 12 tornillos), menos los 4 a mano → 8', q(metRuns, 'SELF-DRILLING SCREW') === 8, q(metRuns, 'SELF-DRILLING SCREW') + ' · ' + mot(metRuns, 'SELF-DRILLING SCREW'));
  const g0 = await corre([it('1-1/4"  EMT CONDUIT', 100, 'LF')], { soporte: 'pared' });
  const g15 = await corre([it('1-1/4"  EMT CONDUIT', 100, 'LF'), it('1-1/4"  EMT UNISTRUT STRAP', 15, 'E')], { soporte: 'pared' });
  ok('#11 · 1-1/4" 100 ft: 10 apoyos → 10 ft de canal fino y 20 tapcons', q(g0, '3/4" UNISTRUT') === 10 && q(g0, TAP) === 20, q(g0, '3/4" UNISTRUT') + ' / ' + q(g0, TAP));
  ok('#11 · con 15 unistrut straps a mano: ningún strap más, y 15 apoyos (15 ft de canal y 30 tapcons)', q(g15, '1-1/4" EMT UNISTRUT STRAP') === 0 && q(g15, '3/4" UNISTRUT') === 15 && q(g15, TAP) === 30, [q(g15, '1-1/4" EMT UNISTRUT STRAP'), q(g15, '3/4" UNISTRUT'), q(g15, TAP)].join(' / '));
  ok('cero errores de página', errs.length === 0, errs.join(' | '));

  // en inglés
  const pe = await (await b.newContext({ serviceWorkers: 'block' })).newPage();
  await pe.addInitScript(() => { try { localStorage.setItem('mxp_idioma', 'en'); } catch (e) {} });
  await pe.goto('http://localhost:8870/index.html'); await pe.waitForTimeout(1200);
  const en = await pe.evaluate(s => window.MXP_I18N.traducir(s), q(mano, TAP) + ' E · ' + mot(mano, TAP));
  ok('en inglés: «already placed by hand»', /already placed by hand/.test(en) && !/venían|puestos/.test(en), en);
  // #9 · la tabla: en estas reglas lo que cubre es lo puesto a mano, no las recetas
  const tabla = await pe.evaluate(() => [window.MXP_I18N.traducir('por cada 100 ft de conductor · siempre · aquí no hizo falta comprar ninguno: ya había'), window.MXP_I18N.traducir('puestos a mano')]);
  ok('#9 · la tabla dice «ya había N puestos a mano» (y en inglés)', /there were already/.test(tabla[0]) && tabla[1] === 'placed by hand', tabla.join(' ‖ '));

  await b.close(); srv.close();
  console.log('E47 · F4: tapcons, unistrut, trapecio, tape y grasa descuentan lo puesto a mano'); console.log(R.join('\n'));
  const mal = R.filter(l => l.startsWith('  ✗')).length;
  console.log(mal ? `FALLA (${mal})` : `TODO BIEN (${R.length})`);
  process.exit(mal ? 1 : 0);
})();
