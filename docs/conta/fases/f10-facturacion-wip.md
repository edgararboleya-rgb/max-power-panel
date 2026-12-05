# Fase 10 · Facturación, WIP y retención
**16 – 22 nov · 🔵 AZUL el WIP y el retiro de `qb` · 🟢 VERDE la plantilla básica y el desvío · ▶ el método es tuyo**

> QuickBooks factura como si vendieras cajas. Tú vendes avance de obra. Y desde
> el 1 de enero facturas aquí: **la función `qb` se apaga**.

## Tú
1. **Definir el método de avance**: costo incurrido sobre **costo total
   estimado revisado**, o por hitos. Coherente con tu respuesta de la Fase 3.
   El hito de depósito nunca es avance: el WIP lo lleva a 2400 hasta que haya
   costo.
2. En cada cierre (▶), revisar el **costo estimado a terminar** de cada obra
   abierta. Sin eso el % de avance se calcula contra el bid y una obra pasada
   de costo enseña 110 %.
3. Elegir la serie de factura (recomendado: serie propia por año; las de
   QuickBooks conservan su número) y subir la acción de factura por email en
   `correo`.

## 🔵 Azul — se crea (`/effort max`)

- **Dónde vive el WIP.** `alcances` extendida (tipo `'CO'`, `estado`
  propuesto/aprobado/rechazado, `aprobado_el`, `documento_id`); el precio del
  contrato para el WIP es la suma de alcances aprobados y
  `finanzas_proyecto.contrato` se declara base o pasa a vista (una sola
  fuente). Tabla por (obra, mes) solo para lo que **no** se deriva:
  `costo_estimado_total_revisado` con quién y cuándo lo revisó. Costo a la
  fecha y facturado a la fecha son vistas sobre `asiento_lineas`. Vista
  `wip_schedule`: % de avance, ingreso devengado, sobre (2400) y
  sub-facturación (1200), utilidad estimada — **el formato que pide la
  afianzadora**. El ajuste de WIP es asiento de cierre `reversible`.
  **Provisión por pérdida:** si costo estimado > precio, Dr 5950 / Cr 2410 por
  la pérdida completa ese mes.
- **Retención:** 1120 por cobrar y 2020 por pagar a subs, descontada sola en
  cada factura y liberada al cierre.
- **El retiro de `qb`.** El contrato del documento factura (PDF, envío,
  reenvío, anulación = nota de crédito, **nunca borrado**), la numeración
  asignada por Postgres desde `contadores`, y la fecha de corte configurable
  desde la que 🧾 y los enlaces «Nueva factura/estimado en QuickBooks»
  (`app.js` 1621-1622 y 3484-3540) van por el camino nuevo. `qb` **sigue viva
  hasta el 31-dic** porque diciembre se lleva en los dos sistemas; se apaga en
  f15.

## 🟢 Verde — se trabaja encima (`/effort auto`)
- **Plantilla básica de factura**: por hito (`hitos`), por porcentaje simple y
  T&M — sin línea de impuesto mientras no se venda material suelto. **Es
  requisito del corte: el 2 de enero hay que poder facturar.** **En inglés**
  (todo lo que ve el cliente; CONTA-PLAN §1 «Idioma»), con el bloque «How to
  pay» y, si Edgar lo pide, el enlace de pago de Stripe (p1).
- `crearAlcance` (hoy `alcances` solo se lee); ligar el `co` de texto de
  `horas`/`recibos` al renglón de `alcances`; la factura de avance lista los
  COs aprobados por renglón.
- PDF y envío por la función `correo`; el parche chico en `app.js` para el
  desvío de 🧾.
- **Catálogo de servicios, SOV AIA G702/G703 y paquete del GC: Fase 18.** No
  son requisito del 1 de enero, y sacarlos de aquí es lo que libera el colchón.

## Entregable
`docs/conta/c11-emision.sql` (la factura) y `docs/conta/c12-wip.sql` (el WIP) ·
la función de borde `supabase/functions/facturas/` (el PDF y el envío) ·
las páginas «Facturas» y «WIP» de Contabilidad · el desvío de 🧾 en `js/app.js`.
(El nombre `c10` lo tomó la Fase 9: `c10-costo-obra.sql`.)

## Terminó cuando
Emites una factura de avance desde la app, numerada, con su retención
descontada y su PDF enviado; el WIP del mes te dice si estás sobre o
sub-facturado por obra **contra el estimado revisado**; y una obra con costo
estimado mayor que el precio muestra su pérdida provisionada.

## Lo construido (12-nov)

Decisiones de Edgar del 11 y 12-nov: avance **costo a costo** (costo a la fecha
÷ costo total estimado revisado en cada cierre); numeración **MXP-2027-0001**,
una serie por año, sin huecos; pago en línea **solo por cuenta de banco
(ACH)** por ahora.

### La factura (c11, `fn_emision_*`)
- **El borrador es de c11**, no de `facturas`: una fila de `facturas` la leen
  el portal, la función `qb` y la ficha, y un borrador ahí saldría como
  factura abierta. La fila de `facturas` nace al **emitir**, ya emitida, como
  nacen hoy las de QuickBooks; desde ahí el ciclo de c3 se usa entero (su
  puente la contabiliza, su guarda la congela, su anulación hace la nota de
  crédito).
- **Tres formas**: por hito, por porcentaje del contrato y T&M (líneas de
  horas, material y otro). Sin línea de impuesto. Todo lo que ve el cliente,
  en inglés (si un texto parece español, frena hasta que se confirme).
- **Emitir es todo o nada**: el número, la fila de `facturas` y su asiento
  (Dr 1110 lo que se paga + Dr 1120 la retención / Cr ingreso) en la misma
  transacción, comprobados al centavo. Si el libro no la acepta, no queda
  nada, tampoco el número. Si lo que se ve cambió entre mirar y emitir (otra
  pestaña, los ajustes, otra factura de la obra, otro día), no emite y pide
  mirarlo otra vez (MX011).
- **El número** lo da Postgres desde `contadores` (serie «facturas-AAAA»),
  por un trigger: la única función SECURITY DEFINER de c10 a c12, y nadie la
  puede llamar. Si una factura hecha fuera de la app ya tiene un número de la
  serie, ese número se salta y se dice.
- **Retención en dólares**: `round(monto × % × 0.01, 2)`, una vez por
  factura. El % lo pone Edgar por obra (o sale del estimado). La **factura de
  la retención** lleva su propia serie (MXP-R-AAAA-NNNN), no tiene asiento (el
  ingreso ya entró) y lista lo retenido en cada factura que reclama; una
  factura cuya retención está reclamada no se anula.
- **Solo se factura un hito pendiente.** Uno que la ficha ya tiene como
  facturado o cobrado (por ejemplo, facturado en QuickBooks a mano) no se
  factura otra vez.
- **Anular** = nota de crédito de c3, nunca borrado; el hito vuelve a
  pendiente. No se anula con un pago por cuenta de banco en camino.
- **Un hito anulado se vuelve a facturar** (revisión del 12-nov, después de
  pegarlo en producción). La base de la app admite una sola fila de
  `facturas` por hito, también contando las anuladas (el índice único
  `ux_facturas_hito`, de la otra sesión): al emitir la buena, la anulada deja
  de apuntar al hito (sigue anulada, con su nota de crédito y su asiento) y
  queda apuntado en `emision_soltados`; el borrador lo avisa sin frenar y el
  documento de la nueva dice a cuál sustituyó. Si la factura se anuló **desde
  Contabilidad** (por c3: así se anula una de QuickBooks, con una consulta),
  la ficha se queda con el hito «facturado»: la app lo dice (el aviso 75 y el
  mensaje al pedir el borrador, con la factura y su nota de crédito) y el
  hito tiene que volver a pendiente; la ficha no tiene botón para eso, así
  que va en la misma consulta que anula.
- **El corte**: desde el 1-ene-2027 (configurable) el 🧾 de cada hito abre la
  factura aquí; antes, va a QuickBooks como siempre. Ante la duda (la base no
  contesta claro) no factura nada y lo dice. El corte no se pone después de
  una factura emitida por la app sin anular.
- **El pago en línea**: el enlace lo pide la función «facturas» a p1 (función
  `stripe`, por lo que el libro dice que se debe) y lo deja **solo por cuenta
  de banco** en Stripe antes de imprimirlo; si Stripe no deja, el PDF sale sin
  enlace. **La tarjeta está apagada**: p1 (sellado) registraría el recargo
  como un anticipo de la obra, no como un ingreso; se enciende cuando p1 lo
  sepa asentar.
- **El PDF y el envío** (función `facturas`): el PDF desde el contenido
  congelado de la factura, guardado en el bucket privado «facturas» con su
  sha256; el correo por Resend con el remitente de la casa, copia a Edgar y el
  PDF adjunto. El envío queda apuntado en la factura (`emision_envios`). La
  función no escribe en la tabla `correos` (es del cartero de la otra sesión
  y el dueño solo la lee).
- **El bucket «facturas»** solo lo lee y sube el dueño **con el código del
  teléfono** (aal2): la contraseña sola no abre los PDF.
- **16 controles** (`v_emision_control`). El cierre los mira: un cuadre en
  rojo detiene (fila 172) y los avisos avisan (fila 173); el nombre de la fila
  dice cuáles están en rojo.

### El WIP (c12, `fn_wip_*`)
- **Por obra de precio fijo y por mes**: % de avance = costo a la fecha ÷
  costo total estimado revisado; ingreso ganado = precio × %; contra lo
  facturado sale sub-facturado (1200) o sobre-facturado (2400). El precio es
  `finanzas_proyecto.contrato` (los hitos lo reparten en todas las obras).
- **La revisión del mes**: Edgar pone el costo total estimado de cada obra.
  No puede ser menos que lo ya gastado. Una obra que pasa de su estimado no
  entra en el ajuste hasta subirlo.
- **El ajuste** es un asiento de cierre reversible: el último día del mes, y
  su reverso solo el día 1 del siguiente.
- **La pérdida**: si el costo estimado pasa del precio, la pérdida entera ese
  mes (Dr 5950 / Cr 2410).
- **Lo de antes del libro**: en las obras que ya andaban el 30-sep, su costo
  y lo facturado hasta esa fecha (de QuickBooks o del contador). Sin eso la
  obra no entra, y el cierre lo dice y se detiene.
- **Nadie sale solo del WIP**: una obra que traía saldo sigue hasta que lo
  facturado sea su precio, o hasta que Edgar la deje fuera ese mes con una
  nota. Una obra con facturas en el libro que la app no tiene «en obra»
  (por ejemplo, el depósito de una propuesta todavía «enviada») sale en un
  aviso.
- **El formato de la afianzadora** (`v_wip_schedule`): contrato, costo a la
  fecha, estimado, %, ganado, facturado, sobre y sub, utilidad estimada.
- **17 controles** (7 cuadres y 10 avisos). El cierre los mira en las filas
  174 (cuadres), 175 (cada obra revisada), 176 (el ajuste posteado y al día),
  que detienen, y 177 (avisos). Se exige desde el mes en que se pega c12
  (`wip_config.exigir_desde`, se cambia en WIP → Ajustes).

### Quién lo hizo y cómo se probó
Fable en las dos bases, en la revisión contra el dinero, en sus arreglos y en
la revisión final; Opus 5.5 en las pantallas, la función de borde y la
verificación desde cero. Tres revisiones independientes (desde cero, contra
el dinero y la final). Lo más serio que encontraron: una obra que salía sola
del WIP con su saldo, un hito que se podía facturar dos veces (de dos
maneras), los PDF que se abrían sin el código del teléfono, el mes que
cerraba en verde con obras fuera del ajuste y una nota cualquiera que
saltaba el estimado. Todo corregido, cada arreglo con su prueba que falla con
la capa de antes y pasa con la de ahora. Desde cero: c11-pruebas 51 y c12-pruebas 48 en verde, las suites de
c2 a c10 en verde, la concurrencia de c10, c11 y c12, la función de punta a
punta (también en Deno), y la pantalla a 390, 820 y 1280 px.

Después de pegarlo en producción (12-nov), c11-pruebas dio allá 7 filas en
falso por dos cosas que el banco no tenía: el índice único de `facturas` por
hito que cuenta las anuladas, y el candado de Supabase que no deja borrar
directo en Storage. El banco las trae ahora
(`pruebas/conta/06-produccion-facturas.sql`); c11 se arregló y se revisó en
contra, y c11-pruebas pasó a 57 pruebas, que pasan con eso puesto y sin
ello (65 desde la revisión del 5-dic, más abajo). La corrida pone un tope de medio segundo a cualquier espera (no
deja esperando a la app) y no crea índices en las tablas de la app.

### La revisión del 5-dic (paquete A de C-P3, con sus retoques y su segunda vuelta)
La auditoría del 5-dic armó facturas de prueba, con datos inventados, como
saldrían el 2 de enero. Lo que encontró, y cómo quedó:
- **Quién manda el correo.** El remitente sale de los **Ajustes de hoy**
  (`emision_config`): el nombre de la empresa **entre comillas** y su correo
  (`"ZZ Power, Inc." <facturas@…>`), y el cliente contesta a ese correo
  (`reply_to`). Antes salía el congelado al emitir: una factura emitida sin
  correo no se podía mandar nunca, aunque el correo se pusiera después. Un
  secreto **opcional**, `FACTURAS_REMITENTE` (`Nombre <correo@dominio>`; una
  coma en el nombre vale, sale entre comillas), lo fija para todas; si no
  tiene esa forma, la función da CONFIG y «salud» lo pone en «falta». El
  correo tiene que ser del **dominio verificado en Resend** (el del cartero):
  con un Gmail no sale. Debajo del correo, en Ajustes, lo dice.
- **«salud» por GET y «Comprobar».** La función contesta también
  `GET …/functions/v1/facturas?accion=salud` (desde el navegador), con
  `remitente` y `avisos`. En Facturas → Ajustes, **«Comprobar»** pregunta a
  las dos funciones (facturas y stripe, con la sesión del dueño) si el correo
  y el pago en línea pueden salir, y dice qué falta; no manda ni cobra nada,
  y dice lo que no puede ver (el dominio en Resend, ACH activo en Stripe). Sin
  sesión, «salud» solo avisa; **un JWT que no es una sesión** (la llave anon
  clásica, `role: anon`) cuenta como sin sesión (retoque).
- **«Mandar sin enlace de pago».** Si al mandar falla el enlace de pago
  (STRIPE_…, ENLACE), la pantalla ofrece mandar el correo sin él, con el PDF y
  el «How to pay». **Sale con lo que el formulario tiene en ese momento**
  (retoque: si Edgar corrigió el «Para» o el asunto después del error, va lo
  nuevo) y pasa por las **mismas comprobaciones que «Mandar»** (lo
  obligatorio y el español del asunto y del mensaje): es el mismo envío del
  formulario, con `sin_enlace`. Antes solo se ofrecía hacer el PDF sin enlace,
  y «Mandar» volvía a pedirlo y a fallar (un bucle). Si el asunto o el
  mensaje parecen español, no manda y dice qué tocar después (segunda
  vuelta): **marcar la casilla y volver a tocar «Mandar sin enlace de
  pago»**; el «Mandar» del formulario volvería a pedir el enlace. Si el
  correo ya se cerró, el botón lo dice y no manda nada.
- **STRIPE_CONFIG**: si la función stripe no está desplegada (404) o le falta
  su configuración, el error es del enlace (la factura se hace y se manda sin
  él), no un CONFIG de esta función.
- **El enlace que no se deja solo por cuenta de banco (M4).** p1 crea el
  enlace aceptando también tarjeta; esta función lo restringe a ACH antes de
  imprimirlo. Si Stripe no deja y el enlace **se acababa de crear**, se
  desactiva (por la función stripe) y el error lo dice; si no se pudo
  desactivar, dice que se haga en Cobros en línea. Uno que **ya existía** no
  se toca (puede estar en un correo mandado), y el error dice que ya existía
  y que, **si aceptaba tarjeta, se desactive en Cobros en línea** (retoque).
  La función stripe no se tocó.
- **El «Milestone» del recuadro de la obra** es la **descripción de la línea
  del hito** (la que se deja en inglés en el borrador), no el título de la
  ficha, que la app escribe en español («Milestone: Pago único al
  completar»). El PDF lo toma de la línea también con un contenido congelado
  antes de esta revisión.
- **«Por confirmar» no es un nombre.** Lo que no es un dato (la lista de
  `app.js`: «Por confirmar», «Por definir», «TBD», «pendiente», «N/A»…)
  cuenta como vacío: no llega a la factura (ni el cliente, ni la dirección,
  ni la referencia de la obra) y, sin un nombre de verdad, el borrador frena
  (`falta_cliente`). El botón **«Tomar el de la obra»** vuelve a tomar a quién
  se factura de la obra, cuando ya se corrigió allí.
- **Los avisos del español.** El detector (`fn_emision_parece_espanol`) ve
  las frases con que la app escribe los hitos («Pago único al completar»,
  «20% movilización», «2 de 4»…) y, con los retoques, lo que se escribe a
  mano en una factura por horas o en «Cambiar» (instalar, cambiar,
  reparación, hito, luces, medidor, nuevo, y con la segunda vuelta
  interruptor, «Detector de humo», «Luz exterior», calentador, «3 vías»…),
  las unidades y la «y» suelta entre dos palabras («rough y trim», «Panel y
  cable»). La segunda vuelta quitó lo que confundía el inglés de una factura
  eléctrica y los nombres: «taller» (más alto) cuenta solo como «talleres» o
  «taller de…», «pies» y «dias» detrás de un número o solas (la unidad), la
  «y» de «wired in y configuration» o «model y charger» no; «Luz» (una
  clienta: «Luz approved change order #3») solo en «la luz», «Luz
  exterior», «Luz del frente»…; «casa», «pared» y «timbre» detrás de un
  artículo («Scope pared down» no); «Casa», «Tienda», «Edificio», «Techo» o
  «Nueva Vista» con mayúscula tampoco (son un nombre propio: «Casa Grande
  Ave», «Tienda La Fe»), ni «Camara» o «Dias» (apellidos); y una tilde sola
  no cuenta (los clientes la llevan: José, Peña). Al revisar la segunda
  vuelta salieron más nombres que son palabras: «Paredes», «Cámara»,
  «Viejo», «Varillas» o «Sabado» (apellidos: «Hi Mr. Paredes, attached is…»
  frenaba «Mandar»), «Cocina 305», «La Caja China», «Via Nueva», «Calle
  Nueva», «Ferreteria La Nueva», «comercial-grade» mal escrito, el «de-» de
  «de-energize» y la «y» de «grounded y system». Ahora esas palabras
  cuentan en minúscula, solas o al principio de una línea en español
  («Cámaras del parqueo», «Varillas de tierra», «Caja de paso», «Hora
  extra», «Nuevo panel»), no con mayúscula dentro de un texto; «caja»
  detrás de un artículo o en «caja de…»; «comercial» en «local/centro
  comercial»; y **las direcciones de correo no cuentan** (se quitan antes
  de mirar: «pagos@…» en el «How to pay» ya no frena). Medido en el banco,
  con frases escritas para eso (no es una garantía): de 106 frases de la
  app y de la casa en español ve 101 (las cinco que no ya son inglés), de
  594 escritas a mano 545, y de 1813 líneas en inglés (T&M, materiales,
  direcciones de Florida con nombres españoles, clientes con tilde o
  apellidados Paredes, Cámara o Dias, negocios, correos, unidades; 1063 de
  ellas, de las tres revisiones) da verdad en tres, las tres con una
  palabra española en minúscula («Unit price per hora», «luz interior
  design», «Replace 3 cajas? …»). Un nombre propio en español dentro de un
  texto en inglés todavía puede confundirlo (escrito en minúscula, o una
  frase con tres palabras sueltas del español), y eso se confirma con la
  casilla. Lo escrito a mano que todavía no ve: un nombre de obra solo
  («Casa Pérez», «Tienda Doral»: lo ve el aviso del nombre de la obra),
  «Bodega», «Cable THHN 12», «Viejo panel» o un verbo que no está en la
  lista. El aviso del borrador (`en_espanol`, frena hasta
  confirmarlo con la casilla «Lo mando así aunque parezca español (el cliente
  lo verá tal cual)») mira las líneas, **sus unidades** («8 horas»: la
  pantalla propone hr, ea, ft, lf, day, lot, ls), las notas, el «How to pay» y
  los términos, y dice si la línea del hito sale también como «Milestone».
  Al mandar, la pantalla mira también el asunto y el mensaje del correo.
- **El nombre de la obra** sale en la factura (Project) y en la primera
  frase del correo («… for <obra>»), y las obras se nombran en español. Es un
  nombre propio: si parece español, un aviso que **no frena**
  (`obra_en_espanol`, en amarillo, como «la obra está terminada») lo dice en
  el borrador; puede quedarse así. Además del detector, mira la palabra con
  mayúscula con que se nombra un sitio en español («Taller Ruiz», «Casa del
  Lago», «Tienda Doral», «Edificio…», «Restaurante…», «Escuela…», «Iglesia…»,
  «Bodega…», «Cocina…», «Comedor…»); una obra con
  nombre de calle como «Casa Grande Rd» también lo verá, y no frena. Con ese
  aviso el borrador no dice «Nada lo frena» (enseña el aviso en amarillo),
  pero «Emitir» se deja tocar.
- **En el teléfono**: al abrir un borrador la pantalla baja hasta él; en
  Ajustes, un dato por renglón, «· obligatorio» y una pista en los que se
  suelen poner mal.

En la base son cuatro funciones de c11 (`fn_emision_destinatario`,
`fn_emision_contenido`, `fn_emision_revisar` y `fn_emision_parece_espanol`),
sin tablas, vistas, permisos ni SECURITY DEFINER nuevos; en producción van
con el arreglo `docs/conta/arreglos/2026-12-05-facturas-a.sql` (desde la c11
del 12-nov; se puede pegar dos veces). La función «facturas» es la
**versión 2** («facturas 2026-12-05.2», PDF «facturas-pdf 2026-12-05.1»):
hay que desplegarla. **c11-pruebas tiene ahora 65 pruebas** (de la 58 a la 65,
lo de esta revisión; fallan con la c11 de antes; la 64 y la 65, también con
la de los retoques sin su segunda vuelta, y con la segunda vuelta antes de
revisarla: los apellidos y los correos). El arreglo acepta también las dos
versiones anteriores de sí mismo, que estuvieron en el repositorio unas
horas.

### Lo que queda dicho y no hecho
- **El nombre de la obra en inglés** para la factura (uno aparte del de la
  app) no existe: hoy el aviso lo dice y Edgar decide.
- **«Comprobar» no ve** si el dominio está verificado en Resend ni si ACH está
  activo en Stripe: lo dice en pantalla, y lo prueba el ensayo.
- **Volver a facturar un hito anulado ANTES del corte**: no hay camino. El 🧾
  de QuickBooks lo ve facturado (su candado no mira si la factura está
  anulada, y está el índice) y la app no emite antes del corte. Si hiciera
  falta: adelantar el corte, o que la otra sesión cambie `qb` (el candado,
  el índice y el número con que guarda: las tres cosas, en la cabecera de
  `c11-emision.sql`).
- **El portal del cliente y las facturas anuladas**: lo arma la función
  `portal`, de la otra sesión. Hay que confirmar que deja fuera las anuladas
  antes de la primera anulación de verdad.
- **La tarjeta**: hace falta una versión de p1 que asiente el recargo como
  ingreso, y confirmar con Stripe y el CPA las reglas del recargo en Florida.
- **La 2020** (retención por pagar a subcontratistas): necesita un campo en
  la app y otra versión del puente de gastos de c3. Hasta entonces lo
  retenido a un sub entra al costo el día que se paga.
- **La nota de crédito parcial** no existe: se anula entera y se hace otra.
- **Quién marca «pagada» en la ficha después del corte**: hoy lo hace la
  rutina de `qb` desde QuickBooks; las facturas de la app no están ahí. El
  aviso 64 dice cuál ya está cobrada en el libro; mientras, a mano.
- **Una apertura con saldo en 1200/2400** no se continúa sola: el CPA decide
  si la apertura entra sin WIP.
- **Del verde que se movió**: `crearAlcance`, ligar el CO de texto de
  horas y recibos a `alcances`, y la factura de avance por renglón de CO
  quedan para la Fase 18 con el SOV.

### Tú (lo que falta de tu lado)
1. Pegar `c11-emision.sql`, `c12-wip.sql` y **otra vez** `c9-cierre.sql`
   (trae las filas 172 a 177 y el código del teléfono en el bucket
   «cierres»); después `c9-pruebas.sql`, `c11-pruebas.sql` y
   `c12-pruebas.sql`, sin ninguna en falso.
2. Desplegar la función «facturas» (Verify JWT apagado; los secretos ya
   están) y comprobar «salud».
3. Facturas → Ajustes: los datos de la empresa, el «How to pay» en inglés y
   los términos; la retención de cada obra que la lleve.
4. WIP: lo de antes del libro de cada obra que ya andaba; cada mes, el costo
   estimado de cada obra y «Postear el ajuste» antes de cerrar.
5. Decidir desde qué mes lo exige el cierre (de fábrica, el mes en que se
   pega) y confirmar el método con el CPA.
6. Probar la emisión antes del corte **solo con una obra de prueba**.

**La revisión del 5-dic** (paquete A de C-P3), en este orden:
1. En el SQL Editor, pegar `docs/conta/arreglos/2026-12-05-facturas-a.sql`
   entero, en un solo mensaje (Run). Todas las filas empiezan por «ok:»; si
   algo no cuadra, sale un error MX000 que dice qué pasa y no queda nada
   hecho. Se puede pegar dos veces, y antes o después de los otros arreglos de
   diciembre.
2. Desplegar la función «facturas» nueva (`index.ts` y `pdf.ts`; Verify JWT
   apagado, como siempre). No pide ningún secreto nuevo obligatorio
   (`FACTURAS_REMITENTE` es opcional).
3. Publicar la app (`js/conta.js` y `css/conta.css`).
4. Pegar `docs/conta/c11-pruebas.sql`: **65 filas en true**. Con la c11 de
   antes del arreglo (o con una versión anterior del arreglo) para al empezar
   con MX000 y dice que antes va el arreglo; no toca nada.
5. Facturas → Ajustes → **«Comprobar»**: dice quién manda el correo y qué
   falta para el correo y el pago en línea.
