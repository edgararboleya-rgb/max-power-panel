/* E50 · F26 (17/12/2026) — la misma pieza con otro nombre.
   Salió del ensayo de P1 con el #47 Mariners real: las reglas de consumibles solo descontaban el
   renglón con el nombre EXACTO del ítem que ponen. Planos había contado 40 acoples de compresión
   («3 1/2" EMT STEEL COMPR. COUPLING»), 24 conectores de compresión y 70 straps de strut («3-1/2"
   RIGID STRUT STRAP 304 SS»), y las reglas añadían encima 34 acoples set-screw, 2 conectores y 34
   «3-1/2" EMT UNISTRUT STRAP». Ahora lo que ya hay cuenta por CLASE de pieza (mismo tipo, mismo tubo,
   misma talla), y NO cuenta otra talla, otro tubo, otra pieza ni una de transición. Lo de la revisión
   del conteo (origen «revision-conteo») sigue fuera de las reglas.
   (Ronda 4, 17/12) Un strap de strut de rígido (RIGID/GRS/IMC) de 2-1/2" en adelante es primero de SU
   tubo: se apartan los que pide el GRS o el IMC de esa talla (con la regla del EMT grande, 10 por 100 ft)
   y solo lo que sobra descuenta los straps del EMT.
   Las cantidades del caso #47 son las de su takeoff; los precios y horas de este archivo son de prueba.
   Uso: NODE_PATH=/opt/node22/lib/node_modules node pruebas/e50.js            */
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..');
const PORT = 8944;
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
const C = (item, unidad, precio, horas_unidad) => ({ item, unidad, precio, horas_unidad, codigo: '09-COND' });
const CAT = [
  C('3-1/2"  EMT CONDUIT', 'LF', 9, 0.1), C('3 1/2"    EMT S.S. D/C COUPLING', 'E', 3, 0.1), C('3 1/2"    EMT S.S. D/C CONNECTOR', 'E', 4, 0.2),
  C('3 1/2"    EMT STEEL COMPR. COUPLING', 'E', 15, 0.5), C('3 1/2"    EMT STEEL COMPR. CONNECT.', 'E', 14, 0.5), C('3 1/2"    EMT D/C COMPR. COUPLING', 'E', 8, 0.5),
  C('3-1/2"  EMT UNISTRUT STRAP', 'E', 10, 0.1), C('3-1/2" RIGID STRUT STRAP 304 SS', 'E', 6, 0.1), C('3-1/2" EMT POWER STRAP', 'E', 1, 0.05),
  C('3 1/2"    EMT ELBOW', 'E', 20, 0.5), C('TAPCON 1/4" x 1-1/4"', 'E', 0.5, 0.01), C('1-5/8"    UNISTRUT', 'LF', 3, 0.1), C('3/4"       UNISTRUT', 'LF', 3, 0.1),
  C('3"           EMT CONDUIT', 'LF', 8, 0.1), C('3"           EMT S.S. D/C COUPLING', 'E', 4, 0.1), C('3"           EMT STEEL COMPR. COUPLING', 'E', 10, 0.4),
  C('3 1/2"  GRS CONDUIT', 'LF', 15, 0.2), C('3 1/2"  GRS COUPLING', 'E', 10, 0.1), C('3 1/2"  GRS 90 D.ELBOW', 'E', 60, 1), C('3 1/2"  LOCKNUT', 'E', 1, 0.05),
  C('3 1/2"  GROUNDING BUSHING', 'E', 15, 0.3), C('3 1/2"  LIQUIDTIGHT CONDUIT', 'LF', 15, 0.2), C('3 1/2"   LT. STRAIGHT CONNECT.', 'E', 90, 0.5), C('3 1/2" LT. ANGLE CONNECTOR', 'E', 140, 0.5),
  C('2"           EMT CONDUIT', 'LF', 4, 0.07), C('2"           EMT S.S. D/C COUPLING', 'E', 2, 0.08), C('2"           EMT S.S. D/C CONNECTOR', 'E', 2, 0.1),
  C('2"  EMT UNISTRUT STRAP', 'E', 7, 0.05), C('2"           EMT ELBOW', 'E', 11, 0.2),
  C('2"         PVC CONDUIT', 'LF', 1, 0.05), C('2"         PVC  ELBOW', 'E', 2, 0.3), C('2"         PVC COUPLING', 'E', 0.5, 0.05), C('2"         PVC CONNECTOR', 'E', 0.6, 0.1),
  C('1"         EMT CONDUIT', 'LF', 2, 0.05), C('1"           EMT S.S.D/C COUPLING', 'E', 0.5, 0.05), C('1"           EMT S.S.D/C CONNECTOR', 'E', 0.5, 0.08),
  C('1"           EMT STRAP 1 HOLE STRAP', 'E', 0.2, 0.03),
  C('1/2"       EMT CONDUIT', 'LF', 0.6, 0.03), C('1/2"       EMT S.S. D/C COUPLING', 'E', 0.4, 0.04), C('1/2"       EMT POWER STRAP', 'E', 0.6, 0.04),
  C('1/2"      EMT STRAP 1 HOLE STRAP', 'E', 0.15, 0.02),
  C('1/2"      FLEX. METAL CONDUIT', 'LF', 1, 0.03), C('1/2"      FLEX. METAL ST. CONNECT.', 'E', 1, 0.08), C('1/2"      FLEX. METAL ANG.CONNECT.', 'E', 1.5, 0.08),
  C('3/4"       EMT CONDUIT', 'LF', 1, 0.04), C('3/4"       EMT S.S. D/C COUPLING', 'E', 0.4, 0.05), C('3/4"       EMT S.S. D/C CONNECTOR', 'E', 1.5, 0.07),
  C('JB 1900 BOX', 'E', 1, 0.25), C('4"X4" BLANK COVER', 'E', 0.8, 0.07), C('36"x36"x36" PULL BOX NEMA-1', 'E', 600, 3)
];
const precioDe = nom => CAT.find(c => c.item.replace(/\s+/g, ' ') === nom.replace(/\s+/g, ' '));
const it = (item, cantidad, unidad, extra) => Object.assign({ item, cantidad, unidad: unidad || 'E', precio: 0, horas: 0, deEnsamble: '', sinLineales: false, origen: 'takeoff' }, extra || {});
const T35 = '3-1/2"  EMT CONDUIT', T3 = '3"           EMT CONDUIT', T2 = '2"           EMT CONDUIT', T1 = '1"         EMT CONDUIT', T12 = '1/2"       EMT CONDUIT';
const CPL35 = '3 1/2" EMT S.S. D/C COUPLING', CON35 = '3 1/2" EMT S.S. D/C CONNECTOR', US35 = '3-1/2" EMT UNISTRUT STRAP', TAP = 'TAPCON 1/4" x 1-1/4"';
const UNI = { soporte: 'unistrut', pct_rack: 0 };

(async () => {
  await new Promise(r => srv.listen(PORT, r));
  const b = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium' });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 900 }, serviceWorkers: 'block' });
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(String(e).slice(0, 160)));
  await p.goto(`http://localhost:${PORT}/index.html`); await p.waitForTimeout(500);
  await p.evaluate(c => window.MXP_PRUEBA.e0.datos({ catalogo: c }), CAT);
  const corre = (base, est, cfg) => p.evaluate(([base, est, cfg]) => {
    const r = window.MXP_PRUEBA.e0.consumibles(base, est, cfg);
    return { avisos: r.avisos || [], cubiertos: r.cubiertos || {},
      autos: r.autos.map(a => ({ item: a.item.replace(/\s+/g, ' ').trim(), q: a.cantidad, motivo: a.auto, precio: a.precio, horas: a.horas })) };
  }, [base, est, cfg || {}]);
  const norm = s => s.replace(/\s+/g, ' ').trim();
  const busca = (r, frag) => r.autos.find(x => x.item === norm(frag));
  const q = (r, frag) => { const a = busca(r, frag); return a ? a.q : 0; };
  const mot = (r, frag) => { const a = busca(r, frag); return a ? a.motivo : ''; };

  // ── 1 · nombres distintos de la misma pieza y la misma talla: descuentan ──
  const sola = await corre([it(T35, 340, 'LF')], UNI);
  ok('referencia: 340 ft de 3-1/2" EMT sin nada contado → 34 acoples, 2 conectores y 34 unistrut straps', q(sola, CPL35) === 34 && q(sola, CON35) === 2 && q(sola, US35) === 34,
    [q(sola, CPL35), q(sola, CON35), q(sola, US35)].join(' / '));
  const compr = await corre([it(T35, 340, 'LF'), it('3 1/2"    EMT STEEL COMPR. COUPLING', 40), it('3 1/2"    EMT STEEL COMPR. CONNECT.', 24)], UNI);
  ok('40 acoples de compresión de 3-1/2" contados → ningún acople set-screw más (antes 34)', q(compr, CPL35) === 0 && compr.cubiertos.coupling === 34, q(compr, CPL35) + ' · cubiertos ' + compr.cubiertos.coupling);
  ok('24 conectores de compresión de 3-1/2" → ningún conector más (antes 2)', q(compr, CON35) === 0 && compr.cubiertos.conector === 2, q(compr, CON35) + ' · cubiertos ' + compr.cubiertos.conector);
  const parte = await corre([it(T35, 340, 'LF'), it('3 1/2"    EMT D/C COMPR. COUPLING', 10)], UNI);
  ok('solo 10 de compresión (fundición) → la regla pone los 24 que faltan, y lo dice', q(parte, CPL35) === 24 && /ya venían 10/.test(mot(parte, CPL35)), q(parte, CPL35) + ' · ' + mot(parte, CPL35));
  const strut = await corre([it(T35, 340, 'LF'), it('3-1/2" RIGID STRUT STRAP 304 SS', 70)], UNI);
  ok('70 straps de strut de 3-1/2" (de rígido, mismo diámetro que el EMT) → ningún unistrut strap más (antes 34)', q(strut, US35) === 0 && strut.cubiertos.ustrapG === 34, q(strut, US35));
  ok('…y cada strap que HAY es un apoyo (F4): 70 apoyos → 140 tapcons y 70 ft de canal deep', q(strut, TAP) === 140 && q(strut, '1-5/8" UNISTRUT') === 70, q(strut, TAP) + ' / ' + q(strut, '1-5/8" UNISTRUT'));
  const sinMat = await corre([it(T2, 100, 'LF'), it('2" STRUT STRAP', 10)], UNI);
  ok('un «2" STRUT STRAP» sin decir de qué tubo cuenta como el del EMT de 2" (como lo busca la regla)', q(sinMat, '2" EMT UNISTRUT STRAP') === 0, q(sinMat, '2" EMT UNISTRUT STRAP'));
  const starp = await corre([it(T1, 462, 'LF'), it('1"          EMT STRAP 1 HOLE STARP', 88)], { soporte: 'pared' });
  ok('one-hole con la errata «STARP» (el #38 NCH): 88 de 1" → ningún one-hole más (antes 47), y sus 176 tapcons', q(starp, '1" EMT STRAP 1 HOLE STRAP') === 0 && q(starp, TAP) === 176,
    q(starp, '1" EMT STRAP 1 HOLE STRAP') + ' / ' + q(starp, TAP));
  const dosH = await corre([it(T12, 100, 'LF'), it('1/2" EMT 2 HOLE STRAP', 10)], { soporte: 'power' });
  ok('con soporte power: 10 «1/2" EMT 2 HOLE STRAP» → ningún power strap más', q(dosH, '1/2" EMT POWER STRAP') === 0, q(dosH, '1/2" EMT POWER STRAP'));
  const codo = await corre([it(T2, 150, 'LF'), it('2" EMT 90 DEGREE ELBOW', 2)], UNI);
  ok('2 «2" EMT 90 DEGREE ELBOW» → ningún codo más del EMT grande', q(codo, '2" EMT ELBOW') === 0, q(codo, '2" EMT ELBOW'));
  const flex = await corre([it('1/2"      FLEX. METAL CONDUIT', 30, 'LF'), it('1/2" FLEX STRAIGHT SQUEEZE CONNECTOR', 5)], { soporte: 'pared' });
  ok('5 conectores rectos de flex con otro nombre → ningún recto más; los 5 de ángulo siguen', q(flex, '1/2" FLEX. METAL ST. CONNECT.') === 0 && q(flex, '1/2" FLEX. METAL ANG.CONNECT.') === 5,
    q(flex, '1/2" FLEX. METAL ST. CONNECT.') + ' / ' + q(flex, '1/2" FLEX. METAL ANG.CONNECT.'));
  const GRS = '3 1/2"  GRS CONDUIT';
  const grs = await corre([it(GRS, 100, 'LF'), it('3-1/2" STEEL LOCK NUT', 4), it('3-1/2" INSULATED GROUNDING BUSHING', 2), it('3-1/2" RIGID 90 ELBOW', 3)], { soporte: 'pared', corridas: { [GRS]: [100] } });
  ok('GRS por tirada: locknuts, grounding bushings y 90s contados con otro nombre → ninguno más', q(grs, '3 1/2" LOCKNUT') === 0 && q(grs, '3 1/2" GROUNDING BUSHING') === 0 && q(grs, '3 1/2" GRS 90 D.ELBOW') === 0,
    [q(grs, '3 1/2" LOCKNUT'), q(grs, '3 1/2" GROUNDING BUSHING'), q(grs, '3 1/2" GRS 90 D.ELBOW')].join(' / '));
  const PVC = '2"         PVC CONDUIT';
  const pvc = await corre([it(PVC, 100, 'LF'), it('2" PVC MALE ADAPTER', 2), it('2" PVC 90 ELBOW SCH 80', 3)], { soporte: 'pared', corridas: { [PVC]: [100] } });
  ok('PVC por tirada: 2 male adapters y 3 90s con otro nombre → ninguno más, y los couplings van con esos 3 90s (6)', q(pvc, '2" PVC CONNECTOR') === 0 && q(pvc, '2" PVC ELBOW') === 0 && q(pvc, '2" PVC COUPLING') === 6,
    [q(pvc, '2" PVC CONNECTOR'), q(pvc, '2" PVC ELBOW'), q(pvc, '2" PVC COUPLING')].join(' / '));

  // ── 2 · otra talla, otro tubo, otra pieza o de transición: NO descuentan ──
  const otraT = await corre([it(T35, 340, 'LF'), it('3"           EMT STEEL COMPR. COUPLING', 40)], UNI);
  ok('40 acoples de compresión de 3" no tapan los de 3-1/2" (34)', q(otraT, CPL35) === 34, q(otraT, CPL35));
  const grsCpl = await corre([it(T35, 340, 'LF'), it('3 1/2"  GRS COUPLING', 40)], UNI);
  ok('40 acoples GRS de 3-1/2" no son de EMT (34)', q(grsCpl, CPL35) === 34, q(grsCpl, CPL35));
  const emtEnGrs = await corre([it(GRS, 240, 'LF'), it('3 1/2"    EMT STEEL COMPR. COUPLING', 40)], UNI);
  ok('…ni al revés: los acoples de EMT no tapan los 24 del GRS', q(emtEnGrs, '3 1/2" GRS COUPLING') === 24, q(emtEnGrs, '3 1/2" GRS COUPLING'));
  const trans = await corre([it(T35, 340, 'LF'), it('3-1/2" EMT TO GRS COUPLING', 10), it('3-1/2" EMT TO FLEX COUPLING', 10), it('3-1/2" EMT EXPANSION COUPLING', 10)], UNI);
  ok('las de transición o de expansión no son acoples de EMT (34)', q(trans, CPL35) === 34, q(trans, CPL35));
  const pared = await corre([it(T35, 340, 'LF'), it('3-1/2" EMT POWER STRAP', 50), it('3-1/2" EMT STRAP 1 HOLE', 50)], UNI);
  ok('straps de pared (power o one-hole) no son de strut (34 unistrut straps)', q(pared, US35) === 34, q(pared, US35));
  const rig2 = await corre([it(T2, 100, 'LF'), it('2" RIGID STRUT STRAP', 10)], UNI);
  ok('un strap de strut de rígido de 2" no sirve al EMT de 2" (otro diámetro): 10 unistrut straps', q(rig2, '2" EMT UNISTRUT STRAP') === 10, q(rig2, '2" EMT UNISTRUT STRAP'));
  const ang = await corre([it(T35, 340, 'LF'), it('3-1/2" EMT 90 CONNECTOR', 24)], UNI);
  ok('conectores de 90° no cuentan como los rectos (2)', q(ang, CON35) === 2, q(ang, CON35));
  const c45 = await corre([it(T2, 150, 'LF'), it('2" EMT 45 ELBOW', 2)], UNI);
  ok('un codo de 45 no es un 90 (2 codos)', q(c45, '2" EMT ELBOW') === 2, q(c45, '2" EMT ELBOW'));
  const pared1 = await corre([it(T12, 100, 'LF'), it('1/2" EMT 2 HOLE STRAP', 10)], { soporte: 'pared' });
  ok('con soporte de pared, los power straps (2 huecos) no tapan los one-hole (10)', q(pared1, '1/2" EMT STRAP 1 HOLE STRAP') === 10, q(pared1, '1/2" EMT STRAP 1 HOLE STRAP'));
  const fem = await corre([it(PVC, 100, 'LF'), it('2" PVC FEMALE ADAPTER', 2)], { soporte: 'pared', corridas: { [PVC]: [100] } });
  ok('un female adapter no es el male adapter del PVC (2)', q(fem, '2" PVC CONNECTOR') === 2, q(fem, '2" PVC CONNECTOR'));
  const aisl = await corre([it(GRS, 100, 'LF'), it('3-1/2" ISOLATING BUSHING', 2)], { soporte: 'pared', corridas: { [GRS]: [100] } });
  ok('un bushing aislante no es de tierra (2 grounding bushings)', q(aisl, '3 1/2" GROUNDING BUSHING') === 2, q(aisl, '3 1/2" GROUNDING BUSHING'));
  const flexA = await corre([it('1/2"      FLEX. METAL CONDUIT', 30, 'LF'), it('1/2" FLEX 90 CONNECTOR', 5)], { soporte: 'pared' });
  ok('un conector de flex de ángulo no tapa los rectos (5 rectos, 0 de ángulo)', q(flexA, '1/2" FLEX. METAL ST. CONNECT.') === 5 && q(flexA, '1/2" FLEX. METAL ANG.CONNECT.') === 0,
    q(flexA, '1/2" FLEX. METAL ST. CONNECT.') + ' / ' + q(flexA, '1/2" FLEX. METAL ANG.CONNECT.'));

  // ── 2b · (ronda 4, 17/12) los straps de strut del rígido: primero son de SU tubo ──
  // El motor no tiene regla de straps del GRS ni del IMC: aparta los de la regla del EMT grande (10 por 100 ft).
  const RS = '3-1/2" RIGID STRUT STRAP 304 SS';
  const rigSolo = await corre([it(T35, 200, 'LF'), it(GRS, 200, 'LF'), it(RS, 20)], UNI);
  ok('rígido que solo cubre su tubo: 200 ft de GRS + 20 straps de rígido → los 20 son del GRS, y el EMT (200 ft) lleva sus 20 unistrut straps',
    q(rigSolo, US35) === 20 && !rigSolo.cubiertos.ustrapG && /20 strap\(s\) de strut del rígido de esta talla son de su tubo/.test(mot(rigSolo, US35)),
    q(rigSolo, US35) + ' · ' + mot(rigSolo, US35));
  const sinRig = await corre([it(T35, 200, 'LF'), it(GRS, 200, 'LF')], UNI);
  /* (ronda 5, R4-V2) los 20 del GRS sostienen su tubo, pero cada uno es un apoyo con su canal y sus tapcons (F4):
     40 straps de strut en la obra → 40 apoyos, 80 tapcons y 40 ft de canal (antes contaban solo si al EMT le sobraban) */
  ok('…los straps del EMT, igual que sin esos straps contados (20); y los apoyos son los 40 straps de strut de la obra: 80 tapcons y 40 ft de canal',
    q(sinRig, US35) === 20 && q(sinRig, TAP) === 40 && q(rigSolo, TAP) === 80 && q(rigSolo, '1-5/8" UNISTRUT') === 40,
    q(sinRig, US35) + ' · tapcons ' + q(rigSolo, TAP) + ' / ' + q(sinRig, TAP) + ' · canal ' + q(rigSolo, '1-5/8" UNISTRUT'));
  const rigSobra = await corre([it(T35, 200, 'LF'), it(GRS, 200, 'LF'), it(RS, 30)], UNI);
  ok('rígido que sobra: 30 straps de rígido con 200 ft de GRS → 20 del GRS y los 10 que sobran descuentan: el EMT lleva 10 (no 20, ni 0)',
    q(rigSobra, US35) === 10 && rigSobra.cubiertos.ustrapG === 10 && /ya venían 10/.test(mot(rigSobra, US35)), q(rigSobra, US35) + ' · ' + mot(rigSobra, US35));
  const rigA2 = await corre([it(T35, 340, 'LF'), it(GRS, 240, 'LF'), it(RS, 24)], UNI);
  ok('el #47 si los straps de rígido fueran solo los del GRS (24 para 240 ft): el EMT de 340 ft lleva sus 34 (antes del arreglo, 10)', q(rigA2, US35) === 34, q(rigA2, US35));
  ok('…y los apoyos son los 58 straps de strut de la obra (24 del GRS + 34 del EMT): 116 tapcons y 58 ft de canal',
    q(rigA2, TAP) === 116 && q(rigA2, '1-5/8" UNISTRUT') === 58, q(rigA2, TAP) + ' · canal ' + q(rigA2, '1-5/8" UNISTRUT'));
  const rigA2b = await corre([it(T35, 340, 'LF'), it(GRS, 240, 'LF'), it(RS, 30)], UNI);
  ok('30 straps de rígido (sobran 6): el EMT lleva 28 y los apoyos son 58 (116 tapcons, 58 ft de canal)',
    q(rigA2b, US35) === 28 && q(rigA2b, TAP) === 116 && q(rigA2b, '1-5/8" UNISTRUT') === 58,
    q(rigA2b, US35) + ' · tapcons ' + q(rigA2b, TAP) + ' · canal ' + q(rigA2b, '1-5/8" UNISTRUT'));
  const imc = await corre([it(T35, 100, 'LF'), it('3 1/2" IMC CONDUIT', 100, 'LF'), it('3-1/2" IMC STRUT STRAP', 10)], UNI);
  ok('lo mismo con IMC: 100 ft de IMC + 10 straps de IMC → son del IMC, y el EMT (100 ft) lleva sus 10', q(imc, US35) === 10, q(imc, US35));
  const emtRot = await corre([it(T35, 200, 'LF'), it(GRS, 200, 'LF'), it('3-1/2" EMT STRUT STRAP', 20)], UNI);
  ok('un strap de strut que dice EMT no se aparta para el GRS: 20 contados → ningún unistrut strap más', q(emtRot, US35) === 0 && emtRot.cubiertos.ustrapG === 20, q(emtRot, US35));
  const rigSinTubo = await corre([it(T35, 200, 'LF'), it(RS, 20)], UNI);
  ok('sin GRS ni IMC de esa talla no hay nada que apartar: 20 straps de rígido tapan los 20 del EMT', q(rigSinTubo, US35) === 0 && rigSinTubo.cubiertos.ustrapG === 20, q(rigSinTubo, US35));
  const rigOtraT = await corre([it(T35, 200, 'LF'), it('3"           EMT CONDUIT', 100, 'LF'), it('3" GRS CONDUIT', 300, 'LF'), it(RS, 20)], UNI);
  ok('el GRS de otra talla (3") no aparta los straps de rígido de 3-1/2": tapan los 20 del EMT de 3-1/2"', q(rigOtraT, US35) === 0, q(rigOtraT, US35));

  // ── 3 · lo de la revisión del conteo sigue fuera de las reglas (paraReglas) ──
  const rev = await corre([it(T35, 340, 'LF'), it('3 1/2"    EMT STEEL COMPR. COUPLING', 40, 'E', { origen: 'revision-conteo' }),
    it('3-1/2" RIGID STRUT STRAP 304 SS', 70, 'E', { origen: 'revision-conteo' })], UNI);
  ok('acoples y straps con otro nombre que llegan por «revision-conteo» no mueven las reglas (34 y 34, 68 tapcons)', q(rev, CPL35) === 34 && q(rev, US35) === 34 && q(rev, TAP) === 68,
    [q(rev, CPL35), q(rev, US35), q(rev, TAP)].join(' / '));

  // ── 4 · el #47 Mariners: sus renglones de tubo y fittings (cantidades del takeoff) ──
  const M47 = [it(T35, 340, 'LF'), it(GRS, 240, 'LF'), it('3 1/2"  LIQUIDTIGHT CONDUIT', 40, 'LF'), it('3 1/2"   LT. STRAIGHT CONNECT.', 8),
    it('3 1/2"    EMT STEEL COMPR. CONNECT.', 24), it('3 1/2"    EMT STEEL COMPR. COUPLING', 40), it('3 1/2"    EMT ELBOW', 14), it('3 1/2"  GRS 90 D.ELBOW', 12),
    it('3 1/2"  GRS COUPLING', 12), it('3 1/2"    LB  IRON FITTING', 6), it('3 1/2"  GROUNDING BUSHING', 20), it('24"x24"x24" PULL BOX NEMA-3R', 3),
    it('1-5/8"    UNISTRUT', 150, 'LF'), it('3-1/2" RIGID STRUT STRAP 304 SS', 70), it('36"x36"x36" PULL BOX NEMA-3R', 1),
    it('3/4"       EMT CONDUIT', 60, 'LF'), it('4"x 4" BELL BOX-BOX', 2), it('4"x 4" BELL BOX-BLANK COVER', 2)];
  const m47 = await corre(M47, UNI);
  ok('#47: ningún acople, conector ni unistrut strap de 3-1/2" de EMT (antes 34, 2 y 34)', q(m47, CPL35) === 0 && q(m47, CON35) === 0 && q(m47, US35) === 0,
    [q(m47, CPL35), q(m47, CON35), q(m47, US35)].join(' / '));
  // (ronda 4) de los 70 straps de rígido, 24 son de los 240 ft de GRS; los 46 que sobran tapan los 34 del EMT
  ok('#47: con los straps del propio rígido apartados (24 de 70), los 46 que sobran siguen tapando los 34 del EMT', q(m47, US35) === 0 && m47.cubiertos.ustrapG === 34,
    q(m47, US35) + ' · cubiertos ' + m47.cubiertos.ustrapG);
  ok('#47: los tapcons van con los 70 straps que hay (140; antes 68) y el canal deep sale de los 150 ft contados', q(m47, TAP) === 140 && q(m47, '1-5/8" UNISTRUT') === 0,
    q(m47, TAP) + ' / ' + q(m47, '1-5/8" UNISTRUT'));
  ok('#47: lo demás igual — 12 acoples GRS, 7 conectores LT de ángulo, 0 codos de EMT, y lo del 3/4" (6 acoples, 4 conectores —F27: los de sus 2 bell boxes; las 4 pull boxes del feeder ya no cuentan, antes 12—, 1 JB y 1 tapa)',
    q(m47, '3 1/2" GRS COUPLING') === 12 && q(m47, '3 1/2" LT. ANGLE CONNECTOR') === 7 && q(m47, '3 1/2" EMT ELBOW') === 0 && q(m47, '3 1/2" LT. STRAIGHT CONNECT.') === 0
      && q(m47, '3/4" EMT S.S. D/C COUPLING') === 6 && q(m47, '3/4" EMT S.S. D/C CONNECTOR') === 4 && q(m47, 'JB 1900 BOX') === 1 && q(m47, '4"X4" BLANK COVER') === 1,
    m47.autos.map(a => a.item + ' ' + a.q).join(' | '));
  const dinero = r => Math.round(r.autos.reduce((s, a) => s + a.q * a.precio, 0) * 100) / 100;
  const horas = r => Math.round(r.autos.reduce((s, a) => s + a.q * a.horas, 0) * 1000) / 1000;
  // sin los renglones con otro nombre, los automáticos son los de antes del arreglo (no tapaban nada)
  const m47sin = await corre(M47.filter(x => !/COMPR|STRUT STRAP/.test(x.item)), UNI);
  const cambio = (campo) => 34 * precioDe(CPL35)[campo] + 2 * precioDe(CON35)[campo] + 34 * precioDe(US35)[campo] - 72 * precioDe(TAP)[campo];
  ok('#47: el material de los automáticos baja lo de 34 acoples, 2 conectores y 34 straps, y sube lo de 72 tapcons',
    Math.abs((dinero(m47sin) - dinero(m47)) - cambio('precio')) < 0.01, dinero(m47sin) + ' → ' + dinero(m47));
  ok('#47: y las horas igual', Math.abs((horas(m47sin) - horas(m47)) - cambio('horas_unidad')) < 0.001, horas(m47sin) + ' → ' + horas(m47));
  ok('cero errores de página', errs.length === 0, errs.join(' | '));

  await b.close(); srv.close();
  console.log('E50 · F26: la misma pieza con otro nombre'); console.log(R.join('\n'));
  const mal = R.filter(l => l.startsWith('  ✗')).length;
  console.log(mal ? `FALLA (${mal})` : `TODO BIEN (${R.length})`);
  process.exit(mal ? 1 : 0);
})();
