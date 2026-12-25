# C-F47, C-F48, C-F49, C-F50 y C-F46(s) — DISEÑO FINAL

Sale de comparar los dos diseños (el mínimo y «el libro primero»), **corregido con los 12 hallazgos del revisor independiente** (los 12 son verdad; la tabla está en el apartado 18). Todos los nombres, montos y días son inventados.

**Cómo se lee.** Los apartados 1 a 4 dicen qué se construye y por qué. El 5 lo especifica función por función. El 6 trae los textos. Del 7 al 12, órdenes de llegada, controles, pruebas, consulta previa y archivo para pegar. El 13 reparte el trabajo. El 14 dice qué se descartó de cada diseño. El 18, qué cambió con la revisión.

---

## 0. Con qué se hizo, y qué hay ya escrito

Repositorio en `1f18c67`, sin tocar. Capas c3, c6 y c17 con marca **2026122301**; `js/conta.js` v329. Los números de línea son de esas versiones.

Hay un **prototipo que corre entero** (las tres capas, no solo c3 y c6) en `/tmp/claude-0/s/033014956931/scratchpad/cf47/final/`:

| Archivo | Qué es | Para qué sirve al que construye |
|---|---|---|
| `cambios/<función>.diff` | Cada una de las 24 funciones que cambian, contra la de hoy | **Es la especificación exacta.** Se copia a la capa, con sus comentarios |
| `cambios/nueva-<función>.sql` | Las 9 funciones nuevas | Igual |
| `cambios/pantalla-conta.js.diff` | Las dos correcciones de `js/conta.js` (apartado 6) | Van en la v330, que se publica **antes** de pegar |
| `cambios/pantalla-prueba.js.diff` y `pantalla-suma47.json` | La escena de `pantalla.js`, con lo que contestó la base de pruebas | Roja con la v329, verde con el parche |
| `sql/01-suma.sql`, `sql/02-proto.sql` | Lo mismo que los `.diff`, listo para pegar encima de las capas en una base de pruebas (562.547 bytes) | Comparar el resultado |
| `previa/cf47-previa.sql` (y `genera.py`) | La consulta previa, corrida | Va a `docs/conta/consultas/` |
| `sql/m*.sql`, `n*.sql`, `f4*.sql`, `f50*.sql`, `s*.sql` y `res/` | Los guiones de cada caso y sus salidas. Los `s*` son los de la revisión | De aquí salen las pruebas nuevas |
| `sql/q*.sql`, `p*.sql`, `r1-tarde.sql` y `res/rojo/` | Los casos y las medidas del revisor. `res/rojo/` es lo que salía antes de corregir | Rojo y verde de cada hallazgo |

Para repetirlo: `. lib.sh; montar cf47f_base p24_base; bash monta.sh; bash caso.sh sql/<guion>.sql`. `todos.sh` corre los guiones de siempre, `suites.sh` las tres suites, `carrera.sh` los casos de dos sesiones a la vez y `cambios.py` vuelve a escribir `cambios/`. Dos guiones se corren sobre la base de HOY (`bash caso.sh sql/m12d-repartido-ya-doble.sql cf47f_base`, y lo mismo `s4-ya-las-dos`): pegan el prototipo ellos mismos a mitad del caso. `f47-g` y `f47-h` se paran a mitad (apartado 17). Las bases `cf47f_*` están borradas.

**Tamaño del cambio:** 24 funciones cambian (+729 −100 líneas) y 9 son nuevas (444 líneas). Ninguna tabla, columna, índice, disparador, política ni interruptor. **Ninguna SECURITY DEFINER nueva** (75 antes, 75 después). `js/conta.js` cambia en dos sitios.

---

## 1. La regla, en una frase por caso

- **C-F47.** Si dos o más gastos sueltos de la misma compra suman un cargo al centavo, la Bandeja lo propone y tú lo confirmas; nunca entra solo. Y mientras no contestes, un gasto que puede ser parte de un cargo YA registrado no entra al libro por su cuenta.
- **La misma factura, entera y por partes** (dentro de C-F47). Es una sola compra: se pregunta una vez cuál de los dos lados vale, y el otro no entra.
- **C-F48.** «Es otra compra» descarta los recibos que la tarjeta enseñó. El que llegó después se pregunta.
- **C-F49.** Lo que dijiste que no es, el banco no lo casa solo ni lo vuelve a proponer.
- **C-F50.** Un recibo casa solo si el banco nombra a su comercio. Si no, se pregunta una vez y se recuerda, también en un Zelle o si la tienda cambia de sucursal.
- **C-F46(s).** Un nombre que el banco cortó justo en el espacio, con un procesador de pagos delante, cuenta como cortado.

**Lo que pasa hoy** (corrido en la base de hoy):

| Caso | Hoy |
|---|---|
| Cargo de 200.35 registrado a mano; luego las fotos de sus gastos (120.10 y 80.25) | El libro sube a 320.45 y a 400.70 |
| La MISMA factura anotada entera (121.30) y también en dos partes (71.10 + 50.20), todas con foto | 242.60 por un cargo de 121.30, con todos los controles en verde. No estaba en el pendiente: lo encontró «el libro primero» |
| C-F48 | Descarta los dos recibos aunque la tarjeta enseñó uno |
| C-F49 | Casa solo el cargo con el recibo rechazado |
| C-F50 | Un recibo de una tienda casa solo con el cargo de otra |

---

## 2. Qué cuenta como «suma de varios gastos»

Una sola función lo decide, `fn_bandeja_suma`. La preguntan el freno del puente, la puerta que registra, la tarjeta, el aviso y los controles.

**Contesta lo mismo se pregunte como se pregunte** (por un recibo, por un cargo o por todos). Los días, los gastos que caben y cuántos son se miran **cargo por cargo**, y los que ya tienen su cargo se quitan **antes** de contar. Si no fuera así, el freno pararía un recibo que el aviso no enseña, y se quedaría esperando sin que nadie lo dijera. Lo guarda una prueba que compara las tres maneras (`s1`).

**Qué gastos.** `sin_foto`, `leido` o `conciliado`; total mayor que cero; obra que existe; categoría con cuenta activa de costo, gasto o activo 13–16. Nunca `efectivo` ni `cuenta_proveedor`. Fuera los que ya están con un cargo (sello del asiento, `puente_en_banco` o casado vigente), los que son el otro lado de una factura que ya entró (abajo) y los que c3 tiene como `no_aplica`, `duplicado`, `en_apertura`, `en_banco_cambio` o `fecha_antes_del_corte`. Con foto o sin foto da igual.

**Qué los une**, de más fuerte a más débil. La misma combinación por dos caminos es una sola, con la clase más fuerte:

| Clase | Comparten | Días |
|---|---|---|
| `foto` | La misma foto (`ruta`). No hace falta proveedor | Los de la compra, y hasta 38 más atrás (sale con «Ojo») |
| `factura` | El mismo proveedor y el mismo número (letras y números, sin ceros delante, 3 o más) | Igual |
| `dia` | El mismo proveedor y el mismo día | Los de la compra |

- «Los de la compra»: desde 7 días antes del cargo (o 3 antes de la transacción, si el banco la dice) hasta 3 después. Es la ventana de hoy.
- «Mismo proveedor»: el mismo alias dado de alta, o el nombre igual sin espacios, puntos ni mayúsculas.
- Tarjeta: si el gasto dice los últimos 4, tienen que ser de esa cuenta. Si no, `credito` va con tarjeta y `debito` o `zelle` con banco. Y si el gasto ya está en el libro, solo cuenta para un cargo de esa misma cuenta.

**La factura entera y sus partes** (`fn_puentes_factura_partes`, en c3; la usan c3, c6 y c17): de 3 a 21 recibos vivos del mismo proveedor y número, y uno es la suma exacta de los demás. Una suma nunca mezcla el entero con sus partes. Si un lado ya está en el libro o con su cargo, el otro deja de contar para cualquier suma. Se levanta como hoy, con `fn_puentes_confirmar`.

**Cuántos.** De 2 a 8 gastos en el grupo: todas las combinaciones (247 como mucho). De 9 a 20: solo el grupo entero. Más de 20: no se busca.

**Qué le gana a la suma:**
1. Un gasto suelto EXACTO de ese monto que quepa en ese cargo: se hace la pregunta de siempre. Salvo que sea la factura entera de esas mismas partes: entonces se pregunta «¿Entera o por partes?».
2. Que CADA gasto tenga su propio cargo pendiente por su monto: son cargos sueltos.
3. Un «no» tuyo de cualquiera de esos gastos con ese cargo.

**Cuándo sale de un toque («Así es») y cuándo se pregunta.** Un toque solo si se cumple todo: una sola manera de sumarlo; el banco nombra al proveedor; todos de los días de la compra; son todos los del grupo; esa factura no está además entera; y no hay otro cargo de ese mismo monto a 10 días o menos **en cualquier cuenta en que esos gastos quepan**, pendiente o registrado a mano sin ellos (no cuenta aquel al que ya dijiste que no). Si falla algo, la etiqueta es «¿Son esos?», con «Sí» y «No» y el motivo en un «Ojo».

**Varias maneras** (`fn_bandeja_suma_maneras`, la misma lista para la tarjeta y el aviso). Las que dejan **lo mismo** en el libro (mismos montos, obras, CO, cuentas y días) son una sola: con seis permisos iguales de 50.00 en dos obras hay 15 parejas y 3 maneras. Salen hasta 6 botones, ninguno repetido, y siempre «Ninguno». Si hay más de 6, el texto lo dice y dice qué hacer.

---

## 3. El asiento, y los dos caminos

**Camino A: ninguno está en el libro.** Un asiento, una línea por gasto, en el orden de su número:

| Orden | Cuenta | Obra | CO | Monto |
|---|---|---|---|---|
| 1 | 2100-9917 (la tarjeta) | — | — | −200.35 |
| 2 | 5100 | Obra A | el de ese gasto | 120.10 |
| 3 | 5100 | Obra B | el de ese gasto | 80.25 |

La cuenta es la de la categoría de CADA gasto; obra y CO, solo si esa cuenta los admite. La unión va donde ya va hoy, en `procedencia.recibos_sin_foto`, que ya es una lista: `[{recibo, orden, monto, documento}, …]`. Por eso deshacer y los controles 25 y 66 la leen sin cambiar.

**Camino A con alguno ya en el libro por su foto.** Ese **no se toca**: entra un asiento **solo con lo que falta**, y el cargo queda casado con las dos cosas, el asiento nuevo y la línea que ya estaba. Con A en el libro (120.10) y B sin foto:

| Asiento | Líneas | Fecha |
|---|---|---|
| El de A, de antes | 5100 Obra A 120.10 · 2100-9917 −120.10 | la suya, no cambia |
| El nuevo | 2100-9917 −80.25 · 5100 Obra B 80.25 | la del cargo |

Así un mes ya conciliado no se mueve: el recibo que estaba «en camino» al cierre sigue en su fecha. Con cuáles casa además queda en `procedencia.recibos_ya_en_libro`. (Antes se reversaba el de A, y eso ponía en rojo la conciliación confirmada: hallazgo 1.)

**Si después cambia uno de los que ya estaban** (`fn_banco_sanar`, en la siguiente pasada): si se corrige su obra o su categoría y el monto sigue igual, el cargo pasa a su asiento nuevo. Si cambia el total o se anula, ya no suman: se deshace lo que puso el cargo y vuelve a la Bandeja. Con la conciliación de esas fechas ya confirmada no se mueve nada solo: el dinero sigue bien (200.35) y el control de hoy «un movimiento, un casado» sale en rojo y dice qué hacer: reabrir la conciliación y casar otra vez (`s9`).

**Camino B: todos están ya en el libro por su foto.** El cargo se **casa** con sus líneas. Ni un asiento nuevo. Usa la puerta de hoy, `fn_banco_casar_con {"lineas":[{asiento_id, orden},…]}`.

**El cargo ya registrado a mano.** «Sí, son esos gastos» reversa ese registro y:
- si **todos tienen foto**, entran por su puente y el cargo casa con ellos (por B). Sirve con el mes cerrado y con la conciliación confirmada;
- si a alguno **le falta la foto**, se registra otra vez por A (el que ya entró por su foto se queda donde está). Con la conciliación confirmada no pasa, y dice qué foto falta.

Todo o nada, en una transacción.

---

## 4. Por qué el dinero no puede quedar dos veces

1. **El freno está donde entra el dinero.** En `fn_puente_recibo_plan` (c3), que corre al subir o leer la foto, la suba quien la suba. Si ese recibo, con otros sueltos, suma un cargo registrado sin ellos, queda `pendiente / en_suma`. Corrido también con la foto de un empleado leída por el servidor.
2. **La puerta también frena.** Registrar a mano un cargo que es una suma pide el motivo.
3. **La factura entera y sus partes.** Antes de registrar se pregunta cuál vale. En el libro entra un solo lado: el que llega segundo espera como `duplicado`, y ni la tarjeta ni el aviso vuelven a proponerlo. Si las dos ya entraron, sale en rojo (control 28).
4. **Lo que ya está doble** sale en rojo (controles 27 y 28). El 27 sale además arriba en la Bandeja y se arregla con un toque; el 28 se arregla anulando en Operaciones el lado que no vale.
5. **El que espera no se queda olvidado.** Se vuelve a mirar al deshacer el registro, al decir «no» y en cada «Casar otra vez». Y si algún recibo queda en `en_suma` sin que ninguna suma de hoy lo explique, sale el aviso 68.
6. **Lo que ya está en el libro no se mueve** para registrar lo que falta (apartado 3).

**Lo que esto no puede ver:** el gasto hermano que nadie ha anotado todavía. Cargo de 200.35 a mano y foto de 120.10, sin el otro: entra. El control 57 de hoy lo marca si el banco nombra la tienda, y en cuanto se anota el segundo salen el aviso y el rojo 27.

---

## 5. Función por función

### 5.1 c3 — `docs/conta/c3-puentes.sql`

| Función | Cambio |
|---|---|
| `fn_puente_recibo_plan(p_id bigint) returns jsonb` (3969) | **(a) El freno**, justo antes de «Las dos líneas» y solo si el recibo no tiene asiento vivo: si `to_regprocedure('public.fn_bandeja_suma(uuid[],bigint,boolean)')` existe, la llama con `execute` y `(null, id, true)`. Si devuelve algo, `fn_puente_plan_no('pendiente','en_suma', …)`. **(b) La factura entera y sus partes**, tras la consulta de `v_dup`: con `fn_puentes_factura_partes(r.id)`, el lado que llega con el otro ya en el libro espera como `duplicado`, `dato = 'partes:<id del entero>'` (desde el cierre, con los gastos y sus totales detrás: `partes:<entero>:<id>=<total>,…`) |
| **NUEVA** `fn_puentes_factura_partes(p_recibo bigint default null) returns table (entero bigint, parte bigint, entero_dentro boolean, parte_dentro boolean)` | Las facturas anotadas enteras y por partes, y qué lado está ya «dentro» (en el libro, o con su cargo). En un solo sitio: la usan c3, c6 y c17. `sql stable`, INVOKER. Permiso solo a `authenticated` |
| `fn_puente_en_banco_no(bigint, uuid, text, uuid)` (2972) | Los «no» de un mismo toque (el mismo cargo y el mismo porqué, dentro de la misma transacción) llevan la **misma hora**, la del primero. Con eso salen en un renglón y se quitan juntos. Uno suelto sigue como hoy |
| **NUEVA** `fn_puente_recibos_suma_mirar() returns int` | Vuelve a planear los que están en `en_suma` (200 como mucho), cada uno en su propio bloque; lo que falle va a `fn_puente_marcar_error`. Interna: revocada a los cuatro roles |

La regla no vive en c3 porque no cabe: la capa mide 635.664 bytes, con la regla dentro pasaría de 650.000, y ese es el tope de un pegado. Lo que sí lleva la deja en unos **642.800**, sin contar la cabecera: quedan unos 7.000 bytes. La cabecera nueva, corta. Sin c17 el freno queda apagado, como hoy.

### 5.2 c6 — `docs/conta/c6-banco.sql`

| Función | Cambio |
|---|---|
| **NUEVA** `fn_banco_suma(uuid[], bigint, boolean) returns table (movimiento uuid, registrado uuid, partes jsonb, clase text, entera boolean, lejos boolean, otro boolean, entero bigint)` | Llama a `fn_bandeja_suma` si existe; si no, nada. Interna |
| **NUEVA** `fn_banco_dijo_no(p_mov uuid, p_origen_tabla text, p_origen_id text) returns boolean` | Si hay un «no» vivo de ese par en `puente_en_banco`. Interna |
| **NUEVA** `fn_banco_recibo_nombra(p_origen_tabla text, p_origen_id text, p_desc_norm text) returns boolean` | Pregunta a `fn_bandeja_recibo_nombra`. Sin c17, o si no es un recibo, `true` (como hoy). Interna |
| `fn_banco_clasificar(uuid, jsonb, text)` (15773) | De 1 a 20 líneas `{"recibo": N}`, distintas; `exacto` solo con una. Bloquea los recibos por orden de número. Con varias, vuelve a exigir que `fn_banco_suma` dé HOY justo esa combinación. **El que ya está en el libro por su recibo no se toca**: comprueba que su línea es de la cuenta del cargo (si no, lo dice y no registra), arma el asiento solo con lo que falta y casa el cargo con las dos cosas (apartado 3). Si todos están en el libro, no registra: eso es el camino B. Freno nuevo sin motivo si el cargo es una suma y no vienen sus gastos. Con motivo se registra, pero antes bloquea esos gastos por orden de número: así la foto que se esté subiendo en ese segundo espera, ve el registro y para. El freno del mismo monto respeta el «no», y no lo pone la factura entera cuando ya dijiste que son sus partes |
| `fn_banco_sanar()` (9048) | Un segundo repaso, para el cargo registrado con unos gastos y casado además con la línea de otros: si uno de esos se rehízo por el mismo monto, casa con el nuevo; si no, se descasa. No toca lo que está dentro de una conciliación confirmada |
| `fn_banco_casar_interno(text, date, uuid, boolean)` (12743) | **C-F49:** los pares con «no» no casan ni se proponen (exacto, repartido y «otro total»). **C-F50:** el exacto y el repartido piden el nombre, o el mismo número de cheque; el cargo de otra tienda no le quita el sitio al que sí la nombra. La opción «es otra compra» lleva `vistos`. En la pasada general (`p_mov` nulo y sin «solo proponer»), antes de contar pendientes, corre `fn_puente_recibos_suma_mirar()` |
| `fn_banco_duplicado(uuid, boolean, text)` (16546) | **C-F48:** descarta solo los de `propuesta.tickets`, escribe el «no» de cada par (así C-F49 también lo respeta) y vuelve a mirar ese cargo |
| `fn_banco_cambiar_por_ticket(uuid, jsonb, text)` (14109) | Admite `{"lineas":[{"recibo": N}, …]}`: comprueba la suma, reversa el registro a mano, hace entrar los que esperan, y casa. Si uno no puede entrar, no cambia nada. `fn_banco_casar_con` no se toca: ya le pasa `p_con` entero |
| `fn_banco_tickets_llegados(text[], uuid, boolean)` (12558) | En «otro total», no enseña el recibo que es parte de una suma de ese cargo («corrige su total» sería mal consejo). Con `$3` (la conciliación) sí lo sigue viendo. **La regla se pregunta UNA vez por pasada**, en un `with … as materialized` (`sm`), con todos los cargos juntos (o con el que se mira). Nunca por cada pareja de cargo y recibo: así tardaba 16 s (hallazgo 3). Tampoco enseña los que el cargo ya lleva (`recibos_ya_en_libro`) |
| `fn_banco_unir_gasto(uuid, jsonb, text)` (14205) | Tras un «no», `fn_puente_recibos_suma_mirar()` |
| `fn_banco_descasar(uuid, text)` (17168) | Tras deshacer, lo mismo. **En esta, no en `_interno`**: dentro, los gastos entrarían a mitad del cambio |

**`fn_banco_control` no se toca**: un rojo nuevo suyo esconde la Bandeja entera, y es ahí donde se contesta.

### 5.3 c17 — `docs/conta/c17-bandeja.sql` (todo INVOKER)

| Función | Cambio |
|---|---|
| **NUEVA** `fn_bandeja_suma(p_movimientos uuid[] default null, p_recibo bigint default null, p_registrados boolean default null) returns table (movimiento uuid, registrado uuid, partes jsonb, clase text, entera boolean, lejos boolean, otro boolean, entero bigint)` | La regla del apartado 2. `partes`: `[{recibo, fecha, total, proyecto_id, obra, co, cuenta, proveedor, num, nota, foto, libro}]` (`foto` y `libro` solo si son verdad). `otro`: hay otro cargo de ese mismo monto. `entero`: el recibo de la factura entera, si está anotada. `p_registrados`: `true` los ya registrados, `false` los pendientes, nulo los dos. `stable`; lleva `set plan_cache_mode = 'force_custom_plan'` (sin eso, desde la sexta llamada tarda diez veces más) y `set enable_nestloop = off`. Descarta pronto: lo barato antes que nada, un grupo que no llega al cargo más pequeño no se combina, una combinación que ya se pasa del mayor se abandona, y los 38 días de más se miran solo para los gastos con foto o con factura. No llama a `fn_bandeja_exigir_dueno`: también la corre el disparador de c3. Permiso solo a `authenticated` |
| **NUEVA** `fn_bandeja_suma_maneras(p_sumas jsonb) returns table (n int, k int, van int, partes jsonb, boton text)` | Junta las que dejan lo mismo en el libro y pone el letrero de cada botón, sin repetir ninguno: el que se repetiría lleva la nota y el número del gasto. La usan la tarjeta y el aviso |
| **NUEVA** `fn_bandeja_suma_lineas(p_cuenta text, p_recibos jsonb) returns jsonb` | Las líneas libres de esos gastos si están TODOS en el libro; si no, nulo. Elige el camino B |
| **NUEVA** `fn_bandeja_recibo_nombra(p_proveedor text, p_desc_norm text) returns boolean` | La regla del nombre de C-F50 y su memoria (apartado 8) |
| `fn_bandeja_sin_foto_lote(uuid)` (4975), `_de(uuid[], jsonb)` (5315) | Llevan `sumas`, `sumas_clase` (con `otro` y `entero`) y `entra_el` (si el mes está cerrado). El recibo con «no» deja de contar como «ya está en el libro». El gasto exacto que es el otro lado de una factura que ya entró **no se propone**; y si están anotados los dos lados y no ha entrado ninguno, no entra solo: motivo `partes` |
| `fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb)` (5460) | Acepta `recibos:[…]`. Las partes salen de los gastos, no de lo que mande la pantalla. Si algo cambió, no registra y lo dice |
| `fn_bandeja_sin_foto_rec(uuid, jsonb)` (5561) | Un toque, «¿Son esos?», «¿Cuáles son?» o «¿Entera o por partes?». También cuando el banco dijo «otro total». Las tres preguntas llevan su «no», que es de **todos** los gastos enseñados |
| `fn_bandeja_recomendar(uuid, jsonb)` (9448) | Mira la suma con «otro total»; y la pregunta «¿Es su recibo?» |
| `fn_bandeja_puerta(uuid, text, jsonb, text)` (7474) | Con `recibos`: camino B si `fn_bandeja_suma_lineas` devuelve líneas; si no, camino A |
| `fn_bandeja_opcion_huella(jsonb)` (6449) | Incluye `vistos`: si llegó otro recibo con la tarjeta abierta, el toque no vale |
| `fn_bandeja_en_banco(jsonb)` (5903) | Avisos `por: 'suma'` de los ya registrados. La regla se pregunta una vez, al principio. Con la factura entera y sus partes, **un solo aviso** con las dos respuestas. Con varias maneras, las mismas de la tarjeta. Se calla si c6 ya pregunta por ese cargo con «Es su recibo, repartido…» |
| `fn_bandeja_uniones(text[])` (12056) | Lo que se contestó en un toque sale en **un renglón**, con un solo «Quitar» |
| `fn_bandeja_unir(uuid, bigint, jsonb)` (6244) | `{"no": true, "recibos": […]}`: un «no» por gasto, y si el cargo está pendiente se mira otra vez. `{"corrige": "registro", "recibos": […]}`: el cambio del apartado 3. `{"quita_no": true}` suelta **todos** los de aquel toque |
| `fn_bandeja_recibos(jsonb)` (10406) | Vuelve a mirar cuando hay un recibo que la tarjeta no enseña. **Primero lo nuevo**; el repaso de los que ya preguntan va al final y deja un tercio de su reloj (1,5 s) para lo ya contestado |
| `fn_bandeja_falta_llano(text, text)` (1536) | El código `en_suma`, en llano. Sin esto diría «le falta un dato. Míralo en Operaciones», que es falso |
| `fn_bandeja_control()` (12763) | Filas 27, 28, 67, 68 y 69 (apartado 9) |
| `fn_bandeja_nombra_palabras(text, boolean)` (4262) | **C-F46(s)**, una condición en la salida temprana: `and not (v_menos > 0 and not v_num and not v_otro and f[e] between 19 - least(v_menos, 3) and 20)` |

**Lo que el prototipo NO lleva y hay que hacer:**
1. Las tres `…_version()` a la marca nueva. Aquí se escribe `2026122601`; va la del día en que se construya.
2. `fn_bandeja_precondiciones()` (995): pedir c3 y c6 en la marca nueva y añadir `fn_banco_suma(uuid[],bigint,boolean)` y `fn_puentes_factura_partes(bigint)`.
3. Las cabeceras históricas de las tres capas, y `python3 pruebas/conta/partir-c6.py`.
4. El cambio de versión de la app: `js/conta.js` con el parche, y `index.html` y `sw.js` a la v330.

---

## 6. Los textos exactos

Están en los `.diff`; aquí, para revisarlos juntos.

**Tarjeta, un toque**
> Son los 2 gastos que anotaste en Operaciones: $120.10 de «Material» a ZR Obra A; $80.25 de «Material» a ZR Obra B. Suman $200.35. Cada uno va a su obra. Si después subes sus fotos, se quedan con este registro y no entran otra vez.

- Si todos están ya en el libro, termina: «Sus recibos ya están en el libro: el cargo queda con ellos y el dinero cuenta una sola vez.»
- Si está alguno: «$120.10 ya está en el libro con su recibo y se queda como está: solo registro lo que falta. Si después subes la foto que falta, se queda con este registro y no entra otra vez.»
- Con el mes cerrado, tras la suma: «El mes de este cargo ya está cerrado: en el libro queda con fecha del 1 dic, el primer día abierto.»

El porqué:
> De Operaciones: 2 gastos de «Zzbreaker Supply», de la misma factura (F5601). Ninguno es de $200.35, pero juntos suman eso, al centavo. No lo registro solo: varios gastos en un cargo te los pregunto siempre.

- Otras clases: «, de la misma foto (un recibo repartido)» · «, del mismo día (21 dic)».
- Si el banco dijo «otro total»: «No le cambies el total a ninguno de esos recibos: están bien, es que son varios.»

**Tarjeta, pregunta** (etiqueta «¿Son esos?»)
> De Operaciones: 2 gastos de «Zzbreaker Supply», del mismo día (21 dic). Juntos suman $200.35, justo este cargo. {Ojo…} ¿Son esos?
> [Sí, son esos gastos] [No son esos]

Los «Ojo»:
- «Ojo: los gastos dicen «Zzbreaker Supply» y el banco escribe «ZZTACOS EL PRIMO», y no puedo asegurar que sea el mismo comercio.»
- «Ojo: esos gastos no dicen de qué proveedor son, y el banco escribe «…».»
- «Ojo: hay alguno de hasta 20 días antes del cargo.»
- «Ojo: ese día anotaste además otros gastos de ese proveedor.» / «Ojo: esa factura tiene además otros gastos.» / «Ojo: esa foto tiene además otros gastos.»
- «Ojo: hay otro cargo de $200.35 por esos días, y pueden ser de aquel.» (también si es de otra tarjeta)
- «Ojo: hay varios gastos iguales, y son 6 maneras de sumarlo que dejan lo mismo en el libro.»
- «Ojo: esa factura está anotada además entera (un gasto de $121.30, el 103). Es la misma compra: anúlalo en Operaciones.»

**Al tocar un «no» en la tarjeta** se lee primero lo que VA a pasar, en futuro, porque todavía no se ha guardado nada. Debajo, «Así es» y «Volver»:
- «Voy a anotar que este cargo no es la suma de esos gastos, y no te lo vuelvo a preguntar.»
- «Voy a anotar que este cargo no es de ninguno de esos gastos, y no te lo vuelvo a preguntar.»
- «Voy a anotar que este cargo no es de esa factura, ni entera ni por partes, y no te lo vuelvo a preguntar.»

Lo hecho lo dice la base, cuando ya está guardado: «Anotado: ese cargo no es la suma de esos gastos. No te lo pregunto otra vez.»

En la lista de lo contestado, **un renglón y un «Quitar»**: «Dijiste que el cargo del 21 dic por $200.35 no es de estos gastos de Zzbreaker Supply: $120.10 y $80.25.»

**La factura entera y sus partes** (etiqueta «¿Entera o por partes?»)
> La factura F9002 de «Zzxilofon Supply» está anotada dos veces en Operaciones: entera ($121.30 a ZR Obra A) y por partes ($71.10 a ZR Obra A y $50.20 a ZR Obra B). Es una sola compra: ¿cuál vale? La que no elijas no entra al libro; anúlala en Operaciones.
> [Sus partes, cada una a su obra] [La factura entera, a ZR Obra A] [Ninguna: es otra compra]

Si esas partes ya son de otro cargo y queda el gasto entero solo: «No lo registro solo: esa factura está anotada además por partes ($71.10 ZR Obra A + $50.20 ZR Obra B). Si este cargo es la factura entera, toca «Así es» y anula las partes en Operaciones.»

**Varias maneras** (etiqueta «¿Cuáles son?»)
> Hay 2 maneras de sumar $100.00 con los gastos de «Zztile Mart» que anotaste en Operaciones. ¿Cuáles son los de este cargo?
> [$60.00 a ZR Obra A y $40.00 a ZR Obra B] [$60.00 a ZR Obra A y $40.00 a ZR Obra C] [Ninguno: es otra compra]

- Si dos botones dirían lo mismo, llevan la nota y el número: «$40.00 a ZR Obra A («cable 12/2», gasto 301) y $30.00 a ZR Obra B (gasto 303)».
- Con más de 6: «Hay 16 maneras de sumar $60.00 con los gastos de «Zzmany Supply» que anotaste en Operaciones. Aquí van 6: si la tuya no está, corrige en Operaciones lo que sobre y toca «Casar otra vez». ¿Cuáles son los de este cargo?»

**Aviso arriba, el cargo ya registrado a mano**
> Dos gastos de «Zzbreaker Supply» que anotaste en Operaciones ($120.10 a ZR Obra A y $80.25 a ZR Obra B) suman $200.35: justo el cargo del 21 dic que ya registraste a mano, sin ellos. ¿Son esos?

- Si alguno ya entró: «Uno ya entró además por su recibo: ese dinero está dos veces en el libro hasta que me digas.»
- «Sí, son esos gastos» confirma: «Voy a deshacer el registro de ese cargo y a registrarlo otra vez con esos gastos: $120.10 a ZR Obra A y $80.25 a ZR Obra B, cada uno a su obra. Lo de antes queda anulado y escrito.» Si uno ya entró, añade «Lo que ya entró por su recibo se queda como está.» Hecho: «Corregido: el cargo quedó con sus 2 recibos, cada uno en su obra. Lo de antes quedó anulado y escrito.» (sin todas las fotos: «…quedó registrado con sus 2 gastos…»).
- «No, son otras compras» pide el porqué: «El registro del cargo se queda como está, y esos gastos entran al libro aparte, cuando tengan su foto. Escribe por qué.» Hecho: «Anotado: ese cargo no es la suma de esos gastos. No te lo pregunto otra vez.»
- Con la factura además entera, el mismo aviso termina «Y esa misma factura la anotaste además entera ($121.80): es una sola compra, ¿cuál vale?», con [Sus partes, cada una a su obra] [La factura entera] [No, son otras compras].
- Con varias maneras: «Hay 2 maneras de sumar $100.00 con los gastos de «Zztile Mart» que anotaste en Operaciones: justo el cargo del 21 dic que ya registraste a mano, sin ellos. ¿Cuáles son?», con un «Son …» por manera y el mismo «No».

**La franja de arriba** (`js/conta.js` 6263–6264, va en la v330). Hoy el título y la frase son fijos: «Un gasto que anotaste en Operaciones parece un cargo que ya registraste» y «Hoy cada compra está una sola vez en el libro…». Con un aviso de suma eso puede ser falso. Si alguno de los avisos es `por: "suma"`:
> **Varios gastos que anotaste en Operaciones suman un cargo que ya registraste**
> Di si son la misma compra, para que ese dinero no cuente dos veces en el libro.

Con varios avisos: «N preguntas sobre gastos que anotaste en Operaciones y cargos que ya registraste». Sin ninguno de suma, la franja queda como hoy.

**Los noes**
- Registrar a mano: «Este cargo es la suma de gastos que anotaste en Operaciones: el gasto 101 (120.10, ZR Obra A) y el gasto 102 (80.25, ZR Obra B). Regístralo con ellos, en su tarjeta de la Bandeja: sin ellos, el dinero quedaría dos veces cuando lleguen sus fotos. Si de verdad es otra compra, dilo en el motivo.» (En la Bandeja termina «…escribe por qué.»: ese cambio ya lo hace ella hoy.)
- El recibo que espera: «Con el gasto 102 (80.25) suma el cargo del 2026-12-21 por 200.35 que ya registraste a mano (2026-000001): si entra ahora, ese dinero queda dos veces. Contéstalo en la Bandeja: «Sí, son esos gastos» o «No, son otras compras».»
- En la tarjeta de OTRO cargo que espera ese recibo: «…pero todavía no entra al libro: con otros gastos suma un cargo que ya registraste a mano, y espera a que digas si son esa compra. Se contesta aquí, en la Bandeja: sale arriba, con sus botones.»
- La tarjeta se quedó vieja: «Esos gastos de Operaciones ya no suman este cargo (cambió alguno, o ya está en el libro con otro cargo). No registré nada: mira su tarjeta otra vez.» · «Uno de esos gastos cambió en Operaciones después de que abriste esta tarjeta. No registré nada: mírala otra vez.»
- Conciliado y falta una foto: «El banco de esas fechas ya está conciliado. Para cambiarlo sin reabrir la conciliación, sube antes la foto que falta (el gasto de $40.05) y contéstalo otra vez aquí. No cambié nada.»
- Uno de los gastos está en el libro en otra cuenta: «El gasto 101 de Operaciones ya está en el libro, y no en la cuenta de este cargo (2100-9917). Míralo en su tarjeta de la Bandeja.»
- Factura entera y partes, dentro del aviso de duplicado de hoy: «Parece el mismo gasto que el recibo 103: la factura #F-9002 de Zzxilofon Supply está entera en el recibo 103 (121.30) y repartida en los recibos 101, 102, que suman lo mismo, que ya está en el libro (asiento 2026-000001)…»
- C-F48: «Los recibos que te enseñé ya no son los que esperan: mira la tarjeta otra vez.»

**C-F50** (etiqueta «¿Es su recibo?»)
> Hay un recibo con foto de $47.77 del 21 dic (ZR Obra A), de la misma tarjeta. El recibo dice «Zzbreaker Supply» y el banco escribe «ZZTACOS EL PRIMO 0042 OCALA FL»: no puedo asegurar que sea el mismo comercio. ¿Es su recibo?
> [Sí, es su recibo] [No, es otra compra]

- Si se pagó desde el banco (un Zelle, un cheque): «…, **de la misma cuenta del banco**. El recibo dice…».
- Al tocar «No»: «Voy a anotar que ese recibo no es de este cargo, y no te lo vuelvo a preguntar.»

### La forma de los datos (lo que la pantalla exige)
- `rec.datos` lleva siempre `recibo` (el primero) **además** de `recibos`, y siempre `cuenta` (vacía si hay varias). Sin `recibo` el botón no sirve; sin `cuenta` la etiqueta dice otra cosa.
- `partes`: `[{recibo, cuenta, monto, proyecto_id, co}]`.
- Cada opción de `elige` es `{boton, accion, datos, texto}` o `{boton, une: {movimiento, recibo}, op, confirma}`. **`confirma` es lo que se lee antes de guardar** (5669–5674 pinta `confirma`, y si no viene, `texto`): va siempre en futuro. Sin `confirma` se leería «Anotado…» antes de guardar.
- El `op` del «no» lleva `recibos` con TODOS los gastos enseñados, el entero incluido. Hasta 7 opciones (6 maneras y el «no»).
- Cada aviso de `en_banco.avisos` lleva `recibo` no nulo y botones con `op`, `movimientos` y `confirma` (y `pide_motivo` en el «No»).

---

## 7. Todos los órdenes de llegada

Cargo de 200.35; gastos A (120.10) y B (80.25). Todo **corrido con el prototipo final**.

| # | Orden | Qué queda en el libro | Guion |
|---|---|---|---|
| 1 | A y B sin foto → cargo → toque → fotos | Un asiento, 200.35; las fotos se quedan con él | m1 |
| 2 | Cargo → A y B → toque | Igual | n8 |
| 3 | A y B con foto, en el libro → cargo → toque | 200.35, **sin asiento nuevo**; deshacer y repetir funciona | n2 |
| 4 | A en el libro, B sin foto → cargo → toque | 200.35: el de A **no se toca** y entra un asiento de 80.25 | m6, s2 |
| 4b | 4, y luego se corrige la obra de A | 200.35: en «Casar otra vez» el cargo pasa al asiento nuevo de A | s2 |
| 4c | 4, y luego cambia el total de A o se anula | Ya no suman: se deshace lo que puso el cargo y vuelve a la Bandeja (aviso 60). Puesto bien otra vez, un toque: 200.35 | s2 |
| 5 | La misma foto en dos obras → cargo | Casa solo si el banco nombra al comercio; si no, pregunta | f50 |
| 6 | Cargo a mano → A y B → foto de A, foto de B | 200.35: esperan (hoy 320.45 y 400.70) | m2, f47-c |
| 7 | 6 → «Sí» / «No» | Sí: 200.35 repartido. No: entran aparte, cuando tengan su foto, y no pregunta más | m2, n2 |
| 8 | 6 → se deshace el registro a mano | A y B entran, y el cargo los propone | n4, m12c |
| 9 | Cargo a mano → A con foto (entra) → se anota B | Rojo 27 y aviso; «Sí» lo deja en 200.35, con el de A donde estaba | m6 |
| 10 | Ya doble antes de pegar | Igual que 9 | m12d |
| 11 | A y B sueltos → registrar a mano | La puerta frena; con motivo deja, y queda el aviso | f47-c, n6 |
| 12 | Dos cargos sueltos, uno por gasto | Cada uno entra solo con el suyo | c17 188 (d) |
| 13 | Dos cargos de 200.35 y una pareja | Los dos preguntan, con «Ojo»; contestado uno, el otro deja de preguntar | m11, n3 |
| 13b | Lo mismo, en **dos tarjetas distintas**, y también con uno ya registrado a mano | Igual: la tarjeta y el aviso llevan el «Ojo» | q2, s7 |
| 14 | Factura entera en el libro → las partes, o al revés | Entra un lado; el otro espera (aviso 69). Otro cargo igual **no** propone el lado que sobra | n1, q2, q3 |
| 14b | Entera y partes anotadas, nada en el libro → cargo | «¿Entera o por partes?»: entra un lado, 121.30 (antes, los dos: 242.60) | q3, s3 |
| 14c | Cargo a mano → la entera y sus partes | Un solo aviso, con las dos respuestas | s3 |
| 14d | La entera y sus partes, las dos ya en el libro antes de pegar | Rojo 28. Se anula en Operaciones el lado que no vale, y queda bien | s4 |
| 15 | Tras 1, cambia el total de A o se anula B | 200.35, y el aviso 66 dice qué hacer | m9 |
| 16 | «Así es» y la foto de B en el mismo segundo, gane quien gane | 200.35. Si gana el toque, la foto se queda con el registro; si gana la foto, ese gasto entra por su recibo y el cargo casa con él | carrera.sh |
| 16b | Registrar a mano con motivo y la foto de B en el mismo segundo | Si gana el registro, la foto espera (200.35). Si gana la foto, es la fila 9: rojo 27 y aviso | carrera.sh |
| 17 | La foto la sube un empleado y la lee el servidor | El freno es el mismo | n6 |
| 18 | A espera (`en_suma`) y B se anula o se corrige | Aviso 68 hasta «Casar otra vez», y A entra por su recibo | s6, q1 |
| 19 | Muchos recibos viejos con el mismo «número» (el de la cuenta del cliente) | El freno, el aviso y el control cuentan lo mismo, y se pregunta | q1, s1 |

**Meses cerrados y conciliaciones**

| Situación | Qué pasa |
|---|---|
| Cargo pendiente de un mes cerrado | Entra el primer día abierto; la tarjeta lo dice antes (m7) |
| Registrado a mano en un mes cerrado | Lo cerrado no se mueve: el reverso y lo nuevo van al primer día abierto (m7) |
| Además, conciliación confirmada y todos con foto | «Sí» funciona: el gasto por mes no cambia y la conciliación queda igual (n5) |
| Lo mismo, pero a uno le falta la foto | No pasa y dice cuál subir (n5). Si esa foto no va a llegar nunca: se reabre la conciliación, se contesta «Sí» y se vuelve a conciliar (q5b) |
| **A «en camino» en un mes conciliado; el cargo llega el mes siguiente y es A + B, con B sin foto** | Un toque: A se queda en su mes, B entra en el del cargo. La conciliación confirmada sigue igual y ningún control se pone rojo (q7b, q7c). Antes se ponía en rojo |
| Camino mixto ya conciliado, y luego se corrige la obra de A | No se mueve nada: el control de hoy dice que se reabra la conciliación y se case otra vez (s9). Con un recibo suelto pasa lo mismo hoy |

**Deshacer:** el botón de siempre. Se reversa lo que puso el cargo (camino A) o se descasa (camino B), y la tarjeta vuelve a proponer. Lo que ya estaba en el libro por su foto se queda. Separar uno de N no existe: la puerta de hoy ya lo contesta. **Un «no» se quita entero**, de un toque: quitar solo uno de los gastos no hacía volver la pregunta (q8).

---

## 8. C-F50: qué se le pide al nombre

Casa solo si se cumple una:
1. El banco lo nombra con la regla de hoy (`fn_bandeja_nombra_cuadra`), sin el número de tienda del final; en un Zelle se mira el nombre tras «ZELLE PAYMENT TO».
2. Los dos nombres pegados empiezan igual (10 letras, o el corto entero si tiene de 4 a 9) y el del recibo tiene una palabra propia; o el nombre ENTERO, de dos palabras y 8 letras o más, es como empieza la línea del banco.
3. **Ya lo dijiste:** hay un casado vivo, hecho por ti, de ese proveedor con un cargo de la **misma contraparte**. La contraparte es la clave que la Bandeja ya usa para recordar (`fn_bandeja_contraparte(...)->>'clave'`): el nombre detrás de «ZELLE PAYMENT TO», o la tienda sin su número, su ciudad ni su referencia. Se compara igual en los dos lados. Sin clave, las mismas palabras. Sin tabla nueva; si deshaces aquel, se olvida.
4. El número del recibo es el del cheque.

Medido en 360 compras buenas inventadas y 23.576 parejas de tiendas distintas:

| Regla | Pregunta de más | Confunde tiendas |
|---|---|---|
| Hoy | 0 | todas |
| La del gasto sin foto, tal cual | 146 (40,6 %) | 0 |
| **La elegida, la primera vez** | **46 (12,8 %)** | **0** |

Con la memoria (3) cada pareja se pregunta una vez: el segundo Zelle a la misma persona y el cargo de otra sucursal casan solos (q4). Medido otra vez con la corrección: los mismos 46 y 0. El número de verdad lo da la fila 3 de la consulta previa: **si pasa del 20 %, se para antes de pegar y se decide.**

Fallo conocido: «Consolidated Electrical» y «CONSOLIDATED WATER» empiezan igual y casarían, si además coinciden monto, tarjeta y días.

---

## 9. Los controles

| N.º | Nivel | Texto | Cuándo |
|---|---|---|---|
| Bandeja 27 | cuadre (rojo) | «bandeja: ningún cargo registrado a mano está además en sus gastos sueltos (una suma)» | Alguno de sus gastos YA entró: dinero dos veces |
| Bandeja 28 | cuadre (rojo) | «bandeja: ninguna factura está en el libro entera y además por partes» | Los dos lados dentro: dinero dos veces |
| Bandeja 67 | aviso | «bandeja: ningún cargo registrado a mano espera que digas si es la suma de varios gastos» | Ninguno ha entrado todavía |
| Bandeja 68 | aviso | «bandeja: ningún recibo con foto espera por una suma que ya no es» | Un recibo en `en_suma` que no está en ninguna suma de hoy: nadie lo está preguntando |
| Bandeja 69 | aviso | «bandeja: ningún gasto espera siendo la misma factura que otros que ya entraron» | Un lado dentro y el otro esperando |

El 27 y el 67 terminan en «→ contéstalo en la Bandeja: sale arriba, con sus botones»; el 28, en «→ anula en Operaciones el lado que no vale»; el 68, en «→ toca «Casar otra vez» en la Bandeja: entran al libro»; el 69, en «→ es la misma compra: anúlalo en Operaciones». El cierre del mes ya se para con un cuadre de la Bandeja en rojo (fila 184), así que el 27 y el 28 lo paran sin tocar c9. Los controles 25, 57, 65 y 66 siguen igual.

---

## 10. Pruebas

Rojas primero, con la capa de hoy. c3 acaba en la 155, c6 en la 223 y c17 en la 207.

| Nueva | Qué guarda | Sale de |
|---|---|---|
| c3 156 | La foto de una parte de un cargo registrado a mano queda `en_suma`; con el «no», entra | f47-c, m2 |
| c3 157 | Factura entera y partes, en los tres órdenes; `fn_puentes_confirmar` la suelta. `fn_puentes_factura_partes`: 2 recibos no, 22 no, la suma no exacta no; y qué lado está dentro | n1, s3 |
| c3 158 | `fn_puente_recibos_suma_mirar`: suelta al que ya no suma; uno que falla no tumba a los demás; nadie la ejecuta desde la API | n4 |
| c3 159 | La foto de un empleado leída por el servidor: el mismo freno | n6 |
| c3 160 | Sin `fn_bandeja_suma`, c3 funciona como hoy (se borra dentro de una transacción que se deshace) | nueva |
| c3 161 | Los «no» de un toque llevan la misma hora; dos «no» de dos toques, no | q8 |
| c6 224 | `fn_banco_clasificar` con N gastos: líneas, sello, cuadre; 21 no, repetidos no, `exacto` con varios no, combinación que ya no suma no | m1, m5 |
| c6 225 | El freno al registrar a mano una suma; el motivo lo levanta | f47-c |
| c6 226 | C-F48: descarta el enseñado, el otro se pregunta; y el tercero que llega después | f48, m3 |
| c6 227 | C-F49: exacto, repartido y «otro total» | f49 |
| c6 228 | C-F50: el de otra tienda no casa; llega el bueno y ese sí casa solo | f50 |
| c6 229 | `{"lineas":[{"recibo":N}…]}` sobre un registro a mano: bien, uno que no puede entrar (nada cambia), mes cerrado y conciliado | n2, n5 |
| c6 230 | «Otro total» se calla para una parte de la suma y para lo que el cargo ya lleva, y la conciliación no se confirma con dinero doble | m12, m12b, s9 |
| c6 231 | Camino mixto: el asiento de A sigue vivo, el nuevo lleva solo lo que falta, el cargo casa con los dos; deshacer deja a A | m6, s2 |
| c6 232 | **Camino mixto con A dentro de una conciliación confirmada**: lo que decía sigue igual y `fn_banco_control` no cambia | q7b |
| c6 233 | `fn_banco_sanar` en el camino mixto: cambia la obra (casa con el nuevo), el total, o se anula (vuelve a la Bandeja) | s2 |
| c6 234 | Uno de los gastos está en el libro en otra cuenta: no registra y lo dice | nueva |
| c6 235 | `fn_banco_tickets_llegados` llama a la regla una sola vez (con muchos pares; se cuenta con `track_functions`) | p2b |
| c17 208 | `fn_bandeja_suma`: las tres clases, ventana lejana, 8/9/20/21 gastos, otra tarjeta, efectivo, sin obra, exacto manda, cada uno con su cargo, con «no». Y que no es DEFINER ni la ejecuta `anon` | m5, m10 |
| c17 209 | Un toque contra «¿Son esos?»: cada «Ojo», también con el otro cargo en **otra tarjeta** y con el otro ya registrado; «No son esos» deja de preguntar | n3, q2, s7 |
| c17 210 | Los caminos: con todos en el libro, +0 asientos; con uno fuera, +1 de lo que falta; con ninguno, +1 entero. Deshacer en los tres | n2, m6, s2 |
| c17 211 | Registrado a mano: «Sí», «No», mes cerrado, conciliado con y sin todas las fotos | m2, m7, n5 |
| c17 212 | Ya doble: rojo 27, «Sí» lo quita; esperando: aviso 67 | m6, m12d |
| c17 213 | La tarjeta vieja: cambia un total, o llega otro recibo | m3 |
| c17 214 | `fn_bandeja_recibo_nombra`: tabla de nombres, y la memoria: el segundo Zelle a la misma persona y otra sucursal no preguntan; al deshacer, se olvida | f50, n4, q4 |
| c17 215 | «¿Es su recibo?»: Sí y No; «de la misma tarjeta» o «de la misma cuenta del banco» | m4, q6 |
| c17 216 | C-F46(s) | f46s |
| c17 217 | El gasto parado que cuadra solo con OTRO cargo: su tarjeta lo dice bien | n7 |
| c17 218 | **Las tres maneras de preguntar a `fn_bandeja_suma` contestan lo mismo**, con 420 gastos y 120 cargos (los días, los grupos y los que ya tienen su cargo) | s1, q1 |
| c17 219 | Entera y por partes: la tarjeta (partes, entera, ninguna), el aviso único, el gasto entero que no se propone cuando sus partes ya entraron, y el revés | s3, q2, q3 |
| c17 220 | `fn_bandeja_suma_maneras`: junta las que dejan lo mismo, ningún botón repetido, 6 como mucho, el texto lo dice, y «Ninguno» contesta todos | s5 |
| c17 221 | Un «no» a varios gastos: un renglón, un «Quitar», y la pregunta vuelve | q8 |
| c17 222 | Ningún `confirma` empieza por «Anotado» y todos los «no» de la tarjeta lo llevan | s3, s5 |
| c17 223 | Controles 28, 68 y 69: rojo o aviso, y verde al arreglarlo | s3, s4, s6 |
| c17 224 | `fn_bandeja_recibos` con el reloj casi agotado mira primero el cargo nuevo | s11 |

**Las suites de hoy con el prototipo final** (base limpia, huellas del banco y del libro selladas: `suites.sh`):

| Suite | Resultado | Las que cambian, y qué hacer |
|---|---|---|
| c3 | 153 de 155 | Ninguna en rojo. La 45 y la 90 se omiten: el banco de pruebas no tiene Storage |
| c6 | 221 de 223 | **1**: el recibo inventado no se llama como el banco; se cambia el nombre del montaje. **106**: cambia lo esperado: el segundo recibo repartido espera y pregunta la suma; lo que guardaba («Es su recibo, repartido…») se conserva con `m12e` |
| c17 | 204 de 207 | **26**: hay dos cuadres más («10 de 10»). **143**: dos gastos del montaje suman por casualidad otro cargo; se cambia un monto. **188**: escribía el fallo, se reescribe |

La 188 nueva: (a) igual, la rutina no registra nada; (b) la tarjeta propone la suma; (c) a mano, frena; con motivo entra, sale el aviso, y la foto queda `en_suma` con +0 asientos; (d) igual que hoy.

La c6 **53** (tiempos de importar 3.000 filas) sale en rojo a ratos ya con lo de hoy: 8 de 25 corridas. En las mías, 2 de 4. Se repite antes de buscar un fallo.

**Pantalla** (`pruebas/conta/pantalla.js`). La escena de C-F47 ya está escrita (`cambios/pantalla-prueba.js.diff`), con lo que contestó la base de pruebas. Corrida a 390 px: con la v329 salen rojas dos (la franja que dice «una sola vez» y el botón «No es ese»); con el parche, todas verdes. Guarda la franja, que no haya botones repetidos, que antes de «Así es» se lea «Voy a anotar…» sin haber llamado a la base, «Volver», y que el «no» mande todos los gastos. La parte de la Bandeja entera (`SOLO=f19`), con el parche: 325 comprobaciones, ninguna roja. La pantalla completa no se corrió. Faltan por escribir: un toque; «¿Son esos?»; «¿Cuáles son?» con 7 botones; «¿Es su recibo?»; un renglón con su «Quitar»; con 2, 6 y 12 gastos, a 375 y 390 px.

**Tiempos.** El banco de pruebas va unas diez veces más rápido que producción y la API corta a los 8 s. Por eso el tope de la casa aquí es **0,8 s por llamada** (`c17-volumen.sh`), y «Casar otra vez» se corta sola a los 5 s y sigue en el toque siguiente.

| Caso | Qué se mide | Hoy | Prototipo revisado | **Corregido** |
|---|---|---|---|---|
| **Realista**: 780 gastos en 90 días, 150 cargos (`p4`) | «Casar otra vez» | 0,39 s | — | 0,37 s |
| | Abrir la Bandeja entera | 0,99 s | 0,90 s | 0,80–0,96 s |
| **120 cargos a mano**, 40 recibos en el libro, 600 gastos (`p2`) | «Casar otra vez» | 0,12–0,15 s | **16,1 s** | 0,19–0,26 s |
| | `fn_bandeja_recibos` | 0,56 s | — | 1,0 s (su reloj) |
| La mitad (`p2b`) | «Casar otra vez» | 0,02–0,04 s | **4,4 s** | 0,08–0,12 s |
| | `fn_bandeja_recibos` | 0,18 s | — | 0,66–0,75 s |
| **800 recibos que casan de golpe** (`p3`) | «Casar otra vez» | 1,3–1,7 s | 2,4 s | 1,7–2,4 s |
| **Extremo**: 4.000 gastos, 8 por tienda y día, 1.500 cargos (`p1`) | La regla, todos los cargos | — | 10,5 s | 0,9 s |
| | El lote de la Bandeja | 1,4 s | 12,3 s | 2,5 s |
| | Abrir la Bandeja entera | 2,7 s | **12,7 s** | 2,9–3,2 s |
| 4.000 gastos, 2.000 cargos (`m8`) | La regla: todos / un cargo / un recibo | — | — | 0,11 / 0,07 / 0,04 s |
| | «Casar otra vez» | 5,0 s (su tope) | 5,0 s | 5,0 s (su tope) |

Lo que dice la tabla:
- En el caso realista no se nota.
- Tres casos pasan del 0,8. «Casar otra vez» con cientos de recibos o miles de cargos ya pasaba hoy: tiene su tope de 5 s. Abrir la Bandeja en el caso extremo también pasaba (2,7 s): lleva su reloj de 2,5 s, sigue por partes y queda por debajo de los 4 s que `c17-volumen.sh` admite en la primera lectura. `fn_bandeja_recibos` sí es más lenta que hoy: en `p2b` tarda unas cuatro veces más.
- Por eso `fn_bandeja_recibos` **mira primero lo nuevo**. El repaso de los que ya preguntan va al final y deja un tercio del tiempo para lo que ya contestaste. Probado con 31 cargos de repaso, uno nuevo y el reloj casi agotado (`s11`): con el orden de hoy el nuevo se miró 2 veces de 8; con este, 4 de 4.
- En el caso extremo, la regla con TODOS los cargos (0,9 s aquí) puede pasar de 8 s en producción. Son 45 gastos al día, muy lejos de lo real, pero queda dicho (apartado 15).

**Montajes nuevos, obligatorios:**
- en `pruebas/conta/c17-volumen.sh`: 8 gastos por tienda y día (grupos llenos), con `leer`, el lote y la regla, y el mismo número de factura en muchos recibos;
- en `pruebas/conta/c6-volumen.sh`: 120 cargos registrados a mano, 40 recibos en el libro y 600 gastos, con «Casar otra vez».

Las dos suites de volumen enteras no se corrieron: estaban fuera de esta tarea y hay que correrlas antes de entregar.

---

## 11. La consulta previa

Escrita y corrida: `previa/cf47-previa.sql` (30,3 KB, un solo `select`, solo lee). `previa/genera.py` la saca de la misma regla del arreglo: si la regla cambia, se vuelve a generar. Vale para la base con las tres marcas en 2026122301. Se corrió sobre la base limpia, la que imita producción y siete casos plantados; cada fila salió al menos una vez. Y con 420 gastos y 120 cargos contesta **exactamente** lo mismo que `fn_bandeja_suma` (49 sumas, ninguna de más ni de menos: `s8`).

| Fila | Qué dice | Qué se hace |
|---|---|---|
| 0 | Las marcas. Cuántos gastos esperan foto, cuántos traen factura, a cuántos les falta el proveedor, la obra o la categoría | Si las marcas no son las que espera, parar |
| 1 | Cargos pendientes que son una suma | Nada: la Bandeja los propondrá |
| 2 | Registrados a mano que son una suma, y **cuánto hay dos veces hoy** | Se contestan el primer día |
| 3 | De los recibos que casaron solos, cuántos se habrían preguntado, con qué nombres, y **cuántas preguntas distintas** son contando la memoria | Más del 20 %: parar y decidir |
| 4 | Pares que dijiste que no y hoy están casados | A mano: deshacer |
| 5 | «Es otra compra» que descartó dos o más recibos de una vez | Mirarlos |
| 6 | La misma factura entera y por partes, y cuánto sobra | Anular en Operaciones el lado que sobra. Tras pegar, lo que quede sale en el rojo 28 |

Las filas 4, 5 y 6 son lo que el arreglo NO corrige solo.

---

## 12. Lo que se pega

**Un solo archivo:** `docs/conta/arreglos/<día>-cargo-de-varios-gastos.sql`. Las 33 funciones suman 563 KB; con el bloque y las comprobaciones, unos 610–625 KB (estimado), por debajo de los 650.000 pero más cerca que antes. Uno y no dos: a medio pegar, c3 frenaría recibos sin que la Bandeja supiera preguntarlos. Si al generarlo pasara de 640.000, se parte en c17 primero y c3 + c6 después; no al revés.

**Se genera**, no se escribe a mano: un `pruebas/conta/arreglo-<día>.py` hecho sobre `arreglo-23dic.py` (con `--comprobar`), que copia las funciones tal cual de las capas.

**El bloque** (`do`, una transacción, todo error `MX000` «… NO se aplicó, no se tocó nada: …»):
1. **Antes.** Las tres marcas en 2026122301, o las tres en la nueva («ya tenía», se puede repetir). Si faltan las dos partes del 23-dic, lo dice con el nombre del archivo. La huella de cada función que cambia, igual a la de hoy. Las huellas del banco y del libro y sus protecciones, en verde. `es_dueno()` sin cambios.
2. **Pone**, en este orden: c3 `fn_puentes_factura_partes` → c17 `fn_bandeja_suma`, `_suma_lineas`, `_suma_maneras`, `_recibo_nombra` → el resto de c3 → c6 → el resto de c17 → permisos y comentarios (sin el comentario «c17: …» la prueba 1 no reconoce la función como suya) → las tres marcas.
3. **Sella:** `fn_banco_huellas_sellar()` y después `fn_libro_huellas_sellar('…')`.
4. **Comprueba:** ninguna DEFINER nueva; `anon` no ejecuta ninguna de las 9; lo guardado está igual (la «foto» del 23-dic); los controles de antes siguen como estaban. **El 27 y el 28 en rojo no detienen el pegado**: es dinero que ya estaba dos veces y ahora se ve.

**Filas «ok:»**, las 7:
1. la versión y si «ya tenía»;
2. las 33 funciones, como las de las capas;
3. huellas selladas y protecciones en verde;
4. nada registrado, unido ni reversado;
5. controles como antes;
6. «HOY hay N cargos pendientes que son la suma de varios gastos y M ya registrados a mano por contestar» (y cuánto está dos veces), y cuántas facturas están enteras y además por partes;
7. «FALTA: tocar «Casar otra vez» en la Bandeja».

**Orden de la entrega** (LEEME en `docs/conta/en-curso/<día>/`):
1. Que estén puestas las tres pegadas del 23-dic. Hoy faltan (PENDIENTES).
2. Consulta previa. Se miran las filas 2, 3 y 6.
3. **Publicar la app v330** (`js/conta.js`, `index.html`, `sw.js`), **antes** del archivo. Con la base de hoy se ve igual que la v329, salvo «Volver» en un «no». Al revés, durante un rato la franja diría «Hoy cada compra está una sola vez en el libro» encima de un aviso que dice que está dos.
4. El archivo, con la app cerrada. No entre 5:55 y 6:50 am ni entre 3:45 y 4:05 pm (Miami).
5. «Casar otra vez».
6. Abrir la Bandeja y mirar los controles 27 y 28.

**Pruebas del archivo:** sobre `p24_prod`: pegarlo una vez, dos veces, sin el 23-dic, con una función cambiada, cortado (`editor-cortado.py`), y comparar con las capas enteras.

---

## 13. Cómo se construye, en piezas que no se pisan

Cada pieza toca sus archivos y nadie más. Se copia de `cambios/`, no se reinventa.

**Ronda 1, a la vez**

| Pieza | Archivos | Qué hace |
|---|---|---|
| **P1 · c3** | `docs/conta/c3-puentes.sql` | 5.1, marca y cabecera. Comprobar que queda por debajo de 650.000 bytes (≈ 642.800 estimado, sin contar la cabecera) |
| **P2 · c6** | `docs/conta/c6-banco.sql` y sus partes | 5.2, marca, cabecera, `partir-c6.py` |
| **P3 · c17** | `docs/conta/c17-bandeja.sql` | 5.3, precondiciones y marca. Una sola persona: es un solo archivo |
| **P4 · pruebas c3 y c6** | `c3-pruebas.sql`, `c6-pruebas.sql`, `pruebas/conta/c6-concurrencia.sh`, `c6-volumen.sh` | Las nuevas, los cambios de la 1 y la 106, y el montaje de volumen. Los dos casos de `carrera.sh` van a `c6-concurrencia.sh`: dos sesiones no caben en un `.sql` |
| **P5 · pruebas c17** | `c17-pruebas.sql`, `pruebas/conta/c17-volumen.sh` | Las nuevas, los cambios de la 26, 143 y 188, y el montaje de volumen |
| **P6 · pantalla** | `js/conta.js`, `index.html`, `sw.js`, `pruebas/conta/pantalla.js` | El parche de `cambios/pantalla-conta.js.diff`, el cambio de versión a la v330 y las escenas, con la forma de los datos del apartado 6. Se publica antes del archivo |
| **P7 · previa** | `docs/conta/consultas/<día>-cargo-de-varios-gastos-previa.sql` | Copiarla y correrla en `p24_prod` |

P4 y P5 no esperan a P1–P3: montan las capas de hoy (rojo) y encima `01-suma.sql` + `02-proto.sql` (verde).

**Lo que fija el contrato entre piezas** y no se cambia sin avisar a todas: las firmas del apartado 5; el código `en_suma`; `dato = 'partes:<id>'` (desde el cierre, con los gastos y sus totales detrás); las filas 27, 28, 67, 68 y 69; la forma de los datos del apartado 6 (con `confirma` en todos los «no»); la marca nueva, que se elige antes de empezar.

**Ronda 2, en orden**
1. **P8 · integrar:** las tres capas juntas; comparar cada función con la del prototipo (`md5` del cuerpo sin espacios); las tres suites, los guiones y `c3-pegado.sh`, `c6-partes.sh`, `c6-volumen.sh`, `c17-volumen.sh`, y la `pantalla.js` completa.
2. **P9 · archivo para pegar**, su generador y sus pruebas.
3. **P10 · papeles:** LEEME, `pruebas/conta/README.md`, `PENDIENTES.md`.
4. Revisión de alguien que no haya construido.

---

## 14. Los dos diseños, punto por punto

| Punto | Mínimo | Libro primero | Queda | Por qué |
|---|---|---|---|---|
| Prototipo | Las tres capas | c3 y c6 | Mínimo, de base | Todo corrido, también c17 |
| Dónde vive la regla | c3 | c17 | **Libro** | En c3 no cabe |
| Qué une a los gastos | Factura o día | Foto, factura, día o tienda | Foto, factura y día | «Tienda» (días distintos, sin factura) dio todas las casualidades que midió el libro |
| Ventana | La de la compra | Hasta 45 días por foto o factura | **Libro**, con «Ojo» | La ferretería que cobra al despachar |
| Cuántos | 8 todas, 20 entero | 12, o 4 y 3 partes | **Mínimo** | Una sola regla |
| Un toque | Siempre que haya una combinación | Solo foto o factura completas y nombradas | **En medio** | También el mismo día, si son todos los de ese día y el banco nombra; lo dudoso, pregunta. Y con otro cargo igual en otra tarjeta, también pregunta (revisión) |
| «No» en la tarjeta | No había | Sí | **Libro** | Sin él la pregunta no se iba |
| Todos en el libro | Reversar y registrar | Casar las líneas | **Libro** | Cero asientos, y sirve con el mes cerrado |
| Alguno en el libro | Reversar y registrar | Reversar y registrar | **Ninguno de los dos** (revisión): lo que está se queda | Reversarlo movía un mes ya conciliado |
| Conciliación confirmada | No pasa | Pasa con cambios en `fn_banco_control` | Pasa con todas las fotos, **sin tocar ese control** | Reusa el cambio por ticket, que la conciliación ya acepta |
| Factura entera y partes | No la vio | La frena | **Libro, y se pregunta** (revisión) | Era dinero doble en verde, y frenarla solo al llegar la foto no bastaba |
| Volver a mirar al que espera | «En la siguiente pasada» | Función propia | **Libro** | Esa pasada no la llama nadie en la app |
| El motivo escrito a mano | No cuenta como «no» | Escribe el «no» | **Mínimo** | Contestaría algo que no se enseñó; se pregunta una vez más |
| C-F50 | 46 preguntas | 48, con memoria | Regla del mínimo **y memoria del libro**, por contraparte (revisión) | Lo mejor de cada una |
| «No es su recibo» de una parte | La puerta lo rechaza | — | Ni se enseña | Sobra: la pregunta ya es la de la suma |
| Controles | 27 y 67 | 27, 67, 68 y cambios en el 57 | 27 y 67, **más 28, 68 y 69** (revisión) | El 68 de aquí es otro: el recibo que espera sin que nadie lo pregunte. El 28 y el 69 son de la factura entera y sus partes |

**Descartado de los dos:** registrar sola una suma, aunque coincida todo; tolerar centavos; «cualquier combinación» de gastos; una tabla de sumas; cambiar `fn_banco_casar_con`; un código nuevo en `puente_revisados` (tiene una restricción); mirar el memo del banco para el nombre.

---

## 15. Límites y riesgos que se aceptan

- Una suma por casualidad frena un recibo bueno hasta que contestes «No, son otras compras». Y al registrar a mano un cargo de otra tienda que por casualidad suma lo mismo, la puerta pide el motivo.
- Un gasto sin obra o sin categoría no suma: ni se propone ni frena. La fila 0 de la previa los cuenta.
- De 9 a 20 gastos, solo el grupo entero.
- Si el mismo gasto puede ser de dos sumas distintas, gana la que contestes primero; la otra deja de proponerse.
- La foto de la factura ENTERA que llega antes que el cargo entra al libro, como hoy. Desde ahí, sus partes esperan (aviso 69) aunque las partes fueran lo bueno: hay que anular la entera.
- Si la entera y sus partes ya estaban las dos en el libro, el cargo casa con la entera, por la regla exacta de hoy. Lo dice el rojo 28.
- La foto que llega tarde con fecha de un mes ya conciliado mueve lo que decía esa conciliación. Pasa hoy igual con cualquier recibo (corrido en la base de hoy, `r1-tarde`), y no se arregla aquí.
- Al corregir un recibo de un cargo mixto, hasta la siguiente «Casar otra vez» el control «ningún ticket después de clasificar» aconseja corregir su total. Es `fn_banco_control`, que no se toca; el control de al lado dice lo correcto.
- «Casar otra vez» y `fn_bandeja_recibos` trabajan más que hoy, cada una con su tope de tiempo (apartado 10).
- Con miles de gastos sin foto y ocho por tienda y día, abrir la Bandeja puede pasar de 8 s en producción. La fila 0 de la previa dice cuántos hay de verdad.
- La factura entera y sus partes solo se reconoce con el mismo número de factura.
- Un cheque cuyo número no está en el recibo pasa a preguntar: el banco no dice a quién se pagó.
- Si corriges el total de un gasto que ya entró, el aviso «otro total» de hoy puede seguir saliendo en ese cargo.
- Registrar a mano con motivo un cargo cuyo gasto ya entró por su foto deja el dinero dos veces: el motivo manda. El rojo 27 y el aviso salen enseguida.
- «Son 3 gastos distintos» (del cierre) vale para esos gastos con esos totales. Si uno cambia o se anula, se vuelve a preguntar, aunque la respuesta sea la misma: mejor una pregunta de más que un doble callado. No sale en «Lo que contestaste» ni tiene «Quitar».
- Si dos de esos gastos son iguales (mismo número y total) y se contestó cuando aún no tenían foto, al llegar las fotos el segundo se queda esperando como repetido, y nada lo dice arriba. Entra al ponerle una letra detrás del número de recibo, en Operaciones (✎).

**Para otra publicación de la app, no para la v330:** «Más opciones» aún aconseja corregir el total; una línea por gasto se leería mejor que el párrafo con 6 o más.

---

## 16. Preguntas para el dueño

Cuatro. Ninguna para la construcción: se construye con lo recomendado y, si contesta otra cosa, el cambio está dicho.

1. **Cuando el banco escribe un nombre que no reconozco como el de tu recibo, ¿te pregunto la primera vez y luego lo recuerdo?** Recomiendo **sí**. Hoy casa solo, y así un recibo puede acabar en el cargo de otra tienda. Si no: en `fn_banco_casar_interno` se quitan `and cc.nom`, el filtro de `nl` y la condición del repartido.
2. **Si subes la foto de un gasto que puede ser parte de un cargo que ya registraste, ¿lo dejo esperando hasta que contestes?** Recomiendo **sí**. Es lo que impide el dinero doble. Si no: entraría y solo quedaría el rojo 27.
3. **Dos gastos de la misma tienda y el mismo día, sin número de factura, que suman justo un cargo: ¿te los propongo?** Recomiendo **sí**, siempre con tu toque. Si no: se quita la clase `dia`, y un gasto anotado sin factura no se reconocería.
4. **Si un mes ya cerrado tiene dinero dos veces, ¿la corrección sale con fecha del primer día abierto?** Recomiendo **sí**: el mes cerrado no se toca. Si no: habría que reabrir ese mes antes.

---

## 17. Comprobado, medido y supuesto

- **Corrido con el prototipo final:** todo el apartado 7, también lo de dos sesiones a la vez; los casos del revisor (`q*`, `p*`) y los nuevos (`s*`); las tres suites; la previa; resellar las huellas (226 y 217).
- **En la base que imita producción**, pegando solo esto: los controles del banco, la Bandeja, los estados, fiscal y emisión salen **iguales fila a fila**; lo único que cambia son las 5 filas nuevas, en verde. El libro, igual. 75 SECURITY DEFINER antes y después. `anon` y `service_role` no ejecutan ninguna de las 9 nuevas; `authenticated`, las 5 que dice el apartado 5.
- **La regla contesta lo mismo** preguntada por todos, cargo a cargo o recibo a recibo (`s1`), y lo mismo que la previa (`s8`). Un último recorte para ir más rápido se comparó con la regla sin recortar: 1.692 preguntas en cuatro montajes, ninguna diferencia (`s10`).
- **Dos guiones viejos se paran a mitad, y es lo correcto:** `f47-g` y `f47-h` registran a mano un cargo que es una suma. La puerta ahora lo frena, y no queda nada que deshacer. Eran para enseñar el fallo de hoy.
- **Medido en el banco de pruebas:** los tiempos y la medida de C-F50. En producción no se ha medido nada.
- **La pantalla:** corrida con lo que contestó la base de pruebas, a 390 px: la escena nueva y la parte de la Bandeja (`SOLO=f19`). No se corrió completa.
- **Estimado:** el tamaño del archivo para pegar y el de c3.
- **Supuesto:** que los gastos sin foto de producción traen proveedor. La fila 0 de la previa lo cuenta: un gasto sin proveedor solo suma si comparte la foto con los otros.
- **Sin hacer:** las capas, las pruebas dentro de `*-pruebas.sql`, el archivo para pegar, el cambio de versión de la app y las suites de volumen.

---

## 18. Los hallazgos del revisor

Doce, y los doce son verdad: cada uno se comprobó en el código y corriendo su caso. Ninguno se rechaza.

| # | Hallazgo | ¿Aceptado? | Cómo se comprobó | Qué cambió |
|---|---|---|---|---|
| 1 | **Bloquea.** Registrar la suma reversaba el recibo que ya estaba en el libro, aunque estuviera en un mes conciliado | Sí | `q7b`: la conciliación confirmada salía en rojo | Lo que ya está en el libro no se toca; entra un asiento con lo que falta y el cargo casa con los dos (3, 5.2). `fn_banco_sanar` lo sigue si luego se corrige. Ahora la conciliación queda igual (`q7b`, `q7c`, `s2`, `s9`). Pruebas c6 231–233 |
| 2 | **Bloquea.** Un recibo podía quedar esperando (`en_suma`) sin que nadie lo preguntara: la regla contestaba distinto según cómo se llamara | Sí | `q1`, y `s1` con el prototipo revisado: 43 sumas donde tenía que haber 49 | La regla mira siempre los mismos gastos (2). Las tres maneras, 0 diferencias. Aviso nuevo 68 para el que espere sin motivo, y «Casar otra vez» lo suelta (`s6`). Pruebas c17 218 y 223 |
| 3 | **Bloquea.** «Casar otra vez» se pasaba de tiempo: la regla se preguntaba por cada pareja de cargo y recibo | Sí | `p2` 16,1 s y `p2b` 4,4 s, repetidos aquí | Se pregunta una vez por pasada: 0,19–0,26 s y 0,08–0,12 s (5.2, 10). Además `fn_bandeja_recibos` mira primero lo nuevo. Prueba c6 235 y montaje en `c6-volumen.sh` |
| 4 | **Bloquea.** Al tocar «No» se leía «Anotado…» antes de guardar | Sí | `js/conta.js` 5669–5674: pinta `confirma`, y si no viene, `texto` | Todos los «no» llevan `confirma`, en futuro: «Voy a anotar que…» (6). La escena lo ve sin que se haya llamado a la base; vale ya con la v329. Prueba c17 222 |
| 5 | La factura entera y sus partes: entraban las dos (242.60 por 121.30), o se proponía el lado que sobraba | Sí | `q3`, `q2` | Una sola pregunta, «¿Entera o por partes?», en la tarjeta y en el aviso; el otro lado no se propone más; rojo 28 y aviso 69 (1, 2, 6, 9; `s3`, `s4`). Pruebas c3 157 y c17 219 |
| 6 | La memoria de C-F50 no reconocía un Zelle ni otra sucursal: preguntaba siempre | Sí | `q4` | Compara la contraparte, no la línea entera del banco (8). Prueba c17 214 |
| 7 | Dos cargos iguales en tarjetas distintas: los dos se ofrecían con un toque | Sí | `q2`; y con uno ya registrado a mano, `s7` | «Otro cargo igual» mira todas las cuentas donde caben esos gastos, pendientes o registrados: pregunta, con «Ojo» (1, 2). Prueba c17 209 |
| 8 | «¿Cuáles son?» sin «Ninguno», con botones repetidos y sin decir que había más | Sí | `q2` | «Ninguno: es otra compra», botones que no se repiten, y «Aquí van 6…» (6; `s5`). Las que dejan lo mismo en el libro son una sola. Prueba c17 220 |
| 9 | La franja decía «Hoy cada compra está una sola vez en el libro» encima de un aviso que dice que está dos | Sí | `js/conta.js` 6263–6264, y la escena: roja con la v329 | Otro título y otra frase cuando hay un aviso de suma. **Hay que publicar la app (v330) antes de pegar**; ya no es verdad que no haga falta (6, 12, 13) |
| 10 | Quitar un «no» pedía «Quitar» gasto por gasto | Sí | `q8` | Un renglón y un «Quitar» para todos (5.1, 5.3, 6). Pruebas c3 161 y c17 221 |
| 11 | Decía «con la misma tarjeta» aunque se pagara desde el banco | Sí | `q6` | «de la misma tarjeta» o «de la misma cuenta del banco» (6). Prueba c17 215 |
| 12 | Con muchos gastos por tienda y día, la Bandeja tardaba 12,7 s | Sí | `p1`, repetido aquí | Descarta antes de combinar: 2,9–3,2 s (hoy, 2,7). Montaje en `c17-volumen.sh` (5.3, 10). El límite que queda está en el 15 |

**Encontrado al corregir, y no estaba en la lista:**
- La consulta previa contaba recibos, no preguntas: con la memoria, varios recibos del mismo comercio son una sola. Ahora dice las dos cosas (fila 3).
- La foto que llega tarde con fecha de un mes conciliado mueve esa conciliación. Pasa hoy, sin esto, y no se arregla aquí (15).
- Mi comprobación anterior de «los controles, iguales antes y después» solo había mirado los del banco: el guion se paraba antes de llegar a los demás. Repetida con todos (17).
