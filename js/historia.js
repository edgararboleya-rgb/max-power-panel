// ============================================================
// Max Power — La historia de cada papel y cada correo (O-H14)
// En la ficha de la obra, pestaña Archivos, debajo de «Documentos»: por cada contrato o change
// order que se le enseñó al cliente, la línea de tiempo (se armó, se publicó, quién lo abrió, aceptó
// firmar por vía electrónica, firmó, firmó Edgar, le llegó la copia) y, aparte, los correos que
// salieron de esa obra (qué, a quién, cuándo).
//
// SOLO EL DUEÑO. La caja ni se pinta para el equipo, y la base tampoco le da las filas (los
// candados de `documentos` y `correos` son solo-dueño, mirados en vivo el 9-dic).
// SOLO LEE: aquí no hay ni una escritura. Se pide al abrir la caja, no al cargar la app.
//
// De dónde sale cada dato (todo de columnas que ya existen):
//   documentos: visto_el, consentimiento_el, firmado_el, firma2_el, contrafirma_el, aprobado_el,
//               copia_enviada_el, firma_ip, firma_dispositivo, firmado_en_de, codigo_verificacion
//               (visto_el solo lo pone quien puede firmar; contrafirma_el igual a firmado_el = la firma
//               de Edgar se puso sola, portal v40)
//   propuestas: armado_el (la ÚLTIMA vez que se armó el contrato en la app: al rearmarlo se pisa) y, si es
//               una orden de cambio con opciones (alcance_decisiones.co), cuál eligió el cliente y cuándo
//   correos:    tipo, para, asunto, enviado_el
//   documento_visitas: quien (cliente o contratista) y cuando: QUIÉN abrió cada papel y cuántas veces
//               (la misma libreta que usa la caja «Documentos»). Solo la lee el dueño.
//   fn_historia_pasos(obra): cuándo se publicó y cuándo se le pidió la firma. Esa función nace con
//               PEGAR-PANTALLAS-NUEVAS.sql (etapa6/semana4/app-325). Si todavía no está puesta, la app sigue andando y en
//               ese paso dice «la fecha no quedó apuntada».
//
// Arriba va la cuenta pura (sin pantalla; la prueba pruebas/historia-papeles.mjs) y abajo la
// pantalla, que trae sus dos idiomas dentro: su caja va marcada data-no-i18n para que el
// traductor de js/i18n.js no la toque. Las horas, siempre de Florida.
// ============================================================
(function (raiz) {
  "use strict";

  const ZONA = "America/New_York";
  const MESES = {
    es: ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"],
    en: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
  };
  const tx = (en, es, ing) => (en ? ing : es);

  // ---------- Fechas (siempre hora de Florida) ----------
  // «8 dic 2026 · 1:00 PM» / «Dec 8, 2026 · 1:00 PM». Una fecha sola (AAAA-MM-DD) sale sin hora.
  function fechaFL(v, en) {
    const s = String(v || "").trim();
    if (!s) return "";
    const M = MESES[en ? "en" : "es"];
    const soloDia = s.match(/^(\d{4})-(\d{2})-(\d{2})$/);
    if (soloDia) {
      const d = Number(soloDia[3]), m = M[Number(soloDia[2]) - 1] || "";
      return en ? `${m} ${d}, ${soloDia[1]}` : `${d} ${m} ${soloDia[1]}`;
    }
    const t = new Date(s);
    if (isNaN(t.getTime())) return "";
    const p = {};
    for (const x of new Intl.DateTimeFormat("en-US", { timeZone: ZONA, year: "numeric", month: "numeric", day: "numeric",
      hour: "numeric", minute: "2-digit", hour12: true }).formatToParts(t)) p[x.type] = x.value;
    const m = M[Number(p.month) - 1] || "";
    const hora = `${p.hour}:${p.minute} ${p.dayPeriod}`;
    return (en ? `${m} ${p.day}, ${p.year}` : `${p.day} ${m} ${p.year}`) + " · " + hora;
  }
  const hoyFL = () => new Intl.DateTimeFormat("en-CA", { timeZone: ZONA, year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date());
  const ms = v => { const t = v ? Date.parse(String(v)) : NaN; return isNaN(t) ? 0 : t; };

  // El aparato con que firmó, en corto: «iPhone · Safari» en vez de la ristra entera del navegador
  function aparatoCorto(ua) {
    const s = String(ua || "");
    if (!s) return "";
    const equipo = /iPhone/.test(s) ? "iPhone" : /iPad/.test(s) ? "iPad" : /Android/.test(s) ? "Android"
      : /Macintosh|Mac OS X/.test(s) ? "Mac" : /Windows/.test(s) ? "Windows" : /Linux/.test(s) ? "Linux" : "";
    const nav = /EdgA?\//.test(s) ? "Edge" : /CriOS|Chrome\//.test(s) ? "Chrome" : /FxiOS|Firefox\//.test(s) ? "Firefox"
      : /Safari\//.test(s) ? "Safari" : "";
    const corto = [equipo, nav].filter(Boolean).join(" · ");
    return corto || s.slice(0, 40);
  }

  // ---------- Los correos ----------
  const TIPOS_CORREO = {
    invitar_portal: ["Invitación al portal del cliente", "Client portal invitation"],
    copia_firmada: ["Copia firmada del contrato", "Signed copy of the contract"],
    avisar_firma: ["Aviso de que hay un papel por firmar", "Notice: a document is ready to sign"],
    avisar_gc_contrato: ["Aviso al contratista: hay un papel para firmar", "Notice to the contractor: a document to sign"],
    avisar_gc_inspeccion: ["Aviso al contratista: pasó la inspección", "Notice to the contractor: inspection passed"],
    avisar_gc_factura: ["Aviso al contratista: hay una factura nueva", "Notice to the contractor: a new invoice"],
    avisar_gc_coi: ["Aviso al contratista: licencia y seguro al día", "Notice to the contractor: updated license and insurance"],
    invitar_gc: ["Invitación al portal del contratista", "Contractor portal invitation"],
    probar: ["Correo de prueba", "Test email"]
  };
  function tipoCorreo(tipo, en) {
    const t = TIPOS_CORREO[String(tipo || "")];
    if (t) return t[en ? 1 : 0];
    return String(tipo || "").replace(/_/g, " ") || tx(en, "Correo", "Email");
  }

  // ---------- La cuenta pura ----------
  // ¿Este papel tiene algo que contar? (se le enseñó al cliente, se le pidió algo o tiene alguna fecha)
  const FECHAS_DOC = ["visto_el", "consentimiento_el", "firmado_el", "firma2_el", "contrafirma_el", "aprobado_el", "copia_enviada_el"];
  function tieneHistoria(d, pasosDoc) {
    if (!d) return false;
    if (d.portal || d.pide_firma || d.pide_aprobacion) return true;
    if (FECHAS_DOC.some(k => d[k])) return true;
    if (pasosDoc && pasosDoc.length) return true;
    return false;
  }

  // Reemplazado: hay una versión nueva, el cliente no lo ve y nadie lo firmó ni lo aprobó (la misma regla de la caja «Documentos»).
  // Los de antes de esa marca se conocen porque otro papel dice que lo reemplaza (reemplaza_a)
  const esViejo = (d, op) => !!((d.estado === "reemplazado" || (op && op.hayNueva)) && !d.portal && !(op && op.luzVerde) && !d.firmado_el && !d.aprobado_el);
  const MINUTO = 60000;

  // La línea de tiempo de UN papel. Cada paso: { k, txt, cuando (ISO o ""), estado, nota }
  //   estado: "hecho" (tiene fecha) · "sin-fecha" (pasó, pero la fecha no quedó apuntada) · "falta"
  //           · "sin-constancia" (la base no tiene apuntado que pasara: NO se da por hecho, el texto lo dice)
  function pasosDe(d, extra) {
    const en = !!(extra && extra.en);
    const pasosDoc = (extra && extra.pasos) || [];
    const luzVerde = !!(extra && extra.luzVerde);
    const viejo = esViejo(d, extra);
    const visitas = ((extra && extra.visitas) || []).filter(v => v && v.cuando).slice().sort((a, b) => ms(a.cuando) - ms(b.cuando));
    const L = [];
    const pon = (k, txt, cuando, estado, nota) => L.push({ k, txt, cuando: cuando || "", estado: cuando ? "hecho" : estado, nota: nota || "" });
    const cliente = !!(d.visto_el || d.consentimiento_el || d.firmado_el || d.aprobado_el || visitas.length);

    // Armarlo otra vez pisa la fecha: si es de DESPUÉS de haberlo publicado, abierto o firmado, no es la de este papel y se calla
    const pub = pasosDoc.filter(x => x.paso === "publicado").map(x => x.cuando).sort()[0] || "";
    const primeraFecha = Math.min(...[pub, d.visto_el, d.consentimiento_el, d.firmado_el, d.contrafirma_el, d.aprobado_el, visitas[0] && visitas[0].cuando].map(ms).filter(Boolean));
    const armadoEl = extra && extra.armadoEl && ms(extra.armadoEl) <= primeraFecha + 10 * MINUTO ? extra.armadoEl : "";
    if (armadoEl) pon("armado", tx(en, "Se armó en la app", "Built in the app"), armadoEl, "falta");

    // Publicado: la fecha sale de fn_historia_pasos (la primera vez que se le enseñó)
    // Si lo primero apuntado es que se ocultó, es que ya se le había enseñado antes de que hubiera libreta
    const ocultos = pasosDoc.filter(x => x.paso === "oculto").map(x => x.cuando).sort();
    const oculto = ocultos[ocultos.length - 1] || "", yaEstaba = !!ocultos.length && (!pub || ms(ocultos[0]) < ms(pub));
    const notaOculto = !d.portal && oculto ? tx(en, "Se le ocultó el " + fechaFL(oculto, en), "Hidden again on " + fechaFL(oculto, en)) : "";
    if (pub) pon("publicado", yaEstaba ? tx(en, "Se volvió a publicar en el portal", "Published on the portal again") : tx(en, "Se publicó en el portal", "Published on the portal"),
      pub, "hecho", notaOculto);
    else if (d.portal) pon("publicado", tx(en, "Está en el portal del cliente", "It is on the client portal"), "", "sin-fecha",
      tx(en, "La fecha en que se publicó no quedó apuntada", "The publishing date was not recorded"));
    else if (cliente || yaEstaba) pon("publicado", tx(en, "Se le enseñó al cliente (ya no lo tiene a la vista)", "It was shown to the client (no longer visible to them)"), "", "sin-fecha",
      notaOculto || tx(en, "La fecha en que se publicó no quedó apuntada", "The publishing date was not recorded"));
    else if (luzVerde) pon("publicado", tx(en, "El cliente lo ve por la luz verde de la obra", "The client sees it through the job's green light"), "", "sin-fecha", "");
    else pon("publicado", tx(en, "Todavía no se le enseña al cliente", "Not shown to the client yet"), "", "falta", "");

    // Pedirle la firma: desde que lo VE y la pide a la vez (la base enciende «pide firma» sola al crear un contrato, aunque siga oculto)
    const enOrden = pasosDoc.slice().sort((a, b) => ms(a.cuando) - ms(b.cuando));
    let ve = luzVerde || yaEstaba || (!pub && !!d.portal), pide = (enOrden.find(x => /firma$/.test(x.paso)) || {}).paso === "quita_firma", pidio = "";
    for (const x of enOrden) {
      if (x.paso === "publicado") ve = true; else if (x.paso === "oculto") ve = luzVerde;
      else pide = x.paso === "pide_firma";
      if (ve && pide && !pidio) pidio = x.cuando;
    }
    const quitada = pasosDoc.filter(x => x.paso === "quita_firma").map(x => x.cuando).sort().pop() || "";
    if (pidio) pon("pide_firma", tx(en, "Se le pidió la firma", "Signature requested"), pidio, "hecho",
      !d.pide_firma && quitada ? tx(en, "Se dejó de pedir el " + fechaFL(quitada, en), "No longer requested since " + fechaFL(quitada, en)) : "");

    // Lo abrió: QUIÉN (cliente o contratista) sale de las visitas apuntadas (documento_visitas). Sin visitas
    // apuntadas no se dice quién. Y si no hay ni fecha ni visita, NO se da por hecho que lo abrió.
    // La libreta empezó el 30-sep: si «visto_el» es de antes de la primera visita apuntada, quién fue el primero no se sabe.
    // Y si el contratista (que no firma) lo abrió antes que el cliente, la primera vez es la de él.
    const desde = L.length;
    const nombreDe = q => q === "contratista" ? tx(en, "el contratista", "the contractor") : q === "cliente" ? tx(en, "el cliente", "the client") : "";
    const primera = visitas[0] || null, ultima = visitas[visitas.length - 1] || null;
    const visitaPrimero = !!primera && (!d.visto_el || ms(primera.cuando) <= ms(d.visto_el) + 5 * MINUTO);
    const vistoEl = visitaPrimero && (!d.visto_el || ms(primera.cuando) < ms(d.visto_el) - 5 * MINUTO) ? primera.cuando : d.visto_el || "";
    if (vistoEl) {
      const quien = visitaPrimero ? nombreDe(primera.quien) : "";
      const txtVisto = quien ? tx(en, "Lo abrió " + quien + " (la primera vez)", "Opened by " + quien + " (first time)")
        : tx(en, "Lo abrieron (no quedó apuntado quién)", "It was opened (who opened it was not recorded)");
      let notaVisto = "";
      if (visitas.length > 1 || (primera && !visitaPrimero)) {
        const nCli = visitas.filter(v => v.quien === "cliente").length, nGc = visitas.filter(v => v.quien === "contratista").length;
        const veces = n => tx(en, n + (n === 1 ? " vez" : " veces"), n + (n === 1 ? " time" : " times"));
        const cuenta = nCli && nGc
          ? tx(en, "El cliente " + veces(nCli) + " · el contratista " + veces(nGc), "The client " + veces(nCli) + " · the contractor " + veces(nGc))
          : !visitaPrimero && (nCli || nGc)
          ? tx(en, "Después, " + nombreDe(primera.quien) + " " + veces(visitas.length), "Later, " + nombreDe(primera.quien) + " " + veces(visitas.length))
          : tx(en, "Abierto " + veces(visitas.length), "Opened " + veces(visitas.length));
        notaVisto = cuenta + tx(en, " · la última, el ", " · last on ") + fechaFL(ultima.cuando, en);
      }
      pon("visto", txtVisto, vistoEl, "hecho", notaVisto);
    } else if (d.consentimiento_el || d.firmado_el || d.aprobado_el) {
      pon("visto", tx(en, "No quedó apuntado cuándo lo abrió", "When it was opened was not recorded"), "", "sin-constancia", "");
    } else {
      pon("visto", tx(en, "Abrirlo (el cliente o el contratista)", "Opening it (the client or the contractor)"), "", "falta", "");
    }

    const deFirma = !!(d.pide_firma || d.firmado_el || d.consentimiento_el || d.contrafirma_el || d.firma2_el || d.copia_enviada_el);
    if (deFirma) {
      // Aceptar la vía electrónica pesa si un día hay una disputa: firmado y sin esa fecha NO se da por hecho
      if (d.consentimiento_el || !d.firmado_el)
        pon("consentimiento", d.consentimiento_el ? tx(en, "Aceptó firmar por vía electrónica", "Agreed to sign electronically")
          : tx(en, "Aceptar la firma por vía electrónica", "Agreeing to sign electronically"), d.consentimiento_el,
          "falta", d.consentimiento_el && d.consentimiento_ip ? "IP " + d.consentimiento_ip : "");
      else pon("consentimiento", tx(en, "No hay constancia de que aceptara la vía electrónica (papel de antes de que eso se guardara)",
        "No record that they agreed to sign electronically (document from before that was recorded)"), "", "sin-constancia", "");
      // Una orden de cambio con opciones: el cliente elige una y firma solo esa (portal v41). Hasta que firma, la puede cambiar
      const co = extra && extra.opcion;
      if (co && (co.elegida || !d.firmado_el)) pon("opcion", !co.elegida ? tx(en, "Elegir una de las opciones", "Choosing one of the options")
        : !co.letra ? tx(en, "Eligió una de las opciones", "Chose one of the options")
        : tx(en, "Eligió la opción ", "Chose option ") + co.letra + (co.titulo ? ": " + co.titulo : ""), co.cuando, co.elegida ? "sin-fecha" : "falta",
        co.elegida && !d.firmado_el ? tx(en, "La puede cambiar hasta que firme", "They can change it until they sign") : "");
      // Lo que hace el cliente antes de firmar va por su hora de verdad: el portal pide aceptar la vía electrónica ANTES de abrir
      // el papel, y la opción se puede elegir en cualquier momento. Lo que no consta, delante; lo que falta, detrás
      const turno = x => x.cuando ? ms(x.cuando) : x.estado === "falta" ? Infinity : 0;
      const antes = L.splice(desde).map((x, i) => ({ x, i })).sort((a, b) => (turno(a.x) === turno(b.x) ? a.i - b.i : turno(a.x) - turno(b.x)));
      L.push(...antes.map(o => o.x));
      const quien = String(d.firma_nombre || "").trim();
      const det = [];
      if (d.firmado_el) {
        if (d.firma_ip) det.push("IP " + d.firma_ip);
        const ap = aparatoCorto(d.firma_dispositivo); if (ap) det.push(ap);
        if (d.firmado_en_de === "edgar") det.push(tx(en, "firmó en el teléfono de Edgar", "signed on Edgar's phone"));
      }
      pon("firmado", d.firmado_el ? tx(en, "Firmó ", "Signed by ") + (quien || tx(en, "el cliente", "the client")) : tx(en, "Firma del cliente", "Client's signature"),
        d.firmado_el, "falta", det.join(" · "));
      if (d.firma2_el || d.firma2_nombre) pon("firma2", tx(en, "Segunda firma: ", "Second signature: ") + (String(d.firma2_nombre || "").trim() || "—"),
        d.firma2_el, d.firmado_el ? "sin-fecha" : "falta", "");
      pon("contrafirma", d.contrafirma_el ? tx(en, "Firmó ", "Signed by ") + (String(d.contrafirma_nombre || "").trim() || "Edgar Arboleya") + " (Max Power)"
        : tx(en, "Firma de Edgar (Max Power)", "Edgar's signature (Max Power)"), d.contrafirma_el, "falta",
        // Desde el portal v40 la pone el sistema en el mismo momento en que firma el cliente: no es algo que Edgar tenga pendiente
        !d.contrafirma_el && !d.firmado_el ? tx(en, "Se pone sola cuando firme el cliente", "It goes on by itself when the client signs")
          : d.contrafirma_el && d.firmado_el && ms(d.contrafirma_el) === ms(d.firmado_el) ? tx(en, "Se puso sola al firmar el cliente", "It went on by itself when the client signed") : "");
      pon("copia", tx(en, "Se le mandó la copia firmada", "Signed copy sent"), d.copia_enviada_el, "falta", "");
    }
    if (d.pide_aprobacion || d.aprobado_el) pon("aprobado", tx(en, "Lo aprobó el cliente", "Approved by the client"), d.aprobado_el, "falta", "");
    if (d.aprobado_el) {
      // Con fecha va en su sitio, no al final: delante de lo primero que pasó después (se aprueba y luego se firma) y, si no hay
      // nada después, detrás de lo último que ya pasó y delante de lo que falta
      const x = L.pop();
      let i = L.findIndex(y => ms(y.cuando) > ms(x.cuando));
      if (i < 0) for (i = L.length; i > 0 && L[i - 1].estado === "falta";) i--;
      L.splice(i, 0, x);
    }
    // A un papel reemplazado ya no le falta nada: se cuenta solo lo que pasó
    return viejo ? L.filter(x => x.estado !== "falta") : L;
  }

  // En una frase, cómo va el papel. tono: ok | espera | aviso | gris
  function resumenDe(d, extra) {
    const en = !!(extra && extra.en);
    const hoy = (extra && extra.hoy) || hoyFL();
    const visible = !!(d.portal || (extra && extra.luzVerde));
    // Quién lo ha abierto. «visto_el» solo lo pone quien puede firmar: con visitas del contratista y sin él, al que firma le falta
    const quienes = new Set(((extra && extra.visitas) || []).map(v => v && v.quien));
    const abierto = !!(d.visto_el || quienes.has("cliente") || (extra && extra.abierto && !quienes.has("contratista")));
    const soloGc = !abierto && quienes.has("contratista");
    if (esViejo(d, extra)) return { txt: tx(en, "Reemplazado por una versión nueva", "Replaced by a newer version"), tono: "gris" };
    if (d.firmado_el && d.contrafirma_el) return { txt: tx(en, "Firmado por los dos", "Signed by both"), tono: "ok" };
    if (d.firmado_el) return { txt: tx(en, "Firmó el cliente · falta la firma de Edgar", "Client signed · Edgar's signature missing"), tono: "aviso" };
    if (d.aprobado_el) return { txt: tx(en, "Aprobado por el cliente", "Approved by the client"), tono: "ok" };
    if (d.pide_firma && d.valida_hasta && String(d.valida_hasta).slice(0, 10) < hoy)
      return { txt: tx(en, "Venció el " + fechaFL(String(d.valida_hasta).slice(0, 10), en) + " sin firmar", "Expired on " + fechaFL(String(d.valida_hasta).slice(0, 10), en) + " unsigned"), tono: "aviso" };
    if (d.contrafirma_el) return { txt: tx(en, "Firmó Edgar · falta el cliente", "Edgar signed · client's signature missing")
      + (abierto ? tx(en, " (ya lo abrieron)", " (already opened)") : soloGc ? tx(en, " (solo lo abrió el contratista)", " (only the contractor has opened it)")
        : tx(en, " (no lo han abierto)", " (not opened yet)")), tono: "espera" };
    if (d.pide_firma && !visible) return { txt: tx(en, "Pide firma, pero el cliente no lo ve", "Asks for a signature, but the client can't see it"), tono: "aviso" };
    if (d.pide_firma) return abierto ? { txt: tx(en, "Lo abrió y no ha firmado", "Opened, not signed yet"), tono: "espera" }
      : soloGc ? { txt: tx(en, "Lo abrió el contratista · el cliente todavía no", "Opened by the contractor · not by the client yet"), tono: "espera" }
      : { txt: tx(en, "No lo ha abierto", "Not opened yet"), tono: "espera" };
    if (d.pide_aprobacion) return { txt: tx(en, "Esperando que lo apruebe", "Waiting for approval"), tono: "espera" };
    if (visible) return quienes.has("cliente") ? { txt: tx(en, "El cliente ya lo abrió", "The client has opened it"), tono: "ok" }
      : quienes.has("contratista") ? { txt: tx(en, "El contratista ya lo abrió", "The contractor has opened it"), tono: "ok" }
      : abierto ? { txt: tx(en, "Ya lo abrieron", "It has been opened"), tono: "ok" }
      : { txt: tx(en, "El cliente lo ve · no lo ha abierto", "Visible to the client · not opened"), tono: "espera" };
    return { txt: tx(en, "Oculto al cliente", "Hidden from the client"), tono: "gris" };
  }

  // La opción de una orden de cambio (alcance_decisiones.co): { elegida, cuando, letra, titulo }, o null si la propuesta no es una
  // orden de cambio con opciones. La letra, como la enseña el portal: la suya o, si no tiene, el lugar que ocupa
  function opcionDe(prop, opciones) {
    if (!prop || !prop.co || typeof prop.co !== "object" || Array.isArray(prop.co)) return null;
    if (prop.opcion_elegida_id == null) return { elegida: false, cuando: "", letra: "", titulo: "" };
    const suyas = (opciones || []).filter(o => o && !o.es_addon && Number(o.propuesta_id) === Number(prop.id));
    const i = suyas.findIndex(o => Number(o.id) === Number(prop.opcion_elegida_id));
    return { elegida: true, cuando: prop.elegida_el || "", letra: i < 0 ? "" : String(suyas[i].letra || "").trim() || String(i + 1), titulo: i < 0 ? "" : String(suyas[i].titulo || "").trim() };
  }

  // Todo junto: recibe las filas tal como vienen de la base y devuelve lo que se pinta.
  //   datos: { docs, correos, pasos, propuestas, opciones, visitas }   op: { en, luzVerde, hoy }
  function armar(datos, op) {
    const en = !!(op && op.en), luzVerde = !!(op && op.luzVerde), hoy = (op && op.hoy) || hoyFL();
    const docs = ((datos && datos.docs) || []).filter(d => d && (d.clase || "doc") === "doc");
    const pasosPor = {};
    for (const x of ((datos && datos.pasos) || [])) if (x && x.documento_id != null) (pasosPor[x.documento_id] = pasosPor[x.documento_id] || []).push(x);
    const visitasPor = {};
    for (const x of ((datos && datos.visitas) || [])) if (x && x.documento_id != null) (visitasPor[x.documento_id] = visitasPor[x.documento_id] || []).push(x);
    const propuestaPor = {};
    for (const x of ((datos && datos.propuestas) || [])) if (x && x.id != null) propuestaPor[x.id] = x;
    // El papel más nuevo de cada propuesta: la fecha de armarlo y la opción elegida son de ÉL, no de las versiones de antes
    const ultimoDe = {}, reemplazados = new Set();
    for (const d of docs) {
      if (d.propuesta_id != null) ultimoDe[d.propuesta_id] = Math.max(ultimoDe[d.propuesta_id] || 0, Number(d.id));
      if (d.reemplaza_a != null) reemplazados.add(String(d.reemplaza_a));
    }

    const papeles = [];
    let sinHistoria = 0, viejasSinFecha = 0;
    for (const d of docs) {
      const pd = pasosPor[d.id] || [], vd = visitasPor[d.id] || [];
      const hayNueva = reemplazados.has(String(d.id)), viejo = esViejo(d, { luzVerde, hayNueva });
      // Una versión reemplazada sin ninguna fecha apuntada no tiene nada que contar: se cuenta aparte
      if (viejo && !pd.length && !vd.length && !FECHAS_DOC.some(k => d[k])) { viejasSinFecha++; continue; }
      if (!tieneHistoria(d, pd) && !vd.length) { sinHistoria++; continue; }
      const prop = d.propuesta_id != null && ultimoDe[d.propuesta_id] === Number(d.id) ? propuestaPor[d.propuesta_id] : null;
      const extra = { en, luzVerde, hoy, hayNueva, pasos: pd, visitas: vd, abierto: !!(d.visto_el || vd.length),
        armadoEl: (prop && prop.armado_el) || "", opcion: opcionDe(prop, datos && datos.opciones) };
      const pasos = pasosDe(d, extra);
      const ultimo = Math.max(0, ...pasos.map(x => ms(x.cuando)));
      const notas = [];
      if (Number(d.version) > 1) notas.push(tx(en, "Versión " + Number(d.version), "Version " + Number(d.version)));
      if (d.pide_firma && !d.firmado_el && d.valida_hasta && String(d.valida_hasta).slice(0, 10) >= hoy)
        notas.push(tx(en, "Vale hasta el ", "Valid until ") + fechaFL(String(d.valida_hasta).slice(0, 10), en));
      if (d.firmado_el && d.codigo_verificacion) notas.push(tx(en, "Código de verificación: ", "Verification code: ") + d.codigo_verificacion);
      papeles.push({ id: d.id, titulo: String(d.titulo || "").trim() || tx(en, "Documento sin título", "Untitled document"),
        resumen: resumenDe(d, extra), pasos, notas, ultimo, viejo });
    }
    // Primero los que valen (lo último que se movió arriba); los reemplazados, al final
    papeles.sort((a, b) => (a.viejo - b.viejo) || (b.ultimo - a.ultimo) || (Number(b.id) - Number(a.id)));

    const correos = ((datos && datos.correos) || []).filter(Boolean).map(c => ({
      id: c.id, tipo: tipoCorreo(c.tipo, en), para: String(c.para || "").trim(), asunto: String(c.asunto || "").trim(), cuando: c.enviado_el || ""
    })).sort((a, b) => ms(b.cuando) - ms(a.cuando));

    return { papeles, correos, sinHistoria, viejasSinFecha, conFechaDePublicar: !!(datos && datos.hayPasos) };
  }

  // ---------- La pantalla ----------
  const esc = s => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const idiomaEN = () => { try { return raiz.localStorage && raiz.localStorage.getItem("mxp_idioma") === "en"; } catch (e) { return false; } };
  const ico = n => (raiz.MXP_ICONO ? raiz.MXP_ICONO(n) : "");

  const ESTILOS = `
.hist-sec { margin-top: .2rem; }
.hist-cuerpo { padding-top: .7rem; }
.hist-dato { display: block; font-size: var(--fs-small); font-weight: 600; color: var(--mp-ink-2); font-variant-numeric: tabular-nums; }
.hist-dato:empty { display: none; }
.hist-sub { font-size: var(--fs-label); font-weight: 800; color: var(--mp-ink); margin: .2rem 0 .45rem; display: flex; align-items: center; gap: .35rem; }
.hist-sub + .hist-nota { margin-top: -.25rem; }
.hist-nota { font-size: var(--fs-small); color: var(--mp-ink-3); line-height: 1.45; margin: 0 0 .55rem; }
.hist-papel { border: 1px solid var(--mp-line); border-radius: 12px; padding: .6rem .7rem .55rem; margin: 0 0 .6rem; background: var(--mp-card); }
.hist-papel.viejo { opacity: .75; }
.hist-tit { font-size: var(--fs-4); font-weight: 750; color: var(--mp-ink); line-height: 1.3; overflow-wrap: anywhere; }
.hist-res { display: inline-block; margin: .3rem 0 .15rem; padding: .12rem .55rem; border-radius: 999px; font-size: var(--fs-small); font-weight: 700; border: 1px solid var(--mp-line); color: var(--mp-ink-2); background: var(--mp-sky-1); }
.hist-res.ok { color: var(--mp-ok); background: var(--mp-ok-bg); border-color: var(--mp-ok-bd); }
.hist-res.aviso { color: var(--mp-warn-tx); background: var(--mp-warn-bg); border-color: var(--mp-warn-bd); }
.hist-linea { list-style: none; margin: .45rem 0 0; padding: 0; }
.hist-linea li { position: relative; padding: 0 0 .6rem 1.45rem; }
.hist-linea li:last-child { padding-bottom: .1rem; }
.hist-linea li::before { content: ""; position: absolute; left: .32rem; top: .32rem; width: .62rem; height: .62rem; border-radius: 50%; box-sizing: border-box; border: 2px solid var(--mp-line-2); background: var(--mp-card); z-index: 1; }
.hist-linea li::after { content: ""; position: absolute; left: .58rem; top: .9rem; bottom: -.3rem; width: 2px; background: var(--mp-line); }
.hist-linea li:last-child::after { display: none; }
.hist-linea li.hecho::before { background: var(--mp-ok-2); border-color: var(--mp-ok-2); }
.hist-linea li.sin-fecha::before { background: var(--mp-line-2); border-color: var(--mp-line-2); }
.hist-paso { display: block; font-size: var(--fs-3); font-weight: 650; color: var(--mp-ink); line-height: 1.35; overflow-wrap: anywhere; }
.hist-linea li.falta .hist-paso { color: var(--mp-ink-3); font-weight: 600; }
.hist-linea li.sin-constancia .hist-paso { color: var(--mp-ink-3); font-weight: 600; font-style: italic; }
.hist-linea li.sin-constancia::before { border-style: dashed; }
.hist-cuando { display: block; font-size: var(--fs-small); color: var(--mp-ink-2); font-variant-numeric: tabular-nums; line-height: 1.4; }
.hist-linea li.falta .hist-cuando { color: var(--mp-ink-3); }
.hist-det { display: block; font-size: var(--fs-small); color: var(--mp-ink-3); line-height: 1.4; overflow-wrap: anywhere; }
.hist-pie { font-size: var(--fs-small); color: var(--mp-ink-3); margin: .35rem 0 0; line-height: 1.45; overflow-wrap: anywhere; }
.hist-correos { list-style: none; margin: 0; padding: 0; }
.hist-correos li { padding: .5rem 0; border-top: 1px solid var(--mp-line); }
.hist-correos li:first-child { border-top: 0; padding-top: .1rem; }
.hist-c-tipo { display: block; font-size: var(--fs-3); font-weight: 700; color: var(--mp-ink); line-height: 1.35; }
.hist-c-para, .hist-c-asunto { display: block; font-size: var(--fs-small); color: var(--mp-ink-2); line-height: 1.4; overflow-wrap: anywhere; }
.hist-c-asunto { color: var(--mp-ink-3); }
.hist-error { font-size: var(--fs-3); color: var(--mp-danger-tx); margin: 0 0 .5rem; line-height: 1.45; }
.hist-otra { min-height: 44px; }
.hist-sep { border: 0; border-top: 1px solid var(--mp-line); margin: .8rem 0 .7rem; }
`;
  let estilosPuestos = false;
  function ponerEstilos() {
    if (estilosPuestos || !raiz.document) return;
    estilosPuestos = true;
    const st = raiz.document.createElement("style");
    st.id = "hist-estilos";
    st.textContent = ESTILOS;
    raiz.document.head.appendChild(st);
  }

  // Lo que se sabe de cada obra mientras la app está abierta: { estado, datos, error, luzVerde, pedido (cuándo se pidió), otra (pedirlo otra vez al acabar) }
  const memoria = new Map();
  const abiertas = new Set();
  const huellas = new Map();   // cómo estaban los papeles de cada obra la última vez que se pintó su ficha
  const conGC = new Set();     // las obras con contratista: la invitación a su portal se guarda sin obra (es para todas las suyas) y aquí no sale
  let dueno = false;        // lo dice js/app.js cada vez que pinta la ficha
  let sinFuncion = false;   // fn_historia_pasos todavía no está puesta en la base: no se vuelve a pedir en esta sesión

  function cuerpoHTML(pid) {
    const en = idiomaEN();
    const m = memoria.get(pid);
    if (!m || (m.estado === "cargando" && !m.datos)) return `<p class="hist-nota" role="status">${esc(tx(en, "Buscando la historia…", "Looking up the history…"))}</p>`;
    if (m.estado === "error" && !m.datos) return `<p class="hist-error" role="alert">${esc(tx(en, "No se pudo traer la historia: ", "Couldn't load the history: ") + (m.error || ""))}</p>
      <button type="button" class="accion secundaria hist-otra" data-hist-otra="${esc(pid)}">${esc(tx(en, "Intentar otra vez", "Try again"))}</button>`;
    const h = armar(m.datos, { en, luzVerde: m.luzVerde }), gc = conGC.has(pid);
    const paso = x => {
      const cuando = x.cuando ? fechaFL(x.cuando, en)
        : x.estado === "falta" ? tx(en, "Falta", "Pending")
        : x.estado === "sin-constancia" ? ""
        : (x.nota ? "" : tx(en, "La fecha no quedó apuntada", "The date was not recorded"));
      const nota = x.nota && x.nota !== cuando ? x.nota : "";
      return `<li class="${x.estado}" data-paso="${x.k}"><span class="hist-paso">${esc(x.txt)}</span>${cuando ? `<span class="hist-cuando">${esc(cuando)}</span>` : ""}${nota ? `<span class="hist-det">${esc(nota)}</span>` : ""}</li>`;
    };
    const papel = p => `<div class="hist-papel${p.viejo ? " viejo" : ""}" data-doc="${esc(p.id)}">
      <div class="hist-tit">${esc(p.titulo)}</div>
      <span class="hist-res ${p.resumen.tono}">${esc(p.resumen.txt)}</span>
      <ol class="hist-linea">${p.pasos.map(paso).join("")}</ol>
      ${p.notas.length ? `<p class="hist-pie">${p.notas.map(esc).join(" · ")}</p>` : ""}
    </div>`;
    const correo = c => `<li><span class="hist-c-tipo">${esc(c.tipo)}</span>
      <span class="hist-cuando">${esc(fechaFL(c.cuando, en) || tx(en, "sin fecha", "no date"))}</span>
      ${c.para ? `<span class="hist-c-para">${esc(tx(en, "Para: ", "To: ") + c.para)}</span>` : ""}
      ${c.asunto ? `<span class="hist-c-asunto">${esc(c.asunto)}</span>` : ""}</li>`;
    const nMas = h.sinHistoria;
    const otros = !nMas ? "" : `<p class="hist-nota" data-hist-otros>${esc(m.luzVerde
      ? (nMas === 1 ? tx(en, "Hay 1 papel más que el cliente ve por la luz verde de la obra y no tiene fechas apuntadas.", "1 more document is visible to the client through the job's green light and has no dates recorded.")
        : tx(en, `Hay ${nMas} papeles más que el cliente ve por la luz verde de la obra y no tienen fechas apuntadas.`, `${nMas} more documents are visible to the client through the job's green light and have no dates recorded.`))
      : (nMas === 1 ? tx(en, "Hay 1 papel más de esta obra que el cliente no ve y no tiene fechas apuntadas.", "1 more document on this job isn't visible to the client and has no dates recorded.")
        : tx(en, `Hay ${nMas} papeles más de esta obra que el cliente no ve y no tienen fechas apuntadas.`, `${nMas} more documents on this job aren't visible to the client and have no dates recorded.`)))}</p>`;
    const nViejas = h.viejasSinFecha;
    const viejas = !nViejas ? "" : `<p class="hist-nota" data-hist-viejas>${esc(nViejas === 1 ? tx(en, "Hay 1 versión reemplazada sin fechas apuntadas.", "1 replaced version has no dates recorded.")
      : tx(en, `Hay ${nViejas} versiones reemplazadas sin fechas apuntadas.`, `${nViejas} replaced versions have no dates recorded.`))}</p>`;
    return `
      ${m.estado === "error" ? `<p class="hist-error" role="alert">${esc(tx(en, "No se pudo refrescar (se ve lo de antes): ", "Couldn't refresh (showing the earlier data): ") + (m.error || ""))}</p>` : ""}
      <div class="hist-sub">${ico("pluma")}<span>${esc(tx(en, "Contratos y papeles", "Contracts and documents"))}</span></div>
      ${h.papeles.length ? h.papeles.map(papel).join("") : `<p class="hist-nota">${esc(tx(en, "En esta obra no hay ningún papel que el cliente vea ni que tenga fechas apuntadas.", "No document on this job is visible to the client or has dates recorded."))}</p>`}
      ${otros}${viejas}
      <hr class="hist-sep">
      <div class="hist-sub">${ico("correo")}<span>${esc(tx(en, "Correos que salieron de esta obra", "Emails sent from this job"))}</span></div>
      ${h.correos.length ? `<ul class="hist-correos">${h.correos.map(correo).join("")}</ul>`
        : `<p class="hist-nota">${esc(gc ? tx(en, "La app no tiene apuntado ningún correo de esta obra.", "The app has no email on record for this job.")
          : tx(en, "De esta obra no ha salido ningún correo desde la app.", "No email has gone out from the app for this job."))}</p>`}
      <p class="hist-pie">${esc(tx(en, "Horas de Florida. Aquí salen los correos que manda la app; los que mandas desde tu Gmail no.", "Florida time. Only the emails the app sends appear here; the ones you send from your Gmail don't.")
        + (gc ? tx(en, " La invitación al portal del contratista tampoco: es para todas sus obras.", " Neither does the contractor portal invitation: it covers all of their jobs.") : ""))}</p>`;
  }
  function datoHTML(pid) {
    const en = idiomaEN();
    const m = memoria.get(pid);
    if (!m || !m.datos) return "";
    const h = armar(m.datos, { en, luzVerde: m.luzVerde });
    const a = h.papeles.length, b = h.correos.length;
    return esc(tx(en, `${a} ${a === 1 ? "papel" : "papeles"} · ${b} ${b === 1 ? "correo" : "correos"}`,
      `${a} ${a === 1 ? "document" : "documents"} · ${b} ${b === 1 ? "email" : "emails"}`));
  }

  // Lo que js/app.js mete en la pestaña Archivos. Para el equipo: nada (cadena vacía).
  // Con la caja abierta se vuelve a pedir si algún papel cambió (se enseñó, se ocultó, se firmó…), si se acaba de entrar en la ficha
  // o si lo que hay tiene más de un minuto: lo que hace el cliente en su portal (aceptar, elegir la opción) no cambia la caja «Documentos»
  const pasada = m => !m || Date.now() - m.pedido > MINUTO;
  const huellaDe = p => JSON.stringify((p.docs || []).map(d => [d.id, d.estado, d.portal, d.pideFirma, d.pideAprobacion, d.vistoEl, d.firmadoEl, d.contrafirmaEl, d.aprobadoEl, d.validaHasta]));
  function html(p, esDueno) {
    dueno = !!esDueno;
    if (!dueno || !p || !p.id) return "";
    ponerEstilos();
    const en = idiomaEN();
    const pid = String(p.id);
    const m = memoria.get(pid);
    if (m) m.luzVerde = !!p.portalCompleto;
    if (p.contratistaId) conGC.add(pid); else conGC.delete(pid);
    const abierta = abiertas.has(pid);
    const huella = huellaDe(p), cambio = huellas.has(pid) && huellas.get(pid) !== huella;
    huellas.set(pid, huella);
    if (abierta && (cambio || pasada(m))) setTimeout(() => cargar(pid, !!p.portalCompleto), 0);
    return `<div class="detalle-seccion hist-sec" data-no-i18n>
      <details class="chk-det ficha-plegable hist-caja" data-historia="${esc(pid)}" data-luz="${p.portalCompleto ? 1 : 0}"${abierta ? " open" : ""}>
        <summary><span class="pl-tit"><span>${esc(tx(en, "Historia de papeles y correos", "History of documents and emails"))}</span><span class="hist-dato">${datoHTML(pid)}</span></span></summary>
        <div class="pl-cuerpo hist-cuerpo">${abierta ? cuerpoHTML(pid) : ""}</div>
      </details>
    </div>`;
  }

  function repintar(pid) {
    if (!raiz.document) return;
    for (const caja of raiz.document.querySelectorAll("details[data-historia]")) {
      if (caja.dataset.historia !== pid) continue;
      const cuerpo = caja.querySelector(".hist-cuerpo"), dato = caja.querySelector(".hist-dato");
      if (cuerpo && caja.open) cuerpo.innerHTML = cuerpoHTML(pid);
      if (dato) dato.innerHTML = datoHTML(pid);
    }
  }

  // El error, en cristiano. js/db.js ya traduce los de la base que conoce (y deja el original en err.crudo); si el
  // mensaje llega sin traducir (igual que el crudo) o es del navegador (sin señal), aquí se dice llano y sin jerga.
  function mensajeLlano(e) {
    const en = idiomaEN();
    const msg = String((e && e.message) || "");
    const sinTraducir = !msg || (e && e.crudo && msg === e.crudo) || (e && !("crudo" in e) && !("status" in e));
    if (!sinTraducir) return msg;
    if (e && e.status) return tx(en, "la base no contestó bien. Vuelve a intentarlo en un momento.", "the database didn't answer properly. Try again in a moment.");
    return tx(en, "no hay señal o la base no contestó. Vuelve a intentarlo cuando haya señal.", "no signal, or the database didn't answer. Try again when you have signal.");
  }

  // Trae lo de UNA obra. Cinco lecturas (seis si hay una opción elegida), ninguna escritura.
  async function cargar(pid, luzVerde) {
    if (!dueno) return;
    const DB = raiz.MXP_DB;
    if (!DB || !DB._leer) return;
    const previo = memoria.get(pid);
    // Si se pide a media carga (salió un correo, cambió un papel) no se pierde: lo que viene de camino ya es viejo, y se pide otra vez al acabar
    if (previo && previo.estado === "cargando") { previo.otra = true; previo.luzVerde = !!luzVerde; return; }
    const m = { estado: "cargando", datos: previo ? previo.datos : null, error: "", luzVerde: !!luzVerde, pedido: Date.now() };
    memoria.set(pid, m);
    repintar(pid);
    const q = encodeURIComponent(pid);
    const COLS = "id,clase,titulo,estado,portal,pide_firma,pide_aprobacion,aprobado_el,firmado_el,firma_nombre,firma_ip,firma_dispositivo,"
      + "firmado_en_de,firma2_nombre,firma2_el,visto_el,consentimiento_el,consentimiento_ip,contrafirma_nombre,contrafirma_el,"
      + "copia_enviada_el,codigo_verificacion,valida_hasta,version,reemplaza_a,propuesta_id";
    try {
      const [docs, correos, propuestas, pasos, visitas] = await Promise.all([
        DB._leer(`documentos?select=${COLS}&proyecto_id=eq.${q}&clase=eq.doc&order=id`),
        DB._leer(`correos?select=id,tipo,para,asunto,enviado_el&proyecto_id=eq.${q}&order=enviado_el.desc`),
        // Lo de abajo es de adorno: si falla, la historia sale igual, sin esa fecha
        DB._leer(`propuestas?select=id,armado_el,opcion_elegida_id,elegida_el,co:alcance_decisiones->co&proyecto_id=eq.${q}`).catch(() => []),
        // Solo si la función no está puesta (PGRST202) se deja de pedir; un corte de señal no la da por perdida
        sinFuncion || !DB._rpc ? Promise.resolve(null)
          : DB._rpc("fn_historia_pasos", { p_proyecto: pid }).catch(e => { if (e && (e.codigo === "PGRST202" || e.status === 404)) sinFuncion = true; return null; }),
        // Quién abrió cada papel y cuándo (cliente o contratista). También de adorno: sin ella no se dice quién
        DB._leer(`documento_visitas?select=documento_id,quien,cuando&proyecto_id=eq.${q}&order=cuando`).catch(() => [])
      ]);
      // El nombre de la opción elegida, solo si hay una orden de cambio con opciones y ya eligió. También de adorno
      const elegidas = (Array.isArray(propuestas) ? propuestas : []).filter(x => x && x.co && x.opcion_elegida_id != null).map(x => Number(x.id));
      const opciones = !elegidas.length ? [] : await DB._leer(`propuesta_opciones?select=id,propuesta_id,letra,titulo,es_addon&propuesta_id=in.(${elegidas.join(",")})&order=orden`).catch(() => []);
      m.datos = { opciones: Array.isArray(opciones) ? opciones : [], docs: Array.isArray(docs) ? docs : [], correos: Array.isArray(correos) ? correos : [],
        propuestas: Array.isArray(propuestas) ? propuestas : [], pasos: Array.isArray(pasos) ? pasos : [], hayPasos: Array.isArray(pasos),
        visitas: Array.isArray(visitas) ? visitas : [] };
      m.estado = "listo";
    } catch (e) {
      m.estado = "error";
      m.error = mensajeLlano(e);
    }
    repintar(pid);
    if (m.otra) cargar(pid, m.luzVerde);
  }

  const cajasAbiertas = () => [...raiz.document.querySelectorAll("details[data-historia]")].filter(c => c.open);
  // Lo que avisa js/app.js: se entra en la ficha de una obra (lo que quedó en su caja abierta ya no vale: al pintarla se pide), o se
  // vuelve a su pestaña Archivos sin que la ficha se pinte otra vez
  function alEntrar(pid) { const m = memoria.get(String(pid)); if (m) m.pedido = 0; }
  function alVer(pid) {
    for (const caja of cajasAbiertas()) if (caja.dataset.historia === String(pid) && pasada(memoria.get(String(pid)))) cargar(caja.dataset.historia, caja.dataset.luz === "1");
  }

  // Abrir la caja = pedir la historia (cada vez que se abre se refresca; mientras, se ve lo de antes)
  if (raiz.document && raiz.document.addEventListener) {
    raiz.document.addEventListener("toggle", ev => {
      const caja = ev.target;
      if (!caja || !caja.matches || !caja.matches("details[data-historia]")) return;
      const pid = caja.dataset.historia;
      if (caja.open) {
        const yaEstaba = abiertas.has(pid);
        abiertas.add(pid);
        const cuerpo = caja.querySelector(".hist-cuerpo");
        if (cuerpo && !cuerpo.innerHTML.trim()) cuerpo.innerHTML = cuerpoHTML(pid);
        if (!yaEstaba || !memoria.get(pid)) cargar(pid, caja.dataset.luz === "1");
      } else abiertas.delete(pid);
    }, true);
    raiz.document.addEventListener("click", ev => {
      const b = ev.target && ev.target.closest ? ev.target.closest("[data-hist-otra]") : null;
      if (!b) return;
      const caja = b.closest("details[data-historia]");
      cargar(b.dataset.histOtra, !!(caja && caja.dataset.luz === "1"));
    });
  }

  // Salió un correo desde la app (js/db.js lo avisa): las cajas que estén abiertas se refrescan, para que se vea
  if (raiz.addEventListener && raiz.document && raiz.document.querySelectorAll) raiz.addEventListener("mxp:correo", () => {
    for (const caja of cajasAbiertas()) cargar(caja.dataset.historia, caja.dataset.luz === "1");
  });

  const API = { html, alEntrar, alVer, armar, pasosDe, resumenDe, tieneHistoria, fechaFL, aparatoCorto, tipoCorreo,
    _olvidar: () => { memoria.clear(); abiertas.clear(); huellas.clear(); conGC.clear(); sinFuncion = false; } };
  raiz.MXP_HISTORIA = API;
  if (typeof module !== "undefined" && module.exports) module.exports = API;
})(typeof window !== "undefined" ? window : globalThis);
