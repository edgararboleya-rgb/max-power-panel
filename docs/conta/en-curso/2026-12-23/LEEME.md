# La tanda del 23-dic-2026 (entrega única)

Los dos diseños de esta carpeta ya están **construidos y probados en la rama**, encima de C-F43 (la regla de los gastos sin foto) y con sus dos retoques. Todo va a producción en **una sola entrega**. Nada de esto está en producción todavía: hoy producción tiene los puentes en la marca 2026120901, el banco en la 2026121801 y la Bandeja en la 2026121803.

## Qué es la tanda

- **C-F43**: el cargo pendiente del banco que cuadra exacto con un gasto anotado en Operaciones sin foto entra al libro con ese gasto (su cuenta, su obra y su CO). Entra solo únicamente el caso sin dudas; lo demás se pregunta en su tarjeta, que dice por qué. **Qué es «sin dudas»** (la regla de hoy, 24-dic): un solo gasto cuadra con el cargo, el banco nombra al proveedor que se anotó en ese gasto y el movimiento es una compra. Los cuatro últimos de la tarjeta solo descartan (si el gasto dice otra tarjeta, no es ese); ya no bastan para que entre.
- **C-F44** (`cf44-diseno.md`): el gasto sin foto cuyo cargo YA estaba registrado se une a ese registro sin tocar el libro: solo, si dicen lo mismo; con su aviso, si algo difiere. Y el aviso «le falta un dato» dice cuál.
- **C-F45** (`cf45-diseno.md`): «Es mío, no de la empresa» en la tarjeta de un depósito, que lo deja registrado ahí mismo con su explicación; el siguiente depósito de la misma persona sale propuesto. Y la etiqueta «obra:» de la tarjeta dice la obra de lo que la tarjeta propone.

**El límite de esa regla, dicho claro.** El banco escribe el nombre de la tienda y, detrás, números, la ciudad y el estado. Si junto al nombre hay cualquier otra palabra que la app no reconozca, pregunta. Pero si OTRO negocio se llama exactamente igual que el proveedor anotado y el banco solo le añade números, ciudad o estado, no hay nada en ese texto que los distinga: con el mismo monto al centavo, un solo gasto que cuadre y las fechas en orden, entraría solo. Y cuando el banco corta el nombre, lo que queda solo cuenta como el de una cadena conocida si le faltan como mucho dos letras y no lleva delante las letras de un procesador de tarjetas («THE HOME DEPO» cuenta como Home Depot; «SQ *CITY ELEC» no cuenta como City Electric). Lo demás que venga cortado, pregunta. Todo lo que entra solo queda en «Registrado solo» y se deshace ahí.

Las tres capas quedan con la misma marca: **2026122301** (c3, c6 y c17). Los diseños son la especificación; donde el código y el diseño no coinciden, lo dice `pruebas/conta/README.md` en el apartado de cada uno («Queda dicho»). Sus números de línea ya no valen: se busca por nombre de función. Los dos mencionan nombres de archivo que no llegaron a existir o que ya no están (`2026-12-23-gasto-ya-registrado.sql`, `2026-12-20-gasto-sin-foto.sql`): lo que se pega es lo de abajo.

## El orden de la entrega

Producción tiene que tener ya pegado `2026-12-20-control-rapido.sql` (si falta, la primera parte se para y lo dice, sin tocar nada).

| Orden | Qué | Tamaño | md5 |
|---|---|---|---|
| 1 | **Publicar la app de hoy** (`js/conta.js` y el número de versión). Va ANTES de pegar nada | | |
| 1 bis | **Abrir la app en cada teléfono, iPad y computadora donde se use, y mirar que diga «Versión 329»** (dónde se mira, abajo). Si dice 328, cerrarla del todo y abrirla otra vez. **No pegar nada hasta verlo en todos** | | |
| 2 | Pegar `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql` | 299.508 bytes | `b94c6618cccb4cc897179de47c158c85` |
| 3 | Pegar, enseguida, `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-2de2.sql` | 590.346 bytes | `f6e993d5f68735ffbb889f3f34a088aa` |
| 4 | En la app, tocar **«Casar otra vez»**, arriba en la Bandeja | | |
| 5 | Pegar el archivo privado de los dos depósitos | (no está en este repositorio: se entrega aparte) | |

Cada archivo se pega **entero**, en una pestaña vacía del SQL Editor de Supabase, y **Run**; mejor con la app cerrada mientras se pega.

- **Dónde se mira la versión (paso 1 bis).** Dentro de la app, tocando el círculo con las iniciales, arriba a la derecha: en esa lista dice «Versión 329». En el teléfono también sale en «Más», en la línea del nombre. Antes de entrar, sale al pie de la pantalla de la contraseña: «mxpes.com · v329». El menú de la izquierda no la dice. Si una app abierta se quedó en la 328, trabajaría con la base nueva y con la pantalla de antes, que es justo lo que se quiere evitar (el punto siguiente).
- **Por qué la app va primero.** Con la pantalla de hoy y la base de antes no cambia nada: lo nuevo de la pantalla no aparece hasta que la base lo trae. Al revés no: con la base nueva y la pantalla de antes, en la tarjeta de un cargo con su gasto hay botones que la base no obedece o que contestan que la opción ya no está, y «Es mío» en un depósito se registra con el texto de antes (nada se registra mal, pero no es para dejarlo así). Probado en su día: `pruebas/conta/README.md`, «El orden de publicar» en C-F43 y «La pantalla publicada con la base de hoy» en C-F45. Que la pantalla de hoy vale con la base de antes lo comprueba quien lleva la pantalla, con las escenas «con una base de antes» de `pruebas/conta/pantalla.js`, antes de publicarla.
- **Por qué el arreglo va en dos partes.** Se midió: lo que se copia tal cual de las capas (las 58 funciones con sus permisos y comentarios) ya suma más de 750.000 bytes, y un pegado tiene que quedar por debajo de 650.000. La primera parte pone los puentes y el banco (c3 y c6; 18 funciones y la tabla nueva); la segunda, la Bandeja (c17; 40 funciones y el interruptor nuevo).
- **Entre la primera y la segunda** la app funciona como antes de pegar nada: la Bandeja sigue siendo la de antes y nada de lo nuevo se usa. No queda nada a medias, pero no se deja así: la segunda va enseguida.
- **El paso 4.** «Casar otra vez» hace que el banco vuelva a mirar lo pendiente y que la Bandeja haga su pasada en ese momento: ahí entra solo lo que no tiene dudas (ver «Lo que cambia desde la segunda parte»).
- **El archivo privado va el último.** Si se pega antes de las dos partes, o con solo la primera, se niega con su propio mensaje en español y no toca nada.

## Lo que hay que VER para seguir

- Después de la primera parte, una tabla de **7 filas que empiezan por «ok:»**. Después de la segunda, **10 filas que empiezan por «ok:»**. Solo con eso se sigue.
- **Cualquier otra cosa es parar y avisar**, porque quiere decir que no se aplicó nada o que hay que mirarlo: un «Success» sin filas, una fila que empieza por «NO:», un error en inglés (por ejemplo, uno de sintaxis o «canceling statement…»).
- Un error en español empieza por «… NO se aplicó, no se tocó nada: …» y dice él mismo qué hacer.
- **Si sale un error en inglés que empieza por «canceling statement»**, no se aplicó nada: la base cortó el pegado. Se espera un minuto y se pega ese archivo otra vez, entero; si vuelve a salir, se avisa.
- **Cada parte es una sola orden: entra entera o no entra.** Todo va dentro de un solo bloque (lo que mira antes de tocar nada, lo nuevo, las marcas —que van después de todo lo nuevo—, los sellos y la comprobación del final), y detrás solo va la consulta que enseña las filas. Lo que el bloque encuentra mal, y lo que le falle mientras corre (la base ocupada, el tiempo del editor, algo que nadie esperaba), lo dice en español y no deja nada puesto. La segunda no entra si falta la primera, ni si la tabla nueva de la primera ya no está como ella la deja.
- **Pegar cualquiera otra vez no cambia nada**: enseña otra vez sus 7 o sus 10 filas «ok:», y la primera dice «ok: ya tenía…».
- **Si al editor le llega el texto cortado** (solo el principio, hasta donde sea), no queda nada a medias. Lo normal es que la base lo rechace entero con un error de sintaxis, en inglés, y no ponga nada (también cuando el corte cae a mitad de la consulta del final). Si solo llegó la cabecera (los comentarios), no entra nada y no hay filas. Solo si el corte cae justo donde acaba el bloque, la parte entra entera y no enseña ninguna fila. En todos los casos se avisa, y lo que sigue es pegar el archivo otra vez, entero: o entra, o dice «ya tenía»; y enseña sus filas.
- **Si el editor se queda sin contestar** o se cierra a media corrida, se pega esa parte otra vez: o dice «ya tenía» (había entrado entera) o entra. No queda a medias.

## Cuándo NO pegar

Lejos de las tareas que la base corre sola. Según las capas, en diciembre y en hora de Miami:

| Hora de Miami | Qué corre sola la base |
|---|---|
| de 6:00 a 6:45 de la mañana | el banco (6:00), la cuadrilla (6:12), **la rutina de la Bandeja (6:18)**, el contador (6:25) y la ronda (6:45) |
| de 3:50 a 4:00 de la tarde | la cuadrilla (3:50), **la rutina de la Bandeja (3:54)** y el contador (4:00) |
| cada cuarto de hora (minutos 7, 22, 37 y 52) | la base mira los cobros de Stripe |

Lo prudente es no pegar de 5:55 a 6:50 de la mañana ni de 3:45 a 4:05 de la tarde. Si una de esas tareas escribe algo justo mientras se pega (o alguien está usando la app), la parte puede negarse con «… NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, un recibo o un registro). Pégalo otra vez.», o con «la base estaba ocupada…». En los dos casos no queda nada puesto, y **se arregla pegando esa parte otra vez, entera**. (En el banco de pruebas, con la rutina de la Bandeja arrancando a propósito mientras se pegaba: 24 intentos, 17 entraron a la primera y 7 se negaron así y entraron al pegarlos otra vez; los 24 acabaron igual.)

## Lo que cambia desde la segunda parte

**Desde que entra la segunda parte, el cargo del banco que cuadra exacto con un gasto anotado en Operaciones sin foto ENTRA SOLO AL LIBRO, SEA CUAL SEA SU MONTO**, cuando es el caso sin dudas. El tope de «hasta cuánto cada cargo» de los ajustes de la Bandeja **no cuenta para estos**: ese tope es para los cargos que entran por la regla de un comercio; aquí el monto y la obra los escribió el dueño al anotar el gasto, y el banco confirma el monto al centavo.

- **Cuántos son y de cuánto**, antes de pegar nada: lo dice, uno a uno, la consulta previa del gasto sin foto (abajo). Aquí no se ponen cifras de verdad. La segunda parte, al entrar, también dice en dos de sus filas «ok:» cuántos son HOY de cada clase.
- **Cuándo entran**: el arreglo no registra ni une nada. Entran después, en la primera pasada de la Bandeja: al abrirla (o al tocar «Casar otra vez», el paso 4), o en la siguiente pasada programada (la tabla de arriba), lo que ocurra antes. Desde la app la pasada solo corre con el código del teléfono puesto, como un «Así es»; sin él, entran en la pasada programada. Unos cargos dejan paso a otros, así que no todo entra en la primera pasada.
- **Qué se pregunta, en vez de entrar solo.** La tarjeta propone el gasto y dice por qué no entró; casi siempre se contesta con un toque. Hay dos excepciones: si ya hay un recibo por ese mismo monto en el libro, esperando su cargo, la tarjeta manda antes a «Casar otra vez»; y si el banco dice que el movimiento es otra cosa que la app ya conoce (un retiro del cajero, la nómina, el pago de una tarjeta, un traspaso entre cuentas, intereses o un cargo del banco), no entra solo, y sale la tarjeta de siempre para eso, que **no propone el gasto**. Se pregunta cuando:
  - el banco nombra a otra tienda, o escribe junto al nombre una palabra que la app no reconoce, o corta el nombre (salvo el de una cadena conocida al que le faltan una o dos letras, como se dice arriba), o el gasto no dice el proveedor;
  - el movimiento no es una compra: un Zelle, un cheque, una transferencia, un pago de impuestos, una cuota… Si el banco nombra a un prestamista, la tarjeta avisa además de que va a pedir el porqué por escrito;
  - el gasto tiene una fecha posterior a la del cargo, o de más de un día después de la compra (si el banco dice qué día fue);
  - ya está en el libro, esperando su cargo, otro recibo que puede ser de esa misma tienda, con otro total. (Si ese recibo todavía no está en el libro porque le falta un dato, eso por sí solo no hace preguntar.)
  - hay otro recibo por ese mismo monto, ya en el libro o al que le falta un dato;
  - dos gastos cuadran con el mismo cargo, dos cargos con el mismo gasto, o ese gasto parece de un cargo que ya se registró;
  - el mes de ese cargo ya está cerrado o conciliado, la regla de su categoría está sin confirmar, o lo que había entrado se deshizo antes.

  Con esta regla entran solos menos cargos que con la que se probó el 23-dic: es a propósito. En una simulación con 2.700 compras inventadas, la de antes metía 14 mal y la de hoy ninguna, a cambio de unos 217 toques más.
- **Cómo se deshace**: cada uno queda en la Bandeja, en «Registrado solo», y ahí se deshace. Deshacerlo no borra nada del libro (queda su reverso), y lo deshecho no vuelve a entrar solo.
- **Qué hace «Deshacer» si el gasto ya tiene su foto.** Lo registrado se anula igual, pero puede que el movimiento no vuelva a la Bandeja: si en Operaciones ya hay un recibo con su foto por ese monto y ese recibo ya puede entrar al libro, el cargo se queda con él. La app lo dice al deshacer y deja escrito en la Bandeja qué hacer: si ese recibo es de otra compra o su obra no es la que va, se le pide a quien lleva la app que lo corrija; si ese gasto está de más, se anula en Operaciones y se vuelve a Contabilidad: si sale el aviso rojo «El control del banco no cuadra», ahí mismo está «Casar otra vez». El movimiento vuelve a la Bandeja, salvo que en el libro haya otra cosa que cuadre con él. (Ese botón del aviso rojo es de la app de hoy: está desde que se publica, sin pegar nada.)
- **Cómo se apaga**: en la Bandeja, dentro de «Lo que recuerdo», hay desde la segunda parte una casilla para esto («Que entre solo el cargo que cuadra exacto con un gasto que anotaste en Operaciones sin foto»), que nace encendida. Apagada, esos cargos ya no entran solos: se preguntan en su tarjeta. **La casilla no llega a tiempo para la primera pasada**: aparece cuando la base ya tiene la segunda parte, y abrir la Bandeja ya hace una pasada antes de enseñar nada. Lo que entre en esa pasada se deshace en «Registrado solo».
- **Si no se quiere que entre ninguno solo**, se hace en este orden:
  1. ANTES de pegar la segunda parte (vale desde ya, con la app de hoy o con la de antes): Bandeja → «Lo que recuerdo» → apagar la primera casilla, «Dejar que entre solo lo que yo marque aquí». Con ella apagada no entra ni se une solo ninguno de estos gastos, ni entra solo lo de los comercios marcados, tampoco en las pasadas programadas ni al tocar «Casar otra vez». (Si «Lo que recuerdo» no sale en la Bandeja, no se pega nada: se avisa antes a quien lleva la app.)
  2. Pegar las dos partes, como arriba.
  3. En el mismo sitio, apagar la casilla nueva, la de los gastos de Operaciones sin foto.
  4. Volver a encender la primera. Lo de los comercios que ya estaban marcados sigue entrando solo como antes; lo de los gastos sin foto se pregunta.

Comprobado el 24-dic en el banco de pruebas, con las dos partes que se entregan, datos inventados y el tope en 500,00: en la primera pasada entraron solos 8 cargos de gastos sin foto y se unieron 2 a su cargo ya registrado; 4 de los 8 pasaban del tope (el mayor, de 7.500,00). Con la receta de arriba (la primera casilla apagada antes de pegar), ni la pasada de la app, ni «Casar otra vez», ni las programadas metieron ninguno; con la casilla nueva apagada y la primera encendida otra vez, tampoco; y al encender la nueva, entraron los mismos 8. Deshecho el de 7.500,00, quedó su reverso en el libro y en las pasadas siguientes no volvió a entrar (entraron otros, a los que otro gasto por su mismo monto les estorbaba en la primera). Repetido con las dos partes de la tabla de arriba: lo mismo.

## Antes de pegar nada: dos consultas que solo leen

Para quien lleva la app. Cada una es UNA consulta, para la base de ANTES del arreglo; no cambia nada y se puede correr las veces que haga falta.

| Archivo | Qué dice |
|---|---|
| `docs/conta/consultas/2026-12-23-gasto-sin-foto-previa.sql` | Cada cargo pendiente que cuadra con un gasto sin foto: «1 entra solo» (y en qué pasada), «2 no entra solo: se contesta en su tarjeta» o «2 no entra solo: antes, «Casar otra vez»», con su porqué y su monto |
| `docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql` | Cada gasto sin foto cuyo cargo ya está registrado: `se_reconoce_solo` o el motivo de su aviso, con lo que difiere |

**Justo antes de correrlas se toca «Casar otra vez»** en la app: un cargo que el banco no ha mirado todavía no sale en ellas. (Con la base de antes, ese botón no mete ninguno de estos gastos: la regla llega con la segunda parte. Comprobado con los datos inventados de arriba.) **Y desde ahí hasta pegar las dos partes, que nadie use la app**: si alguien anota, cambia o anula un gasto, contesta una tarjeta o registra un cargo, o entran movimientos nuevos del banco, la lista ya no vale; se toca «Casar otra vez» y se corren de nuevo.

Lo que anuncian es lo que después hace la Bandeja, mientras no cambien los datos ni frene la puerta del banco. Si salen menos «entra solo» o menos `se_reconoce_solo` de los que se esperaban en diciembre, es por la regla de hoy (el banco tiene que nombrar al proveedor y tiene que ser una compra): su motivo lo dice (`sin_respaldo`, `no_es_compra`…). Su tamaño y su md5 cambian con cada retoque: se sacan del archivo en el momento de entregarlo (`ls -l` y `md5sum`).

## Lo que se quitó

`docs/conta/arreglos/2026-12-20-gasto-sin-foto.sql` y `docs/conta/consultas/2026-12-20-gasto-sin-foto-previa.sql`: nunca se pegaron (llevaban las capas a la marca 2026122001, que no fue a producción) y los sustituye lo de arriba.

## Dónde está cada cosa

- Las capas y sus pruebas: `docs/conta/c3-puentes.sql`, `docs/conta/c6-banco.sql` (y sus tres partes), `docs/conta/c17-bandeja.sql`; `c3-pruebas.sql`, `c6-pruebas.sql` y `c17-pruebas.sql`.
- Las dos partes del arreglo no se editan a mano: las hace `pruebas/conta/arreglo-23dic.py` con las capas de hoy (`python3 pruebas/conta/arreglo-23dic.py`); con `--comprobar` no escribe nada y dice si las dos que hay son las que salen de las capas. Después de cambiar una capa se rehacen, se vuelven a probar en el banco de pruebas y se ponen aquí su tamaño y su md5 nuevos.
- Los diseños no copian ya el texto de las funciones: el que corre es el de la capa (`cf45-diseno.md`, anexo A).
- La pantalla: `js/conta.js`, con `pruebas/conta/pantalla.js` y sus capturas.
- Cómo se probó todo, y cómo repetirlo: `pruebas/conta/README.md`, en «C-F43», «C-F44», «C-F45», «La tanda del 23-dic: el arreglo en dos partes y sus dos consultas previas», «La revisión de la entrega única» y, lo último, «La regla del 24-dic y lo que se entrega».
- El orden de la entrega y lo que falta decidir: `PENDIENTES.md`.
