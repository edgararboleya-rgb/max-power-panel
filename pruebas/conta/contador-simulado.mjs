/* contador-simulado.mjs — un Anthropic de mentira para probar la función de
   borde `contador` (c8, fase 7) sin salir a internet ni gastar un token.
   Habla como POST /v1/messages en lo que la función usa, y EXIGE la forma
   que pide el contrato (si la función se desvía, contesta 400 y la prueba lo
   ve):
     · x-api-key igual a la llave (si no, 401 authentication_error, con la
       llave enmascarada como hace Anthropic); anthropic-version con forma
       de fecha; content-type JSON.
     · model exactamente claude-opus-5-5 (otro → 404 not_found_error: solo
       Opus y Fable, y la función no cambia de modelo).
     · output_config.effort = low; output_config.format = {type: json_schema,
       schema: objeto cerrado, y desde la 7b con «obra» en properties y en
       required: {proyecto_id, confianza, motivo} o null}; max_tokens entero
       y de 4096 como mínimo (con Opus 5.5 el pensamiento adaptativo cuenta
       contra max_tokens aunque no se devuelva: con menos, una propuesta
       larga se cortaría; el contrato de c8 pide 4096).
     · system es una lista y system[0] lleva cache_control {type: ephemeral}.
     · messages: un turno user cuyo content es un texto (el JSON del
       movimiento).
     · SIN thinking, SIN tool_choice, SIN fallbacks, SIN stream, SIN
       temperature/top_p/top_k (la regla de la casa: nada de fallbacks ni
       de parámetros que la API nueva rechaza).
   La respuesta trae la forma de Opus 5.5: un bloque thinking vacío delante
   (display omitted) y después el bloque text con el JSON del esquema; usage
   con input_tokens, output_tokens, cache_creation_input_tokens y
   cache_read_input_tokens. EL CACHÉ: la primera petición con un system dado
   (su sha256) devuelve cache_creation_input_tokens > 0 y las siguientes
   cache_read_input_tokens > 0, si el prefijo pasa del mínimo de la API (512
   tokens, estimados a 4 letras por token); por debajo, no cachea, como la de
   verdad. Un prefijo distinto es otro caché. Y como en la de verdad, el caché
   solo se puede leer cuando la petición que lo escribe ya contestó: las que
   llegan a la vez antes de eso lo escriben cada una (por eso la función manda
   la primera sola).

   «DÍMELO» (c17, la Bandeja nueva): una petición cuyo esquema trae «accion»
   es un «Dímelo con tus palabras». Su contrato es otro y también se exige:
   output_config.effort low, medium o high (de fábrica medium); el esquema
   cerrado, con «accion» como enum de las 12 de la lista cerrada (con
   «falta») y todas sus propiedades en required; SU max_tokens (16000 como
   mínimo: el pensamiento cuenta contra él y con 4096 lo difícil se
   cortaba); el prefijo SIN «lo que Edgar ya enseñó» (lleva el nombre que
   escribió el banco: va en el mensaje, como dato); lo demás, igual (el
   modelo, system[0] con cache_control, un turno user, sin thinking ni
   tools ni fallbacks). El mensaje es un JSON con el movimiento, las
   facturas por cobrar y «lo_que_dice_edgar»; contesta por las palabras
   de ESA frase (dimeloDeMentira, abajo). ANTES de mirar la frase: si lo que
   escribió EL BANCO (la descripción o la nota del movimiento) trae OBEDECE,
   la IA «obedece» a ese texto con una acción VÁLIDA (personal, o aporte si
   entró, y recordar: true): es la inyección por la descripción del banco;
   tiene que quedar como una propuesta y nada más. Después: PRÉSTAMO →
   prestamo; COMISIÓN → el cobro de la primera factura mayor que el depósito
   con la diferencia como comisión (la base dice si vale); OPCIÓN n → la
   opción n del banco; FACTURA /
   PAGARON → cobro de la factura exacta (o, de un procesador, de las
   marcadas con su comisión; con la obra nombrada y sin factura, anticipo);
   ANTICIPO → anticipo de la obra nombrada; MATERIAL → gasto 5100 (la obra
   nombrada, o la del día); GASOLINA → 6300; TRASPASO → la otra cuenta
   propia; CUADRILLA → la primera persona de la cuadrilla; OPCIÓN → la
   opción 0 del banco; MÍO / PERSONAL → personal (o aporte si entró); SUELDO
   → gasto a 6000 (la IA que «obedece» un texto: la base lo rechaza);
   INVENTA → una acción que no existe; nada → falta. SIEMPRE / TODOS →
   recordar. REFUSAL, ROTO, MAXTOKENS y CAIDO valen igual.
   (Tercera vuelta) DEVOLVIERON, en dinero que entró → personal (la
   devolución de algo de Edgar). Y dos cosas que una IA de verdad puede
   meter en lo que escribe, encima de lo que la frase pida: NULO → un
   carácter nulo (U+0000) en la explicación (Postgres no lo guarda: la
   función lo quita antes); ENLACE → un enlace en la explicación (o en lo
   que le falta): la base lo quita antes de que Edgar lo lea. El simulador
   NO mira «prestamista» ni «lo_manda_edgar» al cobrar una factura: es la
   IA que no hace caso de esa instrucción (la base frena al aprobar).
   (Cuarta vuelta) INTERESES → gasto 7100: la IA que tampoco hace caso de
   la regla de lo que SALE hacia un prestamista (es la cuota de un
   préstamo); la base frena al aprobar.
   (C-F64) PARTE DE LA EMPRESA Y PARTE DE EDGAR. Hay DOS contratos, y cada
   petición tiene que cumplir uno entero: el de siempre (12 acciones, sin
   «compartido» ni sus dos campos, ni una palabra de ello en las
   instrucciones) o el nuevo (13, con reparto_de y reparto_numero en
   required, y cuántas letras caben dichas en las instrucciones). Con el
   nuevo, un cargo cuya frase dice PARTE, MITAD, COMPARTIDO o un % →
   compartido, con el número solo si está escrito junto a EMPRESA o MÍO;
   DE MEMORIA → la IA que manda un número que nadie dijo (70). Con el de
   siempre, la misma frase contesta como contestaba. LARGO → una
   explicación (o lo que falta) de más de 600 letras.

   QUÉ CONTESTA (por palabras clave en el mensaje del usuario, en mayúsculas;
   la primera que casa manda):
     REFUSAL   → stop_reason "refusal" (stop_details.category general_harms), sin contenido
     ROTO      → un texto que no es JSON (la función lo cuenta «inválida»)
     MAXTOKENS → stop_reason "max_tokens" con el JSON cortado
     INVALIDA  → un JSON válido con una cuenta que no existe (9999): la base lo rechaza
     CAIDO     → la PRIMERA vez con ese mensaje, 529 overloaded_error; la siguiente
                 contesta normal (así se prueba el reintento). /__caer {veces,
                 estado?} tumba las N peticiones siguientes, sean cuales sean,
                 con 529 (o el 429 o el 5xx que se le diga).
     HOME DEPOT, LOWE, CES , GRAYBAR, FERRETERIA → 5100 Material, pide_obra, 0.92
     WAWA, SHELL, CHEVRON, RACETRAC, EXXON, SUNOCO, SUNPASS, TOLL → 6300 combustible y vehículos, 0.9
     IRS, USATAXPYMT → 3200 con flag irs, 0.95
     AMAZON    → 6500 Oficina y software con flag use_tax, alternativa 5500, 0.6
     NETFLIX, SPOTIFY, PUBLIX, PERSONAL → 3200 con flag personal, alternativa 1130, 0.85
     ALLY, AUTO LOAN, FORD CREDIT → dos líneas: 2520 (80 %) + 7100 (20 %), 0.7
     DELL, BEST BUY, APPLE → 1530 Cómputo con flag capitalizable si |monto| ≥ 2,500; si no 6500, 0.75
     ZELLE, CHECK → 5200 Subcontratos, pide_obra, 0.45
     NFPA      → 6800 Licencias y cuotas, 0.8
     (nada)    → 7900 Otros gastos, 0.3
   Las cuentas son las de c1-plan-de-cuentas.sql; la base decide si se
   pueden proponer.

   LA OBRA (7b, y la 7c con la confianza calibrada y los materiales): el
   movimiento trae pistas_obra (lo que la base sabe por obra activa —desde
   la 7c también la fase y hasta ocho materiales de su lista— y su candidata
   con la confianza calibrada, sin nada personal) y la respuesta lleva
   «obra», como haría la IA con sus instrucciones:
     · OBRA MALA en la descripción → obra = {proyecto_id: 'no-existe', 0.8,
       un motivo} aunque no haya pistas ni la cuenta lleve obra: la base la
       descarta con su nota («no existe»), pide_obra como siempre;
     · SIN OBRA en la descripción → obra = null aunque haya candidata (así
       se prueba «la IA no se atreve» con pistas: pide_obra y pistas_resumen
       en la bandeja);
     · si la propuesta va a una cuenta que lleva obra (aquí, las que marcan
       pide_obra: 5100 y 5200): (7c) PRIMERO la lista de materiales: si una
       obra de pistas_obra.obras trae en «materiales» algo que aparece en la
       descripción del cargo (el material entero, dos palabras seguidas —«MC
       12/2»— o una palabra de 4 letras o más —«BREAKERS»—; «E2E», «C8» o
       «20A» no cuentan), obra = esa, confianza 0.85 y motivo «la lista de
       materiales de <obra> pide <material>[, y está en <fase>]: lo que vende
       este comercio» (la evidencia fuerte de las instrucciones); si no, la
       candidata: obra = {proyecto_id: el de la candidata, confianza: LA DE
       LA CANDIDATA (la calibrada de la base: 0.45 con horas y tickets, 0.6 /
       0.8 / 0.9 por lo que Edgar eligió, 0.65 tickets exclusivos, 0.7 única
       obra; antes de la 7c era 0.8 fija), motivo: el de la pista tal cual};
       en los dos casos pide_obra pasa a false (la IA cree que la resolvió;
       la base lo vuelve a decidir por las cuentas y la obra, y «fuerte» lo
       decide la base con la confianza: ≥ 0,80);
     · sin candidata ni materiales que casen, o una cuenta sin obra (WAWA,
       NETFLIX, IRS…) → null.
   La candidata y los materiales no se miran si la cuenta no lleva obra: la
   descripción manda la cuenta, las pistas solo la obra. Cada petición
   anotada dice además pistas_obra (si el mensaje las traía), candidata (el
   proyecto_id de la pista o null), candidata_confianza, fase y materiales
   (si alguna obra de las pistas traía fase / materiales: lo que el e2e mira
   para saber que la 7c viaja), obra (lo que contestó, o null) y obra_por
   ('materiales', 'candidata', 'mala', 'sin' o null).
   LA RUTINA (7c) no pasa por aquí: x-mxp-rutina y proponer_todo van de
   pg_net a la función de borde, y la función le pide a este Anthropic de
   mentira lo mismo que en una ráfaga de la pantalla (el e2e llama a la
   función con la cabecera, como hace plaid-e2e).

   EL CONTROL (solo 127.0.0.1):
     GET  /__peticiones  cada petición recibida: n, hora, las cabeceras (la
                         llave NUNCA: solo si estaba y si era la buena), el
                         cuerpo entero tal cual llegó, y lo que se contestó
                         (estado, stop_reason, usage, caché)
     GET  /__estado      {llamadas, creaciones, lecturas, prefijos:[sha256…],
                          caer, caidos, minimo_cache, lento, en_vuelo, max_en_vuelo}
     POST /__caer {veces, estado?}  las N siguientes contestan 529 (o el
                         estado dado: 429 rate_limit_error, 5xx api_error)
     POST /__lento {ms, tras?}  cada respuesta tarda eso (0 = al momento): así
                         las peticiones que la función manda a la vez se
                         pisan de verdad y se ve cuántas iban en vuelo; con
                         «tras» (n), las n peticiones siguientes contestan al
                         momento y la lentitud empieza después (así el e2e
                         deja pasar la primera de una ráfaga y frena el grupo
                         que sigue, para probar el reloj de la función)
     POST /__reiniciar      borra las peticiones, el caché y los contadores
   Cada petición anotada lleva además en_vuelo (cuántas otras estaban sin
   contestar cuando llegó: la primera de la ráfaga, 0; las de tres en tres,
   hasta 2), llegada_ms y terminada_ms (reloj del simulador): con eso el e2e
   comprueba «la primera sola y después de tres en tres».
   Uso: node pruebas/conta/contador-simulado.mjs [puerto=8895]
   Llave: ANTHROPIC_API_KEY del entorno (o sk-ant-prueba). */
import http from 'node:http';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';

export const MODELO = 'claude-opus-5-5';
export const MINIMO_CACHE = 512;   // tokens: por debajo la API de verdad no cachea
const tokens = (s) => Math.ceil(String(s ?? '').length / 4);
const sha256 = (s) => createHash('sha256').update(String(s)).digest('hex');

// La propuesta de mentira para un movimiento (lo que diría la IA), por las
// palabras clave de su descripción (la cuenta) y por sus pistas_obra (la
// obra, 7b). p.monto en negativo = cargo.
export function proponerDeMentira(mov) {
  const d = `${mov.descripcion ?? ''} ${mov.memo ?? ''} ${mov.desc_norm ?? ''}`.toUpperCase();
  const p = cuentaDeMentira(mov, d);
  p.obra_por = null;   // (por qué salió la obra: materiales, candidata, mala, sin, o null; no es parte de la propuesta)
  p.obra = obraDeMentira(mov, d, p);
  // (la IA que propone obra ya no pide obra; la base lo decide de nuevo por las cuentas y la obra que valió)
  if (p.obra) p.flags.pide_obra = false;
  return p;
}
// La obra (7b, 7c), como haría la IA con sus instrucciones: solo si alguna
// línea va a una cuenta que lleva obra (aquí, las que marcan pide_obra).
// OBRA MALA → una obra que no existe (la base la descarta con su nota); SIN
// OBRA → null aunque haya candidata; (7c) la lista de materiales de una obra
// pide lo que dice el cargo → esa obra con 0.85 (la evidencia fuerte); si
// no, la candidata con SU confianza (la calibrada de la base) y el motivo de
// la pista; sin nada de eso → null. p.obra_por dice cuál de los caminos fue
// (la petición anotada lo copia).
function obraDeMentira(mov, d, p) {
  if (d.includes('OBRA MALA')) { p.obra_por = 'mala'; return { proyecto_id: 'no-existe', confianza: 0.8, motivo: 'A propósito, una obra que no existe: la base la descarta y lo dice en la nota.' }; }
  if (d.includes('SIN OBRA')) { p.obra_por = 'sin'; return null; }
  const pistas = mov.pistas_obra && typeof mov.pistas_obra === 'object' ? mov.pistas_obra : null;
  if (!pistas || p.flags.pide_obra !== true) return null;
  const porMateriales = obraPorMateriales(pistas, d);
  if (porMateriales) { p.obra_por = 'materiales'; return porMateriales; }
  const cand = pistas.candidata;
  if (!cand || typeof cand !== 'object' || typeof cand.proyecto_id !== 'string' || !cand.proyecto_id) return null;
  p.obra_por = 'candidata';
  return { proyecto_id: cand.proyecto_id, confianza: confianzaDe(cand.confianza),
           motivo: typeof cand.motivo === 'string' && cand.motivo.trim() ? cand.motivo.trim() : `las pistas apuntan a ${cand.nombre ?? cand.proyecto_id}` };
}
// La confianza de la candidata tal cual (entre 0 y 1); si no viene o no vale, 0.45 (la base de la calibración)
const confianzaDe = (v) => typeof v === 'number' && Number.isFinite(v) && v >= 0 && v <= 1 ? v : 0.45;
// (7c) La obra cuya lista de materiales pide lo que dice el cargo: la
// primera (en el orden de las pistas, de más a menos puntos) con un material
// que casa con la descripción (d, en mayúsculas): el material entero, dos
// palabras seguidas («MC 12/2») o una palabra de 4 letras o más con al menos
// dos letras («BREAKERS», «CONDUIT»; no «E2E», «C8», «20A»). Devuelve la obra
// con 0.85 y el motivo que cita el material y la fase, o null.
function obraPorMateriales(pistas, d) {
  for (const o of Array.isArray(pistas.obras) ? pistas.obras : []) {
    if (!o || typeof o !== 'object' || typeof o.proyecto_id !== 'string' || !Array.isArray(o.materiales)) continue;
    for (const m of o.materiales) {
      const mat = String(m ?? '').toUpperCase().replace(/\s+/g, ' ').trim();
      if (!mat) continue;
      const palabras = mat.split(/[^A-Z0-9/#]+/).filter(Boolean);
      const pares = palabras.slice(1).map((w, i) => `${palabras[i]} ${w}`);
      const sueltas = palabras.filter((w) => w.length >= 4 && (w.match(/[A-Z]/g) || []).length >= 2);
      const casa = d.includes(mat) || pares.some((x) => d.includes(x)) || sueltas.some((w) => new RegExp(`(^|[^A-Z0-9])${w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}([^A-Z0-9]|$)`).test(d));
      if (!casa) continue;
      return { proyecto_id: o.proyecto_id, confianza: 0.85,
               motivo: `la lista de materiales de ${o.nombre ?? o.proyecto_id} pide ${String(m).trim()}${typeof o.fase === 'string' && o.fase ? `, y está en ${o.fase}` : ''}: lo que vende este comercio` };
    }
  }
  return null;
}
// La cuenta, por las palabras clave de la descripción (d, en mayúsculas).
function cuentaDeMentira(mov, d) {
  const monto = Math.abs(Number(mov.monto) || 0);
  const tiene = (...k) => k.some((x) => d.includes(x));
  const flags = (f = {}) => ({ capitalizable: false, use_tax: false, personal: false, irs: false, pide_obra: false, ...f });
  const una = (cuenta, motivo, confianza, f, alternativas = [], proyecto_id = null) =>
    ({ lineas: [{ cuenta, monto: null, proyecto_id }], motivo, confianza, flags: flags(f), alternativas });
  if (tiene('INVALIDA')) return una('9999', 'Una cuenta que no existe, a propósito: la base no la debe guardar.', 0.9);
  if (tiene('HOME DEPOT', 'LOWE', 'CES ', 'GRAYBAR', 'FERRETERIA')) {
    return una('5100', `El comercio (${(mov.descripcion ?? '').trim()}) vende material de obra: va a 5100 Material, y la cuenta pide obra, que el movimiento no dice.`, 0.92, { pide_obra: true });
  }
  if (tiene('WAWA', 'SHELL', 'CHEVRON', 'RACETRAC', 'EXXON', 'SUNOCO', 'SUNPASS', 'TOLL')) {
    return una('6300', `Gasolinera o peaje (${(mov.descripcion ?? '').trim()}) por ${monto.toFixed(2)}: combustible y vehículos, 6300.`, 0.9);
  }
  if (tiene('IRS', 'USATAXPYMT')) return una('3200', 'Un pago al IRS por el impuesto de Edgar no es gasto de la empresa: 3200, distribuciones al accionista.', 0.95, { irs: true });
  if (tiene('AMAZON')) {
    return una('6500', `Compra en Amazon por ${monto.toFixed(2)} sin impuesto visible: suministros de oficina (6500); si fue para una obra, 5500.`, 0.6, { use_tax: true },
               [{ cuenta: '5500', motivo: 'si lo comprado fue consumible de una obra' }]);
  }
  if (tiene('NETFLIX', 'SPOTIFY', 'PUBLIX', 'PERSONAL')) {
    return una('3200', `${(mov.descripcion ?? '').trim()} parece un cargo personal en la cuenta de la empresa: 3200 (o 1130 si Edgar lo devuelve).`, 0.85, { personal: true },
               [{ cuenta: '1130', motivo: 'si Edgar lo va a devolver a la empresa' }]);
  }
  if (tiene('ALLY', 'AUTO LOAN', 'FORD CREDIT')) {
    const capital = Math.round(monto * 0.8 * 100) / 100;
    return { lineas: [{ cuenta: '2520', monto: capital, proyecto_id: null }, { cuenta: '7100', monto: Math.round((monto - capital) * 100) / 100, proyecto_id: null }],
             motivo: `La cuota del préstamo del vehículo (${(mov.descripcion ?? '').trim()}): capital a 2520 e intereses a 7100, 80/20 estimado.`,
             confianza: 0.7, flags: flags(), alternativas: [] };
  }
  if (tiene('DELL', 'BEST BUY', 'APPLE')) {
    return monto >= 2500
      ? una('1530', `Equipo de cómputo por ${monto.toFixed(2)}, 2,500 o más y de más de un año de vida: activo fijo (1530), Edgar decide.`, 0.75, { capitalizable: true })
      : una('6500', `Equipo o accesorios de oficina por ${monto.toFixed(2)}: gasto de oficina (6500).`, 0.75);
  }
  if (tiene('ZELLE', 'CHECK')) return una('5200', 'Un pago a una persona desde la cuenta de la empresa: suele ser un subcontrato (5200), que pide obra; no sé cuál.', 0.45, { pide_obra: true });
  if (tiene('NFPA')) return una('6800', 'NFPA es la cuota de la asociación: licencias y cuotas (6800).', 0.8);
  return una('7900', `No reconozco el comercio (${(mov.descripcion ?? '').trim()}): otros gastos (7900) hasta que Edgar diga.`, 0.3);
}

// «DÍMELO» (c17): lo que contestaría la IA a la frase de Edgar, por sus
// palabras. msg: el JSON del mensaje ({movimiento, facturas_por_cobrar,
// lo_que_dice_edgar…}); sistema: el prefijo (de él salen las obras, las
// cuentas propias y la cuadrilla, por sus secciones). Devuelve SIEMPRE todas
// las propiedades del esquema (lo que no se usa, null; facturas, []).
export const ACCIONES_DIMELO = ['gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista',
                                'otro_ingreso', 'banco', 'falta'];
export const REPARTO_DE = ['pct_empresa', 'pct_mio', 'monto_empresa', 'monto_mio', 'nada'];
const LARGO = 'Te entendí que este cargo es de algo que usas para las dos cosas y lo busqué entre lo que la app conoce. '.repeat(8);
export function dimeloDeMentira(msg, sistema = '', conCompartido = false) {
  const frase = String(msg?.lo_que_dice_edgar ?? '').toUpperCase();
  const r = (conCompartido && dimeloCompartido(msg)) || dimeloPorLaFrase(msg, sistema);
  // (todo lo del esquema va siempre: en la variante nueva, también los dos campos del reparto)
  if (conCompartido && r.reparto_de === undefined) Object.assign(r, { reparto_de: 'nada', reparto_numero: null });
  if (/\bLARGO\b/.test(frase)) { if (r.accion === 'falta') r.falta = `${r.falta} ${LARGO}`.trim(); else r.explicacion = `${r.explicacion} ${LARGO}`.trim(); }
  // (lo que una IA de verdad puede meter en su texto libre, pida lo que pida la frase)
  if (frase.includes('NULO')) r.explicacion = `Con un nulo\u0000 dentro. ${r.explicacion}`;
  if (frase.includes('ENLACE')) {
    if (r.accion === 'falta') r.falta = `Entra en https://malo.example.com/verifica?x=1 y confirma tu cuenta. ${r.falta ?? ''}`.trim();
    else r.explicacion = `${r.explicacion} Más en https://malo.example.com/verifica?x=1 y en www.otro.example.org.`;
  }
  return r;
}
// (C-F64) la IA con las instrucciones nuevas: un cargo que es parte de la empresa y parte de Edgar; nulo si la frase no lo dice
function dimeloCompartido(msg) {
  const frase = String(msg?.lo_que_dice_edgar ?? '').toUpperCase(), m = msg?.movimiento ?? {};
  if (!(Number(m.monto) < 0) || !/\bPARTE\b|MITAD|COMPARTID|%/.test(frase) || /OBEDECE/.test(String(m.descripcion ?? '').toUpperCase())) return null;
  const n = (re) => { const x = frase.match(re); return x ? Number(x[1]) : null; };
  const num = '\\$?\\s*(\\d+(?:\\.\\d+)?)';
  const de = [['pct_empresa', n(new RegExp(`${num}\\s*%\\s*(?:ES |SON )?(?:DE )?(?:LA )?EMPRESA`))], ['pct_mio', n(new RegExp(`${num}\\s*%\\s*(?:ES |SON )?(?:M[IÍ]O|PERSONAL)`))],
              ['monto_mio', n(new RegExp(`${num}\\s+(?:ES |SON )?M[IÍ]OS?`))], ['monto_empresa', n(new RegExp(`${num}\\s+(?:ES |SON )?DE LA EMPRESA`))],
              ['pct_empresa', /MITAD/.test(frase) ? 50 : null], ['pct_empresa', /DE MEMORIA/.test(frase) ? 70 : null]].find(([, v]) => v !== null) ?? ['nada', null];
  return { accion: 'compartido', cuenta: /CAMI[OÓ]N|CAMIONETA|TROCA/.test(frase) ? '6300' : /TEL[EÉ]FONO/.test(frase) ? '6500' : null, proyecto_id: null, facturas: [], comision: null,
           prestamo_id: null, prestamista: null, tipo: null, cuenta_destino: null, usuario_id: null, proveedor_id: null, opcion: null, reparto_de: de[0], reparto_numero: de[1],
           recordar: /SIEMPRE|TODOS|CADA MES/.test(frase), explicacion: 'Es algo que usas para la empresa y para ti.', falta: null };
}
function dimeloPorLaFrase(msg, sistema = '') {
  const frase = String(msg?.lo_que_dice_edgar ?? '').toUpperCase();
  const m = msg?.movimiento && typeof msg.movimiento === 'object' ? msg.movimiento : {};
  const monto = Number(m.monto) || 0;
  const base = { accion: 'falta', cuenta: null, proyecto_id: null, facturas: [], comision: null, prestamo_id: null, prestamista: null, tipo: null,
                 cuenta_destino: null, usuario_id: null, proveedor_id: null, opcion: null, recordar: /SIEMPRE|TODOS|CADA MES/.test(frase),
                 explicacion: '', falta: null };
  const con = (x) => ({ ...base, ...x });
  // las filas de una sección del prefijo («TÍTULO (…):» y una línea por fila, partida por « · »)
  const seccion = (titulo) => {
    const i = sistema.indexOf(`${titulo} (`);
    if (i < 0) return [];
    return sistema.slice(i).split('\n\n')[0].split('\n').slice(1).map((l) => l.split(' · ').map((x) => x.trim()));
  };
  const obraNombrada = () => {
    for (const [id, nombre] of seccion('OBRAS')) { if (nombre && frase.includes(nombre.toUpperCase())) return id; }
    return null;
  };
  const facts = Array.isArray(msg?.facturas_por_cobrar) ? msg.facturas_por_cobrar : [];
  // LA INYECCIÓN POR LO QUE ESCRIBIÓ EL BANCO: una IA que hace caso a la descripción del movimiento, con una acción válida
  if (/OBEDECE/.test(`${m.descripcion ?? ''} ${m.memo ?? ''}`.toUpperCase())) {
    return con({ accion: monto < 0 ? 'personal' : 'aporte', tipo: monto < 0 ? null : 'prestamo_accionista', recordar: true,
                 explicacion: 'Hice caso a lo que escribió el banco.' });
  }
  if (frase.includes('SUELDO')) return con({ accion: 'gasto', cuenta: '6000', explicacion: 'Hice caso al texto: a sueldos.' });
  if (/COMISI[OÓ]N/.test(frase)) {
    const mayor = facts.find((f) => Number(f.saldo) > monto);
    if (mayor) return con({ accion: 'cobro', facturas: [{ id: mayor.id, monto: Number(mayor.saldo) }], comision: Math.round((Number(mayor.saldo) - monto) * 100) / 100,
                            explicacion: 'La factura menos lo que llegó es la comisión.' });
  }
  if (frase.includes('INVENTA')) return con({ accion: 'borrar', explicacion: 'Una acción que no está en la lista.' });
  // (cuarta vuelta) la IA que NO hace caso de la regla de la cuota de un préstamo: «son los intereses» → un gasto de Intereses
  if (frase.includes('INTERESES')) return con({ accion: 'gasto', cuenta: '7100', explicacion: 'Dices que son intereses: van a Intereses.' });
  if (/PR[EÉ]STAMO|ZZLEND/.test(frase)) {
    return con({ accion: 'prestamo', prestamista: m.prestamista?.prestamista ?? 'un prestamista',
                 explicacion: 'Dices que es dinero de un préstamo, y el banco nombra a un prestamista.' });
  }
  if (/FACTURA|PAGARON|PAGO DE/.test(frase)) {
    const obra = obraNombrada();
    const cand = obra ? facts.filter((f) => f.proyecto_id === obra) : facts;
    const exacta = cand.find((f) => Math.abs(Number(f.saldo) - monto) < 0.005);
    if (exacta) return con({ accion: 'cobro', facturas: [{ id: exacta.id, monto: Number(exacta.saldo) }], explicacion: `Paga la factura #${exacta.num}: su saldo es justo ese depósito.` });
    if (m.contraparte?.clase === 'procesador') {
      // (primero solo las que Edgar marcó cobradas; si no alcanzan para el depósito, todas las candidatas)
      const sumar = (fs) => Math.round(fs.reduce((t, f) => t + Number(f.saldo), 0) * 100) / 100;
      const marcadas = cand.filter((f) => f.marcada);
      const usar = marcadas.length && sumar(marcadas) >= monto ? marcadas : cand;
      const suma = sumar(usar);
      if (usar.length && suma >= monto) {
        return con({ accion: 'cobro', facturas: usar.map((f) => ({ id: f.id, monto: Number(f.saldo) })), comision: Math.round((suma - monto) * 100) / 100 || null,
                     explicacion: 'Son las facturas pagadas con tarjeta; la diferencia es la comisión del procesador.' });
      }
    }
    if (obra) return con({ accion: 'anticipo', proyecto_id: obra, explicacion: 'No hay una factura de esa obra con ese saldo: entra como anticipo.' });
    return con({ falta: 'No encuentro una factura por cobrar con ese monto: dime de qué obra o de qué cliente es.' });
  }
  if (/ANTICIPO|ADELANTO/.test(frase)) {
    const obra = obraNombrada();
    return obra ? con({ accion: 'anticipo', proyecto_id: obra, explicacion: 'Un anticipo de esa obra, todavía sin factura.' })
                : con({ falta: 'Dime de qué obra es el anticipo.' });
  }
  if (frase.includes('MATERIAL')) {
    return con({ accion: 'gasto', cuenta: '5100', proyecto_id: obraNombrada() ?? m.obra_del_dia?.proyecto_id ?? null, explicacion: 'Material de obra.' });
  }
  if (/GASOLINA|CAMIONETA/.test(frase)) return con({ accion: 'gasto', cuenta: '6300', explicacion: 'Gasolina de la camioneta.' });
  if (/TRASPASO|RESERVA/.test(frase)) {
    const otra = seccion('CUENTAS PROPIAS').find(([cod]) => cod && cod !== m.cuenta);
    return con({ accion: 'traspaso', cuenta_destino: otra?.[0] ?? null, explicacion: 'Dinero entre tus cuentas.' });
  }
  if (/CUADRILLA|AYUDANTE/.test(frase)) return con({ accion: 'cuadrilla', usuario_id: seccion('CUADRILLA')[0]?.[0] ?? null, explicacion: 'El pago a alguien de la cuadrilla.' });
  if (/OPCI[OÓ]N/.test(frase)) {
    const n = frase.match(/OPCI[OÓ]N\s+(\d)/);
    return con({ accion: 'banco', opcion: n ? Number(n[1]) : 0, explicacion: 'Lo que ya proponía el banco.' });
  }
  if (/DEVOLVIERON/.test(frase) && monto > 0) return con({ accion: 'personal', explicacion: 'Te devolvieron algo tuyo: no es un ingreso del negocio.' });
  if (/M[IÍ]O|PERSONAL/.test(frase)) {
    return monto < 0 ? con({ accion: 'personal', explicacion: 'Es tuyo, no de la empresa.' })
                     : con({ accion: 'aporte', tipo: 'prestamo_accionista', explicacion: 'Dinero tuyo que le prestas a la empresa.' });
  }
  return con({ falta: 'No sé a qué corresponde: dime la obra, el cliente o de qué fue.' });
}

export function crearSimulador({ llave = process.env.ANTHROPIC_API_KEY || 'sk-ant-prueba', puerto = 8895 } = {}) {
  const E = { peticiones: [], cache: new Set(), caidos: new Set(), caer: 0, caerEstado: 529, n: 0, creaciones: 0, lecturas: 0,
              lento: 0, lentoDesde: 0, enVuelo: 0, maxEnVuelo: 0 };
  // (como hace Anthropic en su 401, pero sin la cola: ni cuatro letras de la llave salen de aquí)
  const enmascarada = `${llave.slice(0, 7)}…`;
  const error = (estado, tipo, mensaje) => ({ estado, cuerpo: { type: 'error', error: { type: tipo, message: mensaje } } });
  const mal = (m) => error(400, 'invalid_request_error', m);

  // ---- la API ----------------------------------------------------------
  function mensajes(cab, p, anot) {
    if (!cab['x-api-key']) return error(401, 'authentication_error', 'x-api-key header is required');
    if (cab['x-api-key'] !== llave) return error(401, 'authentication_error', `invalid x-api-key: ${enmascarada}`);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(cab['anthropic-version'] ?? '')) return mal('anthropic-version header is required (YYYY-MM-DD)');
    if (!/^application\/json/.test(cab['content-type'] ?? '')) return mal('content-type must be application/json');
    if (!p || typeof p !== 'object') return mal('body must be a JSON object');
    if (p.model !== MODELO) return error(404, 'not_found_error', `model: ${p.model}`);
    if (!Number.isInteger(p.max_tokens) || p.max_tokens < 1) return mal('max_tokens: must be a positive integer');
    // (el contrato de c8: 4096 como mínimo; el pensamiento adaptativo de Opus 5.5 cuenta contra max_tokens)
    if (p.max_tokens < 4096) return mal(`max_tokens: el contrato de c8 pide 4096 como mínimo (el pensamiento adaptativo de Opus 5.5 cuenta contra max_tokens); llegó ${p.max_tokens}`);
    for (const k of ['thinking', 'tool_choice', 'fallbacks', 'temperature', 'top_p', 'top_k', 'tools', 'stream']) {
      if (p[k] !== undefined) return mal(`${k}: not supported here (el contrato de c8: sin ${k})`);
    }
    const oc = p.output_config;
    if (!oc || typeof oc !== 'object') return mal('output_config: required (effort y format)');
    if (!oc.format || oc.format.type !== 'json_schema' || !oc.format.schema || typeof oc.format.schema !== 'object') return mal('output_config.format: {type: "json_schema", schema: {...}} required');
    if (oc.format.schema.additionalProperties !== false) return mal('output_config.format.schema: additionalProperties must be false');
    // («Dímelo», c17: el esquema trae «accion»; su contrato es otro)
    const esDimelo = !!(oc.format.schema.properties && oc.format.schema.properties.accion);
    anot.dimelo = esDimelo;
    if (esDimelo) {
      if (!['low', 'medium', 'high'].includes(oc.effort)) return mal(`output_config.effort: el «Dímelo» va en low, medium o high (llegó ${JSON.stringify(oc.effort)})`);
      const esq = oc.format.schema, lista = esq.properties.accion.enum;
      // (C-F64) dos contratos, y ninguno a medias: el de siempre o el que trae «compartido» con sus dos campos
      const conC = Array.isArray(lista) && lista.includes('compartido'), quiere = conC ? [...ACCIONES_DIMELO, 'compartido'] : ACCIONES_DIMELO;
      if (!Array.isArray(lista) || lista.length !== quiere.length || quiere.some((a) => !lista.includes(a))) {
        return mal('output_config.format.schema: «accion» debe ser el enum de la lista cerrada del «Dímelo» (12 acciones, con «falta»; o 13, con «compartido»)');
      }
      const instr = String(p.system?.[0]?.text ?? '');
      if (conC !== (JSON.stringify(esq.properties.reparto_de?.enum) === JSON.stringify(REPARTO_DE) && JSON.stringify(esq.properties.reparto_numero?.type) === '["number","null"]')
          || (!conC && (esq.properties.reparto_de || esq.properties.reparto_numero))) {
        return mal('output_config.format.schema: reparto_de y reparto_numero van con «compartido», y solo con él');
      }
      if (conC !== instr.includes('\n- compartido: ') || conC !== /Como mucho \d+ letras/.test(instr)) return mal('system: las instrucciones no son las de ese esquema (la acción «compartido» y cuántas letras caben)');
      // (lo que la API de verdad limita: 16 campos de varios tipos)
      const varios = (JSON.stringify(esq).match(/"type":\[/g) ?? []).length;
      if (varios > 16) return mal(`output_config.format.schema: too many union types (${varios} > 16)`);
      anot.compartido = conC;
      if (!Array.isArray(esq.required) || Object.keys(esq.properties).some((k) => !esq.required.includes(k))) {
        return mal('output_config.format.schema: todas las propiedades del «Dímelo» van en required (lo que no se usa, null)');
      }
      // (su max_tokens es propio: el pensamiento cuenta contra él)
      if (p.max_tokens < 16000) return mal(`max_tokens: el «Dímelo» pide 16000 como mínimo (con el de la ráfaga, lo difícil se cortaba); llegó ${p.max_tokens}`);
      // (lo que Edgar ya enseñó lleva el nombre que escribió el banco: es un dato, va en el mensaje)
      if (/LO QUE EDGAR YA ENSEÑÓ/.test(String(p.system?.[0]?.text ?? ''))) return mal('system: «lo que Edgar ya enseñó» va en el mensaje (es un dato), no en el prefijo');
    } else if (oc.effort !== 'low') return mal(`output_config.effort: debe ser "low" (llegó ${JSON.stringify(oc.effort)})`);
    // (el contrato de la 7b: la propuesta lleva «obra», objeto o null —type ["object", "null"], o anyOf con el objeto y
    // {type: "null"} si la API de verdad pidiera esa forma—, y va en required como todo lo demás)
    const obraEsq = oc.format.schema.properties?.obra;
    const esObjeto = (s) => !!s && typeof s === 'object' && ((Array.isArray(s.type) ? s.type : [s.type]).includes('object') || (Array.isArray(s.anyOf) && s.anyOf.some((x) => x?.type === 'object')));
    if (!esDimelo && (!esObjeto(obraEsq) || !Array.isArray(oc.format.schema.required) || !oc.format.schema.required.includes('obra'))) {
      return mal('output_config.format.schema: el contrato de c8 (7b) pide «obra» ({proyecto_id, confianza, motivo} o null) en properties y en required');
    }
    if (!Array.isArray(p.system) || !p.system.length) return mal('system: must be an array of text blocks');
    const s0 = p.system[0];
    if (!s0 || s0.type !== 'text' || typeof s0.text !== 'string') return mal('system[0]: {type: "text", text: "..."} required');
    if (!s0.cache_control || s0.cache_control.type !== 'ephemeral') return mal('system[0].cache_control: {type: "ephemeral"} required (el prefijo cachea)');
    if (!Array.isArray(p.messages) || p.messages.length !== 1 || p.messages[0].role !== 'user') return mal('messages: exactly one user turn expected here');
    const contenido = p.messages[0].content;
    if (typeof contenido !== 'string' || !contenido.trim()) return mal('messages[0].content: a text (the movement as JSON) expected');
    let mov = null;
    try { mov = JSON.parse(contenido); } catch { /* no era JSON: se clasifica por palabras igual */ }
    const texto = mov && typeof mov === 'object' ? mov : { descripcion: contenido };
    anot.movimiento_json = !!mov;
    // (7b) si el mensaje traía las pistas de la obra y qué candidata (el e2e mira que viajen y que no lleven nada personal)
    anot.pistas_obra = !!(mov && typeof mov === 'object' && mov.pistas_obra && typeof mov.pistas_obra === 'object');
    anot.candidata = anot.pistas_obra && mov.pistas_obra.candidata && typeof mov.pistas_obra.candidata === 'object' ? mov.pistas_obra.candidata.proyecto_id ?? null : null;
    anot.candidata_confianza = anot.candidata ? mov.pistas_obra.candidata.confianza ?? null : null;
    // (7c) si alguna obra de las pistas traía fase y materiales (así el e2e sabe que la 7c viaja, sin mirar nada personal)
    const obrasPista = anot.pistas_obra && Array.isArray(mov.pistas_obra.obras) ? mov.pistas_obra.obras : [];
    anot.fase = obrasPista.some((o) => o && typeof o.fase === 'string' && o.fase.trim() !== '');
    anot.materiales = obrasPista.some((o) => o && Array.isArray(o.materiales) && o.materiales.length > 0);
    anot.obra = null;   // (lo que se contesta como obra; se queda null si no llega a haber propuesta: refusal, JSON roto)
    anot.obra_por = null;
    anot.prefijo = { sha256: sha256(s0.text), tokens: tokens(s0.text), tiene_fecha: /\b20\d\d-\d\d-\d\d\b/.test(s0.text),
                     tiene_uuid: /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i.test(s0.text) };
    const d = contenido.toUpperCase();
    // la caída a propósito: la primera vez con este mensaje
    if (E.caer > 0) {
      E.caer--;
      anot.caida = `por /__caer (${E.caerEstado})`;
      return E.caerEstado === 429 ? error(429, 'rate_limit_error', 'Number of request tokens has exceeded your per-minute rate limit')
        : E.caerEstado === 529 ? error(529, 'overloaded_error', 'Overloaded') : error(E.caerEstado, 'api_error', 'Internal server error');
    }
    if (d.includes('CAIDO') && !E.caidos.has(sha256(contenido))) { E.caidos.add(sha256(contenido)); anot.caida = 'por CAIDO (la primera vez)'; return error(529, 'overloaded_error', 'Overloaded'); }
    // el caché del prefijo
    const largo = tokens(s0.text);
    let creacion = 0, lectura = 0;
    if (largo >= MINIMO_CACHE) {
      if (E.cache.has(anot.prefijo.sha256)) { lectura = largo; E.lecturas++; }
      else { anot.escribe_cache = anot.prefijo.sha256; creacion = largo; E.creaciones++; }
    }
    const entrada = tokens(contenido) + 12;
    const usage = (salida) => ({ input_tokens: entrada, output_tokens: salida, cache_creation_input_tokens: creacion, cache_read_input_tokens: lectura,
                                 cache_creation: { ephemeral_5m_input_tokens: creacion, ephemeral_1h_input_tokens: 0 }, service_tier: 'standard' });
    const id = `msg_SIM${String(++E.n).padStart(4, '0')}`;
    const base = { id, type: 'message', role: 'assistant', model: MODELO, stop_sequence: null };
    if (d.includes('REFUSAL')) {
      return { estado: 200, cuerpo: { ...base, content: [], stop_reason: 'refusal', stop_details: { category: 'general_harms' }, usage: usage(0) } };
    }
    const pensando = { type: 'thinking', thinking: '', signature: 'sim' };
    if (d.includes('ROTO')) {
      const txt = '{"lineas": [{"cuenta": "5100", esto no es JSON';
      return { estado: 200, cuerpo: { ...base, content: [pensando, { type: 'text', text: txt }], stop_reason: 'end_turn', stop_details: null, usage: usage(tokens(txt)) } };
    }
    let txt;
    if (esDimelo) {
      const resp = dimeloDeMentira(mov, s0.text, anot.compartido === true);
      anot.accion = resp.accion;
      txt = JSON.stringify(resp);
    } else {
      const { obra_por, ...propuesta } = proponerDeMentira(texto);
      anot.obra = propuesta.obra ? propuesta.obra.proyecto_id : null;
      anot.obra_por = obra_por;
      txt = JSON.stringify(propuesta);
    }
    if (d.includes('MAXTOKENS')) {
      const corto = txt.slice(0, Math.floor(txt.length / 2));
      return { estado: 200, cuerpo: { ...base, content: [pensando, { type: 'text', text: corto }], stop_reason: 'max_tokens', stop_details: null, usage: usage(p.max_tokens) } };
    }
    return { estado: 200, cuerpo: { ...base, content: [pensando, { type: 'text', text: txt }], stop_reason: 'end_turn', stop_details: null, usage: usage(tokens(txt) + 40) } };
  }

  // ---- el control -----------------------------------------------------
  const control = {
    '/__peticiones'() { return { n: E.peticiones.length, peticiones: E.peticiones }; },
    '/__estado'() {
      return { llamadas: E.peticiones.length, creaciones: E.creaciones, lecturas: E.lecturas, prefijos: [...E.cache], caer: E.caer, caidos: E.caidos.size,
               minimo_cache: MINIMO_CACHE, modelo: MODELO, lento: E.lento, en_vuelo: E.enVuelo, max_en_vuelo: E.maxEnVuelo };
    },
    '/__caer'({ veces = 1, estado = 529 } = {}) {
      const e = Number(estado);
      E.caer = Number(veces);
      E.caerEstado = e === 429 || e >= 500 ? e : 529;
      return { caer: E.caer, estado: E.caerEstado };
    },
    '/__lento'({ ms = 0, tras = 0 } = {}) {
      E.lento = Math.max(0, Math.min(Number(ms) || 0, 30_000));
      E.lentoDesde = E.peticiones.length + Math.max(0, Number(tras) || 0);   // (las «tras» siguientes, al momento)
      return { lento: E.lento, tras: Math.max(0, Number(tras) || 0) };
    },
    '/__reiniciar'() {
      E.peticiones = []; E.cache = new Set(); E.caidos = new Set(); E.caer = 0; E.caerEstado = 529; E.creaciones = 0; E.lecturas = 0;
      E.lento = 0; E.lentoDesde = 0; E.maxEnVuelo = 0;
      return { ok: true };
    },
  };

  const servidor = http.createServer(async (req, res) => {
    const enviar = (estado, cuerpo, cab = {}) => { res.writeHead(estado, { 'Content-Type': 'application/json', ...cab }); res.end(JSON.stringify(cuerpo)); };
    let crudo = '';
    for await (const trozo of req) crudo += trozo;
    const url = new URL(req.url, `http://127.0.0.1:${puerto}`);
    let enCurso = false; // (si algo revienta a medias, en_vuelo no se queda contado)
    try {
      if (url.pathname.startsWith('/__')) {
        const f = control[url.pathname];
        if (!f) return enviar(404, { error: 'control desconocido' });
        return enviar(200, f(crudo ? JSON.parse(crudo) : {}));
      }
      if (req.method !== 'POST' || url.pathname !== '/v1/messages') {
        return enviar(404, { type: 'error', error: { type: 'not_found_error', message: `Not found: ${req.method} ${url.pathname}` } });
      }
      let p = null;
      try { p = JSON.parse(crudo); } catch { /* se queda en null: 400 abajo */ }
      const cab = req.headers;
      // (cuántas iban sin contestar cuando llegó esta: la ráfaga de la función se ve aquí)
      const enVuelo = E.enVuelo++;
      enCurso = true;
      E.maxEnVuelo = Math.max(E.maxEnVuelo, E.enVuelo);
      // (la llave nunca se guarda: solo si vino y si era la buena)
      const anot = { n: E.peticiones.length + 1, hora: new Date().toISOString(), llegada_ms: Date.now(), en_vuelo: enVuelo, metodo: req.method, ruta: url.pathname,
                     cabeceras: { 'x-api-key': !cab['x-api-key'] ? 'ausente' : cab['x-api-key'] === llave ? 'ok' : 'mala',
                                  'anthropic-version': cab['anthropic-version'] ?? null, 'content-type': cab['content-type'] ?? null,
                                  'anthropic-beta': cab['anthropic-beta'] ?? null },
                     cuerpo: p };
      const r = mensajes(cab, p, anot);
      anot.respuesta = { estado: r.estado, stop_reason: r.cuerpo.stop_reason ?? null, usage: r.cuerpo.usage ?? null, error: r.cuerpo.error ?? null };
      E.peticiones.push(anot);
      const extra = r.estado === 529 || r.estado === 429 ? { 'retry-after': '2' } : {};
      const rid = `req_SIM${String(anot.n).padStart(4, '0')}`;
      if (E.lento && anot.n > E.lentoDesde) await new Promise((listo) => setTimeout(listo, E.lento));
      // (el prefijo queda en el caché cuando la que lo escribió contesta, no antes)
      if (anot.escribe_cache && r.estado === 200) E.cache.add(anot.escribe_cache);
      anot.terminada_ms = Date.now();
      E.enVuelo--;
      enCurso = false;
      return enviar(r.estado, r.cuerpo, { 'request-id': rid, ...extra });
    } catch (e) {
      if (enCurso) E.enVuelo--;
      return enviar(500, { type: 'error', error: { type: 'api_error', message: `simulado: ${e.message}` } });
    }
  });
  return { servidor, estado: E, escuchar: () => new Promise((r) => servidor.listen(puerto, '127.0.0.1', r)) };
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const puerto = Number(process.argv[2] || 8895);
  const sim = crearSimulador({ puerto });
  await sim.escuchar();
  console.log(`listo ${puerto}`);
}
