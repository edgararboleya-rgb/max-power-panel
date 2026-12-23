# C-F45 · «Es mío, no de la empresa» en un depósito — diseño FINAL (segunda pasada)

Commit de referencia: `f9f287b` (rama `claude/quickbooks-accounting-app-u6ha83`, HEAD al cerrar este documento). Empecé sobre `c814392`; mientras trabajaba entró `f9f287b` (la revisión de C-F43: cambia `fn_bandeja_validar`, `fn_bandeja_hacer` y lo del gasto sin foto, y sube las pruebas de c17 a 137). Rehíce el prototipo y todas las corridas sobre `f9f287b`. Todo número de línea, marca y número de prueba de este documento es de `f9f287b`, leído con `git archive f9f287b` (no del árbol de trabajo). No toqué el repositorio.

Este documento no lleva ningún dato real del dueño (ni ids, ni fechas, ni montos, ni nombres). Los dos depósitos de producción son «A» y «B».

Marcas en `f9f287b`: c3 `2026122001`, c6 `2026122001`, c17 `2026122001`. Pruebas: c17 137 filas (la 81 corre la última); c6 hasta la 217 (la siguiente libre, 218); c3 hasta la 150 (la siguiente libre, 151). Este cambio solo toca c17 y la pantalla: no usa números de c6 ni de c3.

## 1. Qué se construye, en corto

1. **Sin acción ni cuenta nuevas.** Sigue siendo la acción `personal` contra `3200`. En un depósito lleva un dato nuevo, `datos.tipo`: `"mio"` (dinero o un ingreso personal del dueño que cayó en la cuenta de la empresa) o `"devolucion"` (le devuelven un cargo personal). Sin `tipo` es la devolución, letra por letra como hoy (pantalla vieja, IA sin desplegar y pruebas de antes no cambian).
2. **La opción, a primer nivel y con sus palabras.** Grupo nuevo de depósitos «Es mío», justo después de «Cobro de obra», con dos filas: «Es mío, no de la empresa (dinero mío que cayó aquí)» y «La devolución de algo mío (un cargo personal)» (esta se MUEVE desde «Otros ingresos»). «Dinero mío que le presto a la empresa» y «Dinero mío que aporto a la empresa» se QUEDAN en «Préstamo o aporte». Ninguna se funde: son cuatro cosas distintas en el libro. Cada una lleva una línea (`pista`) que dice en qué se diferencia.
3. **La primera vez, su línea escrita y un «Así es».** Al elegirla sale la caja «¿De qué es ese dinero tuyo?». Si el banco solo SUPONE un pago a cuenta (motivo `deposito_parcial`, sin nombrar factura) y no hay nada por cobrar que case justo, entra en UNA llamada con esa línea (hoy pide dos pasos). 
4. **El siguiente, de memoria y con un toque.** La memoria de la Bandeja (`bandeja_memoria`, clave `Z<:NOMBRE`) lo propone como «mío»; «Así es» lo registra sin escribir nada y en el libro queda una línea que dice que es una regla suya. Nunca entra solo. Gana a la suposición `deposito_parcial` del banco sin esconderla.
5. **Lo exacto frena siempre.** Función nueva `fn_bandeja_deposito_exacto`: si hay un cobro anotado sin su depósito, una factura que tiene por cobrar justo ese monto (fechada hasta 3 días después del depósito), varias que lo suman, un pagador dado de alta para un cliente, una memoria de cobro de ese remitente, o un remitente que se llama como un cliente con facturas por cobrar, NO hay un toque: la recomendación se vuelve un aviso y registrar pide el porqué escrito DESPUÉS de leer el freno.
6. **«Dímelo» sin punto muerto, sin desplegar nada.** Función nueva `fn_bandeja_frase_mia` (reconoce «es mío / es personal / no es de la empresa», con faltas). Si la IA no dejó nada listo y la frase lo dice claro, la tarjeta vuelve LISTA con «Es tuyo, no de la empresa…» y un «Así es». Si la IA iba a dejarlo como ingreso del negocio o como aporte y la frase dice que es suyo, NO queda listo: sale una pregunta con botones. En todo punto muerto de un depósito de banco hay botones de respuesta («Es mío, no de la empresa» siempre).
7. **La IA propone y nunca registra**: nada de esto contabiliza sin su «Así es».
8. **Desplegar el asistente es opcional** (necesita el sí expreso del dueño). La base ya entiende lo que el asistente desplegado mandaría (`tipo` y `respuestas`).
9. **Capas que no se tocan:** c3, c6, c8; ni `fn_bandeja_grupo`, `fn_bandeja_solo`, `fn_bandeja_leer`, `fn_bandeja_deshacer`, `fn_bandeja_anotar`, `fn_bandeja_control`. Ninguna función nueva es SECURITY DEFINER. No hay tabla, columna ni índice nuevos.
10. **Marca nueva de c17: `2026122301`** (una sola para el lote si se construye con C-F44).

Dónde vive la regla (P3): en la memoria de la Bandeja. `banco_pagadores` dice «este remitente paga por el cliente X» (lo contrario: hace que c6 proponga un cobro). `banco_cuentas_personales` y el motivo `aporte_edgar` dicen «este dinero lo mandó el propio dueño desde una cuenta suya» (la Bandeja lo recomienda como aporte y frena lo demás): es para lo que él manda, no para lo que un tercero le paga a él. Meterlo en c6 pediría tocar la puerta del banco, sus partes y su marca, sin ganar nada.

Entrada y salida de lo mismo (P5): lo que SALE por algo personal ya es la opción de primer nivel de un cargo, «Es mío, no de la empresa (retiro del accionista)» (fila 401, `3200` al debe, sin cambios); lo que ENTRA es la opción nueva (`3200` al haber). La misma cuenta, las mismas palabras y textos espejo: «…que salen como retiro tuyo (no es un gasto del negocio)» / «…que entran y bajan lo que llevas retirado (no es una venta ni un ingreso del negocio)».

## 2. Lo que pasa hoy (medido en mi base de pruebas, capas de `f9f287b`)

- `personal` en un depósito ya va a `3200` por el haber, pero en la lista es la fila 604 «La devolución de algo mío (un cargo personal)», escondida en «Otros ingresos», y `fn_bandeja_validar` contesta siempre «Es la devolución de algo tuyo…»: ese texto queda en `bandeja_hechos`, en «Lo que contestaste estos días», en lo deshecho y en la recomendación.
- Con el motivo `deposito_parcial` del banco, registrar `personal` pide dos pasos (freno, y después porqué con la huella), aunque el freno sea solo una suposición.
- Las instrucciones del asistente dicen que `personal` en dinero que entró es SOLO una devolución; lo demás que no es de un cliente lo manda a `otro_ingreso` (4900) o pregunta. Su pregunta acaba en «No lo pude dejar listo», sin nada que tocar.
- Huecos que reproduje (son los de la revisión): una factura por el monto exacto fechada 1 a 3 días DESPUÉS del depósito, o tres o cuatro facturas que lo suman, salen como freno «flojo» (suposición), y una memoria personal las habría tapado; `fn_bandeja_recordar(…,'personal')` pisaba sin decirlo una memoria de cobro del mismo remitente.

## 3. Los hallazgos de las dos revisiones, uno por uno

Cada uno lo comprobé en el código o corriéndolo antes de aceptarlo.

| # | Hallazgo | Veredicto | Cómo lo comprobé | Qué hace el diseño |
|---|---|---|---|---|
| L1 | Una factura exacta fechada después, o 3 o 4 que suman, pasan por freno flojo | ACEPTADO | Reproducido (dos sondas: `flojo: true`, y con motivo entra dejando la factura abierta) | `fn_bandeja_deposito_exacto` en recomendar, en registrar y, por `exacto`, en aprobar |
| L2 | El reconocedor del primer diseño daba «sí» a frases que no lo son; y pisaba a la IA | ACEPTADO | Leída la medida de la revisión (12 «sí» falsos del reconocedor de d1 en su corpus) y reproducido con frases sueltas | Reconocedor estricto (0 «sí» falsos en los dos corpus, 145 frases); solo convierte un punto muerto de la IA; a la IA nunca se la pisa hacia un registro, solo hacia una pregunta |
| L3 | Choque de claves; una regla de cobro pisada en silencio; remitente con nombre de cliente | ACEPTADO | Reproducido (la memoria de cobro quedaba cambiada a personal) | `personal` en un depósito no pisa una memoria de cobro o anticipo (y lo dice en la nota); esa memoria y el nombre de cliente fuerzan el camino estricto; «mío» solo se recuerda de un Zelle con nombre |
| L4 | `de_que` tomado de cualquier motivo | ACEPTADO | Leído en d1 | `de_que` se quita: de memoria, la línea del libro la escribe la capa («regla suya…») |
| U1 | `fn_bandeja_aprobar` precargaba la frase en un freno serio | CONFIRMADO | Leído (c17, bloque `sugerido` de aprobar) y corrido | Con algo exacto devuelve `ejemplo` (caja vacía), no `sugerido` |
| U2 | Una frase personal acababa como otro ingreso (4900) | ACEPTADO | Corrido | Regla de choque: no queda lista; pregunta con botones |
| U3 | «Es mío» frente a «se lo presto»; nombres largos; el grupo no se puede tocar | ACEPTADO | Leído (`bnCatOpciones`: el grupo es un `optgroup`) | La opción que se toca lleva sus palabras; `pista` de una línea en las cuatro; botones con «Se lo presto a la empresa» |
| U4 | Sobraban `fn_bandeja_respuestas_cat` y `fn_bandeja_contestar` | ACEPTADO | Leído | Los botones son atajos a «Más opciones»: registran por `fn_bandeja_hacer`, fuente «mas». Ninguna función de registro nueva |
| U5 | La devolución no debe pasar de una escritura a dos | ACEPTADO | Corrido (la devolución responde igual que hoy) | La fila de la devolución conserva su flujo: sin caja de entrada |
| U6 | La línea recordada envejece | SIN OBJETO | — | Ya no hay `de_que` |
| U7 | Los botones dependían de cómo lo escribe | ACEPTADO EN PARTE | Corrido | «Es mío, no de la empresa» sale SIEMPRE en un punto muerto de un depósito de banco; los otros dos, cuando él o la IA hablan de suyo o de la empresa; con despliegue, los que diga la IA |

## 4. La base: `docs/conta/c17-bandeja.sql`

### 4.1 El catálogo, `fn_bandeja_cat()` (línea 1844)

Se quita la fila 604 y se añaden dos; 702 y 703 ganan su `pista`. Texto exacto en el anexo B. Queda así:

```
(550, 'mio', 'Es mío', 'ingreso', 'mio', 'Es mío, no de la empresa (dinero mío que cayó aquí)', 'personal', '3200',
   '{"tipo": "mio", "pista": "Dinero tuyo (un ingreso tuyo, un pago que era para ti) que entró a esta cuenta. Baja lo que llevas retirado. No es una venta ni un ingreso del negocio, y la empresa no te lo queda debiendo."}'),
(551, 'mio', 'Es mío', 'ingreso', 'devolucion_mia', 'La devolución de algo mío (un cargo personal)', 'personal', '3200',
   '{"tipo": "devolucion", "devolucion": true, "pista": "Un cargo personal que pagaste desde la empresa y te devolvieron. Baja lo que llevas retirado."}'),
(702 …) extra = '{"tipo": "prestamo_accionista", "pista": "Lo pones tú para que la empresa lo use, y la empresa te lo queda debiendo."}'
(703 …) extra = '{"tipo": "aportacion", "pista": "Lo pones tú como capital de la empresa: la empresa no te lo queda debiendo."}'
```

La clave del grupo es `mio` (nueva; no `personal`, que es el grupo de los cargos): el valor de la lista de la pantalla es `mio/mio` y `mio/devolucion_mia`. `fn_bandeja_categorias()` no cambia: ya funde `extra` en cada fila, así que `tipo` y `pista` llegan a la pantalla (corrido). El contexto del asistente (`fn_bandeja_dimelo_contexto`) enseña las dos filas con su `tipo` y sin la `pista` (corrido).

### 4.2 Dos funciones nuevas (texto entero en el anexo A)

- `public.fn_bandeja_deposito_exacto(p_movimiento uuid, p_facturas jsonb default null) returns text` — plpgsql, `stable`, INVOKER, `search_path = public, pg_temp`; ejecutable por `authenticated` (no por `anon` ni `service_role`). Solo lee. Devuelve `null` o una frase llana, mirando en este orden: (1) un cobro vigente sin su depósito, de esa cuenta y ese monto, de 30 días antes a 3 después; (2) UNA factura cuyo saldo, su retención o los dos son justo el monto, fechada hasta 3 días después; (3) varias que lo suman (`fn_bandeja_cobro_de` con esos 3 días); (4) `propuesta.pagador` del banco, o una memoria activa de cobro o anticipo en la clave del remitente; (5) el remitente (clase `zelle_de` o `deposito`) comparte con un cliente con facturas por cobrar dos palabras de 3 letras o más, o una de 5 o más cuando el nombre más corto tiene una sola. `p_facturas`: las de `fn_bandeja_facturas()` si ya se tienen (la recomendación las pasa).
- `public.fn_bandeja_frase_mia(p_frase text) returns text` — SQL, `immutable`, sin permisos para ningún rol de la API (como `fn_bandeja_sin_datos`). Devuelve `'si'` (lo dice claro), `'duda'` (habla de lo suyo pero con un «no», una pregunta, la empresa, un préstamo, un cliente, una devolución…) o `null`.

Las dos llevan su `comment on function … is 'c17: …'` (anexo A): sin él, la guarda de la capa las da por ajenas y la prueba 1 sale en rojo (me pasó en el prototipo). Dónde ponerlas: `fn_bandeja_deposito_exacto` después de `fn_bandeja_cobro_de` (línea 2230); `fn_bandeja_frase_mia` junto a `fn_bandeja_sin_datos` (línea 8360).

### 4.3 Seis funciones que cambian (el diff exacto, corrido, está en el anexo B)

**`fn_bandeja_validar` (4299), rama `personal`.** Un cargo, igual. Un depósito: `tipo` desconocido → falta; `tipo = 'mio'` en una cuenta que no es de banco (`10xx`) → falta; `tipo = 'mio'` → `datos = {cuenta: '3200', tipo: 'mio'}` y su texto; sin `tipo` o `'devolucion'` → el texto de hoy (y `tipo` en los datos solo si vino).

**`fn_bandeja_recordar` (4856), rama `personal`.** En un depósito: no recuerda (devuelve `null`) si la clave ya tiene una memoria activa de cobro o anticipo; no recuerda «mío» si la clase no es `zelle_de`. Guarda `datos = {tipo}` y, para «mío», el texto «NOMBRE → lo que te manda es tuyo, no de la empresa».

**`fn_bandeja_hacer` (5883).**
- `v_mio` := `personal` + depósito + `tipo = 'mio'` + movimiento pendiente. `v_regla` := la línea de la regla, solo si la fuente es `recomendacion`, `dimelo` o `mas` y hay una memoria activa «mío» de clase `zelle_de` en esa clave.
- Antes de mirar el freno: si es «mío», esta capa no tiene freno propio y c6 no dice nada o solo supone (`deposito_parcial` genérico), llama a `fn_bandeja_deposito_exacto`; si devuelve algo, eso pasa a ser un FRENO PROPIO («Ojo: …»), con su huella.
- En el freno: `v_flojo` (c6 solo supone) deja de serlo si hay algo exacto, también para la devolución, el aporte y el otro ingreso. Si es «mío», el freno es flojo y hay línea (la escrita o la de la regla): vuelve a casar el movimiento (`fn_banco_casar`), relee, y si sigue siendo solo una suposición y nada casa justo, lo registra en esa misma llamada con esa línea como motivo. Todo lo demás, como hoy: porqué escrito + huella del freno leído.
- La devolución no dice nada nuevo; el texto «Ojo: …» sustituye al de «Hay facturas por cobrar mayores…» SOLO cuando había freno flojo y hay algo exacto. Los demás textos de freno salen de `fn_bandeja_freno_llano` como hoy (la prueba 115 lo vigila: se me puso roja con una condición más ancha).
- Sin freno: «mío» con memoria entra con la línea de la regla; sin memoria y sin línea pide «Escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro).».
- La respuesta gana `exacto: true` (hay algo exacto, de esta capa o nombrado por c6) y `flojo` solo sale cuando de verdad es flojo.
- Después de registrar: si no se pudo recordar, la nota lo dice (memoria de cobro que no se pisa; o «mío» de un depósito sin nombre de persona).

**`fn_bandeja_recomendar` (6930), rama de la memoria.** `mem.accion = 'personal'`: si `fn_bandeja_deposito_exacto` devuelve algo → `{fuente: 'memoria', aviso}` (no propone). Si no → `personal` con `datos.tipo` = el de la memoria; una memoria de antes sin `tipo` se lee como «mío» si su clase es `zelle_de` y como devolución si no. Para «mío» añade al porqué «En el libro queda escrito que es una regla tuya.» y, con `deposito_parcial`, «Si esta vez fuera el pago de un cliente, está en «Más opciones».». `pide_motivo` no se pide para «mío» de memoria de un `zelle_de`.

**`fn_bandeja_dimelo_guardar` (8681).** `v_mia := fn_bandeja_frase_mia(frase)`. Ensaya `fn_bandeja_validar(mov, 'personal', {"tipo":"mio"})` (bajo `fn_contador_suplantar`, como las demás validaciones) solo cuando hace falta; `vm` vale si «mío» es válido para ese movimiento (un depósito en una cuenta de banco). Reglas, en este orden:
1. **Choque**: la IA dijo `otro_ingreso` y la frase habla de lo suyo (`si` o `duda`), o dijo `aporte` y la frase es `si` → `sin_propuesta`, con el texto de la base y tres respuestas.
2. **Cuál**: la IA dijo `personal` sin `tipo`, la frase no es `si` y no habla de una devolución (`devol|devuel|reembols|regres|refund|cancel`) → `sin_propuesta` con dos respuestas («Es mío…» y «Es la devolución…»).
3. **Lista desde la base**: la IA no dio acción y la frase es `si` → `pendiente`, `personal`, `datos` y `texto` de `vm`, sin porqué de la IA; `uso.de_la_base = true`.
4. La IA dijo `personal`: `tipo` = el que mande (`mio` o `devolucion`); si no manda, `mio` cuando la frase es `si`; si no, sin `tipo` (devolución, como hoy).
5. **Respuestas** de toda fila `sin_propuesta` con `vm` válido: si la IA mandó `respuestas` (solo con despliegue) y no hay choque, justo esas, en su orden, de la lista cerrada `mio, devolucion_mia, mio_prestado, mio_aportado, otro_ingreso`; si no, «Es mío, no de la empresa» siempre, y además «Se lo presto a la empresa» y «Es de la empresa (otro ingreso del negocio)» cuando la frase habla de lo suyo, hay choque, o la pregunta de la IA habla de tuyo, personal, propio, empresa o negocio.
Las respuestas se guardan en la fila (`bandeja_dimelo.datos = {"respuestas": [{"k": "mio/mio", "nombre": "…"}, …]}`; la restricción de la tabla lo permite en `sin_propuesta`) y se devuelven en `respuestas`. `fn_bandeja_leer` no cambia: ya devuelve `datos` de una fila `sin_propuesta` (corrido: la tarjeta trae `dimelo.datos.respuestas`). Un cargo, o un abono en una tarjeta: como hoy, sin respuestas.

**`fn_bandeja_aprobar` (8847).** Una condición más para precargar la frase (`sugerido`): `and not coalesce((r->>'exacto')::boolean, false)`.

### 4.4 Lo demás de la capa

- `fn_bandeja_version()` → `2026122301`. Cabecera de `c17-bandeja.sql`: un párrafo «23-dic-2026 (C-F45, marca 2026122301)».
- `create or replace` conserva permisos y comentarios de las seis funciones que cambian; el archivo de la capa ya los repite debajo de cada una: no hay que añadir nada, salvo los de las dos nuevas.

## 5. La pantalla: `js/conta.js`

| # | Función (línea en `f9f287b`) | Cambio |
|---|---|---|
| S1 | `bnCatDe` (5012) | En la cadena de la línea 5017, para `personal`: `(s.tipo \|\| "devolucion") === (d.tipo \|\| "devolucion")` en vez de `true`. Así una propuesta «mío» deja elegida `mio/mio` y una devolución `mio/devolucion_mia`; el cargo (fila 401, sin `tipo`) sigue casando |
| S2 | `bnCamposHTML` (5024) | Si la fila trae `s.pista`: `<p class="ct-nota ct-bn-pista" data-bn-pista>` con ella, delante de lo que pida. Para `personal` con `s.tipo === "mio"` en un depósito (`m && num(m.monto) > 0`): la caja OBLIGATORIA `<textarea name="bn_motivo" rows="2" maxlength="300" required data-falta="Escríbelo en unas palabras: queda escrito en el libro." placeholder="Por ejemplo: la renta de una propiedad mía">` con la etiqueta T3. La devolución: solo su pista (sin caja de entrada, como hoy). `aporte` y `otro_ingreso`: su caja de hoy, con la pista delante |
| S3 | `bnEtiquetaMotivo` (4737) | Segundo argumento `tipo`: `a === "personal" && tipo === "mio"` → T3 |
| S4 | `bnDatosCat` (5066) | `else if (a === "personal") { if (m && num(m.monto) > 0 && s.tipo) d.tipo = s.tipo; }` |
| S5 | `bnRecordarHTML` (4754) y `wireBnCat` (5552) | `wireBnCat` pasa `datos: { cuenta: s.cuenta, tipo: s.tipo }`. `bnRecordarHTML` devuelve `""` si `p.accion === "personal" && (p.datos \|\| {}).tipo === "mio" && t.clase !== "zelle_de"` (la base tampoco lo recuerda) |
| S6 | `bnPropHTML` (4931, la rama «No lo pude dejar listo») | `rs` = `d.respuestas` o `d.datos.respuestas` (lo primero llega de la llamada; lo segundo de `fn_bandeja_leer`), filtradas por `bnSub(x.k)` (que la fila exista en la lista de esa base). Si hay: debajo del texto de hoy, `<p class="ct-nota ct-bn-resp-h">` con T6 y `<div class="ct-acciones ct-bn-resp" data-bn-resp>` con un `<button type="button" class="accion secundaria" data-bn-resp-k="K">NOMBRE</button>` por respuesta (apagados sin el código del teléfono, como los demás) |
| S7 | `wireBnProp` (5472) y `bnResponder` (nueva) | `wireBnProp` engancha los botones ANTES de su `return` temprano (hoy sale si no hay caja pendiente). `bnResponder(card, m, d, k)`: abre «Más opciones» (`mas.open = true`, `S.bn.mas.add`, `bnLlenarCat`), pone `sel.value = k` (si no queda puesto, no hace nada), lanza `change`, y si hay `[name="bn_motivo"]` vacío lo rellena con su frase (`d.frase`, o la de `S.bn.frases`, hasta 300 letras); foco en «Así es» (`[data-bn-cat-asi]`). El registro va por el `submit` de siempre: `fn_bandeja_hacer`, fuente `mas` |
| S8 | `bnRespuestaHTML` (4838) | Para `personal` con `datos.tipo === "mio"`: debajo del texto, la pista de `bnSub("mio/mio")` si existe |

Nada más cambia en la pantalla. `bnNoHecho` ya hace lo que hace falta con el freno (enseña el «Ojo…», guarda la huella, abre la caja del porqué y, con `ejemplo`, la deja vacía con la frase en gris). `BN_EN_GRUPO` no cambia: los grupos son solo de cargos.

### Los textos (todos)

| # | Dónde | Texto |
|---|---|---|
| T1 | Lista, grupo | Es mío |
| T2 | Lista, opción | Es mío, no de la empresa (dinero mío que cayó aquí) |
| T3 | Etiqueta de la caja | ¿De qué es ese dinero tuyo? (queda escrito en el libro) |
| T4 | Pista de «mío» | Dinero tuyo (un ingreso tuyo, un pago que era para ti) que entró a esta cuenta. Baja lo que llevas retirado. No es una venta ni un ingreso del negocio, y la empresa no te lo queda debiendo. |
| T5 | Pistas de las otras tres | Devolución: «Un cargo personal que pagaste desde la empresa y te devolvieron. Baja lo que llevas retirado.» · Préstamo: «Lo pones tú para que la empresa lo use, y la empresa te lo queda debiendo.» · Aportación: «Lo pones tú como capital de la empresa: la empresa no te lo queda debiendo.» |
| T6 | Encima de los botones | Si es una de estas, tócala y confírmala: |
| T7 | Botones (los manda la base) | Es mío, no de la empresa · Es la devolución de algo mío · Se lo presto a la empresa · Lo aporto a la empresa · Es de la empresa (otro ingreso del negocio) |
| T8 | Lo que se va a registrar, lo registrado, «Lo que contestaste estos días», lo deshecho | Es tuyo, no de la empresa: $X que entran y bajan lo que llevas retirado (no es una venta ni un ingreso del negocio). |
| T9 | «Lo que recuerdo» | NOMBRE → lo que te manda es tuyo, no de la empresa |
| T10 | Porqué de la recomendación de memoria | (el de hoy: «Ya me lo dijiste antes: …») + « En el libro queda escrito que es una regla tuya.» + (con `deposito_parcial`) « Si esta vez fuera el pago de un cliente, está en «Más opciones».» |
| T11 | Línea del libro, de memoria | Dinero personal del dueño que entró a la cuenta de la empresa (NOMBRE): regla suya en la Bandeja, confirmada con un toque |
| T12 | Aviso en vez de recomendación | Lo de NOMBRE me dijiste que es tuyo, pero esta vez EXACTO. No adivino: si es el pago de un cliente, elige «El pago de una factura»; si es tuyo, elige «Es mío, no de la empresa» y escribe por qué. Las dos están en «Más opciones». |
| T13 | Freno al registrar «mío» con algo exacto | Ojo: EXACTO. Si este depósito es el pago de un cliente, regístralo como su cobro (está en «Más opciones»). Si de verdad es tuyo, escribe por qué. |
| T14 | Freno de devolución, aporte u otro ingreso con algo exacto | Ojo: EXACTO. Si este depósito es el pago de un cliente, regístralo como su cobro. Si de verdad es otra cosa, escribe por qué. |
| T15 | EXACTO (una de) | hay un cobro anotado el DÍA por $X que todavía no tiene su depósito · la factura #N de OBRA tiene por cobrar justo este monto · las facturas #N, #N suman justo este depósito · hay varias combinaciones de facturas por cobrar que suman justo este depósito · me dijiste que quien lo manda paga por un cliente · lo que recuerdo de NOMBRE es otra cosa (TEXTO) · quien lo manda se llama como tu cliente CLIENTE, que tiene facturas por cobrar |
| T16 | Falta la línea (sin freno) | Escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro). |
| T17 | Validar: tipo desconocido | Dime si es dinero tuyo que cayó en esta cuenta o la devolución de algo tuyo: las dos están en «Más opciones». |
| T18 | Validar: «mío» en un abono de tarjeta | Eso es para dinero que entra a una cuenta de banco. Si te devolvieron un cargo personal, elige «La devolución de algo mío». |
| T19 | «Dímelo», choque con otro ingreso | Escribiste que es tuyo, y la IA lo iba a dejar como un ingreso del negocio. No lo dejo listo así: elige tú cuál es. |
| T20 | «Dímelo», choque con aporte | Escribiste que es tuyo, y la IA entendió que se lo dejas a la empresa (un préstamo tuyo o un aporte). No es lo mismo: elige tú cuál es. |
| T21 | «Dímelo», personal sin saber cuál | Entendí que es tuyo. Falta saber si es dinero tuyo que cayó en esta cuenta o la devolución de un cargo personal: elige cuál. |
| T22 | Nota al registrar, memoria de cobro que no se pisa | no cambié lo que recuerdo de NOMBRE (TEXTO): si ya no es así, quítalo en «Lo que recuerdo» y contéstalo otra vez |
| T23 | Nota al registrar «mío» que no viene de una persona por Zelle | no lo dejo recordado: como tuyo solo recuerdo lo que te manda una persona por Zelle, y lo siguiente que llegue así puede ser otra cosa |

T19 a T21 se leen bien con la pantalla nueva (debajo salen los botones) y con la vieja (se elige en «Más opciones»).

## 6. El asistente: `supabase/functions/contador/index.ts` (OPCIONAL: necesita el sí expreso del dueño)

Sin desplegar funciona todo lo anterior. Un despliegue añadiría solo esto: el asistente contesta `personal` con `tipo` aunque la frase no diga «mío» ni «personal», deja de proponer «otro ingreso» o «aporte» para dinero personal, y cuando pregunta manda las respuestas justas para los botones. Cambios (en `INSTRUCCIONES_DIMELO`, línea 391, y `DIMELO_SCHEMA`, línea 426; `prompt_version` cambia solo, es el sha256 de las instrucciones):

- `personal`: «…En dinero que entró, dos casos, y se dice cuál en «tipo»: tipo = «mio» si es dinero o un ingreso personal de Edgar que cayó en la cuenta de la empresa (la renta de una propiedad suya, un pago que era para él); tipo = «devolucion» si le devuelven un cargo personal. Ninguno es una venta ni un ingreso del negocio, y no es un aporte: la empresa no se lo queda debiendo.»
- `aporte`, añadir: «Solo si Edgar dice que ese dinero lo PONE él para la empresa. Si dice que el dinero es suyo y cayó aquí, es personal con tipo «mio».»
- `otro_ingreso`, añadir: «Nunca para dinero que Edgar dice que es suyo o personal.»
- `falta`, añadir: «Si la duda es entre respuestas que la app ya conoce, ponlas además en «respuestas», solo de esta lista: «mio», «devolucion_mia», «mio_prestado», «mio_aportado», «otro_ingreso». La app se las enseña a Edgar como botones.»
- Regla 3: «…y «personal» solo si el dinero es de Edgar (tipo «mio») o es la devolución de algo suyo (tipo «devolucion»).»
- Esquema: la descripción de `tipo` pasa a «aporte: prestamo_accionista o aportacion. personal en dinero que entró: mio o devolucion. Si no, null.»; propiedad nueva `respuestas: { type: ["array", "null"], items: { type: "string", enum: ["mio", "devolucion_mia", "mio_prestado", "mio_aportado", "otro_ingreso"] } }`, añadida a `required` (el esquema es estricto).

La función ya pasa a la base todo lo que la IA contesta sin nulos (`p_respuesta: sinNulos(r.propuesta)`, línea 1042) y devuelve a la pantalla todo lo que la base contesta (`...g`, línea 1056): por eso `respuestas` llega a la tarjeta sin desplegar nada.

## 7. Pruebas

### 7.1 Las de hoy que cambian A PROPÓSITO (corrido: con el prototipo entero, 135 de 137 en verde; las dos rojas son estas)

- **c17, prueba 5** (línea 1260): la lista de grupos pasa a «Costo de obra, Gastos generales, Otros gastos, Personal, Cobro de obra, Es mío, Otros ingresos, Préstamo o aporte, Entre tus cuentas».
- **c17, prueba 25** (línea 2121): «categorías: 8» pasa a «categorías: 9».
- **c17, prueba 1**: la marca esperada, `2026122301`.
- **c17, prueba 81**: su título («después de la 82 a la 150») y sigue corriendo la última.
- `pruebas/conta/pantalla.js` línea 5125: los grupos de un depósito pasan a `['Cobro de obra', 'Es mío', 'Otros ingresos', 'Préstamo o aporte', 'Entre tus cuentas']`.
- `pruebas/conta/pantalla-f19.json`: el catálogo capturado (la fila `devolucion_mia` está en dos sitios) y la marca (372 veces `"version": 2026122001`): regenerar con `f19-capturar.js`, no a mano.
- `pruebas/conta/README.md`, fila 37 (c17-pruebas: de 137 a 150 filas) y su párrafo.

Sin el catálogo nuevo, el resto del prototipo deja las 137 en verde (corrido): las pruebas 6 (`personal` sin `tipo` en un depósito sigue siendo la devolución; su título dice «es solo la devolución» y conviene retocarlo), 9, 24, 69, 75 y 82 (`sugerido`), 61 (la fila `devolucion_mia`, que se busca por acción y clave, no por grupo) y 115 (C-F36: el texto del freno de c6, que el «Ojo…» no pisa) no cambian de resultado.

### 7.2 Las nuevas de c17, rojo primero (138 a 150; si C-F44 se construye antes en el mismo lote, siguen a las suyas)

Con la c17 de `f9f287b` todas fallan (no existe `tipo`, ni las dos funciones). Usan el andamio de la suite (`pg_temp.b17_*`) y nombres de prueba con el prefijo ZZ, como los que ya hay.

- **138. El catálogo y validar.** Grupo «Es mío» tras «Cobro de obra» con `mio` y `devolucion_mia`, con `tipo` y `pista`; «Otros ingresos» ya no tiene `devolucion_mia`; 702 y 703 con `pista`. Validar un depósito de banco: `{tipo: mio}` → T8 y `datos.tipo = mio`; `{}` → el texto de la devolución de hoy, sin `tipo`; `{tipo: devolucion}` → ese texto, con `tipo`; `{tipo: otra}` → T17; `{tipo: mio}` en un abono de tarjeta → T18; un cargo con `{tipo: mio}` → el texto del retiro de hoy, sin `tipo` en los datos.
- **139. Desde la lista, una llamada.** Zelle de una persona, con una factura MAYOR abierta (c6: `deposito_parcial`). `hacer(personal, {tipo: mio}, {fuente: mas, motivo, recordar: true})` → `hecho`, asiento `1010 +X / 3200 −X`, la línea en la descripción, el hecho con `tipo: mio` y T8, memoria `Z<:` con `{tipo: mio}` y T9, `solo` falso. La misma llamada sin `motivo` y sin memoria → no entra (`flojo`, pide motivo). Sin ninguna factura abierta y sin línea → T16.
- **140. El siguiente, de memoria: un toque y nunca solo.** Otro depósito del mismo remitente: la recomendación es `personal`, `{tipo: mio}`, fuente `memoria`, sin `pide_motivo`, con T10 (y la opción del banco sigue en `propuesta.opciones`). `fn_bandeja_solo` no lo registra. `hacer` con fuente `recomendacion` y sin motivo → entra; la descripción lleva T11; la memoria sube de veces. `deshacer` → vuelve a pendiente, con su reversa, y la recomendación siguiente es el aviso de lo deshecho (no lo propone otra vez).
- **141. La memoria de antes.** Una memoria `personal` con `datos = {}` en una clave `Z<:` (la que deja el archivo que registra A y B) → se propone `{tipo: mio}` y entra con un toque. La misma en una clave `D:` → se propone como devolución, con `pide_motivo`, como hoy.
- **142. Lo exacto frena (L1).** Con la memoria «mío»: (a) una factura por el monto exacto fechada 2 días después y otra mayor → la recomendación es T12; `hacer` sin escribir → no entra, `exacto: true`, `propio: true`, T13; con línea y sin huella → no entra; con línea y la huella → entra y la factura sigue abierta. (b) tres facturas que suman el depósito → lo mismo, con «las facturas #…». (c) esa factura exacta SIN ninguna mayor (c6: `deposito_sin_factura`; la puerta de c6 frena) → no entra sin huella, `exacto: true`. (d) la devolución sin tipo, el aporte y el otro ingreso con freno flojo y tres que suman → ya no `flojo`, `exacto: true`, T14. (e) la devolución con freno flojo y nada exacto → `flojo: true` y el texto de hoy.
- **143. El remitente que es de un cliente (L3).** Clave con memoria de cobro: `hacer` «mío» con línea → no entra de un toque (T13 con «lo que recuerdo de…»); con la huella entra, la memoria SIGUE siendo la de cobro y la nota es T22. Remitente con dos palabras del nombre de un cliente con facturas por cobrar → recomendación T12 y freno. Otro nombre → nada.
- **144. Lo que no se recuerda.** Un depósito sin nombre de persona («REMOTE ONLINE DEPOSIT…», sin clave): «mío» con su línea entra y no deja memoria. Un depósito de clase `deposito` con clave (una empresa que paga por ACH): entra con su línea, no deja memoria y la nota es T23.
- **145. Los frenos de siempre.** «Mío» con línea sobre: un posible duplicado → MX008 «Se parece a otro movimiento que ya está…»; un depósito que el banco dice que mandó el dueño (`aporte_edgar`) → el freno propio de hoy; un depósito de un prestamista → el freno de hoy; un mes cerrado y una conciliación confirmada → el freno del libro o del banco, como para cualquier otra respuesta (reusar el montaje de las pruebas que ya cierran un mes y confirman una conciliación).
- **146. El reconocedor.** Tabla fija (corrida): dan `si` «es mio no de la empresa», «Es mío, no de la empresa.», «es mio», «ES MIO», «es miio», «eso es mio», «es dinero mio», «es mi dinero», «es personal», «es perzonal», «es presonal», «es personal, la renta de mi propiedad suya», «es mio, es la renta de una propiedad suya», «es un ingreso personal mio», «esto es personal no del negocio», «no es de la empresa», «no es del negocio, es mio», «son mios», «es la ganancia de la renta de mi propiedad suya, es personal». Dan `duda`: «es personal, es el pago de la renta de una propiedad suya», «es mio me lo depositaron aqui por error», «creo que es mio», «no es mio», «es mio o de la empresa?», «es de un cliente mio», «es dinero mio que le presto a la empresa», «es mio lo aporto a la empresa», «es mio, lo puse para la nomina», «me devolvieron algo mio», «es un reembolso personal», «la mitad es mia», «es de mi socio y mio», «es el pago del personal», «pago al personal de la obra», «es mio y de la empresa», «es personal de la empresa». Dan nulo: «¿es personal?», «es de la obra de mia», «es la renta de una propiedad suya», «es mi renta», «es de un cliente», «es el anticipo de la cocina», «no se», «es de la empresa». Lo que la prueba exige de verdad: ninguna de las dos últimas listas da `si`.
- **147. «Dímelo» sin despliegue.** (a) «es mio no de la empresa» + la IA sin acción (con su pregunta) → `pendiente`, `personal`, `{tipo: mio}`, T8, sin porqué; `aprobar` → entra en una llamada (motivo «Edgar dijo: «…»») y recuerda si se pide. (b) frase `si` o `duda` + la IA `otro_ingreso` → `sin_propuesta`, T19, tres respuestas; nada queda listo como ingreso. (c) «es mío» + la IA `aporte` → T20 y tres respuestas. (d) «es dinero mío que le presto a la empresa» + la IA `aporte` → `pendiente`, aporte, como hoy. (e) la IA `personal` sin tipo: con «es personal» → `mio`; con «es un reembolso de algo mio» → devolución, como hoy; con una frase que ni lo dice claro ni habla de devolución → T21 y dos respuestas. (f) un CARGO + «es mio» + la IA sin acción → como hoy, sin respuestas. (g) un abono en una tarjeta + la IA `personal` → devolución, como hoy.
- **148. Los botones.** La IA sin acción en un depósito de banco: con una frase que no habla de nada suyo y una pregunta que tampoco → una respuesta (`mio/mio`); con una pregunta que dice «tuyo» o «la empresa» → tres. `fn_bandeja_leer` devuelve `dimelo.datos.respuestas` en su tarjeta. Una fila `sin_propuesta` sin `datos` (como todas las de antes; en la prueba, la de un cargo, porque una fila guardada no se puede editar) → la tarjeta se lee sin respuestas, y nada falla.
- **149. «Dímelo» con despliegue (la base ya lo entiende).** La IA `personal` con `tipo: mio` y con `tipo: devolucion` → cada una con su texto. La IA sin acción con `respuestas: ["mio", "otro_ingreso"]` → justo esas dos, en ese orden; un valor que no está en la lista se ignora; con choque no mandan.
- **150. La caja vacía (U1).** Propuesta lista «mío» y una factura exacta fechada después: `aprobar` → no entra, `exacto: true`, trae `ejemplo` y NO `sugerido`; un segundo `aprobar` con solo la huella → no entra; con porqué y huella → entra.

### 7.3 Pantalla: escena nueva `SOLO=cf45` en `pruebas/conta/pantalla.js`

(1) En un depósito, la lista trae el grupo «Es mío» con sus dos opciones; al elegir «mío» salen T4 y la caja T3; «Así es» sin escribir → «Escríbelo en unas palabras: queda escrito en el libro.»; con texto, la llamada lleva `p_accion: "personal"`, `p_datos: {tipo: "mio"}`, `p_opciones: {fuente: "mas", motivo, recordar}`. (2) «Recordarlo» no sale para «mío» si la contraparte no es `zelle_de`. (3) La devolución: su pista y ninguna caja de entrada. (4) Punto muerto CON respuestas: salen T6 y los botones; al tocar uno se abre «Más opciones» con esa opción elegida, la caja rellena con su frase y el foco en «Así es». (5) Punto muerto SIN respuestas: como hoy. (6) Recomendación de memoria «mío»: sale T4, no hay caja de porqué, y «Así es» manda fuente `recomendacion` sin motivo. (7) Freno con `exacto`: el «Ojo…» arriba y la caja abierta y vacía. (8) Una base de antes (catálogo sin `tipo`, sin `respuestas`): nada nuevo se ve.

No hacen falta pruebas en c6 ni en c3. Si se despliega el asistente: las pruebas de extremo a extremo del «Dímelo» que comparan el esquema o el `prompt_version`.

## 8. El arreglo que pegaría el dueño: `docs/conta/arreglos/2026-12-23-es-mio.sql`

Con el patrón de `2026-12-20-gasto-sin-foto.sql` (una transacción, se pega entero, pegarlo dos veces no cambia nada; ninguna pantalla de «deshacer»):

- **Bloque 1, solo lee.** Están las tres funciones de marca; c3 y c6 en `2026122001` o más; c17 en `2026122001` (o ya en `2026122301`: «ya tenía»). Si c17 es anterior: «NO se aplicó, no se tocó nada: falta pegar antes el arreglo del gasto sin foto (2026-12-20-gasto-sin-foto.sql)». Huella de cada función que cambia (`md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g'))`) igual a la de antes o a la de hoy, y las dos nuevas ausentes o ya las de hoy. Huellas de ANTES en `f9f287b` (corridas; coinciden con las «de hoy» que lleva el arreglo de C-F43 para validar, hacer y recomendar): `fn_bandeja_cat()` `bddd1c07d498deda17877e80159dc4ab`; `fn_bandeja_validar(uuid,text,jsonb)` `2ee27ddb7786694cdc8b36408c27f525`; `fn_bandeja_recordar(uuid,text,jsonb,boolean,text)` `a573b42b110a8a0f2035cd36fb853933`; `fn_bandeja_hacer(uuid,text,jsonb,jsonb)` `0494c9c86f80271edc99740569850a9e`; `fn_bandeja_recomendar(uuid,jsonb)` `02feb28cdb08b8885c77d8e700db1646`; `fn_bandeja_dimelo_guardar(uuid,uuid,text,boolean,jsonb,jsonb,jsonb,text,text,text,jsonb,text)` `6bbecce1ae9acd6b44c2ca791c833540`; `fn_bandeja_aprobar(uuid,jsonb)` `23c78edf427409c20749dbf3b8b8ed76`. Las de DESPUÉS las calcula quien construye, sobre su texto final (las de mi prototipo no valen: el texto final llevará sus comentarios). Ninguna función de la Bandeja es SECURITY DEFINER ni de `anon`.
- **Bloque 2.** `create or replace` de las dos nuevas (con sus `revoke`, `grant` y `comment`), de `fn_bandeja_cat`, `fn_bandeja_validar`, `fn_bandeja_recordar`, `fn_bandeja_hacer`, `fn_bandeja_recomendar`, `fn_bandeja_dimelo_guardar`, `fn_bandeja_aprobar` y `fn_bandeja_version`, copiadas de la capa. No crea ni altera tablas: no espera a nadie y tarda lo que tarda en compilar (muy lejos de los 3 minutos del editor).
- **Bloque 3, filas «ok:».** La marca; cada huella; el grupo «Es mío» en `fn_bandeja_categorias()`; `fn_bandeja_frase_mia('es mio no de la empresa') = 'si'` y `fn_bandeja_frase_mia('es de un cliente mio')` distinto de `'si'`; permisos; el control de la Bandeja en verde. Y una fila de aviso, sin registrar nada: cuántos depósitos pendientes va a proponer como suyos por lo que ya recuerda.
- **ESTE ARCHIVO NO REGISTRA NADA** y no cambia ninguna tabla. Lo que cambia en el libro lo cambia después cada «Así es».

Orden: C-F43 antes (este arreglo se hace sobre sus funciones). Si C-F44 va en el mismo lote, lo más simple es UN arreglo para los dos, con las huellas calculadas al final; si van dos, el segundo se genera sobre el árbol que ya tiene el primero.

## 9. Convivencia y orden

- **Base nueva + pantalla de antes:** la opción nueva ya sale en la lista (la lista viene de la base), pero esa pantalla manda `{}`: se registra en `3200` con el texto de la devolución (el libro queda igual; solo el texto guardado no es el bueno) y con el flujo de dos pasos. La recomendación de memoria SÍ entra con un toque (la pantalla de antes reenvía `rec.datos` tal cual, `js/conta.js` línea 5335). No hay botones. Por eso: publicar la pantalla ANTES o en la misma sentada.
- **Pantalla nueva + base de antes:** no se ve nada nuevo. Sin riesgo.
- **El archivo que registra A y B (el 26 de la entrega del 23-dic, de otro agente):** tal como está registra con `{}` y deja una memoria `personal` sin `tipo` en la clave `Z<:` del remitente. Si se pega ANTES de este cambio: A y B quedan con el texto de la devolución (lo guardado no se reescribe; el libro está bien) y la memoria se leerá como «mío» (prueba 141). Si se pega DESPUÉS: conviene que llame a `fn_bandeja_hacer` con `{"tipo": "mio"}` (entra en una llamada si nada casa justo, con el texto bueno) y recuerde con `{"tipo": "mio"}`.
- **C-F44** (tocará c3, c6, c17 y `js/conta.js`): este cambio no toca c3 ni c6; en c17 sus trozos están en las ramas de `personal`, de la memoria y del «Dímelo», anclados por texto y no por línea; en la pantalla, en la lista de «Más opciones» y en el punto muerto del «Dímelo». Una marca y unas pruebas numeradas seguidas para el lote.

## 10. Lo que se queda fuera

- Un cargo: nada cambia (ni reconocedor ni botones; la IA ya contesta `personal` en los cargos).
- No se reescribe el texto de lo ya registrado, ni se renombra la memoria de antes.
- No hay «que entre solo» para un depósito, ni decisión por grupo de depósitos.
- No hay regla nueva en c6: su freno genérico y su «lo mandaste tú» siguen como están.
- El reconocedor no entiende frases sin «mío / personal / no es de la empresa» («es la renta de una propiedad suya»): esas van a la IA y, si pregunta, a los botones.
- Los botones no cierran la fila del «Dímelo» (se queda `sin_propuesta`) ni enlazan el registro con ella.

## 11. Riesgos que quedan

1. La clave de la memoria son las primeras palabras del nombre del remitente: dos personas con el mismo arranque de nombre comparten regla. Lo mitigan: nunca entra solo, el texto dice el nombre, y lo exacto frena.
2. Una factura por el monto exacto fechada MÁS de 3 días después del depósito no frena (es la misma ventana de c6). Con un toque de memoria quedaría como suyo.
3. Si la IA propone `otro_ingreso` para una frase que no dice «mío» ni «personal», queda lista como ingreso del negocio, como hoy; él lee «un ingreso del negocio» antes de su «Así es». El despliegue lo reduce.
4. «no es de la empresa», sin más, se lee como «es mío»: saldría una propuesta «Es tuyo…» que él puede rechazar.
5. El parecido de nombres con un cliente es por palabras: un cliente con un nombre de una sola palabra corta no se detecta; dos nombres con dos palabras comunes dan un aviso de más (cuesta escribir una línea).
6. Con la base nueva y la pantalla de antes, la opción nueva guarda el texto de la devolución (ver 9).
7. El primer registro por la lista con freno flojo entra en una llamada con solo su línea: quita un paso que hoy existe. Lo sostienen el «nada casa justo» y que la opción dice con sus palabras lo que es.
8. La renta de algo personal no pasa por los resultados de la empresa: declararla es cosa suya con su contador, fuera de la app.

## 12. Verificado y supuesto

**Corrido** (base `cf45j_base`, mía, montada como producción con las capas de `f9f287b`; prototipo y sondas en `(carpeta de trabajo del diseño)/cf45j/`; base borrada al terminar):
- La suite `c17-pruebas.sql` de `f9f287b` entera: 137 de 137 sin el prototipo; 137 de 137 con las dos funciones nuevas y las seis cambiadas; 135 de 137 con el catálogo nuevo además (rojas la 5 y la 25, a propósito).
- Sondas (cada una en una transacción con `rollback`; nueve archivos, `proto`, `gap`, `fin`, `dim`, `resto`, `extra`, `exacto`, `frase` y `cat`, con su salida `.out` al lado): los huecos de la revisión, reproducidos antes de arreglarlos; el reconocedor sobre los dos corpus (145 frases: 0 «sí» falsos; de 40 que querían «sí» en el corpus de uso, 21 `si`, 11 `duda`, 8 nulo) y la tabla de la prueba 146; `fn_bandeja_deposito_exacto` caso por caso (unos 3 ms con 5 facturas abiertas); todos los casos descritos en las pruebas 138 a 144 y 146 a 150, y de la 145 solo el posible duplicado, con los controles de c3, c6 y c8 en verde al final de cada sonda; el catálogo y lo que reciben la pantalla y el asistente; las huellas de antes. Las pruebas 138 a 150 como tales NO están escritas: lo corrido son sondas con los mismos casos.
- Dos tropiezos del prototipo, corregidos y vueltos a correr: un `not (… = v_tok)` que daba nulo sin `visto` (de ahí los `coalesce` del anexo B) y el «Ojo…» que pisaba el texto de la prueba 115.

**Leído, no corrido:** `js/conta.js` (S1 a S8 no están programados), `pruebas/conta/pantalla.js`, `supabase/functions/contador/index.ts` (que pasa `tipo` y `respuestas` sin tocarlos), el arreglo (no está escrito). De la 145: el prestamista, `aporte_edgar`, el mes cerrado y la conciliación (su código no se toca; no los corrí con «mío»).

**Supuesto:** que producción sigue como la leyó el coordinador el 22-dic (yo no puedo leerla); que el asistente desplegado usa `tipo` y `respuestas` como dicen las instrucciones nuevas (no se probó con el modelo); que C-F43 se pega antes; que el cambio del catálogo no molesta al prefijo en caché del «Dímelo» más que recalculándolo.

## 13. Preguntas para el dueño

1. ¿Despliego también el cambio del asistente? Sin él todo funciona; con él pregunta menos y deja de proponer «otro ingreso» para dinero tuyo. Recomiendo que sí, después de ver esto funcionando unos días.
2. ¿Pegas primero este cambio y después el archivo que registra los dos depósitos de la renta? Recomiendo ese orden: así los dos quedan con el texto «Es tuyo, no de la empresa…». Si ya pegaste el otro, no hay que hacer nada: el libro está bien y lo siguiente se propone solo.

## Anexo A. Las dos funciones nuevas (texto entero, tal como corrió)

```sql
create or replace function public.fn_bandeja_deposito_exacto(p_movimiento uuid, p_facturas jsonb default null)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  m    movimientos_banco;
  c    jsonb;
  f    jsonb;
  cb   jsonb;
  v    text;
  n    text[];
  c_no constant text[] := array['LLC', 'INC', 'CORP', 'LLP', 'PLLC', 'THE', 'AND', 'DEL', 'LOS', 'LAS', 'ZELLE'];
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto <= 0 then
    return null;
  end if;
  -- 1. un cobro anotado, vigente y sin su depósito, de esta cuenta y este monto (la regla de c6: 30 días antes, 3 después)
  select format('hay un cobro anotado el %s por %s que todavía no tiene su depósito', fn_bandeja_dia(k.fecha), fn_bandeja_usd(k.monto)) into v
    from cobros k
   where k.estado = 'vigente' and k.movimiento_id is null and k.cuenta = m.cuenta and k.monto = m.monto
     and k.fecha between m.fecha - 30 and m.fecha + 3
   order by k.fecha, k.id limit 1;
  if v is not null then
    return v;
  end if;
  f := case when jsonb_typeof(p_facturas) = 'array' then p_facturas else fn_bandeja_facturas() end;
  -- 2. UNA factura que tiene por cobrar justo este monto (su saldo, su retención o los dos), fechada hasta 3 días después
  select format('la factura #%s%s tiene por cobrar justo este monto', x->>'num', coalesce(' de ' || (x->>'obra'), '')) into v
    from jsonb_array_elements(f) x
   where (x->>'fecha')::date <= m.fecha + 3
     and m.monto in ((x->>'saldo')::numeric, coalesce((x->>'retencion')::numeric, 0),
                     (x->>'saldo')::numeric + coalesce((x->>'retencion')::numeric, 0))
   order by (x->>'fecha')::date desc, (x->>'id')::bigint limit 1;
  if v is not null then
    return v;
  end if;
  -- 3. VARIAS facturas que suman justo el depósito (la misma búsqueda de la recomendación, con los 3 días de gracia)
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  cb := fn_bandeja_cobro_de(f, m.monto, m.fecha + 3, case when c->>'clase' = 'procesador' then c->>'proc' end);
  if coalesce(cb, '{}'::jsonb) ? 'facturas' then
    return format('las facturas %s suman justo este depósito',
                  (select string_agg('#' || (y->>'num'), ', ' order by y->>'num') from jsonb_array_elements(cb->'facturas') y));
  elsif coalesce(cb, '{}'::jsonb) ? 'varias' then
    return 'hay varias combinaciones de facturas por cobrar que suman justo este depósito';
  end if;
  -- 4. quien lo manda paga por un cliente (lo dijo Edgar: banco_pagadores, o lo recordado de ese remitente es un cobro)
  if jsonb_typeof(m.propuesta->'pagador') = 'object' then
    return 'me dijiste que quien lo manda paga por un cliente';
  end if;
  if c ? 'clave' then
    select format('lo que recuerdo de %s es otra cosa (%s)', bm.nombre, bm.texto) into v
      from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo');
    if v is not null then
      return v;
    end if;
  end if;
  -- 5. quien lo manda se llama como un cliente con facturas por cobrar
  if c->>'clase' in ('zelle_de', 'deposito') then
    n := array(select w from regexp_split_to_table(upper(translate(coalesce(c->>'nombre', ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z]+') w
                where length(w) >= 3 and w <> all (c_no));
    if cardinality(n) > 0 then
      select x->>'cliente' into v
        from jsonb_array_elements(f) x
        cross join lateral (select array(select w from regexp_split_to_table(upper(translate(coalesce(x->>'cliente', ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z]+') w
                                          where length(w) >= 3 and w <> all (c_no)) as k) z
        cross join lateral (select count(*) as comunes, max(length(a)) as largo from unnest(n) a where a = any (z.k)) q
       where q.comunes >= 2 or (q.comunes = 1 and q.largo >= 5 and least(cardinality(n), cardinality(z.k)) = 1)
       order by (x->>'fecha')::date desc limit 1;
      if v is not null then
        return format('quien lo manda se llama como tu cliente %s, que tiene facturas por cobrar', v);
      end if;
    end if;
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_deposito_exacto(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_deposito_exacto(uuid, jsonb) to authenticated;

create or replace function public.fn_bandeja_frase_mia(p_frase text) returns text
language sql
immutable
set search_path = public, pg_temp
as $f$
  with n as (select ' ' || btrim(regexp_replace(translate(lower(coalesce(p_frase, '')), 'áéíóúüñ', 'aeiouun'), '[^a-z0-9?¿]+', ' ', 'g')) || ' ' as t),
       s as (select t, regexp_replace(t, ' no (es |son |era |eran |fue |fueron )?(de la|del) (e[mn]presa|negocio|compan[iy]a)(?= )', ' #', 'g') as u from n),
       p as (select t, u,
                    (regexp_replace(u, ' de m+i+a ', ' de X ', 'g') ~ ' (m+i+[oa]s?|per[sz]+o?n+a?l+(es|mente)?|pre[sz]onal(es)?|mi dinero) ' or u ~ ' # ') as habla
               from s)
  select case
           when not habla then null
           when t !~ '[?¿]'
            and u !~ ' (no|ni|nunca|tampoco|nada|jamas|sin|creo|quiza|quizas|puede|parece|supongo|mitad|socio|socios) '
            and u !~ ' (e[mn]presa|negocio|compan[iy]a) '
            and u !~ ' o (m+i+[oa]s?|per[sz]+o?n+a?l+) '
            and u !~ ' (el|al|del) per[sz]+o?n+a?l+ '
            and u !~ ' per[sz]+o?n+a?les '
            and u !~ (' (prest[a-z]*|aport[a-z]*|capital|inver[a-z]*|inyect[a-z]*|pus[eo]|pong[oa]|met[io]|deposit[a-z]*|transf[a-z]*|pase|traje|mi cuenta|mi otra cuenta|mi bolsa'
                      || '|devol[a-z]*|devuel[a-z]*|reembols[a-z]*|regres[a-z]*|factur[a-z]*|invoice|client[a-z]*|anticipo|adelanto|obra|cobr[a-z]*|pago|pagos|pagaron'
                      || '|trabaj[a-z]*|servici[a-z]*|vend[a-z]*|ventas?|ahorr[a-z]*|nomina) ')
           then 'si' else 'duda' end
    from p
$f$;
revoke execute on function public.fn_bandeja_frase_mia(text) from public, anon, authenticated, service_role;

comment on function public.fn_bandeja_deposito_exacto(uuid, jsonb) is 'c17: (C-F45) lo que hay por cobrar que casa JUSTO con un depósito (un cobro anotado sin su depósito, una factura por ese monto fechada hasta 3 días después, varias que lo suman, un pagador de un cliente, lo recordado de ese remitente como cobro, o un remitente que se llama como un cliente con facturas por cobrar), en una frase llana; nulo si no hay nada. Solo lee.';
comment on function public.fn_bandeja_frase_mia(text) is 'c17: (C-F45) ¿la frase de Edgar dice que el dinero es suyo? «si» (lo dice claro), «duda» (habla de lo suyo sin decirlo claro) o nulo. No lee nada.';
```

## Anexo B. Las siete funciones que cambian: diff exacto contra `f9f287b` (tal como corrió)

Cada `@@` dice la línea de `docs/conta/c17-bandeja.sql` en `f9f287b` donde empieza el trozo. Dos líneas de contexto. Los trozos se aplican por su texto, no por su número de línea.

```diff
--- f9f287b: fn_bandeja_cat (empieza en la línea 1844 de docs/conta/c17-bandeja.sql)
+++ C-F45: fn_bandeja_cat
@@ línea 1879 de c17-bandeja.sql @f9f287b @@
     (501, 'cobro',    'Cobro de obra',     'ingreso', 'factura',       'El pago de una factura',                'cobro',        null,   null),
     (502, 'cobro',    'Cobro de obra',     'ingreso', 'anticipo',      'Un anticipo de una obra (sin factura todavía)', 'anticipo', null, null),
+    (550, 'mio',      'Es mío',            'ingreso', 'mio',           'Es mío, no de la empresa (dinero mío que cayó aquí)', 'personal', '3200',
+       '{"tipo": "mio", "pista": "Dinero tuyo (un ingreso tuyo, un pago que era para ti) que entró a esta cuenta. Baja lo que llevas retirado. No es una venta ni un ingreso del negocio, y la empresa no te lo queda debiendo."}'),
+    (551, 'mio',      'Es mío',            'ingreso', 'devolucion_mia', 'La devolución de algo mío (un cargo personal)', 'personal', '3200',
+       '{"tipo": "devolucion", "devolucion": true, "pista": "Un cargo personal que pagaste desde la empresa y te devolvieron. Baja lo que llevas retirado."}'),
     (601, 'ingresos', 'Otros ingresos',    'ingreso', 'otro_ingreso',  'Otro ingreso (una recompensa, un premio)', 'otro_ingreso', '4900', null),
     (602, 'ingresos', 'Otros ingresos',    'ingreso', 'intereses_banco', 'Intereses que paga el banco',         'otro_ingreso', '4910', null),
     (603, 'ingresos', 'Otros ingresos',    'ingreso', 'devolucion',    'La devolución de una compra',           'gasto',        null,   '{"devolucion": true}'),
-    (604, 'ingresos', 'Otros ingresos',    'ingreso', 'devolucion_mia', 'La devolución de algo mío (un cargo personal)', 'personal', '3200', '{"devolucion": true}'),
     (701, 'prestamo', 'Préstamo o aporte', 'ingreso', 'prestamo',      'Dinero de un préstamo',                 'prestamo',     '2540', null),
-    (702, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_prestado',  'Dinero mío que le presto a la empresa', 'aporte',       '2900', '{"tipo": "prestamo_accionista"}'),
-    (703, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_aportado',  'Dinero mío que aporto a la empresa',    'aporte',       '3100', '{"tipo": "aportacion"}'),
+    (702, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_prestado',  'Dinero mío que le presto a la empresa', 'aporte',       '2900', '{"tipo": "prestamo_accionista", "pista": "Lo pones tú para que la empresa lo use, y la empresa te lo queda debiendo."}'),
+    (703, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_aportado',  'Dinero mío que aporto a la empresa',    'aporte',       '3100', '{"tipo": "aportacion", "pista": "Lo pones tú como capital de la empresa: la empresa no te lo queda debiendo."}'),
     (801, 'cuentas',  'Entre tus cuentas', 'ambos',   'traspaso',      'Un traspaso entre mis cuentas o el pago de mi tarjeta', 'traspaso', null, null)) as t(orden, grupo, grupo_nombre, lado, clave, nombre, accion, cuenta, extra)
 $$;

--- f9f287b: fn_bandeja_validar (empieza en la línea 4299 de docs/conta/c17-bandeja.sql)
+++ C-F45: fn_bandeja_validar
@@ línea 4503 de c17-bandeja.sql @f9f287b @@
       if m.monto < 0 then
         v_texto := format('Es tuyo, no de la empresa: %s que salen como retiro tuyo (no es un gasto del negocio).', v_usd);
-      else
+      elsif coalesce(d->>'tipo', 'devolucion') not in ('mio', 'devolucion') then
+        v_falta := 'Dime si es dinero tuyo que cayó en esta cuenta o la devolución de algo tuyo: las dos están en «Más opciones».';
+      elsif d->>'tipo' = 'mio' and left(m.cuenta, 2) <> '10' then
+        v_falta := 'Eso es para dinero que entra a una cuenta de banco. Si te devolvieron un cargo personal, elige «La devolución de algo mío».';
+      elsif d->>'tipo' = 'mio' then
+        o := o || jsonb_build_object('tipo', 'mio');
+        v_texto := format('Es tuyo, no de la empresa: %s que entran y bajan lo que llevas retirado (no es una venta ni un ingreso del negocio).', v_usd);
+      else
+        if d->>'tipo' = 'devolucion' then
+          o := o || jsonb_build_object('tipo', 'devolucion');
+        end if;
         -- (la devolución de un cargo personal: lo que salió como retiro tuyo, vuelve; no es un ingreso del negocio)
         v_texto := format('Es la devolución de algo tuyo (un cargo personal que te devolvieron): entran %s y baja lo que llevas '

--- f9f287b: fn_bandeja_recordar (empieza en la línea 4856 de docs/conta/c17-bandeja.sql)
+++ C-F45: fn_bandeja_recordar
@@ línea 4908 de c17-bandeja.sql @f9f287b @@
                       case when t ? 'obra' then ' (la obra, la del día de la cuadrilla; si no, te la pregunto)' else '' end);
     when 'personal' then
-      t := '{}'::jsonb;
-      v_txt := format('%s → es tuyo, no de la empresa', c->>'nombre');
+      if m.monto > 0 and exists (select 1 from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo')) then
+        return null;
+      end if;
+      if m.monto > 0 and p_datos->>'tipo' = 'mio' and c->>'clase' <> 'zelle_de' then
+        return null;
+      end if;
+      t := case when m.monto > 0 and p_datos->>'tipo' in ('mio', 'devolucion') then jsonb_build_object('tipo', p_datos->>'tipo') else '{}'::jsonb end;
+      v_txt := case when t->>'tipo' = 'mio' then format('%s → lo que te manda es tuyo, no de la empresa', c->>'nombre')
+                    else format('%s → es tuyo, no de la empresa', c->>'nombre') end;
     when 'cobro', 'anticipo' then
       select min(x->>'proyecto_id') into v_pid from jsonb_array_elements(coalesce(p_datos->'facturas', '[]'::jsonb)) x

--- f9f287b: fn_bandeja_hacer (empieza en la línea 5883 de docs/conta/c17-bandeja.sql)
+++ C-F45: fn_bandeja_hacer
@@ línea 5933 de c17-bandeja.sql @f9f287b @@
   sf       jsonb;
   v_sft    text;
+  v_mio    boolean := false;
+  v_exa    text;
+  v_flojo  boolean := false;
+  v_linea  text;
+  v_regla  text;
   c_regla  constant text := '^(MX[0-9A-Z]+|22023|22007|23514)$';
   c_expl   constant text := '(propone un cobro o una factura que explica este depósito|Este depósito lo explica)';
@@ línea 5960 de c17-bandeja.sql @f9f287b @@
   v_dup0 := m.duplicado::text;
   v_prop0 := m.propuesta;
+  v_mio := p_accion = 'personal' and m.monto > 0 and coalesce(d->>'tipo', '') = 'mio' and m.estado = 'pendiente';
+  if v_mio and v_fuente in ('recomendacion', 'dimelo', 'mas') and (c ? 'clave') and exists (select 1 from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion = 'personal'
+                     and bm.clase = 'zelle_de' and coalesce(bm.datos->>'tipo', 'mio') = 'mio') then
+    v_regla := format('Dinero personal del dueño que entró a la cuenta de la empresa (%s): regla suya en la Bandeja, confirmada con un toque', c->>'nombre');
+  end if;
   -- ¿c6 no tenía otra explicación para este movimiento? (lo que guardó la última vez que lo miró)
   v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
@@ línea 6057 de c17-bandeja.sql @f9f287b @@
       v_txt := case when v_cobra then 'el pago de un cliente' when p_accion = 'otro_ingreso' then 'un ingreso del negocio'
                     when p_accion = 'aporte' then 'dinero tuyo' when p_accion = 'traspaso' then 'dinero entre tus cuentas'
-                    else 'la devolución de una compra' end;
+                    when v_mio then 'un ingreso tuyo que cayó aquí' else 'la devolución de una compra' end;
       if pr->>'por' = 'linea' then
         -- (sexta vuelta) lo que llega de una línea de crédito dada de alta
@@ línea 6116 de c17-bandeja.sql @f9f287b @@
     end;
   end if;
+  -- (C-F45) «ES MÍO» Y HAY ALGO POR COBRAR QUE CASA JUSTO con el depósito, que c6 no nombra (él mira las facturas fechadas hasta
+  -- el día del depósito, de una en una o de dos en dos): es un freno de ESTA capa, con su porqué escrito después de leerlo
+  if v_mio and v_propio is null and not v_antes
+     and (v_fr is null or (v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl and (v_fr->>'mensaje') !~ '(la factura #|el cobro del)')) then
+    v_exa := fn_bandeja_deposito_exacto(m.id);
+    if v_exa is not null then
+      v_propio := format('Ojo: %s. Si este depósito es el pago de un cliente, regístralo como su cobro (está en «Más opciones»).', v_exa);
+      v_fr := null;
+    end if;
+  end if;
   -- 2. EL FRENO: lo que la puerta dijo sin motivo, y lo que esta capa sabe
   if v_fr is not null or v_propio is not null then
@@ línea 6159 de c17-bandeja.sql @f9f287b @@
     v_tok := md5(m.id::text || '|' || p_accion || '|' || coalesce(v_propio, '') || '|' || coalesce(v_fr->>'mensaje', ''));
     v_lev := v_fr is null or ((v_fr->>'codigo') in ('MX008', '22023') and (v_fr->>'mensaje') ~* '(dilo en |di por qué|dice por qué)');
-    if v_lev and v_motivo is not null and op->>'visto' = v_tok and v_fuente <> 'solo' then
-      -- Edgar leyó ESTE freno y escribió su porqué: la puerta, con su motivo
-      v_mot := v_motivo;
+    v_fac := regexp_match(coalesce(v_fr->>'mensaje', ''), 'la factura #(\S+) \([^)]*\), abierta por ([0-9]+(?:\.[0-9]+)?)');
+    -- (C-F45) el freno FLOJO (c6 solo supone un pago a cuenta) deja de serlo si ESTA capa encuentra algo exacto
+    v_flojo := v_propio is null and v_fr is not null and v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl
+               and v_fac is null and (v_fr->>'mensaje') !~ 'el cobro del';
+    if v_flojo and not v_mio and m.monto > 0 and not v_antes then
+      v_exa := fn_bandeja_deposito_exacto(m.id);
+      v_flojo := v_exa is null;
+    end if;
+    if v_mio and v_flojo and v_lev and v_fuente <> 'solo' and not (v_motivo is not null and coalesce(op->>'visto', '') = v_tok) then
+      v_linea := coalesce(v_motivo, v_regla);
+      if v_linea is not null then
+        perform fn_banco_casar(m.id);
+        select * into m from movimientos_banco where id = p_movimiento;
+        if m.estado <> 'pendiente' then
+          return jsonb_build_object('hecho', false, 'resuelto', true, 'movimiento_id', m.id, 'estado', m.estado,
+                                    'por_que', 'Esto ya estaba en el libro: quedó casado con ello y no hay que registrarlo otra vez.');
+        end if;
+        v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
+        v_c6f := v_c6;
+        v_flojo := v_c6 = 'deposito_parcial' and fn_bandeja_deposito_exacto(m.id) is null;
+      end if;
+    end if;
+    if v_lev and v_fuente <> 'solo' and ((v_motivo is not null and coalesce(op->>'visto', '') = v_tok) or (v_mio and v_flojo and v_linea is not null)) then
+      v_mot := coalesce(v_motivo, v_linea);
       v_con := true;
     else
@@ línea 6184 de c17-bandeja.sql @f9f287b @@
       end if;
       v_txt := case
+        when v_mio and v_exa is not null then v_propio || ' Si de verdad es tuyo, escribe por qué.'
         when v_fr is null then v_propio || case when m.monto < 0 then ' Si de verdad es otra cosa, escribe por qué.'
                                                 else ' Si de verdad es eso, escribe por qué.' end
@@ línea 6198 de c17-bandeja.sql @f9f287b @@
           then v_hay || ' Pero él mismo dice que lo mandaste tú: si es dinero tuyo a la empresa, confírmalo aquí abajo.'
         when v_sft is not null then v_sft
+        when v_exa is not null
+          then format('Ojo: %s. Si este depósito es el pago de un cliente, regístralo como su cobro. Si de verdad es otra cosa, escribe por qué.', v_exa)
         else fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f) end;
       return jsonb_strip_nulls(jsonb_build_object(
@@ línea 6208 de c17-bandeja.sql @f9f287b @@
         -- del porqué puede salir con la frase que Edgar ya dijo, o tiene que salir vacía
         'propio', case when v_propio is not null then true end,
-        'flojo', case when v_propio is null and v_fr is not null and v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl
-                           and v_fac is null and (v_fr->>'mensaje') !~ 'el cobro del' then true end,
+        'flojo', case when v_flojo then true end,
+        'exacto', case when v_exa is not null or (v_propio is null and (v_fr->>'mensaje') ~ c_expl and not v_flojo) then true end,
         -- (el banco mismo nombra al prestamista: la respuesta al freno ya está dicha; Edgar la confirma o la cambia)
         'sugerido', case when v_lev and pr->>'por' = 'linea'
@@ línea 6225 de c17-bandeja.sql @f9f287b @@
                                             when v_esp then 'regla suya en la Bandeja (él la aplicó a lo que ya esperaba)'
                                             else 'lo dijo en la Bandeja' end) end);
+    if v_mot is null and v_mio then
+      v_mot := v_regla;
+    end if;
     if v_mot is null then
       return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'pide_motivo', true,
@@ línea 6231 de c17-bandeja.sql @f9f287b @@
                                when p_accion = 'otro_ingreso'
                                  then 'Escribe en una línea de qué es ese ingreso (queda escrito en el libro).'
+                               when v_mio
+                                 then 'Escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro).'
                                when m.monto > 0
                                  then 'Escribe en una línea de qué era lo tuyo que te devolvieron (queda escrito en el libro).'
@@ línea 6320 de c17-bandeja.sql @f9f287b @@
      and not (jsonb_typeof(p_datos) = 'object' and p_datos ? 'recibo') then
     v_mem := fn_bandeja_recordar(m.id, p_accion, d - 'recibo' - 'co' - 'exacto', case when op ? 'solo' then (op->>'solo')::boolean end, v_fuente);
+    if v_mem is null and p_accion = 'personal' and m.monto > 0 and c ? 'clave' then
+      v_nota := concat_ws(' · ', v_nota, coalesce(
+                  (select format('no cambié lo que recuerdo de %s (%s): si ya no es así, quítalo en «Lo que recuerdo» y contéstalo otra vez', bm.nombre, bm.texto)
+                     from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo')),
+                  case when d->>'tipo' = 'mio' and c->>'clase' <> 'zelle_de'
+                       then 'no lo dejo recordado: como tuyo solo recuerdo lo que te manda una persona por Zelle, y lo siguiente que llegue así puede ser otra cosa' end));
+    end if;
   end if;
   if c ? 'clave' then

--- f9f287b: fn_bandeja_recomendar (empieza en la línea 6930 de docs/conta/c17-bandeja.sql)
+++ C-F45: fn_bandeja_recomendar
@@ línea 6985 de c17-bandeja.sql @f9f287b @@
   v_emi   text;
   v_sf    jsonb;
+  v_exa   text;
   c_tr    constant text[] := array['transferencia_otro_lado', 'cobro_que_lo_nombra', 'otro_lado_clasificado'];
   -- (14-dic, integración) los motivos de c6 de un depósito que puede ser el cobro de un cliente
@@ línea 7269 de c17-bandeja.sql @f9f287b @@
             end if;
           end if;
+        end if;
+      elsif mem.accion = 'personal' then
+        v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
+        v_exa := fn_bandeja_deposito_exacto(m.id, v_fact);
+        if v_exa is not null then
+          return jsonb_build_object('fuente', 'memoria',
+            'aviso', format('Lo de %s me dijiste que es tuyo, pero esta vez %s. No adivino: si es el pago de un cliente, elige «El pago de una factura»; '
+                            'si es tuyo, elige «Es mío, no de la empresa» y escribe por qué. Las dos están en «Más opciones».', mem.nombre, v_exa));
+        end if;
+        v_acc := 'personal';
+        v_dat := jsonb_build_object('tipo', coalesce(mem.datos->>'tipo', case when mem.clase = 'zelle_de' then 'mio' else 'devolucion' end));
+        if v_dat->>'tipo' = 'mio' then
+          v_por := v_por || ' En el libro queda escrito que es una regla tuya.'
+                   || case when v_mot = 'deposito_parcial' then ' Si esta vez fuera el pago de un cliente, está en «Más opciones».' else '' end;
         end if;
       else
@@ línea 7575 de c17-bandeja.sql @f9f287b @@
     -- (18-dic, C-F32) lo cobra el propio emisor de la tarjeta («interes» o «cargo»): no hay recibo que pedir
     'emisor', v_emi,
-    'pide_motivo', case when v_acc in ('aporte', 'otro_ingreso') or (v_acc = 'personal' and m.monto > 0)
+    'pide_motivo', case when v_acc in ('aporte', 'otro_ingreso') or (v_acc = 'personal' and m.monto > 0 and not (v_fte = 'memoria' and v->'datos'->>'tipo' = 'mio' and c->>'clase' = 'zelle_de'))
                              or (v_acc = 'banco' and v->'datos'->'pide' ?| array['p_motivo', 'p_notas', 'p_partidas.motivo']) then true end,
     'pide', case when v_acc = 'banco' then (select nullif(jsonb_agg(e), '[]'::jsonb) from jsonb_array_elements_text(coalesce(v->'datos'->'pide', '[]'::jsonb)) e

--- f9f287b: fn_bandeja_dimelo_guardar (empieza en la línea 8681 de docs/conta/c17-bandeja.sql)
+++ C-F45: fn_bandeja_dimelo_guardar
@@ línea 8701 de c17-bandeja.sql @f9f287b @@
   v_de_ia  boolean := false;
   v_exp    text;
+  v_mia    text;
+  vm       jsonb;
+  v_choque text;
+  v_resp   jsonb;
+  v_base   boolean := false;
+  v_cual   boolean := false;
+  c_dev    constant text := '(devol|devuel|reembols|regres|refund|cancel)';
+  c_suyo   constant text := '(tuy[oa]s?|personal(es|mente)?|propi[oa]s?|e[mn]presa|negocio|compan[iy]a)';
   c_lista  constant text[] := array['gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista',
                                     'otro_ingreso', 'banco'];
@@ línea 8744 de c17-bandeja.sql @f9f287b @@
     v_exp := nullif(left(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'explicacion', '')),
                                                              '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 300), '');
-    if v_acc is null or not (v_acc = any (c_lista)) then
+    v_mia := fn_bandeja_frase_mia(v_frase);
+    if v_acc is null or not (v_acc = any (c_lista)) or (v_acc = 'otro_ingreso' and v_mia is not null) or (v_acc = 'aporte' and v_mia = 'si')
+       or (v_acc = 'personal' and coalesce(r->>'tipo', '') not in ('mio', 'devolucion') and v_mia is distinct from 'si'
+           and translate(lower(v_frase), 'áéíóúüñ', 'aeiouun') !~ c_dev) then
+      begin
+        v_s := fn_contador_suplantar();
+        vm := fn_bandeja_validar(p_movimiento, 'personal', '{"tipo": "mio"}'::jsonb);
+        perform fn_contador_soltar(v_s);
+      exception when others then
+        vm := null;
+      end;
+      if not coalesce((vm->>'ok')::boolean, false) or vm->'datos'->>'tipo' is distinct from 'mio' then
+        vm := null;
+      end if;
+    end if;
+    if vm is not null and v_acc in ('otro_ingreso', 'aporte') then
+      v_choque := v_acc;
+    elsif vm is not null and v_acc = 'personal' then
+      v_cual := true;
+    end if;
+    if v_choque is not null then
+      v_falta := case v_choque
+                   when 'otro_ingreso' then 'Escribiste que es tuyo, y la IA lo iba a dejar como un ingreso del negocio. No lo dejo listo así: elige tú cuál es.'
+                   else 'Escribiste que es tuyo, y la IA entendió que se lo dejas a la empresa (un préstamo tuyo o un aporte). No es lo mismo: elige tú cuál es.' end;
+      v_acc := null; v_exp := null;
+    elsif v_cual then
+      v_falta := 'Entendí que es tuyo. Falta saber si es dinero tuyo que cayó en esta cuenta o la devolución de un cargo personal: elige cuál.';
+      v_acc := null; v_exp := null;
+    elsif v_acc is null or not (v_acc = any (c_lista)) then
       v_falta := coalesce(nullif(left(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'falta', '')),
                                                                           '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 200), ''),
@@ línea 8751 de c17-bandeja.sql @f9f287b @@
       v_de_ia := nullif(btrim(coalesce(r->>'falta', '')), '') is not null;
       v_acc := null;
+      if vm is not null and v_mia = 'si' then
+        v_acc := 'personal'; v := vm; v_est := 'pendiente'; v_dat := vm->'datos'; v_falta := null; v_de_ia := false; v_base := true;
+        v_exp := null;
+      end if;
     else
       v_dat := jsonb_strip_nulls(case v_acc
@@ línea 8765 de c17-bandeja.sql @f9f287b @@
         when 'contratista' then jsonb_build_object('proyecto_id', r->>'proyecto_id', 'proveedor_id', r->>'proveedor_id')
         when 'otro_ingreso' then jsonb_build_object('cuenta', r->>'cuenta')
+        when 'personal' then jsonb_build_object('tipo', case when r->>'tipo' in ('mio', 'devolucion') then r->>'tipo' when v_mia = 'si' then 'mio' end)
         -- (la opción, con la huella de la que se le ENSEÑÓ a la IA: si c6 la cambió mientras pensaba, no vale)
         when 'banco' then jsonb_build_object('opcion', r->>'opcion',
@@ línea 8798 de c17-bandeja.sql @f9f287b @@
     end if;
   end if;
+  if v_est = 'sin_propuesta' and vm is not null then
+    v_resp := case
+      when v_cual then jsonb_build_array(jsonb_build_object('k', 'mio/mio', 'nombre', 'Es mío, no de la empresa'),
+                                         jsonb_build_object('k', 'mio/devolucion_mia', 'nombre', 'Es la devolución de algo mío'))
+      when jsonb_typeof(r->'respuestas') = 'array' and jsonb_array_length(r->'respuestas') > 0 and v_choque is null then
+        (select nullif(jsonb_agg(jsonb_build_object('k', z.k, 'nombre', z.nombre) order by e.n), '[]'::jsonb)
+           from jsonb_array_elements_text(r->'respuestas') with ordinality as e(v, n)
+           join (values ('mio', 'mio/mio', 'Es mío, no de la empresa'), ('devolucion_mia', 'mio/devolucion_mia', 'Es la devolución de algo mío'),
+                        ('mio_prestado', 'prestamo/mio_prestado', 'Se lo presto a la empresa'), ('mio_aportado', 'prestamo/mio_aportado', 'Lo aporto a la empresa'),
+                        ('otro_ingreso', 'ingresos/otro_ingreso', 'Es de la empresa (otro ingreso del negocio)')) as z(v, k, nombre) on z.v = e.v)
+      end;
+    v_resp := coalesce(v_resp, jsonb_build_array(jsonb_build_object('k', 'mio/mio', 'nombre', 'Es mío, no de la empresa'))
+                               || case when v_mia is not null or v_choque is not null
+                                            or translate(lower(coalesce(v_falta, '')), 'áéíóúüñ', 'aeiouun') ~ ('(^|[^a-z])' || c_suyo || '([^a-z]|$)')
+                                       then jsonb_build_array(jsonb_build_object('k', 'prestamo/mio_prestado', 'nombre', 'Se lo presto a la empresa'),
+                                                              jsonb_build_object('k', 'ingresos/otro_ingreso', 'nombre', 'Es de la empresa (otro ingreso del negocio)'))
+                                       else '[]'::jsonb end);
+  end if;
   perform set_config('mx_bandeja.escribe', 'bandeja_dimelo', true);
   update bandeja_dimelo
@@ línea 8806 de c17-bandeja.sql @f9f287b @@
   values (v_id, p_movimiento, v_frase, coalesce(p_grupo, false), p_modelo, p_effort, nullif(btrim(coalesce(p_prompt_version, '')), ''),
           fn_bandeja_sin_datos_jsonb(p_entrada), p_salida,
-          case when v_est = 'pendiente' then v_acc end, case when v_est = 'pendiente' then v_dat end,
+          case when v_est = 'pendiente' then v_acc end,
+          case when v_est = 'pendiente' then v_dat when v_resp is not null then jsonb_build_object('respuestas', v_resp) end,
           case when v_est = 'pendiente' then v->>'texto' end, v_exp, v_falta, v_rec, v_est, coalesce(v_cent, 0),
           -- (falta_de_la_ia se guarda aquí: la tarjeta lo sigue diciendo —«La IA dice»— cuando la Bandeja se lee otra vez)
           coalesce(p_usage, '{}'::jsonb) || jsonb_strip_nulls(jsonb_build_object('error', left(p_error, 300),
-                                                                                 'falta_de_la_ia', case when v_de_ia then true end)), p_dueno);
+                                                                                 'falta_de_la_ia', case when v_de_ia then true end,
+                                                                                 'de_la_base', case when v_base then true end, 'choque', coalesce(v_choque, case when v_cual then 'personal' end))), p_dueno);
   perform set_config('mx_bandeja.escribe', '', true);
   return jsonb_strip_nulls(jsonb_build_object(
     'dimelo_id', v_id, 'movimiento_id', p_movimiento, 'estado', v_est, 'accion', case when v_est = 'pendiente' then v_acc end,
     'datos', case when v_est = 'pendiente' then v_dat end, 'texto', case when v_est = 'pendiente' then v->>'texto' end,
-    'porque', v_exp, 'falta', v_falta, 'falta_de_la_ia', case when v_de_ia then true end,
+    'porque', v_exp, 'falta', v_falta, 'falta_de_la_ia', case when v_de_ia then true end, 'respuestas', v_resp,
     'pide_obra', case when v_est = 'pendiente' then v->'pide_obra' end,
     -- (lo que el banco pide para esa opción y no es el motivo: el capital y el interés de una cuota; se mandan al aprobar)

--- f9f287b: fn_bandeja_aprobar (empieza en la línea 8847 de docs/conta/c17-bandeja.sql)
+++ C-F45: fn_bandeja_aprobar
@@ línea 8892 de c17-bandeja.sql @f9f287b @@
   if not coalesce((r->>'hecho')::boolean, false) and coalesce((r->>'pide_motivo')::boolean, false) and r ? 'freno'
      and not (r ? 'sugerido') and nullif(btrim(q.frase), '') is not null then
-    if not coalesce((r->>'propio')::boolean, false)
+    if not coalesce((r->>'propio')::boolean, false) and not coalesce((r->>'exacto')::boolean, false)
        and (coalesce((r->>'flojo')::boolean, false) or q.accion in ('aporte', 'otro_ingreso')
             or (q.accion = 'personal' and (select mb.monto from movimientos_banco mb where mb.id = q.movimiento_id) > 0)) then
```
