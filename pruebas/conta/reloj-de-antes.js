/* reloj-de-antes.js — corre pantalla.js como si hoy fuera otro día.
   Sirve para ver que pantalla.js pasa con cualquier fecha: antes de un corte, el
   día del corte, después, en el cambio de año y a mitad de año. (Hasta el
   2-ene-2027 era la única manera de que terminara: sus escenas daban por hecho
   que el corte del 1-ene-2027 no había llegado. Ya no: cada una fija lo suyo.)
   Mueve el reloj (Date) de Node y el de cada página del navegador los mismos
   días enteros, hacia atrás o hacia adelante; no toca pantalla.js ni la app.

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
console.log(`(reloj: como si hoy fuera ${HOY}, ${Math.abs(DIAS)} días ${DIAS > 0 ? 'después' : 'antes'})`);
