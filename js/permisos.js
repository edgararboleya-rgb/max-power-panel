// ============================================================
// Max Power — Permisos de obra con fecha (O-H4)
// Cada obra con su permiso: número, condado o ciudad, el día en que salió y la última
// inspección aprobada. En Florida un permiso caduca a los 180 días sin una inspección
// aprobada (FBC 105.4.1 y 105.4.1.3): la app avisa desde el día 150.
//
// · La base: PEGAR-PANTALLAS-NUEVAS.sql, en etapa6/semana4/app-325 (tabla permisos_obra, cerrada; se lee con
//   fn_permisos_lista() y se escribe con fn_permiso_guardar(), solo un dueño).
//   Si ese SQL todavía no está puesto, este archivo no pinta nada y la app queda igual.
// · Sin dinero: el permiso lo ve todo el equipo (hace falta en la obra). La nota del
//   permiso y el aviso del inicio son solo del dueño.
// · El reloj (arriba) no toca la pantalla y lo prueba pruebas/permisos.mjs. Es la MISMA
//   regla que la vista v_permisos_reloj de la base (la que lee el cerebro).
// · La pantalla (abajo) trae sus dos idiomas dentro: sus cajas van marcadas data-no-i18n
//   para que el traductor de js/i18n.js no las toque.
// ============================================================
(function (raiz) {
  "use strict";

  const DIAS_CADUCA = 180;   // FBC 105.4.1 y 105.4.1.3
  const citaCodigo = en => "FBC 105.4.1" + (en ? " and " : " y ") + "105.4.1.3";
  const DIAS_AVISO = 150;    // desde aquí se avisa (quedan 30)

  // ---------- El reloj (sin pantalla) ----------
  const esFecha = s => typeof s === "string" && /^\d{4}-\d{2}-\d{2}$/.test(s);
  const aDia = s => Math.round(Date.parse(s + "T00:00:00Z") / 86400000);
  const deDia = n => new Date(n * 86400000).toISOString().slice(0, 10);
  const masDias = (iso, n) => deDia(aDia(iso) + n);
  const diasEntre = (desde, hasta) => aDia(hasta) - aDia(desde);
  const mayor = (...fs) => fs.filter(esFecha).sort().pop() || null;
  // «hoy» en Florida, sea cual sea el reloj del teléfono
  function hoyFlorida(ahora) {
    try { return new Intl.DateTimeFormat("en-CA", { timeZone: "America/New_York" }).format(ahora || new Date()); }
    catch (e) { return (ahora || new Date()).toISOString().slice(0, 10); }
  }
  const numeroLimpio = s => String(s == null ? "" : s).trim().replace(/\s+/g, " ").toUpperCase();
  const numeroValido = s => /^[A-Z0-9][A-Z0-9 ./#-]{2,39}$/.test(numeroLimpio(s));

  // ¿Es una inspección aprobada de ese permiso? (campos: proyecto, permiso, fecha, resultado). Si lleva número, solo vale para ese permiso.
  function pasoEse(perm, i) {
    const obra = i.proyecto !== undefined ? i.proyecto : i.proyecto_id, num = numeroLimpio(i.permiso);
    return obra === perm.proyecto_id && i.resultado === "paso" && (!num || num === perm.numero);
  }
  // La última inspección aprobada que vale para ese permiso, de la lista de inspecciones de la app
  function ultimaDeInspecciones(perm, inspecciones, hoy) {
    let ultima = null;
    for (const i of inspecciones || []) {
      if (!pasoEse(perm, i) || !esFecha(i.fecha) || i.fecha > hoy) continue;
      if (esFecha(perm.emitido_el) && i.fecha < perm.emitido_el) continue;
      if (!ultima || i.fecha > ultima) ultima = i.fecha;
    }
    return ultima;
  }

  // Una aprobada sin fecha no le da cuerda al reloj (no se sabe desde cuándo), y hay que decirlo: en la lista sale con su «Pasó».
  // Si ya hay un día apuntado a mano, no: es justo lo que se le pide.
  const aprobadaSinFecha = (perm, inspecciones) => (perm.estado || "abierto") === "abierto" && !esFecha(perm.ultima_a_mano)
    && (inspecciones || []).some(i => pasoEse(perm, i) && !esFecha(i.fecha));

  // El reloj de un permiso. «inspecciones» es opcional: sin ella (o si no se pudo leer) se usa lo que ya contó la base.
  function reloj(perm, inspecciones, hoy) {
    hoy = hoy || hoyFlorida();
    const aMano = esFecha(perm.ultima_a_mano) ? perm.ultima_a_mano : (esFecha(perm.ultima_aprobada_el) ? perm.ultima_aprobada_el : null);
    const deInsp = inspecciones ? ultimaDeInspecciones(perm, inspecciones, hoy)
      : (esFecha(perm.ultima_de_inspecciones) ? perm.ultima_de_inspecciones : null);
    const ultima = mayor(aMano, deInsp);
    const base = mayor(perm.emitido_el, ultima);
    const estado = perm.estado || "abierto";
    if (!base) return { nivel: estado !== "abierto" ? "cerrado" : "sin_fecha", ultima: null, base: null, diasSin: null, caduca: null, quedan: null };
    const caduca = mayor(masDias(base, DIAS_CADUCA), perm.prorroga_hasta);
    const quedan = diasEntre(hoy, caduca);
    const nivel = estado !== "abierto" ? "cerrado" : quedan <= 0 ? "caducado" : quedan <= DIAS_CADUCA - DIAS_AVISO ? "aviso" : "bien";
    return { nivel, ultima, base, diasSin: diasEntre(base, hoy), caduca, quedan };
  }

  // La clave de la alerta: la MISMA que usa el cerebro. Con ella se calla («silencia lo del permiso de Villanti»).
  const claveAviso = p => "permiso:" + p.proyecto_id + ":" + p.numero;
  // Los que hay que enseñar en el inicio del dueño: primero lo más cerca de caducar.
  // 325: lo que el dueño calló no sale mientras dure, como en los demás avisos del inicio desde la 324.
  // «silencios» = { clave: último día callada } (state.silencios); sin ellos (una copia vieja del teléfono) sale todo.
  function porAvisar(lista, inspecciones, hoy, silencios) {
    hoy = hoy || hoyFlorida();
    const callado = p => { const hasta = (silencios || {})[claveAviso(p)]; return !!hasta && hasta >= hoy; };
    return (lista || []).map(p => ({ p, r: reloj(p, inspecciones, hoy) }))
      .filter(x => (x.r.nivel === "aviso" || x.r.nivel === "caducado") && !callado(x.p))
      .sort((a, b) => a.r.quedan - b.r.quedan || String(a.p.numero).localeCompare(String(b.p.numero)));
  }
  const sinFecha = (lista, inspecciones, hoy) => (lista || []).filter(p => reloj(p, inspecciones, hoy).nivel === "sin_fecha");

  // ---------- Los textos (dos idiomas) ----------
  let EN = false;
  const t = (es, en) => (EN ? en : es);
  const MES = { es: ["", "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"],
                en: ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"] };
  function fechaBonita(iso, en) {
    if (!esFecha(iso)) return "";
    const [a, m, d] = iso.split("-").map(Number);
    return (en === undefined ? EN : en) ? `${MES.en[m]} ${d}, ${a}` : `${d} ${MES.es[m]} ${a}`;
  }
  const dias = (n, en) => ((en === undefined ? EN : en) ? `${n} day${n === 1 ? "" : "s"}` : `${n} día${n === 1 ? "" : "s"}`);

  // La pastilla de un permiso: qué dice y de qué color
  function pastilla(perm, r, en) {
    const e = en === undefined ? EN : en, tt = (es, ing) => (e ? ing : es);
    if (perm.estado === "cancelado") return { clase: "anulado", texto: tt("Cancelado", "Canceled") };
    if (perm.estado === "cerrado") return { clase: "conciliado", texto: tt("Cerrado", "Closed") };
    if (r.nivel === "sin_fecha") return { clase: "por_leer", texto: tt("Falta la fecha", "Date missing") };
    if (r.nivel === "caducado") return { clase: "perm-rojo", texto: tt("Caducado", "Expired") };
    if (r.nivel === "aviso") return { clase: "por_leer", texto: tt(`Caduca en ${dias(r.quedan, e)}`, `Expires in ${dias(r.quedan, e)}`) };
    return { clase: "leido", texto: tt(`Quedan ${dias(r.quedan, e)}`, `${dias(r.quedan, e)} left`) };
  }
  // La frase del aviso (inicio del dueño). Sin dinero.
  function fraseAviso(perm, r, en) {
    const e = en === undefined ? EN : en, tt = (es, ing) => (e ? ing : es);
    const desde = r.ultima
      ? tt(`${dias(r.diasSin, e)} desde la última inspección aprobada (${fechaBonita(r.ultima, e)})`,
           `${dias(r.diasSin, e)} since the last approved inspection (${fechaBonita(r.ultima, e)})`)
      : tt(`${dias(r.diasSin, e)} desde que salió, sin ninguna inspección aprobada`,
           `${dias(r.diasSin, e)} since it was issued, with no approved inspection`);
    if (r.nivel === "caducado") {
      return tt(`${desde}. Pasó los ${DIAS_CADUCA} días: caducó el ${fechaBonita(r.caduca, e)}.`,
                `${desde}. Past the ${DIAS_CADUCA} days: it expired on ${fechaBonita(r.caduca, e)}.`);
    }
    return tt(`${desde}. Caduca el ${fechaBonita(r.caduca, e)}.`, `${desde}. It expires on ${fechaBonita(r.caduca, e)}.`);
  }

  // ---------- La pantalla ----------
  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const ico = n => (raiz && raiz.MXP_ICONO ? raiz.MXP_ICONO(n) : "");
  const COPIA = "mxp_permisos_copia";
  const FRESCO_MS = 45000;
  const SIN_BASE_MS = 120000;   // sin el SQL puesto, cada cuánto se vuelve a preguntar
  const LEER_MS = 700;          // un segundo toque antes de esto es un doble toque: nadie leyó la pregunta

  const mem = {
    lista: null,        // lo último que dio la base (null = todavía nada)
    cuando: 0,          // cuándo se pidió
    pidiendo: null,     // la petición en marcha
    sinBase: 0,         // cuándo dijo la base que el SQL no está puesto (0 = está): no se pinta nada
    ficha: {},          // por obra: { editar, inspecciones, avisar } de la última vez que se pintó
    inicio: null,       // { abrir, inspecciones, silencios } del inicio del dueño
    form: null,         // el formulario abierto: { obra, id, valores, error, quitar (cuándo se armó la pregunta) }
    turno: 0,           // sube con cada petición y al cerrar sesión: la lista que viniera de camino ya no se guarda
    oidos: false
  };

  const ESTILO = `
    .perm-caja { margin-bottom: .6rem; scroll-margin-top: calc(var(--membrete-alto) + 100px); }
    .perm-caja .insp-item { flex-wrap: wrap; }
    .perm-caja .alcance-info { flex: 1 1 9rem; min-width: 0; }
    .perm-caja .alcance-titulo, .perm-caja .alcance-estado { overflow-wrap: anywhere; }
    .perm-caja .insp-item.perm-aviso { border-color: var(--mp-warn-bd); background: var(--mp-warn-bg); }
    .perm-caja .insp-item.perm-caducado { border-color: var(--mp-danger-bd); background: var(--mp-danger-bg); }
    .recibo-chip.perm-rojo { background: var(--mp-danger-bg); color: var(--mp-danger-2); border-color: var(--mp-danger-bd); }
    .perm-lado { display: flex; align-items: center; gap: .4rem; flex-wrap: wrap; margin-left: auto; }
    .perm-nota { font-size: var(--fs-2); color: var(--mp-ink-3); line-height: 1.5; margin: .2rem 0 .5rem; }
    .perm-error { color: var(--mp-danger-2); font-size: var(--fs-3); font-weight: 600; }
    .perm-form textarea { font: inherit; font-size: var(--fs-5); width: 100%; border: 1px solid var(--mp-line); border-radius: 10px; padding: .5rem .6rem; }
    .perm-form input, .perm-form select { min-height: 44px; }
    .perm-fila { display: block; padding: .4rem .25rem; min-height: 44px; border-radius: 8px; cursor: pointer; border-top: 1px solid var(--mp-warn-bd); }
    .perm-fila:first-of-type { border-top: none; }
    .perm-que { display: block; font-size: var(--fs-4); line-height: 1.4; overflow-wrap: anywhere; }
    .perm-det { display: block; font-size: var(--fs-3); line-height: 1.45; overflow-wrap: anywhere; }
    /* en la computadora, «Para atender» es una fila de barras y lo que va abierto baja a todo el ancho: esta tarjeta va siempre abierta */
    @media (min-width: 1280px) { .zona-fila > #inicio-permisos { flex: 1 1 100%; order: 9; display: block; } .zona-fila > #inicio-permisos[hidden] { display: none; } }
    @media (max-width: 560px) { .perm-form .modal-fila { grid-template-columns: 1fr; } .perm-lado { margin-left: 1.8rem; } }`;

  function preparar() {
    if (typeof document === "undefined") return;
    try { EN = localStorage.getItem("mxp_idioma") === "en"; } catch (e) { EN = false; }
    if (!document.getElementById("perm-estilo")) {
      const st = document.createElement("style"); st.id = "perm-estilo"; st.textContent = ESTILO; document.head.appendChild(st);
    }
    if (!mem.oidos) {
      mem.oidos = true;
      document.addEventListener("click", alTocar);
      document.addEventListener("submit", alGuardar, true);
      document.addEventListener("input", alEscribir);
      // con el teclado: Enter o espacio sobre un renglón del aviso lo abre
      document.addEventListener("keydown", ev => { if ((ev.key === "Enter" || ev.key === " ") && ev.target.classList && ev.target.classList.contains("perm-fila")) { ev.preventDefault(); ev.target.click(); } });
    }
    if (mem.lista === null) {
      // sin señal al abrir: la última copia que se vio en este teléfono (sin notas)
      try { const c = JSON.parse(localStorage.getItem(COPIA) || "null"); if (Array.isArray(c)) mem.lista = c; } catch (e) { /* sin copia */ }
    }
  }

  // Pide los permisos a la base (como mucho una vez cada 45 s) y repinta lo que haya en pantalla. «ya» = ahora mismo, porque algo
  // cambió: la lista que viniera de camino trae lo de antes y se tira.
  function cargar(ya) {
    if (!raiz || !raiz.MXP_DB || !raiz.MXP_DB._rpc) return Promise.resolve(mem.lista || []);
    if (mem.sinBase && Date.now() - mem.sinBase < SIN_BASE_MS) return Promise.resolve([]);
    if (mem.pidiendo && !ya) return mem.pidiendo;
    if (!ya && mem.cuando && Date.now() - mem.cuando < FRESCO_MS) return Promise.resolve(mem.lista || []);
    mem.cuando = Date.now();
    const turno = ++mem.turno;
    mem.pidiendo = raiz.MXP_DB._rpc("fn_permisos_lista", {}).then(filas => {
      if (turno !== mem.turno) return;
      mem.lista = Array.isArray(filas) ? filas : [];
      mem.sinBase = 0;
      try { localStorage.setItem(COPIA, JSON.stringify(mem.lista.map(x => ({ ...x, nota: undefined, _copia: true })))); } catch (e) { /* lleno */ }
    }).catch(err => {
      if (turno !== mem.turno) return;
      // PGRST202 = la función no existe: el SQL de permisos todavía no está puesto. La app queda como estaba.
      if (err && (err.codigo === "PGRST202" || err.status === 404)) { mem.sinBase = Date.now(); mem.lista = []; }
      // cualquier otro fallo (sin señal): se queda lo que ya había
    }).then(() => { if (turno !== mem.turno) return []; mem.pidiendo = null; ponerNotaDeVerdad(); repintar(); return mem.lista || []; });
    return mem.pidiendo;
  }

  // Si el formulario se abrió con la copia del teléfono (que va sin notas) y ya llegó la lista de verdad, se le pone la nota
  // que hay en la base, siempre que Edgar no haya escrito nada en ella. Hasta entonces, guardar NO manda la nota (no la borra).
  function ponerNotaDeVerdad() {
    const f = mem.form;
    if (!f || !f.id || !f.sinNota || f.notaTocada) return;
    const perm = (mem.lista || []).find(x => String(x.id) === String(f.id));
    if (!perm || perm._copia) return;
    f.valores.nota = perm.nota || "";
    f.sinNota = false;
    if (typeof document === "undefined") return;
    const campo = document.querySelector("[data-perm-form] [name=\"nota\"]");
    if (campo) campo.value = f.valores.nota;
  }

  const deObra = id => (mem.lista || []).filter(p => p.proyecto_id === id);

  function filaHTML(perm, ctx) {
    const r = reloj(perm, ctx.inspecciones);
    const pa = pastilla(perm, r), sinDia = aprobadaSinFecha(perm, ctx.inspecciones);
    const partes = [
      perm.jurisdiccion || "",
      esFecha(perm.emitido_el) ? t("salió el ", "issued ") + fechaBonita(perm.emitido_el) : "",
      r.ultima ? t("última inspección aprobada: ", "last approved inspection: ") + fechaBonita(r.ultima)
        : (perm.estado === "abierto" && !sinDia ? t("sin inspección aprobada todavía", "no approved inspection yet") : ""),
      sinDia ? t("hay una inspección aprobada sin fecha, que no cuenta", "a passed inspection has no date, so it does not count")
        + (ctx.editar ? t(": toca «Cambiar» y apunta ese día en «Última inspección aprobada»", ": tap “Edit” and enter that day in “Last approved inspection”") : "") : "",
      perm.estado === "abierto" && r.caduca && r.nivel !== "bien" ? t("caduca el ", "expires ") + fechaBonita(r.caduca) : "",
      esFecha(perm.prorroga_hasta) && perm.estado === "abierto" ? t("prórroga hasta el ", "extension until ") + fechaBonita(perm.prorroga_hasta) : "",
      perm.estado !== "abierto" && esFecha(perm.cerrado_el) ? fechaBonita(perm.cerrado_el) : "",
      ctx.editar && perm.nota ? perm.nota : ""
    ].filter(Boolean);
    const clase = perm.estado !== "abierto" ? "" : r.nivel === "caducado" ? " perm-caducado" : r.nivel === "aviso" ? " perm-aviso" : "";
    return `<div class="insp-item${clase}" data-perm-id="${esc(perm.id)}">
        <span class="insp-icono">${ico("doc") || "▤"}</span>
        <span class="alcance-info">
          <span class="alcance-titulo">${t("Permiso", "Permit")} ${esc(perm.numero)}</span>
          <span class="alcance-estado">${partes.map(esc).join(" · ")}</span>
        </span>
        <span class="perm-lado">
          <span class="recibo-chip ${pa.clase}">${esc(pa.texto)}</span>
          ${ctx.editar ? `<button type="button" class="accion secundaria chica" data-perm="cambiar" data-id="${esc(perm.id)}">${t("Cambiar", "Edit")}</button>` : ""}
        </span>
      </div>`;
  }

  const JURIS = ["City of Tampa", "Hillsborough County", "City of St. Petersburg", "Pinellas County", "City of Clearwater",
    "Pasco County", "Manatee County", "Marion County", "DeSoto County", "Polk County"];

  function formHTML(obra) {
    const f = mem.form, v = f.valores, nuevo = !f.id;
    const val = k => esc(v[k] == null ? "" : v[k]);
    const hoy = hoyFlorida();
    return `<form class="cal-form perm-form" data-perm-form="${esc(obra)}" novalidate>
        <div class="cal-form-titulo">${nuevo ? t("Apuntar un permiso", "Add a permit") : t("Cambiar el permiso", "Edit the permit")}</div>
        <div class="modal-fila">
          <label>${t("Número del permiso", "Permit number")}
            <input name="numero" type="text" required maxlength="40" autocomplete="off" autocapitalize="characters" placeholder="${t("Ej.: BLD-26-0526591", "E.g. BLD-26-0526591")}" value="${val("numero")}">
          </label>
          <label>${t("Condado o ciudad", "County or city")}
            <input name="jurisdiccion" type="text" maxlength="80" autocomplete="off" list="perm-juris" placeholder="${t("Ej.: City of Tampa", "E.g. City of Tampa")}" value="${val("jurisdiccion")}">
            <datalist id="perm-juris">${JURIS.map(j => `<option value="${esc(j)}">`).join("")}</datalist>
          </label>
        </div>
        <div class="modal-fila">
          <label>${t("Día en que salió", "Date issued")}
            <input name="emitido_el" type="date" max="${hoy}" value="${val("emitido_el")}">
          </label>
          <label>${t("Última inspección aprobada (si no está abajo)", "Last approved inspection (if not listed below)")}
            <input name="ultima_aprobada_el" type="date" max="${hoy}" value="${val("ultima_aprobada_el")}">
          </label>
        </div>
        <p class="perm-nota">${t("Las inspecciones de esta obra que marques como «Pasó», con su fecha, cuentan solas. Apunta aquí una fecha solo si la aprobada fue de otro oficio o no está en la lista.",
          "Inspections on this job that you mark as “Passed”, with their date, count automatically. Enter a date here only if the approved one was another trade's or is not on the list.")}</p>
        <div class="modal-fila">
          <label>${t("Estado", "Status")}
            <select name="estado">
              <option value="abierto"${v.estado === "abierto" ? " selected" : ""}>${t("Abierto", "Open")}</option>
              <option value="cerrado"${v.estado === "cerrado" ? " selected" : ""}>${t("Cerrado (pasó la final)", "Closed (final passed)")}</option>
              <option value="cancelado"${v.estado === "cancelado" ? " selected" : ""}>${t("Cancelado", "Canceled")}</option>
            </select>
          </label>
          <label>${t("Prórroga hasta (si la dieron)", "Extension until (if granted)")}
            <input name="prorroga_hasta" type="date" value="${val("prorroga_hasta")}">
          </label>
        </div>
        <label data-perm-cierre${v.estado && v.estado !== "abierto" ? "" : " hidden"}>${t("Día en que se cerró o canceló (si lo dejas vacío, hoy)", "Date it was closed or canceled (today if left empty)")}
          <input name="cerrado_el" type="date" max="${hoy}" value="${val("cerrado_el")}">
        </label>
        <label>${t("Nota (solo la ves tú)", "Note (only you see it)")}
          <input name="nota" type="text" maxlength="500" autocomplete="off" placeholder="${t("Ej.: lo sacó el contratista", "E.g. pulled by the GC")}" value="${val("nota")}">
        </label>
        ${f.error ? `<p class="perm-error" role="alert">${esc(f.error)}</p>` : ""}
        <div class="modal-botones">
          ${nuevo ? "" : `<button type="button" class="accion secundaria peligro" data-perm="quitar">${f.quitar ? t("¿Seguro? Sí, quitarlo", "Sure? Yes, remove it") : t("Quitar", "Remove")}</button>`}
          <button type="button" class="accion secundaria" data-perm="cerrar">${t("Cancelar", "Cancel")}</button>
          <button type="submit" class="accion">${t("Guardar permiso", "Save permit")}</button>
        </div>
      </form>`;
  }

  function cuerpoFicha(obra) {
    const ctx = mem.ficha[obra] || {};
    const lista = deObra(obra);
    const abierto = mem.form && mem.form.obra === obra;
    const filas = lista.map(p => filaHTML(p, ctx)).join("");
    const hayAbierto = lista.some(p => p.estado === "abierto");
    return `${filas}
      ${hayAbierto ? `<p class="perm-nota">${t(`En Florida un permiso caduca a los ${DIAS_CADUCA} días sin una inspección aprobada (${citaCodigo(false)}). La app avisa desde el día ${DIAS_AVISO}.`,
        `In Florida a permit expires after ${DIAS_CADUCA} days with no approved inspection (${citaCodigo(true)}). The app warns from day ${DIAS_AVISO}.`)}</p>` : ""}
      ${ctx.editar && !abierto ? `<button type="button" class="accion secundaria chica" data-perm="nuevo" data-obra="${esc(obra)}">${ico("mas")}${lista.length ? t("Apuntar otro permiso", "Add another permit") : t("Apuntar el permiso", "Add the permit")}</button>` : ""}
      ${ctx.editar && abierto ? formHTML(obra) : ""}`;
  }

  // Lo que va dentro de «Permisos e inspecciones» de la ficha. Devuelve HTML (o "" si no hay nada que enseñar).
  //   p = { id }, ctx = { editar: true si es dueño, inspecciones: state.inspecciones (null si no se pudieron leer), avisar }
  function fichaHTML(p, ctx) {
    if (!p || !p.id) return "";
    preparar();
    const antes = mem.ficha[p.id];
    mem.ficha[p.id] = { editar: !!(ctx && ctx.editar), inspecciones: (ctx && ctx.inspecciones) || null, avisar: ctx && ctx.avisar };
    if (mem.form) mem.form.quitar = 0;   // al volver a la ficha, «Quitar» pregunta otra vez
    // Si la lista de inspecciones se acaba de perder (se marcó una «Pasó» y la recarga falló), la que sabe es la base: se le pide ya
    cargar(!!(antes && antes.inspecciones) && !mem.ficha[p.id].inspecciones);
    if (mem.sinBase) return "";
    // el equipo, en una obra sin permiso apuntado: nada (la sección queda como estaba)
    if (!mem.ficha[p.id].editar && !deObra(p.id).length) return "";
    return `<div class="perm-caja" data-permisos-obra="${esc(p.id)}" data-no-i18n>${cuerpoFicha(p.id)}</div>`;
  }

  // El aviso del inicio del dueño: los permisos que caducan en 30 días o menos, y los que no tienen fecha
  function inicioHTML() {
    const ctx = mem.inicio || {};
    const avisar = porAvisar(mem.lista, ctx.inspecciones, undefined, ctx.silencios);
    const faltan = sinFecha(mem.lista, ctx.inspecciones);
    if (!avisar.length && !faltan.length) return "";
    const obra = p => p.obra || p.proyecto_id;
    return `<div class="inicio-card ${avisar.length ? "avisos " : ""}perm-inicio">
        <div class="inicio-card-titulo">${ico("alerta")} ${avisar.length ? t("Permisos por caducar", "Permits about to expire") : t("Permisos sin fecha", "Permits with no date")}</div>
        ${avisar.map(({ p, r }) => `
          <div class="perm-fila" role="button" tabindex="0" data-perm="abrir" data-obra="${esc(p.proyecto_id)}">
            <span class="perm-que"><strong>${esc(obra(p))}</strong> — ${t("permiso", "permit")} ${esc(p.numero)}${p.jurisdiccion ? " (" + esc(p.jurisdiccion) + ")" : ""}
              <span class="recibo-chip ${pastilla(p, r).clase}">${esc(pastilla(p, r).texto)}</span></span>
            <span class="perm-det">${esc(fraseAviso(p, r))}${aprobadaSinFecha(p, ctx.inspecciones) ? " " + t("Hay una inspección aprobada sin fecha, que no cuenta: apunta ese día en la ficha.",
              "A passed inspection has no date, so it does not count: enter that day in the job file.") : ""}</span>
          </div>`).join("")}
        ${avisar.length ? `<p class="perm-nota" style="color:inherit">${t("Pide una inspección que se pueda aprobar, o una prórroga por escrito al departamento de permisos, antes de esa fecha (" + citaCodigo(false) + ").",
          "Request an inspection that can be approved, or a written extension from the building department, before that date (" + citaCodigo(true) + ").")}</p>` : ""}
        ${faltan.map(p => `
          <div class="perm-fila" role="button" tabindex="0" data-perm="abrir" data-obra="${esc(p.proyecto_id)}">
            <span class="perm-que"><strong>${esc(obra(p))}</strong> — ${t("permiso", "permit")} ${esc(p.numero)}
              <span class="recibo-chip por_leer">${t("Falta la fecha", "Date missing")}</span></span>
            <span class="perm-det">${t("Apúntale el día en que salió para que la app pueda avisarte.", "Enter the date it was issued so the app can warn you.")}</span>
          </div>`).join("")}
      </div>`;
  }

  // Lo llama el inicio del DUEÑO en cada repintado: ctx = { abrir: irDetalle, inspecciones (null si no se pudieron leer), silencios: state.silencios }
  function pintarInicio(ctx) {
    if (typeof document === "undefined") return;
    preparar();
    mem.inicio = ctx || {};
    cargar();
    const html = mem.sinBase ? "" : inicioHTML();
    let caja = document.getElementById("inicio-permisos");
    if (!caja) {
      if (!html) return;   // nada que avisar: no se añade nada al inicio
      const junto = document.getElementById("inicio-avisos");
      if (!junto || !junto.parentNode) return;
      caja = document.createElement("section");
      caja.id = "inicio-permisos";
      caja.setAttribute("data-no-i18n", "");
      junto.parentNode.insertBefore(caja, junto.nextSibling);
    }
    caja.innerHTML = html;
    caja.hidden = !html;
  }
  // Al equipo de campo no le sale el aviso (lo llama su inicio, por si antes entró un dueño en este teléfono)
  function quitarInicio() {
    preparar(); cargar();   // y de paso trae los permisos, para que la ficha ya los tenga
    mem.inicio = null;
    const caja = typeof document !== "undefined" && document.getElementById("inicio-permisos");
    if (caja) { caja.innerHTML = ""; caja.hidden = true; }
  }

  // 325: al cerrar sesión (lo llama salirApp; la página no se recarga). Fuera la lista del que se va —la del dueño trae sus notas—,
  // el formulario que dejó abierto, su aviso y la copia del teléfono: el que entre después pide la suya.
  function olvidar() {
    Object.assign(mem, { turno: mem.turno + 1, lista: null, cuando: 0, pidiendo: null, sinBase: 0, ficha: {}, inicio: null, form: null });
    try { localStorage.removeItem(COPIA); } catch (e) { /* sin almacén */ }
    if (typeof document === "undefined") return;
    const caja = document.getElementById("inicio-permisos");
    if (caja) { caja.innerHTML = ""; caja.hidden = true; }
    document.querySelectorAll("[data-permisos-obra]").forEach(x => { x.innerHTML = ""; x.hidden = true; });
  }

  // 325: se borró una obra, y con ella sus permisos: fuera de la lista ya, y se pide la de verdad
  function quitarObra(id) {
    if (mem.lista) mem.lista = mem.lista.filter(p => p.proyecto_id !== id);
    return cargar(true);
  }

  // forzar = lo pidió un toque. Sin forzar (llegó la lista de la base) no se pisa el formulario donde alguien está escribiendo.
  function repintar(forzar) {
    if (typeof document === "undefined") return;
    document.querySelectorAll("[data-permisos-obra]").forEach(caja => {
      const obra = caja.dataset.permisosObra, ctx = mem.ficha[obra] || {};
      if (!forzar && mem.form && mem.form.obra === obra && caja.contains(document.activeElement)) return;
      if (mem.sinBase || (!ctx.editar && !deObra(obra).length)) { caja.innerHTML = ""; caja.hidden = true; return; }
      caja.hidden = false;
      caja.innerHTML = cuerpoFicha(obra);
    });
    if (mem.inicio) pintarInicio(mem.inicio);
  }

  // ---------- Los toques ----------
  // «¿Seguro? Sí, quitarlo» solo vale para el toque siguiente: tocar otra cosa o escribir lo devuelve a «Quitar»
  function desarmar() {
    if (!mem.form || !mem.form.quitar) return;
    mem.form.quitar = 0;
    const b = document.querySelector('[data-perm-form] [data-perm="quitar"]');
    if (b) b.textContent = t("Quitar", "Remove");
  }
  function alTocar(ev) {
    const b = ev.target.closest && ev.target.closest("[data-perm]");
    if (!b || b.dataset.perm !== "quitar") desarmar();
    if (!b) return;
    const que = b.dataset.perm;
    // en la pestaña «Obra», que es donde está el permiso (y donde se le apunta la fecha)
    if (que === "abrir") {
      if (!mem.inicio || !mem.inicio.abrir) return;
      mem.inicio.abrir(b.dataset.obra, "obra");
      // y a la vista: en una obra con muchos puntos la caja queda dos pantallas más abajo
      raiz.requestAnimationFrame(() => {
        const caja = document.querySelector(`[data-permisos-obra="${CSS.escape(b.dataset.obra)}"]`);
        if (caja) caja.scrollIntoView({ block: "start" });
      });
      return;
    }
    if (que === "nuevo") {
      mem.form = { obra: b.dataset.obra, id: null, valores: { estado: "abierto" }, error: "", quitar: 0 };
    } else if (que === "cambiar") {
      const perm = (mem.lista || []).find(x => String(x.id) === String(b.dataset.id)); if (!perm) return;
      mem.form = { obra: perm.proyecto_id, id: perm.id, error: "", quitar: 0, valores: {
        numero: perm.numero, jurisdiccion: perm.jurisdiccion || "", emitido_el: perm.emitido_el || "",
        ultima_aprobada_el: perm.ultima_a_mano || "", prorroga_hasta: perm.prorroga_hasta || "", estado: perm.estado || "abierto",
        cerrado_el: perm.estado && perm.estado !== "abierto" ? (perm.cerrado_el || "") : "", nota: perm.nota || "" } };
      // la copia del teléfono va sin notas: mientras no llegue la de verdad, guardar no toca la nota
      if (perm._copia) { mem.form.sinNota = true; mem.cuando = 0; cargar(); }
    } else if (que === "cerrar") {
      mem.form = null;
    } else if (que === "quitar") {
      if (!mem.form || !mem.form.id) return;
      const armada = mem.form.quitar;
      mem.form.quitar = Date.now();
      if (!armada) { repintar(true); return; }
      if (mem.form.quitar - armada < LEER_MS) return;
      mandar({ id: mem.form.id, accion: "quitar" }, b);
      return;
    } else return;
    repintar(true);
    if (que === "nuevo" || que === "cambiar") {
      const f = document.querySelector(`[data-perm-form="${CSS.escape(mem.form.obra)}"] [name="numero"]`);
      if (f) { try { f.focus({ preventScroll: false }); } catch (e) { /* nada */ } }
    }
  }
  function alEscribir(ev) {
    const f = ev.target.closest && ev.target.closest("[data-perm-form]"); if (!f || !mem.form) return;
    if (ev.target.name) mem.form.valores[ev.target.name] = ev.target.value;
    if (ev.target.name === "nota") mem.form.notaTocada = true;
    desarmar();
    if (ev.target.name === "estado") {   // el día del cierre solo se enseña si no está abierto
      const c = f.querySelector("[data-perm-cierre]");
      if (c) c.hidden = ev.target.value === "abierto";
    }
  }
  function alGuardar(ev) {
    const f = ev.target.closest && ev.target.closest("[data-perm-form]"); if (!f || !mem.form) return;
    ev.preventDefault(); ev.stopPropagation();
    const v = {}; f.querySelectorAll("input[name], select[name]").forEach(el => { v[el.name] = el.value.trim(); });
    mem.form.valores = v;
    if (!numeroValido(v.numero)) {
      mem.form.error = t("Escribe el número del permiso como sale en el papel (de 3 a 40 letras y números).", "Enter the permit number as printed on the permit (3 to 40 letters and numbers).");
      repintar(true); return;
    }
    const hoy = hoyFlorida();
    const cerrado = v.estado && v.estado !== "abierto";
    if ((v.emitido_el && v.emitido_el > hoy) || (v.ultima_aprobada_el && v.ultima_aprobada_el > hoy) || (cerrado && v.cerrado_el && v.cerrado_el > hoy)) {
      mem.form.error = t("Esas fechas no pueden ser del futuro.", "Those dates cannot be in the future.");
      repintar(true); return;
    }
    if (v.emitido_el && v.ultima_aprobada_el && v.ultima_aprobada_el < v.emitido_el) {
      mem.form.error = t("La última inspección aprobada no puede ser de antes de que saliera el permiso.", "The last approved inspection cannot be before the permit was issued.");
      repintar(true); return;
    }
    const datos = { id: mem.form.id || undefined, proyecto_id: mem.form.obra, numero: numeroLimpio(v.numero), jurisdiccion: v.jurisdiccion,
      emitido_el: v.emitido_el, ultima_aprobada_el: v.ultima_aprobada_el, prorroga_hasta: v.prorroga_hasta, estado: v.estado || "abierto" };
    // el día del cierre: el que se escribió. Vacío no se manda: la base deja el que tenía (o pone hoy si se cierra ahora)
    if (cerrado && v.cerrado_el) datos.cerrado_el = v.cerrado_el;
    // la nota no se manda si el formulario salió de la copia del teléfono (sin notas) y nadie la tocó: la base deja la que hay
    if (!mem.form.sinNota || mem.form.notaTocada) datos.nota = v.nota;
    mandar(datos, f.querySelector('button[type="submit"]'));
  }
  // Los frenos que contesta la base llegan en español: con la app en inglés se dicen en inglés
  const FRENOS = [
    ["Solo un dueño", "Only an owner can add or change a job's permits."],
    ["Faltan los datos", "The permit data is missing."],
    ["Una de las fechas", "One of the permit dates is not valid."],
    ["Ese permiso ya no está", "That permit is no longer there. Reload the screen."],
    ["Escribe el número", "Enter the permit number as printed on the permit (3 to 40 letters and numbers)."],
    ["En el número va solo", "Only the number goes here: anything about money goes in the note, which the crew does not see."],
    ["El permiso solo puede estar", "A permit can only be open, closed or canceled."],
    ["El día en que salió", "The date the permit was issued cannot be in the future."],
    ["La última inspección aprobada no puede ser del futuro", "The last approved inspection cannot be in the future."],
    ["La última inspección aprobada no puede ser de antes", "The last approved inspection cannot be before the permit was issued."],
    ["El día del cierre", "The closing date cannot be in the future."],
    ["No encuentro la obra", "Cannot find the job for that permit. Reload the screen."],
    ["Ese número se quitó antes", "That number was removed from this job before: add it as a new permit."],
    ["Ese número de permiso ya está", "That permit number is already on this job."],
    ["A la base todavía le falta", "The database is still missing the latest SQL."],
    ["Se venció la sesión", "Your session expired. Sign in again."],
    ["Tu usuario no tiene permiso", "Your user is not allowed to do that."],
    ["Sin señal", "no signal. What you typed is still here: try again."]
  ];
  function frenoEnIdioma(msg, en) {
    msg = String(msg || "");
    if (!(en === undefined ? EN : en)) return msg;
    const par = FRENOS.find(x => msg.indexOf(x[0]) === 0);
    return par ? par[1] : msg;
  }
  // Sin señal el navegador solo dice «Failed to fetch»: se dice en llano, y que lo escrito sigue ahí
  const sinRed = err => !!err && !err.status && /failed to fetch|networkerror|load failed|network request failed/i.test(err.message || "");
  const motivo = err => sinRed(err) ? "Sin señal. Lo que escribiste sigue aquí: vuelve a intentarlo." : (err && err.message);
  function mandar(datos, boton) {
    if (!raiz || !raiz.MXP_DB || !raiz.MXP_DB._rpc) return;
    if (boton) boton.disabled = true;
    // Con señal lenta, cuando la base conteste puede haber ya otro formulario abierto: ese no se toca
    const f = mem.form;
    const ctxDueno = () => { const x = mem.ficha[f.obra]; return x && x.editar ? x : null; };   // null = ya cerró sesión: nada que guardar aquí
    raiz.MXP_DB._rpc("fn_permiso_guardar", { p: datos }).then(fila => {
      if (!ctxDueno()) return;
      if (mem.form === f) mem.form = null;
      // lo que contestó la base se pone ya en la lista: con mala señal la lista nueva puede no llegar, y parecería que no se guardó
      const id = fila && (fila.id || fila.quitado);
      if (id) mem.lista = (mem.lista || []).filter(x => String(x.id) !== String(id)).concat(fila.id ? [fila] : []);
      return cargar(true);
    }).catch(err => {
      const ctx = ctxDueno(); if (!ctx) return;
      if (mem.form === f) {
        f.error = t("No se pudo guardar: ", "Could not save: ") + frenoEnIdioma(motivo(err)); f.quitar = 0;
        repintar(true);
        const caja = document.querySelector("[data-perm-form]");
        if (caja && caja.offsetParent) return;   // lo tiene delante
      }
      // ya está en otra parte: se le dice allí cuál fue, que no crea que quedó guardado
      if (ctx.avisar) ctx.avisar(t("No se pudo guardar lo del permiso ", "Could not save the change to permit ") + (datos.numero || f.valores.numero) + ": "
        + (sinRed(err) ? t("sin señal", "no signal") : frenoEnIdioma(err && err.message).replace(/\.$/, "")) + t(". Vuelve a intentarlo desde su ficha.", ". Try again from its job file."), true);
    });
  }

  const Permisos = { DIAS_CADUCA, DIAS_AVISO, reloj, ultimaDeInspecciones, aprobadaSinFecha, claveAviso, porAvisar, sinFecha, pastilla, fraseAviso, fechaBonita,
    numeroLimpio, numeroValido, hoyFlorida, frenoEnIdioma, citaCodigo, fichaHTML, pintarInicio, quitarInicio, olvidar, quitarObra, cargar, deObra,
    _mem: mem };
  if (typeof module !== "undefined" && module.exports) module.exports = Permisos;
  if (raiz) raiz.MXPPermisos = Permisos;
})(typeof window !== "undefined" ? window : null);
