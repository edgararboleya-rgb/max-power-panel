// ============================================================
// Max Power — Conexión a la base de datos (Supabase)
// Habla con la nube usando fetch puro: autenticación (GoTrue)
// y datos (PostgREST). Sin librerías externas.
// ============================================================

(function () {
  "use strict";

  const SB = window.MAXPOWER_SUPABASE;

  // ---------- Sesión ----------
  function sesionGuardada() {
    try { return JSON.parse(localStorage.getItem("mxp_sesion")) || null; }
    catch { return null; }
  }
  function guardarSesion(s) {
    // (O-F21) Si el navegador tiene bloqueado guardar datos (o está lleno), la sesión vive en memoria mientras la app
    // esté abierta: antes el error salía después de que la base ya había dicho que sí, y no se podía entrar.
    try {
      if (s) localStorage.setItem("mxp_sesion", JSON.stringify(s));
      else localStorage.removeItem("mxp_sesion");
    } catch { /* sin almacén: al recargar habrá que entrar otra vez */ }
  }

  let sesion = sesionGuardada();
  let temporizadorRefresco = null;
  // 14-oct (hallazgo 11): la última plantilla del contrato que se bajó fue la de respaldo (v3.12), porque la nueva no estaba
  // (17-oct: la nueva es la v3.14)
  let plantillaDeRespaldo = false;

  function programarRefresco() {
    if (temporizadorRefresco) clearTimeout(temporizadorRefresco);
    if (!sesion || !sesion.expires_in) return;
    // Refrescar 2 minutos antes de que caduque el token. Con expires_at (la
    // hora exacta en que caduca) sirve también para una sesión que llegó de
    // otra pestaña, que ya lleva un rato corriendo.
    const ms = sesion.expires_at
      ? Math.max(30000, sesion.expires_at * 1000 - Date.now() - 120000)
      : Math.max(30, (sesion.expires_in - 120)) * 1000;
    temporizadorRefresco = setTimeout(() => { refrescar().catch(() => {}); }, ms);
  }

  // DOS PESTAÑAS (P121, 24-sep): cada pestaña refrescaba con su propia copia
  // del refresh_token; la segunda usaba uno que la primera ya había gastado y
  // Supabase cerraba la sesión entera. Ahora, cuando una pestaña refresca, las
  // demás toman la sesión nueva al vuelo en vez de refrescar ellas.
  window.addEventListener("storage", e => {
    if (e.key !== "mxp_sesion") return;
    const g = sesionGuardada();
    if (g && g.access_token) { sesion = g; programarRefresco(); }
  });

  async function autenticar(cuerpo, tipo) {
    const r = await fetch(`${SB.url}/auth/v1/token?grant_type=${tipo}`, {
      method: "POST",
      headers: { "Content-Type": "application/json", apikey: SB.key },
      body: JSON.stringify(cuerpo)
    });
    const data = await r.json().catch(() => ({}));
    if (!r.ok) {
      const msg = data.error_description || data.msg || data.message || "Error de autenticación";
      // Se lleva el código HTTP pegado al error: 400/401 es "la contraseña o
      // el token no sirven" (hay que volver a entrar); 500, 502 o 503 es
      // "el servidor está caído" y NO se puede borrar la sesión por eso —
      // en la obra deja al equipo fuera sin poder reportar.
      const e = new Error(msg);
      e.status = r.status;
      e.sesion = true;   // 335: falló la sesión, no lo que se estaba mandando: las colas no lo tiran
      e.muerta = r.status === 400 || r.status === 401;   // 335: y no se va a arreglar con señal: hay que volver a entrar
      throw e;
    }
    sesion = data;
    guardarSesion(sesion);
    programarRefresco();
    return sesion;
  }

  async function entrar(email, clave) {
    return autenticar({ email, password: clave }, "password");
  }

  let refrescoEnVuelo = null; // 20 lecturas a la vez = UN solo refresco
  function refrescar() {
    if (!refrescoEnVuelo) {
      const hacer = async () => {
        // Dentro del candado: si otra pestaña ya refrescó mientras esperábamos,
        // se usa su sesión y no se gasta un refresh_token viejo.
        const g = sesionGuardada();
        if (g && g.access_token && sesion && g.refresh_token !== sesion.refresh_token) {
          sesion = g; programarRefresco(); return sesion;
        }
        if (!sesion || !sesion.refresh_token) throw new Error("Sin sesión");
        return autenticar({ refresh_token: sesion.refresh_token }, "refresh_token");
      };
      const conCandado = (navigator.locks && navigator.locks.request)
        ? navigator.locks.request("mxp-refresco", hacer)
        : hacer();
      refrescoEnVuelo = conCandado.finally(() => { refrescoEnVuelo = null; });
    }
    return refrescoEnVuelo;
  }
  // 335: con el teléfono guardado más de una hora el reloj del refresco no corre. Antes de mandar lo que esperaba señal, la sesión se
  // renueva si ya caducó o está a punto
  const sesionViva = () => sesion && sesion.expires_at && sesion.expires_at * 1000 - Date.now() < 60000 ? refrescar() : Promise.resolve(sesion);

  function salir() {
    crudo = null;
    sesion = null;
    guardarSesion(null);
    if (temporizadorRefresco) clearTimeout(temporizadorRefresco);
  }

  function uid() {
    return sesion && sesion.user ? sesion.user.id : null;
  }

  // ---------- El código del teléfono (segundo factor, TOTP) ----------
  // Supabase Auth: enrolar un factor, retarlo y verificarlo con los 6 dígitos.
  // Verificado, la sesión pasa a «aal2» (el token lo dice) y la base, con
  // docs/conta/s1-mfa.sql puesto, exige aal2 a quien tiene factor verificado:
  // si la sesión entró solo con la contraseña, cada petición contesta 403 con
  // el código MFA y la app pide los 6 dígitos (app.js, pedirCodigoMFA).
  function cargaJWT(token) {
    try {
      const b = String(token || "").split(".")[1].replace(/-/g, "+").replace(/_/g, "/");
      return JSON.parse(atob(b.padEnd(Math.ceil(b.length / 4) * 4, "=")));
    } catch { return {}; }
  }
  const nivelSesion = () => sesion ? (cargaJWT(sesion.access_token).aal || "aal1") : null;
  const factoresDe = u => (u && Array.isArray(u.factors) ? u.factors : []);
  const factorVerificado = () => factoresDe(sesion && sesion.user).find(f => f.status === "verified" && (!f.factor_type || f.factor_type === "totp")) || null;
  // ¿La cuenta tiene el código activado y esta sesión todavía no lo pasó?
  const mfaPendiente = () => !!(sesion && factorVerificado() && nivelSesion() !== "aal2");
  async function auth(ruta, metodo, cuerpo) {
    if (!sesion) throw new Error("Sin sesión");
    const r = await fetch(`${SB.url}/auth/v1/${ruta}`, {
      method: metodo || "GET",
      headers: { apikey: SB.key, Authorization: `Bearer ${sesion.access_token}`, "Content-Type": "application/json" },
      body: cuerpo ? JSON.stringify(cuerpo) : undefined
    });
    const data = await r.json().catch(() => ({}));
    if (!r.ok) {
      const e = new Error(data.error_description || data.msg || data.message || data.error || `Error ${r.status}`);
      e.status = r.status;
      e.codigo = data.error_code || data.code || null;
      throw e;
    }
    return data;
  }
  const mfa = {
    nivel: nivelSesion,
    pendiente: mfaPendiente,
    factorVerificado,
    // Los factores de la cuenta, frescos de Supabase (la sesión guardada se actualiza con ellos)
    factores: async () => {
      const u = await auth("user");
      if (sesion && u && u.id) { sesion.user = u; guardarSesion(sesion); }
      return factoresDe(u);
    },
    // Empezar a activar: devuelve el QR (imagen), la clave para escribirla a mano y el id del factor
    enrolar: async nombre => {
      const f = await auth("factors", "POST", { factor_type: "totp", friendly_name: nombre || "Teléfono", issuer: "Max Power Panel" });
      return { id: f.id, qr: f.totp && f.totp.qr_code, secreto: f.totp && f.totp.secret, uri: f.totp && f.totp.uri };
    },
    // Retar y verificar con los 6 dígitos: la sesión pasa a aal2 y se guarda
    verificar: async (factorId, codigo) => {
      const reto = await auth(`factors/${factorId}/challenge`, "POST", {});
      const s = await auth(`factors/${factorId}/verify`, "POST", { challenge_id: reto.id, code: String(codigo || "").replace(/\s+/g, "") });
      if (!s || !s.access_token) throw new Error("Supabase no devolvió la sesión verificada.");
      if (!s.user) s.user = sesion.user;
      sesion = s;
      guardarSesion(sesion);
      programarRefresco();
      try { await mfa.factores(); } catch { /* la sesión ya es aal2 */ }
      return sesion;
    },
    // Quitar un factor (uno verificado solo se quita con la sesión ya en aal2)
    quitar: async factorId => {
      await auth(`factors/${factorId}`, "DELETE");
      try { await mfa.factores(); } catch { /* nada */ }
      return true;
    }
  };

  // El change order de las horas se escribe siempre igual: «co#1», «CO-1»,
  // «co 1» y «CO # 1» son «CO #1» (P93, 24-sep). Si no, al agrupar por CO
  // salían dos distintos. Lo que no parece un número de CO se deja tal cual.
  function conCO(fila) {
    if (!fila || typeof fila.co !== "string") return fila;
    const m = /^\s*c\.?\s*o\.?\s*[#\-\s]*\s*(\d+)\s*$/i.exec(fila.co);
    return m ? { ...fila, co: "CO #" + Number(m[1]) } : fila;
  }

  // ---------- Traducir los errores de la base a español de taller ----------
  // Postgres contesta con códigos y frases en inglés que no le dicen nada a
  // nadie ("violates check constraint estimados_modo_check"). Aquí se
  // convierten en una frase que dice QUÉ pasó y QUÉ hay que hacer.
  function enCristiano(data, crudo) {
    const cod = String((data && data.code) || "");
    const txt = String(crudo || "");
    const falta = "A la base todavía le falta el último SQL. Pégalo en Supabase " +
                  "(SQL Editor → pegar → Run) y vuelve a intentarlo.";

    // La contabilidad (24-sep) contesta con su propio código (MX001…MX008) y
    // una frase en español que ya dice qué pasó y cómo se arregla: va tal cual.
    if (/^MX\d/i.test(cod)) return crudo;
    // Sus candados también usan 42501 (permiso) y 22023 (dato inválido) con
    // frase en español. Esa se enseña tal cual; la de Postgres (en inglés) no.
    const ingles = /\b(permission denied|row-level security|violates|invalid input|does not exist|null value|duplicate key|constraint|function)\b/i;
    if ((cod === "42501" || cod === "22023" || cod === "P0001") && txt && !ingles.test(txt)) return crudo;

    // Falta una columna o una tabla que la app ya usa = SQL sin pegar
    // (PGRST202 = la función SQL que se llama todavía no está puesta)
    if (cod === "42703" || cod === "42P01" || cod === "PGRST202" || cod === "PGRST204" || cod === "PGRST205") return falta;

    // Un candado de la base rechazó el valor
    if (cod === "23514") {
      if (/modo/i.test(txt)) {
        return "El modo Rápido todavía no está dado de alta en la base. " + falta;
      }
      if (/horas_horas_check/i.test(txt)) return "Un reporte de horas va de más de 0 hasta 16 horas.";
      if (/facturas_retencion/i.test(txt)) return "La retención no puede ser negativa ni llevar más de dos decimales.";
      return "La base no aceptó uno de los datos porque se sale de lo permitido. " + falta;
    }
    if (cod === "23505") return "Eso ya estaba guardado; no se apuntó dos veces.";
    if (cod === "23503") return "Eso apunta a algo que ya no existe (un proyecto o un hito borrado).";
    if (cod === "23502") return "Falta un dato obligatorio para poder guardar.";
    if (cod === "42501") return "Tu usuario no tiene permiso para hacer eso.";
    if (cod === "22P02" || cod === "22003") return "Uno de los números no es válido.";
    if (cod === "PGRST301" || cod === "PGRST303") return "Se venció la sesión. Vuelve a entrar.";
    return crudo;
  }

  // ---------- Datos (PostgREST) ----------
  async function api(ruta, opciones = {}, reintento = true) {
    const r = await fetch(`${SB.url}/rest/v1/${ruta}`, {
      method: opciones.metodo || "GET",
      headers: {
        apikey: SB.key,
        Authorization: `Bearer ${sesion ? sesion.access_token : SB.key}`,
        "Content-Type": "application/json",
        Prefer: opciones.metodo && opciones.metodo !== "GET"
          ? "return=representation" : "count=none",
        ...(opciones.headers || {})
      },
      body: opciones.cuerpo ? JSON.stringify(opciones.cuerpo) : undefined
    });
    if (r.status === 401 && reintento && sesion) {
      // Token caducado: refrescar una vez y repetir
      await refrescar();
      return api(ruta, opciones, false);
    }
    if (!r.ok) {
      const data = await r.json().catch(() => ({}));
      const crudo = data.message || data.hint || `Error ${r.status} en ${ruta}`;
      // El error se traduce AQUÍ, en un solo sitio, para que ninguna pantalla
      // de la app le enseñe jerga de base de datos a nadie. El texto original
      // queda en e.crudo y en la consola, por si hay que mirarlo.
      const e = new Error(enCristiano(data, crudo));
      e.status = r.status;
      e.codigo = data.code || null;
      e.crudo = crudo;
      if (typeof console !== "undefined") console.warn("[base]", data.code || r.status, crudo, "·", ruta);
      // s1-mfa.sql: la cuenta tiene el código del teléfono y esta sesión no lo pasó: la app lo pide
      if (data.code === "MFA") { e.mfa = true; try { window.dispatchEvent(new CustomEvent("mxp:mfa")); } catch { /* nada */ } }
      throw e;
    }
    if (r.status === 204) return null;
    // Safari se atraganta con respuestas vacías (201 sin cuerpo): parsear con cuidado
    const texto = await r.text();
    return texto ? JSON.parse(texto) : null;
  }

  // La base entrega máximo 1,000 filas por petición: leer() pagina hasta traerlo todo
  const leer = async ruta => {
    const todo = [];
    for (let desde = 0; ; desde += 1000) {
      const pagina = await api(ruta, { headers: { Range: `${desde}-${desde + 999}` } });
      if (!Array.isArray(pagina)) return pagina;
      todo.push(...pagina);
      if (pagina.length < 1000) return todo;
    }
  };
  const insertar = (tabla, fila) => api(tabla, { metodo: "POST", cuerpo: fila });
  // 28-nov (O-F11): crear sin pedir la fila de vuelta (pendientes, citas y puntos del checklist; ver crearPendiente)
  const insertarSinRespuesta = (tabla, fila) => api(tabla, { metodo: "POST", cuerpo: fila, headers: { Prefer: "return=minimal" } });
  const actualizar = (ruta, cambios) => api(ruta, { metodo: "PATCH", cuerpo: cambios });
  // v252: si la base todavía no tiene la columna pricing_basis (el SQL está pendiente), se guarda igual sin ella
  const COLUMNAS_NUEVAS = ["pricing_basis"];
  async function sinColumnaNueva(hacer, datos) {
    try { return await hacer(datos); }
    catch (e) {
      const txt = String((e && e.crudo) || "");
      const nueva = COLUMNAS_NUEVAS.find(k => datos && Object.prototype.hasOwnProperty.call(datos, k) && txt.includes(k));
      const faltaColumna = e && (e.codigo === "PGRST204" || e.codigo === "42703" || /column/i.test(txt));
      if (!nueva || !faltaColumna) throw e;
      const resto = Object.assign({}, datos); delete resto[nueva];
      return hacer(resto);
    }
  }

  // ---------- Fotos (Supabase Storage, almacén privado) ----------
  // carpeta opcional: "recibos" guarda la foto en recibos/<proyecto>/...
  async function subirFoto(proyectoId, blob, tipo, carpeta, reintento = true) {
    // La extensión sigue al tipo: los videos cortos suben como .mp4/.mov/.webm
    const ext = /mp4/i.test(tipo || "") ? "mp4" : /quicktime|\bmov\b/i.test(tipo || "") ? "mov" : /webm/i.test(tipo || "") ? "webm" : "jpg";
    const ruta = `${carpeta ? carpeta + "/" : ""}${proyectoId}/${Date.now()}-${Math.random().toString(36).slice(2, 8)}.${ext}`;
    const r = await fetch(`${SB.url}/storage/v1/object/fotos/${ruta}`, {
      method: "POST",
      headers: {
        apikey: SB.key,
        Authorization: `Bearer ${sesion ? sesion.access_token : SB.key}`,
        "Content-Type": tipo || "image/jpeg"
      },
      body: blob
    });
    if (r.status === 401 && reintento && sesion) {
      // Token caducado a media subida: refrescar y volver a intentar
      await refrescar();
      return subirFoto(proyectoId, blob, tipo, carpeta, false);
    }
    if (!r.ok) {
      const data = await r.json().catch(() => ({}));
      // 335: el almacén dice «sesión caducada» con un 400 (o un 403), no con un 401: se renueva y se repite una vez
      const caduco = (r.status === 400 || r.status === 403) && /jwt|\bexp\b|token|unauthorized/i.test(`${data.message || ""} ${data.error || ""}`);
      if (caduco && reintento && sesion) { await refrescar(); return subirFoto(proyectoId, blob, tipo, carpeta, false); }
      const e = new Error(data.message || `No se pudo subir la foto (${r.status})`);
      e.status = r.status; if (caduco) e.sesion = true;
      throw e;
    }
    return ruta;
  }

  // Sube un PDF al almacén de la app (documentos del portal, sin Drive)
  // prefijo: "docs" = contratos/SOW/CO (solo dueño) · "docs-equipo" = planos/RFIs
  async function subirDocumento(proyectoId, blob, prefijo, reintento = true) {
    const ruta = `${prefijo}/${proyectoId}/${Date.now()}-${Math.random().toString(36).slice(2, 8)}.pdf`;
    const r = await fetch(`${SB.url}/storage/v1/object/fotos/${ruta}`, {
      method: "POST",
      headers: {
        apikey: SB.key,
        Authorization: `Bearer ${sesion ? sesion.access_token : SB.key}`,
        "Content-Type": "application/pdf"
      },
      body: blob
    });
    if (r.status === 401 && reintento && sesion) {
      await refrescar();
      return subirDocumento(proyectoId, blob, prefijo, false);
    }
    if (!r.ok) {
      const data = await r.json().catch(() => ({}));
      throw new Error(data.message || `No se pudo subir el documento (${r.status})`);
    }
    return ruta;
  }

  // P184: la miniatura de una foto va al lado de la grande, con el mismo nombre
  // y «-mini» antes de la extensión. La galería la pide primero y solo baja la
  // grande al abrirla. Las fotos viejas no tienen miniatura: sale la grande.
  const rutaMini = ruta => String(ruta || "").replace(/\.(jpe?g|png|webp)$/i, "-mini.jpg");
  async function subirMiniatura(ruta, blob, reintento = true) {
    const destino = rutaMini(ruta);
    if (destino === ruta) return null;
    const r = await fetch(`${SB.url}/storage/v1/object/fotos/${destino}`, {
      method: "POST",
      headers: { apikey: SB.key, Authorization: `Bearer ${sesion ? sesion.access_token : SB.key}`, "Content-Type": "image/jpeg" },
      body: blob
    });
    if (r.status === 401 && reintento && sesion) { await refrescar(); return subirMiniatura(ruta, blob, false); }
    if (!r.ok) throw new Error(`No se pudo subir la miniatura (${r.status})`);
    return destino;
  }

  // Convierte las rutas guardadas en enlaces temporales (1 hora)
  async function firmarFotos(rutas, reintento = true) {
    if (!rutas || !rutas.length) return {};
    const r = await fetch(`${SB.url}/storage/v1/object/sign/fotos`, {
      method: "POST",
      headers: {
        apikey: SB.key,
        Authorization: `Bearer ${sesion ? sesion.access_token : SB.key}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({ expiresIn: 3600, paths: rutas })
    });
    if (r.status === 401 && reintento && sesion) {
      await refrescar();
      return firmarFotos(rutas, false);
    }
    // Antes devolvía {} en silencio: las fotos salían en blanco sin explicación.
    // Ahora lanza, y quien lo llama decide qué avisar.
    if (!r.ok) throw new Error("No se pudieron cargar las imágenes (" + r.status + ")");
    const lista = await r.json().catch(() => []);
    const mapa = {};
    for (const item of lista) {
      const firma = item.signedURL || item.signedUrl;
      if (item.path && firma) mapa[item.path] = `${SB.url}/storage/v1${firma}`;
    }
    // Fallo PARCIAL: el servidor contestó bien pero no firmó todo. Antes esas
    // fotos salían como marcos vacíos y nadie sabía si faltaban o si era la
    // señal. Se deja apuntado cuántas faltaron para poder avisarlo.
    const faltan = rutas.filter(x => !mapa[x]).length;
    if (faltan) Object.defineProperty(mapa, "__faltan", { value: faltan, enumerable: false });
    return mapa;
  }

  // ---------- Carga completa según el rol ----------
  // ---------- Las fuentes de la carga (P186) ----------
  // Cada fuente: [nombre, consulta, suave]. «suave» = si falla, sigue con [] (la
  // tabla puede no existir o el equipo no tiene permiso). El orden es el de la
  // lista de variables de más abajo: no se cambia uno sin el otro.
  const FUENTES = [
    ["perfiles", "perfiles?select=*", false],
    // El dueño lee la tabla completa; al equipo la base le devuelve vacío
    // y usa la vista sin montos (misma regla que materiales y alcances)
    ["proyectos", "proyectos?select=*&order=nombre", true],
    ["proyectos_equipo", "proyectos_equipo?select=*&order=nombre", true],
    ["finanzas_proyecto", "finanzas_proyecto?select=*", true],
    ["alcances", "alcances?select=*&order=orden", true],
    ["alcances_equipo", "alcances_equipo?select=*&order=orden", true],
    ["hitos", "hitos?select=*&order=orden", true],
    ["facturas", "facturas?select=*&order=fecha", true],
    ["horas", "horas?select=*&order=fecha", false],
    ["eventos", "eventos?select=*&order=fecha", false],
    ["pendientes", "pendientes?select=*&order=fecha", false],
    ["documentos", "documentos?select=*", true],
    // Estas tablas pueden no existir todavía: la app sigue andando
    ["fotos", "fotos?select=*&order=creado", true],
    ["inspecciones", "inspecciones?select=*&order=fecha", true],
    ["materiales", "materiales?select=*&order=creado", true],
    ["materiales_equipo", "materiales_equipo?select=*&order=creado", true],
    ["costos_equipo", "costos_equipo?select=*", true],
    ["trabajos_externos", "trabajos_externos?select=*&order=fecha", true],
    ["gestiones", "gestiones?select=*&order=creado", true],
    ["recibos", "recibos?select=*&order=creado", true],
    ["recibos_equipo", "recibos_equipo?select=*&order=creado", true],
    ["alcance_puntos", "alcance_puntos?select=*&order=orden", true],
    ["externos_equipo", "externos_equipo?select=*&order=nombre", true],
    ["decisiones_cliente", "decisiones_cliente?select=*&order=creado", true],
    // Llaves del portal: solo el dueño recibe filas (RLS)
    ["portal_llaves", "portal_llaves?select=*", true],
    // Visitas del portal (solo el dueño recibe filas)
    ["portal_visitas", "portal_visitas?select=proyecto_id,cuando&order=cuando.desc&limit=300", true],
    // Documentos de la empresa (licencia y seguros) — todos los ven
    ["documentos_empresa", "documentos_empresa?select=*&order=orden,id", true],
    // Solo títulos de documentos (para elegir el CO en el reporte de horas)
    ["documentos_equipo", "documentos_equipo?select=proyecto_id,titulo", true],
    // Permisos por jurisdicción (todos leen; el dueño edita)
    ["jurisdicciones", "jurisdicciones?select=*&order=condado", true],
    // Contratistas (GC): solo el dueño recibe filas (RLS)
    ["contratistas", "contratistas?select=*&order=nombre", true],
    // Las llaves de los contratistas viven aparte (nunca van al respaldo)
    ["contratista_llaves", "contratista_llaves?select=*", true],
    // v159: cada vez que alguien abre un documento desde el portal (solo el dueño recibe filas)
    ["documento_visitas", "documento_visitas?select=documento_id,quien,cuando&order=cuando.desc&limit=1000", true],
    // P09 (25-sep): solo la vigencia de cada propuesta, para avisar cuando vence o
    // lleva días sin respuesta (el equipo no recibe filas: la lista queda vacía)
    ["propuestas_vigencia", "propuestas?select=id,proyecto_id,estado,valida_hasta,armado_el,creado&order=creado.desc", true],
    // v280 (pliego §13 E4): el reparto de las horas estimadas por fase (son horas, no dinero: todos lo leen); el
    // reparto por tarea de cada reporte (hasta la parte B de etapa6/CREW-REPORTE.sql la base no se lo deja leer a
    // la app: da error y se queda vacío, sin romper nada); y qué estimado está enlazado a cada obra (solo el id y la
    // obra: sus renglones, SIN precio, se bajan después y solo para las obras vivas)
    ["horas_estimadas_fase", "horas_estimadas_fase?select=proyecto_id,fase,horas", true],
    ["horas_tareas", "horas_tareas?select=id,horas_id,codigo,estimado_item_id,horas,cantidad_hecha,nota", true],
    ["estimados_obra", "estimados?select=id,proyecto_id&proyecto_id=not.is.null&order=id.desc", true],
    // 31-oct (la pestaña «Costos» de cada obra): la casilla «conciliada», la fase elegida y la nota de cada línea de costo
    // (vista de etapa6/COSTOS-OBRA.sql parte A; solo un dueño recibe filas), y las líneas del libro contable cargadas a una
    // obra en Material (5100), Subcontratos (5200) y Equipo (5300), con su asiento al lado. SOLO LECTURA: la app nunca escribe
    // en asientos ni en asiento_lineas (el candado de la base solo deja leerlas al dueño; al equipo le falla y queda vacía).
    ["v_costos_revision", "v_costos_revision?select=*", true],
    ["costos_libro", "asiento_lineas?select=asiento_id,orden,cuenta,monto,proyecto_id,fase,co,memo,asientos(numero,fecha_contable,descripcion,tipo,camino,reversa_a,origen_tabla,origen_id)&proyecto_id=not.is.null&cuenta=in.(5100,5200,5300)", true],
    // 28-nov (O-F11): la copia limpia de las citas para el equipo (vista de etapa6/DINERO-EQUIPO.sql parte A2: solo las generales
    // y las suyas, sin las frases de dinero). Mientras la vista no exista da error y queda vacía: el equipo sigue con la tabla.
    // Se lee por el nombre (crudo.eventos_equipo), NO por la lista de variables de abajo (esa acaba en propuestas_vigencia).
    ["eventos_equipo", "eventos_equipo?select=*&order=fecha", true],
    // 324 (O-F22): las alertas que el dueño calló (clave y hasta qué día), para que el inicio las respete como el resumen de la
    // mañana. Solo se LEE, y solo un dueño recibe filas. Va al final y se lee por el nombre (crudo.alertas_silencio).
    ["alertas_silencio", "alertas_silencio?select=clave,hasta&order=clave", true],
    // 22-dic (O-F24): qué contestó cada propuesta mandada o firmada a «¿El precio ya lleva el 2.99 % de tarjeta?», y si es una
    // orden de cambio. Va APARTE de propuestas_vigencia a propósito: si esta consulta falla se queda vacía ella sola y los avisos
    // de vencimiento siguen saliendo. Solo el dueño recibe filas. Se lee por el nombre (crudo.propuestas_tarjeta), como la de arriba.
    ["propuestas_tarjeta", "propuestas?select=id,proyecto_id,estado,tarjeta:alcance_decisiones->tarjeta_en_precio,co:alcance_decisiones->co&estado=in.(firmada,enviada)", true]
  ];
  // ── O-F24 [puro]
  // ¿El precio ya lleva el 2.99 % de tarjeta? Por obra: { base, co: { 1: …, 3: … } } = lo que dicen las propuestas del contrato y, por su
  // número, las de cada orden de cambio (alcance_decisiones.co = un objeto, la misma regla que alcEsCO de app.js y que el portal). Cada
  // una por su lado: un CO recién mandado no contesta por el contrato ya firmado ni por un CO viejo de papel suelto, que no sale aquí.
  // En cada grupo mandan las firmadas; si no hay ninguna, las enviadas. Un CO sin número no contesta por nadie.
  // true = todas dicen Sí · false = todas dicen No · null = falta alguna respuesta o no están de acuerdo (y entonces no se dice nada).
  function tarjetaEnPrecioPorObra(props) {
    const obras = {};
    for (const x of props || []) {
      if (!x || !x.proyecto_id || (x.estado !== "firmada" && x.estado !== "enviada")) continue;
      const o = obras[x.proyecto_id] = obras[x.proyecto_id] || { base: [], co: {} };
      if (!x.co || typeof x.co !== "object" || Array.isArray(x.co)) { o.base.push(x); continue; }
      const n = /^\s*#?\s*0*([1-9]\d*)\s*$/.exec(String(x.co.numero ?? ""));
      if (n) (o.co[n[1]] = o.co[n[1]] || []).push(x);
    }
    const respuesta = lista => {
      const firmadas = lista.filter(x => x.estado === "firmada"), mandan = firmadas.length ? firmadas : lista;
      if (!mandan.length) return null;
      return mandan.every(x => x.tarjeta === true) ? true : mandan.every(x => x.tarjeta === false) ? false : null;
    };
    return Object.fromEntries(Object.entries(obras).map(([id, o]) => [id, { base: respuesta(o.base),
      co: Object.fromEntries(Object.entries(o.co).map(([n, lista]) => [n, respuesta(lista)])) }]));
  }
  // ── /O-F24 [puro]
  // ── O-D11 [puro]: los teléfonos y los correos son cosa del dueño. A veces vienen escritos DENTRO del cliente o de la «vía»
  // («Ana Pérez · tel 813-…», «homeowner: Luis Gil, (813) …», «Eddie (eddie@…), coordinador»): al equipo se le quita SOLO el
  // contacto, con su rótulo y sus paréntesis; los nombres se quedan. Se hace aquí, al armar la obra, para que tampoco quede en
  // la copia del teléfono ni lo encuentre la búsqueda. Lo que no lleva contacto sale letra por letra.
  function sinContactos(t) {
    const g = "\\-\\u2010-\\u2013", s = `[\\s./${g}]*`;   // los guiones (también los largos) y lo que separa las cifras
    const rotulo = "\\b(?:tel[eé]fonos?|tels?|ph|phone|cel(?:ular)?|cell|m[oó]vil|mobile|whats ?app|e-?mails?|correos?|contacto|contact|bill to)\\b[.:#]*";
    const correo = "[^\\s<>,;:()]+@[^\\s<>,;:()]+";
    // con su prefijo de área; de 7 cifras con guion; de otro país. Y su extensión
    const tel = `(?:(?:\\+?1${s})?(?:\\(\\d{3}\\)|\\d{3})${s}\\d{3}${s}\\d{4}|\\d{3}[.${g}]\\d{4}|\\+\\d[\\d\\s().${g}]{6,16}\\d)(?!\\d|[.${g}]\\d)(?:,?\\s*(?:ext\\b\\.?|x)\\s*\\d+)?`;
    // delante no puede venir otro número: «Permiso 2026-123-4567» o el ZIP «33709-4120» no son teléfonos
    const contacto = new RegExp(`(^|[^\\d.${g}]|[^\\d][.${g}])(?:${rotulo}\\s*)*(?:${correo}|${tel}|${rotulo}\\s*\\d{3}\\s?\\d{4}(?!\\d))(?:\\s*${rotulo}(?=\\s*$))?`, "gi");
    const limpio = x => {
      const y = x.replace(contacto, "$1 ");
      if (y === x) return x;
      const punta = /^(?:[ ,;:/|&·—–-]|(?:y|o|and|or) )+/, cola = /(?:[ ,;:/|&·—–-]| (?:y|o|and|or)(?= |$))+$/;   // lo que se queda suelto
      const recorta = z => z.replace(punta, "").replace(cola, "");
      return recorta(y.replace(/\bbill to\b:?/gi, " ").replace(/\s+/g, " ")                    // de cobros, nada al equipo
        .replace(/([(<])([^()<>]*)([)>])/g, (_, a, z, b) => recorta(z) ? a + recorta(z) + b : "")   // el paréntesis vacío se va
        .replace(/ +(?=[ ,;])/g, "").replace(/([,;/|])(?: ?[,;/|])+(?= |$)/g, "$1"));
    };
    const trozos = String(t || "").split(/(\s*[·—]\s+)/);   // trozo, separador, trozo… El que se queda en nada se va con su separador
    let todo = limpio(trozos[0]);
    for (let i = 2; i < trozos.length; i += 2) {
      const x = limpio(trozos[i]);
      if (x || !trozos[i]) todo += (todo ? trozos[i - 1] : "") + x;
    }
    return todo.trim();
  }
  // ── /O-D11 [puro]
  // v280 (pliego §13 E4): las 10 fases del reporte de horas (index.html, #form-horas) y las 20 partidas
  // (codigos_partida): las mismas listas que el cerebro (FASES y CODIGOS_PARTIDA)
  const FASES_REPORTE = ["Movilización", "Demolición", "Rough-in", "Underground", "Panel / Servicio",
    "Trim-out", "Low Voltage", "Troubleshooting", "Inspección / Correcciones", "Service Call"];
  const NOMBRE_PARTIDA = {
    "01-DEMO": "Demolición eléctrica", "02-TEMP": "Servicio temporal", "03-UG": "Subterráneo", "04-SERV": "Servicio y meter",
    "05-PANEL": "Paneles y subpaneles", "06-FEED": "Feeders", "07-GND": "Puesta a tierra", "08-ROUGH": "Rough-in de circuitos",
    "09-COND": "Tubería expuesta", "10-DEV": "Piezas: tomas y switches", "11-LIGHT": "Luminarias", "12-TRIM": "Trim y terminación",
    "13-LV": "Low voltage", "14-EV": "Cargadores EV", "15-GEN": "Generadores", "16-SMART": "Smart panel",
    "17-INSP": "Inspecciones y correcciones", "18-PERM": "Permisos", "19-EQUIP": "Renta de equipos", "20-MISC": "Misceláneas"
  };
  const conCo = h => String((h && h.co) || "").trim() !== "";
  // v281 (pliego §13 E5): los tipos de duda de la revisión diaria (los mismos que TIPOS_DUDA del cerebro v52)
  const TIPOS_DUDA = ["estado", "accionvieja", "sinfacturar", "descuadre", "cobro", "leccion"];
  // v282 (pliego §13 E6): los motivos con que la función qb v4 apunta en cobros_pendientes lo que no quiso decidir sola
  // (los mismos textos que MOTIVOS_QB de etapa6/qb-guardian-v4.txt; pruebas/qb-pagadas.mjs comprueba que cuadran)
  const QB_MOTIVOS = ["factura en QuickBooks que la app no conoce", "el monto no cuadra con el hito", "pagada en la app y abierta en QuickBooks", "anulada en QuickBooks", "pagada en QuickBooks pero el hito o lo cobrado no se movió"];
  // Las horas por fase de UNA obra: [{fase, estimadas, reales, aparte}] (reales = sin co; aparte = con co), en el
  // orden del formulario, solo las fases con algo. La MISMA cuenta que horasPorFase del cerebro v51. Las horas de
  // antes de la app (horas_reales_base) no tienen fase: cuentan en la obra entera, pero aquí no entran.
  function horasPorFaseDeObra(estimadas, horas) {
    const r1 = n => Math.round(n * 10) / 10;
    const m = {};
    const de = f => (m[f] = m[f] || { estimadas: 0, reales: 0, aparte: 0 });
    for (const e of estimadas || []) if (e && e.fase) de(String(e.fase)).estimadas += Number(e.horas) || 0;
    for (const h of horas || []) {
      if (!h || !h.fase) continue;
      if (conCo(h)) de(String(h.fase)).aparte += Number(h.horas) || 0; else de(String(h.fase)).reales += Number(h.horas) || 0;
    }
    const orden = FASES_REPORTE.concat(Object.keys(m).filter(f => !FASES_REPORTE.includes(f)));
    return orden.filter(f => m[f] && (m[f].estimadas > 0 || m[f].reales > 0 || m[f].aparte > 0))
      .map(f => ({ fase: f, estimadas: r1(m[f].estimadas), reales: r1(m[f].reales), aparte: r1(m[f].aparte) }));
  }
  // Lo hecho por tarea (partida) en UNA obra, con las horas del contrato base (sin co): [{codigo, nombre, horas,
  // cantidad_hecha, cantidad_estimada|null}]. cantidad_estimada solo si la partida tiene UN renglón en el estimado
  // enlazado (si tiene dos o más, no se sabe con cuál comparar). Nunca un precio: ni se baja.
  function tareasDeObra(horasObra, tareasPorHoras, items) {
    const m = {};
    for (const h of horasObra || []) {
      if (conCo(h)) continue;
      for (const t of tareasPorHoras[h.id] || []) {
        if (!t || !t.codigo) continue;
        const x = m[t.codigo] = m[t.codigo] || { codigo: t.codigo, nombre: NOMBRE_PARTIDA[t.codigo] || t.codigo, horas: 0, cantidad_hecha: null };
        x.horas += Number(t.horas) || 0;
        if (t.cantidad_hecha !== null && t.cantidad_hecha !== undefined && Number.isFinite(Number(t.cantidad_hecha)))
          x.cantidad_hecha = Math.round(((x.cantidad_hecha || 0) + Number(t.cantidad_hecha)) * 100) / 100;
      }
    }
    return Object.keys(m).sort().map(k => {
      const renglones = (items || []).filter(i => i && i.codigo === k);
      const est = renglones.length === 1 && Number.isFinite(Number(renglones[0].cantidad)) ? Number(renglones[0].cantidad) : null;
      return { ...m[k], horas: Math.round(m[k].horas * 10) / 10, cantidad_estimada: est };
    });
  }
  // Lo último que bajó cada fuente: con esto la recarga parcial vuelve a armar
  // el estado entero bajando solo las tablas que se tocaron.
  let crudo = null;
  // 335: con dos bajadas a la vez, la que se pidió antes puede terminar después. De cada tabla se sabe de qué bajada es (y de quién), y
  // la vieja no pisa a la nueva: así no reaparece una lista de horas de antes de mandar el reporte
  let bajadas = 0, crudoDe = {}, crudoQuien = null;
  // Estas tres, si fallan, se quedan con lo que había: una lista vacía parecía «no has subido fotos» o «no hay trabajos»
  const SIGUE_LO_DE_ANTES = ["fotos", "proyectos_equipo", "eventos_equipo"];
  // 31-oct (Costos): la marca que acaba de guardar fn_costos_marcar se pone (o se sustituye) en lo último bajado de
  // v_costos_revision, para que una recarga parcial que no baja esa vista no la deje vieja.
  function anotarCostoRevision(x) {
    if (!crudo || !x || typeof x !== "object" || !x.fuente || x.ref === undefined || x.ref === null) return;
    const lista = Array.isArray(crudo.v_costos_revision) ? crudo.v_costos_revision.slice() : [];
    const k = lista.findIndex(y => y && y.fuente === x.fuente && String(y.ref) === String(x.ref));
    if (k >= 0) lista[k] = { ...lista[k], ...x }; else lista.push(x);
    crudo = { ...crudo, v_costos_revision: lista };
  }
  // O-F51: lo mismo con la obra. Sin esto, cerrar una obra y resolver después un pendiente (que solo baja los pendientes) la volvía a
  // enseñar «En ejecución» hasta la siguiente recarga entera.
  function anotarProyecto(id, cambios) {
    if (!crudo || !Array.isArray(crudo.proyectos)) return;
    crudo = { ...crudo, proyectos: crudo.proyectos.map(p => p && p.id === id ? { ...p, ...cambios } : p) };
  }

  // cargarTodo()          → baja las 33 fuentes
  // cargarTodo(["horas"]) → baja solo esas (si ya hubo una carga completa) y
  //                          rearma todo con lo demás que ya estaba
  async function cargarTodo(soloEstas) {
    const parcial = Array.isArray(soloEstas) && soloEstas.length > 0 && crudo !== null;
    const pedir = parcial ? FUENTES.filter(f => soloEstas.includes(f[0])) : FUENTES;
    const estaBajada = ++bajadas, quien = uid(), mio = () => crudo && crudoQuien === quien;   // 335
    // Las fuentes «suaves» que fallaron en la última vez que se bajaron (la pestaña Costos dice «No pude leer el libro
    // contable» en vez de enseñar una lista vacía como si no hubiera nada). 324: van guardadas CON lo bajado: si una carga
    // entera se cae, siguen los datos de antes con SUS marcas, no con las de la que no llegó.
    // 326: las marcas de antes se cogen DESPUÉS de bajar, a la vez que los datos (si mientras tanto terminó otra carga, van las suyas)
    const seLeyo = {};
    const bajado = await Promise.all(pedir.map(([nombre, consulta, suave]) => suave
      ? leer(consulta).then(x => { seLeyo[nombre] = true; return x; }).catch(() => { seLeyo[nombre] = false; return []; })
      : leer(consulta)));
    const nuevo = parcial ? { ...crudo } : {};
    const fuentesFallidas = parcial ? { ...(crudo.__fallidas || {}) } : {};
    for (const [n, bien] of Object.entries(seLeyo)) if (bien) delete fuentesFallidas[n]; else fuentesFallidas[n] = true;
    nuevo.__fallidas = fuentesFallidas;
    pedir.forEach(([nombre], k) => { nuevo[nombre] = bajado[k]; });
    const nuevoDe = parcial ? { ...crudoDe } : {};
    for (const [n] of pedir) {
      nuevoDe[n] = estaBajada;
      if (seLeyo[n] === false && SIGUE_LO_DE_ANTES.includes(n) && mio() && Array.isArray(crudo[n])) { nuevo[n] = crudo[n]; nuevoDe[n] = crudoDe[n] || 0; }
    }
    // v281 (pliego §13 E5): la bandeja «La IA pregunta». Solo el dueño la baja (al equipo ni se le pide): las dudas que la
    // revisión diaria del cerebro dejó pendientes. Se piden AL CEREBRO (?accion=dudas, con el token), no a la tabla: ia_propuestas
    // está cerrada a la app porque algunas dudas llevan montos. Va a la par de lo de abajo (no espera a nada) y, si el cerebro no
    // contesta (o todavía no está subido), vacía.
    const yoDuenoDudas = (!parcial || soloEstas.includes("ia_dudas")) && (nuevo.perfiles || []).some(p => p && p.id === uid() && p.rol === "dueno");
    const dudasP = (!parcial || soloEstas.includes("ia_dudas"))
      ? (yoDuenoDudas ? pedirAlCerebro("dudas", {}, { ms: 20000 }).then(j => (j && Array.isArray(j.dudas) ? j.dudas : [])).catch(() => []) : Promise.resolve([]))
      : null;
    // v282 (pliego §13 E6): lo que la revisión de QuickBooks (qb v4) dejó por mirar en cobros_pendientes. Solo el dueño
    // (la tabla es solo suya: es_dueno()); al equipo ni se le pide. Va a la par de lo de abajo y, si no se puede leer, vacía.
    const pideQb = (!parcial || soloEstas.includes("qb_pendientes")) && (nuevo.perfiles || []).some(p => p && p.id === uid() && p.rol === "dueno");
    const qbP = (!parcial || soloEstas.includes("qb_pendientes"))
      ? (pideQb ? leer("cobros_pendientes?select=id,proyecto_id,hito_id,motivo,detalle,creado&resuelto=is.false&motivo=" +
          encodeURIComponent("in.(" + QB_MOTIVOS.map(m => '"' + m + '"').join(",") + ")") + "&order=creado.desc&limit=100").catch(() => [])
        : Promise.resolve([]))
      : null;
    // v280 (pliego §13 E4): los renglones del estimado enlazado a cada obra viva, SIN precio (ni se pide la
    // columna): solo para comparar «X de Y» por tarea. Si no se pueden leer (el campo), se queda vacío.
    if (!parcial || soloEstas.includes("estimados_obra") || soloEstas.includes("proyectos")) {
      const obras = (nuevo.proyectos && nuevo.proyectos.length) ? nuevo.proyectos : (nuevo.proyectos_equipo || []);
      const vivas = new Set(obras.filter(p => ["ejecucion", "aprobado", "pausa"].includes(p.estado)).map(p => p.id));
      const estDe = {};
      for (const e of nuevo.estimados_obra || []) if (e && vivas.has(e.proyecto_id) && estDe[e.proyecto_id] === undefined) estDe[e.proyecto_id] = e.id;
      const ids = Object.values(estDe).filter(x => Number.isFinite(Number(x)));
      nuevo.estimado_items_obra = ids.length
        ? await leer(`estimado_items?select=id,estimado_id,codigo,cantidad,unidad&estimado_id=in.(${ids.join(",")})`).catch(() => [])
        : [];
      nuevo.estimado_de_obra = estDe;
    }
    if (dudasP) nuevo.ia_dudas = await dudasP;
    if (qbP) nuevo.qb_pendientes = await qbP;
    // 335: lo que mientras tanto trajo una bajada más nueva se queda, con su marca de si se pudo leer
    if (mio()) for (const [n, v] of Object.entries(crudoDe)) {
      if (!(v > (nuevoDe[n] || 0))) continue;
      nuevo[n] = crudo[n]; nuevoDe[n] = v;
      if (crudo.__fallidas && crudo.__fallidas[n]) fuentesFallidas[n] = true; else delete fuentesFallidas[n];
    }
    crudo = nuevo; crudoDe = nuevoDe; crudoQuien = quien;
    const [perfiles, proyectos, proyectosEquipo, finanzas, alcances, alcancesEquipo,
           hitos, facturas, horas, eventos, pendientes, documentos, fotos,
           inspecciones, materiales, materialesEquipo, costos, externos,
           gestiones, recibos, recibosEquipo, alcancePuntos, ayudantes, decisiones,
           llavesPortal, visitasPortal, docsEmpresa, titulosDocs, jurisdicciones,
           contratistas, llavesGC, visitasDocs, propuestasVigencia] = FUENTES.map(f => crudo[f[0]] || []);
    // La propuesta viva más nueva de cada obra (las archivadas no cuentan)
    const propPorProyecto = {};
    // (manda la 'enviada' más nueva; si no hay ninguna enviada, la viva más nueva)
    for (const x of propuestasVigencia) {
      if (!x.proyecto_id || x.estado === "archivada") continue;
      const y = propPorProyecto[x.proyecto_id];
      if (!y || (x.estado === "enviada" && y.estado !== "enviada")) propPorProyecto[x.proyecto_id] = x;
    }
    // O-F24: lo que dice cada obra del 2.99 % de la tarjeta (al equipo no le llega nada: ni filas)
    const tarjetaPorObra = tarjetaEnPrecioPorObra(Array.isArray(crudo.propuestas_tarjeta) ? crudo.propuestas_tarjeta : []);
    // Visitas por documento: cuántas y la última (vienen de la más nueva a la más vieja)
    const visitasPorDoc = {};
    (visitasDocs || []).forEach(v => {
      const x = visitasPorDoc[v.documento_id] || (visitasPorDoc[v.documento_id] = { n: 0, ultima: "", quien: "" });
      x.n += 1;
      if (!x.ultima) { x.ultima = String(v.cuando || ""); x.quien = v.quien || ""; }
    });

    const llavePorProyecto = Object.fromEntries((llavesPortal || []).map(l => [l.proyecto_id, l.token]));
    const llavePorContratista = Object.fromEntries((llavesGC || []).map(l => [l.contratista_id, l.token]));
    // Última visita del cliente por proyecto (vienen ordenadas de la más nueva)
    const visitaPorProyecto = {};
    (visitasPortal || []).forEach(v => {
      if (!visitaPorProyecto[v.proyecto_id]) visitaPorProyecto[v.proyecto_id] = v.cuando;
    });
    const nombrePorId = Object.fromEntries(perfiles.map(p => [p.id, p.nombre]));
    const miPerfil = perfiles.find(p => p.id === uid()) || null;
    const esDueno = miPerfil && miPerfil.rol === "dueno";
    const finPorProyecto = Object.fromEntries(finanzas.map(f => [f.proyecto_id, f]));
    const listaAlcances = esDueno ? alcances : alcancesEquipo;

    const agrupar = (filas, clave) => {
      const m = {};
      for (const f of filas) (m[f[clave]] = m[f[clave]] || []).push(f);
      return m;
    };
    const alcPor = agrupar(listaAlcances, "proyecto_id");
    const hitPor = agrupar(hitos, "proyecto_id");
    const facPor = agrupar(facturas, "proyecto_id");
    const horPor = agrupar(horas, "proyecto_id");
    const docPor = agrupar(documentos, "proyecto_id");
    // v280 (pliego §13 E4): el reparto por fase y por tarea
    const estFasePor = agrupar(Array.isArray(crudo.horas_estimadas_fase) ? crudo.horas_estimadas_fase : [], "proyecto_id");
    const tareasPorHoras = agrupar(Array.isArray(crudo.horas_tareas) ? crudo.horas_tareas : [], "horas_id");
    // 31-oct (Costos): ¿la base ya tiene las columnas comprado_el / comprado_por? (parte B de etapa6/COSTOS-OBRA.sql, la pega
    // Edgar). Se sabe porque select=* las trae en cada fila. Sin ellas, la app no las manda al guardar (la base diría que no).
    const listaMateriales = materiales.length ? materiales : materialesEquipo;
    const conComprado = listaMateriales.some(m => m && Object.prototype.hasOwnProperty.call(m, "comprado_el"));
    const estDeObra = crudo.estimado_de_obra || {};
    const itemsPorEst = agrupar(Array.isArray(crudo.estimado_items_obra) ? crudo.estimado_items_obra : [], "estimado_id");

    // La fecha corta de las facturas, en el idioma de la app («17 sep» / «Sep 17»)
    const EN = (() => { try { return localStorage.getItem("mxp_idioma") === "en"; } catch { return false; } })();
    const MES = EN ? ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
      : ["", "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"];
    const fechaCorta = iso => {
      if (!iso) return "";
      const [a, m, d] = String(iso).split("-").map(Number);
      return EN ? `${MES[m] || ""} ${d}` : `${d} ${MES[m] || ""}`;
    };

    // Si la base no devolvió proyectos (el equipo no puede leer la tabla
    // completa), se usa la vista sin montos. La app se pinta igual.
    const proyectosFuente = (proyectos && proyectos.length) ? proyectos : (proyectosEquipo || []);

    const lista = proyectosFuente.map(p => {
      const fin = finPorProyecto[p.id] || {};
      const horasProyecto = (horPor[p.id] || []);
      const reales = (Number(p.horas_reales_base) || 0) +
        horasProyecto.reduce((s, h) => s + Number(h.horas || 0), 0);
      // v279 (pliego §13 E2, como el cerebro v46): las horas con `co` (un change order
      // o un service call que se factura aparte) no se comparan con las estimadas del
      // contrato base. «reales» sigue siendo el total (el costo de la mano de obra).
      const aparte = horasProyecto.filter(h => h.co).reduce((s, h) => s + Number(h.horas || 0), 0);
      const docs = (docPor[p.id] || []);
      return {
        id: p.id,
        tipo: p.tipo,
        nombre: p.nombre,
        direccion: p.direccion || "Por confirmar",
        portalToken: llavePorProyecto[p.id] || p.portal_token || null,
        portalDinero: p.portal_dinero === true,
        portalCompleto: p.portal_completo === true,
        // v168: el párrafo «dónde vamos» que sale en el portal del cliente
        portalResumen: p.portal_resumen || "",
        completadoEl: p.completado_el || "",
        cliente: (esDueno ? p.cliente : sinContactos(p.cliente)) || "Por confirmar",
        via: (esDueno ? p.via : sinContactos(p.via)) || "—",
        contratistaId: p.contratista_id || null,
        contratistaModo: p.contratista_modo || "",
        contratistaContacto: p.contratista_contacto || "",
        // (29-sep) la clase de obra (new_construction, remodel, service_call): la usa el revisor del contrato
        workSubtype: p.work_subtype || "",
        ntoEnviadoEl: p.nto_enviado_el ? String(p.nto_enviado_el).slice(0, 10) : "",
        origen: p.origen || "",
        clienteEmail: p.cliente_email || "",
        clienteTel: p.cliente_tel || "",
        estado: p.estado,
        fase: p.fase || undefined,
        estadoDetalle: p.estado_detalle || "",
        proximaAccion: p.proxima_accion || "",
        ref: p.ref || "—",
        actualizado: p.actualizado ? String(p.actualizado).slice(0, 10) : "",
        // P09: hasta cuándo vale la propuesta viva y cuándo se armó
        propuestaValidaHasta: propPorProyecto[p.id] ? (propPorProyecto[p.id].valida_hasta || "") : "",
        propuestaArmadaEl: propPorProyecto[p.id] && propPorProyecto[p.id].armado_el ? String(propPorProyecto[p.id].armado_el).slice(0, 10) : "",
        // O-F24: ¿el precio ya lleva el 2.99 % de tarjeta? { base, co } o null (sin propuesta, o no es el dueño)
        tarjetaEnPrecio: (esDueno && tarjetaPorObra[p.id]) || null,
        contrato: fin.contrato !== undefined && fin.contrato !== null ? Number(fin.contrato) : null,
        cobrado: fin.cobrado !== undefined && fin.cobrado !== null ? Number(fin.cobrado) : null,
        presupuestoMateriales: fin.presupuesto_materiales !== undefined && fin.presupuesto_materiales !== null
          ? Number(fin.presupuesto_materiales) : null,
        alcances: (alcPor[p.id] || []).map(a => ({
          tipo: a.tipo, titulo: a.titulo, ref: a.ref,
          monto: a.monto !== undefined && a.monto !== null ? Number(a.monto) : undefined,
          cobrado: a.cobrado !== undefined && a.cobrado !== null ? Number(a.cobrado) : null,
          estado: a.estado
        })),
        hitos: (hitPor[p.id] || []).map(h => ({
          id: h.id, titulo: h.titulo, condicion: h.condicion,
          monto: Number(h.monto), estado: h.estado
        })),
        // Una factura ANULADA (con su nota de crédito) no se cobra ni suma en
        // ningún total: sale de «facturas» y queda aparte, solo para verla.
        facturas: (facPor[p.id] || []).filter(f => f.estado !== "anulada").map(f => ({
          id: f.id, num: f.num, fecha: fechaCorta(f.fecha), fechaISO: f.fecha || "",
          monto: Number(f.monto), pagada: !!f.pagada, cobradaEl: f.cobrada_el ? String(f.cobrada_el).slice(0, 10) : "",
          // Lo ya abonado de esta factura (P07): una factura puede estar pagada a medias
          cobrado: f.cobrado === null || f.cobrado === undefined ? 0 : Number(f.cobrado),
          estado: f.estado || "emitida", enLibro: !!f.contabilizado_en,
          hitoId: f.hito_id ?? null,   // O-F24 y O-F10: de qué hito es (las hechas a mano no lo traen)
          retencion: f.retencion === null || f.retencion === undefined ? null : Number(f.retencion)
        })),
        facturasAnuladas: (facPor[p.id] || []).filter(f => f.estado === "anulada").map(f => ({
          id: f.id, num: f.num, fecha: fechaCorta(f.fecha), monto: Number(f.monto)
        })),
        docs: docs.filter(d => d.clase === "doc").map(d => ({ id: d.id, titulo: d.titulo, url: d.url, ruta: d.ruta || "", portal: !!d.portal, propuestaId: d.propuesta_id || null,
          estado: d.estado || "",   // O-D4 (P214): «reemplazado» = ya hay una versión nueva de este papel
          pideAprobacion: !!d.pide_aprobacion, aprobadoEl: d.aprobado_el ? String(d.aprobado_el).slice(0, 10) : "",
          pideFirma: !!d.pide_firma, firmadoEl: d.firmado_el ? String(d.firmado_el).slice(0, 10) : "", firmaNombre: d.firma_nombre || "",
          vistoEl: d.visto_el ? String(d.visto_el).slice(0, 10) : "",
          // P48: hasta cuándo vale (el portal no deja firmar después de esa fecha)
          validaHasta: d.valida_hasta ? String(d.valida_hasta).slice(0, 10) : "",
          visitas: visitasPorDoc[d.id] || null,
          contrafirmaEl: d.contrafirma_el ? String(d.contrafirma_el).slice(0, 10) : "" })),
        rfis: docs.filter(d => d.clase === "rfi").map(d => ({ id: d.id, titulo: d.titulo, estado: d.estado, url: d.url, ruta: d.ruta || "" })),
        horas: (Number(p.horas_estimadas) > 0 || reales > 0)
          ? { estimadas: Number(p.horas_estimadas) || 0, reales: Math.round(reales * 10) / 10,
              base: Math.round((reales - aparte) * 10) / 10, aparte: Math.round(aparte * 10) / 10 }
          : null,
        // v280 (pliego §13 E4): plan contra real por fase (sin dinero) y lo hecho por tarea
        horasPorFase: horasPorFaseDeObra(estFasePor[p.id] || [], horasProyecto),
        tieneReparto: (estFasePor[p.id] || []).some(e => Number(e.horas) > 0),
        tareas: tareasDeObra(horasProyecto, tareasPorHoras, estDeObra[p.id] !== undefined ? (itemsPorEst[estDeObra[p.id]] || []) : [])
      };
    });

    return {
      perfil: miPerfil,
      bajadaHoras: nuevoDe.horas || 0,   // 335: de qué bajada son las horas (con ella los 3 pasos saben si su fila ya tendría que estar)
      sinLeer: SIGUE_LO_DE_ANTES.filter(n => fuentesFallidas[n]),   // 335: lo que no contestó de esas tres
      nombrePorId,
      equipo: perfiles.map(u => ({
        id: u.id, nombre: u.nombre, rol: u.rol,
        activo: u.activo !== false,
        ultimaVista: u.ultima_vista || ""
      })),
      proyectos: lista,
      // Regla de la casa: el equipo ve los eventos generales y LOS SUYOS;
      // los eventos asignados a otra persona no le aparecen.
      // 28-nov (O-F11): el equipo lee la copia limpia (eventos_equipo) si la base ya la tiene; si no (antes de la parte A2), la
      // tabla como hasta hoy. El filtro de la asignación se sigue aplicando encima. El dueño, la tabla de siempre.
      eventos: (esDueno ? eventos : (Array.isArray(crudo.eventos_equipo) && crudo.eventos_equipo.length ? crudo.eventos_equipo : eventos))
        .filter(e => esDueno || !e.asignados || !e.asignados.length || e.asignados.includes(uid()))
        .map(e => ({
          id: e.id, fecha: e.fecha, hora: e.hora || "", titulo: e.titulo,
          proyecto: e.proyecto_id, nota: e.nota || "", alerta: !!e.alerta,
          asignados: (e.asignados || []).map(a => nombrePorId[a] || "").filter(Boolean),
          ubicacion: e.ubicacion || "", estadoEv: e.estado || "programado"
        })),
      pendientes: pendientes.map(p => ({
        id: p.id, fecha: p.fecha, proyecto: p.proyecto_id,
        descripcion: p.descripcion, autor: nombrePorId[p.autor_id] || "",
        autorId: p.autor_id || null,
        prioridad: p.prioridad || "normal",
        resuelto: !!p.resuelto, foto: p.foto_ruta || ""
      })),
      registroHoras: horas.map(h => ({
        id: h.id, fecha: h.fecha, usuarioId: h.usuario_id,
        trabajador: nombrePorId[h.usuario_id] || "",
        proyecto: h.proyecto_id, fase: h.fase || "",
        horas: Number(h.horas), notas: h.notas || "",
        co: h.co || null,
        correccion: h.correccion_estado || null,
        llave: h.llave_cliente || null,   // 335: con ella se sabe si es una fila que mandó este teléfono
        // 326 (O-D6): solo al dueño; si se corrige un reporte aprobado, la base le quita la aprobación y la pantalla lo dice
        ...(esDueno && h.aprobado_el ? { aprobado: true } : {}),
        // 31-oct (Costos): lo hecho por tarea en este reporte (horas_tareas: solo el dueño lo recibe), sin dinero
        tareas: (tareasPorHoras[h.id] || []).filter(t => t && t.codigo).map(t => ({
          codigo: t.codigo, nombre: NOMBRE_PARTIDA[t.codigo] || t.codigo, horas: Number(t.horas) || 0,
          cantidadHecha: t.cantidad_hecha !== null && t.cantidad_hecha !== undefined && Number.isFinite(Number(t.cantidad_hecha)) ? Number(t.cantidad_hecha) : null,
          nota: t.nota || "" }))
      })),
      visitasPortal: visitaPorProyecto,
      titulosDocs: (titulosDocs || []).map(t => ({ proyecto: t.proyecto_id, titulo: t.titulo || "" })),
      jurisdicciones: (jurisdicciones || []).map(j => ({
        id: j.id, condado: j.condado, notas: j.notas || "", portalUrl: j.portal_url || "", contacto: j.contacto || "" })),
      docsEmpresa: (docsEmpresa || []).map(d => ({
        id: d.id, titulo: d.titulo, tituloEn: d.titulo_en || "",
        ruta: d.ruta || "", url: d.url || "", vence: d.vence || "" })),
      contratistas: (contratistas || []).map(c => ({
        id: c.id, nombre: c.nombre, contacto: c.contacto || "",
        email: c.email || "", telefono: c.telefono || "",
        token: llavePorContratista[c.id] || "", activo: c.activo !== false,
        veDinero: c.ve_dinero !== false, avisos: c.avisos !== false,
        notas: c.notas || "",
        // 20-oct (pliego §12.4 C.3 y §12.7): la ficha legal del contratista (quién firma y su cargo). Las columnas las pone el SQL
        // de la etapa D (etapa6/ORDEN-Y-FICHA-LEGAL.sql); mientras no estén en la base, vacías
        firmante: typeof c.firmante === "string" ? c.firmante : "", cargoFirmante: typeof c.cargo_firmante === "string" ? c.cargo_firmante : "",
        invitadoEl: c.invitado_el ? String(c.invitado_el).slice(0, 10) : "",
        vistoEl: c.visto_el ? String(c.visto_el).slice(0, 16).replace("T", " ") : "" })),
      fotos: fotos.map(f => ({
        id: f.id, proyecto: f.proyecto_id, ruta: f.ruta,
        nota: f.nota || "", autor: nombrePorId[f.autor_id] || "",
        autorId: f.autor_id,
        fecha: f.creado ? String(f.creado).slice(0, 10) : "",
        // 335: al equipo de campo, la hora entera, para contar las de hoy por el día de Florida (la fecha de arriba va en UTC)
        ...(miPerfil && miPerfil.rol === "campo" ? { creado: f.creado || "" } : {}),
        portal: !!f.portal
      })),
      decisiones: (decisiones || []).map(d => ({
        id: d.id, proyecto: d.proyecto_id, texto: d.texto,
        fechaLimite: d.fecha_limite || "", hecha: !!d.hecha
      })),
      inspecciones: inspecciones.map(i => ({
        id: i.id, proyecto: i.proyecto_id, permiso: i.permiso || "",
        jurisdiccion: i.jurisdiccion || "", tipo: i.tipo,
        fecha: i.fecha || "", resultado: i.resultado || "programada",
        notas: i.notas || "",
        // Si la inspección nació de un evento del calendario, el evento ya
        // está en la lista: no hay que pintarla otra vez
        eventoId: i.evento_id || null
      })),
      // El dueño lee la tabla completa (con precios); al equipo la
      // base de datos le devuelve vacío y usa la versión sin precios
      materiales: listaMateriales.map(m => ({
        id: m.id, proyecto: m.proyecto_id, descripcion: m.descripcion,
        cantidad: m.cantidad || "", estado: m.estado || "falta",
        origenPendiente: m.origen_pendiente || null,
        precio: m.precio !== undefined && m.precio !== null ? Number(m.precio) : null,
        autor: nombrePorId[m.autor_id] || "", autorId: m.autor_id || null,
        fecha: m.creado ? String(m.creado).slice(0, 10) : "",
        // 31-oct (Costos): la hora exacta en que se anotó, el ticket con que se compró (solo el dueño lo recibe) y, si la
        // base ya tiene las columnas, cuándo y quién lo compró
        creado: m.creado ? String(m.creado) : "",
        reciboId: m.recibo_id !== undefined && m.recibo_id !== null ? m.recibo_id : null,
        compradoEl: m.comprado_el ? String(m.comprado_el) : "",
        compradoPorId: m.comprado_por || null,
        compradoPor: m.comprado_por ? (nombrePorId[m.comprado_por] || "") : ""
      })),
      // true = la base ya guarda comprado_el y comprado_por (la app los enseña y el dueño los puede corregir)
      materialesConComprado: conComprado,
      costos: Object.fromEntries(costos.map(c => [c.usuario_id, Number(c.costo_hora)])),
      externos: externos.map(x => ({
        id: x.id, proyecto: x.proyecto_id, descripcion: x.descripcion,
        fecha: x.fecha || "", tipo: x.tipo || "ajuste",
        horas: x.horas !== undefined && x.horas !== null ? Number(x.horas) : null,
        costo: Number(x.costo),
        ayudante: x.externo_id || null
      })),
      // Nómina de ayudantes externos (solo dueño): nombre + tarifa, sin cuenta en la app
      ayudantes: ayudantes.map(a => ({
        id: a.id, nombre: a.nombre, costoHora: Number(a.costo_hora), activo: a.activo !== false
      })),
      gestiones: gestiones.map(g => ({
        id: g.id, proyecto: g.proyecto_id, descripcion: g.descripcion,
        hecha: !!g.hecha, autor: nombrePorId[g.autor_id] || "",
        fecha: g.creado ? String(g.creado).slice(0, 10) : ""
      })),
      // El dueño lee la tabla completa (con totales); el equipo la versión sin dinero
      recibos: (recibos.length ? recibos : recibosEquipo).map(r => ({
        id: r.id, proyecto: r.proyecto_id, ruta: r.ruta || "",
        total: r.total !== undefined && r.total !== null ? Number(r.total) : null,
        proveedor: r.proveedor || "", notas: r.notas || "",
        co: r.co || null, categoria: r.categoria || "material",
        estado: r.estado || "por_leer", autor: nombrePorId[r.autor_id] || "",
        fecha: r.fecha || (r.creado ? String(r.creado).slice(0, 10) : ""),
        // 31-oct (Costos): la fecha del papel tal cual (vacía si no la tiene), la hora en que se subió, quién lo subió, la
        // tarjeta y si ya está en el libro contable
        fechaDoc: r.fecha || "", creado: r.creado ? String(r.creado) : "",
        autorId: r.autor_id || null, ultimos4: r.ultimos4 ? String(r.ultimos4) : "",
        contabilizadoEn: r.contabilizado_en || null
      })),
      // 31-oct (Costos): solo el dueño. La marca de cada línea de costo, por «fuente:ref» (recibo:12, material:40,
      // libro:<asiento>#<orden>), y las líneas del libro cargadas a una obra (5100/5200/5300) con su asiento
      costosRevision: esDueno ? Object.fromEntries((Array.isArray(crudo.v_costos_revision) ? crudo.v_costos_revision : [])
        .filter(x => x && x.fuente && x.ref !== undefined && x.ref !== null)
        .map(x => [x.fuente + ":" + x.ref, { proyecto: x.proyecto_id || null, conciliada: x.conciliada === true,
          fase: x.fase || "", nota: x.nota || "", actualizadoEl: x.actualizado_el ? String(x.actualizado_el) : "" }])) : {},
      costosLibro: esDueno ? (Array.isArray(crudo.costos_libro) ? crudo.costos_libro : [])
        .filter(x => x && x.asiento_id && x.proyecto_id)
        .map(x => {
          const a = x.asientos && typeof x.asientos === "object" ? x.asientos : {};
          return { asientoId: String(x.asiento_id), orden: Number(x.orden), ref: x.asiento_id + "#" + x.orden,
            cuenta: String(x.cuenta || ""), monto: Number(x.monto) || 0, proyecto: x.proyecto_id, fase: x.fase || "",
            co: x.co || null, memo: x.memo || "", numero: a.numero || "", fecha: a.fecha_contable || "",
            descripcion: a.descripcion || "", tipo: a.tipo || "", camino: a.camino || "", reversaA: a.reversa_a || null,
            origenTabla: a.origen_tabla || "", origenId: a.origen_id !== undefined && a.origen_id !== null ? String(a.origen_id) : "" };
        }) : [],
      // ¿Se pudo leer cada cosa? (false = la base no contestó: la pestaña lo dice en una línea)
      costosLeido: { revision: !fuentesFallidas.v_costos_revision, libro: !fuentesFallidas.costos_libro },
      // 324 (O-F22): solo si la tabla de los contratos no contestó; el inicio no dice entonces que a las obras les falta el monto
      ...(esDueno && fuentesFallidas.finanzas_proyecto ? { finanzasSinLeer: true } : {}),
      // 326 (O-D2): lo mismo con las facturas y los pagos: «Dinero» no dice entonces «$0.00», como si nadie debiera nada
      ...(esDueno && fuentesFallidas.facturas ? { facturasSinLeer: true } : {}),
      ...(esDueno && fuentesFallidas.hitos ? { hitosSinLeer: true } : {}),
      // 325 (O-H4): lo mismo con las inspecciones, para todos: el reloj del permiso no dice entonces «sin inspección aprobada»
      ...(fuentesFallidas.inspecciones ? { inspeccionesSinLeer: true } : {}),
      // O-F51: y con los papeles y los materiales: la ventana de cerrar una obra no dice entonces «No queda nada abierto». (Si la
      // lista de materiales no llegó pero la copia sin precios sí, están todos: no se dice nada.)
      ...(fuentesFallidas.documentos ? { documentosSinLeer: true } : {}),
      ...(fuentesFallidas.materiales && !listaMateriales.length ? { materialesSinLeer: true } : {}),
      // v281 (pliego §13 E5): las dudas de la bandeja «La IA pregunta» (solo el dueño las recibe; al equipo, vacía)
      dudasIA: (esDueno && Array.isArray(crudo.ia_dudas) ? crudo.ia_dudas : [])
        .filter(x => x && TIPOS_DUDA.includes(x.tipo) && x.estado === "pendiente")
        .map(x => {
          const o = x.objetivo && typeof x.objetivo === "object" ? x.objetivo : {};
          const c = o.correo && typeof o.correo === "object" ? o.correo : null;
          return {
            id: x.id, tipo: x.tipo, clave: String(o.clave || ""), proyecto: o.proyecto_id || null,
            obra: String(o.obra || o.proyecto_id || ""), texto: String(o.texto || x.razon || ""),
            opciones: Array.isArray(o.opciones) ? o.opciones.filter(y => y && y.id).map(y => ({ id: String(y.id), texto: String(y.texto || y.id) })) : [],
            correo: c ? { para: String(c.para || ""), asunto: String(c.asunto || ""), cuerpo: String(c.cuerpo || "") } : null,
            puedeLeccion: o.puede_leccion === true, creado: String(x.creado || "").slice(0, 10)
          };
        }),
      // v282 (pliego §13 E6): lo de QuickBooks por mirar (solo el dueño; al equipo, vacía). El detalle lleva montos: solo el dueño.
      qbPendientes: (esDueno && Array.isArray(crudo.qb_pendientes) ? crudo.qb_pendientes : [])
        .filter(x => x && QB_MOTIVOS.includes(x.motivo))
        .map(x => ({ id: x.id, proyecto: x.proyecto_id || null, motivo: String(x.motivo), detalle: String(x.detalle || ""),
          creado: String(x.creado || "").slice(0, 10) })),
      // 324 (O-F22): { clave: último día callada (AAAA-MM-DD) }. Si no se pudo leer, vacía: los avisos salen todos.
      silencios: esDueno ? Object.fromEntries((Array.isArray(crudo.alertas_silencio) ? crudo.alertas_silencio : [])
        .filter(x => x && x.clave && x.hasta).map(x => [String(x.clave), String(x.hasta).slice(0, 10)])) : {},
      puntos: alcancePuntos.map(a => ({
        id: a.id, proyecto: a.proyecto_id, texto: a.texto,
        hecho: !!a.hecho, orden: a.orden || 0,
        prioridad: a.prioridad || "normal",
        // v179: el bloque en que sale el punto en el portal del cliente
        grupo: a.grupo || ""
      }))
    };
  }

  // ---------- La puerta única al cerebro ----------
  // La hoja de alcance: el cerebro la ordena (accion=ordenar), la redacta en
  // inglés (accion=alcance), la lee (accion=leer) o devuelve la lectura hecha
  // (accion=lectura). Va con el token del usuario, como el asistente.
  // 20-oct (pliego §12.5): «Aplicar mi orden» pide con accion=orden (la orden TAPADA y el papel tapado) y recoge con
  // accion=lectura por la huella, con la misma espera que revisar (ms: 30000 al pedir; la pantalla vuelve cada 4 s).
  //
  // Tres cosas que aquí se cuidan, porque la pantalla no puede enseñar jerga:
  //   · el reloj: SOLO si quien llama lo pide (`opciones.ms`). El lector pide y
  //     recoge, así que ahí sí hay reloj; Ordenar y Redactar esperan al modelo
  //     (medidos en 37 s y 34 s con una hoja de 65 líneas) y van SIN reloj, como
  //     iban antes: cortarlos a los 30 s deja a Edgar sin la hoja y cobrando.
  //   · sin señal: «Failed to fetch» y compañía salen como «Sin señal: …».
  //   · el 400 no es un fallo de red: el cuerpo trae el código del motivo
  //     (dinero_en_la_hoja, hoja_larga, huella_no_cuadra…) y se devuelve para
  //     que la pantalla lo diga en llano.
  async function pedirAlCerebro(accion, cuerpo, opciones) {
    if (!sesion) throw new Error("Sin sesión");
    const ms = Number((opciones || {}).ms) > 0 ? Number(opciones.ms) : 0;
    const tirar = async () => {
      const control = (ms > 0 && typeof AbortController !== "undefined") ? new AbortController() : null;
      const reloj = control ? setTimeout(() => { try { control.abort(); } catch { /* nada */ } }, ms) : null;
      try {
        return await fetch(`${SB.url}/functions/v1/cerebro?accion=${accion}`, {
          method: "POST",
          headers: { "Content-Type": "application/json", Authorization: `Bearer ${sesion.access_token}` },
          body: JSON.stringify(cuerpo),
          ...(control ? { signal: control.signal } : {})
        });
      } finally { if (reloj) clearTimeout(reloj); }
    };
    let r;
    try {
      r = await tirar();
      if (r.status === 401) { await refrescar(); r = await tirar(); }
    } catch (e) {
      const nombre = String((e && e.name) || ""), texto = String((e && e.message) || "");
      if (nombre === "AbortError") throw new Error("Sin señal: el asistente no contestó a tiempo");
      if (nombre === "TypeError" || /failed to fetch|networkerror|load failed|network request failed/i.test(texto))
        throw new Error("Sin señal: no pude hablar con el asistente");
      throw new Error("Sin señal: " + texto);
    }
    if (r.status === 404 || r.status === 405)
      throw new Error("Esta parte del asistente todavía no está subida a la nube");
    let j = null;
    try { j = await r.json(); } catch { j = null; }
    if (r.ok) return j || {};
    // 400/403: el cuerpo dice el motivo con su código; lo traduce la pantalla.
    // Un 5xx NO es eso: ahí el cuerpo trae jerga del servidor (un TypeError) y
    // nunca debe llegar a la pantalla, así que se corta aquí en llano.
    if (j && j.error && r.status < 500) return j;
    if (r.status === 408 || r.status === 504 || r.status === 546) throw new Error("El asistente tardó demasiado");
    if (r.status >= 500) throw new Error("El asistente falló en la nube; vuelve a intentarlo en un minuto");
    throw new Error("El asistente no respondió (" + r.status + ")");
  }

  // API pública para app.js
  window.MXP_DB = {
    haySesion: () => !!sesion,
    uid,
    entrar,
    refrescar, sesionViva,
    salir,
    cargarTodo, bajadasPedidas: () => bajadas,   // 335: cuántas bajadas se han pedido
    sinContactos,   // (O-D11) la usa también la app al abrir una copia vieja del teléfono
    // Contabilidad (js/conta.js): la base tal cual, con la sesión y los errores en cristiano.
    // _leer pagina de 1,000 en 1,000; _rpc llama a una función SQL (POST /rest/v1/rpc/…).
    _api: api, _leer: leer,
    _rpc: (fn, args) => api("rpc/" + fn, { metodo: "POST", cuerpo: args || {} }),
    // El código del teléfono (segundo factor): ver arriba. mfaPendiente() = tiene factor y la sesión no lo pasó.
    mfa, mfaPendiente,
    // Una función de borde con la sesión (Contabilidad → la función `plaid`):
    // POST /functions/v1/<nombre> con el JSON. Devuelve el JSON; si la función
    // contesta ok:false o un error HTTP, lanza con su mensaje (err.codigo,
    // err.estado y err.datos traen el resto). Sin sesión, lanza.
    _funcion: async (nombre, cuerpo, ms) => {
      if (!sesion) throw new Error("Sin sesión");
      const control = (Number(ms) > 0 && typeof AbortController !== "undefined") ? new AbortController() : null;
      const reloj = control ? setTimeout(() => { try { control.abort(); } catch { /* nada */ } }, Number(ms)) : null;
      let r;
      try {
        r = await fetch(`${SB.url}/functions/v1/${nombre}`, {
          method: "POST",
          headers: { "Content-Type": "application/json", Authorization: `Bearer ${sesion.access_token}` },
          body: JSON.stringify(cuerpo || {}),
          ...(control ? { signal: control.signal } : {})
        });
      } catch (e) {
        if (e && e.name === "AbortError") throw new Error(`La función ${nombre} tardó más de ${Math.round(Number(ms) / 1000)} s.`);
        throw e;
      } finally { if (reloj) clearTimeout(reloj); }
      let j = null; try { j = await r.json(); } catch { /* sin json */ }
      if (!r.ok || !j || j.ok === false) {
        const e = new Error((j && j.error) || `La función ${nombre} contestó ${r.status}.`);
        e.codigo = j && j.codigo; e.estado = r.status; e.datos = j;
        throw e;
      }
      return j;
    },
    // Escrituras
    cambiarProyecto: (id, cambios) => {
      // P75 (24-sep): al pasar una obra a TERMINADA se apunta el día (hora de
      // Florida), para contar el año de garantía. Si vuelve a abrirse, se borra.
      // O-F51: el día lo elige el dueño en la ventana de cerrar y llega aquí en completado_el; hoy, solo si no llega ninguno.
      if (cambios && cambios.estado === "completado" && !("completado_el" in cambios)) {
        cambios = { ...cambios, completado_el: new Date().toLocaleDateString("en-CA", { timeZone: "America/New_York" }) };
      } else if (cambios && cambios.estado && cambios.estado !== "completado" && !("completado_el" in cambios)) {
        cambios = { ...cambios, completado_el: null };
      }
      return actualizar(`proyectos?id=eq.${encodeURIComponent(id)}`, cambios).then(r => { anotarProyecto(id, cambios); return r; });
    },
  // Contratistas (GC): la libreta con una llave de portal por empresa
  crearContratista: fila => insertar("contratistas", fila),
  cambiarContratista: (id, cambios) => actualizar(`contratistas?id=eq.${encodeURIComponent(id)}`, cambios),
  cambiarLlaveContratista: (id, token) =>
    actualizar(`contratista_llaves?contratista_id=eq.${encodeURIComponent(id)}`, { token }),
    // Marca "estuve en la app" (última vista del que llama; falla en silencio
    // si la función SQL aún no existe). O-F54: dice si entró, para volver a intentarlo en la carga siguiente
    estuve: () => api("rpc/fn_estuve", { metodo: "POST", cuerpo: {} }).then(() => true).catch(() => false),
    // v280 (pliego §13 E4): el reparto de las horas estimadas de una obra por fase (solo el dueño: la función lo mira)
    guardarRepartoFase: (proyectoId, reparto) => api("rpc/fn_reparto_fase_guardar", { metodo: "POST",
      cuerpo: { p_proyecto: proyectoId, p_reparto: reparto, p_origen: "edgar" } }),
    // 31-oct (Costos): la casilla «conciliada», la fase o la nota de una línea de costo (solo un dueño: la función lo mira y
    // comprueba que la línea sea de esa obra). fuente: recibo | material | libro; cambios solo con lo que cambia
    // ({ conciliada: true } · { fase: "Rough-in" } · { fase: null } = la deducida · { nota: "…" }). Devuelve la fila.
    // La fila que devuelve se apunta también en lo último bajado (crudo.v_costos_revision): así cualquier recarga parcial
    // (materiales, recibos, horas…) rearma el estado con la marca nueva y no la borra de la pantalla.
    marcarCosto: (fuente, ref, proyectoId, cambios) => api("rpc/fn_costos_marcar", { metodo: "POST",
      cuerpo: { p_fuente: String(fuente), p_ref: String(ref), p_proyecto: String(proyectoId), p_cambios: cambios || {} } })
      .then(fila => { anotarCostoRevision(Array.isArray(fila) ? fila[0] : fila); return fila; }),
    cambiarLlavePortal: (proyectoId, token) => api("portal_llaves?on_conflict=proyecto_id", {
      metodo: "POST",
      headers: { Prefer: "resolution=merge-duplicates,return=representation" },
      cuerpo: { proyecto_id: proyectoId, token }
    }),
    cambiarDocumento: (id, cambios) => actualizar(`documentos?id=eq.${id}`, cambios),
    // O-F8 (14-dic, revisión del 12-dic): «Firmar yo» solo pone la firma de Edgar si el papel NO la tiene ya. Desde una
    // pantalla vieja (o si el portal la puso sola al firmar el cliente) la base no la pisa: contesta una lista vacía.
    contrafirmarDocumento: id => actualizar(`documentos?id=eq.${Number(id)}&contrafirma_el=is.null`,
      { contrafirma_nombre: "Edgar Arboleya", contrafirma_el: new Date().toISOString() }),
    cambiarFoto: (id, cambios) => actualizar(`fotos?id=eq.${id}`, cambios),
    crearDecision: fila => insertar("decisiones_cliente", fila),
    cambiarDecision: (id, cambios) => actualizar(`decisiones_cliente?id=eq.${id}`, cambios),
    eliminarDecision: id => api(`decisiones_cliente?id=eq.${id}`, { metodo: "DELETE" }),
    eliminarProyecto: id => api(`proyectos?id=eq.${encodeURIComponent(id)}`, { metodo: "DELETE" }),
    crearProyecto: fila => insertar("proyectos", fila),
    crearFinanzas: fila => insertar("finanzas_proyecto", fila),
    // El valor del contrato lo pone el alcance: si la fila no existe se crea,
    // si existe se actualiza (una sola petición, sin duplicar).
    ponerContrato: (proyectoId, contrato) => api("finanzas_proyecto?on_conflict=proyecto_id", {
      metodo: "POST", cuerpo: { proyecto_id: proyectoId, contrato },
      headers: { Prefer: "resolution=merge-duplicates,return=minimal" }
    }),
    reportarHoras: fila => insertar("horas", { ...conCO(fila), usuario_id: uid() }),
    cambiarHoras: (id, cambios) => actualizar(`horas?id=eq.${id}`, conCO(cambios)),
    eliminarHoras: id => api(`horas?id=eq.${id}`, { metodo: "DELETE" }),
    crearExterno: fila => insertar("trabajos_externos", fila),
    eliminarExterno: id => api(`trabajos_externos?id=eq.${id}`, { metodo: "DELETE" }),
    // Anular con su motivo (contabilidad, 24-sep): el papel se queda como
    // rastro y el libro lo reversa. Solo Edgar; la base lo vuelve a comprobar.
    anularExterno: (id, motivo) => api("rpc/fn_externo_anular", { metodo: "POST", cuerpo: { p_id: Number(id), p_motivo: motivo } }),
    crearAyudante: fila => insertar("externos_equipo", fila),
    cambiarAyudante: (id, cambios) => actualizar(`externos_equipo?id=eq.${id}`, cambios),
    // Registrar este teléfono para notificaciones (upsert por endpoint)
    guardarSuscripcion: fila => api("push_suscripciones?on_conflict=endpoint", {
      metodo: "POST", cuerpo: { ...fila, usuario_id: uid() },
      headers: { Prefer: "resolution=merge-duplicates,return=minimal" }
    }),
    // ¿Este teléfono sigue apuntado a mi nombre? (solo leo los míos: la tabla no deja más)
    miSuscripcion: endpoint => leer(`push_suscripciones?select=id&endpoint=eq.${encodeURIComponent(endpoint)}`)
      .then(f => f.length > 0),
    // Cuántos teléfonos tiene apuntados cada persona (solo el dueño; sin las llaves).
    // { uid: { telefonos, ultimo } } — o null si la base no contesta.
    avisosPorPersona: () => api("rpc/fn_avisos_por_persona", { metodo: "POST", cuerpo: {} })
      .then(filas => Object.fromEntries((filas || []).map(f => [f.usuario_id, { telefonos: Number(f.telefonos) || 0, ultimo: f.ultimo || "" }])))
      .catch(() => null),
    // Chat del equipo
    miUid: () => uid(),
    // (P7, 14-dic) `desde`: solo los creados desde esa hora (el sondeo del chat); sin él, todos
    leerMensajes: desde => leer(`mensajes?select=*${desde ? `&creado=gte.${encodeURIComponent(desde)}` : ""}&order=creado`),
    enviarMensaje: (texto, destinatarioId) =>
      insertar("mensajes", { texto, destinatario_id: destinatarioId || null, autor_id: uid() }),
    leerLecturas: () => leer(`chat_lecturas?select=*&usuario_id=eq.${uid()}`),
    // (P7, revisión) lo que la base mira para dejar ver los mensajes: si esta cuenta está activa y en el grupo (una fila, por su id)
    leerAccesoChat: () => leer(`perfiles?select=id,activo,en_grupo&id=eq.${uid()}`),
    marcarLeido: conv => api("chat_lecturas?on_conflict=usuario_id,conv", {
      metodo: "POST",
      cuerpo: { usuario_id: uid(), conv, visto: new Date().toISOString() },
      headers: { Prefer: "resolution=merge-duplicates,return=minimal" }
    }),
    crearGestion: fila => insertar("gestiones", { ...fila, autor_id: uid() }),
    cambiarGestion: (id, cambios) => actualizar(`gestiones?id=eq.${id}`, cambios),
    eliminarGestion: id => api(`gestiones?id=eq.${id}`, { metodo: "DELETE" }),
    // ---------- Estimador (solo dueño; se carga aparte, no pesa el arranque) ----------
    cargarEstimador: async () => {
      const [catalogo, escenarios, estimados, items,
             alias, config, generales, ensambles, ensambleItems, estEnsambles, horasTodas,
             recetas] =
        await Promise.all([
          leer("catalogo_items?select=*&order=orden").catch(() => []),
          leer("escenarios?select=*&order=id").catch(() => []),
          leer("estimados?select=*&order=creado.desc").catch(() => []),
          leer("estimado_items?select=*&order=orden").catch(() => []),
          leer("alias_takeoff?select=*").catch(() => []),
          leer("config_estimador?select=*").catch(() => []),
          leer("gastos_generales?select=*").catch(() => []),
          leer("ensambles?select=*&order=orden").catch(() => []),
          leer("ensamble_items?select=*").catch(() => []),
          leer("estimado_ensambles?select=*").catch(() => []),
          leer("horas?select=fecha,horas").catch(() => []),
          leer("lev_recetas?select=*").catch(() => [])
        ]);
      return { catalogo, escenarios, estimados, items, alias,
               // (v189) casi toda la config son números, pero la tabla de
               // consumibles es un JSON: un Number() a ciegas la convertía en
               // NaN y se perdía. Número si lo es; si no, el texto tal cual.
               config: Object.fromEntries(config.map(c => [c.clave,
                 (c.valor !== null && c.valor !== "" && Number.isFinite(Number(c.valor))) ? Number(c.valor) : c.valor])),
               generales, ensambles, ensambleItems, estEnsambles, horasTodas, recetas };
    },

    // ---------- Propuestas y cierre en la mesa (solo dueño) ----------
    // Las tres tablas llevan precios dentro y el candado es_dueno() de la base
    // ya deja fuera al equipo de campo.
    // (327, O-F23) sin_leer: las propuestas no se pudieron leer (sin señal). NO es «no hay»: quien llama no lo toma por una lista vacía
    // (v333) sus opciones, igual: llevan los precios y los pagos, y sin ellas la propuesta parecía no tener ninguno
    cargarPropuestas: async () => {
      let sin_leer = false;
      const [propuestas, opciones, textos, pendientes] = await Promise.all([
        leer("propuestas?select=*&order=creado.desc").catch(() => { sin_leer = true; return []; }),
        leer("propuesta_opciones?select=*&order=orden").catch(() => { sin_leer = true; return []; }),
        leer("textos_legales?select=*&vigente=is.true&order=clave").catch(() => []),
        leer("cobros_pendientes?select=*&resuelto=is.false&order=creado.desc").catch(() => [])
      ]);
      return { propuestas, opciones, textos, pendientes, sin_leer };
    },
    // (327, O-F23) lo guardado AHORA en las propuestas de una obra, justo antes de guardar encima. Si no se puede leer, lanza.
    // (O-F42 y O-F46) con el inglés, que otro aparato pudo corregir sin tocar la hoja, y los extras que marcó el cliente
    propuestasDeObra: proyectoId => leer(`propuestas?select=id,proyecto_id,estado,alcance_md,opcion_elegida_id,addons_elegidos,reparto_pct,alcance_en&proyecto_id=eq.${encodeURIComponent(proyectoId)}&order=id`),
    // v252: la base del precio (pricing_basis) es una columna nueva (etapa6/PRICING-BASIS.sql). Si todavía no está
    // puesta en la base, el guardado NO falla: se reintenta sin ese campo (la elección queda también en
    // alcance_decisiones, que ya existe).
    crearPropuesta: fila => sinColumnaNueva(f => insertar("propuestas", f), fila),
    cambiarPropuesta: (id, cambios) => actualizar(`propuestas?id=eq.${id}`, cambios),
    eliminarPropuesta: id => api(`propuestas?id=eq.${id}`, { metodo: "DELETE" }),
    // Las opciones van en una sola petición, no una por una
    crearOpciones: filas => (filas.length ? insertar("propuesta_opciones", filas) : Promise.resolve([])),
    // O-F8 (14-dic): las opciones de UNA propuesta, leídas de la base en el momento (para saber si tiene precio guardado
    // sin fiarse de lo que la app cargó antes). Si la lectura falla, lanza: quien llama no afirma nada.
    // (328, O-F41) con su texto y sus pagos: para compararlas con la hoja antes de guardar encima
    opcionesDePropuesta: propuestaId => leer(`propuesta_opciones?select=id,propuesta_id,letra,es_addon,titulo,alcance,no_incluye,precio,hitos_plan,orden&propuesta_id=eq.${Number(propuestaId)}&order=orden`),
    // O-F41 (328, 23-dic, Edgar): lo que hace falta para que el precio que ve el cliente cambie con el de la hoja. Quitar el PDF y soltar lo
    // elegido dicen en la misma orden «solo si no está firmado» y devuelven lo que cambió: si vuelve vacío, el cliente firmó y no se sigue.
    // los pagos de la ficha, recién leídos: con los que la app tenía cargados, un guardado que se cortó a la mitad los repetía
    hitosDeObra: proyectoId => leer(`hitos?select=id,titulo,condicion,monto,estado,orden&proyecto_id=eq.${encodeURIComponent(proyectoId)}&order=orden`),
    papelesDeObra: proyectoId => leer(`documentos?select=id,titulo,propuesta_id,pide_firma,firmado_el&proyecto_id=eq.${encodeURIComponent(proyectoId)}&order=id`),
    quitarPapelDelPortal: (id, titulo) => actualizar(`documentos?id=eq.${Number(id)}&firmado_el=is.null`, { pide_firma: false, portal: false, titulo }),
    devolverPapelAlPortal: (id, titulo) => actualizar(`documentos?id=eq.${Number(id)}`, { pide_firma: true, portal: true, titulo }),
    soltarEleccion: (propuestaId, mas) => actualizar(`propuestas?id=eq.${Number(propuestaId)}&estado=neq.firmada`,
      { opcion_elegida_id: null, addons_elegidos: null, total_aceptado: null, elegida_el: null, ...(mas || {}) }),
    cambiarOpcion: (id, cambios) => actualizar(`propuesta_opciones?id=eq.${Number(id)}`, cambios),
    borrarOpcion: id => api(`propuesta_opciones?id=eq.${Number(id)}`, { metodo: "DELETE" }),
    borrarOpciones: propuestaId => api(`propuesta_opciones?propuesta_id=eq.${propuestaId}`, { metodo: "DELETE" }),
    // ---------- La hoja de alcance ----------
    // Todo lo del alcance vive dentro de la propuesta, así que hereda su candado.
    guardarAlcance: (id, campos) => sinColumnaNueva(c => actualizar(`propuestas?id=eq.${id}`, c), campos),

    // La plantilla oficial vive en el almacén de la app, no en el teléfono:
    // así Edgar no tiene que elegir ningún archivo y todos usan la misma.
    // 13-oct (pliego §9.3): v3.10, con el modo servicio; 13-oct (tarde) v3.11 con el SOW ligero (las viejas se quedan en el almacén)
    // 14-oct (P199): v3.13 (la visita de la inspección de un servicio con permiso, «drop heights» solo con luminarias, el panel
    // con circuitos nuevos). Había que subirla al almacén antes de publicar la app (17-oct: nunca se subió; la reemplaza la v3.14).
    // 14-oct (corrección tras la segunda revisión, hallazgo 11): si la v3.13 todavía no está en el almacén (se publicó la app antes
    // de subirla), se usa la v3.12 de antes y la app lo avisa («uso la plantilla anterior»): nunca se queda sin contrato.
    // plantillaAnterior() dice si la última que se bajó fue la de respaldo.
    // 17-oct (revisión del 16-oct, obras-12 y obras-18): v3.14 = v3.13 + la 9.x del sitio sin circuitos existentes en obra nueva
    // (@si SIN_CIRCUITOS_EXISTENTES) y la 7.x de una sola movilización (@si UNA_MOVILIZACION). La v3.13 nunca se subió: se sube
    // la v3.14 (SOW_Template_v3.14.html, en plantillas/) ANTES de publicar la app. El respaldo sigue siendo la v3.12, la que está en
    // el almacén (con ella las marcas nuevas no existen y el papel sale como hoy).
    // 17-oct (tarde, pliego §11.6): v3.15 = v3.14 + la exclusión general de la hoja en el sitio de la de la casa, las luminarias de la
    // casa que no se repiten, la frase de la 7.1 del permiso solo cuando Max Power puede pedirlo y los planos nombrados en la §5. Se sube
    // la v3.15 (SOW_Template_v3.15.html, en plantillas/) ANTES de publicar la app; el respaldo sigue siendo la v3.12.
    // 20-oct (pliego §12.4 C.3): v3.16 = v3.15 + la §6 que no se parte, la firma de una empresa con «Title / Date», el título de la 7.6
    // según quién tramita la compañía de luz y la exclusión general la última. Se sube la v3.16 (SOW_Template_v3.16.html, en plantillas/)
    // ANTES de publicar la app; el respaldo sigue siendo la v3.12.
    // 9-dic (O-F7, Edgar dijo sí el 2-dic): v3.19 = v3.16 + la fila «Permit» (v3.17) + el aviso de la ley 713.015 en su propia página,
    // la frase del Notice to Owner que no promete de más y «Accepted» junto a la firma (v3.18) + la firma de Max Power sin el número de
    // licencia (v3.19). Se sube plantillas/SOW_Template_v3.19.html ANTES de publicar la app. Si no está, se usa la v3.16 (la que estaba)
    // y, si tampoco, la v3.12; con cualquiera de las dos la app lo avisa (plantillaAnterior, y Alcance.avisoPlantillaVieja al armar).
    plantillaSOW: async () => {
      const bajar = async ruta => {
        const firma = await firmarFotos([ruta]);
        const url = firma[ruta];
        if (!url) throw new Error("No encuentro la plantilla oficial en la app");
        const r = await fetch(url);
        if (!r.ok) throw new Error("No se pudo bajar la plantilla (" + r.status + ")");
        return r.text();
      };
      try { const t = await bajar("plantillas/SOW_Template_v3.19.html"); plantillaDeRespaldo = false; return t; }
      catch (e) {
        let t = null;
        // (9-dic) primero la que estaba hasta ahora (v3.16); si tampoco, la v3.12 de siempre
        try { t = await bajar("plantillas/SOW_Template_v3.16.html"); }
        catch {
          try { t = await bajar("plantillas/SOW_Template_v3.12.html"); } catch { /* sin las de respaldo, el error de la nueva */ }
        }
        if (t === null) throw e;
        plantillaDeRespaldo = true;
        return t;
      }
    },
    plantillaAnterior: () => plantillaDeRespaldo,

    // La llave del portal: si el proyecto ya tenía una, se respeta (no se
    // le cambia el enlace al cliente por debajo).
    llavePortal: async proyectoId => {
      const hay = await leer(`portal_llaves?select=*&proyecto_id=eq.${encodeURIComponent(proyectoId)}`).catch(() => []);
      if (hay && hay.length) return hay[0].token;
      const token = (crypto.randomUUID ? crypto.randomUUID() : String(Date.now())).replace(/-/g, "");
      await api("portal_llaves?on_conflict=proyecto_id", {
        metodo: "POST", cuerpo: { proyecto_id: proyectoId, token },
        headers: { Prefer: "resolution=merge-duplicates,return=minimal" }
      });
      return token;
    },

    // ---------- Levantamiento en sitio (solo dueño) ----------
    // Las tres tablas llevan precios dentro, así que el candado de la base
    // (es_dueno) ya deja fuera al equipo de campo. Aquí no hace falta filtrar.
    cargarLevantamientos: async () => {
      const [levantamientos, cuartos] = await Promise.all([
        leer("levantamientos?select=*&order=creado.desc").catch(() => []),
        leer("lev_cuartos?select=*&order=orden").catch(() => [])
      ]);
      return { levantamientos, cuartos };
    },
    // Sube el levantamiento entero por su llave_cliente: si ya estaba, se
    // actualiza; nunca se duplica. El teléfono manda, la nube copia.
    guardarLevantamiento: fila => api("levantamientos?on_conflict=llave_cliente", {
      metodo: "POST",
      cuerpo: { ...fila, autor_id: uid() },
      headers: { Prefer: "resolution=merge-duplicates,return=representation" }
    }),
    cambiarLevantamiento: (id, cambios) => actualizar(`levantamientos?id=eq.${id}`, cambios),
    eliminarLevantamiento: id => api(`levantamientos?id=eq.${id}`, { metodo: "DELETE" }),
    guardarCuarto: fila => api("lev_cuartos?on_conflict=llave_cliente", {
      metodo: "POST",
      cuerpo: fila,
      headers: { Prefer: "resolution=merge-duplicates,return=representation" }
    }),
    eliminarCuarto: id => api(`lev_cuartos?id=eq.${id}`, { metodo: "DELETE" }),
    // Los renglones del estimado que vinieron del levantamiento se borran
    // y se rehacen; los que Edgar puso a mano (origen 'manual') no se tocan.
    borrarItemsDeLevantamiento: estimadoId =>
      api(`estimado_items?estimado_id=eq.${estimadoId}&origen=eq.levantamiento`, { metodo: "DELETE" }),
    // Una sola petición con todos los renglones, no treinta y cinco seguidas
    crearItemsEstimado: filas => (filas.length ? insertar("estimado_items", filas) : Promise.resolve([])),
    // 28-nov (O-F11, pliego §3.8): crear SIN pedir la fila de vuelta (return=minimal), para todos: con el candado de leer del
    // equipo (DINERO-EQUIPO.sql parte A4) la base rechazaría al campo una fila que no puede leer. Nadie usa la fila devuelta.
    crearPuntos: filas => (filas.length ? insertarSinRespuesta("alcance_puntos", filas) : Promise.resolve([])),
    // No hay borrado de puntos por lote a propósito: 'alcance_puntos' no tiene
    // columna de origen, así que borrar por texto podría llevarse puntos que
    // Edgar escribió a mano. Al reconvertir, la app salta los que ya están.
    crearAlias: fila => insertar("alias_takeoff", fila),
    // valor va SIEMPRE como texto: la columna es text desde el e27 (antes era
    // numeric y por eso no se podía guardar la tabla de consumibles ni los
    // precios de referencia, que son JSON). Al leer se vuelve a número si lo es.
    guardarConfig: (clave, valor) => api("config_estimador", {
      metodo: "POST", cuerpo: { clave, valor: String(valor) },
      headers: { Prefer: "resolution=merge-duplicates,return=representation" }
    }),
    ponerEnsamble: fila => insertar("estimado_ensambles", fila),
    cambiarEnsambleQty: (id, cantidad) => actualizar(`estimado_ensambles?id=eq.${id}`, { cantidad }),
    cambiarEnsamblePies: (id, pies) => actualizar(`estimado_ensambles?id=eq.${id}`, { pies }),
    quitarEnsamble: id => api(`estimado_ensambles?id=eq.${id}`, { metodo: "DELETE" }),
    crearItemCatalogo: fila => insertar("catalogo_items", fila),
    // E0 · Anotar en el catálogo por qué un ítem vale $0 (y, si hace falta, su
    // precio). OJO: hasta ahora la app solo INSERTABA aquí. Si la base no tiene
    // permiso de UPDATE para este usuario, PostgREST no da error: devuelve 200
    // con una lista vacía, y la pantalla diría "guardado ✓" sobre una escritura
    // que nunca ocurrió. Por eso se mira lo que vuelve.
    cambiarItemCatalogo: async (id, cambios) => {
      const r = await actualizar(`catalogo_items?id=eq.${encodeURIComponent(id)}`, cambios);
      if (!Array.isArray(r) || !r.length)
        throw new Error("No se pudo guardar en el catálogo: falta el permiso de edición en la base.");
      return r;
    },
    actualizarOverhead: valor => actualizar("escenarios?id=in.(A,B,C)", { overhead_hh: valor }),
    // Editar un escenario (tarifas, cuadrilla, beneficios, profit) — solo el dueño
    cambiarEscenario: (id, cambios) => actualizar(`escenarios?id=eq.${encodeURIComponent(id)}`, cambios),
    crearEstimado: fila => insertar("estimados", fila),
    cambiarEstimado: (id, cambios) => actualizar(`estimados?id=eq.${id}`, cambios),
    // (P1, 17/12, rp2) cero_notas recién leído de la base, justo antes de escribirlo: otro aparato pudo cambiar otra
    // clave («S:…» o «R:conteo») después de que este cargó. Devuelve {id, cero_notas} o null si no está.
    leerNotasEstimado: async id => {
      const r = await api(`estimados?select=id,cero_notas&id=eq.${encodeURIComponent(id)}`);
      return Array.isArray(r) && r.length ? r[0] : null;
    },
    // (N34-B) las corridas y el estado recién leídos, justo antes de marcar «usar las vueltas dibujadas»: Planos u otro
    // aparato pudo cambiarlas después de que este cargó. Devuelve {id, estado, corridas} o null si no está.
    leerCorridasEstimado: async id => {
      const r = await api(`estimados?select=id,estado,corridas&id=eq.${encodeURIComponent(id)}`);
      return Array.isArray(r) && r.length ? r[0] : null;
    },
    // (N34-B) cambia el estimado solo si sigue en ese estado: si otro aparato lo congeló o lo hizo obra en medio, devuelve [] y no toca nada
    cambiarEstimadoEn: (id, estado, cambios) => actualizar(`estimados?id=eq.${encodeURIComponent(id)}&estado=${estado === null || estado === undefined ? "is.null" : "eq." + encodeURIComponent(estado)}`, cambios),
    // (N34-B) el estimado entero recién leído, justo antes de congelar su número. Devuelve la fila o null si no está.
    leerEstimado: async id => {
      const r = await api(`estimados?select=*&id=eq.${encodeURIComponent(id)}`);
      return Array.isArray(r) && r.length ? r[0] : null;
    },
    // (v336) el estimado con sus renglones, sus ensambles y las obras que nacieron de él, recién leídos: al tocar «Convertir» o «Añadir»
    // y otra vez antes de guardar. null si ya no está. Si algo no se puede leer, lanza: no es lo mismo que «no hay».
    leerEstimadoEntero: async id => {
      const k = encodeURIComponent(id);
      const [filas, items, ensambles, obras] = await Promise.all([api(`estimados?select=*&id=eq.${k}`),
        leer(`estimado_items?select=*&estimado_id=eq.${k}&order=orden`), leer(`estimado_ensambles?select=*&estimado_id=eq.${k}`),
        leer(`proyectos?select=id,nombre&ref=eq.EST-${k}&order=id`)]);
      return Array.isArray(filas) && filas.length ? { fila: filas[0], items, ensambles, obras } : null;
    },
    // (v336) lo que ya hay guardado de una obra (para no repetir un pago, un punto o el contrato), y los estimados que tiene unidos (para no
    // tomar por de uno lo que es de otro). null si no está; si no se puede leer, lanza
    leerObraEntera: async id => {
      const k = encodeURIComponent(id);
      const [obras, fin, hitos, puntos, papeles, estimados] = await Promise.all([api(`proyectos?select=id,nombre,ref,horas_estimadas&id=eq.${k}`),
        api(`finanzas_proyecto?select=contrato,presupuesto_materiales&proyecto_id=eq.${k}`), leer(`hitos?select=id,titulo,monto,orden&proyecto_id=eq.${k}&order=id`),
        leer(`alcance_puntos?select=id,texto,orden&proyecto_id=eq.${k}&order=id`), leer(`documentos?select=id,url,ruta&proyecto_id=eq.${k}&order=id`),
        leer(`estimados?select=id,nombre,estado,bid_final,cero_notas&proyecto_id=eq.${k}&order=id`)]);
      return Array.isArray(obras) && obras.length ? { obra: obras[0], fin: fin[0] || null, hitos, puntos, papeles, estimados } : null;
    },
    // (v336) la libreta del guardado a medias (cero_notas.enObra) se escribe solo si la que hay sigue siendo la de la ficha t (null: no hay
    // ninguna) y el estimado no es ya una obra: de dos aparatos, pasa uno. El otro recibe [] y no toca nada.
    apuntarEnObra: (id, notas, t) => actualizar(`estimados?id=eq.${encodeURIComponent(id)}&or=(estado.is.null,estado.neq.convertido)&cero_notas->enObra->>t=${t ? "eq." + encodeURIComponent(t) : "is.null"}`, { cero_notas: notas }),
    // (P1, 17/12, rp2) los renglones de la revisión del conteo de un estimado, recién leídos (antes de crear otro)
    itemsRevisionDe: id => leer(`estimado_items?select=id,estimado_id,item,origen&estimado_id=eq.${encodeURIComponent(id)}&origen=eq.revision-conteo`),
    eliminarEstimado: id => api(`estimados?id=eq.${id}`, { metodo: "DELETE" }),
    crearItemEstimado: fila => insertar("estimado_items", fila),
    cambiarItemEstimado: (id, cambios) => actualizar(`estimado_items?id=eq.${id}`, cambios),
    eliminarItemEstimado: id => api(`estimado_items?id=eq.${id}`, { metodo: "DELETE" }),
    crearHito: fila => insertar("hitos", fila),
    // Marcar un hito cobrado / facturado / pendiente sin tocar SQL
    cambiarHito: (id, cambios) => actualizar(`hitos?id=eq.${id}`, cambios),
    eliminarHito: id => api(`hitos?id=eq.${id}`, { metodo: "DELETE" }),
    // Marcar una factura pagada (o devolverla a sin pagar) sin tocar SQL
    cambiarFactura: (id, cambios) => actualizar(`facturas?id=eq.${id}`, cambios),
    // (C-P3 paquete B, 9-dic) Marcar una factura cobrada SOLO SI SIGUE SIN COBRAR: devuelve la fila
    // que cambió, o [] si ya estaba marcada (la marcó Contabilidad al entrar su pago, y ya subió
    // «Cobrado»: la app no ofrece sumarlo otra vez)
    cobrarFactura: id => actualizar(`facturas?id=eq.${id}&pagada=not.is.true`, { pagada: true }),
    // Las facturas de un hito, recién leídas (¿ya está cobrada la suya?; con su monto: ¿«Cobrado»
    // de la obra llega a lo que suman sus facturas cobradas?)
    facturasDeHito: hito => leer(`facturas?select=id,num,monto,pagada,cobrado,estado&hito_id=eq.${hito}`),
    cambiarPerfil: (id, cambios) => actualizar(`perfiles?id=eq.${id}`, cambios),
    crearPunto: fila => insertarSinRespuesta("alcance_puntos", fila),
    cambiarPunto: (id, cambios) => actualizar(`alcance_puntos?id=eq.${id}`, cambios),
    eliminarPunto: id => api(`alcance_puntos?id=eq.${id}`, { metodo: "DELETE" }),
    crearRecibo: fila => insertar("recibos", { ...fila, autor_id: uid() }),
    cambiarRecibo: (id, cambios) => actualizar(`recibos?id=eq.${id}`, cambios),
    eliminarRecibo: id => api(`recibos?id=eq.${id}`, { metodo: "DELETE" }),
    // Un recibo no se borra: se anula con su motivo (y vuelve igual, con motivo).
    anularRecibo: (id, motivo) => api("rpc/fn_recibo_anular", { metodo: "POST", cuerpo: { p_id: Number(id), p_motivo: motivo } }),
    desanularRecibo: (id, motivo) => api("rpc/fn_recibo_desanular", { metodo: "POST", cuerpo: { p_id: Number(id), p_motivo: motivo } }),
    crearDocumento: fila => insertar("documentos", fila),
    subirDocumento,
    rutaMini,
    subirMiniatura,
    tokenSesion: () => (sesion ? sesion.access_token : null),
    // El asistente: manda la conversación al cerebro con el token del
    // usuario. El cerebro mira ese token para saber quién pregunta y qué
    // puede ver (el equipo nunca recibe dinero).
    // (26/09, cerebro v30) Un trabajo largo sigue en varias llamadas: la
    // plataforma corta cada una a los 150 s, así que el cerebro guarda por
    // dónde va y contesta { sigue }. Aquí se vuelve a llamar sola, hasta 10
    // veces (~15 min), y alAvanzar(r) le dice a la pantalla por dónde va.
    // (29-sep, B.3) contexto: { pantalla, proyecto_id, propuesta_id, idioma } —
    // en qué pantalla está y qué obra tiene abierta. Viaja con la pregunta (y con
    // cada «sigue», por si el cerebro lo necesita al retomar).
    async preguntarAsistente(mensajes, alAvanzar, contexto) {
      if (!sesion) throw new Error("Sin sesión");
      const llamar = async cuerpo => {
        const pide = () => fetch(`${SB.url}/functions/v1/cerebro?accion=asistente`, {
          method: "POST",
          headers: { "Content-Type": "application/json", Authorization: `Bearer ${sesion.access_token}` },
          body: JSON.stringify(cuerpo)
        });
        let r = await pide();
        if (r.status === 401) {
          // el token pudo haber caducado: se refresca y se reintenta una vez
          await refrescar();
          r = await pide();
          if (!r.ok) throw new Error("No se pudo conectar con el asistente");
          return r.json();
        }
        if (!r.ok) throw new Error("El asistente no respondió (" + r.status + ")");
        return r.json();
      };
      const ctx = contexto && typeof contexto === "object" ? {
        pantalla: String(contexto.pantalla || "").slice(0, 40) || null,
        proyecto_id: contexto.proyecto_id ? String(contexto.proyecto_id).slice(0, 80) : null,
        propuesta_id: Number.isInteger(contexto.propuesta_id) ? contexto.propuesta_id : null,
        idioma: contexto.idioma === "en" ? "en" : "es",
        // 14-oct (pliego §10.10): «Cuéntale el trabajo» va en modo «redactar» (la IA escribe la hoja); sin modo, el chat de siempre
        ...(contexto.modo === "redactar" ? { modo: "redactar" } : {})
      } : null;
      let res = await llamar(ctx ? { mensajes, contexto: ctx } : { mensajes });
      for (let i = 0; i < 10 && res && res.sigue; i++) {
        if (typeof alAvanzar === "function") { try { alAvanzar(res); } catch (e) { /* la pantalla no frena el trabajo */ } }
        res = await llamar(ctx ? { trabajo: res.sigue, contexto: ctx } : { trabajo: res.sigue });
      }
      if (res && res.sigue) return { respuesta: "Esto me está llevando demasiado. Lo que alcancé lo recuerdo: dime «sigue» y continúo, o pregúntamelo por partes." };
      return res;
    },
    // La IA decide el reparto de los pagos de un estimado (función «reparto»).
    // Solo viajan porcentajes, horas, tamaño y el trabajo sin precios.
    async decidirReparto(cuerpo) {
      if (!sesion) throw new Error("Sin sesión");
      const llamar = () => fetch(`${SB.url}/functions/v1/reparto`, {
        method: "POST",
        headers: { "Content-Type": "application/json", Authorization: `Bearer ${sesion.access_token}` },
        body: JSON.stringify(cuerpo)
      });
      let r = await llamar();
      if (r.status === 401) { await refrescar(); r = await llamar(); }
      const j = await r.json().catch(() => ({}));
      if (!r.ok || j.error) {
        const e = new Error(j.error === "reparto_invalido" ? "La IA no dio un reparto que cumpla tus reglas" + (j.detalle ? ": " + j.detalle : "")
          : j.error === "dinero_en_el_pedido" ? "El pedido llevaba un monto (no se mandó)"
          : "La IA no contestó (" + (j.error || r.status) + ")");
        e.codigo = j.error || String(r.status);
        throw e;
      }
      return j;
    },
    pedirAlCerebro,
    // El lector: «pide y recoge». Se pidió con accion=leer y aquí se recoge por
    // la huella, cada pocos segundos, hasta que la lectura esté hecha.
    leerLectura: huella => pedirAlCerebro("lectura", { huella }, { ms: 20000 }),
    // Lo que lleva gastado el asistente este mes (mes de Florida) y el tope.
    // Si las tablas del lector todavía no están pegadas, devuelve null y la
    // pantalla simplemente no enseña la fila: nunca frena nada.
    gastoDelAsistente: async mes => {
      try {
        const [filas, ajustes] = await Promise.all([
          leer(`asistente_costo_mes?select=accion,llamadas,centavos&mes=eq.${encodeURIComponent(mes)}`),
          leer("asistente_ajustes?select=clave,valor")
        ]);
        if (!Array.isArray(filas) || !Array.isArray(ajustes)) return null;
        const A = Object.fromEntries(ajustes.map(a => [a.clave, Number(a.valor)]));
        return {
          centavos: filas.reduce((s, f) => s + (Number(f.centavos) || 0), 0),
          llamadas: filas.reduce((s, f) => s + (Number(f.llamadas) || 0), 0),
          tope: Number(A.tope_mes_centavos) || 0,
          aviso_pct: Number(A.aviso_pct) || 80
        };
      } catch { return null; }
    },
    // O-F15 C (22-dic): lo que se le dice al dueño ANTES de mandar el aviso de firma, leído en el momento: la función «correo» manda
    // al email que haya EN LA BASE, no al de esta pantalla, y no mira si el contrato pasó a ser con el contratista (eso lo frena la
    // app). La propuesta, solo para saber si el papel es una orden de cambio.
    async datosAvisoFirma(proyectoId, propuestaId) {
      const [obras, propuestas] = await Promise.all([
        leer(`proyectos?select=id,nombre,direccion,cliente_email,contratista_id,contratista_modo&id=eq.${encodeURIComponent(proyectoId)}`),
        propuestaId ? leer(`propuestas?select=id,alcance_decisiones&id=eq.${Number(propuestaId)}`) : []
      ]);
      return { obra: (obras || []).find(x => x.id === proyectoId) || null,
               propuesta: (propuestas || []).find(x => Number(x.id) === Number(propuestaId)) || null };
    },
    // El cartero de email (función «correo»): solo el dueño
    async pedirCorreo(accion, cuerpo) {
      if (!sesion) throw new Error("Sin sesión");
      const tirar = async () => fetch(`${SB.url}/functions/v1/correo?accion=${accion}`, {
        method: "POST",
        headers: { "Content-Type": "application/json", Authorization: `Bearer ${sesion.access_token}` },
        body: JSON.stringify(cuerpo || {})
      });
      let r = await tirar();
      if (r.status === 401) { await refrescar(); r = await tirar(); }
      if (r.status === 404 || r.status === 405) throw Object.assign(new Error("El cartero de email todavía no está subido a la nube"), { codigo: "no_subido" });
      const j = await r.json().catch(() => ({}));
      if (!r.ok || j.error) {
        const e = String(j.error || r.status);
        // O-F15 C: del aviso de firma sale solo el código (el detalle puede traer jerga del servidor); el texto lo pone la app
        if (accion === "avisar_firma") throw Object.assign(new Error("No se pudo mandar el aviso"), { codigo: e });
        if (e === "sin_llave") throw new Error("Al cartero le falta su llave (RESEND_API_KEY) en la nube");
        if (e === "sin_email") throw new Error("El proyecto no tiene email del cliente");
        if (e === "sin_portal") throw new Error("Este proyecto no tiene portal del cliente todavía");
    if (e === "sin_contratista") throw new Error("Ese contratista no está en la libreta");
    if (e === "contratista_apagado") throw new Error("Ese contratista está apagado; enciéndelo antes de invitarlo");
    if (e === "avisos_apagados") throw new Error("A ese contratista le tienes los avisos apagados");
    if (e === "obra_de_otro") throw new Error("Esa obra no es de ese contratista");
    if (e === "sin_dinero") throw new Error("Esa obra la paga el dueño: al contratista no se le manda nada de dinero");
    if (e === "sin_obra") throw new Error("Falta decir de qué obra es el aviso");
        if (e === "no_autorizado") throw new Error("Esto solo lo puede usar el dueño");
        if (e === "resend") throw new Error("El servicio de correo lo rechazó: " + (j.detalle || ""));
        throw new Error("No se pudo mandar el correo: " + (j.detalle || e));
      }
      try { window.dispatchEvent(new CustomEvent("mxp:correo")); } catch { /* nada: la historia de la ficha (O-H14) se refresca al abrirla */ }
      return j;
    },
    crearDocEmpresa: fila => insertar("documentos_empresa", fila),
    cambiarDocEmpresa: (id, cambios) => actualizar(`documentos_empresa?id=eq.${id}`, cambios),
    eliminarDocEmpresa: id => api(`documentos_empresa?id=eq.${id}`, { metodo: "DELETE" }),
    subirFoto,
    firmarFotos,
    crearFoto: fila => insertar("fotos", { ...fila, autor_id: uid() }),
    // 335: ¿la base ya tiene la etiqueta de las fotos (Antes, Trabajando, Terminado, Problema)? true o false; null = no se pudo saber
    hayEtiquetaFotos: () => api("fotos?select=etiqueta&limit=1").then(() => true)
      .catch(e => e && (e.codigo === "42703" || e.codigo === "PGRST204") ? false : null),
    // 335: mis horas de ese día como están ahora en la base (Edgar o el asistente pudieron apuntarlas mientras se escribía el reporte)
    misHorasDe: fecha => api(`horas?select=id,fecha,proyecto_id,horas,notas,llave_cliente&usuario_id=eq.${uid()}&fecha=eq.${fecha}`)
      .then(f => (Array.isArray(f) ? f : []).map(h => ({ id: h.id, proyecto: h.proyecto_id, horas: Number(h.horas) || 0, notas: h.notas || "", llave: h.llave_cliente || null }))),
    // 335: ¿esa fila mía ya entró? Con mala señal la base la guarda y la respuesta se pierde: se mira antes de repetirla. `desde`: cuándo se
    // apuntó; una igual de antes (con diez minutos de margen) es otra. Un pendiente que no lo dice: solo los que siguen abiertos
    yaEntro: (tabla, iguales, desde) => api(`${tabla}?select=id&autor_id=eq.${uid()}&limit=1${Object.entries(iguales)
      .map(([c, v]) => v === null || v === undefined ? `&${c}=is.null` : `&${c}=eq.${encodeURIComponent(v)}`).join("")}${
      Date.parse(desde || "") ? `&creado=gte.${new Date(Date.parse(desde) - 600000).toISOString()}` : tabla === "pendientes" ? "&resuelto=is.false" : ""}`).then(f => Array.isArray(f) && f.length > 0),
    crearInspeccion: fila => insertar("inspecciones", fila),
    cambiarInspeccion: (id, cambios) => actualizar(`inspecciones?id=eq.${id}`, cambios),
    eliminarInspeccion: id => api(`inspecciones?id=eq.${id}`, { metodo: "DELETE" }),
    crearMaterial: fila => insertar("materiales", { ...fila, autor_id: uid() }),
    cambiarMaterial: (id, cambios) => actualizar(`materiales?id=eq.${id}`, cambios),
    eliminarMaterial: id => api(`materiales?id=eq.${id}`, { metodo: "DELETE" }),
    // Guarda (o actualiza) el presupuesto de materiales de un proyecto
    guardarPresupuesto: (proyectoId, monto) => api("finanzas_proyecto", {
      metodo: "POST",
      cuerpo: { proyecto_id: proyectoId, presupuesto_materiales: monto },
      headers: { Prefer: "resolution=merge-duplicates,return=representation" }
    }),
    // ¿Está puesto el candado que le quita los montos a los avisos del
    // teléfono? La función es_activo() nace en el mismo SQL que ese
    // candado, así que si contesta, el candado está. Si no, mejor no
    // dejar que el equipo encienda los avisos todavía.
    avisosSinDinero: () => api("rpc/es_activo", { metodo: "POST", cuerpo: {} })
      .then(() => true).catch(() => false),
    // Cambia una casilla de finanzas del proyecto (por ejemplo "cobrado",
    // que es la que cuadra la app con el banco)
    // (v336) era: el contrato que se leyó. Con él, cambia solo si sigue siendo ese; si otro aparato lo movió, devuelve [] y no toca nada
    cambiarFinanzas: (proyectoId, cambios, era) =>
      actualizar(`finanzas_proyecto?proyecto_id=eq.${encodeURIComponent(proyectoId)}${era === undefined ? "" : `&contrato=${era === null ? "is.null" : "eq." + era}`}`, cambios),
    // (9-dic) «Cobrado» de la obra recién leído de la base (el de la pantalla puede ser de antes de
    // que Contabilidad lo subiera). null si no hay fila o no se sabe
    cobradoDeObra: proyectoId =>
      leer(`finanzas_proyecto?select=cobrado&proyecto_id=eq.${encodeURIComponent(proyectoId)}`)
        .then(f => Array.isArray(f) && f[0] && f[0].cobrado !== null && f[0].cobrado !== undefined ? Number(f[0].cobrado) : null),
    // Guarda (o actualiza) el costo por hora de un trabajador
    guardarCosto: (usuarioId, costoHora) => api("costos_equipo", {
      metodo: "POST",
      cuerpo: { usuario_id: usuarioId, costo_hora: costoHora },
      headers: { Prefer: "resolution=merge-duplicates,return=representation" }
    }),
    crearEvento: fila => insertarSinRespuesta("eventos", { ...fila, autor_id: uid() }),
    eliminarEvento: id => api(`eventos?id=eq.${id}`, { metodo: "DELETE" }),
    // Cerrar un día del calendario: hecho, cancelado o de vuelta a programado
    // O-F48: si cambia el título en español y no llega un inglés nuevo, el inglés viejo se vacía: es el que lee el cliente en su
    // portal y se quedaría diciendo lo de antes. (La rutina de la madrugada traduce los que están vacíos.)
    cambiarEvento: (id, cambios) => {
      if (cambios && "titulo" in cambios) {
        const antes = ((crudo && crudo.eventos) || []).find(e => e && String(e.id) === String(id));
        const mismoTitulo = !!antes && antes.titulo === cambios.titulo;
        const inglesIgual = !("titulo_en" in cambios) || (!!antes && (antes.titulo_en || "") === (cambios.titulo_en || ""));
        if (!mismoTitulo && inglesIgual) cambios = { ...cambios, titulo_en: null };
      }
      return actualizar(`eventos?id=eq.${id}`, cambios);
    },
    crearPendiente: fila => insertarSinRespuesta("pendientes", { ...fila, autor_id: uid() }),
    // v282 (pliego §13 E6): «Ya lo miré» en lo de QuickBooks por mirar (solo el dueño: la tabla es solo suya)
    resolverCobroQB: id => actualizar(`cobros_pendientes?id=eq.${Number(id)}&resuelto=is.false`,
      { resuelto: true, resuelto_el: new Date().toISOString() }),
    cambiarPendiente: (id, cambios) => actualizar(`pendientes?id=eq.${id}`, cambios),
    resolverPendiente: id => actualizar(`pendientes?id=eq.${id}`,
      { resuelto: true, resuelto_por: uid(), resuelto_el: new Date().toISOString() }),
    reabrirPendiente: id => actualizar(`pendientes?id=eq.${id}`,
      { resuelto: false, resuelto_por: null, resuelto_el: null }),
    eliminarPendiente: id => api(`pendientes?id=eq.${id}`, { metodo: "DELETE" })
  };
})();
