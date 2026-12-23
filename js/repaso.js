// ============================================================
// Max Power — Repaso antes de pedir la inspección (O-H2, 9-dic).
//
// Una lista corta por tipo de inspección (underground, rough, servicio /
// power release y final) que Jian u Osbel palomean ANTES de llamar al
// inspector. Criterio: NEC 2020 (FBC 8.ª edición) y NEC 2023 (FBC 9.ª, desde el
// 31-dic-2026): donde cambian, el punto dice los dos y manda la del permiso.
//
// Tres reglas:
//   · Aquí no hay dinero: ni un precio, ni un cobro. Lo ve todo el equipo.
//   · Quién palomeó y cuándo lo pone LA BASE (fn_repaso_marcar, con la sesión
//     de quien toca), no el teléfono. Ver PEGAR-PANTALLAS-NUEVAS.sql (etapa6/semana4/app-325).
//   · Sin señal (o si a la base le falta ese SQL) la palomita se queda en este
//     teléfono y se sube sola cuando se pueda. Del teléfono solo se quita cuando
//     la base la guardó o la rechazó de verdad (sin permiso, dato malo); con un
//     fallo pasajero (500, 503, 429, sesión vencida…) se queda y se reintenta.
//
// Cómo se engancha a js/app.js (cuatro llamadas, nada más):
//   MXP_REPASO.fichaHTML(p, ctx)  → el bloque de la obra (debajo de «Permisos e inspecciones»)
//   MXP_REPASO.enInicio(ctx)      → la tarjeta del inicio si hay una inspección cerca
//   MXP_REPASO.salir()            → al cerrar la sesión
//   ctx = { usuario, inspecciones, eventos, proyectos, avisar }
// Los textos van en español; js/i18n.js los pasa a inglés (bloque «O-H2»).
// ============================================================
(function () {
  "use strict";

  // ---------- Las listas. «id» no se cambia nunca: es lo que se guarda. ----------
  const LISTAS = {
    underground: {
      nombre: "Underground",
      cuando: "Antes de tapar la zanja o de echar la losa",
      puntos: [
        { id: "u-permiso", t: "El permiso y los planos aprobados están en la obra, a la mano.", ref: "" },
        { id: "u-hondo", t: "La zanja tiene su profundidad, medida con la cinta: tubo de PVC a 18 pulgadas, tubo rígido de metal a 6, cable UF directo a 24.", ref: "NEC 300.5(A)" },
        { id: "u-tubo", t: "El tubo es el correcto y está bien pegado: PVC Schedule 80 donde sale de la tierra o le pueden dar golpes, y todas las uniones con pegamento.", ref: "NEC 300.5(D)(4), 352.48" },
        { id: "u-curvas", t: "Entre caja y caja no hay más de 360 grados de curvas (cuatro codos de 90).", ref: "NEC 352.26" },
        { id: "u-cable", t: "El cable es para lugar mojado (THWN o XHHW dentro del tubo, o UF). Nada de Romex (NM) dentro de un tubo enterrado.", ref: "NEC 300.5(B), 334.12(B)(4)" },
        { id: "u-verde", t: "Cada tubo de PVC lleva su cable de tierra (verde) del calibre que toca (menos el tubo de los cables del servicio, que no lo lleva).", ref: "NEC 352.60, 250.122" },
        { id: "u-expansion", t: "La subida de PVC al medidor o al panel lleva junta de expansión donde el suelo se puede mover.", ref: "NEC 300.5(J), 352.44" },
        { id: "u-electrodo", t: "La tierra de la casa está lista y a la vista: el acero del cimiento (Ufer) con su cable, o las dos varillas separadas 6 pies o más.", ref: "NEC 250.52(A)(3), 250.53(A)" },
        { id: "u-losa", t: "Los tubos que quedan bajo la losa salen donde dice el plano, están amarrados y tienen la boca tapada para que no les entre concreto.", ref: "NEC 300.5, 110.12" },
        { id: "u-cinta", t: "Si son los cables del servicio: la cinta de aviso está lista para ir 12 pulgadas por encima de ellos.", ref: "NEC 300.5(D)(3)" },
        { id: "u-piscina", t: "Si hay piscina o spa: el cable de cobre #8 que une todo el metal (bonding) está puesto y a la vista.", ref: "NEC 680.26" },
        { id: "u-relleno", t: "La zanja sigue abierta para el inspector y el relleno no trae piedras ni escombro.", ref: "NEC 300.5(F)" },
        { id: "u-fotos", t: "Fotos de toda la zanja con la cinta métrica dentro, subidas a la obra antes de tapar.", ref: "" }
      ]
    },
    rough: {
      nombre: "Rough",
      cuando: "Antes de que pongan el aislamiento y el drywall",
      puntos: [
        { id: "r-permiso", t: "El permiso y los planos aprobados están en la obra, a la mano.", ref: "" },
        { id: "r-cajas", t: "Las cajas están firmes y salen lo justo para el grosor del drywall (a ras; nunca más de un cuarto de pulgada hundidas).", ref: "NEC 314.20, 314.23" },
        { id: "r-alturas", t: "Las alturas de las cajas son parejas y son las del plano; las tomas del mostrador de cocina quedan a no más de 20 pulgadas sobre el mostrador.", ref: "NEC 210.52(C)(3)" },
        { id: "r-tomas", t: "Hay tomas donde toca: en la pared, ningún punto a más de 6 pies de una toma (toda pared de 2 pies o más lleva la suya); en el mostrador de cocina, ningún punto a más de 24 pulgadas de una toma; baño a menos de 3 pies del lavamanos; garaje, lavandería, pasillo y exterior delante y detrás.", ref: "NEC 210.52" },
        { id: "r-circuitos", t: "Están los circuitos de 20 amperios que se piden: dos para el mostrador de cocina, uno de lavandería, uno de baños y uno de garaje.", ref: "NEC 210.11(C)" },
        { id: "r-grapas", t: "El cable está grapado: a 12 pulgadas de cada caja (8 si es caja plástica sencilla) y cada 4 pies y medio. El tubo y el MC, con sus soportes.", ref: "NEC 334.30, 314.17, 358.30, 330.30" },
        { id: "r-placas", t: "Hay placa de acero donde el hueco queda a menos de 1¼ pulgadas del borde del poste.", ref: "NEC 300.4(A)" },
        { id: "r-largo", t: "En cada caja quedan 6 pulgadas de cable libre o más, y el forro del cable entra un cuarto de pulgada en la caja.", ref: "NEC 300.14, 314.17" },
        { id: "r-llenado", t: "Ninguna caja va sobrecargada de cables para su tamaño.", ref: "NEC 314.16" },
        { id: "r-tierras", t: "Las tierras están unidas en cada caja, y las cajas de metal tienen su tornillo o clip verde.", ref: "NEC 250.148" },
        { id: "r-afci", t: "Cada circuito está marcado en el panel, y ya está claro cuáles llevan AFCI y cuáles GFCI.", ref: "NEC 210.12, 210.8" },
        { id: "r-abanico", t: "Las cajas de los ventiladores de techo son de las marcadas para ventilador.", ref: "NEC 314.27(C)" },
        { id: "r-panel", t: "El panel tiene su espacio libre (30 pulgadas de ancho, 36 de fondo y 6 pies y medio de alto) y no está en un baño ni en un clóset de ropa.", ref: "NEC 110.26, 240.24" },
        { id: "r-fuego", t: "Los huecos que pasan de un piso a otro o por la placa de arriba están sellados con sellador contra fuego.", ref: "NEC 300.21" },
        { id: "r-humo", t: "Está el cable de los detectores de humo (unidos entre sí): cada cuarto, el pasillo de los cuartos y cada piso.", ref: "FBC R314" },
        { id: "r-bonding", t: "El puente de tierra (bonding) de la tubería de agua de metal y del gas está puesto o tiene su cable listo.", ref: "NEC 250.104" },
        { id: "r-fotos", t: "Fotos de cada pared y cada techo, subidas a la obra antes de que tapen.", ref: "" }
      ]
    },
    servicio: {
      nombre: "Servicio / power release",
      cuando: "Antes de pedir la inspección del servicio o la corriente a la compañía",
      puntos: [
        { id: "s-permiso", t: "El permiso está en la obra y el número de la casa se ve desde la calle.", ref: "" },
        { id: "s-medidor", t: "La caja del medidor está a la altura que pide la compañía eléctrica (el centro entre 5 y 6 pies) y bien sujeta.", ref: "TECO / Duke" },
        { id: "s-aereo", t: "Si el servicio es aéreo: el mástil está firme, con su gota (drip loop) y a la altura mínima (10 pies; 12 sobre la entrada de autos).", ref: "NEC 230.24(B), 230.28, 230.54" },
        { id: "s-emergencia", t: "En casas: el desconectivo de emergencia está AFUERA, a la vista, con su rótulo «EMERGENCY DISCONNECT».", ref: "NEC 230.85" },
        { id: "s-espacio", t: "Frente al panel y al desconectivo hay espacio libre: 30 pulgadas de ancho, 36 de fondo y 6 pies y medio de alto, sin nada guardado.", ref: "NEC 110.26" },
        { id: "s-calibre", t: "El calibre de los cables del servicio y el breaker principal van con los amperios (para 200 A: 2/0 de cobre o 4/0 de aluminio).", ref: "NEC 310.12, 230.79" },
        { id: "s-varillas", t: "La tierra está completa: dos varillas de 8 pies separadas 6 pies o más (o el Ufer), cable #6 de cobre a las varillas (#4 al Ufer) y abrazaderas de las que se pueden enterrar.", ref: "NEC 250.52, 250.53, 250.66, 250.70" },
        { id: "s-agua", t: "El bonding de la tubería de agua de metal y del gas está hecho y se ve.", ref: "NEC 250.104" },
        { id: "s-intersistema", t: "Está la barra para unir el cable, el teléfono y el internet junto al servicio.", ref: "NEC 250.94" },
        { id: "s-neutro", t: "El neutro y la tierra se unen SOLO en el desconectivo del servicio (tornillo o puente verde puesto). En los subpaneles van separados.", ref: "NEC 250.24, 250.28, 408.40" },
        { id: "s-torque", t: "Los terminales están apretados con torquímetro al valor de la etiqueta.", ref: "NEC 110.14(D)" },
        { id: "s-sobretension", t: "En casas: el protector contra sobretensiones (SPD) está puesto en el servicio.", ref: "NEC 230.67" },
        { id: "s-huecos", t: "No queda ningún hueco abierto en el panel ni en la caja del medidor, y todos los conectores y bushings están puestos.", ref: "NEC 110.12(A), 300.4(G)" },
        { id: "s-seguro", t: "Nada con corriente queda al aire: los circuitos sin terminar con el breaker apagado y los cables sueltos con su tuerca, dentro de una caja con tapa.", ref: "NEC 110.27" },
        { id: "s-directorio", t: "El panel tiene su tapa con todos los tornillos y el directorio de lo que ya tiene corriente.", ref: "NEC 408.4" },
        { id: "s-fotos", t: "Fotos del panel abierto, de las varillas y de las abrazaderas antes de tapar la tierra.", ref: "" }
      ]
    },
    final: {
      nombre: "Final",
      cuando: "Antes de pedir la inspección final",
      puntos: [
        { id: "f-permiso", t: "El permiso está en la obra y las inspecciones de antes (rough, servicio) ya pasaron.", ref: "" },
        { id: "f-gfci", t: "Hay GFCI donde toca y cada uno disparó con su botón: baños, mostrador de cocina, garaje, exteriores, lavandería, a 6 pies de un fregadero, tina o ducha, y el lavaplatos. También las tomas de 240 voltios de la secadora y de la estufa cuando están en esos sitios. Si el permiso va con el NEC 2023: todas las tomas de la cocina, y la secadora, la estufa, el horno y el microondas en cualquier sitio.", ref: "NEC 210.8(A), 210.8(D), 422.5" },
        { id: "f-afci", t: "Hay AFCI en los circuitos de 15 y 20 amperios de cuartos, sala, comedor, cocina, pasillos, clósets y lavandería, y cada uno disparó con su botón.", ref: "NEC 210.12" },
        { id: "f-tomas", t: "Las tomas son a prueba de niños (TR); las de afuera son para intemperie (WR) con tapa de las que cierran con el cable puesto.", ref: "NEC 406.12, 406.9" },
        { id: "f-directorio", t: "El directorio del panel está completo, se lee y dice qué es cada breaker («Cuarto 2, tomas», no solo «tomas»).", ref: "NEC 408.4(A)" },
        { id: "f-panel", t: "El panel tiene su tapa con todos los tornillos (los del fabricante, de punta roma), sin huecos abiertos y con breakers de los que acepta ese panel.", ref: "NEC 408.7, 110.12(A), 110.3(B)" },
        { id: "f-tapas", t: "Todas las tapas y placas están puestas con sus tornillos, y no queda ninguna caja abierta (tampoco en el ático).", ref: "NEC 314.25, 406.6" },
        { id: "f-tierra", t: "Tierra y bonding: el probador da bien en las tomas (polaridad y tierra), y el bonding del agua y del gas se ve.", ref: "NEC 250.104, 406.4" },
        { id: "f-luces", t: "Las lámparas y los ventiladores están firmes y con sus focos; las de clóset y las de la ducha son del tipo que toca.", ref: "NEC 410.16, 410.10(D)" },
        { id: "f-equipos", t: "Cada equipo fijo (aire, calentador de agua) tiene su desconectivo a la vista y el breaker que dice su placa.", ref: "NEC 440.14, 422.31" },
        { id: "f-humo", t: "Los detectores de humo y de monóxido están puestos, unidos entre sí y probados.", ref: "FBC R314, R315" },
        { id: "f-exterior", t: "Afuera: las cajas están selladas contra el agua, hay toma delante y detrás, y luz en cada puerta de salida.", ref: "NEC 210.52(E), 210.70(A)(2), 314.15" },
        { id: "f-probado", t: "Todo se probó con corriente: cada interruptor, cada toma, los de tres vías y los dimmers. Ningún breaker se dispara.", ref: "" },
        { id: "f-limpio", t: "El panel y las cajas están limpios por dentro (sin pintura ni yeso) y el inspector tiene paso libre, con escalera si hay ático.", ref: "NEC 110.12(B), 110.26" },
        { id: "f-fotos", t: "Fotos del panel abierto y cerrado con su directorio, subidas a la obra.", ref: "" }
      ]
    }
  };
  const ORDEN = ["underground", "rough", "servicio", "final"];
  const LISTO = "_listo";

  // El tipo que Edgar escribió en la inspección («Rough», «Service», «Servicio / Panel», «Final»…) → qué lista le toca
  function listaDeTipo(tipo) {
    const t = String(tipo || "").toLowerCase();
    if (/under|subterr|zanja|slab|losa/.test(t)) return "underground";
    if (/rough/.test(t)) return "rough";
    if (/final/.test(t)) return "final";
    if (/serv|panel|power|release|meter|medidor|temp|tug/.test(t)) return "servicio";
    return null;
  }

  // Si el tipo quedó en «Inspección», la pista está en el título de su cita («Power release»…). Las mismas palabras que
  // fn_repaso_citas en el SQL: enteras, porque el título lleva también nombres de obras y de gente.
  function listaDeTitulo(titulo) {
    const t = String(titulo || "").toLowerCase();
    if (/\b(underground|ufer|slab|footer|losa|zanja)\b/.test(t)) return "underground";
    if (/\brough\b/.test(t)) return "rough";
    if (/\bfinal\b/.test(t)) return "final";
    if (/\b(service|servicio|meter|medidor|temporary|temporal|panel|power\s+release)\b/.test(t)) return "servicio";
    return null;
  }

  // ---------- Ayudantes ----------
  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const ico = n => (window.MXP_ICONO ? window.MXP_ICONO(n) : "");
  const EN = (() => { try { return localStorage.getItem("mxp_idioma") === "en"; } catch (e) { return false; } })();
  const LOCALE = EN ? "en-US" : "es-US";
  // Siempre la hora de Florida, esté donde esté el teléfono
  const cuandoBonito = iso => {
    const d = new Date(iso);
    if (isNaN(d)) return "";
    return new Intl.DateTimeFormat(LOCALE, { timeZone: "America/New_York", day: "numeric", month: "short", hour: "numeric", minute: "2-digit" }).format(d);
  };
  const diaBonito = iso => {
    const d = new Date(String(iso).slice(0, 10) + "T12:00:00Z");
    if (isNaN(d)) return "";
    return new Intl.DateTimeFormat(LOCALE, { timeZone: "UTC", weekday: "short", day: "numeric", month: "short" }).format(d);
  };
  const hoyFlorida = () => new Intl.DateTimeFormat("en-CA", { timeZone: "America/New_York", year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date());
  const masDias = (iso, n) => { const d = new Date(iso + "T12:00:00Z"); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
  const primerNombre = n => String(n || "").trim().split(/\s+/)[0] || "";
  // Un repaso es de la CITA de su inspección: si la base quita la inspección y la hace otra vez con otro número (a la cita le
  // quitan y le devuelven la palabra «inspección», o la cancelan y la reabren), o la cita se pasa a otra obra, es el mismo
  // repaso. El de una inspección apuntada a mano va por su número, y el que no tiene inspección, por su obra.
  // «r» es siempre { proy, insp, evento }.
  const clave = (de, lista, punto) => [de, lista, punto].join("|");
  const sinCita = r => (Number(r.insp) ? "i" + r.insp : "o" + r.proy);
  const claveDeRepaso = (r, lista, punto) => clave(r.evento ? "c" + r.evento : sinCita(r), lista, punto);

  // ---------- Lo guardado ----------
  let ctx = null;            // lo último que dio js/app.js
  let filas = [];            // lo que contestó la base (fn_repaso_leer)
  let citas = {};            // cómo está la cita de cada inspección programada: { cita: { estado, lista } }
  let leidoEl = 0;           // cuándo
  let leyendo = null;
  let nuevas = [];           // lo que se guardó mientras se leía (esa lectura pudo salir antes y no traerlo)
  let sinBase = false;       // a la base le falta PEGAR-PANTALLAS-NUEVAS.sql (etapa6/semana4/app-325)
  let sinSenal = false;
  let sinSubir = false;      // la base contestó con un fallo pasajero (500, 503, 429…): lo marcado espera en el teléfono
  let abierto = null;        // { proy, insp, evento, lista, fija, desde, aviso, tocado } de la hoja abierta
  let reloj = null;          // con la hoja abierta se vuelve a leer, por si otro teléfono marca la misma lista
  let enCasa = false;        // el inicio ya pidió su tarjeta
  let dueno = null;          // de quién es lo que hay en memoria (se vacía al cambiar de persona)

  // En el teléfono va lo de cada persona con su llave: lo que Jian dejó sin subir no se pierde si entra Osbel, ni sube como suyo
  const LS = "mxp_repaso_local:";   // lo marcado en ESTE teléfono que la base todavía no tiene (sin señal, o falta el SQL)
  const LC = "mxp_repaso_copia:";   // lo último que contestó la base, para ver la lista sin señal
  function delTelefono(llave) {
    try { const j = JSON.parse(localStorage.getItem(llave + dueno) || "null"); return j && typeof j === "object" ? j : {}; } catch (e) { return {}; }
  }
  function alTelefono(llave, dato, de) {
    if (de) try { localStorage.setItem(llave + de, JSON.stringify(dato)); } catch (e) { /* teléfono lleno: sigue en memoria */ }
  }
  let local = {};
  const guardarCopia = () => alTelefono(LC, { filas, citas }, dueno);
  // Lo que está por subir. Lo «perdido» (su inspección ya no está) no se reintenta: espera a que su cita vuelva a salir en una lectura
  const pendientes = () => Object.values(local).some(x => !x.perdida);

  // Al entrar (o al cambiar de persona) se empieza con lo que esa persona tiene en este teléfono
  function tomar() {
    const id = ctx && ctx.usuario ? ctx.usuario.id : null;
    if (!id || id === dueno) return;
    dueno = id; leidoEl = 0; leyendo = null; sinBase = sinSenal = sinSubir = false;
    local = delTelefono(LS).marcas || {};
    for (const x of Object.values(local)) x.espero = true;
    const c = delTelefono(LC);
    filas = Array.isArray(c.filas) ? c.filas : []; citas = c.citas || {};
  }

  // Todas las marcas: las de la base y, encima, las de este teléfono que aún no subieron
  const claveDe = f => claveDeRepaso({ proy: f.proyecto_id, insp: f.inspeccion_id, evento: f.evento_id }, f.lista, f.punto);
  function mapa() {
    const m = new Map();
    for (const f of filas) m.set(claveDe(f), f);
    for (const k of Object.keys(local)) m.set(k, local[k]);
    return m;
  }
  // La marca de un punto. Si se borró la cita, la base ya la da por el número, y la app puede no haberse enterado todavía
  const marcaDe = (m, r, lista, punto) => m.get(claveDeRepaso(r, lista, punto)) || m.get(clave(sinCita(r), lista, punto));
  const masNueva = (a, b) => Date.parse(a.marcado_el) > Date.parse(b.marcado_el);
  function poner(f) {
    const k = claveDe(f), i = filas.findIndex(x => claveDe(x) === k);
    if (i < 0) filas.push(f); else if (!masNueva(filas[i], f)) filas[i] = f;
  }

  const puede = () => { const DB = window.MXP_DB; return !!dueno && !!DB && typeof DB._rpc === "function" && (!DB.haySesion || DB.haySesion()); };
  // Una petición que no contesta (señal mala) no deja a las demás esperando detrás: a los 20 segundos cuenta como sin señal
  function llamar(cual, datos) {
    let t;
    return Promise.race([window.MXP_DB._rpc(cual, datos), new Promise((_, no) => { t = setTimeout(() => no(new Error("La base no contesta")), 20000); })])
      .finally(() => clearTimeout(t));
  }
  // Por qué no se pudo, para decirlo en la hoja (sin nada esperando no hay nada que decir)
  function apuntarFallo(e) {
    if (e && e.codigo === "PGRST202") sinBase = true;
    else if (!pendientes()) return;
    else if (!e || !e.status) sinSenal = true;
    else sinSubir = true;
  }

  // Lee lo marcado. Contesta si pudo.
  function leer() {
    if (leyendo) return leyendo;
    const de = dueno;
    nuevas = [];
    leyendo = llamar("fn_repaso_leer", { p_proyecto: null }).then(r => {
      if (dueno !== de) return false;
      const j = Array.isArray(r) ? { marcas: r } : r || {};
      filas = j.marcas || [];
      citas = {}; for (const c of j.citas || []) citas[c.evento_id] = { estado: c.estado, lista: c.lista };
      for (const x of Object.values(local)) if (citas[x.evento_id]) delete x.perdida;   // volvió su inspección: ya puede subir
      nuevas.forEach(poner);
      sinBase = false; sinSenal = false;
      guardarCopia();
      return true;
    }, e => { if (dueno === de) apuntarFallo(e); return false; }).then(bien => {
      if (dueno === de) { leyendo = null; leidoEl = Date.now(); }
      return bien;
    });
    return leyendo;
  }
  function pedir(fuerza) {
    tomar();
    if (!puede() || (!fuerza && Date.now() - leidoEl < 60000)) return Promise.resolve();
    return leer().then(bien => { repintar(); if (bien) return subir(); if (!sinBase) reintentarLuego(); });
  }

  // ¿La base RECHAZÓ la marca de verdad (sin permiso, dato malo, obra que ya no existe)? Solo entonces se quita del teléfono.
  // Todo lo demás es pasajero y se reintenta: sin señal, 500, 503, 429, la sesión vencida (contesta 400 o 401), el código del
  // teléfono sin pasar (403 «MFA») o una puerta mal puesta en la base («permission denied»).
  // Y si lo que ya no está es la inspección de una CITA, tampoco se quita: la cita puede volver (cancelada y reabierta).
  const sinInspeccion = e => !!e && e.codigo === "22023" && /inspección no es de esta obra/i.test(e.crudo || "");
  const rechazo = e => !!e && e.status !== 401 && /^(42501|2[23][0-9A-Z]{3})$/.test(String(e.codigo || "")) && !/^permission denied/i.test(e.crudo || "");
  let reintento = null, espera = 30000;
  function reintentarLuego() {
    if (reintento || !pendientes()) return;
    reintento = setTimeout(() => { reintento = null; pedir(true); }, espera);
    espera = Math.min(espera * 2, 300000);
  }

  // Lo que hay que decirle a quien está marcando. Con la hoja abierta va DENTRO de ella, hasta el toque siguiente: el aviso verde de
  // la app sale detrás de la hoja y no se ve.
  function decir(texto) {
    if (abierto) { abierto.aviso = texto; repintar(); } else if (ctx && ctx.avisar) ctx.avisar(texto);
  }

  // Sube las palomitas del teléfono DE UNA EN UNA: dos toques seguidos al mismo punto llegan a la base en su orden
  let subida = null;
  const subir = () => subida || (subida = mandar());
  async function mandar() {
    await null;
    const de = dueno, mias = local;
    let otro = false, perdio = false;
    try {
      // Lo que esperó en el teléfono se compara antes con lo que hay ahora en la base: otro pudo cambiar ese punto después
      if (puede() && !sinBase && Object.values(mias).some(x => x.espero && !x.perdida) && Date.now() - leidoEl > 5000 && !(await leer())) return;
      while (dueno === de && puede() && !sinBase) {
        const k = Object.keys(mias).find(y => !mias[y].perdida), x = mias[k];
        if (!x) break;
        const f = x.espero && filas.find(y => claveDe(y) === k);
        if (f && f.por_nombre !== x.por_nombre && masNueva(f, x)) { otro = otro || f.valor !== x.valor; delete mias[k]; continue; }
        try {
          const r = await llamar("fn_repaso_marcar", { p_proyecto: x.proyecto_id, p_inspeccion: x.inspeccion_id, p_lista: x.lista, p_punto: x.punto, p_valor: x.valor, p_evento: x.evento_id });
          if (mias[k] === x) delete mias[k];                       // (si se volvió a tocar mientras subía, la marca nueva se queda)
          alTelefono(LS, { marcas: mias }, de);
          if (dueno !== de) break;
          sinSubir = false; sinSenal = false; espera = 30000;
          if (r && r.punto) { poner(r); if (leyendo) nuevas.push(r); }
          repintar();
        } catch (e) {
          if (dueno !== de) break;
          if (!rechazo(e)) { apuntarFallo(e); break; }             // se queda para luego
          if (x.evento_id && sinInspeccion(e)) { x.perdida = perdio = true; continue; }
          if (mias[k] === x) delete mias[k];                       // la base dijo que no: se deshace y se dice por qué
          if (ctx && ctx.avisar) ctx.avisar("No se pudo guardar: " + e.message, true);
        }
      }
    } finally {
      subida = null;
      for (const x of Object.values(mias)) x.espero = true;
      alTelefono(LS, { marcas: mias }, de);
      if (dueno === de) {
        guardarCopia();
        if (!pendientes()) sinSenal = sinSubir = false; else if (!sinBase) reintentarLuego();
        repintar();
        if (otro) decir("Otra persona cambió después un punto que marcaste sin señal: quedó lo último.");
        if (perdio) decir("La inspección que repasaste ya no está en el calendario: lo marcado se queda en este teléfono y se sube solo si su cita vuelve.");
      } else reintentarLuego();                                    // entró otra persona: lo suyo sube aparte
    }
  }

  // Marcar un punto: se ve al instante y se manda a la base (que apunta quién y cuándo)
  function marcar(r, punto, valor) {
    r.aviso = ""; r.tocado = punto;
    local[claveDeRepaso(r, r.lista, punto)] = { proyecto_id: r.proy, inspeccion_id: r.insp, evento_id: r.evento, lista: r.lista, punto, valor,
      por_nombre: ctx && ctx.usuario ? ctx.usuario.nombre : "", marcado_el: new Date().toISOString(), sinSubir: true };
    alTelefono(LS, { marcas: local }, dueno);
    repintar();
    return sinBase ? Promise.resolve() : subir();
  }

  // Al cerrar la sesión no queda nada en pantalla ni en memoria. Lo que no subió se queda guardado para cuando esa persona vuelva.
  function salir() {
    cerrar();
    if (dueno) try { localStorage.removeItem(LC + dueno); } catch (e) { /* nada */ }
    clearTimeout(reintento); reintento = null;
    ctx = null; dueno = null; filas = []; citas = {}; local = {}; leyendo = null; leidoEl = 0; enCasa = false;
    document.querySelectorAll(".repaso-inicio").forEach(e => e.remove());
  }

  // ---------- La cuenta de un repaso ----------
  function cuenta(r, lista) {
    const L = LISTAS[lista]; if (!L) return null;
    const m = mapa();
    let hechos = 0, ultimo = null;
    for (const p of L.puntos) {
      const x = marcaDe(m, r, lista, p.id);
      if (x && (x.valor === "si" || x.valor === "na")) { hechos++; if (!ultimo || String(x.marcado_el) > String(ultimo.marcado_el)) ultimo = x; }
    }
    const l = marcaDe(m, r, lista, LISTO);
    const completo = hechos === L.puntos.length;
    return { hechos, total: L.puntos.length, completo, listo: completo && !!l && l.valor === "si" ? l : null, ultimo };
  }
  // Cómo está la cita de una inspección. La que ya trae la app; si no la trae (el equipo no ve las de otro), lo que dijo la base
  function citaDe(i) {
    const e = i.eventoId ? ((ctx && ctx.eventos) || []).find(x => x.id === i.eventoId) : null;
    return e ? { estado: e.estadoEv, lista: listaDeTitulo(e.titulo) } : citas[i.eventoId] || {};
  }
  // La lista en la que ya hay algo palomeado (si se empezó más de una, la que lleva más)
  function listaEmpezada(r) {
    let cual = null, mas = 0;
    for (const l of ORDEN) { const n = cuenta(r, l).hechos; if (n > mas) { cual = l; mas = n; } }
    return cual;
  }
  const repasoDe = i => ({ proy: i.proyecto, insp: i.id, evento: i.eventoId || null });
  // Qué lista lleva una inspección: la de su tipo; si el tipo no lo dice, la que ya tenga algo marcado o la que pide su cita
  function listaDeInspeccion(i) {
    const porTipo = listaDeTipo(i.tipo);
    if (porTipo) return { lista: porTipo, fija: true };
    return { lista: listaEmpezada(repasoDe(i)) || citaDe(i).lista || null, fija: false };
  }
  // Primero las que vienen, por fecha; después las que ya pasaron, de la más reciente a la más vieja
  const porCercania = hoy => (a, b) => {
    const fa = a.fecha || "9999", fb = b.fecha || "9999", ida = fa < hoy;
    return ida - (fb < hoy) || (ida ? fb.localeCompare(fa) : fa.localeCompare(fb)) || Number(a.id) - Number(b.id);
  };
  function chipHTML(c) {
    if (!c || !c.hechos) return `<span class="recibo-chip repaso-chip">sin empezar</span>`;
    if (c.listo) return `<span class="recibo-chip conciliado repaso-chip">listo</span>`;
    return `<span class="recibo-chip leido repaso-chip">${c.hechos} de ${c.total}</span>`;
  }
  // El tipo lo escribe la gente y no se traduce; «Inspección» es la palabra que pone la base cuando no sabe cuál, y esa sí
  const tipoHTML = t => `<span${t === "Inspección" ? "" : " data-no-i18n"}>${esc(t)}</span>`;
  const nombreObra = id => { const p = ((ctx && ctx.proyectos) || []).find(x => x.id === id); return p ? p.nombre : ""; };

  // ---------- El bloque de la obra ----------
  function repasosDeObra(proyId) {
    const out = [];
    const todas = ((ctx && ctx.inspecciones) || []).filter(i => i.proyecto === proyId);
    // Sin nada palomeado no salen ni la de una cita cancelada ni la que ya se fue y se quedó sin resultado
    const hoy = hoyFlorida(), limite = masDias(hoy, -2);
    const cancelada = i => citaDe(i).estado === "cancelado";
    const insps = todas.filter(i => i.resultado === "programada" && (listaEmpezada(repasoDe(i)) || (!cancelada(i) && (i.fecha || "9999") >= limite)))
      .sort(porCercania(hoy));
    for (const i of insps) {
      const { lista, fija } = listaDeInspeccion(i);
      out.push({ ...repasoDe(i), lista, fija, titulo: i.tipo || "Inspección", fecha: i.fecha || "", cancelada: cancelada(i) });
    }
    // Repasos empezados sin una inspección anotada (inspección 0)
    const m = mapa();
    // Las inspecciones que ya pasaron o fallaron y tienen algo marcado: se enseñan para MIRAR (quién palomeó qué), ya no se cambian
    const hechas = todas.filter(i => i.resultado === "paso" || i.resultado === "fallo")
      .sort((a, b) => String(b.fecha || "").localeCompare(String(a.fecha || "")));
    const viejas = [];
    for (const i of hechas) {
      const l = ORDEN.find(x => LISTAS[x].puntos.some(p => { const f = marcaDe(m, repasoDe(i), x, p.id); return f && f.valor !== "no"; }));
      if (l) viejas.push({ ...repasoDe(i), lista: l, fija: true, titulo: i.tipo || "Inspección", fecha: i.fecha || "", resultado: i.resultado });
    }
    for (const l of ORDEN) {
      const r = { proy: proyId, insp: 0, evento: null };
      if (LISTAS[l].puntos.some(p => marcaDe(m, r, l, p.id))) out.push({ ...r, lista: l, fija: true, titulo: LISTAS[l].nombre, fecha: "" });
    }
    return out.concat(viejas);
  }
  function filaHTML(r, conObra) {
    const c = r.lista ? cuenta(r, r.lista) : null;
    return `<button type="button" class="repaso-fila" data-repaso-abrir data-proy="${esc(r.proy)}" data-insp="${esc(r.insp)}" data-lista="${esc(r.lista || "")}" data-fija="${r.fija ? 1 : 0}">
        <span class="repaso-fila-txt">
          <span class="repaso-fila-t">${r.insp ? tipoHTML(r.titulo) : `<span>${esc(r.titulo)}</span>`}${r.fecha && !conObra ? ` <span class="repaso-fila-f" data-no-i18n>· ${esc(diaBonito(r.fecha))}</span>` : ""}</span>
          ${conObra ? `<span class="repaso-fila-o" data-no-i18n>${esc([r.fecha ? diaBonito(r.fecha) : "", nombreObra(r.proy)].filter(Boolean).join(" · "))}</span>` : ""}
          ${r.cancelada ? `<span class="repaso-fila-o">Cita cancelada</span>` : ""}
        </span>
        ${r.resultado ? `<span class="recibo-chip ${r.resultado === "paso" ? "leido" : "devolucion"} repaso-chip">${r.resultado === "paso" ? "pasó" : "falló"}</span>` : ""}
        ${chipHTML(c)}
        <span class="repaso-fila-flecha" aria-hidden="true">›</span>
      </button>`;
  }
  function fichaDentro(proyId) {
    const rs = repasosDeObra(proyId);
    return `<h3>Repaso antes de la inspección</h3>
      <p class="repaso-nota">Antes de llamar al inspector, repasa la lista y palomea cada punto. Una inspección que falla atrasa la obra.</p>
      ${rs.filter(r => !r.resultado).map(r => filaHTML(r, false)).join("")}
      <button type="button" class="accion secundaria repaso-nuevo" data-repaso-abrir data-proy="${esc(proyId)}" data-insp="0" data-lista="" data-fija="0">Empezar un repaso</button>
      ${rs.some(r => r.resultado) ? `<p class="repaso-nota repaso-viejas">Repasos de inspecciones que ya se hicieron</p>${rs.filter(r => r.resultado).map(r => filaHTML(r, false)).join("")}` : ""}`;
  }
  function fichaHTML(p, c) {
    ctx = c || ctx;
    if (!p || !ctx || !ctx.usuario) return "";
    estilos();
    pedir();   // (antes de pintar: al entrar trae lo que hay en este teléfono)
    // Solo en las obras vivas (o si ya hay una inspección o un repaso apuntado): una obra cerrada no la necesita
    const viva = ["aprobado", "ejecucion", "pausa"].includes(p.estado);
    if (!viva && !repasosDeObra(p.id).length) return "";
    return `<div class="detalle-seccion repaso-ficha" id="ficha-repaso" data-repaso-ficha="${esc(p.id)}">${fichaDentro(p.id)}</div>`;
  }

  // ---------- La tarjeta del inicio: solo si hay una inspección cerca ----------
  function cercanas() {
    if (!ctx || !ctx.usuario) return [];
    const hoy = hoyFlorida(), desde = masDias(hoy, -2), hasta = masDias(hoy, 7);
    return ((ctx.inspecciones) || []).filter(i => i.resultado === "programada" && i.proyecto && i.fecha && i.fecha >= desde && i.fecha <= hasta);
  }
  // Las citas canceladas no salen, ni las marcadas «hecha»: ese inspector ya vino
  function proximas() {
    return cercanas().filter(i => !["cancelado", "hecho"].includes(citaDe(i).estado))
      .sort(porCercania(hoyFlorida()))
      .map(i => { const { lista, fija } = listaDeInspeccion(i); return { ...repasoDe(i), lista, fija, titulo: i.tipo || "Inspección", fecha: i.fecha }; });
  }
  // Solo se le pregunta a la base si hay para qué: la hoja o una obra en pantalla, algo guardado en el teléfono, o una inspección cerca
  const hayPara = () => !!abierto || Object.keys(local).length > 0 || cercanas().length > 0 || !!document.querySelector("[data-repaso-ficha]");
  function pintarInicio() {
    const quitar = () => document.querySelectorAll(".repaso-inicio").forEach(e => e.remove());
    const rs = proximas();
    if (!rs.length) return quitar();
    const campo = !ctx.usuario.finanzas;
    const caja = document.getElementById(campo ? "inicio-hoy" : "inicio-inspecciones");
    if (!caja) return quitar();
    const html = `${campo ? `<h2 class="label-cu hoy-titulo">Repaso antes de la inspección</h2>` : `<div class="inicio-card-titulo">Repaso antes de la inspección</div>`}
      ${rs.map(r => filaHTML(r, true)).join("")}`;
    const ya = caja.querySelector(".repaso-inicio");
    if (ya && ya._repaso === html) return;
    quitar();
    const div = document.createElement("div");
    div.className = campo ? "card card-white hoy-card repaso-inicio" : "inicio-card repaso-inicio";
    cambiarHTML(div, html);
    caja.appendChild(div);
  }
  function enInicio(c) {
    ctx = c || ctx;
    if (!ctx || !ctx.usuario) return;
    enCasa = true;
    estilos();
    tomar();   // (antes de pintar: al entrar trae lo que hay en este teléfono)
    if (hayPara()) pedir();
    pintarInicio();
  }

  // ---------- La hoja con la lista ----------
  function hojaDentro() {
    const a = abierto;
    const L = a.lista ? LISTAS[a.lista] : null;
    const m = mapa();
    const insp = a.insp ? ((ctx.inspecciones || []).find(i => a.evento ? i.eventoId === a.evento : String(i.id) === String(a.insp)) || null) : null;
    const sub = [`<span data-no-i18n>${esc(nombreObra(insp ? insp.proyecto : a.proy))}</span>`, insp ? tipoHTML(insp.tipo || "Inspección") + (insp.fecha ? `<span data-no-i18n> · ${esc(diaBonito(insp.fecha))}</span>` : "") : ""].filter(Boolean).join(" — ");
    const ro = !!a.soloMirar;
    const elegir = a.fija ? "" : `<div class="repaso-tipos" role="group" aria-label="Tipo de inspección">
        ${ORDEN.map(l => `<button type="button" class="repaso-tipo${a.lista === l ? " activo" : ""}" data-repaso-lista="${l}" aria-pressed="${a.lista === l}">${esc(LISTAS[l].nombre)}</button>`).join("")}
      </div>`;
    let cuerpo = `<p class="repaso-nota">Elige qué inspección vas a pedir.</p>`;
    if (L) {
      const c = cuenta(a, a.lista);
      const pct = Math.round((100 * c.hechos) / c.total);
      const puntos = L.puntos.map(p => {
        const x = marcaDe(m, a, a.lista, p.id);
        const v = x ? x.valor : "no";
        const quien = x && v !== "no" ? `${primerNombre(x.por_nombre)} · ${cuandoBonito(x.marcado_el)}` : "";
        return `<div class="repaso-punto${v === "si" ? " hecho" : v === "na" ? " na" : ""}" data-punto="${esc(p.id)}">
            <button type="button" class="repaso-toque" data-repaso-marca="${v === "si" ? "no" : "si"}" aria-pressed="${v === "si"}"${ro ? " disabled" : ""}>
              <span class="repaso-caja" aria-hidden="true">${v === "si" ? ico("check") : ""}</span>
              <span class="repaso-txt">
                <span class="repaso-t">${esc(p.t)}</span>
                ${p.ref ? `<span class="repaso-ref" data-no-i18n>${esc(p.ref)}</span>` : ""}
                ${v === "na" ? `<span class="repaso-quien"><span>No aplica en esta obra</span><span data-no-i18n> · ${esc(quien)}</span></span>` : ""}
                ${v === "si" ? `<span class="repaso-quien" data-no-i18n>${esc(quien)}</span>` : ""}
                ${x && x.sinSubir && (x.espero || sinBase) && v !== "no" ? `<span class="repaso-quien repaso-espera">Guardado en este teléfono</span>` : ""}
                ${ro && v === "no" ? `<span class="repaso-quien repaso-espera">sin marcar</span>` : ""}
              </span>
            </button>
            ${ro ? "" : `<button type="button" class="repaso-na" data-repaso-marca="${v === "na" ? "no" : "na"}" aria-pressed="${v === "na"}">No aplica</button>`}
          </div>`;
      }).join("");
      const pie = c.listo
        ? `<div class="repaso-listo"><strong>Listo para llamar al inspector</strong><span data-no-i18n>${esc(primerNombre(c.listo.por_nombre))} · ${esc(cuandoBonito(c.listo.marcado_el))}</span></div>`
        : ro ? ""
        : `<button type="button" class="accion repaso-cerrar-lista" data-repaso-listo${c.completo ? "" : " disabled"}>Listo para llamar al inspector</button>
           ${c.completo ? "" : `<p class="repaso-nota">Se enciende cuando cada punto esté palomeado o marcado «No aplica».</p>`}`;
      cuerpo = `<p class="repaso-cuando">${esc(L.cuando)}</p>
        <div class="repaso-barra" role="progressbar" aria-valuemin="0" aria-valuemax="${c.total}" aria-valuenow="${c.hechos}"><i style="width:${pct}%"></i></div>
        <p class="repaso-cuenta">${c.hechos} de ${c.total}</p>
        <div class="repaso-puntos">${puntos}</div>
        ${pie}`;
    }
    // El aviso va abajo y se queda a la vista: arriba no se veía con la lista bajada, y al salir empujaba los puntos y el toque
    // siguiente caía en otro
    const dice = a.aviso ? a.aviso
      : sinBase ? "Por ahora lo marcado se guarda solo en este teléfono: a la base le falta un paso que pone Edgar."
      : sinSenal && pendientes() ? "Sin señal: lo marcado se queda en este teléfono y se sube solo cuando vuelva."
      : sinSubir && pendientes() ? "No se pudo subir todavía: lo marcado se queda en este teléfono y se sube solo en un rato." : "";
    const aviso = dice ? `<p class="repaso-aviso repaso-a-la-vista">${esc(dice)}</p>` : "";
    const mirar = !ro ? "" : `<p class="repaso-aviso repaso-mirar">${insp && insp.resultado === "fallo"
      ? "Esta inspección falló. El repaso se puede mirar, pero ya no se cambia. La reinspección empieza con su repaso en blanco."
      : "Esta inspección ya pasó. El repaso se puede mirar, pero ya no se cambia."}</p>`;
    return `<div class="hoja-asa" aria-hidden="true"></div>
      <h2 class="hoja-app-titulo">Repaso antes de la inspección</h2>
      <p class="repaso-sub">${sub}</p>
      ${elegir}${mirar}${cuerpo}${aviso}
      <button type="button" class="btn btn-white repaso-salir" data-repaso-salir>Cerrar</button>`;
  }
  function abrir(proy, insp, lista, fija) {
    if (!ctx || !ctx.usuario) return;
    cerrar();
    const laInsp = Number(insp) ? (ctx.inspecciones || []).find(i => String(i.id) === String(insp)) : null;
    abierto = { proy, insp: Number(insp) || 0, evento: laInsp ? laInsp.eventoId || null : null, lista: LISTAS[lista] ? lista : null, fija: !!fija && !!LISTAS[lista] };
    // Una inspección que ya pasó o falló: su repaso se mira, no se cambia (lo decide el dato de la obra, no el botón)
    abierto.soloMirar = !!laInsp && (laInsp.resultado === "paso" || laInsp.resultado === "fallo");
    const dlg = document.createElement("dialog");
    dlg.className = "modal hoja repaso-hoja";
    dlg.setAttribute("aria-label", "Repaso antes de la inspección");
    dlg.innerHTML = `<div class="repaso-hoja-dentro">${hojaDentro()}</div>`;
    document.body.appendChild(dlg);
    dlg.addEventListener("click", ev => { if (ev.target === dlg) cerrar(); });
    const esta = abierto;   // (el «close» llega un poco después: no puede cerrar la hoja que se haya abierto mientras tanto)
    dlg.addEventListener("close", () => { dlg.remove(); if (abierto === esta) cerrar(); });
    try { dlg.showModal(); } catch (e) { dlg.setAttribute("open", ""); }
    abierto.desde = performance.now();
    pedir(true);
    reloj = setInterval(() => { if (!document.hidden) pedir(true); }, 20000);
  }
  function cerrar() {
    clearInterval(reloj);
    abierto = null;
    document.querySelectorAll("dialog.repaso-hoja").forEach(d => { try { d.close(); } catch (e) { /* ya estaba cerrada */ } d.remove(); });
  }

  // Todo lo mío que esté en pantalla se vuelve a pintar con lo último (y solo si cambió). Con el dedo puesto se espera a que lo
  // levante: si el botón se cambia por otro a mitad del toque, el toque se pierde.
  let dedo = false, falta = false, soltar = null;
  function cambiarHTML(el, html) { if (el._repaso === html) return false; el._repaso = html; el.innerHTML = html; return true; }
  function repintar() {
    if (dedo) { falta = true; return; }
    falta = false;
    document.querySelectorAll("[data-repaso-ficha]").forEach(el => cambiarHTML(el, fichaDentro(el.dataset.repasoFicha)));
    if (enCasa) pintarInicio();
    const d = document.querySelector("dialog.repaso-hoja .repaso-hoja-dentro");
    if (d && abierto) {
      // La lista no se corre debajo del dedo: el toque siguiente caería en otro punto. Al volver la señal, a cada punto se le quita
      // su «Guardado en este teléfono» y todo lo de abajo subía. El que se queda quieto es el último que se tocó, o el primero que se ve.
      const hoja = d.parentElement, donde = hoja.scrollTop, marco = hoja.getBoundingClientRect();
      const alto = id => { const e = id && d.querySelector(`.repaso-punto[data-punto="${id}"]`); return e ? e.getBoundingClientRect() : null; };
      const seVe = id => { const c = alto(id); return !!c && c.bottom > marco.top && c.top < marco.bottom; };
      const quieto = seVe(abierto.tocado) ? abierto.tocado : donde > 0 && abierto.lista ? (LISTAS[abierto.lista].puntos.find(p => seVe(p.id)) || {}).id : null;
      const estaba = alto(quieto);
      const foco = document.activeElement && document.activeElement.closest ? document.activeElement.closest(".repaso-punto") : null;
      const cual = foco ? [foco.dataset.punto, document.activeElement.classList.contains("repaso-na") ? ".repaso-na" : ".repaso-toque"] : null;
      if (!cambiarHTML(d, hojaDentro())) return;
      hoja.scrollTop = donde;
      const esta = alto(quieto);
      if (estaba && esta) hoja.scrollTop += esta.top - estaba.top;
      if (cual) { const b = d.querySelector(`.repaso-punto[data-punto="${cual[0]}"] ${cual[1]}`); if (b) b.focus({ preventScroll: true }); }
    }
  }

  document.addEventListener("pointerdown", ev => {
    if (ev.target && ev.target.closest && ev.target.closest("dialog.repaso-hoja, .repaso-inicio, .repaso-ficha")) { clearTimeout(soltar); dedo = true; }
  }, true);
  for (const que of ["pointerup", "pointercancel"]) document.addEventListener(que, () => {
    if (dedo) { clearTimeout(soltar); soltar = setTimeout(() => { dedo = false; if (falta) repintar(); }, 150); }   // (el «click» llega antes)
  }, true);

  // Un solo oído para todo: los botones llevan data-repaso-…
  document.addEventListener("click", ev => {
    dedo = false;
    const t = ev.target && ev.target.closest ? ev.target : null; if (!t) return;
    // El segundo toque de un doble toque no es para la hoja: cae en el punto que acaba de salir debajo del dedo y lo dejaba
    // palomeado con el nombre de quien solo quería abrirla (igual al elegir la lista). El mismo medio segundo que «Antes / Después»
    if (abierto && ev.timeStamp - abierto.desde < 500) { ev.preventDefault(); ev.stopPropagation(); return; }
    const ab = t.closest("[data-repaso-abrir]");
    if (ab) { ev.preventDefault(); ev.stopPropagation(); abrir(ab.dataset.proy, ab.dataset.insp, ab.dataset.lista, ab.dataset.fija === "1"); return; }
    if (!abierto || !t.closest("dialog.repaso-hoja")) return;
    if (t.closest("[data-repaso-salir]")) { cerrar(); return; }
    const tipo = t.closest("[data-repaso-lista]");
    if (tipo && !abierto.fija) { abierto.lista = tipo.dataset.repasoLista; abierto.desde = performance.now(); repintar(); return; }
    const a = abierto;
    if (a.soloMirar) return;
    const mc = t.closest("[data-repaso-marca]");
    if (mc && a.lista) {
      const punto = mc.closest(".repaso-punto").dataset.punto, valor = mc.dataset.repasoMarca;
      // Si se desmarca un punto de un repaso que ya estaba «listo», deja de estarlo
      const c = cuenta(a, a.lista);
      marcar(a, punto, valor);
      if (valor === "no" && c && c.listo) marcar(a, LISTO, "no");
      return;
    }
    if (t.closest("[data-repaso-listo]") && a.lista) {
      const c = cuenta(a, a.lista);
      // El aviso verde, solo si la base lo guardó
      if (c && c.completo) marcar(a, LISTO, "si").then(() => {
        const l = cuenta(a, a.lista).listo;
        if (ctx && ctx.avisar && l && !l.sinSubir) ctx.avisar("Repaso completo: ya se puede llamar al inspector.");
      });
    }
  }, true);
  window.addEventListener("online", () => { if (dueno && hayPara()) pedir(true); });
  // Al volver a la app (el teléfono estaba en el bolsillo), se lee lo último y se sube lo que quedó esperando
  document.addEventListener("visibilitychange", () => { if (!document.hidden && dueno && hayPara()) pedir(!!abierto || pendientes()); });

  // ---------- Los estilos (con los colores y tamaños de «Cobre y luz»; nada fijo aquí) ----------
  function estilos() {
    if (document.getElementById("repaso-estilos")) return;
    const s = document.createElement("style");
    s.id = "repaso-estilos";
    s.textContent = `
.repaso-nota { font-size: var(--fs-3); color: var(--mp-ink-2); line-height: 1.45; margin: 0 0 .5rem; }
.repaso-fila { display: flex; align-items: center; gap: .6rem; width: 100%; min-height: 56px; box-sizing: border-box; padding: .45rem .65rem; margin-bottom: .4rem;
  border: 1px solid var(--mp-line); border-radius: 10px; background: var(--mp-card); color: var(--mp-ink); font: inherit; text-align: left; cursor: pointer; }
.repaso-fila-txt { flex: 1; min-width: 0; display: grid; gap: 1px; }
.repaso-fila-t { font-size: var(--fs-5); font-weight: 700; overflow-wrap: anywhere; }
.repaso-fila-f { font-weight: 600; color: var(--mp-ink-2); }
.repaso-fila-o { font-size: var(--fs-3); color: var(--mp-ink-2); overflow-wrap: anywhere; }
.repaso-fila-flecha { color: var(--cu-dark); font-size: var(--fs-7); font-weight: 700; line-height: 1; }
.repaso-chip { flex: none; white-space: nowrap; }
.repaso-nuevo { width: 100%; }
.repaso-inicio .repaso-fila:last-child { margin-bottom: 0; }
.modal.hoja.repaso-hoja { max-height: 92vh; }
@media (min-width: 1024px) { .modal.hoja.repaso-hoja { width: 560px; } }
.repaso-hoja-dentro { padding: 1rem 1rem 1.1rem; display: grid; gap: .55rem; }
.repaso-sub { margin: -.3rem 0 0; font-size: var(--fs-4); color: var(--mp-ink-2); overflow-wrap: anywhere; }
.repaso-cuando { margin: 0; font-size: var(--fs-4); font-weight: 700; color: var(--cu-dark); }
.repaso-tipos { display: grid; grid-template-columns: 1fr 1fr; gap: .4rem; }
.repaso-tipo { min-height: var(--tap); padding: .4rem .5rem; border: 1px solid var(--mp-line); border-radius: 10px; background: var(--mp-card); color: var(--mp-ink);
  font: inherit; font-size: var(--fs-3); font-weight: 700; cursor: pointer; }
.repaso-tipo.activo { border-color: var(--cu); background: var(--mp-sky-1); color: var(--cu-dark); box-shadow: inset 0 0 0 1px var(--cu); }
.repaso-barra { height: 8px; border-radius: 99px; background: var(--mp-sky-3); overflow: hidden; }
.repaso-barra i { display: block; height: 100%; border-radius: 99px; background: var(--cu); transition: width .2s var(--mp-ease); }
.repaso-cuenta { margin: -.25rem 0 0; font-size: var(--fs-3); font-weight: 700; color: var(--mp-ink-2); }
.repaso-puntos { display: grid; gap: .4rem; }
.repaso-punto { display: flex; align-items: stretch; gap: .35rem; border: 1px solid var(--mp-line); border-radius: 12px; background: var(--mp-card); }
.repaso-punto.hecho { border-color: var(--mp-ok-bd); background: var(--mp-ok-bg); }
.repaso-punto.na { background: var(--mp-sky-1); }
.repaso-toque { flex: 1; min-width: 0; display: flex; align-items: flex-start; gap: .6rem; min-height: 56px; padding: .55rem .2rem .55rem .6rem;
  border: 0; background: transparent; color: var(--mp-ink); font: inherit; text-align: left; cursor: pointer; }
.repaso-caja { flex: none; width: 28px; height: 28px; margin-top: 1px; box-sizing: border-box; border: 2px solid var(--mp-ink-3); border-radius: 8px; background: var(--mp-white);
  display: grid; place-items: center; color: var(--mp-white); }
.repaso-caja .ico { width: 18px; height: 18px; margin: 0; }
.repaso-punto.hecho .repaso-caja { border-color: var(--mp-ok); background: var(--mp-ok); }
.repaso-txt { display: grid; gap: 2px; min-width: 0; }
.repaso-t { font-size: var(--fs-4); line-height: 1.4; overflow-wrap: anywhere; }
.repaso-punto.na .repaso-t { color: var(--mp-ink-2); }
.repaso-ref { font-size: var(--fs-small); color: var(--mp-ink-3); font-family: var(--mono, inherit); }
.repaso-quien { font-size: var(--fs-small); font-weight: 700; color: var(--mp-ok); }
.repaso-punto.na .repaso-quien { color: var(--mp-ink-2); }
.repaso-quien.repaso-espera { color: var(--mp-warn-tx); font-weight: 600; }
.repaso-na { flex: none; width: 64px; min-height: var(--tap); padding: .3rem; border: 0; border-left: 1px solid var(--mp-line); border-radius: 0 12px 12px 0; background: transparent;
  color: var(--mp-ink-2); font: inherit; font-size: var(--fs-small); font-weight: 700; line-height: 1.2; cursor: pointer; }
.repaso-na[aria-pressed="true"] { background: var(--mp-sky-3); color: var(--mp-ink); }
.repaso-aviso { margin: 0; padding: .5rem .65rem; border: 1px solid var(--mp-warn-bd); border-radius: 10px; background: var(--mp-warn-bg); color: var(--mp-warn-tx); font-size: var(--fs-3); line-height: 1.4; }
.repaso-a-la-vista { position: sticky; bottom: calc(.5rem + env(safe-area-inset-bottom, 0px)); z-index: 1; box-shadow: var(--mp-shadow-lg); }
.repaso-toque[disabled] { cursor: default; opacity: 1; }
.repaso-viejas { margin: .6rem 0 .35rem; font-weight: 700; }
.repaso-cerrar-lista { width: 100%; min-height: 52px; }
.repaso-cerrar-lista[disabled] { opacity: .5; cursor: default; }
.repaso-listo { display: grid; gap: 2px; padding: .7rem .8rem; border: 1px solid var(--mp-ok-bd); border-radius: 12px; background: var(--mp-ok-bg); color: var(--mp-ok); }
.repaso-listo strong { font-size: var(--fs-5); }
.repaso-listo span { font-size: var(--fs-3); font-weight: 600; }
.repaso-salir { width: 100%; }
`;
    document.head.appendChild(s);
  }

  window.MXP_REPASO = {
    fichaHTML, enInicio, abrir, cerrar, salir,
    // para las pruebas y para quien quiera leer las listas
    listas: LISTAS, orden: ORDEN, listaDeTipo, listaDeTitulo, cuenta,
    _estado: () => ({ filas: filas.slice(), local: Object.assign({}, local), citas, sinBase, sinSenal, sinSubir, abierto }),
    _subir: () => subir(), _leer: () => pedir(true)
  };
})();
