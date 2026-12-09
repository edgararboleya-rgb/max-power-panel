/* E45 · «Cobrado» no se cuenta dos veces al marcar un hito (C-P3 paquete B, 09/12).
   Desde el corte de la facturación, cuando el libro cobra una factura la Bandeja de
   Contabilidad la marca pagada y sube «Cobrado» ella misma. Si después Edgar toca
   «Ya cobré» en el hito de esa factura, la app NO debe ofrecerle sumar otra vez ese
   dinero. La decisión es pura (cobradoYaContado): entra lo que la base dice de las
   facturas de ese hito, sale si ya está contado.
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e45.js          */
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..');
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css' };
const srv = http.createServer((req, res) => {
  let p = req.url.split('?')[0]; if (p === '/') p = '/index.html';
  fs.readFile(path.join(ROOT, p), (e, d) => {
    if (e) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(p)] || 'application/octet-stream' }); res.end(d);
  });
});
const R = []; const ok = (n, c, d) => R.push((c ? '  ✓ ' : '  ✗ ') + n + (d !== undefined ? '   [' + d + ']' : ''));

(async () => {
  await new Promise(r => srv.listen(8895, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1200, height: 900 }, serviceWorkers: 'block' });
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 160)));
  await p.goto('http://localhost:8895/index.html'); await p.waitForTimeout(500);
  const ya = filas => p.evaluate(f => window.MXP_PRUEBA.cobradoYaContado(f), filas);

  /* 1. lo que NO está contado: se pregunta como siempre */
  ok('un hito sin factura en la app (se facturó a mano): se pregunta', await ya([]) === false);
  ok('su factura sigue sin cobrar: se pregunta', await ya([{ id: 1, num: 'ZZ-1', pagada: false, cobrado: 0, estado: 'emitida' }]) === false);
  ok('su factura tiene un abono pero no está cobrada: se pregunta', await ya([{ id: 1, num: 'ZZ-1', pagada: false, cobrado: 500, estado: 'emitida' }]) === false);
  ok('la única marcada es una ANULADA: se pregunta', await ya([{ id: 1, num: 'ZZ-1', pagada: true, estado: 'anulada' }]) === false);
  ok('si la base no contesta una lista (nulo, un error): se pregunta', await ya(null) === false && await ya(undefined) === false && await ya({ pagada: true }) === false);
  ok('«pagada» que no es un sí de verdad (nulo, texto): se pregunta', await ya([{ id: 1, pagada: null }, { id: 2, pagada: 'true' }]) === false);

  /* 2. lo que YA está contado: no se ofrece sumar otra vez */
  ok('su factura ya está marcada cobrada: NO se ofrece sumar', await ya([{ id: 1, num: 'ZZ-1', pagada: true, cobrado: 0, estado: 'emitida' }]) === true);
  ok('sin estado escrito (las de antes) y cobrada: NO se ofrece', await ya([{ id: 1, num: 'ZZ-1', pagada: true }]) === true);
  ok('una anulada y la buena cobrada: NO se ofrece', await ya([{ id: 1, pagada: true, estado: 'anulada' }, { id: 2, pagada: true, estado: 'emitida' }]) === true);
  ok('filas raras en la lista no la rompen', await ya([null, 7, { id: 2, pagada: true, estado: 'emitida' }]) === true);

  ok('la página cargó sin errores', errs.length === 0, errs.join(' | '));
  console.log('E45 · «Cobrado» no se cuenta dos veces al marcar un hito\n' + R.join('\n'));
  const mal = R.filter(x => x.startsWith('  ✗')).length;
  console.log(`\n${R.length - mal} ✓ · ${mal} ✗`);
  await b.close(); srv.close(); process.exit(mal ? 1 : 0);
})();
