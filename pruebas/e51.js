/* E51 · F27 (17/12/2026) — las pull boxes del feeder no son «cajas» de los conectores chicos.
   Salió del ensayo de P1 con el #47 real: la regla «Conectores — 2 por caja» contaba como cajas las
   pull boxes del feeder (3 NEMA-3R de 24" y una de 36"), y de ahí salían 8 de los 12 conectores de
   3/4". A una pull box de feeder le entra el tubo grande, que ya lleva sus 2 conectores por tirada.
   Ahora no cuentan las PULL BOX de 10" de lado o más (la más chica que pone la regla «pullbox»:
   8 × 1-1/4") ni las que no dicen su lado en pulgadas (concreto, bajo tierra); las cajas de
   dispositivo y una pull box de 6" u 8" siguen contando.
   (R2) Solo se apartan cuando el estimado trae tubo de feeder (EMT, GRS, IMC o PVC de 1-1/4" o más);
   sin tubo grande siguen contando como cajas.
   Y el aviso «su pull box no sale sola: ponla a mano (la de 36")» mira las pull boxes que ya trae el
   estimado, del lado que pide el NEC 314.28 o más grande, sea NEMA-1, NEMA-3R o NEMA-4R. (R1) Cada caja
   sirve a UNA talla (se reparten del tubo más grueso al más fino) y se compara con las que pediría la
   regla contando una tirada por renglón: si alcanzan, no sale; si hay alguna pero no alcanzan, sale
   uno más suave («ya hay 1 de 36"… revisa si alcanza»); si no hay ninguna, el de siempre. Solo el aviso:
   no cambia ningún renglón.
   Las cantidades del caso #47 son las de su takeoff; los precios y horas de este archivo son de prueba.
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e51.js            */
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..');
const PORT = 8946;
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webmanifest': 'application/json' };
const srv = http.createServer((req, res) => {
  let p = req.url.split('?')[0]; if (p === '/') p = '/index.html';
  fs.readFile(path.join(ROOT, p), (e, d) => {
    if (e) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(p)] || 'application/octet-stream' }); res.end(d);
  });
});
const R = []; const ok = (n, c, d) => R.push((c ? '  ✓ ' : '  ✗ ') + n + (d !== undefined ? '   [' + d + ']' : ''));
// los nombres como están en el catálogo de Edgar (con sus espacios); precios inventados
const C = (item, unidad, precio, horas_unidad, codigo) => ({ item, unidad, precio, horas_unidad, codigo: codigo || '09-COND' });
const CAT = [
  C('3/4"       EMT CONDUIT', 'LF', 1, 0.04), C('3/4"       EMT S.S. D/C COUPLING', 'E', 0.4, 0.05), C('3/4"       EMT S.S. D/C CONNECTOR', 'E', 1.5, 0.07),
  C('3/4"       EMT STRAP 1 HOLE STRAP', 'E', 0.2, 0.02),
  C('1/2"       EMT CONDUIT', 'LF', 0.6, 0.03), C('1/2"       EMT S.S. D/C COUPLING', 'E', 0.4, 0.04), C('1/2"       EMT S.S. D/C CONNECTOR', 'E', 1, 0.06),
  C('1/2"      EMT STRAP 1 HOLE STRAP', 'E', 0.15, 0.02),
  C('2"           EMT CONDUIT', 'LF', 4, 0.07), C('2"           EMT S.S. D/C COUPLING', 'E', 2, 0.08), C('2"           EMT S.S. D/C CONNECTOR', 'E', 2, 0.1),
  C('2"  EMT UNISTRUT STRAP', 'E', 7, 0.05), C('2"           EMT ELBOW', 'E', 11, 0.2),
  C('3-1/2"  EMT CONDUIT', 'LF', 9, 0.1), C('3 1/2"    EMT S.S. D/C COUPLING', 'E', 3, 0.1), C('3 1/2"    EMT S.S. D/C CONNECTOR', 'E', 4, 0.2),
  C('3-1/2"  EMT UNISTRUT STRAP', 'E', 10, 0.1), C('3 1/2"    EMT ELBOW', 'E', 20, 0.5),
  C('TAPCON 1/4" x 1-1/4"', 'E', 0.5, 0.01), C('1-5/8"    UNISTRUT', 'LF', 3, 0.1), C('3/4"       UNISTRUT', 'LF', 3, 0.1),
  C('2"         GRS CONDUIT', 'LF', 8, 0.1), C('2"         PVC CONDUIT', 'LF', 1, 0.05), C('1"           EMT CONDUIT', 'LF', 1.5, 0.05),
  C('12"x12"x12" PULL BOX NEMA-1', 'E', 15, 1), C('1-1/2"  EMT CONDUIT', 'LF', 3, 0.06),
  C('JB 1900 BOX', 'E', 1, 0.25), C('4"X4" BLANK COVER', 'E', 0.8, 0.07), C('4"x 4"    BELL BOX-BOX', 'E', 6, 0.3),
  C('6"x6"x6" PULL BOX NEMA-1', 'E', 9, 0.5), C('8"x8"x8" PULL BOX NEMA-3R', 'E', 20, 0.8), C('10"x10"x10" PULL BOX NEMA-1', 'E', 12, 1),
  C('16"x16"x16" PULL BOX NEMA-1', 'EA', 185, 1.5), C('24"x24"x24" PULL BOX NEMA-1', 'E', 42, 2), C('36"x36"x36" PULL BOX NEMA-1', 'E', 100, 3),
  C('24"x24"x24" PULL BOX NEMA-3R', 'E', 80, 3), C('36"x36"x36" PULL BOX NEMA-3R', 'E', 600, 3), C('36"x36"x36" PULL BOX NEMA-4R', 'E', 900, 3),
  C("2' X 3' X 2'  CONCRETE  PULL BOX.", 'E', 400, 4, '03-UG'), C('BROOK # 36 PULL BOX', 'E', 150, 2, '03-UG')
];
const it = (item, cantidad, unidad, extra) => Object.assign({ item, cantidad, unidad: unidad || 'E', precio: 0, horas: 0, deEnsamble: '', sinLineales: false, origen: 'takeoff' }, extra || {});
const T34 = '3/4"       EMT CONDUIT', T12 = '1/2"       EMT CONDUIT', T2 = '2"           EMT CONDUIT', T35 = '3-1/2"  EMT CONDUIT';
const CON34 = '3/4" EMT S.S. D/C CONNECTOR', CON12 = '1/2" EMT S.S. D/C CONNECTOR', CON35 = '3 1/2" EMT S.S. D/C CONNECTOR';
const PB24R = '24"x24"x24" PULL BOX NEMA-3R', PB36R = '36"x36"x36" PULL BOX NEMA-3R', BELL = '4"x 4"    BELL BOX-BOX';
const UNI = { soporte: 'unistrut', pct_rack: 0 }, PARED = { soporte: 'pared' };

(async () => {
  await new Promise(r => srv.listen(PORT, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block' });
  await ctx.route(u => !new RegExp('^http://localhost:' + PORT + '/').test(u.toString()), r => r.abort());
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 160)));
  await p.goto(`http://localhost:${PORT}/index.html`); await p.waitForTimeout(500);
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT);
  const corre = (base, est, cfg) => p.evaluate(([base, est, cfg]) => {
    const r = window.MXP_PRUEBA.e0.consumibles(base, est, cfg);
    return { avisos: r.avisos || [], cubiertos: r.cubiertos || {},
      autos: r.autos.map(a => ({ item: a.item.replace(/\s+/g, ' ').trim(), q: a.cantidad, motivo: a.auto })) };
  }, [base, est, cfg || {}]);
  const norm = s => s.replace(/\s+/g, ' ').trim();
  const busca = (r, frag) => r.autos.find(x => x.item === norm(frag));
  const q = (r, frag) => { const a = busca(r, frag); return a ? a.q : 0; };
  const mot = (r, frag) => { const a = busca(r, frag); return a ? a.motivo : ''; };
  const lista = r => r.autos.map(a => a.q + ' ' + a.item).join(' · ');
  const avisoPB = r => r.avisos.filter(a => /^Pull box NEC 314\.28/.test(a));
  const igual = (a, b) => JSON.stringify(a.autos) === JSON.stringify(b.autos);

  // ── 1 · las pull boxes del feeder no cuentan para los conectores del EMT chico ──
  const m47 = await corre([it(T35, 340, 'LF'), it(PB24R, 3), it(PB36R, 1), it(T34, 60, 'LF'), it(BELL, 2)], UNI);
  ok('el caso del #47: 60 ft de 3/4", 2 bell boxes, 3 pull boxes de 24" y una de 36" → 4 conectores de 3/4" (antes 12)',
    q(m47, CON34) === 4 && /2 por caja \(3\/4"\)/.test(mot(m47, CON34)), q(m47, CON34) + ' · ' + mot(m47, CON34));
  ok('…y el feeder de 3-1/2" sigue con sus 2 conectores por tirada', q(m47, CON35) === 2, q(m47, CON35));
  const soloPB = await corre([it(T34, 60, 'LF'), it(T35, 340, 'LF'), it(PB24R, 3), it(PB36R, 1)], PARED);
  ok('con el feeder de 3-1/2": solo pull boxes de feeder, sin cajas de dispositivo → ningún conector de 3/4" (antes 8)', q(soloPB, CON34) === 0, lista(soloPB));
  const nema1 = await corre([it(T34, 60, 'LF'), it(T35, 340, 'LF'), it('24"x24"x24" PULL BOX NEMA-1', 2), it('36"x36"x36" PULL BOX NEMA-4R', 1), it('16"x16"x16" PULL BOX NEMA-1', 1)], PARED);
  ok('lo mismo con NEMA-1 y NEMA-4R (de 16", 24" y 36")', q(nema1, CON34) === 0, lista(nema1));
  const diez = await corre([it(T34, 60, 'LF'), it(T2, 80, 'LF'), it('10"x10"x10" PULL BOX NEMA-1', 1)], PARED);
  ok('la de 10" (la que pide un EMT de 1-1/4") tampoco cuenta', q(diez, CON34) === 0, lista(diez));
  const ug = await corre([it(T34, 60, 'LF'), it(T2, 80, 'LF'), it("2' X 3' X 2'  CONCRETE  PULL BOX.", 2), it('BROOK # 36 PULL BOX', 1)], PARED);
  ok('las pull boxes de bajo tierra (concreto, sin lado en pulgadas) tampoco', q(ug, CON34) === 0, lista(ug));
  const dosT = await corre([it(T34, 60, 'LF'), it(T12, 40, 'LF'), it(T35, 340, 'LF'), it(BELL, 5), it(PB36R, 4)], PARED);
  ok('con dos tallas chicas: 5 cajas → 10 conectores repartidos por pies (6 de 3/4" y 4 de 1/2"); las 4 pull boxes no suman',
    q(dosT, CON34) === 6 && q(dosT, CON12) === 4, q(dosT, CON34) + ' / ' + q(dosT, CON12));

  // ── 2 · las cajas de dispositivo (y una pull box chica) sí cuentan, como siempre ──
  const disp = await corre([it(T34, 60, 'LF'), it('JB 1900 BOX', 5)], PARED);
  ok('5 JB 1900 → 10 conectores de 3/4"', q(disp, CON34) === 10, q(disp, CON34));
  const bell = await corre([it(T34, 60, 'LF'), it(BELL, 2)], PARED);
  ok('2 bell boxes → 4 conectores de 3/4"', q(bell, CON34) === 4, q(bell, CON34));
  const dispPB = await corre([it(T34, 60, 'LF'), it(T35, 340, 'LF'), it('JB 1900 BOX', 5), it(PB24R, 3)], PARED);
  ok('5 JB 1900, el feeder de 3-1/2" y 3 pull boxes de 24" → siguen siendo 10 (antes 16)', q(dispPB, CON34) === 10, q(dispPB, CON34));
  const chica = await corre([it(T34, 60, 'LF'), it('6"x6"x6" PULL BOX NEMA-1', 1), it('8"x8"x8" PULL BOX NEMA-3R', 1)], PARED);
  ok('una pull box de 6" y una de 8" sí cuentan (les entra tubo de 1" para abajo) → 4', q(chica, CON34) === 4, q(chica, CON34));
  const tapa = await corre([it(T34, 60, 'LF'), it('4"X4" BLANK COVER', 9)], PARED);
  ok('una tapa ciega no es una caja (igual que antes)', q(tapa, CON34) === 0, q(tapa, CON34));

  // ── 2b · (R2) sin tubo de feeder, las pull boxes grandes siguen siendo cajas ──
  const PB12 = '12"x12"x12" PULL BOX NEMA-1', PB10 = '10"x10"x10" PULL BOX NEMA-1';
  const sinF12 = await corre([it(T34, 60, 'LF'), it(PB12, 1)], PARED);
  ok('R2 · solo EMT de 3/4" y una pull box de 12" (no hay feeder) → cuenta como caja: 2 conectores', q(sinF12, CON34) === 2, q(sinF12, CON34));
  const sinF10 = await corre([it(T34, 60, 'LF'), it(PB10, 3)], PARED);
  ok('R2 · solo EMT de 3/4" y 3 pull boxes de 10" → 6 conectores', q(sinF10, CON34) === 6, q(sinF10, CON34));
  const sinF24 = await corre([it(T34, 60, 'LF'), it('JB 1900 BOX', 5), it(PB24R, 3)], PARED);
  ok('R2 · 5 JB 1900 y 3 pull boxes de 24" sin tubo grande → 16, como antes de F27', q(sinF24, CON34) === 16, q(sinF24, CON34));
  const conUna = await corre([it(T34, 60, 'LF'), it('1"           EMT CONDUIT', 40, 'LF'), it(PB12, 1)], PARED);
  ok('R2 · con EMT de 1" (no es de feeder: es menor de 1-1/4") la de 12" sigue contando',
    q(conUna, CON34) > 0, lista(conUna));
  const ugSin = await corre([it(T34, 60, 'LF'), it("2' X 3' X 2'  CONCRETE  PULL BOX.", 2)], PARED);
  ok('R2 · las de concreto, sin tubo grande, también cuentan (2 → 4 conectores)', q(ugSin, CON34) === 4, q(ugSin, CON34));
  for (const [nomT, tubo] of [['EMT de 2"', T2], ['GRS de 2"', '2"         GRS CONDUIT'], ['PVC de 2"', '2"         PVC CONDUIT'], ['IMC de 2"', '2" IMC CONDUIT']]) {
    const rr = await corre([it(T34, 60, 'LF'), it(tubo, 80, 'LF'), it(PB12, 1), it(BELL, 1)], PARED);
    ok('R2 · con ' + nomT + ' (tubo de feeder) la de 12" se aparta: solo la bell box → 2 conectores de 3/4"', q(rr, CON34) === 2, q(rr, CON34));
  }

  // ── 3 · el aviso de la pull box reconoce la que ya está contada ──
  const sinPB = await corre([it(T35, 340, 'LF')], UNI);
  ok('referencia: 340 ft de 3-1/2" sin tiradas ni pull box → avisa «ponla a mano (la de 36")»',
    avisoPB(sinPB).length === 1 && /340 ft de 3-1\/2" EMT sin tiradas de Planos .* ponla a mano \(la de 36"\)$/.test(avisoPB(sinPB)[0]), avisoPB(sinPB).join(' | '));
  const conR = await corre([it(T35, 340, 'LF'), it(PB36R, 1)], UNI);
  const esSuave = (r, re) => avisoPB(r).length === 1 && re.test(avisoPB(r)[0]) && !/ponla a mano/.test(avisoPB(r)[0]);
  const S340 = /340 ft de 3-1\/2" EMT sin tiradas de Planos — ya hay 1 de 36"; como una sola tirada por renglón pediría 3: revisa si alcanza$/;
  ok('R1 · con UNA de 36" NEMA-3R ya contada (340 ft de una tirada piden 3) → el aviso suave «ya hay 1 de 36"… revisa si alcanza»', esSuave(conR, S340), avisoPB(conR).join(' | '));
  const con3 = await corre([it(T35, 340, 'LF'), it(PB36R, 3)], UNI);
  ok('R1 · con las 3 de 36" que pediría la regla → el aviso no sale', avisoPB(con3).length === 0, avisoPB(con3).join(' | '));
  const con2y1 = await corre([it(T35, 340, 'LF'), it(PB36R, 2), it('36"x36"x36" PULL BOX NEMA-1', 1)], UNI);
  ok('R1 · 2 NEMA-3R y 1 NEMA-1 de 36" también alcanzan → sin aviso', avisoPB(con2y1).length === 0, avisoPB(con2y1).join(' | '));
  ok('…y no cambia ningún renglón automático (solo el aviso)', igual(sinPB, conR), lista(conR));
  ok('R1 · el caso del #47 (3 de 24" y 1 de 36" NEMA-3R): las de 24" no le sirven al 3-1/2" (pide 28") → aviso suave con la de 36"', esSuave(m47, S340), avisoPB(m47).join(' | '));
  const con1 = await corre([it(T35, 340, 'LF'), it('36"x36"x36" PULL BOX NEMA-1', 1)], UNI);
  const con4 = await corre([it(T35, 340, 'LF'), it('36"x36"x36" PULL BOX NEMA-4R', 1)], UNI);
  ok('lo mismo con la de 36" NEMA-1 y con la NEMA-4R', esSuave(con1, S340) && esSuave(con4, S340), avisoPB(con1).concat(avisoPB(con4)).join(' | '));
  const corta = await corre([it(T35, 340, 'LF'), it(PB24R, 3)], UNI);
  ok('solo las de 24" (más chicas que las 28" que pide un 3-1/2") → el aviso sigue, con la de 36"',
    avisoPB(corta).length === 1 && /\(la de 36"\)$/.test(avisoPB(corta)[0]), avisoPB(corta).join(' | '));
  const dos = await corre([it(T2, 220, 'LF'), it(PB24R, 1)], PARED);
  const dosSin = await corre([it(T2, 220, 'LF')], PARED);
  const dos2 = await corre([it(T2, 220, 'LF'), it(PB24R, 2)], PARED);
  const dos150 = await corre([it(T2, 150, 'LF'), it(PB24R, 1)], PARED);
  ok('220 ft de 2" (pide 2 de 16"): sin pull box avisa; con una de 24" NEMA-3R, el suave; con dos, nada; y 150 ft con una, nada',
    avisoPB(dosSin).length === 1 && /\(la de 16"\)$/.test(avisoPB(dosSin)[0]) && esSuave(dos, /220 ft de 2" EMT sin tiradas de Planos — ya hay 1 de 24"; como una sola tirada por renglón pediría 2: revisa si alcanza$/) && avisoPB(dos2).length === 0 && avisoPB(dos150).length === 0,
    avisoPB(dosSin).concat(avisoPB(dos), avisoPB(dos2), avisoPB(dos150)).join(' | '));
  // (R1) los tres casos de la revisión: una sola caja ya no calla a todas las tallas ni cualquier largo
  const A1 = await corre([it(T35, 340, 'LF'), it(T2, 600, 'LF'), it(PB36R, 1)], UNI), aA = avisoPB(A1);
  ok('R1-A · 340 ft de 3-1/2" + 600 ft de 2" con UNA de 36": la caja es del 3-1/2" (suave) y el 2" conserva su «ponla a mano (la de 16")» → 2 avisos (antes 0)',
    aA.length === 2 && aA.some(a => S340.test(a)) && aA.some(a => /600 ft de 2" EMT .* ponla a mano \(la de 16"\)$/.test(a)), aA.join(' | '));
  const B = await corre([it(T35, 2000, 'LF'), it(PB36R, 1)], UNI);
  ok('R1-B · 2000 ft de 3-1/2" con UNA de 36" (pedirían 19) → aviso suave (antes ninguno)', esSuave(B, /2000 ft de 3-1\/2" EMT sin tiradas de Planos — ya hay 1 de 36"; como una sola tirada por renglón pediría 19: revisa si alcanza$/), avisoPB(B).join(' | '));
  const B2 = await corre([it(T35, 340, 'LF', { codigo: 'A' }), it(T35, 500, 'LF', { codigo: 'B' }), it(PB36R, 1)], UNI);
  ok('R1-B2 · dos renglones de 3-1/2" (340 y 500 ft: 3 + 4) con UNA de 36" → aviso suave, pedirían 7', esSuave(B2, /840 ft de 3-1\/2" EMT sin tiradas de Planos — ya hay 1 de 36"; como una sola tirada por renglón pediría 7: revisa si alcanza$/), avisoPB(B2).join(' | '));
  const rep1 = await corre([it(T35, 340, 'LF'), it(T2, 600, 'LF'), it(PB36R, 4)], UNI), aR = avisoPB(rep1);
  ok('R1 · reparto: 4 de 36" con 340 ft de 3-1/2" (3) y 600 ft de 2" (5) → el 3-1/2" se calla y al 2" le toca la que sobra (suave: 1 de 5)',
    aR.length === 1 && /600 ft de 2" EMT sin tiradas de Planos — ya hay 1 de 36"; como una sola tirada por renglón pediría 5: revisa si alcanza$/.test(aR[0]), aR.join(' | '));
  const rep2 = await corre([it(T35, 340, 'LF'), it(T2, 600, 'LF'), it(PB36R, 3), it(PB24R, 2), it('16"x16"x16" PULL BOX NEMA-1', 3)], UNI);
  ok('R1 · reparto: 3 de 36" para el 3-1/2", y 3 de 16" + 2 de 24" para el 2" → alcanzan, sin avisos', avisoPB(rep2).length === 0, avisoPB(rep2).join(' | '));
  const rep3 = await corre([it(T35, 340, 'LF'), it(T2, 600, 'LF'), it(PB24R, 5)], UNI), a3 = avisoPB(rep3);
  ok('R1 · reparto: 5 de 24" → cubren el 2" y el 3-1/2" (no le sirven) sigue con «ponla a mano (la de 36")»',
    a3.length === 1 && /340 ft de 3-1\/2" EMT .* ponla a mano \(la de 36"\)$/.test(a3[0]), a3.join(' | '));
  ok('R1 · y nada de esto cambia renglones: con una, con cuatro o sin pull boxes salen los mismos automáticos',
    igual(A1, rep1) && igual(A1, await corre([it(T35, 340, 'LF'), it(T2, 600, 'LF')], UNI)), lista(A1));
  const ugA = await corre([it(T35, 340, 'LF'), it("2' X 3' X 2'  CONCRETE  PULL BOX.", 1)], UNI);
  ok('una pull box de concreto de bajo tierra no calla el aviso del EMT', avisoPB(ugA).length === 1, avisoPB(ugA).join(' | '));
  const rev = await corre([it(T35, 340, 'LF'), it(PB36R, 1, 'E', { origen: 'revision-conteo' })], UNI);
  ok('una pull box aceptada en la revisión del conteo no entra a las reglas (el cinturón de P1): el aviso sigue', avisoPB(rev).length === 1, avisoPB(rev).join(' | '));

  // ── 3b · (R3) las cajas que la regla ya gastó en una talla CON tiradas de Planos no callan el aviso de otra ──
  const T15 = '1-1/2"  EMT CONDUIT', PB16 = '16"x16"x16" PULL BOX NEMA-1', CORR2 = Object.assign({ corridas: { [T2]: [250] } }, PARED);
  const P12 = /250 ft de 1-1\/2" EMT sin tiradas de Planos .* ponla a mano \(la de 12"\)$/;
  const dosTallas = extra => [it(T2, 250, 'LF', { codigo: 'A' }), it(T15, 250, 'LF', { codigo: 'B' })].concat(extra || []);
  const c0 = await corre(dosTallas(), CORR2);
  ok('R3 · referencia: 2" con tirada de Planos de 250 ft y 250 ft de 1-1/2" sin tiradas → 2 de 16" de la regla y «ponla a mano (la de 12")» para el 1-1/2"',
    q(c0, PB16) === 2 && avisoPB(c0).length === 1 && P12.test(avisoPB(c0)[0]), q(c0, PB16) + ' · ' + avisoPB(c0).join(' | '));
  const cC = await corre(dosTallas([it(PB16, 2)]), CORR2);
  ok('R3 · con las 2 de 16" ya contadas: la regla las gasta en el 2" (no pone más) y el aviso del 1-1/2" SIGUE',
    q(cC, PB16) === 0 && avisoPB(cC).length === 1 && P12.test(avisoPB(cC)[0]), q(cC, PB16) + ' · ' + avisoPB(cC).join(' | '));
  const cC3 = await corre(dosTallas([it(PB16, 3)]), CORR2);
  ok('R3 · con 3 de 16": 2 se van al 2" y la que sobra le toca al 1-1/2" (pediría 2) → aviso suave «ya hay 1 de 16"»',
    esSuave(cC3, /250 ft de 1-1\/2" EMT sin tiradas de Planos — ya hay 1 de 16"; como una sola tirada por renglón pediría 2: revisa si alcanza$/), avisoPB(cC3).join(' | '));
  const cC4 = await corre(dosTallas([it(PB16, 4)]), CORR2);
  ok('R3 · con 4 de 16" alcanzan para las dos tallas → sin aviso', avisoPB(cC4).length === 0, avisoPB(cC4).join(' | '));
  const cC12 = await corre(dosTallas([it(PB16, 2), it('12"x12"x12" PULL BOX NEMA-1', 2)]), CORR2);
  ok('R3 · las 2 de 16" para el 2" y 2 de 12" para el 1-1/2" → sin aviso', avisoPB(cC12).length === 0, avisoPB(cC12).join(' | '));

  // ── 3c · (R3) ladoPullBox lee la medida sin comillas y la que va después de «PULL BOX» ──
  for (const [nomP, conF, sinF] of [['6X6X4 PULL BOX', 8, 8], ['36X36X12 PULL BOX', 0, 8], ['PULL BOX 36"x36"x12"', 0, 8], ['PULL BOX 6"x6"x4"', 8, 8], ['12 X 12 X 6 PULL BOX NEMA-1', 0, 8]]) {
    const rF = await corre([it(T34, 60, 'LF'), it(T2, 80, 'LF'), it(nomP, 4)], PARED);
    const rS = await corre([it(T34, 60, 'LF'), it(nomP, 4)], PARED);
    ok('R3 · 4 «' + nomP + '» con feeder de 2" → ' + conF + ' conectores de 3/4"; sin feeder → ' + sinF, q(rF, CON34) === conF && q(rS, CON34) === sinF, q(rF, CON34) + ' / ' + q(rS, CON34));
  }
  const sinCom = await corre([it(T35, 340, 'LF'), it('36X36X12 PULL BOX', 1)], UNI), trasPB = await corre([it(T35, 340, 'LF'), it('PULL BOX 36"x36"x12"', 3)], UNI);
  ok('R3 · «36X36X12 PULL BOX» cuenta como una de 36" para el aviso (suave) y 3 «PULL BOX 36"x36"x12"» lo callan', esSuave(sinCom, S340) && avisoPB(trasPB).length === 0, avisoPB(sinCom).concat(avisoPB(trasPB)).join(' | '));

  // ── 4 · lo que no se toca: la regla «pullbox» con tiradas de Planos ──
  const tir = await corre([it(T35, 340, 'LF')], Object.assign({ corridas: { [T35]: [340] } }, UNI));
  ok('con la tirada de Planos (340 ft) la regla pone sus 3 pull boxes de 36" NEMA-1, sin aviso', q(tir, '36"x36"x36" PULL BOX NEMA-1') === 3 && avisoPB(tir).length === 0,
    q(tir, '36"x36"x36" PULL BOX NEMA-1') + ' · ' + avisoPB(tir).join(' | '));
  const tirR = await corre([it(T35, 340, 'LF'), it(PB36R, 1)], Object.assign({ corridas: { [T35]: [340] } }, UNI));
  ok('…y con una NEMA-3R ya contada sigue poniendo las 3 (F27 no toca cantidades: se descuenta solo la del mismo nombre)', q(tirR, '36"x36"x36" PULL BOX NEMA-1') === 3, q(tirR, '36"x36"x36" PULL BOX NEMA-1'));

  ok('sin errores de página', errs.length === 0, errs.join(' | '));
  console.log('E51 · F27: las pull boxes del feeder y los conectores chicos\n' + R.join('\n'));
  const mal = R.filter(x => x.indexOf('✗') >= 0).length;
  console.log(`\n${R.length - mal}/${R.length}`);
  await b.close(); srv.close();
  process.exit(mal ? 1 : 0);
})().catch(e => { console.error(e); process.exit(2); });
