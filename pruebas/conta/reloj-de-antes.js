/* reloj-de-antes.js — corre pantalla.js como si hoy fuera otro día.
   Varias comprobaciones de pantalla.js hablan del corte del 1-ene-2027 («se
   numeran desde el corte», «mover el corte a hoy»…) con la fecha de verdad: desde
   ese día la escena de la facturación no puede ni terminar, con cualquier
   js/conta.js. Esto atrasa el reloj (Date) de Node y el de cada página del
   navegador los mismos días enteros; no toca pantalla.js ni la app.

     HOY=2026-12-31 NODE_PATH=/opt/node22/lib/node_modules \
       node -r ./pruebas/conta/reloj-de-antes.js pruebas/conta/pantalla.js */
'use strict';
const HOY = process.env.HOY;
if (!/^\d{4}-\d\d-\d\d$/.test(HOY || '')) { console.error('reloj-de-antes.js: falta HOY=AAAA-MM-DD'); process.exit(2); }
const DIAS = Math.round((Date.parse(HOY) - Date.parse(new Date().toISOString().slice(0, 10))) / 864e5), MUEVE = DIAS * 864e5;
const atrasar = ms => {
  const D = Date;
  class Fecha extends D { constructor(...a) { if (a.length) super(...a); else super(D.now() + ms); } static now() { return D.now() + ms; } }
  globalThis.Date = new Proxy(Fecha, { apply: () => new Fecha().toString() });
};
atrasar(MUEVE);
const pw = require('playwright'), lanzar = pw.chromium.launch.bind(pw.chromium);
pw.chromium.launch = async (...a) => {
  const b = await lanzar(...a), nuevo = b.newContext.bind(b);
  b.newContext = async (...o) => { const cx = await nuevo(...o); await cx.addInitScript(`(${atrasar})(${MUEVE})`); return cx; };
  return b;
};
console.log(`(reloj: como si hoy fuera ${HOY}, ${-DIAS} días antes)`);
