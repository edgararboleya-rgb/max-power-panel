// «Tu día en 3 pasos»: la pantalla «Hoy» del equipo de campo y sus pasos (fotos, reporte y material).
// Solo para el rol campo; el dueño y la licencia no pasan por aquí. La app le da en `C` lo que necesita (MXP_DIA.conectar)
// y aquí no se ve dinero: todo texto de la base pasa por los filtros de la app (C.limpio, C.nombreVis, C.frases).
// Lo que se va escribiendo vive en un borrador del teléfono, uno por persona y por día, y sale una sola vez, al terminar el día.
(() => {
  "use strict";
  let C = null;
  const TEL = "+13059679311";            // el de Edgar, el mismo de la página del cliente
  const $ = id => document.getElementById(id);
  const esc = t => C.esc(t);
  const H_MIN = 0.5, H_MAX = 16, FOTOS_BIEN = 3;

  // ---------- Fechas, siempre las de Florida ----------
  const diaFlorida = d => new Intl.DateTimeFormat("en-CA", { timeZone: "America/New_York", year: "numeric", month: "2-digit", day: "2-digit" }).format(d);
  const hoy = () => diaFlorida(new Date());
  const diaDe = iso => { const d = new Date(iso || ""); return isNaN(d) ? "" : diaFlorida(d); };
  const aMediodia = f => new Date(f + "T12:00:00Z");
  const diasEntre = (a, b) => Math.round((aMediodia(b) - aMediodia(a)) / 86400000);
  const fechaLarga = (f, en = C.LOCALE) => { const t = aMediodia(f).toLocaleDateString(en, { timeZone: "UTC", weekday: "long", day: "numeric", month: "long" });
    return t.charAt(0).toUpperCase() + t.slice(1); };
  // «Hoy», «Ayer», «El miércoles»; más atrás, la fecha corta
  function cuandoFue(f) {
    const n = diasEntre(f, hoy());
    if (n <= 0) return C.EN ? "Today" : "Hoy";
    if (n === 1) return C.EN ? "Yesterday" : "Ayer";
    if (n < 7) { const d = aMediodia(f).toLocaleDateString(C.LOCALE, { timeZone: "UTC", weekday: "long" }); return C.EN ? d : "El " + d; }
    return C.diaLlano(f);
  }

  // ---------- Dibujos de línea, los de la propuesta ----------
  const svg = (d, n = 22) => `<svg viewBox="0 0 24 24" width="${n}" height="${n}" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
  const S = {
    cam: '<path d="M4 8h3l2-3h6l2 3h3a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1z"/><circle cx="12" cy="13.5" r="3.6"/>',
    gal: '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 16l5-5 5 5 3-3 5 4"/>',
    tel: '<path d="M6 3h4l2 5-2.5 1.5a11 11 0 0 0 5 5L16 12l5 2v4a3 3 0 0 1-3 3A15 15 0 0 1 3 6a3 3 0 0 1 3-3z"/>',
    mic: '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>',
    lupa: '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>',
    pin: '<path d="M12 21s7-6.5 7-12a7 7 0 0 0-14 0c0 5.5 7 12 7 12z"/><circle cx="12" cy="9" r="2.5"/>',
    nube: '<path d="M7 18a4 4 0 0 1 0-8 6 6 0 0 1 11-1 4.5 4.5 0 0 1-1 9z"/>',
    menos: '<path d="M5 12h14"/>', mas: '<path d="M12 5v14M5 12h14"/>', x: '<path d="M6 6l12 12M18 6L6 18"/>', ok: '<path d="M5 13l4 4L19 7"/>',
    lista: '<path d="M9 6h11M9 12h11M9 18h11"/><path d="M4 6h.01M4 12h.01M4 18h.01"/>',
    panel: '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M9 8h6M9 12h6M9 16h6"/>',
    reloj: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>'
  };
  const FLECHA = '<span class="row-flecha" aria-hidden="true">›</span>';

  // ---------- Los trabajos ----------
  const obraDe = pid => (C.proyectos() || []).find(p => p.id === pid) || null;
  const nom = pid => { const p = obraDe(pid); return p ? C.nombreVis(p.nombre) : ""; };
  const calle = p => (p && p.direccion && p.direccion !== "Por confirmar" ? C.limpio(p.direccion) : "");
  const ahora = () => { const v = C.visitasDeHoy(); return { visitas: v, cita: C.ahoraDeHoy(v) }; };
  // El trabajo del día: el que escogió la persona; si no, el de la cita que toca ahora
  let pidPaso = null;   // dentro de un paso, el que se vio al entrar: si a mitad toca otra cita, no cambia solo
  function pidHoy() {
    if (B && B.pid && obraDe(B.pid)) return B.pid;
    if (B && B.fecha !== hoy()) return "";
    if (paso && pidPaso !== null) return pidPaso;
    const { cita } = ahora();
    return cita && cita.proyecto && obraDe(cita.proyecto) ? cita.proyecto : "";
  }

  // ---------- El borrador: uno por persona y por día ----------
  const PRE = "mxp_dia:";
  let B = null;            // el que está a la vista: el de hoy, o el de otro día si se está siguiendo
  let avisadoLleno = false;
  const llaveDe = f => PRE + C.usuario.id + ":" + f;
  const filaNueva = pid => ({ llave: C.llaveUnica(), pid: pid || "", horas: 8, texto: "", fase: "", co: "", tocada: false, dentro: "", vistas: [] });
  const matNuevo = resp => ({ k: "dia:" + C.llaveUnica(), resp: resp || "", texto: "", cuando: "manana", pid: "", foto: "", ruta: "", intento: false, dentro: "" });
  const borradorNuevo = f => ({ v: 1, fecha: f, pid: "", filas: [filaNueva("")], otro: false, listo: false, mias: [], mat: matNuevo(), pedidos: [], fotos: [], fin: "" });
  function leerBorrador(f) {
    try {
      const b = JSON.parse(localStorage.getItem(llaveDe(f)) || "null");
      if (b && b.v === 1 && Array.isArray(b.filas) && b.mat && Array.isArray(b.fotos || [])) { b.filas.forEach(x => { x.vistas = x.vistas || []; }); return { ...borradorNuevo(f), ...b, fecha: f }; }
    } catch { /* roto: se empieza de nuevo */ }
    return null;
  }
  // Cada cambio se guarda en el momento. Si el teléfono está lleno se dice una vez y se sigue en memoria
  let escrito = "";        // lo que esta ventana guardó o leyó por última vez del borrador a la vista
  function guarda(b = B) {
    if (!b || !C.usuario || (b.de && b.de !== C.usuario.id)) return false;   // salió: lo de uno no se guarda con el nombre de otro
    const t = JSON.stringify(b);
    try { localStorage.setItem(llaveDe(b.fecha), t); if (b === B) escrito = t; return true; }
    catch {
      if (!avisadoLleno) { avisadoLleno = true; C.avisar("El teléfono está lleno: lo que escribas no se guarda si cierras la app.", true); }
      return false;
    }
  }
  const esDeHoy = () => !!B && B.fecha === hoy();
  const enDisco = f => { try { return localStorage.getItem(llaveDe(f)) || ""; } catch { return ""; } };
  function cogerBorrador(f) {
    escrito = enDisco(f);
    B = leerBorrador(f) || borradorNuevo(f); Object.defineProperty(B, "de", { value: C.usuario.id });
  }
  function ponerBorrador(f) {
    if (B && B.fecha === f && B.de === C.usuario.id) return;
    cogerBorrador(f);
    elegidas.forEach(x => URL.revokeObjectURL(x.url)); elegidas = [];
    recuperarFotos(B);
  }
  // Otra ventana de la app (el icono y una pestaña) cambió este borrador: se coge lo suyo, para no mandar dos veces lo que allí ya salió
  function releer() {
    if (!B || !C.usuario || B.de !== C.usuario.id || terminando || mandando) return;
    const t = enDisco(B.fecha); if (!t || t === escrito) return;
    const antes = new Map(B.filas.map(f => [f.llave, f.dentro]));
    cogerBorrador(B.fecha);
    for (const f of B.filas) if (f.dentro === "si" && antes.get(f.llave) !== "si") entro.set(f.llave, C.horasPedidas());   // la mandó la otra
    const siguen = f => !f.guardada || B.fotos.some(x => x.k === f.k);
    elegidas.filter(f => !siguen(f)).forEach(f => URL.revokeObjectURL(f.url)); elegidas = elegidas.filter(siguen);
    for (const f of elegidas) { const x = B.fotos.find(y => y.k === f.k); if (x && x.pid) f.pid = x.pid; }   // la otra ventana las pasó a otro trabajo
    recuperarFotos(B);
    ultimoPaso = ""; if (paso) pintarPaso(); else C.repintarHoy();
  }
  const borradorDe = f => B && B.fecha === f ? B : leerBorrador(f);
  const misBorradores = () => {
    const pre = PRE + C.usuario.id + ":", lista = [];
    try { for (let i = 0; i < localStorage.length; i++) { const k = localStorage.key(i); if (k && k.startsWith(pre)) lista.push(k.slice(pre.length)); } } catch { /* sin almacén */ }
    return lista.sort();
  };
  const conTexto = f => !!String(f.texto || "").trim();
  const viva = f => conTexto(f) || !!f.vuelta;   // `vuelta`: la base no la quiso y volvió aquí; cuenta aunque no lleve texto
  const filasAbiertas = b => b.filas.filter(f => !f.dentro);
  const materialSuelto = b => b.mat.resp === "si" && !b.mat.dentro && !!String(b.mat.texto || "").trim();
  const conEscrito = b => filasAbiertas(b).some(viva) || materialSuelto(b);
  // Puso las horas, el trabajo o la foto del material y dejó el texto para luego: cuenta, si ese día no tiene horas
  const tocado = b => (filasAbiertas(b).some(f => f.tocada) && !horasDelDia(b.fecha).total) || (b.mat.resp === "si" && !b.mat.dentro && !!b.mat.foto);
  const soloFotos = b => b.fotos.length > 0 && !conEscrito(b) && !tocado(b);
  const quedaAlgo = b => conEscrito(b) || b.fotos.length > 0 || tocado(b);
  // Los de otros días: el que tiene algo sin mandar se ofrece; el que ya salió entero se quita (si no está esperando señal)
  function deOtroDia() {
    const f0 = hoy();
    let uno = null;
    for (const f of misBorradores()) {
      if (f >= f0) continue;
      const b = leerBorrador(f);
      if (b && quedaAlgo(b)) { if (!uno) uno = b; continue; }
      if (b && (b.filas.some(x => x.dentro === "cola" && enColaHoras(x.llave)) || b.pedidos.some(p => enCola(p.k)))) continue;
      try { localStorage.removeItem(llaveDe(f)); } catch { /* nada */ }
    }
    return uno;
  }
  const enColaHoras = llave => C.colaHoras().some(i => i && i.fila && i.fila.llave_cliente === llave);
  const enCola = k => C.leerCola().some(i => i && i.k === k);

  // Las fotos que se escogieron un día y subieron otro: la base les pone la fecha de la subida. Se recuerda de qué día son
  const llaveFotos = () => "mxp_diafotos:" + C.usuario.id;
  function fotosDeOtroDia() { try { return JSON.parse(localStorage.getItem(llaveFotos()) || "{}") || {}; } catch { return {}; } }
  const subidas = new Map();   // las que subió esta ventana: cuentan aunque la lista de la base todavía no las traiga
  function fotoDe(ruta, cuando, pid) {
    const f = /^\d{4}-\d{2}-\d{2}$/.test(cuando || "") ? cuando : diaDe(cuando);
    if (!activo() || !ruta || !f) return;
    subidas.set(ruta, { ruta, f, yo: C.usuario.id, proyecto: pid || "" });
    if (f === hoy()) return;
    const m = fotosDeOtroDia(); for (const r in m) if (diasEntre(m[r], hoy()) > 10) delete m[r];
    m[ruta] = f;
    try { localStorage.setItem(llaveFotos(), JSON.stringify(m)); } catch { /* lleno: contaría para hoy */ }
  }

  // ---------- Cómo va el día ----------
  // Las fotos mías de ese día (de cualquier trabajo): las subidas y las que esperan señal
  function fotosDelDia(f) {
    const yo = C.usuario.id, otroDia = fotosDeOtroDia();
    const lista = C.state.fotos || [], hay = new Set(lista.map(x => x.ruta));
    for (const x of lista) if (!String(x.id).startsWith("eco:")) subidas.delete(x.ruta);
    const arriba = lista.filter(x => x.autorId === yo && (otroDia[x.ruta] || (x.creado ? diaDe(x.creado) : x.fecha)) === f)
      .concat([...subidas.values()].filter(x => x.yo === yo && x.f === f && !hay.has(x.ruta)));
    const esperan = C.leerCola().filter(x => x && x.tipo === "foto" && ((x.datos && x.datos.dia) || diaDe(x.creado)) === f);
    return { arriba, esperan, total: arriba.length + esperan.length };
  }
  // Las horas que hay en la app pueden ser de antes de que entrara una fila mía (o la copia del teléfono, sin señal)
  const entro = new Map();   // la llave de cada fila que mandó esta ventana → la última bajada que iba pedida entonces
  const alDia = llave => C.horasDe() > (entro.get(llave) || 0);
  const claveDe = r => r.llave || "id:" + r.id;
  // Lo que se acaba de leer de la base se pone ya en la app: si la bajada de después tarda o falla, «Hoy» no vuelve a pedir ese reporte
  const leidas = new Map();   // clave → la fila, su día y la última bajada que iba pedida entonces
  function conocer(fecha, filas) {
    const lista = C.state ? (C.state.registroHoras = C.state.registroHoras || []) : [];
    for (const r of filas) {
      leidas.set(claveDe(r), { ...r, fecha, de: C.horasPedidas() });
      const x = lista.find(y => String(y.id) === String(r.id) || (r.llave && y.llave === r.llave));
      if (x) { x.horas = r.horas; x.proyecto = r.proyecto; }
      else lista.push({ id: r.id, llave: r.llave, fecha, usuarioId: C.usuario.id, trabajador: C.usuario.nombre, proyecto: r.proyecto, fase: "", horas: r.horas, notas: r.notas || "", co: null, correccion: null, tareas: [] });
    }
    C.guardarCopia();
  }
  const suma = l => Math.round(l.reduce((a, r) => a + r.horas, 0) * 100) / 100;
  // Mis horas de ese día que esta app conoce: las de la base (las apunte quien las apunte), las que esperan señal y las que este
  // teléfono ya mandó y la app todavía no ha vuelto a bajar
  function filasDelDia(f, b = borradorDe(f)) {
    const yo = C.usuario.id;
    const filas = (C.state.registroHoras || []).filter(r => r.usuarioId === yo && r.fecha === f).map(r => ({ id: r.id, proyecto: r.proyecto, horas: Number(r.horas) || 0, llave: r.llave || null }))
      .concat([...leidas.values()].filter(r => r.fecha === f && !(C.horasDe() > r.de)).map(r => ({ id: r.id, proyecto: r.proyecto, horas: r.horas, llave: r.llave })))
      .concat(C.colaHoras().filter(i => i && i.fila && i.fila.fecha === f).map(i => ({ proyecto: i.fila.proyecto_id, horas: Number(i.fila.horas) || 0, llave: i.fila.llave_cliente })))
      .filter((r, i, todas) => todas.findIndex(x => (r.llave && x.llave === r.llave) || (r.id && String(x.id) === String(r.id))) === i);
    const hay = new Set(filas.map(r => r.llave));
    if (b) for (const x of b.filas) if (x.dentro && !hay.has(x.llave) && !alDia(x.llave)) filas.push({ proyecto: x.pid, horas: Number(x.horas) || 0, llave: x.llave });
    return filas;
  }
  // Cada reporte recuerda las horas de la base que la persona ya vio al empezarlo, o por las que contestó «son aparte» (y en qué
  // trabajo: si lo cambia de trabajo, la respuesta ya no vale)
  const vio = (f, r) => f.vistas.includes(claveDe(r)) || f.vistas.includes(claveDe(r) + "|" + (f.pid || pidDe(f)));
  // Las que no puso la persona desde este teléfono y que alguno de esos reportes todavía no ha visto
  const suyas = b => new Set(b.filas.map(f => f.llave).concat(b.mias));
  const sinVer = (b, filas, de = filasAbiertas(b).filter(viva)) => { const mias = suyas(b); return filas.filter(r => !mias.has(r.llave) && de.some(f => !vio(f, r))); };
  function horasDelDia(f) {
    const b = borradorDe(f), filas = filasDelDia(f, b), porObra = new Map();
    for (const r of filas) porObra.set(r.proyecto, (porObra.get(r.proyecto) || 0) + r.horas);
    return { total: suma(filas), ajenas: b ? suma(sinVer(b, filas)) : 0, porObra: [...porObra].map(([pid, h]) => ({ pid, horas: Math.round(h * 100) / 100 })) };
  }
  // Una fila abierta cuya llave ya está en la base: entró, aunque la respuesta se perdiera. Devuelve la de la base si no es igual a lo
  // que hay ahora en la pantalla (la cambió después de mandarla): eso no entró y hay que decirlo
  const otraCosa = (f, r) => conTexto(f) && (Number(r.horas) !== Number(f.horas) || r.proyecto !== pidDe(f) || String(r.notas || "").trim() !== f.texto.trim());
  function casar(b, base, compara) {
    let distinta = null, hubo = false;
    for (const f of filasAbiertas(b)) {
      const r = base.find(x => x.llave && x.llave === f.llave); if (!r) continue;
      if (compara && otraCosa(f, r)) distinta = r;
      f.dentro = "si"; f.pid = r.proyecto; f.horas = Number(r.horas) || f.horas; hubo = true;
    }
    if (hubo) { b.otro = false; b.listo = false; guarda(b); }
    return distinta;
  }
  const yaHabiaEntrado = r => `Tu reporte ya había entrado con ${horasTxt(r.horas)} h, como lo escribiste primero. Para cambiarlo, toca «Corregir».`;
  // ¿Ya contestó lo del material? En otro teléfono se sabe por el pendiente que dejó
  function materialDelDia() {
    if (B.pedidos.length) return "pedido";
    if (B.mat.dentro && B.mat.resp === "no") return "nada";
    const mio = (C.state.pendientes || []).some(x => x.autorId === C.usuario.id && x.fecha === B.fecha && /^Material para (mañana|esta semana): /.test(x.descripcion || ""));
    return mio ? "pedido" : "";
  }
  const reporteAbierto = horas => !horas.total || B.otro || filasAbiertas(B).some(viva);
  const cuantasSueltas = () => mandando ? 0 : new Set(B.fotos.concat(elegidas).map(x => x.k)).size;   // escogidas y sin mandar
  function estadoDelDia() {
    const fotos = fotosDelDia(B.fecha), horas = horasDelDia(B.fecha), mat = materialDelDia();
    const aMedias = filasAbiertas(B).some(viva), sueltas = cuantasSueltas();
    const otras = aMedias && horas.ajenas > 0;   // tiene un reporte escrito y alguien ya le apuntó horas de hoy
    const hecho = { fotos: fotos.total >= FOTOS_BIEN && !sueltas && !(mandando && elegidas.length), reporte: horas.total > 0 && !aMedias, material: !!mat && !materialSuelto(B) };
    const completo = hecho.reporte && hecho.material;
    const toca = completo ? "" : sueltas || (!fotos.total && !mandando && !aMedias && !B.listo) ? "fotos" : !hecho.reporte && (!B.listo || otras) ? "reporte" : "material";
    return { fotos, horas, mat, aMedias, otras, sueltas, hecho, completo, toca, faltan: ["fotos", "reporte", "material"].filter(k => !hecho[k]).length };
  }

  // ---------- Hoy ----------
  let ultimoHoy = "";
  // El inglés de esta línea va aquí: una regla «N h en …» en i18n.js también cambiaría las notas que escribe la gente
  const horasEn = o => `${o.horas} h ${C.EN ? "at" : "en"} ${nom(o.pid) || "—"}`;
  const txtFotos = (f, sueltas) => mandando && elegidas.length ? "Subiendo las fotos…" : sueltas ? (sueltas === 1 ? "1 escogida, sin mandar" : `${sueltas} escogidas, sin mandar`)
    : f.esperan.length ? `${f.total === 1 ? "1 foto" : f.total + " fotos"}, ${f.esperan.length === 1 ? "1 espera" : f.esperan.length + " esperan"} señal`
    : f.total === 0 ? "Sube 3 o más" : f.total >= FOTOS_BIEN ? `${f.total} subidas` : f.total === 1 ? "1 subida, faltan 2" : "2 subidas, falta 1";
  function txtReporte(e) {
    if (e.otras) return `Ojo: ya hay ${horasTxt(e.horas.ajenas)} h tuyas de hoy`;
    if (e.aMedias) return B.listo ? "Listo. Se manda al terminar el día" : "Empezado";
    return e.horas.total ? `${e.horas.total} h` : filasAbiertas(B).some(f => f.tocada) ? "Empezado" : "Horas y qué hiciste, 5 minutos";
  }
  const txtMaterial = e => materialSuelto(B) ? "Escrito. Se manda al terminar el día" : e.mat === "pedido" ? "Lo pediste" : e.mat === "nada" ? "No falta nada" : B.mat.resp === "no" ? "Falta terminar el día" : "Sí o no";
  function tarjetaHoy() {
    const { visitas, cita } = ahora(), pid = pidHoy(), p = obraDe(pid);
    const deAqui = cita && cita.proyecto === pid ? cita : visitas.find(e => e.proyecto === pid && e.estadoEv !== "hecho") || visitas.find(e => e.proyecto === pid);
    const suelta = !p && cita ? cita : null;   // una cita sin obra: se dice cuál es y se pide el trabajo
    const e = p ? deAqui : suelta;
    const dir = e && C.frases(e.ubicacion || "") ? C.limpio(C.frases(e.ubicacion)) : calle(p);
    const titulo = e ? C.limpio(C.tituloCita(e.titulo)) : "", nota = e ? C.limpio(C.frases(e.nota)) : "";
    // Las otras citas de hoy, en una línea: «Antes» recuerda el trabajo de la mañana a la hora de contar el día
    const va = visitas.indexOf(e), otras = e ? visitas.filter(v => v !== e && !(p && v.proyecto === pid)) : [];
    const linea = v => `<p class="dia-luego">${visitas.indexOf(v) < va ? "Antes" : "Después"}: ${esc(C.limpio([v.hora, v.proyecto ? nom(v.proyecto) : C.tituloCita(v.titulo)].filter(Boolean).join(" · ")))}</p>`;
    const cab = `<div class="wire-cu" aria-hidden="true"></div>
        <div class="hoy-ahora-cab"><span class="label-cu">${p ? "Hoy trabajas en" : "Hoy"}</span>${e && e.hora ? `<span class="hoy-hora">${esc(C.limpio(e.hora))}</span>` : ""}</div>`;
    return `<article class="card card-night hoy-ahora dia-donde">${cab}
        ${p ? `<h2 class="hoy-obra" data-no-i18n>${esc(nom(pid))}</h2>` : `<h2 class="hoy-obra">¿En qué trabajo estás hoy?</h2>`}
        ${titulo ? `<p class="dia-que">${esc(titulo)}</p>` : ""}${nota ? `<p class="dia-que-nota">${esc(nota)}</p>` : ""}
        ${dir ? `<div class="dia-sitio"><span class="hoy-dir">${svg(S.pin, 20)}<span data-no-i18n>${esc(dir)}</span></span>
          <a class="dia-llegar" href="${esc(C.urlMapa(dir))}" target="_blank" rel="noopener">Cómo llegar</a></div>` : ""}
        ${otras.map(linea).join("")}
        ${!p && !cita && C.proximaVisita() ? `<p class="dia-luego">La próxima: ${esc(C.limpio(C.proximaVisita()))}</p>` : ""}
        ${p ? "" : `<button type="button" class="btn sm btn-white dia-escoger" data-dia="donde">Escoger el trabajo</button>`}
      </article>`;
  }
  function pasosHTML(e) {
    // Si lo escrito es de otro trabajo que el del día, se dice cuál
    const otra = e.aMedias ? filasAbiertas(B).find(f => viva(f) && pidDe(f) && pidDe(f) !== pidHoy()) : null;
    const paso = (k, n, t, d, x) => `<button type="button" class="row-link dia-paso${e.hecho[k] ? " hecho" : e.toca === k ? " toca" : ""}" data-dia="${k}">
          <span class="dia-num" aria-hidden="true">${e.hecho[k] ? svg(S.ok) : n}</span>
          <span class="row-txt"><span class="dia-paso-t">${t}</span><span class="dia-paso-d"><span>${esc(d)}</span>${x ? ` · <span data-no-i18n>${esc(x)}</span>` : ""}</span>${e.hecho[k] ? `<span class="dia-oculto">Hecho</span>` : ""}</span>${FLECHA}</button>`;
    return `<section class="card card-white dia-pasos" aria-label="Tu día en 3 pasos">
        <div class="dia-pasos-cab"><h2>Tu día en 3 pasos</h2>${e.faltan && !e.completo ? `<span class="dia-faltan">${e.faltan === 1 ? "Falta 1" : "Faltan " + e.faltan}</span>` : ""}</div>
        ${paso("fotos", 1, "Fotos del trabajo", txtFotos(e.fotos, e.sueltas))}${paso("reporte", 2, "Mi reporte", txtReporte(e), otra ? nom(pidDe(otra)) : "")}${paso("material", 3, "¿Falta material?", txtMaterial(e))}
      </section>`;
  }
  const GRANDE = { fotos: "Empezar: las fotos", reporte: "Seguir: mi reporte", material: "Seguir: ¿falta material?" };
  const esperaSenal = b => b.filas.some(f => f.dentro === "cola" && enColaHoras(f.llave)) || b.pedidos.some(p => enCola(p.k));
  function completoHTML(e) {
    const f = e.fotos, filas = [f.esperan.length ? txtFotos(f) : f.total ? (f.total === 1 ? "1 foto subida" : f.total + " fotos subidas") : "Hoy no subiste fotos",
      ...e.horas.porObra.map(o => horasEn(o)),
      e.mat === "nada" ? "Material: no falta nada" : "Material: lo pediste"];
    return `<section class="card card-white dia-completo" aria-label="Día completo">
        <h2>Día completo ✓</h2>
        <ul>${filas.map(t => `<li>${esc(t)}</li>`).join("")}</ul>
        ${esperaSenal(B) || e.fotos.esperan.length ? `<p class="dia-espera">${svg(S.nube, 20)}<span>Guardado en el teléfono. Se manda solo cuando vuelva la señal</span></p>` : ""}
        <button type="button" class="btn sm btn-white" data-dia="corregir">Corregir</button>
      </section>`;
  }
  function viejoHTML(b) {
    const solo = soloFotos(b), n = b.fotos.length;   // solo quedaron las fotos
    return `<section class="card card-volt dia-viejo" aria-label="${solo ? "Fotos sin mandar" : "Reporte sin mandar"}">
        <p class="dia-viejo-t">${!solo ? "Tienes un reporte sin mandar" : n === 1 ? "Tienes 1 foto sin mandar" : `Tienes ${n} fotos sin mandar`}</p><p class="dia-viejo-d" data-no-i18n>${esc(fechaLarga(b.fecha))}</p>
        <div class="dia-dos"><button type="button" class="btn sm btn-navy" data-dia="viejo" data-f="${esc(b.fecha)}">${solo ? "Ver las fotos" : "Seguir ese reporte"}</button>
        <button type="button" class="btn sm btn-white" data-dia="viejo-quitar" data-f="${esc(b.fecha)}">Ya no hace falta</button></div>
      </section>`;
  }
  // La pinta la app dentro de #inicio-hoy. Solo toca la pantalla si algo cambió: el repaso de la inspección vive al lado
  function enInicio(caja) {
    if (!C || !caja || !$("vista-dia").hidden) return;
    paso = ""; deAntes = false; pidPaso = null;
    ponerBorrador(hoy());
    const ya = casar(B, C.state.registroHoras || [], C.horasDe() > 0); if (ya) C.avisar(yaHabiaEntrado(ya), true);
    if (B.otro && !filasAbiertas(B).some(viva)) B.otro = false;   // abrió «añadir otro reporte» y no escribió nada
    $("vista-home").classList.add("con-dia");
    let zona = $("dia-hoy");
    if (!zona || zona.parentElement !== caja) { caja.innerHTML = `<div id="dia-hoy"></div>`; zona = $("dia-hoy"); ultimoHoy = ""; }
    const e = estadoDelDia(), viejo = deOtroDia();
    const html = `
      <div class="hoy-saludo"><h1 class="hoy-hola">Hola, ${esc(C.primerNombre(C.usuario.nombre))}</h1><p class="hoy-fecha" data-no-i18n>${esc(fechaLarga(B.fecha))}</p></div>
      ${viejo ? viejoHTML(viejo) : ""}${tarjetaHoy()}${pasosHTML(e)}
      ${e.completo ? completoHTML(e) : `<button type="button" class="btn btn-pulse dia-grande" data-dia="${e.toca}" data-grande="1">${e.toca === "fotos" && e.sueltas ? "Seguir: las fotos" : GRANDE[e.toca]}</button>`}
      <a class="btn btn-white dia-llamar" href="tel:${TEL}">${svg(S.tel)}<span>Es urgente: llamar a Edgar</span></a>
      ${pidHoy() ? `<button type="button" class="dia-enlace" data-dia="donde">¿No es este trabajo? Cambiar</button>` : ""}`;
    if (html !== ultimoHoy) { zona.innerHTML = html; ultimoHoy = html; }
    // Si la app se recargó sola (versión nueva) a mitad de un paso, se vuelve a ese paso
    if (!arrancado) { arrancado = true; const d = history.state && history.state.mxpDia; if (d && PASOS[d.p]) { nivel = d.n || 1; setTimeout(() => { if (nivel && activo()) mostrarPaso(d); }, 0); } }
  }
  const activo = () => !!(C && C.state && C.usuario && C.state.perfil && C.state.perfil.rol === "campo");

  // ---------- Entrar y salir de los pasos ----------
  // El «atrás» del teléfono: el paso es una entrada del historial encima de «Hoy», y escoger trabajo otra encima del paso
  let paso = "", nivel = 0, callar = 0, arrancado = false;
  let deAntes = false;   // se abrió a propósito el reporte de otro día («Seguir ese reporte»)
  let donde = { vuelve: "hoy", i: 0 };
  const PASOS = { fotos: 1, reporte: 1, material: 1, donde: 1 };
  const TITULO = { fotos: ["Paso 1 de 3", "Subir fotos"], reporte: ["Paso 2 de 3", "Mi reporte"], material: ["Paso 3 de 3", "¿Falta material?"], donde: ["Tu día", "¿En qué trabajo estás?"] };
  function abrir(p, otro) {
    const n = p === "donde" && paso && paso !== "donde" ? 2 : 1;
    const d = { p, n, f: B.fecha, deAntes, ...(otro || {}) };
    try { if (n > nivel) history.pushState({ mxpDia: d }, ""); else history.replaceState({ mxpDia: d }, ""); nivel = n; } catch { /* sin historial: se sigue igual */ }
    mostrarPaso(d);
  }
  function mostrarPaso(d) {
    // La app se quedó (o se recargó) en un paso de ayer: lo de hoy no se escribe con la fecha de ayer. Lo que quedara a medias sale en «Hoy»
    if (d.f !== hoy() && !(d.deAntes && d.f && d.f < hoy())) { C.irHome("recien"); return; }
    if (!paso) pidPaso = null;
    deAntes = !!d.deAntes; ponerBorrador(d.f);
    if (pidPaso === null) pidPaso = pidHoy();
    if (paso === "donde" && d.p !== "donde") busca = "";
    paso = d.p;
    if (paso === "donde") donde = { vuelve: d.vuelve || "hoy", i: Number(d.i) || 0 };
    ultimoPaso = "";
    C.mostrar("dia", { kicker: TITULO[paso][0], titulo: TITULO[paso][1], volver: true, nuevo: false });
    pintarPaso();
    if (paso === "fotos") preguntarEtiqueta();
  }
  // «Atrás» de la app: de escoger trabajo, al paso de donde se abrió; de un paso, a Hoy
  function atras() {
    if (paso === "donde" && nivel === 2 && donde.vuelve !== "hoy") { try { history.back(); return; } catch { /* sigue */ } }
    C.irHome();
  }
  // Lo llama la app al enseñar cualquier otra pantalla: fuera las entradas que puso este paso, sin que su «atrás» mueva nada
  function alSalir() {
    paso = "";
    if (!nivel) return;
    const n = nivel; nivel = 0; callar = Date.now() + 800;
    try { history.go(-n); } catch { callar = 0; }
  }
  window.addEventListener("popstate", ev => {
    if (callar > Date.now()) { callar = 0; return; }
    callar = 0;
    const d = ev.state && ev.state.mxpDia;
    if (!activo()) return;
    if (d && PASOS[d.p]) { nivel = d.n || 1; mostrarPaso(d); }
    else if (nivel || paso) { nivel = 0; C.irHome(); }
  });

  // ---------- Pintar un paso ----------
  let ultimoPaso = "";
  const panel = () => $("dia-panel");
  // Mientras sale el reporte no se cambia (lo que se tocara ahí no iría). Las fotos sí: van por su lado
  const quieto = () => { if (panel()) panel().inert = guardando && paso !== "fotos"; };
  function pintarPaso() {
    const html = paso === "fotos" ? fotosHTML() : paso === "reporte" ? reporteHTML() : paso === "material" ? materialHTML() : dondeHTML();
    quieto();
    if (html === ultimoPaso) return;
    panel().innerHTML = html; ultimoPaso = html;
    // Lo escrito se pone aparte: así escribir no cuenta como un cambio de pantalla
    panel().querySelectorAll("textarea[data-i]").forEach(t => { t.value = (B.filas[Number(t.dataset.i)] || {}).texto || ""; });
    panel().querySelectorAll("select[data-fase]").forEach(s => { const f = B.filas[Number(s.dataset.fase)]; s.value = f.fase || C.faseReporteDeObra(pidDe(f)); });
    panel().querySelectorAll("select[data-co]").forEach(s => { const f = B.filas[Number(s.dataset.co)]; s.value = f.otroCO ? "__otro__" : f.co; if (s.selectedIndex < 0) s.value = ""; });
    const m = $("dia-mat-txt"); if (m) m.value = B.mat.texto;
    if (paso === "donde") { $("dia-busca").value = busca; pintarLista(); }
    if (paso === "fotos") firmarYa();
    if (paso === "material") pintarFotoMaterial();
  }
  // La app acaba de bajar datos: se repinta solo si no se está escribiendo (si no, se perdería el teclado)
  function repintar() {
    if (!paso || !activo()) return;
    const el = document.activeElement;
    if (paso === "donde") { pintarLista(); return; }
    if (mandando || terminando || (el && panel().contains(el) && /^(TEXTAREA|INPUT|SELECT)$/.test(el.tagName))) return;
    pintarPaso();
  }
  const trabajoHTML = (etq, pid, accion, i, crudo) => `<div class="card card-white dia-trabajo"><div class="dia-crece"><p class="dia-sub"${crudo ? " data-no-i18n" : ""}>${esc(etq)}</p>
      ${pid ? `<h2 data-no-i18n>${esc(nom(pid))}</h2>` : `<h2>Falta escoger el trabajo</h2>`}</div>
      <button type="button" class="dia-cambiar" data-dia="donde" data-vuelve="${accion}" data-i="${i || 0}">${pid ? "Cambiar" : "Escoger"}</button></div>`;
  const errorHTML = `<p class="dia-error" id="dia-error" role="alert" hidden></p>`;
  // El aviso sale encima de lo que falta y arriba en la pantalla: así se ven los dos, también con el teclado abierto
  function decirError(txt, foco) {
    const e = $("dia-error"); if (!e) return;
    e.textContent = txt; e.hidden = !txt;
    if (!txt) return;
    const f = foco && panel().querySelector(foco);
    if (f) { (f.closest(".card, .dia-dos, .dia-chips") || f).before(e); f.focus({ preventScroll: true }); }
    e.scrollIntoView({ block: f ? "start" : "center" });
  }

  // ---------- Paso 1: las fotos ----------
  let elegidas = [], etiqueta = "", mandando = false, hayEtiqueta = null, preguntando = false;
  const ETIQUETAS = [["antes", "Antes"], ["trabajando", "Trabajando"], ["terminado", "Terminado"], ["problema", "Problema"]];
  // Se pregunta una vez por sesión y sin decir nada; si no se pudo saber, no sale y se vuelve a preguntar otro día que entre
  function preguntarEtiqueta() {
    if (hayEtiqueta !== null || preguntando || C.sinSenal) return;
    preguntando = true;
    C.DB.hayEtiquetaFotos().then(r => { hayEtiqueta = r; if (r && paso === "fotos" && !mandando) pintarPaso(); }).catch(() => {}).finally(() => { preguntando = false; });
  }
  // A dónde van las fotos: cada una lleva el trabajo que se veía al escogerla (a mediodía puede tocar otra cita); sin ninguna, el del día
  const pidFotos = () => { const f = elegidas[0] || B.fotos[0]; return f && f.pid && obraDe(f.pid) ? f.pid : pidHoy(); };
  const ponerFotosEn = pid => { if (!mandando) elegidas.concat(B.fotos).forEach(f => { f.pid = pid; }); };   // las que ya van subiendo no se mueven
  const txtMandar = n => n === 1 ? "Mandar la foto" : `Mandar las ${n} fotos`;
  function yaSubidas() { const pid = pidFotos(); return fotosDelDia(B.fecha).arriba.filter(f => f.proyecto === pid); }
  function fotosHTML() {
    const pid = pidFotos(), n = elegidas.length, ya = yaSubidas();
    return `<div class="dia-pagina">${trabajoHTML("Van a este trabajo", pid, "fotos")}
      <div class="dia-dos"><button type="button" class="btn btn-navy" data-dia="camara">${svg(S.cam, 24)}<span>Cámara</span></button>
        <button type="button" class="btn btn-white" data-dia="galeria">${svg(S.gal, 24)}<span>Galería</span></button></div>
      ${hayEtiqueta ? `<div class="dia-chips dia-etqs" role="group" aria-label="Etiqueta de estas fotos">${ETIQUETAS.map(([k, t]) => `<button type="button" class="chipb dia-chip" data-dia="etiqueta" data-k="${k}" aria-pressed="${etiqueta === k}">${t}</button>`).join("")}</div>` : ""}
      ${n ? `<div class="dia-entre"><b>${n === 1 ? "1 foto lista" : n + " fotos listas"}</b><span class="dia-sub">La X quita la que no va</span></div>
      <div class="dia-rejilla">${elegidas.map((f, i) => `<div class="dia-foto"><img src="${esc(f.url)}" alt="Foto ${i + 1}">${f.va ? "" : `<button type="button" class="dia-x" data-dia="quitar-foto" data-k="${esc(f.k)}" aria-label="Quitar la foto ${i + 1}">${svg(S.x, 18)}</button>`}</div>`).join("")}</div>` : ""}
      <div class="dia-verde">${svg(S.nube)}<span>Sin señal también sirve: se guardan y salen cuando abras la app con señal.</span></div>
      ${errorHTML}
      ${n ? `<button type="button" class="btn btn-pulse dia-grande" data-dia="mandar" id="dia-mandar"${mandando ? " disabled" : ""}>${mandando ? txtSubiendo() : txtMandar(n)}</button>` : ""}
      ${ya.length ? `<div class="dia-ya"><p class="dia-sub">${ya.length === 1 ? "1 foto tuya de hoy en este trabajo" : ya.length + " fotos tuyas de hoy en este trabajo"}</p>
        <div class="dia-rejilla">${ya.slice(-9).reverse().map((f, i) => `<a class="dia-foto" data-ruta="${esc(f.ruta)}" target="_blank" rel="noopener"><img data-ruta="${esc(f.ruta)}" alt="Foto ${i + 1}"></a>`).join("")}</div></div>` : ""}
    </div>`;
  }
  function firmarYa() {
    const fotos = [...panel().querySelectorAll(".dia-ya a[data-ruta]")]; if (!fotos.length || C.sinSenal) return;
    const rutas = fotos.map(a => a.dataset.ruta), minis = rutas.map(r => C.DB.rutaMini(r)).filter(Boolean);
    C.firmar([...new Set([...minis, ...rutas])]).then(m => fotos.forEach(a => {
      const u = m[C.DB.rutaMini(a.dataset.ruta)] || m[a.dataset.ruta], img = a.querySelector("img");
      if (u) img.src = u; if (m[a.dataset.ruta]) a.href = m[a.dataset.ruta];
    })).catch(() => { /* sin señal: los cuadritos se quedan vacíos */ });
  }
  function escogerArchivos(quien, alTraer) {
    const viejo = $("dia-archivo"); if (viejo) viejo.remove();
    const inp = document.createElement("input");
    inp.type = "file"; inp.accept = "image/*"; inp.id = "dia-archivo"; inp.className = "dia-oculto"; inp.tabIndex = -1; inp.setAttribute("aria-hidden", "true");
    if (quien === "camara") inp.setAttribute("capture", "environment");
    if (quien === "galeria") inp.multiple = true;
    $("vista-dia").appendChild(inp);
    inp.addEventListener("change", () => { const a = [...inp.files]; inp.remove(); if (a.length) alTraer(a); }, { once: true });
    inp.click();
  }
  function traerFotos(archivos) {
    const pid = pidFotos();
    for (const a of archivos) {
      const id = [a.name, a.size, a.lastModified].join("|");
      if (elegidas.some(f => f.id === id)) continue;
      const f = { k: "dia-foto:" + C.llaveUnica(), id, pid, fecha: B.fecha, archivo: a, url: URL.createObjectURL(a), ruta: "" };
      elegidas.push(f); prepararFoto(f);
    }
    if (paso === "fotos") pintarPaso();
  }
  // Cada foto escogida se achica y se guarda en el teléfono, con su lista en el borrador: si la app se cierra o se recarga antes de
  // mandarlas (la cámara, una llamada, una versión nueva), siguen ahí. De una en una, para no llenar la memoria
  let turnoFoto = Promise.resolve();
  function prepararFoto(f) {
    f.lista = turnoFoto = turnoFoto.then(async () => {
      if (f.fuera) return;
      const chica = await C.reducirImagen(f.archivo).catch(() => null);
      if (!chica && !(await pareceFoto(f.archivo))) {
        soltarFoto(f);
        if (paso === "fotos") { pintarPaso(); decirError("Una de las fotos no se puede abrir. Tómala otra vez."); }
        return;
      }
      f.blob = chica || f.archivo; f.tipo = f.blob.type || f.archivo.type || "image/jpeg";
      await C.fotoEnAlmacen("guardar", f.k, { blob: f.blob, tipo: f.tipo });
      if (f.fuera) { C.fotoEnAlmacen("borrar", f.k).catch(() => {}); return; }
      if (!C.usuario) return;
      const b = borradorDe(f.fecha); if (!b) return;
      b.fotos.push({ k: f.k, id: f.id, pid: f.pid, ruta: f.ruta }); f.guardada = guarda(b);
    }).catch(() => { /* sin sitio en el teléfono: la foto sigue a la vista, en la memoria */ });
  }
  // Un archivo que el teléfono no sabe achicar puede ser una foto buena (HEIC): se mira cómo empieza
  async function pareceFoto(a) {
    const x = new Uint8Array(await a.slice(0, 12).arrayBuffer().catch(() => new ArrayBuffer(0))), t = String.fromCharCode(...x);
    return t.startsWith("\xff\xd8\xff") || t.startsWith("\x89PNG") || t.startsWith("GIF8") || t.slice(4, 8) === "ftyp" || (t.startsWith("RIFF") && t.slice(8) === "WEBP");
  }
  async function recuperarFotos(b) {
    let hubo = false;
    for (const x of b.fotos.slice()) {
      const g = await C.fotoEnAlmacen("leer", x.k).catch(() => null);
      if (B !== b) return;
      if (g === null || elegidas.some(f => f.k === x.k)) continue;
      if (!g || !g.blob) { b.fotos = b.fotos.filter(y => y !== x); guarda(b); hubo = true; continue; }   // el teléfono perdió el archivo
      elegidas.push({ k: x.k, id: x.id, pid: x.pid || "", fecha: b.fecha, archivo: g.blob, blob: g.blob, tipo: g.tipo || "image/jpeg", url: URL.createObjectURL(g.blob), ruta: x.ruta || "", guardada: true, lista: Promise.resolve() });
      hubo = true;
    }
    if (!hubo) return;   // sin fotos no se repinta: «Hoy» pone el borrador de hoy, y se estaría abriendo el de otro día
    if (paso === "fotos") pintarPaso(); else if (!paso) C.repintarHoy();
  }
  const borrarGuardadas = b => b.fotos.forEach(x => C.fotoEnAlmacen("borrar", x.k).catch(() => {}));
  function soltarFoto(f) {
    f.fuera = true; URL.revokeObjectURL(f.url); elegidas = elegidas.filter(x => x !== f);
    const b = C.usuario ? borradorDe(f.fecha) : null; if (!b) return;
    b.fotos = b.fotos.filter(x => x.k !== f.k);
    guarda(b); C.fotoEnAlmacen("borrar", f.k).catch(() => {});
  }
  const limite = (promesa, ms) => { let r; return Promise.race([promesa, new Promise((_, no) => { r = setTimeout(() => no(new TypeError("sin conexión: tardó demasiado")), ms); })]).finally(() => clearTimeout(r)); };
  const seEspera = err => C.esFalloDeRed(err) || C.sinSenal || !!(err && err.sesion);
  // Una por una: la que entra sale de la lista, así que si algo falla a la mitad lo que queda es justo lo que falta. Las que se
  // añaden mientras sube van en la misma tanda. Todas van al trabajo que decía la pantalla al tocar «Mandar», aunque luego cambie el del día
  let hechas = 0;
  const txtSubiendo = () => hechas + elegidas.length <= 1 ? "Subiendo la foto…" : `Subiendo ${hechas + 1} de ${hechas + elegidas.length}…`;
  async function mandarFotos() {
    if (mandando || !elegidas.length) return;
    let caida = false;   // una se cayó por la señal: las demás van derechas a esperar, sin gastar un minuto en cada una
    const pid = pidFotos(), b = B, yo = C.usuario.id;
    if (!pid) { if (terminando) C.avisar(SALIENDO); else irDonde("fotos", 0); return; }
    for (const f of elegidas.concat(b.fotos)) if (!f.pid || !obraDe(f.pid)) f.pid = pid;
    guarda(b);
    mandando = true; hechas = 0; decirError("");
    const et = hayEtiqueta === true && etiqueta ? etiqueta : "", nombre = nom(pid);
    let arriba = 0, esperan = 0, fallo = "", vencida = false, f;
    while (B === b && (f = elegidas.find(x => x.pid === pid))) {
      f.va = true; if (paso === "fotos") pintarPaso();
      await f.lista;
      if (!C.usuario || C.usuario.id !== yo) { mandando = false; return; }   // salió a mitad: lo que falta no sale a nombre de otro
      if (f.fuera) continue;   // no se podía abrir
      if (!f.blob) { f.blob = f.archivo; f.tipo = f.archivo.type || "image/jpeg"; }
      try {
        if (caida) throw new TypeError("sin conexión");
        const repetida = f.ruta && await limite(C.DB.yaEntro("fotos", { ruta: f.ruta }), 12000).catch(() => false);   // el archivo ya subió en otro intento
        if (!f.ruta) {
          f.ruta = await limite(C.subirFotoConMini(pid, f.archivo, f.blob, f.tipo), 90000);
          const x = b.fotos.find(y => y.k === f.k); if (x && C.usuario) { x.ruta = f.ruta; guarda(b); }
        }
        if (!repetida) await limite(C.DB.crearFoto({ proyecto_id: pid, ruta: f.ruta, nota: null, ...(et ? { etiqueta: et } : {}) }), 25000);
        arriba++; fotoDe(f.ruta, b.fecha, pid);
        if (C.state) (C.state.fotos = C.state.fotos || []).push({ id: "eco:" + f.ruta, proyecto: pid, ruta: f.ruta, nota: "", autor: C.usuario.nombre, autorId: C.usuario.id, fecha: hoy(), creado: new Date().toISOString(), portal: false });
      } catch (err) {
        if (!C.usuario || C.usuario.id !== yo) { mandando = false; return; }
        if (!seEspera(err)) { f.va = false; fallo = err.message; break; }
        caida = true; if (err && err.muerta) vencida = true;
        const mini = await C.reducirImagen(f.blob, 400, 0.75).catch(() => null);
        const k = await C.encolarFoto(pid, f.blob, mini, f.tipo, null, { ...(et ? { etiqueta: et } : {}), ...(f.ruta ? { ruta: f.ruta } : {}), ...(b.fecha !== hoy() ? { dia: b.fecha } : {}) }).catch(() => "");
        if (!k || !enCola(k)) { f.va = false; fallo = "No cabe en el teléfono. Déjala aquí y mándala cuando haya señal."; break; }
        esperan++;
      }
      hechas++; soltarFoto(f);
    }
    mandando = false;
    if (!elegidas.length) etiqueta = "";
    if (vencida && esperan && !fallo) { C.sesionVencida("Se venció tu sesión. Tus fotos están guardadas en el teléfono: vuelve a entrar y salen solas."); return; }
    if (paso === "fotos" && (fallo || elegidas.length)) { ultimoPaso = ""; pintarPaso(); if (fallo) decirError(fallo); }
    else if (paso === "fotos") C.irHome("recien");
    else if (!paso) C.repintarHoy();
    if (fallo && paso !== "fotos") C.avisar("No se pudieron subir todas las fotos. Están en el paso 1.", true);
    else if (esperan) C.avisar(esperan > 1 ? `Sin señal — ${esperan} fotos quedaron guardadas en el teléfono y se suben solas cuando vuelva la señal.` : "Sin señal — la foto quedó guardada en el teléfono y se sube sola cuando vuelva la señal.");
    else if (arriba) C.avisar(`${arriba > 1 ? arriba + " fotos subidas" : "Foto subida"} a ${nombre} ✓`);
    if (arriba) { C.guardarCopia(); C.recargar(undefined, "fotos", true); }
  }

  // ---------- Paso 2: mi reporte ----------
  const pidDe = f => f.pid || (f === filasAbiertas(B)[0] ? pidHoy() : "");
  const horasTxt = h => String(Math.round(Number(h) * 10) / 10);
  function bloqueHTML(f, i, solo) {
    const pid = pidDe(f), fase = f.fase || C.faseReporteDeObra(pid);
    return `<div class="dia-bloque" role="group" aria-label="${solo ? "Mi reporte" : "Otro trabajo de hoy"}">
      ${solo ? trabajoHTML(fechaLarga(B.fecha), pid, "reporte", i, true) : trabajoHTML("También estuve en", pid, "reporte", i)}
      <div class="card card-white dia-horas"><b id="dia-h-${i}">Horas</b><div class="dia-cuenta" role="group" aria-labelledby="dia-h-${i}">
        <button type="button" class="btn btn-white" data-dia="menos" data-i="${i}" aria-label="Media hora menos">${svg(S.menos, 24)}</button>
        <output data-horas="${i}" aria-live="polite">${horasTxt(f.horas)}</output>
        <button type="button" class="btn btn-white" data-dia="mas" data-i="${i}" aria-label="Media hora más">${svg(S.mas, 24)}</button></div></div>
      <div class="card card-white dia-escribir"><label for="dia-txt-${i}">¿Qué hiciste y qué falta?</label>
        <textarea id="dia-txt-${i}" data-i="${i}" rows="6" maxlength="3000" autocapitalize="sentences"></textarea>
        <p class="dia-mic">${svg(S.mic)}<span>Toca el micrófono del teclado y habla. Se guarda lo escrito, nunca tu voz.</span></p></div>
      <details class="card card-white dia-mas" data-det="${i}"${f.abierto ? " open" : ""}><summary><span>Etapa y change order</span><span class="dia-sub">${esc(f.co ? f.co : fase)}</span></summary>
        <label>Etapa<select data-fase="${i}">${C.opcionesFase()}</select></label>
        <label>Change order<select data-co="${i}">${C.opcionesCO(pid)}</select></label>
        ${f.otroCO ? `<label>¿De cuál change order fue?<input type="text" data-cual="${i}" value="${esc(f.co)}" maxlength="60" placeholder="CO #2" autocomplete="off"></label>` : ""}</details>
      ${solo && !f.vuelta ? "" : `<button type="button" class="dia-enlace dia-quitar" data-dia="quitar-bloque" data-i="${i}">Quitar este trabajo</button>`}
    </div>`;
  }
  function yaApuntadoHTML(horas) {
    return `<div class="card card-white dia-apuntado"><p class="label-cu">${esDeHoy() ? "Ya hay horas tuyas de hoy" : "Ya hay horas tuyas de ese día"}</p>
      <ul>${horas.porObra.map(o => `<li>${esc(horasEn(o))}</li>`).join("")}</ul></div>`;
  }
  // El reporte entró y ya no está en ese día (Edgar lo movió o lo quitó): hace falta un cuadro para volver a escribirlo
  function ponerCuadro(horas) {
    if (horas.total || filasAbiertas(B).length) return;
    B.filas.push(filaNueva("")); B.listo = false; guarda();
  }
  function reporteHTML() {
    const horas = horasDelDia(B.fecha); ponerCuadro(horas);
    const abierto = reporteAbierto(horas), vivas = abierto ? filasAbiertas(B) : [], fotos = fotosDelDia(B.fecha);
    return `<div class="dia-pagina">${horas.total ? yaApuntadoHTML(horas) : B.filas.some(f => f.dentro) ? `<div class="dia-verde dia-aviso"><span>El reporte que mandaste ya no está en este día. Si trabajaste, escríbelo otra vez.</span></div>` : ""}
      ${vivas.map((f, n) => bloqueHTML(f, B.filas.indexOf(f), n === 0)).join("")}
      ${fotos.total && esDeHoy() ? `<p class="dia-bien">${svg(S.ok, 18)}<span>${fotos.total === 1 ? "1 foto de hoy ya " : `${fotos.total} fotos de hoy ya `}${fotos.esperan.length ? "guardada" : "subida"}${fotos.total === 1 ? "" : "s"}</span></p>` : ""}
      <button type="button" class="btn sm btn-white" data-dia="${abierto ? "otro-trabajo" : "otro-reporte"}">${svg(S.mas, 20)}<span>${abierto ? "Hoy estuve también en otro trabajo" : "Añadir otro reporte"}</span></button>
      ${errorHTML}<button type="button" class="btn btn-pulse dia-grande" data-dia="seguir">Seguir</button></div>`;
  }
  // Lo que falta para poder mandar el reporte: null si está bien
  function faltaEnReporte() {
    const horas = horasDelDia(B.fecha);
    if (!reporteAbierto(horas)) return null;
    ponerCuadro(horas);
    const vivas = filasAbiertas(B);
    for (const f of vivas) {
      const i = B.filas.indexOf(f);
      if (!pidDe(f) || !obraDe(pidDe(f))) return { txt: "Escoge en qué trabajo estuviste.", foco: `[data-dia="donde"][data-i="${i}"]` };
      if (!conTexto(f)) return { txt: "Cuenta qué hiciste, aunque sea una línea", foco: `#dia-txt-${i}` };
      if (!(f.horas >= H_MIN && f.horas <= H_MAX)) return { txt: "Las horas van de media hora a 16.", foco: `[data-dia="menos"][data-i="${i}"]` };
    }
    // Uno de estos pudo entrar ya sin que se supiera (la app se cerró justo entonces): no se cuenta dos veces
    const yaDentro = suma(filasDelDia(B.fecha, B).filter(r => r.llave && vivas.some(f => f.llave === r.llave)));
    if (horas.total - horas.ajenas - yaDentro + vivas.reduce((a, f) => a + f.horas, 0) > 24) return { txt: "Son más de 24 horas en un día. Revisa las horas.", foco: `[data-dia="menos"]` };
    return null;
  }
  // «También en otro trabajo»: se propone la otra cita de hoy, o uno con fotos suyas de hoy; si no hay, se escoge
  function otroTrabajo() {
    const usados = new Set(B.filas.map(f => f.dentro ? f.pid : pidDe(f)));
    const libres = (esDeHoy() ? ahora().visitas.map(v => v.proyecto) : []).concat(fotosDelDia(B.fecha).arriba.map(f => f.proyecto)).filter(pid => pid && obraDe(pid) && !usados.has(pid));
    const primera = filasAbiertas(B)[0]; if (primera && !primera.pid) primera.pid = pidDe(primera);
    const f = filaNueva(libres[0] || ""); f.horas = 2;
    if (primera) f.vistas = primera.vistas.filter(v => !v.includes("|"));   // las que ya tenía delante al empezar
    B.filas.push(f); B.listo = false; guarda();
    if (!f.pid) { irDonde("reporte", B.filas.length - 1); return; }
    pintarPaso();
    const t = $("dia-txt-" + (B.filas.length - 1)); if (t) t.scrollIntoView({ block: "center" });
  }
  function seguir() {
    const falta = faltaEnReporte();
    if (falta) { decirError(falta.txt, falta.foco); return; }
    if (reporteAbierto(horasDelDia(B.fecha))) { for (const f of filasAbiertas(B)) f.pid = pidDe(f); B.listo = true; guarda(); }
    abrir("material");
  }

  // ---------- Paso 3: el material ----------
  const pidMaterial = () => { const vivas = filasAbiertas(B), ult = B.filas[B.filas.length - 1];
    return (B.mat.pid && obraDe(B.mat.pid) ? B.mat.pid : "") || (vivas.some(conTexto) ? pidDe(vivas[0]) : "") || (B.pid && obraDe(B.pid) ? B.pid : "") || (ult && ult.dentro ? ult.pid : "") || pidHoy(); };
  function materialHTML() {
    const m = B.mat, resp = (k, t) => `<button type="button" class="btn ${m.resp === k ? "btn-navy" : "btn-white"} dia-resp" data-dia="resp" data-k="${k}" aria-pressed="${m.resp === k}">${t}</button>`;
    const cuando = (k, t) => `<button type="button" class="chipb dia-chip" data-dia="cuando" data-k="${k}" aria-pressed="${m.cuando === k}">${t}</button>`;
    return `<div class="dia-pagina">${trabajoHTML("Para este trabajo", pidMaterial(), "material")}
      ${B.pedidos.length ? `<div class="card card-white dia-apuntado"><p class="label-cu">Ya lo pediste</p><ul>${B.pedidos.map(p => `<li data-no-i18n>${esc(p.texto)}</li>`).join("")}</ul></div>` : ""}
      ${B.pedidos.length && m.dentro ? `<button type="button" class="btn sm btn-white" data-dia="pedir-mas">${svg(S.mas, 20)}<span>Pedir algo más</span></button>`
        : `<div class="dia-dos" role="group" aria-label="¿Falta material?">${resp("no", "No, nada")}${resp("si", "Sí, esto")}</div>`}
      ${m.resp === "si" && !m.dentro ? `
      <div class="card card-white dia-escribir"><label for="dia-mat-txt">Escríbelo como en WhatsApp</label>
        <textarea id="dia-mat-txt" rows="4" maxlength="900" placeholder="Ej.: 2 rollos de 12/2 y 10 cajas de un gang"></textarea>
        <div class="dia-entre"><span class="dia-mic">${svg(S.mic)}<span>También hablando</span></span>
          <button type="button" class="dia-cambiar" data-dia="foto-material">${svg(S.cam)}<span>${m.foto ? "Cambiar la foto" : "Poner foto"}</span></button></div>
        <div id="dia-mat-foto"></div></div>
      <div><b class="dia-pregunta" id="dia-cuando">¿Para cuándo?</b><div class="dia-chips" role="group" aria-labelledby="dia-cuando">${cuando("manana", "Mañana")}${cuando("semana", "Esta semana")}</div></div>
      <a class="btn sm btn-white dia-llamar" href="tel:${TEL}">${svg(S.tel, 20)}<span>¿Es para hoy? Llama a Edgar</span></a>` : ""}
      ${errorHTML}<p class="dia-sub dia-centro">Le llega a Edgar junto con tu reporte.</p>
      <button type="button" class="btn btn-pulse dia-grande" data-dia="terminar" id="dia-terminar"${terminando ? " disabled" : ""}>${terminando ? "Guardando…" : "Terminar mi día"}</button></div>`;
  }
  let urlMat = "";
  function pintarFotoMaterial() {
    const caja = $("dia-mat-foto"); if (!caja) return;
    if (urlMat) { URL.revokeObjectURL(urlMat); urlMat = ""; }
    if (!B.mat.foto) { caja.innerHTML = ""; return; }
    const k = B.mat.foto;
    C.fotoEnAlmacen("leer", k).then(g => {
      if (!g || !g.blob || !$("dia-mat-foto") || B.mat.foto !== k) return;
      urlMat = URL.createObjectURL(g.blob);
      $("dia-mat-foto").innerHTML = `<div class="dia-foto dia-foto-mat"><img src="${esc(urlMat)}" alt="Foto del material"><button type="button" class="dia-x" data-dia="quitar-mat" aria-label="Quitar la foto">${svg(S.x, 18)}</button></div>`;
    }).catch(() => { /* la foto no se pudo leer: se puede poner otra */ });
  }
  async function traerFotoMaterial(archivos) {
    const k = `${B.mat.k}:foto`, f0 = B.fecha, blob = await C.reducirImagen(archivos[0]).catch(() => archivos[0]);
    try { await C.fotoEnAlmacen("guardar", k, { blob, tipo: blob.type || "image/jpeg" }); }
    catch { C.avisar("No se pudo guardar la foto en el teléfono.", true); return; }
    const b = C.usuario ? borradorDe(f0) : null; if (!b || `${b.mat.k}:foto` !== k) return;
    b.mat.foto = k; b.mat.ruta = ""; guarda(b);
    if (b === B) { ultimoPaso = ""; if (paso === "material") pintarPaso(); }
  }
  const soltarFotoMaterial = m => { if (m.foto) C.fotoEnAlmacen("borrar", m.foto).catch(() => {}); m.foto = ""; m.ruta = ""; };

  // ---------- Terminar mi día: sale todo, una sola vez ----------
  let terminando = false, guardando = false;   // `guardando`: ya pasó las preguntas y está saliendo
  async function terminar() {
    if (terminando) return;
    releer();   // si otra ventana ya lo mandó, aquí no sale otra vez
    terminando = true;
    try { await terminarYa(); }
    catch (err) { C.avisar("No se pudo guardar: " + err.message, true); }
    // Si entretanto volvió a «Mi reporte», se pinta como quedó: lo que escribiera en un cuadro que ya salió no iría
    finally { terminando = guardando = false; quieto(); if (paso === "reporte") pintarPaso(); const b = $("dia-terminar"); if (b) { b.disabled = false; b.textContent = "Terminar mi día"; } ultimoPaso = ""; }
  }
  // Ya hay horas de ese día que la persona no ha visto (las puso Edgar o el asistente, o ya había mandado ese mismo trabajo): se
  // pregunta trabajo por trabajo si las que escribió son aparte. Devuelve «no» si cerró la pregunta sin contestar: entonces no sale
  // nada. Cada respuesta se guarda antes de seguir, para no preguntar dos veces lo mismo
  const sitiosDe = pids => [...new Set(pids.map(nom).filter(Boolean))].join(", ") || (C.EN ? "another job" : "otro trabajo");
  async function preguntarRepetidas(b, base, soyYo) {
    const vivas = filasAbiertas(b).filter(conTexto), mias = suyas(b), abiertas = new Set(vivas.map(f => f.llave)), obras = [...new Set(vivas.map(pidDe))];
    const sinVerDe = filas => base.filter(r => !abiertas.has(r.llave) && filas.some(f => !vio(f, r)));
    const marcar = (filas, puestas) => { for (const f of filas) for (const r of puestas) if (!vio(f, r)) f.vistas.push(claveDe(r) + "|" + pidDe(f)); };
    const deObra = pid => vivas.filter(f => pidDe(f) === pid), pareja = pid => sinVerDe(deObra(pid)).filter(r => r.proyecto === pid);
    const conPareja = obras.filter(pid => pareja(pid).length), sueltas = vivas.filter(f => !conPareja.includes(pidDe(f)));
    let otras = sinVerDe(sueltas).filter(r => !mias.has(r.llave) && !obras.includes(r.proyecto)), notas = 0;
    const preguntar = async (filas, puestas) => {
      const alli = sitiosDe(puestas.map(x => x.proyecto)), aqui = sitiosDe(filas.map(pidDe)), ya = horasTxt(suma(puestas)), dice = horasTxt(suma(filas));
      const r = await C.confirmar(alli === aqui ? `Ya hay ${ya} h tuyas de ese día en ${alli}. ¿Las ${dice} h que escribiste ahí son aparte?` : `Ya hay ${ya} h tuyas de ese día en ${alli}. ¿Las ${dice} h que escribiste en ${aqui} son aparte?`,
        { si: "Sí, son aparte", no: "No, son las mismas", cerrar: null });
      if (!soyYo() || r === null) return false;
      // No se ponen dos veces. Lo que contó no se pierde: le llega a Edgar como nota, con las horas que dijo
      if (!r) for (const f of filas) { if (!(await aNota(b, f, puestas))) return false; notas++; }
      if (!r && suma(puestas) > suma(filas)) otras = otras.concat(puestas);   // le pusieron ahí más de lo que dijo: puede que el otro trabajo ya esté dentro
      else marcar(vivas, puestas);
      guarda(b);
      return soyYo();
    };
    for (const pid of conPareja) if (!(await preguntar(deObra(pid), pareja(pid)))) return "no";
    if (sueltas.length && otras.length && !(await preguntar(sueltas, otras))) return "no";
    marcar(vivas, base); guarda(b);   // contestado todo: por las horas de ese día que hay ahora no se pregunta más a estos reportes
    return notas ? "notas" : "sí";
  }
  // La nota se guarda en el teléfono y sale con lo demás que espera, por un solo camino. Siempre lleva su día: puede salir mañana
  async function aNota(b, f, puestas) {
    const k = "nota:" + f.llave, ya = suma(puestas);
    const texto = `${fechaLarga(b.fecha, "es-US")}, ${nom(pidDe(f))}, ${horasTxt(f.horas)} h${ya === Number(f.horas) ? "" : ` (en la app ya había ${horasTxt(ya)} h)`}: ${f.texto.trim()}`;
    C.encolar({ k, tipo: "nota", datos: { texto } });
    if (!enCola(k)) { try { await limite(C.DB.enviarMensaje(texto, C.EDGAR_ID), 25000); } catch { C.avisar(LLENO, true); return false; } }   // teléfono lleno: derecha
    b.filas = b.filas.filter(x => x !== f); guarda(b);
    return true;
  }
  const LLENO = "No hay señal y el teléfono está lleno. No cierres la app y vuelve a tocar «Terminar mi día» cuando haya señal.";
  const alReporte = falta => { guardando = false; B.listo = false; guarda(); abrir("reporte"); decirError(falta.txt, falta.foco); };
  async function terminarYa() {
    const falta = faltaEnReporte();
    if (falta) { alReporte(falta); return; }
    // «1,500 wirenuts» va como «1500»: con la coma, el filtro del dinero lo toma por un precio y al equipo no le vuelve su propio pedido
    const b = B, m = b.mat, yo = C.usuario.id, pidMat = pidMaterial(), textoMat = String(m.texto || "").trim().replace(/(^|[^$\d.,])(\d{1,3}),(\d{3})(?![\d,])/g, "$1$2$3");
    const pideMat = m.resp === "si" && !m.dentro, soyYo = () => !!C.usuario && C.usuario.id === yo;
    if (!m.resp) { decirError("Dinos si falta material: sí o no.", '[data-dia="resp"]'); return; }
    if (pideMat && !textoMat) { decirError("Escribe qué material falta.", "#dia-mat-txt"); return; }
    if (pideMat && !m.cuando) { decirError("Dinos para cuándo.", '[data-dia="cuando"]'); return; }
    if (pideMat && !pidMat) { decirError("Escoge para qué trabajo es.", '[data-dia="donde"]'); return; }
    if (b.fecha === hoy()) {
      const sueltas = cuantasSueltas(), hayFotos = mandando || fotosDelDia(b.fecha).total;
      const pregunta = sueltas ? (sueltas === 1 ? "Tienes 1 foto escogida sin mandar. ¿Terminar igual?" : `Tienes ${sueltas} fotos escogidas sin mandar. ¿Terminar igual?`) : hayFotos ? "" : "Hoy no subiste fotos. ¿Terminar igual?";
      if (pregunta && !(await C.confirmar(pregunta, { si: "Terminar igual", no: "Ir a las fotos" }))) { abrir("fotos"); return; }
      if (B !== b) { C.avisar("Cambió el día y no se mandó nada. Ábrelo otra vez y toca «Terminar mi día».", true); return; }
    } else if (!deAntes && !(await C.confirmar(`Este reporte es del ${fechaLarga(b.fecha).toLowerCase()}. ¿Lo mando con esa fecha?`, { si: "Sí, mandarlo", no: "No" }))) { C.irHome("recien"); return; }
    const boton = $("dia-terminar"); if (boton) { boton.disabled = true; boton.textContent = "Guardando…"; }
    guardando = true; quieto();
    for (const f of filasAbiertas(b).filter(conTexto)) f.pid = pidDe(f);
    let enEspera = false, ojo = "", vencida = false;
    // 0) las horas de ese día como están AHORA en la base: si Edgar (o el asistente) ya las apuntó, no se ponen otra vez sin preguntar
    if (reporteAbierto(horasDelDia(b.fecha)) && filasAbiertas(b).length) {
      const ahi = await limite(C.DB.misHorasDe(b.fecha), 8000).catch(() => null);
      if (!soyYo()) return;
      if (ahi) { conocer(b.fecha, ahi); const distinta = casar(b, ahi, true); if (distinta) ojo = yaHabiaEntrado(distinta); }
      // Si no se pudo mirar (sin señal, o la base no contesta), con las que esta app ya conoce
      const r = filasAbiertas(b).length ? await preguntarRepetidas(b, ahi || filasDelDia(b.fecha, b), soyYo) : "";
      if (r !== "sí") C.enviarCola();   // las notas de lo que ya contestó, aunque cerrara otra pregunta
      if (r === "no") return;
      if (r === "notas") ojo = "Tus horas ya estaban puestas: no se repiten. Lo que escribiste le llega a Edgar como nota.";
      const pasa = B === b && faltaEnReporte(); if (pasa) { alReporte(pasa); return; }   // las 24 horas, ya con lo que de verdad va a entrar
    }
    // 1) las horas: una fila por trabajo, con la llave que tienen desde el principio
    const ahora1 = [], deEstaTanda = () => { filasAbiertas(b).forEach(f => f.vistas.push(...ahora1)); guarda(b); };   // si otra falla y se vuelve a intentar, no se pregunta por las que acaban de entrar
    for (const f of filasAbiertas(b).filter(conTexto)) {
      const pid = pidDe(f);
      const fila = { fecha: b.fecha, proyecto_id: pid, fase: f.fase || C.faseReporteDeObra(pid), horas: f.horas, notas: f.texto.trim(), co: String(f.co || "").trim() || null, llave_cliente: f.llave };
      f.pid = pid;
      try {
        if (enEspera) throw new TypeError("sin conexión");
        await limite(C.DB.reportarHoras(fila), 25000);
        f.dentro = "si"; entro.set(f.llave, C.horasPedidas()); ahora1.push(f.llave);
      } catch (err) {
        if (!soyYo()) return;
        if (err && err.status === 409 && err.codigo !== "23503") {   // la llave dijo que ya estaba: se mira si es lo mismo
          const base = await limite(C.DB.misHorasDe(b.fecha), 12000).catch(() => []); conocer(b.fecha, base);
          const distinta = casar(b, base, true); if (distinta) ojo = yaHabiaEntrado(distinta);
          f.dentro = "si"; entro.set(f.llave, C.horasPedidas()); ahora1.push(f.llave); guarda(b); continue;
        }
        if (!seEspera(err)) { deEstaTanda(); C.avisar("No se pudo guardar: " + err.message, true); return; }
        if (err && err.muerta) vencida = true;
        C.guardarHorasPendientes({ fila, pendiente: null, proyecto_id: pid, fecha: b.fecha, urgente: false });
        if (!enColaHoras(f.llave)) { deEstaTanda(); C.avisar(LLENO, true); return; }
        f.dentro = "cola"; enEspera = true;
      }
      if (!soyYo()) return;
      if (f.dentro === "si" && C.state) (C.state.registroHoras = C.state.registroHoras || []).push({ id: "eco:" + f.llave, llave: f.llave, fecha: b.fecha, usuarioId: yo, trabajador: C.usuario.nombre, proyecto: pid, fase: fila.fase, horas: f.horas, notas: fila.notas, co: fila.co, correccion: null, tareas: [] });
      guarda(b); C.guardarCopia();
    }
    b.otro = false; b.listo = false;
    // 2) el material, como un pendiente de ese trabajo
    if (pideMat) {
      const datos = { fecha: hoy(), proyecto_id: pidMat, descripcion: `Material para ${m.cuando === "semana" ? "esta semana" : "mañana"}: ${textoMat}`, prioridad: m.cuando === "semana" ? "normal" : "alta", ...(m.ruta ? { foto_ruta: m.ruta } : {}) };
      try {
        if (enEspera) throw new TypeError("sin conexión");
        if (m.foto && !m.ruta) {
          const g = await C.fotoEnAlmacen("leer", m.foto).catch(() => null);
          if (g && g.blob) { m.ruta = await limite(C.DB.subirFoto(pidMat, g.blob, g.tipo), 90000); datos.foto_ruta = m.ruta; guarda(b); }
        }
        // Si la app se cerró justo al mandarlo, puede que ya esté: se mira antes de repetirlo (desde aquel intento: puede ser de ayer)
        const repetido = m.intento && await limite(C.DB.yaEntro("pendientes", { proyecto_id: pidMat, descripcion: datos.descripcion }, m.intento), 12000).catch(() => false);
        m.intento = m.intento || new Date().toISOString(); guarda(b);
        if (!repetido) await limite(C.DB.crearPendiente(datos), 25000);
        if (!soyYo()) return;
        m.dentro = "si";
        if (C.state) (C.state.pendientes = C.state.pendientes || []).push({ id: "eco:" + m.k, fecha: datos.fecha, proyecto: pidMat, descripcion: datos.descripcion, autor: C.usuario.nombre, autorId: yo, prioridad: datos.prioridad, resuelto: false });
      } catch (err) {
        if (!soyYo()) return;
        if (!seEspera(err)) { guarda(b); C.avisar("Tus horas ya entraron; el material no: " + err.message, true); return; }
        if (err && err.muerta) vencida = true;
        C.encolar({ k: m.k, tipo: "pendiente", datos, unico: true, ...(m.intento ? { desde: m.intento } : {}), ...(m.foto && !m.ruta ? { foto: m.foto } : {}) });
        if (!enCola(m.k)) { guarda(b); C.avisar(LLENO, true); return; }
        m.dentro = "cola"; enEspera = true;
      }
      b.pedidos.push({ k: m.k, pid: pidMat, texto: textoMat, cuando: m.cuando, ...(m.dentro === "cola" && m.foto ? { foto: m.foto } : {}) });
      if (m.dentro === "si") soltarFotoMaterial(m);
    } else if (!m.dentro) m.dentro = "si";
    b.fin = new Date().toISOString();
    guarda(b); C.guardarCopia();
    terminando = guardando = false; quieto();
    if (vencida) { C.sesionVencida("Se venció tu sesión. Tu reporte está guardado en el teléfono: vuelve a entrar y sale solo."); return; }
    if (paso === "material" || paso === "reporte") C.irHome("recien"); else if (!paso) C.repintarHoy();
    if (ojo) C.avisar(ojo, true);
    else C.avisar(enEspera ? "Guardado en el teléfono. Se manda solo cuando vuelva la señal" : b.fecha === hoy() ? "Día completo ✓" : "Reporte mandado ✓");
    if (!enEspera) C.recargar(undefined, "horas_pend", true);
  }
  // ---------- Lo que la app manda solo cuando vuelve la señal ----------
  const refrescar = () => { if (paso) repintar(); else C.repintarHoy(); };
  function filaDe(llave) {
    for (const d of misBorradores()) { const b = B && B.fecha === d ? B : leerBorrador(d), f = b && b.filas.find(x => x.llave === llave); if (f) return [b, f]; }
    return null;
  }
  const esDelDia = llave => !!(activo() && filaDe(llave));
  // Entró una fila que esperaba: se apunta de qué bajada es, para no decir «ya no está» hasta que una bajada de después la traiga. Si ya
  // había entrado antes y no es igual a lo que se corrigió luego, manda la de la base y se devuelve lo que hay que decir
  function entrada(llave, hay) {
    if (!activo()) return "";
    entro.set(llave, C.horasPedidas());
    const x = filaDe(llave); if (!x) return "";
    const [b, f] = x, otra = hay && otraCosa(f, hay);
    f.dentro = "si"; if (hay) { f.pid = hay.proyecto; f.horas = Number(hay.horas) || f.horas; }
    guarda(b);
    return otra ? yaHabiaEntrado(hay) : "";
  }
  // Mientras esperaba señal alguien le puso horas de ese día: la fila no sale sola. Se vuelve a abrir, y al terminar se le pregunta
  function hayQuePreguntar(llave, base) {
    const x = activo() && filaDe(llave); if (!x) return false;
    const [b, f] = x; conocer(b.fecha, base);
    // Por las suyas de «Mis horas» no se pregunta, menos si son de ese mismo trabajo: puede que lo apuntara dos veces
    const ajenas = sinVer(b, base, [f]).length, doble = base.some(r => b.mias.includes(r.llave) && r.proyecto === pidDe(f) && !vio(f, r));
    if (base.some(r => r.llave === llave) || !(ajenas || doble)) return false;
    f.dentro = ""; b.listo = false; b.fin = ""; guarda(b);
    C.avisar(ajenas ? "Ya te habían puesto horas de ese día, y tu reporte no salió solo. Ábrelo en «Hoy» y termina el día otra vez."
      : "Ya habías apuntado horas de ese día en ese trabajo, y tu reporte no salió solo. Ábrelo en «Hoy» y termina el día otra vez.", true);
    refrescar();
    return true;
  }
  // Terminó el día sin señal y ahora apunta ese mismo trabajo en «Mis horas», donde el que espera no se ve: se pregunta antes de ponerlo
  async function sonAparte(fila) {
    const b = activo() && borradorDe(fila.fecha), esperan = b ? b.filas.filter(x => x.pid === fila.proyecto_id && enColaHoras(x.llave)) : [];
    if (!esperan.length) return true;
    const r = await C.confirmar(`Ya hay ${horasTxt(suma(esperan))} h tuyas de ese día en ${sitiosDe([fila.proyecto_id])}. ¿Las ${horasTxt(fila.horas)} h que escribiste ahí son aparte?`,
      { si: "Sí, son aparte", no: "No, son las mismas", cerrar: null });
    if (r) { for (const x of esperan) x.vistas.push(fila.llave_cliente + "|" + x.pid); guarda(b); }
    else if (r === false) C.avisar("No se pusieron otra vez. Las de «Hoy» están en el teléfono y salen solas cuando vuelva la señal.");
    return !!r;
  }
  // Las que apunta la persona en «Mis horas» son suyas: por ellas no se le pregunta
  function propia(llave, fecha) {
    if (!activo() || !llave || !fecha || fecha > hoy()) return;
    const b = borradorDe(fecha) || borradorNuevo(fecha); b.mias.push(llave); guarda(b);
  }
  // Una cola de la app tiró algo que la base no quiso: el borrador se vuelve a abrir, para que no se pierda en silencio. Si era un
  // reporte de «Mis horas» (`fila`), se le hace su borrador en ese día
  function rechazado(llave, fila, motivo) {
    if (!activo()) return false;
    let suyo = null;
    for (const d of misBorradores()) {
      const b = B && B.fecha === d ? B : leerBorrador(d); if (!b) continue;
      const f = b.filas.find(x => x.llave === llave && x.dentro === "cola"), ped = b.pedidos.find(p => p.k === llave);
      if (!f && !ped) continue;
      if (f) f.dentro = "";
      if (ped) { b.pedidos = b.pedidos.filter(p => p !== ped); b.mat = { ...matNuevo("si"), texto: ped.texto, cuando: ped.cuando, pid: ped.pid, foto: ped.foto || "" }; }
      suyo = b; break;
    }
    if (!suyo && fila && fila.fecha <= hoy()) {
      suyo = borradorDe(fila.fecha) || borradorNuevo(fila.fecha);
      suyo.filas = suyo.filas.filter(f => f.dentro || viva(f) || f.tocada);
      suyo.filas.push({ ...filaNueva(obraDe(fila.proyecto_id) ? fila.proyecto_id : ""), llave, horas: Number(fila.horas) || 8, texto: fila.notas || "", fase: fila.fase || "", co: fila.co || "", otroCO: false, tocada: true, vuelta: true });
    }
    if (!suyo) return false;
    suyo.listo = false; suyo.fin = "";
    guarda(suyo);
    C.avisar(`${fila ? `Un reporte que esperaba señal no entró: ${horasTxt(fila.horas)} h, ${C.diaLlano(fila.fecha)}, ${nom(fila.proyecto_id) || "—"}.` : "Algo de tu reporte que esperaba señal no entró."} Está otra vez en «Hoy»: míralo y mándalo.${motivo ? " " + motivo : ""}`, true);
    refrescar();
    return true;
  }

  // ---------- ¿En qué trabajo estás? ----------
  let busca = "";
  const llano = t => String(t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  const irDonde = (vuelve, i) => abrir("donde", { vuelve, i });
  function etiquetaObra(p) {
    const f = p.estado === "ejecucion" ? (C.fasesDe(p).find(x => x.clave === p.fase) || C.fasesDe(p)[0]) : null;
    return { txt: f ? f.etiqueta : (C.ESTADOS[p.estado] || {}).etiqueta || "" };
  }
  const obraHTML = (p, etq) => `<button type="button" class="card card-white row-link dia-obra" data-dia="escoge" data-pid="${esc(p.id)}">
      <span class="row-txt"><span class="dia-obra-n" data-no-i18n>${esc(nom(p.id))}</span>${calle(p) ? `<span class="dia-sub" data-no-i18n>${esc(calle(p))}</span>` : ""}</span>
      ${etq && etq.txt ? `<span class="dia-etq${etq.hoy ? " ok" : ""}"${etq.crudo ? " data-no-i18n" : ""}>${esc(etq.txt)}</span>` : ""}${FLECHA}</button>`;
  function dondeHTML() {
    return `<div class="dia-pagina"><label class="dia-buscar">${svg(S.lupa, 20)}<span class="dia-oculto">Buscar un trabajo</span><input type="search" id="dia-busca" placeholder="Nombre o calle" autocomplete="off" enterkeyhint="search"></label>
      <div id="dia-lista" aria-live="polite"></div>
      <p class="dia-sub dia-centro">¿No lo ves? Escribe el nombre o la calle: salen también los terminados.</p></div>`;
  }
  const porEstado = lista => lista.slice().sort((a, b) => (a.estado === "ejecucion" ? 0 : 1) - (b.estado === "ejecucion" ? 0 : 1) || String(a.nombre).localeCompare(String(b.nombre)));
  function gruposDeTrabajos() {
    const vistos = new Set(), yo = C.usuario.id, f0 = hoy();
    // Cada trabajo sale una vez, en el primer grupo que le toca
    const de = (lista, etq, tope) => { const h = [];
      for (const x of lista) { const p = obraDe(x.pid); if (h.length === tope) break; if (p && !vistos.has(p.id)) { vistos.add(p.id); h.push(obraHTML(p, etq(x))); } }
      return h; };
    const deHoy = de(ahora().visitas.map(v => ({ pid: v.proyecto, hora: C.limpio(v.hora || "") })), x => ({ txt: (C.EN ? "Today" : "Hoy") + (x.hora ? ", " + x.hora : ""), hoy: true, crudo: true }));
    const rastro = (C.state.registroHoras || []).filter(r => r.usuarioId === yo).map(r => ({ pid: r.proyecto, f: r.fecha }))
      .concat((C.state.fotos || []).filter(x => x.autorId === yo).map(x => ({ pid: x.proyecto, f: x.creado ? diaDe(x.creado) : x.fecha })))
      .filter(x => x.pid && x.f && x.f <= f0).sort((a, b) => b.f.localeCompare(a.f));
    const hace = de(rastro, x => ({ txt: cuandoFue(x.f), crudo: true }), 5);
    const otros = de(porEstado(C.proyectosConTrabajo()).map(p => ({ pid: p.id })), x => etiquetaObra(obraDe(x.pid)));
    return [["Hoy", deHoy], ["Donde estuviste hace poco", hace], ["Los otros que están en obra", otros]];
  }
  let ultimaLista = "";
  function pintarLista() {
    const caja = $("dia-lista"); if (!caja) return;
    const trozos = llano(busca).split(/\s+/).filter(Boolean);
    let html;
    if (trozos.length) {
      const salen = porEstado(C.proyectos().filter(p => { const t = llano(nom(p.id) + " " + calle(p)); return trozos.every(x => t.includes(x)); }));
      html = salen.slice(0, 40).map(p => obraHTML(p, etiquetaObra(p))).join("") || `<p class="dia-nada">Ningún trabajo con ese nombre o esa calle.</p>`;
    } else html = gruposDeTrabajos().filter(g => g[1].length).map(([t, filas]) => `<h2 class="label-cu dia-grupo">${t}</h2>${filas.join("")}`).join("");
    if (html === ultimaLista && caja.firstChild) return;
    caja.innerHTML = html; ultimaLista = html;
  }
  // Lo escogido vale para todo el día. En el reporte cambia ese bloque (y el día, si es el único); en el material, solo el pedido.
  // Las horas y el pedido del trabajo de antes se vienen al nuevo. Un reporte ya escrito y las fotos sin mandar se preguntan (se puede
  // estar en dos trabajos el mismo día); si se quedan donde estaban, la pantalla dice de cuál son. Cerrar la pregunta no cambia nada
  const aOtro = (f, pid) => { f.pid = pid; f.tocada = true; f.co = ""; f.otroCO = false; f.fase = ""; };
  function cambiarDia(pid, todo, fotos) {
    const antes = pidHoy();
    for (const f of filasAbiertas(B)) if (pidDe(f) === antes && (todo || !conTexto(f))) { const t = f.tocada; aOtro(f, pid); f.tocada = t; }
    if (B.mat.pid === antes) B.mat.pid = "";
    ponerFotosEn(fotos ? pid : pidFotos());
    B.pid = pid;
  }
  async function escoger(pid) {
    if (!obraDe(pid)) return;
    const { vuelve, i } = donde, f = B.filas[i], b = B, antes = pidHoy(), enReporte = vuelve === "reporte" && f && !f.dentro;
    const delDia = enReporte ? B.filas.length === 1 : vuelve !== "material";   // cambia el trabajo del día, o solo ese bloque o ese pedido
    const escrito = delDia && !enReporte && antes && antes !== pid && filasAbiertas(b).some(x => conTexto(x) && pidDe(x) === antes);
    const sitio = pidFotos(), n = delDia && vuelve !== "fotos" && sitio && sitio !== pid ? cuantasSueltas() : 0;
    let todo = true, fotos = true;
    if (escrito || n) {
      const juntos = escrito && n && sitio === antes, a = nom(pid), de = nom(escrito ? antes : sitio);
      const r = await C.confirmar(juntos ? (n === 1 ? `Ya escribiste un reporte en ${de} y tienes 1 foto sin mandar. ¿Lo paso todo a ${a}?` : `Ya escribiste un reporte en ${de} y tienes ${n} fotos sin mandar. ¿Lo paso todo a ${a}?`)
        : escrito ? `Ya escribiste un reporte en ${de}. ¿Lo paso a ${a}?` : n === 1 ? `Tienes 1 foto de ${de} sin mandar. ¿La paso a ${a}?` : `Tienes ${n} fotos de ${de} sin mandar. ¿Las paso a ${a}?`,
        { si: escrito ? "Sí, pasarlo" : n === 1 ? "Sí, pasarla" : "Sí, pasarlas", no: escrito ? "No, déjalo" : n === 1 ? "No, déjala" : "No, déjalas", cerrar: null });
      if (r === null || B !== b || paso !== "donde") return;
      if (escrito) todo = r;
      fotos = escrito && !juntos ? !n : r;
    }
    if (vuelve === "material") B.mat.pid = pid;
    else if (enReporte) { if (delDia) cambiarDia(pid, true, fotos); aOtro(f, pid); }
    else cambiarDia(pid, todo, fotos);
    guarda(); busca = "";
    if (vuelve === "hoy" || !PASOS[vuelve]) { C.irHome("recien"); return; }
    if (nivel === 2) { try { history.back(); return; } catch { /* sigue */ } }
    abrir(vuelve);
  }

  // ---------- Los toques ----------
  const SALIENDO = "Tu reporte está saliendo. Espera un momento.";
  const ESPERA_FOTOS = "Espera a que terminen de subir las fotos.";
  const SIN_ESPERAR = ["fotos", "camara", "galeria", "etiqueta", "quitar-foto", "mandar", "reporte", "material", "tareas", "panel", "reportes", "nota"];   // lo que se puede tocar mientras sale el reporte
  const AL_TOCAR = {
    donde: b => { if (mandando && b.dataset.vuelve === "fotos") C.avisar(ESPERA_FOTOS); else irDonde(b.dataset.vuelve || "hoy", b.dataset.i || 0); },
    fotos: b => b.dataset.grande && !pidFotos() ? irDonde("fotos", 0) : abrir("fotos"),
    reporte: b => b.dataset.grande && !pidHoy() ? irDonde("reporte", 0) : abrir("reporte"),
    material: () => abrir("material"),
    corregir: () => {
      // Todavía espera señal: en «Mis horas» no está, y apuntarlo allí lo ponía dos veces. Sale de la cola y se abre aquí, con su misma llave
      const esperan = B.filas.filter(f => f.dentro === "cola" && enColaHoras(f.llave));
      if (esperan.length) {
        const fuera = esperan.filter(f => C.sacarDeColaHoras(f.llave));
        if (!fuera.length) { C.avisar("Tu reporte está saliendo ahora. Espera un momento y toca «Corregir» otra vez."); return; }
        fuera.forEach(f => { f.dentro = ""; }); B.listo = false; B.fin = ""; guarda();
        abrir("reporte"); return;
      }
      C.irHoras(); const h = $("horas-historial"); if (h) requestAnimationFrame(() => h.scrollIntoView({ block: "start" })); },
    viejo: b => {
      if (mandando) { C.avisar(ESPERA_FOTOS); return; }
      ponerBorrador(b.dataset.f); deAntes = true;
      if (B.mat.resp === "si" && !B.mat.dentro && B.mat.cuando) { B.mat.cuando = ""; guarda(); }   // el «mañana» de ayer ya no vale: se vuelve a preguntar
      abrir(filasAbiertas(B).some(f => conTexto(f) || f.tocada) ? "reporte" : B.mat.resp === "si" && !B.mat.dentro ? "material" : "fotos");
    },
    "viejo-quitar": async b => {
      const v = leerBorrador(b.dataset.f); if (!v) { C.repintarHoy(); return; }
      const n = v.fotos.length, pregunta = soloFotos(v) ? "Esas fotos se quitan y no se mandan. ¿Las quito?"
        : n ? "Se quita lo que escribiste ese día, con sus fotos sin mandar. ¿Lo quito?" : "Se quita lo que escribiste ese día y no se manda. ¿Lo quito?";
      if (!(await C.confirmar(pregunta, { si: "Quitarlo", no: "Dejarlo", peligro: true }))) return;
      soltarFotoMaterial(v.mat); borrarGuardadas(v);
      try { localStorage.removeItem(llaveDe(b.dataset.f)); } catch { /* nada */ }
      C.repintarHoy();
    },
    camara: () => escogerArchivos("camara", traerFotos), galeria: () => escogerArchivos("galeria", traerFotos),
    etiqueta: b => { etiqueta = etiqueta === b.dataset.k ? "" : b.dataset.k; pintarPaso(); },
    "quitar-foto": b => { const f = elegidas.find(x => x.k === b.dataset.k); if (!f || f.va) return; soltarFoto(f); pintarPaso(); },
    mandar: mandarFotos,
    menos: b => cambiarHoras(Number(b.dataset.i), -0.5), mas: b => cambiarHoras(Number(b.dataset.i), 0.5),
    "otro-trabajo": otroTrabajo,
    "otro-reporte": () => { if (!filasAbiertas(B).length) B.filas.push(filaNueva("")); B.otro = true; const ya = filasDelDia(B.fecha, B).map(claveDe); filasAbiertas(B).forEach(f => { f.vistas = ya.slice(); }); B.listo = false; guarda(); pintarPaso(); },
    "quitar-bloque": async b => {
      const f = B.filas[Number(b.dataset.i)]; if (!f) return;
      if (conTexto(f) && !(await C.confirmar("¿Quito este trabajo de tu reporte?", { si: "Quitarlo", no: "Dejarlo", peligro: true }))) return;
      B.filas = B.filas.filter(x => x !== f); guarda(); pintarPaso();
    },
    seguir,
    resp: b => { if (B.mat.dentro) B.mat = matNuevo(b.dataset.k); else B.mat.resp = b.dataset.k; guarda(); pintarPaso(); },
    cuando: b => { B.mat.cuando = b.dataset.k; guarda(); pintarPaso(); },
    "pedir-mas": () => { B.mat = matNuevo("si"); guarda(); pintarPaso(); },
    "foto-material": () => escogerArchivos("material", traerFotoMaterial),
    "quitar-mat": () => { soltarFotoMaterial(B.mat); guarda(); ultimoPaso = ""; pintarPaso(); },
    terminar, escoge: b => escoger(b.dataset.pid),
    tareas: () => C.irTareas(pidHoy()), panel: () => C.irChecklist(pidHoy()), reportes: () => C.irHorasDesdeMas(), nota: mandarNota
  };
  function cambiarHoras(i, d) {
    const f = B.filas[i]; if (!f) return;
    f.horas = Math.min(H_MAX, Math.max(H_MIN, Math.round((Number(f.horas) + d) * 2) / 2));
    f.tocada = true; if (i === 0 && !f.pid) f.pid = pidDe(f);
    guarda();
    const o = panel().querySelector(`[data-horas="${i}"]`); if (o) o.textContent = horasTxt(f.horas);
  }
  let ultimoToque = 0;
  document.addEventListener("click", ev => {
    const b = ev.target.closest && ev.target.closest("[data-dia]");
    if (!b || b.disabled || !activo()) return;
    const k = b.dataset.dia, hazlo = AL_TOCAR[k]; if (!hazlo) return;
    // El segundo de un doble toque no cuenta (los − y + sí: ahí se toca seguido a propósito)
    if (k !== "menos" && k !== "mas" && ev.timeStamp - ultimoToque < 400 && ev.detail > 1) return;
    ultimoToque = ev.timeStamp;
    if (!B) ponerBorrador(hoy());
    if (terminando && !SIN_ESPERAR.includes(k)) { C.avisar(SALIENDO); return; }
    hazlo(b);
  });
  document.addEventListener("input", ev => {
    const t = ev.target; if (!activo() || !t || !t.closest) return;
    if (t.id === "hoy-nota-txt" && t.closest("#mas-dia")) { notaBorrador = t.value; return; }
    if (!B || !t.closest("#dia-panel")) return;
    if (t.id === "dia-busca") { busca = t.value; pintarLista(); return; }
    if (t.id === "dia-mat-txt") B.mat.texto = t.value;
    else if (t.matches("textarea[data-i]")) { const f = B.filas[Number(t.dataset.i)]; if (!f) return; if (!f.pid) f.pid = pidDe(f); f.texto = t.value; }
    else if (t.matches("[data-cual]")) { const f = B.filas[Number(t.dataset.cual)]; if (f) f.co = t.value; }
    else return;
    guarda();
    const e = $("dia-error"); if (e) e.hidden = true;
  });
  document.addEventListener("change", ev => {
    const t = ev.target; if (!activo() || !B || !t || !t.closest || !t.closest("#dia-panel")) return;
    if (t.matches("[data-fase]")) { const f = B.filas[Number(t.dataset.fase)]; if (!f.pid) f.pid = pidDe(f); f.fase = t.value; f.tocada = true; guarda(); pintarPaso(); }
    else if (t.matches("[data-co]")) { const f = B.filas[Number(t.dataset.co)]; if (!f.pid) f.pid = pidDe(f); f.otroCO = t.value === "__otro__"; f.co = f.otroCO ? "" : t.value; f.tocada = true; guarda(); pintarPaso(); }
  });
  // El plegable se queda como lo dejó la persona aunque la pantalla se repinte
  document.addEventListener("toggle", ev => { const d = ev.target; if (B && d && d.dataset && d.dataset.det !== undefined) { const f = B.filas[Number(d.dataset.det)]; if (f) f.abierto = d.open; } }, true);
  // Al volver a la app (la app misma intenta entonces lo que esperaba señal)
  document.addEventListener("visibilitychange", () => {
    if (document.hidden || !activo() || terminando || mandando) return;
    releer();
    if (paso && B && B.fecha !== hoy() && !deAntes) C.irHome("recien");   // amaneció dentro de un paso de ayer
  });
  window.addEventListener("storage", ev => { if (B && C && C.usuario && ev.key === llaveDe(B.fecha)) releer(); });

  // ---------- «Más»: lo que antes vivía en «Hoy» ----------
  let notaBorrador = "", ultimoMas = "";
  function enMas() {
    let caja = $("mas-dia");
    if (!activo()) { if (caja) caja.remove(); ultimoMas = ""; return; }
    if (!caja) { caja = document.createElement("div"); caja.id = "mas-dia"; caja.className = "mas-dueno"; $("mas-filas").before(caja); ultimoMas = ""; }
    if (document.activeElement && document.activeElement.id === "hoy-nota-txt") return;   // está escribiendo la nota: no se le cierra el teclado
    ponerBorrador(hoy());
    const pid = pidHoy(), puntos = (C.state.puntos || []).filter(x => x.proyecto === pid), hechos = puntos.filter(x => x.hecho).length, n = C.tareasDeHoy(pid).length;
    const fila = (k, ico, t, d) => `<button type="button" class="row-link mas-dia-fila" data-dia="${k}"><span class="mas-ico">${svg(ico, 24)}</span><span class="row-txt"><span class="mas-t">${t}</span>${d ? `<span class="mas-d">${d}</span>` : ""}</span>${FLECHA}</button>`;
    const en = pid ? ` · <span data-no-i18n>${esc(nom(pid))}</span>` : "";
    const html = `<h2 class="zona-titulo mas-dueno-titulo">Del día</h2><div class="card card-white mas-filas">
        ${fila("tareas", S.lista, "Tareas de hoy", `<span>${n === 1 ? "1 tarea" : n + " tareas"}</span>${en}`)}
        ${pid ? fila("panel", S.panel, "Panel del proyecto", `<span>${hechos} de ${puntos.length} hechos</span>${en}`) : ""}
        ${fila("reportes", S.reloj, "Mis reportes", "<span>Mis horas, y corregir un reporte</span>")}</div>
      <div class="card card-volt hoy-card hoy-regla"><div class="hoy-regla-etq">Regla del día</div><p class="hoy-regla-txt">${esc(C.reglaDelDia())}</p></div>
      <div class="card card-white hoy-card hoy-nota"><h2 class="label-cu hoy-titulo"><label for="hoy-nota-txt">Nota para Edgar</label></h2>
        <textarea id="hoy-nota-txt" rows="2" maxlength="500" placeholder="Ej.: faltó un breaker de 20 A"></textarea>
        <div class="hoy-nota-pie"><button type="button" class="btn sm btn-navy" id="hoy-nota-enviar" data-dia="nota">Enviar</button></div></div>`;
    if (html !== ultimoMas || !caja.firstChild) { caja.innerHTML = html; ultimoMas = html; }
    $("hoy-nota-txt").value = notaBorrador;
  }
  async function mandarNota(boton) {
    const t = $("hoy-nota-txt"), texto = t ? t.value.trim() : "";
    if (!texto) { if (t) t.focus(); return; }
    boton.disabled = true;
    try {
      await C.DB.enviarMensaje(texto, C.EDGAR_ID);
      notaBorrador = ""; if ($("hoy-nota-txt")) $("hoy-nota-txt").value = "";
      C.avisar("Enviado a Edgar ✓");
    } catch (err) { C.avisar("No se pudo enviar: " + err.message, true); }
    finally { boton.disabled = false; }
  }

  window.MXP_DIA = {
    conectar: ctx => { C = ctx; },
    enInicio, repintar, atras, alSalir, enMas, rechazado, entrada, propia, sonAparte, esDelDia, hayQuePreguntar, fotoDe,
    // El aviso de la tarde trae el trabajo de la cita: se queda escogido si la persona no había escogido otro hoy
    desdeAviso: pid => {
      C.irHome();
      if (pid && obraDe(pid) && B && !B.pid && pidHoy() !== pid) { B.pid = pid; guarda(); C.repintarHoy(); }
    },
    // Al tocar «Salir» se borran los borradores de esa persona que ya salieron. Los que tienen algo sin mandar se quedan (nadie más los ve:
    // van con su nombre), y si la sesión se venció sola, todos
    sueltas: () => elegidas.filter(f => !f.guardada).length,
    salir: aMano => {
      if (!C) return;
      if (aMano && C.usuario) {
        for (const f of misBorradores()) { const b = leerBorrador(f); if (b && (quedaAlgo(b) || esperaSenal(b))) continue; if (b && b.mat.foto && !enCola(b.mat.k)) soltarFotoMaterial(b.mat); try { localStorage.removeItem(llaveDe(f)); } catch { /* nada */ } }
      }
      alSalir();
      elegidas.forEach(f => URL.revokeObjectURL(f.url)); elegidas = []; etiqueta = ""; hayEtiqueta = null;
      B = null; escrito = ""; entro.clear(); leidas.clear(); notaBorrador = ""; busca = ""; ultimoHoy = ultimoPaso = ultimoMas = ultimaLista = "";
      if ($("vista-home")) $("vista-home").classList.remove("con-dia");
      if (panel()) panel().innerHTML = "";
      const m = $("mas-dia"); if (m) m.remove();
    }
  };
})();
