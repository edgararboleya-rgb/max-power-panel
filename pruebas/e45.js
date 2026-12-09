/* E45 · «Cobrado» no se cuenta dos veces al marcar un hito (C-P3 paquete B, 09/12).
   Desde el corte de la facturación, cuando el libro cobra una factura la Bandeja de
   Contabilidad la marca pagada y sube «Cobrado» ella misma. Si después Edgar toca
   «Ya cobré» en el hito de esa factura, la app NO debe ofrecerle sumar otra vez ese
   dinero. La decisión es pura (cobradoYaContado): entra lo que la base dice de las
   facturas de ese hito, sale si ya está contado.
   (Segunda revisión, 09/12) …salvo que quien marcó la factura NO sumara (la función de
   QuickBooks cuando el monto no cuadra con el hito, o Edgar diciendo «no»): si «Cobrado»
   de la obra queda por debajo de lo que suman sus facturas marcadas cobradas, se pregunta
   igual, por lo que falta. También pura (cobradoQueFalta).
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

  /* 3. (segunda revisión) …pero si «Cobrado» de la obra va por debajo de lo que suman sus facturas cobradas, falta dinero por
        contar: cuánto (0 = no se pregunta). cobradoQueFalta(cobrado, las de la pantalla, las del hito recién leídas) */
  const falta = (c, a, f) => p.evaluate(([c, a, f]) => window.MXP_PRUEBA.cobradoQueFalta(c, a, f), [c, a, f]);
  const A = [{ id: 1, num: 'ZZ-1', monto: 1000, pagada: true, estado: 'emitida' }, { id: 2, num: 'ZZ-2', monto: 500, pagada: false, estado: 'emitida' }];
  ok('«Cobrado» ya llega a lo que suman las cobradas: no falta nada (no se pregunta)', await falta(1000, A, []) === 0 && await falta(1800, A, []) === 0);
  ok('«Cobrado» en 0 con una factura de 1000 marcada (quien la marcó no sumó): faltan 1000', await falta(0, A, []) === 1000);
  ok('la del hito recién leída manda sobre la de la pantalla: la marcó Contabilidad hace un momento (500) y «Cobrado» sigue en 1000: faltan 500',
    await falta(1000, A, [{ id: 2, num: 'ZZ-2', monto: 500, pagada: true, estado: 'emitida' }]) === 500);
  ok('…y si la recién leída no trae su monto, vale el de la pantalla', await falta(1000, A, [{ id: 2, pagada: true }]) === 500);
  ok('una factura del hito que la pantalla aún no tenía también cuenta', await falta(1000, A, [{ id: 3, num: 'ZZ-3', monto: 250.5, pagada: true, estado: 'emitida' }]) === 250.5);
  ok('la #1110 (dinero personal) y las anuladas no cuentan', await falta(0, [{ id: 1, num: '1110', monto: 900, pagada: true }, { id: 2, num: 'ZZ-2', monto: 300, pagada: true, estado: 'anulada' }], []) === 0);
  ok('una diferencia de centavos (hasta 2) no es un descuadre', await falta(999.99, A, []) === 0 && await falta(999.97, A, []) === 0.03);
  ok('sin «Cobrado» escrito (nulo, texto) o sin listas: 0, no se pregunta de más', await falta(null, A, []) === 0 && await falta('1000', A, []) === 0 && await falta(0, null, undefined) === 0);
  ok('filas raras no la rompen', await falta(0, [null, 7, { pagada: true, monto: 50 }, { id: 9, monto: 'x', pagada: true }, { id: 1, num: 'ZZ-1', monto: 1000, pagada: true }], [null]) === 1000);

  ok('la página cargó sin errores', errs.length === 0, errs.join(' | '));
  console.log('E45 · «Cobrado» no se cuenta dos veces al marcar un hito\n' + R.join('\n'));
  const mal = R.filter(x => x.startsWith('  ✗')).length;
  console.log(`\n${R.length - mal} ✓ · ${mal} ✗`);
  await b.close(); srv.close(); process.exit(mal ? 1 : 0);
})();
