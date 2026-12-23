// ============================================================
// Max Power — Calculadoras de obra (O-H19)
// Cuatro cuentas que se hacen en la obra, SIN dinero, para el equipo y para el dueño:
//   1) caída de tensión            (NEC Cap. 9 Tablas 8 y 9, 210.19(A) y 215.2(A) notas informativas)
//   2) carga de una vivienda       (NEC 220.82, método opcional; servicio 230.79(C))
//   3) cables que caben en un tubo (NEC Cap. 9 Tabla 1, Tabla 4 y Tabla 5; Anexo C)
//   4) cables que caben en una caja (NEC 314.16)
// Base: NEC 2020 / 2023 (Florida: FBC 8ª edición = NEC 2020; la 9ª trae el NEC 2023). Las cuatro cuentas dan
// lo mismo con los dos.
// No lee ni escribe nada en la base: todo se calcula en el teléfono, también sin señal.
// Las cuentas (arriba) no tocan la pantalla y las prueba pruebas/calculadoras.mjs con ejemplos
// hechos a mano. La pantalla (abajo) trae sus dos idiomas dentro: su caja va marcada
// data-no-i18n para que el traductor de js/i18n.js no la toque.
// ============================================================
(function (raiz) {
  "use strict";

  // ---------- Tablas del NEC ----------
  // Calibres, del más fino al más grueso
  const CALIBRES = ["14", "12", "10", "8", "6", "4", "3", "2", "1", "1/0", "2/0", "3/0", "4/0",
    "250", "300", "350", "400", "500", "600", "750", "1000"];
  const nombreCalibre = c => (/^\d{3,4}$/.test(c) ? c + " kcmil" : "#" + c);

  // Capítulo 9, Tabla 8: resistencia en corriente directa a 75 °C, ohmios por 1,000 pies.
  // Cobre sin recubrir y aluminio, trenzado (el aluminio empieza en #12).
  const R_TABLA8 = {
    cu: { "14": 3.14, "12": 1.98, "10": 1.24, "8": 0.778, "6": 0.491, "4": 0.308, "3": 0.245, "2": 0.194, "1": 0.154,
      "1/0": 0.122, "2/0": 0.0967, "3/0": 0.0766, "4/0": 0.0608, "250": 0.0515, "300": 0.0429, "350": 0.0367,
      "400": 0.0321, "500": 0.0258, "600": 0.0214, "750": 0.0171, "1000": 0.0129 },
    al: { "12": 3.25, "10": 2.04, "8": 1.28, "6": 0.808, "4": 0.508, "3": 0.403, "2": 0.319, "1": 0.253,
      "1/0": 0.201, "2/0": 0.159, "3/0": 0.126, "4/0": 0.100, "250": 0.0847, "300": 0.0707, "350": 0.0605,
      "400": 0.0529, "500": 0.0424, "600": 0.0353, "750": 0.0282, "1000": 0.0212 }
  };
  // Capítulo 9, Tabla 9: corriente ALTERNA (60 Hz, 75 °C, tres cables en un tubo), ohmios al neutro por 1,000 pies,
  // columna de tubo de ACERO (la peor de las tres). x = reactancia, r = resistencia en alterna y
  // z = impedancia efectiva con factor de potencia 0.85 (z = r × 0.85 + x × 0.527).
  // En un cable grueso la reactancia pesa: un 500 kcmil de cobre pierde casi el doble de lo que dice la Tabla 8.
  const Z_TABLA9 = {
    x: { "14": 0.073, "12": 0.068, "10": 0.063, "8": 0.065, "6": 0.064, "4": 0.060, "3": 0.059, "2": 0.057, "1": 0.057,
      "1/0": 0.055, "2/0": 0.054, "3/0": 0.052, "4/0": 0.051, "250": 0.052, "300": 0.051, "350": 0.050,
      "400": 0.049, "500": 0.048, "600": 0.048, "750": 0.048, "1000": 0.046 },
    cu: {
      r: { "14": 3.1, "12": 2.0, "10": 1.2, "8": 0.78, "6": 0.49, "4": 0.31, "3": 0.25, "2": 0.20, "1": 0.16,
        "1/0": 0.12, "2/0": 0.10, "3/0": 0.079, "4/0": 0.063, "250": 0.054, "300": 0.045, "350": 0.039,
        "400": 0.035, "500": 0.029, "600": 0.025, "750": 0.021, "1000": 0.018 },
      z: { "14": 2.7, "12": 1.7, "10": 1.1, "8": 0.70, "6": 0.45, "4": 0.30, "3": 0.24, "2": 0.20, "1": 0.16,
        "1/0": 0.13, "2/0": 0.11, "3/0": 0.094, "4/0": 0.080, "250": 0.073, "300": 0.065, "350": 0.060,
        "400": 0.056, "500": 0.050, "600": 0.047, "750": 0.043, "1000": 0.040 } },
    al: {
      r: { "12": 3.2, "10": 2.0, "8": 1.3, "6": 0.81, "4": 0.51, "3": 0.40, "2": 0.32, "1": 0.25,
        "1/0": 0.20, "2/0": 0.16, "3/0": 0.13, "4/0": 0.10, "250": 0.086, "300": 0.072, "350": 0.063,
        "400": 0.055, "500": 0.045, "600": 0.038, "750": 0.031, "1000": 0.025 },
      z: { "12": 2.8, "10": 1.8, "8": 1.1, "6": 0.72, "4": 0.46, "3": 0.37, "2": 0.30, "1": 0.25,
        "1/0": 0.20, "2/0": 0.16, "3/0": 0.14, "4/0": 0.11, "250": 0.10, "300": 0.088, "350": 0.080,
        "400": 0.073, "500": 0.064, "600": 0.058, "750": 0.052, "1000": 0.046 } }
  };
  // Tabla 310.16, columna de 75 °C (hasta tres cables con corriente, 30 °C de ambiente)
  const AMP_75 = {
    cu: { "14": 20, "12": 25, "10": 35, "8": 50, "6": 65, "4": 85, "3": 100, "2": 115, "1": 130, "1/0": 150, "2/0": 175,
      "3/0": 200, "4/0": 230, "250": 255, "300": 285, "350": 310, "400": 335, "500": 380, "600": 420, "750": 475, "1000": 545 },
    al: { "12": 20, "10": 30, "8": 40, "6": 50, "4": 65, "3": 75, "2": 90, "1": 100, "1/0": 120, "2/0": 135,
      "3/0": 155, "4/0": 180, "250": 205, "300": 230, "350": 250, "400": 270, "500": 310, "600": 340, "750": 385, "1000": 445 }
  };
  // 240.4(D): el tope del breaker en los cables chicos
  const TOPE_240_4D = { cu: { "14": 15, "12": 20, "10": 30 }, al: { "12": 15, "10": 25 } };

  // Capítulo 9, Tabla 4: área interior total del tubo, en pulgadas cuadradas
  const TUBOS = {
    emt: { "1/2": 0.304, "3/4": 0.533, "1": 0.864, "1-1/4": 1.496, "1-1/2": 2.036, "2": 3.356,
      "2-1/2": 5.858, "3": 8.846, "3-1/2": 11.545, "4": 14.753 },
    pvc40: { "1/2": 0.285, "3/4": 0.508, "1": 0.832, "1-1/4": 1.453, "1-1/2": 1.986, "2": 3.291,
      "2-1/2": 4.695, "3": 7.268, "3-1/2": 9.737, "4": 12.554, "5": 19.761, "6": 28.567 }
  };
  // Las medidas en su orden, de la más chica a la más grande (un objeto de JavaScript pondría «1» antes que «1/2»)
  const MEDIDAS = {
    emt: ["1/2", "3/4", "1", "1-1/4", "1-1/2", "2", "2-1/2", "3", "3-1/2", "4"],
    pvc40: ["1/2", "3/4", "1", "1-1/4", "1-1/2", "2", "2-1/2", "3", "3-1/2", "4", "5", "6"]
  };
  // Capítulo 9, Tabla 5: área de un cable THHN / THWN / THWN-2 con su forro, en pulgadas cuadradas
  const AREA_THHN = { "14": 0.0097, "12": 0.0133, "10": 0.0211, "8": 0.0366, "6": 0.0507, "4": 0.0824, "3": 0.0973,
    "2": 0.1158, "1": 0.1562, "1/0": 0.1855, "2/0": 0.2223, "3/0": 0.2679, "4/0": 0.3237, "250": 0.3970,
    "300": 0.4608, "350": 0.5242, "400": 0.5863, "500": 0.7073, "600": 0.8676, "750": 1.0496, "1000": 1.3478 };

  // Tabla 314.16(B): pulgadas cúbicas que ocupa cada cable en una caja
  const VOL_CABLE = { "14": 2.0, "12": 2.25, "10": 2.5, "8": 3.0, "6": 5.0 };
  const CAL_CAJA = ["14", "12", "10", "8", "6"];
  // Tabla 314.16(A): cajas de metal de medida estándar, con su volumen en pulgadas cúbicas.
  // En orden: por tipo y, dentro del tipo, de la menos honda a la más honda.
  const CAJAS = [
    { id: "oct-1.5", es: "4\" octagonal × 1-1/2\"", en: "4\" octagon × 1-1/2\"", v: 15.5 },
    { id: "oct-2.125", es: "4\" octagonal × 2-1/8\"", en: "4\" octagon × 2-1/8\"", v: 21.5 },
    { id: "4sq-1.25", es: "4\" cuadrada × 1-1/4\"", en: "4\" square × 1-1/4\"", v: 18.0 },
    { id: "4sq-1.5", es: "4\" cuadrada × 1-1/2\"", en: "4\" square × 1-1/2\"", v: 21.0 },
    { id: "4sq-2.125", es: "4\" cuadrada × 2-1/8\"", en: "4\" square × 2-1/8\"", v: 30.3 },
    { id: "411sq-1.5", es: "4-11/16\" cuadrada × 1-1/2\"", en: "4-11/16\" square × 1-1/2\"", v: 29.5 },
    { id: "411sq-2.125", es: "4-11/16\" cuadrada × 2-1/8\"", en: "4-11/16\" square × 2-1/8\"", v: 42.0 },
    { id: "dev-2", es: "De dispositivo 3 × 2 × 2\"", en: "Device box 3 × 2 × 2\"", v: 10.0 },
    { id: "dev-2.5", es: "De dispositivo 3 × 2 × 2-1/2\"", en: "Device box 3 × 2 × 2-1/2\"", v: 12.5 },
    { id: "dev-2.75", es: "De dispositivo 3 × 2 × 2-3/4\"", en: "Device box 3 × 2 × 2-3/4\"", v: 14.0 },
    { id: "dev-3.5", es: "De dispositivo 3 × 2 × 3-1/2\"", en: "Device box 3 × 2 × 3-1/2\"", v: 18.0 },
    { id: "handy-1.875", es: "Handy box 4 × 2-1/8 × 1-7/8\"", en: "Handy box 4 × 2-1/8 × 1-7/8\"", v: 13.0 },
    { id: "handy-2.125", es: "Handy box 4 × 2-1/8 × 2-1/8\"", en: "Handy box 4 × 2-1/8 × 2-1/8\"", v: 14.5 }
  ];
  // Tamaños de servicio que se instalan (el mínimo de una casa es 100 A: 230.79(C))
  const SERVICIOS = [100, 125, 150, 200, 225, 300, 400];

  const num = v => { const n = typeof v === "number" ? v : parseFloat(String(v == null ? "" : v).replace(/,/g, "")); return isFinite(n) && n > 0 ? n : 0; };
  const redondear = (n, d) => { const f = Math.pow(10, d); return Math.round((n + Number.EPSILON) * f) / f; };

  // ---------- 1) Caída de tensión ----------
  // Monofásico: caída = 2 × largo × R × amperios ÷ 1,000. Trifásico: 1.732 en vez de 2.
  // El largo es de IDA (del breaker a la carga), en pies.
  // R es LA MAYOR de dos: la resistencia de la Tabla 8 (corriente directa) y la impedancia efectiva de la
  // Tabla 9 (corriente alterna, factor de potencia 0.85, tubo de acero). En los cables finos manda la
  // Tabla 8 y en los gruesos la Tabla 9 (cobre: #2 y de 1 en adelante. aluminio: de 2/0 en adelante).
  // Así la cuenta nunca se queda corta.
  function ohmios(material, calibre) {
    const r8 = (R_TABLA8[material] || {})[calibre];
    if (!r8) return null;
    const z9 = ((Z_TABLA9[material] || {}).z || {})[calibre] || 0;
    return z9 > r8 ? { r: z9, tabla: 9, r8, z9 } : { r: r8, tabla: 8, r8, z9 };
  }
  function ampacidad(material, calibre) {
    const a = (AMP_75[material] || {})[calibre];
    if (!a) return 0;
    const tope = (TOPE_240_4D[material] || {})[calibre];
    return tope ? Math.min(a, tope) : a;
  }
  function caida(d) {
    const material = d.material === "al" ? "al" : "cu";
    const fases = Number(d.fases) === 3 ? 3 : 1;
    const voltios = num(d.voltios), amperios = num(d.amperios), pies = num(d.pies);
    const oh = ohmios(material, d.calibre);
    if (!oh || !voltios || !amperios || !pies) return { ok: false };
    const r = oh.r;
    const factor = fases === 3 ? Math.sqrt(3) : 2;
    const v = factor * pies * r * amperios / 1000;
    const amp = ampacidad(material, d.calibre);
    return { ok: true, material, fases, calibre: d.calibre, r, tabla: oh.tabla, r8: oh.r8, z9: oh.z9, factor, voltios, amperios, pies,
      caidaV: v, pct: v / voltios * 100, quedan: voltios - v, ampacidad: amp, aguanta: amperios <= amp };
  }
  // El calibre más fino que queda dentro del límite (3 o 5 %) y que además aguanta los amperios
  function calibreParaCaida(d, limitePct) {
    const material = d.material === "al" ? "al" : "cu";
    for (const c of CALIBRES) {
      if (!R_TABLA8[material][c]) continue;
      const r = caida(Object.assign({}, d, { calibre: c }));
      if (!r.ok) return null;
      if (r.pct <= limitePct + 1e-9 && r.aguanta) return { calibre: c, pct: r.pct, caidaV: r.caidaV, tabla: r.tabla };
    }
    return null;
  }

  // ---------- 2) Carga de una vivienda, NEC 220.82 (método opcional) ----------
  // (B) cargas generales: 3 VA por pie cuadrado + 1,500 VA por cada circuito de 20 A de cocina y de
  //     lavandería + la placa de cada equipo fijo. Los primeros 10,000 VA al 100 %, el resto al 40 %.
  // (C) aire y calefacción: solo la MAYOR de las opciones (1) a (5).
  // Total = (B) + (C). Amperios = VA ÷ 240.
  function cargaVivienda(d) {
    const pies2 = num(d.pies2), cocina = Math.round(num(d.cocina)), lavanderia = Math.round(num(d.lavanderia));
    const equipos = (d.equipos || []).map(e => ({ nombre: e.nombre, va: num(e.va) })).filter(e => e.va > 0);
    const alumbrado = pies2 * 3;
    const chicos = (cocina + lavanderia) * 1500;
    const fijos = equipos.reduce((s, e) => s + e.va, 0);
    const general = alumbrado + chicos + fijos;
    const primeros = Math.min(general, 10000);
    const resto = Math.max(general - 10000, 0);
    const generalNeto = primeros + resto * 0.4;

    const ac = num(d.ac), strips = num(d.strips), sep = num(d.calefSep);
    const unidadesSep = sep > 0 ? Math.max(1, Math.round(num(d.calefUnidades)) || 1) : 0;
    const esHP = !!d.esHeatPump && ac > 0;
    const opciones = [];
    if (ac > 0 && !esHP) opciones.push({ regla: "220.82(C)(1)", clave: "ac", va: ac });
    if (esHP && !strips) opciones.push({ regla: "220.82(C)(2)", clave: "hp", va: ac });
    if (esHP && strips) opciones.push({ regla: "220.82(C)(3)", clave: "hp65", va: ac + strips * 0.65, base: strips });
    // Calefacción eléctrica que no va con heat pump, del lado seguro (la lectura que da MÁS carga):
    //  · con menos de cuatro calefactores aparte, todo (central + aparte) al 65 %, (C)(4)
    //  · con cuatro o más, entran dos opciones y gana la mayor: la central sola al 65 %, (C)(4),
    //    y todo junto al 40 %, (C)(5). La central nunca baja al 40 % por contarla como «una unidad más».
    const central = esHP ? 0 : strips;
    const calef = central + sep;
    if (calef > 0) {
      if (unidadesSep < 4) opciones.push({ regla: "220.82(C)(4)", clave: "calef65", va: calef * 0.65, base: calef, unidades: unidadesSep });
      else {
        if (central > 0) opciones.push({ regla: "220.82(C)(4)", clave: "central65", va: central * 0.65, base: central });
        opciones.push({ regla: "220.82(C)(5)", clave: "calef40", va: calef * 0.4, base: calef, unidades: unidadesSep });
      }
    }
    let clima = null;
    for (const o of opciones) if (!clima || o.va > clima.va) clima = o;
    const climaVA = clima ? clima.va : 0;
    const totalVA = generalNeto + climaVA;
    const amperios = totalVA / 240;
    const servicio = SERVICIOS.find(s => s >= amperios - 1e-9) || null;
    return { ok: general > 0 || climaVA > 0, pies2, cocina, lavanderia, alumbrado, chicos, equipos, fijos, general,
      primeros, resto, restoNeto: resto * 0.4, generalNeto, opciones, clima, climaVA, totalVA, amperios, servicio };
  }

  // ---------- 3) Cables en un tubo ----------
  // Capítulo 9, Tabla 1: un cable puede ocupar el 53 % del tubo, dos el 31 % y tres o más el 40 %.
  const pctTabla1 = n => (n === 1 ? 53 : n === 2 ? 31 : 40);
  // Nota 7 de las tablas del Capítulo 9: con todos los cables del MISMO calibre, si la cuenta da
  // un decimal de 0.8 o más se sube al número entero siguiente (así salen las tablas del Anexo C).
  const nota7 = x => { const b = Math.floor(x + 1e-9); return x - b >= 0.8 - 1e-9 ? b + 1 : b; };
  function maxIguales(tipo, tamano, calibre) {
    const A = (TUBOS[tipo] || {})[tamano], a = AREA_THHN[calibre];
    if (!A || !a) return 0;
    const n40 = nota7(A * 0.40 / a);
    if (n40 >= 3) return n40;
    if (nota7(A * 0.31 / a) >= 2) return 2;
    return nota7(A * 0.53 / a) >= 1 ? 1 : 0;
  }
  function tuboLleno(d) {
    const A = (TUBOS[d.tipo] || {})[d.tamano];
    const cables = (d.cables || []).map(c => ({ calibre: c.calibre, cantidad: Math.round(num(c.cantidad)) }))
      .filter(c => c.cantidad > 0 && AREA_THHN[c.calibre]);
    const n = cables.reduce((s, c) => s + c.cantidad, 0);
    if (!A || !n) return { ok: false };
    const area = cables.reduce((s, c) => s + c.cantidad * AREA_THHN[c.calibre], 0);
    const limite = pctTabla1(n);
    const distintos = Array.from(new Set(cables.map(c => c.calibre)));
    const mismo = distintos.length === 1;
    const tope = mismo ? maxIguales(d.tipo, d.tamano, distintos[0]) : null;
    // Mismo calibre: manda la cuenta del Anexo C (con la Nota 7). Mezclados: manda el área, sin redondeo.
    const cabe = mismo ? n <= tope : area <= A * limite / 100 + 1e-9;
    return { ok: true, tipo: d.tipo, tamano: d.tamano, cables, n, area, areaTubo: A, limite, permitido: A * limite / 100,
      pct: area / A * 100, mismo, tope, cabe };
  }
  function tuboMinimo(tipo, cables) {
    for (const t of (MEDIDAS[tipo] || [])) {
      const r = tuboLleno({ tipo, tamano: t, cables });
      if (!r.ok) return null;
      if (r.cabe) return t;
    }
    return null;
  }

  // ---------- 4) Cables en una caja, NEC 314.16(B) ----------
  // Cada cable que entra cuenta 1; las grapas de dentro, 1 entre todas; cada soporte (fixture stud,
  // hickey), 1; cada dispositivo (toma o switch), 2; las tierras, 1 entre las primeras cuatro y un
  // cuarto más por cada una de más (NEC 2020). Grapas, dispositivos y tierras se cuentan con el
  // volumen del cable MÁS GRUESO de la caja (del lado seguro).
  function caja(d) {
    const cables = {}; let nCables = 0, mayor = null;
    for (const c of CAL_CAJA) {
      const n = Math.round(num((d.cables || {})[c]));
      if (n > 0) { cables[c] = n; nCables += n; mayor = c; }
    }
    const tierras = Math.round(num(d.tierras)), dispositivos = Math.round(num(d.dispositivos)), soportes = Math.round(num(d.soportes));
    const grapas = !!d.grapas;
    const volumen = num(d.volumen);
    if (!mayor) return { ok: false, volumen };
    const vMayor = VOL_CABLE[mayor];
    const pasos = [];
    for (const c of CAL_CAJA) if (cables[c]) pasos.push({ clave: "cables", regla: "314.16(B)(1)", calibre: c, cantidad: cables[c], unidades: cables[c], cada: VOL_CABLE[c], vol: cables[c] * VOL_CABLE[c] });
    if (grapas) pasos.push({ clave: "grapas", regla: "314.16(B)(2)", unidades: 1, cada: vMayor, vol: vMayor });
    if (soportes) pasos.push({ clave: "soportes", regla: "314.16(B)(3)", cantidad: soportes, unidades: soportes, cada: vMayor, vol: soportes * vMayor });
    if (dispositivos) pasos.push({ clave: "dispositivos", regla: "314.16(B)(4)", cantidad: dispositivos, unidades: dispositivos * 2, cada: vMayor, vol: dispositivos * 2 * vMayor });
    if (tierras) {
      const u = 1 + Math.max(0, tierras - 4) * 0.25;
      pasos.push({ clave: "tierras", regla: "314.16(B)(5)", cantidad: tierras, unidades: u, cada: vMayor, vol: u * vMayor });
    }
    const necesario = redondear(pasos.reduce((s, p) => s + p.vol, 0), 4);
    // La caja sugerida tiene que servir para lo que lleva: con un dispositivo no vale una octagonal,
    // con dos solo las cuadradas (con su anillo), y con tres o más ya es una caja de varios huecos (volumen marcado).
    const sirve = c => dispositivos === 0 ? true : dispositivos === 1 ? !/^oct/.test(c.id) : dispositivos === 2 ? /sq/.test(c.id) : false;
    const sugerida = CAJAS.filter(sirve).sort((a, b) => a.v - b.v).find(c => c.v >= necesario - 1e-9) || null;
    return { ok: true, pasos, mayor, necesario, volumen, cabe: volumen ? necesario <= volumen + 1e-9 : null, sugerida };
  }

  // ============================================================
  // La pantalla
  // ============================================================
  let EN = false;
  const t = (es, en) => (EN ? en : es);
  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const f0 = n => Math.round(n).toLocaleString("en-US");
  const f1 = n => redondear(n, 1).toLocaleString("en-US", { minimumFractionDigits: 1, maximumFractionDigits: 1 });
  const f2 = n => redondear(n, 2).toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  const f3 = n => redondear(n, 3).toLocaleString("en-US", { maximumFractionDigits: 3 });
  const chip = art => `<span class="recibo-chip leido">NEC ${esc(art)}</span>`;
  const metal = m => (m === "al" ? t("aluminio", "aluminum") : t("cobre", "copper"));
  // Un renglón de la cuenta: a la izquierda qué es (con su artículo) y a la derecha el número. Un valor largo puede bajar de línea.
  const paso = (texto, valor, art) => `<div class="calc-paso"><span>${texto}${art ? " " + chip(art) : ""}</span><b${String(valor).length > 14 ? ' class="largo"' : ""}>${valor}</b></div>`;
  const veredicto = (bien, texto) => `<div class="mat-item ${bien ? "comprado" : "falta"} calc-veredicto"><span class="alcance-info"><span class="alcance-titulo">${texto}</span></span></div>`;
  const vacio = () => `<p class="modal-nota">${t("Pon los datos y la cuenta sale sola.", "Enter the numbers and the result shows up by itself.")}</p>`;
  const opciones = (lista, elegido) => lista.map(o => `<option value="${esc(o[0])}"${o[0] === elegido ? " selected" : ""}>${esc(o[1])}</option>`).join("");
  const campoNum = (name, etiqueta, extra) => `<label>${etiqueta}<input name="${name}" type="number" inputmode="decimal" min="0" step="any" ${extra || ""}></label>`;

  const ESTILO = `
    .calc-cuerpo { padding: .2rem .7rem .8rem; min-width: 0; }
    .calc-cuerpo > details > .calc-cuerpo { padding: 0 .7rem .8rem; }
    .calc-cuerpo .cal-form { border-top: 0; margin-top: .6rem; padding-top: 0; grid-template-columns: minmax(0, 1fr); }
    .calc-cuerpo .cal-form label { grid-template-columns: minmax(0, 1fr); min-width: 0; }
    .calc-fila { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: .6rem; align-items: end; }
    .calc-fila.tres { grid-template-columns: repeat(3, minmax(0, 1fr)); }
    @media (max-width: 480px) { #calc-obra.inicio-card { padding-left: .6rem; padding-right: .6rem; } }
    .calc-cuerpo input[type=number], .calc-cuerpo select { width: 100%; min-width: 0; max-width: 100%; box-sizing: border-box; min-height: 44px; }
    .calc-cuerpo label.calc-casilla { display: flex; align-items: center; gap: .55rem; min-height: 44px; font-weight: 600; }
    .calc-cuerpo label.calc-casilla input { width: 22px; height: 22px; flex: none; }
    .calc-sub { font-size: var(--fs-label); font-weight: 800; color: var(--cu-dark); margin: .5rem 0 0; }
    .calc-res { margin-top: .9rem; }
    .calc-grande { font-size: var(--fs-8); font-weight: 800; color: var(--mp-ink); line-height: 1.15; }
    .calc-grande small { font-size: var(--fs-4); font-weight: 700; color: var(--mp-ink-2); }
    .calc-paso { display: flex; justify-content: space-between; align-items: baseline; gap: .7rem; padding: .4rem 0; border-bottom: 1px dashed var(--mp-line); font-size: var(--fs-3); color: var(--mp-ink); }
    .calc-paso > span { flex: 1 1 auto; min-width: 0; }
    .calc-paso b { flex: none; white-space: nowrap; text-align: right; }
    .calc-paso b.largo { flex: 0 1 46%; white-space: normal; }
    .calc-fila.tres select { padding-left: .4rem; padding-right: .1rem; }
    .calc-paso .recibo-chip { margin-left: .15rem; }
    .calc-paso.total { border-bottom: 0; font-weight: 800; font-size: var(--fs-4); }
    .calc-veredicto { margin-top: .6rem; }
    .calc-res .modal-nota { margin: .55rem 0 0; }`;

  // ----- 1) caída de tensión -----
  const SISTEMAS = [["120-1", "120 V · 1Ø"], ["240-1", "240 V · 1Ø"], ["208-1", "208 V · 1Ø"], ["277-1", "277 V · 1Ø"],
    ["208-3", "208 V · 3Ø"], ["240-3", "240 V · 3Ø"], ["480-3", "480 V · 3Ø"]];
  function htmlCaida() {
    return `<div class="cal-form" data-calc="caida">
      <div class="calc-fila">
        <label>${t("Voltaje y fases", "Voltage and phases")}<select name="sistema">${opciones(SISTEMAS, "120-1")}</select></label>
        <label>${t("Metal del cable", "Wire metal")}<select name="material">${opciones([["cu", t("Cobre", "Copper")], ["al", t("Aluminio", "Aluminum")]], "cu")}</select></label>
      </div>
      <div class="calc-fila tres">
        <label>${t("Calibre", "Wire size")}<select name="calibre">${opciones(CALIBRES.map(c => [c, nombreCalibre(c)]), "12")}</select></label>
        ${campoNum("amperios", t("Amperios", "Amps"))}
        ${campoNum("pies", t("Largo (ft)", "Length (ft)"))}
      </div>
      <p class="modal-nota">${t("El largo es de ida: del breaker a la carga, por donde va el cable.", "Length is one way: from the breaker to the load, along the wire run.")}</p>
      <div class="calc-res" aria-live="polite">${vacio()}</div>
    </div>`;
  }
  function pintarCaida(caja0) {
    const v = n => caja0.querySelector(`[name="${n}"]`).value;
    const sis = v("sistema").split("-");
    const material = v("material");
    // El aluminio no viene en #14: se quita de la lista
    const selCal = caja0.querySelector('[name="calibre"]');
    for (const o of selCal.options) o.disabled = !R_TABLA8[material][o.value];
    if (!R_TABLA8[material][selCal.value]) selCal.value = "12";
    const datos = { fases: Number(sis[1]), voltios: Number(sis[0]), material, calibre: selCal.value, amperios: v("amperios"), pies: v("pies") };
    const r = caida(datos);
    const res = caja0.querySelector(".calc-res");
    if (!r.ok) { res.innerHTML = vacio(); return; }
    const linea = (lim, que) => {
      const c = calibreParaCaida(datos, lim);
      return paso(que, c ? `${nombreCalibre(c.calibre)} ${metal(material)} · ${f2(c.pct)} %`
        : t("ni con 1000 kcmil", "not even with 1000 kcmil"));
    };
    const bien3 = r.pct <= 3 + 1e-9, bien5 = r.pct <= 5 + 1e-9;
    res.innerHTML = `
      <div class="calc-grande">${f2(r.pct)} % <small>· ${t("se pierden", "drop of")} ${f2(r.caidaV)} V · ${t("llegan " + f1(r.quedan) + " V", f1(r.quedan) + " V at the load")}</small></div>
      ${veredicto(bien3, bien3 ? t("Dentro del 3 % de un ramal.", "Within the 3 % for a branch circuit.")
        : bien5 ? t("Pasa del 3 % de un ramal. Solo vale si el alimentador y el ramal juntos no pasan del 5 %.", "Over the 3 % for a branch circuit. Only fine if feeder plus branch together stay within 5 %.")
        : t("Pasa del 5 %: hay que subir el calibre.", "Over 5 %: go up in wire size."))}
      ${r.aguanta ? "" : veredicto(false, t(`Ojo: el ${nombreCalibre(r.calibre)} ${metal(material)} es para ${r.ampacidad} A como máximo. Con ${f0(r.amperios)} A hay que subir el calibre aunque la caída dé bien.`,
        `Careful: ${nombreCalibre(r.calibre)} ${metal(material)} is good for ${r.ampacidad} A at most. With ${f0(r.amperios)} A you must go up in size even if the drop looks fine.`) + " " + chip("310.16 · 240.4(D)"))}
      <div class="calc-sub">${t("El calibre que recomienda", "Recommended wire size")}</div>
      ${linea(3, t("Para quedar en 3 % (ramal)", "To stay within 3 % (branch)") + " " + chip("210.19(A) " + t("nota", "note")))}
      ${linea(5, t("Para quedar en 5 % (alimentador + ramal)", "To stay within 5 % (feeder + branch)") + " " + chip("215.2(A) " + t("nota", "note")))}
      <div class="calc-sub">${t("La cuenta", "The math")}</div>
      ${r.tabla === 9
        ? paso(t(`Impedancia del ${nombreCalibre(r.calibre)} ${metal(material)} en corriente alterna`, `AC impedance of ${nombreCalibre(r.calibre)} ${metal(material)}`), `${f3(r.r)} Ω / 1,000 ft`, t("Cap. 9, Tabla 9", "Ch. 9, Table 9"))
        : paso(t(`Resistencia del ${nombreCalibre(r.calibre)} ${metal(material)}`, `Resistance of ${nombreCalibre(r.calibre)} ${metal(material)}`), `${f3(r.r)} Ω / 1,000 ft`, t("Cap. 9, Tabla 8", "Ch. 9, Table 8"))}
      ${paso(`${r.fases === 3 ? "1.732" : "2"} × ${f0(r.pies)} ft × ${f3(r.r)} × ${f1(r.amperios)} A ÷ 1,000`, `${f2(r.caidaV)} V`)}
      ${paso(`${f2(r.caidaV)} V ÷ ${f0(r.voltios)} V`, `${f2(r.pct)} %`)}
      <p class="modal-nota">${t("El 3 % y el 5 % son la recomendación del código, no una multa. El calibre recomendado también mira que el cable aguante los amperios (columna de 75 °C). Con Romex se usa la de 60 °C: mira la guía de arriba.",
        "The 3 % and 5 % are the code's recommendation, not a violation. The recommended size also checks that the wire can carry the amps (75 °C column). Romex uses the 60 °C column: see the guide above.")}
      ${t(" Si la carga es continua (3 horas o más), el cable se escoge con el 125 % de los amperios.", " If the load is continuous (3 hours or more), size the wire for 125 % of the amps.")}
      ${r.tabla === 9 || [3, 5].some(l => { const c = calibreParaCaida(datos, l); return c && c.tabla === 9; })
        ? t(` En los cables gruesos la cuenta usa la Tabla 9 (corriente alterna, factor de potencia 0.85, tubo de acero), porque ahí la Tabla 8 se queda corta: en un 500 kcmil de cobre la caída de verdad es casi el doble. En tubo de PVC sale un poco menos. Un alimentador grande lo revisa Edgar.`,
          ` For large wires the math uses Table 9 (AC, 0.85 power factor, steel conduit), because Table 8 falls short there: on 500 kcmil copper the real drop is almost double. In PVC conduit it comes out a little lower. Edgar reviews any large feeder.`) : ""}</p>`;
  }

  // ----- 2) carga de la vivienda -----
  const EQUIPOS = [
    ["estufa", "Estufa (range)", "Range", "12000"],
    ["horno", "Horno o cooktop aparte", "Separate oven or cooktop", ""],
    ["secadora", "Secadora", "Dryer", "5000"],
    ["calentador", "Calentador de agua", "Water heater", "4500"],
    ["lavaplatos", "Lavaplatos", "Dishwasher", "1200"],
    ["triturador", "Triturador (disposal)", "Disposal", "900"],
    ["microondas", "Microondas fijo", "Built-in microwave", "1500"],
    ["ev", "Cargador de carro (EV)", "EV charger", "9600"],
    ["bomba", "Bomba de piscina y otros motores", "Pool pump and other motors", ""],
    ["otros", "Otros equipos fijos (suma)", "Other fixed appliances (sum)", ""]
  ];
  function htmlVivienda() {
    return `<div class="cal-form" data-calc="vivienda">
      <p class="modal-nota">${t("Para saber de qué tamaño sale el servicio de una casa. Todo en VA, lo que dice la placa del equipo: voltios × amperios (240 V × 30 A = 7,200 VA) · 1 kW = 1,000 VA.",
        "To find what size service a house needs. Everything in VA, from the nameplate: volts × amps (240 V × 30 A = 7,200 VA) · 1 kW = 1,000 VA.")}</p>
      <div class="calc-fila tres">
        ${campoNum("pies2", t("Pies cuadrados", "Square feet"))}
        ${campoNum("cocina", t("Circuitos de cocina", "Kitchen circuits"), 'value="2" step="1"')}
        ${campoNum("lavanderia", t("De lavandería", "Laundry circuits"), 'value="1" step="1"')}
      </div>
      <div class="calc-sub">${t("Equipos fijos (VA de la placa)", "Fixed appliances (nameplate VA)")}</div>
      <div class="calc-fila">
        ${EQUIPOS.map(e => campoNum("eq-" + e[0], t(e[1], e[2]), e[3] ? `placeholder="${t("ej.", "e.g.")} ${e[3]}"` : "")).join("")}
      </div>
      <div class="calc-sub">${t("Aire y calefacción (VA)", "Cooling and heating (VA)")}</div>
      <div class="calc-fila">
        ${campoNum("ac", t("Aire (condensadora + manejadora)", "A/C (condenser + air handler)"))}
        ${campoNum("strips", t("Calefacción central (heat strips)", "Central heat (heat strips)"))}
      </div>
      <label class="calc-casilla"><input type="checkbox" name="esHeatPump"> ${t("El aire es heat pump (también calienta)", "The A/C is a heat pump (it also heats)")}</label>
      <div class="calc-fila">
        ${campoNum("calefSep", t("Calefactores aparte (suma)", "Separate heaters (sum)"))}
        ${campoNum("calefUnidades", t("¿Cuántos son?", "How many?"), 'step="1"')}
      </div>
      <div class="calc-res" aria-live="polite">${vacio()}</div>
    </div>`;
  }
  function pintarVivienda(caja0) {
    const v = n => caja0.querySelector(`[name="${n}"]`).value;
    const r = cargaVivienda({ pies2: v("pies2"), cocina: v("cocina"), lavanderia: v("lavanderia"),
      equipos: EQUIPOS.map(e => ({ nombre: t(e[1], e[2]), va: v("eq-" + e[0]) })),
      ac: v("ac"), strips: v("strips"), esHeatPump: caja0.querySelector('[name="esHeatPump"]').checked,
      calefSep: v("calefSep"), calefUnidades: v("calefUnidades") });
    const res = caja0.querySelector(".calc-res");
    if (!r.ok || !r.pies2) { res.innerHTML = vacio(); return; }
    const textoOpcion = o => ({
      ac: t("Aire al 100 %", "A/C at 100 %"),
      hp: t("Heat pump al 100 %", "Heat pump at 100 %"),
      hp65: t(`Heat pump al 100 % + 65 % de ${f0(o.base || 0)} VA de heat strips`, `Heat pump at 100 % + 65 % of ${f0(o.base || 0)} VA of heat strips`),
      calef65: t(`65 % de ${f0(o.base || 0)} VA de calefacción (menos de 4 calefactores aparte)`, `65 % of ${f0(o.base || 0)} VA of electric heat (fewer than 4 separate heaters)`),
      central65: t(`65 % de ${f0(o.base || 0)} VA de la calefacción central`, `65 % of ${f0(o.base || 0)} VA of central heat`),
      calef40: t(`40 % de ${f0(o.base || 0)} VA de calefacción (4 calefactores aparte o más)`, `40 % of ${f0(o.base || 0)} VA of electric heat (4 or more separate heaters)`)
    }[o.clave]);
    const va = n => f0(n) + " VA";
    res.innerHTML = `
      <div class="calc-grande">${f0(Math.ceil(r.amperios - 1e-9))} A <small>· ${va(r.totalVA)} ${t("a 240 V", "at 240 V")}</small></div>
      ${r.servicio ? veredicto(true, t(`Servicio de ${r.servicio} A o mayor.`, `${r.servicio} A service or larger.`) + " " + chip("230.79(C)"))
        : veredicto(false, t("Pasa de 400 A: esta casa la calcula Edgar.", "Over 400 A: Edgar calculates this one."))}
      <div class="calc-sub">${t("Paso 1 · Cargas generales", "Step 1 · General loads")}</div>
      ${paso(`${f0(r.pies2)} ft² × 3 VA`, va(r.alumbrado), "220.82(B)(1)")}
      ${paso(t(`${r.cocina + r.lavanderia} circuitos de 20 A × 1,500 VA`, `${r.cocina + r.lavanderia} 20 A circuits × 1,500 VA`), va(r.chicos), "220.82(B)(2)")}
      ${r.equipos.map(e => paso(esc(e.nombre), va(e.va), "220.82(B)(3)")).join("")}
      ${paso(t("Suma de las cargas generales", "General loads added up"), va(r.general))}
      ${paso(t("Los primeros 10,000 VA al 100 %", "First 10,000 VA at 100 %"), va(r.primeros), "220.82(B)")}
      ${paso(t(`El resto (${f0(r.resto)} VA) al 40 %`, `The rest (${f0(r.resto)} VA) at 40 %`), va(r.restoNeto), "220.82(B)")}
      ${paso(t("Cargas generales, ya rebajadas", "General loads after the reduction"), va(r.generalNeto))}
      <div class="calc-sub">${t("Paso 2 · Aire y calefacción: solo la mayor", "Step 2 · Cooling and heating: the largest one only")}</div>
      ${r.opciones.length ? r.opciones.map(o => paso(textoOpcion(o) + (o === r.clima && r.opciones.length > 1 ? " · <strong>" + t("la mayor", "the largest") + "</strong>" : ""), va(o.va), o.regla)).join("")
        : paso(t("Sin aire ni calefacción eléctrica", "No A/C or electric heat"), va(0), "220.82(C)")}
      <div class="calc-sub">${t("Paso 3 · Total", "Step 3 · Total")}</div>
      ${paso(`${f0(r.generalNeto)} + ${f0(r.climaVA)}`, va(r.totalVA), "220.82(A)")}
      <div class="calc-paso total"><span>${f0(r.totalVA)} VA ÷ 240 V</span><b>${f1(r.amperios)} A</b></div>
      <p class="modal-nota">${t("Es el método opcional del código para una casa con servicio de 120/240 V. Sirve para decidir en la obra; el cálculo que va al permiso lo revisa Edgar. El neutro se calcula aparte (220.61) y el calibre del servicio está en la guía de arriba (310.12).",
        "This is the code's optional method for a house with a 120/240 V service. It's for deciding on site; Edgar reviews the calculation that goes on the permit. The neutral is calculated separately (220.61) and the service wire size is in the guide above (310.12).")}</p>`;
  }

  // ----- 3) cables en un tubo -----
  const TIPOS_TUBO = [["emt", "EMT"], ["pvc40", "PVC 40"]];
  const FILAS_TUBO = 4;
  function htmlTubo() {
    const filas = [];
    for (let i = 0; i < FILAS_TUBO; i++) filas.push(`<div class="calc-fila">
        <label>${i ? t("Otro calibre", "Another size") : t("Calibre (THHN / THWN-2)", "Size (THHN / THWN-2)")}<select name="cal-${i}">${opciones(CALIBRES.map(c => [c, nombreCalibre(c)]), ["12", "10", "8", "6"][i])}</select></label>
        ${campoNum("cant-" + i, t("¿Cuántos?", "How many?"), 'step="1"')}
      </div>`);
    return `<div class="cal-form" data-calc="tubo">
      <div class="calc-fila">
        <label>${t("Tubo", "Conduit")}<select name="tipo">${opciones(TIPOS_TUBO, "emt")}</select></label>
        <label>${t("Medida", "Trade size")}<select name="tamano">${opciones(MEDIDAS.emt.map(x => [x, x + '"']), "3/4")}</select></label>
      </div>
      <p class="modal-nota">${t("Cuenta todos los cables, también las tierras.", "Count every wire, grounds included.")}</p>
      ${filas.join("")}
      <div class="calc-res" aria-live="polite">${vacio()}</div>
    </div>`;
  }
  function pintarTubo(caja0) {
    const q = n => caja0.querySelector(`[name="${n}"]`);
    const tipo = q("tipo").value, selTam = q("tamano");
    // Cada tubo tiene sus medidas (el PVC llega a 6")
    if (selTam.dataset.tipo !== tipo) {
      const antes = selTam.value;
      selTam.innerHTML = opciones(MEDIDAS[tipo].map(x => [x, x + '"']), TUBOS[tipo][antes] ? antes : "3/4");
      selTam.dataset.tipo = tipo;
    }
    const cables = [];
    for (let i = 0; i < FILAS_TUBO; i++) cables.push({ calibre: q("cal-" + i).value, cantidad: q("cant-" + i).value });
    const r = tuboLleno({ tipo, tamano: selTam.value, cables });
    const res = caja0.querySelector(".calc-res");
    if (!r.ok) { res.innerHTML = vacio(); return; }
    const nomTubo = tipo === "emt" ? "EMT" : "PVC 40";
    const anexo = tipo === "emt" ? t("Anexo C, Tabla C.1", "Annex C, Table C.1") : t("Anexo C, Tabla C.11", "Annex C, Table C.11");
    const min = tuboMinimo(tipo, cables);
    res.innerHTML = `
      <div class="calc-grande">${f1(r.pct)} % <small>· ${t("el tope es", "the limit is")} ${r.limite} %</small></div>
      ${veredicto(r.cabe, r.cabe ? t(`Caben en el ${nomTubo} de ${esc(r.tamano)}".`, `They fit in ${esc(r.tamano)}" ${nomTubo}.`)
        : t(`No caben en el ${nomTubo} de ${esc(r.tamano)}".`, `They don't fit in ${esc(r.tamano)}" ${nomTubo}.`))}
      ${paso(t("El tubo más chico donde caben", "Smallest conduit that works"), min ? `${nomTubo} ${esc(min)}"` : t("ninguno de la lista", "none on the list"), t("Cap. 9, Tabla 1", "Ch. 9, Table 1"))}
      ${r.mismo ? paso(t(`Máximo de ${nombreCalibre(r.cables[0].calibre)} en ${nomTubo} de ${esc(r.tamano)}"`, `Most ${nombreCalibre(r.cables[0].calibre)} wires in ${esc(r.tamano)}" ${nomTubo}`), String(r.tope), anexo) : ""}
      <div class="calc-sub">${t("La cuenta", "The math")}</div>
      ${r.cables.map(c => paso(`${c.cantidad} × ${nombreCalibre(c.calibre)} (${AREA_THHN[c.calibre]} in²)`, `${f3(c.cantidad * AREA_THHN[c.calibre])} in²`, t("Cap. 9, Tabla 5", "Ch. 9, Table 5"))).join("")}
      ${paso(t(`Área del ${nomTubo} de ${esc(r.tamano)}"`, `Area of ${esc(r.tamano)}" ${nomTubo}`), `${f3(r.areaTubo)} in²`, t("Cap. 9, Tabla 4", "Ch. 9, Table 4"))}
      ${paso(t(`Con ${r.n} cable${r.n === 1 ? "" : "s"} se puede llenar el ${r.limite} %`, `With ${r.n} wire${r.n === 1 ? "" : "s"} you may fill ${r.limite} %`), `${f3(r.permitido)} in²`, t("Cap. 9, Tabla 1", "Ch. 9, Table 1"))}
      <div class="calc-paso total"><span>${t("Lo que ocupan los cables", "What the wires take up")}</span><b>${f3(r.area)} in²</b></div>
      <p class="modal-nota">${t("Un cable solo puede llenar el 53 %, dos el 31 % y tres o más el 40 %. Con más de tres cables con corriente en el mismo tubo baja el amperaje de cada uno (310.15(C)(1)).",
        "One wire may fill 53 %, two 31 %, three or more 40 %. With more than three current-carrying wires in the same conduit each one's ampacity goes down (310.15(C)(1)).")}
      ${r.mismo && r.cabe && r.area > r.permitido + 1e-9 ? t(" Con todos del mismo calibre el código deja redondear hacia arriba desde 0.8 (Cap. 9, Nota 7): por eso caben aunque el porcentaje pase un pelo.", " With all wires the same size the code lets you round up from 0.8 (Ch. 9, Note 7): that's why they fit even if the percentage is a hair over.") : ""}</p>`;
  }

  // ----- 4) cables en una caja -----
  function htmlCaja() {
    return `<div class="cal-form" data-calc="caja">
      <label>${t("Caja", "Box")}<select name="caja">
        ${CAJAS.map(c => `<option value="${c.id}"${c.id === "4sq-1.5" ? " selected" : ""}>${esc(t(c.es, c.en))} — ${c.v} in³</option>`).join("")}
        <option value="otra">${t("Otra: pongo el volumen que trae marcado", "Other: I'll enter the marked volume")}</option>
      </select></label>
      <label class="calc-otra" hidden>${t("Volumen marcado en la caja (in³)", "Volume marked on the box (in³)")}<input name="volumen" type="number" inputmode="decimal" min="0" step="any"></label>
      <div class="calc-sub">${t("Cables que entran a la caja (sin contar tierras ni pigtails)", "Wires entering the box (don't count grounds or pigtails)")}</div>
      <div class="calc-fila tres">
        ${CAL_CAJA.map(c => campoNum("c-" + c, "#" + c, 'step="1"')).join("")}
      </div>
      <div class="calc-fila tres">
        ${campoNum("tierras", t("Tierras", "Grounds"), 'step="1"')}
        ${campoNum("dispositivos", t("Tomas / switches", "Devices"), 'step="1"')}
        ${campoNum("soportes", t("Soportes de lámpara", "Fixture studs"), 'step="1"')}
      </div>
      <label class="calc-casilla"><input type="checkbox" name="grapas"> ${t("La caja trae grapas de cable por dentro", "The box has cable clamps inside")}</label>
      <div class="calc-res" aria-live="polite">${vacio()}</div>
    </div>`;
  }
  function pintarCaja(caja0) {
    const q = n => caja0.querySelector(`[name="${n}"]`);
    const otra = q("caja").value === "otra";
    caja0.querySelector(".calc-otra").hidden = !otra;
    const cables = {}; for (const c of CAL_CAJA) cables[c] = q("c-" + c).value;
    const elegida = CAJAS.find(c => c.id === q("caja").value);
    const r = caja({ volumen: otra ? q("volumen").value : (elegida ? elegida.v : 0), cables, tierras: q("tierras").value,
      dispositivos: q("dispositivos").value, soportes: q("soportes").value, grapas: q("grapas").checked });
    const res = caja0.querySelector(".calc-res");
    if (!r.ok) { res.innerHTML = vacio(); return; }
    const u = n => (Number.isInteger(n) ? String(n) : f2(n));
    const textoPaso = p => ({
      cables: `${p.cantidad} × #${p.calibre} × ${p.cada} in³`,
      grapas: t(`Grapas: 1 × ${p.cada} in³`, `Clamps: 1 × ${p.cada} in³`),
      soportes: t(`Soportes: ${p.unidades} × ${p.cada} in³`, `Fixture studs: ${p.unidades} × ${p.cada} in³`),
      dispositivos: t(`${p.cantidad} dispositivo${p.cantidad === 1 ? "" : "s"}, cuenta doble: ${p.unidades} × ${p.cada} in³`, `${p.cantidad} device${p.cantidad === 1 ? "" : "s"}, counted twice: ${p.unidades} × ${p.cada} in³`),
      tierras: t(`${p.cantidad} tierra${p.cantidad === 1 ? "" : "s"}: ${u(p.unidades)} × ${p.cada} in³`, `${p.cantidad} ground${p.cantidad === 1 ? "" : "s"}: ${u(p.unidades)} × ${p.cada} in³`)
    }[p.clave]);
    res.innerHTML = `
      <div class="calc-grande">${f2(r.necesario)} in³ <small>· ${r.volumen ? t("la caja tiene", "the box has") + " " + r.volumen + " in³" : t("falta el volumen de la caja", "box volume missing")}</small></div>
      ${r.cabe === null ? "" : veredicto(r.cabe, r.cabe ? t("Caben en esa caja.", "They fit in that box.") : t("No caben: caja más grande, un anillo de extensión o menos cables.", "They don't fit: bigger box, an extension ring or fewer wires."))}
      ${paso(t("La caja de metal más chica que sirve", "Smallest metal box that works"), r.sugerida ? `${esc(t(r.sugerida.es, r.sugerida.en))} · ${r.sugerida.v} in³` : t("ninguna de la lista", "none on the list"), t("Tabla 314.16(A)", "Table 314.16(A)"))}
      <div class="calc-sub">${t("La cuenta", "The math")}</div>
      ${r.pasos.map(p => paso(textoPaso(p), `${f2(p.vol)} in³`, p.regla)).join("")}
      <div class="calc-paso total"><span>${t("Volumen que hace falta", "Volume needed")}</span><b>${f2(r.necesario)} in³</b></div>
      <p class="modal-nota">${t(`Las grapas, los dispositivos y las tierras se cuentan con el cable más grueso de la caja (#${r.mayor}): es el lado seguro. Las tierras: una entre las primeras cuatro y un cuarto más por cada una de más. Un cable que pasa de largo sin cortar cuenta 1. Las cajas de plástico traen su volumen marcado por dentro.`,
        `Clamps, devices and grounds are counted with the largest wire in the box (#${r.mayor}): that's the safe side. Grounds: one for the first four and a quarter more for each extra one. A wire that passes straight through uncut counts as 1. Plastic boxes have their volume marked inside.`)} ${chip(t("Tabla 314.16(B)", "Table 314.16(B)"))}</p>`;
  }

  const SECCIONES = [
    { clave: "caida", es: "Caída de tensión", en: "Voltage drop", art: "Cap. 9 T8 y T9 · 210.19", artEn: "Ch. 9 T8, T9 · 210.19", html: htmlCaida, pintar: pintarCaida },
    { clave: "vivienda", es: "Carga de una casa (cambio de servicio)", en: "House load (service change)", art: "220.82", artEn: "220.82", html: htmlVivienda, pintar: pintarVivienda },
    { clave: "tubo", es: "Cables en un tubo", en: "Conduit fill", art: "Cap. 9 T1 · Anexo C", artEn: "Ch. 9 T1 · Annex C", html: htmlTubo, pintar: pintarTubo },
    { clave: "caja", es: "Cables en una caja", en: "Box fill", art: "314.16", artEn: "314.16", html: htmlCaja, pintar: pintarCaja }
  ];

  // Lo que la persona escribió se queda mientras la app esté abierta (el inicio se repinta a cada rato)
  const memoria = { abiertas: {}, valores: {} };
  function guardar(caja0) {
    caja0.querySelectorAll("details[data-seccion]").forEach(d => { memoria.abiertas[d.dataset.seccion] = d.open; });
    const raizDet = caja0.querySelector("details[data-calc-raiz]");
    if (raizDet) memoria.abiertas.raiz = raizDet.open;
    caja0.querySelectorAll("[data-calc]").forEach(f => {
      const m = memoria.valores[f.dataset.calc] = {};
      f.querySelectorAll("input, select").forEach(el => { m[el.name] = el.type === "checkbox" ? el.checked : el.value; });
    });
  }
  function reponer(caja0) {
    caja0.querySelectorAll("[data-calc]").forEach(f => {
      const m = memoria.valores[f.dataset.calc]; if (!m) return;
      f.querySelectorAll("input, select").forEach(el => {
        if (!(el.name in m)) return;
        if (el.type === "checkbox") el.checked = m[el.name]; else el.value = m[el.name];
      });
    });
  }

  // Pinta las calculadoras dentro de «destino» (una tarjeta vacía del inicio)
  function montar(destino) {
    if (!destino || typeof document === "undefined") return;
    try { EN = localStorage.getItem("mxp_idioma") === "en"; } catch (e) { EN = false; }
    if (!document.getElementById("calc-estilo")) {
      const st = document.createElement("style"); st.id = "calc-estilo"; st.textContent = ESTILO; document.head.appendChild(st);
    }
    destino.setAttribute("data-no-i18n", "");
    destino.innerHTML = `
      <details class="chk-det" data-calc-raiz${memoria.abiertas.raiz ? " open" : ""}>
        <summary class="inicio-card-titulo" style="cursor:pointer">${t("Calculadoras de obra", "Job calculators")}</summary>
        <div class="calc-cuerpo">
        <p class="modal-nota">${t("Cuatro cuentas para decidir en la obra, con el artículo del código al lado de cada resultado (NEC 2020 / 2023). Funcionan sin señal y no guardan nada.",
          "Four calculations to decide on site, with the code article next to each result (NEC 2020 / 2023). They work with no signal and save nothing.")}</p>
        ${SECCIONES.map(s => `
        <details class="chk-det" style="margin:.3rem 0" data-seccion="${s.clave}"${memoria.abiertas[s.clave] ? " open" : ""}>
          <summary style="cursor:pointer"><strong>${t(s.es, s.en)}</strong> <span class="recibo-chip leido">NEC ${t(s.art, s.artEn)}</span></summary>
          <div class="calc-cuerpo">${s.html()}</div>
        </details>`).join("")}
        </div>
      </details>`;
    reponer(destino);
    const pintarTodo = () => SECCIONES.forEach(s => {
      const f = destino.querySelector(`[data-calc="${s.clave}"]`);
      try { s.pintar(f); } catch (e) { f.querySelector(".calc-res").innerHTML = vacio(); }
    });
    pintarTodo();
    // El tubo cambia su lista de medidas al pintar: se repone lo guardado otra vez
    reponer(destino); pintarTodo();
    if (!destino.dataset.calcOido) {
      destino.dataset.calcOido = "1";
      const alCambiar = ev => {
        const f = ev.target.closest && ev.target.closest("[data-calc]"); if (!f) return;
        const s = SECCIONES.find(x => x.clave === f.dataset.calc);
        try { s.pintar(f); } catch (e) { /* la cuenta se queda como estaba */ }
        guardar(destino);
      };
      destino.addEventListener("input", alCambiar);
      destino.addEventListener("change", alCambiar);
      destino.addEventListener("toggle", () => guardar(destino), true);
    }
  }

  const Calc = { caida, ohmios, calibreParaCaida, ampacidad, cargaVivienda, tuboLleno, tuboMinimo, maxIguales, caja, montar,
    TABLAS: { CALIBRES, R_TABLA8, Z_TABLA9, AMP_75, TOPE_240_4D, TUBOS, MEDIDAS, AREA_THHN, VOL_CABLE, CAJAS, SERVICIOS } };
  if (typeof module !== "undefined" && module.exports) module.exports = Calc;
  if (raiz) raiz.MXPCalc = Calc;
})(typeof window !== "undefined" ? window : null);
