# C-F44 (C-F43b, caso B) y C1 — DISEÑO FINAL

El gasto de Operaciones sin foto cuyo cargo YA estaba registrado (a mano o por una regla de comercio), y el aviso «le falta un dato» que diga cuál. Este documento sustituye entero al primero; quien construye lee solo este.

## 0. Con qué se hizo (23-dic, UTC)

- Repositorio en HEAD `c814392`, solo lectura. Otro agente tiene el árbol por delante en c17, sus pruebas, el arreglo, la consulta previa y `js/conta.js`.
- **c3** `docs/conta/c3-puentes.sql`: HEAD = árbol (md5 `e8573c8bc5e9`), marca 2026122001. **c6** `docs/conta/c6-banco.sql`: HEAD = árbol (`68f10daf9ba9`), marca 2026122001. **c17** `docs/conta/c17-bandeja.sql`: usé EL ÁRBOL (`47c839388be0`, 9831 líneas; HEAD es `0243cf87ff91`), marca 2026122001. **js/conta.js**: EL ÁRBOL (`34ecb3cbc81d`). Los números de línea de abajo son de esas versiones.
- Pruebas (`docs/conta/c*-pruebas.sql`, árbol): c3 termina en la 150, c6 en la 217, c17 en la 137. Las nuevas siguen: c3 151+, c6 218+, c17 138+.
- Banco de pruebas: monté `cf43j_base` (Postgres 17, puerto 5433; c1…c15 y la c17 del árbol), corrí una sonda dentro de una transacción deshecha y **borré la base** (quedan 0 bases y 0 roles `cf43j%`). No toqué ninguna base ajena, ni producción, ni conectores.

## 1. Lo que pasa hoy

- Caso A (C-F43): gasto sin foto + cargo PENDIENTE → el cargo entra por la puerta del banco con la obra, el CO y la cuenta del gasto; el enlace queda sellado en el asiento (`procedencia.recibos_sin_foto`) y c3 contesta `no_aplica/en_banco`.
- Caso B: el cargo ya está `casado/clasificado`, con asiento vivo y sin enlace; el gasto se anota después. Nada los une: c3 lo deja `pendiente/sin_foto` para siempre; si llega la foto (y los últimos 4), c3 lo contabiliza: la compra dos veces hasta que el dueño conteste «Llegó su recibo».
- Comprobado en el banco: con la c17 del árbol, registrar A MANO en la Bandeja un cargo cuando el gasto ya existe y dice lo mismo YA los une (`fn_bandeja_validar`, 4485–4499: un solo candidato, su cuenta y su obra). El caso B que queda es: el cargo se registró ANTES de existir el gasto, entró por una regla de comercio, o se registró por un camino que no une.
- Producción (leído por el coordinador, no por mí): 7 pares, cada asiento con una sola línea de gasto, misma obra y cuenta, sin CO, montos al centavo, meses abiertos, sin últimos 4, forma de pago crédito.

## 2. Decisiones de fondo

**D1. El enlace vive en una tabla de c3, `puente_en_banco`, no en el libro.** El asiento está sellado: su `procedencia` no se puede completar después, y reversarlo y rehacerlo solo para escribir el enlace sería mover el libro sin que nadie lo pida (B1 lo prohíbe). c3 es quien decide qué es cada recibo para el libro, y su plan ya pregunta a UNA función (`fn_puente_recibo_en_banco`): basta que esa función lea las dos fuentes. Comprobado en el banco: con la tabla y esa función cambiada, SIN tocar `fn_puente_recibo_plan`, el gasto unido pasa a `no_aplica/en_banco` («Ya está en el libro por el cargo de su banco: asiento …»), la foto y los últimos 4 no lo contabilizan, y des-casado el cargo vuelve a `pendiente/sin_foto` al replanear.

**D2. El enlace vale mientras su fila no esté soltada Y su asiento siga vivo** (la misma frase del caso A). Des-casar el cargo NO escribe en la tabla: al morir el asiento el enlace deja de valer solo. Así desaparece el fallo que encontró la revisión (la suelta dentro del bloque `begin … exception` de `fn_banco_descasar_interno` se perdía si el replaneo fallaba y la fila viva chocaba después con el índice único). Al des-casar solo hay que REPLANEAR el gasto (comprobado: sin replanear, `puente_documentos` sigue diciendo `en_banco` hasta el siguiente `fn_puentes_correr`).

**D3. El «no» del dueño es una fila viva de la misma tabla** (`origen = 'no'`, por par gasto–cargo), que se puede quitar. Vale para «Separar» y para «Son dos compras». La regla automática (la del caso B y `ya_fecha` del caso A) no cuenta un par con «no» vivo; el toque del dueño sí puede unirlo (y entonces suelta el «no»).

**D4. Una unión NO escribe en `bandeja_hechos`.** Su registro es la fila de la tabla (quién, cuándo, cómo, por qué se soltó). `fn_bandeja_leer` arma con ella los renglones de «Registrado solo» y de «Lo que contestaste estos días». Con eso no hay segundo «hecho» vivo del mismo movimiento: ni `fn_bandeja_anotar` (6430) ni `fn_bandeja_deshacer` ni el cuadre 20 ni la fila 186 de c9 se enteran, y no hace falta ningún barrido que empareje hechos con enlaces.

**D5. Quién escribe.** Solo la puerta que ya existe, `fn_banco_casar_con` (SECURITY DEFINER de hoy), que con `{"recibo": N, "une"|"separa"|"no"|"quita_no"}` llama a una función interna nueva de c6, y esta a las internas de c3. **Ninguna SECURITY DEFINER nueva.** La Bandeja (INVOKER, el dueño) llama a esa puerta. La tabla tiene guarda por marca de transacción (`mx_puente.escribe`), RLS y los permisos de la casa.

**D6. «Dice lo mismo» = lo que el caso A habría escrito** (c6 15550–15556, leído): el asiento del cargo tiene exactamente dos líneas; la que no es del banco va a la cuenta de la categoría del gasto, por su total, y lleva la obra y el CO del gasto SOLO si la cuenta los admite (`regla_obra <> 'prohibida'`); en una cuenta que no lleva obra (combustible, herramienta) la línea no lleva ni obra ni CO y eso ES lo mismo. Una sola definición, en c3 (`fn_puente_en_banco_igual`), que usan la puerta, la regla, el control y la consulta previa.

**D7. Cuándo se reconoce solo.** En la rutina de siempre (`fn_bandeja_solo`: al abrir la Bandeja y en la tarea de las 11:18 y 20:54 UTC), con los mismos dos interruptores del caso A («entra solo» y su casilla de los gastos sin foto). Apagados, el par sale como aviso de un toque.

**D8. Si difieren, se corrige un lado con un toque y su confirmación**, y el dueño elige cuál: «corrige el registro» (se deshace y se registra otra vez con el gasto: reverso y asiento nuevo, por las puertas de hoy) o, si la diferencia es de obra o CO, «cambia el gasto» (cambia la obra del gasto en Operaciones; el libro no se toca) y se une.

**D9. Mes cerrado o conciliación confirmada: no se une solo** (como pide B3); se ofrece con un toque, porque unir no mueve el libro.

## 3. La regla del caso B (`fn_bandeja_en_banco`, c17)

**Gastos**: los mismos del caso A (CTE `gastos` de `fn_bandeja_sin_foto`, 3688+): `estado = 'sin_foto'`, c3 dice `pendiente/sin_foto`, obra existente y asignada, categoría con cuenta válida, no efectivo ni a cuenta de proveedor, sin asiento propio vivo y sin enlace vivo (del asiento o de la tabla).

**Cargos**: `movimientos_banco` `casado/clasificado`, `monto < 0`, `fecha >= fn_puente_corte()`, asiento vivo de `movimientos_banco` sin `recibos_sin_foto` y sin fila viva en la tabla.

**Par**: monto igual al centavo; la misma ventana de fechas y la misma condición de cuenta del banco que el caso A (últimos 4 / crédito / débito); sin «no» vivo. Para cada par, `fn_puente_en_banco_igual` da `{igual, difs}` con `difs` entre `obra`, `co`, `cuenta`, `partido` (el asiento no tiene exactamente dos líneas o su línea no es por ese monto).

**Se une solo** (`unir`) si TODO: el gasto tiene un solo par y el cargo un solo par; `igual`; el gasto no cuadra además con un cargo PENDIENTE; la fecha del gasto no es posterior a la del cargo (la misma comparación del caso A); el mes del cargo está abierto y no está en una conciliación confirmada; los dos interruptores encendidos.

**Si no, UN aviso por gasto** (`avisos`), con el primer motivo que aplique, en este orden:
1. `cargo_pendiente`: no hay aviso aquí; se pregunta en la tarjeta de ese cargo pendiente (un solo sitio por gasto).
2. `dos_cargos` / `dos_gastos`: «¿Cuál es?», con un botón por candidato.
3. `otra_obra`, `otro_co`, `otra_cuenta`, `partido`: dice qué difiere.
4. `fecha_despues`, `mes_cerrado`, `conciliada`, `apagado`: iguales pero no se unen solos; «¿Es este?».

Devuelve `{unir: [{recibo, movimiento, asiento, fecha, monto, descripcion, obra, texto}], avisos: [{recibo, por, texto, candidatos: [{movimiento, fecha, descripcion, numero, igual, difs, registrado: {obra, co, cuenta}, gasto: {obra, co, cuenta}}], botones}]}`. `p`: `{recibos: [...], movimientos: [...]}` limita el alcance (las pruebas corren también sobre datos de verdad y miran solo lo suyo).

## 4. Por capa

### 4.1 c3 — marca 2026122301

**Tabla `public.puente_en_banco`**: `id uuid pk`, `recibo_id bigint not null`, `movimiento_id uuid not null`, `asiento_id uuid references asientos(id)`, `orden int`, `monto numeric(14,2) not null`, `origen text check (origen in ('solo','toque','no'))`, `documento jsonb not null` (la misma foto del gasto que guarda el caso A: total, fecha, proyecto_id, co, categoria, proveedor, ultimos4, metodo_pago), `motivo text`, `creado_por uuid`, `creado_el timestamptz default now()`, `suelto_el`, `suelto_por`, `suelto_causa check in ('dueno','anulado')`, `sello text not null`; `check ((origen = 'no') = (asiento_id is null))`.
Índices: único `(asiento_id) where suelto_el is null and origen <> 'no'`; único `(recibo_id, movimiento_id) where suelto_el is null and origen = 'no'`; `(recibo_id) where suelto_el is null`. Que un gasto no tenga dos enlaces vivos lo impide `…_unir` con el cargo y el gasto tomados (como el caso A, que tampoco tiene índice) y lo vigila el control.
Permisos (patrón de A.7, 1684–1705): `revoke all … from public, anon, authenticated, service_role; grant select … to authenticated, service_role;` RLS con la policy `puente_en_banco_dueno using ((select es_dueno()))`. Comprobado en el banco: una tabla recién creada nace con `insert` para `service_role` y `authenticated` y `select` para `anon`; sin el `revoke` de los cuatro queda abierta.
Guarda `fn_puente_en_banco_guarda()` + disparador `puente_en_banco_guarda` y `puente_en_banco_sin_truncate` (patrón de `fn_puente_papeles_guarda`, 3320–3406): solo se escribe con `mx_puente.escribe = 'puente_en_banco'`; de una fila solo cambian, una vez, `suelto_*`; nunca se borra ni se trunca (MX003), tampoco desde el SQL Editor.

**Funciones** (todas `revoke execute … from public, anon, authenticated, service_role`; ninguna SECURITY DEFINER):
- `fn_puente_recibo_en_banco(bigint)` — CAMBIA: une a lo de hoy las filas vivas de la tabla (`origen <> 'no'`, sin soltar, asiento vivo), **salvo** las de un asiento que ya nombra ese recibo en su `procedencia` (en la sonda, sin esa exclusión, el mismo asiento salía dos veces y c3 escribía «lo enlazan dos asientos»). Cada elemento conserva las llaves de hoy y añade `union` (id de la fila) y `origen`.
- `fn_puente_en_banco_igual(p_recibo bigint, p_asiento uuid) returns jsonb` (stable): `{igual, difs, cuenta_gasto, linea: {cuenta, proyecto_id, co, monto}}` según D6.
- `fn_puente_en_banco_unir(p_recibo, p_mov, p_origen, p_motivo, p_quien) returns jsonb`: la llama la puerta con el candado «casar», el movimiento y el recibo tomados. Exige: recibo existente y no anulado; sin asiento propio vivo; `fn_puente_recibo_en_banco` nulo (si ya lo enlaza ESE asiento devuelve `{ya: true}` sin escribir; si otro, MX008); movimiento `casado/clasificado` con asiento vivo; `igual`; ninguna fila viva de ese asiento (si la hay y su gasto está anulado o ya no existe, la suelta con causa `anulado` y sigue; si no, MX008). Escribe la fila con su foto y su sello, suelta el «no» vivo del par si `p_origen = 'toque'`, y replanea (`fn_puente_recibo(N, 'banco')`).
- `fn_puente_en_banco_soltar(p_id, p_causa, p_quien)`, `fn_puente_en_banco_no(p_recibo, p_mov, p_motivo, p_quien)` (no repite un «no» vivo), `fn_puente_en_banco_de_asiento(p_asiento) returns bigint[]` (los gastos con fila sin soltar de ese asiento), `fn_puente_en_banco_sello(...)` (sha256 de recibo, movimiento, asiento y su hash, origen, monto, documento, quién y cuándo).
- `fn_puente_no_se_borra` no cambia: lee `fn_puente_recibo_en_banco`, así que borrar un gasto unido sigue negado (MX003). `fn_puente_recibo_plan` no cambia: el gasto unido que cambia de total, obra, CO o categoría da `pendiente/en_banco_cambio`, y el anulado, `no_aplica/anulado`.
- `fn_puentes_verificar()` (la DEFINER de hoy, 8718): los dos disparadores nuevos en su lista fija (8737–8775) y una fila «enlaces de gastos con su cargo» (sellos bien; ningún gasto con dos enlaces vivos; ninguno con enlace vivo y asiento propio).
- `fn_puente_version()` → 2026122301; huellas de c3.

### 4.2 c6 — marca 2026122301 (y sus partes, con `partir-c6.py`)

- `fn_banco_casar_con` (14143): `'une'`, `'separa'`, `'no'`, `'quita_no'` entran en la lista de llaves admitidas (14175–14189) y en la de las que NO son la llave principal; y ANTES del desvío de 14221–14224: si `p_con ? 'recibo'` y trae una de esas cuatro, `return fn_banco_unir_gasto(p_movimiento, p_con, p_motivo)`. Sin ellas, `{recibo}` sobre un cargo clasificado sigue siendo «Llegó su recibo», como hoy.
- `fn_banco_unir_gasto(p_mov uuid, p_con jsonb, p_motivo text) returns jsonb` — NUEVA, interna (revocada a los cuatro roles; no hace falta en la lista de «protecciones del banco», que solo mira las `fn_banco_*` que la API puede ejecutar). Toma `pg_advisory_xact_lock(820261001, hashtext('casar'))`, el movimiento `for update`, el recibo `for update` y `fn_puente_recibo_candados(N)`; si c3 no trae las funciones nuevas (`to_regprocedure`), MX008.
  - `une` (`'solo'` | `'toque'`): el movimiento tiene que seguir `casado/clasificado` (si no, MX008 «Ese cargo ya no está registrado como estaba: míralo otra vez.»). Con `'solo'` exige además mes abierto, sin conciliación confirmada y sin «no» vivo. Llama a `fn_puente_en_banco_unir`. Devuelve `fn_banco_resumen` más `unido: {recibo, asiento, numero, ya}`.
  - `separa` (motivo de 3 letras o más): suelta la fila viva (causa `dueno`), escribe el «no» con el motivo, replanea el gasto (dentro de `begin … exception → fn_puente_marcar_error`) y devuelve `separado: true` y `gasto: {estado, codigo, entro}` (lo que c3 contesta ahora). Si c3 lo contabilizó en esta misma transacción, añade las líneas de ese asiento en la cuenta del cargo a `propuesta.descartados` del movimiento, con `descartado_motivo` (el mecanismo de hoy de «Es otra compra»), para que «Llegó su recibo» no pregunte lo recién contestado.
  - `no` (motivo de 3 letras o más): escribe el «no» de un par que no está unido. `quita_no`: lo suelta.
- `fn_banco_descasar_interno` (16713): a la lista `v_sf` de recibos que ya toma y replanea se le suman los de `fn_puente_en_banco_de_asiento(c.asiento_id)` (con `to_regprocedure` + `execute`, antes de `fn_reversar_interno`). No escribe en la tabla.
- `fn_banco_clasificar`, `fn_banco_control` y `fn_banco_tickets_llegados` NO cambian. `fn_banco_version()` → 2026122301; huellas.

### 4.3 c17 — marca 2026122301 (todo INVOKER)

- `fn_bandeja_en_banco(p jsonb default '{}') returns jsonb` — NUEVA: la regla del apartado 3. `grant authenticated`.
- `fn_bandeja_unir(p_mov uuid, p_recibo bigint, p_op jsonb) returns jsonb` — NUEVA, del dueño, con el candado `820261121 'bandeja:' || mov`. `p_op`: `{une: true}` → puerta con `une: 'toque'`; `{separa: true, motivo}`; `{no: true, motivo}`; `{quita_no: true}`; `{corrige: 'registro', motivo}` → en una transacción, deshace el registro (`fn_bandeja_deshacer` si lo registró la Bandeja; si no, `fn_banco_descasar`) y lo registra con el gasto (`fn_bandeja_hacer(mov, 'gasto', {recibo})`, caso A); `{corrige: 'gasto'}` → solo si la diferencia es de obra o CO: como el dueño, `update recibos set proyecto_id, co` a lo que dice el registro, y une.
- `fn_bandeja_solo` (7936): pasada nueva ANTES de la del caso A, si `cfg.solo and cfg.solo_sin_foto` y no es `ya_esperaban`: por cada `unir` de `fn_bandeja_en_banco(alcance)`, `fn_banco_casar_con(mov, {recibo, une: 'solo'}, null)` dentro de `begin … exception`; comparte el reloj; junta `unidos: [{recibo, movimiento_id, fecha, monto, descripcion, texto}]` (no cuenta los `ya`). `unidos` sale en los dos `return`. `fn_bandeja_solo_programado`: guarda `unidos` (cuántos) en `solo_ultimo`.
- `fn_bandeja_recibos` (7814), paso final «lo que ya contestaste»: para cada cargo con `propuesta.motivo = 'llego_su_ticket'` cuyos `propuesta.tickets[].recibo` tienen TODOS un «no» vivo con ese cargo, `fn_banco_duplicado(mov, false, 'Ya dijiste que son dos compras: ' || motivo)` y no cuenta en `esperan`. Comprobado en el banco: tras separar un gasto completo, «Casar» marca el cargo `llego_su_ticket` con ese recibo, y esa llamada lo cierra (`descartados` = 1).
- `fn_bandeja_sin_foto` (3688): sus tres comprobaciones de «ya enlazado» miran también la tabla; `ya_fecha` y `unico` no cuentan pares con «no» vivo; cuando `por = 'ya_registrado'` añade `otro_registrado: {movimiento, fecha, igual, difs}`.
- `fn_bandeja_sin_foto_rec` (3914): texto y segundo botón de `ya_registrado` (apartado 5).
- `fn_bandeja_leer` (9099): `solos` suma las uniones vivas `origen = 'solo'` de 14 días y `recientes` las `'toque'` y los «no» vivos, con `union: {recibo, movimiento_id, fila, tiene_foto}` y sin `hecho_id`; `en_banco: {avisos}` solo en la lectura entera, una vez, dentro de su reloj. Los pares que la rutina va a unir no salen como aviso.
- `fn_bandeja_control` (9569): **25** cuenta los enlaces de las dos fuentes (ningún gasto con dos enlaces vivos ni con enlace vivo y asiento propio); **26** nuevo, cuadre «los gastos unidos a un cargo ya registrado siguen diciendo lo mismo» (sello, `igual`, movimiento todavía casado con ese asiento); **66** incluye los unidos por la tabla (cambió, se anuló o ya no existe). El 20 no cambia.
- `fn_bandeja_precondiciones` (714): exige c3 y c6 ≥ 2026122301. `fn_bandeja_version()`; comentarios «c17: …» en las funciones nuevas.
- C1: `fn_bandeja_falta_llano` (apartado 6), usada en `fn_bandeja_freno_llano` (1270) y `fn_bandeja_recomendar` (7056).

### 4.4 js/conta.js

- `bandejaSolo` (4617–4683): `unidos` cuenta como `registrados` para seguir el bucle y para marcar lo nuevo; hoy una pasada con solo uniones lo cortaría (4654–4657).
- `bnHechoItHTML` (5825): el renglón con `union` pinta «Separar» (unión) o «Quitar» (un «no») en vez de «Deshacer», y llama a `fn_bandeja_unir`.
- `bnFranjaHTML` (5950): bloque nuevo de avisos, encima de «Registrado solo»; pies de texto nuevos; el recuento «de Operaciones» deja de depender de la expresión regular sobre el texto (usa `union`).
- Tarjeta del cargo pendiente (`rec.elige`, 4954 y 5503): segundo botón de `ya_registrado`.
- Subir la versión del script donde se sube siempre.

### 4.5 Arreglo y consulta previa

- `docs/conta/arreglos/2026-12-23-gasto-ya-registrado.sql`: UN archivo. Primero comprueba las marcas (c3, c6 y c17 en la que deje la entrega de C-F43; MX000 si no). Crea la tabla, sus índices, RLS, permisos y guarda (todo `if not exists` / `create or replace`), las funciones de c3, c6 y c17 con md5 igual al de su capa, sube las tres marcas y resella huellas. Se puede pegar dos veces. No une nada por sí mismo: lo hace la rutina después. Tamaño estimado: c3 ≈ 62 KB (58 son `fn_puentes_verificar`), c6 ≈ 47 KB, c17 ≈ 185 KB; muy por debajo de 650 000 bytes. Sin lista final (la da la consulta previa).
- `docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql`: un solo `select`, para la base de ANTES (no usa nada nuevo): cada par con gasto, cargo, las dos fechas del cargo, y `veredicto` (`se_reconoce_solo` | el motivo del aviso) con lo que difiere. En producción debe listar 7 `se_reconoce_solo`.

## 5. Textos (español llano)

- Renglón en «Registrado solo»: «Gasto de {proveedor} que anotaste en Operaciones el {día} ({obra}): es el cargo del {día} que ya estaba registrado. No moví el libro; si subes su foto queda como comprobante.» Botón «Separar».
- Aviso al terminar la rutina: «Reconocí {n} gasto(s) de Operaciones cuyo cargo ya estaba registrado ({total}). El libro no cambió.»
- Pie: «Estos gastos ya estaban en el libro por su cargo del banco. Si alguno no es esa compra, «Separar»: el gasto vuelve a esperar y no lo uno solo otra vez.»
- Confirmar «Separar», gasto todavía sin foto: «El gasto vuelve a esperar su foto y no lo uno solo otra vez. El cargo sigue registrado. Escribe por qué.» Gasto ya con foto: «Ojo: este gasto ya tiene su foto. Si lo separas entra al libro AHORA como otra compra (el cargo sigue registrado: serían dos). Hazlo solo si de verdad son dos compras. Escribe por qué.» Después: «Separado: el gasto espera su foto.» / «Separado: el gasto entró al libro como otra compra.» (según `gasto.entro`).
- Aviso, iguales pero no solo: «El gasto de {proveedor} por {total} que anotaste en Operaciones el {día} ({obra}) parece el cargo del {día} que ya registraste. ¿Es este?» Botones «Sí, es este» · «Son dos compras». Coletillas: «(su mes ya está cerrado: unirlo no mueve el libro)», «(esa cuenta ya está conciliada: unirlo no mueve el libro)», «(el gasto tiene fecha posterior al cargo)».
- Aviso, otra obra: «… parece el cargo del {día} que ya registraste, pero el gasto dice {obra del gasto} y el registro dice {obra del registro}.» Botones «Vale lo del gasto: corrige el registro» · «Vale lo registrado: cambia el gasto» · «Son dos compras». Registro sin obra: «… y el registro no tiene obra.» Otra cuenta: «… el gasto es de «{cuenta del gasto}» y el registro fue a «{cuenta del registro}».» (sin el botón de cambiar el gasto). Obra y cuenta: las dos frases, solo «corrige el registro» y «Son dos compras». Cuenta que no lleva obra y coinciden: no hay aviso (es lo mismo).
- Confirmar «corrige el registro»: «Voy a deshacer el registro de ese cargo y a registrarlo otra vez con lo del gasto ({obra}, «{cuenta}»). Lo de antes queda anulado y escrito.» Confirmar «cambia el gasto»: «Voy a cambiar la obra del gasto en Operaciones a {obra}. El libro no se toca.»
- Confirmar «Son dos compras»: «No los uno, ni solo ni te lo pregunto otra vez. El gasto sigue esperando su foto. Escribe por qué.» Su renglón en «Lo que contestaste estos días»: «Dijiste que el gasto de {proveedor} del {día} y el cargo del {día} son dos compras.» Botón «Quitar».
- Tarjeta del cargo pendiente (`ya_registrado`): «El gasto de {proveedor} que anotaste en Operaciones el {día} ({obra}) cuadra con este cargo y con otro del {día} que ya registraste. ¿Cuál es su compra?» Botones «Es este cargo» · «Es el que ya registré» (si ese difiere, abre su aviso).
- Control 26 en rojo: «Un gasto unido a un cargo ya no dice lo mismo que su registro. Míralo abajo y sepáralo o corrígelo.»

## 6. C1 — que el aviso diga qué falta

El texto sale en dos sitios de c17: `fn_bandeja_freno_llano` (1270, cuando la puerta frena) y `fn_bandeja_recomendar` (7056, el aviso de la tarjeta); la pantalla lo pinta tal cual. El arreglo de C-F43 lleva copia de las dos (su constructor las regenera). Los mensajes de c3 no sirven tal cual: hablan del SQL Editor.

`fn_bandeja_falta_llano(p_codigo text, p_motivo text) returns text` (immutable): la frase «qué falta · dónde». En `recomendar` se llama con el código y el motivo de `puente_documentos` del primer recibo de `propuesta.tickets` que no sea `sin_foto`; en `freno_llano`, con el código que c6 escribe entre paréntesis tras cada recibo («el recibo N del F por T (codigo)») y sin motivo.

Texto: «Ya subiste el recibo de esta compra{ (el del D por T)}, pero todavía no entra al libro: {falta}. {dónde}. Cuando lo termines, este cargo se casa solo con él y con su obra.» (en el freno se añade lo de hoy: «si lo registro ahora…»).

| código (y variante por el arranque del motivo) | falta | dónde |
|---|---|---|
| `sin_obra` | le falta la obra | En Operaciones, en ese recibo, con 📌 |
| `obra` | su obra ya no existe | En Operaciones, con 📌 |
| `categoria` «Sin categoría» | no dice qué se compró | En Operaciones, con ✎ |
| `categoria` «La categoría … no tiene cuenta», `categoria_borrador`, `cuenta` | su tipo de compra todavía no tiene cuenta en el libro | No tiene pantalla: avisa a quien lleva el sistema |
| `sin_total`, `total_cero` | le falta el total | En Operaciones, con ✎ |
| `metodo_pago` «Sin forma de pago» | no dice con qué se pagó | No tiene pantalla todavía: avisa a quien lleva el sistema |
| `metodo_pago` «…y la lectura trajo» | no dice con qué se pagó, y trae los últimos 4 de una tarjeta que no está dada de alta | ídem |
| `metodo_pago` «La forma de pago … no está», `metodo_pago_borrador` | su forma de pago todavía no está reconocida | ídem |
| `tarjeta` «Pagado con tarjeta, pero» | le faltan los últimos 4 de la tarjeta | ídem |
| `tarjeta` «…no son 4 dígitos» | los últimos 4 de la tarjeta se leyeron mal | ídem |
| `tarjeta` «…no está dada de alta» / «…está inactiva» | la tarjeta terminada en N no está dada de alta / está de baja | ídem |
| `proveedor` (tres variantes) | no dice a qué proveedor se le debe / ese proveedor no está dado de alta / está de baja | ✎ en Operaciones / Contabilidad |
| `efectivo` | se pagó en efectivo y falta decir de qué caja | avisa a quien lleva el sistema |
| `reembolso` | es un reembolso y no dice a quién | ídem |
| `duplicado` | se parece a otro recibo que ya está: hay que decir si es el mismo | En Operaciones |
| `impuesto`, `devolucion`, `fecha_posterior_a_subida`, `fecha_antes_del_corte` | el impuesto no cuadra / dice devolución con total positivo / su fecha no puede ser | En Operaciones, con ✎ |
| `en_apertura` | puede estar ya en los saldos con que se abrió el libro | En Contabilidad |
| `en_banco_cambio` | cambió después de entrar por su cargo del banco | Aquí, en «Registrado solo» |
| `sin_foto` | no le falta nada: lo anotaste sin foto | (no se dice «le falta un dato»: lo lleva la tarjeta del gasto sin foto) |
| otro o nulo | le falta un dato | En Operaciones |

Se coordina con el retoque (a) de PENDIENTES (el aviso del gasto sin foto): toca el mismo `case` de 7056.

## 7. Lo que Operaciones sigue enseñando

El gasto unido sigue con `estado = 'sin_foto'`: el script principal de la app lo pinta «Falta foto» (su tabla de estados, línea 8674) y lo lista entre los pendientes (8574); subirle la foto lo pasa a `leido` (9339) y c3 lo deja como comprobante. Lo mismo pasa hoy con los 23 pares del caso A. Arreglarlo pide un parche pequeño en ese script compartido (un rótulo «Ya en el libro» para el gasto enlazado, con una lectura que el equipo pueda hacer): **fuera de esta entrega; solo se informa.** No hay nada que hacer sin tocarlo, salvo cambiar el `estado` del gasto desde Contabilidad, que descarto (cambia un dato de Operaciones a espaldas de su pantalla y habría que devolverlo al separar).

## 8. Orden de llegada y carreras (B7)

- Gasto primero, cargo registrado después en la Bandeja y diciendo lo mismo: lo une el registro (caso A, hoy). Cargo primero: la pasada siguiente de la rutina.
- Gasto anotado mientras corre la rutina: esa pasada no lo ve; la siguiente sí. La puerta lo comprueba todo otra vez con los candados.
- Cargo registrado a mano mientras se anota el gasto, o las dos rutinas a la vez (la tarea y la pantalla): todo pasa por el candado «casar» y la fila del recibo; el segundo encuentra el enlace y devuelve `ya` (no cuenta como unido) o MX008. Nunca dos enlaces.
- El mismo gasto con un cargo pendiente y otro registrado: ninguno de los dos casos actúa solo (`ya_registrado` allá, `cargo_pendiente` acá); una sola pregunta, en la tarjeta del pendiente.
- Deshacer el registro mientras se une: el que llega segundo ve el estado nuevo (la puerta niega unir a un cargo que ya no está casado; o el enlace muere con el asiento y el gasto se replanea).

## 9. Pruebas (rojas primero)

**c3** — 151: tabla, permisos (los cuatro roles, anon y service_role incluidos), RLS, guarda (sin marca, `update` de otra columna, `delete`, `truncate`). 152: unir → `no_aplica/en_banco`; foto y últimos 4 → no entra (una sola vez en el libro); borrar → MX003. 153: cambia total / obra / CO / categoría → `en_banco_cambio`; anulado. 154: asiento reversado sin soltar la fila → al replanear `pendiente/sin_foto`; el mismo asiento con enlace en `procedencia` y en la tabla cuenta UNA vez. 155: `fn_puente_en_banco_igual` (obra, CO, cuenta, partido, y la cuenta que no lleva obra: igual sin obra en la línea); `fn_puentes_verificar` ve un sello roto y un disparador quitado.
**c6** — 218: `{recibo, une}` une sin asiento nuevo ni reverso (cuenta de asientos igual antes y después); llaves nuevas sin `recibo` → rechazo; `{recibo}` solo sigue siendo «Llegó su recibo». 219: negativas (no casado, difiere, otro gasto ya unido, «no» vivo con `'solo'`, mes cerrado con `'solo'` y permitido con `'toque'`). 220: `separa` sin foto → `sin_foto`; con foto y últimos 4 → entra, `gasto.entro`, y «Casar» NO deja `llego_su_ticket`; `no` / `quita_no`. 221: `fn_banco_descasar` de un cargo unido → gasto replaneado a `sin_foto`, fila sin tocar; registrar otra vez y unir de nuevo.
**c17** — 138: la regla, par único e igual → `unir`; con la casilla apagada → aviso. 139: cada motivo (dos cargos, dos gastos, otra obra, otro CO, otra cuenta, partido, fecha, conciliada, cargo pendiente → sin aviso aquí). 140: cuenta que no lleva obra → se une. 141: `fn_bandeja_solo` con alcance une, devuelve `unidos`, no escribe `bandeja_hechos`, dos llamadas no duplican; la tarea programada. 142: `fn_bandeja_leer`: renglones con `union`, avisos solo en la lectura entera. 143: `fn_bandeja_unir`: separar, no, quitar el no, `corrige: 'registro'` y `corrige: 'gasto'`. 144: tras separar con foto, `fn_bandeja_recibos` cierra el «Llegó su recibo» con lo ya contestado. 145: controles 25, 26 y 66 en rojo con cada defecto y 20 en verde tras deshacer en Banco. 146: tarjeta `ya_registrado` con su segundo botón; el «no» quita el par de `ya_fecha`. 147: C1, una fila por código y variante, en el aviso y en el freno.
**Otras** — `pruebas/conta/c6-concurrencia.sh`, escena 8: dos sesiones unen el mismo gasto a dos cargos. `pruebas/conta/c17-volumen.sh`: la lectura entera y `fn_bandeja_solo` con la regla nueva dentro de su umbral de hoy. `pruebas/conta/pantalla.js` (fase 19) y `f19-capturar.js`: renglón con «Separar», los avisos, la confirmación con foto, el bucle con solo `unidos`. El arreglo: sobre una base como producción, dos veces, MX000 con marcas de antes, md5 contra las capas; la previa da 7.

## 10. Fuera a propósito

Tickets de otro total (`otro_total`) y gastos repartidos; unir un gasto a un cargo de varias líneas; cambiar la categoría del gasto desde la Bandeja; la pantalla de Operaciones; una pantalla para ver uniones de más de 14 días (siguen vigiladas por los controles y se separan deshaciendo el registro o por la función); tocar `fn_banco_control`, `fn_banco_clasificar` o `fn_puente_recibo_plan`.

## 11. Riesgos que quedan

1. Unión falsa: dos compras distintas del mismo monto, misma cuenta y obra, en la ventana, con un solo gasto y un solo cargo. Efecto: una compra de menos en el libro hasta «Separar». Es el mismo riesgo aceptado del caso A; se dice una vez y se deshace.
2. La fecha: se usa la comparación del caso A (fecha del gasto contra la del cargo en el banco). Un gasto fechado después del cargo por error no se une solo: pregunta.
3. Una fila cuyo asiento murió queda sin soltar: es inocua (toda lectura exige asiento vivo), pero la tabla no dice sola «soltada».
4. `fn_puentes_verificar` (58 KB) viaja en el arreglo solo por dos disparadores y una fila.
5. La lectura entera de la Bandeja ya subió de ~1.9 s a ~4.1 s con C-F43 (README); la regla nueva suma otra pasada: hay que medirla.
6. Las marcas encadenan con C-F43, C-F45 y los retoques: si alguno sube antes una marca, este arreglo exige la que quede.
7. Si cambiar el gasto desde la Bandeja no lo permite la policy de `recibos`, ese botón se cae y queda «corrige el registro».

## 12. Comprobado, leído y supuesto

**Corrido en el banco (hoy):** la tabla nueva nace abierta a `service_role`, `anon` y `authenticated`; unir por la tabla → `no_aplica/en_banco` sin tocar el plan; des-casar en Banco sin escribir la tabla → enlace inválido, y `sin_foto` solo tras replanear; registrar a mano en la Bandeja con el gasto ya anotado enlaza en el asiento; doble fuente del mismo asiento cuenta dos veces si no se excluye; separar un gasto completo → c3 lo contabiliza (dos líneas vivas), «Casar» marca `llego_su_ticket` y `fn_banco_duplicado(false, motivo)` lo cierra.
**Leído:** todo lo citado con número de línea de c3, c6, c17, conta.js y el script principal; los códigos y mensajes de c3; el README de la capa.
**Supuesto (lo confirma quien construye):** que `fn_banco_cambiar_por_ticket` reversa por `fn_banco_descasar_interno` (si no, lleva las mismas tres líneas); la llave exacta del recibo en `propuesta.tickets` de `ticket_en_bandeja`; que el freno de c6 escribe el código de c3 entre paréntesis tras cada recibo (vi el caso `sin_foto`); que el dueño puede cambiar la obra de un recibo por su policy (lo corrió la revisión, no yo); que tarjetas, formas de pago y categorías no tienen pantalla; el caso de la cuenta «prohibida» (leído en c6; mi sonda de ese caso la frenó otro control); tamaños del arreglo; los 7 pares de producción.

## 13. Los hallazgos de la revisión, uno a uno

**Libros.** L1 (separar con foto asienta otra vez y el texto decía lo contrario): ACEPTADO, corrido; texto nuevo, `gasto.entro` y el cierre de «Llegó su recibo». L2 (cuentas que no llevan obra): ACEPTADO, leído en c6 15550–15556; D6. L3 (la suelta dentro del bloque de excepción): ACEPTADO, leído en 16785–16791; resuelto quitando la escritura (D2), corrido. L4 (service_role): ACEPTADO, corrido. L5 (exclusión mal identificada; `ya_fecha`): ACEPTADO, leído; «no» por par. L6 (14 días y enlace sin hecho): ACEPTADO en parte; ya no hay hecho; quedan los 14 días (riesgo, apartado 10). L7 (qué fecha): RECHAZADO el cambio; se mantiene la del caso A para no tener dos reglas; riesgo 2. L8 (orden de motivos, un sitio por gasto): ACEPTADO. L9 (segundo hecho vivo, control 20, barrido, llaves sobre un cargo no casado): ACEPTADO; D4 lo disuelve y la puerta contesta en llano.
**Uso.** U1 = L2. U2 («corrige el gasto en Operaciones» no tiene pantalla): ACEPTADO, leído en el script principal lo de la foto; botón «cambia el gasto» y ninguna frase que mande a Operaciones a corregir la obra. U3 (rojo falso del control 20): ACEPTADO; D4. U4 («Es otra compra» invisible y para siempre): ACEPTADO; confirmación, motivo, renglón y «Quitar». U5 (las pruebas no aíslan su par): ACEPTADO; alcance `recibos`/`movimientos`. U6 (cuándo se calcula; el bucle): ACEPTADO, leído en conta.js 4654–4657. U7 (tabla de C1 incompleta): ACEPTADO, releídos los mensajes de c3. U8 (textos que faltaban; c9): ACEPTADO. U9 (tamaño y entrega): ACEPTADO: sin lista final, sin `otro_total`, una sola definición de «igual»; `fn_banco_clasificar` y `fn_banco_control` no viajan.
