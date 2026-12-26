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
ello (66 desde la revisión del 5-dic, más abajo). La corrida pone un tope de medio segundo a cualquier espera (no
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
  lista.
  **Al revisar eso otra vez** (el mismo día) se midió antes de tocar nada,
  con frases nuevas escritas a mano (de correo y de T&M) y en inglés
  (nombres con «de la», negocios hispanos al principio de la línea, marcas
  con guion, correos), y se arregló: las tres palabras sueltas cuentan
  también con mayúscula al empezar el texto o una frase («Por favor confirme
  que la recibió» y «Se la mando por aquí», que producción veía, se le
  escapaban desde los retoques); un «de», «del», «la», «las», «los» o «el»
  delante de un nombre no cuenta («Attn: María del Carmen de la Rosa», «Hi
  Mrs. de la Rosa, the invoice for Plaza de la Cruz is attached.», «El
  Palacio de los Jugos», «La Quinta Inn», «Del Taco» frenaban ya en
  producción; «de la Sra. García» sí cuenta); ve las palabras de un correo
  que el inglés no tiene (gracias, saludos, «por favor», aquí, confirme,
  recibido, usted…: «Muchas gracias por su negocio») y el pasado con tilde
  de T&M (cambié, instalé, conecté, puse, quité, revisé, terminé…), quemado,
  reconectar y receptáculo; solo quita como correo lo que lo parece, con un
  dominio con punto («8 horas@$95» vuelve a frenar, como en producción); una
  palabra pegada a otra con un guion no cuenta («techo-bloc», «Nueva-Tech»,
  «www.casa-nueva.example»), ni «Atico International», «Nuevo's Bakery»,
  «Luz interior design studio», «Luz en route», «2 Pies Bakery», ni la «y»
  de «y or n», de «delta y transformer» o de la estrella detrás de un número
  («4-wire y feeder»); «Wire y conduit» y «Phase y neutro», sin número, sí.
  **Y al revisar eso** se vio que no contar «el», «la» o «de la» delante de
  cualquier palabra con mayúscula le hacía perder el T&M escrito con
  mayúsculas («Se cambió el Panel de la Casa», «El Panel de la Casa», «Cable
  para el AC de la Sala», que producción veía). Ahora un nombre deja fuera
  solo un «de»/«del» con su artículo delante de él y la palabra con
  mayúscula al empezar una frase delante de él; «el», «la», «los» y «las»
  en minúscula cuentan en lo demás; y las palabras de la casa que en T&M se
  escriben con mayúscula (Sala, Cocina, Casa, Garage, Baño, Cuarto, Piscina,
  Lanai, Oficina, Pasillo, Comedor, Closet, Ático, Panel, Bomba, Nevera,
  Secadora, Lavadora, Calentador, Breaker, Outlet, Meter, Switch, Cable) no
  son un nombre. Ve también el pasado de lo que se hizo (cambió, reemplazó,
  quemó, aprobó, hizo, puso…; cambiamos, tiramos, pusimos…; cambiaron,
  instalaron…), «falta», «aviso» y «Gracias Don Pedro», «Saludos Sra. López»
  (los saludos con mayúscula delante de Sr., Sra., Don o Doña; no detrás de
  Mr., Mrs., Ms. o Dr., con cualquier blanco detrás del punto, también el
  duro: «Hi Mr. Cambie»); y no confunde la «Y» de una lista
  («Permit pulled: Y. Inspection passed: Y. …»), «Con Edison» o «Para Ti
  Boutique» al empezar una frase, ni la «y» de «Three-phase y …», «Three
  phase y …» o «Pre-wired y …» (un número en letra, o una palabra que acaba
  en phase o wire(d)). La palabra con mayúscula al empezar una frase
  delante de un nombre sí cuenta si detrás del nombre sigue «de/del», con
  su artículo o sin él, y una minúscula: es T&M con una palabra en
  mayúscula («El Fan de la sala no prende», «El Inspector de la ciudad vino
  hoy», «La Cámara de la entrada no graba», que producción veía), no un
  negocio («El Patio de la Casa Restaurant» no cuenta).
  **Y al revisarlo otra vez** se vio que lo escrito **todo en MAYÚSCULAS o
  en Title Case** se le escapaba («EL PANEL DE LA CASA», «SE LA MANDO POR
  AQUÍ», «Se Fue La Luz En La Cocina»: producción lo veía, porque contaba
  las tres palabras sin mirar la mayúscula, y por eso también frenaba
  «ATTN: MARÍA DEL CARMEN DE LA ROSA»), y que juntar las palabras unidas
  por un guion le hacía perder «16 horas-hombre» (producción lo veía) y
  «Sala-comedor: …» o «Timbre-cámara …». Ahora, si ninguna palabra empieza
  con minúscula, la mayúscula no dice si algo es un nombre, y las tres
  palabras se cuentan sobre el texto en minúscula (la «y», solo entre dos
  palabras) si una no puede ser de un nombre (con, sin, para, por, al, en,
  un, una, que, se, o «el/la/de…» delante de una palabra de la casa: «EL
  PANEL», «DE LA SALA»; «al» y «se» no cuentan detrás de un calibre de
  aluminio —«#4 AL», «4/0 AL», «2-2-2-4 AL», «4/0-4/0-4/0-2/0 AL», «3-350
  AL», «#4 AWG AL», «500 KCMIL AL», «2/0 AL SE»—, ni detrás del aislante
  «-2» de un conductor —«4/0 XHHW-2 AL», «USE-2 AL», «RHH/RHW-2 AL», «THWN-2
  AL»: solo esos aislantes, no cualquier letra con guion y cifra; «EL PANEL
  DEL APTO B-2 SE CALIENTA» sí cuenta—, ni pegados a «#» o a «/»
  —«AL/CU»—, ni «se» delante de una cifra o de una calle —«4500 SE 1ST
  AVE», «… SE … BLVD»—, que son el aluminio y el cable SE de una lista de
  materiales o el SE de una dirección; la medida de un cable NM o de un
  breaker —«12/2», «12-2», «20/2», «2/20»— no es un calibre de aluminio, y
  «EL BREAKER SE DISPARA…», «EL BREAKER DE 20 SE DISPARA», «TIRAR CABLE DE
  LA CAJA AL PANEL», «CABLE DE LA CAJA 1 AL PANEL», «TIRAR 12/2 AL OUTLET
  DE LA COCINA» o «EL BREAKER DE 20/2 SE DISPARA» sí) y si no hay una palabra inglesa de factura (the,
  for, at, new, install, replace, upgrade, circuit, lighting…) ni de un
  negocio o un saludo (Job, Bill to, Customer, Attn, Hi, LLC, Restaurant,
  Bakery, Store…); las de un correo y «quemado», solas o delante de una
  palabra española («MUCHAS GRACIAS POR SU NEGOCIO», «GRACIAS DON PEDRO»,
  «BREAKER QUEMADO»; «GRACIAS MADRE CAFE» no). Ya no junta los guiones:
  una palabra que cuenta solo en minúscula no cuenta seguida de un guion
  («techo-bloc», «Nueva-Tech»), y una dirección web se quita como un correo
  («www.casa-nueva.example»). «Quemado» con mayúscula cuenta como «Gracias»
  (no detrás de Mr. ni delante de un nombre o de «'s»: «Hi Mr. Quemado»,
  «Quemado's BBQ»). Probé también contar en MAYÚSCULAS las palabras que
  solo cuentan en minúscula (nuevo, cajas, hora, cocina, atico…) y «50
  PIES»: en MAYÚSCULAS ve 88 frases más, pero confunde 18 más de (c), y 7
  más tal como están escritas («750 NUEVA AURORA AVE», «CÁMARA
  RESIDENCE», «ATICO LOFTS», «750 Nueva Aurora Ave»), y no va.
  Medida (columnas: producción e21bb98 | retoques 5f32aee | segunda vuelta
  7cfe230 | ahora; las frases en el banco de pruebas, no en el repositorio;
  «en MAYÚSCULAS» y «en Title Case» son las mismas frases pasadas así; las
  filas «revisión de la vuelta 4c», «revisión de la vuelta 5», «revisión
  del retoque» y «revisión del retoque del cable NM» son los corpus de
  sus revisores):

  | conjunto | n | e21bb98 | 5f32aee | 7cfe230 | ahora |
  |---|---|---|---|---|---|
  | (a) app y casa, español (ve) | 106 | 56 | 101 | 101 | 101 |
  | (b) a mano, vueltas anteriores (ve) | 594 | 131 | 398 | 545 | 548 |
  | (c) inglés, vueltas anteriores (confunde) | 1813 | 9 | 113 | 3 | 3 |
  | (a) app y casa, español, en MAYÚSCULAS (ve) | 106 | 56 | 100 | 100 | 100 |
  | (b) a mano, vueltas anteriores, en MAYÚSCULAS (ve) | 594 | 131 | 372 | 426 | 440 |
  | (c) inglés, vueltas anteriores, en MAYÚSCULAS (confunde) | 1813 | 9 | 72 | 0 | 1 |
  | (a) app y casa, español, en Title Case (ve) | 106 | 56 | 100 | 100 | 100 |
  | (b) a mano, vueltas anteriores, en Title Case (ve) | 594 | 131 | 372 | 426 | 433 |
  | (c) inglés, vueltas anteriores, en Title Case (confunde) | 1813 | 9 | 72 | 0 | 1 |
  | correo y T&M de la vuelta 4 (ve) | 127 | 22 | 45 | 48 | 122 |
  | inglés de la vuelta 4 (confunde) | 244 | 11 | 33 | 24 | 0 |
  | español de las revisiones de las vueltas 4 y 4b (ve) | 255 | 127 | 168 | 140 | 230 |
  | inglés de las revisiones de las vueltas 4 y 4b (confunde) | 362 | 53 | 95 | 39 | 12 |
  | español del revisor 4b (ve) | 243 | 110 | 159 | 139 | 218 |
  | inglés del revisor 4b (confunde) | 348 | 33 | 75 | 43 | 49 |
  | es-mias-12 de la vuelta 4c (ve) | 69 | 39 | 51 | 38 | 64 |
  | en-mias-12 de la vuelta 4c (confunde) | 129 | 17 | 25 | 3 | 8 |
  | revisión de la vuelta 4c: inglés de factura y de correo (confunde) | 211 | 11 | 20 | 10 | 4 |
  | revisión de la vuelta 4c: inglés adversario (confunde) | 88 | 22 | 24 | 4 | 7 |
  | revisión de la vuelta 4c: inglés en MAYÚSCULAS, realista (confunde) | 44 | 2 | 2 | 0 | 0 |
  | revisión de la vuelta 4c: frases exactas de sus hallazgos, inglés (confunde) | 33 | 6 | 17 | 17 | 3 |
  | revisión de la vuelta 4c: correo y T&M (ve) | 119 | 31 | 61 | 58 | 101 |
  | revisión de la vuelta 4c: mayúscula al empezar, nombres (ve) | 80 | 30 | 39 | 39 | 64 |
  | revisión de la vuelta 4c: «El/La + Mayúscula + de la …» (ve) | 47 | 36 | 37 | 21 | 41 |
  | revisión de la vuelta 4c: frases exactas de sus hallazgos, español (ve) | 17 | 3 | 8 | 2 | 16 |
  | español escrito para la vuelta 5, antes de arreglar (ve) | 56 | 40 | 43 | 28 | 48 |
  | inglés escrito para la vuelta 5, antes de arreglar (confunde) | 45 | 17 | 17 | 0 | 4 |
  | frases exactas de los hallazgos de la revisión 4c, español (ve) | 13 | 13 | 13 | 1 | 13 |
  | frases exactas de los hallazgos de la revisión 4c, inglés (confunde) | 12 | 8 | 8 | 0 | 0 |
  | revisión de la vuelta 5: T&M en MAYÚSCULAS con una cifra junto al SE o al AL (ve) | 35 | 33 | 33 | 13 | 33 |
  | revisión de la vuelta 5: T&M en MAYÚSCULAS, también en Title Case (ve) | 144 | 132 | 135 | 72 | 132 |
  | revisión de la vuelta 5: «El/La + Mayúscula + de la …», también en MAYÚSCULAS y en Title Case (ve) | 216 | 162 | 192 | 135 | 188 |
  | revisión de la vuelta 5: inglés de factura y de correo, también en MAYÚSCULAS y en Title Case (confunde) | 336 | 99 | 99 | 0 | 2 |
  | español en MAYÚSCULAS con una cifra junto al SE o al AL, escrito antes de medir (ve) | 30 | 21 | 26 | 13 | 26 |
  | inglés en MAYÚSCULAS con AL/SE junto a cifras o en direcciones, escrito antes de medir (confunde) | 19 | 3 | 3 | 0 | 0 |
  | revisión del retoque: cable NM y breakers en MAYÚSCULAS («TIRAR 12/2 AL …», «EL BREAKER DE 20/2 SE …») (ve) | 27 | 26 | 26 | 3 | 26 |
  | revisión del retoque: T&M en MAYÚSCULAS (ve) | 48 | 31 | 40 | 23 | 42 |
  | revisión del retoque: «El/La + Mayúscula + de la …» (ve) | 56 | 42 | 46 | 39 | 54 |
  | revisión del retoque: sondas españolas (ve) | 51 | 48 | 50 | 24 | 43 |
  | revisión del retoque: inglés realista con AL/SE, direcciones y negocios (confunde) | 135 | 44 | 44 | 1 | 2 |
  | revisión del retoque: sondas inglesas dirigidas (confunde) | 82 | 57 | 57 | 1 | 34 |
  | cable NM y breakers en MAYÚSCULAS, escrito antes de medir (ve) | 20 | 19 | 20 | 2 | 20 |
  | inglés en MAYÚSCULAS con series de aluminio («2-2-2-4», «1/0-1/0-1/0-2», «3-350 AL»), escrito antes de medir (confunde) | 14 | 9 | 9 | 0 | 0 |
  | revisión del retoque del cable NM: aluminio y SE en inglés, en MAYÚSCULAS (confunde) | 70 | 46 | 46 | 0 | 13 |
  | revisión del retoque del cable NM: T&M con cable NM y breakers en MAYÚSCULAS (ve) | 55 | 53 | 54 | 5 | 53 |
  | revisión del retoque del cable NM: sondas inglesas («XHHW-2 AL», «XHHW AL») (confunde) | 5 | 5 | 5 | 0 | 2 |
  | revisión del retoque del cable NM: sondas españolas («2-100 SE», «2/0 AL») (ve) | 7 | 7 | 7 | 0 | 3 |
  | inglés en MAYÚSCULAS con el aislante «-2» («4/0 XHHW-2 AL»), escrito antes de medir (confunde) | 16 | 10 | 10 | 0 | 0 |
  | español en MAYÚSCULAS con una letra, un guion y una cifra delante del SE o del AL («APTO B-2 SE»), escrito antes de medir (ve) | 14 | 14 | 14 | 0 | 13 |
  | TODO el español (ve) | 2495 | 1254 | 1807 | 1516 | 2262 |
  | TODO el inglés (confunde) | 4014 | 467 | 709 | 158 | 134 |
  | TODO el español, en MAYÚSCULAS (ve) | 2210 | 1028 | 1504 | 1059 | 1827 |
  | TODO el inglés, en MAYÚSCULAS (confunde) | 3764 | 391 | 533 | 37 | 115 |
  | TODO el español, en Title Case (ve) | 2210 | 1028 | 1504 | 1059 | 1818 |
  | TODO el inglés, en Title Case (confunde) | 3764 | 391 | 533 | 53 | 109 |

  (Las filas de la revisión del retoque, las de la revisión del retoque
  del cable NM y las de debajo de cada una pasan también a MAYÚSCULAS y a
  Title Case en las filas TODO. En e0e2f8a, antes del retoque del cable
  NM, en MAYÚSCULAS, cualquier «N/M» o «N-M» delante del «AL» o del «SE»
  contaba como calibre, y se perdía «TIRAR 12/2 AL OUTLET DE LA COCINA» o
  «EL BREAKER DE 20/2 SE DISPARA»: de la fila del cable NM veía 8 de 27, y
  de la escrita antes de medir, 6 de 20. Con el retoque del cable NM el
  «-2» del aislante («4/0 XHHW-2 AL, …») volvía a contar y frenaba la
  lista; el retoque del aislante lo quita con una lista cerrada de
  aislantes (XHHW, XHHN, XHWN, THHN, THWN, THW, THHW, USE, RHW, RHH), no
  con cualquier letra con guion y cifra, que perdía «EL PANEL DEL APTO B-2
  SE CALIENTA». Frente a e0e2f8a, de las frases medidas —no es una
  garantía para las demás—, en cada una de las tres formas ve 59 españolas
  más y no deja de ver ninguna, y en inglés frenan 9 más, todas del corpus
  de la revisión del retoque del cable NM y todas listas de aluminio en
  MAYÚSCULAS sin «#» con la forma del T&M español «TIRAR 12/2 AL …» (ver
  abajo); producción también las frenaba. Ninguna otra frase inglesa
  medida cambia; fuera de lo medido, frena también, por ejemplo, un
  nombre con «DE LA» y un solo material de aluminio con la medida de un
  cable NM o de un tubo («DE LA CRUZ RESIDENCE - 6/3 AL SER CABLE»), que
  producción también frenaba.)

  De lo que producción veía, no ve: «La de Wilfredo ya se la mandé» («La»
  y «de» delante de un nombre no cuentan, como en «La Quinta Inn» o «de la
  Rosa»), «Para El AC de la Sala» (la mayúscula en medio de la frase), «El
  Smoke detector de la sala suena» (dos palabras con mayúscula delante de
  «de la»), «El Fan de la Sala no prende» o «El Inspector de la Ciudad vino
  hoy» (con mayúscula también la palabra de detrás de «de la»: es la forma
  de «El Patio de la Casa Restaurant», que no debe contar; «El Fan de la
  sala no prende» sí), «TIRAR #4 AL PANEL DE LA BOMBA» o «TIRAR #6 AL …»
  (en inglés, «#4 AL» es el #4 de aluminio), «TIRAR 1/0 AL SUBPANEL DE LA
  CASA» o «TIRAR 4/0 AL METER …» («1/0 AL» es el 1/0 de aluminio), «EL
  BREAKER DE 2-100 SE DISPARA» o «EL PANEL DEL APTO B-120 SE CALIENTA» (el
  «-100» tiene la forma del «3-350» de un juego en paralelo; «EL BREAKER DE
  2-30 SE DISPARA CADA RATO», sí), «TIRAR 3 #10 THWN-2 AL PANEL DE LA
  COCINA» (el «-2» del aislante delante de «AL» es el de una lista de
  aluminio; con «THHN», sí) y, en MAYÚSCULAS o en Title Case, «CÁMARAS DEL FRENTE Y DE
  ATRÁS» y «EL INSPECTOR DE LA CIUDAD VINO HOY» y las de su forma (todas
  sus palabras pueden ser de un nombre, como en «EL PALACIO DE LOS
  JUGOS»). De lo que veía
  7cfe230, en MAYÚSCULAS «FAN DEL ATICO» y «ATICO SIN LUZ», y en Title Case
  «50 Pies De Cable» o «2 Dias» («Atico» y «Pies» con mayúscula son también
  «Atico Lofts» y «2 Pies Bakery»). Lo que confunde del inglés trae una
  palabra española que el cliente lee («Unit price per hora? no», «Replace
  3 cajas? …», «… Gracias!», «Thanks again! Saludos, Ramiro», «Que tenga un
  buen día», «300 Calle de la Única»), una dirección de correo sin dominio
  («pagos@maxpower»), un negocio o un apellido que es una palabra de la
  lista o de la casa («Falta Cafe», «Puso Properties», «Usted Salon»,
  «Customer: Hector Quemado», «Customer: Robert Cambie», «Attn: Mr. Robert
  Cambie», «Attn: Mr. Robert Quemado» (con el nombre de pila entre «Mr.» y
  el apellido), «Job: La Sala de Juegos arcade», «RESTAURANTE EL PATIO DE LA CASA - OUTDOOR FANS», que
  producción también frenaba), una dirección en MAYÚSCULAS con SE y una
  calle que no acaba en ST, AVE, BLVD… («DE LA CRUZ RESIDENCE - 4500 SE ZZ
  TRL», que producción también frenaba), una lista de aluminio en
  MAYÚSCULAS sin «#» con la cuenta y el calibre («3-2 AL, 1-4 AL GND, …»,
  «4-2 AL XHHW, …»), con una serie de dos («1/0-2 AL, …») o con la medida
  de un cable NM o de un tubo («12/2 AL MC, …», «6/3 SE CABLE, …», «6-3 SE
  CABLE, …», «SE 6/3 AL, …», «3/4 AL FLEX, …»), que tienen la forma del T&M
  español «TIRAR 12/2 AL …» (producción también las frenaba; e0e2f8a no,
  porque perdía el T&M), una lista con el aislante sin el «-2» («(3) 4/0
  XHHW AL, (1) 2/0 XHHW AL, …»: frenaba en todas las versiones), un nombre
  con «DE LA» y un solo material de aluminio con la medida de un cable NM o
  de un tubo, o un SE CABLE («DE LA CRUZ RESIDENCE - 6/3 AL SER CABLE»: con
  «de» y «la», ese «AL» basta; producción también lo frenaba), o un nombre forzado para probarlo («Atico,
  LLC», «Familia de la Torre y de la Vega», «Hi Gracias, …», «El Rincon de
  la abuela» con la segunda palabra en minúscula, que producción también
  frenaba); la casilla los resuelve. No ve
  todavía «Mover el meter», «Buenas noches», «Con mucho gusto», «El Panel
  del Garage» o «LA LUZ DEL PORCH NO PRENDE» (dos palabras sueltas).
  El aviso del borrador (`en_espanol`, frena hasta confirmarlo con la casilla «Lo mando así aunque parezca español (el cliente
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
hay que desplegarla. **c11-pruebas tiene ahora 66 pruebas** (de la 58 a la 66,
lo de esta revisión; fallan con la c11 de antes; la 64 y la 65, también con
la de los retoques sin su segunda vuelta, y con la segunda vuelta antes de
revisarla: los apellidos y los correos; la 66, también con la segunda vuelta
revisada, 7cfe230: lo que se le escapaba, los nombres con «de la», y tras
revisar eso el T&M con mayúsculas, «Gracias Don …», la «Y» de una lista y
«Three-phase y …»; y tras revisarlo otra vez, también con esa versión
revisada: lo escrito todo en MAYÚSCULAS o en Title Case, «16
horas-hombre» y «Hi Mr. Quemado»; y «El Fan de la sala no prende», el «AL»
y el «SE» de los conductores y de las direcciones en MAYÚSCULAS —sin perder
«EL BREAKER DE 20 SE DISPARA» ni «CABLE DE LA CAJA 1 AL PANEL»— y «Hi Mr.
Quemado» con un espacio duro; y, en el retoque, la medida de un cable NM o
de un breaker: «TIRAR 12/2 AL OUTLET DE LA COCINA», «TIRAR 12-2 AL …» y
«EL BREAKER DE 20/2 SE DISPARA», sin confundir «3-350 AL» ni «2-2-2-4
AL»; y, en el retoque del aislante, el «-2» de una lista de aluminio
—«4/0 XHHW-2 AL», «4/0 USE-2 AL»—, sin perder «EL PANEL DEL APTO B-2 SE
CALIENTA»). El arreglo acepta también las dos
versiones anteriores de sí mismo que estuvieron en el repositorio unas
horas (8405c15 y 5f32aee); la de 7cfe230 no salió del banco, ni las de
sus revisiones (la última, e0e2f8a, y su retoque del cable NM), y con
ellas para con MX000 sin tocar nada.

*(26-dic)* La función «facturas» pasa a la **versión «facturas 2026-12-26.1»**
(la del PDF, «facturas-pdf 2026-12-05.1», no cambia). Un Enter en las notas, en
el «How to pay» o en los términos es un renglón nuevo en el PDF, y no un «?».
Los signos más corrientes de los que no se ven y vienen al pegar un texto se
quitan (ocho; la lista está en `pdf.ts`). Los demás que la letra del PDF no
sabe escribir (una carita, el Ω, una marca de dirección) salen «?», y la
función avisa de cuántos y cuáles. Unas notas en las que no queda texto no
pintan el bloque «Notes», y unas notas largas siguen en la hoja siguiente. Las
facturas corrientes salen idénticas, byte a byte.
La **versión 331 de la app** lleva a la vista, en
el teléfono, el resultado de «Hacer el PDF» y de «Mandar» cuando fallan, y
avisa en el borrador, sin frenar, de los signos que saldrían «?». Primero se
despliega la función y después se publica la app; las dos mezclas (función
nueva con la app de antes, y al revés) se probaron en el banco. Las dos cosas
quedaron puestas el 26-dic, en ese orden, con el sí de Edgar: la función
desplegada es idéntica, byte a byte, a la del repositorio, y la página pública
sirve la v331.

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
- **Quién marca «pagada» en la ficha después del corte** (resuelto el 9-dic,
  C-P3 paquete B): la Bandeja (c17, marca 2026120901). Al cobrar la factura
  por una tarjeta de la Bandeja, o su rutina cuando la cobró un pago en línea
  (`fn_bandeja_cobradas`), la factura queda cobrada, «Cobrado» de la obra
  sube una sola vez (en una obra con «Cobrado» atrasado, solo el dinero
  nuevo de esa factura: el atraso viejo lo corrige Edgar) y el hito pasa de
  «facturado» a «cobrado» si cuadra a ±$1 (ver `f19-bandeja.md`). **El aviso 64** mira ahora también el hito: la
  cobrada entera en el libro y ya marcada cuyo hito sigue como «facturado»
  (el cliente lo ve «Invoiced»); y, al revés, el hito que dice «cobrado» de
  una factura de la app sin marcar que en el libro todavía debe (un pago que
  se deshizo o se devolvió). Lo que quede en el 64 es lo que la Bandeja
  no marca sola: lo que quedó sin saldo sin un cobro, o un hito cuyo monto
  no cuadra con el de su factura. En producción:
  `docs/conta/arreglos/2026-12-09-cobrado-y-freno.sql` (de c11 solo cambia
  `fn_emision_control`). La casilla «pagada» no se retira (f15).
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
6. Probar la emisión antes del corte **solo con una obra de prueba**. La
   guía del ensayo (una hora, del 15 al 17-dic), paso a paso:
   `docs/conta/guia-ensayo-facturacion.md`. El manual del día a día desde el
   2 de enero (facturar, mandar, cobrar, anular, qué mirar y el plan B):
   `docs/conta/OPERACION.md`, §8.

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
4. Pegar `docs/conta/c11-pruebas.sql`: **66 filas en true**. Con la c11 de
   antes del arreglo (o con una versión anterior del arreglo) para al empezar
   con MX000 y dice que antes va el arreglo; no toca nada.
5. Facturas → Ajustes → **«Comprobar»**: dice quién manda el correo y qué
   falta para el correo y el pago en línea.
