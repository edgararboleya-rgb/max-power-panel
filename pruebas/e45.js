/* E45 · STRAPS Y CONECTORES POR CORRIDA (PL-F2, 28/11).
   Edgar: «cuando tiras 10 pies de tubería… dos conectores, porque tienes que
   hacer la punta A y la punta B. Y mínimo dos one-hole strap». Planos manda las
   corridas (estimados.corridas = {renglón de tubo: [pies, …]}) y el estimador:
     · conectores: 2 por corrida (si las cajas sueltas piden más, gana lo de las cajas);
     · straps: NEC 358.30, a ≤ 3 ft de cada punta y cada 10 ft → mínimo 2 por corrida;
     · descuenta lo que traen las recetas «sin lineales» y lo puesto a mano;
     · el tubo de las recetas completas sigue por pie con sus propios fittings;
     · sin corridas, todo igual que antes.
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e45.js            */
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
  { item: '1/2"     EMT CONDUIT',              unidad: 'LF', precio: 0.6124, horas_unidad: 0.03,  codigo: '09-COND' },
  { item: '3/4"     EMT CONDUIT',              unidad: 'LF', precio: 1.10,   horas_unidad: 0.035, codigo: '09-COND' },
  { item: '1/2"       EMT S.S. D/C COUPLING',  unidad: 'E',  precio: 0.4529, horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '3/4"       EMT S.S. D/C COUPLING',  unidad: 'E',  precio: 0.62,   horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '1/2"       EMT S.S. D/C CONNECTOR', unidad: 'E',  precio: 1.1679, horas_unidad: 0.06,  codigo: '09-COND' },
  { item: '3/4"       EMT S.S. D/C CONNECTOR', unidad: 'E',  precio: 1.40,   horas_unidad: 0.06,  codigo: '09-COND' },
  { item: '1/2"      EMT STRAP 1 HOLE STRAP',  unidad: 'E',  precio: 0.1459, horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '3/4"      EMT STRAP 1 HOLE STRAP',  unidad: 'E',  precio: 0.18,   horas_unidad: 0.02,  codigo: '09-COND' },
  { item: 'TAPCON 1/4" x 1-1/4"',              unidad: 'E',  precio: 0.35,   horas_unidad: 0.01,  codigo: '09-COND' },
  { item: 'SELF-DRILLING SCREW #10',           unidad: 'E',  precio: 0.05,   horas_unidad: 0.01,  codigo: '09-COND' },
  { item: 'JB 1900 BOX',                       unidad: 'E',  precio: 1.04,   horas_unidad: 0.25,  codigo: '09-COND' },
  { item: 'JB 1900 DEEP BOX',                  unidad: 'E',  precio: 1.8261, horas_unidad: 0.25,  codigo: '09-COND' },
  { item: '4"X4" BLANK COVER',                 unidad: 'E',  precio: 0.804,  horas_unidad: 0.07,  codigo: '09-COND' },
  // (28/11) EMT grande, con los nombres del catálogo de Edgar: el tubo con guion y los fittings con espacio
  { item: '1-1/4"  EMT CONDUIT',               unidad: 'LF', precio: 2.3383, horas_unidad: 0.05,  codigo: '09-COND' },
  { item: '1 1/4"    EMT S.S. D/C CONNECTOR',  unidad: 'E',  precio: 0.53,   horas_unidad: 0.08,  codigo: '09-COND' },
  { item: '1 1/4"    EMT S.S.  STEEL CONNECTOR', unidad: 'E', precio: 0.85,  horas_unidad: 0.08,  codigo: '09-COND' },
  { item: '1 1/4"    EMT S.S. D/C COUPLING',   unidad: 'E',  precio: 0.5,    horas_unidad: 0.06,  codigo: '09-COND' },
  { item: '2"           EMT S.S. D/C  CONNECTOR', unidad: 'E', precio: 1.9153, horas_unidad: 0.1, codigo: '09-COND' },
  { item: '2"           EMT S.S. D/C COUPLING', unidad: 'E', precio: 1.6629, horas_unidad: 0.08,  codigo: '09-COND' },
  { item: '2"           EMT POWER STRAP',      unidad: 'E',  precio: 0.9108, horas_unidad: 0.035, codigo: '09-COND' },
  { item: '3"           EMT S.S. D/C CONNECTOR', unidad: 'E', precio: 7.4747, horas_unidad: 0.15, codigo: '09-COND' },
  { item: '3"           EMT S.S. D/C COUPLING', unidad: 'E', precio: 4.7883, horas_unidad: 0.12,  codigo: '09-COND' },
  { item: '3 1/2"    EMT S.S. D/C  COUPLING',  unidad: 'E',  precio: 2.67,   horas_unidad: 0.14,  codigo: '09-COND' },
  { item: '1/2"  EMT UNISTRUT STRAP',          unidad: 'E',  precio: 0.60,   horas_unidad: 0.03,  codigo: '09-COND' },
  { item: '1-1/4"  EMT UNISTRUT STRAP',        unidad: 'E',  precio: 1.10,   horas_unidad: 0.035, codigo: '09-COND' },
  { item: '2"  EMT UNISTRUT STRAP',            unidad: 'E',  precio: 1.40,   horas_unidad: 0.04,  codigo: '09-COND' },
  { item: '3"  EMT UNISTRUT STRAP',            unidad: 'E',  precio: 2.20,   horas_unidad: 0.05,  codigo: '09-COND' },
  { item: '3/4"       UNISTRUT',               unidad: 'LF', precio: 2.805,  horas_unidad: 0.15,  codigo: '09-COND' },
  { item: '1-5/8"    UNISTRUT',                unidad: 'LF', precio: 3.175,  horas_unidad: 0.15,  codigo: '09-COND' },
  // (28/11) PVC y GRS, con los nombres del catálogo de Edgar
  { item: '1/2"      PVC CONDUIT SCH 40',      unidad: 'LF', precio: 0.4689, horas_unidad: 0.02,  codigo: '03-UG' },
  { item: '1/2"     PVC  ELBOW',               unidad: 'E',  precio: 0.38,   horas_unidad: 0.05,  codigo: '03-UG' },
  { item: '1/2"     PVC COUPLING',             unidad: 'E',  precio: 0.08,   horas_unidad: 0.03,  codigo: '03-UG' },
  { item: '1/2"     PVC CONNECTOR',            unidad: 'E',  precio: 0.14,   horas_unidad: 0.04,  codigo: '03-UG' },
  { item: '1/2"     PVC-LB-FITTING',           unidad: 'E',  precio: 1.806,  horas_unidad: 0.1,   codigo: '03-UG' },
  { item: '1" GRS CONDUIT',                    unidad: 'LF', precio: 3.4408, horas_unidad: 0.06,  codigo: '09-COND' },
  { item: '1"         GRS 90 D.ELBOW',         unidad: 'E',  precio: 3.7,    horas_unidad: 0.2,   codigo: '09-COND' },
  { item: '1"         GRS COUPLING',           unidad: 'E',  precio: 0.7,    horas_unidad: 0.1,   codigo: '09-COND' },
  { item: '1"            LOCKNUT',             unidad: 'E',  precio: 0.063,  horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '1"         GROUNDING BUSHING',      unidad: 'E',  precio: 4.35,   horas_unidad: 0.1,   codigo: '09-COND' },
  { item: '3/4" GRS CONDUIT',                  unidad: 'LF', precio: 2.1622, horas_unidad: 0.05,  codigo: '09-COND' },
  { item: '3/4"     GRS 90 D.ELBOW',           unidad: 'E',  precio: 2.41,   horas_unidad: 0.15,  codigo: '09-COND' },
  { item: '3/4"     GRS COUPLING',             unidad: 'E',  precio: 0.6,    horas_unidad: 0.08,  codigo: '09-COND' },
  { item: '3/4"       LOCKNUT',                unidad: 'E',  precio: 0.055,  horas_unidad: 0.02,  codigo: '09-COND' },
  { item: '3/4"     GROUNDING BUSHING',        unidad: 'E',  precio: 2.76,   horas_unidad: 0.2,   codigo: '09-COND' }
];
// renglón: de dónde viene (sin receta = takeoff o a mano; con receta, completa o «sin lineales»)
// la partida (codigo) solo va si se da: un estimador sin la columna codigo no la trae en ningún renglón;
// con la columna, un renglón puesto a mano en el panel la trae en null
const it = (item, cantidad, unidad, deEnsamble, sinLineales, origen, codigo) => Object.assign({ item, cantidad, unidad, precio: 0, horas: 0, deEnsamble: deEnsamble || '', sinLineales: !!sinLineales, origen: origen || 'takeoff' }, codigo !== undefined ? { codigo } : {});
const T12 = '1/2"     EMT CONDUIT';
const veces = (n, L) => Array.from({ length: n }, () => L);

(async () => {
  await new Promise(r => srv.listen(8868, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block' });
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 160)));
  await p.goto('http://localhost:8868/index.html'); await p.waitForTimeout(500);
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT);
  const corre = (base, est, cfg) => p.evaluate(([base, est, cfg]) => {
    const r = window.MXP_PRUEBA.e0.consumibles(base, est, cfg);
    return { avisos: (r.avisos || []).concat(r.avisosCorridas || []), avisosReglas: r.avisos || [], autos: r.autos.map(a => ({ item: a.item.replace(/\s+/g, ' ').trim(), q: a.cantidad, motivo: a.auto, porRegla: a.porRegla || null })) };
  }, [base, est, cfg || {}]);
  const q = (r, frag) => { const a = r.autos.find(x => x.item.includes(frag)); return a ? a.q : 0; };
  const mot = (r, frag) => { const a = r.autos.find(x => x.item.includes(frag)); return a ? a.motivo : ''; };
  const CON = '1/2" EMT S.S. D/C CONNECTOR', STR = '1/2" EMT STRAP 1 HOLE', TAP = 'TAPCON', CPL = '1/2" EMT S.S. D/C COUPLING';

  /* === 1. Un feeder sin cajas: 10 corridas de 10 ft (lo que dijo Edgar) === */
  const feeder = [it(T12, 100, 'LF')];
  const sinC = await corre(feeder, { soporte: 'pared' });
  const conC = await corre(feeder, { soporte: 'pared', corridas: { [T12]: veces(10, 10) } });
  ok('antes, sin cajas, las corridas no sacaban ni un conector', q(sinC, CON) === 0, q(sinC, CON));
  ok('ahora: 2 conectores por corrida (punta A y punta B) → 20', q(conC, CON) === 20, q(conC, CON));
  ok('antes, 1 strap cada 10 ft → 10; ahora mínimo 2 por corrida → 20', q(sinC, STR) === 10 && q(conC, STR) === 20, q(sinC, STR) + ' → ' + q(conC, STR));
  ok('y los tapcons siguen a los straps (2 por strap) → 40', q(conC, TAP) === 40, q(conC, TAP));
  ok('los acoples no cambian (siguen por pie): 10', q(conC, CPL) === 10, q(conC, CPL));
  ok('el renglón dice de dónde sale: por corrida y la regla del NEC', /2 por corrida \(punta A y punta B\): 10 corrida/.test(mot(conC, CON)) && /NEC 358\.30/.test(mot(conC, STR)), mot(conC, STR).slice(0, 110));

  /* === 2. El NEC en corridas de distinto largo === */
  const largos = await corre([it(T12, 117, 'LF')], { soporte: 'pared', corridas: { [T12]: [4, 16, 16.5, 30, 50.5] } });
  // 4→2 · 16→2 · 16.5→3 · 30→4 · 50.5→6  = 17
  ok('a ≤ 3 ft de cada punta y cada 10 ft: 4 ft→2, 16→2, 16.5→3, 30→4, 50.5→6 (17)', q(largos, STR) === 17, q(largos, STR));
  const cfg12 = await corre([it(T12, 60, 'LF')], { soporte: 'pared', corridas: { [T12]: veces(3, 20) } }, { consumibles: '{"strap1h":12}' });
  ok('si Edgar pone 12 por 100 ft, la separación pasa a 8.3 ft: 20 ft → 3 por corrida (9)', q(cfg12, STR) === 9, q(cfg12, STR));

  /* === 3. Recetas «sin lineales»: sus conectores y grapas son de estas corridas === */
  const sinLin = (L) => [
    it(T12, 10 * L, 'LF'),
    it('JB 1900 DEEP BOX', 10, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT', true),
    it('1/2"       EMT S.S. D/C CONNECTOR', 20, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT', true),
    it('1/2"      EMT STRAP 1 HOLE STRAP', 30, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT', true)
  ];
  const s20 = await corre(sinLin(20), { soporte: 'pared', corridas: { [T12]: veces(10, 20) } });
  ok('10 puntos sin tubo y 10 corridas de 20 ft: las recetas ya traen los 20 conectores y los 30 straps → no pone nada', q(s20, CON) === 0 && q(s20, STR) === 0, q(s20, CON) + ' / ' + q(s20, STR));
  const s40 = await corre(sinLin(40), { soporte: 'pared', corridas: { [T12]: veces(10, 40) } });
  ok('con corridas de 40 ft el NEC pide 5 por corrida (50): pone los 20 que faltan (antes ponía 10)', q(s40, STR) === 20, q(s40, STR));

  /* === 4. Recetas COMPLETAS (traen su tubo) + homeruns medidos en Planos === */
  const mixto = [
    it(T12, 250, 'LF', 'RECEPTÁCULO 20A DUPLEX — EMT'),
    it('JB 1900 DEEP BOX', 10, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT'),
    it('1/2"       EMT S.S. D/C CONNECTOR', 20, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT'),
    it('1/2"      EMT STRAP 1 HOLE STRAP', 30, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT'),
    it(T12, 120, 'LF')   // los 3 homeruns medidos
  ];
  const mAntes = await corre(mixto, { soporte: 'pared' });
  const mAhora = await corre(mixto, { soporte: 'pared', corridas: { [T12]: veces(3, 40) } });
  ok('los homeruns medidos sacan sus 6 conectores aunque las recetas completas ya traigan los suyos (antes 0)', q(mAntes, CON) === 0 && q(mAhora, CON) === 6, q(mAntes, CON) + ' → ' + q(mAhora, CON));
  ok('y sus 15 straps (5 por corrida de 40 ft); las recetas cubren su propio tubo (antes 7)', q(mAntes, STR) === 7 && q(mAhora, STR) === 15, q(mAntes, STR) + ' → ' + q(mAhora, STR));

  /* === 5. Cajas sueltas que piden MÁS que las corridas: gana lo de las cajas === */
  const cajas = await corre([it(T12, 100, 'LF'), it('JB 1900 BOX', 30, 'E')], { soporte: 'pared', corridas: { [T12]: veces(5, 20) } });
  ok('30 cajas sueltas (60 conectores) y 5 corridas (10): pone 60, por lo alto', q(cajas, CON) === 60, q(cajas, CON));

  /* === 6. Soporte a metal: los tornillos van por corrida en todas las tallas === */
  const metal = await corre([it(T12, 40, 'LF'), it('3/4"     EMT CONDUIT', 30, 'LF')], { soporte: 'metal', corridas: { [T12]: veces(2, 20), '3/4"     EMT CONDUIT': [30] } });
  ok('soporte a metal: un tornillo por punto de apoyo, por corrida (20→3, 20→3, 30→4 = 10)', q(metal, 'SELF-DRILLING') === 10, q(metal, 'SELF-DRILLING'));

  /* === 7. Lo que NO debe cambiar === */
  const nada1 = await corre(mixto, { soporte: 'pared', corridas: {} });
  ok('sin corridas (estimados viejos o a mano) da EXACTAMENTE lo mismo que antes', JSON.stringify(nada1.autos) === JSON.stringify(mAntes.autos));
  const viejas = await corre(feeder, { soporte: 'pared', corridas: { [T12]: veces(20, 10) } });   // 200 ft de corridas en 100 ft de tubo
  ok('corridas que ya no caben (Edgar cambió el tubo a mano): avisa y esa talla va por pie, como antes',
    JSON.stringify(viejas.autos) === JSON.stringify(sinC.autos) && viejas.avisos.some(a => /no caben en el tubo del estimado/.test(a)), (viejas.avisos[0] || '').slice(0, 90));
  const texto = await corre(feeder, { soporte: 'pared', corridas: JSON.stringify({ [T12]: veces(10, 10) }) });
  ok('las corridas también se leen si llegan como texto JSON', q(texto, CON) === 20 && q(texto, STR) === 20);
  const flex = await corre(feeder, { soporte: 'pared', corridas: { '3/8" FLEX. METAL CONDUIT': veces(5, 6), [T12]: veces(10, 10) } });
  ok('el flex y lo que no es EMT no cuentan como corridas', q(flex, CON) === 20, q(flex, CON));

  /* === 8. Lo que pilló la revisión (28/11) === */
  // las corridas caben en el tubo que NO es de recetas completas: 240 ft de corridas en 120 ft medidos (+250 de recetas)
  const enRec = await corre(mixto, { soporte: 'pared', corridas: { [T12]: veces(3, 80) } });
  ok('corridas que solo «caben» contando el tubo de las recetas completas: avisa y va por pie, como antes',
    JSON.stringify(enRec.autos) === JSON.stringify(mAntes.autos) && enRec.avisos.some(a => /no caben/.test(a)), (enRec.avisos[0] || '').slice(0, 80));
  const sinTubo = await corre(feeder, { soporte: 'pared', corridas: { [T12]: veces(10, 10), '3/4"     EMT CONDUIT': [20] } });
  ok('corridas de un tubo que ya no está en el estimado: lo dice, y las de 1/2" siguen (20 conectores)',
    q(sinTubo, CON) === 20 && sinTubo.avisos.some(a => /no está en el estimado como renglón/.test(a)), (sinTubo.avisos[0] || '').slice(0, 80));
  const con1 = await corre(feeder, { soporte: 'pared', corridas: { [T12]: veces(10, 10) } }, { consumibles: '{"conector":1}' });
  ok('con «1 conector por caja» en la tabla, por corrida siguen siendo 2 (punta A y punta B) → 20', q(con1, CON) === 20, q(con1, CON));
  const cero = await corre(feeder, { soporte: 'pared', corridas: { [T12]: veces(10, 10) } }, { consumibles: '{"strap1h":0,"conector":0}' });
  ok('una regla puesta en 0 está apagada: tampoco va por corrida', q(cero, STR) === 0 && q(cero, CON) === 0, q(cero, STR) + ' / ' + q(cero, CON));
  const cada20 = await corre([it(T12, 200, 'LF')], { soporte: 'pared', corridas: { [T12]: veces(10, 20) } }, { consumibles: '{"strap1h":5}' });
  ok('con 5 por 100 ft en la tabla, por corrida no se pasa de 10 ft (NEC): 20 ft → 3 por corrida (30)', q(cada20, STR) === 30, q(cada20, STR));
  const aMano = await corre([it(T12, 100, 'LF'), it('1/2"      EMT STRAP 1 HOLE STRAP', 30, 'E')], { soporte: 'pared', corridas: { [T12]: veces(5, 10) } });
  ok('30 straps puestos a mano cubren las corridas (10) Y el resto por pie (5): no pone nada', q(aMano, STR) === 0, q(aMano, STR));
  const redondeo = await corre([it(T12, 101, 'LF')], { soporte: 'pared', corridas: { [T12]: veces(10, 10) } });
  ok('1 ft de redondeo (Planos sube al pie) no saca un strap de más: 20', q(redondeo, STR) === 20, q(redondeo, STR));
  const empate = await corre([it(T12, 100, 'LF'), it('JB 1900 BOX', 5, 'E')], { soporte: 'pared', corridas: { [T12]: veces(5, 20) } });
  ok('cajas y corridas piden lo mismo (10): va por corrida, que dice de dónde sale', q(empate, CON) === 10 && /2 por corrida/.test(mot(empate, CON)), mot(empate, CON).slice(0, 60));
  /* Las luces solo labor de receta COMPLETA (2ª revisión, 28/11): Planos manda SU tubo
     en un renglón marcado «takeoff-receta», y sus conectores y grapas juntos con los
     demás en UN renglón normal (no se parten: el editor les quitaría los botones), con
     lo que es de esas recetas aparte en la cabecera (corridas.__deReceta). */
  const CONr = '1/2"       EMT S.S. D/C CONNECTOR', STRr = '1/2"      EMT STRAP 1 HOLE STRAP';
  const abierta = [
    it(T12, 250, 'LF', '', false, 'takeoff-receta'),   // el tubo de las recetas abiertas (09-COND)
    it(T12, 120, 'LF'),                                // los 3 homeruns medidos (08-ROUGH)
    it('JB 1900 DEEP BOX', 10, 'E'),
    it(CONr, 20, 'E'),
    it(STRr, 30, 'E')
  ];
  const hdr = (dr) => ({ soporte: 'pared', corridas: { [T12]: veces(3, 40), __deReceta: dr } });
  const ab = await corre(abierta, hdr({ [CONr]: 20, [STRr]: 30 }));
  const abSin = await corre(abierta, { soporte: 'pared', corridas: { [T12]: veces(3, 40) } });
  ok('receta de luz abierta (solo labor): sus conectores son de SU tubo; los 3 homeruns sacan sus 6 (sin lo de la cabecera, 0)', q(ab, CON) === 6 && q(abSin, CON) === 0, q(abSin, CON) + ' → ' + q(ab, CON));
  ok('… y sus straps: 15 de las corridas, y las 30 de la receta cubren su tubo (250 ft → 25)', q(ab, STR) === 15, q(ab, STR));
  const borra = await corre(abierta.filter(x => !(x.item === T12 && x.origen === 'takeoff')), hdr({ [CONr]: 20, [STRr]: 30 }));
  ok('si Edgar BORRA el renglón de los homeruns, sus corridas ya no cuentan (no caben en el tubo de las recetas): 0 conectores, 0 straps, y lo dice',
    q(borra, CON) === 0 && q(borra, STR) === 0 && borra.avisos.some(a => /no está en el estimado como renglón/.test(a)), q(borra, CON) + ' / ' + q(borra, STR) + ' · ' + (borra.avisos[0] || '').slice(0, 60));
  ok('… y ese aviso va aparte de «reglas que no corrieron»', borra.avisosReglas.length === 0, borra.avisosReglas.join(' | '));
  const tope = await corre(abierta, hdr({ [CONr]: 999, [STRr]: 999 }));
  ok('si la cabecera dice más de lo que hay en el renglón (Edgar lo bajó), solo pasa lo que hay: 6 conectores', q(tope, CON) === 6 && q(tope, STR) === 15, q(tope, CON) + ' / ' + q(tope, STR));
  const dosFilas = await corre([it(T12, 61, 'LF'), it(T12, 41, 'LF')], { soporte: 'pared', corridas: { [T12]: [60.2, 40.3] } });
  ok('el mismo tubo en dos renglones (homeruns y feeders, cada uno subido al pie): ese redondeo no saca un strap de más (7 + 5 = 12)', q(dosFilas, STR) === 12, q(dosFilas, STR));
  // 8 corridas de 10 ft (16 straps), 5 straps a mano, y una receta completa con 69.9 ft y 7 straps (pide 6.99)
  const coma = await corre([it(T12, 80, 'LF'), it(STRr, 5, 'E'), it(T12, 69.9, 'LF', 'RECEPTÁCULO 20A DUPLEX — EMT'), it(STRr, 7, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT')],
    { soporte: 'pared', corridas: { [T12]: veces(8, 10) } });
  ok('la coma flotante (16 + 6.99 − 11.99 = 11.000000000000002) no saca un strap de más: faltan 11', q(coma, STR) === 11, q(coma, STR));
  // (28/11) un tubo SIN reglas (IMC): lo dice, y las de EMT siguen
  const imc = await corre(feeder.concat([it('1" IMC CONDUIT', 90, 'LF')]), { soporte: 'pared', corridas: { [T12]: veces(10, 10), '1" IMC CONDUIT': veces(3, 30) } });
  ok('corridas de un tubo sin reglas (IMC): lo dice, y las de EMT siguen (20)', q(imc, CON) === 20 && imc.avisos.some(a => /IMC/.test(a) && /no tiene reglas/.test(a)), (imc.avisos.find(a => /IMC/.test(a)) || '').slice(0, 90));
  /* === 9. Segunda revisión (28/11): cada corrida pegada a SU renglón (tubo + partida) === */
  // Planos: 1/2" EMT en 08-ROUGH (30 homeruns de 10 ft) y en 06-FEED (un feeder de 100 ft)
  const porRen = { [T12]: { '08-ROUGH': veces(30, 10), '06-FEED': [100] } };
  const hr = it(T12, 300, 'LF', '', false, 'takeoff', '08-ROUGH'), fd = it(T12, 100, 'LF', '', false, 'takeoff', '06-FEED');
  const todo = await corre([hr, fd], { soporte: 'pared', corridas: porRen });
  ok('todo el estimado: 31 corridas → 62 conectores, 71 straps (30×2 + 11 del feeder de 100 ft)', q(todo, CON) === 62 && q(todo, STR) === 71, q(todo, CON) + ' / ' + q(todo, STR));
  // una letra de la propuesta con SOLO los homeruns (el feeder en otra letra)
  const letraA = await corre([hr], { soporte: 'pared', corridas: porRen });
  ok('propuesta, letra A solo con los homeruns: lleva SUS 30 corridas (60 conectores, 60 straps), no va por pie', q(letraA, CON) === 60 && q(letraA, STR) === 60, q(letraA, CON) + ' / ' + q(letraA, STR));
  const letraB = await corre([fd], { soporte: 'pared', corridas: porRen });
  ok('… y la letra B, solo el feeder: su corrida (2 conectores, 11 straps)', q(letraB, CON) === 2 && q(letraB, STR) === 11, q(letraB, CON) + ' / ' + q(letraB, STR));
  // al revés: A con 300 ft (10 homeruns + 200 ft puestos a mano, sin corridas); B con una ruta de otra partida (10 corridas)
  const porRen2 = { [T12]: { '08-ROUGH': veces(10, 10), '10-FEED': veces(10, 10) } };
  const A2 = await corre([it(T12, 300, 'LF', '', false, 'takeoff', '08-ROUGH')], { soporte: 'pared', corridas: porRen2 });
  ok('… al revés: A NO se lleva las corridas de B aunque «quepan» en sus pies: 20 conectores, 40 straps (20 + 200 ft por pie)', q(A2, CON) === 20 && q(A2, STR) === 40, q(A2, CON) + ' / ' + q(A2, STR));
  // Edgar cambió la partida del renglón (o lo borró): sus corridas no cuentan y lo dice
  const otraPart = await corre([it(T12, 100, 'LF', '', false, 'takeoff', '09-COND')], { soporte: 'pared', corridas: { [T12]: { '08-ROUGH': veces(10, 10) } } });
  ok('si el renglón ya no está (otra partida), sus corridas no cuentan y lo dice; va por pie (10 straps)', q(otraPart, STR) === 10 && q(otraPart, CON) === 0 && otraPart.avisos.some(a => /partida 08-ROUGH/.test(a) && /no está en el estimado/.test(a)), (otraPart.avisos[0] || '').slice(0, 90));
  // un estimador sin la columna codigo (renglones sin partida): las corridas valen para el tubo entero
  const sinCod = await corre([it(T12, 100, 'LF')], { soporte: 'pared', corridas: { [T12]: { '08-ROUGH': veces(10, 10) } } });
  ok('renglones sin partida (estimador sin la columna codigo): valen para el tubo entero (20 / 20)', q(sinCod, CON) === 20 && q(sinCod, STR) === 20, q(sinCod, CON) + ' / ' + q(sinCod, STR));
  // el tope de __deReceta es el renglón de PLANOS, no las recetas sin tubo ni lo puesto a mano
  const tope2 = await corre([
    it(T12, 200, 'LF'),
    it(CONr, 12, 'E'),                                                   // el renglón de Planos (Edgar lo bajó de 20 a 12)
    it(CONr, 40, 'E', 'RECEPTÁCULO 20A DUPLEX — EMT', true)              // 20 receptáculos sin tubo: 40 conectores
  ], { soporte: 'pared', corridas: { [T12]: veces(20, 10), __deReceta: { [CONr]: 20 } } });
  ok('si Edgar bajó el renglón de Planos a 12, solo esos 12 pasan a «de receta»: los 40 de los receptáculos cubren las 40 puntas (0 automáticos)', q(tope2, CON) === 0, q(tope2, CON));

  /* === 10. Tercera revisión (28/11): los renglones sin partida === */
  // una letra cuyo único 1/2" EMT es un renglón puesto a MANO en el panel (codigo null): no se lleva las corridas de Planos
  const soloMano = await corre([it(T12, 200, 'LF', '', false, 'manual', null)], { soporte: 'pared', corridas: { [T12]: { '08-ROUGH': veces(30, 5) } } });
  ok('letra con solo un tubo puesto a mano (sin partida): las 30 corridas de 08-ROUGH no son suyas → por pie (0 conectores, 20 straps) y lo dice',
    q(soloMano, CON) === 0 && q(soloMano, STR) === 20 && soloMano.avisos.some(a => /partida 08-ROUGH/.test(a)), q(soloMano, CON) + ' / ' + q(soloMano, STR));
  // estimador SIN la columna codigo: todas las corridas del tubo, JUNTAS, contra el tubo entero
  const sinColJuntas = await corre([it(T12, 70, 'LF')], { soporte: 'pared', corridas: { [T12]: { '08-ROUGH': [40, 30], '06-FEED': [50] } } });
  ok('sin la columna codigo, 120 ft de corridas (dos partidas) en 70 ft de tubo NO caben: aviso y por pie (0 / 7)',
    q(sinColJuntas, CON) === 0 && q(sinColJuntas, STR) === 7 && sinColJuntas.avisos.some(a => /no caben/.test(a)), q(sinColJuntas, CON) + ' / ' + q(sinColJuntas, STR));
  // el tope de __deReceta no cuenta un takeoff de Bluebeam pegado en el panel (origen takeoff, sin partida)
  const bb = await corre([
    it(T12, 100, 'LF', '', false, 'takeoff', '08-ROUGH'),
    it(CONr, 12, 'E', '', false, 'takeoff', '09-COND'),   // el renglón de Planos (bajado a 12)
    it(CONr, 10, 'E', '', false, 'takeoff', null)          // 10 conectores de un takeoff de Bluebeam pegado aquí
  ], { soporte: 'pared', corridas: { [T12]: { '08-ROUGH': veces(10, 10) }, __deReceta: { [CONr]: 20 } } });
  ok('un takeoff de Bluebeam pegado en el panel no se cuenta como renglón de Planos: sus 10 conectores cubren puntas (pone 10, no 18)', q(bb, CON) === 10, q(bb, CON));

  /* === 11. EMT grande (Edgar 28/11): cada fitting con SU tubo, y unistrut de 1-1/4" en adelante === */
  const T114 = '1-1/4"  EMT CONDUIT', T2 = '2"         EMT CONDUIT', T3 = '3"         EMT CONDUIT', T312 = '3-1/2"  EMT CONDUIT', T112 = '1-1/2"  EMT CONDUIT';
  const US = 'EMT UNISTRUT STRAP', FINO = '3/4" UNISTRUT', DEEP = '1-5/8" UNISTRUT';
  const qEx = (r, nombre) => { const a = r.autos.find(x => x.item === nombre); return a ? a.q : 0; };
  // F11: el 1-1/4" con sus conectores y acoples de 1 1/4" (el catálogo los escribe con espacio)
  const f11 = await corre([it(T114, 100, 'LF')], { soporte: 'pared', corridas: { [T114]: [100] } });
  ok('F11: un feeder de 1-1/4" EMT saca SUS 2 conectores y 10 acoples de 1 1/4" (antes 0 y 0)',
    qEx(f11, '1 1/4" EMT S.S. D/C CONNECTOR') === 2 && qEx(f11, '1 1/4" EMT S.S. D/C COUPLING') === 10, qEx(f11, '1 1/4" EMT S.S. D/C CONNECTOR') + ' / ' + qEx(f11, '1 1/4" EMT S.S. D/C COUPLING'));
  // F12: el 2" ya no coge piezas de 1/2"; y va en unistrut: strap de 2", 1 ft de canal FINO y 2 tapcons por apoyo
  const f12 = await corre([it(T2, 90, 'LF')], { soporte: 'pared' });
  ok('F12: 90 ft de 2" EMT a pared, sin corridas: nada de 1/2" (ni strap ni acople)', q(f12, '1/2"') === 0, JSON.stringify(f12.autos.filter(a => /1\/2"/.test(a.item)).map(a => a.item)));
  ok('… y va en unistrut: 9 straps de 2", 9 ft de canal fino, 18 tapcons y 9 acoples de 2"',
    qEx(f12, '2" EMT UNISTRUT STRAP') === 9 && qEx(f12, FINO) === 9 && q(f12, TAP) === 18 && qEx(f12, '2" EMT S.S. D/C COUPLING') === 9,
    [qEx(f12, '2" EMT UNISTRUT STRAP'), qEx(f12, FINO), q(f12, TAP), qEx(f12, '2" EMT S.S. D/C COUPLING')].join(' / '));
  // de 3" en adelante, canal DEEP; por corrida, los apoyos del NEC
  const deep = await corre([it(T3, 90, 'LF')], { soporte: 'pared', corridas: { [T3]: veces(3, 30) } });
  ok('3" EMT, 3 corridas de 30 ft: 12 apoyos (4 por corrida) → 12 straps de 3", 12 ft de canal DEEP, 24 tapcons, 6 conectores de 3"',
    qEx(deep, '3" EMT UNISTRUT STRAP') === 12 && qEx(deep, DEEP) === 12 && qEx(deep, FINO) === 0 && q(deep, TAP) === 24 && qEx(deep, '3" EMT S.S. D/C CONNECTOR') === 6,
    [qEx(deep, '3" EMT UNISTRUT STRAP'), qEx(deep, DEEP), qEx(deep, FINO), q(deep, TAP), qEx(deep, '3" EMT S.S. D/C CONNECTOR')].join(' / '));
  // con cualquier soporte: power strap o a metal, el 2" va igual en unistrut; el 1/2" sigue con lo suyo
  const pw = await corre([it(T2, 90, 'LF')], { soporte: 'power' });
  ok('con power strap el 2" va igual en unistrut (9), sin power straps de 2", y sus 18 tapcons', qEx(pw, '2" EMT POWER STRAP') === 0 && qEx(pw, '2" EMT UNISTRUT STRAP') === 9 && q(pw, TAP) === 18,
    [qEx(pw, '2" EMT POWER STRAP'), qEx(pw, '2" EMT UNISTRUT STRAP'), q(pw, TAP)].join(' / '));
  const mt = await corre([it(T12, 40, 'LF'), it(T2, 90, 'LF')], { soporte: 'metal' });
  ok('a metal: los tornillos solo para el 1/2" (4); el 2" en unistrut (9 straps, 9 ft de canal)', q(mt, 'SELF-DRILLING') === 4 && qEx(mt, '2" EMT UNISTRUT STRAP') === 9 && qEx(mt, FINO) === 9,
    [q(mt, 'SELF-DRILLING'), qEx(mt, '2" EMT UNISTRUT STRAP'), qEx(mt, FINO)].join(' / '));
  // el 1/2" a pared no cambia: one-hole, y no coge el unistrut strap de 1/2"
  const chico = await corre([it(T12, 100, 'LF')], { soporte: 'pared' });
  ok('el 1/2" a pared sigue igual: 10 one-hole, 20 tapcons, nada de unistrut', q(chico, STR) === 10 && q(chico, TAP) === 20 && q(chico, 'UNISTRUT') === 0, [q(chico, STR), q(chico, TAP), q(chico, 'UNISTRUT')].join(' / '));
  // si falta el unistrut strap de una talla en el catálogo: avisa, y el canal y los tapcons de esos apoyos van igual
  const falta = await corre([it(T112, 50, 'LF')], { soporte: 'pared' });
  ok('1-1/2" sin su unistrut strap en el catálogo: lo avisa, y los 5 apoyos llevan igual su canal (5 ft) y tapcons (10)',
    falta.avisosReglas.some(a => /Unistrut strap/.test(a) && /no encuentro/.test(a)) && qEx(falta, FINO) === 5 && q(falta, TAP) === 10, [qEx(falta, FINO), q(falta, TAP), (falta.avisosReglas[0] || '').slice(0, 60)].join(' / '));
  // el 3-1/2" ahora se reconoce
  const t312 = await corre([it(T312, 40, 'LF')], { soporte: 'pared' });
  ok('el 3-1/2" EMT ya se reconoce: 4 acoples de 3 1/2" y 4 ft de canal deep', qEx(t312, '3 1/2" EMT S.S. D/C COUPLING') === 4 && qEx(t312, DEEP) === 4, [qEx(t312, '3 1/2" EMT S.S. D/C COUPLING'), qEx(t312, DEEP)].join(' / '));
  // revisión: soporte unistrut con parte en trapecio — el 2" sigue por corrida en lo que no va en trapecio
  const rack = await corre([it(T2, 100, 'LF')], { soporte: 'unistrut', pct_rack: 0.1, corridas: { [T2]: veces(10, 10) } });
  ok('soporte unistrut con 10 % en trapecio: el 2" sigue por corrida (20 apoyos × 90 % = 18) + 2 straps del trapecio = 20 straps, 18 ft de canal, 36 tapcons',
    qEx(rack, '2" EMT UNISTRUT STRAP') === 20 && qEx(rack, FINO) === 18 && q(rack, TAP) === 36, [qEx(rack, '2" EMT UNISTRUT STRAP'), qEx(rack, FINO), q(rack, TAP)].join(' / '));
  // revisión: dos reglas en el mismo renglón — cada una apunta lo suyo y el motivo nombra a las dos
  const dos = await corre([it(T12, 100, 'LF'), it(T114, 100, 'LF')], { soporte: 'pared' });
  const tapRow = dos.autos.find(a => a.item.includes(TAP)) || {};
  ok('tapcons de los straps (20) y del unistrut (20) en UN renglón de 40, cada regla con lo suyo, y el motivo las nombra a las dos',
    tapRow.q === 40 && tapRow.porRegla && tapRow.porRegla.tapcon === 20 && tapRow.porRegla.tapconG === 20 && /y 20 más · regla: Tapcons del unistrut/.test(tapRow.motivo || ''), JSON.stringify(tapRow.porRegla) + ' · ' + String(tapRow.motivo || '').slice(0, 90));

  /* === 12. PVC y GRS por tirada (Edgar 28/11) === */
  const P12 = '1/2"      PVC CONDUIT SCH 40', G1 = '1" GRS CONDUIT';
  const pvc = await corre([it(P12, 100, 'LF')], { soporte: 'pared', corridas: { [P12]: veces(4, 25) } });
  ok('PVC 1/2", 4 tiradas: 3 90s por tirada (12), 2 couplings por cada 90 (24), 2 connectors por tirada (8)',
    qEx(pvc, '1/2" PVC ELBOW') === 12 && qEx(pvc, '1/2" PVC COUPLING') === 24 && qEx(pvc, '1/2" PVC CONNECTOR') === 8,
    [qEx(pvc, '1/2" PVC ELBOW'), qEx(pvc, '1/2" PVC COUPLING'), qEx(pvc, '1/2" PVC CONNECTOR')].join(' / '));
  ok('… sin couplings por tramo (viene con campana), sin straps, sin LB, y sin piezas de EMT', !pvc.autos.some(a => /STRAP|TAPCON|LB-FITTING|EMT|UNISTRUT/.test(a.item)), pvc.autos.map(a => a.item).join(' | '));
  const pvcMano = await corre([it(P12, 100, 'LF'), it('1/2"     PVC  ELBOW', 5, 'E')], { soporte: 'pared', corridas: { [P12]: veces(4, 25) } });
  ok('PVC con 5 90s puestos a mano: pone 7 más, y los couplings siguen siendo de las 12 (24)', qEx(pvcMano, '1/2" PVC ELBOW') === 7 && qEx(pvcMano, '1/2" PVC COUPLING') === 24,
    [qEx(pvcMano, '1/2" PVC ELBOW'), qEx(pvcMano, '1/2" PVC COUPLING')].join(' / '));
  const grs = await corre([it(G1, 90, 'LF')], { soporte: 'pared', corridas: { [G1]: veces(3, 30) } });
  ok('GRS 1", 3 tiradas de 30 ft: 9 couplings (uno por tramo de 10 ft), 9 90s, 12 locknuts (2 por punta) y 6 grounding bushings',
    qEx(grs, '1" GRS COUPLING') === 9 && qEx(grs, '1" GRS 90 D.ELBOW') === 9 && qEx(grs, '1" LOCKNUT') === 12 && qEx(grs, '1" GROUNDING BUSHING') === 6,
    [qEx(grs, '1" GRS COUPLING'), qEx(grs, '1" GRS 90 D.ELBOW'), qEx(grs, '1" LOCKNUT'), qEx(grs, '1" GROUNDING BUSHING')].join(' / '));
  /* === 13. Revisión de PVC/GRS (28/11) === */
  // trapecio al 70 %: 1 - 0.7 = 0.30000000000000004 ya no saca 1 ft de canal ni 1 tapcon de más
  const r70 = await corre([it(T2, 100, 'LF')], { soporte: 'unistrut', pct_rack: 0.7, corridas: { [T2]: veces(10, 10) } });
  ok('trapecio al 70 %, con corridas: 6 apoyos fuera del trapecio → 6 ft de canal y 12 tapcons (no 7 y 13)', qEx(r70, FINO) === 6 && q(r70, TAP) === 12, [qEx(r70, FINO), q(r70, TAP)].join(' / '));
  const r70s = await corre([it(T2, 100, 'LF')], { soporte: 'unistrut', pct_rack: 0.7 });
  ok('… y sin corridas: 30 ft fuera del trapecio → 3 ft de canal y 6 tapcons (no 4 y 7)', qEx(r70s, FINO) === 3 && q(r70s, TAP) === 6, [qEx(r70s, FINO), q(r70s, TAP)].join(' / '));
  // los locknuts y grounding bushings que trae una receta de EMT son de SU tubo: el GRS lleva los suyos
  const G34 = '3/4" GRS CONDUIT', HR = 'HOMERUN 20A AL PANEL — EMT';
  const grsRec = await corre([it(G34, 120, 'LF'), it('3/4"       LOCKNUT', 20, 'E', HR, true), it('3/4"     GROUNDING BUSHING', 10, 'E', HR, true)],
    { soporte: 'pared', corridas: { [G34]: veces(4, 30) } });
  ok('GRS 3/4", 4 tiradas, junto a 10 homeruns en EMT (receta sin tubo con sus locknuts y bushings): el GRS lleva SUS 16 locknuts y 8 bushings',
    qEx(grsRec, '3/4" LOCKNUT') === 16 && qEx(grsRec, '3/4" GROUNDING BUSHING') === 8, [qEx(grsRec, '3/4" LOCKNUT'), qEx(grsRec, '3/4" GROUNDING BUSHING')].join(' / '));
  const grsMano = await corre([it(G34, 120, 'LF'), it('3/4"       LOCKNUT', 5, 'E')], { soporte: 'pared', corridas: { [G34]: veces(4, 30) } });
  ok('… y los locknuts puestos a mano sí se descuentan (16 − 5 = 11)', qEx(grsMano, '3/4" LOCKNUT') === 11, qEx(grsMano, '3/4" LOCKNUT'));
  // los couplings siguen a los 90s DE VERDAD: 2 por cada uno
  const pvc20 = await corre([it(P12, 100, 'LF'), it('1/2"     PVC  ELBOW', 20, 'E')], { soporte: 'pared', corridas: { [P12]: veces(4, 25) } });
  ok('PVC con 20 90s contados (más que los 12 de la regla): no pone 90s, y pone 40 couplings (2 por cada 90)', qEx(pvc20, '1/2" PVC ELBOW') === 0 && qEx(pvc20, '1/2" PVC COUPLING') === 40,
    [qEx(pvc20, '1/2" PVC ELBOW'), qEx(pvc20, '1/2" PVC COUPLING')].join(' / '));
  const pvc0 = await corre([it(P12, 100, 'LF'), it('1/2"     PVC  ELBOW', 8, 'E')], { soporte: 'pared', corridas: { [P12]: veces(4, 25) } }, { consumibles: '{"pvc90":0}' });
  ok('con «90s por tirada» en 0 (los cuenta Edgar): 8 90s contados → 16 couplings', qEx(pvc0, '1/2" PVC ELBOW') === 0 && qEx(pvc0, '1/2" PVC COUPLING') === 16,
    [qEx(pvc0, '1/2" PVC ELBOW'), qEx(pvc0, '1/2" PVC COUPLING')].join(' / '));
  /* === 14. Segunda revisión de PVC/GRS (28/11) === */
  // tubo de la misma talla FUERA de las tiradas (un renglón a mano): sus fittings a mano no se comen los de las tiradas
  const E90 = '1/2"     PVC  ELBOW', ECP = '1/2"     PVC COUPLING', ECN = '1/2"     PVC CONNECTOR';
  const fueraT = await corre([
    it(P12, 100, 'LF', '', false, 'takeoff', '03-UG'), it(P12, 80, 'LF', '', false, 'manual', null),
    it(E90, 6, 'E', '', false, 'manual', null), it(ECP, 12, 'E', '', false, 'manual', null), it(ECN, 4, 'E', '', false, 'manual', null)
  ], { soporte: 'pared', corridas: { [P12]: { '03-UG': [50, 50] } } });
  ok('PVC: 2 tiradas de Planos + 80 ft a mano con SUS 6 90s, 12 couplings y 4 connectors: la tabla pone los de las tiradas (6, 12, 4) → en total 12, 24 y 8',
    qEx(fueraT, '1/2" PVC ELBOW') === 6 && qEx(fueraT, '1/2" PVC COUPLING') === 12 && qEx(fueraT, '1/2" PVC CONNECTOR') === 4,
    [qEx(fueraT, '1/2" PVC ELBOW'), qEx(fueraT, '1/2" PVC COUPLING'), qEx(fueraT, '1/2" PVC CONNECTOR')].join(' / '));
  ok('… y el motivo dice por qué no descontó lo puesto a mano', /lo puesto a mano no se descuenta: hay 80 ft de 1\/2" PVC sin tiradas/.test(mot(fueraT, '1/2" PVC ELBOW')), mot(fueraT, '1/2" PVC ELBOW').slice(0, 120));
  const grsFuera = await corre([it(G1, 90, 'LF', '', false, 'takeoff', '09-COND'), it(G1, 60, 'LF', '', false, 'manual', null), it('1"            LOCKNUT', 8, 'E', '', false, 'manual', null)],
    { soporte: 'pared', corridas: { [G1]: { '09-COND': veces(3, 30) } } });
  ok('GRS con 60 ft a mano y sus 8 locknuts: las 3 tiradas llevan sus 12 locknuts, y los couplings van por todo el tubo (15)', qEx(grsFuera, '1" LOCKNUT') === 12 && qEx(grsFuera, '1" GRS COUPLING') === 15,
    [qEx(grsFuera, '1" LOCKNUT'), qEx(grsFuera, '1" GRS COUPLING')].join(' / '));
  // 3ª revisión: el redondeo de Planos (homerun + ruta del mismo tubo en UN renglón, cada uno subido al pie) NO es tubo fuera
  const redo = await corre([it(P12, 32, 'LF', '', false, 'takeoff', '08-ROUGH'), it(E90, 6, 'E', '', false, 'takeoff', '08-ROUGH'), it(ECN, 4, 'E', '', false, 'takeoff', '08-ROUGH')],
    { soporte: 'pared', corridas: { [P12]: { '08-ROUGH': [10.2, 20.3] } } });
  ok('renglón de 32 ft con tiradas de 30.5 (redondeo) y sus 6 90s y 4 connectors contados: no pone 90s ni connectors, y 12 couplings',
    qEx(redo, '1/2" PVC ELBOW') === 0 && qEx(redo, '1/2" PVC CONNECTOR') === 0 && qEx(redo, '1/2" PVC COUPLING') === 12 && !/sin tiradas/.test(redo.autos.map(a => a.motivo).join(' ')),
    [qEx(redo, '1/2" PVC ELBOW'), qEx(redo, '1/2" PVC CONNECTOR'), qEx(redo, '1/2" PVC COUPLING')].join(' / '));
  // la merma de un alias (factor 1.1) la manda Planos en __merma: no es tubo fuera
  const merma = await corre([it(P12, 110, 'LF', '', false, 'takeoff', '03-UG'), it(E90, 12, 'E', '', false, 'takeoff', '03-UG')], { soporte: 'pared', corridas: { [P12]: { '03-UG': veces(4, 25) }, __merma: { [P12]: { '03-UG': 10 } } } });
  ok('… ni la merma de un alias (110 ft con 100 ft de tiradas y 10 de merma en __merma): sus 12 90s contados se descuentan (0 90s, 24 couplings)', qEx(merma, '1/2" PVC ELBOW') === 0 && qEx(merma, '1/2" PVC COUPLING') === 24,
    [qEx(merma, '1/2" PVC ELBOW'), qEx(merma, '1/2" PVC COUPLING')].join(' / '));
  // 6ª revisión: Planos mandó 20 ft a mano y Edgar bajó el renglón en el panel a lo de las tiradas: ya no hay tubo fuera
  const bajado = await corre([it(G1, 110, 'LF', '', false, 'takeoff', '08-ROUGH'),
    it('1"         GRS 90 D.ELBOW', 6, 'E', '', false, 'takeoff', '09-COND'), it('1"            LOCKNUT', 8, 'E', '', false, 'takeoff', '09-COND'), it('1"         GROUNDING BUSHING', 4, 'E', '', false, 'takeoff', '09-COND')],
    { soporte: 'pared', corridas: { [G1]: { '08-ROUGH': [44.6, 64.7] }, __aMano: { [G1]: { '08-ROUGH': 20 } } } });
  ok('renglón bajado en el panel a lo de las tiradas (la cabecera aún dice 20 ft a mano): lo contado se descuenta (0 90s, 0 locknuts, 0 bushings) y no dice «sin tiradas»',
    qEx(bajado, '1" GRS 90 D.ELBOW') === 0 && qEx(bajado, '1" LOCKNUT') === 0 && qEx(bajado, '1" GROUNDING BUSHING') === 0 && !/sin tiradas/.test(bajado.autos.map(a => a.motivo).join(' ')),
    [qEx(bajado, '1" GRS 90 D.ELBOW'), qEx(bajado, '1" LOCKNUT'), qEx(bajado, '1" GROUNDING BUSHING')].join(' / '));
  // 7ª revisión: lo mismo con el redondeo de un renglón que junta homerun y ruta (1.5 ft) y con tres entradas (1.6 ft)
  for (const [runs, fila] of [[[64.3, 44.2], 110], [[50.2, 45.1, 65.1], 162]]) {
    const bj = await corre([it(G1, fila, 'LF', '', false, 'takeoff', '08-ROUGH'),
      it('1"         GRS 90 D.ELBOW', 3 * runs.length, 'E', '', false, 'takeoff', '09-COND'), it('1"            LOCKNUT', 4 * runs.length, 'E', '', false, 'takeoff', '09-COND'), it('1"         GROUNDING BUSHING', 2 * runs.length, 'E', '', false, 'takeoff', '09-COND')],
      { soporte: 'pared', corridas: { [G1]: { '08-ROUGH': runs }, __aMano: { [G1]: { '08-ROUGH': 20 } } } });
    ok(`… también con el redondeo de Planos de ${Math.round((fila - runs.reduce((s, v) => s + v, 0)) * 10) / 10} ft (renglón ${fila}, ${runs.length} tiradas): 0 90s, 0 locknuts, 0 bushings, sin «sin tiradas»`,
      qEx(bj, '1" GRS 90 D.ELBOW') === 0 && qEx(bj, '1" LOCKNUT') === 0 && qEx(bj, '1" GROUNDING BUSHING') === 0 && !/sin tiradas/.test(bj.autos.map(a => a.motivo).join(' ')),
      [qEx(bj, '1" GRS 90 D.ELBOW'), qEx(bj, '1" LOCKNUT'), qEx(bj, '1" GROUNDING BUSHING')].join(' / '));
  }
  // 4ª revisión: un renglón a mano SIN tiradas cuenta entero como tubo fuera, aunque las tiradas sean largas
  const grsLargo = await corre([
    it(G1, 600, 'LF', '', false, 'takeoff', '03-UG'), it(G1, 60, 'LF', '', false, 'manual', null),
    it('1"         GRS 90 D.ELBOW', 3, 'E', '', false, 'manual', null), it('1"            LOCKNUT', 4, 'E', '', false, 'manual', null), it('1"         GROUNDING BUSHING', 2, 'E', '', false, 'manual', null)
  ], { soporte: 'pared', corridas: { [G1]: { '03-UG': veces(3, 200) } } });
  ok('GRS: 3 tiradas de 200 ft + 60 ft a mano con SUS 3 90s, 4 locknuts y 2 bushings: las tiradas llevan los suyos (9, 12, 6) → en total 12, 16 y 8',
    qEx(grsLargo, '1" GRS 90 D.ELBOW') === 9 && qEx(grsLargo, '1" LOCKNUT') === 12 && qEx(grsLargo, '1" GROUNDING BUSHING') === 6,
    [qEx(grsLargo, '1" GRS 90 D.ELBOW'), qEx(grsLargo, '1" LOCKNUT'), qEx(grsLargo, '1" GROUNDING BUSHING')].join(' / '));
  const stub = await corre([
    it(P12, 300, 'LF', '', false, 'takeoff', '03-UG'), it(P12, 35, 'LF', '', false, 'manual', null),
    it(E90, 2, 'E', '', false, 'manual', null), it(ECN, 2, 'E', '', false, 'manual', null)
  ], { soporte: 'pared', corridas: { [P12]: { '03-UG': veces(3, 100) } } });
  ok('PVC: 3 tiradas de 100 ft + un stub de 35 ft a mano con sus 2 90s y 2 connectors: 9 90s, 6 connectors y 22 couplings (2 por cada uno de los 11 90s)',
    qEx(stub, '1/2" PVC ELBOW') === 9 && qEx(stub, '1/2" PVC CONNECTOR') === 6 && qEx(stub, '1/2" PVC COUPLING') === 22,
    [qEx(stub, '1/2" PVC ELBOW'), qEx(stub, '1/2" PVC CONNECTOR'), qEx(stub, '1/2" PVC COUPLING')].join(' / '));
  // 5ª revisión: los pies puestos a mano EN PLANOS van dentro del renglón de las tiradas; Planos los manda en __aMano
  const enPlanos = (conHdr) => corre([
    it(G1, 660, 'LF', '', false, 'takeoff', '06-FEED'),
    it('1"         GRS 90 D.ELBOW', 3, 'E', '', false, 'takeoff', '09-COND'), it('1"            LOCKNUT', 4, 'E', '', false, 'takeoff', '09-COND'), it('1"         GROUNDING BUSHING', 2, 'E', '', false, 'takeoff', '09-COND')
  ], { soporte: 'pared', corridas: Object.assign({ [G1]: { '06-FEED': veces(3, 200) } }, conHdr ? { __aMano: { [G1]: { '06-FEED': 60 } } } : {}) });
  const ep = await enPlanos(true);
  ok('GRS: 3 tiradas de 200 ft + 60 ft puestos a mano EN PLANOS (mismo renglón, en __aMano) con sus fittings contados: las tiradas llevan los suyos (9, 12, 6)',
    qEx(ep, '1" GRS 90 D.ELBOW') === 9 && qEx(ep, '1" LOCKNUT') === 12 && qEx(ep, '1" GROUNDING BUSHING') === 6 && /hay \d+ ft de 1" GRS sin tiradas/.test(mot(ep, '1" GRS 90 D.ELBOW')),
    [qEx(ep, '1" GRS 90 D.ELBOW'), qEx(ep, '1" LOCKNUT'), qEx(ep, '1" GROUNDING BUSHING'), mot(ep, '1" GRS 90 D.ELBOW').slice(-60)].join(' / '));
  // con tubo fuera de las tiradas, lo de las recetas SIN tubo (que es de las tiradas) sí se descuenta
  const slFuera = await corre([
    it(P12, 50, 'LF', '', false, 'takeoff', '03-UG'), it(P12, 60, 'LF', '', false, 'manual', null),
    it(E90, 6, 'E', 'ACOMETIDA PVC', true), it(ECN, 4, 'E', 'ACOMETIDA PVC', true)
  ], { soporte: 'pared', corridas: { [P12]: { '03-UG': [25, 25] } } });
  ok('tubo fuera de las tiradas + receta sin tubo con 6 90s y 4 connectors: esos SÍ se descuentan (0 90s, 0 connectors, 12 couplings)',
    qEx(slFuera, '1/2" PVC ELBOW') === 0 && qEx(slFuera, '1/2" PVC CONNECTOR') === 0 && qEx(slFuera, '1/2" PVC COUPLING') === 12,
    [qEx(slFuera, '1/2" PVC ELBOW'), qEx(slFuera, '1/2" PVC CONNECTOR'), qEx(slFuera, '1/2" PVC COUPLING')].join(' / '));
  // 90s fraccionarios: los couplings van con los 90s enteros que salen
  const frac = await corre([it(P12, 75, 'LF')], { soporte: 'pared', corridas: { [P12]: veces(3, 25) } }, { consumibles: '{"pvc90":2.5}' });
  ok('con «90s por tirada» en 2.5: 3 tiradas → 8 90s y 16 couplings (no 15)', qEx(frac, '1/2" PVC ELBOW') === 8 && qEx(frac, '1/2" PVC COUPLING') === 16,
    [qEx(frac, '1/2" PVC ELBOW'), qEx(frac, '1/2" PVC COUPLING')].join(' / '));
  // 90s puestos a mano en una talla SIN tiradas: también llevan sus 2 couplings
  const sinTir = await corre([it(P12, 100, 'LF'), it(E90, 6, 'E')], { soporte: 'pared' });
  ok('PVC sin tiradas con 6 90s a mano: 12 couplings, y nada más (sin tiradas no hay 90s ni connectors automáticos)', qEx(sinTir, '1/2" PVC COUPLING') === 12 && qEx(sinTir, '1/2" PVC ELBOW') === 0 && qEx(sinTir, '1/2" PVC CONNECTOR') === 0,
    sinTir.autos.map(a => a.q + ' ' + a.item).join(' | '));
  const grsSin = await corre([it(G1, 90, 'LF')], { soporte: 'pared' });
  ok('GRS sin corridas (puesto a mano): solo los couplings por tramo (9); lo de por tirada necesita las tiradas de Planos', qEx(grsSin, '1" GRS COUPLING') === 9 && grsSin.autos.length === 1, grsSin.autos.map(a => a.q + ' ' + a.item).join(' | '));
  ok('cero errores de página', errs.length === 0, errs.join(' | '));

  await b.close(); srv.close();
  console.log('E45 · straps y conectores por corrida'); console.log(R.join('\n'));
  const mal = R.filter(l => l.startsWith('  ✗')).length;
  console.log(mal ? `FALLA (${mal})` : `TODO BIEN (${R.length})`);
  process.exit(mal ? 1 : 0);
})();
