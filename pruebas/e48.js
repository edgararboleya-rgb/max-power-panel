/* E48 · (09/12/2026) LOS TUBOS QUE NO SACABAN ACCESORIOS: ENT, flex (FMC) y liquid-tight (LFMC).
   El catálogo tiene sus conectores (ENT CONNECTOR, FLEX. METAL ST./ANG. CONNECT., LT.
   STRAIGHT/ANGLE CONNECTOR) pero ninguna regla los ponía.
     · ENT: 2 connectors por tirada de Planos (como el PVC); couplings en 0 hasta que Edgar diga.
     · Flex y liquid-tight: un whip cada 6 ft (se cambia), y por whip 1 conector recto + 1 de ángulo.
       Lo que traen las recetas completas (sus whips con sus conectores) no cuenta.
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e48.js            */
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
// los nombres TAL CUAL el catálogo de Edgar
const CAT = [
  { item: '1/2" ENT CONDUIT',                     unidad: 'LF', precio: 0.3,   horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '1/2"       ENT  CONNECTOR',             unidad: 'E',  precio: 0.3,   horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '1/2"       ENT  COUPLING',              unidad: 'E',  precio: 0.25,  horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '1 1/4"    ENT CONNECTORS',              unidad: 'E',  precio: 1.735, horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '1/2"       FLEX. METAL CONDUIT',        unidad: 'LF', precio: 0.5,   horas_unidad: 0.03,  codigo: '09-COND' },
  { item: '3/8"       FLEX. METAL CONDUIT',        unidad: 'LF', precio: 0.4,   horas_unidad: 0.03,  codigo: '09-COND' },
  { item: '1/2"      FLEX. METAL ST. CONNECT.',    unidad: 'E',  precio: 1.0631, horas_unidad: 0.085, codigo: '09-COND' },
  { item: '1/2"      FLEX. METAL ANG.CONNECT.',    unidad: 'E',  precio: 1.596, horas_unidad: 0.085, codigo: '09-COND' },
  { item: '3/8"      FLEX. METAL ST. CONNECT.',    unidad: 'E',  precio: 0.588, horas_unidad: 0.08,  codigo: '09-COND' },
  { item: '3/8"      FLEX. METAL ANG.CONNECT.',    unidad: 'E',  precio: 0.525, horas_unidad: 0.08,  codigo: '09-COND' },
  { item: '3/4"       LIQUIDTIGHT CONDUIT',        unidad: 'LF', precio: 1.2,   horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '3/4"      LT. STRAIGHT CONNECT.',       unidad: 'E',  precio: 2.06,  horas_unidad: 0.15,  codigo: '09-COND' },
  { item: '3/4"      LT. ANGLE CONNECTOR',         unidad: 'E',  precio: 3.47,  horas_unidad: 0.15,  codigo: '09-COND' }
];
const it = (item, cantidad, unidad, deEnsamble) => ({ item, cantidad, unidad, precio: 0, horas: 0, deEnsamble: deEnsamble || '', sinLineales: false, origen: 'takeoff' });
const ENT = '1/2" ENT CONDUIT', FX = '1/2"       FLEX. METAL CONDUIT', FX38 = '3/8"       FLEX. METAL CONDUIT', LT = '3/4"       LIQUIDTIGHT CONDUIT';

(async () => {
  await new Promise(r => srv.listen(8871, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block' });
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 160)));
  await p.goto('http://localhost:8871/index.html'); await p.waitForTimeout(500);
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT);
  const corre = (base, est, cfg) => p.evaluate(([base, est, cfg]) => {
    const r = window.MXP_PRUEBA.e0.consumibles(base, est, cfg);
    return { avisos: (r.avisos || []).concat(r.avisosCorridas || []), autos: r.autos.map(a => ({ item: a.item.replace(/\s+/g, ' ').trim(), q: a.cantidad, motivo: a.auto })) };
  }, [base, est, cfg || {}]);
  const norm = s => s.replace(/\s+/g, ' ').trim();
  const q = (r, frag) => { const a = r.autos.find(x => x.item === norm(frag)); return a ? a.q : 0; };
  const mot = (r, frag) => { const a = r.autos.find(x => x.item === norm(frag)); return a ? a.motivo : ''; };
  const lista = r => r.autos.map(a => a.q + ' ' + a.item).join(' | ');

  const ent = await corre([it(ENT, 100, 'LF')], { soporte: 'pared', corridas: { [ENT]: [60, 40] } });
  ok('ENT: 2 tiradas de Planos → 4 connectors (antes ninguno y un aviso de «no hay reglas»)', q(ent, '1/2" ENT CONNECTOR') === 4 && !ent.avisos.some(a => /no es EMT/.test(a)), lista(ent) + ' · ' + ent.avisos.join(' | '));
  ok('ENT: los couplings quedan apagados (0) hasta que Edgar diga si es rollo o tramos', q(ent, '1/2" ENT COUPLING') === 0, lista(ent));
  const entCpl = await corre([it(ENT, 100, 'LF')], { soporte: 'pared', corridas: { [ENT]: [60, 40] } }, { consumibles: '{"entCpl":10}' });
  ok('ENT: si Edgar pone 10 couplings por 100 ft, salen 10', q(entCpl, '1/2" ENT COUPLING') === 10, lista(entCpl));

  const fx = await corre([it(FX, 30, 'LF')], { soporte: 'pared' });
  ok('flex 1/2" 30 ft (5 whips de 6 ft) → 5 conectores rectos + 5 de ángulo', q(fx, '1/2" FLEX. METAL ST. CONNECT.') === 5 && q(fx, '1/2" FLEX. METAL ANG.CONNECT.') === 5, lista(fx));
  ok('y el renglón lo explica', /1 por whip, uno cada 6 ft: 5 whip\(s\) de 1\/2" FMC/.test(mot(fx, '1/2" FLEX. METAL ST. CONNECT.')), mot(fx, '1/2" FLEX. METAL ST. CONNECT.'));
  const lt = await corre([it(LT, 13, 'LF')], { soporte: 'pared' });
  ok('liquid-tight 3/4" 13 ft → 3 whips (por lo alto) → 3 rectos + 3 de ángulo', q(lt, '3/4" LT. STRAIGHT CONNECT.') === 3 && q(lt, '3/4" LT. ANGLE CONNECTOR') === 3, lista(lt));
  const f38 = await corre([it(FX38, 12, 'LF')], { soporte: 'pared' });
  ok('flex de 3/8" (el de las luminarias) también: 12 ft → 2 + 2', q(f38, '3/8" FLEX. METAL ST. CONNECT.') === 2 && q(f38, '3/8" FLEX. METAL ANG.CONNECT.') === 2, lista(f38));
  const rec = await corre([it(FX, 60, 'LF', 'LUMINARIA 2X2 — EMT'), it('1/2"      FLEX. METAL ST. CONNECT.', 20, 'E', 'LUMINARIA 2X2 — EMT')], { soporte: 'pared' });
  ok('el flex de una receta completa trae sus whips con sus conectores: la regla no pone nada', q(rec, '1/2" FLEX. METAL ST. CONNECT.') === 0 && q(rec, '1/2" FLEX. METAL ANG.CONNECT.') === 0, lista(rec));
  const mano = await corre([it(FX, 30, 'LF'), it('1/2"      FLEX. METAL ST. CONNECT.', 2, 'E')], { soporte: 'pared' });
  ok('2 conectores rectos puestos a mano se descuentan: 3 rectos + 5 de ángulo', q(mano, '1/2" FLEX. METAL ST. CONNECT.') === 3 && q(mano, '1/2" FLEX. METAL ANG.CONNECT.') === 5, lista(mano));
  const cada10 = await corre([it(FX, 30, 'LF')], { soporte: 'pared' }, { consumibles: '{"fmcRecto":{"por":1,"cada":10},"fmcAng":{"por":1,"cada":10}}' });
  ok('con un whip cada 10 ft: 30 ft → 3 + 3', q(cada10, '1/2" FLEX. METAL ST. CONNECT.') === 3 && q(cada10, '1/2" FLEX. METAL ANG.CONNECT.') === 3, lista(cada10));
  ok('cero errores de página', errs.length === 0, errs.join(' | '));

  // en inglés
  const pe = await (await b.newContext({ serviceWorkers: 'block' })).newPage();
  await pe.addInitScript(() => { try { localStorage.setItem('mxp_idioma', 'en'); } catch (e) {} });
  await pe.goto('http://localhost:8871/index.html'); await pe.waitForTimeout(1200);
  const casos = [q(fx, '1/2" FLEX. METAL ST. CONNECT.') + ' E · ' + mot(fx, '1/2" FLEX. METAL ST. CONNECT.'), mot(ent, '1/2" ENT CONNECTOR'),
    'por cada whip (un tramo de flex), por talla de tubo · solo tubo FMC · aquí puso', 'por cada tirada de ese tubo que mandó Planos, por talla de tubo · solo tubo ENT · aquí puso',
    'Liquid-tight: conector de ángulo por whip'];
  const en = await pe.evaluate(cs => cs.map(c => window.MXP_I18N.traducir(c)), casos);
  const esp = en.filter(o => /regla:|tirada|uno cada|whip\(s\) de|por whip|solo tubo|aquí|conector/.test(o));
  ok('en inglés: los motivos, la tabla y los nombres nuevos salen traducidos', esp.length === 0, (esp.join(' ‖ ') || en.join(' ‖ ')).slice(0, 600));

  await b.close(); srv.close();
  console.log('E48 · ENT, flex y liquid-tight sacan sus conectores'); console.log(R.join('\n'));
  const mal = R.filter(l => l.startsWith('  ✗')).length;
  console.log(mal ? `FALLA (${mal})` : `TODO BIEN (${R.length})`);
  process.exit(mal ? 1 : 0);
})();
