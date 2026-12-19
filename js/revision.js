/* ============================================================================
   REVISIÓN DEL CONTEO (P1, 17/12) — lo que Claude revisó del conteo de Planos
   ============================================================================
   Claude lee el conteo que Planos mandó al estimador y lo compara con las hojas.
   Pregunta lo que no cuadra (eso lo arregla Edgar en Planos) y PROPONE solo lo
   que ninguna regla sabe: sleeves, firestop, perforación, soportes especiales y
   pruebas especiales, con su razón, la hoja y las horas POR UNIDAD (nunca por
   hombre). Nunca lleva precio: no hay campo para eso.

   Este archivo es PURO, como js/alcance.js: entra un dato, sale un dato. No toca
   la pantalla, ni la base, ni la red. Lo usa la tarjeta «Revisión del conteo
   (Claude)» del estimado (js/app.js) y, en la fase 2, el cerebro, con la misma
   puerta. El contrato es docs/DUENOS-CONTEO.md (max-power-app), y manda:
     lee(texto)                    → el bloque MXP-REVISION v1 leído, o por qué no (§5)
     baseDe(items, estEnsambles)   → la versión del conteo (§8)
     comparaBase(a, b)             → ¿es el mismo conteo? (como números)
     guardia(prop, ctx)            → la puerta: ¿de quién es esto? (§4)
     prepara(bloque, ctx)          → cada propuesta con su pareja del catálogo (§6)
     estCongelado(est)             → la tarjeta solo se lee (§7.3)
   y lo que la tarjeta necesita para no repetir lógica: alPegar, guardable,
   estado, renglon, textoAviso, horaUTC, horaLocal, frena, sinDinero.
   (17/12, .2) Los arreglos de la revisión adversaria: lo ya pagado fuera de los renglones y lo que no
   incluye el estimado (avisos «allowance» y «excluido», que frenan el «si» del chat), grúa y x-ray/GPR
   en Otros gastos, la pareja de una prueba especial con palabra fuerte, la medida, y «¿Ya va en …?»
   de las pruebas. Ver DUENOS-CONTEO.md §4.3, §6 y §12.
   ============================================================================ */
(function (raiz) {
  "use strict";
  const VERSION = "2026-12-17.2";   // (P1, 17/12; .2 = los arreglos de la revisión: rp1–rp5, medida, ya pagado)

  /* ---------- §2 · Cómo se comparan los nombres (P1, 17/12) ---------- */
  // La misma del panel (js/app.js, normTxt): espacios juntos, sin bordes, en mayúsculas.
  const normTxt = s => String(s || "").replace(/\s+/g, " ").trim().toUpperCase();
  // (P1, 17/12) memoria chica: la puerta compara cientos de nombres en cada pintada
  const memoClave = new Map();
  // Para buscar palabras: sin acentos, y todo lo que no es letra o número pasa a ser un espacio.
  const clave = s => {
    const k = String(s || "");
    const ya = memoClave.get(k);
    if (ya !== undefined) return ya;
    const v = normTxt(k).normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^A-Z0-9]+/g, " ").trim();
    if (memoClave.size > 20000) memoClave.clear();
    memoClave.set(k, v);
    return v;
  };
  // Para decir «es el mismo nombre»: la clave, sin el «(por …)» o «(per …)» del final.
  const nucleo = s => clave(normTxt(s).replace(/\s*\((POR|PER)\s[^)]*\)\s*$/, ""));
  // «Tiene la palabra»: la palabra (o frase) empieza una palabra del nombre. COUPLING casa con COUPLINGS.
  const tienePalabra = (nombre, p) => (" " + clave(nombre)).indexOf(" " + clave(p)) >= 0;
  // «Tiene la palabra exacta»: la palabra entera, ni más ni menos.
  const tieneExacta = (nombre, p) => (" " + clave(nombre) + " ").indexOf(" " + clave(p) + " ") >= 0;

  /* ---------- §3 · La lista blanca (P1, 17/12) ---------- */
  // Las únicas familias que Claude puede proponer. Palabras en inglés y en español;
  // se buscan con tienePalabra (empiezan una palabra del nombre, sin acentos ni signos).
  const FAMILIAS_IA = {
    sleeve: { etiqueta: "Sleeve", pieza: true, amplias: [],
      palabras: ["SLEEVE", "LINK SEAL", "CAMISA", "MANGA", "PASAMURO", "PASATUBO"] },
    firestop: { etiqueta: "Firestop", pieza: true, amplias: [],
      palabras: ["FIRESTOP", "FIRE STOP", "FIRE CAULK", "FIRE SEAL", "FIRE BARRIER", "FIRE PILLOW", "PUTTY PAD", "INTUMESCENT", "CORTAFUEGO"] },
    perforacion: { etiqueta: "Perforación / core drill", pieza: true, amplias: [],
      palabras: ["CORE DRILL", "CORE BORE", "CORE BORING", "CORE HOLE", "CORING", "PERFORA", "BARREN"] },
    soporte_especial: { etiqueta: "Soporte especial", pieza: false, amplias: [],
      palabras: ["H FRAME", "HFRAME", "ROOF BLOCK", "ROOF SUPPORT", "ROOFTOP SUPPORT", "DURA BLOK", "DURABLOK", "SLEEPER",
                 "EQUIPMENT STAND", "EQUIPMENT FRAME", "PIPE STAND", "SEISMIC", "SISMIC", "SWAY BRAC", "BLOQUE DE TECHO", "MARCO H"] },
    prueba_especial: { etiqueta: "Prueba especial", pieza: false, amplias: ["TEST", "PRUEBA"],
      palabras: ["MEGGER", "NETA", "THERMOGRAPH", "TERMOGRAF", "INFRARED", "IR SCAN", "INSULATION RESISTANCE", "HI POT", "HIPOT", "TEST", "PRUEBA"] }
  };
  const esFamilia = f => typeof f === "string" && Object.prototype.hasOwnProperty.call(FAMILIAS_IA, f);

  /* ---------- §4.2 · Las listas de la puerta, tal cual (P1, 17/12) ---------- */
  // La red de palabras: piezas de las reglas con otro nombre. Lado seguro: rechaza de más.
  const RED_PALABRAS = [
    // las del diseño
    "COUPLING", "CONNECTOR", "STRAP", "ELBOW", "LOCKNUT", "BUSHING", "TAPCON", "UNISTRUT", "ALL THREAD", "HEX NUT",
    "WASHER", "ANCHOR", "PULL BOX", "BLANK COVER", "T BAR", "SELF DRILLING", "TAPE", "MARKER",
    // afinadas el 17/12
    "ALLTHREAD", "THREADED ROD", "STRUT", "JUNCTION BOX", "SCREW", "LUBRICANT", "FITTING", "NIPPLE", "CLAMP", "HANGER",
    "COPLE", "CONECTOR", "ABRAZADERA", "CODO", "CONTRATUERCA", "TUERCA", "ARANDELA", "ANCLA", "TAQUETE", "VARILLA",
    "TORNILLO", "CINTA", "CAJA"
  ];
  // Abreviaturas del catálogo («CONNECT.», «CPLG»): solo la palabra entera, para no pescar CONNECTION.
  const RED_EXACTAS = ["CONNECT", "CONN", "CPLG"];
  // Horas del proyecto que no son el nombre exacto de HORAS_REGLAS.
  const HORAS_PALABRAS = ["AS BUILT", "ASBUILT", "CLOSEOUT", "CLOSE OUT", "CIERRE", "TERMINACION DE CIRCUITO", "ROTULADO",
    "PANEL DIRECTORY", "PUESTA EN MARCHA", "ICRA"];
  // Otros gastos (no INSPECTION: una inspección termográfica es una prueba especial).
  // (P1, 17/12, rp4) grúa y x-ray/GPR también: van en Otros gastos (decisión por defecto, DUENOS-CONTEO.md §12)
  const OTROS_PALABRAS = ["LIFT", "ANDAMIO", "SCAFFOLD", "PERMIT", "PERMISO", "MOBILIZATION", "MOVILIZACION", "ACARREO", "TRAVEL",
    "VIAJE", "MILEAGE", "HOTEL", "LODGING", "PER DIEM", "SUPERVIS", "SUPERINTEND", "PROJECT MANAGEMENT", "DUMPSTER", "OVERTIME", "RENTA",
    "CRANE", "GRUA", "GRÚA", "X-RAY", "XRAY", "GPR"];
  // Las luces son de Planos. (No va «LIGHT» sola: pescaría LIGHTNING PROTECTION; ni «LED»: pescaría LEDGER.)
  const LUCES_PALABRAS = ["LUMINAIRE", "LUMINARIA", "LUCES", "LUZ", "LIGHT FIXTURE", "LIGHTING FIXTURE", "FIXTURE", "TROFFER",
    "DOWNLIGHT", "DOWN LIGHT", "HIGH BAY", "HIGHBAY", "SCONCE", "PENDANT", "LAMP", "EXIT SIGN", "EMERGENCY LIGHT", "WALL PACK"];

  /* (P1, 17/12, rp4) Lo ya pagado FUERA de los renglones: las líneas a mano del estimado (allowance, cotización…),
     los Otros gastos con valor y lo que el estimado dice que no incluye. La puerta no rechaza por eso: avisa, y la
     propuesta llega SIN marcar aunque Edgar dijera «si» en el chat. Una línea «casa» con la propuesta si tiene:
       1. una palabra de la familia: en las de pieza, cualquiera; en las otras, una que no sea de «amplias» y que
          el nombre también tenga (dos H-FRAME, dos NETA);
       2. una palabra FUERTE de la familia (abajo): lo que diría una allowance de eso sin la palabra exacta
          («racks … y soportes» para un H-frame, «Hilti» para un firestop);
       3. una palabra fuerte del núcleo del nombre: la cabeza del nombre (lo que va antes de FOR, PARA, BEFORE o
          « - »), palabras de 4 letras o más, sin números, sin las de «amplias» y sin las de PALABRAS_VACIAS.
     (17/12, ronda 4) Las de 2 y 3 van con PALABRA ENTERA (tieneExacta), no por pedazo: STAND casaba con «standby»
     y «Standard», RACK con «Data racks», y THROUGH del nombre con «Pass-through». (Ronda 5) Entera o su plural
     (W+S, W+ES: MARCOS, LINKSEALS), menos RACK: «racks» solo es lo de datos o de un tablero. Las derivadas que no
     son plural van escritas (SOPORTERIA, SUPPORTING, RACKING, CAULKED, UNISTRUT FRAME, STRUT FRAME). FRAME ya no es
     fuerte (y es vacía en el núcleo): sola es el tamaño de un breaker o de un tablero («Switchgear frame 2000A»);
     un H-frame casa por H-FRAME (paso 1) o por lo demás de su lista.
     Lo que no incluye el estimado avisa con cualquier palabra de la familia (también TEST o PRUEBA). */
  const FUERTES = {
    sleeve: ["LINKSEAL"],
    firestop: ["HILTI", "SPECSEAL", "MINERAL WOOL", "CAULK", "CAULKING", "CAULKED"],
    perforacion: ["CORE", "CORES", "BROCA", "BROCAS"],
    soporte_especial: ["RACK", "RACKING", "SOPORTE", "SOPORTES", "SOPORTERIA", "SUPPORT", "SUPPORTING", "STAND", "STANDS", "BASTIDOR",
      "BASTIDORES", "MARCO", "UNISTRUT FRAME", "STRUT FRAME"],
    prueba_especial: ["NETA", "TESTING AGENCY", "THIRD PARTY TEST", "THIRD PARTY TESTING", "ACCEPTANCE TEST", "ACCEPTANCE TESTING", "COMMISSIONING"]
  };
  // Palabras del nombre que no dicen QUÉ se paga (el sitio, el equipo al que sirve, palabras de relleno)
  // (17/12, ronda 4) y THROUGH, THRU, RATED, STANDARD (de relleno: «SLEEVE THROUGH RATED WALL») y FRAME (ver arriba)
  const PALABRAS_VACIAS = ["WITH", "FROM", "INTO", "ONTO", "OVER", "UNDER", "EACH", "PARA", "CADA", "TYPE", "TIPO", "SIZE",
    "SYSTEM", "SISTEMA", "UNIT", "UNIDAD", "ITEM", "PIECE", "PIEZA", "TUBE", "TUBO", "ROLL", "MISC", "MATERIAL", "LABOR",
    "ALLOWANCE", "INSTALL", "INSTALAR", "FURNISH", "PROVIDE", "SUPPLY", "ELECTRICAL", "ELECTRIC", "ELECTRICO", "EXISTING", "EXISTENTE",
    "NUEVO", "NUEVA", "ROOM", "CUARTO", "WALL", "MURO", "PARED", "FLOOR", "PISO", "SLAB", "LOSA", "ROOF", "TECHO", "AREA", "ZONE",
    "LEVEL", "NIVEL", "FIRE", "ALARM", "FEEDER", "CIRCUIT", "CIRCUITO", "PANEL", "SWITCH", "BREAKER", "DISCONNECT", "TRANSFORMER",
    "CHILLER", "PUMP", "MOTOR", "GENERATOR", "EQUIPMENT", "EQUIPO", "CONCRETE", "CONCRETO", "BLOCK", "STEEL", "ACERO",
    "THROUGH", "THRU", "RATED", "STANDARD", "FRAME"];
  // (P1, 17/12) nunca un monto en lo que ve la puerta: fuera «$…» (y cualquier «$» suelto)
  const sinDinero = t => String(t == null ? "" : t).replace(/\$\s*[0-9][0-9.,]*/g, "").replace(/\$/g, "").replace(/[ \t]+/g, " ").trim();

  const RE_ORIGEN_PLANOS = /^(takeoff|cotizacion|scope)/;
  const ORIGEN_REVISION = "revision-conteo";
  const DUENOS = {
    "no-ia": "no es de la IA", planos: "Planos", "ya-esta": "Ya está", regla: "las reglas",
    horas: "Horas del proyecto", "otros-gastos": "Otros gastos", nombre: "el nombre"
  };
  const TIPOS_DUDA = ["conteo", "regla", "entrada", "horas", "gastos", "alcance"];

  /* ---------- §5 · El bloque MXP-REVISION v1 (P1, 17/12) ---------- */
  const TOPE_TEXTO = 61440, TOPE_JSON = 30720, TOPE_PROP = 60, TOPE_DUDAS = 40, TOPE_HOJAS = 200, TOPE_LETRAS = 400;
  const RE_EL = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?Z$/;
  const RE_DINERO_CAMPO = /prec|price|cost|monto|importe|dinero|dolar|dollar|usd|total|tarifa|rate|\$/i;
  const RE_DINERO_TEXTO = /\$\s?\d/;
  const CAMPOS_ARRIBA = ["formato", "v", "estimado", "el", "por", "hojas", "nota", "base", "propuestas", "dudas"];
  const CAMPOS_PROP = ["id", "familia", "nombre", "catalogo", "unidad", "cantidad", "horas", "razon", "donde", "confianza", "chat", "nota_anterior"];
  const CAMPOS_DUDA = ["id", "tipo", "texto", "donde"];
  const CAMPOS_BASE = ["filas", "recetas"];

  // bytes en UTF-8, sin depender de TextEncoder (Node viejo, Safari viejo)
  function bytesUtf8(s) {
    let n = 0;
    for (const ch of String(s)) { const c = ch.codePointAt(0); n += c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4; }
    return n;
  }
  const letras = s => Array.from(String(s)).length;
  // El primer {…} del texto: se cuentan { y } fuera de las comillas (con sus \"). Sin cerrar = cortado.
  function sacaJson(t) {
    const i0 = t.indexOf("{");
    if (i0 < 0) return { error: "sin_json" };
    let hondo = 0, enTexto = false, escapado = false;
    for (let i = i0; i < t.length; i++) {
      const ch = t[i];
      if (enTexto) {
        if (escapado) escapado = false;
        else if (ch === "\\") escapado = true;
        else if (ch === '"') enTexto = false;
        continue;
      }
      if (ch === '"') enTexto = true;
      else if (ch === "{") hondo++;
      else if (ch === "}") { hondo--; if (hondo === 0) return { json: t.slice(i0, i + 1) }; }
    }
    return { error: "cortado" };
  }
  const MENSAJES = {
    vacio: "No hay nada pegado.",
    grande: "El bloque pasa de 30 KB. Pídele a Claude uno más corto (menos propuestas o textos más cortos).",
    grandeTexto: "Lo pegado pasa de 60 KB. Pega solo el bloque MXP-REVISION, o pídele a Claude uno más corto.",
    sin_json: "Esto no es un bloque MXP-REVISION: no encuentro el «{».",
    cortado: "El bloque llegó cortado. Cópialo otra vez entero, o usa «Pegar» del portapapeles.",
    json: "El bloque está roto (no es JSON). Pídele a Claude que lo vuelva a sacar.",
    formato: "No es un bloque MXP-REVISION v1.",
    base: "La base no tiene la forma de siempre. Pídele a Claude que la saque con el SELECT de DUENOS-CONTEO.md.",
    otro_estimado: (de, aqui) => `Este bloque es del estimado #${de} y estás en el #${aqui}: pégalo en el #${de}.`,
    base_distinta: "El estimado cambió desde que Claude lo leyó: pídele que lo vuelva a leer."
  };
  // qué es cada campo, para que el mensaje diga qué falta en palabras
  const DETALLE_CAMPO = { donde: "la hoja y el sitio", razon: "por qué hace falta", cantidad: "un número mayor que 0",
    horas: "horas por unidad, de 0 a 80", unidad: "E, EA, FT…" };
  const nombreCampo = c => `«${c}»` + (DETALLE_CAMPO[c] ? ` (${DETALLE_CAMPO[c]})` : "");
  const falla = (codigo, campo, mensaje) => ({ ok: false, codigo, campo: campo === undefined ? null : campo, mensaje });

  /* lee(texto) → {ok:true, bloque, avisos} o {ok:false, codigo, campo, mensaje}. NUNCA a medias:
     con un error no sale nada del bloque. El orden de las comprobaciones es el del §5.7. */
  function lee(texto) {
    if (typeof texto !== "string" || !texto.trim()) return falla("vacio", null, MENSAJES.vacio);
    if (bytesUtf8(texto) > TOPE_TEXTO) return falla("grande", null, MENSAJES.grandeTexto);
    const s = sacaJson(texto);
    if (s.error) return falla(s.error, null, MENSAJES[s.error]);
    if (bytesUtf8(s.json) > TOPE_JSON) return falla("grande", null, MENSAJES.grande);
    let o;
    try { o = JSON.parse(s.json); } catch { return falla("json", null, MENSAJES.json); }
    if (!o || typeof o !== "object" || Array.isArray(o)) return falla("json", null, MENSAJES.json);
    if (o.formato !== "mxp-revision") return falla("formato", "formato", MENSAJES.formato);
    if (o.v !== 1) return falla("formato", "v", MENSAJES.formato);

    const avisos = [];
    // lo que no está en las tablas se tira, con aviso (el de dinero si su nombre lo parece)
    const tira = (obj, campos, ruta) => {
      Object.keys(obj).forEach(k => {
        if (campos.indexOf(k) >= 0) return;
        const campo = ruta + k;
        avisos.push(RE_DINERO_CAMPO.test(k) ? { tipo: "precio", campo } : { tipo: "campo", campo });
      });
    };
    const dinero = (t, campo) => { if (typeof t === "string" && RE_DINERO_TEXTO.test(t)) avisos.push({ tipo: "dinero", campo }); };
    const mal = (campo, msg) => falla("campo", campo, msg || `Falta o está mal «${campo}».`);
    const largo = campo => falla("tope", campo, `«${campo}» pasa de ${TOPE_LETRAS} letras.`);
    // un texto obligatorio: recortado, de 1 a `max` letras (pasarse de 400 es «tope»; de otro máximo, «campo»)
    const texto1 = (v, campo, max, msgFalta) => {
      if (typeof v !== "string" || !v.trim()) return { err: mal(campo, msgFalta) };
      const t = v.trim(), n = letras(t);
      if (n > max) return { err: max === TOPE_LETRAS ? largo(campo) : mal(campo) };
      return { v: t };
    };
    // un texto opcional: null si falta o queda vacío
    const textoOpc = (v, campo) => {
      if (v === undefined || v === null) return { v: null };
      if (typeof v !== "string") return { err: mal(campo) };
      const t = v.trim();
      if (!t) return { v: null };
      if (letras(t) > TOPE_LETRAS) return { err: largo(campo) };
      return { v: t };
    };

    tira(o, CAMPOS_ARRIBA, "");
    // estimado, el, por, hojas, nota, base, propuestas, dudas — en ese orden
    if (typeof o.estimado !== "number" || !Number.isInteger(o.estimado) || !(o.estimado > 0)) return mal("estimado");
    const el = typeof o.el === "string" ? o.el.trim() : "";
    if (!RE_EL.test(el)) return mal("el");
    if (typeof o.por !== "string" || o.por.trim() !== "claude-code") return mal("por");
    if (!Array.isArray(o.hojas) || !o.hojas.length) return mal("hojas");
    if (o.hojas.length > TOPE_HOJAS) return falla("tope", "hojas", `Demasiadas hojas (máximo ${TOPE_HOJAS}).`);
    const hojas = [];
    for (let i = 0; i < o.hojas.length; i++) {
      const r = texto1(o.hojas[i], `hojas[${i}]`, 40);
      if (r.err) return r.err;
      hojas.push(r.v);
    }
    const nota = textoOpc(o.nota, "nota");
    if (nota.err) return nota.err;
    dinero(nota.v, "nota");
    const b = o.base;
    if (!b || typeof b !== "object" || Array.isArray(b) || typeof b.filas !== "string" || typeof b.recetas !== "string")
      return falla("base", "base", MENSAJES.base);
    const base = { filas: b.filas.trim(), recetas: b.recetas.trim() };
    if (!formaBase(base)) return falla("base", "base", MENSAJES.base);
    tira(b, CAMPOS_BASE, "base.");
    if (!Array.isArray(o.propuestas)) return mal("propuestas");
    if (o.propuestas.length > TOPE_PROP) return falla("tope", "propuestas", `Demasiadas propuestas (máximo ${TOPE_PROP}).`);
    if (!Array.isArray(o.dudas)) return mal("dudas");
    if (o.dudas.length > TOPE_DUDAS) return falla("tope", "dudas", `Demasiadas dudas (máximo ${TOPE_DUDAS}).`);

    // cada propuesta, con sus campos en el orden de la tabla del §5.3
    const propuestas = [], idsP = {};
    for (let i = 0; i < o.propuestas.length; i++) {
      const p = o.propuestas[i], ruta = `propuestas[${i}]`;
      if (!p || typeof p !== "object" || Array.isArray(p)) return mal(ruta);
      const quien = typeof p.id === "string" && /^r[1-9][0-9]?$/.test(p.id) ? `La propuesta ${p.id}` : `La propuesta ${i + 1}`;
      const falta = c => `${quien} no trae ${nombreCampo(c)}.`;
      const malP = (c, msg) => mal(`${ruta}.${c}`, msg || `${quien} tiene mal ${nombreCampo(c)}.`);
      tira(p, CAMPOS_PROP, ruta + ".");
      if (typeof p.id !== "string") return malP("id", falta("id"));
      if (!/^r[1-9][0-9]?$/.test(p.id)) return falla("id", `${ruta}.id`, `El id «${p.id}» no tiene la forma r1…r99.`);
      if (idsP[p.id]) return falla("id", `${ruta}.id`, `El id «${p.id}» está repetido.`);
      idsP[p.id] = true;
      if (typeof p.familia !== "string" || !/^[a-z_]{1,40}$/.test(p.familia)) return malP("familia");
      const nombre = texto1(p.nombre, `${ruta}.nombre`, TOPE_LETRAS, falta("nombre"));
      if (nombre.err) return nombre.err;
      const catalogo = textoOpc(p.catalogo, `${ruta}.catalogo`);
      if (catalogo.err) return catalogo.err;
      const unidad = texto1(p.unidad, `${ruta}.unidad`, 12, falta("unidad"));
      if (unidad.err) return unidad.err;
      if (p.cantidad === undefined || p.cantidad === null) return malP("cantidad", falta("cantidad"));
      if (typeof p.cantidad !== "number" || !Number.isFinite(p.cantidad) || !(p.cantidad > 0) || p.cantidad > 100000) return malP("cantidad");
      if (p.horas === undefined || p.horas === null) return malP("horas", falta("horas"));
      if (typeof p.horas !== "number" || !Number.isFinite(p.horas) || p.horas < 0 || p.horas > 80) return malP("horas");
      const razon = texto1(p.razon, `${ruta}.razon`, TOPE_LETRAS, falta("razon"));
      if (razon.err) return razon.err;
      const donde = texto1(p.donde, `${ruta}.donde`, TOPE_LETRAS, falta("donde"));
      if (donde.err) return donde.err;
      let confianza = null;
      if (p.confianza !== undefined && p.confianza !== null) {
        if (typeof p.confianza !== "number" || !Number.isFinite(p.confianza) || p.confianza < 0 || p.confianza > 1) return malP("confianza");
        confianza = p.confianza;
      }
      let chat = null;
      if (p.chat !== undefined && p.chat !== null) {
        if (p.chat !== "si" && p.chat !== "no") return malP("chat", `${quien}: «chat» solo puede ser "si", "no" o null.`);
        chat = p.chat;
      }
      const notaAnt = textoOpc(p.nota_anterior, `${ruta}.nota_anterior`);
      if (notaAnt.err) return notaAnt.err;
      dinero(nombre.v, `${ruta}.nombre`); dinero(catalogo.v, `${ruta}.catalogo`); dinero(razon.v, `${ruta}.razon`);
      dinero(donde.v, `${ruta}.donde`); dinero(notaAnt.v, `${ruta}.nota_anterior`);
      propuestas.push({ id: p.id, familia: p.familia, nombre: nombre.v, catalogo: catalogo.v, unidad: unidad.v,
                        cantidad: p.cantidad, horas: p.horas, razon: razon.v, donde: donde.v, confianza, chat,
                        nota_anterior: notaAnt.v });
    }
    // cada duda
    const dudas = [], idsD = {};
    for (let i = 0; i < o.dudas.length; i++) {
      const d = o.dudas[i], ruta = `dudas[${i}]`;
      if (!d || typeof d !== "object" || Array.isArray(d)) return mal(ruta);
      tira(d, CAMPOS_DUDA, ruta + ".");
      if (typeof d.id !== "string") return mal(`${ruta}.id`);
      if (!/^d[1-9][0-9]?$/.test(d.id)) return falla("id", `${ruta}.id`, `El id «${d.id}» no tiene la forma d1…d99.`);
      if (idsD[d.id]) return falla("id", `${ruta}.id`, `El id «${d.id}» está repetido.`);
      idsD[d.id] = true;
      if (TIPOS_DUDA.indexOf(d.tipo) < 0) return mal(`${ruta}.tipo`, `La duda ${d.id} tiene un tipo que no conozco: ${TIPOS_DUDA.join(", ")}.`);
      const tx = texto1(d.texto, `${ruta}.texto`, TOPE_LETRAS);
      if (tx.err) return tx.err;
      const dn = textoOpc(d.donde, `${ruta}.donde`);
      if (dn.err) return dn.err;
      dinero(tx.v, `${ruta}.texto`); dinero(dn.v, `${ruta}.donde`);
      dudas.push({ id: d.id, tipo: d.tipo, texto: tx.v, donde: dn.v });
    }
    const bloque = { formato: "mxp-revision", v: 1, estimado: o.estimado, el, por: "claude-code", hojas, nota: nota.v,
                     base, propuestas, dudas };
    return { ok: true, bloque, avisos };
  }

  /* ---------- §8 · La base: la versión del conteo (P1, 17/12) ---------- */
  function numBase(v) {                 // como trim_scale: 12.50 → "12.5"; null → ""
    if (v === null || v === undefined || v === "") return "";
    const n = Number(v);
    return Number.isFinite(n) ? String(n) : "";
  }
  // items y estEnsambles ya filtrados a ESTE estimado, sin quitar las recetas en 0
  function baseDe(items, estEnsambles) {
    const porId = (a, b) => Number(a.id) - Number(b.id);
    const filas = (items || []).filter(i => i && RE_ORIGEN_PLANOS.test(i.origen || "")).slice().sort(porId)
      .map(i => i.id + ":" + numBase(i.cantidad)).join(",");
    const recetas = (estEnsambles || []).filter(Boolean).slice().sort(porId)
      .map(e => e.id + ":" + numBase(e.cantidad) + ":" + numBase(e.pies) + ":" + (e.sin_lineales ? "1" : "0")).join(",");
    return { filas, recetas };
  }
  const NUM = "-?\\d+(\\.\\d+)?([eE][-+]?\\d+)?";
  const RE_FILAS = new RegExp(`^(\\d+:(${NUM})?(,\\d+:(${NUM})?)*)?$`);
  const RE_RECETAS = new RegExp(`^(\\d+:(${NUM})?:(${NUM})?:[01](,\\d+:(${NUM})?:(${NUM})?:[01])*)?$`);
  // texto → {id: [partes]} o null si la forma es rara o hay un id repetido
  function partes(t, re) {
    if (typeof t !== "string" || !re.test(t)) return null;
    const m = {};
    if (!t) return m;
    for (const trozo of t.split(",")) {
      const ps = trozo.split(":");
      const id = String(Number(ps[0]));
      if (Object.prototype.hasOwnProperty.call(m, id)) return null;
      m[id] = ps.slice(1);
    }
    return m;
  }
  function formaBase(b) {
    return !!b && typeof b === "object" && partes(b.filas, RE_FILAS) !== null && partes(b.recetas, RE_RECETAS) !== null;
  }
  // ¿El mismo conteo? Mismos ids y, en cada uno, los números iguales COMO NÚMEROS («12.50» = 12.5; vacío = 0)
  function comparaBase(a, b) {
    if (!a || !b || typeof a !== "object" || typeof b !== "object") return false;
    const igual = (ta, tb, re, ultimaLetra) => {
      const ma = partes(ta, re), mb = partes(tb, re);
      if (!ma || !mb) return false;
      const ka = Object.keys(ma), kb = Object.keys(mb);
      if (ka.length !== kb.length) return false;
      for (const k of ka) {
        if (!Object.prototype.hasOwnProperty.call(mb, k)) return false;
        const pa = ma[k], pb = mb[k];
        if (pa.length !== pb.length) return false;
        for (let j = 0; j < pa.length; j++) {
          if (ultimaLetra && j === pa.length - 1) { if (pa[j] !== pb[j]) return false; continue; }
          if (Number(pa[j] || 0) !== Number(pb[j] || 0)) return false;
        }
      }
      return true;
    };
    return igual(a.filas, b.filas, RE_FILAS, false) && igual(a.recetas, b.recetas, RE_RECETAS, true);
  }

  /* ---------- §7.3 · Congelado (P1, 17/12) ---------- */
  // Solo para esta tarjeta: estado ≠ borrador O un número ofertado guardado. El lado seguro.
  function estCongelado(est) {
    if (!est) return true;
    const bf = est.bid_final;
    return est.estado !== "borrador" || (bf !== null && bf !== undefined && bf !== "");
  }

  /* ---------- §4 · La puerta (P1, 17/12) ---------- */
  // Lo que se precalcula una vez por ctx (la tarjeta arma un ctx en cada pintada)
  const indices = typeof WeakMap === "function" ? new WeakMap() : null;
  function indiceDe(ctx) {
    if (indices && indices.has(ctx)) return indices.get(ctx);
    const items = (ctx.items || []).filter(i => i && i.item).map(i => ({ i, n: nucleo(i.item) }));
    const alias = (ctx.alias || []).filter(a => a && (a.alias || a.item)).map(a => ({ a, nA: nucleo(a.alias), nI: nucleo(a.item) }));
    const horas = (ctx.horasReglas || []).filter(r => r && r.item && !tienePalabra(r.item, "DEMO")).map(r => ({ r, n: nucleo(r.item) }));
    const pg = (ctx.catalogo || []).filter(c => c && normTxt(c.seccion) === "PROJECT GENERAL").map(c => ({ c, n: nucleo(c.item) }));
    const reglas = (ctx.reglas || []).filter(r => r && Array.isArray(r.busca)).map(r => ({
      r, busca: r.busca.filter(Boolean).map(normTxt).filter(Boolean), evita: (r.evita || []).filter(Boolean).map(normTxt) }))
      .filter(x => x.busca.length);
    const catIdx = new Map();
    (ctx.catalogo || []).forEach(c => { if (c && c.item) { const k = normTxt(c.item); if (!catIdx.has(k)) catIdx.set(k, c); } });
    // (P1, 17/12, rp4) lo ya pagado fuera de los renglones: líneas a mano y Otros gastos con valor (sin montos), y lo que no incluye
    const pagado = (Array.isArray(ctx.lineas) ? ctx.lineas : []).filter(l => l && l.desc)
      .map(l => ({ desc: sinDinero(l.desc), tipo: String(l.tipo || ""), de: "linea" }))
      .concat((Array.isArray(ctx.gastos) ? ctx.gastos : []).filter(Boolean).map(g => ({ desc: sinDinero(g), tipo: "gasto", de: "gasto" })))
      .filter(l => l.desc);
    const noIncluye = sinDinero(ctx.noIncluye).split(/\r?\n|;/).map(x => x.trim()).filter(Boolean);
    const ix = { items, alias, horas, pg, reglas, catIdx, pagado, noIncluye };
    if (indices) indices.set(ctx, ix);
    return ix;
  }
  const no = (paso, dueno, porque) => ({ ok: false, paso, dueno, porque });
  const esDePlanos = it => RE_ORIGEN_PLANOS.test(it.origen || "") || !!it.deEnsamble;
  const fn = f => typeof f === "function";

  // paso 2: ya está en el estimado (mismo núcleo, en los renglones y en lo que traen las recetas)
  function paso2(n, ix) {
    const k = nucleo(n);
    if (!k) return null;
    const mismos = ix.items.filter(x => x.n === k).map(x => x.i);
    if (!mismos.length) return null;
    const pl = mismos.find(esDePlanos);
    if (pl) return pl.deEnsamble && !RE_ORIGEN_PLANOS.test(pl.origen || "")
      ? no(2, "planos", `ya va en la receta «${pl.deEnsamble}»`)
      : no(2, "planos", `ya contado (Planos), renglón ${pl.id != null ? pl.id : "?"}`);
    const rv = mismos.find(i => i.origen === ORIGEN_REVISION);
    if (rv) return no(2, "ya-esta", `Ya está (añadido desde la revisión, renglón ${rv.id != null ? rv.id : "?"})`);
    const otro = mismos[0];
    return no(2, "ya-esta", `Ya está (renglón ${otro.id != null ? otro.id : "?"})`);
  }
  // paso 3: de una regla o de lo que se mide/cuenta en Planos
  function paso3(n, ix, ctx) {
    const N = normTxt(n);
    for (const x of ix.reglas) {                                                        // 3a
      if (x.busca.every(p => N.includes(p)) && !x.evita.some(e => N.includes(e))) return no(3, "regla", `regla «${x.r.nom || x.r.id}»`);
    }
    if (fn(ctx.ES_TUBERIA) && ctx.ES_TUBERIA(N))                                         // 3b
      return no(3, "planos", fn(ctx.matFlex) && ctx.matFlex(N) ? "flex: se mide en Planos (sus conectores son de las reglas)"
                                                             : "tubo: se mide en Planos (sus accesorios son de las reglas)");
    if (fn(ctx.ES_LINEAL_CABLE) && ctx.ES_LINEAL_CABLE(N)) return no(3, "planos", "cable: se mide en Planos");   // 3c
    if (/\bBOX(ES)?\b/.test(N)) return no(3, "planos", "caja: la cuentan Planos y sus recetas (las de paso, la regla)");   // 3d
    const p = RED_PALABRAS.find(w => tienePalabra(n, w)) || RED_EXACTAS.find(w => tieneExacta(n, w));           // 3e
    if (p) return no(3, "regla", `red de palabras «${p}»: es pieza de las reglas`);
    return null;
  }
  // paso 4: horas del proyecto u Otros gastos
  function paso4(n, ix, ctx) {
    const k = nucleo(n);
    const h = ix.horas.find(x => x.n === k);                                             // 4a (sin las de DEMO: son de Planos)
    if (h) return no(4, "horas", `horas del proyecto «${h.r.item}»`);
    const hp = HORAS_PALABRAS.find(w => tienePalabra(n, w));                             // 4b
    if (hp) return no(4, "horas", `horas del proyecto («${hp}»)`);
    const g = ctx.GEN_DE_HORAS;                                                          // 4c
    if (g && fn(g.test)) { g.lastIndex = 0; if (g.test(normTxt(n))) return no(4, "otros-gastos", "Otros gastos (lift, permiso o movilización)"); }
    const op = OTROS_PALABRAS.find(w => tienePalabra(n, w));                             // 4d
    if (op) return no(4, "otros-gastos", `Otros gastos («${op}»)`);
    const pg = ix.pg.find(x => x.n === k);                                               // 4e
    if (pg) return no(4, "otros-gastos", `Otros gastos («${pg.c.item}»)`);
    return null;
  }
  // paso 5: alias de Bluebeam, demolición y luces (Planos). En las familias de pieza el alias solo avisa.
  function paso5(n, ix, fam, avisos) {
    const k = nucleo(n);
    for (const x of ix.alias) {                                                          // 5a
      if (!k || (x.nA !== k && x.nI !== k)) continue;
      if (fam.pieza) {
        if (!avisos.some(a => a.tipo === "alias" && a.alias === x.a.alias)) avisos.push({ tipo: "alias", alias: x.a.alias, item: x.a.item });
        continue;
      }
      return no(5, "planos", `tiene alias de Bluebeam («${x.a.alias}»): es de Planos, cuéntalo allá`);
    }
    if (tienePalabra(n, "DEMO")) return no(5, "planos", "demolición: se cuenta en Planos");     // 5b
    const lz = LUCES_PALABRAS.find(w => tienePalabra(n, w));                                   // 5c
    if (lz) return no(5, "planos", `luces («${lz}»): son de Planos; con precio o solo labor lo decide Edgar`);
    return null;
  }
  // fuerte = sin las de «amplias» (TEST o PRUEBA solas no bastan): así tiene que ser la PAREJA del catálogo (rp5)
  const palabrasFuertesDe = fam => fam.palabras.filter(w => fam.amplias.indexOf(w) < 0);
  const tieneDeFamilia = (n, fam, fuerte) => (fuerte ? palabrasFuertesDe(fam) : fam.palabras).some(p => tienePalabra(n, p));

  /* ---------- La medida (P1, 17/12) ---------- */
  // Las medidas de un nombre: pulgadas (5", 1-1/4", 2 IN), amperes (600A, 60 AMP) y milímetros (25MM).
  // {in: [...], a: [...], mm: [...]}, cada lista como números en texto, sin repetir y en orden.
  const RE_PULGADAS = /(^|[^0-9.\/])(\d+(?:[- ]\d+\/\d+|\/\d+|\.\d+)?)\s*(?:"|''|IN\b|INCH)/g;
  const RE_AMPERES = /(^|[^0-9.])(\d+(?:\.\d+)?)\s*(?:A|AMP|AMPS)\b/g;
  const RE_MM = /(^|[^0-9.])(\d+(?:\.\d+)?)\s*MM\b/g;
  function pulgadas(t) {                    // «1-1/4» → 1.25 · «3/4» → 0.75 · «5» → 5
    const m = /^(\d+)[- ](\d+)\/(\d+)$/.exec(t) || null;
    if (m) return Number(m[1]) + Number(m[2]) / Number(m[3]);
    const f = /^(\d+)\/(\d+)$/.exec(t);
    if (f) return Number(f[1]) / Number(f[2]);
    return Number(t);
  }
  function medidasDe(s) {
    const t = normTxt(s), out = { in: [], a: [], mm: [] };
    const junta = (re, k, num) => { re.lastIndex = 0; let m; while ((m = re.exec(t))) { const v = num(m[2]); if (Number.isFinite(v) && v > 0) out[k].push(String(Math.round(v * 1000) / 1000)); } };
    junta(RE_PULGADAS, "in", pulgadas); junta(RE_AMPERES, "a", Number); junta(RE_MM, "mm", Number);
    Object.keys(out).forEach(k => { out[k] = Array.from(new Set(out[k])).sort(); });
    return out;
  }
  // ¿Otra medida? Solo si los dos nombres llevan una medida del mismo tipo y no es la misma (5" contra 2", 600A contra 400A).
  function medidaDistinta(a, b) {
    const ma = medidasDe(a), mb = medidasDe(b);
    return Object.keys(ma).some(k => ma[k].length && mb[k].length && ma[k].join(",") !== mb[k].join(","));
  }

  /* ---------- Lo ya pagado fuera de los renglones (P1, 17/12, rp4) ---------- */
  // La cabeza del nombre: lo que va antes de FOR, PARA, BEFORE, ANTES DE o « - » (lo que ES, no para qué es)
  const cabeza = n => normTxt(n).split(/\s+(?:FOR|PARA|BEFORE|ANTES DE)\s+|\s+[-–—]\s+/)[0];
  function fuertesDelNombre(n, fam) {
    return clave(nucleo(cabeza(n))).split(" ")
      .filter(w => w.length >= 4 && !/\d/.test(w) && PALABRAS_VACIAS.indexOf(w) < 0 && !fam.amplias.some(a => w.indexOf(clave(a)) === 0));
  }
  /* (17/12, ronda 5, R4-V1) Palabra entera o su plural (W+S, W+ES): «Marcos H» casa con MARCO, «Linkseals» con
     LINKSEAL, «caulks» con CAULK. Menos SIN_PLURAL: «racks» sola es lo de datos o de un tablero, no un soporte. */
  const SIN_PLURAL = ["RACK"];
  const tieneEnteraOPlural = (texto, w) => tieneExacta(texto, w) ||
    (SIN_PLURAL.indexOf(clave(w)) < 0 && (tieneExacta(texto, w + "S") || tieneExacta(texto, w + "ES")));
  // ¿Esta línea (o este Otros gastos) habla de lo mismo que la propuesta? → la palabra que casa, o null
  function casaPagado(texto, nombres, fam, familia) {
    const suyas = fam.pieza ? fam.palabras : palabrasFuertesDe(fam).filter(w => nombres.some(n => tienePalabra(n, w)));
    const w1 = suyas.find(w => tienePalabra(texto, w));                                     // 1 · de la familia
    if (w1) return w1;
    // (17/12, ronda 4) 2 y 3 con palabra entera (tieneExacta): STAND no casa con «standby», ni RACK con «racks»
    const w2 = (FUERTES[familia] || []).find(w => tieneEnteraOPlural(texto, w));            // 2 · fuerte de la familia
    if (w2) return w2;
    for (const n of nombres) {                                                              // 3 · fuerte del núcleo del nombre
      const w3 = fuertesDelNombre(n, fam).find(w => tieneEnteraOPlural(texto, w));
      if (w3) return w3;
    }
    return null;
  }
  const corto = (t, n) => { const a = Array.from(String(t || "")); return a.length > n ? a.slice(0, n - 1).join("").trim() + "…" : a.join(""); };
  function avisosPagado(nombres, fam, familia, ix) {
    const avisos = [];
    for (const l of ix.pagado) {
      const w = casaPagado(l.desc, nombres, fam, familia);
      if (w) avisos.push({ tipo: "allowance", desc: corto(l.desc, 160), de: l.de, clase: l.tipo, palabra: w });
    }
    for (const t of ix.noIncluye) {                                                         // lo que el estimado NO incluye
      const w = fam.palabras.find(p => tienePalabra(t, p));
      if (w) avisos.push({ tipo: "excluido", texto: corto(t, 160), palabra: w });
    }
    return avisos;
  }
  // Los avisos que frenan el «si» del chat: la propuesta llega SIN marcar
  const AVISOS_FRENAN = ["allowance", "excluido"];
  const frena = avisos => (avisos || []).some(a => a && AVISOS_FRENAN.indexOf(a.tipo) >= 0);
  // Prueba especial: los renglones de pruebas o de cierre que ya tiene el estimado (rp1: «¿Ya va en …?»)
  const PRUEBAS_YA = ["TEST", "PRUEBA", "MEGGER", "AS BUILT", "ASBUILT", "CIERRE"];

  /* guardia(prop, ctx): prop = {familia, nombre, catalogo: nombre de la pareja o null}.
     Revisa DOS nombres: el de la propuesta y el de su pareja. En cada paso, el paso entero
     con el nombre y luego con la pareja. La primera que falla manda.
     → {ok:true, avisos} o {ok:false, paso, dueno, porque} */
  function guardia(prop, ctx) {
    ctx = ctx || {};
    const p = prop || {};
    if (!esFamilia(p.familia))
      return no(1, "no-ia", `no es de la IA: la familia «${String(p.familia == null ? "" : p.familia)}» no está en la lista blanca`);
    const fam = FAMILIAS_IA[p.familia];
    const nombres = [String(p.nombre || "")];
    if (p.catalogo !== null && p.catalogo !== undefined && String(p.catalogo).trim()) nombres.push(String(p.catalogo));
    const ix = indiceDe(ctx);
    const avisos = [];
    for (const paso of [paso2, paso3, paso4]) {
      for (const n of nombres) { const r = paso(n, ix, ctx); if (r) return r; }
    }
    for (const n of nombres) { const r = paso5(n, ix, fam, avisos); if (r) return r; }
    for (let j = 0; j < nombres.length; j++) {                                           // 6
      const n = nombres[j];
      if (!tieneDeFamilia(n, fam)) return no(6, "nombre", `el nombre «${n}» no tiene ninguna palabra de «${fam.etiqueta}»`);
      // (P1, 17/12, rp5) la pareja del catálogo necesita una palabra fuerte: TEST o PRUEBA solas no bastan
      if (j > 0 && fam.amplias.length && !tieneDeFamilia(n, fam, true))
        return no(6, "nombre", `la pareja «${n}» no tiene ninguna palabra fuerte de «${fam.etiqueta}» (${fam.amplias.join(" o ")} solas no bastan)`);
    }
    // 7 · pasa: los avisos de nombre parecido (como mucho 3, en el orden de los renglones)
    const kN = nucleo(nombres[0]);
    const suyas = fam.pieza ? fam.palabras : fam.palabras.filter(w => fam.amplias.indexOf(w) < 0 && tienePalabra(nombres[0], w));
    const vistos = {};
    const nParecidos = () => avisos.filter(a => a.tipo === "parecido").length;
    for (const x of ix.items) {
      if (nParecidos() >= 3) break;
      if (x.n === kN || vistos[x.n]) continue;
      if (suyas.some(w => tienePalabra(x.i.item, w))) {
        vistos[x.n] = true;
        avisos.push({ tipo: "parecido", item: x.i.item, fila: x.i.id != null ? x.i.id : null });
      }
    }
    // (P1, 17/12, rp1) una prueba especial con pruebas o cierre ya en el estimado: «¿Ya va en …?» (solo aviso)
    if (p.familia === "prueba_especial") {
      for (const x of ix.items) {
        if (nParecidos() >= 3) break;
        if (x.n === kN || vistos[x.n]) continue;
        if (PRUEBAS_YA.some(w => tienePalabra(x.i.item, w))) {
          vistos[x.n] = true;
          avisos.push({ tipo: "parecido", ya: true, item: x.i.item, fila: x.i.id != null ? x.i.id : null });
        }
      }
    }
    // (P1, 17/12, rp4) lo ya pagado fuera de los renglones y lo que el estimado no incluye (frenan el «si» del chat)
    return { ok: true, avisos: avisos.concat(avisosPagado(nombres, fam, p.familia, ix)) };
  }

  /* ---------- §6 · La pareja en el catálogo (P1, 17/12) ---------- */
  // elegidas: {id de propuesta: nombre del catálogo que eligió Edgar de las sugerencias}
  function parejaDe(prop, ctx, ix, elegida) {
    const avisos = [];
    const porNorm = nombre => ix.catIdx.get(normTxt(nombre)) || null;
    // (P1, 17/12) una pareja puesta a mano (por Claude o por Edgar) de otra medida: aviso «medida»
    const conMedida = c => { if (medidaDistinta(prop.nombre, c.item)) avisos.push({ tipo: "medida", nombre: prop.nombre, pareja: c.item }); return c; };
    if (elegida) {
      const c = porNorm(elegida);
      if (c) return { pareja: conMedida(c), via: "elegida", avisos, ambiguas: [] };
    }
    if (prop.catalogo) {                                                                 // 1 · la que dio Claude
      const c = porNorm(prop.catalogo);
      if (c) return { pareja: conMedida(c), via: "catalogo", avisos, ambiguas: [] };
      avisos.push({ tipo: "catalogo_no_esta", nombre: prop.catalogo });
    }
    const c2 = porNorm(prop.nombre);                                                     // 2 · el nombre, igual
    if (c2) return { pareja: c2, via: "nombre", avisos, ambiguas: [] };
    const k = nucleo(prop.nombre);                                                       // 3 · el núcleo, si es uno solo
    const mismos = k ? (ctx.catalogo || []).filter(c => c && c.item && nucleo(c.item) === k) : [];
    if (mismos.length === 1) return { pareja: mismos[0], via: "nucleo", avisos, ambiguas: [] };
    const fam = esFamilia(prop.familia) ? FAMILIAS_IA[prop.familia] : null;
    if (fam && fam.pieza && k) {                                                         // 4 · por alias (solo de pieza)
      for (const x of ix.alias) {
        if (x.nA !== k) continue;
        const f = x.a.factor;
        if (!(f === null || f === undefined || Number(f) === 1)) continue;
        const c = porNorm(x.a.item);
        if (c) return { pareja: c, via: "alias", avisos, ambiguas: mismos };
      }
    }
    return { pareja: null, via: null, avisos, ambiguas: mismos };                       // 5 · sin pareja
  }
  // hasta 3 sugerencias: por cuántas palabras del nombre traen, y solo las que pasarían la puerta como pareja
  function sugerenciasDe(prop, ctx, ambiguas) {
    const fam = esFamilia(prop.familia) ? FAMILIAS_IA[prop.familia] : null;
    if (!fam) return [];
    const pal = normTxt(prop.nombre).split(" ").filter(w => w.length > 1);
    const cand = [];
    (ambiguas || []).forEach(c => cand.push({ c, p: Infinity }));
    if (pal.length) {
      (ctx.catalogo || []).forEach((c, i) => {
        if (!c || !c.item || (ambiguas || []).indexOf(c) >= 0) return;
        const n = normTxt(c.item);
        const p = pal.filter(w => n.includes(w)).length;
        if (p > 0) cand.push({ c, p, i });
      });
    }
    cand.sort((a, b) => (b.p - a.p) || ((a.i || 0) - (b.i || 0)));
    const out = [];
    for (const x of cand) {
      if (out.length >= 3) break;
      // la pareja tiene que tener una palabra FUERTE de la familia (paso 6; TEST o PRUEBA solas no bastan):
      // sin ella no pasaría, y así no se corre la puerta entera
      if (!tieneDeFamilia(x.c.item, fam, true)) continue;
      // (P1, 17/12) ni una de otra medida: 5" CORE DRILLING no se ofrece como 2" CORE DRILLING
      if (medidaDistinta(prop.nombre, x.c.item)) continue;
      if (guardia(Object.assign({}, prop, { catalogo: x.c.item }), ctx).ok) out.push(x.c.item);
    }
    return out;
  }
  /* prepara(bloque, ctx, elegidas) → una fila por propuesta, en su orden:
     {id, prop, ok, paso, dueno, porque, pareja, via, sugerencias, avisos, horas, precio, marcada, frenada, orden}.
     El precio sale SOLO del catálogo (o 0 sin pareja). Las horas del catálogo mandan, aunque sean 0.
     marcada = chat «si» y sin aviso de «allowance» ni «excluido»; frenada = el chat dijo «si» pero un aviso la frenó. */
  function prepara(bloque, ctx, elegidas) {
    ctx = ctx || {};
    const ix = indiceDe(ctx);
    const props = (bloque && Array.isArray(bloque.propuestas)) ? bloque.propuestas : [];
    return props.map((prop, i) => {
      const fila = { id: prop.id, prop, ok: false, paso: null, dueno: null, porque: "", pareja: null, via: null,
                     sugerencias: [], avisos: [], horas: Number(prop.horas) || 0, precio: 0, marcada: prop.chat === "si",
                     frenada: false, orden: 900 + i };
      if (!esFamilia(prop.familia)) {
        const g = guardia(prop, ctx);
        return Object.assign(fila, { paso: g.paso, dueno: g.dueno, porque: g.porque });
      }
      const pj = parejaDe(prop, ctx, ix, elegidas && elegidas[prop.id]);
      fila.avisos = fila.avisos.concat(pj.avisos);
      fila.pareja = pj.pareja; fila.via = pj.via;
      const g = guardia(Object.assign({}, prop, { catalogo: pj.pareja ? pj.pareja.item : null }), ctx);
      if (!g.ok) return Object.assign(fila, { paso: g.paso, dueno: g.dueno, porque: g.porque });
      fila.ok = true;
      fila.avisos = fila.avisos.concat(g.avisos);
      // (P1, 17/12, rp4) con un aviso de «ya pagado» o «no incluye», llega SIN marcar aunque el chat diga «si»
      if (fila.marcada && frena(fila.avisos)) { fila.marcada = false; fila.frenada = true; }
      if (pj.pareja) {
        const hc = Number(pj.pareja.horas_unidad) || 0;
        fila.horas = hc;
        fila.precio = Number(pj.pareja.precio) || 0;
        if (hc !== (Number(prop.horas) || 0)) fila.avisos.push({ tipo: "horas_catalogo", catalogo: hc, claude: Number(prop.horas) || 0 });
      } else {
        fila.sugerencias = sugerenciasDe(prop, ctx, pj.ambiguas);
      }
      return fila;
    });
  }
  // El renglón que se escribe (§6): un estimado_items normal, con origen propio y sin código
  function renglon(fila, cantidad, estimadoId) {
    const p = fila.prop || {};
    return { estimado_id: estimadoId, item: fila.pareja ? fila.pareja.item : p.nombre,
             unidad: fila.pareja ? (fila.pareja.unidad || p.unidad) : p.unidad,
             precio: fila.pareja ? (Number(fila.pareja.precio) || 0) : 0,
             horas: fila.pareja ? (Number(fila.pareja.horas_unidad) || 0) : (Number(p.horas) || 0),
             cantidad: Number(cantidad), origen: ORIGEN_REVISION, codigo: null, orden: fila.orden };
  }

  /* ---------- §5.8 · Al pegarlo en un estimado (P1, 17/12) ---------- */
  // lee + mismo estimado + misma base + la puerta. Con un error no se guarda nada.
  function alPegar(texto, estimadoId, baseAhora, ctx) {
    const r = lee(texto);
    if (!r.ok) return r;
    if (r.bloque.estimado !== estimadoId) return falla("otro_estimado", "estimado", MENSAJES.otro_estimado(r.bloque.estimado, estimadoId));
    if (!comparaBase(r.bloque.base, baseAhora)) return falla("base_distinta", "base", MENSAJES.base_distinta);
    return { ok: true, bloque: r.bloque, avisos: r.avisos, filas: prepara(r.bloque, ctx) };
  }
  // Hora UTC con la forma de «el»: 2026-12-18T15:04Z
  const horaUTC = d => (d || new Date()).toISOString().slice(0, 16) + "Z";
  // (P1, 17/12) Para ENSEÑAR una hora guardada («el», «guardado», siempre en UTC): la hora local del aparato,
  // «17/12/2026 10:43» (Edgar está en UTC−5). Lo guardado sigue en UTC. Una hora que no se entiende sale tal cual.
  function horaLocal(iso) {
    const m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?Z$/.exec(String(iso || "").trim());
    if (!m) return String(iso || "");
    const d = new Date(Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +(m[6] || 0)));
    if (isNaN(d.getTime())) return String(iso);
    const dos = n => (n < 10 ? "0" : "") + n;
    return `${dos(d.getDate())}/${dos(d.getMonth() + 1)}/${d.getFullYear()} ${dos(d.getHours())}:${dos(d.getMinutes())}`;
  }
  const fechaDe = d => (d || new Date()).toISOString().slice(0, 10);
  // Lo que se guarda en cero_notas["R:conteo"] (§7.1): el bloque leído + guardado, rechazadas y decisiones.
  // Lo que Edgar dijo «no» en el chat entra ya como decisión (de: "chat").
  function guardable(bloque, filas, ahora) {
    const d = ahora || new Date();
    const rechazadas = (filas || []).filter(f => !f.ok).map(f => ({ id: f.id, nombre: f.prop.nombre, familia: f.prop.familia,
                                                                    paso: f.paso, dueno: f.dueno, porque: f.porque }));
    const decisiones = {};
    (bloque.propuestas || []).forEach(p => { if (p.chat === "no") decisiones[p.id] = { d: "no", f: fechaDe(d), de: "chat" }; });
    return Object.assign({}, bloque, { guardado: horaUTC(d), rechazadas, decisiones });
  }
  // ¿Lo guardado se entiende? (si no, la tarjeta cae sola, con tarjetaSegura)
  function revValida(rv) {
    return !!rv && typeof rv === "object" && !Array.isArray(rv) && rv.formato === "mxp-revision" && rv.v === 1
      && Array.isArray(rv.propuestas) && Array.isArray(rv.dudas) && !!rv.base && typeof rv.base === "object";
  }

  /* ---------- §7.3 · Lo que enseña la tarjeta (P1, 17/12) ---------- */
  // estado(rev, estimadoId, ctx, baseAhora, elegidas) → {vieja, porque_vieja, filas (con .estado), porDecidir, ...}
  // estados: "anadida" · "quitada" · "no" · "duda" · "pendiente"
  function estado(rev, estimadoId, ctx, baseAhora, elegidas) {
    if (!revValida(rev)) throw new Error("La revisión guardada no se entiende: quítala");
    const ids = {};
    (ctx && ctx.items || []).forEach(i => { if (i && i.id != null) ids[String(i.id)] = true; });
    const dec = (rev.decisiones && typeof rev.decisiones === "object") ? rev.decisiones : {};
    const filas = prepara(rev, ctx, elegidas).map(f => {
      const d = dec[f.id];
      let e;
      if (d && d.d === "si") e = (d.fila == null || ids[String(d.fila)]) ? "anadida" : "quitada";
      else if (d && d.d === "no") e = "no";
      else e = f.ok ? "pendiente" : "duda";
      return Object.assign(f, { estado: e, decision: d || null });
    });
    const otro = rev.estimado !== estimadoId;
    const vieja = otro || !comparaBase(rev.base, baseAhora);
    const cuenta = e => filas.filter(f => f.estado === e).length;
    return { vieja, porque_vieja: otro ? `esta revisión es del estimado #${rev.estimado}` : (vieja ? "el conteo cambió desde la revisión" : ""),
             filas, porDecidir: cuenta("pendiente"), anadidas: cuenta("anadida"), quitadas: cuenta("quitada"),
             nova: cuenta("no"), dudas: cuenta("duda") };
  }
  // Un aviso en palabras (para la tarjeta)
  function textoAviso(a) {
    if (!a) return "";
    if (a.tipo === "alias") return `El catálogo tiene un alias viejo de Bluebeam («${a.alias}»). Edgar dijo que esto lo propone Claude (preguntas §9.4).`;
    if (a.tipo === "parecido") return a.ya ? `¿Ya va en «${a.item}»${a.fila != null ? ` (renglón ${a.fila})` : ""}?`
                                         : `¿Es lo mismo que «${a.item}»${a.fila != null ? ` (renglón ${a.fila})` : ""}?`;
    if (a.tipo === "allowance") return `¿Ya va en «${a.de === "gasto" ? "Otros gastos: " : ""}${a.desc}»?`;
    if (a.tipo === "excluido") return `El estimado dice que no incluye «${a.texto}»`;
    if (a.tipo === "medida") return `La pareja del catálogo «${a.pareja}» es de otra medida que «${a.nombre}»: mira que sea la misma pieza.`;
    if (a.tipo === "catalogo_no_esta") return `Claude dio «${a.nombre}» como pareja del catálogo y no está: se busca por el nombre.`;
    if (a.tipo === "horas_catalogo") return `El catálogo manda: ${a.catalogo} h (Claude decía ${a.claude} h).`;
    if (a.tipo === "precio") return `El bloque traía precio («${a.campo}»): no se usa. Claude nunca pone precio.`;
    if (a.tipo === "dinero") return `«${a.campo}» habla de dinero: el texto se queda para leerlo, pero nada lo usa.`;
    if (a.tipo === "campo") return `Campo que no conozco, tirado: «${a.campo}».`;
    return String(a.tipo || "");
  }

  const API = { VERSION, ORIGEN_REVISION, FAMILIAS_IA, RED_PALABRAS, RED_EXACTAS, HORAS_PALABRAS, OTROS_PALABRAS, LUCES_PALABRAS,
                FUERTES, PALABRAS_VACIAS, PRUEBAS_YA, AVISOS_FRENAN,
                DUENOS, TIPOS_DUDA, normTxt, clave, nucleo, tienePalabra, tieneExacta, medidasDe, medidaDistinta, sinDinero,
                lee, baseDe, comparaBase, guardia, prepara, estCongelado,
                // lo que la tarjeta usa para no repetir lógica
                alPegar, guardable, estado, renglon, revValida, textoAviso, horaUTC, horaLocal, fechaDe, frena, MENSAJES };
  if (typeof module !== "undefined" && module.exports) module.exports = API;
  raiz.RevisionConteo = API;
})(typeof globalThis !== "undefined" ? globalThis : this);
