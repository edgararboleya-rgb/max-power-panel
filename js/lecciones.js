// ============================================================
// Max Power — Lo que aprendió la IA (O-P14, 9-dic).
//
// Una pantalla SOLO para el dueño con las lecciones del asistente (tabla
// asistente_memoria, tipo «leccion»): agrupadas por obra o generales, con
// buscar, corregir el texto, cambiar el nivel, quitar y deshacer. Y avisa de
// las que parece que se contradicen sobre lo mismo.
//
// Tres reglas:
//   · Solo el dueño: la app esconde la entrada al equipo y, además, la base
//     no le deja leer ni tocar nada (es_dueno()). Ver PEGAR-PANTALLAS-NUEVAS.sql (etapa6/semana4/app-325).
//   · Nada se pierde: quitar una lección la guarda entera en el rastro de la
//     base, y «Deshacer» / «Devolver» la deja como estaba.
//   · Solo con señal: aquí no se guarda nada en el teléfono (salvo qué avisos
//     de «pueden chocar» ya descartó Edgar).
//
// Cómo se engancha a js/app.js (una fila en «Más» y una llamada):
//   MXP_LECCIONES.abrir(ctx)   ctx = { usuario, proyectos, personas, avisar, avisarDeshacer, confirmar }
// Los textos van en español; js/i18n.js los pasa a inglés (bloque «O-P14»).
// ============================================================
(function () {
  "use strict";

  const NIVELES = {
    dura: { t: "Regla dura", d: "Manda siempre, en todas las obras." },
    defecto: { t: "Por defecto", d: "Se sigue, salvo que tú digas otra cosa." },
    leccion: { t: "Lección", d: "Algo que le enseñaste una vez." }
  };
  const MAX_LETRAS = 600;
  const LS_NO_CHOCAN = "mxp_lecc_no_chocan";

  // ============================================================
  // LO PURO (sin pantalla): para las pruebas y para pintar
  // ============================================================
  const llano = s => String(s == null ? "" : s).normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
  const esGeneral = sobre => !sobre || sobre === "general";

  // Los verbos con los que se dice quién hace o qué va: «pone», «saca», «lleva», «incluye»…
  const VERBOS = (() => {
    const m = new Map();
    const pon = (verbo, formas) => formas.split(" ").forEach(f => m.set(f, verbo));
    pon("poner", "pon pone ponen poner pongo ponga pongan ponemos puso puesto puesta");
    pon("sacar", "saca sacan sacar saco saque saquen sacamos");
    pon("llevar", "lleva llevan llevar lleve lleven");
    pon("incluir", "incluye incluyen incluir incluido incluida incluidos incluidas");
    pon("ir", "va van");
    pon("cobrar", "cobra cobran cobrar cobramos");
    pon("pagar", "paga pagan pagar pague paguen");
    pon("firmar", "firman firmar firme firmen");   // «firma» casi siempre es la firma (el nombre), no el verbo
    pon("pedir", "pide piden pedir pida pidan");
    pon("usar", "usa usan usar use usen");
    pon("mandar", "manda mandan mandar mande manden");
    pon("dar", "da dan dar");
    pon("instalar", "instala instalan instalar instale instalen instalamos");
    pon("hacer", "hace hacen hacer haga hagan");
    pon("cotizar", "cotiza cotizan cotizar cotice coticen");
    pon("cambiar", "cambia cambian cambiar cambie cambien");
    pon("aplicar", "aplica aplican aplicar aplique apliquen");
    pon("coordinar", "coordina coordinan coordinar coordine");
    pon("tramitar", "tramita tramitan tramitar tramite");
    pon("entregar", "entrega entregan entregar entregue");
    pon("necesitar", "necesita necesitan necesitar");
    pon("repetir", "repite repiten repetir");
    pon("registrar", "registra registran registrar registre");
    return m;
  })();
  const NIEGA = new Set(["no", "nunca", "jamas", "ni", "tampoco"]);
  const PUENTE = new Set(["se", "lo", "la", "le", "los", "las", "les", "nos", "me", "te", "ya"]);
  // Palabras que no dicen de qué se habla (o que salen en casi todas las lecciones)
  const HUECAS = new Set(("para pero como cuando donde este esta estos estas esos esas todo toda todos todas solo siempre nunca tambien " +
    "cada entre sobre desde hasta porque aunque segun antes despues mismo misma otro otra otros otras max power edgar frase texto " +
    "clausula seccion linea parrafo renglon contrato hoja exacto exacta exactamente igual aqui alli tiene tienen quien cual debe nada " +
    "algo cosa parte cuenta sigue leccion aclaracion regla manda anterior").split(" "));
  const raiz = p => p.length > 4 ? p.replace(/(es|s|e)$/, "") : p;

  // De una lección, lo que afirma y lo que niega: [{ v: "poner", k: "caja", palabra: "cajas", niega: true }]
  function dichos(texto) {
    const fuera = [];
    // Lo que va entre comillas es el texto del contrato (casi siempre en inglés): no cuenta
    const limpio = String(texto || "").replace(/«[^»]*»|“[^”]*”|"[^"]*"|«[^»]*$/g, " . ");
    const frases = limpio.split(/[.;()!?\n]|\bpero\b|\bsino\b|\baunque\b|\bsalvo\b/i);
    for (const f of frases) {
      const palabras = (f.match(/[\p{L}\p{N}]+/gu) || []).map(p => ({ p, n: llano(p) }));
      const donde = palabras.map((w, i) => VERBOS.has(w.n) ? i : -1).filter(i => i >= 0);
      donde.forEach((i, cual) => {
        let j = i - 1, conSe = false;
        while (j >= 0 && PUENTE.has(palabras[j].n)) { if (palabras[j].n === "se") conSe = true; j--; }
        const niega = j >= 0 && NIEGA.has(palabras[j].n);
        const sirve = w => w.n.length >= 4 && !HUECAS.has(w.n) && !VERBOS.has(w.n) && !NIEGA.has(w.n) && !/^\d+$/.test(w.n);
        const hasta = cual + 1 < donde.length ? donde[cual + 1] : palabras.length;
        let cosas = palabras.slice(i + 1, Math.min(hasta, i + 9)).filter(sirve);
        // «El permiso no se saca»: lo que se dice va delante del verbo. Se mira delante cuando detrás no hay nada o
        // cuando lleva «se» (solo en el primer verbo de la frase: lo que va delante del segundo ya es del primero)
        if ((!cosas.length || conSe) && cual === 0) cosas = cosas.concat(palabras.slice(Math.max(0, i - 4), i).filter(sirve));
        for (const w of cosas) fuera.push({ v: VERBOS.get(palabras[i].n), k: raiz(w.n), palabra: w.p.toLowerCase(), niega });
      });
    }
    return fuera;
  }

  // Los pares que parece que se contradicen: en el MISMO sitio (la misma obra, o las dos generales), una dice que sí
  // y la otra que no sobre lo mismo («pone cajas» / «no pone cajas»). Es un aviso para mirarlas, no una sentencia.
  function contradicciones(lista) {
    const porSitio = new Map();
    for (const l of lista || []) {
      const sitio = esGeneral(l.sobre) ? "general" : l.sobre;
      const si = new Map(), no = new Map();
      for (const d of dichos(l.texto)) (d.niega ? no : si).set(d.v + "|" + d.k, d.palabra);
      // lo que la misma lección dice de las dos maneras no sirve de pista
      for (const c of [...si.keys()]) if (no.has(c)) { si.delete(c); no.delete(c); }
      if (!porSitio.has(sitio)) porSitio.set(sitio, []);
      porSitio.get(sitio).push({ l, si, no });
    }
    const pares = [];
    for (const grupo of porSitio.values()) {
      for (let i = 0; i < grupo.length; i++) for (let j = i + 1; j < grupo.length; j++) {
        const A = grupo[i], B = grupo[j];
        let hallado = null;
        for (const [c, palabra] of A.si) if (B.no.has(c)) { hallado = { clave: c, palabra }; break; }
        if (!hallado) for (const [c, palabra] of A.no) if (B.si.has(c)) { hallado = { clave: c, palabra }; break; }
        if (hallado) {
          const [a, b] = Number(A.l.id) < Number(B.l.id) ? [A.l, B.l] : [B.l, A.l];
          pares.push({ a: a.id, b: b.id, clave: a.id + "-" + b.id, verbo: hallado.clave.split("|")[0], palabra: hallado.palabra });
        }
      }
    }
    return pares;
  }

  // Buscar: en el texto, en la obra, en el número y en quién la enseñó (sin acentos ni mayúsculas)
  function coincide(l, texto, nombreObra, nombrePersona) {
    const q = llano(texto).trim();
    if (!q) return true;
    const pajar = llano([l.texto, l.sobre, nombreObra, nombrePersona, "n" + l.id, "#" + l.id, l.id].join(" "));
    return q.split(/\s+/).every(trozo => pajar.includes(trozo));
  }

  // Los grupos: primero «Generales», después cada obra por su nombre
  function agrupar(lista, nombreObra) {
    const m = new Map();
    for (const l of lista) {
      const k = esGeneral(l.sobre) ? "general" : l.sobre;
      if (!m.has(k)) m.set(k, { clave: k, general: k === "general", nombre: k === "general" ? "" : (nombreObra(k) || k), lecciones: [] });
      m.get(k).lecciones.push(l);
    }
    const orden = { dura: 0, defecto: 1, leccion: 2 };
    for (const g of m.values()) g.lecciones.sort((a, b) => (orden[a.nivel] - orden[b.nivel]) || (Number(b.id) - Number(a.id)));
    return [...m.values()].sort((a, b) => a.general ? -1 : b.general ? 1 : a.nombre.localeCompare(b.nombre, "es"));
  }

  // ============================================================
  // LA PANTALLA
  // ============================================================
  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const enIngles = () => { try { return localStorage.getItem("mxp_idioma") === "en"; } catch (e) { return false; } };
  const fecha = iso => {
    if (!iso) return "";
    try {
      return new Intl.DateTimeFormat(enIngles() ? "en-US" : "es-US", { timeZone: "America/New_York", day: "numeric", month: "short", year: "numeric" }).format(new Date(iso));
    } catch (e) { return String(iso).slice(0, 10); }
  };

  let ctx = null;
  let E = null;   // el estado de la pantalla mientras está abierta (se cierra a media espera: después de cada await hay que mirar)
  const estadoNuevo = () => ({ lista: [], cambios: [], cargando: true, error: "", sinSQL: false, texto: "", nivel: "todas", soloChoques: false,
    editando: null, borrador: null, ocupado: false, guardando: false, preguntando: false, abiertos: new Set(["general"]), pares: [], rastroAbierto: false });
  let suelto = null;   // una corrección que no se pudo guardar con la pantalla ya cerrada: espera aquí y sale al volver a entrar

  const leerNoChocan = () => { try { const j = JSON.parse(localStorage.getItem(LS_NO_CHOCAN) || "[]"); return new Set(Array.isArray(j) ? j : []); } catch (e) { return new Set(); } };
  const guardarNoChocan = s => { try { localStorage.setItem(LS_NO_CHOCAN, JSON.stringify([...s].slice(-300))); } catch (e) { /* teléfono lleno: vale solo por esta vez */ } };

  const nombreObra = id => { const p = ((ctx && ctx.proyectos) || []).find(x => x.id === id); return p ? p.nombre : ""; };
  const nombrePersona = id => { const n = (ctx && ctx.personas && ctx.personas[id]) || ""; return n ? String(n).split(" ")[0] : ""; };
  const VIA = { armar: "al armar un contrato", conector: "desde el chat de Claude", regla_casa: "regla de la casa" };

  function avisar(msg, esError) { if (ctx && ctx.avisar) ctx.avisar(msg, esError); }
  // Sin señal, el navegador contesta con su jerga en inglés («Failed to fetch»): se dice llano
  const porQue = e => { const m = String((e && e.message) || ""); return !m || e instanceof TypeError || /failed to fetch|load failed|networkerror/i.test(m) ? "Sin señal" : m; };

  function estilos() {
    if (document.getElementById("lecc-estilos")) return;
    const s = document.createElement("style");
    s.id = "lecc-estilos";
    s.textContent = `
.lecc-fondo { position: fixed; inset: 0; z-index: 160; background: var(--mp-sky-1); display: flex; justify-content: center; overflow: hidden; }
.lecc-hoja { width: 100%; max-width: 860px; height: 100%; display: flex; flex-direction: column; background: var(--mp-sky-1); }
.lecc-cab { flex: none; display: flex; align-items: center; gap: .6rem; padding: calc(.6rem + env(safe-area-inset-top, 0px)) 16px .6rem; background: var(--mp-card); border-bottom: 1px solid var(--mp-line); }
.lecc-volver { flex: none; width: 44px; height: 44px; border-radius: var(--r-btn); border: 1px solid var(--mp-line); background: var(--mp-card); color: var(--mp-navy); font: inherit; font-size: var(--fs-7); font-weight: 700; line-height: 1; cursor: pointer; }
.lecc-volver:focus-visible, .lecc-chipf:focus-visible, .lecc-grupo > summary:focus-visible, .lecc-choque-aviso:focus-visible { outline: 3px solid var(--mp-blue); outline-offset: 2px; }
.lecc-kicker { font-size: var(--fs-small); font-weight: 700; color: var(--cu-dark); }
.lecc-cab h2 { margin: 0; font-size: var(--fs-7); font-weight: 800; color: var(--mp-ink); line-height: 1.2; }
.lecc-cuerpo { flex: 1; min-height: 0; overflow-y: auto; -webkit-overflow-scrolling: touch; padding: 14px 16px calc(28px + env(safe-area-inset-bottom, 0px)); }
.lecc-intro { margin: 0 0 .8rem; font-size: var(--fs-4); color: var(--mp-ink-2); line-height: 1.45; }
.lecc-buscar { width: 100%; box-sizing: border-box; min-height: 48px; padding: .6rem .8rem; border: 1px solid var(--mp-line); border-radius: var(--r-field); background: var(--mp-card); color: var(--mp-ink); font: inherit; font-size: var(--fs-5); }
.lecc-filtros { display: flex; flex-wrap: wrap; gap: .4rem; margin: .7rem 0 .9rem; }
.lecc-chipf { min-height: 44px; padding: 0 .8rem; border-radius: 999px; border: 1px solid var(--mp-line); background: var(--mp-card); color: var(--mp-navy); font: inherit; font-size: var(--fs-3); font-weight: 700; cursor: pointer; }
.lecc-chipf[aria-pressed="true"] { background: var(--mp-navy); border-color: var(--mp-navy); color: var(--mp-white); }
.lecc-chipf.choques { border-color: var(--mp-warn-bd); background: var(--mp-warn-bg); color: var(--mp-warn-tx); }
.lecc-chipf.choques[aria-pressed="true"] { background: var(--mp-warn-tx); border-color: var(--mp-warn-tx); color: var(--mp-white); }
.lecc-nota { margin: 0 0 .9rem; padding: .7rem .8rem; border-radius: var(--r-btn); border: 1px solid var(--mp-warn-bd); background: var(--mp-warn-bg); color: var(--mp-warn-tx); font-size: var(--fs-3); line-height: 1.45; }
.lecc-nota.rojo { border-color: var(--mp-danger-bd); background: var(--mp-danger-bg); color: var(--mp-danger-tx); }
.lecc-nota .accion { margin-top: .5rem; }
.lecc-grupo { margin: 0 0 .7rem; background: var(--mp-card); border: 1px solid var(--mp-line); border-radius: var(--r-card); overflow: hidden; }
.lecc-grupo > summary { list-style: none; cursor: pointer; display: flex; align-items: center; gap: .5rem; min-height: 52px; padding: .3rem .9rem; font-size: var(--fs-6); font-weight: 800; color: var(--mp-ink); }
.lecc-grupo > summary::-webkit-details-marker { display: none; }
.lecc-grupo > summary .lecc-g-nombre { flex: 1; min-width: 0; overflow-wrap: anywhere; }
.lecc-grupo > summary .lecc-g-n { flex: none; font-size: var(--fs-3); font-weight: 700; color: var(--mp-ink-2); }
.lecc-grupo > summary .lecc-g-flecha { flex: none; color: var(--cu-dark); font-weight: 700; transition: transform .15s var(--mp-ease); }
.lecc-grupo[open] > summary .lecc-g-flecha { transform: rotate(90deg); }
.lecc-item { padding: .8rem .9rem .9rem; border-top: 1px solid var(--mp-sky-2); }
.lecc-item.choca { background: var(--mp-warn-bg); }
.lecc-item.mira { outline: 3px solid var(--mp-blue); outline-offset: -3px; }
.lecc-linea { display: flex; flex-wrap: wrap; align-items: center; gap: .3rem .5rem; margin-bottom: .4rem; }
.lecc-chip { display: inline-block; padding: .15rem .55rem; border-radius: 999px; font-size: var(--fs-small); font-weight: 700; border: 1px solid var(--mp-line); background: var(--mp-sky-2); color: var(--mp-teal-text); }
.lecc-chip.dura { background: var(--night); border-color: var(--night); color: var(--mp-white); }
.lecc-chip.defecto { background: var(--mp-ok-bg); border-color: var(--mp-ok-bd); color: var(--mp-ok); }
.lecc-meta { font-size: var(--fs-small); color: var(--mp-ink-2); }
.lecc-texto { margin: 0; font-size: var(--fs-5); line-height: 1.5; color: var(--mp-ink); overflow-wrap: anywhere; white-space: pre-wrap; }
.lecc-texto.antes { font-size: var(--fs-3); color: var(--mp-ink-2); }
.lecc-choque-aviso { display: block; width: 100%; text-align: left; margin: .6rem 0 0; padding: .55rem .7rem; min-height: 44px; border-radius: var(--r-btn); border: 1px solid var(--mp-warn-bd); background: var(--mp-card); color: var(--mp-warn-tx); font: inherit; font-size: var(--fs-3); font-weight: 650; line-height: 1.4; cursor: pointer; }
.lecc-botones { display: flex; flex-wrap: wrap; gap: .5rem; margin-top: .7rem; }
.lecc-botones .accion { min-height: 44px; }
.lecc-form label { display: block; margin: .6rem 0 .25rem; font-size: var(--fs-label); font-weight: 700; color: var(--mp-ink-2); }
.lecc-form textarea, .lecc-form select { width: 100%; box-sizing: border-box; padding: .6rem .7rem; border: 1px solid var(--mp-line); border-radius: var(--r-field); background: var(--mp-card); color: var(--mp-ink); font: inherit; font-size: var(--fs-5); line-height: 1.45; }
.lecc-form textarea { min-height: 9.5rem; resize: vertical; }
.lecc-form select { min-height: 48px; }
.lecc-cuenta { margin-top: .25rem; font-size: var(--fs-small); color: var(--mp-ink-2); text-align: right; }
.lecc-cuenta.pasa { color: var(--mp-danger-tx); font-weight: 700; }
.lecc-ayuda { margin: .3rem 0 0; font-size: var(--fs-small); color: var(--mp-ink-2); }
.lecc-vacio { padding: 1.4rem .9rem; text-align: center; color: var(--mp-ink-2); font-size: var(--fs-4); }
.lecc-rastro-t { font-size: var(--fs-3); font-weight: 700; color: var(--mp-ink-2); }
@media (min-width: 900px) { .lecc-fondo { background: var(--tinta-18); padding: 24px; } .lecc-hoja { border-radius: var(--r-card); overflow: hidden; box-shadow: var(--mp-shadow-lg); } }
`;
    document.head.appendChild(s);
  }

  // ---------- Leer de la base ----------
  async function cargar() {
    const DB = window.MXP_DB;
    if (!E) return;
    const yo = E, turno = yo.turno = (yo.turno || 0) + 1;
    const sigue = () => E === yo && yo.turno === turno;   // se cerró, o ya hay otra carga más nueva: esta no pinta
    if (!DB || typeof DB._leer !== "function") { E.cargando = false; E.error = "No pude leer las lecciones."; pintar(); return; }
    try {
      const filas = await DB._leer("asistente_memoria?tipo=eq.leccion&select=id,creado,usuario_id,sobre,resultado,nivel,entrada&order=id.asc");
      if (!sigue()) return;
      E.lista = (Array.isArray(filas) ? filas : []).map(f => ({
        id: f.id, creado: f.creado, usuario: f.usuario_id, sobre: esGeneral(f.sobre) ? "general" : f.sobre,
        texto: String(f.resultado || ""), nivel: NIVELES[f.nivel] ? f.nivel : "leccion", via: (f.entrada && f.entrada.via) || ""
      }));
      E.error = "";
    } catch (e) {
      if (!sigue()) return;
      E.cargando = false;
      E.error = porQue(e);
      pintar();
      return;
    }
    try {
      const c = await DB._rpc("fn_lecciones_cambios");
      if (!sigue()) return;
      E.cambios = Array.isArray(c) ? c : [];
      E.sinSQL = false;
    } catch (e) {
      if (!sigue()) return;
      E.cambios = [];
      // PGRST202: a la base le falta PEGAR-PANTALLAS-NUEVAS.sql. Se puede leer todo, pero todavía no corregir ni quitar.
      // Cualquier otro fallo (un corte de señal a media carga) no es eso: se dice y se deja reintentar.
      if (e && (e.codigo === "PGRST202" || e.status === 404)) E.sinSQL = true;
      else { E.cargando = false; E.error = porQue(e); pintar(); return; }
    }
    E.cargando = false;
    const callados = leerNoChocan();
    E.pares = contradicciones(E.lista).filter(p => !callados.has(p.clave));
    pintar();
    recoger();
  }

  // ---------- Pintar ----------
  function visibles() {
    const conChoque = new Set();
    E.pares.forEach(p => { conChoque.add(String(p.a)); conChoque.add(String(p.b)); });
    return E.lista.filter(l =>
      (E.nivel === "todas" || l.nivel === E.nivel) &&
      (!E.soloChoques || conChoque.has(String(l.id))) &&
      coincide(l, E.texto, nombreObra(l.sobre), nombrePersona(l.usuario)));
  }

  function itemHTML(l) {
    const pares = E.pares.filter(p => String(p.a) === String(l.id) || String(p.b) === String(l.id));
    const quien = nombrePersona(l.usuario);
    const meta = `<span>N.º</span> <span data-no-i18n>${esc(l.id)}</span> · <span data-no-i18n>${esc(fecha(l.creado))}</span>` +
      (quien ? ` · <span data-no-i18n>${esc(quien)}</span>` : "") + (VIA[l.via] ? ` · <span>${esc(VIA[l.via])}</span>` : "");
    if (E.editando === l.id) {
      const b = E.borrador || l;   // lo que se lleva escrito: si la lista se vuelve a pintar (falló el guardado, se buscó algo), sigue ahí
      const quieto = E.guardando ? " disabled" : "";   // mientras se guarda no se escribe: lo que se añadiera no iría en lo guardado
      return `
      <article class="lecc-item" data-id="${esc(l.id)}" id="lecc-item-${esc(l.id)}">
        <form class="lecc-form" data-form="${esc(l.id)}">
          <div class="lecc-linea"><span class="lecc-meta">${meta}</span></div>
          <label for="lecc-ta-${esc(l.id)}">Lo que dice la lección</label>
          <textarea id="lecc-ta-${esc(l.id)}" maxlength="${MAX_LETRAS}" data-no-i18n${quieto}>${esc(b.texto)}</textarea>
          <div class="lecc-cuenta${b.texto.length >= MAX_LETRAS ? " pasa" : ""}" aria-live="polite"><span data-no-i18n class="lecc-cuenta-n">${b.texto.length}</span> <span>de 600 letras</span></div>
          <label for="lecc-nv-${esc(l.id)}">Nivel</label>
          <select id="lecc-nv-${esc(l.id)}"${quieto}>
            ${Object.keys(NIVELES).map(k => `<option value="${k}"${k === b.nivel ? " selected" : ""}>${esc(NIVELES[k].t)}</option>`).join("")}
          </select>
          <p class="lecc-ayuda lecc-nivel-d">${esc(NIVELES[b.nivel].d)}</p>
          <div class="lecc-botones">
            <button type="submit" class="accion"${E.ocupado ? " disabled" : ""}>${E.guardando ? "Guardando…" : "Guardar"}</button>
            <button type="button" class="accion secundaria" data-cancelar${quieto}>Cancelar</button>
          </div>
        </form>
      </article>`;
    }
    const avisos = pares.map(p => {
      const otra = String(p.a) === String(l.id) ? p.b : p.a;
      return `<button type="button" class="lecc-choque-aviso" data-ver="${esc(otra)}" data-par="${esc(p.clave)}">
        <span>Puede chocar con la n.º</span> <span data-no-i18n>${esc(otra)}</span><span>: una dice que sí y la otra que no sobre</span> <span data-no-i18n>«${esc(p.palabra)}»</span>. <span>Toca para verla.</span>
      </button>`;
    }).join("");
    const tocar = E.sinSQL ? "" : `
        <div class="lecc-botones">
          <button type="button" class="accion secundaria" data-editar="${esc(l.id)}"${E.ocupado ? " disabled" : ""}>Corregir</button>
          <button type="button" class="accion peligro" data-quitar="${esc(l.id)}"${E.ocupado ? " disabled" : ""}>Quitar</button>
          ${pares.length ? `<button type="button" class="accion secundaria" data-nochocan="${esc(pares.map(p => p.clave).join(","))}">No chocan</button>` : ""}
        </div>`;
    return `
      <article class="lecc-item${pares.length ? " choca" : ""}" data-id="${esc(l.id)}" id="lecc-item-${esc(l.id)}">
        <div class="lecc-linea"><span class="lecc-chip ${esc(l.nivel)}">${esc(NIVELES[l.nivel].t)}</span><span class="lecc-meta">${meta}</span></div>
        <p class="lecc-texto" data-no-i18n>${esc(l.texto)}</p>
        ${avisos}${tocar}
      </article>`;
  }

  function rastroHTML() {
    if (E.sinSQL || !E.cambios.length) return "";
    const filas = E.cambios.map(c => {
      const quitada = c.accion === "quitar";
      const sitio = esGeneral(c.sobre) ? "" : (nombreObra(c.sobre) || c.sobre);
      return `
      <article class="lecc-item" data-cambio="${esc(c.cambio_id)}">
        <div class="lecc-linea">
          <span class="lecc-chip">${quitada ? "Quitada" : "Corregida"}</span>
          <span class="lecc-meta"><span>N.º</span> <span data-no-i18n>${esc(c.leccion_id)}</span> · <span data-no-i18n>${esc(fecha(c.cambiado_el))}</span>${sitio ? ` · <span data-no-i18n>${esc(sitio)}</span>` : ` · <span>General</span>`}</span>
        </div>
        ${quitada ? "" : `<div class="lecc-rastro-t">Antes decía:</div>`}
        <p class="lecc-texto antes" data-no-i18n>${esc(c.texto_antes)}</p>
        ${!quitada && c.nivel_antes !== c.nivel_despues ? `<p class="lecc-ayuda"><span>Nivel de antes:</span> <span>${esc((NIVELES[c.nivel_antes] || NIVELES.leccion).t)}</span></p>` : ""}
        <div class="lecc-botones">
          ${c.se_puede
            ? `<button type="button" class="accion secundaria" data-deshacer="${esc(c.cambio_id)}"${E.ocupado ? " disabled" : ""}>${quitada ? "Devolver" : "Deshacer"}</button>`
            : `<span class="lecc-ayuda">Tiene un cambio más nuevo: deshaz primero ese.</span>`}
        </div>
      </article>`;
    }).join("");
    return `
      <details class="lecc-grupo" id="lecc-rastro"${E.rastroAbierto ? " open" : ""}>
        <summary><span class="lecc-g-nombre">Quitadas y corregidas</span><span class="lecc-g-n" data-no-i18n>${E.cambios.length}</span><span class="lecc-g-flecha" aria-hidden="true">›</span></summary>
        ${filas}
      </details>`;
  }

  function listaHTML() {
    if (E.cargando) return `<div class="lecc-vacio">Cargando…</div>`;
    if (E.error) return `<div class="lecc-nota rojo" role="alert"><span>${esc(E.error)}</span><br><button type="button" class="accion secundaria" data-reintentar>Reintentar</button></div>`;
    const ver = visibles();
    const filtrando = !!(E.texto.trim() || E.nivel !== "todas" || E.soloChoques);
    if (!E.lista.length) return `<div class="lecc-vacio">La IA todavía no tiene lecciones guardadas.</div>` + rastroHTML();
    if (!ver.length) return `<div class="lecc-vacio">Ninguna lección con eso.</div>` + rastroHTML();
    const grupos = agrupar(ver, nombreObra);
    return grupos.map(g => {
      const abierto = filtrando || E.abiertos.has(g.clave) || g.lecciones.some(l => l.id === E.editando);
      return `
      <details class="lecc-grupo" data-grupo="${esc(g.clave)}"${abierto ? " open" : ""}>
        <summary>
          <span class="lecc-g-nombre"${g.general ? "" : " data-no-i18n"}>${g.general ? "Generales (valen para todas las obras)" : esc(g.nombre)}</span>
          <span class="lecc-g-n" data-no-i18n>${g.lecciones.length}</span><span class="lecc-g-flecha" aria-hidden="true">›</span>
        </summary>
        ${g.lecciones.map(itemHTML).join("")}
      </details>`;
    }).join("") + rastroHTML();
  }

  function filtrosHTML() {
    const n = k => E.lista.filter(l => l.nivel === k).length;
    const chip = (k, t, cuantas) => `<button type="button" class="lecc-chipf" data-nivel="${k}" aria-pressed="${E.nivel === k && !E.soloChoques}"><span>${t}</span> <span data-no-i18n>${cuantas}</span></button>`;
    return chip("todas", "Todas", E.lista.length) + chip("dura", "Reglas duras", n("dura")) + chip("defecto", "Por defecto", n("defecto")) + chip("leccion", "Lecciones", n("leccion")) +
      (E.pares.length ? `<button type="button" class="lecc-chipf choques" data-choques aria-pressed="${E.soloChoques}"><span>Pueden chocar</span> <span data-no-i18n>${E.pares.length}</span></button>` : "");
  }

  function pintar() {
    const $c = document.getElementById("lecc-cuerpo");
    if (!$c || !E) return;
    const y = $c.scrollTop;
    const $f = document.getElementById("lecc-filtros"), $n = document.getElementById("lecc-notas"), $l = document.getElementById("lecc-lista");
    $f.innerHTML = E.cargando || E.error ? "" : filtrosHTML();
    $n.innerHTML = (E.sinSQL && !E.cargando && !E.error
      ? `<p class="lecc-nota">Por ahora solo se pueden leer. Para corregirlas o quitarlas desde aquí, a la base le falta un paso: dile a Claude «pon el SQL de las lecciones».</p>` : "") +
      (E.pares.length && !E.cargando && !E.error
      ? `<p class="lecc-nota"><span>Hay lecciones que parece que se contradicen: una dice que sí y otra que no sobre lo mismo. Míralas y corrige o quita la que sobre.</span> <span>Pares:</span> <span data-no-i18n>${E.pares.length}</span></p>` : "");
    $l.innerHTML = listaHTML();
    $c.scrollTop = y;
  }

  // ---------- Hacer ----------
  // Una cosa a la vez por pantalla. Si la pantalla se cierra mientras la base contesta, el resultado (o el fallo) se dice igual.
  // «yo» es la pantalla que lo pidió, o null si se pide desde un aviso con la pantalla ya cerrada.
  async function conBase(fn, args, bien, yo) {
    if (yo && yo.ocupado) return null;
    if (yo) { yo.ocupado = true; pintar(); }   // los botones se apagan: un toque mientras tanto se perdería callado
    let r;
    try { r = await window.MXP_DB._rpc(fn, args); }
    catch (e) {
      if (yo) yo.ocupado = yo.guardando = false;
      avisar("No se pudo: " + porQue(e), true);
      pintar();
      return null;
    }
    if (yo) yo.ocupado = yo.guardando = false;
    return bien(r || {});
  }
  // Desde el rastro de la pantalla o desde el botón «Deshacer» del aviso, que sigue ahí aunque la pantalla ya esté cerrada
  // (el del aviso no espera turno: solo se puede tocar una vez, y si se callara nadie sabría que no se deshizo)
  async function deshacer(cambioId, deAviso) {
    await conBase("fn_leccion_deshacer", { p_cambio: Number(cambioId) }, async () => {
      await cargar();
      avisar("Listo: quedó como estaba.");
    }, deAviso ? null : E);
  }
  function conDeshacer(msg, cambioId) {
    if (ctx && ctx.avisarDeshacer && cambioId) ctx.avisarDeshacer(msg, () => deshacer(cambioId, true));
    else avisar(msg);
  }
  async function guardar(id, texto, nivel) {
    const l = E.lista.find(x => String(x.id) === String(id));
    if (!l || E.ocupado) return;
    const limpio = enUnaLinea(texto);
    if (limpio.length < 3) { avisar("La lección no puede quedar vacía. Si ya no vale, quítala.", true); return; }
    if (limpio.length > MAX_LETRAS) { avisar("La lección tiene que llevar entre 3 y 600 letras.", true); return; }
    if (limpio === l.texto && nivel === l.nivel) { E.editando = E.borrador = null; pintar(); return; }
    const yo = E;
    yo.borrador = { texto: String(texto), nivel };
    yo.guardando = true;
    const hecho = await conBase("fn_leccion_guardar", { p_id: Number(id), p_texto: limpio, p_nivel: nivel }, async r => {
      if (E === yo) E.editando = E.borrador = null;
      await cargar();
      conDeshacer("Lección corregida.", r.cambio_id);
      return true;
    }, yo);
    // No se guardó y la pantalla ya no está: lo escrito no se tira
    if (!hecho && E !== yo) { suelto = { id: l.id, texto: yo.borrador.texto, nivel }; recoger(); }
  }
  function recoger() {
    if (!suelto || !E || E.cargando || E.editando != null || !E.lista.some(l => l.id === suelto.id)) return;
    E.editando = suelto.id;
    E.borrador = { texto: suelto.texto, nivel: suelto.nivel };
    suelto = null;
    verLeccion(E.editando);
  }
  async function quitar(id) {
    const l = E.lista.find(x => String(x.id) === String(id));
    if (!l) return;
    if (l.nivel === "dura" && !window.confirm("Es una regla dura de la casa: la IA la sigue siempre.\n¿La quitas?")) return;
    await conBase("fn_leccion_quitar", { p_id: Number(id) }, async r => {
      await cargar();
      // El asistente guarda unas horas lo último que consultó en el chat, y ahí puede seguir el texto: no se promete que ya no la usa
      conDeshacer("Lección quitada. La IA puede tardar unas horas en olvidarla del todo.", r.cambio_id);
    }, E);
  }
  const apuntarBorrador = f => { if (E) E.borrador = { texto: f.querySelector("textarea").value, nivel: f.querySelector("select").value }; };
  const enUnaLinea = t => String(t || "").replace(/\s+/g, " ").trim();
  // Lo escrito no se tira sin preguntar. «seguir» es lo que iba a cerrar la corrección (abrir otra, cancelar, volver o Escape): se hace
  // al momento si no hay nada que perder (ni el texto ni el nivel cambiaron, o ya se está guardando)
  function sinPerder(seguir) {
    const yo = E, b = yo.borrador, l = b && !yo.guardando && yo.lista.find(x => x.id === yo.editando);
    if (!l || (enUnaLinea(b.texto) === enUnaLinea(l.texto) && b.nivel === l.nivel)) { seguir(); return; }
    const m = "Tienes una corrección sin guardar. Si la dejas, se pierde lo que cambiaste.\n¿La dejas?";
    yo.preguntando = true;
    (ctx.confirmar ? ctx.confirmar(m, { si: "Dejarla", no: "Seguir corrigiendo", peligro: true }) : Promise.resolve(window.confirm(m))).then(si => {
      yo.preguntando = false;
      if (E !== yo) return;
      if (si) seguir();
      else if (!document.getElementById("lecc-ta-" + l.id)) verLeccion(l.id);   // un filtro la escondía: se enseña
    });
  }
  const soltar = () => sinPerder(() => { E.editando = E.borrador = null; pintar(); });
  const salir = () => sinPerder(cerrar);
  function verLeccion(id) {
    const l = E.lista.find(x => String(x.id) === String(id));
    if (!l) return;
    E.abiertos.add(l.sobre);
    // si un filtro la esconde, se quita el filtro para poder enseñarla
    const tapada = () => !visibles().some(x => String(x.id) === String(id));
    if (tapada()) { E.texto = ""; E.nivel = "todas"; const $b = document.getElementById("lecc-buscar"); if ($b) $b.value = ""; }
    if (tapada()) E.soloChoques = false;
    pintar();
    const $i = document.getElementById("lecc-item-" + id);
    if ($i) {
      $i.scrollIntoView({ block: "center" });
      $i.classList.add("mira");
      setTimeout(() => $i.classList.remove("mira"), 2600);
    }
  }

  // ---------- Abrir y cerrar ----------
  function cerrar() {
    const $p = document.getElementById("lecc-pantalla");
    if ($p) $p.remove();
    document.removeEventListener("keydown", tecla);
    document.body.style.overflow = "";
    E = null;
  }
  function tecla(ev) {
    if (ev.key !== "Escape" || !E || E.preguntando) return;   // con la pregunta abierta, esa tecla es de la pregunta
    ev.preventDefault();   // si no, la misma tecla cerraría la ventana de la pregunta nada más salir
    if (E.editando != null && !E.guardando) soltar(); else salir();
  }

  function abrir(contexto) {
    ctx = contexto || {};
    // Solo el dueño. (La base tampoco le da nada a nadie más.)
    if (!ctx.usuario || !ctx.usuario.finanzas) return false;
    if (document.getElementById("lecc-pantalla")) return true;
    estilos();
    E = estadoNuevo();
    const $p = document.createElement("div");
    $p.id = "lecc-pantalla";
    $p.className = "lecc-fondo";
    $p.setAttribute("role", "dialog");
    $p.setAttribute("aria-modal", "true");
    $p.setAttribute("aria-label", "Lo que aprendió la IA");
    $p.innerHTML = `
      <div class="lecc-hoja">
        <header class="lecc-cab">
          <button type="button" class="lecc-volver" id="lecc-volver" aria-label="Volver">‹</button>
          <div><div class="lecc-kicker">Asistente</div><h2>Lo que aprendió la IA</h2></div>
        </header>
        <div class="lecc-cuerpo" id="lecc-cuerpo">
          <p class="lecc-intro">Esto es lo que la IA tiene apuntado y usa al armar contratos, estimados y respuestas. Si algo ya no vale, corrígelo o quítalo: nada se pierde, se puede deshacer.</p>
          <input type="search" id="lecc-buscar" class="lecc-buscar" placeholder="Buscar: una palabra, una obra o un número" aria-label="Buscar en las lecciones" autocomplete="off">
          <div class="lecc-filtros" id="lecc-filtros"></div>
          <div id="lecc-notas"></div>
          <div id="lecc-lista"></div>
        </div>
      </div>`;
    document.body.appendChild($p);
    document.body.style.overflow = "hidden";
    document.addEventListener("keydown", tecla);
    document.getElementById("lecc-volver").addEventListener("click", salir);
    document.getElementById("lecc-buscar").addEventListener("input", ev => {
      E.texto = ev.target.value;
      document.getElementById("lecc-lista").innerHTML = listaHTML();
    });
    $p.addEventListener("toggle", ev => {
      const d = ev.target;
      if (!E || !d || !d.matches) return;
      if (d.id === "lecc-rastro") { E.rastroAbierto = d.open; return; }
      if (!d.matches(".lecc-grupo[data-grupo]")) return;
      if (d.open) E.abiertos.add(d.dataset.grupo); else E.abiertos.delete(d.dataset.grupo);
    }, true);
    $p.addEventListener("click", ev => {
      if (!E) return;
      const b = ev.target.closest("button");
      if (!b || !$p.contains(b)) return;
      if (b.dataset.nivel) { E.nivel = b.dataset.nivel; E.soloChoques = false; pintar(); }
      else if (b.hasAttribute("data-choques")) { E.soloChoques = !E.soloChoques; if (E.soloChoques) E.nivel = "todas"; pintar(); }
      else if (b.hasAttribute("data-reintentar")) { E.cargando = true; E.error = ""; pintar(); cargar(); }
      else if (b.dataset.editar) {
        const id = E.lista.find(x => String(x.id) === b.dataset.editar).id;
        sinPerder(() => { E.editando = id; E.borrador = null; pintar(); const $t = document.getElementById("lecc-ta-" + id); if ($t) $t.focus(); });
      }
      else if (b.hasAttribute("data-cancelar")) soltar();
      else if (b.dataset.quitar) quitar(b.dataset.quitar);
      else if (b.dataset.deshacer) { E.rastroAbierto = true; deshacer(b.dataset.deshacer); }
      else if (b.dataset.ver) verLeccion(b.dataset.ver);
      else if (b.dataset.nochocan) {
        const s = leerNoChocan();
        b.dataset.nochocan.split(",").forEach(k => s.add(k));
        guardarNoChocan(s);
        E.pares = E.pares.filter(p => !s.has(p.clave));
        if (!E.pares.length) E.soloChoques = false;
        pintar();
      }
    });
    $p.addEventListener("submit", ev => {
      const f = ev.target.closest("form[data-form]");
      if (!f) return;
      ev.preventDefault();
      guardar(f.dataset.form, f.querySelector("textarea").value, f.querySelector("select").value);
    });
    $p.addEventListener("input", ev => {
      const f = ev.target.closest && ev.target.closest("form[data-form]");
      if (!f || ev.target.tagName !== "TEXTAREA") return;
      apuntarBorrador(f);
      const n = ev.target.value.length, $n = f.querySelector(".lecc-cuenta-n");
      $n.textContent = n;
      $n.parentElement.classList.toggle("pasa", n >= MAX_LETRAS);
    });
    $p.addEventListener("change", ev => {
      const f = ev.target.closest && ev.target.closest("form[data-form]");
      if (!f || ev.target.tagName !== "SELECT") return;
      apuntarBorrador(f);
      f.querySelector(".lecc-nivel-d").textContent = (NIVELES[ev.target.value] || NIVELES.leccion).d;
    });
    pintar();
    document.getElementById("lecc-volver").focus();
    cargar();
    return true;
  }

  window.MXP_LECCIONES = { abrir, cerrar, contradicciones, dichos, coincide, agrupar, niveles: NIVELES };
})();
