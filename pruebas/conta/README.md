# Banco de pruebas local de la contabilidad

Un Postgres local que se comporta como el Supabase de producción en lo que
importa para los libros: roles, RLS, privilegios por defecto, `auth.uid()` y
las tablas y triggers reales. Aquí se prueban los `docs/conta/c*.sql` **antes**
de que Edgar los pegue. **Nunca** se conecta a `*.supabase.co`.

| Archivo | Qué es |
|---|---|
| `00-shim-supabase.sql` | Lo que Supabase trae de fábrica: roles `anon`, `authenticated`, `service_role` y `editor_sql`; esquemas `auth` (con `auth.mfa_factors`, la tabla del segundo factor), `extensions` (pgcrypto, uuid-ossp) y `net` (stub); privilegios por defecto. Lo corre el superusuario. |
| `01-replica-esquema.sql` | Las 22 tablas que tocan los libros (con `eventos`, el calendario, que la bandeja del banco de c6 lee), con columnas **idénticas** a producción (generadas desde `esquema-columnas-23sep.json`), `es_dueno()`, `es_activo()`, los triggers existentes, RLS con las policies reales y la vista `recibos_equipo`. |
| `02-semilla.sql` | Datos de prueba con ids fijos (abajo), con valores que producción admite. |
| `02b-restricciones-produccion.sql` | Lo que producción tiene y el banco no tenía, leído el 24-sep: las `id` GENERATED ALWAYS de 13 tablas, los CHECK de valores (recibos: 7 categorías y 5 formas de pago; horas: más de 0 y hasta 16), el UNIQUE de facturas y las llaves foráneas. `correr.sh` lo carga después de la semilla. |
| `c0-banco-pruebas.sql` | El banco se prueba a sí mismo: 18 comprobaciones. **También es el molde** para los `c*-pruebas.sql`. |
| `correr.sh` | Crea una base, carga 00-01-02 y los archivos que le pases. |
| `editor-cortado.py` | (14-dic, C-F39) Un archivo `.sql` mandado **como lo manda el SQL Editor de Supabase**: todo en UNA petición (un solo mensaje Query del protocolo simple, una sola transacción), no sentencia a sentencia como `psql -1 -f`. Habla el protocolo a mano (SCRAM-SHA-256, sin bibliotecas), como `editor_sql` por TCP. Sin segundos, espera al final y dice cuándo llegó cada cosa y si llegó algo ANTES del `commit` del archivo (lo bueno: `ANTES_DE_CONFIRMAR 0`); con segundos, a esos segundos **cierra la conexión de golpe**, como el editor cuando deja de esperar a los 3 minutos, y dice el pid del servidor para mirar después si la corrida guardó su tabla `pruebas.cN_resultado`. `python3 -I pruebas/conta/editor-cortado.py <bd> <archivo.sql> [segundos]`. Con él se vio el fallo del 11-dic (c11-pruebas cortada a los 15 s: el servidor dice «could not send data to client» y la tabla sigue siendo la de la corrida anterior) y que desde el 14-dic las cinco suites largas (c9, c10, c11, c16 y c17) guardan su tabla aunque se corte la conexión. |
| `rutinas-lentas.sql` | (14-dic, C-F39) **La base lenta**, solo en una copia cuyo nombre lleve «lento»: las rutinas que cortan por reloj (la que registra sola de la Bandeja, sus recibos, un grupo, deshacer una tanda, y la de la cuadrilla de c10) se mudan al esquema `lento` y en su sitio queda una igual que duerme lo que diga la sesión antes de cada cargo (`PGOPTIONS='-c lento.hacer_s=3.1 -c lento.recibos_s=1.6 -c lento.deshacer_s=3.1'` para c17, `-c lento.jornal_s=3.1` para c10; sin decir nada, 0 s). `-c lento.que=bandeja` o `jornal` al pegarlo hace solo lo de esa capa (c10-pruebas mira el catálogo del banco). Así cada llamada no llega a todo, como en producción el 11-dic. Con el c17-pruebas y el c10-pruebas de antes, fallaban la 17, 18, 27, 29, 33, 35, 36, 44, 54, 66, 73 y 76 de c17 y la 68, 71, 74, 80, 81, 83 y 84 de c10; con los del 14-dic, que llaman a la rutina como la pantalla, pasan todas. |
| `c6-ajeno.sh`, `c6-ajeno.py` | (20-dic, C-F41 lote 3) **La búsqueda de «lo ajeno» del control del banco, por el camino corto, dice lo mismo que la de antes.** `PGPORT=5433 ./c6-ajeno.sh <plantilla con la c6 de hoy> [bd]` copia la plantilla, pone al lado la `fn_banco_control` del árbol de antes (de git, `ANTES=678bef1`, con otro nombre) y compara todas las filas de las dos, letra por letra, en 108 escenas del catálogo que se crean y se deshacen (una SECURITY DEFINER que lee el banco directo, por una cadena de ayudas, por una vista, por dependencia, en mayúsculas; lo que no cuenta; triggers, reglas y vistas ajenas; 40 grafos de llamadas al azar con semilla fija). Sale 0 si todas son iguales. Solo usa el catálogo, ningún dato. Ver «La lentitud, lote 3 de la base (20-dic)», abajo. |
| `qfx2sql.py` | Envuelve un archivo OFX/QFX del banco o de la tarjeta (Chase, Amex) en el SQL que se pega en el SQL Editor mientras no hay pantalla del banco: `fn_banco_importar_ofx` con el archivo entero, `fn_banco_casar_todo` y el resumen de `v_banco_saldos`. `python3 -I qfx2sql.py <archivo.qfx> <salida.sql> [--cuenta 1010] [--nombre …]`; `--cuenta` solo la primera vez de un banco (la tarjeta la dice su número, dado de alta en `tarjetas`). |
| `pantalla.js` | La pantalla del banco (`js/conta.js`) en Chromium con la base simulada (el `fetch` a Supabase interceptado; datos inventados con la forma de las vistas de c4, de c6 y de c7; la función de borde `plaid`, Plaid Link y el segundo factor de Supabase Auth también simulados): 130 comprobaciones —quién ve la entrada, el control antes de pintar y su rojo, el importador y el bucle de «Casar», cada botón de la bandeja con sus argumentos y su motivo, conciliar y confirmar, «←», la tarjeta de Plaid (el enlace a la política de privacidad, fijar a qué cuenta va cada cuenta del banco con sus opciones, el freno SIN_FIJAR en amarillo, «Sincronizar ahora» y su cuenta, «Conectar un banco» con Plaid Link y el canje, «Desconectar» con su motivo, y «sin instalar» cuando c7 no está en la base sin tumbar lo demás), el código del teléfono (la tarjeta «no activo» con Plaid apagado, activar con el QR y la clave, el código equivocado, el bueno deja la sesión en aal2 y enciende Plaid, quitarlo, y una sesión guardada sin el código que pide los 6 dígitos antes de arrancar), sin señal, y la pestaña «Estados» de c4 con un octubre inventado que cuadra (la apertura al 30-sep y ocho asientos; activo 44.000 = pasivo 24.000 + capital 20.000; resultado 8.000): los chips de período en palabras (sin «Hoy» fuera del balance, el mes futuro tras «Más períodos», el mes de hoy preseleccionado por la regla), `fn_estados_control` con las vistas de cada tarjeta y sus rojos (el control que no cuadra, el conteo distinto, la apertura sin postear, el «Sigue» del tope por reloj que se vuelve a pedir y el que nunca termina en 6 llamadas, «solo dueño» con 42501, el balance descuadrado, el mayor que no termina donde dice la balanza, una vista que no existe), el estado de resultados (KPI, orden, «—» sin mes anterior, variaciones con su sentido y el «−» tipográfico), el balance (franja del cuadre, «Hoy» que cae al mes en las demás), la balanza → el mayor (saldo corrido, el saldo que trae en su lado, un ajuste del CPA de otro ejercicio sin fila en la balanza) → el asiento (la obra con su nombre) → el papel (la foto firmada en Storage, el rastro roto y Storage sin contestar), «←» tres veces, el flujo por los dos métodos sin releer, la comparación con QuickBooks (pastillas Igual/Explicada/Centavos/Por explicar/Sin mapeo, «como QuickBooks»), los vacíos legítimos (0 = 0: sin balanza de QuickBooks, la marcha en paralelo terminada, el año y la apertura), la carrera de dos clics, sin señal y el teléfono a 390 px (resultados, asiento y mayor apilados, la balanza que desplaza dentro de su tarjeta con su columna pegajosa estrecha, los períodos que envuelven en la computadora)—. `NODE_PATH=/opt/node22/lib/node_modules node pruebas/conta/pantalla.js`; con `--fotos` guarda capturas en el temporal del sistema (o en `FOTOS_DIR`). (5-dic, paquete A de C-P3: con `SOLO=c11`, **108 ✓**; entera, **1504 ✓ y 0 ✗**, «Todo en orden», unos 13 minutos. El WIP usa un HOY fingido, `W_HOY` el 15-nov. `pantalla-f12.json`, `-f15` y `-f16` se recapturaron sobre g16a con HOY fingido el 15-nov: sus capturadores `f12-capturar.js`, `f15-capturar.js` y `f16-capturar.js` usan g16a por defecto, `HOY=` cambia el día y `now()` no se finge; `f16-semilla.sql` da de alta la tarjeta Gold. La base simulada de facturas lleva una copia en JS del detector del español de c11, `fn_emision_parece_espanol`: quita webs y correos con dominio, cuenta las tres palabras sueltas con su excepción de los nombres, «de la» con minúscula, y la regla de las MAYÚSCULAS con `F_ESP_ALSE`, por la que «AL» y «SE» no cuentan detrás de un calibre de aluminio ni del aislante «-2», ni «SE» delante de una cifra o de una calle. La escena de c11 comprueba cada regla y la forma entera de la regla de las MAYÚSCULAS contra `c11-emision.sql`, así que si el detector cambia y su copia no, sale ✗.) (9-dic: dos escenas sueltas más. `SOLO=cp23`, el trimestre y el porcentaje de cada renglón de C-P23, en la computadora y a 390 px; `SOLO=f16`, el tablero de la portada: las acciones, «Qué atender», las tarjetas, la marca del libro de C-D7, las semanas que cubre el dinero de C-D8 y las dos mitades de C-F22. Cada captura lleva la huella de las capas con las que se sacó y la entera la compara con la del árbol: después de cambiar c3, c6, c9, c10, c15 o c16, como el 9-dic, hay que volver a capturar `pantalla-f12.json`, `-f15` y `-f16` (y `-f19` después de c17 o c18), o sale ✗ y dice cuál. El 9-dic, con las de 73e470e sin recapturar, la entera dio 1586 ✓ y 4 ✗, las cuatro de esas capturas; con las tres recapturadas, **1590 ✓ y 0 ✗**, «Todo en orden», 13 minutos.) (23-dic, C-F45: una escena suelta más, `SOLO=cf45`: «es mío, no de la empresa» en un depósito —la lista, la memoria, lo exacto que frena, las respuestas del «Dímelo»— y la etiqueta «obra:» de la tarjeta, que dice la obra de lo que la tarjeta propone; la entera la corre al final. `SOLO=cf45antes` NO va en la entera: se corre en una copia del árbol que lleve el `js/conta.js` publicado antes de C-F45, y comprueba que con la base de hoy esa pantalla no registra nada mal. El 23-dic, la entera: **1839 ✓ y 0 ✗**, «Todo en orden», 21 minutos.) (23-dic, revisión de la entrega única: una escena suelta más, `SOLO=rev23`, 30 comprobaciones: la casilla de los gastos sin foto en los ajustes de la Bandeja, el titular cuando un cuadre está en rojo, los botones sin el código del teléfono, la negativa de la base al unir y lo que la rutina no pudo registrar; con el `js/conta.js` de antes de esa revisión, 8 bien y 13 mal. La entera la corre también: **1869 ✓ y 0 ✗**, en la rama y en el árbol que se publica —el de `main` con esta pantalla—. El mismo archivo sirve en los dos árboles: lee el último aviso de la app con una mirilla, porque en `main` el aviso en rojo se queda hasta «Entendido». Con la base de hoy el bloque de lo recordado, `#ct-bn-mem`, sale siempre, porque lleva la casilla: que no haya nada recordado se mira con `nadaRecordado(p)`.) |
| `plaid-simulado.mjs` | Un Plaid de mentira para probar la función de borde sin internet: la API 2020-09-14 en lo que la función usa (link token, canje, cuentas, institución, `/transactions/sync` con dos páginas y una «ronda 2» con una quitada, una modificada y dos nuevas, `/item/remove`) y tres mandos de prueba (`__ronda2`, `__fallar_sync`, `__estado`). Datos inventados con la forma del Sandbox: un banco con una cuenta corriente ····4392 y una tarjeta ····1007. `node pruebas/conta/plaid-simulado.mjs [puerto=8890]`. |
| `plaid-e2e.mjs` | La función de borde `plaid` (`supabase/functions/plaid/index.ts`) de punta a punta, sin internet: construye una base (c1..c6, el Vault simulado de `pruebas/seguridad/00-vault-shim.sql`, c7 y la tarjeta ····1007), arranca el Plaid simulado y la función en Deno contra esa base (`MXP_BANCO_PG`, `PLAID_BASE_URL`) y comprueba 48 cosas: quién puede llamar (sin sesión 401, el equipo 403, la rutina con otro secreto 401), fijar la cuenta por la función (el equipo 403, una tarjeta a un banco 409, el dueño sí; y `fn_plaid_cuenta_fijar` no se ejecuta por PostgREST), el link token (productos, días, redirect, webhook, el dueño como usuario), canjear (la conexión activa, la tarjeta propuesta por sus 4 últimos, el token en Vault y nunca en la tabla), **el freno SIN_FIJAR** (con una cuenta sin fijar no se pide nada a Plaid y el cursor no avanza), la primera sincronización (dos páginas, 7 entran y la pendiente no, en nombre del dueño con `importado_rol` el de la conexión, los dos archivos con su saldo, los saldos en el resultado), la ronda 2 por la rutina (dos nuevas, la modificada entra como posible duplicado, la quitada que nunca había entrado solo deja su aviso), el error del banco (`ITEM_LOGIN_REQUIRED` → 502, «hay que reconectar», el link token de reconexión lleva el access token, al volver bien el error se limpia), el webhook (sincroniza esa conexión, ignora un item desconocido o desconectado, anota `ITEM/ERROR`) desconectar (`/item/remove`, el token fuera de Vault, lo importado se queda en el libro), y al final que los controles de c2 y c6 siguen en verde y que ninguna `fn_plaid_*` es ejecutable por la API. La función entra a la base con `MXP_DB_URL` (en Supabase, `SUPABASE_DB_URL`). `DENO_DIR=… node pruebas/conta/plaid-e2e.mjs [bd=plaid17] [puerto_pg=5433]`; `CONSERVAR=1` deja la base; `SIN_CONSTRUIR=1` usa una que ya existe. Necesita `deno` (`DENO`, o `/opt/node22/bin/deno`) con `npm:postgres` y `npm:@supabase/supabase-js` en su caché. |
| `bandeja-e2e.mjs` | La acción «dimelo» de la función de borde `contador` (`supabase/functions/contador/index.ts`) de punta a punta, sin internet: la función de verdad corre en Node contra el banco de pruebas (c1…c16, c17 y c18) y contra `contador-simulado.mjs` (la IA de mentira, que comprueba el contrato de la petición: el modelo, el esfuerzo, el esquema con la lista cerrada, el caché del prefijo). **44 comprobaciones** (B17-01…B17-44; de la 32 a la 38, las de la tercera vuelta: el depósito que el banco dice de un prestamista —o del propio Edgar— va a la IA como dato y la base no lo deja entrar como el cobro de un cliente; la máscara no deja pasar un correo ni un número partidos por un salto de línea; una respuesta de la IA con un carácter nulo, o que la base no puede guardar, no pierde su gasto ni su rastro; los enlaces que la IA repita salen quitados y lo que le falta, marcado como suyo; y el freno que aparece al aprobar devuelve la frase de Edgar —cuarta vuelta: como EJEMPLO, no escrita en la caja del porqué—; y de la 39 a la 41, las de la cuarta: lo que SALE hacia un prestamista va a la IA como dato y con su regla en las instrucciones —es la cuota de un préstamo—, y si aun así la IA lo propone como un gasto de intereses, aprobarlo frena con el freno de la Bandeja y nada se recuerda; y la máscara tapa un correo partido por un espacio alrededor de la arroba): la frase y el texto del banco tapados antes de salir, las instrucciones fijas en el prefijo y los datos aparte (también lo que Edgar ya enseñó, que lleva nombres que escribió el banco), el tope de salida propio del «Dímelo» (16 000), la lista cerrada, la inyección en la frase de Edgar y EN LA DESCRIPCIÓN DEL BANCO con una acción VÁLIDA (la IA «obedece» y contesta algo que la base acepta: queda como propuesta, nunca en el libro ni en la memoria sin el toque de Edgar), una acción inventada, el lote del procesador, el préstamo (sin que la frase haga de motivo), lo que falta en llano, el freno por un recibo ya subido (la frase no lo levanta; su porqué con la huella, sí), la opción del banco que cambia entre guardar y aprobar (caduca), la comisión de un Zelle (no se propone), el gasto anotado contra el tope y el tope gastado (ni un token). `node pruebas/conta/bandeja-e2e.mjs [bd] [puerto]`. (5-dic, C-F3: la B17-44 es el botón de antes por la función de borde de verdad. Desde el 5-dic, paquete A de C-P3, la semilla le da a la obra NCH un estimado con la retención pactada, y su factura 1102 vuelve a esperar en los puentes: da **44/44** con el c3 de antes y con el de hoy, marca 2026120301.) |
| `facturas-e2e.mjs` | La función de borde `facturas` (`supabase/functions/facturas/index.ts` y `pdf.ts`) de punta a punta, sin internet. La función corre contra el banco de pruebas por una API como la de Supabase: una PostgREST, un Storage y un Auth de mentira que corren cada llamada en la base como `authenticated`, con las RLS, `es_dueno()` y las funciones de c11 de verdad. También corren la función `stripe` de p1 de verdad, el Stripe simulado y un Resend de mentira. **72 comprobaciones** (F01–F60, con F41b, F44d y F50b; **73** con `FACTURAS_ANTES`, que cambia el renglón de «omitidas» por la F57 y la F57b): quién puede llamarla y «salud», también por GET; el PDF de una factura emitida (el enlace solo por cuenta de banco, el archivo en el bucket con su sha256, lo que dice por dentro); el correo (lo que recibe Resend, el reenvío, Resend caído, el correo que sale y no se apunta); Stripe que no deja restringir el enlace; la factura de la retención, una anulada y un borrador; ninguna llave en ninguna respuesta; de la F40 a la F46b, lo del paquete A del 5-dic: el remitente de los Ajustes, mandar sin enlace de pago, el «Milestone» y la unidad en inglés; de la F47 a la F60, lo del 26-dic (C-P3): un Enter en las notas, en el «How to pay» o en los términos es un renglón nuevo en el PDF y no un «?» (LF, CRLF y los otros saltos); lo invisible se quita y los acentos en dos piezas salen enteros; los símbolos que la letra de la factura no sabe escribir salen «?» y la función avisa de cuántos y cuáles; unas notas que no caben en una hoja siguen en la siguiente; «Volver a hacer el PDF» de una factura emitida antes con un Enter da un archivo limpio; y la factura de siempre es el mismo archivo que antes, byte a byte (F56). La F59 y la F60 son de la segunda ronda: el selector que el teclado del teléfono pega a los emojis (U+FE0F y U+FE0E) se quita sin dejar un «?» de más ni aparecer en el aviso (y se quita DESPUÉS de la NFC: uno metido entre una letra y su acento suelto da «e?», contado, como avisa la pantalla), y unas notas en las que no queda texto (solo Enter, espacios o caracteres que no se ven) no pintan el bloque «Notes», ni su título. Con `FACTURAS_ANTES=<carpeta con el index.ts y el pdf.ts de antes>` (sacados con `git show <commit>:supabase/functions/facturas/…`) la compara además con la función de antes de verdad (F57 y F57b). La F58 repite en Deno lo de los símbolos, lo de los selectores y lo de las notas sin texto. Con Deno detrás de un proxy conviene `DENO_NO_UPDATE_CHECK=1`. La F36 y la F37 corren la misma función en Deno (el binario de `DENO`, o `/opt/node22/bin/deno`) y comprueban que da el mismo PDF, byte a byte. `node pruebas/conta/facturas-e2e.mjs <bd> <plantilla>`. |
| `f19-semilla.sql` · `f19-capturar.js` · `pantalla-f19.json` | La base simulada de la Bandeja nueva (c17) y de las cuentas en inglés (c18) que usa `pantalla.js`, **sacada del banco**: la semilla (treinta y cinco movimientos inventados, «ZZ…»: comercios, un prestamista, dos depósitos de un procesador de tarjetas —uno con dos facturas y su tarifa—, el Zelle de una LLC, el cajero, cuotas e intereses, el pago de la tarjeta, un movimiento a la reserva que el banco no reconoce como traspaso, dos cargos de la ciudad que no son lo mismo —y que, tercera vuelta, ya no forman grupo—, dinero a una cuenta que la app no conoce, una tarjeta de obra con tres compras cuyos recibos llegan después y, tercera vuelta, un cuarto cargo de Home Depot en un día sin horas, tres cargos con una propuesta pendiente de la IA de antes —un gasto general, algo personal y un gasto de obra con su obra firme: los dos de la ferretería forman un grupo mezclado— y un comercio cuyo nombre es una sola palabra de 47 letras) y el capturador, que le pide a la base, como el dueño, lo que la pantalla pide —`fn_bandeja_leer`, cada «Así es» en una transacción que se deshace y cómo queda la Bandeja después, la cadena de lo que entra solo, los GUIONES de la segunda vuelta (el recibo que llega después, una decisión por grupo que se deshace entera, lo ya contestado que se toca otra vez, el freno del banco con su huella por «Más opciones» y por el «Dímelo»), lo que el «Dímelo» guarda, aprobar y rechazar, y el paquete fiscal con el 1120, con el 1120-S, confirmado y el de un año que la app no lleva; y, tercera vuelta, LA LECTURA POR PARTES (la Bandeja leída con el reloj corto y las partes que la pantalla pide con `{ids}`), el recibo que llega después SIN cambiar nada solo (los tres esperan), un grupo que no entra entero, deshacer una decisión por grupo que dejó «que entre solo» (se apaga, o no, y el cargo siguiente espera), la tarifa de un procesador que se olvida, las tres propuestas de la IA de antes aprobadas por su puerta, anotadas por la Bandeja y deshechas, un grupo decidido como lo que la IA de antes proponía para uno de sus cargos (la base dice cuál proponía lo mismo), y el paquete del año con una comida ya en el libro (su nota de «solo la mitad es deducible» en el renglón de la cuenta); y, cuarta vuelta, seis guiones más y dos capturas: el recibo que llega después EN EL OTRO ORDEN («es su recibo» en la primera de dos compras iguales: la otra deja de esperar), el pago de la tarjeta con UNA SEGUNDA TARJETA del mismo banco dada de alta (la tarjeta pregunta cuál: `elige`; un guion puede cambiar la fila de un movimiento que ya esperaba, y va en `nuevas`), un botón de «Lo que dice el banco» validado y registrado POR LA BANDEJA (el Zelle que paga entera una factura sin marcar: queda cobrada en Proyectos), deshacer para corregir (lo deshecho no se propone otra vez; con «olvida», lo recordado se da de baja), el depósito y el cargo de un PRESTAMISTA (el depósito no ofrece cobrarlo; el cargo, registrado como un gasto, frena), lo registrado por el camino de antes («Otra cosa…») y anotado después (`fn_bandeja_anotar` con «mas»), y el paquete del AÑO SIGUIENTE (la balanza con el renglón del resultado de años anteriores y sus totales en cero)— y lo escribe en el JSON con la huella de c17, c18 y la semilla (`pantalla.js` las compara: si alguno cambia, hay que volver a capturar). `node pruebas/conta/f19-capturar.js <bd> [plantilla=g16a]`. (Quinta vuelta) cinco guiones más: el botón del banco por SU NÚMERO EN LA BASE (el dinero a una cuenta que la app no conoce: la pantalla esconde la primera opción, la de la cuenta de Stripe) y la opción de al lado (el segundo candado), «Es otro movimiento» (dos peajes iguales), el cobro anotado con el Zelle al que le falta poco, y el abono en la tarjeta. OJO: lo que c10 contesta al Zelle de la cuadrilla depende del DÍA DE LA SEMANA en que se captura (las horas de la semilla van «hace 6 días» y el Zelle «hace 4»); la comprobación de la escena vale con las dos respuestas. En `pantalla.js`, solo esa escena: `SOLO=f19 node pruebas/conta/pantalla.js` (244 comprobaciones; dos son del 27-nov, C-F2: un monto escrito con un espacio dentro no se manda —en la casilla de los intereses de la línea y en la forma de antes, con el capital y el interés de una cuota— y lo que se manda va limpio). `f19-parte.js` (tercera vuelta) es lo que la base contesta cuando se le piden unas tarjetas (`{ids}`), sacado de su lectura entera de ese momento: el capturador comprueba contra el banco, en cada acción suelta, que es exactamente lo mismo, y `pantalla.js` contesta con ello las lecturas por partes. (5-dic, C-F3: el capturador pega también `c8-contador.sql`; `SOLO=f19 pantalla.js` pasa de 244 a 246.) (14-dic, C-F29: `pantalla-f19.json` recapturado con la c17 de la marca 2026121401 —la semilla no trae ningún cargo al que la base deje de proponerle la obra de ese día, así que lo capturado es lo mismo salvo ids, fechas y huellas—, y dos comprobaciones más en la escena: EL GRUPO SIN «LA DEL DÍA DE CADA UNO», cuando la base dice `falta_obra` en el grupo —a alguna de sus compras no se le propone la obra de ese día—, con su recomendación y sin ella (eligiendo «Material»): la obra se pide para todos y no se habla de la cuadrilla. Para eso la base de mentira da el grupo de Home Depot así con `estado.c17SinDia`; lo que la base contesta de verdad lo comprueba c17-pruebas, la 94. Con el `js/conta.js` de antes fallan esas dos. `SOLO=f19`: **256 ✓**; entera, **1593 ✓ y 0 ✗**, «Todo en orden». Revisión del mismo día: recapturado otra vez con la c17 revisada; la base de mentira da el grupo de Home Depot como lo da la base en cada caso (`todos`: a ninguna le pondría la obra; `sin_rec`; `uno`: solo a una no se le propone, y el grupo sigue con «la del día de cada uno»; `mirando`: una todavía pensando), y dos comprobaciones más: con una sola compra así el grupo sigue ofreciendo «la del día» y la lista dice cuál se queda y por qué; y la compra que la base todavía mira dice «todavía lo estoy mirando». Con el `js/conta.js` de la primera versión fallan esas dos. `SOLO=f19`: **258 ✓**; entera, **1595 ✓ y 0 ✗**, «Todo en orden».) (14-dic, C-F31: `pantalla-f19.json` recapturado con la c17 de la marca 2026121402 y un guion más, `esperan`: la regla de Netflix «que lo siguiente entre solo» puesta con cargos suyos ya esperando, «Aplicar a los que esperan» llamado con uno por llamada —la base corta y dice «sigue»— y otra vez con su tanda y desde donde se quedó, y deshacer esa tanda. Cinco comprobaciones más en la escena: la regla lo ofrece en «Lo que recuerdo» (y su titular cuenta los que esperan) y el grupo de ese comercio también; el botón primero dice lo que va a pasar (con «Cancelar»); con el «Sí», la rutina con la clave de la regla y otra vez con su tanda; lo que entró y lo que se quedó, con su porqué, escrito junto a la regla; y se deshace entera. Lo que la base contesta de verdad lo comprueba c17-pruebas, la 101 a la 103. Con el `js/conta.js` de antes fallan esas cinco: `SOLO=f19`, 260 ✓ y 5 ✗. Con el de hoy, `SOLO=f19`: **265 ✓**; entera, **1602 ✓ y 0 ✗**, «Todo en orden».) (14-dic, C-F30: `pantalla-f19.json` recapturado con la c17 de la marca 2026121403 y, en `f30`, lo que la base dice de la compra de Home Depot que pide su obra repartida entre dos obras —las partes que suman el cargo y unas que no: lo que falta— y a la bodega, y dos acciones sueltas, `repartir_hd3` y `bodega_hd3` (su firma lleva las partes o la cuenta). La base de mentira da esa compra como la da la base cuando el cargo NO CABE en la obra que se iba a proponer (`estado.c17Grande`: sin obra, el porqué con la razón y las salidas, `grande` con la bodega). Diez comprobaciones más en la escena: la tarjeta marca su porqué y ofrece «Repartir entre obras» y «Material en bodega»; repartir abre dos renglones y esconde la obra sola; sin las partes no llama a nada; mientras se escribe, la BASE dice lo que falta y lo que registraría; «Así es» manda las partes sin una obra sola; «Material en bodega» pregunta a la base y enseña su «Así es» sin «que entre solo» y con «Recordarlo» sin marcar, y lo registra sin obra; sin `grande`, un gasto de obra ofrece repartir y la gasolina nada; y en el teléfono (390 px) tres renglones caben en la tarjeta, de dedo y a 16 px. Lo que la base contesta de verdad lo comprueba c17-pruebas, de la 104 a la 109. Con el `js/conta.js` de antes falla la primera y el arnés se cae en la segunda (no hay botón que tocar). Con el de hoy, `SOLO=f19`: **275 ✓**; entera, **1612 ✓ y 0 ✗**, «Todo en orden». Revisión del mismo día: recapturado con la c17 revisada (la misma marca), y `estado.c17Grande` puede ser también `prov` (la misma compra, con su obra y el «Ojo» de un proveedor con recibos a su cuenta sin pagar) o `sub` (la tarjeta de un PAGO A UN SUBCONTRATISTA que trae `grande` con la bodega, como lo mandaba la base de la primera versión). Dos comprobaciones más: el «Ojo» sale marcado (`data-bn-ojo`), sin la bodega; y el pago a un subcontratista que no cabe pide su obra y dice por qué, sin «Material en bodega» ni «Repartir entre obras». Lo que la base contesta de verdad lo comprueba c17-pruebas, la 110 y la 111. Con el `js/conta.js` de la primera versión fallan esas dos: `SOLO=f19`, 275 ✓ y 2 ✗. Con el de hoy, `SOLO=f19`: **277 ✓**; entera, **1614 ✓ y 0 ✗**, «Todo en orden».) (14-dic, C-F29, tercera revisión: `pantalla-f19.json` recapturado con la c17 de hoy —la semilla no trae un grupo sin recomendación en un día con la cuadrilla, así que lo capturado es lo mismo salvo ids, fechas y huellas—, y la base de mentira da el grupo de Home Depot «sin recomendación» (`estado.c17SinDia = 'sin_rec'`) como lo da la base desde esta revisión: sus tarjetas tampoco traen recomendación, y el grupo, `falta_obra`. Antes conservaba la recomendación de cada tarjeta y ponía `falta_obra` a mano, algo que la base de entonces no daba nunca; lo que la base contesta de verdad lo comprueba c17-pruebas, la 112. `SOLO=f19`: **277 ✓**; entera, **1614 ✓ y 0 ✗**, «Todo en orden».) (23-dic, C-F44) CINCO GUIONES MÁS, los del gasto de Operaciones sin foto cuyo cargo YA estaba registrado: `enbanco` (la rutina lo une sin mover el libro y lo devuelve en `unidos`; «Separar», con su porqué; la rutina no lo une otra vez; y «Quitar» lo dicho), `enbanco_obra` (el gasto dice una obra y el registro otra: no se unen solos, sale el aviso con sus tres botones y «Vale lo del gasto: corrige el registro» registra el cargo otra vez con lo del gasto), `enbanco_no` (el mismo aviso contestado «Son dos compras», con su porqué: ni se unen ni se pregunta otra vez), `enbanco_foto` (separar un gasto unido que ya tiene su foto: entra al libro en ese momento, como otra compra; su cargo es de la tarjeta de obra de la semilla, la única forma de pago que la semilla tiene reconocida) y `enbanco_cual` (el gasto que cuadra con un cargo ya registrado y con otro pendiente: la tarjeta del pendiente pregunta, y «Es el que ya registré» lo une). Cada paso guarda lo que la base contesta (`fn_bandeja_unir`, la rutina) y cómo queda la Bandeja, y el capturador se detiene si algo no sale como se espera. La lectura por partes no trae `en_banco` (`f19-parte.js` lo quita, como la base). (23-dic, C-F45: «es mío, no de la empresa» en un depósito) Cinco guiones más, con sus depósitos inventados (se deshacen al acabar cada uno): `cf45` (elegido en la lista con su línea entra en UNA llamada, y el siguiente depósito de esa persona sale propuesto de memoria y entra con un toque), `cf45_exacto` (hay una factura por ese monto justo: la tarjeta lo avisa arriba, «Así es» frena con el «Ojo» y pide escribir el porqué), `cf45_dimelo` (la IA pregunta: la base no deja nada listo y da las tres respuestas que la tarjeta enseña como botones; se registra desde la lista), `cf45_dev` (la devolución de algo suyo sigue en dos pasos, ahora con su `tipo`) y `cf45_antes` (lo que manda la pantalla publicada antes de este cambio, mandado a la base de hoy: sin `tipo`). De cada paso se guarda, además de lo que la base contesta, LA LLAMADA exacta (`cf45.hacer`: el movimiento, la acción, los datos y las opciones), y la base simulada de `pantalla.js` solo contesta a esa. La captura: 35 movimientos, 27 acciones sueltas, 36 guiones y 9 casos del «Dímelo». `SOLO=f19`: **324 ✓**; `SOLO=cf45`: **34 ✓**; entera, **1839 ✓ y 0 ✗**, «Todo en orden». (23-dic, revisión de la entrega única) Cinco guiones más, 41 en total: `enbanco_cambia` y `enbanco_tarde`, `casilla` y `casilla_apagada` (la de los gastos sin foto) y `cf45_corto` (el porqué de «Es mío» con una o dos letras). `SOLO=f19`: **325 ✓**. |
| `suma47-capturar.js` · `pantalla-suma47.json` | (24-dic, C-F47 a C-F50) La base simulada de la escena `SOLO=cf47` de `pantalla.js`, **sacada del banco** como la de f19: cinco etapas de la Bandeja (la última, la misma siembra con las capas de antes) y lo que la base contesta a cada toque. Si c17 cambia, se vuelve a correr: `node pruebas/conta/suma47-capturar.js <bd> [plantilla=g16a]`. |
| `c17-volumen.sh` | (Tercera vuelta) La Bandeja nueva con la Bandeja LLENA: sobre un clon con c17 y la semilla f19 carga 386 y después 1,007 pendientes inventados y mide, como el dueño por la API (cada llamada con su tope de 0.8 s, la décima parte del corte de Supabase, y los relojes a la décima parte: 250 ms la lectura, 300 ms lo demás): la lectura por partes (`faltan` → `{ids}` hasta que no falta ninguna), la lectura con el reloj de fábrica, decidir el grupo más grande y deshacer su tanda llamada a llamada (`sigue`), la rutina que registra sola con una regla del comercio de gasolina más grande (cuarta vuelta: los cargos que YA esperaban cuando se pone la regla no entran; entran los que se importan después), el control, y `c17-pruebas.sql` encima (78, con la Bandeja llena). (14-dic, C-F29, segunda revisión) Y LA BANDEJA DE UN CIERRE, antes de `c17-pruebas.sql`: sobre la de 1,000, la cuadrilla en una sola obra cada día del mes menos el domingo, uno de cada tres cargos de las tiendas y de la gasolina ya registrado (por la Bandeja y por el camino de antes) y la propuesta de la IA de antes con una cuenta de obra en lo que no la lleva; la lectura por partes con el mismo tope, las tiendas con su obra de ese día (nueve de cada diez o más, en los días con la cuadrilla) y lo de la IA de antes que no la lleva, ninguno (APPLE.COM/BILL, que no se reconoce por el nombre ni aquí se repite por el mismo monto, se informa aparte). (14-dic, C-F31) Y «APLICAR A LOS QUE ESPERAN» en la regla de la gasolina, después de la rutina: los que ya esperaban entran con el toque de Edgar, llamada a llamada como la pantalla (su tanda y desde donde se quedó), cada uno contestado y en una sola tanda, ninguna llamada de más de 0,8 s (el 14-dic: 16 en 2 llamadas con 390 pendientes y 44 en 4 con 1,011, la peor de 330 ms; «TODO BIEN», también c17-pruebas sobre la Bandeja llena). Acaba en «TODO BIEN» o dice qué se pasó. (14-dic, C-F30) Con el tope de la obra: lo mismo y c17-pruebas 109 de 109 encima (con la revisión del mismo día, 111 de 111); la lectura de la Bandeja de un cierre pasa a veces de 800 ms en su peor llamada, igual con la Bandeja de antes (medido alternando las dos: de 652 a 959 ms la de antes y de 624 a 964 esta), así que acaba en «ALGO FALLA» por esa sola línea; `CONSERVAR=1` deja la base y sus archivos para medir así. `PGPORT=5433 PGHOST=127.0.0.1 pruebas/conta/c17-volumen.sh <plantilla> [bd]`. (5-dic, C-F3: pega `c8-contador.sql` antes de c17; sin ella el cuadre 45 sale rojo.) (23-dic, cierre de C-F43) Y CON GASTOS DE OPERACIONES SIN FOTO: la semilla no traía ninguno, y con ninguno la regla del gasto sin foto sale por lo barato (el «TODO BIEN» no veía que con unos pocos la lectura se iba del tope). Ahora, después de la primera carga, siembra 31 gastos inventados anotados sin foto y 25 cargos para ellos (seis que cuadran solos; nueve que cuadran y se preguntan: dos gastos, dos cargos, fechado después, sin respaldo, la regla sin confirmar, un Zelle, otro recibo esperando, otro cargo ya registrado a mano; nueve a los que un gasto se les parece y no se une; y seis gastos sueltos), y todo lo de arriba se mide CON ellos, con los mismos topes. Además: las tarjetas de esos cargos salen con lo suyo en la lectura (15 o más); la regla calculada una vez para todos (`fn_bandeja_sin_foto_lote` y `fn_bandeja_sin_foto_de`, lo que la lectura enseña) dice, cargo a cargo, lo mismo que mirada de uno en uno (`fn_bandeja_sin_foto`, lo que se registra: 0 distintos) y cabe en el reloj de leer; y la rutina registra solos los que cuadran solos (6 de 6, contados aparte de los de la regla de la gasolina). Con la c17 de antes del cierre acaba en «ALGO FALLA» (el 23-dic: 8 líneas, entre ellas la peor llamada de leer, de 2,5 s con 1,035 pendientes y de 1,9 s en la Bandeja de un cierre); con la de hoy, «TODO BIEN» (45 líneas «ok») y `c17-pruebas.sql` 141 de 141 encima. (23-dic, C-F44) Y CON GASTOS CUYO CARGO YA ESTABA REGISTRADO: diez cargos más de la semilla se registran a mano antes de anotarse su gasto (once gastos: tres pares que el dueño une desde la semilla por `fn_bandeja_unir`, uno dicho «son dos compras», tres que dicen lo mismo y esperan a la rutina, uno registrado en otra obra, uno con otro CO y un cargo con dos gastos). Comprueba, con los dos tamaños, que la lectura entera trae sus cuatro renglones y sus cuatro avisos, que la regla nueva (`fn_bandeja_en_banco`) une sola tres y pregunta los demás, cada uno por lo suyo, y cabe en el reloj de leer (15 y 18 ms el 23-dic), y que la rutina une los tres sin un asiento de más y no deja ninguno por unir. Con la capa de hoy, a solas: «TODO BIEN», 53 líneas «ok», con los topes de siempre (4 llamadas con 414 pendientes, la peor de 348 ms; 10 con 1,035, la peor de 508 ms; el cierre, la peor de 613 ms) y `c17-pruebas.sql` 151 de 151 encima. (24-dic, revisión de la entrega única) SON SEIS, NI UNO MENOS: el banco «nombra» al comercio solo si es el mismo nombre, entero; dos proveedores de la semilla (U3 y U5), anotados sin el «ZZ» con que los escribe el banco, dejaron de cuadrar solos y el guion no lo veía (pedía «4 o más»). Se anotan como los escribe el banco y se exigen los seis. Con esa Bandeja llena, `c17-pruebas.sql` da 188 de 188 encima. (24-dic, segunda revisión, y la tercera: hoy son 207; la semilla nombra las tiendas como las escribe el banco, porque los 4 últimos ya no bastan.) LOS TIEMPOS VAN JUSTOS: el 24-dic, con la máquina compartida, dos corridas de siete acabaron en «TODO BIEN» y cinco en «ALGO FALLA», las cinco solo por el reloj (la peor llamada de leer de un cierre, entre 785 y 1.229 ms; el tope es 800). No se subió ningún tope. Qué se midió, abajo, en «La revisión de la entrega única». (24-dic, C-F47) Dos montajes más, con el cargo que es la suma de varios gastos: muchos gastos de la misma tienda el mismo día, y el mismo número de factura en muchos recibos. `SOLO_SUMA=1` corre solo esos dos. Lo que salió, en «El cargo que es la suma de varios gastos». |
| `c18-volumen.sh` | (Cuarta vuelta) El paquete del año (c18) con el volumen de Edgar: arma el libro de volumen de c4 (`c4-volumen.sh` con `CONSERVAR=1 SOLO_MEDIR=1`: la apertura y quince meses, 250 papeles por mes), pega c18 encima y mide, como el dueño por la API (tope 0.8 s, la décima parte del corte de Supabase), `fn_fiscal_paquete` del año entero y del año parcial y `fn_fiscal_leer`; comprueba que la balanza de los dos ejercicios suma 0 y es la de c4 (con el renglón del resultado de años anteriores en el segundo), que el Schedule L cuadra y su activo es el del balance general, que el 1125-A es el costo de ventas, el control de c18 en verde, y corre `c18-pruebas.sql` encima. Acaba en «TODO BIEN» o dice qué se pasó. `PGPORT=5433 bash pruebas/conta/c18-volumen.sh <bd> [por_mes=250]`. |
| `c2-concurrencia.sh` | Lo que `c2-pruebas.sql` no puede probar en una sola sesión: varias sesiones a la vez contra el libro (cierres con posteos en vuelo, ráfagas, una línea tardía, un cierre en repeatable read). La mitad de los posteos confirma como la app (rol `authenticated`). |
| `c2-pegado.sh` | Lo que pasa AL PEGAR: el bloque A solo, el B encima de datos sucios, las pruebas antes que el libro, volver a pegar c1 y c2, la 7200. |
| `03-storage-simulacro.sql` | Un Storage mínimo (`storage.objects` con RLS y las policies de hoy según ESQUEMA-REAL). **Solo del banco**: con él, la prueba 45 de `c3-pruebas.sql` (el papel no se borra) corre de verdad; sin él sale «omitida». Se pasa ANTES de c3. |
| `06-produccion-facturas.sql` | Lo que producción tiene en `facturas` y en Storage y el banco no traía (leído el 12-nov, después de que `c11-pruebas.sql` diera allá 7 filas en falso por esto): los dos índices únicos de `facturas` por hito de la otra sesión (`ux_facturas_hito`, que cuenta también las anuladas, y `ux_facturas_hito_viva`), el trigger `trg_factura_cobrada` (solo si falta: el banco ya lo trae) y el candado de borrado de Storage (`protect_objects_delete`: un `DELETE` directo a `storage.objects` da 42501 salvo con `set_config('storage.allow_delete_query', 'true', true)`). **Solo del banco**: no se pega en Supabase. Se pasa DESPUÉS de c3 (y de `03-storage-simulacro.sql`), o se pega tal cual sobre una base ya armada; idempotente. Con él una base se comporta «como producción» en esas tres cosas: `c11-pruebas.sql` pasa con él y sin él, y `c11-concurrencia.sh` lo carga solo (`SIN_REPLICA=1` lo quita). |
| `c3-concurrencia.sh` | Lo que `c3-pruebas.sql` no puede probar en una sola sesión: el mismo recibo corregido desde dos teléfonos, el backfill mientras alguien guarda, diez recibos a la vez, dos backfills a la vez, dos cobros a la vez a la misma factura (también con su número escrito de otra forma: « 951», «+951»), un cobro mientras se anula la factura, dos anticipos a la vez y dos lecturas del mismo ticket que confirman juntas (entra una; la otra espera como duplicado). Cada sesión confirma (los puentes son diferidos). Sus recibos llevan `creado` de octubre: el reloj del banco es de antes del corte, y un recibo subido antes del corte no entra al libro. |
| `c3-pegado.sh` | Lo que pasa al VOLVER a pegar c3-puentes.sql con las reglas ya tocadas por Edgar: dos pegados seguidos, y otro después de retirar una cuenta que un valor de arranque usaba (la 5600, con su regla ya en la 5500) y de darle a un papel la cuenta que otro tenía de arranque. No se cae, y lo que Edgar puso se queda. Y una base que ya tenía dos recibos con la misma foto antes de c3: anulado el repetido, el siguiente pegado crea `recibos_ruta_unica`, y con él dos subidas a la vez con la misma foto dejan entrar una. |
| `c4-volumen.sh` | Los estados y el tablero con un libro de verdad: la apertura por su balanza y 15 meses hechos **por los puentes** (facturas y cobros parciales, tickets con dos tarjetas, recibos a cuenta y su pago con partida, trabajos externos, la nómina semanal con retenciones, statements repartidos entre obras, gastos del banco y el pago de las tarjetas; 666 por mes ≈ 10.000 asientos, un año largo), con depósitos de verdad que se parecen a los cobros de las pruebas y «hoy» fingido al 20-dic-2027 (solo la hora de ahora cae ese día: cualquier otra fecha es la suya). Lee cada vista como la lee conta.js por PostgREST (`json_agg` de `select *`, el dueño, `authenticated` con los ajustes de ese rol que PostgREST aplica —el `jit = off` de c4— y el tope de 8 s de la API; cada vista con tope de 0,8 s con el volumen de Edgar —200 por mes o menos: los 8 s de la API a la velocidad del banco, que es unas diez veces más rápido que producción— y de 2 s con el libro de esfuerzo, y un aviso sin fallar de las que pasan de 0,2 s y 0,8 s) y `fn_estados_control` como cada pantalla: en una llamada, sin su tope por reloj (tope 8 s), y **como en producción** (ronda 4 de c6): con su tope por reloj en 300 ms (los 3 s de la API), pidiendo otra vez lo que sale «Sigue» como conta.js, cada llamada no más de 0,8 s y la pantalla en seis llamadas o menos (se exige con 250 por mes o menos; con más, el tiempo se informa); y falla si alguna pasa su tope o sale algo en rojo. Después corre `c4-pruebas.sql` y `c3-pruebas.sql` enteros sobre ese libro **mientras cuatro «teléfonos» suben un ticket cada 0,25 s y el Panel lee los bancos**, y otra vez c4-pruebas con los meses de 2026 ya cerrados y un ajuste del CPA a diciembre fechado en febrero (el estado de 2027): falla si alguna subida o lectura se corta por el tope de 8 s, espera 8 s o más, o si un ticket subido se queda sin su asiento (en la bandeja porque una prueba le cruzó los candados). También el control con TODAS las vistas como desde el SQL Editor (tope de 60 s) y **vuelve a pegar `c4-estados.sql` sobre el libro lleno**: lo que tarda y lo que tarda su resumen corto del final (tope de 2 s: es lo que el pegado tiene tomadas las vistas al terminar). Imprime la tabla de tiempos (la de la cabecera de `c4-estados.sql`). `./c4-volumen.sh [bd] [por_mes]` (200 ≈ 3.000 asientos; 1332 ≈ 20.000); con `CONSERVAR=1` deja la base para mirarla. Tarda unos 10 minutos. |
| `c4-concurrencia.sh` | Lo que `c4-pruebas.sql` no puede probar en una sola sesión: la carga de la balanza de apertura y `fn_apertura` en dos sesiones a la vez (una espera a la otra por su candado: la recarga de una balanza que se está posteando la para su guarda, MX003, y el asiento y su papel dicen lo mismo), y dos `fn_apertura` a la vez con la misma balanza (una sola apertura viva). Y **volver a pegar c4 con el tablero leyendo** (una lectura larga del dueño, el pegado medio segundo después y otra lectura mientras espera): el pegado se rinde con 55P03 en menos de 3 s, nadie muere por 40P01, las dos lecturas terminan con sus cifras, y pegado otra vez sin nadie leyendo entra. |
| `c3-volumen.sh` | Lo que pasa con MUCHOS papeles: 3.000 recibos en el libro (un año largo de la cuadrilla), 1.200 facturas, 1.100 cobros y 600 trabajos externos, y la app pidiendo «reintentar puente» (`fn_puentes_correr`) y los controles (`fn_puentes_verificar`) como `authenticated`, con el tope de la API de Supabase (`statement_timeout` de 8 s): terminan, y lo que no cambió (recibos, facturas, cobros, trabajos externos) no se vuelve a planear. Imprime cuánto tardó cada cosa. `./c3-volumen.sh [bd] [recibos]`. |
| `c6-concurrencia.sh` | Lo que `c6-pruebas.sql` no puede probar en una sola sesión: el mismo archivo del banco subido en dos sesiones a la vez (la segunda espera y lo ve: «ya estaba»; sus movimientos entran una vez), dos archivos que se solapan a la vez (lo repetido entra una vez y el segundo lo cuenta), el mismo movimiento resuelto desde dos pestañas (uno casa; el otro espera y recibe MX008), dos «casar» a la vez (ninguna línea del libro casada dos veces), importar y casar mientras cuatro «teléfonos» suben tickets (nadie espera 8 s ni muere por 40P01; cada ticket con su asiento) y volver a pegar c6 con la bandeja leyendo (se rinde con 55P03 en menos de 3 s, o entra; nadie muere). **(20-dic, C-F43) La escena 7: el cargo que entra con su gasto de Operaciones sin foto mientras, en otra sesión, la cuadrilla le pone la foto a ese mismo gasto.** Para ella sola monta encima el Vault simulado, c7, s1, p1, c8 y c17 (la regla vive en c17), y cinco gastos sin foto con sus cargos. En los dos órdenes (la puerta primero y la foto después; la foto primero y la puerta después) y lo mismo con «deshacer» y la foto: el segundo espera al primero, el gasto queda UNA vez en el libro (o enlazado al cargo, o con su asiento propio; nunca los dos), nadie muere por 40P01, el único error es el MX008 de la puerta que llegó después de la foto, y los cuadres 20 y 25 de la Bandeja siguen en verde. **(23-dic, revisión de C-F43) La 7e**: la foto primero y, con esa transacción abierta, el «Así es» de la Bandeja (`fn_bandeja_hacer`, lo que toca Edgar en la tarjeta): espera, la puerta se niega por dentro, y la Bandeja no devuelve ese freno tal cual (traía el número interno del gasto y mandaba a «su tarjeta de la Bandeja», donde Edgar ya está): contesta `cambio` y nombra el gasto por su día y su obra. Es el único camino por el que esos frenos llegan a la pantalla (en una sola sesión la Bandeja los ve antes, al validar); con la c17 de antes, dos de sus cuatro comprobaciones salen en rojo. Cada sesión como la app (el dueño, `authenticated` con los ajustes de ese rol, tope de 8 s). `./c6-concurrencia.sh [bd]`; con `CONSERVAR=1` deja la base. **(23-dic, C-F44) La escena 8: unir el gasto de Operaciones sin foto a su cargo YA REGISTRADO, a la vez.** Siete cargos registrados a mano y seis gastos sin foto: el mismo gasto a dos cargos iguales desde dos sesiones (el segundo espera y recibe MX008; un solo enlace vivo); el mismo par dos veces, la rutina y el toque (el segundo contesta que ya estaba); unir y, a la vez, la foto del gasto (queda una vez en el libro); la foto primero y unir después (el gasto entra por su puente, unir contesta MX008, el control «ningún ticket después de clasificar» lo señala y «Llegó su recibo» lo resuelve); y unir y deshacer el registro en Banco (el gasto vuelve a esperar su foto). Nadie muere por 40P01, los únicos errores son esos dos MX008, y el control nuevo de c3 (`enlaces`) y los cuadres 20, 25 y 26 de la Bandeja siguen en verde. Con ella, 62 líneas «ok» (eran 43). (24-dic, con las capas de la entrega única: 62 «ok» y ningún fallo, 46 s.) **(24-dic, C-F47) La escena 9: el cargo que es la suma de dos gastos y la foto de uno de ellos, a la vez**, con «Así es» y a mano, en los dos órdenes: el dinero queda una vez, o la Bandeja lo dice. Con ella, 76 «ok». |
| `c6-volumen.sh` | El banco con un año de verdad: el libro de `c4-volumen.sh` (≈ 10.000 asientos) y 12 meses de estados de cuenta de Chase y las dos Amex (≈ 10.000 movimientos, 36 archivos QFX, cada uno con su saldo). Mes por mes, como Edgar: importa, casa (como conta.js: otra vez si el motor dice `"completo": false`), resuelve la bandeja (una llamada por movimiento) y concilia y confirma las tres cuentas; los últimos tres meses se atrasa y la bandeja crece. Mide cada llamada con el tope de 8 s de la API, cada vista del banco con 2 s, `fn_banco_control` como cada pantalla, las pantallas de cifras de c4 con el banco en uso **como en producción** (ronda 4 de c6: como en `c4-volumen.sh`, el tope por reloj en 300 ms y cada llamada no más de 0,8 s), la conciliación con la bandeja atrasada, casar otra vez sin nada nuevo con la bandeja atrasada (tope 2 s: lo que no cambió no se rehace), el re-pegado de c6, `fn_banco_verificar` (dos veces) y `c6-pruebas.sql` entera sobre ese año de banco: sola, en menos de 40 s y en verde (de 40 a 60 s avisa sin fallar: la máquina del banco varía; el 9-oct daba de 46 a 56 s, lo mismo con el c6 de producción); y otra vez con cuatro «teléfonos» subiendo tickets (ninguna subida cortada ni de 8 s o más). Al final, los meses 13 y 14 importados sin casar: «Cuadrar» (`fn_conciliar`) con un mes y con dos, no más de 4 s cada una, y casar con ellos en tres llamadas o menos (cada una no más de 8 s). Imprime la tabla de tiempos (la de la cabecera de `c6-banco.sql`). `AL_DIA=0` = un año entero sin resolver nada (≈ 5.000 pendientes); `MOVS=2500` (y `200` por mes) = el año de Edgar (por defecto, 10.000 movimientos); `PLANTILLA=<bd>` copia el libro de una base que dejó `CONSERVAR=1 SOLO_MEDIR=1 ./c4-volumen.sh <bd> 666` (sin rehacerlo). Tarda unos 10 minutos (5 o 6 con plantilla). |
| `c6-en-uso.sh` | Las cuatro suites con el banco YA EN USO, como en producción después de «Después de c6»: la póliza que venía de QuickBooks con su `saldo_corte`, la nómina de octubre del proveedor anterior con su journal (`fn_banco_nomina`) y un ticket de verdad de CED de la segunda obra, con la apertura todavía sin postear; después c2-, c3-, c4- y c6-pruebas, cada una en su sesión: ninguna en rojo (y las seis del devengo de c3 corren, en el primer mes sin journal). Y **noviembre en uso con octubre abierto** (la marcha en paralelo): la primera nómina semanal de noviembre con su journal, y octubre y noviembre amortizados; c3- y c6-pruebas otra vez: ninguna en rojo (las del devengo salen «omitida» por el tope de fecha de c2, y la 22, la 46 y la 88 de c6 porque noviembre ya está amortizado). Antes de la ronda 2 de c6 salían en rojo seis de c3, la 39 y la 53 de c4 y la 46 de c6; antes de la ronda 3, con noviembre en uso, seis de c3 (MX002) y la 22 y la 46 de c6 (MX008). `./c6-en-uso.sh [bd]`; con `CONSERVAR=1` deja la base. |
| `c10-concurrencia.sh` | Lo que `c10-pruebas.sql` no puede probar en una sola sesión: el mismo pago con «Así es» desde dos pestañas a la vez (una entra; la otra espera el candado de la persona y recibe MX008: un reparto, un asiento, las horas aprobadas una vez), dos pagos de la misma semana a la vez (entra uno; el otro ya no tiene horas sin cubrir, MX008; ninguna hora en dos repartos), «Así es» mientras el ayudante reporta una hora de esa semana (cinco semanas: o entra con exactamente las horas que Edgar vio y la nueva queda fuera y sin aprobar —y ya no pasa callada: el aviso 35 del jornal la nombra—, o para con **MX011** y no cambia nada), deshacer el mismo reparto desde dos pestañas (uno; el otro MX008; un solo reverso), dar de alta a la misma persona desde dos pestañas (una fila) y a dos personas con el mismo patrón (una; la otra MX008), volver a pegar c10 con la pantalla leyendo el costo por obra (el pegado se rinde con 55P03 en menos de 3 s, o entra; nadie muere por 40P01; sin nadie leyendo, entra), y **la cuadrilla, sola (v5, 15-nov), desde dos teléfonos a la vez**: la rutina (`fn_jornal_solo`) desde dos sesiones (una registra los cuatro pagos y da de alta a las dos personas nuevas; la otra contesta «ocupado» en menos de medio segundo y no hace nada: cuatro repartos, cuatro asientos, ninguna hora en dos), el «Así es» de Edgar y la rutina sobre el mismo pago, en los dos órdenes (uno entra; el otro recibe MX008 o lo encuentra ya hecho: un reparto), y un cheque «es de…» desde dos teléfonos (uno lo registra; el otro, MX008: una respuesta escrita, un reparto). Al final, ningún cuadre de `v_jornal_control` en rojo y, de sus avisos, solo el 35 con esas horas que llegaron tarde (una por semana que entró); `v_margen_control` y la cadena del libro sin rojos. Crea su base con c1 + c2 + c3 + c4 + c6 + c10 (sin c8 ni c9: c10 no los necesita); cada sesión como la app (el dueño o el ayudante, `authenticated` con los ajustes de ese rol, tope de 8 s). `./c10-concurrencia.sh [bd]` (31 comprobaciones, unos 21 s; contra el Postgres 17 del banco, `PGPORT=5433`); con `CONSERVAR=1` deja la base. |
| `generar-tablas.py`, `esquema-columnas-23sep.json` | Para regenerar las tablas de 01 si se vuelve a leer el esquema. |

## 0. Para Edgar: qué se pega en Supabase, en qué orden y qué debe salir

Todo va en el **SQL Editor** de Supabase (Dashboard → SQL Editor → New
query). Cada archivo se abre, se copia **entero**, se pega en una pestaña
vacía y se le da **Run**. El editor manda todo lo pegado de una vez: si algo
falla, sale el error en rojo y **no queda nada** de ese archivo; se avisa, se
arregla y se vuelve a pegar entero. Pegar un archivo dos veces no hace daño
(no duplica nada ni borra lo que Edgar ya tocó).

Las líneas `NOTICE: … does not exist, skipping` o `… already exists,
skipping` que pueda enseñar el editor **no son errores**: es el archivo
comprobando si algo ya estaba. Tampoco lo es, al volver a pegar c4 sobre una
base que ya lo tenía, `NOTICE: drop cascades to 22 other objects` con su
lista de vistas (`v_libro` … `v_comparacion_obra`): c4 quita sus vistas y las
rehace, y el pegado termina con sus 9 filas.

| Paso | Qué se pega | Qué debe verse al final |
|---|---|---|
| 1 | `docs/conta/c1-plan-de-cuentas.sql` | Una tabla con el plan de cuentas: **90 filas** (desde el 9-oct: 2540 y 2550, los préstamos de negocio) (`codigo`, `nombre`, `tipo`, `saldo`, `imputable`, `activa`, `obra`, `cost_code`, `etiqueta_fiscal`), de la 1000 a la 9000. |
| 2 | `docs/conta/c2-libro.sql` | Los **10 controles** del libro (`fn_verificar_cadena`), **todos con `ok = true`**: `hash`, `enlace`, `numeracion`, `contadores`, `cuadre`, `reversos`, `periodos`, `triggers`, `cuentas` (dice `"cuentas": 90`) y `permisos`. Uno en `false` = parar y avisar. |
| 3 | `docs/conta/c3-puentes.sql` | **23 filas**: los 10 `libro · …` y 13 `puentes · …`. Todas en `true` **salvo `puentes · sin_evaluar`**, que la primera vez sale en `false` con la lista de papeles que el puente todavía no miró y `"arreglo": "select fn_puentes_correr();"`. Es lo esperado. `puentes · reglas` sale en `true` y dice cuántas reglas siguen en borrador (`en_borrador`): esas no postean hasta que Edgar las confirme. `puentes · papel` en producción sí mira Storage (en el banco dice «no aplica»). **(13-nov, Fase 11b: el devengo de un mes con nómina.)** Devenga solo las horas aprobadas que ninguna nómina pagó, y al postear o anular una nómina el devengo del mes se pone al día solo; el control «devengo» lo vigila (marca 2026111301). **(14-nov, Fase 11c: el corte de los jornales; marca 2026111401.)** El devengo tampoco lleva las horas que un jornal (el Zelle repartido por sus horas, c10) pagó dentro del mes, y al repartir, deshacer o des-casar un jornal el devengo de los meses abiertos de sus horas se pone al día solo, también el que se había deshecho por quedarse sin horas (un trigger diferido sobre `asientos`, `trg_puente_asientos_jornal`: la primera vez que se pega lo crea, y para eso pide un momento la tabla del libro; las demás veces no la toca). Con c10 se pega junto: los dos o ninguno. **(14-nov, segunda vuelta; marca 2026111402.)** El mes cuyo devengo deshizo el puente (su papel queda «no_aplica») y que vuelve a tener horas aprobadas y sin pagar —se aprobaron después, se anuló la nómina que las pagó, se reversó el journal que no decía qué pagó— sale en rojo en el control «devengo» con la orden `select fn_horas_devengar('AAAA-MM');`, y no se cierra (MX008, la guarda del cierre). El mes que Edgar nunca devengó, el devengo retirado a mano y un mes ya cerrado no saltan. **(3-dic, C-F26: la factura que no dice su retención; marca 2026120301.)** Con la retención nula, una factura espera en la bandeja (código `retencion`) solo si su obra la tiene pactada en un estimado (`retencion_pct` > 0, guardada como fracción: 0.10 = el 10 %); su mensaje dice el % y el monto, y cita el estimado con el mismo orden que c11 (`fn_emision_retencion_de`: primero uno con el estado nulo, después el convertido más nuevo y, si no hay ninguno convertido, el más nuevo). Sin pacto entra con 0, también la de un contratista, todo por cobrar en 1110, y su asiento lo dice (`reglas.retencion` = «sin retención pactada: 0»). c3 no mira `emision_obras` (la retención fijada por obra en Facturar). Lo que ya está en el libro no cambia; lo que esperaba entra con `select fn_puentes_correr();`. Las mismas 23 filas. Encima del c3 del 14-nov basta el arreglo `docs/conta/arreglos/2026-12-03-retencion-cero.sql`, que deja la base igual que este archivo entero + `select fn_puentes_correr();`: **7 filas «ok: …»** con una factura esperando (una más por cada otra que esperaba). Cada factura va en su propia subtransacción: si el libro no la acepta por su fecha (MX002), se queda en la bandeja en error, como con «reintentar», y su fila lo dice; la última fila dice «No hay que hacer nada más» solo si no queda ninguna factura en la bandeja, y si no, las nombra. Si algo no está como espera, para con **MX000** sin tocar nada. **(9-dic, C-F7: el pago de un ayudante clasificado a mano; marca 2026120901.)** Devengar un mes abierto frena y lo explica si hay un pago a quien cobra por horas clasificado a mano en la Bandeja («Otra cosa… → un costo», sin repartirlo por sus horas) con horas suyas aprobadas de esa semana o de la anterior sin pago repartido: dice de quién es el pago, de qué día y cuántas horas, y las dos salidas (des-casarlo y aceptarlo con «Así es», o decir «No es de la cuadrilla» y clasificarlo otra vez); ni da esas horas por pagadas ni las devenga. Lo mismo dicen el control «devengo» y el cierre del mes, que no deja cerrar así. El mes que nunca se devengó sigue como estaba. Encima del c3 del 3-dic (marca 2026120301), con el c10 de la marca 2026111501 y c15 pegados, basta el arreglo `docs/conta/arreglos/2026-12-09-ayudantes.sql` (C-F7 y C-F8: deja c3, c10 y c15 como los archivos de hoy, sin volver a pegarlos): **8 filas «ok: …»**; si algo no está como espera, para con **MX000** sin tocar nada; pegado dos veces no cambia nada; mejor con la app cerrada (si un candado no llega en medio segundo, para y se vuelve a pegar). No toca tablas, vistas, triggers ni permisos, ni nada de lo guardado. Lo que la suite no puede probar: `./c3-jornal.sh <bd>`. Es el único archivo de la lista sin `lock_timeout`: se pega con la app cerrada; si espera, es que alguien la tenía abierta. |
| 4 | `docs/conta/c4-estados.sql` | **9 filas**, cortas a propósito. Cinco `c4 · …`: `vistas` («29 vistas, todas security_invoker…»; 28 hasta el 9-dic), `mapeo` («90 cuentas con su fila; sin fila: ninguna; guardadas distintas de lo que c4 propone (manda lo guardado): ninguna»: el pegado siembra la fila de toda cuenta que no la tenga, así que aquí siempre dice «sin fila: ninguna»; una cuenta sin fila —el c1 del 9-oct encima de un c4 ya pegado— se ve entre pegar c1 y pegar c4, en `fn_estados_control` → «cuadre: mapeo completo» en rojo, con `select fn_estados_mapeo_derivar();`; y si una fila guardada difiere de lo que c4 propone —la 2540 a largo plazo, guardada con el c4 anterior— lo dice ahí, sin ponerse en rojo), `apertura`, `jit` («el JIT está apagado para authenticated…») y `c2 y c3 al día` («c2-libro.sql y c3-puentes.sql son de la versión que c4 necesita…»). Y cuatro `estados <período> · …` (el último mes con asientos, o la apertura si no hay): `v_estados_mapeo` («90 filas») y los tres cuadres que mira siempre: `mapeo completo`, `protecciones de c4` y `apertura en el libro`. Todas en `true` **salvo `c4 · apertura` y «apertura en el libro»**, que salen en `false` («todavía no: carga la balanza…», «no hay apertura en el libro…») hasta que se postee la apertura (abajo, «Después de c4: la apertura y lo que se ve»). Es lo esperado. (`c4 · jit` en `false`: el pegado no pudo apagar el JIT para la app; su detalle trae la sentencia, que se pega como dueño. `c4 · c2 y c3 al día` en `false`: dice qué volver a pegar, c2 y después c3.) Una en `false` fuera de esas = parar y avisar. Si al pegarlo sale **MX000** con una lista de «vistas o funciones ajenas»: hay algo construido encima de las vistas de c4 que el pegado borraría; no se pegó nada, avisa. Si sale **55P03** («canceling statement due to lock timeout»): el tablero estaba leyendo; no se pegó nada: **cierra el tablero y vuelve a pegarlo**. Después, en otra pestaña, el control entero: `select * from fn_verificar_cadena();` (los 10 en `true`: c4 no toca el libro) y `select * from fn_estados_control('<el último mes>');` (todo en `true`, salvo «apertura en el libro» hasta la apertura). **(9-dic, C-F27: un monto con un espacio dentro; marca 2026120901.)** `fn_estados_monto` (el debe, el haber, el saldo y la retención de cada fila de la balanza de QuickBooks, la de la apertura y la de cada mes, y el monto de `fn_diferencia_anotar`) ya no lee «6 50», «25 000.00» ni «(1 234.56)»: **MX005** y dice cómo escribirlo («… escríbelo sin espacios, como 25000.00 o 25,000.00.»; con «6,50», «… escríbelo con punto: 6.50.»). Antes quitaba todos los espacios y «6 50» entraba como 650.00 sin avisar. «25,000.00», «-1,029.33», «(1,234.56)», «$54,172.37» y «-1234.5», como siempre. No corrige nada hacia atrás. Encima del c4 del 9-oct (marca 2026100901) basta el arreglo `docs/conta/arreglos/2026-12-09-monto-c4.sql`: **14 filas «ok: …»**; después no hay que hacer nada (ni «Casar otra vez»). **(9-dic, C-P23: el trimestre y el porcentaje sobre los ingresos; marca 2026120902.)** Una vista nueva, `v_trimestres` (con ella son 29); `v_resultados` y `v_balance_general` dan también el trimestre (Q1 a Q4 de cada año, y `trimestre`, el que va en curso hasta hoy); `v_resultados` lleva una columna más al final, `pct_ingresos` (nula si el período no tiene ingresos: la pantalla pone «—»); y `fn_estados_control` acepta un trimestre. Lo de los meses, los años, la apertura y «hoy» queda igual, y el libro sigue teniendo meses y años: nada se postea ni se cierra «en un trimestre». Las mismas 9 filas, y el mismo `NOTICE: drop cascades to 22 other objects`. Encima del c4 de la marca 2026120901 (o sea, después del arreglo anterior) basta `docs/conta/arreglos/2026-12-09-trimestre-c4.sql`: **9 filas «ok: …»**; los botones de trimestre y la columna «% de ingresos» se ven al cerrar y volver a abrir la app. Pesa más de 128 KB: el SQL Editor lo acepta entero; en el banco ya no cabe en `psql -c "$(cat archivo)"` y se manda en un solo mensaje por libpq (su cabecera lo dice). Los dos arreglos paran con **MX000** sin tocar nada si la base no está como esperan, y pegados dos veces no cambian nada; el del monto, pegado otra vez después del del trimestre, para en rojo con ese mismo MX000 («… es para los estados de la marca 2026100901, y esta base tiene los de la 2026120902. Esos estados ya traen este arreglo: no hace falta pegarlo»): es lo esperado, no toca nada. |
| 5 | `docs/conta/c6-banco.sql` (≈ 1,4 MB). **Si el editor no lo deja pegar entero, sus tres partes** (desde el 14-dic, C-F21; antes eran dos), cada una en su pestaña y con su Run, en orden: `docs/conta/c6-banco-parte1.sql`, después `docs/conta/c6-banco-parte2.sql` y después `docs/conta/c6-banco-parte3.sql` (abajo, «Si el editor no acepta un archivo tan grande») | **Con las tres partes**: la parte 1 enseña **una fila**, `c6 · parte 1 de 3`, en `true` («Pegada la parte 1 de 3 de c6-banco.sql (marca 2026121406). Ahora pega c6-banco-parte2.sql…»); la parte 2, otra, `c6 · parte 2 de 3`, en `true` («… Ahora pega c6-banco-parte3.sql…»); y la parte 3, las 7 filas de abajo: lo mismo que el archivo entero. Una parte sin las de antes de esta misma versión para con **MX000** y no toca nada («c6-banco (parte 3 de 3) NO se aplicó, no se tocó nada: antes va la parte 2 de esta misma versión…»): pega las que faltan, en orden. Hasta pegar la 3 el banco queda a medias (su control lo dice en rojo): no uses la app del banco hasta entonces. Cada parte se puede pegar otra vez, como el archivo entero. **Entero, o con la parte 3: 7 filas, todas en `true`**: cuatro `c6 · …` —`tablas` («14 tablas, con la RLS encendida y solo su policy de lectura del dueño»: desde la ronda 4b, también `banco_cuentas_personales`, las cuentas personales de Edgar dadas de alta), `vistas` («8 vistas, todas security_invoker, solo SELECT para authenticated»), `funciones de la app` («21 funciones que llama conta.js y fn_banco_papel_nomina, la que lee la vista de los papeles, y fn_banco_dice_nomina, la que comparten el banco y la nómina (anon ninguna); el resto, sin grant a la API») y `en el reparto de c2`— y tres del control del banco a hoy: `banco · v_banco_saldos` («N filas»: una por banco y tarjeta), `banco · cuadre: protecciones del banco` y `banco · cuadre: c2, c3 y c4 al día` (las dos, «bien»). Una en `false` = parar y avisar. Si sale **MX000** («c6-banco NO se aplicó, no se tocó nada…»; con las dos partes lo dice la parte 1): falta c2, c3 o c4, o alguno es de antes de esta entrega (c2 o c4 con su marca por debajo de 2026100201, c3 por debajo de 2026092601), y dice cuál volver a pegar; o las huellas del libro no son las del último pegado (el control `triggers` de c2 en rojo); o `es_dueno()` cambió desde que se pegó c2 (el candado que dice quién ve los libros y el banco: el control `permisos` en rojo): se mira eso antes, y si el cambio es bueno se vuelve a pegar c2 y después c6. Si sale **55P03** («lock timeout»): la pantalla del banco estaba leyendo; no se pegó nada: ciérrala y vuelve a pegarlo (con las dos partes, la que paró: si fue la 2, la 1 ya está y basta la 2). **(13-nov, Fase 11b: la costura con la nómina de c15.)** El papel de los asientos de la nómina (sin el código del teléfono, un texto sin cifras), los textos del débito de Gusto («se casa desde Contabilidad → Nómina → Cargos de Gusto») y la devolución de Gusto con el motivo «nomina». Después de pegarlo, toca **«Casar»** en la Bandeja: hasta entonces cada pendiente dice «Esta propuesta es de antes del último pegado del banco…» y no enseña sus botones (pasa en cada pegado con marca nueva). Se pega igual antes o después de c15. Lo que la suite no puede probar: `./c6-nomina.sh <bd>`. **(14-nov, Fase 11c: «GUSTO» como palabra entera; marca 2026111401.)** Un solo sitio dice si un movimiento nombra la nómina, `fn_banco_dice_nomina(descripción, memo)`, para el débito y el depósito de la Bandeja y para la nómina (c15): «GUSTO», no «AUGUSTO»; y un Zelle nunca es de nómina, diga lo que diga su nota. El patrón de fábrica gana ZENPAYROLL, con su rastro en `banco_historial`; **si el patrón de la nómina se ajustó alguna vez, no se toca y sale una fila más (8 en vez de 7)**, `c6 · el descriptor de la nómina`, en `true`, que lo dice. El c15 del 14-nov pide este c6: va DESPUÉS de sus dos partes. Lo que hace el pegado sobre lo que ya había: `./c6-gusto.sh <bd>`. **(28-nov, C-F23: el saldo escrito con un espacio o con coma decimal; marca 2026112801.)** El «Saldo final del statement» de Conciliar (y lo que se escribe en la apertura, los préstamos, los prepagados, el journal de la nómina y los lotes a mano o en CSV) con un espacio dentro del número («6 50», «25 000.00») o con coma decimal («6,50») ya no se lee: sale **MX005** con lo que se escribió y qué escribir («… escríbelo sin espacios, como 25000.00 o 25,000.00.», «… escríbelo con punto: 6.50.»); antes «25 000.00» se leía 25000.00 sin avisar. «25,000.00», «$54,172.37», «-1234.5», los espacios de los extremos y el «$» delante o detrás, como siempre. Las mismas 7 filas. Encima del c6 del 14-nov basta el arreglo `docs/conta/arreglos/2026-11-28-saldo-texto.sql` (la función, la marca y el sello de las huellas del banco; deja la base igual que este archivo entero): **9 filas, todas «ok: …»**; si algo no está como espera, para con MX000 sin tocar nada. Después de cualquiera de los dos, toca **«Casar otra vez»** en la Bandeja (la marca nueva rehace lo pendiente). **(3-dic, C-F25: la tasa de un préstamo; marca 2026120301.)** La tasa con un espacio dentro («6 9», «1 5») ya no se lee: sale **MX005** y dice que se escriba sin espacios, como 6.99 (antes «6 9» se guardaba 69 % sin avisar). Ese aviso sale solo si, sin el espacio, queda un número; «6.99% APR» o «seis por ciento» dicen lo de siempre (una tasa va de 0 a 99, como 6.99). Un «%» entre las cifras («6%9»), tampoco. «6.99», «6,99», «6.99 %» y «% 6.99», como siempre. De paso, en un saldo, lo que ni siquiera es un número («(1,234.56)», «USD 25.00») dice «… no es un monto.»: se rechaza lo mismo que antes. Las mismas 7 filas. Encima del c6 del 28-nov basta el arreglo `docs/conta/arreglos/2026-12-03-tasa.sql` (las dos funciones, la marca y el sello de las huellas del banco; deja la base igual que este archivo entero): **12 filas, todas «ok: …»**; si algo no está como espera, para con MX000 sin tocar nada (sobre el c6 del 14-nov dice que antes va el del 28-nov). Después, **«Casar otra vez»** en la Bandeja, una vez: si aún no lo tocaste tras el del 28-nov, ese único toque vale para los dos. **(9-dic, C-F28 partes 1 y 3: el freno del prestamista también al registrar a mano; marca 2026120901.)** `fn_banco_clasificar`, la puerta por la que entra todo lo que se registra a mano («Otra cosa… → Un gasto o un costo» y los botones del banco de la tarjeta de antes) y por la que pasan los pagos a la cuadrilla (el «Así es», «¿de quién es este cheque?» y los que entran solos), pregunta antes a `fn_bandeja_freno_c8` de c17, por su nombre y solo si existe: si contesta, **MX008** con su texto y no se registra nada, con un motivo escrito o sin él. No pregunta cuando quien llama es `fn_bandeja_hacer`, la tarjeta de la Bandeja nueva, que es donde lo de un prestamista se contesta. Lo que no es de un prestamista se registra como antes. Encima del c6 del 3-dic (marca 2026120301), con la c17 del 5-dic ya pegada, basta el arreglo `docs/conta/arreglos/2026-12-09-freno-banco.sql`: **7 filas «ok: …»**; si algo no está como espera, para con MX000 sin tocar nada y dice qué pegar antes; pegado otra vez dice «ya tenía». Después, **«Casar otra vez»** en la Bandeja, una vez. **(14-dic, C-F35: el mismo cargo por Plaid y por el estado de cuenta, con otro texto; marca 2026121403.)** Al entrar, el cargo que llega por un camino queda marcado «posible duplicado» de SU gemelo del otro (Plaid contra el archivo o un CSV, el mismo monto a 3 días o menos, diga lo que diga cada uno): entre varios, el que comparte palabras con su texto, después el que no tiene gemelo y después el más cercano (antes, con dos cargos del mismo monto y los mismos días, los dos de Plaid quedaban marcados del mismo, y al decir «no es el mismo» en el que no era, el otro cargo quedaba dos veces). Si el único parecido ya tiene un gemelo —propuesto y sin contestar, tomado por otro cargo de la MISMA carga (Plaid manda todo lo nuevo de una cuenta junto), o, si lo que llega es el estado de cuenta, uno que ya dijiste que es el mismo (otra descarga puede traerlo otra vez con otra fecha u otro texto)—, se marca de él igual: una pregunta más, nunca un cargo doble callado. Lo que Plaid quitó (en una carga de antes o en la misma) no es gemelo de nadie ni ocupa al suyo: si Plaid quita un cargo ya contestado «es el mismo» y lo manda otra vez con otro número, el nuevo queda marcado del mismo cargo del banco y se pregunta otra vez; y «es el mismo» que uno que Plaid quitó no se deja decir (el cargo se quedaría fuera: dice que el que vale es el que se tiene delante). Dos cargos del mismo monto de un mismo CSV, en dos cargas, ya no se marcan: la carga lo avisa. Lo de antes del corte entra ignorado, como siempre, y si el otro camino ya trae uno del mismo monto a 3 días o menos después del corte, la carga lo avisa. Nada se ignora ni se borra solo: lo marcado espera tu «¿es el mismo?» y no se registra por ningún camino. Lo que ya entró no se vuelve a marcar; el banco de antes no marcaba el segundo cargo del mismo monto de una misma carga ni lo de antes del corte, así que puede haber pares que cuentan dos veces: la consulta `docs/conta/consultas/2026-12-14-duplicados-csv-plaid.sql` (solo lee) los enseña, y hay que revisar uno por uno los «marcado de OTRO», «SIN LIGAR» y «antes del corte». Las mismas 7 filas. Encima del c6 del 9-dic (marca 2026120901) basta el arreglo `docs/conta/arreglos/2026-12-14-duplicados-csv-plaid.sql` (la función de la importación, la de «es el mismo», la marca y el sello): **8 filas «ok: …»**; si algo no está como espera, se para con un error sin tocar nada y dice qué pegar antes (sobre el c6 del 3-dic, antes va el del 9-dic; sobre un borrador —2026121401, 2026121402 o el primero de la 2026121403—, la c6-banco.sql entera); pegado otra vez dice «ya tenía». Después, **«Casar otra vez»** en la Bandeja, una vez. **(14-dic, C-F33: quién paga por un cliente; marca 2026121404.)** Un cobro que llega con el nombre de OTRA empresa (la del cliente, o quien paga por él) se puede ligar a su cliente: en la tarjeta de un depósito que cuadra justo con UNA sola factura abierta de un cliente al que el banco no nombra sale «¿«X» paga por <cliente>?» con «Sí, paga por <cliente>»; dicho, se guarda en la tabla nueva `banco_pagadores` (el nombre como lo escribe el banco y la obra; con ella, las demás de su mismo cliente) y, desde entonces, en lo que mande ese pagador lo de ese cliente POR EL MONTO EXACTO (su factura entera, o su cobro anotado) va primero y la tarjeta lo dice («Me dijiste que «X» paga por Y…»; «No, «X» ya no paga por Y» lo quita, con su porqué). Es una PROPUESTA: nada se registra solo por esto, y una parte de una factura no se mueve. La tabla, como las demás del banco: solo el dueño la lee y la escribe (por sus dos funciones, que no son SECURITY DEFINER; su policy de añadir y la de cambiar), nunca se borra, y el control la vigila. Las filas: `tablas` dice «15 tablas, … (banco_pagadores, además, las de añadir y cambiar del dueño)» y `funciones de la app`, «23 funciones que llama conta.js (con las dos de quién paga por un cliente) …»; las mismas 7. Encima del c6 del 14-dic de C-F35 (marca 2026121403) basta el arreglo `docs/conta/arreglos/2026-12-14-pagador-cliente.sql`: **6 filas «ok: …»** (unos 2 s en el banco); si algo no está como espera, se para con un error sin tocar nada y dice qué pegar antes (sobre el c6 del 9-dic, antes va el de C-F35; sobre el del 3-dic, el del freno y el de C-F35); pegado otra vez dice «ya tenía». Después, publicar la app nueva (js/conta.js y css/conta.css) y **«Casar otra vez»** en la Bandeja, una vez. **(14-dic, C-D11: la tarjeta que corta a mitad de mes; marca 2026121405.)** El cierre pide cada cuenta conciliada al último día del mes, y una tarjeta corta su statement el 21 o el 22. En Conciliar, «¿Corta a mitad de mes? Saldo del corte + lo que pasó después»: el saldo al último día es el del statement del corte (elegido de los estados de cuenta con saldo, o escrito) más lo que el banco ya trajo después; se ve la lista y la suma antes de usarlo, y solo verlo no guarda nada. «Usar …» deja la conciliación del fin de mes con ese saldo, su porqué y su documento escritos, PROVISIONAL (la columna nueva `conciliaciones.desde_corte`), y se confirma como cualquier otra; el statement siguiente dice después si la confirma. No se calcula con lo importado sin llegar al fin de mes, con un cargo de esas fechas que puede estar dos veces sin contestar, o con un saldo del corte que no es el del estado de cuenta del banco de ese día; si llega después un cargo de esas fechas, la conciliación pide calcularlo otra vez. Ninguna función nueva para la API: «Cuadrar» es la misma (`fn_conciliar`, que recibe `{"desde_corte": …}` en vez del saldo). **No decide si un mes se cierra con una conciliación provisional**: el cierre la cuenta como cualquier otra confirmada al último día. Las mismas 7 filas. Encima del c6 del 14-dic de C-F33 (marca 2026121404) basta el arreglo `docs/conta/arreglos/2026-12-14-tarjeta-corte.sql`: **6 filas «ok: …»** (unos 2 s en el banco; prueba con una tarjeta de prueba que se deshace); si algo no está como espera, se para con un error sin tocar nada y dice qué pegar antes (sobre el c6 de C-F35, antes va el de C-F33; sobre el del 9-dic, el de C-F35 y el de C-F33); pegado otra vez dice «ya tenía». Después, publicar la app nueva (js/conta.js y css/conta.css). **(14-dic, C-F36: el pago en línea de QuickBooks; marca 2026121406.)** Cada depósito «REAL TIME TRANSFER RECD FROM … FROM: Intuit Payments Inc. …» es lo que un cliente pagó en línea una factura de QuickBooks, entero (la comisión de QuickBooks llega aparte, «… CO ENTRY DESCR:TRAN FEE …»): en su tarjeta, la factura que QuickBooks marcó pagada por ese monto exacto (entre 10 días antes y 1 después) va primero y el texto lo dice («Pago en línea de QuickBooks: … QuickBooks marcó pagada la factura #… el … de …»); varias del mismo monto, todas primero; ninguna sola, dos o tres que juntas lo suman; si ya anotaste ese cobro, sigue primero (el mismo dinero nunca dos veces). La comisión de QuickBooks sale con un botón a 6130 y la suscripción de QuickBooks («INTUIT *QUICKBOOKS …») a 6500. Nada entra solo por esto. Ninguna función nueva para la API. Las mismas 7 filas. Encima del c6 del 14-dic de C-D11 (marca 2026121405) basta el arreglo `docs/conta/arreglos/2026-12-14-pago-en-linea.sql`: **6 filas «ok: …»** (unos 2 s en el banco; prueba con un depósito, una comisión y una suscripción que no se guardan); si algo no está como espera, se para con un error sin tocar nada y dice qué pegar antes (sobre el c6 de C-F33, antes va el de C-D11; sobre el de C-F35, el de C-F33 y el de C-D11; sobre el del 9-dic, los tres); pegado otra vez dice «ya tenía». Después, **«Casar otra vez»** en la Bandeja, una vez. No hay que publicar nada de la app. |
| 6 | Una línea: `select fn_puentes_correr();` | Un solo valor (jsonb) con `"desde": "2026-10-01"`, cuántos papeles quedaron en cada estado (`contabilizado`, `pendiente`, `espera`, `no_aplica`…) y **`"errores": 0`**. |
| 7 | Una línea: `select * from fn_puentes_verificar();` | Los **13 controles** de los puentes, **todos en `true`** (ahora también `sin_evaluar`). `bandeja` dice cuántos papeles esperan a Edgar; solo se pone en rojo si el libro rechazó alguno. |
| 8 | `docs/conta/c2-pruebas.sql` | La tabla `_pruebas`: **83 filas**, todas con `ok = true` (también quedan en `pruebas.c2_resultado`). (La **83**, de la ronda 4 de c6, mide con una función de prueba de unos 4 MB que el control «permisos» ya no relee lo que c4 y c6 sellaron: unos segundos más; sin c6 sale «omitida».) (Con la apertura de verdad ya en el libro, la **61** sale «omitida»; y en cuanto se **cierre el período de la apertura** (`2026-09-APERTURA`, antes que octubre), también la **37** y la **48**, que prueban lo de la apertura abierta. No es un fallo.) |
| 9 | `docs/conta/c3-pruebas.sql` | La tabla `_pruebas`: **165 filas** (24-dic, C-F47, marca 2026122401 —nada de esto está en producción—: de la **156** a la **165**, abajo, en «El cargo que es la suma de varios gastos». Antes, 155 filas: 23-dic, C-F44, marca 2026122301 —nada de esto está en producción: va en el arreglo de la tanda del 23-dic, `2026-12-23-bandeja-gastos-y-depositos-1de2.sql` y `-2de2.sql`—: de la **151** a la **155**, EL GASTO DE OPERACIONES SIN FOTO UNIDO A UN CARGO QUE YA ESTABA REGISTRADO (la tabla `puente_en_banco`): la 151, solo el dueño la lee, la API no la escribe, y ni con la marca se le cambia otra cosa que soltarla (no se borra ni se trunca); la 152, unido a su cargo el gasto es «no_aplica: en_banco» sin un asiento más, no se repite, su foto no lo mete otra vez y no se borra; la 153, un cambio de total, CO, categoría u obra lo deja esperando (`en_banco_cambio`) sin postear, y anular, des-anular y rehacer, como el de C-F43; la 154, el enlace vale solo con su asiento vivo, el mismo asiento por las dos fuentes cuenta una vez y dos asientos distintos se avisan; la 155, «dice lo mismo» distingue obra, CO, cuenta y partido y da por igual la cuenta que no lleva obra, y el control nuevo (`enlaces`) ve un sello roto y un disparador apagado. Con el c3 de antes fallan las cinco. Antes, 150 filas: 20-dic, C-F43, marca 2026122001 —nunca llegó a producción con esa marca: va dentro del arreglo del 23-dic, `2026-12-23-bandeja-gastos-y-depositos-1de2.sql` y `-2de2.sql`—: de la **148** a la **150**, EL GASTO DE OPERACIONES SIN FOTO QUE YA ENTRÓ AL LIBRO POR EL CARGO DE SU BANCO: la 148, enlazado no entra otra vez por su puente («no_aplica: en_banco») y no tiene asiento propio; la 149, la foto, el ✎, un cambio, anular, borrar (MX003), rehacer y el doble forzado nunca lo dejan dos veces; la 150, reversado el asiento del banco que lo enlazaba vuelve a esperar su foto y con ella entra por su puente, una vez. Con el c3 de antes fallan las tres. Antes, 147 filas: la **146** y la **147**, las de C-F7 del 9-dic, el pago clasificado a mano a quien cobra por horas: la 146, devengar no devenga y dice el pago y las dos salidas, con «No es de la cuadrilla» devenga esas horas y con «Así es» las aparta; la 147, con el mes ya devengado el control lo dice en rojo y el mes no se cierra, con el devengo deshecho ya no manda a devengar, y la fila del cierre lo cuenta. Piden la marca 2026120901: con el c3 de antes las dos fallan; salen «omitida» sin c10 o sin c6, o si la base no deja montar el Zelle de prueba. La **134** se puso al día: del pago el corte mira el signo, no la cifra. C-F20, del mismo día: quien corre la suite sobre una base con fechas fijas —`c6-en-uso.sh`— dice antes, en la misma sesión, en qué día está esa base, `set mx3.fecha_ref = '2026-11-06';`, y el mes del devengo se elige con el tope de ese día; en el SQL Editor, sin eso, como siempre. De la **140** a la **145**, las de C-F26 del 3-dic, la factura que no dice su retención: la 140, a un contratista sin pacto, entra con 0, en su fecha, y su asiento lo dice; la 141, con la retención pactada en el estimado de la obra, espera y el mensaje dice el % y el monto; la 142, la retención dicha (500 y 0) manda, como antes; la 143, la que no es a un contratista (a_contratista en false y nulo); la 144, el reintento: la que esperaba entra y no se mueve ni la que ya estaba en el libro con la retención nula, ni la de antes del corte, ni la que tiene pacto; la 145, con tres estimados con pactos distintos —uno convertido, uno más viejo en borrador y uno más nuevo en borrador—, el mensaje cita el convertido, y si c11 está y la obra no tiene su retención fijada en Facturar, es el mismo que elige `fn_emision_retencion_de` (su `obtenido` termina en «c11=el_mismo»). Piden la marca 2026120301: con un c3 anterior fallan todas salvo la 142. La 140, la 141, la 143, la 144 y la 145 salen «omitida» si la obra de las pruebas ya tiene retención pactada de verdad. La **56** se puso al día: su obra lleva un estimado de prueba al 10 %; de la **137** a la **139**, las de la segunda vuelta del 14-nov: el devengo que el puente deshizo y vuelve a tener horas —aprobadas después, la nómina anulada, el journal que no decía qué pagó—, el control, la fila del cierre, el cierre y lo que no salta, también un mes ya cerrado; la 138 sale «omitida» sin c15 o con un c15 de antes del 13-nov, y las tres también si la app tiene algo tomado o pasan del tope de fecha; de la **127** a la **136**, las de la Fase 11c del 14-nov: el corte de los jornales —el devengo no lleva las horas que un jornal pagó dentro del mes, se pone al día solo y vuelve si se había quedado sin horas—; de la **121** a la **126**, las de la Fase 11b del 13-nov: el devengo de un mes con nómina; de la 121 a la 125, de la 127 a la 133, la 135 y la 136 pueden salir «omitida … pasa del tope de fecha», como las del devengo de antes; la 136, también si ese mes ya tiene horas de verdad por devengar) (también en `pruebas.c3_resultado`), todas con `ok = true` salvo la **45**, que en producción sale «omitida» (Supabase no deja borrar de Storage por SQL; se prueba en el banco). Con la apertura de verdad ya en el libro, la **115** y la **117** (las que postean una apertura de prueba) también salen «omitida»: no es un fallo. Si no hay ningún perfil activo que no sea el dueño, las pruebas «del equipo» salen con `ok` vacío (`null`) y `obtenido` = «omitida…»: no es un fallo. Las seis del devengo (**28, 57, 67, 74, 77 y 99**) devengan en el primer mes abierto **sin journal de nómina**: con la nómina de octubre a diciembre ya en el libro (paso 3 de «Después de c6») corren en el primero que no lo tenga; si todos los meses abiertos ya lo tienen, salen «omitida» y lo dicen (con journal, el devengo estándar se niega: MX008, la regla de c3); y también si ese mes pasa del tope de fecha de c2 (con la nómina semanal, el mes en curso con su primer journal y el anterior todavía abierto: el mes del devengo sería el de después, y no se puede postear todavía), con la **120** diciendo el tope. No es un fallo. |
| 10 | `docs/conta/c4-pruebas.sql` | La tabla `_pruebas`: **116 filas** (9-dic: la **114**, de C-F27, un monto con un espacio dentro no se lee, por la balanza de QuickBooks, la de apertura y `fn_diferencia_anotar`, y pide la marca 2026120901; la **115** y la **116**, de C-P23, el trimestre en el estado de resultados y en el balance con su control, y `pct_ingresos`, el porcentaje de cada renglón sobre los ingresos: piden la marca 2026120902, y la 1 y la 2 cuentan 29 vistas. Con un c4 anterior salen en rojo. La 115 y la 116 fingen «hoy» dentro de su subtransacción y no dependen del día; la 116 va en el primer trimestre abierto sin nada en resultados: en producción, enero de 2027), todas con `ok = true` (la **112** y la **113** son las de la ronda 4 de c6: el tope por reloj del control y lo que c6 selló; corren sin el tope por reloj, `c4.control_tope = 0` al empezar, y se devuelve al final). **Córrelas recién pegado c4 y ANTES de postear la apertura de verdad**: con ella ya en el libro, las **29 a 36, 50, 51, 53, 56, 61, 62, 69, 73, 76, 81, 84, 86, 91, 93, 94, 98, 102, 105 y 107** (las que postean una apertura de prueba) salen «omitida», y no es un fallo. Sin nadie del equipo activo, la **2** y la **38** salen «omitida»; la 38, 55, 56, 57, 58, 64, 77, 79, 80, 82, 89, 101, 103, 109, 111 y 113 también si la app estaba usando justo lo que tocan (esperan 2 s y se saltan), y la **113** sin c6. La **109** (el privilegio MAINTAIN) es de Postgres 17: en producción corre; en el banco con 16 sale «omitida». La **88** en rojo = el JIT sigue encendido para la app (ver el paso 4). Mientras corre, el editor puede enseñar unos **WARNING** y **NOTICE** que emiten las propias pruebas (la 56, 62, 91, 102, 104…: «Esta carga desplaza a la vigente…», «… está en la apertura ya posteada…», «¿es el Profit and Loss by Customer?»): son los avisos de c4 por diseño, provocados a propósito por sus escenarios; no son fallos. La **45** finge «hoy» a mitad de mes (el reloj fingido solo va hacia adelante): corre en el primer mes abierto cuyo día 15 no ha pasado, y sale «omitida» solo si no hay ninguno (antes salía «omitida» del día 16 hasta cerrar el primer mes abierto). Con el banco de c6 ya en uso (asientos del banco en el mes, la caja chica fondeada con un retiro, la nómina de octubre, un ticket de la segunda obra con la apertura todavía sin postear) siguen en verde: la **17** cuenta la caja chica en el efectivo final, la **26** y la **53** miran solo lo de su escenario y la **39** le da fondos al banco antes de medir. Tardan entre 50 s y 80 s en el banco (27-sep; el 25-sep, 40 s; el 3-oct, con las 113, 35 s en 16 y 38 s en 17.6: la máquina del banco varía); **en producción (instancia chica) 5 min 47 s, y el SQL Editor se cansa antes y enseña un error de red: la corrida sigue en el servidor hasta el final** (el 5-oct; el 15-oct, en cambio, al cansarse el editor Postgres anotó «connection to client lost» y la corrida se deshizo entera: no cambies de pestaña ni cierres la ventana mientras corre, y si `corrida` sigue con la fecha vieja, fue eso: córrela otra vez). Espera unos 6 minutos y lee el resultado con `select * from pruebas.c4_resultado order by n;` (la misma tabla, con la hora de la corrida). |
| 11 | `docs/conta/c6-pruebas.sql` | La tabla `_pruebas`: **240 filas** (24-dic, C-F47 a C-F50, marca 2026122401 —nada de esto está en producción—: de la **224** a la **240**, abajo, en «El cargo que es la suma de varios gastos». Antes, 223 filas: 23-dic, revisión de la entrega única, la misma marca 2026122301: la **222**, «separa» no cuenta una unión muerta —la del registro que se deshizo en Banco—; la **223**, unir con «solo», como lo hace la rutina, vuelve a mirar en la puerta que haya un solo par. Con el c6 de antes de esa revisión fallan las dos. Antes, 221 filas: 23-dic, C-F44, marca 2026122301 —nada de esto está en producción—: de la **218** a la **221**, UNIR EL GASTO SIN FOTO A SU CARGO YA REGISTRADO, POR LA PUERTA DE SIEMPRE (`fn_banco_casar_con` con `une`, `separa`, `no` y `quita_no`): la 218, se une a ese registro sin un asiento más; la 219, la puerta no une un cargo pendiente, un registro que no dice lo mismo, ni dos veces, y la rutina tampoco sobre un «no» ni en un mes cerrado; la 220, separar suelta la unión y deja el «no»: sin foto el gasto vuelve a esperar, con foto entra como otra compra y «Casar» no lo propone otra vez; la 221, deshecho el registro de un cargo unido el gasto vuelve a esperar sin tocar la tabla, y registrado y unido otra vez cuenta una sola vez. Con el c6 de antes fallan las cuatro. Antes, 217 filas: 20-dic, C-F43, marca 2026122001 —nunca llegó a producción con esa marca: va dentro del arreglo del 23-dic, `2026-12-23-bandeja-gastos-y-depositos-1de2.sql` y `-2de2.sql`—: de la **209** a la **215** y la **217**, EL CARGO QUE CUADRA CON UN GASTO DE OPERACIONES SIN FOTO: la 209, el caso único entra con la cuenta de su categoría, su obra y su CO y queda enlazado; la 210, solo con el cargo de la cuenta con que dice que se pagó; la 211, solo dentro de la ventana de la compra, y fechado después del cargo no entra solo; la 212, con dos gastos, dos cargos, otro recibo esperando, un Zelle o la regla en borrador se elige; la 213, clasificado a mano sin su gasto frena sin motivo —también con la fila del puente atrasada o sin fila— y con motivo entra sin enlazar; la 214, deshacer; la 215, lo que la puerta no deja; la 217, SIN LA BANDEJA (c17) la puerta no acepta la línea del recibo y lo dice, y lo demás es lo de siempre. Con el c6 de antes fallan las ocho; sin c17 pegada, de la 209 a la 215 salen «omitida» y la 217 corre. La 61 sigue siendo la última. Antes, 209 filas: 20-dic, C-F41 lote 3, la lentitud, sin marca nueva —en producción, el arreglo `2026-12-20-control-rapido.sql`—: la **216**, lo ajeno por el camino corto ve lo mismo —una SECURITY DEFINER que lee el banco por una cadena de ayudas, en mayúsculas o por dependencia sale en rojo con su nombre; la que no, no—; pasa igual con el control de antes; los números 209 a 215 quedaron para C-F43, arriba. Antes: 208 filas, 18-dic, C-F33 alta, marca 2026121801 —en producción, el arreglo `2026-12-18-pagador-alta.sql`—: la **208**, decir quién paga por un cliente rehace ya los demás depósitos de ese pagador, sin casar ni registrar nada; la **207**, del 15-dic, quitarlo los rehace; antes: de la **202** a la **206**, las de la ronda de arreglo de C-F36 del 14-dic, con la misma marca: la 202, el pago de QuickBooks nunca casa solo como la otra mitad de un pase entre cuentas propias —R3 ni R1, por XFER ni por CREDIT— y el pase de verdad casa con su depósito; la 203, un cobro anotado de otra factura y otro monto no le quita el primer lugar a la factura que QuickBooks marcó pagada, la tarjeta no dice que ya lo explica y registrarla pide su nota; la 204, el cobro anotado que solo cuadraría neto de comisión, al final; la 205, lo que se lee del banco —ni el préstamo ni la nómina de QuickBooks, solo «Intuit Payments Inc.»—, la que se cobró por QuickBooks primero, el día de Miami en los bordes y sin lotes netos de comisión; la 206, marcar pagada una factura lejos de todo pago de QuickBooks que espera no rehace nada—; con el borrador fallan las cinco; de la **196** a la **201**, las de C-F36 del 14-dic: el pago en línea de QuickBooks —la 196, la factura que QuickBooks marcó pagada por el monto del depósito va primero y el texto lo dice con su número y el día, sin la pregunta de quién paga, y por XFER sin los botones del accionista ni de las cuentas propias; nada se registra hasta pulsarla; la 197, varias del mismo monto y la ventana de 10 días antes a 1 después con sus bordes; la 198, la suma de dos o de tres, y ninguna (lo neto de comisión, al final); la 199, lo ya registrado nunca dos veces; la 200, la comisión «TRAN FEE» a 6130 y la suscripción a 6500, propuestas y nunca solas; la 201, QuickBooks la marca pagada después y el siguiente «Casar» lo rehace—; con el c6 de antes (2026121405) fallan las seis; de la **193** a la **195**, las de la quinta ronda de C-F35 del 14-dic: la corrección de Plaid ya registrada cuando Plaid quita su id —el reemplazo entra marcado de ella—, lo que la cuarta ronda dejó sin sujetar, y el aviso cuando Plaid quita el cargo que contaba y su gemelo del estado de cuenta ya está ignorado; la **191** y la **192**, las de la cuarta ronda de C-F35 del 14-dic: la corrección de Plaid («modified») es la misma transacción que su original —quitado su id se van las dos y el reemplazo queda marcado del cargo del estado de cuenta; dos ids de Plaid no se juntan—, y el aviso cuando Plaid quita un cargo ya dicho «es el mismo» con su reemplazo ya dentro; la **189** y la **190**, las de la tercera ronda de C-F35 del 14-dic: lo que Plaid quita y vuelve a mandar con otro id —el reemplazo de uno ya dicho «es el mismo» queda marcado del mismo cargo del estado de cuenta, en otra carga y en la misma; lo quitado no ocupa al suyo ni es gemelo de nadie; «es el mismo» que uno quitado no se deja decir—, las palabras de cuatro letras y el gemelo de antes del corte; ver «C-F35», abajo; de la **186** a la **188**, las de C-D11 del 14-dic: la tarjeta que corta a mitad de mes —la 186, «saldo del corte + lo que pasó después» con la tarjeta de prueba ····9996 (corta el 21 con 1,000.17; lo de después, dos compras y una devolución, llega en un archivo sin saldo): solo calcular no escribe nada, con lo escrito da lo mismo, usarlo deja la conciliación del fin de mes con ese saldo, su porqué y su documento, provisional, y se confirma; y el statement siguiente la confirma, no cuadra (con el saldo que él da) o trae un cargo de esas fechas («cambio»); la 187, un banco (suma igual), lo que no deja calcular —lo importado corto, un posible duplicado sin contestar, otro saldo que el del estado de cuenta del corte—, lo dicho «es el mismo» y lo que Plaid quitó no cuentan, lo ignorado sí, la vista cuenta lo mismo, y lo mal pedido es 22023; la 188, la provisional abierta: un cargo del tramo que llega después pide calcularla otra vez y no se confirma, calcularla otra vez la arregla, el mismo saldo a mano no quita nada y otro sí, un lote con otro saldo del fin de mes no pide motivo (lo tiene) y la ya confirmada no se calcula—; todo el archivo pide la marca 2026121405: con la 2026121404 fallan las tres; de la **181** a la **185**, las de C-F33 del 14-dic: quién paga por un cliente —la 181, la tabla y quién la toca: el dueño por su función, sin SECURITY DEFINER, y dicho dos veces no se repite; a mano nadie la escribe, la cambia ni la borra; el equipo no la ve ni la escribe, ni ejecuta sus funciones; anon, nada; y una policy o un permiso de más ponen en rojo el control; la 182, antes de decirlo nada junta al pagador con su cliente y, dicho, su factura por el monto exacto va primero (con otra del mismo monto de otro cliente), sin registrar nada, y otro pagador sigue como antes; la 183, la pregunta: sale con una sola factura exacta y un nombre que no es el del cliente, no sale si el banco ya lo nombra, en un depósito remoto, con una parte, ni con dos facturas del mismo monto; contestarla; y el nombre que se lee de cada descripción; la 184, lo que no es exacto no se mueve ni se registra, y el cobro anotado de su cliente va primero; la 185, quitarlo con su porqué (sin él, no), decirlo otra vez, y el siguiente «Casar» rehace los demás depósitos de ese pagador—; con montos de más de un millón, para que ninguna factura de verdad abierta se les cruce; todo el archivo pide la marca 2026121404: con la 2026121403 fallan las cinco; de la **174** a la **180**, las de C-F35 del 14-dic: el mismo cargo por Plaid y por el estado de cuenta con otro texto —la 174, un peaje y un seguro del mismo monto y día en un CSV, y los dos por Plaid: cada uno marcado de su gemelo; lo marcado no se registra, y dicho «es el mismo» el cargo entra una vez; la 175, los dos órdenes, el QFX y Plaid a 3 días sí y a 4 no, el de Plaid cuyo único parecido ya tiene un gemelo propuesto —marcado de él igual—, dos del mismo CSV —sin marca y con su aviso— y dos del mismo Plaid el mismo día y la cuota dos semanas después —sin marca—, y el QFX que trae otra vez con otro FITID lo que ya casó con Plaid —marcado—; la 176, cada pieza de la elección del gemelo por separado —las palabras antes que el orden en que entraron, que la distancia y que lo libre; lo libre antes que lo propuesto, por los dos lados; lo dicho «es el mismo» y lo que ya casó por su id, nunca—; la 177, el gemelo de verdad que llega por Plaid después de una compra de otra tienda del mismo monto, en los dos órdenes: marcado él también, y contestado lo de la otra tienda sigue esperando; nada se registra dos veces; la 178, otra descarga del estado de cuenta de un cargo ya dicho «es el mismo» —el CSV con otra fecha o con otro texto y el QFX con otro FITID: marcados de su gemelo de Plaid; lo libre antes que lo dicho, y lo dicho a la par de lo propuesto—; la 179, el gemelo de verdad en la MISMA carga —la tienda y el video juntos por Plaid o en un CSV, y el peaje de cada día: los dos marcados; lo libre sigue antes; lo seguro de la carga, nunca—; la 180, lo que Plaid quitó no es gemelo de nadie ni cuenta como propuesto, las palabras de 3 letras o sin letras no cuentan, y lo de antes del corte que el otro camino ya trae después se avisa—; todo el archivo pide la marca 2026121403: con el c6 de producción, 2026120901, fallan la 174, la 175, la 176, la 178, la 179 y la 180; con el borrador 2026121402 del mismo día, la 178, la 179 y la 180; la **173**, la de C-F28 del 9-dic: el candado del prestamista en `fn_banco_clasificar` —con una `fn_bandeja_freno_c8` de mentira, que frena lo que lleva «ZZFRENO» y se deshace con la prueba: vale con c17 pegada y sin ella; MX008 sin registrar nada, con motivo o sin él, desde el editor o por la API; y el pase de `fn_bandeja_hacer`, que no se finge con una función de `pg_temp`—; pide la marca 2026120901: con el c6 anterior falla, la cuota entra; la **171** y la **172**, las de C-F25 del 3-dic: la tasa de un préstamo —la tabla de lo que se lee y lo que no, con «6 9», «6%9», «6.99% APR» y compañía, y un préstamo que se da de alta y se cambia— y los mensajes de `fn_banco_saldo_texto` para lo que no es un número, solos y por Conciliar; todo el archivo pide la marca 2026120301, y con un c6 anterior para y lo dice; la **170**, la de C-F23 del 28-nov: un saldo o un monto escrito con un espacio dentro —«6 50», «25 000.00»— o con coma decimal —«6,50»— no se lee y dice cómo escribirlo; la tabla de lo que se lee y lo que no, y Conciliar, un lote a mano y uno en CSV —releído por `fn_banco_verificar`—, un préstamo, una póliza y el journal de la nómina; la **168** y la **169**, las de la Fase 11c del 14-nov: «GUSTO» como palabra entera en el débito y en el depósito —las descripciones que sí son de nómina y las que no, por la Bandeja y por `fn_banco_dice_nomina`; un Zelle nunca es de nómina; la guarda del patrón, el patrón ajustado que manda y el rastro del de fábrica—; piden la marca 2026111401: con un c6 anterior el archivo para y lo dice; de la **164** a la **167**, las de la Fase 11b del 13-nov: el papel de los asientos de la nómina por `v_papel_fases` y `fn_banco_papel_nomina`, sin el código del teléfono un texto sin cifras, los textos del débito de nómina y la devolución de Gusto; la **162** y la **163**, de la ronda 5 del 9-oct: los préstamos de cuota semanal —52 cuotas al año, el interés por semana, la porción corriente de un año de cuotas, la regla de los días por período— y lo que encontró su verificación —varias cuotas registradas antes que el banco a 7 días, el recargo del banco con una cuota posterior y `fn_prestamo_cuota_anular`, el extra chico como recargo, el pago que no cubre el interés, la frecuencia como se escribe—; las dos salen «omitida» sin las cuentas 2540 y 2550 del c1 del 9-oct; la 101 a la 134 son las de la ronda 4: de la 101 a la 117, el casado y la bandeja; de la 118 a la 128, la entrada —el importador y los lotes— y la seguridad; de la 129 a la 133, la apertura y el primer mes; la 134, el tiempo en producción; de la 135 a la 142, las de la ronda 4b: el dinero al patrimonio del accionista y tu cuenta personal, la reserva y la tarjeta nuevas antes de su primer estado de cuenta, la conciliación del mes sin la de apertura y el anticipo de una obra; de la 143 a la 153, las de la ronda 4c: quién es el otro lado de una transferencia —R3 y lo que se junta a mano, «Desde …» con tu cuenta personal dada de alta, el depósito que nombra una cuenta de la empresa, la transferencia que nombra a alguien sin número, la línea de crédito dada de alta por su número, el orden de los botones, el pase a tu cuenta personal con tu aportación ya clasificada, la baja de la personal—, «TO CHK ...7781», que no es un cheque, y la marca de la versión en la firma de cada propuesta; de la 154 a la 161, las de la ronda 4d: **EL CONTROL** —la 154: lo casado cuyo banco y cuyo libro se contradicen sin su motivo escrito sale en rojo en `fn_banco_control` y en `fn_banco_verificar`, su conciliación no se confirma, y lo coherente no sale—, R1 con un asiento escrito a mano, el cobro que c3 registra con su movimiento, lo que EL CRITERIO no leía —los 4 últimos de tu tarjeta personal, la tarjeta de otro emisor, el cheque, un nombre de QuickBooks que es solo cifras (como «1007», la Gold; la prueba usa «1066»: desde la apertura real, ····1007 sí es la Gold, por el paréntesis del nombre de QuickBooks)—, el duplicado que trae el número, la partida de la apertura con lo que llega de tu cuenta personal, la línea de crédito dada de alta después y los botones de antes), todas con `ok = true` (también quedan en `pruebas.c6_resultado`, con la hora de la corrida). Usa cuentas de prueba propias (el banco 1098, la reserva 1097 y dos tarjetas ····9996 y ····9995) que se deshacen con cada prueba: ni tus movimientos ni tu apertura se cruzan con ellas, y con el banco ya en uso (lo casado y lo clasificado de verdad, la caja chica fondeada desde el banco, la póliza de QuickBooks con su `saldo_corte`) sigue en verde: cada prueba mide lo que hace su escenario. Si de verdad diste de alta uno de los números que usan las pruebas (tu cuenta personal ····7781, el número de la reserva ····1097 con su lote vacío, o ····1098, ····8896, ····5555), cada prueba lo aparta dentro de ella y vuelve como estaba al deshacerse (ronda 4c; antes salían 38 en rojo, MX004); solo un estado de cuenta de verdad de una cuenta de la empresa que termine como una de prueba las pondría en rojo (MX004: avisa). Pueden salir «omitida» (y no es un fallo): la **10** sin dos días del mes sin visitas en el calendario (o sin `eventos` o sin una segunda obra), y la **96** sin tres días seguidos sin visitas; la **22**, la **46** y la **88** cuando octubre ya está cerrado (prueban la amortización del primer mes) **o cuando ya amortizaste un mes posterior con octubre abierto** (la marcha en paralelo: amortizar octubre entonces se niega, MX008, y es la regla), y la **64**, la **92** y la **99** también (prueban la primera semana y el primer mes después del corte); la **30**, la **63**, la **64**, la **92**, la **99**, la **107**, la **109**, la **110**, la **116**, la **120**, la **140**, la **144**, la **145**, la **146**, la **148** y de la **154** a la **161** si el período de la apertura está cerrado sin asiento de apertura; la **107**, la **109**, la **110**, la **116** y la **140** cuando el mes abierto más antiguo ya no es el primero después del corte (como la 99), y la **109** y la **140** también **en cuanto la apertura de verdad esté posteada** (prueban lo de antes de conciliarla, con una apertura de prueba que lleva el banco 1098); la **129** y la **130** (los Undeposited Funds y los préstamos contra la apertura: postean una apertura de prueba con `fn_apertura`) en cuanto la apertura de verdad esté posteada o con la apertura cerrada (la 130, también con préstamos de antes del corte ya registrados: el bloque 5 de la apertura, o uno con su saldo a mano); la **34** sin nadie del equipo activo; la **47**, la **88**, la **89**, la **95**, la **99**, la **101** y la **133** sin el mes siguiente abierto; la **72** y la **91** sin la tabla `horas`; la **36**, la **37**, la **47**, la **48**, la **67**, la **71**, la **72**, la **73**, la **91**, la **97**, la **118**, la **121**, la **126**, la **131** y la **133** si la app estaba usando lo que tocan (esperan 2 s y se saltan), y la **153** si alguien cambiaba a la vez la función de la marca del banco (cambia `fn_banco_version` un instante y se deshace). Y la **83**, la **84** y la **106** si un ticket DE VERDAD por exactamente 107.00 (el cargo de esas pruebas) espera en la bandeja de los puentes: se le propondría al cargo de prueba como «su ticket». Los comercios de las pruebas son inventados («C6 PRUEBAS FERRETERIA»; antes, THE HOME DEPOT): el 15-oct, en producción, un ticket de verdad de Home Depot por 114.47 esperando en esa bandeja (su tarjeta sin dar de alta) se le proponía a los cargos de prueba de 107.00 —a menos del 12 % y con el mismo nombre— y las tres salían en rojo; la regla del banco está bien, la prueba no medía lo suyo. La **61** (va la última) comprueba que nada quedó. **Del 1-dic al 9-dic la 131 salía en rojo por la fecha** (obtenía «sin_mes=f» y esperaba «sin_mes=t»: su tarjeta de prueba ····9996 no cubría el mes anterior al de hoy; no era un fallo del banco, y `c6-nomina.sh` y `c6-partes.sh` salían en rojo solo por ella). **Arreglada el 9-dic (C-F20)**: pone «hoy» justo en el día que dice (`pg_temp.c6_fingir_hoy_justo`: el siguiente al fin de su mes), se corra cuando se corra; lo que prueba no cambia (el 9-dic, las 173 en verde). Tardan unos 22 s en el banco (20,2 s en 16.13 y 22,2 s en 17.6 el 3-oct, con las 161 de la ronda 4d; con las 153 de la 4c, 19,4 s y 19,9 s; con las 142 de la 4b, 17 s y 18,5 s —con las 134, 19 s y 20 s; con las 128, 17 s y 18 s—; con el año de Edgar encima —`c6-volumen.sh` con 200 por mes y 2.500 movimientos—, 27 s en 17.6 con la 4b; con un año de banco encima —666 por mes y 9.990 movimientos—, 33,7 s en 16 y 36,8 s en 17.6 el 3-oct con la 4d —en otra corrida ese día, 36,0 s y 38,4 s— (la de la 4c, ese día en la misma máquina, 38,5 s en 17.6: lo que añaden las 8 nuevas, unos 2,5 s, lo devuelve la revisión con cuentas, que ya no pide los cuadres del control); con la 4c, 34,5 s y 37,5 s —con la 4b, 32 s y 35,5 s; ese día, sobre la misma base del año, la de la 4b tardaba de 36,4 a 38,1 s en 17.6 y la de la 4c de 38,7 a 41,2 s en copias hechas aparte: el banco de pruebas varía de una corrida a otra; lo que añade la 4c son sus 11 pruebas, unos 2 s—; el día de la 4b, la de la ronda 4 tardaba de 41 a 42 s en 17.6: el banco de pruebas iba más lento que cuando la midió la ronda 4 (38 s), y la 4b le quitó a c6 lo que más pesaba en cada «Casar» y en cada control; el 2-oct, con 117, 35 s; el 27-sep, con 100, 32 s y 38 s; en producción, calcula tres o cuatro minutos: c4-pruebas tarda allí diez veces lo del banco); si el SQL Editor se cansa, `select * from pruebas.c6_resultado order by n;`. |
| 12 | `docs/conta/c7-plaid.sql` (17-oct; **solo cuando Edgar diga**: la conexión automática con Plaid) | **4 filas**: `plaid_config` con la URL de la función de borde; `plaid_rutina_secreto (cópialo a PLAID_RUTINA_SECRETO)` con un valor de 64 caracteres que va a Edge Functions → Secrets (nunca al chat); `conexiones` 0; `rutina pg_cron` `0 11 * * *`. Antes, en Edge Functions → Secrets tienen que estar `PLAID_CLIENT_ID`, `PLAID_SECRET` y `PLAID_ENV`. Los pasos completos, abajo («Después de c7»). |
| 13 | `docs/conta/c7-pruebas.sql` | La tabla `_pruebas`: **21 filas**, todas con `ok = true`: quién llama qué (la función de borde, que entra como `postgres`, sí; `service_role`, el dueño, el equipo y anon por la API, no: ninguna `fn_plaid_*` está en la API), el token en Vault y nunca en la tabla, la tarjeta propuesta por sus 4 últimos, fijar la cuenta con sus reglas (una tarjeta no va a un banco ni al revés, dos cuentas no van a la misma, dos conexiones tampoco), recibir lotes **en nombre del dueño** (`importado_por` el dueño, `importado_rol` el de la conexión: `postgres`), todo o nada, lo repetido y lo quitado, el error y su limpieza, desconectar y volver a conectar conservando lo fijado, la rutina con su secreto, **el freno** de las cuentas sin fijar, y (la **21**) que los controles de c2 («permisos») y c6 («protecciones del banco») **siguen en verde** con c7 puesto. La **15** sale «omitida» en producción (pg_net de verdad no guarda las llamadas; en el banco sí se mira). Nada queda, ni en Vault. |
| 14 | `docs/conta/s1-mfa.sql` (24-oct; **solo cuando Edgar diga**: el código del teléfono en la entrada) | **3 filas**: `pre_request del rol authenticator` = `pgrst.db_pre_request=public.fn_mfa_exigir`; `fn_mfa_exigir la ejecutan` = `anon, authenticated, service_role`; `factores TOTP verificados hoy` = 0 (hasta que Edgar active el código desde la app). Antes, en Supabase → Authentication → Multi-Factor Auth, TOTP encendido. Para apagarlo de urgencia: `alter role authenticator reset pgrst.db_pre_request; notify pgrst, 'reload config';`. |
| 15 | `docs/conta/s1-pruebas.sql` | La tabla `_pruebas`: **8 filas**, todas con `ok = true`: sin factor pasa; con factor verificado y sesión aal1 frena con el código `MFA`; con aal2 pasa; un factor sin verificar no frena; anon, service_role y sin JWT pasan; el equipo pasa aunque el dueño tenga factor; `fn_mfa_estado` no enseña el secreto; nada queda. |
| 16 | `docs/conta/p1-stripe.sql` (27-oct; **ya pegado en producción el 30-oct**: los cobros en línea con Stripe) | Su tabla final sin `false`; después `select * from v_stripe_control;` sin rojos. Los pasos de la llave, el webhook y la función `stripe` están en la cabecera del archivo. |
| 17 | `docs/conta/p1-pruebas.sql` | La tabla `_pruebas`: **46 filas**, todas con `ok = true` (la **32** y la **33** salen «omitida» si no se puede hacer una conciliación de prueba de la 1010; no es un fallo). |
| 18 | `docs/conta/c8-contador.sql` (31-oct; **solo cuando Edgar diga**: la IA contable de la fase 7) | **12 filas** (desde la 7c): `contador_config` («claude-opus-5-5 · effort low · activa · hasta 20 por ráfaga · tope propio $30.00…»), `dueño` (Edgar), `tablas` (las cuatro `contador_*`; desde la 7b dice cuántas propuestas pendientes traen obra propuesta), `el gasto se anota en` (`asistente_uso`; `asistente_costo_mes` es la vista de la app), `cuentas que se proponen` (unas 53), `esperan propuesta` (los «sin ticket» de la bandeja), `última ráfaga`, `control` («0 cuadres rojos · 1 alarmas»: la **73**, «la llave y la función», es la esperada hasta la primera ráfaga y se apaga sola), `rutina (propone sola)` (la URL de la función, activa, las horas de hoy en Miami, la última corrida), `rutina pg_cron` (las dos tareas, o «sin pg_cron en esta base»), **`contador_rutina_secreto`** (el valor que va a Edge Functions → Secrets → `CONTADOR_RUTINA_SECRETO`: se copia de aquí, nunca se escribe en un archivo) y `siguiente paso`. Si falta algo de c2, c6, las cuentas, las horas/materiales/proyectos de la app o Vault, para con **MX000** y no queda nada. Pegarlo dos veces no hace daño (el secreto solo nace la primera vez). **(5-dic, C-F3: el freno del prestamista en el botón de antes.)** `fn_contador_clasificar` (la única puerta de c8 al libro: «Así es» y «Según yo») pregunta antes a `fn_bandeja_freno_c8` de c17, si existe (por su nombre: c8 sigue pegándose antes que c17 y funciona sin ella); si contesta, MX008 y no se registra nada: ni asiento, ni la propuesta cerrada, ni regla aprendida. Las mismas 12 filas. En producción basta el arreglo `docs/conta/arreglos/2026-12-05-freno-prestamista.sql` (ver la fila 36). |
| 19 | `docs/conta/c8-pruebas.sql` | La tabla `_pruebas`: **39 filas** (la **39**, de C-F3 del 5-dic: la cuota de un prestamista por la puerta de c8 frena con MX008 y no deja nada, con una función de mentira que se deshace, así vale con c17 y sin ella; 25 de la fase 7; 26–32 de la 7b: las pistas de la obra, la IA que propone obra, la regla con candidata, aprobar con la obra, el cuadre 64, la obra que se cierra después, la obra de la línea; 33–38 de la 7c: la fase y los materiales, la confianza calibrada caso por caso, `obras_top` y `obra_fuerte`, `fn_contador_programado` con el shim de pg_net, `fn_contador_rutina_marcar` y la alarma 74, el marcador del mes), todas con `ok = true` (también en `pruebas.c8_resultado`). Cada prueba siembra sus cargos «C8 PRUEBA …» y los deshace, y las que aplican reglas aparcan antes las reglas reales (las anteriores a la transacción): no toca la bandeja real, vale con la bandeja de producción llena y no gasta tokens. Después: la llave `ANTHROPIC_API_KEY` y el secreto `CONTADOR_RUTINA_SECRETO` en Supabase → Edge Functions → Secrets, la función `contador` (Verify JWT apagado) y `…/contador?paso=salud` (`rutina: true`); en la app, la Bandeja propone sola al abrirla (o «Proponer ahora»). El e2e de esta capa: `node pruebas/conta/contador-e2e.mjs [bd] [puerto]` (143 comprobaciones desde cero, 140 sobre una base hecha; IA simulada en el puerto 8895, la función en el 8896; `DENO=…` para el modo Deno, `SIN_DENO=1` para el de Node; `CONSERVAR=1` / `SIN_CONSTRUIR=1` como el de Stripe; el secreto de la rutina se fabrica al vuelo y nunca se escribe). |
| 20 | `docs/conta/c9-cierre.sql` (7-nov; el 10-nov se le añadieron las filas 170 y 171 de la revisión, que miran los controles de c10 si está, y el 12-nov las filas 172 y 173 —los controles de c11— y 174 a 177 —los de c12—, y el bucket «cierres» pasó a pedir el código del teléfono (aal2) para leer y subir; el mismo 12-nov, con la Fase 12a, la fila 178 —la cédula de c13— y la 179 —W-9 y TIN de c14—, y la 160 —el COI de cada sub— que ahora arma c14 si está (las tres, avisos que no detienen); el 13-nov, con la Fase 11, las filas 180 a 183 —la nómina de c15: los cargos de Gusto del mes casados, cada nómina del mes posteada y sus cuadres detienen; sus avisos avisan—; el 9-dic, con C-P9, las filas 184 a 186 —la Bandeja nueva de c17— y 187 y 188 —las cuentas en inglés y el paquete fiscal de c18—, y la marca de la versión, 2026120901 (`fn_cierre_version`: la primera que la lleva): **se vuelve a pegar después de c10, c11, c12, c13, c14, c15, c17 y c18**, es idempotente; **solo cuando Edgar diga**: el cierre del mes de la fase 8; antes tienen que estar c1, c2, c3, c4 y c6 —c8, p1 y c10 son opcionales: si están, el cierre los mira—) | **13 filas** (12 hasta el 9-dic): `cierre_config` («ronda activa · reserva_pct sin fijar (lo dice el CPA) · depreciación linea_recta · aviso al teléfono sí»), `tablas` (las siete: `cierre_config`, `cierres`, `cierre_revisiones`, `ronda_resultados`, `activos_fijos`, `activos_depreciaciones`, `reserva_estimados`, con sus conteos; desde el segundo pegado `cierre_revisiones` ya dice 1: es la revisión del siguiente período que el mismo pegado guarda al contar «qué lo detiene hoy», no un rastro), `vistas` (las seis: `v_cierre_estado`, `v_cierres`, `v_ronda_ultima`, `v_activos_fijos`, `v_reserva_impuestos`, `v_dr15_mes`), `bucket cierres` («existe (privado) · policies: 4 de 4»: el dueño, con el código del teléfono, sube y lee; nada se borra ni se pisa por la API), `períodos` (la apertura y los meses: abierto o cerrado, y si ya terminó), `siguiente cierre` (cuál toca y su confirmación exacta: «CERRAR LA APERTURA», después «CERRAR OCTUBRE 2026»), `qué lo detiene hoy` (cuántos controles que detienen están en rojo y cuántos avisos, con la consulta para verlos: `select * from fn_cierre_revisar('2026-09-APERTURA');`), `activos fijos` («ninguno todavía…» hasta la f12), `reserva 1030` (lo que dice `v_reserva_impuestos` y el próximo estimado), `ronda` («activa · a las 11:45 UTC (hoy en Miami: 6:45 de la mañana, tras Plaid y el contador) · última corrida: …»), `ronda pg_cron` (`mxp-ronda-contable` a `45 11 * * *`, o «sin pg_cron en esta base»), `la bandeja y las cuentas en inglés` («ok: el cierre ya revisa también la Bandeja nueva (c17: está pegada) y las cuentas en inglés y el paquete fiscal (c18: está pegada) · versión 2026120901») y `siguiente paso`. Si falta algo de c2, c3, c4, c6, las cuentas 1030/1590/2300/3200/6950, el editor o el dueño activo, para con **MX000** y no queda nada. Pegarlo dos veces no hace daño (la configuración, los cierres y las revisiones se conservan). Con c9 puesto, `select * from fn_verificar_cadena();` sigue con los 10 en `true` y las suites de c2, c3, c4, c6 y c8 siguen en verde: c9 no crea ninguna función SECURITY DEFINER (todo entra como el dueño por la API, con `es_dueno()` dentro; las tablas con RLS solo para el dueño), y `fn_ronda`, `fn_cierre_pegado` y `fn_cierre_precondiciones` no están en la API. **(9-dic, C-P9: el cierre mira también la Bandeja nueva y las cuentas en inglés.)** Los cuadres de `fn_bandeja_control` (fila 184) y los de `fn_fiscal_control` (187) detienen, y sus avisos (185 y 188) avisan. La 186, solo en un mes, detiene si algo ya registrado del mes espera una respuesta en la Bandeja (un cargo cuyo recibo llegó después: el gasto está dos veces hasta que Edgar diga «es su recibo» o «es otra compra»). Un movimiento del mes sin contestar lo sigue frenando la 40, una sola vez; con c17 dice además cuántos tienen una propuesta del «Dímelo» esperando y manda a los botones de la Bandeja nueva. Sin c17 o sin c18, su fila lo dice en verde y no frena. **En producción se pega este archivo entero encima del c9 que haya: no hay arreglo aparte.** |
| 21 | `docs/conta/c9-pruebas.sql` | La tabla `_pruebas`: **41 filas** (9-dic, C-P9: de la **37** a la **41**, la Bandeja nueva y las cuentas en inglés en la revisión del cierre: la 37, la marca y las filas fijas 184 a 188 con su nivel y su página, en la apertura y en un mes; la 38, sin c17 y sin c18 —se quitan dentro de la prueba y se deshace— la 184 y la 187 lo dicen en verde y no frenan; la 39, un cuadre de la Bandeja en rojo detiene y `fn_cierre_cerrar` no cierra, **MX010**, y un aviso suyo avisa; la 40, la Bandeja del mes: un movimiento sin contestar frena una sola vez, y el recibo que llega después frena por la 186; la 41, un cuadre de las cuentas en inglés detiene y un aviso avisa. La 1, la 3 y la 36 piden además la marca 2026120901. Con un `c9-cierre.sql` anterior al 9-dic salen en FALLA la 1, la 3, la 36, la 37 y la 38, y la 39, la 40 y la 41 si c17 y c18 están: se vuelve a pegar c9 entero. La 39 y la 40 salen «omitida» sin c17, y la 41 sin c18), todas con `ok = true` (también en `pruebas.c9_resultado`; unos 30 s en el banco con las 36 de antes; el 9-dic, con las 41 y la máquina ocupada, 122 s): el pegado y las precondiciones (MX000, y el 42501 si se llaman desde la app), la API (anon, service_role y el equipo fuera con 42501; el dueño entra), el catálogo (nada DEFINER, nada de la ronda en la API, RLS y guardas MX003 en las siete tablas), `v_cierre_estado`, la revisión en orden (el orden de los períodos, el calendario de Miami, el asiento de apertura, el cuadre, los cargos sin clasificar, las propuestas de la IA, la conciliación al último día del mes, la 2010, las obras, los recibos sin foto y sin impuesto, 1590 = activos, la depreciación del mes, y las capas c2/c6/c4/c3/p1/c8 con sus nombres), **MX010** cuando algo detiene, la confirmación exacta (22023 con el texto que falta), **el cierre** de la apertura y de octubre (se deshace) con MX002 después por `fn_postear` y por el SQL Editor y el `ajuste_cpa` en noviembre con `afecta_periodo` octubre, el export (la carpeta `AAAA-MM/`, el sha256, repetible con historial, nada se pisa ni se borra), la ronda (las filas, los 90 días, un rojo nuevo → un push por `fn_cartero`, repetido → ninguno, `mxp.cierre_sin_push` → ninguno, la balanza de un mes cerrado que cambia → rojo que detiene), los activos (alta, baja, depreciación idempotente Dr 6950 / Cr 1590), la reserva 1030 y el estimado a 15 días, el DR-15, el hash del mayor, la configuración, que nada queda, que la cadena sigue en verde y el pegado dos veces. Salen «omitida» (no es un fallo) la **10** si c8 no está, la **14** si c3 deja el ticket de prueba pendiente por una regla sin confirmar, la **22** si no hay nada abierto que cerrar, la **7** si la apertura ya está cerrada, la 6, 9, 11–17, 21 y 30 si no hay un mes terminado y todavía abierto (en producción: el mes pasado, antes de cerrarlo), y la **11**, **23**, **24** y **27** (y la **6**, que cierra la apertura para probar el orden) si el banco o la apertura no se pueden poner en verde aparcando lo pendiente dentro de la prueba: dicen qué quedó en rojo y, tal cual, lo que c6 dijo al negarse (por ejemplo, si faltara la conciliación de apertura de la 1010: «conciliar 1010 al 2026-10-31: MX008 La conciliación de 1010 al 2026-10-31 no se confirma todavía. Lo que falta: la diferencia es …, y falta la conciliación de apertura de 1010 …», lo mismo que Edgar ve en Conciliar; se resuelve con `fn_conciliacion_apertura` y la suite vuelve a correr esas pruebas). La **15** vale también cuando ya hay activos fijos de verdad (tras la f12, con la cédula del CPA): resta de 1590 lo que esos activos ya explican y da de alta el suyo por el resto, así que no sale en FALLA ni en «omitida» por eso. Cada prueba siembra lo suyo con «C9 PRUEBA …» y lo deshace (MXT00): vale con los datos de producción, sin suponer que esté en verde, y no toca la bandeja real. Si «permisos» de c2 ya estaba en rojo antes de la suite por una función **ajena** a c9 (hoy en producción, `fn_costos_marcar` del otro chat), la 4 y la 35 la nombran entre paréntesis y no la cuentan, y la 26 le quita la API solo dentro de su bloque, que se deshace: no sale FALLA por algo que no es del cierre (el cierre de verdad sí se detiene por eso, en el control 100). (14-dic, C-F39: no manda nada a la pantalla hasta el final y confirma lo guardado antes de enseñar la tabla, así que si el SQL Editor deja de esperar, `pruebas.c9_resultado` queda igual —lo prueba `editor-cortado.py`—; cada fila trae `segundos`, lo que tardó su prueba, y `hora`; en el banco, `psql -1` dice al final «WARNING: there is no transaction in progress», que es su propio COMMIT.) |
| 22 | `docs/conta/c10-costo-obra.sql` (10-nov, v2: con lo que las dos revisiones encontraron; **solo cuando Edgar diga**: el jornal repartido por horas y el costo por obra de la fase 9; antes tienen que estar c1, c2, c3, c4 y c6 —c7, s1, p1, c8 y c9 son opcionales: no los necesita—; con la pantalla de Contabilidad cerrada) | **10 filas** (9 hasta la v4; la décima, «la cuadrilla, sola», es de la v5 del 15-nov: al final de esta fila): `jornal_config` («cuenta del jornal 5200 · lo sin obra SIN FIJAR · burden estándar SIN FIJAR · avisa si la tarifa que sale se aleja más de un 25 %»), `tablas` (las cinco: `jornal_config`, `jornal_personas`, `jornal_repartos`, `jornal_reparto_lineas`, `jornal_reparto_horas`, con sus conteos: 0 recién pegado), `vistas` (las seis: `v_jornal_pendientes`, `v_jornal_repartos`, `v_jornal_personas`, `v_jornal_control`, `v_margen_obra`, `v_margen_control`), `personas dadas de alta` («ninguna todavía: sin persona dada de alta, ningún pago se reconoce solo»), `pagos reconocidos hoy` («ninguno en la Bandeja» hasta dar de alta a alguien), **`qué falta`** (a quién falta dar de alta —quien tiene horas en los últimos 90 días—, la cuenta de la mano de obra sin obra con cuántas horas sin obra hay, y el burden estándar; «nada: todo listo» cuando está), `costo por obra` (cuántas obras, cuántas con costo en el libro y cuánto, cuántas parciales —ya andaban antes del 1-oct-2026— y cuántas horas con pago real y a estándar), `control` («jornal: 0 de 11 en rojo · margen: 0 de 6 en rojo»; del jornal, el 35, el 60, el 70 y el 80 son avisos —horas que llegaron tarde a una semana ya repartida, un patrón o una cuenta que ya no sirve, un pago de alguien dado de alta resuelto por otro camino, una propuesta de la IA que quedó abierta en un pago repartido— y los demás cuadres) y `siguiente paso`. Si falta algo de lo que da por hecho, para con **MX000** y dice qué (no queda nada); si alguien tenía abierta la pantalla, para con **55P03** («lock timeout»), no queda nada y se vuelve a pegar. Volver a pegarlo no pisa la configuración, ni una persona dada de alta, ni un reparto; y la v2 se pega igual encima de la primera, con sus repartos (probado con 11 aplicados y 3 deshechos: los controles, en verde). Después, una vez: `select fn_jornal_config('{"burden_estandar_pct": 0}');` (0 si a los ayudantes no se les carga nada encima de su tarifa; mientras esté sin fijar, la mano de obra estándar sale vacía y lo dice) y, si hay horas sin obra, `select fn_jornal_config('{"cuenta_sin_obra": "7900"}');` (o la cuenta que diga el CPA: de costo o de gasto, que no exija obra). En la app (cuando esté su pantalla): Contabilidad → Bandeja → en el Zelle de un ayudante, «Es mano de obra: repartir por sus horas». No depende de nada del otro chat (`horas_tareas`, `costos_revision`, `v_estimado_vs_real_obra`…): se instala y funciona sin ello. **(13-nov, Fase 11b, v3.)** La hora que pagó una nómina es «con pago real» (lee la marca sin dinero de c15, `fn_nomina_horas_con_pago()`, sin el código del teléfono): ya no va además a estándar, y **desde aquí ya se puede fijar el burden estándar**. Sin c15, como antes. **(14-nov, Fase 11c, v4: dos textos.)** El aviso de «Así es» en un mes devengado y el control 50 dicen lo que hace el c3 de ese día (el devengo se pone al día solo). Va con c3: los dos o ninguno. Con volumen: `./c10-volumen.sh <bd>`. **(15-nov, v5: la cuadrilla, sola. Lo decidió Edgar: los Zelle a la cuadrilla entran solos al libro y un cheque pregunta de quién es.)** Una fila más, **`la cuadrilla, sola`**: la marca de la capa (`fn_jornal_version()` = 2026111501; c10 no tenía marca y nadie la compara), si lo automático está ENCENDIDO (de fábrica) o APAGADO (y cómo se enciende), a quién reconocerá sola la base por su nombre y a quién no puede con su porqué, a quién dio ya de alta sola, de los pagos reconocidos hoy cuántos entrarían solos, cuántos esperan a que termine su semana y cuántos piden una respuesta, cuántos cheques esperan su pregunta, y la tarea sin pantalla («pg_cron, hora UTC: … `mxp-jornal-solo-manana` (12 11 * * *) y `mxp-jornal-solo-tarde` (50 20 * * *)»; en una base sin pg_cron, «sin pg_cron en esta base: entra solo al abrir Contabilidad»). Lo demás que cambia en la tabla: `tablas` nombra seis (la nueva, `jornal_pagos`: lo que Edgar dijo de un pago y el último intento que no entró) y cuenta cuántos repartos entraron solos; `vistas`, siete (la nueva, `v_jornal_cheques`); `personas dadas de alta`, con lo automático encendido y nadie todavía, dice «ninguna todavía: al abrir Contabilidad la base da de alta sola a quien puede»; y `control` dice «jornal: 0 de 12 en rojo · margen: 0 de 7 en rojo» (el nuevo es el **85**, un aviso: un pago a la cuadrilla que espera en la Bandeja con su semana ya terminada; la revisión de c9 lo lleva a su fila 171 sin tocar c9). **Ojo al pegarla sobre una base que ya tiene pagos de la cuadrilla esperando** (personas dadas de alta antes, con su semana terminada: producción): esa fila cuenta también los avisos, así que recién pegada dice «jornal: 1 de 12 en rojo (jornal: ningún pago a la cuadrilla espera en la Bandeja con su semana ya terminada)» —el 85, por esos mismos pagos: es lo esperado, el pegado no registra nada— y vuelve a 0 cuando entran solos y Edgar contesta los que preguntan. Nada renombrado ni DEFINER: una tabla, una vista, nueve funciones (48 en total) y columnas de más al final de tres vistas. Volver a pegarlo no cambia ningún dato y **no vuelve a encender lo automático** si Edgar lo apagó; encima de la v4 con repartos, los de antes quedan como «a mano» (`origen = 'mano'`) y las personas, como dadas de alta por Edgar. Se apaga y se enciende en la app (Costo por obra → Ajustes) o con `select fn_jornal_config('{"solo": false}');`. No pide volver a pegar c3, c6, c8, c9 ni c15: no se tocan. Con volumen, `./c10-volumen.sh <bd>` mide además la rutina con 40,000 reportes de horas delante: llamada como la app (el dueño por la API, tope de 8 s) hasta «completo», da de alta sola a quien falta y registra doce pagos sin que ninguna llamada pase del tope (su presupuesto son 3 s: corta y dice cuántos quedan), y lo que la pantalla lee de más contesta por debajo del suyo (45 comprobaciones, unos 35 s). **(15-nov, la revisión de la v5, antes de pegarla: nada renombrado, ni una tabla, vista o función de más; siguen siendo 10 filas.)** (1) **La obra terminada, no aprobada o sin aprobar ya no frena el registro solo** (se decidió con la Bandeja de verdad delante: las obras se terminan después del trabajo, las horas dicen en qué obra se hizo y su parte va a esa obra igual): el pago entra y el aviso queda como nota (en lo que devuelve la rutina, `registrados[].avisos`, y en el reparto, `jornal_repartos.avisos`: «Registrado solo» la enseña). La tarifa lejos, la semana anterior sin pago y todo lo demás siguen frenando. (2) **Un aviso nuevo de la propuesta, `horas_tras_terminada`**: horas con fecha posterior al día en que su obra se dio por terminada (`proyectos.completado_el`, si la base lo trae: la app no deja reportar horas en una obra terminada, así que es una vuelta de garantía o un reporte en la obra equivocada, y eso no se sabe sin Edgar); como todo aviso nuevo, frena el registro solo y no el «Así es»; no avisa una obra reabierta ni una terminada sin su día de término. (3) **La rutina avanza siempre**: cuando corta por reloj devuelve `sigue` (el último pago que miró) y la llamada siguiente lo manda en `despues_de`; antes cada llamada volvía a empezar por el pago más viejo, y con bastantes pagos esperando una respuesta los nuevos no entraban nunca desde la pantalla. (4) **En nombre de alguien**: `fn_jornal_solo` y `fn_jornal_pago`, desde el SQL Editor sin sesión, 42501 (registraban sin decir quién); sin pantalla, `select fn_jornal_solo_programado();`. (5) **La pantalla enseña cómo lo escribió el banco** en «Registrado solo» y en Repartos («El banco: «Zelle payment to …»», en lo que entró solo por el nombre de la persona; un cheque no: de quién era lo dijo Edgar): nadie vio la tarjeta de ese pago antes de que entrara, y un pago a otro que se llama igual (un perfil con una sola palabra de nombre y un proveedor que empieza igual, con un monto parecido a lo que valen sus horas) solo se puede ver ahí; `pantalla.js` lo comprueba (la escena de la cuadrilla sola: 60 comprobaciones). `./c10-volumen.sh` lo mide con su parte 5: veinte pagos que preguntan delante de uno que entra; sin decirle por dónde seguir, tres llamadas vuelven a empezar y el pago sigue en la Bandeja; como la app, cada llamada avanza y el pago entra (49 comprobaciones, unos 50 s). **(9-dic, C-F8: con solo el nombre de pila un pago no entra solo; marca 2026120901.)** A quien la app dio de alta sola con un nombre de una palabra, su pago se propone en la Bandeja (su tarjeta, con el reparto hecho) y espera el «Así es» (pregunta `solo_nombre`): ya no entra solo. Entra solo quien se reconoce por nombre y apellido, o por el patrón puesto en Costo por obra → Personas. En producción no se pega este archivo, sino el arreglo `docs/conta/arreglos/2026-12-09-ayudantes.sql` (el de la fila 3), que pide el c10 de la marca 2026111501. |
| 23 | `docs/conta/c10-pruebas.sql` | La tabla `_pruebas`: **84 filas** (9-dic: la **83**, de C-F28, un pago «a la cuadrilla» que el banco dice que va a un prestamista no entra por esta capa, ni con «Así es», ni solo, ni al decir de quién es un cheque: c10 no cambia, pide el c6 de la marca 2026120901 y con uno anterior sale en rojo; la **84**, de C-F8, con solo el nombre de pila un pago no entra solo: pide el c10 de la marca 2026120901, y con el de antes fallan ella, la 1 y la 66, que se pusieron al día; C-F20: la 31, la 49 y la 53 ya no dependen del día de la semana en que se corren, ni la 57 de que sea enero; de la **62** a la **64**, las de la Fase 11b: las horas que pagó una nómina; el 14-nov, Fase 11c, se pusieron al día la 20, la 30, la 39 y la 55 con el c3 y el c6 de ese día; de la **65** a la **82**, las de la cuadrilla sola, v5 del 15-nov, con las dos de su revisión —la 80 y la 81—: al final de esta fila), todas con `ok = true` (la 61 —el cierre mira la mano de obra repartida: filas 170 y 171 de su revisión— sale «omitida» si el `c9-cierre.sql` de esa base es el de antes del 10-nov: se vuelve a pegar c9 y se corre otra vez) (también en `pruebas.c10_resultado`; con las 82, unos 35 s en el banco —30 s con las 64 de antes—): el pegado y las precondiciones (MX000; 42501 desde la app; una función con nombre de c10 que no es de c10 no se pisa), la API (anon y service_role 42501; el equipo, con un pago SUYO repartido, 42501 en las siete funciones y cero filas en tablas, vistas y auxiliares; el dueño entra), el catálogo (nada DEFINER, ningún prefijo de otra capa ni del otro chat, RLS y las policies justas, vistas `security_invoker` que no fijan columnas de c2 ni leen vistas de otras capas; «permisos» de c2 y las «protecciones» de c6 y c4 en verde), la guarda MX003, la configuración y las personas, **el núcleo** (la suma es el monto al centavo con 1, 2, 7 y 12 grupos, montos que no dividen, horas con decimales, los mayores restos y sus desempates a mano, determinista, con CO, con horas sin obra, sin horas), **la regla del período** (cada día de la semana, el cambio de hora del 1-nov-2026 y del 14-mar-2027, el fin de año, otra zona horaria, fechas a mano), **la propuesta** (reconoce por el patrón y solo a los dados de alta, también por la nota del banco; ni un abono ni un movimiento resuelto; cada aviso, uno por uno: sin horas, la tarifa lejos con su umbral, sin tarifa, obra terminada o cancelada, obra sin aprobar, falta la cuenta de lo sin obra, una cuenta que ya no sirve, horas ya cubiertas, se pisa con otro reparto, «es otro pago de las mismas horas», fechas posteriores al pago, posible duplicado, las horas que ya van en el devengo estándar del mes; y la propuesta pendiente de la IA), **aplicar** (el asiento por el camino de c6: la línea del banco y una por obra y CO a 5200, con su obra, su CO y la persona como tercero; el movimiento casado; las horas aprobadas por c3 con lo que Edgar vio; el reparto y su detalle; la huella cambiada → **MX011** y nada cambia; dos veces → MX008; 7 y 12 obras en un asiento; un pago de un mes ya cerrado → el primer día del mes abierto; la obra terminada; lo sin obra; un freno de c6 —un débito que toma por nómina— que solo pasa con el motivo de Edgar), **deshacer** (el reverso, el movimiento de vuelta, el reparto marcado, la aprobación se queda; volver a aplicar con otras fechas; des-casado por fuera en la Bandeja), lo que la pantalla pinta (y que las columnas de las seis vistas son las del contrato), **cada cuadre de `v_jornal_control` en rojo y de vuelta a verde** (10, 20, 25, 30, 40, 50, 60 y 90; los avisos 35, 70 y 80, en la 49, la 50 y la 51), **el margen** (una obra con factura, material, jornales, un subcontrato de verdad en la misma 5200, equipo, otro costo y un CO: cada columna contra el libro al centavo y cada «bajar» sumando su cifra; la mano de obra real contra la estándar con y sin burden, alguien sin tarifa, las horas del dueño y las de antes del libro; el estimado con y sin estimado enlazado; la obra parcial; por CO, por fase y por cost code; `v_margen_control`), **lo que las dos revisiones encontraron, una prueba por hallazgo** (48: un estimado parcial no se compara con un real completo —`costo_estimado`, el margen estimado y la diferencia vacíos, `estimado_completo` y `estimado_falta`—; 49: las horas que llegan tarde a una semana ya repartida —el aviso 35, la obra y la propuesta del pago siguiente—; 50: el pago de alguien dado de alta resuelto fuera del jornal —el aviso 70 y sus obras—; 51: lo de la IA que un jornal deja abierto —`propuestas_ia`, `fn_jornal_ia` y el aviso 80: la pendiente se rechaza y la aprobada sin asiento se caduca, por la función de borde—; 52: la huella cubre exactamente lo que el «Así es» aprueba —una hora ya cubierta que cambia entre medias: MX011—; 53: el CO y la fase limpios como los deja c6 —un salto de línea, un tabulador—, los CO parecidos avisados y el MX001 diciendo qué línea y qué campo; 54: el devengo de un mes y el jornal pagado al siguiente no chocan; 55: el doble de verdad, en rojo con el mes abierto y dicho en verde al cerrarlo; 56: el patrón —un Zelle a cualquiera no entra, la compra en un comercio se avisa, el patrón sin el nombre de pila— y la cuenta de lo sin obra; 57: el corte de mes y de año, la nota de aplicar, el núcleo con solo las horas aprobadas y los textos sin nombres de función), que nada queda, y que con jornales aplicados, deshechos y vueltos a aplicar **ningún control de c2, c3, c4, c6, c8 ni c9 pasa a rojo**. Salen «omitida» (no es un fallo): la **21** y la **51** si c8 no está; la **27** si no hay un mes terminado que cerrar ni uno ya cerrado, o si c2 no deja cerrar el libro real dentro de la prueba (dice lo que c2 dijo); la **20**, la **39** y la **54** si c3 no deja devengar ese mes; la **55** si no hay un mes terminado y todavía abierto, o si c3 no deja devengarlo o c2 cerrarlo; la **33**, de la **35** a la **41**, la **47**, de la **49** a la **51**, la **54** y la **55** si ese control de c10 ya estaba en rojo antes con los datos de la base (dice cuál: se arregla y la suite vuelve a correrlas); y las que siembran, si la base no deja crear las personas de prueba en `auth.users` (dicen qué dijo la base). Cada prueba siembra lo suyo —tres personas «Zz… C10 PRUEBA», doce obras «C10 PRUEBA Obra …», sus horas con ids negativos y sus Zelle «C10 PRUEBA»— y lo deshace (MXT00): vale con los datos de producción, no usa a nadie de la cuadrilla ni toca la bandeja real, y las personas reales cuyo patrón casara con un pago de prueba se aparcan dentro de la prueba. Lo que una sola sesión no puede probar (dos «Así es» a la vez, un reporte que llega mientras Edgar acepta…): `./c10-concurrencia.sh` (arriba). **(15-nov, v5: la cuadrilla, sola; de la 65 a la 80.)** **65** el alta sola (quien tiene horas en 90 días, por su nombre del perfil como palabra entera; ni el dueño ni quien no tiene horas; «no cobra por horas» y ya no vuelve; con alguien ya dado de alta, quien llega después entra igual; si Edgar corrige el patrón, pasa a ser suyo); **66** lo ambiguo: no adivina y lo dice (nombre corto o común, que casa con otro perfil o con el patrón de alguien, o que el banco ya escribe en pagos a dos destinatarios); **67** el registro solo (el asiento a 5200 por obra y CO con la persona como tercero, el movimiento casado, las horas aprobadas por c3, el reparto con su origen y su regla, la misma huella que el «Así es», **nada en 5000, 5001, 6000 ni 6005**, y otra vez no hace nada); **68, 69 y 70** cada aviso que lo frena: con pagos de verdad (el posible duplicado, la tarifa lejos, el cargo que no parece un pago, sin horas, sin tarifa, la cuenta de lo sin obra, las horas ya cubiertas; la obra terminada o sin aprobar ya no frena: la 80), lo que solo sabe el banco al postear (un cheque que puede ser otro del libro, un débito que toma por nómina: no entra, queda apuntado y no se insiste con lo mismo) y **todos los avisos de la propuesta leídos del código de la función, más uno que no existe**: frenan todos menos el corte de mes, el de año, el devengo que c3 pone al día solo y la obra terminada, no aprobada o sin aprobar —así un aviso que se añada mañana frena sin tocar nada—; la semana sin terminar espera; la semana anterior sin pago; quien ya cobra por nómina; **71** el deshacer que no vuelve (deshecho o des-casado por Edgar, no vuelve a entrar solo hasta que él lo pida; deshecho otra vez, otra vez no); **72** el cheque («es de…» reparte y registra en la misma llamada; queda escrito de quién era; el patrón de la persona no cambia; si algo pide decidir queda como su tarjeta); **73** «no es de la cuadrilla»; **74** los dos teléfonos en una sesión (los candados, el «Así es» de lo que la rutina acaba de registrar: MX008 y nada doble); **75** la IA (la propuesta de una sola obra de un pago que entra solo se devuelve a la pantalla o, sin pantalla, queda rechazada o caducada por la puerta de c8 con su porqué; la de un pago que espera no se toca); **76** la tarea sin pantalla (por la API no existe; corre en nombre del dueño solo dentro de su transacción; apunta cómo terminó; el control 85 y la ronda del cierre lo dicen; nunca falla hacia fuera); **77** el 1099 (c14) cuenta lo que entró solo y deja de contarlo al deshacer; **78** el devengo de c3 se pone al día con lo que entra solo; **79** lo apagado; **80** la obra terminada, no aprobada o sin aprobar NO frena (un pago cuya semana tiene horas en una obra terminada y en otra «enviado», y otro con horas en una no aprobada, entran solos; su parte va a esas obras; la nota va con lo registrado y queda en el reparto; sí pregunta por horas con fecha posterior al día en que su obra se dio por terminada, no por las del mismo día, ni por una obra reabierta, ni por una terminada sin su día: el banco de pruebas no trae `proyectos.completado_el` y la prueba la pone dentro de sí y la quita; en producción ya está); **81** lo que encontró la revisión de la v5 (la rutina avanza siempre: sin tiempo no mira ninguno y lo dice, con `despues_de` mira solo lo que va después —registra el que entra sin volver a mirar los dos que preguntan—, si ese movimiento no existe empieza por el principio; y desde el SQL Editor sin sesión ni la rutina ni lo dicho de un pago: 42501 y nada cambia); **82** nada queda, otra vez (después de las pruebas 65 a 81, de la 83 y de la 84). El 9-dic, en el banco, sobre la copia que imita la producción de hoy con el lote pegado: **83 en true y 1 omitida**, la 78 («la semana que paga el pago de prueba (2026-11-23 a 2026-11-29) cae entera en el mes anterior al del pago…»). Salen «omitida» (no es un fallo): la **75** si c8 no está (o si el aviso 80 ya estaba en rojo); la **77** si c14 no está; la **78** si la semana que paga el pago de prueba cae entera en el mes anterior (los primeros días de un mes), si el mes tiene nómina y el libro no deja poner el devengo de la prueba, o si el control 50 ya estaba en rojo; la **76** y la **79** si, con lo real aparcado, el control 85 sigue en rojo; parte de la **69** y de la **70** si ese día no se puede ver lo del cheque o lo de quien cobra por nómina (dicen qué); parte de la **80** si la base no deja poner el día de término de una obra de prueba (dice qué). Y de la **66** a la **81**, todas, **la primera semana de un mes si el mes anterior ya está cerrado**: la rutina usa siempre la semana que toca por el día del pago y no registra una semana sin terminar, así que sus pagos de prueba van de lunes a miércoles de la semana del pago de siempre; si ese día cae en un mes que no está abierto, el pago no entraría solo por otra razón, y la fila lo dice («vuelve a pegar este archivo otro día de este mes»). No siembran a nadie más: las mismas tres personas «Zz… C10 PRUEBA». Lo de la cuadrilla real se aparca dentro de cada prueba y vuelve con el MXT00: lo automático encendido aunque en la base esté apagado, las personas reales de baja (también las que la base daría de alta sola), lo que Edgar dijo de los pagos reales y cómo terminó la última corrida sin pantalla. (14-dic, C-F39: no manda nada a la pantalla hasta el final y confirma lo guardado antes de enseñar la tabla, así que si el SQL Editor deja de esperar, `pruebas.c10_resultado` queda igual —lo prueba `editor-cortado.py`—; cada fila trae `segundos`, lo que tardó su prueba, y `hora`; en el banco, `psql -1` dice al final «WARNING: there is no transaction in progress», que es su propio COMMIT; y la 68, 71, 74, 80, 81, 83 y 84 llaman a la rutina de la cuadrilla como la pantalla, otra vez con «sigue» mientras no termine: con `rutinas-lentas.sql` fallaban y ahora pasan.) |
| 24 | `docs/conta/c11-emision.sql` (12-nov; **solo cuando Edgar diga**: la emisión de facturas de la fase 10; antes tienen que estar c1, c2, c3, c4 y c6 —p1 es opcional: sin él no hay pago en línea—; con la pantalla de Contabilidad cerrada) | **12 filas**: `ajustes` («corte 1-ene-2027 · número MXP-AAAA-NNNN · se paga al recibirla (Due on receipt) · pago en línea por cuenta de banco: sí · tarjeta: apagada · aviso de PDF a los 2 día(s)»), `por dónde se factura hoy` («por QuickBooks, hasta el 31-dic-2026 (faltan N días); aquí, borradores para probar»), `la serie` («sin estrenar: la primera factura será MXP-2027-0001; la primera factura de la retención (que lleva su propia serie), MXP-R-2027-0001»), `tablas` (las ocho `emision_*`; la octava, `emision_soltados`, es de la revisión del 12-nov), `vistas` (`v_emision_estado`, `v_emision_documentos`, `v_emision_obras`, `v_emision_control`), `bucket facturas` («existe (privado): solo el dueño, con su código del teléfono, sube y lee; nadie borra ni pisa»), `pago en línea` (por cuenta de banco; la tarjeta apagada y por qué), `volver a facturar un hito` (los índices únicos de `facturas` por hito que tenga la base, que son de la app, y que se maneja: en producción, «esta base admite UNA sola fila de facturas por hito, contando las anuladas (ux_facturas_hito … y ux_facturas_hito_viva …): se maneja — al emitir la factura nueva de un hito, la anulada deja de apuntarlo … · soltadas hasta hoy: 0»), `qué falta` (los datos de la empresa y el «How to pay», las reglas de ingreso por tipo de obra sin confirmar), `control` («16 control(es): todos en verde»), `el cierre del mes` («todavía NO mira estos controles: vuelve a pegar docs/conta/c9-cierre.sql» hasta que se vuelva a pegar c9) y `siguiente paso`. Si falta algo de lo que da por hecho, para con **MX000** y no queda nada; si alguien tenía abierta la pantalla, **55P03** y se vuelve a pegar. Pegarlo dos veces no hace daño (los ajustes, los borradores, las facturas emitidas y la serie se conservan). **La revisión del 12-nov** (volver a facturar un hito cuya factura se anuló, con el índice único `ux_facturas_hito` de producción) se pega ENTERA encima del c11 que ya esté: añade la tabla `emision_soltados` y la fila `volver a facturar un hito`, rehace las funciones y las vistas y no pisa nada; c9 no hace falta volver a pegarlo por eso (la fila `el cierre del mes` dice «mira estos controles (filas 172 y 173)» si el c9 pegado ya las trae). Una sola función SECURITY DEFINER: el trigger que da el número, sin EXECUTE para nadie; «permisos» de c2 y las «protecciones» de c6 y c4 siguen en verde. (3-dic, C-F26: solo cambia un comentario de cabecera —qué mira c3 de la retención pactada, y que c3 no mira `emision_obras`—; ninguna función ni huella cambia, y no hace falta volver a pegarlo.) (5-dic, paquete A de C-P3, revisado: lo que ve el cliente va en inglés. El borrador frena por el español con el detector nuevo, que mira las líneas y sus unidades, las notas, los ajustes y el nombre de la obra. El «Milestone» va en inglés y «Por confirmar» no llega a la factura. **En producción no se pega este archivo, sino el arreglo `docs/conta/arreglos/2026-12-05-facturas-a.sql`.** Da **10 filas «ok:»**. Se puede pegar dos veces: la segunda, la primera fila dice «ya tenía». Va en cualquier orden con los otros arreglos de diciembre. Acepta también sus versiones de 8405c15, con la fila «primera», y de 5f32aee, con la fila «segunda». Con cualquier otra c11 para con **MX000** sin tocar nada. Sobre una base nueva se pega este c11 entero, que deja las mismas funciones que el arreglo.) (9-dic, C-P3 paquete B: una sola cosa cambia aquí, `fn_emision_control`. El control 64 mira también el hito: avisa de la factura cobrada y ya marcada cuyo hito sigue como «facturado», y del hito que dice «cobrado» de una factura sin marcar que en el libro todavía debe. Ninguna tabla cambia, ni la emisión. **En producción va con el arreglo `docs/conta/arreglos/2026-12-09-cobrado-y-freno.sql`** (el de la fila 36), después del arreglo del 5-dic.) |
| 25 | `docs/conta/c11-pruebas.sql` | La tabla `_pruebas`: **71 filas**, todas con `ok = true`. De la **67** a la **71** son las del 31-dic (C-F54: el hito que quizá ya se facturó, o se cobró, en QuickBooks: el aviso rojo y su casilla, los falsos positivos que no avisan, las facturas conjuntas, «Cobrado», y que solo mira un hito que se puede facturar y solo lee); con un `c11-emision.sql` de antes del 31-dic para con **MX000** y dice que se pegue antes `docs/conta/arreglos/2026-12-31-hito-quiza-ya-cobrado.sql`. De la **58** a la **66** son las del paquete A de C-P3 del 5-dic: las frases de la app, «Por confirmar», el «Milestone», la unidad T&M, el nombre de la obra, y el detector del español con lo escrito a mano, con el inglés de una factura eléctrica, con las MAYÚSCULAS y con el Title Case. Con un `c11-emision.sql` o un arreglo anterior para con **MX000** y dice qué pegar. Las filas, todas con `ok = true` (también en `pruebas.c11_resultado`; con un `c11-emision.sql` anterior al de ahora para al empezar con **MX000** y dice qué pegar): el pegado, las precondiciones, la API por rol, el catálogo, las tres formas (hito, porcentaje, T&M), la retención en dólares y su redondeo, emitir todo o nada (el asiento al centavo, el libro que no la acepta, MX011), la serie sin huecos y los números saltados, el corte y el 🧾, anular con su nota de crédito, el PDF y el envío registrados, el pago en línea por p1 solo por cuenta de banco (y la tarjeta apagada), la factura de la retención con su serie, cada control de `v_emision_control` en rojo y de vuelta a verde, lo que las tres revisiones encontraron (una prueba por hallazgo, de la 43 a la 51), lo que falló en producción el 12-nov (volver a facturar un hito cuya factura se anuló, con el índice único de `facturas` por hito que la base tenga: de la 52 a la 55), lo que encontró la revisión de ese arreglo (el hito que sigue como facturado con su factura anulada y lo sustituido a la vista: la 56 y la 57) y que nada queda (tampoco la revisión guardada del cierre). Salen «omitida» (no es un fallo): la **41** si `c9-cierre.sql` todavía no trae las filas 172 y 173 (se vuelve a pegar c9 y se corre otra vez); la **30**, **31**, **32** y **47** si p1 no está; la **28**, **37** y **46** sin Storage (y la **46** prueba solo su primera mitad, y lo dice, si la app tiene tomada la tabla de los archivos de Storage o la base no deja poner policies de prueba); cualquiera que no pueda tomar un candado en medio segundo (el archivo pone `lock_timeout` a 500 ms para toda la corrida, como el pegado de la capa: no se queda esperando a la app ni la deja esperando; se vuelve a pegar en un momento más tranquilo); la **7** y la **48** si la base ya tiene facturas vivas emitidas por la app; la **38** si con el corte adelantado a hoy ya hay facturas de hoy hechas fuera de la app; la **24** si la tabla `contratistas` no está o no deja crear el de prueba; las que siembran, si la base no deja crear la persona de prueba; y las que pondrían en rojo un control de c11 que ya estaba en rojo con los datos reales (dicen cuál). Cada prueba siembra lo suyo («C11 PRUEBA …», hitos con ids negativos, una empresa «ZZ … PRUEBA») y lo deshace (MXT00): vale con los datos de producción. No crea ni quita índices en las tablas de la app. En el banco, «como producción»: `06-produccion-facturas.sql` antes de c11 (pasa con él y sin él). Lo que una sola sesión no puede probar (dos emisiones a la vez, el número bajo carrera, la app y QuickBooks con el mismo hito, y que estas pruebas no frenan a la app mientras corren: la 7 y la 8): `./c11-concurrencia.sh <bd>`. (3-dic, C-F26: en la **53**, la factura de fuera que nunca entró al libro espera porque su obra tiene, solo mientras su puente la mira, un estimado de prueba con retención pactada; vale con el c3 de antes y con el de la marca 2026120301.) (9-dic, C-P3 paquete B: siguen siendo 66. La **50** mira además el hito en el aviso 64, y la **43** deja el hito cobrado, como lo deja la Bandeja. Piden la c11 de ese día —en producción, el arreglo `2026-12-09-cobrado-y-freno.sql`—: antes de pegarlo, el archivo para al empezar con MX000 y lo dice.) (14-dic, C-F39: no manda nada a la pantalla hasta el final y confirma lo guardado antes de enseñar la tabla, así que si el SQL Editor deja de esperar, `pruebas.c11_resultado` queda igual —lo prueba `editor-cortado.py`—; cada fila trae `segundos`, lo que tardó su prueba, y `hora`; en el banco, `psql -1` dice al final «WARNING: there is no transaction in progress», que es su propio COMMIT.) |
| 26 | `docs/conta/c12-wip.sql` (12-nov; **solo cuando Edgar diga**: el WIP de la fase 10; antes tienen que estar c1, c2 y c3 —c4, c6, c7, s1, p1, c8, c9, c10 y c11, si se usan, antes que él; de c10 solo lee la propuesta del costo estimado—; con la pantalla de Contabilidad cerrada) | **8 filas**: `wip_config` («el cierre exige el WIP desde <el mes en que se pega>»), `tablas` (las seis `wip_*`, con sus conteos), `vistas` (`v_wip_obras`, `v_wip_schedule`, `v_wip_control`, `v_wip_ajustes`, `v_wip_revisiones`), `obras` (cuántas de precio fijo llevan WIP, cuántas activas, cuántas ya andaban antes del libro y sin lo de antes confirmado), `el mes que toca` (las obras en el WIP, listas o por revisar, y lo sub y sobre-facturado), `control` («N de 7 cuadres en rojo · N de 10 avisos»), `qué falta` y `siguiente paso` («PRIMERO vuelve a pegar docs/conta/c9-cierre.sql» hasta que el cierre traiga las filas 174 a 177). Si falta algo, **MX000** y no queda nada; pegarlo dos veces no hace daño (las marcas de las obras, lo de antes, las revisiones y los ajustes se conservan). Ninguna función SECURITY DEFINER. Si Edgar o el contador quieren empezar a exigirlo otro mes: `select fn_wip_config('{"exigir_desde": "2026-12"}');` (o en WIP → Ajustes). **(13-nov, Fase 11b.)** Ya no avisa «horas sin costo en el libro» de las horas que pagó una nómina (lee de c10 «con pago real»). |
| 27 | `docs/conta/c12-pruebas.sql` | La tabla `_pruebas`: **48 filas**, todas con `ok = true` (también en `pruebas.c12_resultado`): el pegado, la API, el catálogo, el % de avance costo a costo, lo ganado, sobre y sub-facturado, la pérdida entera ese mes (5950/2410), la revisión del mes (el estimado no baja de lo gastado, MX005), lo de antes del libro, el ajuste reversible (el último día y su reverso el día 1), el mes cerrado, el fin de año, que ninguna obra sale sola del WIP con su saldo, dejarla fuera con nota, el contrato que cambia después de revisar, cada control en rojo y de vuelta a verde, las filas 174 a 177 del cierre y que nada queda. Salen «omitida» (no es un fallo): la **39** si `c9-cierre.sql` todavía no trae las filas 174 a 177; la **3** si no hay nadie del equipo con quien probar; la **18** si c10 no está; y las que postean, si no hay un mes terminado y todavía abierto (si al pegarla octubre ya está cerrado y noviembre no ha terminado, salen 39 «omitida» a propósito: se vuelve a correr el 1-dic). Cada prueba siembra lo suyo («C12 PRUEBA Obra A»…, facturas con ids negativos) y lo deshace (MXT00). Lo que una sola sesión no puede probar (postear y revisar a la vez): `./c12-concurrencia.sh <bd>`. (13-nov: siguen siendo 48; la 36 mira también las horas de una nómina.) |
| 28 | `docs/conta/c13-cedula.sql` (12-nov; **solo cuando Edgar diga**: la cédula de corte de la Fase 12a; antes tienen que estar c1, c2 y c3 —c4, c6, c9, c12 y p1, si están, los lee; lo que no está, la fila de esa cuenta lo dice—; con la pantalla de Contabilidad cerrada) | **8 filas**: `cedula_config` («el cierre avisa de la cédula desde noviembre de 2026 · el patrimonio se sostiene con su propio mayor…»), `tablas` (`cedula_config`, `cedula_manual`, `cedula_explicaciones`, con sus conteos), `vistas` (`v_cedula`, `v_cedula_control`, `v_cedula_manual`, `v_cedula_explicaciones`, `v_cedula_qb`), `capas que lee` (c4, c6, c9, c12, p1: está o no está), `la cédula` (la del día que toca en una línea: cuántas cuentas cuadran, salen del propio libro, explicadas, no cuadran y sin auxiliar), `control` («0 de 2 cuadres en rojo · 0 de 4 avisos»), `qué falta` y `siguiente paso` (también dice si el cierre de esa base ya mira la cédula: si no, se vuelve a pegar el `c9-cierre.sql` que nombra la fila 178). Si falta algo, **MX000** y no queda nada; si alguien tenía abierta la pantalla, **55P03** y se vuelve a pegar. Pegarlo dos veces no hace daño (la configuración, los renglones a mano y las explicaciones se conservan). Solo mira: no postea, no toca el libro ni tablas de otra capa. Ninguna función SECURITY DEFINER. **(13-nov, Fase 11b.)** Las cuentas de la nómina (2210 a 2240) tienen auxiliar: lo que cada nómina dejó por pagar, leído de c15 (`fn_nomina_auxiliar`); sin el código del teléfono dicen «con el código» (nunca un rojo falso). Un pasivo con saldo al revés que por lo demás cuadra sale «no cuadra» con su explicación. La fila «control» dice «0 de 2 cuadres en rojo · 0 de 4 avisos». Con una nómina de verdad: `./c13-nomina.sh <bd>`. |
| 29 | `docs/conta/c13-pruebas.sql` | La tabla `_pruebas`: **48 filas** (de la **42** a la **48**, las de la Fase 11b: el auxiliar de la nómina; la **47** sale «omitida» sin c15), todas con `ok = true` (también en `pruebas.c13_resultado`): el pegado, la API por rol, el catálogo, los cinco estados y con qué se sostiene cada fila, cada auxiliar (cobrar y retención por factura, pagar por proveedor, bancos y tarjetas con la conciliación de ese mismo día, préstamos con su reparto, pólizas, WIP, activos, Stripe, use tax, patrimonio), los renglones a mano y las explicaciones (y que se quedan viejas), el resumen que amarra con el resultado sin cerrar, los controles, la fila 178 del cierre y que nada queda (tampoco la revisión guardada del cierre ni el reloj). Si no hay un mes terminado y abierto, prueba en el mes en curso con el reloj fingido dentro de cada prueba (se deshace con ella). Salen «omitida» (no es un fallo): la **30** si `c9-cierre.sql` todavía no trae la fila 178; y casi todas si la base ya usa la cuenta 1093 que las pruebas reservan (lo dicen y no la pisan; producción no la tiene). Lo que una sola sesión no puede probar: `./c13-concurrencia.sh <bd>`; sin las capas opcionales: `./c13-sin-capas.sh <bd>`. |
| 30 | `docs/conta/c14-subs.sql` (12-nov; **solo cuando Edgar diga**: W-9, COI y 1099 de la Fase 12a; antes tienen que estar c1, c2 y c3 —las demás de la cadena, si se usan, antes que él; c13 puede estar o faltar: no la mira—; con la pantalla de Contabilidad cerrada y, si se puede, sin la cuadrilla subiendo fotos) | **9 filas**: `subs_config` («umbral del 1099: $2,000.00 (de fábrica: ▶ confirmar con el CPA para 2026) · no se reporta a: c_corp, s_corp · cuentas por pagar que se siguen: 2010, 2020…»), `tablas` (las `subs_*`, con sus conteos; el TIN en `subs_tin`, aparte), `vistas` (`v_subs_fichas`, `v_subs_archivos`, `v_subs_1099`, `v_subs_pagos`, `v_subs_coi`, `v_subs_control`), `bucket subs` («privado: solo el dueño, con su código del teléfono, sube y lee; nadie borra ni pisa (7 candados)»), `fichas` (cuántas, con TIN, con W-9, con COI vigente, por decidir), `el 1099 de <año>` (en una línea), `control` («0 de 4 cuadres en rojo · 1 de 14 avisos (el umbral del año, confirmado)» hasta que se confirme), `qué falta` (el umbral con el CPA y las fichas) y `siguiente paso`. Si falta algo, **MX000**; si la app tiene tomada la pantalla o Storage, **55P03** y no queda nada a medias (los candados del bucket entran con todo lo demás o no entra nada): se vuelve a pegar en un momento más tranquilo. Pegarlo dos veces no hace daño (fichas, tramos, TIN, papeles y marcas se conservan). Ninguna función SECURITY DEFINER; c14 no escribe en el libro. **Nunca se teclea un TIN en el SQL Editor**: se guarda en la app, con el código del teléfono. |
| 31 | `docs/conta/c14-pruebas.sql` | La tabla `_pruebas`: **48 filas**, todas con `ok = true` (también en `pruebas.c14_resultado`): el pegado, la API por rol y el código del teléfono, el catálogo, el TIN (solo la máscara; entero solo en la hoja por la API con aal2; ningún mensaje lo repite), las fichas y sus tramos fechados, el pago reportable (servicio, tarjeta, por otro camino, sin clasificar, la retención que pasa de una cuenta por pagar a otra, el pago repartido en dos años al centavo), el umbral, las corporaciones y su excepción, la hoja (qué no entra y si salió completa), los COI, cada control en rojo y de vuelta, las filas 160 y 179 del cierre y que nada queda. Salen «omitida» (no es un fallo): la **35** si `c9-cierre.sql` todavía no trae la fila 179; la **33** si no consigue el candado de Storage en medio segundo (el archivo pone `lock_timeout` a 500 ms: no se queda esperando a la app ni la deja esperando; se vuelve a pegar más tarde); y las que necesitan un diciembre con su enero abiertos, o un mes terminado, si no los hay (lo dicen). Cada prueba siembra lo suyo («C14 PRUEBA ZZ…», TIN de mentira) y lo deshace. Lo que una sola sesión no puede probar: `./c14-concurrencia.sh <bd>`; el pegado con Storage ocupado, el día 1 del mes y el TIN fuera del registro: `./c14-robustez.sh <bd>`; con 3,600 asientos: `./c14-volumen.sh <bd>`. |
| 32 | `docs/conta/c15-nomina.sql` (13-nov; **solo cuando Edgar diga**: la nómina con Gusto de la Fase 11; antes tienen que estar c1, c2, c3, c4, c6 y c10 —las demás de la cadena, si se usan, antes que él—; con la pantalla de Contabilidad cerrada) | **9 filas**: `nomina_config` («sueldo de oficina 6000 · oficial 6005 · sin obra SIN DECIR (▶ Edgar: dila antes de la primera nómina con horas sin obra) · bolsa del burden real 5015 → burden por obra 5010 · burden de oficina 6010 · cuota de Gusto 6500 · la semana empieza en lunes…»), `el mapeo de columnas` («130 nombres de columna (130 de fábrica…) · 21 con cuenta · 27 que no se guardan nunca (delicado). A confirmar con el primer archivo real.»), `tablas` (las `nomina_*`, con sus conteos), `vistas` (`v_nomina_corridas`, `v_nomina_personas`, `v_nomina_cargos`, `v_nomina_amarre`, `v_nomina_lotes`, `v_nomina_control`, `v_nomina_papel`), `el puente al libro` («puesto: una corrida entra al libro al postearla (origen nomina_corridas, y nomina_burden el reparto de su burden) y sale al anularla, con sus reversos»), `los cargos de Gusto en el banco`, `control` («0 de 5 cuadres en rojo · 0 de 14 avisos»), `qué falta` (la cuenta de las horas sin obra y el primer «Payroll journal» real) y `siguiente paso`. Son 15 tablas, 7 vistas y 68 funciones `fn_nomina_*` (14-nov, Fase 11c: **pide el c6 del 14-nov** —sin `fn_banco_dice_nomina(text, text)` para con MX000 y no toca nada: se pegan las dos partes de c6 y después este—; sus cargos de Gusto preguntan al banco si el movimiento nombra la nómina como palabra entera, con su descripción y su memo; y dos lecturas ligeras para la portada y el cierre, `fn_nomina_cargos_esperan()` y `fn_nomina_control_filas(solo cuadres)`; 13-nov, Fase 11b: la marca sin dinero `fn_nomina_horas_con_pago()` para c10 y c12, y los arreglos de su segunda revisión: la misma nómina por partes —el journal «por empleado»— ya no entra dos veces, la bolsa del burden no se reparte dos veces, «Total employer contributions» se ignora de fábrica, el freno «resumen», el traspaso al casar un cargo y la devolución de Gusto por palabra entera). Si falta algo, **MX000** y no queda nada; si alguien tenía abierta la pantalla, **55P03** y se vuelve a pegar. Pegarlo dos veces no hace daño (la configuración, el mapeo que Edgar haya cambiado, las personas y las corridas se conservan). El archivo de Gusto no se guarda (solo su nombre, su sha256 y su tamaño) y lo delicado (SSN, banco, dirección, teléfono, correo, nacimiento) nunca entra. Lo de cada persona pide el código del teléfono (aal2). (9-dic, C-F7: el aviso 80, «lo trabajado y sin pagar», ya no dice «si quieres, devéngalo» del mes que los puentes piden devengar otra vez; dice lo mismo que ellos: que hay que devengarlo antes de cerrarlo. Del mes que nunca se devengó sigue diciendo «si quieres». En producción no se pega este archivo, sino el arreglo `docs/conta/arreglos/2026-12-09-ayudantes.sql` (el de la fila 3).) |
| 33 | `docs/conta/c15-pruebas.sql` | La tabla `_pruebas`: **71 filas** (la **71**, de C-F7 del 9-dic: el aviso 80 ya no contradice a c3 —del mes que Edgar devengó, cuyo devengo deshizo el puente y que vuelve a tener horas aprobadas y sin pagar, dice que hay que devengarlo otra vez antes de cerrar, con la orden; devengado otra vez, verde; del que nunca se devengó sigue diciendo «si quieres»—; con el c15 de antes falla; de la **67** a la **70**, las de la Fase 11c del 14-nov: «GUSTO» como palabra entera en los cargos, el Zelle a un Augusto, el memo y las dos lecturas ligeras; de la **53** a la **66**, las de la Fase 11b), todas con `ok = true` (también en `pruebas.c15_resultado`): el pegado, la API por rol y el código del teléfono, el catálogo, el lector del CSV (por nombre, por secciones, con la fila de totales como control, lo delicado fuera, cuadre al centavo, las dos partes con la misma cabecera, «Total» donde iría el nombre), que la misma nómina no entra dos veces (por su llave, por sus personas y sus cifras, sin fechas, con otro día, del mismo archivo), el asiento y su reparto por obra según las horas aprobadas, los bonos y las correcciones (también con saldo a favor), la bolsa del burden y su reparto al terminar el mes, los cargos de Gusto (casar, des-casar en la Bandeja, la cuota, lo pagado por fuera), el amarre 941 / 940 / RT-6, las horas para Gusto con sus extra, anular, el control (cada cuadre en rojo y de vuelta), las filas 180 a 183 del cierre y que nada queda. Sale «omitida» (no es un fallo) la **35** si `c9-cierre.sql` todavía no trae las filas 180 a 183. Con una nómina de muestra («ZZ…») viva en la base, casi todas salen «omitida» y lo dicen: los archivos de `pruebas/conta/nomina/` no se suben en producción. Lo que una sola sesión no puede probar: `./c15-concurrencia.sh <bd>` (10 escenas). |
| 34 | `docs/conta/c16-tablero.sql` (13-nov; 14-nov: la nómina en el tablero; 9-dic, C-D8 y C-F22: las semanas de gastos que cubre el dinero y más margen de tiempo; el tablero de la portada «Resumen», como el inicio de QuickBooks; **solo cuando Edgar diga**; antes tienen que estar c1, c2, c3 y c4 —las demás, si están, las lee: le da igual el orden y le da igual pegarlo antes o después de c15—; con la pantalla de Contabilidad cerrada) | **6 filas**: `la capa` («c16 · marca 2026120901 · 67 de 67 funciones (67 con su comentario «c16: …») · ninguna SECURITY DEFINER · ninguna para anon ni service_role · ninguna tabla ni vista: solo lee»), `las capas que ve` (c4, c6, c6_prestamos, c7, p1, c8, c9, c10, c11, c12, c13, c14 y c15, cada una «sí» o «no»), `el libro` (desde cuándo empieza y si la apertura ya está en el libro), `una pasada del tablero` («17 tarjetas: 17 contestan, 0 dicen que su capa no está, 0 fallan · … ms»; sin c15, una dice que su capa no está: «nomina (falta c15)»), `qué falta` («nada: todas las tarjetas contestan») y `siguiente paso`. Son 67 funciones `fn_tablero_*` (9-dic: `fn_tablero_cobertura(p_semanas)`, la tarjeta «cobertura», la 17, que `fn_tablero` trae la última; 14-nov, Fase 11c: la tarjeta «nomina» y sus piezas, su acción rápida y lo suyo en la proyección de la caja; lo de cada nómina solo llega con el código del teléfono, y qué más se ve sin él lo dice `fn_tablero_nomina_criterio()`: «libro», de fábrica, o «codigo»), todas STABLE y SECURITY INVOKER, solo para el dueño (`es_dueno()`; el equipo recibe 42501): no crea tablas, vistas, triggers ni índices y no guarda nada. Si falta algo, **MX000** y no queda nada; si alguien tenía abierta la pantalla, **55P03** y se vuelve a pegar. Pegarlo dos veces no hace daño (borra y rehace solo las funciones con el comentario «c16: …»). **(9-dic; marca 2026120901.)** La tarjeta «cobertura» (C-D8) dice cuántas semanas de gastos cubre el dinero: el efectivo del libro a hoy (la caja de hoy de la tarjeta «caja», no el saldo que dice el banco) entre el promedio de lo que salió de él cada semana, en costos y gastos, en las últimas 8 semanas completas, de lunes a domingo. No cuentan los retiros del dueño, el capital de los préstamos, los traspasos entre cuentas de efectivo ni lo que sale hacia una cuenta por cobrar; los intereses, el pago de las tarjetas, la nómina y los impuestos sí. **No da un número, y dice por qué**, con menos de 4 semanas completas de libro, sin la apertura, sin gasto o sin dinero, y tampoco si el libro no está al día en esas semanas (`sin_al_dia`: la mitad o más sin ningún gasto registrado, las dos últimas sin ninguno, o cargos esperando en la Bandeja por más del 10 % del gasto); por debajo de esos topes hay número y el aviso va a la vista. Así que **en producción, mientras la apertura no esté en el libro, la frase sale sin número: es lo correcto**. C-F22: el mapeo de c4 (`v_estados_mapeo`) se lee una vez por pasada (`fn_tablero` lo apunta en un ajuste de la transacción, `mxp.tablero_mapa`, y lo borra al terminar: no guarda nada) y lo de Stripe, una vez por vista; lo que se enseña no cambia. La marca del libro de la portada (C-D7) es de la pantalla (`js/conta.js`), no de este archivo. **En producción se pega este archivo entero encima del c16 del 14-nov: no hay arreglo aparte**, y sus 6 filas no empiezan por «ok:». |
| 35 | `docs/conta/c16-pruebas.sql` | La tabla `_pruebas`: **69 filas** (de la **66** a la **69**, las del 9-dic, marca 2026120901: la 66, las semanas que cubre el dinero contra una cuenta independiente del libro, al centavo, con número o diciendo por qué no; la 67, qué cuenta como gasto, con asientos de prueba que se deshacen: un retiro, un traspaso entre cuentas de efectivo, el capital de un préstamo y un gasto reversado no, los intereses sí; la 68, el mapeo de c4 se lee una vez por pasada y las tarjetas dan lo mismo en la pasada que sueltas; la 69, de la revisión, con el libro atrasado no se da un número. Las cuatro fallan con el c16 de la marca 2026111403. Se pusieron al día, porque son 17 tarjetas, la 1, la 3, la 5, de la 30 a la 34, la 53, la 58, la 61 y la 64. De la **51** a la **65**, las de la Fase 11c del 14-nov: la nómina en el tablero, con y sin el código del teléfono, los dos criterios, la proyección de la caja y los arreglos de su verificación), todas con `ok = true` u «omitida» con su porqué (también en `pruebas.c16_resultado`): el pegado, las precondiciones en rojo (MX000), la API por rol (anon y service_role no ejecutan nada; el equipo, 42501), el catálogo, cada tarjeta contra una consulta independiente al centavo (el libro crudo, `v_resultados`, `v_flujo_real_por_mes`, `v_banco_saldos`, `v_cxp_antiguedad`, Plaid, Stripe, la IA, el DR-15, los préstamos, el WIP y el margen por obra), los bordes (la factura que vence hoy, la cobrada a medias, el mes sin movimientos, el primer mes del libro, el cambio de año), la capa que falta, la tarjeta que falla sola, el tope por reloj, lo mal pedido, que solo lee (los contadores de `pg_stat_xact` no se mueven), los textos en llano y que nada queda. **En una base sin la apertura en el libro, sin ninguna tarjeta activa en Bancos y sin ningún pago de Stripe ya depositado, como el banco, salen 63 en true y 6 omitidas** (en producción pueden ser menos omitidas, si hay una tarjeta activa o un pago de Stripe depositado; lo que vale es ninguna en `false`): la **38** («no hay ninguna tarjeta activa en la página Bancos…»), la **39** y la **49** («no hay ningún pago de Stripe ya depositado…»), la **50** («la apertura todavía no está en el libro…») y la **67** y la **69** («en esta base la tarjeta todavía no saca el promedio (sin_apertura…)»); así salieron el 9-dic en el banco, sobre la copia que imita la producción de hoy con el lote pegado. Sin c15 salen además «omitida» las de la nómina (de la 51 a la 57 y de la 59 a la 65). Con unos 3,600 asientos: `PGPORT=5433 ./c16-volumen.sh <plantilla> <bd>` (el tablero entero, sus 17 tarjetas, mediana < 1 s y peor < 2 s; desde el 9-dic dice también el tiempo en caliente, seis pasadas seguidas en la misma conexión, y con `C16_SQL=/ruta/a/c16-tablero.sql` mide otra versión de c16 sobre el mismo libro). La pantalla, con la base simulada sacada del banco por `f16-capturar.js` (la semilla `f16-semilla.sql`, todo «ZZ…») en `pantalla-f16.json`. (14-dic, C-F39: no manda nada a la pantalla hasta el final y confirma lo guardado antes de enseñar la tabla, así que si el SQL Editor deja de esperar, `pruebas.c16_resultado` queda igual —lo prueba `editor-cortado.py`—; cada fila trae `segundos`, lo que tardó su prueba, y `hora`; en el banco, `psql -1` dice al final «WARNING: there is no transaction in progress», que es su propio COMMIT.) |
| 36 | `docs/conta/c17-bandeja.sql` (21-nov; **solo cuando Edgar diga**: la Bandeja nueva —una recomendación por tarjeta, «Dímelo con tus palabras», decidir por grupo, lo que entra solo—; antes tienen que estar c1, c2, c3, c6 y c8; c10, si está, da el «pago a la cuadrilla») | **8 filas**: `version` («ok: 2026121404»: la integración del 14-dic, lo que el banco ya sabe de un depósito en la tarjeta —quién paga por un cliente, C-F33, y el pago en línea de QuickBooks, C-F36—; con C-F30, el tope de la obra, «Repartir entre obras» y «Material en bodega», 2026121403; con C-F31, «aplicar a los que esperan», 2026121402; con C-F29, 2026121401; hasta el 14-dic, 2026120901, y hasta el 5-dic, 2026120501: la sexta vuelta, la línea de crédito aparte del préstamo —`fn_bandeja_linea`, desde el SQL Editor— y la pregunta con botones iguales; y, 27-nov, C-F2: un monto escrito con un espacio dentro ya no se lee), `tablas` (bandeja_config, bandeja_memoria, bandeja_dimelo y bandeja_hechos, con RLS), `funciones` («72 funciones fn_bandeja_*, ninguna SECURITY DEFINER»: C-F30, el 14-dic, trajo `fn_bandeja_obra_topes`, `fn_bandeja_obra_cabe`, `fn_bandeja_cuenta_prov` y `fn_bandeja_grande`, las cuatro solo leen; C-F29 trajo `fn_bandeja_obra_dia_no`, `fn_bandeja_obra_dia_hist` y `fn_bandeja_obra_dia_mes`, y C-F31 ninguna; eran 61 hasta el 5-dic, y el 9-dic llegaron `fn_bandeja_cobradas`, `fn_bandeja_cobrado_sube`, `fn_bandeja_cobrado_tope` y `fn_bandeja_hito_cobrado`; la 60 de entonces es `fn_bandeja_monto_escrito`, de la 6b: los centavos con punto; desde el 27-nov, además, sin espacios dentro del número), `configuracion` (lo de «entra solo» encendido con su tope de $500.00 y el «Dímelo» encendido), `categorias` («8 grupos, 38 categorías»: C-F30, «Material en bodega», si su cuenta está en el plan; antes 37), `tareas` (con pg_cron: `mxp-bandeja-solo-manana` y `mxp-bandeja-solo-tarde`; en el banco, «no hay pg_cron en esta base»), `control` («los cuadres de la Bandeja están en verde») y `siguiente`. No cambia ninguna tabla ni función de otra capa: todo lo que registra entra por las puertas de c6 (y de c10) con sus guardas, de una LISTA CERRADA de once acciones (gasto, personal, cobro, anticipo, prestamo, aporte, traspaso, cuadrilla, contratista, otro_ingreso y banco: una opción que c6 ya propone, por su huella). La puerta se llama SIEMPRE primero sin motivo: si frena, devuelve lo que dijo (en llano) y la huella de ese freno, y un porqué solo lo levanta con ella. (Cuarta vuelta) La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué (con varias, la tarjeta pregunta cuál: `fn_bandeja_elige`); lo que sale hacia un prestamista es su cuota (registrarlo como un gasto frena); «que entre solo» vale desde que se pone la regla (`bandeja_memoria.solo_desde`); y lo que se registra por el camino de antes dentro de «Más opciones» se anota (`fn_bandeja_anotar` con «mas»). Las funciones que llama la pantalla son SECURITY INVOKER y solo del dueño; las dos del «Dímelo» que llama la función de borde (`fn_bandeja_dimelo_contexto` y `fn_bandeja_dimelo_guardar`) no están en la API. Si falta algo, **MX000** y no queda nada. Idempotente. **(5-dic, C-F3: el freno del prestamista también en el botón de antes; marca 2026120501.)** `fn_bandeja_freno_c8(movimiento, líneas)` (fuera de la API, sin SECURITY DEFINER) contesta, con el mismo «es un prestamista» de la Bandeja, cuando un movimiento pendiente de un prestamista va a entrar por c8 sin ninguna línea a una cuenta de deuda; c8 lo lanza como MX008. El freno se levanta solo en su tarjeta, con su porqué. Cuadre nuevo **45** en `fn_bandeja_control` («el freno del prestamista está también en la puerta de la IA de antes»): sale ROJO si `fn_contador_clasificar` no trae la llamada (p. ej. con una c8 vieja), así que **la c17 de hoy va con la c8 de hoy** o con el arreglo. En producción, encima de la c17 del 22-nov: `docs/conta/arreglos/2026-12-05-freno-prestamista.sql`, **7 filas «ok: …»** (6 si no espera ningún movimiento de un prestamista); para con MX000 sin dejar nada si algo no está como espera; se pega dos veces sin cambiar nada (pegado otra vez después del arreglo del 9-dic, que sube la marca, para en rojo con ese MX000 y «Esa Bandeja ya trae este arreglo: no hace falta pegarlo»: es lo esperado); ni desplegar «contador» ni «Casar otra vez». **(9-dic, C-P3 paquete B y C-F28 parte 2; marca 2026120901.)** (1) «Cobrado» y el hito, después del corte: al quedar cobrada una factura por un cobro de la Bandeja, su hito pasa de «facturado» a «cobrado» si su monto cuadra con el de la factura a ±$1, nunca hacia atrás, y «Deshacer» lo devuelve. Lo que el libro cobra sin pasar por una tarjeta —un pago en línea— lo deja dicho la rutina (`fn_bandeja_cobradas`, desde `fn_bandeja_solo`: al abrir la Bandeja con el código del teléfono y en la tarea de la mañana y de la tarde, también con «entra solo» apagado): la factura cobrada, «Cobrado» de la obra con ese dinero una sola vez, y su hito. En una obra con «Cobrado» atrasado suma solo el dinero nuevo de esa factura (`fn_bandeja_cobrado_tope`). Lo que marca queda escrito (`bandeja_config.solo_ultimo` → `cobradas`: la Bandeja lo enseña en «Lo que la app marcó sola en tus obras»), y si la rutina falla queda en `solo_ultimo.error` y lo dice el control 80. (2) El freno de c8, más estrecho: `fn_bandeja_freno_c8` dejaba pasar lo de un prestamista con que alguna línea fuera a cualquier pasivo, aunque fuera un centavo; ahora solo pasa lo que reparte el movimiento entero entre la deuda de ese prestamista y sus intereses, con un tope para los intereses. Su firma no cambia. En producción, encima del lote del 5-dic: `docs/conta/arreglos/2026-12-09-cobrado-y-freno.sql` (deja c17 y c11 como los archivos de hoy), **9 filas «ok: …»**; al pegarlo no marca ninguna factura ni mueve ningún hito, y dice cuántas va a marcar la rutina; para con MX000 sin tocar nada si algo no está como espera; pegado dos veces no cambia nada. Después, **publicar la app** (`js/app.js`, `js/db.js` y `js/conta.js`, para que «Ya cobré» no ofrezca sumar dos veces a «Cobrado»); ni desplegar ninguna función ni «Casar otra vez». |
| 37 | `docs/conta/c17-pruebas.sql` | La tabla `_pruebas`: **242 filas** (24-dic, C-F47 a C-F50 y C-F46, marca 2026122401 —nada de esto está en producción—: de la **208** a la **242**, abajo, en «El cargo que es la suma de varios gastos». Antes, 207 filas: 24-dic, la tercera revisión de la entrega única, la misma marca 2026122301 —nada de esto está en producción—: de la **203** a la **207**. La 203, EL NOMBRE QUE CORTA EL BANCO: el trozo de una cadena conocida solo cuenta como ella si no hay un procesador de tarjetas delante y le faltan como mucho dos letras; lo demás cortado, pregunta (el flujo entero con cinco gastos, 212 cortes de todas las cadenas y 62 escritos uno a uno). TEXTOS: la 204, el «Ojo» de «lo deshiciste» va antes de los dos puntos del botón, el gasto mayor de un comercio que solo empieza igual no es «de ese comercio», y a un gasto al que le falta un dato no se le promete que «entra»; la 205, el renglón de un gasto unido dice que tiene foto solo si la tiene, y que está anulado si lo está; la 206, lo que deposita un procesador y el banco escribe como una devolución o un préstamo no se presenta como el pago de un cliente; la 207, lo que quedó repartido entre cuentas no manda a deshacerlo donde no hay botón. Con la c17 de justo antes fallan 11: las cinco, y la 123, 138, 189, 190, 191 y 199, que leían los textos de antes. Antes, 202 filas: 24-dic, la segunda revisión de la entrega única, la misma marca 2026122301 —nada de esto está en producción—: de la **189** a la **202**. LA REGLA DEL 24-DIC: un cargo entra solo con su gasto sin foto, o se une solo a él, únicamente si el banco nombra al proveedor del gasto y es una compra: la 189, lo que no es una compra no entra solo; la 190, los 4 últimos de la tarjeta filtran pero no bastan; la 191, unir pide lo mismo; la 192, el gasto fechado más de un día después de la compra se pregunta; la 193 y la 194, lo que la puerta del banco va a decir se sabe de antes (y si diría que no, no hay botones); la 201, contestar un cargo a mano no lo une callado a un gasto que no es claramente el suyo. TEXTOS: la 195, el CO se dice una vez; la 196, «lo deshiciste» solo si lo deshizo él; la 202, si el banco nombra a un prestamista la tarjeta avisa, antes de tocar, de que va a pedir el porqué. «ES MÍO»: la 197, «otro ingreso» dice que sube lo que gana la empresa; la 198, lo que huele a su vida sin decir «mío» se pregunta; la 199, lo que deposita un procesador de tarjetas frena; la 200, CARACTERIZACIÓN: ya funcionaba. Con la c17 de antes de esa revisión fallan 23: la 120, 122, 126, 127, 130, 138, 139, 143, 160, 176, 177, de la 189 a la 199 y la 201; la 202 se añadió en el cierre y falla ella sola con la c17 de justo antes. Antes, 188 filas: 23-dic, revisión de la entrega única, la misma marca 2026122301 —nada de esto está en producción—: de la **165** a la **188**. LOS GASTOS SIN FOTO: la 165, deshecho en Banco ya no «entró solo» y no deja en rojo el cuadre 20; la 166, lo que tiene en rojo el cuadre 20 o el 26 sale en su lista por viejo que sea; la 167, una tarjeta que falla no para la rutina; la 168, el cargo de un mes ya cerrado se pregunta y dice con qué fecha queda; la 169, la cuenta que no lleva obra no nombra ninguna; la 170, con dos gastos por el mismo monto la frase nombra el otro; la 171, el cuadre 25 también se cuenta en la Bandeja. «ES MÍO»: de la 172 a la 179, la frase del «Dímelo», familia por familia (lo claro, lo que duda, lo que pregunta, lo que niega, lo de otra persona, el nombre Mía, «personal» de la gente que trabaja, y lo que es de otro); la 180, el porqué de la IA no acompaña a un «mío» que puso la base; la 181, lo exacto frena también con una factura que no está en el libro. EL CIERRE: la 182, contestado un gasto, la tarjeta del otro cargo que lo nombraba se mira en ese momento; la 183, lo que entró solo por su comercio y se deshizo en Banco no vuelve a entrar solo; la 184, «¿Cuál es?» sin obra cuando la cuenta no la lleva; la 185, «Es el que ya registré» con el mes cerrado dice la fecha; la 186, el porqué de «Es mío» no es una o dos letras; la 187, la lectura trae `solo_sin_foto`; la 188, CARACTERIZACIÓN —solo documenta—: el cargo que es la suma de dos gastos sin foto, C-F47. Con la c17 y el c6 de antes de la revisión fallan 29: la 127, 138, 144, 160, 161, 163 y de la 165 a la 187. (24-dic: la 167, la 186 y la 188 valen también en una base en uso.) Antes, 164 filas: 23-dic, C-F45, la misma marca 2026122301 —nada de esto está en producción—: de la **152** a la **164**, «ES MÍO, NO DE LA EMPRESA» EN UN DEPÓSITO: la 152, el grupo «Es mío» de la lista (dinero suyo que cayó aquí, o la devolución de un cargo personal), cada opción con su `tipo` y su pista, y lo que la base valida; la 153, «es mío» desde la lista entra en UNA llamada con su línea (antes, dos pasos); la 154, el siguiente depósito de esa persona sale propuesto de memoria y entra con un toque (nunca solo); la 155, lo recordado antes del cambio (sin `tipo`) se lee según de quién es; la 156, si algo por cobrar casa justo con el depósito no entra de un toque, ni de memoria (`fn_bandeja_deposito_exacto`); la 157, quien lo manda es de un cliente; la 158, «mío» solo se recuerda de una persona que manda por Zelle; la 159, los frenos que ya había no se saltan (duplicado, lo que mandó el dueño, un prestamista); la 160, el reconocedor de la frase (`fn_bandeja_frase_mia`) con su tabla; la 161, «Dímelo» con el asistente de hoy, que no se toca; la 162, las respuestas que la base da cuando «Dímelo» no pudo dejarlo listo; la 163, lo que el asistente mandaría si un día se cambia; la 164, con algo exacto el porqué hay que escribirlo. La 5, la 6 y la 25 se retocaron por la lista nueva, y la 81 limpia también lo de estas. El mes cerrado no se puede montar en esta suite —le falta el reloj fingido de c2—: ese caso no está aquí (medido aparte: la puerta no frena, lo fecha en el primer día abierto, igual que con cualquier otra respuesta); 23-dic, C-F44: de la **142** a la **151**, EL GASTO DE OPERACIONES SIN FOTO CUYO CARGO YA ESTABA REGISTRADO: la 142, la regla (`fn_bandeja_en_banco`) y el caso que se une solo; la 143, lo que no se une solo se pregunta, con su motivo y sus botones (dos cargos, dos gastos, otra obra, otro CO…); la 144, el cargo de una cuenta ya conciliada no se une solo, se ofrece con un toque, y la cuenta que no lleva obra se une; la 145, la rutina une sin mover el libro y la Bandeja lo enseña; la 146, lo que Edgar contesta (`fn_bandeja_unir`: unir, «Separar» con su porqué, «Quitar»); la 147, el gasto dice una obra y el registro otra: los dos lados («corrige el registro» y «cambia el gasto»); la 148, la foto de un gasto unido y separarlo después; la 149, el control con los gastos unidos (20, 25, el cuadre nuevo 26 y el aviso 66); la 150, el gasto que cuadra con un cargo pendiente y con otro ya registrado («Es este cargo» y «Es el que ya registré»); la 151, la tarjeta y el freno dicen qué le falta al recibo que espera y dónde se arregla, y del gasto anotado sin foto no dicen «ya subiste el recibo» ni «le falta un dato». Con la c17 de antes fallan las diez, y la 1, la 26 y la 129, que cambian con la capa. De la **138** a la **141**, el cierre de C-F43: están en «C-F43 (23-dic): el cierre», abajo. Antes, 137 filas: 23-dic, revisión de C-F43, misma marca 2026122001: de la **127** a la **137**, LO QUE LA REVISIÓN ENCONTRÓ Y LO QUE NINGUNA PRUEBA GUARDABA: la 127, cuándo el banco «nombra» al comercio del gasto (el nombre, no la ciudad ni una palabra del banco); la 128, el cargo que fue «posible duplicado» y se contestó «es otro» no entra solo; la 129, el cargo de ese monto ya registrado a mano cuenta, y el siguiente no entra solo; la 130, la obra, el CO o el total que cambian con la tarjeta ya leída contestan `cambio`; de la 131 a la 136, una prueba por condición de la regla y de la rutina que no tenía guarda (el centavo, el estado, la cuenta inactiva, el asiento propio, el enlace; los bordes de la ventana; qué cargo puede entrar; qué conciliación frena; los interruptores y el reloj; lo contestado a mano y el control); la 137, la puerta de c6 con el recibo y otra cuenta u otro CO, el gasto que ya no existe, la categoría con cuenta sin obra y el cambio de obra después de registrado. Con la c17 de antes de la revisión fallan la 127, la 128, la 129 y la 130; las demás guardan condiciones que ya estaban (lo dicen las mutaciones). Antes, 126 filas: 20-dic, C-F43, marca 2026122001 —nunca llegó a producción con esa marca: va dentro del arreglo del 23-dic, `2026-12-23-bandeja-gastos-y-depositos-1de2.sql` y `-2de2.sql`—: de la **120** a la **126**, EL GASTO DE OPERACIONES SIN FOTO Y SU CARGO: la 120, el caso único entra solo (con su casilla; sin tope) y lo dice; la 121, deshacerlo, y lo deshecho no entra solo otra vez; la 122, de un toque, y a mano con la misma cuenta y obra se une a él; la 123, lo que no es el caso único se pregunta o se explica; la 124, la foto después de registrado; la 125, el control (el cuadre 20, el cuadre 25 nuevo y el aviso 66 nuevo); la 126, las razones que quedaban: sin obra, «sin_asignar», sin cuenta, un prestamista y una conciliación confirmada. Con la c17 de antes fallan las siete, y la 1 y la 26, que miran la marca y cuántos cuadres hay. La 126 sale «omitida» los cinco primeros días de un mes si el anterior ya está cerrado (su conciliación de prueba caería en él). La 81 sigue siendo la última. Antes, 119 filas: 18-dic: la **119**, LO QUE RECUERDAS DE UN COMERCIO, CON SU NOMBRE DE AHORA —la rutina del arreglo `2026-12-18-reglas-nombre-nuevo.sql`, sin cambio en c17 ni en su marca—; la **118**, de C-F38, DESMARCAR UNA FACTURA COBRADA POR ERROR —arreglo `2026-12-18-desmarcar-factura.sql`, marca 2026121803—; la **116**, de C-F32, LO QUE COBRA LA PROPIA TARJETA NO ESPERA UN RECIBO —arreglo `2026-12-18-cargos-emisor.sql`, marca 2026121801—, y la **117**, de C-F34, UN COMERCIO, UN GRUPO —arreglo `2026-12-18-un-comercio-un-grupo.sql`, marca 2026121802—; antes, 115: 14-dic, INTEGRACIÓN DE LA SEMANA, marca 2026121404 —en producción, el arreglo `2026-12-14-bandeja-cobros.sql`—: la **114**, QUIÉN PAGA POR UN CLIENTE EN LA TARJETA —dos facturas abiertas del mismo monto y un depósito de un pagador: antes de decirlo, ninguna recomendación; dicho que paga por el cliente de una, la tarjeta recomienda esa factura con su porqué, sin registrar nada; con «Así es», el cobro es de esa; deshecho, no se propone otra vez; con dos facturas suyas del mismo monto, ninguna—, y la **115**, EL PAGO EN LÍNEA DE QUICKBOOKS EN LA TARJETA —la factura que QuickBooks marcó pagada se recomienda como su pago, con su número y su día (no «la marcaste cobrada» ni neta de una comisión); dos del mismo monto, se pregunta cuál, un botón por factura; ninguna, el texto del banco, sin el aviso de un procesador; con un cobro anotado de otro monto libre, pide su nota y con ella el cobro es de esa factura; el freno del banco dice que lo explica una factura—; con la c17 de antes fallan la 1, la 114 y la 115; las dos se omiten, diciéndolo, con un banco anterior a la marca 2026121406. 14-dic, C-F30, REVISIÓN, con la misma marca: la **110**, EL PAGO A UN SUBCONTRATISTA —un Zelle a un subcontratista en una obra sin contrato y con presupuesto de material lleva su obra (no se compara con el material); en una obra chica la pide y dice por qué, sin ofrecer repartirlo ni «Material en bodega»; decidido el grupo como pagos a un subcontratista, lo mismo; un gasto de obra que no es material se reparte, sin la bodega; el presupuesto de material solo cuenta con una cuenta de material (51xx), no con lo que no se sabe qué es; y a la IA del «Dímelo», lo más estricto: un Zelle de miles no le lleva la obra—, y la **111**, el tope al LEER en la tarjeta de un grupo sin recomendación, la obra POR TIEMPO Y MATERIAL —la compra chica lleva su obra aunque lo gastado pase del contrato; marcada «tm» en el WIP, también—, repartir en «Más opciones» en la tarjeta de la IA de antes y otra cuenta del inventario que no es la bodega; con la c17 de la primera versión fallan la 110 y la 111, y con la del arreglo a medias que la revisión dejó sin terminar, la 110; seis mutaciones, cada una en rojo. 14-dic, C-F30, EL TOPE DE LA OBRA, «REPARTIR ENTRE OBRAS» Y «MATERIAL EN BODEGA», marca 2026121403 —en producción, el arreglo `2026-12-14-tope-obra.sql`—, con obras y un proveedor inventados («ZZ Bdiecisiete…», `b17-prueba-a` a `-e`): la **104**, EL TOPE DE SENSATEZ —un cargo de miles en una visita de servicio de un contrato de unos cientos no lleva esa obra (lo dice y ofrece repartirlo o la bodega); uno chico, sí; con lo ya gastado en la obra, el que la pasaría de su contrato, no; una obra grande, o una sin contrato ni presupuesto en su ficha, sí; con solo el presupuesto de material, más que todo él o más del doble, no—; la **105**, el tope en la obra de la VISITA, en la obra firme de la IA de antes y en lo que se le enseña al «Dímelo»; la **106**, el grupo: la lista dice compra por compra cuál no cabe y, decidido con «la del día de cada uno», entran solo las que caben contando lo que va entrando; repartir entre obras no se decide por grupo; la **107**, «REPARTIR ENTRE OBRAS» —lo que la base no deja (un depósito, una cuenta sin obra, menos de dos obras, una obra dos veces, montos mal escritos, partes que no suman el cargo: dice cuánto falta o sobra), y bien: UN asiento con una línea por obra, lo recordado sin las partes, nunca «que entre solo», el control en verde y se deshace entero—; la **108**, «MATERIAL EN BODEGA» (sale «omitida» si esa cuenta no está en el plan): el cargo y su devolución, sin obra, sin entrar solo; y la **109**, LO QUE YA ESTÁ EN EL LIBRO POR SUS RECIBOS —un proveedor con recibos a su cuenta sin pagar: el cargo que no cuadra avisa de cuánto se le debe, el que cuadra se propone como el pago de su cuenta; dos recibos de tarjeta y UN cargo que los paga juntos frena y pide el porqué (no se registra el material dos veces)—; con la c17 de antes fallan la 1 y de la 104 a la 109; la 81, «nada queda», corre la última, después de la 82 a la 111. 14-dic, C-F31, «APLICAR A LOS QUE ESPERAN», marca 2026121402 —en producción, el arreglo `2026-12-14-aplicar-esperan.sql`—: la **101**, la regla «que lo siguiente entre solo» aplicada con el toque de Edgar a lo que ya esperaba —entran, en UNA tanda suya y como dice la regla, los que esperaban y uno que llegó sin pasar la rutina; se quedan, cada uno con su porqué, el posible duplicado, el ya deshecho, el que pasa del tope, el que va a un prestamista y el que el banco ahora describe distinto; lo de otro comercio y un depósito con ese nombre ni se miran; la tanda se lee y se deshace entera, y la regla deja de entrar sola—; la **102**, LO QUE NO SE PUEDE APLICAR —una regla sin la casilla, con «entra solo» apagado, una regla de obra (y la puerta tampoco deja pasar un cargo de obra por ese camino), una con nombre de prestamista, algo que no se recuerda y otra persona del equipo: nada se registra—; y la **103**, EL RELOJ —con «max» 1 cada llamada registra uno y dice «sigue», la siguiente va con su tanda y desde ahí, el que se queda se dice una sola vez y los tres se deshacen juntos—; con la c17 de antes fallan la 1, la 101, la 102 y la 103; con `rutinas-lentas.sql` (cada cargo más lento que el reloj), 103 de 103, también la 101, que llama como la pantalla mientras diga «sigue» —`pg_temp.b17_esperan_todo`—; la 81, «nada queda», corre la última, después de la 82 a la 103. 14-dic, C-F29, segunda revisión, con la misma marca: la **99**, LO DE ANTES DEL CORTE CUENTA EN «SE REPITE CADA MES» Y UN CARGO FIJO SE VE CON DOS MESES —una póliza con su mes de septiembre, que entró ignorado, se repite cada mes; la de otra aseguradora sin ese mes y con otra póliza por otro monto, no; un cargo fijo de dos meses, sin nada más de esa contraparte, pide su obra y dice por qué; la tienda que repite un precio al centavo un mes después, con otras compras entre medias, sigue con su obra; y al leer la Bandeja las tarjetas de un grupo dicen lo ya registrado de su contraparte, mirado una vez por grupo—, y la **100**, LO QUE NO ES UNA COMPRA —la nómina que el banco todavía no miró, un retiro de cajero y un traspaso a otra cuenta tuya, con «Material» de la IA de antes: sin la obra de ese día y diciendo por qué—; con la c17 de la primera revisión falla la 99; quitando de la función la nómina, el cajero o el traspaso, la 100; sin lo de antes del corte, sin el mes único o sin mirar los otros montos, la 99; con lo ya registrado vacío al leer la Bandeja, la 99; con «cada mes» en falso al leerla, la 94 y la 96; la 99 pone movimientos de prueba alrededor del corte —días de verdad, con montos y nombres inventados— y solo lee si pueden llevar la obra, así que no depende de las horas de esos días; la 81, «nada queda», corre la última, después de la 82 a la 100. La 29 sale en rojo, con esta c17 y con la de antes, si la base ya tiene una propuesta de la IA de antes que un registro dejó abierta —el aviso 90 ya está en rojo antes de la prueba—: no es de C-F29. 14-dic, C-F29, revisión, con la misma marca: la **96**, UN GRUPO SIGUE CON «LA DEL DÍA DE CADA UNO» AUNQUE A UNA DE SUS COMPRAS NO SE LE PROPONGA —la tienda con una compra que se repite cada mes: el texto dice que una se queda, su tarjeta dice por qué (`obra_no`) y las demás traen su obra; decidido así, las del día entran con su obra y esa se queda, pide su obra y dice por qué; y lo que dice el grupo en cada caso—; la **97**, «SE REPITE CADA MES» ES EL MISMO MONTO AL CENTAVO, CADA MES —los montos parecidos, el Zelle de cada semana a un subcontratista y el mismo precio también a mitad de mes llevan la obra de ese día—; y la **98**, LO QUE EDGAR RECORDÓ Y LO CONTESTADO EN LA BANDEJA CUENTAN POR SÍ SOLOS, sin nada en el libro —«Material» manda sobre un nombre que suena a peaje; «es mío» no lleva la obra, ni al «Dímelo», ni en la lista del grupo, ni decidiendo el grupo; y lo contestado en la Bandeja cuenta aunque el libro no lo enseñe entre sus últimos cargos—; con la c17 de la primera versión fallan las tres; quitando de la función lo que dijo Edgar, o lo contestado en la Bandeja, falla la 98; sin «ninguno fuera del paso», la 97; sin el libro, la 94; la 98 dice «omitido» en su última parte si el día de antes está en un mes cerrado, y la 96 en su decisión si en el mes no hay un día sin horas. 14-dic, C-F29: la **94**, LA OBRA DE ESE DÍA SOLO EN LO QUE PUEDE LLEVARLA —con la cuadrilla en una sola obra esos días de 2099, la tienda de material la lleva; el prestamista, el seguro, la suscripción que se repite cada mes por el mismo monto, lo que ya se registró como algo tuyo en la Bandeja y en el libro, el peaje, la compra a plazos y el Zelle personal no, aunque la IA de antes proponga una cuenta de obra: la tarjeta pide la obra y dice por qué, sin hablar de la cuadrilla; el «Dímelo» no la recibe; el grupo no ofrece «la del día de cada uno» y decidido sin obra ninguno entra—, y la **95**, lo mismo con la obra de la VISITA del calendario; piden la c17 de la marca 2026121401 —en producción, el arreglo `2026-12-14-obra-del-dia.sql`—, y la 1 espera esa marca; con el c17 de antes fallan la 1, la 94 y la 95; la 81, «nada queda», corre la última, después de la 82 a la 98. 9-dic, de la **88** a la **93**; piden la c17 de la marca 2026120901 —en producción, el arreglo `2026-12-09-cobrado-y-freno.sql`—, y la 1 espera esa marca. C-P3 paquete B: la **88**, «Cobrado» y el hito al cobrar por una tarjeta, con su Deshacer, sin sumar otra vez lo que Edgar ya había marcado; la **89**, lo que el libro cobró sin pasar por una tarjeta: la rutina lo deja dicho una sola vez, también con «entra solo» apagado. C-F28: la **90**, el freno de c8, más estrecho: un centavo a la deuda y el resto a un gasto, o todo a otra deuda, frena y dice por qué. De sus dos revisiones: la **91**, lo que la rutina marca queda escrito y se deshace con su pago a cuenta; la **92**, el tope de lo que una factura sube a «Cobrado» es su dinero nuevo; la **93**, el fallo de la rutina de lo cobrado se ve: queda en `solo_ultimo.error` y lo dice el control 80. La 81, «nada queda», corre la última, después de la 82 a la 93. 5-dic, C-F3: la **87**, la cuota de un prestamista por el botón de antes de la IA frena en la base y no deja nada; pide la c8 de hoy: con la c8 de antes fallan la 18, la 26 y la 87; la 1 espera la marca 2026120501 y la 26 «6 de 6» cuadres; 27-nov, C-F2: la **86**, UN MONTO ESCRITO CON UN ESPACIO DENTRO —«6 50» no se lee como 650.00: se dice que no es un monto, en los intereses de un pago de la línea, por la recomendación y por el «Dímelo», y en los dos montos de una cuota; los blancos de los extremos y los pegados al «$» se quitan, también los de no separación y los de ancho cero, y la coma decimal se sigue pidiendo con punto—; sexta vuelta, segunda pasada: la **84**, la línea otra vez —los centavos con punto, el pago por «Dímelo», lo que el banco escribe de otra forma y sus cargos de uno en uno— y la **85**, «con lo que dice su estado de cuenta» dice el reparto que entró; sexta vuelta: la **82**, LA LÍNEA DE CRÉDITO APARTE DEL PRÉSTAMO A PLAZO del mismo prestamista —con el descriptor ancho todo es «del préstamo»; la línea no se da de alta mientras choque; estrechado y dada de alta, la cuota sigue como siempre, el desembolso sube la línea y su pago la baja con los intereses que se piden en la tarjeta—, y la **83**, LA PREGUNTA CON BOTONES IGUALES —un pago a un préstamo que no es su cuota dice cómo registrarlo, cada botón lo que lo distingue, y dos opciones distintas no comparten huella—; la 81, «nada queda», corre la última; y el prestamista de las pruebas es inventado, «Zzlend»: no dependen de los préstamos que la base tenga dados de alta, y se corren también sobre un clon «como producción»), que VALEN CON LA BASE EN USO (tercera vuelta: cada prueba mira solo sus movimientos —`entre`—, tenga la Bandeja lo que tenga pendiente; se corren igual sobre la base limpia, con la semilla f19 y con mil pendientes). De la 78 a la 80, las de la quinta vuelta: EL COBRO ANOTADO «DEPOSITADO NETO DE SU COMISIÓN» (se recomienda solo de un procesador de tarjetas y con su tarifa; el Zelle al que le falta poco respecto de un cheque anotado, se pregunta; los dos botones del banco dicen cada uno lo suyo, con sus montos; y —en la 71— lo deshecho no se propone otra vez), «ES OTRO MOVIMIENTO» por la Bandeja (anotado, dicho, y la tarjeta al día) y tres menores (la máscara no se come las sumas y tapa lo pegado de WhatsApp; la huella de un freno no trae el porqué; la opción del banco que se quedó vieja). De la 68 a la 77, las de la cuarta vuelta: LA OPCIÓN 0 DEL BANCO NO SE DA POR HECHA (dos tarjetas del mismo banco: se pregunta cuál —`elige`—; el abono a la otra tarjeta; la devolución de una compra en la tarjeta), LO QUE SALE HACIA UN PRESTAMISTA (se avisa, registrarlo como un gasto frena, no se recuerda ni entra solo, y el desembolso tampoco entra como dinero del dueño ni como un traspaso sin su porqué), «MÁS OPCIONES» POR LA BANDEJA (las huellas de las opciones del banco —`ops`—, lo que la app sabe —`sabe`—, anotar lo registrado por el camino de antes: un gasto, «a mano», un traspaso; y deshacerlo), deshacer el depósito de un cobro YA anotado (el cobro se queda y «Cobrado» de la obra no baja), «que entre solo» solo para lo que llega después de la regla (`solo_desde`), «es su recibo» en uno de dos cargos iguales (el otro deja de esperar), la máscara con el correo partido, la caja del porqué (lo que Edgar dijo antes del freno es un `ejemplo`, no un `sugerido`) y los tres textos, deshacer para corregir (lo deshecho no se recomienda otra vez; «olvida»; por tanda) y la obra del día de cada compra, el depósito del procesador sin facturas que cuadren y el aviso 70. De la 54 a la 67, las de la tercera vuelta: un ayuntamiento que cobra dos cosas distintas (contrapartes distintas, y lo recordado no se aplica si la descripción de ahora sugiere otra cosa), deshacer el pago a la cuadrilla por la puerta de c10, LEER POR PARTES Y POR RELOJ (`faltan`, `{ids}`, `pensando`, `pendiente`), dos pagos a cuenta de una factura y Proyectos como dice el libro, el cobro ya anotado que espera su depósito, las tarifas (las de fábrica se siguen probando; aprender, olvidar), el pagador recordado sin factura que cuadre (se pregunta), la devolución de algo del dueño y lo que «AUTOPAY» no es, EL FRENO DE ESTA CAPA (un depósito que el banco dice de un prestamista o del propio Edgar no entra como el cobro de un cliente sin su porqué leído) y lo que de eso se le dice a la IA, la máscara con saltos de línea y correos, los enlaces fuera de lo que escribe la IA, LA PROPUESTA DE LA IA DE ANTES (c8) dicha en llano, aprobada por su puerta, anotada (`fn_bandeja_anotar`) y deshecha (con la obra de la propuesta solo si es firme), deshacer que apaga «que entre solo», y el recibo que esperaba la respuesta de Edgar y después casa con su cargo de verdad (deja de esperar solo; la 29, además, dice aparte la propuesta de c8 que proponía lo mismo que se registró). Las demás (las 29 de la primera vuelta, puestas al día, y de la 30 a la 53 las de la segunda: el freno por el «Dímelo» con un recibo ya subido, la nómina, la comisión que valida la base, «es mío» y lo que entra solo por el ensayo de la puerta, la opción de c6 por su huella, EL RECIBO QUE LLEGA DESPUÉS —tercera vuelta: ninguno se cambia solo; sale arriba con sus dos botones—, las facturas de un depósito entre TODAS, el lote del procesador con su tarifa, el prestamista que no se reconoce por una palabra, el dinero del dueño, el pago a cuenta y la retención, Proyectos al cobrar y al deshacer, lo que sugiere la descripción entera, deshacer una tanda, la memoria que escribe Edgar, la máscara, el contexto con las facturas que le sirven a ese movimiento, la validación no más ancha que lo que se le enseña a la IA, guardar sin caerse, los textos en llano, leer con el consenso de los grupos y lo del control, el subcontratista con su nombre, y lo ya contestado que se toca otra vez), todas con `ok = true` u «omitida» con su porqué (también en `pruebas.c17_resultado`): el pegado, las precondiciones en rojo, los permisos por rol, la contraparte y el nombre del comercio, las categorías en dos niveles, la lista cerrada y lo que la base no deja pasar, un gasto con su obra, lo personal, EL PRESTAMISTA (no es el pago parcial de una factura), EL LOTE DEL PROCESADOR (dos facturas y la comisión; quedan cobradas en Proyectos), la factura marcada cobrada en Proyectos manda, el Zelle de una LLC y lo que se recuerda, el cajero, el dinero del dueño, un traspaso, una opción de c6, DECIDIR POR GRUPO, ENTRA SOLO (y lo que nunca: un depósito, un Zelle, lo que pasa del tope, lo deshecho), la obra del día, apagar y dar de baja, la tarea sin pantalla, EL CONTEXTO DEL «DÍMELO» (tapado por la máscara de c8; con el tope gastado, ni un token), GUARDAR LO QUE DIJO LA IA (una cuenta prohibida, una acción inventada o un cobro que no cuadra NO), APROBAR Y RECHAZAR (la frase de Edgar NO es un motivo; la IA nunca registra), leer (y los lotes del banco, fuera de los grupos), el control, el grupo que decide solo lo que la pantalla enseñó, lo que el banco pide para una opción, lo de la IA que queda abierto, y que nada queda (la 81: los controles de c3, c6 y c8, como estaban). (14-dic, C-F39: no manda nada a la pantalla hasta el final y confirma lo guardado antes de enseñar la tabla, así que si el SQL Editor deja de esperar, `pruebas.c17_resultado` queda igual —lo prueba `editor-cortado.py`—; cada fila trae `segundos`, lo que tardó su prueba, y `hora`; en el banco, `psql -1` dice al final «WARNING: there is no transaction in progress», que es su propio COMMIT; y la 17, 18, 27, 29, 33, 35, 36, 44, 54, 66, 73 y 76 llaman a la rutina, al grupo y a deshacer la tanda como la pantalla, otra vez mientras digan que no terminaron: con `rutinas-lentas.sql` fallaban y ahora pasan.) |
| 38 | `docs/conta/c18-fiscal.sql` (21-nov; **solo cuando Edgar diga**: las cuentas y los reportes en inglés, con la línea de cada cuenta en el Form 1120, el 1120-S y el 1125-A; antes tienen que estar c1, c2 y c4) | **6 filas**: `version` («ok: 2026112201»: la cuarta vuelta), `forma` («Form 1120 (C-corp), PENDIENTE de confirmar con el CPA (el paquete lo avisa)»), `lineas` («1120: 36, 1120-S: 36, 1125-A: 5»), `cuentas` («90 cuentas con su nombre en inglés y su línea; 0 imputables sin línea propia»), `control` y `siguiente`. No renombra nada (`cuentas.nombre` y las etiquetas de `estados_mapeo` siguen como están: las lee el conector): el inglés va al lado, en `fiscal_cuentas`, `fiscal_lineas` y `fiscal_config`. `fn_fiscal_paquete(año)` arma el paquete del año en inglés (la balanza con sus líneas, los estados, el resumen por línea, el 1125-A y las utilidades retenidas según libros) y avisa mientras la forma de la entidad no esté confirmada; sus líneas del Schedule L cuadran, un año que la app lleva a medias lo dice (PARTIAL YEAR) y uno que no lleva sale vacío diciéndolo. (Cuarta vuelta) La balanza del paquete es la de los libros también desde el segundo ejercicio (el resultado de los años anteriores, que el libro no cierra con un asiento, va en un renglón que no es una cuenta; `trial_balance_totals` suma 0); el Schedule L lleva las reclasificaciones de presentación del balance y su activo es el del balance general; y el paquete lee cada vista de los estados una vez (cabe en 0.8 s con el año entero: `c18-volumen.sh`). Idempotente; volver a pegar no pisa una cuenta fijada a mano. |
| 39 | `docs/conta/c18-pruebas.sql` | La tabla `_pruebas`: **15 filas** (nuevas en la cuarta vuelta: la 13, LA BALANZA DEL SEGUNDO EJERCICIO —el renglón del resultado de años anteriores, los totales en cero que son los de c4, el aviso «NO CLOSING ENTRIES ARE POSTED…» y el cuadre 36; sale «omitida» si el año siguiente no está entre los períodos de la base—, y la 14, EL SCHEDULE L ES EL BALANCE —los anticipos y saldos a favor de clientes en sus líneas L y el aviso 37—; nuevas en la segunda vuelta: el Schedule L cuadra con las utilidades retenidas sacadas del balance, EL AÑO PARCIAL y el año que la app no lleva, y el 1125-A con su línea 1 y sus compras; puestas al día en la tercera: las comidas —la cuenta 6350 va en su línea al 100 % de libros con su mitad no deducible dicha y a qué línea del formulario va— y, en el año parcial, las utilidades retenidas dicen que el saldo de apertura NO está en este sistema y qué trae la línea de lo arrastrado), todas con `ok = true` (también en `pruebas.c18_resultado`): el pegado, los permisos, el catálogo de líneas de los tres formularios, los nombres y las categorías estándar (y el español, sin tocar), las líneas que importan en las dos formas, UN ajuste para la forma (cambiarla quita la confirmación), una cuenta nueva sin mapear y el mapeo a mano, EL PAQUETE (cuadra con la balanza y con el estado de resultados al centavo; el aviso de «pendiente de confirmar» sale y se quita al confirmar; el 1125-A), lo que lee la pantalla, y que nada queda (la 15). |

- **El lote del 14-dic: lo que falta pegar en producción, en este orden**
  (encima del lote del 9-dic; producción tiene el banco y la Bandeja de la
  marca 2026120901). Cada archivo entero, en una pestaña vacía, Run. Los
  números son los de la carpeta que se le da a Edgar (`01-PEGAR-…` a
  `10-PEGAR-…`, con su `PASOS-14dic.md`; desde la integración final del
  15-dic van detrás los dos de la lentitud de la base, el 09 y el 10, y
  el 02 quita bien lo de un pagador). Primero los cuatro del banco (c6
  de la 2026120901 a la 2026121406), después los tres de la Bandeja (c17 de
  la 2026120901 a la 2026121403) y al final el de la integración (c17 a la
  2026121404: pide la Bandeja del tope de la obra, y usa lo que el banco de
  la 2026121406 pone en sus propuestas; con un banco anterior pega igual y
  la fila lo dice). Los dos bloques no dependen uno del otro (probado
  también la Bandeja primero). Si falta un archivo anterior de su bloque,
  el que se pega para con **MX000** sin tocar nada y dice cuál pegar antes.
  Pegados otra vez con el lote ya completo, el 01, 02, 03, 05, 06 y 07
  paran con **MX000** y «… ya trae este arreglo: no hace falta pegarlo» (no
  tocan nada); el 04 y el 08 dicen «ya tenía», y el 09 y el 10 «ya
  estaba».

  | Lote | Qué se pega | Qué trae | Qué debe verse al final |
  |---|---|---|---|
  | 01 | `docs/conta/arreglos/2026-12-14-duplicados-csv-plaid.sql` | C-F35: el mismo cargo por Plaid y por el estado de cuenta queda marcado de su gemelo | **10 filas «ok: …»**; el banco pasa a la 2026121403 |
  | 02 | `docs/conta/arreglos/2026-12-14-pagador-cliente.sql` | C-F33: quién paga por un cliente (la tabla, la pregunta y lo suyo exacto primero; desde el 15-dic, quitarlo rehace ya los depósitos que lo nombraban; decirlo rehace solo el depósito en que se dijo: los otros de ese pagador lo traen con «Casar otra vez») | **6 filas «ok: …»**; 2026121404 |
  | 03 | `docs/conta/arreglos/2026-12-14-tarjeta-corte.sql` | C-D11: la tarjeta que corta a mitad de mes (rehecho en la integración: también `v_banco_saldos`) | **6 filas «ok: …»**; 2026121405 |
  | 04 | `docs/conta/arreglos/2026-12-14-pago-en-linea.sql` | C-F36: el pago en línea de QuickBooks, la comisión y la suscripción | **6 filas «ok: …»**; 2026121406 |
  | 05 | `docs/conta/arreglos/2026-12-14-obra-del-dia.sql` | C-F29: la obra de ese día, solo en lo que puede llevarla | **6 filas «ok: …»**; la Bandeja pasa a la 2026121401 |
  | 06 | `docs/conta/arreglos/2026-12-14-aplicar-esperan.sql` | C-F31: «aplicar a los que esperan» | **6 filas «ok: …»**; 2026121402 |
  | 07 | `docs/conta/arreglos/2026-12-14-tope-obra.sql` | C-F30: el tope de la obra, «Repartir entre obras» y «Material en bodega» | **8 filas «ok: …»**; 2026121403 |
  | 08 | `docs/conta/arreglos/2026-12-14-bandeja-cobros.sql` | Integración: C-F33 y C-F36 en la tarjeta del depósito (la recomendación) | **6 filas «ok: …»**; 2026121404 |
  | 09 | `docs/conta/arreglos/2026-12-14-rls-una-vez.sql` | B1 (la lentitud de la base): 112 policies preguntan «¿es el dueño?» una vez por consulta | **6 filas «ok: …»**; la quinta, «ninguna otra policy de public pregunta una vez por fila» (las de `banco_pagadores` del 02 ya van envueltas) |
  | 10 | `docs/conta/arreglos/2026-12-14-jornal-control-rapido.sql` | B2: el control del jornal junta los patrones una vez | **4 filas «ok: …»**; la segunda dice la huella nueva de la vista |

  **Después**: publicar la app (la semana 3 y el lote 1 de la lentitud de
  la pantalla) **sobre el `main` de ese momento**, no desde esta rama: esta
  rama salió de `main` en la v311 y `main` siguió sin ella (el 15-dic iba
  por la v317, casco v224, con lo de Operaciones y del estimador, que aquí
  no está). Como en la v314: `js/conta.js` y `css/conta.css` enteros (los
  de `main` son los de la v311 de esta rama); en `js/app.js` y `js/db.js`
  **solo los parches** del lote 1 (P3 y P7: 41 y 5 líneas; copiarlos
  enteros desharía en `main` lo del equipo sin dinero, O-F1/O-F2/O-F11, y
  el estimador); y en `index.html` y `sw.js` de `main`, los números de
  `conta.css`, `db.js`, `app.js` y `conta.js` y el casco **por encima de
  los de `main`**: el 17-dic `main` subió a la v318 (casco v225, cb3691f:
  la orden de cambio con opciones de Operaciones, solo `cliente.html` y
  `sw.js`), así que va como app **v319** y casco **v226**, encima de
  cb3691f, sin tocar `cliente.html` y en `sw.js` solo el casco (si `main`
  vuelve a subir, uno más que lo que tenga). En la
  app, Contabilidad → Bandeja → **«Casar otra vez»** una vez (lo piden el
  01, el 02 y el 04; un toque vale para todos); la consulta de solo lectura
  `docs/conta/consultas/2026-12-14-duplicados-csv-plaid.sql` (la corre quien
  lleva la app, no Edgar). **Y para comprobar**, cinco suites, una a la vez:
  `c6-pruebas.sql` (207), `c17-pruebas.sql` (115), `c9-pruebas.sql` (41),
  `c10-pruebas.sql` (84) y `c16-pruebas.sql` (69, con hasta 6 omitidas).
  Las cinco guardan su resultado en `pruebas.cN_resultado` aunque el SQL
  Editor deje de esperar (C-F39; la c6, desde la integración). Las pruebas
  no cambian nada: si una fila sale en `false`, foto y a la siguiente (con
  los diez arreglos, en cambio, un rojo para el lote). `c11-pruebas.sql`
  no va en este lote: nada de él cambia c11, y su archivo solo cambió por
  C-F39 (guardar el resultado aunque se corte; el 11-dic fue la que se
  cortó: la c9 de entonces terminó en verde). La c6 pesa 1 MB y la c17
  unos 720 KB (lo más grande que Edgar ha pegado eran 534 KB): si el SQL
  Editor no la deja pegar, no toca nada; la corre quien lleva la app.
  Sobre una copia con los datos de verdad, la c6 puede dar alguna
  «omitida» (la apertura ya está en el libro); lo que salía en `false` en
  esa copia, en «Integración final del 15-dic», abajo.
  Probado en el banco: ver «Integración del 14-dic» y «Integración final
  del 15-dic», abajo.

  **Las suites en partes (17-dic).** El SQL Editor no dejó pegar la c6
  entera («Query is too large to be run via the SQL Editor»). No se sabe su
  tope; lo más grande que ha entrado son 534 KB, así que se le dan partes de
  480.000 bytes como mucho, hechas con `tools/partir-pruebas.py` (`python3
  tools/partir-pruebas.py docs/conta/c6-pruebas.sql --nombre
  P1-pruebas-banco --destino <carpeta>`; la suite no se toca y las partes no
  se editan a mano). Cada parte lleva la preparación de la suite tal cual,
  los ayudantes que la suite define más arriba, un tramo seguido de pruebas
  con sus números de siempre, la de «no deja rastro» y el final, con el
  `truncate` de `pruebas.cN_resultado` cambiado por un `delete` de las filas
  de SUS pruebas; sin las líneas de solo comentario (solo donde Postgres las
  lee como comentario: nunca dentro de una cadena ni de un texto con
  dólares). Cada parte va sola y en cualquier orden; la tabla junta las
  filas de todas, volver a pegar una cambia solo las suyas, y la fila de «no
  deja rastro» que queda es la de la última pegada (cada parte enseña la
  suya). Hoy: la c6 en 2 (449.936 y 446.599 bytes: de la 1 a la 142 y de la
  143 a la 207), la c17 en 2 (333.129 y 334.257: 1 a 75 y 76 a 115) y la c10
  en 1 (469.446: la suite sin sus comentarios). Probado en el banco el
  17-dic sobre la copia como producción y sobre la de los datos de verdad,
  las dos con el lote del 14-dic, como `editor_sql` y cada parte en UN
  mensaje y en su sesión: las mismas filas (`n`, `prueba`, `esperado`,
  `obtenido`, `ok`) con la suite entera que con sus partes —en orden, al
  revés, la primera pegada otra vez, y encima de la tabla que dejó la
  entera—, una fila por prueba, «no deja rastro» en `true` en cada parte, y
  la base igual antes y después (el contenido de cada tabla y el
  catálogo). Solo cambia `corrida` (la hora de cada parte) y, en la c17 y
  la c10, `segundos`. En el banco, la c6 entera 34 s y sus partes 26 s y
  9 s; la c17, 22 s y 15 s y 9 s; la c10, 32 s y 32 s (con los datos de
  verdad: 41/30/11, 36/28/14 y 38/36). La 53 de la c6 mide una proporción
  de tiempos: en una base donde ya corrieron la parte 2 y la parte 1 y
  pasó el autovacuum (la tabla del banco vacía), sale `lineal=f` también
  con la suite entera; en una base recién copiada, siempre `true`.
  **18-dic:** con las pruebas nuevas, la c6 en 2 (449.936 y 452.450 bytes:
  de la 1 a la 142 y de la 143 a la 208) y la c17 en 2 (349.383 y 353.656:
  1 a 78 y 79 a 118); la c10 no cambió. Probado otra vez en el banco, sobre
  las dos copias con los cuatro arreglos del 18-dic: las mismas filas con
  la suite entera que con sus partes (en orden, al revés y encima de la
  tabla llena); en la copia como producción 208 de 208 y 118 de 118, y en
  la de los datos de verdad 204 y las 4 omitidas de siempre, y 118 de 118.
  (Esas copias no tenían el índice único de facturas por hito que tiene
  producción —`ux_facturas_hito_viva`, solo de las vivas—, y en producción
  la 118 salió en rojo: 23505. Arreglada la prueba el mismo día —mira el
  índice por su forma, como la c11— y con la 119 del archivo 16, la c17 va
  en 2 partes de 360.917 y 368.324 bytes: 1 a 80 y 82 a 119, más la 81 en
  las dos. Probado en una copia como producción CON ese índice: las dos
  partes nuevas, 119 de 119; y encima de las dos partes viejas ya pegadas,
  solo la parte 2 nueva deja la tabla en 119 de 119. Las copias como
  producción para estas pruebas llevan desde ahora ese índice: las recetas
  de `06-produccion-facturas.sql` traen el del 12-nov, que contaba también
  las anuladas y producción ya no tiene.)

- **C-F29 (14-dic): la obra de ese día, solo en lo que puede llevarla.**
  `docs/conta/arreglos/2026-12-14-obra-del-dia.sql`, después del lote del
  9-dic (pide la Bandeja de la marca 2026120901; la deja en la 2026121401).
  Entero, en una pestaña vacía, Run. Enseña **6 filas «ok: …»**: la marca,
  que la Bandeja se lee, cuántos cargos que hoy esperan en un día con una
  obra la siguen llevando y a cuántos ya no se les propone (y por qué), que
  nada de lo guardado cambió, los cuadres y lo que falta (publicar la app,
  por `js/conta.js`). Otra vez: «ya tenía» (Postgres avisa una vez de que
  el índice de lo contestado ya existe, «already exists, skipping»: no es
  un error, y no cambia nada). Con una Bandeja
  anterior, con alguna de sus funciones cambiada a mano, o con la primera
  versión de este mismo arreglo (que no llegó a pegarse), para con
  **MX000** sin tocar nada. (Revisión del mismo día.) Un grupo sigue con
  «la del día de cada uno» aunque a una de sus compras no se le proponga
  (antes una sola se la quitaba a toda una tienda de material); «se repite
  cada mes» es el mismo monto al centavo, cerca del mismo día del mes y sin
  otro por ese monto fuera de ese paso; quien se queda al decidir el grupo
  dice por qué; y la lista del grupo lo dice compra por compra. Probado
  sobre la copia que imita la producción (lote_base con el lote del 9-dic
  pegado como el SQL Editor): las 6 filas, tres veces, y c17-pruebas 98 de
  98 encima, con el mismo catálogo de funciones que la c17-bandeja.sql
  entera; sobre esa copia con 468 cargos inventados esperando y la
  cuadrilla en una obra cada día, 1,0 s, y los grupos de las tiendas de
  material (129, 110, 80 y 60 compras) siguen con «la del día de cada uno»
  (con la primera versión, los dos mayores la perdían); el Zelle de cada
  semana a un subcontratista, también; la suscripción, el seguro, la renta
  de cada mes y la compra a plazos, no.
  (Segunda revisión del mismo día; el arreglo se rehízo y sigue sin pegarse:
  sus dos versiones anteriores, pegadas, paran con **MX000**.) «Se repite
  cada mes» cuenta lo de antes del corte (lo de septiembre entra
  «ignorado»), y con dos meses basta si esa contraparte no cobra nada más
  en esas semanas: la hipoteca, el seguro de la camioneta y la renta del
  contenedor del cierre de octubre y noviembre ya no llevan la obra de la
  cuadrilla. Y LA LECTURA NO SE ALARGA: la revisión midió la primera lectura
  de la Bandeja al doble (por encima del tope) con una Bandeja de cierre;
  ahora lo ya registrado de una contraparte y «se repite cada mes» se miran
  una vez por grupo, y lo contestado en la Bandeja va por un índice nuevo
  (lo único que añade el arreglo además de las funciones).
  Probado sobre la copia que imita la producción: las 6 filas dos veces,
  MX000 con la versión anterior y con una función cambiada a mano, el mismo
  catálogo que la c17-bandeja.sql entera, y c17-pruebas 100 de 100 encima;
  sobre esa copia con 1,470 movimientos inventados del 1-oct al 12-dic (852
  ya registrados, 618 esperando, la cuadrilla en una obra cada día menos el
  domingo y 104 propuestas de la IA de antes con una cuenta de obra), en
  1,5 s: a 286 se les sigue proponiendo la obra (las tiendas, el precio
  fijo de una tienda, el Zelle de cada semana a un subcontratista y una
  compra suelta de un comercio que no se conoce) y a 72 ya no (57 por lo ya
  registrado —gasolina, peajes, Zelle personal—, 15 por cada mes —la
  hipoteca con y sin la palabra, el seguro, la renta del contenedor, las
  suscripciones, las compras a plazos, las plataformas—); c17-pruebas 100
  de 100 encima. La lectura por partes (250 ms, como c17-volumen.sh), seis
  vueltas alternadas en la misma máquina: la peor llamada 540-870 ms con la
  Bandeja del 9-dic, 1,5-2,0 s con la primera revisión de este arreglo, y
  615-850 ms con esta (lo que se añade a la primera, la que recomienda
  entero el grupo más grande, es un 10 %: una consulta por grupo y unas
  décimas de milisegundo por compra); sobre la Bandeja de un cierre de
  c17-volumen.sh (903 esperando), 531-670 ms la del 9-dic, 737-1049 la
  primera revisión y 525-739 esta.
  **Tercera revisión del mismo día (la misma marca; este arreglo y el del
  tope de la obra se rehicieron, y siguen sin pegarse).** Al leer la
  Bandeja, la compra de un grupo SIN RECOMENDACIÓN (un comercio que la app
  no reconoce) o con SOLO UN AVISO (la cuota de un prestamista, la
  propuesta de la IA de antes repartida en dos cuentas) no miraba si se le
  podía proponer la obra de ese día: la condición salía nula y se saltaba.
  Seguía con la obra de la cuadrilla, sin decir por qué no, y el grupo
  nunca decía `falta_obra`: la pantalla ofrecía «la del día de cada uno» y
  la lista decía «a <obra> (donde estuvo la cuadrilla ese día)» en cargos
  que después el grupo dejaba todos esperando. Ahora se mira también en
  esas (`fn_bandeja_leer`: la de este arreglo y la del tope de la obra).
  c17-pruebas **113 de 113**: la 112 (un comercio que no se reconoce y se
  repite cada mes: el grupo con `falta_obra` y cada tarjeta con su porqué,
  también leído por partes, y decidido así ninguno entra; otro con una
  compra suelta que sí la lleva sigue con «la del día») y la 113 (la cuota
  de un prestamista y un peaje con la IA de antes repartida en dos
  cuentas). Con la c17 de antes fallan la 112 y la 113; con la versión
  anterior de este arreglo pegada sola sobre la copia como producción,
  también, y con la de hoy pasan (y de la 94 a la 100). La base de mentira
  de `pantalla.js` da el grupo «sin recomendación» como lo da la base: sus
  tarjetas tampoco la traen (antes la conservaban, y `falta_obra` iba
  puesto a mano, algo que la base de entonces no daba nunca). El arreglo de
  «aplicar a los que esperan» no cambia (no toca esa función). Probado
  sobre la copia que imita la producción: los tres en orden, dos veces cada
  uno (6, 6 y 8 filas «ok:»), el catálogo de las 72 funciones de la Bandeja
  igual que con la c17-bandeja.sql entera, c17-pruebas 113 de 113 encima;
  **MX000** sin tocar nada con la versión anterior de cualquiera de los dos
  ya pegada, con el del tope de antes sobre el de la obra de hoy y con
  `fn_bandeja_leer` cambiada a mano. Con la Bandeja de un cierre inventada
  de la segunda revisión (1,470 movimientos, 618 esperando, la cuadrilla en
  una obra cada día), los tres en 1,8, 0,7 y 0,8 s, a dos cuotas de un
  prestamista ya no se les propone la obra (lo demás, igual), y
  c17-pruebas 113 de 113 encima. LA LECTURA NO SE ALARGA (la revisión de
  C-F30 había dejado esto fuera porque, entonces, mirarlo en cada tarjeta
  alargaba un 20 % la lectura de un cierre; hoy lo de cada contraparte ya
  se mira una vez por grupo): cambiando solo esa función, ocho vueltas
  alternadas leyendo por partes como la pantalla (250 ms), con esa Bandeja
  2,6 s de media entre todas las llamadas con la de antes y 2,5 con esta
  (la peor llamada, 727-970 ms y 755-1213 ms); con la Bandeja de un cierre
  de `c17-volumen.sh` (903 esperando), 7,6 y 7,9 s (la peor, 732-1107 y
  775-1031 ms: en esta máquina compartida las dos pasan a veces de 800 ms).
  `c17-volumen.sh` entero con esta c17: «TODO BIEN» (la peor llamada de la
  Bandeja de un cierre, 705 ms; las tiendas, 132 de 132 con su obra) y
  c17-pruebas 113 de 113 sobre la Bandeja llena. La `pantalla.js` entera,
  **1614 ✓**, «Todo en orden». c6, c10, c16 y c9, igual con la c17 de antes
  y con esta.
- **C-F31 (14-dic): «aplicar a los que esperan».**
  `docs/conta/arreglos/2026-12-14-aplicar-esperan.sql`, después del de la
  obra de ese día (pide la Bandeja de la marca 2026121401; la deja en la
  2026121402). Entero, en una pestaña vacía, Run. Enseña **6 filas
  «ok: …»**: la marca, que la Bandeja se lee, cuántas reglas «que entre
  solo» tienes y cuántos cargos suyos esperan (y cuántos pasan a simple
  vista los controles; la puerta del banco los mira uno a uno al tocar el
  botón), que nada de lo guardado cambió, los cuadres y lo que falta
  (publicar la app: `js/conta.js` y `css/conta.css`). Otra vez: «ya
  tenía», sin avisos. Con la Bandeja del 9-dic (sin el arreglo de la obra
  de ese día) o con una de sus dos funciones cambiada a mano, para con
  **MX000** sin tocar nada. No registra nada al pegarlo: el botón
  «Aplicar a los que esperan» (en cada regla de «Lo que recuerdo» y en el
  grupo de ese comercio) registra solo cuando Edgar lo toca y lo confirma,
  con los mismos controles que lo que entra solo, como una tanda suya que
  se deshace entera. Probado sobre la copia que imita la producción
  (lote_base con el lote del 9-dic y el arreglo de la obra de ese día,
  pegados como el SQL Editor): las 6 filas, dos veces; el catálogo de las
  68 funciones de la Bandeja (cuerpo, permisos, comentario) igual que con
  la c17-bandeja.sql entera; c17-pruebas 103 de 103 encima; con una regla
  y 6 cargos inventados esperando, la fila lo cuenta y el botón (llamado
  como el dueño) registra 5 en tres llamadas y deja el del tope; con 550
  cargos pendientes inventados y 119 de una regla de compras a plazos, el
  arreglo entero tarda 0,4 s y el botón, con el reloj a la décima parte
  (300 ms), los registra en 8 llamadas, la peor de 320 ms (la décima parte
  del corte de la API es 800 ms).
- **C-F30 (14-dic): el tope de la obra, «Repartir entre obras» y «Material
  en bodega».** `docs/conta/arreglos/2026-12-14-tope-obra.sql`, después del
  de «aplicar a los que esperan» (pide la Bandeja de la marca 2026121402; la
  deja en la 2026121403). Entero, en una pestaña vacía, Run. Enseña **8
  filas «ok: …»**: la marca, que la Bandeja se lee, cuántas obras en marcha
  tienen en su ficha el contrato o el presupuesto de material (con esas
  compara el tope; las otras se proponen como siempre), si «Material en
  bodega» está en el plan de cuentas, cuántos cargos que esperan tienen
  también la opción de pagar la cuenta de un proveedor al que se le deben
  recibos (en esos la Bandeja avisa), que nada de lo guardado cambió, los
  cuadres y lo que falta (publicar la app: `js/conta.js` y `css/conta.css`).
  Otra vez: «ya tenía», sin avisos. Con una Bandeja anterior (dice qué pegar
  antes) o posterior, con alguna de sus funciones cambiada a mano o ya
  creada con otro cuerpo, con la marca nueva y las funciones viejas, o sin
  el presupuesto de material en la ficha de la obra, para con **MX000** sin
  tocar nada. No registra nada al pegarlo ni toca la puerta del banco (ya
  registraba un cargo en varias líneas con su obra cada una). Probado sobre
  la copia que imita la producción (lote_base con el lote del 9-dic y los
  arreglos de la obra de ese día y de «aplicar a los que esperan», pegados
  como el SQL Editor): las 8 filas, dos veces (0,2 s); el catálogo de las 72
  funciones de la Bandeja (cuerpo, permisos, comentario, firma) igual que con
  la c17-bandeja.sql entera; c17-pruebas 109 de 109 encima (corridas como
  el dueño de las funciones, como el SQL Editor: con otro rol la 93, que
  cambia una función de la Bandeja para hacerla fallar, no puede); y los seis
  casos de MX000. Y con la Bandeja llena de `c17-volumen.sh`: con 390
  y 1,011 pendientes, todo como antes (la peor llamada de leer, 316 y 542
  ms) y c17-pruebas 109 de 109 encima. La lectura de la Bandeja de un
  cierre (903 esperando) pasa a veces de 800 ms en su peor llamada, y
  también con la Bandeja de antes: alternando las dos en la misma máquina,
  8 veces cada una, la peor llamada fue de 652 a 959 ms con la de antes y
  de 624 a 964 con esta (entre todas las llamadas, 9,0 s de media con la de
  antes y 8,1 con esta): el tope no alarga la lectura (lo que cada obra
  puede llevar se lee una vez por llamada, para las obras de esos días y
  las que están en marcha). Por eso `c17-volumen.sh` acaba hoy en «ALGO
  FALLA» por esa sola línea, con las dos.
  **Revisión del mismo día (misma marca, el arreglo rehecho; sigue sin
  pegarse).** El tope y su salida «Material en bodega» valían también para
  el PAGO A UN SUBCONTRATISTA: sin cuenta, se comparaba con el presupuesto
  de material de la obra, se quedaba sin su obra y la tarjeta le ofrecía la
  bodega (con «Así es», un Zelle a un subcontratista iba a 1300, sin obra y
  sin su nombre para el 1099). Ahora el presupuesto de material solo cuenta
  para un gasto de material (51xx); el pago a un subcontratista (5200),
  otra cuenta de obra o lo que no se sabe qué es, solo con el contrato; a
  la IA del «Dímelo», lo más estricto (como si fuera material). Repartir y
  la bodega, solo en un gasto, y la bodega solo en material (también en la
  pantalla: sin «Material en bodega» fuera de un gasto, aunque la base la
  mandara). La obra por tiempo y material (de servicio, o marcada «tm» en
  el WIP) solo dice que no cabe un cargo de más que todo su contrato. Al
  leer, la tarjeta de un grupo sin recomendación también dice que no cabe
  (antes, con la recomendación nula, no se miraba nada; solo el tope, con
  lo ya leído: mirar ahí también lo de C-F29 alargaba la lectura de un
  cierre un 20 %, medido). En la tarjeta de la IA de antes, repartir se
  dice que está en «Más opciones»; el «Ojo» del proveedor con recibos sin
  pagar sale marcado; y la bodega es solo su cuenta (1300). Ocho funciones
  cambian respecto de la primera versión (las mismas 16 en el arreglo; las
  huellas de la marca 2026121402 no cambian). Probado: c17-pruebas 111 de
  111 sobre la cadena (con la c17 de la primera versión fallan la 110 y la
  111, y seis mutaciones dan cada una su rojo); c6, c10, c16 y c9 igual con
  la primera versión y con esta; sobre la copia como producción, las 8
  filas dos veces (0,2 s), el catálogo de las 72 funciones igual que con la
  c17 entera y c17-pruebas 111 de 111 encima; MX000 sin tocar nada con la
  primera versión del arreglo pegada, con la de la revisión a medias, con
  una función cambiada a mano y con la marca nueva y las funciones viejas;
  con la c17 entera de hoy ya pegada, «ya tenía». Con la Bandeja llena
  (`c17-volumen.sh`), lo mismo que la primera versión salvo el reloj de una
  máquina compartida: sobre la misma Bandeja de un cierre (903 esperando),
  pegando una y otra c17 nueve veces cada una, 5,9-8,7 s entre todas las
  llamadas con la primera y 6,5-8,6 s con esta (de media, 7,0 y 7,3 s; la
  peor llamada, 623-921 ms y 688-963 ms: las dos pasan a veces de 800 ms
  en esta máquina). Y `c17-volumen.sh` entero con esta: todo «ok» menos el
  número de llamadas con 1,000 pendientes (16; se admiten 14, ninguna de
  más de 800 ms, con la máquina ocupada), la peor llamada del cierre de 752
  ms y c17-pruebas 111 de 111 sobre la Bandeja llena.
  **Rehecho otra vez el mismo día (la misma marca), con la tercera revisión
  de C-F29** (ver arriba, en C-F29): solo cambia `fn_bandeja_leer` —la
  tarjeta de un grupo sin recomendación, o con solo un aviso, mira también
  si se le puede proponer la obra de ese día, no solo si cabe— y sus dos
  huellas (la de antes es la del arreglo de la obra de ese día rehecho).
  Sigue enseñando sus 8 filas «ok:»; con la versión anterior de este
  arreglo ya pegada, o con la anterior del de la obra de ese día debajo,
  para con **MX000** sin tocar nada.
- **El lote del 9-dic: lo que falta pegar en producción, en este orden.**
  Cada archivo entero, en una pestaña vacía, Run. Los números siguen la
  cuenta del lote de diciembre (el 8 es el primero que falta). Si falta un
  archivo anterior, el que se pega para con **MX000** sin tocar nada y dice
  cuál pegar antes. El 11, 12, 14, 15, 16, 17 y 18 se pueden pegar otra vez
  (dicen «ya tenía» o «ya estaba», o repiten su tabla). El 8, 9, 10 y 13,
  pegados otra vez con el lote ya completo, paran en rojo con **MX000** y
  «… ya trae(n) este arreglo: no hace falta pegarlo»: es lo esperado (el 12,
  el 15, el 16 y el 17 subieron sus marcas), no tocan nada y se sigue con el
  siguiente. Las filas de la última columna son las que salieron el 9-dic
  al pegar el lote entero, en este orden, en el banco, sobre una copia que
  imita la producción de hoy.

  | Lote | Qué se pega | Qué arregla | Qué debe verse al final |
  |---|---|---|---|
  | 8 | `docs/conta/arreglos/2026-12-03-tasa.sql` | C-F25: la tasa de un préstamo con un espacio dentro ya no se lee (paso 5) | **12 filas «ok: …»** |
  | 9 | `docs/conta/arreglos/2026-12-03-retencion-cero.sql` | C-F26: la factura que no dice su retención entra con 0 si su obra no la tiene pactada (paso 3) | **7 filas «ok: …»** con una factura esperando (una más por cada otra) |
  | 10 | `docs/conta/arreglos/2026-12-05-freno-prestamista.sql` | C-F3: el freno del prestamista también en el botón de antes de la IA (pasos 18 y 36) | **6 filas «ok: …»** (7 si espera algún movimiento de un prestamista) |
  | 11 | `docs/conta/arreglos/2026-12-05-facturas-a.sql` | C-P3 paquete A: lo que ve el cliente en la factura va en inglés (paso 24) | **10 filas «ok: …»**. Después hay que desplegar la función «facturas» (index.ts y pdf.ts) y publicar la app |
  | 12 | `docs/conta/arreglos/2026-12-09-freno-banco.sql` | C-F28 partes 1 y 3: la cuota de un prestamista ya no entra como gasto al registrar a mano ni por los pagos a la cuadrilla (paso 5) | **7 filas «ok: …»**; la marca del banco pasa a 2026120901 |
  | 13 | `docs/conta/arreglos/2026-12-09-monto-c4.sql` | C-F27: un monto con un espacio dentro ya no se lee al cargar la balanza de QuickBooks ni al anotar una diferencia (paso 4) | **14 filas «ok: …»**; la marca de los estados pasa de 2026100901 a 2026120901 |
  | 14 | `docs/conta/c9-cierre.sql`, entero | C-P9: el cierre del mes mira también la Bandeja nueva (c17) y las cuentas en inglés (c18) (paso 20) | Sus **13 filas** (no son filas «ok: …»): la penúltima, `la bandeja y las cuentas en inglés`, dice «ok: el cierre ya revisa también la Bandeja nueva (c17: está pegada) y las cuentas en inglés y el paquete fiscal (c18: está pegada) · versión 2026120901» |
  | 15 | `docs/conta/arreglos/2026-12-09-cobrado-y-freno.sql` | C-P3 paquete B y C-F28 parte 2: «Cobrado», la factura cobrada y su hito quedan al día después del corte; el freno del prestamista, más estrecho (pasos 24 y 36) | **9 filas «ok: …»**; la marca de la Bandeja es 2026120901. Después hay que publicar la app |
  | 16 | `docs/conta/arreglos/2026-12-09-ayudantes.sql` | C-F7 y C-F8: el Zelle de un ayudante clasificado a mano ya no deja su costo dos veces al devengar; con un solo nombre en la app, su pago espera el «Así es» (pasos 3, 22 y 32) | **8 filas «ok: …»**; los puentes y Costo por obra pasan a la marca 2026120901. Mejor con la app cerrada. Solo necesita el 9: si se pega antes del 12 al 15 no pasa nada |
  | 17 | `docs/conta/arreglos/2026-12-09-trimestre-c4.sql` | C-P23: los estados por trimestre y el porcentaje de cada renglón sobre los ingresos (paso 4). Va después del 13 | **9 filas «ok: …»**; la marca de los estados pasa de 2026120901 a 2026120902 |
  | 18 | `docs/conta/c16-tablero.sql`, entero | C-D8 y C-F22: la portada dice cuántas semanas de gastos cubre el dinero y carga con más margen (paso 34); la marca del libro, C-D7, llega con la app | Sus **6 filas** (no empiezan por «ok:»): `la capa` dice «c16 · marca 2026120901 · 67 de 67 funciones…» y `una pasada del tablero`, «17 tarjetas: 17 contestan, 0 dicen que su capa no está, 0 fallan» |

  **Después**, en la app: Contabilidad → Bandeja → **«Casar otra vez»**,
  una vez (lo piden el 8 y el 12; ese único toque vale para los dos); y
  desplegar la función «facturas» y publicar la app (lo piden el 11 y el 15). **Y
  para comprobar**, cuatro suites, una a la vez: `c9-pruebas.sql` (paso 21:
  41 filas), `c11-pruebas.sql` (paso 25: 66), `c16-pruebas.sql` (paso 35:
  69; en el banco, 63 en true y 6 omitidas —38, 39, 49, 50, 67 y 69—; la
  50, la 67 y la 69 se omiten mientras la apertura no esté en el libro, y
  en producción pueden salir menos omitidas: la 38 sale en true si hay una
  tarjeta activa en Bancos, y la 39 y la 49 si hay un pago de Stripe ya
  depositado; lo que vale es ninguna en `false`) y `c17-pruebas.sql` (paso
  37: 93). Si `c11-pruebas.sql` da 65 en true y una «omitida: mientras
  corría, la app (u otra sesión) tenía tomado algo…» (pasó una vez de
  cinco en el banco), se pega otra vez, mejor con la app cerrada. El 9-dic,
  en esa copia, con el lote pegado: c3-pruebas 147 de 147, c4-pruebas 116 de
  116, c6-pruebas 173 de 173, c9-pruebas 41 de 41, c10-pruebas 83 y 1
  omitida (la 78), c11-pruebas 66 de 66, c15-pruebas 71 de 71, c16-pruebas
  63 y 6 omitidas, c17-pruebas 93 de 93; ninguna en `false`.

- **La lentitud, lote 1 de la base (14-dic).** Arreglos que solo hacen
  que la base gaste menos: ninguno cambia lo que la app registra ni lo que
  enseña. Cada uno entero, en una pestaña vacía, Run, mejor con la app
  quieta. No dependen entre sí ni de lo de esa semana (C-F29 a C-F35,
  C-D11): no tocan nada de lo que esos tocan, y se pueden pegar antes o
  después. Pegados otra vez dicen «ya estaba» y no tocan nada. Si sale
  **55P03** (la app estaba leyendo esa tabla o esa vista), no se tocó
  nada: se pega otra vez en un minuto. Detalle y pruebas, abajo, en «La
  lentitud, lote 1 de la base (14-dic)».

  | Qué se pega | Qué arregla | Qué debe verse al final |
  |---|---|---|
  | `docs/conta/arreglos/2026-12-14-rls-una-vez.sql` | B1: 112 policies de 67 tablas (las de la app y las dos del plan de cuentas) preguntan «¿es el dueño?», «¿está activo?» o «¿quién pide?» una vez por consulta, no una vez por fila. La Bandeja (`v_contador_bandeja`) pasa de unos 220 a unos 55 ms de CPU en el banco | **6 filas «ok: …»**: la primera, «… las 112 policies (67 tablas) … ahora lo preguntan una vez por consulta: 171 llamadas envueltas …» (pegado otra vez, «ok: ya estaba …»). Si una de las 112 no es como estaba el 14-dic, para con **MX000**, dice cuál y no toca nada |
  | `docs/conta/arreglos/2026-12-14-jornal-control-rapido.sql` | B2: el control del jornal (`v_jornal_control`) junta los patrones de la cuadrilla una vez, no una vez por cargo y persona: de 80-105 a 45-65 ms de CPU en el banco | **4 filas «ok: …»**: la segunda dice la huella nueva de la vista (b0940255…). Si la vista no es la del 14-dic, para con **MX000** y no toca nada |

- **La lentitud, lote 3 de la base (20-dic): el control del banco.** Un
  arreglo que solo hace que la base gaste menos: no cambia lo que la app
  registra ni lo que enseña, ni la marca del banco. Entero, en una pestaña
  vacía, Run. Va encima del lote del 18-dic (pide el banco de la marca
  2026121801, con su control tal como lo dejó ese lote). Pegado otra vez
  dice «ya estaba» y no toca nada. No hace falta publicar la app ni tocar
  «Casar otra vez». Detalle y pruebas, abajo, en «La lentitud, lote 3 de la
  base (20-dic)».

  | Qué se pega | Qué arregla | Qué debe verse al final |
  |---|---|---|
  | `docs/conta/arreglos/2026-12-20-control-rapido.sql` (160 KB) | El control del banco (`fn_banco_control`), que corre antes de pintar el Resumen y la Bandeja: su cuadre «depósitos nunca a ingreso» va primero a cada asiento con su depósito, y la búsqueda de «lo ajeno» parte de las SECURITY DEFINER en vez de leer todas las funciones de la base. En el banco, con el volumen de producción, de 845 a 82 ms de CPU por llamada | **5 filas «ok: …»**: la tercera dice que el control nuevo contesta lo mismo que el de antes, letra por letra, y cuánto tardaba y cuánto tarda («… tardaba N ms aquí, y ahora M ms»). Si el control no es el del 18-dic (ni el de hoy), o las huellas o las protecciones no están como se espera, para con **MX000** y no toca nada |

  **Antes de dárselo a Edgar** (de solo lectura, quien lleva la app): la
  huella del control que hay en producción tiene que ser la del 18-dic,
  `select md5(replace(prosrc, chr(13), '')), length(prosrc) from pg_proc
  where oid = 'public.fn_banco_control(text,text[])'::regprocedure;` →
  `f4f62bd1f19048b7bc8d378caaa3b0f3` (122.430 letras, o más si el pegado le
  dejó retornos de carro). Si es otra, el arreglo no entra (MX000) y hay
  que mirar por qué antes de pegar nada.

- **La tanda del 23-dic: la Bandeja, los gastos de Operaciones sin foto y
  los depósitos que son tuyos (C-F43, C-F44 y C-F45).** UN arreglo en DOS
  partes (todo junto no cabe en un pegado del editor), para c3, c6 y c17 a
  la vez: las tres marcas pasan a 2026122301. Va encima del lote del 18-dic
  **y de `2026-12-20-control-rapido.sql`** (ese va ANTES: si falta, la
  primera parte para con MX000 y lo dice). Cada parte, entera, en una
  pestaña vacía, Run, mejor con la app cerrada; la primera y enseguida la
  segunda. Cada una entra entera o no entra; la segunda no entra sin la
  primera; pegada otra vez, cualquiera dice «ya tenía» y no toca nada.
  **Entre la primera y la segunda la app funciona como antes de pegar
  nada** (la Bandeja sigue siendo la de antes y nada de lo nuevo se usa).
  **No registran ni unen nada**: lo que entra solo y lo que se reconoce
  solo pasa después, en las pasadas de la Bandeja (al abrirla, o con la
  tarea de la base, que corre sola dos veces al día). **El orden**: (1)
  publicar la app de hoy (`js/conta.js`), ANTES de pegar nada; (2) la
  primera parte; (3) enseguida, la segunda; (4) en la app, «Casar otra
  vez», arriba en la Bandeja; (5) el archivo privado de los dos depósitos
  (no está en este repositorio). Lo que se le dice a Edgar, con lo que hay
  que ver y cuándo no pegar, está en
  `docs/conta/en-curso/2026-12-23/LEEME.md`. Detalle y pruebas, abajo, en
  «La tanda del 23-dic: el arreglo en dos partes y sus dos consultas
  previas», «La revisión de la entrega única (23 y 24-dic)» y, lo de hoy,
  «La regla del 24-dic y lo que se entrega».

  | Orden | Qué se pega | Qué pone | Qué debe verse al final |
  |---|---|---|---|
  | 2 | `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql` (299.508 bytes) | Los puentes y el banco de hoy: la tabla nueva donde queda escrito qué gasto va unido a qué cargo ya registrado (vacía, con sus guardas), un índice del libro, 18 funciones (13 de c3 y 5 de c6; 10 nuevas), las dos marcas y las huellas selladas otra vez | **7 filas «ok: …»**: la primera, «PRIMERA PARTE PUESTA…»; la última, «FALTA LA SEGUNDA PARTE: pega ahora …-2de2.sql…». Si la base no está como se espera (las marcas, una función tocada, falta el control rápido, las huellas), o la app tenía ocupado el libro, para con **MX000** «… NO se aplicó, no se tocó nada: …» |
  | 3 | `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-2de2.sql` (590.346 bytes) | La Bandeja de hoy: 40 funciones de c17 (22 nuevas) y el comentario de otra, el interruptor `bandeja_config.solo_sin_foto` (nace encendido) y la marca | **10 filas «ok: …»**: la primera, «SEGUNDA PARTE PUESTA… el arreglo está entero»; dos dicen cuántos cargos cuadran HOY con un gasto sin foto y cuántos gastos sin foto tienen su cargo ya registrado; la última, «FALTA, en esta misma sentada: en la app de hoy (que ya tiene que estar publicada), tocar «Casar otra vez», arriba en la Bandeja; y después, pegar el archivo privado de los dos depósitos». Sin la primera parte para con **MX000** «… FALTA LA PRIMERA PARTE…» |

  **Antes de pegar nada** (de solo lectura, quien lleva la app; cada una es
  UNA consulta para la base de ANTES del arreglo):
  `docs/conta/consultas/2026-12-23-gasto-sin-foto-previa.sql` dice, cargo
  por cargo, cuál entra solo (y en qué pasada de la Bandeja) y cuál espera
  el «Así es», con su porqué; y
  `docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql`, gasto
  por gasto, cuál se reconoce solo y cuál sale con su aviso, con lo que
  difiere. Lo que anuncian es lo que después hace la Bandeja, mientras no
  cambien los datos ni frene la puerta del banco.

- **El cargo que es la suma de varios gastos (24-dic, C-F47 a C-F50 y
  C-F46(s)).** UN archivo, para c3, c6 y c17 a la vez: las tres marcas pasan a
  2026122401. **Todavía no está en producción.** Va encima de la tanda del
  23-dic: sin sus dos partes para y lo dice. Antes, la consulta previa
  (`docs/conta/consultas/2026-12-24-cargo-de-varios-gastos-previa.sql`, solo
  lee) y publicar la app v330; después, en la misma sentada, «Casar otra
  vez». No registra, une ni deshace nada. El orden, lo que hay que ver y
  cuándo no pegar, en `docs/conta/en-curso/2026-12-24/LEEME.md`; cómo se hace
  y qué se probó, abajo, en «El archivo del 24-dic».

  | Qué se pega | Qué pone | Qué debe verse al final |
  |---|---|---|
  | `docs/conta/arreglos/2026-12-24-cargo-de-varios-gastos.sql` (612.616 bytes) | Los puentes, el banco y la Bandeja de hoy: 52 funciones (8 de c3, 14 de c6 y 30 de c17; 17 nuevas), el aviso de la tabla de recibos también al borrar, las tres marcas y las huellas selladas otra vez | **8 filas «ok: …»**: la primera, «PUESTO…» (otra vez, «ya tenía…»); la 6 y la 7, lo que HOY es una suma o una factura entera y por partes, y si hay dinero dos veces; la última, «FALTA…: tocar «Casar otra vez»…». Si algo no está como se espera, **MX000** «… NO se aplicó, no se tocó nada: …» |

- **Esta entrega (la ronda 5 de c6, el c4 con la 2540 corriente y el c1 de
  90 cuentas, 9-oct). Pegada en producción el 15-oct (c1 → c4 → c6 en sus
  dos partes; `resultados/2026-10-15-produccion/`).** **Encima de lo de
  producción (809d07c, la 4d certificada el 5-oct): pega c1 (paso 1), c4
  (paso 4) y c6 (paso 5: el archivo entero o sus dos partes), en ese orden;
  c2 y c3 no cambian.**
  Después c4-pruebas (paso 10, 113 filas) y c6-pruebas (paso 11, 163
  filas). Qué trae: c1, la pareja 2540/2550 (préstamos de negocio,
  corriente y largo plazo); c4 (marca 2026100901), la 2540 propuesta en
  pasivo circulante; c6 (marca 2026100901), **los préstamos de cuota
  semanal**: cada préstamo dice cuántas cuotas tiene el año
  (`"frecuencia": "semanal"` o `cuotas_al_anio`), la fórmula parte el
  interés por período, la porción corriente es el capital de un año de
  cuotas y la regla de «a días de la cuota anterior» se mide con el
  período, con lo que encontró su verificación ya corregido (abajo, «La
  ronda 5 de c6»). Y la apertura del 30-sep (abajo, «La apertura del
  30-sep (9-oct)»), que se pega después de estos tres.
- **La entrega anterior (la ronda 4, la 4b, la 4c y la 4d de c6, 3-oct).**
  **Encima de lo de producción (d80c9de): vuelve a pegar c2 (paso 2), c4
  (paso 4) y c6 (paso 5: el archivo entero o sus dos partes), en ese
  orden; c1 y c3 no cambian. Si ya pegaste la 4c (9849564): solo c6 (paso
  5)**; c2 y c4 no cambian desde la ronda 4. c2 y c4 son los de la ronda 4
  (su marca 2026100201: lo del tiempo en producción, abajo, «La ronda 4 de
  c6, grupo 4»: el control de cada pantalla de cifras con un tope por
  reloj —lo que no cabe sale «Sigue» y conta.js lo vuelve a pedir— y sin
  releer en cada pantalla lo que c6 sella). c6 trae la ronda 4 entera, la
  4b (el dinero del banco no va al patrimonio del accionista —2900, 3100,
  3200, 1130— sin su motivo escrito, salvo de o a una cuenta personal de
  Edgar que él dé de alta, y ningún botón de la bandeja pulsado tal cual
  deja el control en rojo), la 4c (EL CRITERIO del otro lado: una sola
  respuesta, en todos los caminos, a «¿quién es el otro lado de este
  movimiento?») y la 4d (marca 2026100303, abajo, «La ronda 4d de c6»):
  **EL CONTROL**. Cualquier movimiento casado cuyo banco y cuyo libro se
  contradicen sin su motivo escrito —lo casara quien lo casara: «Casar»,
  un botón, un asiento escrito a mano, el cobro que la app registró con
  su movimiento— sale en rojo en el control del banco («cuadre: el otro
  lado de cada casado», que dice cuál y cómo arreglarlo) y en
  `fn_banco_verificar`, y la conciliación de su mes no se confirma hasta
  arreglarlo. Y arregla lo que encontró la prueba final de la 4c (§6): un
  **asiento escrito a mano** y el **cobro que c3 registra con su
  movimiento** ya no casan solos con un movimiento del banco que dice
  venir de otro lado (tu cuenta personal, otra cuenta de la empresa, un
  número que no se conoce); y los menores (los 4 últimos de tu tarjeta
  personal, la tarjeta de otro emisor, un cheque como «la otra mitad»,
  la partida en tránsito de la apertura, Plaid y el QFX del mismo
  movimiento, el nombre «1007» de QuickBooks, el lote vacío que ahora sí
  rehace lo pendiente, los botones de antes). El remedio de mientras («no
  anotes a mano lo que el banco va a traer») ya no hace falta: R1 mira EL
  CRITERIO, y lo que se cuele por otro camino lo dice el control.
  **c6-banco.sql pesa ahora ≈ 1,3 MB**: si el SQL Editor no lo deja pegar
  entero, sus dos partes (paso 5), en orden. Lo que debe verse: c2, sus
  10 controles en `true`; c4, sus 9 filas (en `false` solo «c4 · apertura»
  y «apertura en el libro» mientras no esté la apertura); c6, sus **7
  filas en `true`** (`c6 · tablas` dice «14 tablas»: la 4d no añade
  tablas ni vistas ni cambia lo que llama conta.js; con las dos partes, la
  1 enseña una fila, «c6 · parte 1 de 2», y la 2 las 7). Ninguno toca el
  libro ni lo que Edgar configuró; c6 pegado sin los c2 y c4 de la ronda 4
  para con MX000 y dice qué volver a pegar (c2-libro.sql y
  c4-estados.sql), sin tocar nada. Después, las cuatro suites (pasos 8 a
  11), cada una sola: **83, 120, 113 y 161 filas**. Y en seguida, **antes
  de tocar la bandeja, «Casar»** (`select fn_banco_casar_todo();`): el
  primer «Casar» después del pegado rehace las propuestas de todo lo
  pendiente (con mucho pendiente dice `"completo": false` y se corre otra
  vez). Hasta ese «Casar», lo pendiente no enseña sus botones de antes: su
  texto dice que se corra «Casar» (ronda 4d; antes, un botón que ya no
  valía decía MX008 al pulsarlo). **Y después, el control del banco, una
  vez** (`select * from fn_banco_control('hoy') where not ok;`): si sale
  en rojo «cuadre: el otro lado de cada casado», es algo que una versión
  anterior casó y que se contradice (pegar la 4d no des-casa nada solo);
  qué hacer con cada uno, en el paso 1 de «Después de c6» («Lo casado que
  se contradice»). Después, lo fijo del banco (paso 1 de «Después de
  c6»): da de alta tu cuenta personal (`select
  fn_banco_cuenta_personal('<sus 4 últimos>', 'Chase personal');`) y,
  cuando se abra la reserva, su número; la línea de crédito y cada
  préstamo, también por su número. La prueba final de la ronda 4 (3-oct;
  en §6) encontró dos cosas de la bandeja del banco, que arregló la 4b; la
  de la 4b, siete más, que arregló la 4c; la de la 4c, dos caminos que
  todavía juntaban solos dos lados que se contradicen (y unos menores),
  que arregla la 4d, con EL CONTROL detrás por si algo se cuela.
- **Lo que encontró la prueba final de la 4d (4-oct; §6), y qué hacer
  mientras llega su arreglo.** Todo lo de arriba se comprobó tal cual (de
  cero, con el entero y con las dos partes; encima de d80c9de y de
  9849564 con el banco en uso; idempotente; sin rastro), y EL CONTROL ve
  lo que la 4c dejaba casar solo. Pero hay caminos que EL CONTROL todavía
  no mira (importantes), y hasta su arreglo:
  - **La cuota de un préstamo registrada ANTES que el banco** (con el
    statement del prestamista): mientras espera su cargo, **cualquier
    retiro de Chase a 10 días o menos de su fecha** —el pago de la Amex, el
    pase a la reserva, un cheque, una compra, un pase a tu cuenta
    personal— sale en la bandeja con los botones de la cuota como únicos
    —«Es la cuota de … (la diferencia a capital)» y, si es más que la
    cuota, «(… a interés)»—, sin pedir motivo; pulsado,
    ese retiro queda como la cuota, con un motivo escrito solo, y EL
    CONTROL no lo ve. Mientras: registra la cuota con SU cargo (el botón
    «Cuota de …» del cargo del prestamista), no antes; y si ya está
    registrada, ese botón solo en el cargo del prestamista.
  - **Un cheque devuelto registrado desde la pantalla de cobros**
    (`fn_cobro_devolver`), con un movimiento que no es el del rebote o sin
    movimiento: casa solo con un retiro de ese monto (un pase a tu cuenta
    personal, por ejemplo), la factura vuelve a quedar por cobrar y EL
    CONTROL no mira las devoluciones. Mientras: el rebote, desde la
    bandeja del banco con su movimiento («RETURNED ITEM…»,
    `fn_banco_devolver`); y con `select fecha, monto, descripcion,
    casado_regla from movimientos_banco where casado_clase = 'devolucion';`
    mira que cada uno sea de verdad un rebote.
  - **Un ticket de la débito** casa solo con un pase de Chase del mismo
    monto que llegue ANTES que la compra (con Plaid, o con un QFX bajado a
    mitad de mes) aunque el pase nombre la reserva por su número, y EL
    CONTROL no mira los tickets. Con el QFX del mes entero no casa solo,
    pero el único botón de ese pase es «Confirmar cruce con recibo …», sin
    pedir motivo. Mientras: el QFX de Chase del mes entero, y un ticket
    solo con la compra de su comercio («HOME DEPOT …»), nunca con un pase
    («ONLINE TRANSFER …»).
  - Menores: el número de un préstamo de vehículo dado de alta a 2520 con
    el saldo en 2530 (como lo trae QuickBooks) pone cada cuota en rojo en
    EL CONTROL (es el mismo préstamo): dalo de alta a la cuenta que tiene
    el saldo, o escribe su motivo; y un pase confirmado desde la cuenta
    que recibe («Desde 1010») queda con un motivo escrito solo si el otro
    lado llega con fecha anterior (EL CONTROL ya no lo mirará).
- **Una suite a la vez.** Dos suites corriendo a la vez en la misma base se
  cruzan sus candados: el 27-sep, con c4-pruebas y c6-pruebas lanzadas con
  tres minutos de diferencia, salieron en rojo la 92 de c4 y la 49 de c6
  (40P01, «deadlock detected», entre las dos transacciones) y la 33 de c6
  (55P03 en su TRUNCATE), y «omitida» la 89 y parte de la 103 de c4. No es
  un defecto de las pruebas ni del libro: se espera a que el editor termine
  una (o a que su tabla `pruebas.cN_resultado` tenga la corrida nueva) antes
  de lanzar la siguiente, y se repite la que salió así.
- **Las pruebas dejan su resultado en el esquema `pruebas`** (`c2_resultado`,
  `c3_resultado`, `c4_resultado`, `c6_resultado`: la última corrida, con su hora), fuera de
  la API (PostgREST no expone ese esquema; anon, authenticated y
  service_role no pueden usarlo). Es para cuando el SQL Editor deja de
  esperar mientras la corrida sigue en el servidor: enseña **«Error: Failed
  to fetch (api.supabase.com)»** y 0 filas, y no es un error de la prueba.
  Pasó el 26-sep con c4-pruebas en producción, dos veces: 5 min 47 s la
  primera (sin la tabla: el resultado se perdió) y 7 min la segunda (14:40
  UTC, 110/110 leídos de `pruebas.c4_resultado`); el banco tarda 40 s. El
  proyecto está en el plan **Free** (instancia chica, CPU compartida, y ese
  día con el cartel «Exceeding usage limits»): con la contabilidad dentro
  hace falta el plan Pro, y las pruebas largas se corren igual, leyendo la
  tabla al terminar. No es parte del libro; se borra con
  `drop schema pruebas cascade` cuando ya no haga falta.
- **El orden importa**: c2 necesita c1; c3 necesita c1 y c2; c4 necesita
  los tres; c6 (el banco) necesita los cuatro. Las pruebas (8 a 11) van
  siempre después de los cinco: c2, c3 y c4 tienen que seguir en verde con
  c6 pegado (lo están).
- *(Historia: la primera entrega de c6, ya pegada en producción el 27-sep;
  lo que se pega HOY es el punto de arriba, «Esta entrega».)* **c2, c3 y c4
  ya estaban pegados en producción: se volvieron a pegar (pasos 2, 3 y 4)
  antes de c6.** Traían, cada uno, un cambio pequeño para el banco
  («CAMBIOS PARA c6» en su cabecera) y su marca nueva (c2 2026092701, c3
  y c4 2026092601): c2 conoce las funciones del banco en su reparto y en
  sus huellas (su control `permisos` las vigila), `fn_reversar` sobre un
  asiento del banco dice el camino bueno (des-casar) y su sellador ya no
  bendice un `es_dueno()` cambiado cuando resella una fase (c3, c6): el
  candado lo fija solo el pegado de c2; c3 deja soltar el movimiento de
  un cobro solo con la marca de `fn_banco_descasar`; c4 lee en
  `v_asiento_papel` el papel de los asientos del banco (`v_papel_fases`).
  No tocan el libro ni lo que Edgar configuró. Sin volverlos a pegar, c6
  para con MX000 y dice cuál falta; y c2-, c3- y c4-pruebas cuentan sus
  pruebas nuevas (la 81 y la 82, la 119 y la 111).
- **Pega c6 con la pantalla del banco cerrada.** Como c4: el pegado espera
  un candado como mucho medio segundo; si alguien está leyendo el banco,
  para con **55P03** sin pegar nada y sin cortar a nadie
  (`c6-concurrencia.sh`, vuelta 6). Se cierra y se vuelve a pegar.
- *(Historia: la entrega de c4, ya pegada en producción el 26-sep.)* **c2 y
  c3 ya estaban pegados en producción: se volvieron a pegar (pasos 2 y 3)
  antes de c4.** Cambió la forma de sus policies de lectura del dueño
  (`using ((select es_dueno()))`: Postgres pregunta una vez por consulta
  quién es, no una por fila). No tocan el libro ni lo que Edgar configuró;
  con 10.000 asientos el control del Panel baja de 6.4 s a 2.4 s. Y traen
  arreglos de verdad (en la cuarta ronda de c4: el control «permisos» de
  c2 ve la función SECURITY DEFINER ajena que lee el libro con un join de
  coma o un comentario en medio; c3 ya no dice «está dos veces» de una
  factura que la apertura trae con más por cobrar que su monto) y la
  MARCA de su versión (`fn_libro_version`, `fn_puente_version`). Sin
  volverlos a pegar NO basta: c2-pruebas y c3-pruebas salen en rojo, y c4
  lo dice (`c4 · c2 y c3 al día` en `false` al pegarlo, y «protecciones
  de c4» en rojo en cada control, con qué volver a pegar).
- **Pega c4 con el tablero cerrado.** El pegado rehace las vistas y las
  toma un instante enteras; con una pantalla leyendo, Postgres cortaba a
  uno de los dos (40P01, «deadlock detected»). Ahora el pegado espera un
  candado como mucho medio segundo: si el tablero lo tiene, para con
  **55P03** («lock timeout»), no se pega nada y no se corta a nadie; se
  cierra el tablero y se vuelve a pegar (`c4-concurrencia.sh`, vuelta 4).
- **Las pruebas no dejan rastro**: cada ataque se hace dentro de una
  subtransacción que se deshace a sí misma. No escriben asientos, líneas,
  contadores, cobros, aprobaciones, bandeja ni secuencias (usan ids
  negativos); lo único que queda es la tabla temporal `_pruebas` y unas
  funciones `pg_temp.*` de ayuda, que mueren al cerrarse la sesión del
  editor. Tardan unos segundos (en el banco, el 27-sep: c2 5 a 15 s, c3 ≈
  5 s, c4 50 a 80 s, c6 16 a 20 s; con el libro lleno, 10.000 asientos: c3 y c4 cerca de
  dos minutos cada una; c6, con un año de banco encima, unos 30 s:
  `c6-volumen.sh` la corre sola, en menos de 40 s, y otra vez con cuatro
  teléfonos subiendo tickets: ninguna subida espera más de unos 3 s). c6-pruebas pide primero el candado del casado
  (el del banco) y después los de los recibos, en el orden de la app.
  **Córrelas sin nadie usando la app, mejor de noche**:
  mientras una prueba corre tiene tomados el libro (el candado de la
  cadena de c2), los candados de los recibos y a veces la tabla
  `periodos` o `recibos`, y una subida de recibo espera. Los pide en el
  orden de la app (los de los recibos, `periodos` y la cadena), así que
  la subida espera pero no se cruza con ella: antes, una prueba que ya
  había posteado pedía después el candado de su recibo, y con un teléfono
  subiendo a la vez Postgres cortaba a uno de los dos (40P01) y el puente
  dejaba ese recibo en la bandeja (el de la prueba, que salía en rojo, o
  el de verdad, sin asiento hasta «reintentar»). Con 10.000 asientos
  ninguna subtransacción de c4 tiene el libro más de unos 3 s, y ninguna
  de c3 más de unos 5 s; medido con `c4-volumen.sh`, con cuatro teléfonos
  subiendo tickets: ninguna subida cortada ni sin su asiento, y la que más
  esperó, 3,4 s mientras corría c4-pruebas y 6,5 s mientras corría
  c3-pruebas. (Antes de la ronda 3 de c4, c3-pruebas con el libro lleno
  tardaba 5 o 6 minutos, con pruebas de hasta 31 s, y se cortaban
  subidas.) La 38, 55, 56, 57, 58, 64, 77, 79, 80, 82, 89, 101, 103, 109 y
  113 de c4 cambian un instante vistas, tablas o funciones de c4, del libro,
  de c3 o del banco (y se deshacen).
- **Si el editor no acepta un archivo tan grande** (`c3-puentes.sql` pesa
  ≈ 470 KB): se puede pegar en dos partes, desde el principio hasta la línea
  `-- ==== BLOQUE B ====` (sin ella), Run, y desde esa línea hasta el
  final, Run. Lo mismo `c2-libro.sql`. En el banco se prueban así con
  `archivo.sql:A` y `archivo.sql:B`. `c4-estados.sql` (≈ 690 KB; ya
  entró así en producción) y `c6-pruebas.sql` (≈ 650 KB) van enteros:
  cada uno es una transacción, y su primera sentencia (el lock_timeout)
  vale para todo el pegado. **`c6-banco.sql` pesa ≈ 1,3 MB** con la 4d
  (la de producción, 2026092704, ≈ 770 KB, entró entera): si el editor no
  lo deja pegar (o protesta por su tamaño, o se queda colgado al
  pegarlo), van sus **tres partes** (desde el 14-dic, C-F21; antes, dos),
  `c6-banco-parte1.sql` (≈ 390 KB), `c6-banco-parte2.sql` (≈ 440 KB) y
  `c6-banco-parte3.sql` (≈ 440 KB), en ese orden y cada una con su Run
  (paso 5). Probar primero el entero no cuesta nada: si el editor lo
  rechaza, no se pegó nada. Las partes no se cortan a mano: las genera
  `python3 pruebas/conta/partir-c6.py` desde el archivo entero (que sigue
  siendo la fuente, con su historia; `--comprobar` dice si las partes son
  las de hoy, y si sobra o falta alguna), entre dos sentencias, donde
  empieza una función o una sección y nunca entre una función y su
  `revoke`; cada una es su transacción con su lock_timeout; cada parte
  deja dicho en la base cuál se pegó, y la siguiente comprueba que la
  anterior de su misma marca ya está (si no, MX000 sin tocar nada); la
  última termina con el resumen de siempre; y todas juntas dejan la base
  igual que el entero (`c6-partes.sh` lo comprueba con la foto del
  catálogo).
- **Re-correr la suite en producción** (después de cualquier cambio, o
  cuando se quiera comprobar): pegar otra vez `c2-pruebas.sql`,
  `c3-pruebas.sql`, `c4-pruebas.sql` y `c6-pruebas.sql` (pasos 8 a 11),
  cada una en su pestaña. Y para ver el estado del libro sin tocar nada:
  `select * from fn_verificar_cadena();`,
  `select * from fn_puentes_verificar();`,
  `select * from fn_estados_control('2026-10');` (cualquier período, o
  `'hoy'`: el corte del Panel), `select * from fn_banco_control('hoy');`
  y, la revisión entera del banco (relee los archivos y recalcula las
  conciliaciones confirmadas), `select * from fn_banco_verificar();`.

### Después de c4: la apertura y lo que se ve

La apertura se hace **una vez**, cuando llegue la balanza de QuickBooks al
30-sep (f04), después de correr `c4-pruebas.sql`. Los pasos, con sus
ejemplos, están en la cabecera de `c4-estados.sql` («LA APERTURA, PASO A
PASO»); en corto:

1. `select fn_apertura_balanza_cargar('docs/apertura/balanza-2026-09-30.csv', '[…]');`
   — dice si cuadra y qué nombres de QuickBooks no tienen mapeo. La lista
   lleva también **su control, del Balance Sheet al 30-sep: la fila «Net
   Income»** (la utilidad de enero a septiembre), **la fila «TOTAL
   ASSETS» y la fila «Total Liabilities»** (y, si se quiere, «Total
   Equity» y «TOTAL LIABILITIES AND EQUITY»); se apartan (no se suman) y
   `fn_apertura` no postea si el mapeo no da lo mismo (un mapeo al lado
   equivocado —de resultados al balance, o una deuda a capital— para con
   MX001 y la fila que lo explica; sin «Total Liabilities», MX001 pide
   que se añada). En esas filas la cifra va como la enseña el Balance
   Sheet, en `saldo` (su única columna): Net Income en positivo es
   utilidad; los totales, en positivo. (O en `debe` / `haber`: la
   utilidad, el pasivo y el capital en `haber`; el activo en `debe`.) La
   retención por cobrar va por factura (como la cuenta por cobrar) y la
   retención por pagar (2020) con su proveedor.
2. `select fn_apertura_mapeo_qb('<nombre en QuickBooks>', '<cuenta>');` por
   cada nombre, y `fn_apertura_mapeo_trabajo('<Cliente:Obra>', '<obra>')`
   por cada Customer:Job.
3. `select * from fn_apertura_revisar('docs/apertura/…');` — el asiento que
   se va a postear, renglón por renglón, y cada fila de QuickBooks con la
   cuenta del plan a la que va y su tipo (activo, costo…); para en el
   primer problema.
4. `select fn_apertura('2026-09-30', 'docs/apertura/…');` — lo postea. Otra
   vez con la misma balanza y el mismo mapeo no hace nada; con otra, o con
   un mapeo corregido, dice qué cambia y no toca nada (con un motivo, la
   sustituye). Las cuentas por cobrar van por factura (`factura_num`: su
   número de QuickBooks); las por pagar, por proveedor, con la fecha de
   cada factura si se tiene (`fecha_documento`, `vence`). La fila TOTAL del
   reporte se aparta sola.
5. `select * from v_comparacion where periodo = '2026-09-APERTURA';` —
   **todas las filas con `ok = true`** (la retención partida a 1120 ya
   viene explicada), y `select * from fn_estados_control('2026-09-APERTURA');`
   **todo en `true`** (también «apertura en el libro»). Al volver a pegar
   c4, `c4 · apertura` sale en `true` («asiento 2026-0000NN con
   docs/apertura/…»). Mientras la apertura siga abierta, se puede deshacer
   con `fn_reversar` y volver a postear (mientras tanto, «apertura en el
   libro» sale en rojo en todo período: la pantalla no pinta); cerrada, lo
   que falte va con un ajuste a la apertura (c2).

Lo que se puede mirar desde el SQL Editor (lo mismo que pintará conta.js,
f05; cada fila trae en `bajar` de dónde sale cada cifra):

```sql
select * from v_balanza          where periodo = '2026-10';  -- la balanza (el total en cero)
select * from v_balance_general  where periodo = 'hoy';      -- activo = pasivo + capital
select * from v_resultados       where periodo = '2026-10';  -- el mes, el anterior y el año
select * from v_flujo_caja       where periodo = '2026-10';  -- directo e indirecto
select * from v_cxc_antiguedad   where periodo = 'hoy';      -- lo que se cobra, por antigüedad
select * from v_obras_dinero     where periodo = 'hoy';      -- el dinero de cada obra
select * from fn_estados_control('hoy');                      -- el control del Panel (todo en true)
select * from v_libro where asiento_id = '<id>';             -- las líneas de un asiento
select * from v_asiento_papel where asiento_id = '<id>';     -- y su papel (la foto, la factura…)
-- La comparación contra QuickBooks es la de la última balanza cargada del
-- período; una anterior (la de una quincena), pidiéndola por su documento:
set c4.comparar_documento = 'docs/qb/balanza-2026-12-15.csv';
select * from v_comparacion where periodo = '2026-12';      -- esa versión, a su fecha (al)
reset c4.comparar_documento;                                 -- otra vez la última
-- Cargar la balanza de QuickBooks de un mes (vale la más reciente de su
-- tipo; si desplaza a otra, lo avisa), el complemento por obra (el «Profit
-- and Loss by Customer», tipo 'por_obra': no desplaza a la balanza), y
-- retirar una carga equivocada con su motivo (queda el rastro y vuelve a
-- valer la anterior de su tipo):
select fn_comparacion_qb_cargar('2026-10', 'docs/qb/balanza-2026-10.csv', '[…]');
select fn_comparacion_qb_cargar('2026-10', 'docs/qb/pl-por-obra-2026-10.csv', '[…]', false, null, 'por_obra');
select fn_comparacion_qb_retirar('2026-10', 'docs/qb/pl-por-obra-2026-10.csv', 'Es el P&L por obra, no la balanza');
```

### La apertura del 30-sep (9-oct): lo que se pega, en orden

La balanza real al 30-sep llegó el 7-oct (Cowork, desde QuickBooks) y se
revisó contra sus propios reportes (A/R y A/P Aging, las conciliaciones de
Chase y de las Amex, los préstamos, los activos fijos): QuickBooks traía
once errores que había que arreglar ANTES de abrir (una cuenta por cobrar
sin cliente ni factura, cobros de 2025 contados otra vez como ingreso de
2026, un anticipo facturado dos veces, un cargo del banco duplicado, dos
préstamos con todo el pago a capital —el interés del año sin partir—, una
factura incobrable, dos personales y un «préstamo del accionista» que no lo
era). Los arreglos los hizo Edgar en QuickBooks con Cowork (8 y 9-oct) y
cada bloque trae sus cifras de control; los reportes de después quedan en
su Drive (`QuickBooks-apertura-2026-09-30/arreglos-N`), no en este repo
(es público: ninguna cifra ni nombre de cliente entra aquí). Con esos
reportes, un programa privado genera los bloques de abajo (el mapeo, la
balanza con su cédula y su control) y la apertura entera se probó en el
banco, en 16 y en 17.6, con las dos variantes que quedaban abiertas: entra,
la comparación con QuickBooks sale toda en `ok`, los controles de c2, c3,
c4 y c6 en `true`, y volver a pegar cualquier bloque no duplica nada.

**Pegada en producción el 16-oct** (los bloques 2 a 5 con la balanza de
arreglos-5, del 15-oct, y las dos líneas que esperaban en la bandeja de los
puentes): lo que salió, en `pruebas/conta/resultados/2026-10-15-produccion/`.

Opcional (el bloque 2 solo guarda la ruta, no lee el archivo): el CSV y el PDF
de la balanza al 30-sep, subidos a Storage (almacén `fotos`, carpeta
`docs/apertura/`; el documento de la apertura es
`docs/apertura/balanza-2026-09-30.csv`, el nombre que llevan los bloques).

| Paso | Qué se pega | Qué debe verse |
|---|---|---|
| 1 | `docs/conta/c1-plan-de-cuentas.sql` **del 9-oct** (90 cuentas: 2540 y 2550, los préstamos de negocio, para el préstamo a plazo que no es de vehículo), y después **c4 (paso 4) y c6 (paso 5) de esta entrega**, en ese orden (c2 y c3 no cambian) | c1: **90 filas**; `fn_verificar_cadena()` sigue en `true` (`"cuentas": 90`). Entre c1 y c4, `fn_estados_control('hoy')` dice en rojo «cuadre: mapeo completo … sin fila en estados_mapeo: 2540, 2550»: es lo esperado, y el c4 del 9-oct las siembra al pegarse (la 2540 en pasivo circulante): su fila `c4 · mapeo` sale «sin fila: ninguna». c4 y c6: sus filas de siempre (§0). |
| 2 | **Bloque 1 · el mapeo** (`apertura-1-mapeo.sql`): `fn_estados_mapeo_derivar()` (por si alguna cuenta quedó sin fila), el renglón de la 2540 (`fn_estados_mapeo('2540', '{"seccion": "pasivo_circulante", "linea": "prestamos_corto"}')`: lo mismo que el c4 del 9-oct propone, por si la fila se había guardado antes con el c4 anterior, que la ponía a largo plazo), el proveedor de la única cuenta por pagar si no está, y un `fn_apertura_mapeo_qb` por cada nombre de QuickBooks (65) | `{"anadidas": []}` (el c4 del 9-oct ya sembró la 2540 y la 2550; `[2540, 2550]` solo si c4 no se volvió a pegar), la fila de la 2540 con `"seccion": "pasivo_circulante"`, y 65 filas de mapeo. Pegarlo dos veces no hace daño. `fn_estados_control('hoy')`: «cuadre: mapeo completo» en `true`. |
| 3 | **Bloque 2 · la balanza** (`apertura-2-balanza.sql`): `fn_apertura_balanza_cargar` con TODAS las filas de la balanza (las cuentas por cobrar factura por factura, con su número de QuickBooks y su obra; las por pagar por proveedor, con la fecha de su factura), el control del Balance Sheet (Net Income, TOTAL ASSETS, Total Liabilities, Total Equity, TOTAL LIABILITIES AND EQUITY) y la fila TOTAL | Un solo valor: `"cuadra": true`, `"sin_mapeo": []`, `"trabajos_sin_mapeo": []`, `"fila_total": {… "coincide": true}` y `"control"` con las cinco cifras del Balance Sheet. Si para con **MX008** «la factura #… no está en la app»: esa factura tiene que existir en `facturas` con ese número y su obra. Si una cuenta sale en `sin_mapeo`: QuickBooks trae una cuenta nueva; su línea va al bloque 1. Ya posteada (bloque 4), volver a pegar este bloque para con **MX003** («sus filas son el papel de ese asiento») y no toca nada. |
| 4 | **Bloque 3 · mirarla** (`apertura-3-revisar.sql`): `fn_apertura_revisar` | Una tabla: cada fila de la balanza con su cuenta del plan y su tipo (`que = balanza`), las cinco de control (`control`) y las **16 líneas** del asiento que saldría (`asiento`); **ninguna `problema`**. Las cuentas de resultados de enero a septiembre van en una sola línea a 3900. |
| 5 | **Bloque 4 · postearla** (`apertura-4-postear.sql`): `fn_apertura('2026-09-30', …)`, `v_comparacion`, `fn_estados_control('2026-09-APERTURA')`, `fn_verificar_cadena()` | `"accion": "posteada"`, `"lineas": 16`, `"asiento"`: el siguiente número del libro (`2026-000001` en un libro vacío; en producción salió `2026-000005`, porque cuatro papeles de octubre ya habían entrado por los puentes), y en `puentes` la factura abierta de septiembre «ya está en la apertura» (`no_aplica`, `en_apertura`: c3 no la vuelve a postear). `v_comparacion`: **14 filas, todas `ok = true`**. `fn_estados_control`: **40 filas en `true`** (también «apertura en el libro»). La cadena: 10 en `true`. Pegarlo otra vez: `"accion": "sin_cambios"`. |
| 6 | **Bloque 5 · los préstamos** (`apertura-5-prestamos.sql`): `fn_prestamo_guardar` ×2 con el saldo del prestamista al 30-sep (el del camión en 2520/2530, mensual; el de negocio en 2540/2550, `"frecuencia": "semanal"`), con guardas | `v_prestamos`: 2 filas (`cuotas_al_anio` 12 y 52; la porción corriente del semanal es su saldo entero); `fn_banco_control('hoy', array['cuadre: préstamos'])` en `true` («2 préstamo(s): se deben …, lo mismo que dice el libro»). Pegarlo dos veces no duplica. |

Después: `c4 · apertura` sale en `true` al volver a pegar c4 (no hace falta
pegarlo por eso); con la apertura en el libro, `c4-pruebas.sql` salta las
que postean una apertura de prueba (la lista del paso 10 de §0) y c2 la 61:
no es un fallo. Lo que sigue es el banco (abajo, «Después de c6»): la
conciliación de apertura de Chase con su estado de cuenta de septiembre
(al 30-sep solo hay un cargo en tránsito), las dos Amex al corte de su
statement, y los estados de cuenta de octubre.

### La ronda 5 de c6 (9-oct): los préstamos de cuota semanal

El préstamo de negocio de la apertura se paga **cada semana**, y todo
préstamo de c6 era mensual: la fórmula partía el interés por mes (tasa /
12: 162.50 de interés en una cuota semanal de 300.00 sobre 5,000.00 al 39 %,
cuando el prestamista cobra 37.50), `v_prestamos` daba por porción corriente el capital de las
próximas 12 cuotas (una parte de un préstamo que vence entero dentro del
año) y la regla de «a menos de 25 días de la cuota anterior» pedía el
statement en cada cuota (una semana son 7 días). Ahora cada préstamo dice
cuántas cuotas tiene el año (`prestamos.cuotas_al_anio`: 12 mensual, 52
semanal, 26 cada dos semanas, 24 quincenal —dos al mes—, 6, 4, 2, 1; en
`fn_prestamo_guardar`, `"frecuencia": "semanal"` en palabras —mensual,
semanal, cada dos semanas, quincenal, bimestral, trimestral, semestral,
anual, como se escriban— o `cuotas_al_anio` en número; las de antes y lo que
no lo diga, 12) y los tres sitios lo usan: la fórmula
parte el interés por período (y da lo del portal del prestamista al
centavo), la porción corriente es el capital de las próximas
`cuotas_al_anio` cuotas (un año) y los días se miden con el período (25 ×
12 / `cuotas_al_anio`: 5 en una semanal), con su texto («otra semana de
interés»). La cuota registrada con el statement que espera su cargo, si
hay varias por el mismo monto, se casa con la más cercana en fecha.
Cambiar la frecuencia de un préstamo con cuotas sí se puede (no mueve su
saldo). Una columna nueva al final de `prestamos` y de `v_prestamos`
(`cuotas_al_anio`); las mismas 14 tablas, 8 vistas y 21 funciones de la
app. Prueba: la **162** de c6-pruebas. c4 2026100901 propone la 2540 en
pasivo circulante (c6 sigue pidiendo c4 2026100201 al menos).

**Lo que encontró la verificación (9-oct, tarde) y se corrigió en la misma
entrega** (la cabecera de `c6-banco.sql`, «LO QUE ENCONTRÓ LA VERIFICACIÓN
DE LA RONDA 5», lo cuenta entero; prueba **163**):
- Varias cuotas semanales registradas antes que el banco (con el statement,
  por el mismo monto, a 7 días): ningún cargo casaba solo (la ventana de
  cada uno abarcaba dos cuotas) y la bandeja salía R1 «elige cuál» con la
  más vieja primero. Ahora cada movimiento mira solo su cuota más cercana
  en fecha (y cada cuota su cargo más cercano), casa solo con la de su
  fecha, y lo que casaría solo con cuotas va a R8 «la cuota ya registrada».
- La cuota registrada antes y casada después con su cargo se quedaba «sin
  cargo» (`movimiento_id` nulo): ahora lo toma al casarla y lo suelta al
  des-casarla.
- El recargo (o redondeo) del banco sobre una cuota registrada antes con
  otra registrada después no entraba («las cuotas van en orden») y la
  posterior no se podía anular por ningún camino: a interés entra (el
  capital no cambia), a capital pide anular antes la posterior con
  **`fn_prestamo_cuota_anular(cuota, motivo)`** (nueva, SQL Editor: de la
  última hacia atrás, solo sin su cargo; su asiento se reversa con rastro),
  y la bandeja no ofrece «a capital» cuando hay una posterior.
- La partición propuesta de las cuotas siguientes se quedaba con el saldo
  viejo hasta el siguiente «Casar»: registrar o anular una cuota rehace las
  propuestas pendientes de ese préstamo.
- Un pago que no cubre el interés del período (una tasa o una cuota mal
  tecleadas) entraba entero a interés, callado: pide el statement.
- Un extra chico (menos del 10 % de la cuota) se ofrece primero como un
  recargo (a interés, un gasto; con su motivo), no como un abono a capital
  sin motivo.
- «quincenal» es dos al mes (24) y «cada dos semanas» 26, con sus textos;
  la frecuencia se lee como se escriba («cada 2 semanas», «cada  mes»).
- c4: el `alter role … jit = off` del pegado no se repite si ya está apagado
  (dos pegados a la vez en el mismo cluster chocaban) y, si no puede, avisa
  y sigue; la fila `c4 · mapeo` dice qué fila guardada difiere de lo que c4
  propone. `c6-partes.sh` dice la causa cuando una base no entra. La 162
  mide la diferencia libro − préstamos (no «el cuadre igual que antes»), la
  130 sale «omitida» con préstamos de antes del corte registrados, y las
  cifras del préstamo real de Edgar salieron del repo (es público): las
  pruebas y los textos usan un préstamo inventado.
- Lo que no cambió: el orden de las filas de `fn_banco_control` (por
  bloques, no por «orden»; conta.js ordena), y c6-volumen: la suite con un
  año de banco tardó 45,8 s contra su tope de 40 s, lo mismo (46,5 s) con el
  c6 de producción ese día: la máquina del banco iba 1,3 veces más lenta
  que el 3-oct en todo (c4-pruebas en uso 52,5 s frente a 37,8 s).

**Y lo que encontró la segunda verificación** (cuatro agentes sobre las
correcciones, la misma tarde), corregido también:
- Un empate en «la cuota más cercana» (dos cargos del mismo día por el
  mismo monto —el del prestamista y uno ajeno— con una cuota registrada) lo
  decidía el uuid: uno casaba solo y el otro recibía botones que
  registraban otra cuota. Ahora la cercanía es un coste (un día de retraso
  del banco cuesta 1; uno de adelanto, 3), un empate no casa solo, una cuota
  registrada casa sola solo con el cargo de **su prestamista** (el
  descriptor del préstamo) y a un período o más de la cuota (5 días en una
  semanal) tampoco: se propone.
- La bandeja de «otro monto» (±10 días) ofrecía también la cuota de la
  semana vecina; ahora, de cada préstamo, solo la más cercana. La
  sustitución «a interés» con una cuota posterior pedía el mismo día del
  statement; ahora a 10 días o menos (el banco cobra uno o dos días
  después). La guarda «la cuota ya está registrada» de `fn_prestamo_cuota`
  cedía con cualquier motivo (el botón del recargo lo pide): ahora solo si
  el motivo dice «otra cuota». La guarda de `prestamo_cuotas` deja cambiar
  `movimiento_id` solo de nulo al cargo que acaba de casar su línea, o al
  revés con la línea suelta. Rehacer las propuestas al registrar una cuota
  tiene tope: 12 y 1,5 s (es un botón de la bandeja, bajo los 8 s de la
  API). Textos de la bandeja afinados.
- `c6-volumen.sh`: el tope de 40 s de la suite con un año de banco avisa
  hasta 60 s en vez de fallar. Y en §0 (paso 10) queda dicho que c4-pruebas
  enseña WARNING de sus propios escenarios.

**Verificación (9-oct).** Dos rondas de agentes sobre el banco de pruebas
(Postgres 16.13 en 5432 y 17.6 en 5433): seis sobre la ronda 5 tal cual
(por la mañana) y cuatro sobre las correcciones (por la tarde); lo que
encontró la segunda se corrigió y se volvió a correr a mano (abajo). De
cero (03-storage, c1..c6 y las cuatro suites): c2 83/83, c3 120/120, c4
113/113 (en 16, 112 y la 109 «omitida»: MAINTAIN), c6 **163/163**, en los
dos (c6-pruebas 26–31 s; c4-pruebas 50–56 s); los pegados con sus filas de
siempre; c1, c4 y c6 pegados dos veces más (c4 con su NOTICE de «drop
cascades»; el do-block del JIT no se repite ni avisa) y las suites otra
vez; las partes = el entero (`c6-partes.sh` en 16 y 17.6, 1.236 objetos
iguales; la parte 2 sola para con MX000 y no toca nada); `fn_verificar_cadena`
10/10, `fn_estados_control('hoy')` 15 filas y `fn_banco_control('hoy')` 18
filas en `true` salvo la apertura. Actualización desde producción (809d07c)
con el banco en uso (un préstamo mensual con su saldo a mano, un QFX con
dos cargos casados y un depósito, la cuota de octubre por la fórmula, un
cargo clasificado): c1 → c4 → c6 entero y c1 → c4 → parte 1 → parte 2, en
16 y en 17.6: cada pegado en menos de 1 s, la cadena 10/10, los controles
en verde salvo la apertura, la propuesta de la cuota de noviembre rehecha
con el saldo que queda (lo que corrige esta ronda), las cuatro suites en
verde con el banco en uso, `cuotas_al_anio` = 12 en el préstamo viejo, las
21 funciones de la app y el reparto de c2 iguales. `c6-en-uso.sh` (16 y
17.6), `c6-concurrencia.sh` y `c4-concurrencia.sh` (16 y 17.6) con rc 0.
`c6-volumen.sh` en 17.6 (2.500 movimientos): todo en ok salvo el tope de
40 s de la suite con un año de banco (54,1 s; con el c6 de producción ese
mismo día, 52,1 s; por la mañana 45,8 y 46,5 s: la máquina, de 1,3 a 1,5
veces más lenta que el 3-oct en todo), que desde hoy avisa hasta 60 s en
vez de fallar. Y el ataque a las correcciones: los escenarios de la mañana
con cifras inventadas y los de la lectura del diff (empates, el cargo que
llega tarde, dos préstamos del mismo banco, la cuota dentro de una
conciliación confirmada, el mes cerrado, 15 pendientes, el pago que no
cubre el interés, el extra chico y el grande, la frecuencia, el c4 del
mapeo): lo que encontraron está en la lista de arriba, y después de
corregirlo c6-pruebas volvió a salir 163/163 en 16 y en 17.6, y los
escenarios de la lectura del diff se corrieron otra vez con el resultado
esperado.

### Después de c7: la conexión automática con Plaid (17-oct)

Construida y probada el 17-oct (c7, la función de borde `plaid`, la tarjeta
en la pantalla del banco; `docs/conta/fases/f06-banco.md`, «La conexión
automática con Plaid»). **La v2 del mismo día**: la v1 dejaba ocho
`fn_plaid_*` SECURITY DEFINER ejecutables por `service_role` (y dos por el
dueño), y c2 («permisos») y c6 («protecciones del banco») las tomaron por
ajenas al pegarla en producción: los dos controles en rojo (la pantalla del
banco no habría pintado). En la v2 la función de borde entra a la base
**como `postgres`** (`SUPABASE_DB_URL`, que Supabase le da sola), ninguna
función de c7 está en la API (ni para `service_role`) y ninguna es SECURITY
DEFINER; la pantalla pide todo por la función (`fijar_cuenta` incluida) y
solo lee `v_plaid_conexiones`. Pegar la v2 encima de la v1 le quita a la API
lo que la v1 le había dado. **Nada de esto se hace hasta que Edgar diga que
sí**, y en este orden:

1. **La base.** SQL Editor → pegar `docs/conta/c7-plaid.sql` entero → Run
   (paso 12 de la tabla). De las 4 filas, **copiar el valor** de
   `plaid_rutina_secreto`: va en el paso 3. No se pega en el chat.
2. **Las pruebas.** Pegar `docs/conta/c7-pruebas.sql` (paso 13): 21 filas en
   `true` (la 15, «omitida»).
3. **Los secretos de la función.** Edge Functions → Secrets → Add:
   `PLAID_RUTINA_SECRETO` (el valor del paso 1) y `PLAID_REDIRECT_URI`
   (`https://edgararboleya-rgb.github.io/max-power-panel/`). `PLAID_CLIENT_ID`,
   `PLAID_SECRET` y `PLAID_ENV` (= `sandbox`) ya están desde el 17-oct.
4. **La función.** Edge Functions → Deploy a new function → nombre `plaid`,
   «Verify JWT» apagado (como `notificar`) → pegar
   el CONTENIDO de `supabase/functions/plaid/index.ts` entero (no el nombre
   del archivo) → Deploy. Comprobación: `…/functions/v1/plaid?paso=salud`
   debe decir `"ok":true`, `"llaves":true`, `"rutina":true`, `"redirect":true`,
   `"base":true` (la conexión directa a la base, `SUPABASE_DB_URL`) y
   `"sesion":true`.
5. **En Plaid.** dashboard.plaid.com → Developers → API → Allowed redirect
   URIs → `https://edgararboleya-rgb.github.io/max-power-panel/` (Chase entra
   por OAuth y vuelve ahí).
6. **La pantalla** tiene que estar publicada («publica»): Contabilidad →
   Bancos y tarjetas → tarjeta «Conexión automática con el banco (Plaid)» →
   «Conectar un banco». Con `PLAID_ENV=sandbox` los bancos son de mentira
   (usuario `user_good`, clave `pass_good`) y lo que traen es inventado:
   **la prueba del Sandbox se hace en el banco de pruebas local**
   (`plaid-e2e.mjs`), no en producción; si se hiciera en producción, ese
   banco se desconecta después y lo importado se ignora.
7. **Producción de Plaid** (cuando llegue el correo de aprobación): Edge
   Functions → Secrets → `PLAID_SECRET` = el secreto de *production* del
   panel de Plaid y `PLAID_ENV` = `production`. Nada más cambia. Entonces
   «Conectar un banco» → Chase, y después las dos Amex. Antes de eso, la
   entrada del dueño a la app con MFA (TOTP): es lo que se declaró en el
   cuestionario de seguridad de Plaid. **Hecho el 24-oct**: `s1-mfa.sql`
   (pasos 14 y 15) y la tarjeta «El código del teléfono» en Bancos y
   tarjetas; «Conectar un banco» solo se enciende con el código activo.

Cómo trabaja, en dos líneas: cada mañana (11:00 UTC) pg_cron llama a
`fn_plaid_programado()`, que manda un POST a la función con el secreto;
la función pide a Plaid lo nuevo desde el cursor de cada conexión y lo entrega
a `fn_plaid_recibir` (entrando a la base como `postgres`, igual que pg_cron),
que lo mete al libro **en nombre del dueño** por el mismo camino que un
archivo QFX (`fn_banco_importar_filas`, origen `plaid`, y después «Casar»). Todo o nada: si algo no entra, el cursor no avanza y al día
siguiente se pide lo mismo. Con una cuenta del banco sin fijar (a qué cuenta
del plan va) **no se pide nada a Plaid** (SIN_FIJAR): lo que el cursor
consumiera de esa cuenta no volvería. El access token vive en Vault
(`plaid_item_<item_id>`), nunca en una tabla ni en el teléfono; la pantalla
solo guarda en el navegador, mientras el banco redirige, el link token de la
ventana de Plaid.

### Después de c6: el banco, mes por mes

Mientras no esté la pantalla del banco en la app, todo se hace desde el SQL
Editor con las mismas funciones que llamará conta.js (el editor cuenta como
Edgar). Los detalles y los ejemplos, en la cabecera de `c6-banco.sql`; en
corto:

1. **Lo fijo, una vez.** Las tarjetas ya están en c3 (`fn_tarjeta_alta`).
   El nombre de verdad de Edgar en el descriptor de su Zelle
   (`select fn_banco_descriptor('zelle_edgar', '<patrón>');`), cada
   préstamo (`fn_prestamo_guardar`, con su statement al 30-sep) y cada
   seguro o fianza pagados por adelantado (`fn_prepagado_guardar`; la
   póliza que ya venía de QuickBooks dice su `saldo_corte`: lo que tenía
   en 1410 al 30-sep, el número de la balanza, no un cálculo).
   Una cuota registrada antes que el banco (con el statement) que no debió
   entrar se anula desde el SQL Editor con
   `select fn_prestamo_cuota_anular('<cuota>', '<por qué>');` (de la última
   hacia atrás; la que ya tiene su cargo, des-casándolo: `fn_banco_descasar`).
   El `saldo_inicial` de un préstamo es el del statement del prestamista,
   no el de QuickBooks (que parte las cuotas con su propia tabla). Si la
   apertura trae otra cosa en las cuentas de los préstamos (2520/2530),
   `fn_prestamo_guardar` lo dice en su `aviso` y el cuadre de préstamos
   (`select * from fn_banco_control('hoy', array['cuadre: préstamos']);`)
   nombra la diferencia («la apertura (QuickBooks) trae … y los
   statements … suman …»): con todos los préstamos ya registrados, se
   corrige la apertura —abierta, la balanza corregida y `fn_apertura` con
   su motivo; cerrada, un ajuste a la apertura (`fn_postear` con `tipo`
   `ajuste_cpa`, `afecta_periodo` `2026-09-APERTURA` y su motivo, contra
   3900)—. Sin la apertura posteada todavía, el cuadre sale en rojo y lo
   dice: los préstamos de antes del corte entran con ella.
   **Tu cuenta personal** (la de Chase u otra a la que pasas dinero de la
   empresa, o desde la que le metes), una vez, desde el SQL Editor:
   `select fn_banco_cuenta_personal('<sus 4 últimos>', 'Chase personal de Edgar');`
   (los 4 últimos como los nombra el banco: «ONLINE TRANSFER TO CHK
   ...7781» es `'7781'`; se da de baja con
   `select fn_banco_cuenta_personal('7781', null, false, '<por qué>');`).
   Con ella dada de alta, el dinero a o desde ella se propone como lo que
   es —una distribución (3200), un préstamo al accionista (1130) o lo que
   la empresa te devuelve (2900); al revés, un préstamo tuyo (2900), una
   aportación (3100)— y sus botones entran sin motivo. Sin darla de alta,
   la bandeja no la supone tuya: sale «cuenta_desconocida» y cada botón
   pide su motivo escrito, también «Es la transferencia con …» cuando otra
   cuenta propia tiene un movimiento por lo mismo; y R3 no la junta sola
   con nada (ronda 4c). Darla de alta, o de baja, rehace en ese momento la
   propuesta de lo pendiente que la nombra. (Tu tarjeta personal dada de
   alta en 2900 para tus tickets ya cuenta como personal.) Un número de la
   empresa no se da de alta como personal (MX004).
   **La reserva (1030), cuando se abra**, y cualquier cuenta nueva de la
   empresa antes de su primer estado de cuenta: se da de alta su número
   una vez, desde el SQL Editor, antes de subir el estado de cuenta de
   Chase que traiga el primer pase a ella:
   `select fn_banco_importar_filas('{"origen": "mano", "cuenta": "1030", "ultimos4": "<sus 4 últimos>", "confirmo_cuenta": true, "nombre": "1030: su número", "filas": []}');`
   (no pone nada en rojo). Si ya había pendiente algo que nombra ese número
   (un estado de cuenta subido antes), el lote vacío rehace en ese momento
   su propuesta y lo dice («Rehecha la propuesta de N movimiento(s)
   pendiente(s) de otras cuentas que nombran ····…»; ronda 4d: antes había
   que correr «Casar» después, y hasta entonces un botón viejo decía MX008
   al pulsarlo). Con el número dado de alta, el pase sale «A 1030», sin motivo, y casa solo con
   su otro lado cuando se suba el de la reserva. Sin darlo de alta, la
   bandeja no lo supone tuyo ni de la empresa: «cuenta_desconocida», todo
   con su motivo, y el texto dice cómo darlo de alta (la reserva, o una
   tarjeta nueva con `fn_tarjeta_alta`). (Hasta la ronda 4b, ese número se tomaba por tu
   cuenta personal y el primer botón del pase era «Para Edgar (su cuenta
   ····…): distribución · 3200», sin motivo.) Si un pase se tomó por otra
   cosa antes de llegar la reserva, al llegar su estado de cuenta la
   bandeja lo dice («otro_lado_clasificado»): se des-casa aquel, con su
   motivo, y los dos casan solos.
   **La línea de crédito (2510) y cada préstamo (2520, 2530)** (ronda
   4c): su número se da de alta igual, con el lote vacío a su cuenta
   (`"cuenta": "2510"`, sus 4 últimos como los nombra Chase). No traen
   estado de cuenta (no salen en `v_banco_saldos` ni se concilian), pero
   con el número dado de alta el pase de Chase a o desde ella sale
   «deuda_propia» —un pago a la línea, o su desembolso—, sin motivo (sus
   intereses o un cargo, aparte, a su gasto), y la cuota de un préstamo
   registrado sale como siempre. Un desembolso por lo mismo que una
   factura tiene abierto pide su motivo (la regla de un depósito que
   explica una factura), y su texto lo dice («con su motivo»). Un
   desembolso va entero a su deuda (los intereses van en lo que se le
   paga): a un gasto, solo con su motivo (ronda 4d). Sin darlo de alta,
   «cuenta_desconocida», todo con su motivo. Un número que ya es de otra
   cuenta, de una tarjeta o de tu cuenta personal no se da de alta otra
   vez (MX004). Como con la reserva, darlo de alta rehace en ese momento
   la propuesta de lo pendiente que lo nombra. (Prueba final de la 4d,
   4-oct: el número de un préstamo de vehículo, dalo de alta a la cuenta
   que **tiene su saldo** —si la apertura de QuickBooks lo trae todo en
   2530, a 2530—: dado de alta a 2520 con el saldo en 2530, cada cuota
   —el botón «Cuota de …», sin motivo— sale en rojo en EL CONTROL («el
   banco dice …, que es 2520, y el libro dice … 2530», aunque es el mismo
   préstamo) y su conciliación no se confirma hasta escribir su motivo.)
   **Lo casado que se contradice (EL CONTROL, ronda 4d): una vez después
   del primer «Casar», y cada vez que el control lo diga.** El control del
   banco mira cada movimiento casado: si lo que dice el banco del otro
   lado (tu cuenta personal, una cuenta de la empresa por su número, un
   número que no se conoce, alguien sin número, la tarjeta de otro emisor,
   un cheque) y lo que dice su asiento (una transferencia con otra cuenta
   propia, una deuda, tu patrimonio, el cobro de una factura, una partida
   de la apertura, un gasto) se contradicen, y no tiene su motivo escrito,
   sale en rojo:

   ```sql
   select * from fn_banco_control('hoy', array['cuadre: el otro lado de cada casado']);
   ```

   (también con todo, `fn_banco_control('hoy')`, y en la revisión entera,
   `fn_banco_verificar()`: «el otro lado de cada casado»). Su detalle dice
   cuántos y cuáles: la cuenta, la fecha, el monto, la descripción, el
   `movimiento` y su `casado`, qué dice el banco y qué dice el libro. Lo
   que una versión anterior casó así sale también (pegar la 4d no des-casa
   nada solo: lo decides tú). Con cada uno:
   - **si de verdad no era ese dinero, des-cásalo** con su motivo
     (`select fn_banco_descasar('<movimiento>', '<por qué>');`) y corre
     «Casar»: la bandeja lo propone como lo que es (tu distribución, tu
     aportación, el pago de tu tarjeta, el pase de verdad). De un pase o un
     pago que R3 juntó salen las dos mitades: **des-casa primero el
     retiro** (el lado que sale, el que puso el asiento), que suelta las
     dos; si des-casas antes el depósito, se suelta solo él, y el retiro
     queda «en_transito» con su asiento: des-cásalo también (la bandeja
     del depósito lo propone, «Des-casar el retiro …», con su motivo). Si
     era el cobro de una factura que la app registró con ese depósito (su
     `clase` dice `cobro`) y no lo es, des-casarlo suelta el depósito pero
     el cobro sigue vigente, con su asiento: anúlalo con su motivo
     (`select fn_cobro_anular('<cobro>', '<por qué>');`; el cobro, en la
     pantalla de cobros o con `select id, fecha, monto, referencia from
     cobros where estado = 'vigente' order by fecha desc;`), y después
     «Casar»; si no, la conciliación lo dice (un cobro en libros sin su
     movimiento del banco). Si un asiento escrito a mano no fue (el pase
     que el banco dice que vino de otro lado), revérsalo con su motivo
     (`select fn_reversar('<asiento>', '<por qué>');`). Si su mes ya tiene
     la conciliación confirmada, des-casarlo dice cuál reabrir antes
     (`fn_conciliacion_reabrir`, con su motivo; la última primero), y
     después se vuelve a conciliar;
   - **si es correcto así** (lo sabes tú: el cliente te pagó a ti y lo
     pasaste a la empresa, la tarjeta se pagó desde tu cuenta a sabiendas…),
     **escribe su motivo**, una vez:
     `select fn_banco_casar_con('<movimiento>', '{"casado": "<su casado>"}', '<por qué es correcto>');`
     (sin motivo, 22023; dos veces, MX008: ya lo tiene). No cambia ninguna
     cifra ni toca su conciliación: queda su motivo, con su rastro, y sale
     del rojo.

   Mientras quede uno en rojo, la conciliación de su cuenta y su mes no se
   confirma (`fn_conciliacion_confirmar` dice cuál y cómo arreglarlo, como
   el control). Sin filas en rojo, nada que hacer. (Probado encima de la 4c
   con el banco en uso, en 16 y en 17.6, con el archivo entero y con sus
   dos partes: un pase a la reserva escrito a mano que R1 casó con lo que
   llegó de tu cuenta personal, el cobro de la #1103 que la app registró
   con el pase de Chase, y una aportación escrita a mano casada con el
   cheque de un cliente. El control dice los tres; la conciliación de
   noviembre de la reserva, confirmada con la 4c, se reabre y no se vuelve
   a confirmar hasta arreglarlos; des-casados los dos primeros —el pase a
   mano reversado, el cobro anulado, y «Casar»: tu préstamo, sin motivo, y
   «Desde 1010»— y escrito el motivo del tercero, el control en verde y la
   conciliación confirmada otra vez.) Esto sustituye la
   consulta de «Lo ya casado por la 4b» de la 4c: EL CONTROL mira todo lo
   casado, por cualquier camino.
2. **La conciliación de apertura (30-sep)**, con la conciliación de
   QuickBooks de esa fecha, una por cuenta:
   `select fn_conciliacion_apertura('1010', '<saldo del statement>', '[<cheques y depósitos en tránsito>]');`
   y `select fn_conciliacion_confirmar('<su id>');`. En octubre, cada
   cheque de esa lista casa solo cuando el banco lo cobra.
   Si QuickBooks tenía **Undeposited Funds** (cobros recibidos y sin
   depositar al 30-sep) y su mapeo los lleva al banco, la conciliación de
   QuickBooks del banco no los trae (allí son otra cuenta): van en la
   lista como depósitos en tránsito, uno por depósito, con su fecha y su
   monto (`{"fecha": "2026-09-29", "monto": "3500.00", "descripcion":
   "Undeposited Funds: …"}`), y en octubre casan solos con su depósito.
   Si no cuadra, el `falta` de la conciliación lo dice: nombra el registro
   del banco en QuickBooks y lo demás que la apertura puso en esa cuenta.
   Uno que no se va a depositar nunca (un saldo viejo): su partida con
   `"clase": "error"` y su motivo, y un ajuste a la apertura.
   Sin ella confirmada, la conciliación del mes (paso 4) no cuadra por lo
   que QuickBooks tenía en tránsito, y su `falta` lo dice: «falta la
   conciliación de apertura de 1010…» (o «no está confirmada», con lo que
   le falta), no «algo del banco no está» (ronda 4b).
3. **Cada mes, cada cuenta**: el QFX entero entre `$ofx$` y `$ofx$`, y casar:

   ```sql
   select fn_banco_importar_ofx($ofx$<el archivo, tal cual>$ofx$, '1010', 'chase-2026-10.qfx');
   select fn_banco_casar_todo();         -- si dice "completo": false, otra vez
   select * from v_banco_bandeja;        -- lo que espera: su propuesta y sus opciones
   ```

   Cada opción de la bandeja dice qué función llamar y con qué (confirmar
   un cruce, registrar el cobro de un depósito, un pago a proveedor, una
   transferencia, clasificar lo que no tiene papel…). Un depósito nunca va
   a ingreso; lo que ya entró por su ticket se casa, no se clasifica. Si
   el ticket de un cargo YA clasificado llega después, la bandeja lo dice
   («llego_su_ticket»): se cambia la clasificación por el ticket
   (`fn_banco_casar_con(<movimiento>, '{"recibo": <id>}')`) o se dice que
   es otra compra (`fn_banco_duplicado(<movimiento>, false, '<motivo>')`).
   También con el mes ya cerrado y su conciliación confirmada: el cambio
   entra sin reabrirla (la clasificación se reversa el día 1 del mes
   abierto, con el ticket, y la conciliación sigue diciendo lo mismo); si
   la cambiaría (con el mes abierto, un ticket con fecha de después del
   corte), dice cuál reabrir. Si el ticket ya está subido pero ESPERA en
   la bandeja de los puentes (c3: sin obra, sin los 4 últimos de la
   tarjeta, su regla en borrador…), la bandeja del banco lo dice
   («ticket_en_bandeja», con el recibo y lo que espera): se resuelve allí
   (`select * from puentes_bandeja;`) y el cargo casa solo; clasificarlo
   pide motivo (el gasto entraría dos veces).
   La nómina del proveedor anterior (octubre a diciembre, antes de Gusto
   y f11) entra con su journal, también la que solo lleva el sueldo de
   Edgar (6000/6005, con lo retenido):
   `select fn_banco_nomina('<movimiento>', '[<las líneas del journal sin la del banco>]');`.
   Una tarjeta se puede decir por su código corto (`'2013'`) en importar,
   casar, conciliar y la apertura.
   Un cargo que se parece a un ticket con OTRO total (el ticket leído sin
   el tax) sale «otro_total»: se corrige el total del recibo en la app y
   casa solo (clasificarlo pide motivo). Un depósito de QuickBooks
   Payments o Stripe, neto de su comisión, se cobra por el bruto con
   `{"comision": "29.30"}` en la lista de `fn_banco_cobrar` (la bandeja lo
   propone). El cheque que rebota de un depósito de varios cheques tiene
   su botón (`fn_banco_devolver` con la aplicación de la factura que
   rebotó): el cobro se devuelve y lo demás se registra otra vez ese día.
   Los lotes de Plaid traen su saldo en `plaid_saldo` (tal cual lo da
   Plaid; la base lo voltea en una tarjeta).
   (Ronda 4) El PRIMER estado de cuenta de un banco entra con su aviso
   (el número y el banco que dice el archivo): si entró a la cuenta que no
   era, se retira antes de seguir, desde el SQL Editor,
   `select fn_banco_archivo_retirar('<id del archivo>', '<por qué>');`
   (sus movimientos quedan ignorados, con rastro; lo que se casó con
   ellos se deshace), y se vuelve a subir a la suya. Un depósito que no
   cuadra al centavo con un cobro ya anotado lo propone primero («neto de
   su comisión» o «corrígelo», con su motivo); la cuota del préstamo ya
   registrada que el banco cobra por otro monto, también («es ella»: la
   diferencia a capital o a interés; **ojo, prueba final de la 4d**: con
   una cuota registrada que espera su cargo, ese botón sale en TODO retiro
   de su banco a 10 días o menos —también el pago de la Amex, el pase a la
   reserva o a tu cuenta personal, un cheque—, sin pedir motivo, y pulsado
   deja un motivo escrito solo que EL CONTROL toma por el tuyo: púlsalo
   solo en el cargo del prestamista, o registra la cuota con su cargo y no
   antes); el ticket repartido entre obras que
   llega después de clasificar, «Es su ticket (repartido)». El dinero a o
   desde tu cuenta personal dada de alta (paso 1; el banco nombra «CHK
   ...7781») sale como distribución o préstamo del accionista, sin
   motivo, y el control sigue en verde aunque haya una factura abierta del
   mismo monto (el asiento dice de qué cuenta personal viene); una
   transferencia a una cuenta propia, ahí, pide su motivo. (Ronda 4b) Lo
   que va al patrimonio del accionista sin esa cuenta dada de alta (el
   «para mí» del cajero, el Zelle de Edgar, un número que no se conoce)
   pide su motivo escrito: `fn_banco_clasificar(<movimiento>, <sus
   líneas>, '<por qué>')`. Un depósito que explica una factura abierta o
   un cobro anotado de su monto no se clasifica ni entra como anticipo de
   una obra sin su porqué. (Ronda 4c) Un pase que el banco nombra por un
   nombre y no por su número («ONLINE TRANSFER TO EDGAR M PERSONAL») sale
   «otro_lado_nombrado»: la bandeja no lo supone ni de una cuenta de la
   empresa ni tuyo, y sus botones (las cuentas propias, el patrimonio)
   piden su motivo; si nombra a un proveedor, su pago, como siempre. Un
   depósito que nombra el número de una cuenta de la empresa («FROM CHK
   ...4392») es su transferencia: «Desde 1010» primero y sin motivo; el
   cobro de una factura, solo con su motivo, aunque el estado de cuenta de
   la reserva llegue antes que el de Chase. Dos lados que se contradicen
   (uno nombra tu cuenta personal, un número que no se conoce u otra
   cuenta) no casan solos; la bandeja ofrece juntarlos con su motivo, o
   des-casar el que puso la transferencia. (Ronda 4d) Lo mismo con un
   asiento escrito a mano (R1: «Confirmar cruce con …» pide su motivo si el
   banco dice otro lado) y con el cobro que la app registró con su
   movimiento («cobro_que_lo_nombra»: es su cobro, con su motivo; o no lo
   es, y se anula ese cobro). Mientras la apertura de un banco no
   esté conciliada, un cheque o un depósito de los primeros 30 días lo
   avisa en su propuesta: con la apertura ya posteada, clasificarlo o
   cobrarlo pide motivo (puede ser de septiembre).
   (Para conta.js: después de importar un archivo, `fn_banco_casar_todo`
   con su cuenta y su primera fecha — `p_cuenta`, `p_desde` — mira solo
   eso; sin ellos también vale: lo que no cambió no se rehace.)
4. **Conciliar y confirmar** cada cuenta a su fecha de corte (una tarjeta,
   la de su statement):

   ```sql
   select fn_conciliar('1010', '2026-10-31', '25,310.44');  -- el saldo final del statement
   select * from v_conciliacion_partidas where cuenta = '1010' and fecha_corte = '2026-10-31';
   select fn_conciliacion_confirmar('<id de la conciliación>'); -- solo con diferencia 0.00 y nada sin casar
   ```

   Si el saldo que escribes no es el que trae el archivo del banco ese día
   (`n_pide_motivo`), no se confirma hasta decir por qué, con el documento
   que lo respalda (desde el SQL Editor):
   `select fn_conciliacion_saldo('<id>', '<por qué>', '<el statement>');`.
   Lo mismo una partida de la apertura que no llegó: su motivo con
   `fn_conciliacion_partida` (pasa sola a los meses siguientes mientras
   siga en tránsito). Una conciliación hecha con la fecha mal escrita no
   se crea si va detrás de la última confirmada; una ABIERTA hecha por
   error se quita desde el SQL Editor:
   `select fn_conciliacion_anular('<id>', '<por qué>');`. Reabrir va en
   orden: la última confirmada primero.

5. **Antes de cerrar el mes**: **cada cuenta, hasta el último día del
   mes.** El statement de una tarjeta corta a mitad de mes (la Blue el 7,
   la Gold el 22): lo del corte al 31 se baja como actividad reciente (el
   QFX de la tarjeta hasta ese día; el statement siguiente trae lo mismo y
   no se duplica). Terminado el mes, el control entero (sin pedir vistas),
   `select * from fn_banco_control('2026-10') where not ok;`, dice en
   «cuadre: cada cuenta hasta el fin del mes» cuál no llega, y
   `v_banco_saldos` lo enseña en `cubierto_hasta`, `mes_sin_cubrir` y su
   alarma. No frena el cierre (ni ninguna pantalla): lo que no entre antes
   de cerrar entra el mes siguiente como tardío. Las cuotas de los
   préstamos casan con su movimiento (`fn_prestamo_cuota`) y
   `select fn_prepagados_amortizar('2026-10');` postea lo del mes. Una
   póliza ya amortizada que hay que corregir (otra cuenta de gasto, otra
   obra) se registra como la que la sustituye:
   `select fn_prepagado_guardar('{"sustituye": "<id de la vieja>", "cuenta_gasto": "5015"}');`
   (lo amortizado de la vieja vuelve en el mes abierto y la nueva lo
   amortiza desde su inicio); una cancelada de verdad, con su fecha y lo
   que devolvió la aseguradora:
   `select fn_prepagado_guardar('{"id": "<id>", "estado": "cancelado", "cancelado_al": "2026-12-15", "devuelto": "9000.00"}');`
   y el depósito de la aseguradora, clasificado a 1410.
6. **El control**: `select * from fn_banco_control('hoy');` (todo en
   `true`; con todo —sin pedir vistas— dice también si cada cuenta llega
   al fin de cada mes ya terminado y sin cerrar, y —ronda 4d— si algo
   casado se contradice, «cuadre: el otro lado de cada casado», con qué
   hacer en el paso 1; un cuadre suelto, por su nombre:
   `fn_banco_control('hoy', array['cuadre: prepagados'])`) y, de vez en
   cuando, `select * from fn_banco_verificar();` (relee cada archivo fila
   por fila y recalcula las conciliaciones confirmadas en las que algo pudo
   cambiar; de una cuenta: `fn_banco_verificar(array['1010'])`, sin los
   cuadres del control, que miran todo el banco: ronda 4d).

### La ronda 2 de c6 (27-sep): lo que no se hizo, y por qué

Los 26 hallazgos confirmados se arreglaron (cada uno con su prueba; la
lista, en la cabecera de `c6-banco.sql`, «LA RONDA 2 DE CORRECCIONES»),
salvo tres partes, a propósito:

- **La cuenta ya escogida para la luz y el seguro (6110/6200)** que
  sugería el arreglo del hallazgo de AUTOPAY. Lo que rompía las reglas sí
  se arregló (AUTOPAY ya no casa solo como pago de la tarjeta, las
  devoluciones van contra el costo de su ticket, la transferencia pide
  motivo): el cargo de la luz sale «sin ticket» con su camino
  (`fn_banco_clasificar`) y espera a Edgar. Escoger la cuenta por el
  nombre del comercio es el motor de reglas de f07 (las reglas que Edgar
  dicta: «este proveedor siempre va a esta cuenta»); hacerlo aquí por
  palabras sueltas propondría cuentas sin papel detrás.
- **Poner en rojo el reparto corriente / largo plazo de un préstamo
  (2520/2530) que no dice lo mismo que `v_prestamos`**. La cuota ya baja
  la cuenta que tiene el saldo y el cuadre 55 pone en rojo una cuenta de
  préstamo deudora (lo que el balance enseñaba mal). La reclasificación
  de la porción corriente es un asiento de cierre (f08): exigirla cada mes
  dejaría el control en rojo entre cierres, y Edgar aprendería a no
  mirarlo.
- **La función de trigger ajena en el control `permisos` de c2 y en las
  protecciones de c4.** El hallazgo era del banco: el cuadre 90 de c6 ya
  la ve. c2 y c4 tienen el mismo alcance desde antes (lo dijo la
  verificación: se arregla cuando se vuelvan a tocar); meterla en c2 pide
  conocer las funciones de trigger de c3 que ya leen el libro (los
  puentes, `fn_proyectos_con_libro`) para no pintar rojo en producción,
  con su prueba propia: un cambio de alcance de c2, no uno mínimo.
  c4-estados.sql no se toca en esta ronda.

### La ronda 3 de c6 (27-sep): lo que no se hizo, y por qué

Los 21 hallazgos confirmados (el 7 y el 17 son el mismo: el saldo de
Plaid) se arreglaron, cada uno con su prueba (la lista, en la cabecera de
`c6-banco.sql`, «LA RONDA 3 DE CORRECCIONES»; las pruebas, de la 83 a la
100 de c6-pruebas, la 120 de c3-pruebas y la segunda vuelta de
`c6-en-uso.sh`). Lo que se hizo distinto de lo que sugería el hallazgo, a
propósito:

- **El cheque que rebota de un depósito de varios no es una devolución
  PARCIAL en c3.** `fn_cobro_devolver` devuelve cobros enteros, y hacerla
  parcial pedía cambiar su tabla (una devolución por cobro) y su puente:
  no es un cambio mínimo. c6 lo resuelve con lo que c3 ya da: devuelve el
  cobro entero en la fecha del banco y registra otra vez, ese mismo día,
  lo que no rebotó (un cobro nuevo, con sus aplicaciones); el movimiento
  casa con las dos líneas. El libro queda bien (la factura del cheque
  rebotado por cobrar, la otra cobrada, el mes del depósito sin tocar); la
  factura que no rebotó aparece cobrada otra vez el día de la devolución.
  Un cobro que lleva un anticipo no se parte solo: lo dice y da el camino.
- **La guarda de clasificar sigue para el cheque o el ACH SIN nombre** que
  la bandeja propone como abono a un proveedor (la prueba 76 de la ronda
  2: clasificado a la obra, el material contaba dos veces). Lo que nombra
  a otro (la luz, el seguro, un Zelle a una persona) ya no sale como
  abono y se clasifica sin motivo.
- **La firma de las propuestas de los DEPÓSITOS sigue mirando todas las
  facturas abiertas**, y la de los cargos del banco, todas las cuotas. Un
  depósito puede ser una PARTE de cualquier factura abierta mayor que él
  (y ahora una factura cobrada con tarjeta, neta de su comisión): una
  factura nueva sí puede cambiar su propuesta. Los préstamos cambian una
  vez al mes. Lo que rehacía todo con cada ticket (la 2010 en la firma de
  todos los cargos) ya no.
- **El ticket de otro total que llega DESPUÉS de clasificar** solo se
  marca («llego_su_ticket», el cuadre 57, posible duplicado en la
  conciliación) si el banco nombra su comercio; antes de clasificar
  también basta con que el monto no se separe más de un 12 %. Después de
  clasificar, lo que queda es un ticket libre: si no se le parece por el
  nombre, la conciliación lo pide igual (un ticket de más de 10 días sin
  su cargo pide su motivo).
- **Un cargo con varios tickets de otro total propone los tres que más
  se le parecen** (el monto más cercano primero), no todos: con 300
  tickets libres de Home Depot, cada cargo de Home Depot sin ticket se
  parecía a decenas, y la bandeja (y su firma) los llevaba todos. Con 1.500
  cargos y 300 tickets libres en una tarjeta, «Casar» sin nada nuevo tarda
  0,6 s en 17.6 (el primero, con las 1.500 propuestas, 2,5 s).
- **La obra con visitas a varias obras esos días no se propone**: la
  bandeja dice cuáles y qué día («elige la obra»).
- **La póliza que sustituye a otra va en la misma cuenta del activo**
  (1410 o 1420): el dinero de la póliza está ahí; moverlo de cuenta es un
  asiento, no una sustitución.
- **Las pruebas de prepagados (22, 46 y 88) salen «omitida»** cuando ya se
  amortizó un mes posterior al primero abierto, en vez de amortizar el
  último: sus cifras son las del primer mes después del corte.

### La ronda 4 de c6, grupo 1 (2-oct): el casado y la bandeja

**Qué se pega** *(esto era así ANTES del grupo 4, que cambió c2 y c4: lo
que se pega de la ronda 4 entera es lo del grupo 4, más abajo —c2, c4 y
c6, en ese orden— y lo que dice «Esta entrega» en §0)*: solo
`c6-banco.sql` (paso 5) y después `c6-pruebas.sql` (paso 11). c2, c3 y c4
no cambiaban (sus marcas eran c2 2026092701, c3 y c4 2026092601).
El pegado de c6 enseña sus **7 filas en `true`** (las de siempre) y su
marca pasa a **2026100201**; c6-pruebas, **117 filas en verde** (con las
«omitidas» de la lista del paso 11). Encima del c6 de producción
(2026092704) con el banco ya en uso entra sin tocar nada de lo guardado:
añade `conciliaciones.falta` y las columnas `retirado_*` de
`archivos_banco` (solo si faltan), cambia el sha256 único de los archivos
por uno de los vivos (hoy son todos) y rehace dos funciones internas. Las
propuestas cuyo texto cambió se rehacen en el siguiente «Casar».

Los 17 hallazgos se arreglaron, cada uno con su prueba (de la 101 a la
117; la lista y el porqué, en la cabecera de `c6-banco.sql`, «LA RONDA 4
DE CORRECCIONES»). El del primer estado de cuenta subido a la cuenta
equivocada es el mismo que el del grupo del importador: se arregló aquí
una vez (la 111, con `fn_banco_archivo_retirar`). Lo que se hizo distinto
de lo que sugería el hallazgo, a propósito:

- **La transferencia de fin de mes (101)** toma la segunda rama de la
  decisión de la ronda 3: si fecharla al día siguiente de la confirmada
  deja partido el estado de cuenta del otro lado, no se postea sola y se
  dice qué reabrir. Para una tarjeta sin conciliaciones todavía, su corte
  es el «hasta» de su archivo (el banco lo cobra días después del corte:
  descargar el archivo hasta unos días más lo resuelve sin reabrir nada).
- **Lo trabajado antes de conciliar la apertura (109)**: el aviso sale
  siempre en los primeros 30 días; pedir motivo, solo con la apertura ya
  posteada y la cuenta en ella. Hoy, sin la balanza, pedirlo haría escribir
  un motivo a cada cheque de octubre; lo que se clasifique así, la
  conciliación de apertura lo nombra después y frena.
- **La cuenta personal de Edgar (113)** se reconoce porque su número no es
  de ningún estado de cuenta ni tarjeta de la empresa, sin un descriptor
  nuevo: una cuenta propia que todavía no subió su estado de cuenta (la
  reserva) sale también como «personal» hasta subirlo, y la transferencia
  a ella se hace con su motivo (la prueba 16 lo dice).
- **Los intereses que solo el MEMO llama así (116)**: la guarda de 4910 mira
  NAME y MEMO, como la propuesta (el MEMO también lo escribe el banco), en
  vez de marcar el botón «pide motivo».
- **«Línea 1» (117)**: el error de c2 se dice con el número de Edgar en vez
  de repetir aquí las reglas de c2 (obra, cost code, cuenta activa): así
  no pueden separarse.

### La ronda 4 de c6, grupo 2 (3-oct): la entrada (el importador y los lotes) y la seguridad

**Qué se pega** *(antes del grupo 4; para la ronda entera, ver el grupo
4)*: lo mismo que el grupo 1 (es la misma entrega y la misma
marca, **2026100201**): solo `c6-banco.sql` (paso 5) y después
`c6-pruebas.sql` (paso 11); c2, c3 y c4 no cambiaban. c6-pruebas, **128
filas en verde** (con las «omitidas» de la lista del paso 11). Encima del
c6 de producción (2026092704) con el banco en uso entra sin tocar nada de
lo guardado: añade un índice (las marcas «quitada:») y tres funciones
internas, y las propuestas que se rehagan llevan su `firma_g` (las de
antes siguen como están). Una conciliación ya confirmada con el saldo de
un lote que contradecía al OFX de su día, sin motivo, saldría en rojo en
el cuadre 54 (era el agujero): se reabre y se confirma con su motivo.

Los 12 hallazgos: 11 se arreglaron, cada uno con su prueba (de la 118 a la
128, y la 63, que ahora prueba también cobrar y pagar al proveedor; la
lista y el porqué, en la cabecera de `c6-banco.sql`, «Y LA ENTRADA … Y LA
SEGURIDAD»). El del primer QFX subido a la cuenta equivocada es el mismo
que el del grupo 1: ya estaba arreglado (la 111). Lo que se hizo distinto
de lo que sugería el hallazgo, a propósito:

- **Clasificar rehace la propuesta (119)**, como «Casar» ese movimiento,
  en vez de decir «corre Casar»: sin motivo escrito, cuando no la tiene o
  cuando cambió lo que mira (la propuesta guarda ahora su `firma_g`: lo
  que se cobra y las facturas, los proveedores y lo que se les debe, los
  préstamos, los descriptores). Al día no la rehace: rehacerla siempre
  costaba, con un año de banco, 0,2 s más en cada clic (en c6-volumen, la
  llamada media de la bandeja pasaba de 0,06 a 0,23 s). Con motivo
  escrito no mira la propuesta (ningún freno que la lee aplica), y lo
  que casaría con él, su ticket de otro total, la cuota y la apertura se
  miran en el momento de todos modos.
- **El número de la Gold (123)**: QuickBooks la nombra «Amex Gold
  (1007)»; si su QFX trae ese número, entra a 2100-2013 sin darlo de alta,
  porque la apertura ya lo dice (`apertura_mapeo_qb`). Una tarjeta nueva de
  la empresa (la reposición de una perdida, una adicional) se da de alta
  una vez con `fn_tarjeta_alta`, como dice el error.
- **El saldo de un lote frente al OFX del mismo día (118)** no cuenta para
  el cruce (solo se avisa); sin OFX ese día, dos lotes que no coinciden
  piden motivo, como dos OFX.
- **Lo quitado (127, 128)**: el contrato del lote es `"quitadas": [ids]`
  (lo que la sincronización de Plaid devuelve en «removed»), y el `DELETE`
  del OFX hace lo mismo. Lo pendiente se ignora solo (no fue, y no toca el
  libro); lo casado no se des-casa solo —des-casar reversa un asiento, y eso
  lo decide Edgar—: lo dicen la bandeja (con su botón) y el cuadre 51.
- **El tope de la comisión (122)** es el que ya usaban la propuesta y
  `fn_banco_casar_con` (un 3.5 % más 0.30 de cada factura), no un 10 %; por
  encima pide motivo, no lo prohíbe. Y, como sugería la verificación, un
  depósito que no nombra a ningún procesador de tarjetas (un Zelle de
  970.70 contra una factura de 1,000.00) también pide motivo para llevar
  la diferencia a comisión: la bandeja propone primero la parte de la
  factura (el pago parcial).
- **La función de borde de Plaid** (cuando llegue) manda `saldo_al` con el
  saldo (sin él, 22023) y, si Plaid da la moneda (`iso_currency_code`), la
  manda en `"moneda"`: otra que USD no entra (MX009).

### La ronda 4 de c6, grupo 3 (3-oct): la apertura y el primer mes

**Qué se pega** *(antes del grupo 4; para la ronda entera, ver el grupo
4)*: lo mismo que los grupos 1 y 2 (es la misma entrega y la
misma marca, **2026100201**): `c6-banco.sql` (paso 5; enseña sus **7 filas
en `true`**, las de siempre) y después `c6-pruebas.sql` (paso 11): **133
filas en verde**, con las «omitidas» de la lista del paso 11. c2, c3 y c4
no cambiaban (hasta el grupo 4). De las pruebas cambió también
`c4-pruebas.sql` (solo su prueba 45): conviene correrla otra vez (paso
10, **111 filas**), ya sin la 45 «omitida» después del día 15. Encima del
c6 de producción (2026092704) con el banco en uso entra sin tocar nada de
lo guardado: una función interna nueva (`fn_banco_apertura_filas`), dos
columnas más al final de `v_banco_saldos` (`cubierto_hasta` y
`mes_sin_cubrir`) y una nota en el casado de `v_conciliacion_partidas`;
las propuestas de los cargos con un ticket esperando en c3 se rehacen en
el siguiente «Casar».

Los 6 hallazgos: cinco se arreglaron en c6, cada uno con su prueba (de la
129 a la 133; la lista y el porqué, en la cabecera de `c6-banco.sql`, «Y
LA APERTURA Y EL PRIMER MES»), y el sexto era este README (las «omitidas»
de c2 con la apertura cerrada y la 45 de c4-pruebas, que ahora corre en el
primer mes abierto cuyo día 15 no ha pasado). Lo que se hizo distinto de
lo que sugería el hallazgo, a propósito:

- **Cada cuenta hasta el fin del mes (131)** es un cuadre del control
  entero (`fn_banco_control('2026-10')`, sin pedir vistas) y una alarma de
  `v_banco_saldos`, no un freno: ninguna pantalla deja de pintar y cerrar
  el mes no lo mira; se mira antes de cerrar (paso 5 de «Después de c6»).
  Lo que un mes así deja fuera no se anota solo como «puente» (lo dijo la
  verificación): entra el mes siguiente, tardío.
- **El ticket de un cargo clasificado que llega con el mes cerrado (133)**
  se cambia sin reabrir solo si la conciliación confirmada sigue diciendo
  lo mismo (lo comprueba el cambio mismo: sus partidas y su saldo en
  libros); si la cambiaría, pide reabrirla, como antes.
- **El ticket que espera en la bandeja de los puentes (132)** no necesita
  un «paso 0» en el README (la verificación): la bandeja del banco lo dice
  sola. Se busca por su monto (o uno del mismo comercio a 12 % o menos) en
  la ventana de la compra y, si trae los 4 últimos, por su tarjeta; solo el
  comercio o solo un monto parecido no bastan (la bandeja de c3 es de
  todas las cuentas: un ticket de Shell de 60.00 no es el cargo de 64.20 de
  la ferretería).
- **No se cambió el mensaje de c2** sobre el ajuste del CPA a una apertura
  todavía abierta (el hallazgo de los préstamos lo dejaba opcional):
  obligaría a volver a pegar c2 —y a resellar c3, c4 y c6 y correr sus
  cuatro suites— por un texto; el cuadre de préstamos y el aviso de
  `fn_prestamo_guardar` ya dicen el camino bueno (paso 1 de «Después de
  c6»). Va con el próximo cambio de c2.

### La ronda 4 de c6, grupo 4 (3-oct): el tiempo en producción

**Qué se pega**, en este orden: `c2-libro.sql` (paso 2: sus **10
controles en `true`**), `c4-estados.sql` (paso 4: sus **9 filas**, las de
siempre: en `false` solo «c4 · apertura» y «apertura en el libro»
mientras no esté la apertura) y `c6-banco.sql` (paso 5: sus **7 filas en
`true`**). c1 y c3 no cambian. Después las cuatro suites, cada una sola:
**83, 120, 113 y 134 filas** en verde. c6 pegado antes que c2 y c4 para
con MX000 y dice cuáles volver a pegar, sin tocar nada. Nada de lo
guardado cambia: probado encima de producción (d80c9de) con el banco en
uso, en 16 y en 17.6 (la foto de movimientos, propuestas, casados,
conciliaciones, partidas, historial, archivos, asientos, saldos, el mapeo
de c4, los períodos, las cuentas y los puentes, igual antes y después del
pegado, después de casar otra vez y después de las cuatro suites).

La razón: **producción es unas diez veces más lenta que este banco**
(c4-pruebas: 5 min 47 s allí, 40 s aquí) y la API corta cada llamada a
los 8 s (57014). Lo que aquí tarda 0,8 s, allí no cabe. Los 2 hallazgos,
los dos arreglados, cada uno con su prueba:

- **Las cuatro vueltas de lo ajeno (R1).** Con c6 pegado, «protecciones
  de c4» (en el control de cada pantalla de cifras) y el control
  `permisos` de c2 leían en cada llamada el texto de las cien funciones
  internas del banco (1,2 MB), vuelta tras vuelta: cuatro, porque dos del
  banco leen tablas de c4 a propósito y `fn_banco_control` nombraba
  funciones de c4 con su paréntesis en sus mensajes. Ahora lo que c6 selló
  (y c4, para c2) y no cambió no se relee —se lee la huella, como ya se
  hacía con lo de c2—, las candidatas se juntan una vez y c6 ya no nombra
  funciones de c4 así. Lo ajeno de c4 pasó de 230-260 ms a 20-35 ms por
  pantalla; `permisos`, de 190-340 ms a unos 50. Pruebas: la **113** de
  c4-pruebas y la **83** de c2-pruebas (con una función «del banco» de
  4 MB: sellada, no se lee; se mide la proporción) y la **134** de
  c6-pruebas (ningún nombre de c4 con su paréntesis en el banco).
- **El control del Panel con un año de verdad (R2).** Con el volumen de
  Edgar (unos 200 papeles por mes) y un año de banco, el control del Panel
  (9 vistas) tardaba de 1,1 a 1,8 s en el banco: de 11 a 18 s en
  producción. Ahora (a) cuesta la mitad: 0,7-0,8 s en una llamada (lo que
  el libro espera sin subconsultas por línea; las huellas de las vistas
  por su árbol guardado; la gráfica del Panel, el dinero por obra y el
  flujo de inversión sin recorrer el libro de más; mismas filas y cifras
  en las 27 vistas); y (b) tiene un **tope por reloj**: desde la API cada
  llamada se da 3 s; lo que no cabe sale con `ok` nulo y «Sigue: …» (con
  la llamada que lo pide) y no se pinta hasta que otra llamada lo
  controle. Con el año de Edgar y el banco en uso, el Panel sale en tres
  o cuatro llamadas, la más lenta de 0,5 s en el banco (unos 5 s en
  producción); 'hoy' y los estados, en dos. Prueba: la **112** de
  c4-pruebas. Y `c4-volumen.sh` y `c6-volumen.sh` miden ahora así, como
  en producción (el tope por reloj en 300 ms, cada llamada no más de
  0,8 s, la pantalla en seis llamadas o menos), y lo exigen con el
  volumen de Edgar.

**De paso** (lo encontró la corrida final de `c4-volumen.sh`, con los
teléfonos y el Panel leyendo mientras corre c4-pruebas): la **89** de
c4-pruebas pedía los dos candados del libro (los asientos y sus líneas)
esperando con el primero ya tomado; una lectura del Panel que ya tenía las
líneas y esperaba los asientos quedaba cruzada con ella, y Postgres
cortaba la lectura de la app (40P01). Ahora los pide juntos y sin esperar
(reintenta cada 0,1 s, unos 2 s, y si no, «omitida»). Y la **80** mira
también una vista de c4 cambiada (sus huellas se toman ahora de su árbol
guardado).

**Y lo fijo de cada «Casar», en c6** (lo encontró la corrida de
`c6-volumen.sh` con 666 por mes: c6-pruebas sola, con un año de banco
encima, tardaba de 41,9 a 42,2 s en 17.6, y su tope es 40 s; no por lo de
este grupo —con el c2 y el c4 de antes tardaba lo mismo—, sino porque la
suite casa más de doscientas veces). El contexto de las facturas buscaba
las cuentas de cobro cuatro veces por cada línea de las facturas
(Postgres metía su consulta dentro de la otra: ahora se lee una vez); la
firma de las propuestas y el estado de la apertura de cada cuenta
buscaban el asiento de apertura recorriendo el libro (ahora en el período
de la apertura, el único donde c2 lo deja vivir: lo encuentra su índice);
y los cargos a los que «llegó su ticket» se buscaban leyendo cada
movimiento del banco (ahora por su cuenta). Las mismas respuestas: la
firma de las propuestas sale igual (pegado encima del de antes con 2.313
pendientes, «Casar» no rehízo ninguna). c6-pruebas sola, ahora: 38,1 s en
17.6 y 32,4 s en 16; con cuatro teléfonos, 43,2 s y 37,1 s. Y
`c6-volumen.sh` y `c4-volumen.sh` miran el error en toda la salida de
cada llamada: con `VERBOSITY=verbose` la última línea de un error es
«LOCATION: …», y miraban solo esa (un error —un 57014 del tope— pasaba
por una respuesta; con `AL_DIA=12`, la conciliación del último mes, ya
confirmada, salía «medida»: ahora se dice que ya está confirmada).

**Para conta.js** (cuando se escriba, f05): una fila con `ok` nulo y el
detalle «Sigue: …» quiere decir «esta vista no se controló todavía»: no se
pinta, y se vuelve a llamar a `fn_estados_control` con la lista de esas
filas (la trae el detalle) hasta que no quede ninguna. Lo que ya salió en
`true` se puede pintar mientras tanto. Nulo nunca es verde.

Lo que se hizo distinto de lo que sugería el hallazgo, a propósito:

- **0,2 s por vista como tope de `c4-volumen.sh`**: queda como aviso, no
  como fallo. Leídas como las lee PostgREST (con su conexión), con el
  volumen de Edgar, de cuatro a siete vistas tardan de 0,20 a 0,30 s en
  el banco según la corrida (`v_costo_por_obra`, la gráfica del Panel con
  todos los meses, `v_flujo_caja`, `v_gasto_por_proveedor`, a veces el
  balance y el gasto por categoría): de 2 a 3 s en producción, lejos de
  los 8 s. El tope que falla es 0,8 s (los 8 s de la API a la
  velocidad del banco), y el script dice cuáles pasan de 0,2 s. Con el
  libro de esfuerzo (666 por mes, tres veces lo de Edgar) el tope de las
  vistas sigue en 2 s y lo de producción se informa sin fallar: a ese
  volumen el Panel ya pide más de lo que el tope por reloj deja hacer en
  pocas llamadas (ver «LO QUE QUEDA ABIERTO» en `c4-estados.sql`).
- **El tope por reloj es de 3 s, no de 7**: pasado el tope todavía termina
  la vista que estaba corriendo (y el estado de resultados si el balance
  ya se controló: su cuadre los compara en la misma llamada), y después
  los cuadres y las protecciones: hasta 0,3 s más en el banco, unos 3 s en
  producción. 3 + 3 + la red caben en 8 s. Con 4 s, la pantalla del año
  llegaba a 0,76 s en el banco. Cada llamada controla al menos una vista:
  siempre avanza.
- **Lo que c6 selló no se relee, pero sigue contando**: para c4 y c2 las
  funciones selladas son, desde el principio, de las que pueden leer sus
  tablas (o escribir el libro), así que una SECURITY DEFINER ajena que las
  llama sale en rojo igual que antes (la 113 y la 83 lo prueban); y una
  sellada que cambió, o que se volvió SECURITY DEFINER, ya no es la
  sellada y se lee como cualquiera.
- **Sin caché de las protecciones** (una huella del catálogo para no
  recalcular): con lo sellado fuera, lo ajeno cuesta 20-35 ms, y un caché
  podía no ver un cambio.
- **Queda abierto** (no era de estos hallazgos): `fn_verificar_cadena`,
  que la app puede llamar, recalcula la cadena entera en su control
  `hash`: 0,45 s en el banco con unos 4.000 asientos (unos 4,5 s en
  producción), y crece con el libro. Con el ritmo de Edgar, se mira antes
  de unos 7.000 asientos (un verificado por mes cerrado, f08).

### La ronda 4b de c6 (3-oct): lo que encontró la prueba final

**Qué se pega**, en este orden, encima de lo de producción (d80c9de):
`c2-libro.sql` (paso 2: sus **10 controles en `true`**), `c4-estados.sql`
(paso 4: sus **9 filas**, en `false` solo «c4 · apertura» y «apertura en el
libro» mientras no esté la apertura) y `c6-banco.sql` (paso 5: sus **7
filas en `true`**, con «14 tablas»). c2 y c4 son los de la ronda 4 (marca
2026100201); la 4b solo cambia c6 (marca 2026100301) y c6-pruebas. c1 y c3
no cambian. Después las cuatro suites, cada una sola: **83, 120, 113 y 142
filas** en verde. Nada de lo guardado cambia de cifra (probado encima de
producción con el banco en uso, en 16 y en 17.6: ver §6).

La prueba final de la ronda 4 encontró dos cosas importantes de la bandeja
del banco, una menor y una observación. Las cuatro se arreglaron con un
mismo **principio**, en todos los caminos: el dinero del banco que va al
**patrimonio del accionista** (1130 préstamo al accionista, 2900 préstamo
del accionista, 3100 aportación, 3200 distribución, el capital) **nunca
entra con un botón sin su motivo escrito ni casa solo**, salvo cuando el
otro lado es una cuenta personal de Edgar que él dio de alta a propósito;
**un número que no se conoce no es personal** (la reserva recién abierta,
una tarjeta nueva, la línea de crédito, un préstamo, una cuenta de ahorro
en otro banco): se reconoce como de la empresa o se pregunta; y **ningún
botón de la bandeja pulsado tal cual deja el control en rojo**: si el
control lo marcaría, el botón pide su motivo o no se ofrece.

- **El depósito desde la cuenta personal del mismo monto que una factura
  (importante).** El depósito «ONLINE TRANSFER FROM CHK ...7781» por lo
  mismo que una factura abierta salía «transferencia_personal» con «De
  Edgar…: préstamo del accionista · 2900» y «Aportación · 3100» sin pedir
  motivo; pulsado tal cual, «cuadre: depósitos nunca a ingreso» salía en
  rojo («lo explica la factura #1101»). Ahora la cuenta personal se da de
  alta (`fn_banco_cuenta_personal`, desde el SQL Editor; la tabla nueva
  `banco_cuentas_personales`, con su guarda, su historial y el cuadre 53
  vigilándola): dada de alta, sus botones entran sin motivo y el control
  sigue en verde (su asiento lo dice); sin darla de alta, sale
  «cuenta_desconocida» y todo pide su motivo (el 2900 tal cual es MX008;
  con su motivo, entra en verde). Pruebas: la **135** (x13b y x13c de la
  prueba final), la **136** (el registro) y la **113** (ahora con la
  cuenta dada de alta).
- **El primer pase a la reserva recién abierta (importante).** Antes de su
  primer estado de cuenta, su número no era de nadie y se tomaba por la
  cuenta personal: el primer botón era «Para Edgar (su cuenta ····1097):
  distribución · 3200», sin motivo, el control en verde, y cuando llegaba
  la reserva su +5,000 proponía «Desde 1010» sin decir que el pase se
  había tomado por una distribución. Ahora es «cuenta_desconocida» (las
  cuentas propias primero, todo con su motivo, y el texto dice cómo dar de
  alta el número); el número dado de alta antes con un lote vacío
  (`"confirmo_cuenta": true`, paso 1 de «Después de c6»: ya no es un
  remedio provisional, es el camino) hace del pase «A 1030», sin motivo,
  y casa solo al llegar la reserva; y si el pase se clasificó antes (con su
  motivo), la reserva sale «otro_lado_clasificado»: su primer botón
  des-casa aquel y los dos casan solos. `fn_banco_numero_de` reconoce
  también el número con que QuickBooks trae la cuenta en el mapeo de la
  apertura. Pruebas: la **137** (x14, x15 y x16), la **138** (la cola de
  x14) y la **16** (espera ahora «cuenta_desconocida»).
- **La conciliación del mes sin la de apertura (menor).** Octubre sin la
  conciliación de apertura confirmada decía «la diferencia es 1950.00: algo
  del banco no está (…)»; ahora dice que falta la de apertura (o que no
  está confirmada, y qué le falta). Prueba: la **140**.
- **El anticipo de una obra (observación H08).** `fn_banco_cobrar` no
  registra un anticipo sin su porqué en las notas si el depósito lo
  explica un cobro anotado o una factura de su monto, o el lote de un
  procesador (dos o tres facturas por su bruto que caben en sus
  comisiones). Prueba: la **141**.
- **Los demás caminos del principio** (la **139**, la **142** y la **121**):
  la tarjeta nueva antes de su primer statement («CARD ENDING IN 5555»)
  se pregunta (salvo que la Gold traiga un pago recibido por lo mismo: R3
  los junta solos; lo encontró la prueba final de la 4b, §6, y lo arregla
  la 4c), y dada de alta (`fn_tarjeta_alta`) se propone sin motivo;
  tu tarjeta personal en 2900 es patrimonio (2900 ya no es una «tarjeta
  propia»: ni «A 2900» como transferencia ni clasificar a 2900 rechazado);
  «Para mí · 3200» del cajero y el Zelle de Edgar piden su motivo;
  clasificar al patrimonio sin motivo es MX008 salvo desde o hacia la
  personal dada de alta; la devolución con la débito (o cualquier
  clasificación) de un depósito que explica una factura pide su motivo;
  R3 no junta solo lo de una personal dada de alta, ni dos lados que
  nombran el mismo número (pero sí junta un número que no se conoce con
  otra cuenta propia de número conocido, y «la otra mitad de la
  transferencia» que deja «Desde 1010» casa sola la de una personal dada de
  alta: la prueba final de la 4b, §6; los arregla la 4c); R7 y los
  descriptores no llevan nada solo al
  patrimonio; un préstamo no vive en 2900; y la 121 pone una cuenta
  personal por fuera de su función (el cuadre 53 la dice). La **119**
  clasifica ahora su depósito al desembolso de la línea de crédito (2510).

**De paso, el tiempo**: la duda de cada cuenta en la bandeja
(`fn_banco_transferencia_dudosa`) se calculaba tres veces por cuenta, en
sql, planeada en cada llamada: la propuesta del pago de una tarjeta tardaba
100 ms. Ahora el otro lado se lee una vez (`fn_banco_otro_lado`, en
plpgsql) y la propuesta tarda 3 ms; «Casar» de un pago de tarjeta, 51 ms
(antes 75). Y c6-pruebas con un año de banco encima (`c6-volumen.sh`)
pasaba de su tope de 40 s: 41,7 s y 42,0 s sola. No era solo por las 8
nuevas: ese día el banco de pruebas iba un 8 % más lento que cuando midió
la ronda 4, y la suite de la ronda 4, sobre la misma base, ya tardaba de
41,3 a 41,5 s. Lo que pesaba (medido): las funciones «language sql» de c6
se vuelven a leer y a planear en cada consulta que las llama (el 17 % del
tiempo de la suite) y el control del banco (`fn_banco_control`, 64
llamadas) buscaba lo ajeno pasando el texto de las 3.600 funciones del
sistema por una expresión regular en cada llamada. Ahora las siete de c6
que más se llaman van en plpgsql (el tipo de cada cuenta, el contexto, la
firma, el pool), el contexto deja fuera las partidas ya saldadas de 2010,
el control mira el esquema antes que el texto (su base, de 54 a 32 ms) y
`pg_temp.c6_montar` no reescribe los diez descriptores en cada prueba
cuando ya están así. Las mismas respuestas: comparados antes y después
sobre el año de banco, el tipo de cada cuenta, el contexto, la firma, el
pool y el control entero salen iguales. c6-pruebas, con las 142: 18,5 s
en 17.6 (antes 22,2 s) y 17,4 s en 16; con un año de banco encima,
35,5 s sola y 40,3 s con cuatro teléfonos en 17.6, y 32,3 s y 35,7 s en
16.

**Lo que se vio y no se tocó**: `fn_banco_cheque_num` lee «TO CHK
...7781» como el cheque 7781 (CHK también es «checking»); en los primeros
30 días, con la apertura sin conciliar, esa transferencia lleva el aviso
de la apertura como un cheque. No pone nada al patrimonio ni en rojo;
cambiarlo cambia cómo se leen los cheques, y queda para otra ronda (la
4c lo arregla sin cambiar cómo se leen los cheques de verdad: abajo). Y la
«falta» de la conciliación de apertura, con dos o más partidas que el
banco trajo y se casaron con otra cosa, las nombra en el orden en que
salen: dos corridas iguales pueden decirlas en otro orden (la H09 lo
enseña). No cambia qué frena ni qué dice.

### La ronda 4c de c6 (3-oct): el criterio del otro lado

**Qué se pega.** Encima de la 4b (594054b): solo `c6-banco.sql` (paso 5:
sus **7 filas en `true`**, «14 tablas»). Encima de lo de producción
(d80c9de): `c2-libro.sql`, `c4-estados.sql` y `c6-banco.sql`, en ese
orden (c2 y c4 son los de la ronda 4, marca 2026100201; c1 y c3 no
cambian). La marca de c6 es ahora 2026100302. Después las cuatro suites,
cada una sola: **83, 120, 113 y 153 filas** en verde. No cambia ninguna
tabla, vista ni función de la app, y nada de lo guardado cambia de cifra
(probado encima de las dos, con el banco en uso, en 16 y en 17.6: §6). El
primer «Casar» después del pegado rehace las propuestas de lo pendiente;
lo ya casado no se toca (si vienes de la 4b: «Lo ya casado por la 4b», en
el paso 1 de «Después de c6»).

La prueba final de la 4b atacó el principio con un arnés que pulsa tal
cual cada botón de la bandeja, y encontró siete cosas (§6, de la (a) a la
(g)) con una causa común: cada camino se contestaba a medias «¿quién es el
otro lado de este movimiento?». Ahora la respuesta es una, **EL CRITERIO**
(`fn_banco_otro_lado`; su contrato, en la cabecera de c6), y todos los
caminos la usan igual: R3 y R1 en «Casar», los botones «A …» y «Desde …»,
`fn_banco_transferencia`, `fn_banco_casar_con`, `fn_banco_cobrar`,
`fn_banco_clasificar` y la bandeja. El otro lado es **una cuenta de la
empresa por su número** (un banco, una tarjeta, o la línea de crédito o un
préstamo dados de alta por su número), **una cuenta de la empresa sin
número** (el banco dice que es entre cuentas propias y no nombra a nadie),
**tu cuenta personal dada de alta**, **un número que no se conoce**, o
**un tercero** (un cliente, un proveedor, una compra; o alguien que el
banco nombra sin número: «TO EDGAR M PERSONAL»). Dos mitades **se
contradicen** si una dice tu cuenta personal, un número que no se conoce,
otra cuenta de la empresa o a alguien sin número: se juntan solo con su
motivo escrito, y la bandeja lo pide. **Casan solas** solo si no se
contradicen y las dos lo confirman.

- **(a) R3 y lo que se junta a mano (importante).** R3 juntaba solo el pase
  a ····7781 (que nada reconocía) con el depósito de la reserva que decía
  venir de ····4392, o el pago de Chase a una tarjeta ····5555 con el pago
  recibido en la Gold: tu dinero, como un pase de la empresa, y el pase de
  verdad, después, «en tránsito» para siempre. Ya no; y juntarlos a mano
  («Es la transferencia con …», `fn_banco_casar_con` con `{"movimiento":
  …}`) pide su motivo. Pruebas: la **143** y la **144**.
- **(b) «Desde …» con tu cuenta personal dada de alta (importante).**
  «Desde 1010» en un depósito de la reserva que nombra a alguien («FROM
  EDGAR M MARTINEZ») no pedía motivo, y en la misma llamada (o al llegar
  Chase) su línea casaba sola con el pase de Chase a tu cuenta personal:
  tu distribución, como un pase 1010 → 1030 (igual con el pago a tu
  tarjeta personal y el pago recibido en la Gold). Ahora «Desde 1010» ahí
  pide su motivo, y la línea de una transferencia casa sola solo si el que
  llega y el que la puso lo confirman; si se contradicen, la bandeja
  propone juntarlos con su motivo o des-casar el que la puso, y
  `fn_banco_clasificar` dice por qué no se clasifica. Prueba: la **145**.
- **(c) El depósito que nombra una cuenta de la empresa (importante).**
  Con la reserva antes que Chase, su depósito «FROM CHK ...4392» salía
  «deposito_parcial» con «Parte de la factura #1103» primero y sin motivo:
  pulsado, la factura quedaba cobrada con dinero de Chase. Ahora es su
  transferencia («Desde 1010» primero, sin motivo); el cobro, la factura o
  una devolución, con su motivo; R1 y R2 no lo casan solos con un cobro, y
  `fn_banco_cobrar` sin notas o `fn_banco_casar_con` con un cobro sin
  motivo son MX008. Prueba: la **146**.
- **(d) La transferencia que nombra a alguien sin número (menor).** «ONLINE
  TRANSFER TO EDGAR M PERSONAL» es «otro_lado_nombrado» (nuevo): sus
  cuentas propias y el patrimonio, todo con su motivo; ya no «A 1030» sin
  motivo ni «A 2100-…» que fallaban. Prueba: la **147**.
- **(e) La línea de crédito y los préstamos, por su número (menor).** El
  lote vacío a 2510, 2520 o 2530 da de alta su número (antes MX004, aunque
  la bandeja lo aconsejaba), y su dinero es «deuda_propia» (nuevo): un
  pago a esa cuenta o su desembolso, sin motivo; clasificar sin motivo la
  deja ir a ella (y a un gasto, sus intereses), a otra cosa con su motivo.
  Prueba: la **148**.
- **(f) El orden de un depósito de un número que no se conoce (menor).**
  Primero las cuentas propias, después el patrimonio, todo con su motivo,
  y las facturas detrás (lo que dice la cabecera). Prueba: la **149**.
- **(g) El pase a tu cuenta personal con tu aportación ya clasificada
  (menor).** Con el depósito de la reserva desde «EDGAR M MARTINEZ» ya
  clasificado a 3100, el pase de Chase a tu cuenta personal dada de alta
  decía que se des-casara la aportación; ahora es
  «transferencia_personal», con su 3200 sin motivo. Prueba: la **150**.
- **La baja de tu cuenta personal (la observación).** Darla de baja (o de
  alta) rehace en ese momento la propuesta de lo pendiente que la nombra:
  sus botones al patrimonio piden su motivo sin esperar al «Casar».
  Prueba: la **151**.
- **«TO CHK ...7781» no es un cheque, y «Lo que falta».**
  `fn_banco_cheque_num` (y el pool, el motor y la conciliación) ya no lee
  la cuenta de cheques que nombra una transferencia («TO CHK ...7781»,
  «FROM CHK ...4392») como el cheque 7781; los cheques de verdad se leen
  igual («CHECK 1042», «CHK #1043», «CHECK # 1044»), y esas transferencias
  ya no llevan el aviso de la apertura de un cheque. Y confirmar una
  conciliación que no cuadra dice «Lo que falta: …» (antes, «falta la
  diferencia es …»). Prueba: la **152**.
- **Un pegado nuevo rehace lo pendiente.** La marca de la versión va en la
  firma de cada propuesta: el primer «Casar» después del pegado las rehace
  todas (y clasificar sin motivo rehace la suya). Antes dependía de que el
  pegado cambiara la forma de la firma, y esta ronda no la cambia: encima
  de la 4b se habrían quedado sus botones («Desde 1010» sin motivo), que
  pulsados ya fallan. Prueba: la **153**.

**El tiempo**: EL CRITERIO se pide solo donde hace falta (lo que puede ser
dinero entre cuentas) y va en plpgsql: 0,15 ms por movimiento. c6-pruebas,
con las 153: 19,9 s en 17.6 y 19,4 s en 16; con un año de banco
(`c6-volumen.sh`, 9.990 movimientos), 37,5 s en 17.6 y 34,5 s en 16, bajo
su tope de 40 s. Las 11 nuevas suman unos 2 s; por llamada, «Casar», el
contexto y la firma tardan lo mismo que en la 4b (medido el 3-oct sobre la
misma base del año).

**Lo que no se hizo, y por qué**: que un banco que nunca trajo su estado de
cuenta pida motivo también en el pago recibido en una tarjeta («Desde
1030» en la Gold con la reserva sin abrir). Rompía lo bueno del primer
mes: la Amex llega antes que Chase y «Desde 1010» es la respuesta, sin
motivo (la 85). Se queda como en la 4b: solo entre dos bancos.

**Lo que encontró su prueba final** (3-oct, §6): todo lo de la 4b y de
la ronda 4 ya no se reproduce, y los dos caminos de actualización entran
limpios; pero EL CRITERIO no llega a dos caminos que juntan solos dos
lados que se contradicen (importante): la línea de un **asiento escrito a
mano** en una cuenta del banco (R1, clase «asiento»: un pase a la reserva
anotado con `fn_postear` casa solo con el depósito que viene de tu cuenta
personal dada de alta, o con el retiro de Chase a ella; dos aportaciones
anotadas a mano, con el pase desde la reserva por su número y con un
depósito por lo que una factura tiene abierto) y el **cobro que c3
registra con su movimiento** («R2 el cobro dice este movimiento» con el
depósito de la reserva que viene de Chase; y al llegar Chase, «A 1030»
sin motivo deja la reserva con el doble en libros, en tránsito, sin nada
en rojo). Y menores (los 4 últimos sueltos de tu tarjeta personal, el
pago de una tarjeta de otro emisor, un cheque como «la otra mitad», la
partida en tránsito de la apertura, Plaid y el QFX del mismo movimiento,
el nombre «1007» de QuickBooks, el lote vacío que no rehace lo pendiente,
los botones de antes hasta el primer «Casar»). Los arregla la 4d (abajo).

### La ronda 4d de c6 (3-oct): el control

**Qué se pega.** Encima de la 4c (9849564): solo `c6-banco.sql`, o sus
dos partes (paso 5: sus **7 filas en `true`**, «14 tablas»). Encima de lo
de producción (d80c9de): `c2-libro.sql`, `c4-estados.sql` y
`c6-banco.sql` (o sus dos partes), en ese orden (c2 y c4 son los de la
ronda 4, marca 2026100201; c1 y c3 no cambian). La marca de c6 es ahora
2026100303. Después las cuatro suites, cada una sola: **83, 120, 113 y
161 filas** en verde. Una columna nueva al final de `banco_casados`
(`otro_lado`: lo que decía el banco al casarlo); ninguna tabla, vista ni
función de la app nueva (`v_banco_bandeja` cambia por dentro, no sus
columnas), y nada de lo guardado cambia de cifra (probado encima de las
dos, con el banco en uso, en 16 y en 17.6: §6). Lo ya casado no se
des-casa solo: EL CONTROL lo mira, y lo que se contradice sale en rojo
con qué hacer (paso 1 de «Después de c6», «Lo casado que se
contradice»).

La prueba final de la 4c atacó EL CRITERIO por los caminos que no pasan
por la bandeja (sus escenarios L01 a L17 y L02b, §6) y encontró que cada
camino casaba a su manera: un asiento escrito a mano, el cobro que c3
registra con su movimiento, una partida de la apertura, un duplicado dicho
«es el mismo»… y lo que se colaba quedaba casado **y en verde**. Ahora,
además del freno de cada camino, hay **un control que lo mira todo
después**, y la conciliación no se confirma con algo así dentro. EL
CRITERIO tiene ahora dos lados: lo que dice el banco del otro lado (la
4c) y lo que dice el libro (el asiento con el que casó: otra cuenta
propia, una deuda, el patrimonio, el cobro de un cliente, una partida de
la apertura, u otra cosa). **Se contradicen** si el libro dice una cuenta
propia o una deuda y el banco nombra otra cuenta de la empresa, tu
cuenta personal, un número que no se conoce, a alguien sin número, la
tarjeta de otro emisor o un cheque; si el libro dice un cobro o una
partida de QuickBooks y el banco nombra una cuenta de la empresa o tu
cuenta personal; si el libro dice el patrimonio y el banco no nombra tu
cuenta personal dada de alta (EL PRINCIPIO de la 4b); o si el libro dice
otra cosa y el banco nombra una cuenta de la empresa (salvo los intereses
de una deuda que se le paga). Lo coherente no: tu cuenta personal contra
2900, 3100, 3200 o 1130; un cliente contra su cobro («REMOTE ONLINE
DEPOSIT» es el cheque de un cliente); el prestamista contra su deuda.

- **EL CONTROL (importante).** Cualquier casado vivo cuyo banco y cuyo
  libro se contradicen sin su motivo escrito —lo casara quien lo casara—
  sale en rojo en `fn_banco_control` («cuadre: el otro lado de cada
  casado», con `v_banco_movimientos` o `v_banco_bandeja`, o pedido por su
  nombre: «esperaba 0», cuántos y cuáles, con cómo arreglarlo) y en
  `fn_banco_verificar` («el otro lado de cada casado»); y la conciliación
  de su cuenta y su mes no se confirma (dice cuál y cómo). Se arregla
  des-casándolo o, si es correcto así, escribiendo su motivo
  (`fn_banco_casar_con` con `{"casado": …}`, nuevo). Lo casado con tu
  cuenta personal cuando lo era no se pone en rojo si después la das de
  baja. Con la 4c, los mismos casos (el estado final de nueve escenarios
  de su prueba final, y un pago recibido en una tarjeta casado a mano con
  una distribución) dejaban el control entero en verde y la conciliación
  se confirmaba. Prueba: la **154**.
- **R1 con un asiento escrito a mano (importante).** El cruce exacto casaba
  solo cualquier asiento del libro: el pase a mano 1010 → 1030 con el
  dinero que el banco decía venir de tu cuenta personal, el pago a mano de
  la Gold con el pago a una ····5555 que nadie conocía, una aportación a
  mano con el cheque de un cliente. Ahora casa solo si EL CRITERIO contra
  ese asiento no se contradice y el banco lo confirma; si no, se propone,
  y «Confirmar cruce con …» pide su motivo (también `fn_banco_casar_con`
  con esas líneas o ese asiento). Un cobro, una cuota, un ticket o una
  devolución casan como antes. Prueba: la **155**.
- **El cobro que c3 registra con su movimiento (importante).**
  `fn_cobro_registrar` con `"movimiento_id"` casaba solo («R2 el cobro
  dice este movimiento») aunque el depósito dijera que venía de una cuenta
  de la empresa: el pase de Chase quedaba como el cobro de una factura.
  Ahora se propone («cobro_que_lo_nombra»: es su cobro, con su motivo; o
  no lo es: anular ese cobro, con su motivo). Mientras ese cobro siga
  vigente, el depósito no se postea otra vez ni lo junta otra regla, y el
  otro lado del pase propone anular ese cobro en vez de un «A …» que
  fallaría; «otro_lado_clasificado» mira también lo casado como cobro.
  Prueba: la **156**.
- **Lo que EL CRITERIO no leía (menores).** Los 4 últimos sueltos de tu
  tarjeta personal dada de alta en 2900 («AMEX EPAYMENT ACH PMT 7776»: tu
  cuenta personal); el emisor de la tarjeta que se paga (las de la
  empresa son Amex: el pago a una de CHASE es un tercero, y R3 no lo junta
  con el pago recibido en la Gold); un cheque, que nunca es la otra mitad
  de una transferencia; y el nombre de QuickBooks que es solo cifras
  («1007», la Gold) no es el número de esa cuenta. Prueba: la **157**.
- **El duplicado que trae el número (menor).** Lo que trae el QFX con el
  nombre entero vale para el movimiento que Plaid trajo cortado; «Es el
  mismo» contra un original casado con otra cosa pide su motivo, y con el
  original pendiente rehace ya su propuesta. Prueba: la **158**.
- **La partida de la apertura y tu cuenta personal (menor).** La regla de
  la apertura no casa sola una partida en tránsito (el cheque de un
  cliente del 30-sep) con lo que llega de una cuenta de la empresa o de tu
  cuenta personal; sus botones van al final y piden su motivo. Prueba: la
  **159**.
- **La línea de crédito dada de alta después (menores).** El lote vacío
  rehace ya las propuestas de lo pendiente de otras cuentas que nombran
  ese número (antes había que correr «Casar»); el desembolso que una
  factura abierta explica dice «con su motivo»; y un desembolso va entero
  a su deuda (a un gasto, con su motivo). Prueba: la **160**.
- **Los botones de antes, la dirección y el orden (menores).** Cada
  propuesta lleva la marca de la versión que la hizo, y la bandeja no
  enseña los botones de una de otra versión hasta el siguiente «Casar»
  (su texto lo dice); «Es la transferencia con …» solo en su dirección (el
  dinero no llega antes de salir); lo que falta en la conciliación de
  apertura, en un orden fijo. Prueba: la **161**.
- **Un «Ojo» vacío (lo encontró la verificación de esta ronda).** El aviso
  nuevo del duplicado («Ojo: si es el mismo, aquel está mal casado: .») y
  el de `fn_banco_clasificar` cuando la transferencia que lo espera no
  dice otra cosa («Ojo: . Si no es este dinero…», de la 4c) salían
  siempre, vacíos; ahora solo cuando se contradicen (lo enseñaban los
  repros de la ronda 4). Prueba: la **158**, ampliada.
- **El archivo partido.** `c6-banco.sql` pasa del 1,2 MB:
  `pruebas/conta/partir-c6.py` lo parte en `c6-banco-parte1.sql` y
  `c6-banco-parte2.sql` (menos de 650.000 bytes cada una; entre dos
  sentencias, al empezar la sección 5; sin la cabecera de la historia).
  La parte 2 sin la 1 de su marca para con MX000 sin tocar nada; las dos
  juntas dejan la base igual que el entero (`c6-partes.sh`: la foto del
  catálogo, 1.230 objetos), y cada una se puede pegar otra vez. El
  archivo entero sigue siendo la fuente. (Desde el 14-dic, C-F21, son
  tres partes y el corte puede ir dentro de una sección: abajo, «C-F21».)

**El tiempo**: EL CONTROL solo mira lo que puede contradecirse (lo que el
banco da por transferencia o por el pago de una tarjeta, lo casado con tu
cuenta personal, o un asiento con otra cuenta propia o el patrimonio
enfrente). c6-pruebas, con las 161: 22,2 s en 17.6 y 20,2 s en 16 (de cero); con un
año de banco (`c6-volumen.sh`, 9.990 movimientos), 36,8 s en 17.6 y 33,7 s
en 16, bajo su tope de 40 s (en otra corrida ese día, 38,4 s y 36,0 s; la
de la 4c, ese día en la misma máquina, 38,5 s en 17.6; la 4d daba 41,1 s hasta que `fn_banco_verificar` con
cuentas pedidas dejó de pedir los cuadres del control, que miran todo el
banco: un cuarto de segundo por llamada, y c6-pruebas la llama nueve
veces; siguen en la revisión entera y en `fn_banco_control`). El control
de cada pantalla del banco, con ese año (17.6 y 16): la bandeja 0,42 s y
0,36 s, la conciliación 0,32 s y 0,26 s, todo 0,59 s y 0,50 s, «hoy»
0,50 s y 0,44 s; la revisión entera, `fn_banco_verificar()`, 3,1 s y
2,9 s.

**Lo que no se hizo, y por qué**: que «REMOTE» sea una palabra del banco
(para que «REMOTE ONLINE DEPOSIT» no nombre a nadie): R3 juntaría ese
depósito con una transferencia como si fuera entre cuentas propias, y no
hace falta (contra el libro es un tercero, el cheque de un cliente:
coherente con su cobro, contradictorio con el patrimonio). Y des-casar
solo, al pegar, lo que una versión anterior casó y ahora se contradice:
lo decides tú (EL CONTROL lo dice, con su arreglo).

**Lo que encontró su prueba final** (4-oct, §6): lo que encontró la de la
4c ya no se reproduce (L01 a L17 y L02b; y la ronda 4, la 4b y su arnés,
tampoco), los dos caminos de actualización entran limpios, con el entero y
con las dos partes, y EL CONTROL dice lo que la 4c dejaba casar solo. Pero
EL CONTROL no mira tres clases de casado que sí pueden contradecirse, y un
motivo escrito solo lo apaga (importante):
- **Las devoluciones** (`fn_cobro_devolver` de c3, con grant a la app): con
  el movimiento de un pase a tu cuenta personal, «R9 la devolución dice
  este movimiento» lo casa solo; sin movimiento, R1 («R9 devolución = su
  línea del banco») casa solo el primer retiro de ese monto, también un
  pase a tu cuenta personal. La factura vuelve a quedar por cobrar, tu
  distribución no está, y el control y la conciliación del mes en verde
  (R- mira EL CRITERIO solo en un cobro, R1 no lo mira en una devolución
  ni en un ticket, y el control no mira «devolucion»). Es la variante del
  cobro con su movimiento (L03) que el arreglo no cubrió.
- **La cuota de otro monto** (la propuesta de la ronda 4, prueba 104): con
  una cuota registrada antes que el banco, todo retiro de su banco a 10
  días o menos (≥ su interés) sale «cuota_prestamo» con sus botones («la
  diferencia a capital» y, si cobró más que la cuota, «a interés») como
  ÚNICAS opciones y sin «pide_motivo» —el pago de la Amex, el pase a la
  reserva por su número, un cheque, una compra, el pase a tu cuenta
  personal: el paso de la cuota va antes que el de las transferencias— y
  `fn_banco_casar_con` con `{"cuota", "diferencia"}` escribe en el casado
  un motivo automático («La cuota del … con el cargo del banco: la
  diferencia … a capital»), que EL CONTROL toma por el tuyo: el pase a tu
  cuenta personal queda como la cuota de la F-150 (2530 y 7100), en verde.
- **Los tickets** (R1 «tarjeta o débito = recibo»): con Plaid, o un QFX
  bajado a mitad de mes, un pase de Chase a la reserva (por su número) que
  llega antes que la compra con la débito casa solo con el ticket del
  mismo monto (EL CRITERIO contra el libro dice que se contradicen), y el
  control no mira los tickets; la compra de verdad llega después «sin
  ticket» (clasificada, el gasto dos veces). Con el QFX del mes entero (el
  pase y la compra juntos) no casa solo, pero el único botón del pase es
  «Confirmar cruce con recibo …», sin «pide_motivo», y pulsado queda igual.
- **Un motivo automático** también en `fn_banco_transferencia_rehacer`: el
  lado que ya estaba casado (un «Desde 1010» en la reserva) se vuelve a
  casar con «La otra mitad de la transferencia llegó con fecha …» como su
  motivo cuando el otro lado llega con fecha anterior; después, el QFX del
  mismo movimiento con el número de tu cuenta personal entra con «Es el
  mismo» sin motivo (el casado «ya lo tiene») y EL CONTROL no lo ve
  (menor hoy: hace falta Plaid).
Y menores: el número de un préstamo de vehículo dado de alta a 2520 con
su saldo en 2530 (lo que trae QuickBooks, y lo que pide el README: «a su
cuenta») pone cada cuota en rojo (falso: la propuesta reconoce las dos
cuentas del préstamo, EL CRITERIO solo una; el botón «Cuota de …», sin
«pide_motivo», deja el control en rojo); R2 con varios cobros casa solo el
depósito de tu cuenta personal (solo mira las cuentas de la empresa; EL
CONTROL sí lo pone en rojo); y un depósito «Online Transfer from SAV»
(Plaid, sin número) por lo que una factura tiene abierto ofrece primero la
factura, sin motivo. Lo de mientras, en §0 («Esta entrega»).

### C-F21 (14-dic): c6 en tres partes

Hasta aquí `partir-c6.py` partía `c6-banco.sql` en dos, siempre al empezar
una sección. La parte 1 (secciones 0 a 4) quedó a 907 bytes del tope de
650.000 y no había otro corte posible: la sección 4 sola mide unos 360 KB
(con dos funciones de 141 y 87 KB) y la 4 con la 5, más de 550 KB. Con 1 KB
más en las secciones 0 a 4 el partidor ya no escribía nada. Ahora:

- **Tres partes**, de unos 390, 440 y 440 KB: más de 200 KB de margen cada
  una. Con 100 KB más en una sección (o 100 KB en la 2 y otros 100 en la
  11) siguen cabiendo. El archivo entero sigue igual (la misma marca,
  2026120901): lo que cambia es solo cómo se reparte.
- **El corte puede ir dentro de una sección**, pero solo donde empieza una
  unidad: al empezar una sección, o antes de un `create function` o de un
  `drop function` (el drop va con el create que le sigue), y nunca entre
  una función y un `revoke` suyo de más abajo: entre dos pegados una
  función nueva quedaría abierta a la API (Supabase da EXECUTE a `anon` y a
  `authenticated` en cada función nueva). La parte 1 lleva las
  precondiciones y la marca; la última, el comentario de la marca y los
  sellos. De las maneras de cortar así, la que deja la parte más grande lo
  más chica posible. Y antes de partir mira que ninguna sentencia fuera de
  una función deje algo de la sesión (una tabla temporal, un `set local`)
  para la siguiente: con el archivo partido no lo vería.
- **La guarda de cada parte**: cada parte, menos la última, termina
  dejando dicho en la base cuál se pegó (en el comentario de
  `fn_banco_version`: «c6-banco.sql A MEDIAS: pegada la parte K de 3 …»), y
  la siguiente lo comprueba: la 2 sin la 1, o la 3 sin la 2, paran con
  MX000 y no tocan nada. La última no lo toca: la sección 13 le devuelve el
  comentario de siempre, como el archivo entero. Con el comentario de
  siempre y las huellas selladas del banco iguales a las de ahora (el banco
  ya entero, como producción hoy) se puede pegar cualquier parte. Con el
  comentario de siempre y las huellas distintas (algo se pegó a medias sin
  dejarlo dicho, como la parte 1 del partidor de antes), la 2 y la 3 paran:
  se vuelve a empezar por la 1 (si la 1 para porque las huellas del libro
  ya no son las selladas, lo de siempre: c2, c3 y c4 otra vez, y después la
  1).
- **Lo de `c6-banco.sql` va tal cual** entre una línea `-- >>>>> …` y una
  `-- <<<<< …` de cada parte (en la última, hasta el final): esos trozos,
  uno detrás de otro, son el archivo entero menos su cabecera de
  comentarios. Lo comprueban `partir-c6.py --comprobar` y `c6-partes.sh`.

Pruebas: `c6-partes.sh` (68 comprobaciones). Rojo con el árbol de antes (el
c6-partes.sh nuevo sobre las dos partes de 9eba54b: los trozos, el margen,
el c6 de mentira y el aviso de la parte que falta, 7 en rojo; y el
partidor de antes, con 1 KB más en la sección 4, «ninguna sección deja las
dos partes por debajo de 650000 bytes»); verde con el de ahora, de cero y
con `PLANTILLA=g16a` (el banco de la marca anterior debajo): la foto del
catálogo de las tres partes es la del entero (1.247 objetos; las 309
funciones de `public`, cada una con el mismo md5 de su definición, sus
permisos y su comentario), c6-pruebas 173 de 173 encima. `c6-gusto.sh`
(47 de 47, de cero y sobre g16a), `f16-capturar.js` y `f19-capturar.js`
pegan todas las partes que haya, en orden; `pantalla-f16.json` se volvió a
capturar con las tres (solo cambian sus huellas y lo que depende del
reloj) y `pantalla.js` lo comprueba contando las partes de hoy. En el
banco cada parte tarda menos de medio segundo en pegarse (el entero, medio
segundo): en producción, varias veces eso, lejos de los 3 minutos del SQL
Editor. En producción no hay que pegar nada por esto: el banco de
producción ya está entero en la marca 2026120901, y `c6-banco.sql` no
cambia.

### C-F35 (14-dic): el mismo cargo por Plaid y por el estado de cuenta

Lo que se vio en producción (una tarjeta con muchos cargos del CSV que se
solapan con Plaid, el mismo monto a 1-3 días y otro texto) hacía pensar que
la importación pedía el mismo texto para marcar «posible duplicado». No es
así: en el banco, con el c6 de producción (marca 2026120901), el cargo que
llega segundo YA queda marcado del otro, diga lo que diga, en los dos
órdenes (Plaid y después un CSV con o sin ids, el CSV y después Plaid, el
QFX y Plaid). Lo que fallaba era DE CUÁL, y un caso de más:

- **El gemelo equivocado.** Entre varios del mismo monto y días cercanos,
  la importación tomaba el más cercano y, a igual distancia, el primero que
  se escribió (los del mismo día y monto se escriben en el orden de su
  texto). Con un peaje y un seguro de 25.17 el mismo día en el CSV, los dos
  de Plaid quedaban marcados del mismo; al decir «no es el mismo» en el que
  no era, el otro cargo quedaba dos veces. Ahora Plaid contra el estado de
  cuenta se mira primero y, si hay uno, siempre se marca de alguno: entre
  varios, el que comparte más palabras con su texto (de 4 letras o más, con
  alguna letra), después el libre antes que el que ya tiene un gemelo de
  este camino, y después el más cercano.
- **El gemelo de verdad en la misma carga.** Lo que una fila de una carga
  tomaba ya no se le ofrecía a las siguientes de esa carga. Plaid manda
  todo lo nuevo de una cuenta en una carga, y un CSV trae el mes entero: si
  venían juntos un cargo de otra tienda del mismo monto y el de verdad, el
  primero se llevaba al único parecido y el de verdad entraba SIN marca.
  Pasaba también con el c6 de producción. Ahora lo que tomó otra fila de
  la carga va detrás de lo libre, como lo propuesto, y no se descarta.
- **Dos del mismo CSV.** Un CSV no trae ids: dos cargos del mismo monto a 3
  días o menos en dos cargas del mismo CSV (con otro texto, o con el mismo y
  otro día) se marcaban como si fueran uno. Ahora entran los dos y la carga
  lo avisa (hasta cinco ejemplos).
- **Antes del corte.** Lo de antes del corte entra ignorado (está en la
  apertura), como siempre. Si el otro camino ya trae uno del mismo monto a
  3 días o menos, después del corte y sin su gemelo, ahora la carga lo
  avisa (si es el mismo, el de después cuenta dos veces); antes no se veía
  más que en la consulta.

Qué es «ya tiene un gemelo de este camino» (va detrás de lo libre, sin
descartarse): uno de este camino marcado de él, o él marcado de uno de este
camino, vivos y sin contestar (PROPUESTO); el que ya tomó otra fila de esta
misma carga; y, cuando llega el estado de cuenta, uno de este camino que se
dijo «es el mismo» que él (DICHO: un CSV no trae ids y el banco puede
cambiar el FITID, así que otra descarga puede traer otra vez, con otra fecha
u otro texto, el cargo ya contestado). Lo dicho va a la par de lo propuesto,
y entre ellos el más cercano. Solo se descarta lo SEGURO: un id de este
camino, la repetida de otra fila de la misma carga (dos filas de una carga
son dos cargos) y, para Plaid (un id por cargo), uno de Plaid dicho «es el
mismo». Y nunca lo ignorado (lo que Plaid quitó no fue), salvo lo de antes
del corte.

**Tercera ronda: lo que Plaid quita y vuelve a mandar.** Plaid quita un
cargo («removed») y lo manda otra vez con OTRO id cuando el banco lo corrige
o le cambia el número (lo que Plaid trae como pendiente no entra nunca),
casi siempre en la misma carga. El primer borrador de la
2026121403 daba por seguro al gemelo de Plaid dicho «es el mismo» aunque
Plaid ya lo hubiera quitado: el reemplazo entraba SIN marca y el cargo
contaba dos veces (el c6 de producción lo marcaba). Ahora «se quitó» (lleva
la marca `quitada:` en sus ids, o lo quita esta misma carga, que se apunta
antes de decidir sus filas) cuenta en todo el paso 3:

- el gemelo dicho por Plaid que Plaid quitó ya no es seguro: su reemplazo
  queda marcado del mismo cargo del estado de cuenta, y se pregunta otra
  vez;
- el gemelo propuesto o dicho que se quitó ya no ocupa al suyo (libre otra
  vez);
- lo que se quitó no es gemelo de nadie, tampoco en lo demás (3 b): el
  reemplazo con la misma fecha y texto que el que se quita en esa carga
  entra limpio (antes entraba marcado del que se iba, y decir «es el mismo»
  dejaba el cargo fuera); y un cargo ya REGISTRADO que Plaid quitó (sigue
  registrado hasta que se des-casa, y lo dice la bandeja) tampoco lo es;
- en el paso 2, el del estado de cuenta con la misma fecha, monto y texto
  que uno de Plaid quitado ya no se da por repetido de él (no entraba
  nunca); el mismo CSV subido otra vez sigue siendo repetido;
- y en `fn_banco_duplicado`, «es el mismo» que uno que se quitó con la
  pregunta pendiente no se deja decir (MX008: «El otro movimiento … ya no
  cuenta: Plaid lo quitó … Este es el que vale: di que NO es el mismo»): si
  no, el cargo quedaba fuera de la contabilidad. Si el quitado se dijo a su
  vez «es el mismo» que otro que sigue vivo, sí se deja.

**La regla de 3 a), entera** (lo que la búsqueda garantiza): para una fila
de después del corte, con monto, que no es una repetida: si del otro camino
hay alguno VIVO (ni ignorado —salvo antes del corte—, ni quitado) de su
cuenta, con su monto, a 3 días o menos, la fila entra MARCADA, salvo que
cada uno de ellos tenga ya su gemelo seguro y vivo de este camino: (1) un
id de este camino; (2) ser la repetida de otra fila de esta carga; o (3),
solo si la fila es de Plaid, uno de Plaid dicho «es el mismo» que Plaid no
ha quitado. Se cumple porque el `where` deja pasar a todos los vivos menos
esos tres, el `order by` solo ordena, y nada después le quita la marca a
la fila. Comprobado además con una simulación (40 escenas de 7 cargos con 3
montos en 9 días, 351 cargas al azar de Plaid —con cargos quitados, con y
sin reemplazo— y de CSV —con otra fecha y otro texto—, y un dueño que
contesta siempre bien): con el primer borrador, 46 filas incumplían la
regla y 24 cargos acababan en «CSV sin marca + Plaid dicho + Plaid nuevo
sin marca»; con el de hoy, 0 y 0. Lo que sigue pudiendo contar dos veces
ahí no es de esta regla (ver «Lo que queda», abajo).

**Cuarta ronda: la corrección de Plaid es la misma transacción.** Cuando
Plaid corrige la fecha o el monto de un cargo que ya entró («modified»: el
mismo id), la corrección entra como otra fila, marcada «posible duplicado»
de la que ya estaba, con ese id escrito y sin id propio en sus ids (la
copia). El borrador de la tercera ronda, al quitar Plaid ese id, solo
quitaba el original: la copia se quedaba viva, el freno de «es el mismo»
mandaba contestar que no, y el reemplazo se juntaba en silencio con ella
(paso 2: misma fecha, monto y texto, «sin id de este camino»). El cargo
quedaba dos veces sin nada que preguntar (el c6 de producción y el borrador
anterior lo contaban una). Ahora:

- **quitado el id, se van las dos**: la copia que espera queda ignorada con
  el mismo motivo, y en esa carga ya no es gemelo de nadie; la copia ya
  registrada sigue registrada y la carga dice que hay que des-casarla e
  ignorarla (la marca `quitada:` es una por id: la lleva el original); la
  copia con un id propio (otra transacción que se juntó con ella, con el
  banco de antes) no se va;
- **dos ids de Plaid son dos transacciones** (paso 2): lo que llega de
  Plaid con un id ya no se junta con una fila de Plaid que lleva escrito
  otro id. Entra, y si la copia sigue viva con su fecha y texto, marcado de
  ella. Antes el cargo nuevo podía juntarse con una copia ignorada y no
  entrar nunca;
- **el freno de «es el mismo» no vale para la misma transacción de Plaid**
  (el mismo id en los dos, y este sin id propio): para lo que se quitó con
  el banco de antes, «es el mismo» es la respuesta buena. Para lo demás (y
  para los FITID de un banco, que pueden repetirse) el freno sigue;
- **el gemelo dicho que se va con su reemplazo ya dentro**: si Plaid manda
  el reemplazo ANTES de quitar el que se dijo «es el mismo» que el del
  estado de cuenta, el reemplazo entra sin marca (la regla (3): su gemelo
  de Plaid estaba vivo) y, al quitarse el dicho, el cargo queda dos veces.
  Lo que ya entró no se vuelve a marcar: la carga que lo quita lo AVISA,
  con hasta cinco ejemplos (no avisa sin un cargo de Plaid sin marca a 3
  días o menos, ni si ese ya tiene su gemelo, está marcado o ignorado). Es
  un aviso de la carga, no una marca;
- la consulta: el marcado que se ignoró sin contestar (a mano, o porque
  Plaid lo quitó) ya no sale como «espera tu respuesta».

La regla de 3 a) no cambia; «quitado» incluye ahora, en la carga que lo
quita, a las copias del id que se quita. Pruebas: la 191 (a: el estado de
cuenta, el de Plaid, su copia, y Plaid lo quita y manda el reemplazo —la
copia ignorada, el reemplazo marcado del cargo del estado de cuenta, una
vez y nada esperando, la revisión de los archivos en verde—; b: el monto
corregido; c: lo que se quitó con el banco de antes —«es el mismo» se deja
para la misma transacción, y no para la copia con id propio ni para otro id
de Plaid, con o sin id propio—; d y e: dos ids de Plaid no se juntan, con
la copia viva o ya dicha; f: sin estado de cuenta, el reemplazo entra
limpio; g: la copia con id propio no se va) y la 192 (a y b: el aviso del
gemelo dicho que se va, y los cinco casos en que no; c: la copia de Plaid
dicha «es el mismo» no le quita su gemelo al estado de cuenta, la pieza que
ninguna prueba sujetaba). Con el borrador de la tercera ronda fallan las
dos; la 189 k cambió de caso (su copia ya se va sola: ahora es otra
descarga del estado de cuenta marcada del de Plaid mientras este espera).
Mutaciones: las veinticuatro de la tercera ronda siguen poniendo en rojo
alguna prueba, y catorce de esta (sin las copias en lo que la carga quita o
al quitar, también la copia con id propio, cualquier marcado de él, el paso
2 sin la regla de los dos ids, sin el aviso o con cada una de sus
condiciones quitada, el freno también para la misma transacción, sin mirar
el id propio o el id, y lo dicho por Plaid descartado también para el
estado de cuenta): cada una pone en rojo la 191 o la 192. Una sola no
cambia nada y es equivalente: las copias de «lo que esta carga quita» sin
mirar que sean de Plaid y de ese id (esa lista solo se mira contra filas
del mismo camino, y no hay otra fila de Plaid marcada del original sin id
propio). En la simulación de la tercera ronda con correcciones de Plaid y
reemplazos antes de quitar (40 escenas, 3 semillas, un dueño que contesta
bien): la regla, 0 incumplimientos; los cargos que quedaban FUERA (ninguno
vivo) bajan de 15, 7 y 13 a 3, 3 y 5, y los dobles quedan igual (de 141,
138 y 119 a 144, 141 y 120: los que cambian son reemplazos que antes se
perdían y ahora entran con la marca en otro del mismo monto). En esa
simulación casi todos los dobles son dos descargas del mismo CSV con otra
fecha (entran las dos con su aviso: lo que se pidió).

**Quinta ronda: la corrección ya registrada no se va.** El aviso de la
corrección de Plaid dice qué hacer cuando vale el monto corregido: «no es
el mismo», ignorar el cargo viejo y clasificar el corregido. Hecho eso, la
copia queda REGISTRADA. Si después Plaid quita ese id y manda su reemplazo
con otro id en la misma carga (lo normal), el borrador de la cuarta ronda
daba la copia por quitada, estuviera como estuviera: 3 b no mira lo que la
carga quita y el paso 2 ya no junta dos ids de Plaid, así que el reemplazo
entraba SIN marca y la copia seguía registrada, sin la marca `quitada:`. El
cargo contaba dos veces y la Bandeja enseñaba el reemplazo como un cargo
nuevo cualquiera (el c6 de producción lo juntaba con la copia o lo marcaba
de ella). Ahora:

- **de «lo que esta carga quita» solo es la copia que ESPERA** (queda
  ignorada, como en la cuarta ronda). La ya registrada sigue contando y
  sigue siendo el gemelo de lo que llegue: el reemplazo, en esa carga o en
  otra, con su texto o con otro, a 3 días o menos y por su mismo monto,
  entra MARCADO de ella. Dicho «es el mismo», cuenta una vez (el freno de
  «es el mismo» no lo para: la copia no lleva la marca `quitada:`);
- **la carga lo dice sin nombres de funciones**: que la corrección sigue
  registrada, que el cargo que llegue en su lugar entra marcado de ella y
  hay que decir que es el mismo, y qué hacer si no llega ninguno o llega
  por otro monto (quitarle su registro e ignorarla);
- **el que contaba se va, y su gemelo ya está ignorado** (el caso (3) de
  «Lo que queda», que perdía cargos en la simulación): Plaid trajo el cargo
  primero, el del estado de cuenta se dijo «es el mismo» (quedó ignorado) y
  Plaid quita el suyo sin que haya otro de Plaid en su lugar (vivo, con su
  monto, a 3 días o menos del del estado de cuenta, de antes o en esa misma
  carga). La carga que lo quita lo AVISA, con hasta cinco ejemplos, y dice
  cómo volver a poner el del estado de cuenta. Es un aviso: nada se
  des-ignora solo.

La regla de 3 a) no cambia; «quitado», en la carga que lo quita, es el id
que se quita y sus copias que ESPERAN. Pruebas: la 193 (a: quitado y vuelto
a mandar en la misma carga con la fecha y el texto de la copia registrada
—el reemplazo marcado de ella, el aviso sin nombres de funciones, dicho «es
el mismo» cuenta una vez, nada esperando y la revisión de los archivos en
verde—; b: un día después y con otro texto; c: en cargas separadas; d: la
copia que espera se va con su id; e: el reemplazo por otro monto, sin
marca, y lo dice la carga), la 194 (lo que la revisión encontró sin sujetar
de la cuarta ronda: el aviso del gemelo dicho que se va NO sale si el
reemplazo se quita en esa carga, si ya se quitó estando registrado, si
tiene su gemelo del estado de cuenta dicho, o si el del estado de cuenta
está ignorado; y «es el mismo» que un FITID que el banco borró no se deja
decir: el permiso es solo para la misma transacción de Plaid) y la 195 (el
aviso nuevo: sale sin reemplazo —y no otra vez si Plaid repite la quitada—,
y con uno de Plaid lejos, de otro monto, ignorado, que se quita en esa
carga o registrado y quitado antes, con otro del estado de cuenta cerca, y
con lo que llega en esa carga lejos, por otro monto o de antes del corte;
no sale con el reemplazo en la misma carga o ya dentro, sin contestar, ni
por la corrección de Plaid). Con el borrador de la cuarta ronda fallan la
193 y la 195 (la 194 pasa: sujeta lo que ninguna sujetaba). Mutaciones de
esta ronda, veintidós: sin «que espera» en lo que la carga quita (193); el
texto con un nombre de función (193); las cinco que la revisión encontró
vivas —el permiso de «es el mismo» para cualquier camino y cuatro
condiciones del aviso de la cuarta ronda— (194); y quince del aviso nuevo,
una por condición (195). Cada una pone en rojo su prueba; no quedó ninguna
viva (dos condiciones que salieron equivalentes se quitaron del código).

**Lo que queda (no es de este arreglo).** (1) Una fila lleva UNA marca: si
cae en el gemelo equivocado y Edgar dice (bien) que no es el mismo, el par
de verdad ya no se pregunta; la consulta lo enseña como «marcado de OTRO» o
«SIN LIGAR». (2) Dos descargas del mismo CSV con otra fecha u otro texto
entran las dos con su aviso (lo que se pidió). (3) Si Plaid quita un cargo
cuyo gemelo del estado de cuenta ya se dijo «es el mismo» (y quedó
ignorado) y NO manda su reemplazo, ese cargo queda fuera hasta que alguien
lo vea (desde la quinta ronda, la carga que lo quita lo avisa y dice cómo
volver a ponerlo; sigue siendo un aviso, no una marca). (4) Plaid que manda otra vez todo con ids nuevos SIN quitar los de
antes (una cuenta vuelta a conectar): los nuevos no se marcan del cargo del
estado de cuenta que ya tiene su gemelo de Plaid dicho y vivo; y lo mismo
si el reemplazo de un cargo ya dicho llega ANTES de que Plaid quite el
viejo (desde la cuarta ronda, la carga que lo quita lo avisa). (5) Cuando
Plaid quita su id de un cargo que entró por el estado de cuenta (casaron
por fecha, monto y texto), ese cargo se trata como quitado, igual que
antes. (6) La copia ya REGISTRADA de un id que Plaid quita sigue registrada
sin la marca `quitada:`. Desde la quinta ronda el reemplazo entra marcado
de ella (se contesta «es el mismo» y cuenta una vez). Lo que NO se puede
marcar: si el reemplazo llega por OTRO monto, a más de 3 días, o no llega,
la copia sigue registrada y solo lo dice la carga, una vez (quitarle su
registro e ignorarla a mano); con otro monto, mientras tanto, cuentan los
dos. (7) En datos de antes: la copia marcada de un cargo del estado de
cuenta que lleva el id de Plaid (se juntaron por fecha, monto y texto) y
cuyo id se quitó con el banco de antes sigue recibiendo «di que NO»; muy
raro (pide que Plaid escriba el cargo exactamente como el banco).

Con la tercera ronda: `c6-partes.sh`, en verde; el arreglo, sobre una copia como
producción (el c6 2026120901 y 1,500 movimientos inventados, todos
esperando), 8 filas «ok:» (9 desde la cuarta ronda) en unos 2 s, y nada de lo guardado cambia; pegado
con los de C-F33 y C-D11 detrás, las funciones y sus huellas quedan como
con el c6 entero; c17-pruebas (93 de 93 con la c17 de hoy), y c7, c8, c9,
c10, c15 y c16-pruebas, iguales antes y después; un CSV de 3,000 filas con
2,400 marcadas, 1.2-1.7 s en el banco (antes 1.1-1.5); `pantalla-f12.json`,
`-f15` y `-f16`, capturadas otra vez con este c6 (`pantalla.js` entera:
ninguna en rojo, «Todo en orden»).

Con la cuarta ronda: c6-pruebas, 192 de 192 de cero y sobre la cadena como
producción (lote_base con los arreglos del freno, de C-F35, de C-F33 y de
C-D11); `c6-partes.sh`, en verde (unos 428, 471 y 466 KB); el arreglo, 9
filas «ok:» en unos 2 s (su prueba añade el cargo que Plaid corrige y
después quita), pegado dos veces dice «ya tenía», y sobre el borrador de la
tercera ronda (la misma marca) se para y lo dice; con los de C-F33 y C-D11
detrás, todas las funciones quedan como con el c6 entero; c7, c8, c9, c10,
c15, c16 y c17-pruebas, iguales antes y después sobre esa copia; un CSV de
3,000 filas, igual que antes (1.0-1.3 s en el banco), y una carga de Plaid
que quita 400 cargos (250 de ellos corregidos antes) y manda sus 400
reemplazos, 0.9 s (antes 0.4 s, pero 250 de esos reemplazos se juntaban en
silencio con las copias y no entraban); `pantalla-f12.json`, `-f15` y
`-f16`, capturadas otra vez (`pantalla.js` con `SOLO=f16` y entera: ninguna
en rojo, «Todo en orden»).

Con la quinta ronda: c6-pruebas, 195 de 195 de cero (sobre g16a) y sobre la
cadena como producción (lote_base con los arreglos del freno, de C-F35, de
C-F33 y de C-D11); `c6-partes.sh` con `PLANTILLA=g16a`, en verde (unos 432,
471 y 466 KB); el arreglo, 10 filas «ok:» en unos 2 s (su prueba añade el
cargo que contaba y que Plaid quita con su gemelo ya ignorado: la carga
tiene que avisarlo), pegado dos veces dice «ya tenía», y sobre el borrador
de la cuarta ronda (la misma marca) se para y lo dice; con los de C-F33 y
C-D11 detrás, las 1,037 funciones quedan como con el c6 entero (las huellas
de cuatro vistas no coinciden entre los dos caminos, igual que antes de
esta ronda: no es de aquí); una carga de Plaid que quita 200 cargos cuyo
gemelo del estado de cuenta ya estaba dicho y manda sus 200 reemplazos,
0.37 s en el banco (0.26 s antes: el aviso nuevo mira cada quitado contra
lo que llega); `pantalla-f12.json`, `-f15` y `-f16`, capturadas otra vez.
La simulación al azar de las rondas anteriores no se repitió en esta.

**Los borradores (no llegaron a producción).** La 2026121403 tuvo tres: el
primero (d218638) daba por seguro el gemelo de Plaid dicho «es el mismo»
aunque Plaid lo hubiera quitado; el segundo (260d548) dejaba viva la
corrección de un cargo que Plaid quita y mandaba contestar que no era el
mismo; el tercero (f7f988e) se llevaba también la corrección ya registrada,
y su reemplazo entraba sin marca. La 2026121401 (d0fea04)
DESCARTABA el que ya tenía un gemelo propuesto: si por Plaid llegaba antes
una compra de otra tienda del mismo monto, el gemelo de verdad entraba
después SIN marca. La 2026121402 (78c1ff1) lo arregló para cargas
distintas, pero seguía descartando lo que ya tomó otra fila de la misma
carga (Plaid con la tienda y el video juntos: el video sin marca) y, para el
estado de cuenta, lo dicho «es el mismo» (otra descarga del CSV con otra
fecha u otro texto, o el QFX con otro FITID, entraba sin marca; el de
producción sí la marcaba). Sobre una copia con 1,500 movimientos inventados
(520 pendientes, 200 CSV ya contestados «es el mismo»), volver a cargar los
500 cargos de la tarjeta como CSV con otro texto: el de producción marca
498 y deja 1 sin marca; la 2026121402, 299 y deja 200 sin marca; el de hoy,
499 (el que falta entra ignorado: es de antes del corte). En las escenas de
la revisión (la tienda y el video en una carga de Plaid, o en un CSV; el
peaje de cada día; el CSV con otra fecha o con otro texto y el QFX con otro
FITID después de «es el mismo»), el de hoy marca todos; el de producción y
la 2026121402 dejaban sin marca las tres primeras, y la 2026121402 también
las tres últimas. Una pregunta más, nunca un cargo doble callado.

La marca de lo que ya entró no se toca: es parte de lo que dijo la
importación (la guarda no deja cambiarla, y `fn_banco_verificar` compara
cuántas marcó cada archivo). El c6 de producción marcaba de alguno casi
siempre, pero NO el segundo cargo del mismo monto de una misma carga cuando
el primero se llevaba al único parecido, ni lo de antes del corte: esos
pares pueden estar ya en producción, contando dos veces. Para verlos:
`docs/conta/consultas/2026-12-14-duplicados-csv-plaid.sql` (solo lee; una
sola tabla: el resumen por cuenta; el detalle de cada par —ligados por la
marca (con qué hacer: contestarlo en la Bandeja), resueltos, uno ignorado,
«antes del corte» (uno del 30-sep o antes, que está en la apertura, y el
otro de después, vivo y suelto: puede contar dos veces), «marcado de OTRO»
(uno ligado a un tercero y el otro sin marca: si son el mismo cargo, el sin
marca cuenta de más), SIN LIGAR—; los pares de signo al revés, por si un CSV
de tarjeta se cargó con los cargos en positivo; y los de OTRA cuenta —el
estado de cuenta de una contra Plaid de otra, por si el CSV de una tarjeta
se cargó a la cuenta equivocada—, con su resumen por las dos cuentas y el
detalle cuando son 3 o más). Hay que revisar UNO POR UNO los «marcado de
OTRO», «SIN LIGAR» y «antes del corte». Unos 15-30 ms en el banco sobre
1,500 movimientos.

Pruebas (c6-pruebas, de la 174 a la 180): la 174, el peaje y el seguro; la
175, los dos órdenes y lo que no es el mismo (del mismo CSV, sin marca y con
aviso; del mismo Plaid, sin marca); la 176, cada pieza de la elección por
separado (las palabras antes que el orden en que entraron, que la
distancia y que lo libre; lo libre antes que lo propuesto, por los dos
lados —el otro lado, desde la segunda ronda, con los dos del CSV a días
distintos—; lo dicho por Plaid y lo que ya casó por su id, nunca); la 177,
el gemelo de verdad que llega después de uno que no lo era, en los dos
órdenes; la 178, otra descarga del estado de cuenta de un cargo ya dicho
«es el mismo» (el CSV con otra fecha y con otro texto, el QFX con otro
FITID; lo libre antes que lo dicho; lo dicho a la par de lo propuesto); la
179, el gemelo de verdad en la misma carga (la tienda y el video juntos por
Plaid y en un CSV, el peaje de cada día; lo libre sigue antes; lo seguro de
la carga, nunca); la 180, lo que Plaid quitó (no es gemelo de nadie ni
cuenta como propuesto, por los dos lados), las palabras de 3 letras o sin
letras, y el aviso de antes del corte (a 3 días sí, a 4 no, y no si el de
después ya tiene su gemelo). Con el c6 de producción fallan la 174, la 175,
la 176, la 178 (lo libre antes que lo dicho), la 179 y la 180; con la
2026121402, la 178, la 179 y la 180; con el de hoy, 180 de 180. Y de la
tercera ronda, la 189 (lo que Plaid quita y vuelve a mandar: en otra carga,
en la misma y en el otro orden; el propuesto y el dicho quitados, libres
otra vez; el marcado de uno que se quita, o de uno registrado y quitado,
libre; lo quitado no se traga al del estado de cuenta, y el mismo CSV
sigue repetido; el reemplazo con la misma fecha y texto, limpio; el del
estado de cuenta no se marca de uno registrado y quitado; «es el mismo» que
uno quitado, MX008, y sí cuando el quitado se dijo «es el mismo» que otro
vivo) y la 190 (las palabras de cuatro letras; el gemelo de antes del corte
se ofrece al que llega después, por los dos lados). Con el c6 de
producción fallan también la 189 y la 190; con la 2026121402 y con el
primer borrador de la 2026121403, la 189; con el segundo, la 191 y la 192;
con el tercero, la 193 y la 195; con el de hoy, 195 de 195.
Veinticuatro mutaciones de esta ronda (sin lo quitado en cada sitio donde
se mira —el descarte de lo dicho por Plaid, el orden por los dos lados, el
paso 2, 3 a y 3 b—; solo la marca o solo lo de esta carga, donde hacen
falta las dos; lo quitado tampoco del mismo camino en el paso 2; palabras
de 5 letras; sin lo de antes del corte; sin lo ignorado; el freno de «es el
mismo» quitado, sin seguir al dicho, o también al decir que no; lo dicho
descartado también para el estado de cuenta): cada una pone en rojo la
176, la 178, la 189 o la 190. Dieciocho
mutaciones de la importación (sin las palabras, palabras de 3 letras,
palabras sin letra, lo libre después de la distancia, sin lo tomado en la
carga como propuesto, lo tomado en la carga descartado, sin el descarte de
la repetida de la carga, lo dicho descartado siempre, lo dicho como libre,
lo dicho detrás de lo propuesto, lo ignorado como gemelo, el propuesto que
Plaid quitó por cada lado, sin el descarte por id, lo dicho por Plaid
ofrecido, el aviso de antes del corte a 4 días o sin mirar el gemelo, y el
mismo CSV marcado otra vez): cada una pone en rojo una prueba (la 175, la
176, la 178, la 179 o la 180, por su caso). c7, c8, c9, c10, c15, c16 y
c17-pruebas, iguales sobre la copia con volumen antes y después del arreglo
(la 25 de c8, la 35 de c9 y la 24 de c16 salen en rojo en las dos: son de
la copia, no de esto). El arreglo
`docs/conta/arreglos/2026-12-14-duplicados-csv-plaid.sql` (9 filas «ok:»,
unos 2 s en el banco; desde la tercera ronda lleva las DOS funciones, la
de la importación y `fn_banco_duplicado`, y su prueba quita y vuelve a
mandar un cargo de Plaid) deja la base igual que el c6 entero (las definiciones
y permisos de todas las funciones de `public`, las huellas del banco y del
libro, y los movimientos, iguales; solo la hora del sello cambia); pegado
dos veces dice «ya tenía»; sobre el primer borrador de la 2026121403 (la
misma marca, sin lo de lo quitado) se para y lo dice; sobre los borradores 2026121401 y 2026121402,
sobre el c6 del 3-dic, sobre uno con huellas tocadas o con la marca y la
función que no casan, se para con un error sin tocar nada (sus mensajes ya
no nombran funciones). Las partes, otra vez con el partidor (unos 403, 439
y 438 KB); `c6-partes.sh`, 68 de 68. `pantalla-f12.json`, `-f15` y `-f16`
se volvieron a capturar con este c6 (solo cambian las huellas de sus capas,
los ids y lo que depende del reloj); `pantalla.js` con `SOLO=f16`, 192 en
verde; entera, 1.591 en verde y ninguna en rojo («Todo en orden»).

### C-F33 (14-dic): quién paga por un cliente

El cobro de un cliente a veces llega con el nombre de OTRA empresa (la del
cliente, o alguien que paga por él) y el banco no nombra a nadie que la app
conozca. Si su factura era la única por ese monto, la propuesta ya la
ofrecía; con dos facturas abiertas del mismo monto (de dos clientes), no
había con qué saber cuál era, ni dónde decir «este pagador es este
cliente». Ahora (c6, marca 2026121404):

- **La tabla `banco_pagadores`** (1.2c): el nombre como lo escribe el banco
  (normalizado como la descripción: mayúsculas, sin puntuación) y la obra
  de la factura que Edgar tenía delante; con ella van las demás obras de su
  mismo cliente (`proyectos.cliente`, como esté al proponer). Un depósito
  nombra a un pagador si trae TODAS sus palabras, enteras. No se borra: se
  quita con su motivo (y queda), y decirlo otra vez es otra fila (una viva
  por pagador y obra). La escribe el dueño por la API con
  `fn_banco_pagador_alta` y `fn_banco_pagador_baja` (INVOKER, no SECURITY
  DEFINER: con su sesión y sus dos policies del dueño, la de añadir y la de
  cambiar); la guarda (1.11) solo deja la fila con la marca de su función,
  y nunca borrar. El equipo no la ve (0 filas) ni la escribe; anon, nada;
  `fn_banco_control` la vigila como a las demás (sus tres policies del
  dueño, y ningún permiso de más).
- **La propuesta** (`fn_banco_pagador_proponer`, encima de la de siempre,
  solo en depósitos del banco que esperan): si lo manda un pagador dicho,
  lo de su cliente POR EL MONTO EXACTO —una factura (o varias) cobradas por
  lo que deben enteras, su cuenta por cobrar o su retención, sin comisión;
  o su cobro anotado, sin comisión ni «corrige»— pasa al lugar de la
  primera opción de su clase, marcado `"pagador": true`, y la propuesta
  lleva `pagador: {alias, exacta}` y una frase («Me dijiste que «X» paga
  por Y: lo suyo por este monto exacto va primero (si es eso, elígelo; nada
  se registra solo).»; si nada suyo cuadra justo: «… míralo bien antes de
  elegir.»). «Parte de la factura» cobra el depósito, no la factura: no es
  exacto y no se mueve. NADA SE REGISTRA SOLO por esto: lo que casaba solo
  (el cruce exacto con el libro) sigue igual, con pagador o sin él.
- **La pregunta** (`pagador_ofrece`): sin pagador dicho, en un depósito
  «sin cobro» que cuadra justo con UNA sola factura abierta (entera, una
  sola), cuya obra y cliente el banco no nombra (ninguna palabra suya de 4
  letras o más, fuera de las de empresa como HOLDINGS o SERVICES), y cuya
  descripción trae un nombre (`fn_banco_pagador_de`: la primera tira de
  palabras que no son del banco —ZELLE, PAYMENT, FROM, ORIG CO NAME, ACH…—;
  nada en un depósito remoto, de cajero o de cheque). Con dos facturas del
  mismo monto, con una parte, o si el banco ya nombra al cliente, no sale.
- **La firma** de los depósitos lleva lo de `banco_pagadores` (cuántos,
  vivos y la última hora): decirlo o quitarlo hace que el siguiente
  «Casar» rehaga los depósitos que esperan.
- **La pantalla** (`js/conta.js`, en la tarjeta del depósito de la Bandeja
  nueva y en la de antes): «¿«X» paga por Y?» con su nota («Este depósito
  cuadra justo con la factura #N de Y (obra), pero el banco no nombra a Y:
  lo manda «X». Si me dices que sí, lo recuerdo… El cobro lo sigues
  confirmando tú.») y «Sí, paga por Y»; y, dicho, «Me dijiste que «X» paga
  por Y.» con «Ver lo suyo por este monto» (abre «Más opciones» y la
  opción marcada) y «No, «X» ya no paga por Y» (pide el porqué). En la
  Bandeja nueva, sin el código del teléfono, los botones salen apagados,
  como los demás de su tarjeta. `pantalla.js` con
  `SOLO=cf33`: las dos Bandejas a 1280 y a 390, el error, el sí, el «Ver»,
  el quitar con su porqué, sin desbordar a 390 y botones de 44 px.

Pruebas (c6-pruebas, de la 181 a la 185; ver la tabla de arriba): con el
c6 de C-F35 (2026121403) fallan las cinco (no existe `fn_banco_pagador_alta`);
con el de hoy, 185 de 185 (sobre c1-c4 y c6; sobre la cadena entera como
producción —el c6 de producción, el arreglo de C-F35 y este—; y sobre las
tres partes). Sus montos son de más de un millón: sobre una copia con 150
facturas abiertas, con montos de miles, una factura de verdad más grande
que el depósito se ofrecía como «parte de la factura» y llenaba la lista
(la 182 a la 185 en rojo); con estos, en verde (en esa copia la 108 sale
en rojo con el c6 de antes y con este: es de la copia).

El arreglo `docs/conta/arreglos/2026-12-14-pagador-cliente.sql` (encima de
la 2026121403; **6 filas «ok:»**, unos 2 s en el banco): la tabla, su
guarda y sus triggers, su RLS y sus policies, las funciones nuevas y las
que cambian (la guarda, la firma, la propuesta, las huellas y el control),
la marca, los comentarios y el sello. Deja la base igual que el c6 entero
(funciones, comentarios, tablas, columnas, restricciones, índices,
policies, triggers, permisos, vistas, huellas del banco y del libro; solo
la hora del sello cambia), sobre la cadena como producción (c1-c4, el c6
de producción 2026120901, c7 a c18, el arreglo de C-F35 y este). Pegado
dos veces dice «ya tenía». Sobre el c6 del 9-dic, sobre el del 3-dic, con
una función del banco tocada, con una tabla ajena del mismo nombre, o con
la marca de antes y la propuesta de este, se para con un error sin tocar
nada. Su prueba en la base (dos obras y dos facturas de prueba del mismo
monto, que se deshacen) pone en rojo un arreglo sin el orden de lo exacto,
sin mirar la factura entera, o sin las palabras de la obra; si la base no
deja crear esas obras, lo dice en su fila y no se para. c7, c8, c9, c10,
c15, c16 y c17-pruebas, iguales antes y después del arreglo (la 25 de c8,
la 35 de c9, la 24 de c16 y nueve de c7 salen en rojo en las dos: son de
la copia).

El tiempo, sobre esa copia con 1.502 movimientos inventados (552 por
casar: 500 depósitos y 52 cargos; 150 facturas abiertas, la mitad con el
monto repetido de a dos) y 15 pagadores dichos: «Casar» de lo pendiente,
1,5 s con el c6 de antes y con este; cada depósito por su cuenta
(`fn_banco_casar`, como al abrirlo), de 47 a 55 ms de media con este y 47
ms con el de antes (el que más, 78-101 ms frente a 72). Salieron 75
depósitos con su pagador (7 con algo suyo exacto, primero) y 27 preguntas;
ninguno se registró solo.

Las partes, otra vez con el partidor (414, 454 y 449 KB); `c6-partes.sh`
sobre la copia como producción, 68 de 68 (con c6-pruebas en las partes,
185 de 185). `pantalla-f12.json`, `-f15` y `-f16` se volvieron a capturar
con este c6 (solo cambian las huellas de sus capas, los ids y lo que
depende del reloj); `pantalla.js` con `SOLO=cf33`, en verde; entera, 1.630
en verde y ninguna en rojo («Todo en orden»).

Lo que queda para la Bandeja nueva (c17, la otra mitad): su recomendación
todavía no mira `pagador`. Con dos facturas del mismo monto pregunta cuál
(«varias»), aunque la de su cliente ya va primero y marcada en las opciones
del banco; la tarjeta enseña «Me dijiste…» y «Ver lo suyo por este monto».
Y la lista del banco lleva hasta 6 opciones: con 6 facturas o más del mismo
monto exacto, la del pagador podría quedar fuera. **(Hecho en la
integración del 14-dic, c17 de la marca 2026121404: la tarjeta recomienda
lo suyo —ver «Integración del 14-dic».)** Lo de las 6 opciones sigue igual.

### C-D11 (14-dic): la tarjeta que corta a mitad de mes

El cierre (c9, la fila 50) pide cada cuenta conciliada y confirmada al
último día del mes, y una tarjeta corta su statement a mitad de mes (el 21,
el 22): Edgar tiene el saldo del corte, no el del 31. Ahora (c6, marca
2026121405), en Conciliar, «¿Corta a mitad de mes? Saldo del corte + lo que
pasó después»:

- **El cálculo** (`fn_conciliacion_corte`, interna: sin grant a la API):
  el saldo al fin de mes es el del statement del corte (el estado de cuenta
  con saldo que se elige, o el último del banco —OFX— de los 45 días antes,
  o la fecha y el saldo escritos) más cada movimiento de la cuenta después
  del corte y hasta esa fecha (`fn_conciliacion_corte_tramo`): también lo
  ignorado (el banco lo cobró: está en su saldo); no lo dicho «es el
  mismo», lo que el banco borró o Plaid quitó, ni lo de un archivo
  retirado. En una tarjeta, como lo dice el statement (lo que se debe): las
  compras lo suben y las devoluciones y los pagos lo bajan. Devuelve la
  lista, cuántos, la suma, el saldo, el porqué y el documento que quedarán
  escritos, y los estados de cuenta para elegir. No se puede usar («puede»
  false y «falta» en llano) si lo importado de la cuenta no llega a esa
  fecha, si un movimiento de esas fechas es un posible duplicado sin
  contestar, si el estado de cuenta del banco del día del corte dice otro
  saldo que el escrito, o si el del banco del mismo fin de mes dice otro
  que el calculado (entonces vale ese). Un lote (Plaid, CSV) con otro saldo
  ese día es solo un aviso. El corte va antes de la fecha y a 45 días o
  menos (22023 si no).
- **Ninguna función nueva para la API ni SECURITY DEFINER nueva**:
  `fn_conciliar` (la misma, con su firma y sus permisos) recibe
  `{"desde_corte": {…}}` en vez del saldo. Con `"solo_calcular": true` no
  escribe nada ni pide candados (la pantalla lo enseña antes) y dice en
  «falta» si la de esa fecha ya está confirmada o va detrás de una
  confirmada. Sin él, lo usa: el saldo del statement es el calculado, con
  `saldo_motivo` y `saldo_documento` ya escritos (no hace falta el SQL
  Editor) y el cálculo en la columna nueva `conciliaciones.desde_corte`
  (cada movimiento con su id, fecha, monto y descripción en corto, y la
  huella de ese tramo): PROVISIONAL. Escribir después otro saldo, a secas,
  lo quita (con el motivo y el documento); el mismo, no.
- **Lo que pasa después.** `fn_conciliacion_recalcular`: si el banco trae
  otros movimientos de esas fechas que los del cálculo (llegó un cargo que
  no estaba, se dijo «es el mismo», Plaid quitó uno), lo dice (aviso y
  «falta») y no se confirma hasta calcularlo otra vez (cuenta en
  `n_pide_motivo`). `v_conciliacion` trae al final `saldo_motivo`,
  `saldo_documento` y `desde_corte` con su estado: `provisional`;
  `confirmado` (el statement siguiente —el primer saldo del banco después
  del fin de mes: un estado de cuenta OFX, o el corte de una conciliación
  posterior hecha desde su corte— menos lo que el banco trajo de aquí a él
  da este mismo saldo); `no_cuadra` (da otro, `fin_segun_siguiente`); o
  `cambio` (el tramo ya no es el del cálculo: `n_ahora`, `saldo_ahora`).
  La vista cuenta el tramo en SQL llano, como la función.
- **No decide si un mes se cierra con una conciliación provisional**: se
  confirma como cualquier otra y la fila 50 de c9 la cuenta (confirmada,
  normal, al último día o después). c9 no cambió. Tampoco pone nada en rojo
  en el control del banco si el statement siguiente no cuadra con una ya
  confirmada: lo dice la conciliación. Las dos cosas las decide Edgar.
- **La pantalla** (`js/conta.js`, `css/conta.css`): en Conciliar, debajo
  del formulario, el botón abre el cálculo para la cuenta elegida al último
  día del mes de su último statement (si ya pasó): el saldo de ese día, de
  dónde sale (el statement del corte y lo de después, con su signo), la
  lista, el porqué que quedará escrito y «Usar $… al …»; «El statement del
  corte» elige entre los estados de cuenta con saldo o «Lo escribo yo» (la
  fecha y el saldo, tal cual: los lee la base). En la conciliación, «Saldo
  desde el corte» con su estado y su porqué, la lista plegada y «Calcular
  otra vez desde el corte» (el principal cuando cambió); en la lista, la
  marca «desde el corte». `pantalla.js` con `SOLO=cd11` (lo que contesta la
  base, sacado del banco con el guion de la 186: `CD11_BANCO`), a 1280 y a
  390 px.

Pruebas (c6-pruebas, de la 186 a la 188; ver la tabla de arriba): con el
c6 de C-F33 (2026121404) fallan las tres (MX005: el saldo no es un monto);
con el de hoy, 188 de 188 (sobre c1-c4 y c6, y c6 pegado dos veces con las
cuatro suites; sobre la cadena como producción —lote_base con los arreglos
del freno, de C-F35, de C-F33 y este—). Las mutaciones del c6 (contar lo dicho
«es el mismo», no contar lo ignorado, contar lo quitado, sin mirar hasta
dónde llega lo importado, sin el posible duplicado, sin el «cambio» al
recalcular, la vista sin lo quitado o con lo dicho, sin el motivo, otro
saldo que no quita lo del corte, el signo de la tarjeta, sin el estado de
cuenta del corte, el «confirmado» sin mirar el statement siguiente): cada
una pone en rojo la 186, la 187 o la 188.

El arreglo `docs/conta/arreglos/2026-12-14-tarjeta-corte.sql` (encima de la
2026121404; **6 filas «ok:»**, unos 2 s en el banco): la columna, las dos
funciones nuevas, la que recalcula y `fn_conciliar`, la vista con sus
permisos, la marca, los comentarios y el sello, tal cual c6. Deja la base
igual que el c6 entero (funciones con sus permisos y comentarios, columnas,
restricciones, índices, policies, triggers, vistas y sus permisos, huellas
del libro; de las del banco, solo cambian las de las otras cuatro vistas
que el c6 entero rehace, por sus oid). Pegado dos veces dice «ya tenía».
Sobre la 2026120301 y la 2026121403, con una función del banco tocada, con
una columna `desde_corte` ajena o con una vista ajena que lee
`v_conciliacion`, se para con un error sin tocar nada. Su prueba en la base
(una tarjeta de prueba, ····9994, con su statement y lo de después, que se
deshace) pone en rojo un arreglo con el signo cambiado, sin el «cambio» al
recalcular, sin el motivo o con la vista sin su estado; si la base no deja
crear la tarjeta de prueba, lo dice en su fila y no se para. c7, c8, c9,
c10, c15, c16 y c17-pruebas, iguales antes y después del arreglo (las que
salen en rojo en las dos son de la copia).

El tiempo, sobre esa copia con 1,520 movimientos inventados (1,442 por
casar: la Bandeja muy atrasada) y una tarjeta de prueba con dos statements
y lo reciente, como el dueño por la API (tope de 8 s): solo calcular al
30-nov (74 movimientos después del corte), 12-17 ms; usarlo (con
`fn_banco_sanar` y 516 partidas sin casar), 110-170 ms; recalcular, 35 ms;
`v_conciliacion`, 3-4 ms. Cuadrar a secas el banco ese día, 115-127 ms. En
producción, varias veces eso: lejos de los 8 s de la API.

**Rehecho en la integración del 14-dic (sigue sin pegarse).** La primera
versión no rehacía `v_banco_saldos`: esa vista lee cada conciliación
entera (`c.*`, en dos subconsultas) y, con la columna nueva, la c6 entera
la rehace con `desde_corte` dentro y el arreglo la dejaba sin ella (la
comparación de la base que deja la cadena de arreglos con la que deja la
c6 entera lo encontró; la pantalla no la leía, pero la base no era «la de
la c6 entera»). Ahora el arreglo la rehace también (sección 4b, `create or
replace`: sus columnas no cambian, sus permisos y su comentario se quedan)
antes de sellar. Sigue con sus 6 filas «ok:» y su «ya tenía» al pegarlo
otra vez. Lo que todavía difiere entre la cadena y la c6 entera son las
huellas selladas de tres vistas (`v_banco_bandeja`, `v_banco_movimientos` y
`v_conciliacion_partidas`): la huella de una vista es el md5 de su árbol
guardado (`pg_rewrite.ev_action`), que lleva los números internos de lo que
lee; la c6 entera borra y rehace esas vistas (números nuevos) y los
arreglos no. Con el mismo texto (`pg_get_viewdef` igual), cada base sella
las suyas y su control sale en verde.

### C-F36 (14-dic): el pago en línea de QuickBooks

Cuando un cliente paga en línea una factura de QuickBooks, QuickBooks la
marca pagada (la app lo sabe: `facturas.pagada`, `cobrada_el`; la casilla no
mueve dinero, c3 punto 10) y uno a tres días después el banco recibe ese
pago ENTERO: «REAL TIME TRANSFER RECD FROM ABA/CONTR BNK-… FROM: Intuit
Payments Inc. REF: …». Por eso el banco no dice el nombre del cliente. La
comisión llega aparte («ORIG CO NAME:INTUIT … CO ENTRY DESCR:TRAN FEE …») y
la suscripción del programa es otro cargo («INTUIT *QUICKBOOKS 800-446-8848
CA»). Antes, la tarjeta del depósito ponía primero la factura más nueva del
mismo monto (no la que QuickBooks marcó pagada), preguntaba «¿quién paga?»
con «RECD» como pagador, y por XFER ofrecía diez botones de cuentas propias
y del accionista; la comisión y la suscripción salían sin ningún botón.
Ahora (c6, marca 2026121406):

- **Qué es qué** (`fn_banco_intuit`, interna): sobre el texto del banco ya
  normalizado, «pago» solo con «INTUIT PAYMENTS INC» (el formato de arriba;
  los otros de Intuit —«QBPAYMENTS DEPOSIT», «INTUIT … DEPOSIT», «INTUIT
  PAYMENTS DEPOSIT», «INTUIT PYMT»— pueden llegar netos de comisión y
  siguen como antes, con la lógica del procesador); «comision» con «TRAN FEE»; «suscripcion» con INTUIT y
  QUICKBOOKS (o QBOOKS, QBO); nada con CAPITAL, FINANCING, LOAN o PAYROLL
  (el préstamo y la nómina de Intuit no son esto).
- **El depósito** (`fn_banco_pago_qb_proponer`, interna, después de la
  propuesta de siempre y antes de la de quién paga): las facturas que
  QuickBooks marcó pagadas entre 10 días antes del depósito y 1 después,
  con saldo abierto. Las del monto exacto (o el monto con su retención) van
  primero, la pagada antes del depósito y más cerca primero; varias, todas
  primero, y la tarjeta lo dice. Ninguna sola: dos o tres que juntas lo
  suman justo (de las 40 más cercanas; hasta 6 combinaciones). Nada: lo
  dice, con las fechas. El texto empieza «Pago en línea de QuickBooks: este
  depósito lo manda QuickBooks Payments, …» y nombra la factura (#número,
  obra) y el día en que QuickBooks la marcó pagada. Si ya hay un cobro
  anotado por ESE monto o algo en el libro que lo explica, ese sigue
  primero y lo dice: el mismo dinero nunca entra dos veces (un cobro
  anotado de otro monto, no: ver la ronda de arreglo, abajo). Sin la pregunta de quién paga
  (`fn_banco_pagador_proponer` no actúa) ni los botones de cuentas propias
  o del accionista (`fn_banco_otro_lado` lo da por tercero). En la propuesta,
  `pago_qb`: `{clase: "pago", resultado: unica | varias | suma | sumas |
  ninguna | cobro, desde, hasta, facturas: [{id, num, proyecto_id, monto,
  pagada_el}]}`.
- **La comisión** (regla R10, antes de la regla del cargo del banco): un
  botón «Comisión de QuickBooks Payments · 6130» (la cuenta de cargos
  bancarios: la de la regla del cargo del banco si el dueño la cambió),
  sin obra; `pago_qb.clase` «comision». **La suscripción**, si la cuenta
  6500 existe y se puede usar: un botón «Suscripción de QuickBooks · 6500»;
  `pago_qb.clase` «suscripcion». Las dos siguen con el motivo «sin_ticket»
  (así c17 las sigue agrupando como hasta hoy: su prueba 51) y nunca entran
  solas: el dueño pulsa.
- **Cuándo se rehace**: la huella de las facturas (`fn_banco_firma`) cuenta
  ahora las marcadas pagadas por QuickBooks y su último día: si QuickBooks
  marca una pagada después del depósito, el siguiente «Casar» rehace la
  propuesta (la 201). `fn_banco_contexto_facturas` da a cada factura pagada
  `qb_el` (el día, en Nueva York) y `metodo`. `fn_banco_pagador_de` ya no
  toma por nombre las palabras del banco «RECD», «ABA», «CONTR», «BNK»,
  «IID» ni «BREF».
- **Nada entra solo**: ni el depósito ni la comisión ni la suscripción se
  casan solos (solo el cruce exacto con el libro y las reglas fijas de
  antes). Ninguna función nueva para la API ni SECURITY DEFINER nueva; las
  cuatro nuevas, sin grant a nadie. La pantalla no cambia (el texto y los
  botones vienen de la base); c17 tampoco (lo que le toca, en el informe;
  hecho en la integración del 14-dic, c17 de la marca 2026121404: ver
  «Integración del 14-dic»).

Pruebas (c6-pruebas, de la 196 a la 201; ver la tabla de arriba): con el
c6 de C-D11 (2026121405) fallan las seis; con el de hoy, 201 de 201 (sobre
c1-c4 y c6; sobre sus tres partes, con `c6-partes.sh`, 68 de 68; y sobre la
cadena como producción —lote_base con los arreglos del freno, de C-F35, de
C-F33, de C-D11 y este—). c7, c8, c9, c10, c15, c16 y c17-pruebas, iguales
antes y después (las que salen en rojo en las dos son de la copia).

El arreglo `docs/conta/arreglos/2026-12-14-pago-en-linea.sql` (con las
funciones de la c6 tal cual; encima de la 2026121405; **6 filas «ok:»**, unos 1.5-2 s en el banco): las
cuatro funciones nuevas y las ocho que cambian, con sus permisos, la marca,
los comentarios y el sello. Deja la base igual que el c6 entero (funciones,
permisos, comentarios, tablas, policies y triggers; solo cambian las huellas
de las cuatro vistas que el c6 entero rehace, por sus oid). Pegado dos
veces dice «ya tenía». Sobre otra marca (la 2026120301, la 2026121404) dice qué pegar; con una
función del banco tocada o una que falta, se para con un error sin tocar
nada. Su prueba en la base comprueba lo que se lee del texto del banco (ni
el préstamo ni la nómina de Intuit) y la propuesta de un depósito de
QuickBooks, del mismo monto por Zelle, de una comisión y de una suscripción
de prueba, en la primera cuenta de banco y en memoria: no guarda nada; sin
cuenta de banco, lo dice en su fila.
Ojo, de antes y no de este arreglo (ya arreglado en la integración del 14-dic: ver C-D11): el de C-D11 no rehízo `v_banco_saldos`
después de su columna nueva, y la vista de una base con ese arreglo no es
la del c6 entero (le falta `c.desde_corte`); la c6 entera la rehace.

El tiempo, sobre la copia como producción con 1,499 movimientos inventados
(549 por casar, 463 depósitos; 150 facturas, 38 marcadas pagadas por
QuickBooks; 39 depósitos de QuickBooks, 31 comisiones, 5 suscripciones),
como el dueño por la API (tope de 8 s): el arreglo, 1.6 s. «Casar» de cero
hasta terminar, 5 llamadas antes y después (3.2-5.7 s cada una, con el
banco cargado por otros). Justo después del arreglo, «Casar otra vez»: una
llamada de 2.1 s que rehace las propuestas que le caben en su tope (26 a
37, las más nuevas primero); las demás se quedan con la de antes hasta el
siguiente «Casar» o hasta abrirlas (como con cada marca nueva). Por
depósito, los de QuickBooks 609 ms de media antes y 599 ms después (el que
más, 949 ms); los otros, 37 y 40 ms. Esos 600 ms ya estaban: son las
combinaciones de tres facturas de la propuesta de siempre del procesador
(neto de comisión), no lo nuevo. Después: 34 con una sola factura, 2 con
la suma, 3 sin nada; las 31 comisiones con su botón a 6130 y las 5
suscripciones a 6500; 0 casados solos.

**Ronda de arreglo (14-dic, la misma marca 2026121406; nada de esto había
llegado a producción).** Lo que encontró la revisión, y cómo queda:

- **El pago de QuickBooks casaba solo como un pase entre cuentas propias.**
  En el borrador, `fn_banco_otro_lado` devolvía el pago sin nombrar a nadie,
  y lo que junta dos mitades (`fn_banco_lados`: R3 y R1 en «Casar») lo
  tomaba por un «DEPOSIT» a secas: con un pase de la reserva «TO CHK
  …» por lo mismo a 10 días o menos, R3 casaba SOLOS el pago del cliente y
  el pase (y R1, con un pase ya confirmado «A …»); con el depósito de
  verdad del pase también pendiente, no casaba ninguno. Ahora el pago
  **nombra a «QuickBooks Payments»** (y por XFER es «transferencia»), como
  antes de C-F36 nombraba lo que dijera el banco: no casa solo con nada
  de eso, y el pase de verdad casa con su depósito (la 202).
- **Un cobro anotado de otra factura y otro monto le quitaba el primer
  lugar** a la factura que QuickBooks marcó pagada, y la tarjeta decía, en
  falso, «ya hay un cobro anotado que lo explica … el mismo dinero dos
  veces». Ahora «lo ya registrado» es solo lo de ESTE monto (el cobro
  anotado del mismo monto, varios que lo suman justo, el que la app
  registró con este depósito, lo del libro que casaría). El cobro de otro
  monto («corrígelo») va detrás de la de QuickBooks, y el «neto de …
  de comisión», al final; la de QuickBooks pide su nota mientras ese cobro
  siga libre (`fn_banco_cobrar` la exige) y el texto lo dice; `pago_qb`
  dice «unica» (la 203 y la 204).
- **Lo que se lee del banco**: el pago en línea es lo que manda «Intuit
  Payments Inc.» (con su INC); «INTUIT PAYMENTS DEPOSIT» sigue como el
  depósito de un procesador. Probado aparte: ni el préstamo ni la nómina
  de QuickBooks son la suscripción, la que dice que se cobró por QuickBooks
  va primero entre iguales, y el día es el de Miami en los dos bordes de
  la ventana (la 205).
- **El día que se nombra** es `cobrada_el`: cuando la app SUPO que estaba
  pagada (la vuelta de la rutina de QuickBooks que la vio pagada, dos al
  día; o una marca a mano), no el día que dice QuickBooks. Suele ser el
  mismo o el siguiente; el borde de «1 día después» cuenta con eso (si la
  rutina dejara de pasar unos días, la factura caería fuera de la ventana y
  la propuesta diría que no encuentra ninguna).
- **El tiempo.** En el pago en línea ya no se prueban los lotes del
  procesador netos de comisión (dos o tres facturas): llega entero. Era
  casi todo su tiempo: por depósito de QuickBooks, 554 ms de media antes y
  **4-5 ms** ahora (el que más, 913 → 10 ms), con las mismas propuestas (34
  con una factura, 2 con la suma, 3 sin nada). «Casar» de cero, como el
  dueño por la API (tope de 8 s), con el banco cargado por otros: antes 6
  llamadas de 5.1-5.8 s; ahora **una** de 4.8 s. Y la firma de las
  facturas solo cuenta las marcadas pagadas que caen en la ventana de un
  pago de QuickBooks que espera (la 206): marcar una lejos de todos no
  rehace nada (después de marcar una así, el «Casar» siguiente: antes
  rehacía las propuestas y tardaba 2.0 s; ahora 0 propuestas, 0.9 s). La
  firma cuesta unos 2 ms más por «Casar» (de 0.6 a 2.5 ms).
- **Sin cambiar** (anotado para después): dos pagos de QuickBooks del mismo
  monto con una sola factura marcada proponen los dos esa factura (los dos
  «unica») hasta que se acepta uno; entonces el otro dice «ninguna». La
  tarjeta no avisa de que otro depósito propone lo mismo: saberlo pediría
  mirar los demás movimientos en la firma de cada uno.

Pruebas (c6-pruebas, de la 202 a la 206): con el c6 del borrador fallan
las cinco (y la 202 enseña el casado solo: `xfer=casado/casado
credit=casado/casado … r1=casado`); con el de hoy, **206 de 206** sobre
g16a (de cero), sobre sus tres partes (`c6-partes.sh` con
`PLANTILLA=g16a`: 68 de 68) y sobre la cadena como producción con el
arreglo. Mutaciones que antes no se veían: sin el desempate por cómo se
cobró, sin la regla de CAPITAL/FINANCING/LOAN/PAYROLL o con el día en UTC,
la 205 sale en rojo. c7, c8, c9, c10, c15, c16 y c17-pruebas, iguales
sobre la cadena con el arreglo del borrador y con el de hoy (las que salen
en rojo en las dos son de la copia). La 53 (el tiempo de un archivo de
3,000 movimientos) salió una vez en rojo con el banco cargado por otros y
en verde al repetirla: no es de esto.

El arreglo, rehecho con las funciones de la c6 de hoy: **6 filas «ok:»**
(su prueba en la base mira además que el banco dice «QuickBooks Payments»
y no casa como la otra mitad de un pase, y que un cobro de otro monto no
le quita el primer lugar a la factura), unos 1.5 s; pegado dos veces,
«ya tenía»; las funciones, como con el c6 entero (solo cambian
`fn_banco_huellas`, por las cuatro vistas que el entero rehace, y el
comentario del sello del libro). **Encima del borrador** (la misma marca
con las funciones de antes) se para y lo dice («lo que había en la base no
era ni el banco de antes ni el de este arreglo … Pega la c6-banco.sql de
hoy, entera»), sin tocar nada: en producción no está, así que no pasa.
`pantalla-f12.json`, `-f15` y `-f16`, capturadas otra vez (cambian las
huellas de c6); `pantalla.js` entera, 1659 ✓ y 0 ✗, «Todo en orden».

### Integración del 14-dic: los dos carriles juntos, el lote en orden

Los dos carriles de la semana (la Bandeja, c17: C-F29, C-F30, C-F31 y
C-F39; el banco, c6: C-F21, C-F35, C-F33, C-D11 y C-F36) se juntaron en una
rama, y encima se hizo lo que a cada carril le tocaba del otro:

- **La Bandeja (c17, marca 2026121404) usa lo que el banco ya sabe de un
  depósito** (`fn_bandeja_recomendar`; arreglo
  `2026-12-14-bandeja-cobros.sql`). QUIÉN PAGA POR UN CLIENTE (C-F33): con
  `propuesta.pagador.exacta` y UNA opción marcada `pagador`, la tarjeta la
  recomienda (acción «banco» con su número y su huella; porqué «Me dijiste
  que «…» paga por …: es lo suyo por este monto exacto»), también con dos
  facturas abiertas del mismo monto (antes, «varias»: nada); no con dos
  opciones suyas, ni si lo suyo es una factura y además hay un cobro ya
  anotado (de otro) por ese mismo monto (dos lecturas: se pregunta, como
  antes); entre varias cosas del libro por ese monto, la suya. EL PAGO EN
  LÍNEA DE QUICKBOOKS (C-F36, `pago_qb.clase` «pago»): sin las tarifas ni
  el aviso de un procesador (el pago llega entero); «unica» o «suma», la
  opción `pago_qb` (con su nota si un cobro anotado de otro monto sigue
  libre: `pide_motivo`); «varias» o «sumas», se pregunta cuál (`elige`, un
  botón por opción con el número de cada factura y el día en que QuickBooks
  la marcó pagada); «ninguna», el texto de c6; «cobro», la primera (casarlo).
  La comisión y la suscripción siguen como estaban (su grupo y su botón de
  c6, en «Más opciones»). Lo que Edgar deshizo de un depósito así no se le
  propone otra vez (por la huella). Y el freno del banco de un pago de
  QuickBooks que una factura explica ya no dice «un cobro ya anotado que
  explica este depósito» (`fn_bandeja_hacer`: el motivo para el texto).
  Nada entra solo: lo que registra sola la Bandeja son cargos con una regla
  de Edgar; los depósitos, nunca. La pantalla: la caja de quién paga dice
  «Por eso te propongo arriba lo suyo…» y ya no ofrece «Ver lo suyo…»
  cuando la tarjeta ya lo recomienda (`pantalla.js`, escena de C-F33).
  c17-pruebas: la 114 y la 115 (con la c17 de antes fallan la 1, la 114 y
  la 115; se omiten, diciéndolo, con un banco anterior a la 2026121406).
- **La obra de la visita en el texto del banco** (` Obra propuesta: …`, en
  lo que c6 escribe de un cargo de un prestamista, un seguro o una
  suscripción): no se tocó en c6. La pantalla (`bnSinVisita`) y el
  contexto del «Dímelo» ya la quitan donde la Bandeja dice por qué no
  propone la obra (C-F29, segunda revisión); hacerlo en c6 pediría repetir
  allí lo que decide c17.
- **El arreglo de C-D11 rehecho**: ahora rehace `v_banco_saldos` (ver
  C-D11). **c6-pruebas** guarda y confirma su resultado antes de enseñarlo,
  como las cinco de C-F39 (es la que más tarda en el banco después de la
  c9: unos 50-58 s): cortada como el SQL Editor a los 12 s
  (`editor-cortado.py`), la corrida siguió y dejó `pruebas.c6_resultado`
  con 206 de 206.

**El lote, en orden** (la tabla de §0): sobre la copia que imita la
producción (lote_base con el lote del 9-dic pegado, banco y Bandeja de la
2026120901), los ocho entran en verde (1,5-1,9 s los del banco, 0,1-0,2 s
los de la Bandeja), en ese orden y con la Bandeja primero; y la base que
dejan es la misma que la de pegar la c6-banco.sql y la c17-bandeja.sql
enteras sobre la misma copia: todas las funciones (cuerpo, permisos,
comentario, SECURITY DEFINER), vistas, tablas, índices, policies,
triggers y restricciones iguales (2,807 objetos), salvo `fn_banco_huellas`
y los comentarios del sello (lo sellado de tres vistas que la c6 entera
rehace: ver C-D11). Antes de rehacer el arreglo de C-D11 también salía
`v_banco_saldos`. Pegados otra vez, cada uno se para o dice «ya tenía» como
dice la tabla; el 08 sin los de la Bandeja debajo para con MX000.

**Las suites, de cero** (c1-c18 con los archivos de hoy, el Vault simulado):
c2 83/83, c3 147/147, c4 116/116, c6 206/206 (50 s), c10 84/84, c11 66/66,
c12, c13 y c14 48/48, c15 71/71, c17 115/115, s1 8/8. En rojo, igual con
las capas de antes de la semana (de cero, en el mismo orden): c7 (9),
c8 (1, la 25), c9 (1), c16 (1, la 24: el costo por obra sin obras sale «—»
y c10 dice 0.00), c18 (2) y p1 (1): son de una base hecha de cero así, no
de esta semana. **Sobre la copia como producción con el lote**: c2 83, c3
147, c4 116, c6 206, c8 39, c9 41 (165 s), c10 84, c11 66, c12 48, c13 48,
c14 48, c15 71, c16 63 y 6 omitidas, c17 115, c18 15 y p1 46: ninguna en
rojo. `pantalla.js` entera: 1,684 ✓ y 0 ✗, «Todo en orden» (con
`pantalla-f19.json` capturada otra vez: cambió la c17). Y `c17-volumen.sh`
con la c17 de hoy (sobre la base de cero): «TODO BIEN»; leer por partes con
el reloj de producción, 390 pendientes en 3 llamadas (la peor de 320 ms),
1,011 en 9 (la peor de 538 ms, 2,5 s entre todas) y la Bandeja de un cierre
(903) en 15 (la peor de 594 ms, 5,1 s entre todas); con el reloj de
fábrica, 608 ms y 1,5 s; las tiendas, 128 de 128 con su obra; y
c17-pruebas 115 de 115 sobre la Bandeja llena (80 s).

### Integración final del 15-dic: la semana 3 con la lentitud (lote 1)

La rama de la semana 3 con los dos lotes de la lentitud (la base: B1 y B2;
la pantalla: P1, P2, P3, P4 y P7) juntos, y lo que cada uno pedía del
otro:

- **Lo que una respuesta cambia en OTRAS tarjetas (P1 con la semana 3).**
  Con P1, después de contestar se piden al momento solo los hermanos (la
  misma contraparte), y la relectura de la calma no vuelve a pedir las
  demás si la lista del banco no cambió. Lo que registra varias cosas o
  cambia lo de otros lee la Bandeja ENTERA: «Aplicar a los que esperan»
  (C-F31) y decir o quitar quién paga por un cliente (C-F33; si Edgar ya
  salió de la Bandeja, se lee entera al volver). Y lo que toca una obra o
  cobra una factura pide al momento, con los hermanos, las tarjetas de
  otros comercios que proponen esa obra (C-F30: el tope mira lo gastado en
  ella; también cada parte de «Repartir entre obras») o que ofrecen cobrar
  esa factura (C-F36: el pago de QuickBooks y «¿cuál cobró?»; `bnTocadas`
  en `js/conta.js`). Lo que solo lee de la semana 3 y sale sin que Edgar lo
  pida hace cola con las demás lecturas (P4, `rpcLee`): lo que la base dice
  de las partes mientras se escriben (C-F30). Lo que abre un toque de Edgar
  sale directo, como «Usar …» y «Así es», que escriben: la caja de
  «Material en bodega» (revisión) y el cálculo desde el corte de «¿Corta a
  mitad de mes?» y su «Calcular» (C-D11, segunda revisión). Escena nueva
  de `pantalla.js`: `SOLO=int15` (la corrida entera también la llama): la
  obra y el reparto, lo que no toca nada, la tarjeta del pago de QuickBooks
  (la píldora, un botón por factura con el día en que QuickBooks la marcó
  pagada, la recomendada con su porqué, la que no tiene ninguna, y en el
  teléfono), «Aplicar a los que esperan» (cada tarjeta a la vista igual que
  la base, también pasada la calma), decir y quitar quién paga (ninguna
  tarjeta se queda con «Me dijiste que…») y la cola. Con el `conta.js` de
  la rama antes de esto fallan 5 de esas comprobaciones; con P1 «solo los
  hermanos» en «aplicar» y en quién paga, fallan las 4 de esos dos casos.
  En la escena de f19, la decisión por grupo de Home Depot (a la obra de
  cada día) pide ahora, en la lectura de la franja, la tarjeta de los
  permisos del condado, que propone esa misma obra (antes iba sin
  tarjetas). `pantalla-f12.json`, `-f15.json` y `-f16.json` capturadas otra
  vez (cambiaron c6 y c10: solo su línea de huellas).
- **Quitar quién paga rehace ya lo que lo nombraba (C-F33).**
  `fn_banco_pagador_baja` llama a `fn_banco_casar` con cada depósito
  pendiente cuya propuesta aplicaba ese pagador (`propuesta.pagador.alias`
  con su id), y dice cuántos («rehechas»); también si ya estaba quitado.
  Antes seguían diciendo «Me dijiste que … paga por …» (y la Bandeja lo
  recomendaba con esa razón ya quitada) hasta «Casar otra vez». Sin otra
  marca (nada de esto estaba en producción): va en el mismo arreglo, el
  `2026-12-14-pagador-cliente.sql`, y en las partes de c6. c6-pruebas: la
  207 (con el c6 del 14-dic, y sus huellas selladas, falla solo ella:
  «baja=nada … me_dijiste=2»).
- **B1 y la semana 3.** Ningún archivo de la semana toca las 112 policies
  de B1; las tres de `banco_pagadores` (02) ya van como `(select
  es_dueno())`, en c6 y en el arreglo: pegado el lote, B1 dice «ninguna
  otra policy de public pregunta una vez por fila». **B2**: nada de la
  semana rehace `v_jornal_control`.
- c17-pruebas ya no lleva un nombre de modelo de verdad como dato de prueba
  (`modelo-de-prueba`), y c17 no cita cuántos cargos esperaban en
  producción.

**El lote, en orden (01 a 10)**, sobre una copia como producción hoy:
lote_base con el lote del 9-dic (08 a 18, cada uno en un mensaje como
editor_sql), las 333 policies de public de producción del 14-dic letra por
letra y las 2 que se pusieron después («equipo lee codigos» y «equipo lee
jurisdicciones», SELECT con `true`): banco y Bandeja de la 2026120901, 335
policies, `v_jornal_control` a35c4f58…. Los diez entran con todas sus filas
«ok» (B1: las 112 envueltas, «las otras 226 policies de public no se
tocaron»). Pegados otra vez: el 01, 02, 03, 05, 06 y 07 paran con MX000 «ya
trae este arreglo»; el 04 y el 08 «ya tenía»; el 09 y el 10 «ya estaba»; y
la estructura (3,031 objetos) y los datos (190 tablas, fila por fila)
quedan idénticos. La base que deja es la de pegar enteras c1, c6 (en sus
tres partes), c10 y c17 y después B1, salvo `fn_banco_huellas` y el
comentario del sello del libro (lo sellado de tres vistas, como el 14-dic).
Sobre esa copia: c4 116, c6 207, c9 41, c10 84, c16 63 y 6 omitidas, c17
115; ninguna en rojo. **De cero** (las capas de hoy): c2 83, c3 147, c4
116, c6 207, c10 84, c11 66, c12, c13 y c14 48, c15 71, c17 115, s1 8; en
rojo, las mismas que el 14-dic y por lo mismo (c7 9, c8 la 25, c9 la 35,
c16 la 24, c18 la 11 y la 14, p1 la 42).

**La pantalla**: `pantalla.js` entera, 1,717 ✓ y 0 ✗, «Todo en orden»;
`pruebas/e*.js`, las 20 igual que con 9eba54b (los mismos ✓, ningún ✗).
**El arnés de la lentitud** (`perf/arnes-l1`, fuera del repositorio: la
misma base simulada de 9eba54b —sus capturas, también la f19— para las dos
corridas, servida con el árbol de 9eba54b y con el de hoy), con demora 0 y
1000 ms: las escrituras, el estado final, los avisos y el chat, iguales;
los pedidos, como el lote 1 de la pantalla (arrancar 81→42, la ráfaga de 5
respuestas 101→29, como mucho 4 lecturas de Contabilidad a la vez; con
1000 ms, al volver a la Bandeja se juntaron 6 lecturas, 3 de ellas del
chat, que no hace cola).

**Segunda revisión (15-dic).** (1) La Bandeja nueva que guarda una
lectura entera (`S.bn.datos`, lo ya leído de la franja, lo que se estaba
mirando, las partes pedidas) también es solo de la última: antes pintaba
la última, pero la que llegaba tarde guardaba lo suyo, y el depósito que
se abría volvía a decir «Me dijiste que … paga por…» con su «Así es» ya
quitado (`leerBandejaNueva`, con su número de lectura y el `vale` de
`pintarBandeja`). `SOLO=int15`: la primera lectura la contesta la base AL
PEDIRLA (antes de quitar quién paga) y llega 1,5 s tarde; ni la lista, ni
`S.bn.datos`, ni la caja de lo que recomienda el depósito abierto dicen
«Me dijiste que…» (con el `conta.js` de 5ef0910, en rojo). (2) El cálculo
desde el corte (C-D11) sale directo: lo piden «¿Corta a mitad de mes?» y
su «Calcular»; `SOLO=int15` lo pide con el tope de la cola en 0 (con el
de 5ef0910, en rojo). (3) **Las pruebas sobre la copia con los datos de
verdad** (`conc14_rev_datos` con las 335 policies, la conciliación del
14-dic y el lote): con o sin el lote salían en `false` la 54 de c17, la 26
de c10, la 14 de c9 y 49 de las 66 de c11. La 54 y la 26 chocaban con
datos de verdad que producción también tiene: un recibo que espera en la
bandeja de los puentes, de monto parecido y con una palabra del comercio
en común con la compra de prueba (c6 frena el cargo: no se recuerda y lo
siguiente no entra solo; en producción salió así el 11-dic), y un pago de
verdad del mismo monto a un día del pago de prueba (el banco lo marca
«posible duplicado» y c10 no lo reparte). Cambian solo las pruebas: la 54
aparta sus montos de los recibos de esos días (`pg_temp.b17_libre`) y su
comercio ya no se llama como una tienda de verdad; `c10_cargo` dice «no es
el mismo» cuando el gemelo es de verdad. Sobre la copia como producción,
c17 115 y c10 84; sobre la de los datos de verdad, también 115 y 84. La 14
de c9 y las 49 de c11 son de cómo se arma esa copia: la semilla mete los
recibos y las facturas con sus ids de producción sin mover sus secuencias,
y el id siguiente choca (`recibos_pkey`, `facturas_pkey`; en la emisión,
MX011). Con las secuencias como las tiene producción, c9 41 y c11 66 en
esa misma copia (en producción la c9 salió en verde el 11-dic). c11 no va
en el lote (nada de él la cambia); en la carpeta de Edgar no hay P5.

**Tercera revisión (15-dic).** (1) Una lectura entera de la Bandeja nueva
que se tira porque salió otra después ya no vuelve con las manos vacías:
si quien la pidió la sigue queriendo, espera a la lectura entera más nueva
y vuelve con lo de esa (`leerBandejaNueva` y `bnLeerEntera`, con
`bnEnteraP`); si la más nueva se queda sin señal, lanza lo mismo. Con la
segunda revisión, quien no le pasa `vale` (el Resumen, Movimientos y
`controlarSinRecibo`) miraba `S.bn` al terminar y, la primera vez en la
sesión, la Bandeja nueva parecía sin cargar: el recibo que llegó después
volvía a tapar la página con el rojo de «El control del banco no cuadra»
y su tabla (la Bandeja abierta y, antes de que pinte, el Resumen o
Movimientos). Lo que guarda la última lectura entera sigue como en la
segunda revisión: la vieja que llega tarde no pisa nada, falle ella o
falle la nueva. (2) El error de una página de la que Edgar ya se fue no
se pinta encima de la que está: el Resumen, Movimientos y la Bandeja
miran la página antes de `pintarError`. Antes, el Resumen al entrar y la
Bandeja enseguida pintaba el rojo del Resumen sobre «Cargando…» de la
Bandeja, y el «Sin señal» de una Bandeja vieja salía sobre el Resumen con
un «Reintentar» que se quedaba en «Cargando…». `SOLO=int15` (y la corrida
entera) acaba con `escenaInt15Paginas`, cada caso en su propia sesión: N1
y N2 (de la Bandeja al Resumen o a Movimientos con la red lenta y el
recibo que llegó después), N3 (el Resumen al entrar y la Bandeja
enseguida: ningún rojo, ni de paso), S2a y S2b (la lectura vieja que
llega tarde), N4a, N4b y N4c (el control del banco de la página de la que
se fue, lento y con error) y N5 (la lectura entera más nueva se queda sin
señal mientras el Resumen la espera: «Sin señal» y su «Reintentar» lo
pinta; nunca el rojo del control). Con el `conta.js` de la segunda
revisión fallan 7 (N1, N2, N3, las tres N4 y N5); con el de 5ef0910,
S2a, S2b, las tres N4, N5 y las 2 de la segunda revisión; sin la espera a
la más nueva, N1, N2 y N5; sin lo de la página, las tres N4 y N5; si la
más nueva sin señal volviera sin nada (sin lanzar), N5. `pantalla.js`
entera: 1,728 ✓ y 0 ✗, «Todo en orden». En la carpeta de Edgar, lo
de que no hay P5 dice ahora que el 09 sí escribe de otra forma la regla
de quién ve las facturas (lo mismo, preguntado una vez).

### La lentitud, lote 1 de la base (14-dic)

Del plan de la lentitud. Solo cambian CUÁNTO trabaja la base; lo que
guarda y lo que contesta, igual.

**B1 · `docs/conta/arreglos/2026-12-14-rls-una-vez.sql`.** Las policies
que llaman a `es_dueno()`, `es_activo()` o `auth.uid()` sueltas las hace
Postgres una vez por fila; envueltas en `(select …)`, una vez por
consulta (un InitPlan). Las dos funciones son STABLE y no miran la fila:
la respuesta es la misma. El arreglo lleva la lista de las 112 policies
(67 tablas, 171 llamadas sueltas), sacada de `pg_policies` de producción
el 14-dic con solo lectura: de cada una, su using y su with check de
antes, letra por letra, y los de después (cada llamada suelta —fuera de
cualquier `( SELECT …)`— envuelta; las que ya iban envueltas se quedan, y
no se toca nada con argumentos ni que dependa de la fila). Las 42 de
nómina que marca el asesor de Supabase ya iban envueltas (su
`( SELECT (auth.jwt() ->> 'aal'::text))` lo confunde) y no se tocan; las
3 de `costos_revision` tampoco (ya van dentro de su
`(select coalesce(es_dueno(), false))`). El `01-rls-select-es-dueno.sql`
del banco no servía para producción: llevaba las expresiones del banco
(otros nombres y otras condiciones en varias tablas).
- Antes de tocar nada, cada policy de la lista tiene que estar como el
  14-dic (o ya envuelta), con su cmd, sus roles y su permisiva; si no,
  MX000 con cuál y qué dice, y nada tocado. Después, en la misma
  transacción: cada una igual a su «después»; quitando el envoltorio
  `( SELECT f() AS f)`, su texto es el de antes letra por letra; ninguna
  llamada suelta; las otras 221 policies, iguales; y el dueño y una
  persona activa del equipo cuentan las mismas filas en cada una de las 67
  tablas. Solo hace `alter policy` de las que faltan (pegado otra vez no
  pide ninguna tabla). Avisa, sin tocarla, de una policy nueva que no esté
  en la lista y pregunte por fila.
- `c1-plan-de-cuentas.sql` crea ya las de `cuentas` y `cuentas_historial`
  con `(select es_dueno())` (y no las rehace si ya están así): volver a
  pegarlo no deshace B1. Las demás tablas de la lista no las crea ningún
  archivo del repositorio (vienen de la app; `c8-contador.sql` solo crea
  `asistente_uso` y `asistente_ajustes` en una base que no las tiene).
- En el banco (todas las capas, con las 333 policies de public puestas
  letra por letra como en producción —`perf/` del 14-dic, fuera del
  repositorio—, y el volumen de producción): pegado dos veces, la segunda
  «ya estaba»; con una policy cambiada, una que falta, otros roles o
  `es_activo()` VOLATILE, MX000 y nada tocado; a medias (un c1 viejo
  volvió a poner las de cuentas), solo esas 2; con la app leyendo
  `proyectos`, MX000 por 55P03 y nada tocado. Comprobado aparte, con otro
  programa: las 112 quedan como su «después», normalizadas iguales a las
  de antes, y las 221 idénticas. Las 20 rutas de Contabilidad, idénticas
  con `jq -S` (también con la cuadrilla en uso); c4-pruebas 113/116,
  c6-pruebas 172/173, c10-pruebas 83/84 y c17-pruebas 93/93, igual antes y
  después (las que fallan son las mismas y fallan igual sin el arreglo);
  `pruebas/seguridad/correr.sh` (e37) da lo mismo sin las policies de
  producción, con ellas y con el arreglo (en este banco, 18 de 20 después
  de E37 en los tres casos: la 4 y la 10 chocan con
  `02b-restricciones-produccion.sql`, y no son de esto); los controles de
  las capas (cadena, puentes, banco, estados, Bandeja, jornal, margen),
  iguales.
- CPU como el dueño, con las estadísticas puestas (`analyze`: sin ellas el
  plan no es el de producción y no se ve): `v_contador_bandeja` de unos
  220 a unos 55 ms (`es_dueno()` pasa de 23.462 llamadas a 31; el plan
  de producción es el mismo: «Seq Scan on proyectos po … loops=543 Filter:
  es_dueno()»). Las tablas del arranque del banco son chicas y ahí no se
  ve (cada fila ahorra una llamada a `es_dueno()`).

**B2 · `docs/conta/arreglos/2026-12-14-jornal-control-rapido.sql`.** Rehace
`v_jornal_control` con la de la `c10-costo-obra.sql` de hoy, tal cual:
en su cuadre 60 los patrones válidos se juntan una vez por consulta (una
subconsulta sin correlación) en vez de llamar a `fn_jornal_patron_mal`
por cada cargo pendiente y cada persona. La marca de c10 no sube (lo que
hace el jornal no cambia, y nada pide esa versión): el arreglo se
reconoce por la huella de la vista.
- La vista que hace el árbol de antes (c10 del 9-dic) da la misma huella
  que producción el 14-dic (`md5(pg_get_viewdef(…, true))` =
  a35c4f58e2f8dbfa212cbd0b5a750976, 36.333 letras, security_invoker): el
  arreglo parte de ahí. La nueva, b0940255388405e7c9119ad3e4e3bbfb: la
  misma con el arreglo y con la c10 de hoy pegada entera. (La de
  `perf/sql-probado/04` se escribió desde `pg_get_viewdef` y da otra
  huella, 4b8aa73d…, con la misma consulta: por eso el arreglo lleva el
  texto de c10 y no ese.)
- Antes: si la huella es la nueva, «ya estaba» y no toca nada; si no es
  la de producción, MX000 y nada tocado; sin security_invoker, MX000.
  Después, en la misma transacción: la huella nueva, sus opciones, sus
  permisos, su dueño y su comentario de antes, y el dueño ve exactamente
  las mismas filas, letra por letra.
- En el banco: pegado dos veces (la segunda «ya estaba»); la c10 de hoy
  encima, la misma huella; la de `04` o sin security_invoker, MX000 y nada
  tocado; con la app leyendo la vista, MX000 por 55P03 y nada tocado. El
  patrón ambiguo (`perf/trabajo/jornal_ambiguo.sql`, «PERSONA (UNO|DOS)»):
  las mismas filas antes y después, «casa con 2 personas». Las 20 rutas,
  idénticas (con B1 y sin él); c10-pruebas 83/84 antes y después (la 52
  falla igual en el banco con el c10 de antes); `c10-volumen.sh`, 49 ok y
  ninguna falla, antes y después. CPU de la vista como el dueño: de 79 a
  43 ms, y con la cuadrilla en uso (32 repartos) de 105 a 64 ms;
  `fn_jornal_patron_mal` pasa de 1.548 llamadas a 8.

### La lentitud, lote 3 de la base (20-dic): el control del banco

El 20-dic, en producción, Edgar abrió Contabilidad → Bandeja, el Resumen y
otra vez la Bandeja: la base (la chica, 2 núcleos) se quedó sin CPU unos 25
s y `fn_banco_control` se cortó a los 8 s de la API («La base no contestó
bien · canceling statement due to statement timeout»). Con la base
tranquila ya tardaba de 3 a 4 s, y corre en cada apertura del Resumen y de
la Bandeja. Medido en el banco (17.6; como el dueño desde la app, con los
ajustes del rol `authenticated`), casi todo se le iba en dos sentencias, y
las dos hacen ahora lo mismo con mucho menos trabajo. La marca de c6 no
sube (2026121801): lo que el banco hace y lo que contesta no cambia, y el
arreglo se reconoce por la huella de la función.

**El cuadre «depósitos nunca a ingreso», su segunda parte** (el depósito
clasificado sin motivo que hoy explica un cobro anotado o una factura).
Lo que explica el depósito (dos subconsultas, una de ellas con una suma
por factura) quedaba como filtro de la lectura de `movimientos_banco`, y
Postgres la repetía por cada asiento clasificado antes de mirar si el
asiento era de ese depósito: asientos × depósitos (con el volumen de
producción, 9.720 parejas y 540 ms). Ahora una subconsulta con `offset 0`
saca primero cada asiento con SU depósito: por su llave (el `origen_id`
como uuid cuando está escrito como Postgres escribe un uuid —con RLS, la
comparación como texto de siempre no deja ir por el índice—, además de la
comparación como texto, que sigue), con lo que el «where» pide de los dos; y solo para esos
pares corre lo demás, con todas las condiciones de antes escritas tal cual.
Las mismas filas. Lo único que puede cambiar: con el cuadre en rojo por
varios asientos, el orden de sus frases (nunca llevó `order by`; en las
pruebas salió igual).

**La búsqueda de «lo ajeno»** («protecciones del banco»). Leía el texto de
las 900 funciones de la base (4 MB), hasta seis vueltas, en cada llamada:
unos 230 ms fijos, también en una base vacía. De todo lo que encontraba
(qué funciones leen el banco, directo o por otra), las filas del cuadre
solo usan las SECURITY DEFINER que no son de c6 ni de lo sellado por c2 y
c4. El camino corto empieza por esas (en el banco, 16; casi todas de pocas
líneas), mira con las condiciones de la primera vuelta de antes, letra por
letra, si cada una lee el banco por sí misma, saca a qué otras candidatas
llama (su nombre como palabra entera y «(» en su texto sin comentarios, o
una dependencia: lo que buscaba cada vuelta) y sigue por esas hasta que no
aparece ninguna nueva. Una función lee el banco si lo lee por sí misma o
llama a una que lo lee: es lo mismo que decía la búsqueda de antes de cada
función que el camino corto visita, y las que ninguna SECURITY DEFINER
alcanza no salían en ninguna fila. No guarda ni recuerda nada: mira el
catálogo de ese momento en cada llamada (se descartó recordarlo por
conexión o en una tabla: una protección no se lee de una memoria). La
búsqueda de antes sigue en la función, tal cual, para el único caso en que
comparar nombres en minúsculas no sería lo mismo que buscarlos sin mirar
mayúsculas (un nombre de función con letras que no son a-z, o una base que
pase a minúsculas de otra forma): ahí corre ella. Si una SECURITY DEFINER
alcanza media base, el camino corto lee media base: nunca más que antes
(probado con una que llama al tablero, a la Bandeja y a los estados: 140 ms
contra 274).

- **Lo mismo, comprobado.** (1) `c6-ajeno.sh` (arriba): 108 escenas del
  catálogo, las dos funciones lado a lado, todas las filas iguales; y otra
  vez con el camino corto apagado a mano (la búsqueda de antes dentro de la
  función nueva), iguales. (2) El control entero, como el dueño desde la
  app, antes y después del arreglo, con el md5 de sus filas ordenadas: 17
  períodos × 7 pedidos (todo; lo del Resumen; lo de la Bandeja;
  Movimientos; Bancos; el cuadre suelto; préstamos, prepagados y partidas)
  = 119 llamadas, las 119 iguales en la copia con los movimientos de
  Edgar, en la que es como producción y en una con el volumen de producción
  (1.640 movimientos; esa tiene filas en rojo, y salen iguales). (3) El
  cuadre 52 en rojo a propósito (9 depósitos «clasificados» sin motivo en
  esa copia, 6 con su cobro anotado): las mismas 8 frases, en el mismo
  orden, como superusuario y como el dueño. (4) El propio arreglo pide el
  control antes y después (entero, y como el Resumen y la Bandeja con la
  sesión del dueño) y no se aplica si no coinciden.
- **Las suites**, cada una entera en un mensaje como `editor_sql`, en una
  copia fresca, antes y después (después = con el arreglo), fila por fila
  (número, obtenido y ok): en la copia con los movimientos de Edgar, c6 204
  y 4 omitidas → 205 y 4 omitidas (la 216 nueva), c17 119 de 119, c9 40 de
  41 (la 14 falla igual antes: choca con un recibo de la copia), c10 84 de
  84, c16 66 y 3 omitidas, c4 82, 7 en `false` y 27 omitidas (las mismas,
  con lo mismo); en la que es como producción, c6 208 → 209 de 209, c17
  119, c9 41, c10 84, c16 63 y 6 omitidas, c4 116 de 116. Solo cambian la
  61 de c6 (la huella sellada del banco, que ahora es la de la función
  nueva) y los milisegundos que escribe la 6 de c16. Con la c6 de hoy
  pegada entera en vez del arreglo: c6 209 de 209 y c17 119 de 119 (como
  producción), c6 205 y 4 omitidas (con los movimientos). El arreglo y la
  capa entera dejan las mismas funciones (el md5 de la definición, los
  permisos y el comentario de las 847 de `public`). `c6-partes.sh` con
  `PLANTILLA=g16a`: 68 de 68 (las partes, de unos 441, 493 y 489 KB).
- **El arreglo** (`2026-12-20-control-rapido.sql`), en un mensaje como el
  SQL Editor, en copias frescas de las tres: 5 filas «ok: …»; pegado otra
  vez, «ya estaba» y nada tocado. No entra, con MX000 y la función como
  estaba: con un banco de otra marca; con el control cambiado a mano (un
  espacio) aunque sus huellas estén selladas; con otra función del banco
  cambiada desde su último pegado; con lo ajeno en rojo. Entra con el
  control de antes guardado con retornos de carro (como lo dejaría un
  pegado desde Windows): se reconoce sin ellos.
- **CPU del control**, cada llamada sola, como el dueño (ms; la primera de
  una conexión entre paréntesis): con el volumen de producción, lo que pide
  el Resumen de 845 (907) a 82 (147) y lo que pide la Bandeja de 865 (960)
  a 70 (139); con los movimientos de Edgar, de 392 (459) a 69 (131) y de
  378 (441) a 60 (116); en la copia vacía, de 266 (328) a 53 (106) y de 256
  (315) a 44 (95). El Resumen entero (sus 14 lecturas, CPU en caliente) con
  el volumen de producción, de 1.581 a 818 ms; la Bandeja (22), de 1.559 a
  764.
- **La ráfaga del 20-dic**, repetida en el banco: Bandeja, a los 3 s el
  Resumen y a los 10 s otra vez la Bandeja, pedidas como las pide
  `conta.js` (cola de 4 lecturas), por 10 conexiones, en 2 núcleos frenados
  4,5 veces (lo que separa este banco de producción: 3,3-3,8 s del control
  allá contra 0,85 aquí) y con el tope de 8 s. Con el volumen de
  producción, antes: las páginas listas en 9,6, 6,0 y 4,9 s, el control
  7,97, 6,01 y 4,93 s (a 30 ms del corte), 5,7 s de CPU; sin la cola de 4,
  el control del Resumen pasa de los 8 s y se corta, como en producción.
  Después: 3,3, 2,0 y 2,7 s, la llamada más lenta 2,7 s (`fn_bandeja_leer`),
  2,7 s de CPU; sin la cola, 3,8 s la más lenta y ninguna cortada; con las
  conexiones recién abiertas, 3,4 s. (Fuera del repositorio: el arnés,
  `rafaga.py`, y las copias, en `perf20-f` de la sesión.)
- **Lo que queda** (no entra en este lote): la misma búsqueda en
  `fn_estados_control` (c4: unos 280 de sus 400 ms; corre en Estados y
  cuando el tablero falla), `fn_bandeja_leer` (de 200 a 320 ms), el tablero
  (dos mitades, unos 300 ms, tres cuartos fijos) y lo que el Resumen pide
  dos veces (el control de Stripe, el de la IA y el margen los calcula ya
  el tablero). La pantalla (`js/conta.js`) no cambia en este lote.

### C-F32 (18-dic): lo que cobra la propia tarjeta no espera un recibo

Los intereses, la anualidad (o su renovación), el recargo por pagar tarde o
la comisión por comprar fuera los cobra el emisor de la tarjeta: no tienen
recibo ni obra. c6 reconoce los que nombra su descriptor (`cargo_banco`,
`interes_tarjeta`); los demás se quedaban «sin ticket» y la Bandeja no
proponía nada. Desde la c17 de la marca 2026121801:

- `fn_bandeja_emisor(desc_norm)` dice «interes», «cargo» o nulo mirando la
  descripción ENTERA: cada palabra tiene que ser de una lista cerrada (las
  que usa un emisor) o un número. Con una sola palabra de otro (el nombre de
  un comercio: «ZZ GYM ANNUAL MEMBERSHIP FEE») es nulo. Sin expresiones
  regulares: se llama por cada cargo pendiente en cada lectura.
- `fn_bandeja_contraparte` los junta en dos contrapartes («C:EMISOR
  INTERESES», «C:EMISOR CARGOS», con `emisor`), solo si es un cargo; y
  `fn_bandeja_recomendar` propone su gasto sin obra a la cuenta del
  descriptor de c6 (7100 y 6130 de fábrica), con `emisor` en la
  recomendación, después de lo recordado y solo si c6 no dice otra cosa
  (su motivo es de los libres). Nada entra solo.
- Lo que NO cambia: el descriptor de c6 (su patrón es «contiene», y con el
  tipo FEE del banco registra solo: ensancharlo habría hecho entrar solos
  cargos que hoy no entran). Queda como estaba, también en lo que tiene de
  flojo: un comercio cuya descripción contenga «ANNUAL FEE» sigue saliendo
  de c6 como «cargo del banco» (propuesta, con su toque).
- Pruebas: `c17-pruebas.sql`, la 116 (con la c17 de antes fallan la 1 y la
  116). En el banco, 116 de 116 en la base de cero, en la copia como
  producción con el arreglo y en la de los datos de verdad con el arreglo;
  en esa última, el cargo que esperaba (la renovación de una anualidad) sale
  con su propuesta a 6130.
- En producción: `docs/conta/arreglos/2026-12-18-cargos-emisor.sql` (pide la
  Bandeja de la marca 2026121404; 7 filas «ok: …»; pegado dos veces, «ya
  tenía»; en una base sin el lote del 14-dic, MX000 y nada tocado).

### C-F34 (18-dic): un comercio, un grupo

El banco escribe el mismo comercio de varias formas y cada forma era una
contraparte (un grupo, una regla). `fn_bandeja_comercio` (c17, marca
2026121802) ahora:

- quita también la cartera del teléfono (`APLPAY`, `GGLPAY`…), lo que pone
  el procesador (`BT`; dos letras y un número delante del nombre) y la
  ciudad de dos o tres palabras delante del estado (por cómo empieza o
  acaba: «SAN …», «… BEACH»);
- reconoce una cadena cortada con la ciudad pegada SOLO donde el banco
  corta de verdad: con la cartera del teléfono delante, el estado al final
  y el corte en la letra veinte, en mitad de una palabra (o hasta tres
  antes, una por cada cosa del procesador que iba delante). Ahí lo que
  queda del nombre tiene que ser, entero, el comienzo de una cadena de la
  lista (seis letras o más), o una plataforma con la tienda de detrás
  pegada;
- junta las formas de una misma cadena (`c_alias`);
- del primer nombre con un número LARGO pegado detrás (seis cifras o más:
  una referencia) se queda con el nombre.

**Revisión (misma marca, aún no se había pegado).** La primera versión
reconocía la cadena por cómo empieza el nombre, en cualquier sitio, y
quitaba cualquier número pegado: «CITY ELECTRONICS REPAIR» salía «CITY
ELECTRIC», «HOME DEPOSIT» «HOME DEPOT», «WALMARTINEZ» «WALMART», y «SUPER8
MOTEL» y «SUPER1 FOODS», los dos «SUPER». La clave decide el grupo, lo
recordado y lo que entra solo: una regla «que entre solo» de la cadena
habría registrado sin toque el cargo del otro. Ahora empezar como una
cadena no es serlo, un número corto es parte del nombre, y la ciudad de
dos palabras no deja el nombre en una sola («ZZ WEST ELECTRIC FL» y «ZZ
NORTH PLUMBING FL» no son «ZZ»). La 117 lo prueba con 29 parejas más (con
la función de la primera versión, en rojo). En la copia con los datos de
verdad ninguna clave cambió entre la primera versión y esta (370 cargos,
69 claves las dos veces). Queda sin poder distinguirse, porque el banco
los escribe igual: un comercio que paga con la cartera y cuyo nombre,
cortado en la letra veinte, coincide entero con el comienzo de una cadena.
Y un comercio de una sola palabra con la ciudad de dos («ZZBODEGA SAN
DIEGO CA») se queda con la primera de la ciudad en la clave, como antes
del 18-dic. Las cadenas añadidas a la lista con sus otras formas (`WM
SUPERCENTER`, `SAMSCLUB`, `O REILLY`, `WALGREENS`, `CVS`) se reconocen,
como las demás, solo escritas enteras: «CVS ZZ MOTORS» sale «CVS».

Lo que NO cambia: una financiadora (Klarna, Affirm, Afterpay; ahora también
Sezzle) es una sola contraparte y nunca el comercio de detrás; PayPal sigue
con su tienda de detrás («PAYPAL CANVA» no es «CANVA»); una marca corta o
que es también una palabra solo se reconoce escrita entera; el nombre es de
tres palabras como mucho.

Lo que NO se puede: cuando el banco corta a veinte letras el nombre de un
comercio que no es de la lista y le pega la ciudad, no hay cómo saber dónde
acaba el nombre (en la descripción normalizada no queda la posición, y un
nombre corto va rellenado). Esa forma sigue siendo otra contraparte. Con
claves de dos palabras se juntarían, pero también dos comercios distintos.

OJO con lo recordado: `bandeja_memoria` va por la clave. Una regla guardada
con una clave de las de antes («C:APLPAY …») deja de aplicarse (no se borra
ni se cambia): la primera respuesta a ese comercio la guarda con la clave
nueva. El arreglo dice cuáles son (las que antes casaban con algún cargo y
ahora con ninguno). No se migran solas: son palabras de Edgar. (Después sí
se pasan, con un arreglo aparte: abajo, «C-F34, las reglas».)

Medido en el banco, sobre la copia con los datos de verdad (158 pendientes,
128 cargos de comercios sin otra cosa que decir del banco):

| | antes | después |
|---|---|---|
| contrapartes distintas de esos cargos | 45 | 38 |
| grupos de dos o más (`fn_bandeja_leer`) | 29 | 25 |
| `fn_bandeja_leer` entera, mediana de 12 (ms) | 186–197 | 190–200 |
| `fn_bandeja_contraparte`, por movimiento (µs) | 137–153 | 160–172 |

Las seis familias que salían partidas (la ferretería grande, la otra
ferretería, el supermercado, la comida a domicilio, la tienda en línea y
una financiadora) quedan cada una en una sola contrapartida; las compras a
plazos de una financiadora siguen en la suya, no en la de la tienda. Con
`c17-volumen.sh` (390 y 1,011 pendientes), antes y después: ninguna llamada
de leer pasa de 800 ms (la peor, 303 y 479 ms antes; 294 y 464 después) y
leer con el reloj de fábrica 1,011 pendientes tarda 1,18 s antes y 1,21 s
después.

Pruebas: `c17-pruebas.sql`, la 117 (con la c17 de antes fallan la 1 y la
117): las formas de una cadena, un comercio inventado con y sin lo que el
banco le añade, la financiadora, 43 pares de comercios distintos que
no se juntan y, en la Bandeja, tres cargos escritos de tres formas en un
grupo. 117 de 117 en la base de cero, en la copia como producción con los
dos arreglos y en la de los datos de verdad con los dos arreglos.

En producción: `docs/conta/arreglos/2026-12-18-un-comercio-un-grupo.sql`
(pide la Bandeja de la marca 2026121801, la del arreglo de C-F32; 8 filas
«ok: …», 7 la segunda vez; sin el de C-F32 antes, MX000 y nada tocado).

### C-F34, las reglas (18-dic): lo recordado, con su nombre de ahora

Al pegar «un comercio, un grupo» en producción, su fila «OJO» nombró ocho
reglas guardadas con una clave de las de antes; cinco tenían «que entre
solo» y dejaron de entrar solas sin que Edgar lo pidiera.
`docs/conta/arreglos/2026-12-18-reglas-nombre-nuevo.sql` las pasa a su
clave de ahora. No cambia ninguna función ni la marca (vale con la Bandeja
de la 2026121802 y de la 2026121803; con otra, MX000 y nada tocado).

- **Qué reglas**: las de un comercio (`C:`), activas, cuya clave hoy no da
  ningún cargo del banco.
- **Su clave de ahora** no sale del nombre guardado: sale de los cargos con
  que se usó. `bandeja_hechos.memoria_clave` guarda la clave que el cargo
  tenía el día en que se registró; la de ahora la da `fn_bandeja_contraparte`
  sobre la descripción de esos mismos movimientos. Solo se pasa si todos dan
  UNA clave de comercio.
- **La tabla no deja cambiar la clave de una fila ni borrarla**
  (`fn_bandeja_guarda`): la regla se escribe con su clave de ahora y todo
  lo suyo (acción, datos, `solo`, `solo_desde`, veces, origen, quién y
  cuándo la puso, `sugerida`; el texto, con el nombre de ahora delante;
  `cambiada_el` de ahora y `cambiada_por` nulo: no la cambió nadie) y la de
  antes queda dada de baja, sin «solo», con « [pasada al nombre de ahora
  «…»]» al final de su texto. Por esa nota la segunda vez dice «ya estaba
  hecho».
- **Dos de antes que van a la misma clave**: se juntan solo si dicen lo
  mismo (acción y datos): entra sola solo si las dos entraban, las veces se
  suman y lo demás es de la más usada. Si dicen cosas distintas, no se toca
  ninguna.
- **Ya hay una regla con la clave de ahora** (activa o dada de baja): no se
  pisa ni se le pone «solo»; la de antes se queda como está. La fila dice
  si la que hay dice lo mismo y si entra sola, y qué puede hacer Edgar en
  «Lo que recuerdo».
- **Sin un cargo registrado con ella**: solo se nombra si su nombre, pasado
  por la función de hoy, ya no sale igual (es de los de antes). Una regla
  de un comercio que todavía no cobró no es de este arreglo.
- No registra nada ni pasa la rutina de «entra solo». Al final comprueba
  regla por regla y en conjunto (ni una regla activa de más, ninguna que
  entre sola sin que entrara antes, las mismas veces, nada que diga algo
  que antes no decía ninguna; movimientos, asientos, lo ya contestado y los
  cuadres, igual), o MX000 y nada hecho.

Lo que NO arregla (haría falta cambiar funciones): lo registrado antes
conserva en `memoria_clave` la clave de entonces, así que al deshacer uno
de esos registros la casilla «que lo siguiente deje de entrar solo» no
encuentra la regla con su clave de ahora (se apaga en «Lo que recuerdo»).

Prueba: `c17-pruebas.sql`, la 119, con la rutina del arreglo letra por letra
(`pg_temp.mx_r16_pasar`, con un filtro para mirar solo las reglas de la
prueba) y comercios inventados: la que entraba sola pasa con todo lo suyo;
dos formas que decían lo mismo quedan en una (con y sin «solo»); las que
dicen cosas distintas, la que ya tiene otra, la que se usó con dos
comercios y la que no tiene cargos se quedan; nada se registra; otra vez,
nada cambia; y la rutina de siempre registra sola el siguiente cargo del
comercio pasado, y no el de las que se quedaron. En rojo con la rutina
vacía, juntando sin mirar qué dicen, pisando la que ya hay, con «solo» si
lo era una sola, sin mirar que los cargos den una sola clave, sin dar de
baja la de antes, o sacando la clave del nombre guardado.

En el banco (cada archivo en un mensaje, como el SQL Editor; dos veces): en
la copia como producción (sin nada recordado), «no había nada que pasar»;
en la de los datos de verdad con el lote del 14-dic y los 12 a 15, las
tres reglas de su fila «OJO» pasan; y en esa misma copia con las reglas de
la conciliación del 14-dic puestas antes (las ocho de producción), pasan
cuatro (una sigue entrando sola) y cuatro se quedan, con su fila «OJO»,
porque ya había una regla con el nombre de ahora que dice lo mismo y no
entra sola. La segunda vez, «ya estaba hecho» y nada cambia.

### C-F33, decirlo (18-dic): los demás depósitos de ese pagador, al momento

Decir «este pagador es este cliente» en la tarjeta de un depósito rehacía
solo ese depósito (la pantalla llama después a `fn_banco_casar`); los demás
del mismo pagador esperaban a «Casar otra vez». Desde la c6 de la marca
2026121801:

- `fn_banco_pagador_alta`, después de guardarlo (y también si ya lo sabía),
  rehace la propuesta de los demás depósitos pendientes del banco que
  nombran a ese pagador (entero, palabra por palabra, como lo mira la
  propuesta) y cuya propuesta todavía no lo dice. Del más nuevo al más
  viejo, hasta 12 y 2.5 s por llamada (en el banco, `fn_banco_casar` de un
  depósito tarda de 26 a 100 ms con los datos de verdad; producción, unas
  diez veces más). Devuelve `rehechas` y, si no dio tiempo, `quedan`.
  Llamarla otra vez con lo mismo sigue con los que quedan y no toca los ya
  rehechos (su firma está al día).
- EL MOTOR EN «SOLO PROPONER»: `fn_banco_casar_interno`, con un movimiento
  y el ajuste de la transacción `mx_banco.solo_proponer` en `'1'`, se salta
  `fn_banco_sanar` y las rondas enteras (no casa por el cruce exacto ni por
  las reglas fijas) y rehace la propuesta del movimiento solo si cambió su
  firma. Lo pone `fn_banco_pagador_alta` alrededor de sus llamadas a
  `fn_banco_casar` y lo quita al acabar. Es un ajuste que cualquiera con
  sesión puede poner, y por eso solo quita: con él el motor hace menos,
  nunca más (y `fn_banco_casar` sigue pidiendo al dueño).
- `fn_banco_pagador_baja` no cambia: sigue rehaciendo con el motor entero.
- Ninguna función nueva, ninguna SECURITY DEFINER nueva; las dos que cambian
  conservan sus permisos (el motor, sin llamar desde fuera).
- La marca sube: después de pegar, «Casar otra vez» una vez.
- La pantalla de hoy vale tal cual (enseña el `aviso`, que ahora dice
  cuántos depósitos más lo traen).

Prueba: `c6-pruebas.sql`, la 208 (con el c6 de antes falla): tres depósitos
de un pagador, uno de otro y uno del primero que el motor registraría solo
(intereses del banco, tipo INT). Dicho desde el primero y sin ningún
«Casar»: los otros dos traen lo de su cliente primero, el de otro pagador
queda letra por letra igual, el de los intereses sigue esperando sin
asiento, ningún cobro; dicho otra vez, no rehace ninguno; con un «Casar» de
verdad después, el de los intereses entra por su regla; y el equipo, 42501.
En el banco: 208 de 208 en la base de cero y en la copia como producción con
el arreglo; en la de los datos de verdad con el arreglo, 204 y las 4
omitidas de siempre. `c17-pruebas.sql` encima, 117 de 117 en las tres.

En producción: `docs/conta/arreglos/2026-12-18-pagador-alta.sql` (pide el
banco de la marca 2026121406; no depende de los dos de la Bandeja del
18-dic; 7 filas «ok: …»; pegado dos veces, «ya tenía»; las dos funciones
quedan letra por letra como las de `c6-banco.sql`; en una base sin el lote
del 14-dic, MX000 y nada tocado). Para comprobarlo le pide al motor, en
«solo proponer», la propuesta de hasta cinco depósitos que esperan, mira que
ninguno cambió de estado ni tiene asiento, y lo deshace.

### C-F38 (18-dic): desmarcar una factura cobrada por error (la parte de la base)

Varios avisos mandan a «desmarcar la factura en la obra, devolver su hito a
facturado y corregir Cobrado», y la ficha no tiene con qué. Lo que había:
la ficha marca por la tabla (`facturas.pagada`, con la policy del dueño;
`cambiarFactura` de `js/db.js` también sabe devolverla, pero ningún botón
lo llama), y nadie tocaba a la vez el hito ni «Cobrado»; `fn_bandeja_deshacer`
deja la ficha como el libro solo para lo que se registró en la Bandeja, y lo
que marcó la rutina (`fn_bandeja_cobradas`) no tenía vuelta. Ninguna función
lo hacía con su motivo, así que hay una nueva, la más chica, en la capa que
ya deja dicho en Proyectos lo que se cobra (c17, marca 2026121803):

`fn_bandeja_factura_desmarcar(p_factura bigint, p_motivo text) → jsonb`

- QUIÉN: el dueño con su sesión (`fn_bandeja_quien`): por la API. El SQL
  Editor a secas, el equipo: 42501. `anon` y `service_role` no la ejecutan.
  No es SECURITY DEFINER: escribe `facturas`, `hitos` y `finanzas_proyecto`
  con los permisos del dueño, como cuando esta capa marca.
- QUÉ HACE: la factura sin marcar (`pagada`, `cobrada_el`), con `cobrado`
  en lo que el libro tiene cobrado de ella; su hito de «cobrado» a
  «facturado» si es el suyo, cuadra a ±$1 y ninguna otra factura cobrada lo
  sostiene; «Cobrado» de la obra (con contrato) baja lo que le sobre respecto
  de lo que dicen sus facturas, nunca más que el dinero de esta (lo contrario
  de `fn_bandeja_cobrado_sube`; la #1110 y las anuladas no cuentan).
- EL MOTIVO es obligatorio (MX008) y queda escrito con cómo estaba:
  `bandeja_config.solo_ultimo → desmarcadas` (las últimas 100: `el`, `por`,
  `id`, `num`, `proyecto_id`, `motivo`, `antes`, `cobrado_libro`, `hito`,
  `bajado`, `cobrado_obra`). **Revisión (misma marca):** la rutina de la
  madrugada y de la tarde (`fn_bandeja_solo_programado`), que con «entra
  solo» encendido reescribe `solo_ultimo` con su corrida, se quedaba solo
  con `cobradas` y borraba `desmarcadas` en su primera pasada; ahora
  conserva las dos (las otras escrituras de `solo_ultimo` añaden o quitan
  una clave, no lo reescriben). La 118 corre la rutina apagada y encendida
  y mira que lo escrito siga entero (con la rutina de antes, en rojo). Queda
  apuntado, sin hacer: un rastro guardado dentro de una columna de
  configuración es frágil; lo suyo sería una tabla propia.
- NO TOCA EL LIBRO. Y NO DESMARCA la que el libro tiene cobrada ENTERA por
  sus cobros (la misma condición con que la rutina marca: la marcaría otra
  vez): contesta sin cambiar nada.

Lo que contesta (la pantalla lo necesita para el botón):

| caso | respuesta |
|---|---|
| desmarcada | `{hecho: true, factura: {id, num, proyecto_id}, antes: {pagada, cobrada_el, cobrado, metodo_cobro}, ahora: {pagada: false, cobrado}, hito?: {id, antes: "cobrado", ahora: "facturado"}, cobrado_bajo?, cobrado_obra?, texto, aviso?}` |
| ya estaba sin marcar | `{hecho: false, ya: true, factura, texto}` |
| el libro la tiene cobrada entera | `{hecho: false, bloqueada: true, factura, texto, cobros: [{cobro_id, fecha, monto, medio, movimiento_id?, hecho_id?, que_hacer}]}` con `que_hacer`: `deshacer` (hay un registro vivo de la Bandeja: `fn_bandeja_deshacer(hecho_id, motivo)`), `banco` (su depósito está casado por otro camino: Banco → Movimientos) o `cobro` (un cobro anotado o un pago en línea) |
| sin motivo | error MX008 |
| no existe | error 22023 |
| no es el dueño con sesión | error 42501 |

`aviso` dice lo que NO se movió y por qué (el hito lo sostiene otra factura
o su monto no cuadra; «Cobrado» no llevaba contado ese dinero; la marcó
QuickBooks y la volverá a marcar si allí sigue pagada).

Prueba: `c17-pruebas.sql`, la 118 (con la c17 de antes fallan la 1 y la
118). 118 de 118 en la base de cero, en la copia como producción con los
arreglos y en la de los datos de verdad con los arreglos (ninguna de esas
copias tenía el índice único de facturas por hito de producción; con él,
la prueba de antes daba 23505 en el caso del hito sostenido por otra
factura, que en producción no cabe; arreglada la prueba el 18-dic, 118 de
118 también con el índice). En esa última,
probado a mano y deshecho: las cobradas enteras en el libro, bloqueadas con
su cobro y «deshacer»; las que el libro no tiene, desmarcadas con «Cobrado».

En producción: `docs/conta/arreglos/2026-12-18-desmarcar-factura.sql` (pide
la Bandeja de la marca 2026121802; 8 filas «ok: …»; al pegarlo no desmarca
nada; pegado dos veces, «ya tenía»). Trae la función nueva y la rutina de la
madrugada con lo de arriba. El botón es de la pantalla y va en Contabilidad
(abajo, «La semana del 18-dic en la pantalla»), no en la ficha de la obra.

### La semana del 18-dic en la pantalla (C-F40, C-F41 lote 2, C-F38)

Lo de `js/conta.js` de esa semana tiene su escena en `pantalla.js`
(`escenaS18`; `SOLO=s18 node pruebas/conta/pantalla.js` corre solo ella y la
corrida entera la llama al final). Cada comprobación sale en rojo con el
`conta.js` de antes y en verde con el nuevo.

**C-F40: un cargo frenado no frena a los demás.** Con reglas «que lo
siguiente entre solo» y la base lenta, la rutina prueba primero el cargo más
viejo con regla; si la puerta del banco lo frena, se come el reloj de la
llamada (3 s, de los que antes salen los recibos y lo cobrado) y la base
contesta «no terminé» sin registrar nada. La pantalla dejaba la pasada ahí y
los demás cargos con regla esperaban a la tarea de la madrugada o de la
tarde. Ahora, cuando una llamada no terminó, no registró nada y dice que algo
se quedó sin entrar (`no`), la siguiente va con el doble de reloj
(`{"corrio": "pantalla", "ms": 6000}`: la rutina ya aceptaba `ms`) y cuenta
por dos, así que el tope es el de siempre: 6 llamadas de 3 s. Si ni así
entra nada, se deja (lo hará la tarea de la base). No cambia qué entra solo:
solo cuándo. Lo que ve Edgar: al abrir la Bandeja, el aviso «Registrado
solo: 2 cargos por $79.48…» en esa misma visita, y el cargo frenado sigue en
la lista con su tarjeta. La escena finge lo que contesta la base (el frenado
que se come la primera llamada; nada entra ni con la larga; cada larga
registra uno y no termina: 3 llamadas, 15 s; y lo de siempre: 6 llamadas sin
`ms` mientras cada una registre algo, y una sola si la base no dice que algo
se quedó). En la base no cambia nada: la prueba 33 de `c17-pruebas.sql` ya
mira ese cargo frenado con el reloj de la tarea.

**C-F41 lote 2: tres detalles de la revisión del 15-dic.**

1. *Movimientos lleva un número por visita* (`movSerie`, como `S.tab.serie`
   en el Resumen y `bjEntera` en la Bandeja). Cambiar de cuenta dos veces
   deprisa dejaba dos lecturas en camino; si la vieja llegaba la última, su
   error tapaba la lista buena o sus movimientos salían debajo del nombre de
   la otra cuenta. Ahora solo pinta la última visita que se pidió (lo leído o
   su error), y solo si Edgar sigue en Movimientos. La escena cruza dos
   visitas con la primera lectura lenta: una vez falla y otra contesta bien.
2. *El relevo de la Bandeja nueva tiene tiempo límite* (`S.bn.relevoMs`, 8 s
   de fábrica). Una lectura entera tirada porque salió otra después espera a
   la más nueva; si esa se colgaba (ni contesta ni falla), quien la esperaba
   (el Resumen, Movimientos) se quedaba en «Cargando…» sin fin. Pasado el
   límite, si la más nueva sigue sin poner lo suyo, pone lo que contestó la
   suya (la nueva, cuando llegue, lo pisa); si la suya había fallado, «Sin
   señal» con «Reintentar». La escena es la N5 de `int15` con la lectura más
   nueva colgada (el límite, bajado a 0,7 s para no esperar).
3. *Después de una acción de la Bandeja, nada de «Cargando…» en otra
   página.* `pintarBandeja()` ponía «Cargando…» antes de mirar `S.pagina`:
   con «Casar otra vez» lento y Edgar ya en el Resumen, el Resumen se quedaba
   en «Cargando…» sin nada que lo volviera a pintar. Ahora lo primero que
   mira es si sigue en la Bandeja.

**C-F38 (la parte de la pantalla): «Desmarcar el cobro».** Varios avisos
mandaban a «desmarcar la factura en la obra» y la ficha no tiene con qué. La
ficha es de `js/app.js` (compartido), así que el botón va en Contabilidad,
donde se ve una factura cobrada: en **Facturas**, en «Facturas cobradas»
(plegada debajo de la lista; al abrirla lee las facturas con la casilla
«pagada» de las obras, las 200 más recientes, también las que no se hicieron
en la app), y en la **Bandeja**, en «Lo que la app marcó sola en tus obras»
(en el renglón más nuevo de cada factura que sigue cobrada). El botón no
hace nada todavía: dice de qué factura es y qué va a pasar, pide el porqué
(sin él no llama) y entonces llama a la base y enseña lo que contestó,
también cuando dice que no. Los dos avisos que mandaban a la ficha ahora
nombran el botón.

**Juntadas las dos ramas (18-dic).** La pantalla llama a la función de
verdad, `fn_bandeja_factura_desmarcar(p_factura bigint, p_motivo text) →
jsonb` (c17, marca 2026121803; el nombre, en la constante `FN_DESMARCAR` de
`conta.js`), con el número interno de la factura tal como lo leyó y el
porqué. Con lo que contesta:

- `{hecho: true, texto, aviso?}`: enseña `texto` y, detrás, `aviso` (lo que
  NO se movió y por qué: el hito que sostiene otra factura, «Cobrado» que no
  llevaba contado ese dinero, la que marcó QuickBooks y volverá a marcar), en
  la lista y en el aviso de abajo, y vuelve a leer.
- `{hecho: false, ya: true, texto}` (ya estaba sin marcar: la lista de la
  pantalla era vieja): no es un error; lo dice igual y vuelve a leer.
- `{hecho: false, bloqueada: true, texto, cobros}` (el libro la tiene cobrada
  entera): enseña `texto` en la forma, que dice qué cobro es y qué deshacer
  primero; nada se da por hecho y el botón se puede tocar otra vez. Solo
  `hecho: true` es hecho. Si Edgar ya se fue de la página, ese «no» sale en
  el aviso de abajo.
- un error de regla (MX008, 22023, 42501) se enseña tal cual; uno que no es
  de las reglas, sin su texto técnico; sin la función en la base (el arreglo
  sin pegar), «A la base le falta lo de desmarcar un cobro…».

«Qué va a pasar» dice lo que la función hace: la factura vuelve a «por
cobrar» con lo que el libro sí tenga cobrado, el hito vuelve a «facturado»
si es el suyo y ninguna otra factura cobrada lo sostiene, «Cobrado» baja lo
que le sobre y nunca más que el dinero de esa factura, queda escrito, no
toca el dinero del banco, y la que el libro tiene cobrada entera no se
desmarca.

En la Bandeja, los renglones de «Lo que la app marcó sola» son facturas que
el libro tenía cobradas enteras: mientras siga así, el botón contesta el
«no» con qué deshacer (la nota de esa lista lo dice); sirve de verdad cuando
el libro ya no la tiene cobrada (el pago se devolvió) y la obra sigue
marcada. La base no toca ese renglón al desmarcar: deja su nota al lado
(`solo_ultimo → desmarcadas`). La pantalla la lee: el renglón de una factura
con una nota posterior ya no trae el botón y dice «Después la desmarcaste
(cuándo): «el porqué»»; si la rutina la marca otra vez, su renglón nuevo es
posterior a la nota y vuelve a traerlo.

En `pantalla.js` la función es de mentira, con el contrato de verdad (las
tres contestaciones, MX008 y 22023, y la nota en `desmarcadas`): 33
comprobaciones en `SOLO=s18`. Con el `conta.js` de antes de juntar (el
nombre viejo, sin `aviso`, `ya` como error, el botón que volvía en la visita
siguiente) salen en rojo las del botón. Tres comprobaciones de antes cambian
de texto con esto (el botón al final de dos renglones del rastro y la frase
del pie de Cobros en línea).

**Lo que se pega y se publica (18-dic).** En producción, en este orden:
`2026-12-18-cargos-emisor.sql`, `2026-12-18-un-comercio-un-grupo.sql`,
`2026-12-18-desmarcar-factura.sql` (cada uno pide la marca que deja el
anterior) y `2026-12-18-pagador-alta.sql` (aparte: pide el banco de la
2026121406 y sube su marca, así que después va «Casar otra vez» una vez).
Para Edgar son los archivos 12 a 15 (y el 16, después del 13:
`2026-12-18-reglas-nombre-nuevo.sql`, que solo pasa lo recordado a su
nombre de ahora y no pide publicar nada). Pegados otra vez con los demás ya
puestos, los dos primeros paran con MX000 «ya trae este arreglo» y los
otros dos dicen «ya tenía». Después se publica la pantalla de Contabilidad
(`conta.js`: lo único de la app que cambia; en la página de entrada solo
sube su número, y el casco). El número de versión que enseña la app sale
del archivo principal de la app, que no cambia, así que sigue diciendo 319;
lo nuevo se reconoce por «Facturas cobradas», al pie de Facturas.

Queda apuntado, sin hacer: la llamada larga de C-F40 va con 6 s de reloj,
contra los 8 s que espera la API; un cargo que empiece justo antes y tarde
más de 2 s haría volver atrás esa llamada entera (nada a medias; la franja
dice «Lo que entra solo no contestó»). Es el mismo tope que ya usa «Aplicar
a los que esperan».

### C-F43 (20-dic): el cargo que es un gasto de Operaciones sin foto (las capas)

Edgar anota en Operaciones una compra sin su ticket (un recibo `sin_foto`,
con su total, su obra y su CO) y el cargo del banco por ese monto se quedaba
esperando la foto: ni el gasto ni el cargo entraban al libro, y la obra que
ya estaba dicha había que decirla otra vez. Desde la marca **2026122001**
(c3, c6 y c17 a la vez) el cargo entra CON ese gasto: su asiento es el del
movimiento del banco, con la cuenta de la categoría del gasto, su obra y su
CO, y lleva sellado a qué recibo corresponde
(`procedencia.recibos_sin_foto`). c3 no contabiliza un recibo enlazado (la
foto que llega después es su comprobante); deshacer el registro lo devuelve
a como estaba. El caso sin dudas entra solo en la rutina de la Bandeja; lo
demás se pregunta.

Qué hace cada capa:

- **c3**: `fn_puente_recibo_en_banco(recibo)` (nueva, sin permiso para la
  API), el índice parcial `asientos_recibos_sin_foto_idx`, el plan del
  recibo (`no_aplica: en_banco`; `pendiente: en_banco_cambio` si el recibo
  cambió después de sellado) y la guarda de borrado (MX003).
- **c6**: la puerta `fn_banco_clasificar` acepta UNA línea
  `{"recibo": N[, "exacto": true]}` en un cargo (la cuenta, la obra y el CO
  son los del gasto; con otros, MX008) y `fn_banco_descasar_interno`
  devuelve el recibo a su puente al deshacer. Ninguna función, tabla ni
  permiso nuevos; `fn_banco_control` no se toca. A mano y sin esa línea, el
  cargo que tiene un gasto sin foto de su monto sigue frenando sin motivo, y
  ahora también cuando la fila de ese gasto en la lista de c3 está atrasada
  o falta (la puerta mira el recibo y le pregunta a c3 en el momento).
- **c17**: la regla (`fn_bandeja_sin_foto`), la tarjeta
  (`fn_bandeja_sin_foto_rec`), la acción «gasto» con `recibo` en sus datos,
  la primera pasada de la rutina (`fn_bandeja_solo`), su casilla
  (`bandeja_config.solo_sin_foto`, encendida de fábrica;
  `fn_bandeja_config`) y el control (el cuadre 20 sabe de estos registros,
  el cuadre 25 y el aviso 66 son nuevos).

**En qué se aparta del diseño, y por qué.** El diseño ponía la regla en c6
(`fn_banco_sin_foto`, con permiso para la app) y a la vez pedía no tocar
`fn_banco_control`. No caben las dos cosas: el cuadre «protecciones del
banco» pone en rojo toda `fn_banco_*` que la API pueda ejecutar y no esté
en su lista fija, y esa lista está dentro de `fn_banco_control`. Se dejó el
control como estaba (el del lote 3, con su `c6-ajeno.sh`) y la regla vive
en c17, que la lee con la sesión del dueño; la puerta de c6 la llama por su
nombre y solo si está, como al freno del prestamista (C-F28). c6 se pega
antes que c17 y vale sin ella: lo único que no hace es aceptar la línea del
recibo (MX008, y dice qué pegar). Tres cosas más que el diseño no traía: la
razón `otro_recibo` (otro recibo de ese monto espera un dato; el diseño lo
contaba como «dos gastos»), «sin_asignar» no cuenta como obra aunque haya
una obra con ese nombre (como en c3), y la mirada de la puerta a la fila
atrasada de c3.

Pruebas nuevas (datos inventados):

- `c3-pruebas.sql`, de la 148 a la 150. Con el c3 de antes fallan las tres.
- `c6-pruebas.sql`, de la 209 a la 215 y la 217 (la 216 es del lote 3; la
  61 sigue la última). Con el c6 de antes fallan las ocho. La 213 es la de
  la fila atrasada: con el c6 del parche a medias (sin esa mirada) falla
  ella sola. La 217 corre SIEMPRE, con c17 y sin ella: quita la regla dentro
  de la prueba y la puerta contesta MX008; de la 209 a la 215 piden c17 y
  sin ella salen «omitida».
- `c17-pruebas.sql`, de la 120 a la 126 (la 81 sigue la última; desde el
  23-dic hay además de la 127 a la 137: ver «C-F43 (23-dic): la revisión»).
  Con la c17 de antes fallan las siete, más la 1 y la 26 (la marca y el
  número de cuadres). La 126 son las razones que no tocaban las demás (sin obra,
  «sin_asignar», sin cuenta, un prestamista, una conciliación confirmada):
  con la c17 del parche a medias falla, porque un gasto «sin_asignar»
  entraba solo a la obra de ese nombre.
- `c6-concurrencia.sh`, la escena 7 (arriba, en la tabla): la puerta y la
  foto a la vez, y deshacer y la foto a la vez, en los dos órdenes. Mutación
  probada a mano en una copia: sin el candado del recibo en la puerta, la
  puerta que llega después de la foto ya no espera ni se niega (la escena lo
  marca), aunque los candados de c3 siguen dejando el gasto una sola vez.

Cada razón de la regla tiene quien la mire: `unico` (209, 120);
`dos_gastos`, `dos_cargos`, `otro_recibo`, `zelle` y `regla_borrador`
(212; 120 y 123); `fecha_despues` (211); `sin_respaldo` (210);
`otras_opciones` y `conciliada` (126); desde el 23-dic, `ya_registrado`
(129) y `fue_duplicado` (128); y lo que se le parece: `otro_total`,
`tarjeta`, `anulado` y `parte` (123), `tarjeta` y `forma` (210), `sin_obra`
y `sin_cuenta` (126).

Corridas del 22-dic en el banco (Postgres 17), cada suite entera en su
copia. Antes (las capas de 7452eb8, base de cero): c2 83, c3 147 (1
omitida), c4 116, c6 209, c8 39, c9 41, c10 84, c16 69 (6 omitidas), c17
119; nada en rojo. Después, lo mismo en tres bases —de cero con los
archivos de hoy; la de antes con c3, las tres partes de c6 y c17 pegadas
encima, cada archivo en su transacción como el SQL Editor; y esa misma con
todo pegado dos veces (c6 entero y después en partes)—: c2 83, c3 150 (1
omitida, la de siempre), c4 116, c6 217, c8 39, c9 41, c10 84, c16 69 (6
omitidas, las de siempre), c17 126; nada en rojo, y ninguna prueba de las
de antes cambia de estado. La foto del catálogo de las dos bases «como
producción» es la misma (pegar dos veces no mueve nada), y la de la base de
cero también, salvo los sellos de `fn_libro_huellas`, `fn_estados_huellas` y
`fn_banco_huellas`, que entre dos bases montadas aparte nunca coinciden.
Con solo c1 a c6 (sin c17): c6 217 con 7 omitidas (209 a 215) y nada en
rojo; c3 150 con 12 omitidas (las que piden capas de más arriba) y de la 148
a la 150 en verde. `partir-c6.py --comprobar`, `c6-partes.sh`,
`c6-ajeno.sh` (todas las escenas IGUALES: el control no se tocó) y
`c6-concurrencia.sh` entero, con rc 0.

Con la Bandeja llena (`c17-volumen.sh`, 390 y 1,011 pendientes; después,
`c17-pruebas.sql` entero sobre 903): TODO BIEN con las capas de antes y con
las de hoy, con tiempos parecidos (leer 1,011 con el reloj de fábrica: 1,45 s
antes, 1,47 s hoy). Esa semilla no trae gastos sin foto. Medido aparte, a
mano, sobre esa base con 903 pendientes y 4, 15 y 60 gastos sin foto
inventados, cada uno con su cargo (todo deshecho al terminar): la rutina los
registra todos, cada llamada dentro de su reloj (300 ms: la peor, 359 ms), y
el control queda en verde; la regla entera tarda de 16 a 106 ms. **Lo que sí
cuesta**: leer la Bandeja entera pasa de unos 1,9 s a unos 4,1 s en cuanto
hay ALGÚN gasto sin foto en los días de los cargos (da igual que sean 4 o
60), porque la tarjeta de cada cargo llama a la regla (unos 4 ms por cargo
en el banco) y la regla mira cada vez todos los pendientes. Ninguna llamada
pasa de su reloj (leer va por partes), pero hacen falta más llamadas. Queda
dicho para quien siga: calcular la regla una vez por lectura, o acotarla al
monto del cargo cuando se pide uno solo. (Hechas las dos el 23-dic, y la
semilla de `c17-volumen.sh` ya trae gastos sin foto: «C-F43 (23-dic): el
cierre», más abajo. La segunda revisión midió además que la primera llamada
SÍ pasaba de su tope con 30 gastos así.)

En producción no se pegan las capas enteras: va el arreglo del 23-dic en
sus dos partes (`docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql`
y `-2de2.sql`: c3 y c6, y después c17; abajo, «La tanda del 23-dic»), que
tiene que dejar exactamente lo que cambia de 7452eb8 a hoy. Ojo
con dos cosas al rehacerlo: el índice nuevo cambia la huella de la tabla
`asientos` que guarda `fn_libro_huellas` (c3 y c6 la sellan otra vez al
pegarse), y la casilla nace encendida, así que con «entra solo» encendido
la primera rutina después de pegarlo registra los casos únicos que haya.

### C-F43 (20-dic): el arreglo para producción y su consulta previa

> **QUITADOS EL 23-DIC, SIN HABERSE PEGADO NUNCA.** El arreglo de esta
> sección (`2026-12-20-gasto-sin-foto.sql`, en `docs/conta/arreglos/`) y su
> consulta previa (`2026-12-20-gasto-sin-foto-previa.sql`, en
> `docs/conta/consultas/`) ya no están en el repositorio: llevaban las
> capas a la marca 2026122001, que nunca fue a producción. Los sustituyen
> el arreglo del 23-dic en dos partes y sus dos consultas previas (abajo,
> «La tanda del 23-dic: el arreglo en dos partes y sus dos consultas
> previas»). Lo que sigue se deja como historia de cómo se probó aquel
> archivo; lo que dice del orden de publicar y de la rutina sigue valiendo.

**El archivo** (el del 20-dic, ya quitado: en la historia del repositorio,
`docs/conta/arreglos/` hasta el commit 2113ddc). Rehecho el 23-dic con la
revisión; su tamaño ya no se apunta aquí: cabía entero (el
tope que se respeta desde las partes de c6 es 650.000 bytes; es el arreglo
más grande), así que va en una sola pieza, sin partes. Lleva, en el orden de
las capas (c3 → c6 → c17), el texto de 18 funciones copiado tal cual de
`c3-puentes.sql` (4: `fn_puente_recibo_en_banco`, nueva,
`fn_puente_recibo_plan`, `fn_puente_no_se_borra` y la marca),
`c6-banco.sql` (3: `fn_banco_clasificar`, `fn_banco_descasar_interno` y la
marca) y `c17-bandeja.sql` (11: `fn_bandeja_nombra` —la que compara el
nombre del comercio, del 23-dic—, `fn_bandeja_sin_foto` y
`fn_bandeja_sin_foto_rec`, nuevas, validar, config, puerta, hacer,
recomendar, solo, control y la marca), con sus permisos y sus comentarios;
el índice parcial de los asientos enlazados y la columna
`bandeja_config.solo_sin_foto` (los dos solo si faltan); y el sellado de
las huellas del banco y del libro. Una sola transacción (el SQL Editor
manda todo en una petición): o queda todo o no queda nada.

**Antes de tocar nada** (una sección que solo lee) para con MX000 «NO se
aplicó, no se tocó nada: …» si: las tres marcas no son exactamente las de
antes (2026120901 / 2026121801 / 2026121803) ni exactamente las tres
nuevas; alguna de las 18 funciones no es la del 18-dic ni la de hoy (por la
huella de su texto: alguien la cambió, u otro arreglo); las marcas dicen
«ya pegado» y las funciones son las de antes; el control del banco no es
el que deja `2026-12-20-control-rapido.sql`; hay alguna función nueva con
permisos de dueño de la base o abierta a quien no tiene sesión; o las
huellas y las protecciones no están como se sellaron. Con las tres marcas
nuevas y todo en su sitio dice «ya tenía» y no cambia nada. Si la app
tiene ocupado el libro o la Bandeja, espera medio segundo y para con el
mismo MX000 en palabras llanas («la base estaba ocupada… pégalo otra vez»).

**El orden con el otro arreglo del 20-dic.** `2026-12-20-control-rapido.sql`
cambia `fn_banco_control` sin cambiar la marca del banco y pide la marca
2026121801: después de este arreglo ya no entraría. Por eso este lo exige
ya pegado. En el banco: este sin aquel → MX000 «… el control del banco no
es el que deja 2026-12-20-control-rapido.sql … Ese va ANTES que este», y
nada cambia; aquel y después este → 5 y 26 filas, y la base queda igual
que con las capas enteras; aquel pegado DESPUÉS de este → su propio MX000
«ese banco es más nuevo que este arreglo», sin tocar nada (no hace falta:
ya estaba).

**Lo que enseña.** En una copia sin gastos sin foto, 8 filas «ok:» (las
dos últimas: «hoy no espera ningún gasto de Operaciones sin foto…» y «HOY
ningún cargo pendiente del banco cuadra exacto…»). Con los datos
inventados de la prueba, 26: las seis primeras «ok:» de siempre, «aviso:
esperan 25 gastos… SIN CONFIRMAR: herramienta (1)…», «ok: HOY 17 cargos
pendientes del banco cuadran exacto con un gasto de Operaciones sin foto.
ENTRAN SOLOS 5… ESPERAN TU «ASÍ ES» 12…», cinco filas «entra solo · el
cargo del 19 dic de $283.15 «…» (2100-…) → el gasto del 19 dic en «…», CO
CO-3 (recibo N), a 5100 Material», doce «espera tu «Así es» · … : su
porqué» (uno por cada razón de la regla: dos gastos, otro recibo, dos
cargos, fecha después, sin respaldo, regla sin confirmar, Zelle, otras
opciones del banco, conciliación confirmada, ya deshecho) y un «aviso: el
cargo… YA está registrado sin su gasto…». Con «entra solo» apagado: los 17
esperan, y un «aviso:» lo dice.

**Cómo se probó** (20-dic; cada caso en una copia nueva «como producción»
con las capas de 7452eb8 y datos inventados; el archivo mandado como lo
manda el SQL Editor, un solo mensaje, como `editor_sql`):

- **Lo mismo que las capas enteras.** La foto del catálogo de la copia
  pegada (tablas, columnas, índices, vistas, policies, permisos,
  comentarios y el md5 de `pg_get_functiondef` de cada función: 6.712
  líneas) contra la de una base con las capas de hoy pegadas enteras (c3,
  las tres partes de c6 y c17): iguales, salvo el COMENTARIO de
  `fn_banco_huellas()` y `fn_libro_huellas()`, que lleva quién selló y a
  qué hora (sus textos son iguales). En la copia vacía y en la de datos.
  De los datos (142 tablas, cuenta y md5 de cada una) solo cambia
  `bandeja_config` (la columna nueva).
- **Dos veces.** El segundo pegado dice «ok: ya tenía las tres marcas…» y
  «las huellas… ya estaban selladas con esto», las demás filas iguales;
  catálogo y datos, idénticos antes y después.
- **Lo que no debe entrar** (en cada caso, catálogo y datos idénticos
  después): la marca de c3, la de c6 o la de c17 anterior; la de c17
  posterior; una mezcla; las marcas nuevas con las funciones de antes; una
  función tocada → MX000 con su porqué. Otra sesión con el libro, el banco,
  los recibos o la configuración de la Bandeja ocupados → MX000 «la base
  estaba ocupada…» en 0,6 a 1,3 s, y pegado otra vez entra entero. Otra
  sesión cambiando una de las funciones en ese momento → el 55P03 de
  Postgres tal cual, en 1,1 s, sin tocar nada (las dos partes del 23-dic ya
  lo dicen en español). Un tope de tiempo por
  sentencia que corta en la sección que lee o en las comprobaciones del
  final → MX000 «la base tardó más de lo que el editor espera…»; si corta
  en medio de un `create function`, el 57014 de Postgres tal cual. Nunca
  queda nada a medias.
- **Las suites, sobre la copia pegada**: c3-pruebas 150 (149 y 1 omitida),
  c6-pruebas 217 de 217, c17-pruebas 126 de 126 (el 20-dic; con la
  revisión del 23-dic, 137). Antes, con las capas y las pruebas de 7452eb8:
  147 (146 y 1 omitida), 209 de 209 y 119 de 119.
- **La rutina, como la corre la tarea de la base** (`select
  public.fn_bandeja_solo_programado()` como `editor_sql`, sin rol): registra
  exactamente los 5 cargos que el ensayo anunció, cada uno con su asiento
  (Dr la cuenta de la categoría con la obra y el CO del gasto / Cr la
  tarjeta o el banco), enlazado a su recibo, y el recibo queda en los
  puentes como «en el banco»; los otros 20 cargos de la prueba siguen
  pendientes; el libro cuadra; la cadena, los puentes y los cuadres de la
  Bandeja, en verde. En esa prueba, otra pasada no registró nada más. **No
  es una regla** (23-dic, revisión): lo que la primera pasada registra puede
  dejar a otro cargo como el único que cuadra con su gasto, y ese entra
  solo en la pasada siguiente. Pasa con dos de las razones de espera: «otro
  recibo por ese monto» y «dos cargos por ese monto» (cuando el otro cargo
  o el otro gasto se resuelven, el que quedaba ya no tiene competencia).
  Lo anunciado como «entran solos» entra en la primera pasada; lo anunciado
  como «espera» puede entrar solo más tarde, sin que nadie toque nada, y
  siempre con la misma regla (cuadra al centavo, es el único, lo confirma
  la tarjeta o el nombre del comercio). Con los datos de la prueba de la
  revisión: 6 anunciados y 6 registrados en la primera pasada; 1 más en la
  segunda (el del «otro recibo»); ninguno en la tercera.
- **Deshacer uno**, por el camino de la pantalla (el dueño con su sesión,
  `fn_bandeja_deshacer`): el cargo vuelve a pendiente, el asiento queda con
  su reverso (la misma obra y el mismo CO, al revés), el enlace deja de
  valer, el recibo vuelve a esperar su foto, la tarjeta dice «Lo
  deshiciste» y ofrece «Es ese gasto», y la rutina NO lo registra otra vez.
- **Un gasto que cuadra con un cargo ya registrado a mano y con otro
  pendiente**: el pendiente entra solo con el gasto, y el arreglo (y la
  consulta previa) lo avisan con «OJO: ese mismo gasto cuadra además con
  un cargo pendiente…».
- **Con mucho** (`c6-volumen.sh` con las capas de antes, más el resto de la
  cadena y 320 gastos sin foto inventados con su cargo: 11.931 movimientos,
  2.603 pendientes, 13.898 asientos, 4.334 recibos): el pegado tarda de 7,6
  a 9,5 s (3,8 la sección que lee y 5,3 las comprobaciones y el ensayo; en
  la copia «como producción», de 1,1 a 1,8 s). La tarea de la base registra
  de 60 a 67 en cada pasada que agota su reloj (20 s) y termina los 280
  anunciados en 5 pasadas: los mismos 280, todos enlazados y con la obra
  de su gasto. **Con muchos casos, no entran todos en la primera pasada.**

**El orden de publicar.** Probado en la puerta de la base, llamada por
llamada como las hace la pantalla de 7452eb8 contra la base ya pegada:
leer la Bandeja, «Así es», la rutina al abrir, «Registrado solo»,
«Deshacer» y la configuración contestan lo que esa pantalla sabe pintar.
Lo que NO va bien con la pantalla de antes: en la tarjeta de un cargo con
su gasto enseña el selector de obra, «Repartir entre obras» y
«Recordarlo», y la base no los obedece (registra con la obra y el CO del
gasto, y el texto lo dice; no crea regla); y los botones de «¿Cuál es?» y
«Es ese gasto» contestan «Esa opción ya no está entre las que el banco
propone…» (el cargo sigue pendiente hasta publicar). Al revés, la pantalla
de hoy con la base de antes no cambia nada: lo nuevo solo se enciende con
lo que manda la base nueva, y no llama a nada que la de antes no tenga.
Por eso, decidido el 23-dic: la app se publica PRIMERO y el arreglo se pega
después.

**La consulta previa** (la del 20-dic, ya quitada; la de hoy,
`2026-12-23-gasto-sin-foto-previa.sql`, está en «La tanda del 23-dic»): UNA
sentencia (un `select`), para la base de ANTES. No crea nada ni llama a nada que
escriba: de las funciones de la app solo usa `fn_fecha_miami` y
`fn_bandeja_prestamista` (STABLE las dos, sin permisos de dueño de la
base), `fn_bandeja_comercio` (IMMUTABLE; desde el 23-dic, para comparar el
nombre del comercio como la regla) y las tres marcas (IMMUTABLE), mirado
en `pg_proc` de una base con las capas de antes; corre igual en una transacción de solo lectura, y la
foto del catálogo y de los datos es idéntica antes y después. Es la regla
de `fn_bandeja_sin_foto` escrita sin funciones nuevas, más lo que la
rutina mira antes de registrar (que no se haya deshecho antes y «entra
solo» encendido). Enseña una fila de resumen, una por cargo que entraría
solo, una por cargo que esperaría (con su porqué) y los avisos de cargos
ya registrados sin su gasto. **Comprobado**: sus filas (movimiento,
recibos y porqué) con las marcas de antes son las de
`fn_bandeja_sin_foto(null)` después de pegar el arreglo, en la copia de
datos inventados (17 de 17), con «entra solo» apagado (17 de 17), con el
caso del cargo ya registrado (18 de 18) y en la de volumen (320 de 320,
0,3 s); y también en copias ya pegadas, con enlaces vivos y uno deshecho.
Con la regla de la revisión del 23-dic (el nombre del comercio, el cargo
ya registrado a mano y el que fue «posible duplicado»), comprobado otra
vez sobre los datos de la prueba con sus casos nuevos: 23 de 23, y los 6
que entran solos, en el mismo orden.
No se le quitó ninguna condición a la regla. Lo que no puede ver: lo que
frene la puerta del banco al registrar, lo que llegue entre la consulta y
la pasada (otro gasto u otro cargo por el mismo monto), la pasada de los
recibos que la rutina hace antes, el reloj de la rutina y el interruptor
nuevo (que no existe antes del arreglo y nace encendido). Y lo que dice es
de LA PRIMERA pasada: un cargo que enseña como «esperaría» por «otro
recibo» o por «dos cargos» puede entrar solo en una pasada posterior (ver
arriba, «La rutina»); antes la consulta decía «pueden ser menos, nunca
más», y eso solo vale para la primera.

**Para repetirlo**: con los archivos de hoy, en «La tanda del 23-dic»,
abajo (los del 20-dic ya no están).

Al rehacerlo: los textos salen de las capas y las huellas de antes y de
hoy, de dos bases del banco (una con las capas de antes y otra con las de
hoy enteras); si cambia una capa, cambia su huella y hay que rehacerlo
entero y comparar otra vez la foto del catálogo.

### C-F43 (22-dic): la pantalla

Lo de `js/conta.js` de C-F43 quedó a medias el 20-dic (los botones de
«¿Cuál es?» que traen su acción, la recomendación fija y los textos de
«Registrado solo») y se terminó aquí, mirándolo contra lo que contesta el
banco de pruebas con las capas terminadas. No cambia qué se registra: eso
lo deciden las capas. Lo que hace la pantalla:

- **La recomendación fija.** Una recomendación «gasto» que trae `recibo` en
  sus datos es el gasto de Operaciones: la obra, la cuenta y el CO son los
  de ese gasto. No lleva lista de obras, ni «Repartir entre obras», ni
  «Recordarlo»; debajo va la línea de Operaciones (`porque`: el día, la
  obra, el CO, la nota, «sin foto», y si no entró solo, por qué). Su «Así
  es» manda los datos tal cual.
- **Los botones que traen su acción.** En «¿Cuál es?» (dos gastos del mismo
  monto) y en lo deshecho («Es ese gasto»), cada botón trae lo que se
  registraría (`accion: gasto`, `datos: {recibo}`), no una opción del
  banco: tocarlo no llama a nada, enseña el texto con «Así es» y «No es
  esa», y «Así es» manda eso mismo como recomendación.
- **«Registrado solo».** El aviso dice con qué entró («…con el gasto que
  anotaste en Operaciones (su obra y su CO)…», o las dos cosas si en la
  misma pasada entró también algo de una regla), y la nota de la lista lo
  explica.

Tres retoques que salieron al compararlo con el banco (22-dic):

1. **«Lo que dice el banco», en «Más opciones».** Para el banco (c6) ese
   cargo es un recibo que espera su foto, y su texto lo dice con palabras
   de programa y manda a «resolverlo allí», justo lo contrario de la
   tarjeta de arriba. En las tarjetas de estos cargos (`rec.sin_foto`) la
   pantalla dice en llano que aquí no hace falta y que lo que toca hacer
   está arriba. El texto de c6 no se tocó (ver «Lo que queda en las capas»).
   (23-dic, revisión: ese texto fijo sale SOLO cuando el banco dice eso
   —su motivo es `ticket_en_bandeja`—; si el banco tiene el cargo como otra
   cosa y trae su propia propuesta, se enseña lo que el banco dice y sus
   botones.)
2. **«¿Tienes la foto del recibo de esta compra?…»** ya no sale debajo de
   una recomendación con su gasto de Operaciones. Pasaba cuando el cargo
   llegó antes de que se anotara el gasto (el banco lo sigue teniendo «sin
   ticket»): la nota decía «si el recibo llega después, te aviso arriba
   para cambiarlo», y la tarjeta, «si después subes su foto, se queda con
   este registro».
3. **La nota de «Registrado solo»** cuando todo lo que hay ahí entró con su
   gasto de Operaciones: ya no empieza por «Entraron solos porque me
   dijiste que lo de esos comercios entrara así…» (de esos comercios Edgar
   no dijo nada). Mezclados, dice las dos cosas, como antes.

**Las pruebas.** `f19-capturar.js` lleva cuatro guiones nuevos, con datos
inventados («ZZ…»); en cada uno el gasto sin foto y su cargo nacen dentro
del guion, así que la semilla y la Bandeja del principio no cambian. Cada
guion comprueba al capturar lo que la base contestó (si una capa cambia de
idea, la captura falla y lo dice):

- `sinfoto`: un gasto y su cargo, sin dudas: se recomienda, la rutina lo
  registra sola, se deshace, la rutina corre otra vez y no lo toca, y «Es
  ese gasto» lo une otra vez.
- `sinfoto_cual`: dos gastos del mismo monto en dos obras y un cargo: no se
  elige solo; «¿Cuál es?», y el segundo botón registra su gasto.
- `sinfoto_mano`: el cargo llegó antes que el gasto y nada lo confirma: no
  entra solo; contestado a mano con otra obra, la Bandeja frena y pide el
  porqué; con su «Así es», entra con la obra del gasto.
- `sinfoto_cambio`: el gasto se fechó después del cargo (no entra solo) y,
  con la tarjeta ya leída, su total cambia en Operaciones: el «Así es» de
  lo leído contesta «cambio» y la tarjeta pasa a decir qué corregir.

`pantalla.js` los repite en la escena de la fase 19 (16 comprobaciones,
«(C-F43)»): la base simulada solo contesta a la llamada que se capturó, con
esos datos y esas opciones, ni una llave de más. Dos toques seguidos en
cada «Así es» y en «Deshacer» dan una sola llamada. La escena 4b de la
integración (`SOLO=int15`, con una base hecha a mano) sigue, con la nota de
la lista al día y una comprobación más (los dos tipos juntos). Con el
`conta.js` de antes de los tres retoques, 5 de las 16 salen en rojo (las
que miran «Lo que dice el banco», la nota de la foto y la nota de la
lista), y 1 de la escena 4b.

**Las capturas, otra vez del banco.** Las cuatro (`pantalla-f12.json`,
`-f15`, `-f16` y `-f19`) ya estaban viejas en el árbol de antes de C-F43
(`7452eb8`): `pantalla.js` entera daba ahí 4 comprobaciones en rojo, las
cuatro de «la base simulada está al día con el árbol» (y 1.756 en verde);
y C-F43 cambió después c3, c6 y c17. Se sacaron otra vez con sus
capturadores, sin tocar ninguna a mano.

En este banco no había plantilla `g16a` y cada sesión solo puede crear las
bases de su prefijo, así que se armó una igual, `cf43b_g16a`: la cadena
c1…c16 del árbol de antes de C-F43, con la receta de siempre.

```bash
cd /home/user/max-power-panel/pruebas/conta
D=../../docs/conta   # (para la plantilla: las capas del árbol de ANTES del cambio)
export PGPORT=5433
./correr.sh mia_g16a 03-storage-simulacro.sql $D/c1-plan-de-cuentas.sql $D/c2-libro.sql \
  $D/c3-puentes.sql 06-produccion-facturas.sql $D/c4-estados.sql $D/c6-banco.sql 05-puentes-correr.sql
runuser -u postgres -- psql -X -q -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 -d mia_g16a \
  -f ../seguridad/00-vault-shim.sql
for f in c7-plaid s1-mfa p1-stripe c8-contador c9-cierre c10-costo-obra c11-emision c12-wip \
         c13-cedula c14-subs c15-nomina c16-tablero; do
  PGPASSWORD=editor_sql psql -X -q -1 -v ON_ERROR_STOP=1 -h 127.0.0.1 -p 5433 -U editor_sql \
    -d mia_g16a -o /dev/null -f $D/$f.sql
done
# y las capturas, con el árbol de hoy encima de esa plantilla
cd ../.. && for n in 12 15 16 19; do node pruebas/conta/f$n-capturar.js mia_c$n mia_g16a; done
```

Que esa plantilla da lo mismo que `g16a` se comprobó antes de usarla:
capturando sobre ella con el árbol de antes y comparando hoja por hoja con
las capturas que estaban en el repositorio. f19: 12 hojas distintas de
58.607 (el nombre de la plantilla, el orden de dos compras iguales y un
tiempo); f12: 3 de 14.823 (el nombre y el orden de dos filas de un CSV);
f15, con cada lista de filas resuelta: 21 de 23.017 (el nombre y el orden
de filas del mismo día); f16: 108 de 36.939 aparte de los tiempos, todas
en «conexiones» y en las alarmas de «cobros en línea», por la edad de la
instalación: una plantilla recién armada todavía no dice «la rutina no ha
corrido nunca desde que se instaló» ni «Su revisión automática nunca ha
corrido» (la de siempre llevaba días instalada), así que sale con un
problema menos en cada sitio. Ninguna escena de `pantalla.js` miraba eso.
Las capturas guardan de qué plantilla salieron; las comprobaciones de
`pantalla.js` que pedían `g16a` aceptan también `<prefijo>_g16a`
(`esG16a`).

**Corridas** (22-dic, con el árbol de hoy):

- `pantalla.js` entera: 1.788 en verde, ninguna en rojo, «Todo en orden»
  (unos 19 minutos). Antes de C-F43 (el árbol `7452eb8` con sus capturas):
  1.756 en verde y 4 en rojo. Las 28 de más: las 16 de la fase 19 y 12 de
  la escena 4b de la integración (11 venían del 20-dic; 1 es de hoy).
- `SOLO=f19`: 306 en verde (290 antes de los guiones nuevos); `SOLO=int15`:
  44 (43 antes).
- `pruebas/e*.js` (las 20, una detrás de otra): todas en verde, con las
  mismas cuentas que antes de tocar `conta.js` (e0 34, e9 29, e11 42,
  e12 29, e13 42, e14 13, e25 30, e27 127, e34 10, e35 32, e36 15, e37 18,
  e38 10, e39 37, e40 19, e41 13, e42 13, e43 21, e44 21, e45 20).

**Lo que queda en las capas** (la pantalla no lo arregla; no se tocó SQL):

- El texto de c6 para el cargo cuyo ticket es un gasto sin foto («…espera
  en la bandeja de los puentes (puentes_bandeja…)… Un gasto no entra al
  libro sin su papel… Resuélvelo allí…») sigue saliendo donde se enseñe el
  texto del banco fuera de la Bandeja nueva.
- Lo que la rutina registró sola llega a «Registrado solo» sin marca
  (`solos` no trae `sin_foto`, que sí viene en lo que devuelve la rutina):
  la pantalla lo reconoce por su texto («…que anotaste en Operaciones…»).
- (Arreglado el 23-dic, ver «la revisión».) Con `recibo` en los datos, la
  base tomaba la obra, la cuenta y el CO del gasto como estuviera en ese
  momento: si la obra del gasto cambiaba en Operaciones con la tarjeta ya
  leída (mismo total y misma fecha), el «Así es» de lo leído registraba a
  la obra nueva sin avisar «cambio».
- Después de un cambio grande del total, el cargo se queda con la propuesta
  del banco de cuando cuadraba (`ticket_en_bandeja`) hasta que el banco lo
  mire otra vez, y su tarjeta dice «Ya subiste el recibo de esta compra,
  pero le falta un dato…» de un gasto que no tiene foto.
- Contestado a mano con otra obra, `fn_bandeja_validar` dice que está bien
  y el freno llega al registrar (`fn_bandeja_hacer`): la pantalla lo enseña
  entonces, con su porqué.
- «No entró solo porque lo de «entra solo» está apagado.» es también lo que
  dice la tarjeta cuando lo apagado es solo la casilla de estos gastos
  (`solo_sin_foto`), que en esta versión no tiene interruptor en pantalla.

### C-F43 (23-dic): la revisión

Unos revisores independientes miraron todo lo de C-F43 (las capas, el
arreglo y la pantalla) y dejaron doce hallazgos. Cada uno se reprodujo
primero en el banco con el árbol de antes de esta ronda; los doce eran
ciertos. De las capas solo cambió `c17-bandeja.sql` (la marca sigue en
2026122001: nada de esto está en producción); c3 y c6 no se tocaron, así
que las partes de c6 son las mismas.

**Lo que cambió en la regla** (`fn_bandeja_sin_foto`, c17):

- **«El banco nombra a su comercio»** (lo que deja entrar solo a un gasto
  que no dice con qué tarjeta se pagó) se miraba contra todo lo que el
  banco escribe: bastaba una palabra del proveedor en la ciudad o en las
  palabras del propio banco. Ahora se comparan los dos NOMBRES
  (`fn_bandeja_nombra(proveedor, descripción)`, nueva; solo compara
  textos): el del comercio que el banco escribe, sin sus palabras, el
  número de la tienda, la ciudad ni el estado, y el proveedor anotado. Con
  dos palabras o más en los dos: el mismo nombre, o dos palabras seguidas
  en común que no sean las dos de las que llevan muchos comercios (SUPPLY,
  ELECTRIC, FERRETERIA…). Con una sola palabra: esa palabra, si no es de
  las comunes. Es más estricta que antes a propósito: lo que deja de
  entrar solo no se pierde, espera un «Así es». Prueba 127.
- **El cargo que fue «posible duplicado»** y se contestó «no es el mismo»:
  la regla lo daba por único y la puerta de «entra solo» lo negaba (la
  rutina lo intentaba en cada pasada). Ahora la regla dice lo mismo que la
  puerta: no entra solo (`por: fue_duplicado`). Prueba 128.
- **El cargo de ese monto que ya se registró a mano** sin unirlo a su gasto
  no contaba, y otro cargo igual que llegara después entraba solo: la
  compra, dos veces en el libro. Ahora cuenta (`por: ya_registrado`; el
  candidato trae el día del otro en `otro_registrado`): se pregunta.
  Prueba 129, y la 213 de `c6-pruebas.sql`, que esperaba «unico» ahí.

**Lo que cambió al contestar** (`fn_bandeja_validar` y `fn_bandeja_hacer`):

- Los botones de «¿Cuál es?» y «Es ese gasto», y la recomendación,
  llevan ahora la cuenta, la obra y el CO que la tarjeta enseña
  (`datos: {cuenta, proyecto_id, co, recibo}`). Si el gasto cambió de
  obra, de CO o de categoría en Operaciones después de leer la tarjeta,
  «Así es» no registra: contesta `cambio` con lo que dice ahora («Ese
  gasto cambió en Operaciones después de que abriste esta tarjeta (ahora
  dice: …, obra …). No registré nada: mira su tarjeta otra vez.») y la
  pantalla pinta la tarjeta al día. Prueba 130.
- Los frenos de la puerta del banco que hablan del gasto («El gasto N de
  Operaciones…») ya no llegan con el número interno ni mandan a «su
  tarjeta de la Bandeja»: la Bandeja contesta `cambio` y nombra el gasto
  por su día y su obra. Solo llegan a la pantalla cuando el gasto cambia
  en otra sesión entre que la Bandeja mira y la puerta registra: lo
  prueba la escena 7e de `c6-concurrencia.sh`.

**Las pruebas nuevas.** `c17-pruebas.sql`, de la 127 a la 137 (137 filas).
Con la c17 de antes de la ronda fallan la 127, la 128, la 129 y la 130;
de la 131 a la 137 guardan condiciones que ya estaban y que ninguna
prueba miraba. Se midió cambiando cada condición a mano en una copia y
corriendo las pruebas: de 57 cambios en c17, 52 los pilla alguna prueba;
de 9 en la puerta de c6, 5 (la 137). Los 9 que quedan no cambian ningún
resultado, no se pueden montar en una prueba de una sola sesión o solo se
ven con dos sesiones a la vez. En
`c6-pruebas.sql` el comercio inventado de las pruebas de C-F43 pasó de
«ZZ FERRETERIA» a «ZZ FERRETERIA LUZ» (una sola palabra común ya no es un
nombre) y la 213 espera `ya_registrado`.

**«Pueden ser menos, nunca más» no era verdad.** Lo que el arreglo y la
consulta previa anuncian como «entran solos» es lo de la PRIMERA pasada.
Un cargo anunciado como «espera» por «otro recibo por ese monto» o por
«dos cargos» puede entrar solo en una pasada posterior, cuando lo que la
primera registró lo deja como el caso único. Se dice ahora en la consulta,
en la cabecera del arreglo y arriba, en «La rutina, como la corre la tarea
de la base».

**La pantalla.** «Lo que dice el banco» (el texto fijo de estos cargos)
solo sale cuando el banco dice eso (`ticket_en_bandeja`). Dos guiones
nuevos en `f19-capturar.js` y sus escenas en `pantalla.js`:
`sinfoto_obra` (la obra del gasto cambia con la tarjeta leída: `cambio`,
la tarjeta al día, y el segundo «Así es» registra a la obra nueva) y
`sinfoto_otra` (el banco tiene el cargo «sin ticket» con su propia
propuesta: se enseña su texto y su botón). Con el `conta.js` de antes de
la ronda, 2 comprobaciones de la fase 19 salen en rojo.

**La captura de la fase 16.** Sacada de una plantilla recién armada salía
con alarmas distintas de las de siempre («la rutina no ha corrido nunca
desde que se instaló», «Su revisión automática nunca ha corrido»): 141
hojas distintas de la captura de antes de C-F43, sin contar relojes ni
números al azar. `f16-capturar.js` fija ahora la edad de la instalación
(13 días) antes de capturar, en sus cuatro bases; quedan 5 hojas
distintas: el nombre de la plantilla y las huellas de las cuatro capas
que C-F43 cambió. Las capturas de esta ronda (`-f16` y `-f19`) salieron de
una plantilla `cf43e1_g16a`, armada con la receta de arriba.

**El arreglo, rehecho.** 18 funciones (una más: `fn_bandeja_nombra`). Sale
tal cual del generador con las capas de ese momento. Probado otra vez
(23-dic; el cierre del mismo día, más abajo, cambia otra vez c17 y NO rehace
este archivo: lo sustituye el de la tanda del 23-dic):

- pegado dos veces en una copia limpia «como producción» con las capas de
  `7452eb8`: 8 filas «ok:» la primera vez; la segunda, «ya tenía las tres
  marcas…»; catálogo (6.713 líneas) y datos (142 tablas) idénticos entre
  los dos pegados. Contra esa misma copia con las capas de hoy pegadas
  enteras (c3, las tres partes de c6 y c17): catálogo igual salvo el
  comentario de `fn_banco_huellas()` y `fn_libro_huellas()` (quién selló y
  cuándo), datos iguales.
- lo mismo en la copia con datos inventados (33 filas; segunda vez «ya
  tenía», todo idéntico).
- la consulta previa contra la regla: solo lee (catálogo y datos iguales,
  y corre en una transacción de solo lectura), 26 filas; sus 23 filas de
  cargos (6 entrarían solos, 17 esperarían) son las de
  `fn_bandeja_sin_foto(null)` después de pegar, con el mismo orden en los
  que entran.
- la rutina como la tarea de la base: 6 anunciados, 6 registrados; 1 más
  en la segunda pasada (el del «otro recibo»); ninguno en la tercera.

**Corridas** (23-dic; las suites enteras, cada una en su copia de una base
limpia con el árbol de hoy; «antes» es el árbol de antes de la ronda):

| | antes | hoy |
|---|---|---|
| `c3-pruebas.sql` | 150 (149 y 1 omitida) | 150 (149 y 1 omitida) |
| `c6-pruebas.sql` | 217 de 217 | 217 de 217 |
| `c17-pruebas.sql` | 126 de 126 | 137 de 137 |
| `c9-pruebas.sql` | 41 de 41 | 41 de 41 |
| `c10-pruebas.sql` | 84 de 84 | 84 de 84 |
| `c16-pruebas.sql` | 69 (63 y 6 omitidas) | 69 (63 y 6 omitidas) |
| `c6-concurrencia.sh` | 39 comprobaciones (sin la 7e; no se corrió en esta ronda) | 43 ok, 0 en rojo |
| `SOLO=f19 pantalla.js` | 306 | 309 |
| `pantalla.js` entera | 1.788 | 1.791, ninguna en rojo |

Las pruebas de hoy contra las capas de antes de la ronda: `c17-pruebas`
133 y 4 en rojo (127 a 130); `c6-pruebas` 216 y 1 en rojo (la 213);
`c6-concurrencia.sh` 41 y 2 en rojo (las dos de la 7e que miran el texto).

**Lo que hay que saber antes de pegarlo.** La comparación de nombres es
más estricta y no se pudo medir con datos de verdad (aquí solo hay datos
inventados): antes de pegar, la consulta previa dice cuántos entrarían
solos con la regla nueva. Y `ya_registrado` cuenta cualquier cargo del
mismo monto registrado a mano en la ventana de fechas, sea o no de esa
compra: en la duda, pregunta.

### C-F43 (23-dic): el cierre

Una segunda revisión independiente dio C-F43 por listo con cuatro hallazgos
menores y una cosa vista de paso. Los cinco se reprodujeron en el banco con
el árbol de antes y se arreglaron en `c17-bandeja.sql` (la marca sigue en
2026122001: nada de C-F43 está en producción). c3 y c6 no se tocaron (las
partes de c6 son las mismas), ni `js/conta.js` ni sus capturas. El arreglo
del 20-dic (`2026-12-20-gasto-sin-foto.sql`) y su consulta previa NO se
rehicieron y se quitaron del repositorio: los sustituye el arreglo de la
tanda del 23-dic (`2026-12-23-bandeja-gastos-y-depositos-1de2.sql` y
`-2de2.sql`; abajo, «La tanda del 23-dic»), que lleva lo de aquí (funciones
nuevas y una firma que cambia: abajo).

**1. Lo lento (lo principal).** La tarjeta de cada cargo llamaba a
`fn_bandeja_sin_foto`, que hacía TODAS las cuentas cada vez (todos los
cargos pendientes contra todos los gastos sin foto) y, desde la revisión,
comparaba además el nombre de cada par. Ahora:

- `fn_bandeja_sin_foto_lote(movimiento?)` (nueva) hace las cuentas una vez:
  los gastos candidatos y, de los cargos pendientes, solo los que tienen el
  monto de alguno. Con un movimiento, solo los gastos de sus días. Si no hay
  ningún gasto sin foto por registrar en esas fechas, sale sin mirar nada.
- `fn_bandeja_sin_foto_de(movimientos[], lote)` (nueva) saca de ese lote la
  respuesta entera de unos cargos (lo que cuadra y lo que se les parece). El
  nombre que escribe el banco se saca una vez por texto distinto, y solo si
  hace falta.
- `fn_bandeja_sin_foto(movimiento?)` sigue con su firma (la llaman la
  validación, la rutina y la puerta de c6): el lote de ese cargo, mirado en
  el momento, y lo suyo.
- `fn_bandeja_leer` pide el lote UNA vez por llamada y, grupo a grupo (las
  tarjetas sueltas, de 24 en 24), lo de sus tarjetas; a cada una le pasa lo
  suyo en `p_ctx.sf` (`fn_bandeja_recomendar`: sin `sf`, la tarjeta lo mira
  por su cuenta; con `sf` nulo, «ya se miró: nada»; con un objeto, eso).
  `fn_bandeja_sin_foto_rec` cambia de firma, de `(uuid)` a `(uuid, jsonb)`
  (la capa borra la vieja con `drop function if exists`), y ya no vuelve a
  hacer las cuentas para escribir el texto de cada botón: lo dice
  `fn_bandeja_sin_foto_validar(monto, datos, regla)` (nueva), la misma que
  usa `fn_bandeja_validar`.
- Lo que la tarjeta ENSEÑA sale del lote; lo que se REGISTRA lo vuelve a
  mirar la validación en el momento, y la puerta de c6 otra vez. La rutina
  ya pedía la regla una sola vez por pasada.

**Lo mismo, letra por letra.** Sobre la base de volumen (la Bandeja de un
cierre de `c17-volumen.sh`) con los 31 gastos sin foto sembrados, 927
tarjetas, antes y después del cambio de lo lento: el md5 de la regla cargo a
cargo (927), el de la regla entera, el de `fn_bandeja_sin_foto_rec` (927) y
el de `fn_bandeja_recomendar` (927): 2.782 líneas idénticas; la lectura
entera (`fn_bandeja_leer`, con los mismos cortes): 1.901 líneas idénticas;
y sin gastos sin foto (903 tarjetas, 1.853 líneas), también. Con todo lo
demás del cierre encima (los nombres, el texto), repetido con la capa final:
la regla, cargo a cargo y entera, sigue idéntica (la semilla no trae ninguno
de los nombres que cambian); de las 1.854 huellas de las tarjetas cambian 2
y de las 1.901 líneas de la lectura entera, 3: las de la única tarjeta que
lleva el texto corregido («Lo que contestaste estos días»); sin gastos sin
foto, la lectura entera sigue idéntica.

**Medido** (23-dic, banco local de cuatro núcleos compartido con otros
trabajos; tres rondas con las cuatro bases una detrás de otra, carga media
de 1 a 3; «antes» es el árbol de antes del cierre):

| 927 tarjetas, 31 gastos sin foto | antes | hoy |
|---|---|---|
| la regla para un cargo (mediana) | 12,0 a 14,8 ms | 7,3 a 8,0 ms |
| la regla, cargo a cargo, los 857 cargos | 11,0 a 12,7 s | 6,2 a 6,9 s |
| recomendar las 927 tarjetas de una en una | 14,8 a 17,2 s | 8,3 a 8,6 s |
| leer por partes (reloj de 250 ms): llamadas | 37 a 41 | 13 a 20 |
| … entre todas | 17,0 a 22,7 s | 3,9 a 6,3 s |
| … la PRIMERA llamada (tope: 800 ms) | 1.177 a 1.589 ms | 415 a 646 ms |
| leer con el reloj de fábrica (una llamada) | 2,7 s y recomienda 140 de 927 | 1,35 a 1,64 s y las recomienda todas |

| 903 tarjetas, ningún gasto sin foto | antes | hoy |
|---|---|---|
| la regla para un cargo (mediana) | 4,7 a 5,0 ms | 0,4 a 0,5 ms |
| leer por partes: llamadas | 11 a 24 | 10 a 24 |
| … entre todas | 3,1 a 8,2 s | 2,7 a 8,6 s |
| … la primera llamada | 395 a 554 ms | 367 a 746 ms |
| leer con el reloj de fábrica | 1,56 a 1,73 s | 1,42 a 1,80 s |

Con gastos sin foto la lectura queda como sin ellos. Con la máquina cargada
(las cuatro bases a la vez, y otros trabajos) todo sube: la primera llamada
llegó a 1.019 ms con gastos (la capa de hoy) y a 1.008 sin ellos (la de
antes); que esa llamada pasa a veces de 800 ms con la máquina ocupada ya
estaba dicho del 14-dic (la fila de `c17-volumen.sh`, arriba).
**Lo que sigue costando y no se tocó**: cada llamada de leer hace primero lo
barato de todo lo que se le pide (de quién es cada pendiente y qué pensaba
c6), y la pantalla pide cada vez todo lo que falta: con cientos de
pendientes eso se lleva buena parte del reloj de cada llamada, haya o no
gastos sin foto. Y la regla para UN cargo (la validación y la puerta de c6,
dos veces por cargo que se registra con su gasto) cuesta unos 8 ms cuando
hay gastos sin foto en sus días, casi todo en preparar la consulta.

**`c17-volumen.sh` lo guarda.** Su semilla lleva ahora 31 gastos sin foto y
25 cargos para ellos (la fila del guion, arriba). Con la c17 de antes del
cierre: «ALGO FALLA», 33 «ok» y 8 en rojo (con 414 pendientes, 21 llamadas
de leer donde se admiten 6; con 1.035, 38 llamadas y la peor de 2.547 ms;
en la Bandeja de un cierre, la peor de 1.863 ms y la lectura sin terminar en
40 llamadas; y la regla «una vez para todos», que no existía). Con la de
hoy, dos corridas a solas: «TODO BIEN», 45 «ok» las dos (con 414: 4
llamadas, la peor de 308 y de 316 ms; con 1.035: 9 y 14 llamadas —se
admiten 14—, la peor de 669 y de 514 ms; el cierre: 19 y 14 llamadas, la
peor de 599 y de 730 ms; 0 cargos distintos entre la regla de todos y la de
uno en uno; la rutina registra solos 6 de 6) y `c17-pruebas.sql` 141 de 141
encima. Una corrida anterior del mismo día, con más carga en la máquina,
acabó en «ALGO FALLA» por una sola línea: la primera llamada del cierre, 837
ms. Los topes son los de siempre (6 y 14 llamadas, 800 ms): el número de
llamadas depende de la carga de la máquina (lo dice el guion), y con 1.035
la segunda corrida quedó justo en el tope.

**2. El nombre propio.** `fn_bandeja_nombra` todavía daba por «el banco lo
nombra» a OTRO comercio que compartiera dos palabras seguidas con el
proveedor, una fuera de la lista de las comunes («ZZUNO Tile Depot» y «ZZDOS
TILE DEPOT 0042 OCALA FL»), y a un proveedor de una palabra cualquiera que
no estuviera en la lista («Gasolina» y «ZZDOS GASOLINA Y MAS…»): sin los 4
últimos de la tarjeta, la rutina registraba sola el cargo de otro comercio
con la obra de ese gasto (reproducido las dos veces). Ahora
(`fn_bandeja_nombra_cuadra`, sobre las palabras que deja
`fn_bandeja_nombra_palabras`):

- lo que coincide tiene que llevar LA PRIMERA PALABRA PROPIA del proveedor
  (la primera que no es de las comunes): sola, si alguno de los dos nombres
  es de una palabra; con la de al lado, si los dos tienen más;
- un proveedor de una sola palabra tiene que ser, además, la primera propia
  del nombre que escribe el banco (así no depende de la lista);
- un proveedor sin ninguna palabra propia («Gasolina», «Tile Depot», «ZQ
  Electric Supply») no cuenta nunca, salvo las cadenas cuyo nombre entero
  son palabras de esas (HOME DEPOT, CITY ELECTRIC), que valen solo enteras;
- la lista de las comunes crece (casi 300: lo que se vende en la obra, el
  carro, la comida, lo que pone el banco, en inglés y en español).

Lo que deja de contar no se pierde: se propone de un toque, con su obra, y
la tarjeta dice que ni la tarjeta ni el comercio lo confirman. Las 54 formas
de las cadenas que `fn_bandeja_comercio` conoce se siguen nombrando a sí
mismas y ninguna nombra a otra; los 17 casos de la prueba 127 no cambian.
Prueba 138 (43 casos: 11 que no y 32 que sí). Queda dicho: la lista es
finita; un nombre cuya única parte propia tiene menos de tres letras o
números, con una palabra genérica que no esté en la lista, todavía podría
cuadrar con otro que la comparta. **(Sustituida el mismo día: la comparación
de hoy es «el mismo nombre, entero»; abajo, en «La revisión de la entrega
única»; y el 24-dic cambió otra vez, en «La regla del 24-dic y lo que se entrega».)**

**3. Con el recibo, cada dato que llega se compara.** `fn_bandeja_validar`,
con `recibo` y SIN `cuenta`, cambiaba la obra o el CO que llegaban por los
del gasto, sin decirlo, y registraba. Ahora cada uno de los tres (cuenta,
obra, CO) que llega se compara con el del gasto; si alguno no es el mismo,
contesta `cambio` con lo que dice el gasto y no registra nada. Solo con el
recibo (como lo manda la rutina) se toman los del gasto, como antes. Prueba
139.

**4. Dos textos.** La tarjeta del cargo «ya registrado sin unir» mandaba a
«Lo contestado»; esa parte de la pantalla se llama «Lo que contestaste estos
días» (prueba 129, corregida). Y este README ya no apunta el tamaño del
arreglo del 20-dic (decía dos números distintos).

**5. Visto de paso: la tarjeta del otro cargo.** Al unir el gasto a uno de
dos cargos, al otro (y al que solo se le parecía) el banco le seguía
proponiendo «su ticket ya está subido y espera», y su tarjeta decía «Ya
subiste el recibo de esta compra, pero le falta un dato… este cargo se casa
solo con él», hasta la siguiente pasada del banco. Ahora `fn_bandeja_hacer`,
al registrar con un gasto, le pide al banco que mire en el momento los otros
cargos pendientes cuya propuesta nombra ese gasto (`fn_banco_casar`, de c6,
sin cambios: unos 13 ms cada uno, doce como mucho; si alguno no se puede
mirar, lo hará la siguiente pasada). Prueba 141. Sin tocar: mientras el
gasto sigue libre, el cargo de otro total que se le parece dice eso mismo
(«Ya subiste el recibo… le falta un dato») cuando ese gasto ya tiene un
cargo que cuadra exacto; no es verdad del todo (es un gasto sin foto), pero
protege: no deja registrarlo dos veces.

**Corridas** (23-dic; cada suite entera en su copia limpia de una plantilla
armada con la receta de arriba —hasta c16— y la `c17-bandeja.sql` de hoy
pegada encima):

| | antes del cierre | hoy |
|---|---|---|
| `c17-pruebas.sql` | 137 de 137 (sobre la Bandeja llena de `c17-volumen.sh`) | 141 de 141 (y 141 de 141 sobre la Bandeja llena) |
| `c6-pruebas.sql` | no se corrió otra vez (217 de 217 en la revisión) | 217 de 217 |
| `c3-pruebas.sql` | no se corrió otra vez (150, 1 omitida, en la revisión) | 150 (149 y la 45 omitida: sin Storage) |
| `c9-pruebas.sql` | no se corrió | 41: 40 y 1 omitida (la 41: esa plantilla no trae c18) |
| `c10-pruebas.sql` | no se corrió | 84 de 84 |
| `c16-pruebas.sql` | no se corrió | 69 (63 y 6 omitidas, las de siempre) |
| `c6-concurrencia.sh` | no se corrió | 43 ok, 0 en rojo |
| `c17-volumen.sh` (con la semilla nueva) | «ALGO FALLA»: 33 ok, 8 en rojo | «TODO BIEN»: 45 ok |

Las pruebas de hoy contra la capa de antes del cierre: `c17-pruebas` 136 y 5
en rojo (la 129, por el texto, y de la 138 a la 141). `pantalla.js` no se
corrió: ni `js/conta.js` ni ninguna captura cambian (el texto corregido solo
está en la capa y en su prueba).

### C-F44 (23-dic): el gasto de Operaciones sin foto cuyo cargo YA estaba registrado

C-F43 resolvió el cargo que llega DESPUÉS del gasto: el cargo pendiente entra
al libro con ese gasto, una vez. Quedaba el otro orden: Edgar registra a mano
el cargo de una compra y después alguien anota en Operaciones, sin foto, el
gasto de esa misma compra. Nada los unía: el gasto esperaba su foto y, al
subirla, entraba otra vez al libro. C-F44 los une SIN mover el libro. El
diseño entero está en `docs/conta/en-curso/2026-12-23/cf44-diseno.md`; aquí,
lo que se construyó y cómo se probó. Las tres marcas quedan en **2026122301**
(c3, c6 y c17). Nada de esto está en producción (ni lo de C-F43): lo lleva el
arreglo de la tanda del 23-dic, en dos partes (abajo, «La tanda del 23-dic:
el arreglo en dos partes y sus dos consultas previas»), y la lista de lo que
tiene que llevar está al final de este apartado.

**c3 (`c3-puentes.sql`).** Una tabla nueva, `puente_en_banco`: una fila por
gasto unido a un cargo ya registrado (`origen` `solo`, lo unió la rutina, o
`toque`, lo unió Edgar) y una fila por cada «no son la misma compra» (`origen`
`no`). Guarda lo que el gasto decía al unirse (`documento`) y un sello. El
enlace VALE mientras la fila no esté soltada (`suelto_el` vacío), no sea un
«no» y el asiento del cargo siga vivo: si el registro del cargo se deshace en
Banco, la fila no se toca y deja de valer sola. Nunca se edita ni se borra:
se suelta (una guarda y dos disparadores lo cuidan; ni con la marca de la
transacción se le cambia otra cosa). Solo el dueño la lee; nadie la escribe
por la API. El puente del recibo (`fn_puente_recibo_plan`, por
`fn_puente_recibo_en_banco`) da el gasto unido por «no_aplica: en_banco», como
al de C-F43, sin asiento propio; su foto, si llega, queda de comprobante y no
lo mete otra vez; si el gasto cambia después (total, CO, categoría, obra)
queda esperando con `en_banco_cambio`; no se borra (`fn_puente_no_se_borra`).
`fn_puentes_en_banco_igual(recibo, asiento)` dice si el asiento del cargo
«dice lo mismo» que el gasto (dos líneas, la del gasto a la cuenta de su
categoría por su total, con su obra y su CO; la cuenta que no lleva obra se
da por igual aunque el gasto diga una) y, si no, en qué difieren (`partido`,
`cuenta`, `obra`, `co`). `fn_puentes_verificar` pasa de 13 a 14 controles: el
nuevo, `enlaces` (un gasto, un solo enlace vivo; cada fila con su sello; los
disparadores encendidos).

**c6 (`c6-banco.sql` y sus tres partes).** No hay puerta nueva: la de siempre,
`fn_banco_casar_con(movimiento, con, motivo)`, entiende cuatro llaves más
junto al recibo: `{"recibo": N, "une": "toque"}` (o `true`: lo une Edgar) y
`"une": "solo"` (lo une la rutina) unen el gasto al registro de ese cargo
(por dentro, `fn_banco_unir_gasto`, que no está en la API); `separa`
suelta la unión y deja escrito el «no»; `no` escribe «son dos compras» sin
haber unido; `quita_no` lo retira. Unir no mueve ni un asiento: contesta
`{unido: {recibo, asiento, numero, ya}}` (`ya`, si ese par ya estaba unido).
No une un cargo pendiente, un registro que no dice lo mismo, un par del que
se dijo «no», ni el mismo gasto a dos cargos. En un mes cerrado o en una
cuenta ya conciliada solo une con el toque de Edgar, nunca la rutina. `{recibo}` solo sigue siendo «Llegó su recibo». Y
`fn_banco_descasar_interno`, al deshacer el registro de un cargo, vuelve a
mirar los gastos que tenía unidos: sin foto vuelven a esperar; con foto
entran por su puente.

**c17 (`c17-bandeja.sql`).** La regla, calculada en el momento y nunca
guardada, es `fn_bandeja_en_banco`: de cada gasto sin foto que cuadra exacto
con un cargo ya registrado de la cuenta con que dice que se pagó, o se une
solo (un solo par, dicen lo mismo, mes abierto, cuenta sin conciliar, el
gasto no está fechado después del cargo, la casilla del gasto sin foto está
encendida y, desde el 24-dic, el banco nombra al proveedor del gasto y el
cargo es una compra) o se pregunta, con su motivo y sus botones:

| motivo | lo que Edgar ve |
|---|---|
| `dos_cargos` | un botón por cargo («1.º», «2.º» si se llaman igual; «(corrige su registro)» en el que no dice lo mismo) y «Ninguno: son otras compras» |
| `dos_gastos` | un aviso por cada gasto: «Sí, es este» y «Son dos compras» |
| `otra_obra`, `otro_co` | «Vale lo del gasto: corrige el registro», «Vale lo registrado: cambia el gasto» (si el registro tiene una obra dada de alta) y «Son dos compras» |
| `otra_cuenta`, `partido` | «Vale lo del gasto: corrige el registro» y «Son dos compras» |
| `fecha_despues` | «Sí, es este» y «Son dos compras» (el gasto tiene fecha posterior al cargo) |
| `mes_cerrado`, `conciliada` | «Sí, es este» (dice que unirlo no mueve el libro) y «Son dos compras» |
| `apagado` | lo mismo, con la casilla apagada |
| `no_es_compra`, `sin_respaldo` (desde el 24-dic) | «Sí, es este» y «Son dos compras»: el banco dice que no es una compra, o no nombra al proveedor del gasto |

`fn_bandeja_unir(movimiento, recibo, op)` es lo que Edgar contesta: `une`,
`separa` (pide el porqué), `no` (pide el porqué), `quita_no` y `corrige`
(`registro`: deshace el registro del cargo y lo registra otra vez con lo del
gasto, todo escrito; `gasto`: cambia la obra o el CO del gasto y los une).
La rutina (`fn_bandeja_solo`, y la tarea programada) une los que se unen
solos y los devuelve en `unidos`, aparte de lo que registra. La lectura
entera (`fn_bandeja_leer`) trae `en_banco: {avisos}` (la lectura por partes,
`{ids}`, no lo trae) y, en «Registrado solo» y en lo último registrado, un
renglón por unión y por «no» (`fn_bandeja_uniones`), con «Separar» o
«Quitar». La tarjeta de un cargo PENDIENTE cuyo gasto cuadra también con otro
ya registrado pregunta cuál es la compra: «Es este cargo» y «Es el que ya
registré». El control suma el cuadre 26 (los gastos unidos siguen diciendo lo
mismo que su cargo) y el 25 y el 66 de C-F43 cuentan también los enlaces de
la tabla.

**Y qué le falta al recibo que espera (el retoque «a» y el C1 del diseño).**
La tarjeta y el freno decían siempre «Ya subiste el recibo de esta compra… le
falta un dato», sin decir cuál; y lo decían también de un gasto anotado SIN
foto, que no tiene recibo ni le falta nada. Ahora `fn_bandeja_falta_llano`
tiene una frase por cada código con que c3 deja un recibo esperando («le
falta la obra. Se le pone en Operaciones, en ese recibo, con 📌.», «le falta
el total. Se arregla en Operaciones, con ✎.»…), y `fn_bandeja_espera_llano`
arma con ella la frase de la tarjeta y la del freno. El gasto sin foto tiene
la suya en los dos sitios: «Esta compra parece la que ya anotaste en
Operaciones sin foto (el gasto del D por T). Esta tarjeta la registra junto
con ese gasto, una sola vez…»; nunca «ya subiste el recibo» ni «le falta un
dato» (prueba 151 de c17).

**La pantalla (`js/conta.js`).** Arriba de la Bandeja, un bloque por cada
aviso («Un gasto que anotaste en Operaciones parece un cargo que ya
registraste»), con sus botones; los que cambian el libro o piden un porqué
preguntan antes. La rutina dice lo que unió («Reconocí N gasto(s) de
Operaciones cuyo cargo ya estaba registrado… El libro no cambió.»). Los
renglones de las uniones, con «Separar» (pide el porqué) y, en lo dicho «son
dos compras», «Quitar». Y el segundo botón de la tarjeta, «Es el que ya
registré». La versión del guion no se tocó (`index.html` y `sw.js` suben al
publicar). Lo que Operaciones enseña de un gasto unido (el punto 7 del
diseño) queda fuera, por decisión.

**Pruebas, rojo primero** (cada una falló con el código de antes y pasa con
el de hoy):

| | con lo de antes | hoy |
|---|---|---|
| `c3-pruebas.sql` (151 a 155) | 155: 149 bien, 5 en rojo (las cinco nuevas), la 45 omitida | 154 y la 45 omitida |
| `c6-pruebas.sql` (218 a 221) | 221: 217 bien, 4 en rojo (las cuatro nuevas) | 221 de 221 |
| `c17-pruebas.sql` (142 a 151) | 151: 138 bien, 13 en rojo (de la 142 a la 151 y la 1, la 26 y la 129, que cambian con la capa) | 151 de 151 |
| `pantalla.js`, `SOLO=f19` | con el `js/conta.js` de antes: 215 ✓, 2 ✗ y se detiene al buscar «Separar» | 324 ✓ (eran 309), 0 ✗ |

La captura de la Bandeja (`pantalla-f19.json`) lleva cinco guiones más,
sacados del banco con `f19-capturar.js`: `enbanco` (la rutina une; «Separar»
con su porqué; la rutina no lo une otra vez; «Quitar»), `enbanco_obra` («corrige el
registro»), `enbanco_no` («Son dos compras»), `enbanco_foto` (separar un gasto
que ya tiene foto: entra como otra compra) y `enbanco_cual` («Es el que ya
registré»). Son 31 guiones, 35 movimientos y 27 acciones sueltas. Las otras
tres capturas (f12, f15, f16) se tomaron otra vez con las capas de hoy. Una
de las quince comprobaciones nuevas de la pantalla (la rutina que solo
devuelve uniones, en dos pasadas) se arma con uniones capturadas puestas en
fila: la base no se deja cortar por el reloj entre dos uniones a voluntad.

**A la vez (`c6-concurrencia.sh`, la escena 8).** Siete cargos registrados a
mano y seis gastos sin foto, cada sesión como la app: el mismo gasto a dos
cargos iguales a la vez (el segundo espera y recibe MX008; un solo enlace);
el mismo par dos veces, la rutina y el toque (el segundo contesta `ya`); unir
y, a la vez, la foto (el gasto queda una vez); la foto primero y unir después
(la foto mete el gasto por su puente, unir contesta MX008, el control del
banco «ningún ticket después de clasificar» lo señala y «Llegó su recibo» lo
resuelve); unir y deshacer el registro en Banco (el gasto vuelve a esperar).
Nadie muere por 40P01, los únicos errores son esos dos MX008, entran tres
asientos y los cuadres 20, 25 y 26 de la Bandeja siguen en verde. 62 «ok» y
ninguno en rojo (eran 43). La escena entera contra las capas de antes no se
corrió (ahí la puerta no entiende `une`: lo dicen las pruebas 218 a 221).

**Con la Bandeja llena (`c17-volumen.sh`).** La semilla lleva diez cargos más
registrados a mano antes de anotarse su gasto y once gastos para ellos: tres
pares que Edgar une desde la semilla, uno dicho «son dos compras», tres que
dicen lo mismo y esperan a la rutina, uno en otra obra, uno con otro CO y un
cargo con dos gastos. Corrida a solas (23-dic, banco local compartido, carga
media de 4,7): «TODO BIEN», 53 «ok» (eran 45), con los topes de siempre (6 y
14 llamadas, 800 ms):

| | 414 pendientes | 1.035 pendientes | la Bandeja de un cierre (927) |
|---|---|---|---|
| leer por partes: llamadas | 4 (tope 6) | 10 (tope 14) | 18 |
| … la peor llamada (tope 800 ms) | 348 ms | 508 ms | 613 ms |
| leer con el reloj de fábrica | 615 ms | 1.493 ms | — |
| la regla de C-F43 para todos a la vez (tope 250 ms) | 94 ms | 164 ms | — |
| la regla nueva, entera (tope 250 ms) | 15 ms | 18 ms | — |
| la rutina une los tres que dicen lo mismo | 3 de 3, 0 asientos de más | 3 de 3, 0 asientos de más | — |
| esa pasada de la rutina (reloj de fábrica) | 487 ms | 610 ms | — |

La lectura entera trae los cuatro renglones (tres uniones y un «no») y los
cuatro avisos (dos por el cargo con dos gastos, otra obra, otro CO), y
`c17-pruebas.sql` pasa entera encima (151 de 151). Dos corridas anteriores
del mismo día, con otros trabajos a la vez en la máquina, dieron las mismas
llamadas (4 y 3 con 414; 10 con 1.035). La primera, con la semilla todavía a
medio hacer, no cuenta (cuatro líneas en rojo, por la semilla y por la
prueba 145, que contaba la base entera y se corrigió). La segunda, una sola
línea en rojo: la regla de C-F43 para todos a la vez, 253 ms con 1.035 (tope
250); a solas, 164.

**Corridas** (23-dic). «Limpia»: una plantilla armada con la receta de arriba
(hasta c16, con el c3 y el c6 de hoy) y encima `c17-bandeja.sql` y
`c18-fiscal.sql`. «Como producción»: las capas del commit `7452eb8` (lo que
hay en producción: c3 2026120901, c6 2026121801, c17 2026121803), con c17 y
c18, y encima, enteras, las de hoy: c3, las tres partes de c6 y c17. Cada
suite entera en su copia:

| | limpia | como producción + las capas de hoy |
|---|---|---|
| `c3-pruebas.sql` | 155: 154 y la 45 omitida (sin Storage) | lo mismo |
| `c6-pruebas.sql` | 221 de 221 | 221 de 221 |
| `c17-pruebas.sql` | 151 de 151 | 151 de 151 |
| `c9-pruebas.sql` | 41 de 41 | 41 de 41 |
| `c10-pruebas.sql` | 84 de 84 | 84 de 84 |
| `c16-pruebas.sql` | 69: 63 y 6 omitidas (las de siempre) | lo mismo |
| c2, c4, c8, c11, c12, c13, c14, c15, c18, p1 | 83, 116, 39, 66 (65 y la 39 omitida), 48, 48, 48, 71, 15 y 46: como antes del cambio | lo mismo |
| `pantalla.js` entera | 1.806 ✓ y 0 ✗, «Todo en orden» (eran 1.791) | — |

Sobre la copia como producción, pegar las capas de hoy una segunda vez deja
el catálogo idéntico, y con ellas `fn_banco_control` (18), `fn_puentes_verificar` (14),
`fn_bandeja_control` (14) y `fn_verificar_cadena` (10) no dan nada en rojo;
`puente_en_banco` nace vacía. (`c7-pruebas.sql` no se cuenta: necesita entrar
como la función de borde; con el usuario de estas corridas da las mismas
nueve en rojo antes y después del cambio.)

Además, con las capas de hoy: `c6-partes.sh` («PARTES c6 ok», 68 líneas «ok»:
las tres partes dejan la base igual que el archivo entero), `c3-pegado.sh`
(«PEGADO c3 ok», 14), `c3-concurrencia.sh` («CONCURRENCIA c3 ok», 41) y
`bandeja-e2e.mjs` (el «Dímelo» de punta a punta contra la base con la c17 de
hoy: 44 de 44).

**Lo que una base como producción (`7452eb8`) no tiene, o tiene distinto.**
Sacado de comparar el catálogo de esa base antes y después de pegarle las
capas de hoy (incluye lo de C-F43, que tampoco está en producción). No se
quita ningún objeto.

- **Tabla nueva `public.puente_en_banco`** (c3): `id uuid` (clave,
  `gen_random_uuid()`), `recibo_id bigint not null`, `movimiento_id uuid not
  null`, `asiento_id uuid` (referencia a `asientos(id)`), `orden integer`,
  `monto numeric(14,2) not null`, `origen text not null`, `documento jsonb not
  null`, `motivo text`, `creado_por uuid`, `creado_el timestamptz not null
  default now()`, `suelto_el timestamptz`, `suelto_por uuid`, `suelto_causa
  text`, `sello text not null`. Restricciones: `puente_en_banco_pkey`,
  `puente_en_banco_asiento_id_fkey`, `puente_en_banco_origen` (`solo`, `toque`,
  `no`), `puente_en_banco_causa` (`dueno`, `anulado`), `puente_en_banco_no`
  (el «no» no lleva asiento y los demás sí), `puente_en_banco_suelto` (fecha y
  causa de soltar van juntas). Índices: `puente_en_banco_asiento_vivo` (único,
  `asiento_id`, sin soltar y que no sea «no»), `puente_en_banco_no_vivo`
  (único, `recibo_id, movimiento_id`, sin soltar y «no»),
  `puente_en_banco_recibo_idx` (`recibo_id`, sin soltar). RLS encendida;
  política `puente_en_banco_dueno` (SELECT, `authenticated`, `(select
  es_dueno())`); permisos: SELECT a `authenticated` y a `service_role`, nada
  más. Disparadores `trg_puente_en_banco_guarda` (antes de insertar, cambiar o
  borrar, por fila) y `trg_puente_en_banco_sin_truncate` (antes de truncar),
  los dos a `fn_puente_en_banco_guarda()`. Con su comentario.
- **Columna nueva** `bandeja_config.solo_sin_foto boolean not null default
  true` (c17, C-F43) e **índice nuevo** `asientos_recibos_sin_foto_idx` (c3,
  C-F43: GIN sobre `procedencia -> 'recibos_sin_foto'`, donde la lleve).
- **23 funciones nuevas.** De c3, sin permiso para nadie por la API:
  `fn_puente_recibo_en_banco(bigint)`, `fn_puente_en_banco_documento(bigint)`,
  `fn_puente_en_banco_de_asiento(uuid)`, `fn_puente_en_banco_soltar(uuid, text,
  uuid)`, `fn_puente_en_banco_no(bigint, uuid, text, uuid)`,
  `fn_puente_en_banco_unir(bigint, uuid, text, text, uuid)` y
  `fn_puente_en_banco_guarda()`; y con permiso a `authenticated`:
  `fn_puentes_en_banco_igual(bigint, uuid)` y
  `fn_puentes_en_banco_sello(public.puente_en_banco)`. De c6, sin permiso por
  la API: `fn_banco_unir_gasto(uuid, jsonb, text)`. De c17, todas con permiso
  solo a `authenticated` y con su comentario: `fn_bandeja_nombra(text, text)`,
  `fn_bandeja_nombra_palabras(text, boolean)`, `fn_bandeja_nombra_cuadra(text[],
  text[], boolean)` (el tercer dato, desde el 24-dic), `fn_bandeja_sin_foto(uuid)`, `fn_bandeja_sin_foto_lote(uuid)`,
  `fn_bandeja_sin_foto_de(uuid[], jsonb)`, `fn_bandeja_sin_foto_rec(uuid,
  jsonb)`, `fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb)`,
  `fn_bandeja_falta_llano(text, text)`, `fn_bandeja_espera_llano(text, text,
  date, numeric, boolean)`, `fn_bandeja_en_banco(jsonb)`,
  `fn_bandeja_unir(uuid, bigint, jsonb)` y `fn_bandeja_uniones(text[])`.
  Ninguna es SECURITY DEFINER.
- **23 funciones que cambian, con la misma firma.** De c3:
  `fn_puente_version()`, `fn_puente_recibo_plan(bigint)`,
  `fn_puente_no_se_borra(text, text, text)`, `fn_puentes_verificar()` (y su
  comentario) y `fn_libro_huellas()` (la capa la sella otra vez). De c6:
  `fn_banco_version()`, `fn_banco_casar_con(uuid, jsonb, text)`,
  `fn_banco_clasificar(uuid, jsonb, text)`, `fn_banco_descasar_interno(uuid,
  text)` y `fn_banco_huellas()` (sellada otra vez). De c17:
  `fn_bandeja_version()`, `fn_bandeja_precondiciones()`,
  `fn_bandeja_config(jsonb)` (y su comentario), `fn_bandeja_control()`,
  `fn_bandeja_freno_llano(text, text)`, `fn_bandeja_hacer(uuid, text, jsonb,
  jsonb)`, `fn_bandeja_leer(jsonb)`, `fn_bandeja_puerta(uuid, text, jsonb,
  text)`, `fn_bandeja_recibos(jsonb)`, `fn_bandeja_recomendar(uuid, jsonb)`,
  `fn_bandeja_solo(jsonb)`, `fn_bandeja_solo_programado()` y
  `fn_bandeja_validar(uuid, text, jsonb)`.
- **Los controles**: `fn_puentes_verificar` da 14 filas (la nueva, `enlaces`)
  y `fn_bandeja_control`, 14 (las nuevas: 25, 26 y 66). Ninguna tarea
  programada cambia.

**Queda dicho.**

- Si la foto del gasto llega justo antes de unirlo, el gasto entra por su
  puente y unir contesta que no; la compra queda dos veces hasta que Edgar lo
  resuelve con «Llegó su recibo», que el control del banco le señala. Es lo
  que ya pasaba con cualquier recibo que llega después de registrar a mano.
- Un gasto fechado después de su cargo no se une solo: se pregunta. Y con dos
  gastos para un cargo hay un aviso por gasto.
- «Vale lo registrado: cambia el gasto» cambia la obra o el CO del gasto como
  lo hace 📌 en Operaciones (con lo que eso dispara en la app).
- El aviso de un cargo en un mes cerrado solo se probó en la puerta de c6
  (la 219), no en c17.
- El texto del cierre del mes (`c9-cierre.sql`, y su copia en `pantalla.js`)
  sigue diciendo «Los 13 controles de fn_puentes_verificar…»: ahora son 14.
  No se tocó c9 en esta tanda.

### C-F45 (23-dic): «es mío, no de la empresa» en un depósito, y la etiqueta «obra:» de la tarjeta

Dinero de Edgar que cae en la cuenta de la empresa (un ingreso suyo, un pago
que era para él) no tenía una respuesta clara en la Bandeja: lo más parecido
era «La devolución de algo mío», escondida en «Otros ingresos», con dos pasos
y un texto que hablaba de una devolución. C-F45 le da su respuesta, con sus
palabras, en una llamada y, desde la segunda vez, de memoria con un toque. El
diseño entero está en `docs/conta/en-curso/2026-12-23/cf45-diseno.md`; aquí,
lo que se construyó y cómo se probó. La marca de c17 sigue en **2026122301**
(la de la tanda). Nada de esto está en producción: lo lleva el arreglo de
la tanda del 23-dic, en dos partes (abajo, «La tanda del 23-dic: el arreglo
en dos partes y sus dos consultas previas»), y la lista de lo que tiene que
llevar está al final.
El asistente (`supabase/functions/contador`) NO se tocó ni se desplegó: la
base funciona con el de hoy.

**c17 (`c17-bandeja.sql`).** Ni acción ni cuenta nuevas: sigue siendo
`personal` contra `3200`; en un depósito lleva `datos.tipo`, `mio` o
`devolucion` (sin `tipo` es la devolución, letra por letra como antes).

- **La lista** (`fn_bandeja_cat`): grupo nuevo de depósitos «Es mío», después
  de «Cobro de obra», con «Es mío, no de la empresa (dinero mío que cayó
  aquí)» y «La devolución de algo mío (un cargo personal)» (esta se mueve
  desde «Otros ingresos»). Las dos, y las dos de «Préstamo o aporte» que
  hablan de dinero suyo, llevan una `pista`: qué le pasa a ese dinero, en
  llano.
- **Una llamada** (`fn_bandeja_hacer`): «mío» con su línea escrita entra de
  una vez si el banco solo suponía un pago a cuenta de una factura mayor y
  no hay nada por cobrar que case justo. La devolución sigue en dos pasos.
- **De memoria** (`fn_bandeja_recordar`, `fn_bandeja_recomendar`): lo
  siguiente de esa persona sale propuesto como suyo y entra con un toque, con
  una línea en el libro que dice que es una regla suya. Nunca entra solo.
  «Mío» solo se recuerda de una persona que manda por Zelle, y no pisa lo
  recordado de un cobro o de un anticipo de esa misma persona.
- **Lo exacto frena siempre** (función nueva `fn_bandeja_deposito_exacto`):
  un cobro anotado sin su depósito, una factura que tiene por cobrar justo
  ese monto (fechada hasta tres días después; desde la revisión, también la
  emitida y sin cobrar que todavía no está en el libro), varias que lo suman, un
  pagador dado de alta para un cliente, lo recordado de un cobro de esa
  persona o un nombre de cliente con facturas por cobrar. Entonces no hay un
  toque: aviso arriba, y el porqué hay que escribirlo.
- **«Dímelo»** (función nueva `fn_bandeja_frase_mia`,
  `fn_bandeja_dimelo_guardar`, `fn_bandeja_aprobar`): si la IA no dejó nada
  listo y la frase dice claro que es suyo, la tarjeta vuelve lista. Si no se
  pudo dejar listo, la base da las **respuestas** que la tarjeta enseña como
  botones (siempre «Es mío, no de la empresa»; con «se lo presto» y «es de la
  empresa» cuando él o la IA hablan de lo suyo o de la empresa). Con algo
  exacto, la frase no vuelve como porqué ya escrito. (Desde la revisión, el
  reconocedor es de lista corta: ante la duda, pregunta.)

**La pantalla (`js/conta.js`).** La pista debajo de la opción elegida y de la
recomendación; la caja obligatoria «¿De qué es ese dinero tuyo? (queda
escrito en el libro)» al elegir «Es mío» (vacía, no llama a nada y lo pide);
«Recordarlo» solo si quien lo manda es una persona por Zelle; y los botones
de las respuestas («Si es una de estas, tócala y confírmala:»). Tocar un
botón NO registra nada: abre «Más opciones» con esa respuesta elegida, pone
en su línea lo que él había escrito y deja el foco en su «Así es», que
registra por el camino de siempre, con sus frenos. Sin el código del
teléfono, los botones salen apagados.

**La etiqueta «obra:» (retoque pedido por Edgar con una foto).** La etiqueta
de arriba de una tarjeta la pintaba el banco: la obra que tuvo una visita ese
día. Podía decir una obra y, debajo, la recomendación proponer otra. Ahora,
en la Bandeja, la etiqueta dice la obra con la que se registraría lo que la
tarjeta propone: la de su recomendación (la que su lista trae elegida) o la
de lo que entendió el «Dímelo». Si la tarjeta no propone ninguna obra, no hay
etiqueta. Sigue a lo que pasa en la tarjeta abierta: elegir otra obra en la
lista, repartirlo entre obras (ninguna), la respuesta del «Dímelo» y su «No,
es otra cosa». En un depósito que propone el cobro de facturas de una sola
obra, dice esa obra; si son de dos, ninguna. Fuera de la Bandeja nueva (la
Bandeja de siempre de Banco) no cambia nada. Es solo de la pantalla: no
necesita nada de la base.

**Las pruebas.**

- `c17-pruebas.sql`: 164 en ese momento (eran 151; hoy, 207). De la 152 a la 164, lo de arriba (la
  fila 37 de la tabla del principio las cuenta una por una); la 5, la 6 y la
  25 se retocaron por la lista nueva y la 81 limpia también lo de estas.
  Rojo primero: la suite de hoy sobre la capa de antes, 149 bien y 15 en
  rojo (las trece nuevas, la 5 y la 25); sobre la de hoy, 164 de 164.
- `f19-capturar.js` lleva cinco guiones nuevos, sacados del banco con datos
  inventados: `cf45` (la lista en una llamada y el siguiente de memoria),
  `cf45_exacto` (la factura por el monto justo: el aviso, el freno y el
  porqué), `cf45_dimelo` (la IA pregunta: las tres respuestas y registrar
  desde la lista), `cf45_dev` (la devolución, en dos pasos) y `cf45_antes`
  (lo que manda la pantalla publicada antes de este cambio). Cada guion se
  comprueba al capturar (si la base no contesta lo esperado, el script se
  detiene). `pantalla-f19.json` se regeneró con el script (36 guiones; 9
  casos del «Dímelo»). Las otras capturas (f12, f15, f16) no dependen de
  c17 y no se tocaron.
- `pantalla.js`: escena nueva `escenaCF45` (`SOLO=cf45 node
  pruebas/conta/pantalla.js` corre solo ella; la corrida entera la llama al
  final): 34 comprobaciones a solas. Primero la etiqueta «obra:» (siete),
  después la lista, la memoria, lo exacto, la devolución, las respuestas del
  «Dímelo» (también sin el código del teléfono), el punto muerto sin
  respuestas y una base de antes. La base simulada sabe ahora la obra que
  supone el banco (`estado.c17Obra`) y hacer de base de antes
  (`estado.c17Antes`); los pasos de los guiones `cf45…` solo contestan a la
  llamada exacta que se capturó. Rojo primero: con el `js/conta.js` de antes
  del cambio, 3 bien y 11 en rojo (seis de la etiqueta y cinco de la lista),
  y el arnés se detiene en la caja que no existe; con el de hoy, 34 de 34.
  La comprobación de la escena de la Bandeja que contaba los grupos de un
  depósito se puso al día (ahora son cinco, con «Es mío»).

**Corridas** (23-dic). «Limpia» y «como producción» como en el apartado de
C-F44: la segunda es la base con las capas del commit `7452eb8` y encima,
enteras, las de hoy (c3, las tres partes de c6 y c17). Cada suite entera en
su copia. Son los números de ese momento; los de las capas que se entregan
están en «La revisión de la entrega única»:

| | limpia | como producción + las capas de hoy |
|---|---|---|
| `c17-pruebas.sql` | 164 de 164 | 164 de 164 |
| `c6-pruebas.sql` | 221 de 221 | 221 de 221 |
| `c3-pruebas.sql` | 155: 154 y la 45 omitida (sin Storage) | lo mismo |
| `c9-pruebas.sql` | 41 de 41 | 41 de 41 |
| `c10-pruebas.sql` | 84 de 84 | 84 de 84 |
| `c16-pruebas.sql` | 69: 63 y 6 omitidas (las de siempre) | lo mismo |
| `c8`, `c18`, `c11` | 39, 15 y 66 (65 y la 39 omitida) | lo mismo |
| `pantalla.js` entera | 1.839 ✓ y 0 ✗, «Todo en orden» (eran 1.806) | — |

Sobre la copia como producción, pegar las capas de hoy una segunda vez deja
el catálogo idéntico (funciones con sus permisos y comentarios, columnas,
políticas, índices, disparadores, restricciones y tablas), y
`fn_banco_control('hoy')` (18), `fn_puentes_verificar` (14),
`fn_bandeja_control` (14) y `fn_verificar_cadena` (10) no dan nada en rojo.
`bandeja-e2e.mjs` (el «Dímelo» de punta a punta, con el asistente de hoy
contra la c17 de hoy): 44 de 44. `c17-volumen.sh`: «TODO BIEN», 53
líneas «ok» (con 1.035 pendientes la Bandeja entera se lee en 11 llamadas,
la peor de 539 ms, y `c17-pruebas.sql` pasa entera encima, 164 de 164). Una
corrida anterior, con la corrida entera de `pantalla.js` a la vez en la
máquina, dio una línea en rojo: 15 llamadas para leerla entera (se admiten
14; ninguna pasó de 553 ms; el propio guion dice que ese número depende de
la carga y pide repetirlo con la máquina libre). `c6-concurrencia.sh`:
«CONCURRENCIA c6 ok», 62.

**Las dos convivencias del diseño, corridas.**

- *La pantalla de hoy con una base de antes (`7452eb8`).* El árbol de ese
  commit (su arnés y sus capturas, sacadas de esa base) con solo el
  `js/conta.js` cambiado, `SOLO=f19`: 289 bien y una en rojo, la
  misma que con el `js/conta.js` de antes de este paso (la que dice que la
  captura de ese commit no está al día con su c17: es de ese árbol, no de
  la pantalla). Comprobación por comprobación, las 290 dan lo mismo con una
  pantalla y con la otra (solo cambian cuatro medidas, de milisegundos o de
  un píxel). Ese arnés entero, con la pantalla de hoy: 1.756 bien y 4 en
  rojo, las cuatro de capturas de ese commit que no están al día con sus
  propias capas (f12, f15, f16 y f19: comparan archivos de ese árbol, no
  miran la pantalla). Y en la escena nueva, con la
  lista de una base de antes (que es, llave por llave, la que se capturó con
  la capa de antes): los grupos de siempre, la devolución en «Otros ingresos»
  sin pista ni caja, y un «Dímelo» que no se pudo dejar listo, sin botones.
  Lo único que se ve distinto con una base de antes es la etiqueta «obra:»,
  que es de la pantalla.
- *La pantalla publicada (`origin/main`) con la base de hoy.* Es lo que
  Edgar vería entre pegar el archivo y publicar. `SOLO=cf45antes` en una
  copia del árbol con ese `js/conta.js` (no va en la corrida entera): 6 de
  6. La opción nueva ya sale en la lista (la lista la da la base), sin su
  pista ni su caja; su «Así es» manda «personal» sin tipo, la base no lo
  registra de una vez: frena como antes y, con el porqué, entra a la cuenta
  correcta (baja lo que lleva retirado) con el texto de la devolución. Lo
  recordado sale propuesto como suyo y esa pantalla lo registra con un
  toque. Un «Dímelo» que no se pudo dejar listo se ve como antes, sin
  botones. Nada se registra mal; solo ese texto no es el mejor. (La escena
  de la Bandeja entera, `SOLO=f19`, no sirve para esta pregunta: a esa
  pantalla le falta lo de C-F43 y C-F44 y el arnés se detiene ahí —202 bien,
  15 en rojo, todas de C-F43 y C-F44, ninguna de C-F45—.)

Para repetirlo: copiar el árbol a otra carpeta, poner en `js/conta.js` el de
`origin/main` (`git show origin/main:js/conta.js`) y correr allí
`SOLO=cf45antes node pruebas/conta/pantalla.js`.

**Lo que una base con las capas de C-F44 no tiene, o tiene distinto** (lo de
este paso; sacado de comparar el catálogo de la copia como producción con la
c17 de antes y con la de hoy). Ni tabla, ni columna, ni política, ni índice,
ni disparador nuevos; ninguna función SECURITY DEFINER (75 antes y después,
todas de otras capas).

- **2 funciones nuevas**, de c17, con su comentario:
  `fn_bandeja_deposito_exacto(uuid, jsonb)` (devuelve `text`; solo lee;
  permiso solo a `authenticated`) y `fn_bandeja_frase_mia(text)` (devuelve
  `text`; no toca la base; sin permiso para nadie por la API).
- **8 funciones que cambian, con la misma firma**: `fn_bandeja_cat()`,
  `fn_bandeja_categorias()` (solo su comentario), `fn_bandeja_validar(uuid,
  text, jsonb)`, `fn_bandeja_recordar(uuid, text, jsonb, boolean, text)`,
  `fn_bandeja_hacer(uuid, text, jsonb, jsonb)`, `fn_bandeja_recomendar(uuid,
  jsonb)`, `fn_bandeja_dimelo_guardar(uuid, uuid, text, boolean, jsonb,
  jsonb, jsonb, text, text, text, jsonb, text)` y `fn_bandeja_aprobar(uuid,
  jsonb)`. `fn_bandeja_version()` no cambia en este paso (ya era
  2026122301) ni `fn_bandeja_control()`.

**Queda dicho.**

- Un depósito metido en una conciliación ya confirmada no lo frena la
  puerta (con ninguna respuesta, antes y después de este cambio): lo señala
  el control del banco. El diseño lo daba por frenado; no es de este cambio.
- Un depósito de un mes ya cerrado: la puerta del banco no frena, con
  ninguna respuesta; lo registra con la fecha del primer día abierto. Medido
  aparte, en una copia con diciembre cerrado y el reloj en enero: «otro
  ingreso» (en sus dos pasos) y «es mío» con su línea (en una llamada) dan
  el mismo asiento, fechado el 1 de enero; nada se escribe en el mes
  cerrado. El diseño lo daba por frenado «como cualquier otra respuesta»:
  es igual que cualquier otra respuesta, pero no es un freno. No está en
  `c17-pruebas.sql` (la suite no puede cerrar un mes: le falta el reloj
  fingido de c2); lo dice el título de la 159.
- Lo recordado como «mío» con la pantalla publicada (sin tipo) se lee según
  de quién es: de una persona por Zelle, como dinero suyo; de lo demás, como
  la devolución (la 155).
- Desplegar el asistente con sus instrucciones nuevas (el apartado 6 del
  diseño) queda para después y necesita el sí de Edgar. La base ya entiende
  lo que mandaría (la 163).
- La tarjeta que pregunta cuál de dos gastos de Operaciones es el cargo
  (C-F43) no lleva etiqueta: no propone una sola obra. Al tocar una de sus
  opciones, la obra la dice el texto de esa opción.
- La etiqueta mira la recomendación y lo que entendió el «Dímelo». Lo que
  Edgar elija por su cuenta en «Más opciones» no la mueve.

### La tanda del 23-dic: el arreglo en dos partes y sus dos consultas previas

Lo que lleva a producción C-F43, C-F44 y C-F45 juntos (con el aviso del
gasto sin foto y la etiqueta «obra:»): de las marcas de producción
(2026120901 / 2026121801 / 2026121803, las capas de 7452eb8) a las de hoy
(2026122301 las tres). Sustituye al arreglo del 20-dic y a su consulta
previa, que nunca se pegaron y se quitaron del repositorio.

**Los archivos, y el orden de la sentada.** En el SQL Editor de Supabase,
cada uno ENTERO en una pestaña vacía, y Run; mejor con la app cerrada.

| Orden | Archivo | Bytes | md5 |
|---|---|---|---|
| antes, para mirar | `docs/conta/consultas/2026-12-23-gasto-sin-foto-previa.sql` | 98.367 | `531ed9332cbb07ca091062d516a15a89` |
| antes, para mirar | `docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql` | 74.164 | `2bd19ed7245e6d4d6b07a76d9b7d77b4` |
| 1 | publicar la app de hoy (`js/conta.js`, con el número de versión), ANTES de pegar nada | | |
| 1 bis | abrir la app en cada aparato y ver «Versión 329» (dónde, en `LEEME.md`); si dice 328, cerrarla del todo y abrirla otra vez | | |
| 2 | `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql` | 299.508 | `b94c6618cccb4cc897179de47c158c85` |
| 3 | `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-2de2.sql` | 590.346 | `f6e993d5f68735ffbb889f3f34a088aa` |
| 4 | en la app, tocar «Casar otra vez», arriba en la Bandeja | | |
| 5 | el archivo privado de los dos depósitos (no está en este repositorio: se entrega aparte) | | |

Producción tiene que tener ya pegado `2026-12-20-control-rapido.sql` (el
control rápido del banco, que no cambia la marca): si falta, la primera
parte se para y lo dice, sin tocar nada. Va ANTES; después ya no entraría
(pide la marca 2026121801).

**Por qué dos partes.** Se decidió midiendo; una sola pieza habría sido
mejor. Lo que se copia tal cual de las capas (hoy, las 58 funciones con sus
permisos y sus comentarios; no se puede recortar sin que dejen de ser las
de la capa) mide más de 750.000 bytes, y un pegado tiene que quedar por
debajo de 650.000. Partido por capas quedan 299.508 y 590.346 bytes. La
primera pone los puentes y el banco (c3 y c6); la segunda, la Bandeja (c17),
que es la que usa lo nuevo.

**Qué lleva cada una.**

- **La primera** (`-1de2`): la tabla nueva `puente_en_banco` (C-F44) con sus
  tres índices, la RLS encendida, su política de lectura para el dueño, sus
  permisos (leer `authenticated` y `service_role`, nada más) y sus dos
  guardas (`trg_puente_en_banco_guarda` y `trg_puente_en_banco_sin_truncate`);
  el índice `asientos_recibos_sin_foto_idx` (C-F43); 18 funciones copiadas
  de las capas, 13 de `c3-puentes.sql` y 5 de `c6-banco.sql` (10 son
  nuevas), con sus permisos y sus comentarios; las marcas de c3 y de c6; y
  las huellas del banco y del libro selladas otra vez.
- **La segunda** (`-2de2`): la columna `bandeja_config.solo_sin_foto` (nace
  encendida), 40 funciones de `c17-bandeja.sql` (22 nuevas) con sus
  permisos y comentarios, el comentario de `fn_bandeja_categorias()` (lo
  único suyo que cambió) y la marca de c17.

Ninguna crea una función con permisos de dueño de la base (SECURITY
DEFINER), ninguna borra nada, ninguna registra ni une nada: lo que entra
solo y lo que se reconoce solo lo hace la rutina después, en las pasadas
de la Bandeja (al abrirla, o con la tarea de la base, dos veces al día).
Las dos partes no están escritas a mano: las hace
`python3 pruebas/conta/arreglo-23dic.py` con las capas de hoy (la lista de
funciones sale de comparar las capas de producción con las de hoy, y el
texto de cada una se copia de su capa; más, en «La revisión de la entrega
única»). Que no falta ninguna lo dice la foto del catálogo de «Cómo se
probó». Si cambia una capa, cambian sus huellas y hay que rehacer las dos
partes y comparar otra vez: `python3 pruebas/conta/arreglo-23dic.py
--comprobar` lo dice (sale 0 si las que hay son las que salen de las capas,
y 1 si no).

**Cada parte, o entra entera o no entra.** Desde la revisión es UNA sola
sentencia: un bloque que mira, pone lo nuevo, sella las huellas y lo
comprueba, y detrás solo la consulta que enseña las filas. Lo primero que
hace el bloque SOLO LEE, y para con MX000 «La primera (o la segunda) parte del arreglo del 23-dic… NO se
aplicó, no se tocó nada: …», en llano, si:

- las tres marcas no son las de producción ni las de hoy (una más vieja,
  una posterior, la intermedia 2026122001 que nunca fue a producción, o
  mezcladas);
- alguna función que la parte va a pisar no es la del 18-dic ni la de hoy
  (por la huella de su texto), y la primera mira además que la Bandeja esté
  como la segunda la espera: sin poder pegar la segunda no se pega la
  primera;
- el control del banco no es el que deja `2026-12-20-control-rapido.sql`;
- las huellas o las protecciones no están como se sellaron, o la tabla o el
  índice nuevos ya están en una base cuyas marcas dicen que no;
- la segunda, si falta la primera («FALTA LA PRIMERA PARTE. Pega antes…»).

Si la app tiene ocupado el libro, el banco o la Bandeja, espera medio
segundo y para con el mismo MX000 («la base estaba ocupada… pégalo otra
vez»); si la base tarda más de lo que el editor espera, igual. Con las
marcas de hoy y todo en su sitio, dice «ya tenía» y no cambia nada.

**Lo que enseña.** Una tabla de filas que empiezan por «ok:». La primera
parte, 7: «PRIMERA PARTE PUESTA…», las 18 funciones, la tabla nueva, las
huellas, los controles, «no registró ni unió nada» y «FALTA LA SEGUNDA
PARTE: pega ahora …-2de2.sql. Hasta entonces la app funciona como antes de
pegar nada…». La segunda, 10: «SEGUNDA PARTE PUESTA… el arreglo está
entero», las 40 funciones, el interruptor, las huellas, los controles (con
los dos cuadres nuevos), «no registró ni unió nada», la opción «Es mío, no
de la empresa», cuántos cargos pendientes cuadran HOY con un gasto sin
foto y cuántos son ya el caso sin dudas, cuántos gastos sin foto tienen su
cargo ya registrado (los que se reconocen solos y los que salen con su
aviso), y «FALTA, en esta misma sentada: en la app de hoy (que ya tiene que
estar publicada), tocar «Casar otra vez»… y después, pegar el archivo
privado de los dos depósitos». Solo dan cuentas: la lista, uno a uno,
la dan las consultas previas.

**Entre la primera y la segunda** (la ventana). La base queda con los
puentes y el banco de hoy y la Bandeja de antes. La Bandeja de antes y la
pantalla publicada no usan nada de lo nuevo: no mandan la línea del gasto
sin foto, y la tabla nueva está vacía y nadie la escribe. Quien la mandara
a mano recibiría el freno de siempre del banco (MX008: pide la Bandeja de
hoy), sin escribir nada. En el banco de pruebas, con solo la primera parte
pegada: la suite de c17 de 7452eb8, 119 de 119; la de c3 de hoy, 154 de
155 y 1 omitida; la de c6 de hoy, 216 de 223, en rojo de la 209 a la 214 y
la 222 —son las que necesitan la Bandeja de hoy: la suite las salta
cuando no hay Bandeja, pero aquí la hay, la de antes—; c9 41 de 41, c10 84
de 84, c16 63 de 69 y 6 omitidas; la rutina tres veces no registra nada y
los cuatro controles quedan en verde (cadena 10 de 10, puentes 14 de 14,
banco 18 filas, Bandeja 11 filas, que son las de antes).
No queda nada a medias, pero no es un estado para dejar: la segunda va
enseguida.

**La app, ANTES de pegar.** Lo medido arriba dice por qué: con la base de hoy y la pantalla publicada, en la
tarjeta de un cargo con su gasto hay botones que la base no obedece o que
contestan que la opción ya no está («El orden de publicar», en C-F43
(20-dic)), y «Es mío» en un depósito se registra con el texto de antes
(«La pantalla publicada con la base de hoy», en C-F45); nada se registra
mal. Con la pantalla de hoy y la base de antes no cambia nada. Por eso la
app se publica primero, y después se pega. «Casar otra vez», con las dos
partes puestas, hace que la Bandeja haga su pasada en ese momento. El
archivo privado de los dos depósitos va el último: así lo pide la entrega;
ese archivo no está en el repositorio.

**Las dos consultas previas.** Cada una es UN `select` (un solo punto y
coma, ninguna palabra que escriba), para la base de ANTES del arreglo: solo
usan lo que hay en 7452eb8, y corren igual dentro de una transacción de
solo lectura. Las funciones que llaman, con lo que dice de ellas el
catálogo de una copia con las capas de 7452eb8 (ninguna es SECURITY
DEFINER):

| Función | Volatilidad | La llama |
|---|---|---|
| `fn_puente_version()` | IMMUTABLE | las dos |
| `fn_banco_version()` | IMMUTABLE | las dos |
| `fn_bandeja_version()` | IMMUTABLE | las dos |
| `fn_fecha_miami(timestamptz)` | STABLE | las dos |
| `fn_bandeja_contraparte(text, text, numeric, text, text)` | STABLE | las dos (desde el 24-dic) |
| `fn_bandeja_prestamista(text)` | STABLE | las dos |

(Desde el 24-dic ya no llaman a `fn_bandeja_comercio`: la comparación de
nombres va escrita entera dentro de cada una.)


- `2026-12-23-gasto-sin-foto-previa.sql` (C-F43, con la regla FINAL: el
  mismo nombre, entero, el mes cerrado y lo que la rutina mira antes de
  registrar): una fila «0 resumen», una «1 entra solo» por cargo que la
  Bandeja registraría sola —con la primera PASADA en que puede entrar— y
  una «2 no entra solo: se contesta en su tarjeta» por cargo que cuadra
  pero no entra solo, con su porqué (desde el 24-dic, también
  `recibo_en_libro`, `otro_recibo_tienda` y `no_es_compra`, y el primero
  con su propia etiqueta, «2 no entra solo: antes, «Casar otra vez»»). Las
  pasadas: en la primera, antes de mirar los pendientes, la rutina une los
  gastos cuyo cargo ya estaba registrado (los de la otra consulta), y cada
  cargo que entra deja de estorbar a los de su mismo monto, que entran en
  la siguiente.
- `2026-12-23-gasto-ya-registrado-previa.sql` (C-F44, apartado 4.5 del
  diseño): una fila por par, con el gasto, el cargo, las dos fechas del
  cargo, lo que difiere y el `veredicto`: `se_reconoce_solo` o el motivo
  del aviso (`dos_cargos`, `dos_gastos`, `partido`, `otra_cuenta`,
  `otra_obra`, `otro_co`, `fecha_despues`, `mes_cerrado`, `conciliada`,
  `apagado`; desde el 24-dic, también `no_es_compra` y `sin_respaldo`), y
  `cargo_pendiente` para el gasto que cuadra además con un
  cargo que sigue pendiente (se pregunta en la tarjeta de ese cargo). El
  diseño dice que en producción debe listar 7 `se_reconoce_solo`: eso no se
  ha podido mirar desde aquí (aquí no se lee producción), y ese número es de
  la regla de antes. Con la del 24-dic pueden ser menos, y no es un fallo:
  el que falte tiene que salir con su aviso y su motivo (`sin_respaldo` o
  `no_es_compra`). Es lo primero que hay que cotejar al correrla.

Lo que no pueden ver, y lo dicen en su cabecera: la puerta del banco al
registrar o unir (lo comprueba todo otra vez), lo que llegue entre la
consulta y la pasada, y lo demás que la rutina hace en cada pasada.

**Cómo se probó** (23-dic; cada caso en una copia nueva «como producción»,
con las capas de 7452eb8 y datos inventados; cada archivo mandado como lo
manda el SQL Editor, un solo mensaje, como `editor_sql`). Son las medidas
de las dos partes tal como nacieron, ANTES de la revisión; las de los
archivos que se entregan están en «La revisión de la entrega única», justo
debajo:

- **Queda igual que con las capas enteras.** Copia sin datos y copia con
  los datos inventados: tras la primera parte, la foto del catálogo (6.767
  líneas) es la de una copia igual a la que se le pegan `c3-puentes.sql` y
  las tres partes de c6 de hoy; tras la segunda (6.783 líneas), la de las
  tres capas de hoy enteras. La única línea distinta es el comentario de
  `fn_libro_huellas()`, que lleva la hora del sellado. Los datos, idénticos
  (143 tablas). De antes a después de las dos partes solo cambian
  `bandeja_config` (la columna nueva) y la tabla nueva, vacía.
- **Pegado dos veces**: las dos partes otra vez → «ok: ya tenía…», catálogo
  y datos idénticos línea a línea. La primera otra vez sin la segunda →
  «ya tenía…» y «FALTA LA SEGUNDA PARTE…», idénticos.
- **Lo que no debe entrar** (21 casos; en todos MX000 con su
  explicación y catálogo y datos idénticos después): la primera parte con
  c3, c6 o c17 más vieja, c17 posterior, c3 en la 2026122001, las tres en
  la 2026122001, c3 sola o c6 sola ya en la de hoy; la segunda sin la
  primera, con las tres en la 2026122001, con c17 más vieja o posterior,
  con c3 o c6 de vuelta en la de producción, con c17 sola en la de hoy;
  una función de c3, de c6 o de c17 tocada a mano (cada parte la nombra);
  la tabla puesta a medias.
- **Sin el control rápido**: base con el control del banco del 18-dic →
  la primera parte para («falta pegar antes… 2026-12-20-control-rapido.sql»)
  y la segunda («FALTA LA PRIMERA PARTE»), sin tocar nada; pegado el control
  rápido, entran las dos y la base queda igual que la otra.
- **Otra sesión con los candados** (los tiene unos 14 s): con el libro
  escribiéndose, con `asientos`, `movimientos_banco` o `recibos` tomadas,
  con las tablas de la Bandeja y del banco tomadas (las dos partes), con
  `bandeja_config` escribiéndose o leyéndose, con la tabla nueva tomada →
  MX000 «la base estaba ocupada…» a los 0,6–1,5 s, nada cambia, y soltado
  el candado entra entera (10 casos). Un caso, en cada parte, sale en
  inglés: otra sesión cambiando en ese mismo instante una de las funciones
  → «canceling statement due to lock timeout» (55P03) de Postgres, a los
  1,3 s y sin tocar nada; un `create function` suelto no se puede envolver
  (el mismo límite que tenían los arreglos anteriores).
- **El reloj**: con el tope de tiempo por sentencia entre 150 y 480 ms (12
  casos), y cancelando el pegado a medias (4 casos, a los 0,7 y 1,1 s), las
  dos partes paran con MX000 «la base tardó más de lo que el editor
  espera…» y nada cambia.
- **La conexión cortada de golpe**, como el editor cuando deja de esperar
  (`editor-cortado.py`, 8 cortes entre 0,4 y 1,2 s de mandar cada parte): o
  no cambió nada (2) o la parte quedó ENTERA aunque el editor no enseñara
  nada (6; comparada con la copia pegada sin cortar, igual), nunca a
  medias. Por eso, si el editor se queda sin contestar, se pega esa parte
  otra vez: o dice «ya tenía» o entra.
- **Lo que tarda**: en la copia «como producción» del banco de pruebas,
  entre 1,3 y 2,1 s cada parte. En una base con mucho (la de `c6-volumen.sh` hecha
  con las capas de 7452eb8: 11.651 movimientos del banco, 2.323 pendientes,
  13.898 asientos y 4.014 recibos), 9,2 s la primera y 8,1 s la segunda, y
  7,5 y 8,1 s pegadas otra vez, con la máquina del banco de pruebas cargada
  (otros trabajos a la vez). Casi todo se va en mirar los controles antes y
  después: el segundo pegado, que solo mira, tarda casi lo mismo. El editor
  espera 3 minutos. Allí también: catálogo y datos como
  se espera, el segundo pegado no cambia nada, y un control de los puentes
  que ya estaba en rojo antes de pegar (por cómo se fabrica esa base) sigue
  igual, y la fila lo dice («como antes (de los puentes ya no estaba en
  verde: …)»).
- **Las consultas con mucho.** Esa misma base con 84 gastos sin foto
  inventados más (60 con su cargo pendiente, 12 de dos en dos con un cargo,
  12 con su cargo ya registrado): la del gasto sin foto, 0,21 s (67 filas);
  la del gasto ya registrado, 0,09 s (13 filas); las dos partes, 7,9 s cada
  una. La primera pasada de la rutina registra los 60 anunciados y une los
  12; los 6 de «dos gastos» esperan. Coinciden las 66 líneas y los 12
  pares; nada registrado fuera de lo anunciado.
- **Las suites enteras sobre la copia pegada** (las dos partes; como
  `editor_sql`, cada una en una copia nueva): c3 154 de 155 y 1 omitida
  (la 45), c6 221 de 221, c17 164 de 164, c9 41 de 41, c10 84 de 84, c16 63
  de 69 y 6 omitidas (38, 39, 49, 50, 67 y 69); ninguna en rojo. Antes de
  pegar nada, con las suites de 7452eb8: c3 146 de 147 y 1 omitida, c6 209
  de 209, c17 119 de 119, c9 41 de 41, c10 84 de 84, c16 63 de 69 y 6
  omitidas.
- **La rutina tres veces y los controles** (`fn_bandeja_solo_programado`;
  `fn_verificar_cadena`, `fn_puentes_verificar`, `fn_banco_control`,
  `fn_bandeja_control`): en la copia pegada sin datos, las tres pasadas no
  registran nada, y la cadena (10 de 10), los puentes (14 de 14), el banco
  (18 filas, nada en rojo) y la Bandeja (14 filas, 8 cuadres) quedan en
  verde. En la copia pegada con los datos inventados: la primera pasada
  registra 9 cargos y une 3 gastos a su cargo ya registrado; la segunda
  registra 2; la tercera, 1; cadena, puentes y Bandeja en verde, y del banco
  una sola fila en rojo, «cuadre: conciliaciones confirmadas», que es el
  caso «conciliada» sembrado a propósito y ya estaba en rojo antes de
  pegar.
- **Las consultas previas dicen lo que después pasa.** Con datos
  inventados que cubren cada motivo, se corren las dos sobre la base de
  antes (no cambian nada: catálogo y datos idénticos, y corren en una
  transacción de solo lectura), se pegan las dos partes y se corre la
  rutina seis veces apuntando lo que registra y lo que une en cada pasada:
  con «entra solo» encendido, la del gasto sin foto anuncia 29 cargos (9 en
  la primera pasada, 3 en las siguientes y 17 que esperan: sin respaldo ×4, dos
  cargos ×3, y uno de cada uno de dos gastos, otro recibo, ya registrado,
  fecha después, regla sin confirmar, Zelle, otras opciones, conciliada, fue
  duplicado y ya deshecho) y la del gasto ya registrado, 15 pares (3
  `se_reconoce_solo`, 2 `dos_cargos`, 2 `dos_gastos` y uno de cada uno de
  los demás). Coinciden las 29 líneas con lo que dice la regla nada más
  pegar, con la pasada en que la rutina registra cada cargo (9, 2 y 1) y con
  lo que queda diciendo cada uno que espera; los 15 pares con su veredicto;
  y los 3 que se reconocen solos son exactamente los que la rutina une,
  todos en la primera pasada. Nada registrado fuera de lo anunciado, ningún
  asiento de más, nada por unir después. Con «entra solo» apagado: los 29
  esperan (8 dicen «apagado» y 5 «otro recibo») y los 15 pares salen con su
  aviso (3 «apagado»); la rutina no registra ni une ninguno. En la copia
  sin datos: una fila de resumen cada una, y nada que hacer.

**Para repetirlo.** Una copia «como producción»: las capas de 7452eb8
(`git archive 7452eb8 docs/conta | tar -x -C <carpeta>`) montadas en el
orden del apartado 0b —`./correr.sh <bd> 03-storage-simulacro.sql c1 c2 c3
06-produccion-facturas.sql c4 c6 05-puentes-correr.sql`, el
`00-vault-shim.sql` de `pruebas/seguridad/` y de c7 a c18, cada una en una
transacción como `editor_sql`—, y de ahí una copia por caso (`create
database … template …`). Cada parte se manda como el editor: `python3 -I
pruebas/conta/editor-cortado.py <bd> <archivo.sql>` (un solo mensaje con el
archivo entero; `psql -f` NO vale: manda sentencia a sentencia). La foto
del catálogo: de cada función de `public`, `pg_get_functiondef`, sus
permisos y su comentario; y las tablas con sus columnas, índices,
restricciones, políticas, permisos y disparadores. Los datos: de cada
tabla de `public`, cuántas filas y el md5 de todas, ordenadas. La base con
mucho: `CONSERVAR=1 ./c6-volumen.sh <bd>` con los scripts y las capas de
7452eb8, y el resto de la cadena encima.

```bash
cd /home/user/max-power-panel
# con una copia mia_copia «como producción»: las dos consultas previas y las
# dos partes, como las manda el SQL Editor (un mensaje cada una)
for f in consultas/2026-12-23-gasto-sin-foto-previa.sql \
         consultas/2026-12-23-gasto-ya-registrado-previa.sql \
         arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql \
         arreglos/2026-12-23-bandeja-gastos-y-depositos-2de2.sql; do
  python3 -I pruebas/conta/editor-cortado.py mia_copia docs/conta/$f
done
# la rutina, como la tarea de la base (tres veces), y los controles
for i in 1 2 3; do
  PGPASSWORD=editor_sql psql -X -h 127.0.0.1 -p 5433 -U editor_sql -d mia_copia \
    -c "select public.fn_bandeja_solo_programado()"
done
```

**Queda dicho.**

- Las comprobaciones de huella cubren las funciones que el arreglo pisa y
  el control del banco. Si en producción hubiera OTRA función distinta de
  la de 7452eb8, el arreglo no lo vería (ni la tocaría).
- El comentario de `fn_libro_huellas()` (y el de `fn_banco_huellas()` si se
  sella en otro minuto) lleva quién selló y la hora: es la única diferencia
  esperada con una base hecha de las capas enteras.
- Los diseños nombran archivos que no existen: el de C-F44 (4.5), un
  arreglo de una pieza `2026-12-23-gasto-ya-registrado.sql`; el de C-F45 y
  el de C-F43, el arreglo del 20-dic. Los diseños se dejan como estaban
  (son la especificación fechada); lo que se pega es lo de esta sección.
- La consulta del gasto sin foto ya no lleva filas «aviso»: el gasto cuyo
  cargo ya estaba registrado es ahora la otra consulta.
- El caso de la función cambiándose en ese mismo instante ya no sale en
  inglés: lo arregló la revisión.
- La última tabla de la segunda parte cuenta como «caso sin dudas» los que
  lo son nada más pegar. La primera pasada puede registrar alguno más (el
  que queda como único cuando la rutina une antes un gasto a su cargo ya
  registrado): la consulta previa lo dice en su resumen.

### La revisión de la entrega única (23 y 24-dic): lo que cambió y lo que se entrega

Siete revisiones independientes miraron la tanda entera antes de
entregarla. Ninguna encontró un camino que dejara mal el libro, pero sí
cosas que corregir. La marca de las tres capas sigue siendo la 2026122301.
Donde las secciones de arriba digan otra cosa, vale esto; y donde esto y la
sección siguiente, «La regla del 24-dic y lo que se entrega», digan otra
cosa, vale aquella: la regla de qué entra solo cambió otra vez, y los archivos se
rehicieron. Los tamaños de esta tabla son ya los de hoy; las medidas de más
abajo son las de aquel momento.

**Lo que se entrega.** Publicar la app; después las dos partes; después
«Casar otra vez»; y el archivo privado al final. Lo que hay que ver en cada
paso, cuándo no pegar y qué hacer si algo sale distinto está en
`docs/conta/en-curso/2026-12-23/LEEME.md`.

| Archivo | Bytes | md5 |
|---|---|---|
| `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql` (7 filas) | 299.508 | `b94c6618cccb4cc897179de47c158c85` |
| `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-2de2.sql` (10 filas) | 590.346 | `f6e993d5f68735ffbb889f3f34a088aa` |
| `docs/conta/consultas/2026-12-23-gasto-sin-foto-previa.sql` | 98.367 | `531ed9332cbb07ca091062d516a15a89` |
| `docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql` | 74.164 | `2bd19ed7245e6d4d6b07a76d9b7d77b4` |

**Los gastos sin foto (C-F43 y C-F44).** Deshacer en Banco un cargo que
entró solo con su gasto ya no deja en rojo el cuadre 20 ni frena el cierre,
y «Registrado solo» no lo enseña. Lo que tiene en rojo el cuadre 20 o el 26
sale en su lista aunque tenga más de 14 días, y el 25 (un gasto dos veces en
el libro) también se cuenta en la Bandeja. La puerta del banco no cuenta una
unión muerta al separar y, con «solo», vuelve a mirar que haya un solo par.
Pruebas: c17 de la 165 a la 171 y la 144; c6 222 y 223.

**La rutina trata cada tarjeta aparte.** La que falla no para a las demás:
queda apuntada en `bandeja_config.solo_ultimo` → `fallidas` y la Bandeja dice
cuál es (prueba 167).

**El mes cerrado.** El cargo de un mes que ya está cerrado no entra solo: se
pregunta, y su tarjeta dice con qué fecha queda (prueba 168). La
confirmación de «Es el que ya registré» dice también la fecha cuando el mes
de aquel registro está cerrado (prueba 185). La consulta previa lo anuncia
igual.

**El mismo nombre, entero.** Con el nombre como único respaldo todavía
entraba solo el cargo de OTRO comercio: el que empieza por las mismas dos
palabras, el que lleva la única palabra del proveedor, y la cadena cuando el
proveedor es otro que empieza como ella. Medido con 1.157 pares hechos para
esto: de 668 de otro comercio, la comparación de antes decía que sí a 522, y
la de ese día a ninguno de ESOS 668, con los de todos los días entrando, 40
de 40. **(Corregido el 24-dic: «a ninguno» valía solo para esa lista. Con
otros pares, esa misma comparación decía que sí a 57 de 261 de otro negocio.
La de hoy, y el límite que le queda, en «La regla del 24-dic y lo que se entrega».)**
Ahora el proveedor, tal como se anotó, y el nombre que escribe el banco (el
que saca la Bandeja más lo que le sigue hasta el primer número, sin la
ciudad ni el estado) tienen que ser el mismo nombre entero; la cadena con su
apellido de siempre cuenta como la cadena («SHELL OIL» es Shell); y si no se
sabe cómo acaba el nombre (el banco lo cortó, o trae delante una palabra que
puede ser suya), no cuenta. Dejan de entrar solos, y se contestan de un
toque: el proveedor anotado más largo o más corto que el nombre del banco,
el nombre cortado y el que trae «PAYPAL» delante (62 de 478 pares del mismo
comercio). Lo que queda, y no se puede cerrar sin que pregunten los de todos
los días: un texto del banco sin número y sin una ciudad conocida donde
entre el nombre y el estado hay una sola palabra que no es de oficio
(«ZZPERAL ZZHERMANOS FL») se lee como «ZZPERAL» y su ciudad. Cambian
`fn_bandeja_nombra_palabras` y `fn_bandeja_nombra_cuadra`; las pruebas 127 y
138 (81 casos).

**La casilla.** `bandeja_config.solo_sin_foto` nace encendida, y la app de
hoy la enseña en los ajustes de la Bandeja (la lectura la trae: prueba 187).
Apagada, esos cargos se preguntan. No llega a tiempo para la primera pasada:
abrir la Bandeja ya hace una. El tope de «hasta cuánto cada cargo» no cuenta
para estos: con el tope en 500,00 entró solo uno de 7.500,00 (inventado), y
deshecho no volvió a entrar.

**«Es mío, no de la empresa» (C-F45).** En el abono de una tarjeta, «es
personal» o «es mío» ya no tumban la devolución que dejó la IA.
`fn_bandeja_frase_mia` es de lista corta: dice «si» solo si la frase lo dice
de frente y todas sus palabras son de la lista; la duda, la pregunta, la
negación, otra persona, el nombre Mía y «personal de…» no pasan. Con 658
frases inventadas: antes, 327 «si» de más; ahora ninguno, y las 104 claras
siguen en «si». Una frase clara con una palabra de fuera de la lista da
«duda» y cuesta un toque: es a propósito. El porqué de la IA no se enseña
debajo de un «mío» que puso la base. `fn_bandeja_deposito_exacto` mira
también las facturas emitidas, sin cobrar ni anular, que no están en el
libro (el monto entero, sin su retención, o la retención, fechadas hasta
tres días después), y para esas el aviso no manda a «El pago de una
factura», que las rechaza. Lo exacto no ve tres cosas: un depósito que
difiere en un centavo, una factura fechada cuatro días o más después, y una
nota de Zelle que nombra una factura. Pruebas: de la 172 a la 181, y la 160,
la 161 y la 163.

**El cierre de la base.** Contestado un gasto sin foto con «Es el que ya
registré», «Separar» o «Quitar» (o unido por la rutina), el otro cargo
pendiente que lo proponía se mira otra vez en el acto. Un cargo que entró
solo por la regla de su comercio y se deshizo en Banco no vuelve a entrar
solo: se pregunta, y la tarjeta dice por qué. «¿Cuál es?» no nombra la obra
ni el CO cuando la cuenta no lleva obra. El porqué de «Es mío» pide 3 letras
o números. Pruebas: de la 182 a la 187; la 188 solo documenta el cargo que
es la suma de dos gastos sin foto (C-F47, sin hacer).

**Las dos partes las hace un guion, y cada una es una sola orden.** `python3
pruebas/conta/arreglo-23dic.py` las escribe con las capas de hoy (c3, c6 y
c17), la tabla `pruebas/conta/arreglo-23dic/antes-7452eb8.txt` (las huellas
de las capas de producción; es una tabla y no git porque los clones cortos
pierden ese commit; donde el commit está, el guion la coteja con él y
`--tabla-de-git` la rehace) y las plantillas de `pruebas/conta/arreglo-23dic/`.
Con `--comprobar` no escribe nada: sale 0 si las dos partes que hay son las
que salen de las capas y 1 si no; se corre después de tocar c3, c6 o c17,
como `partir-c6.py --comprobar`. Hoy: 13 funciones de c3, 5 de c6 y 33 de
c17 (26 nuevas entre todas), en 53 y 129 sentencias; con la regla del
24-dic, 13, 5 y 39 (32 nuevas entre todas), en 53 y 153. Si cambia en c3 la
tabla `puente_en_banco`, el guion se para y pide medir otra vez su huella
(`--forma | psql … -d <copia con la c3 de hoy>`) y apuntarla en
`arreglo-23dic/forma.txt`. Cada parte es UNA sola sentencia: un bloque con
un solo manejador de errores que mira antes de tocar nada, ejecuta cada
sentencia de la capa letra por letra, pone las marcas, sella las huellas y
lo comprueba; detrás solo va la consulta de las filas «ok:».

- 435 cortes del texto pegado: ninguno deja nada a medias (error de sintaxis
  y nada puesto, o todo puesto y sin filas si el corte cae justo entre el
  bloque y la consulta). 180 interrupciones en marcha (corte, cancelación y
  tope de tiempo): nada o todo.
- 31 casos de candados: 21 se niegan en español y 10 entran. La segunda se
  niega si la tabla nueva ya no tiene la forma y los permisos que deja la
  primera.
- Lo que tarda cada una: de 1,0 a 1,6 s en la base pequeña y de 5,7 a 8,1 s
  en una de 13.898 asientos. Al ser una sola orden, toda la parte comparte
  UN tope de tiempo.
- Sigue saliendo en inglés el error de sintaxis de un texto cortado, y un
  «canceling statement…» que caiga fuera del bloque; en los dos casos no se
  aplicó nada: se pega otra vez.
- Con solo la primera parte puesta, la suite de c17 de 7452eb8 da 119 de
  119, y la de c6 de hoy, 216 de 223 (en rojo de la 209 a la 214 y la 222:
  necesitan la Bandeja de hoy).

**Las dos consultas previas dicen lo mismo que hará la rutina.** Con 13
semillas inventadas y 362 cargos: 0 diferencias; 143 cargos anunciados y 143
registrados; 25 de 25 uniones; y 1.000 anunciados de una vez entraron todos,
en 58 pasadas. De 36 cambios hechos a propósito en las consultas, 35 los
nota esa comparación.

**Corridas finales de ese momento (24-dic), con las capas y los archivos
de entonces** (las de hoy, al final de la sección siguiente). «Limpia»: las
capas en una base nueva. «Pegada»: una base
«como producción» (las capas de 7452eb8) con las dos partes pegadas como el
editor (7 y 10 filas, todas «ok:»). Cada suite, entera, en su copia:

| | limpia | pegada |
|---|---|---|
| `c3-pruebas.sql` | 155: 154 y la 45 omitida (sin Storage) | lo mismo |
| `c6-pruebas.sql` | 223 de 223 | 223 de 223 |
| `c17-pruebas.sql` | 188 de 188 | 188 de 188 |
| `c9-pruebas.sql` | 41 de 41 | 41 de 41 |
| `c10-pruebas.sql` | 84 de 84 | 84 de 84 |
| `c16-pruebas.sql` | 69: 63 y 6 omitidas (38, 39, 49, 50, 67 y 69) | lo mismo |
| `c2`, `c4`, `c8` | — | 83 de 83, 116 de 116 y 39 de 39 |
| `c11`, `c12`, `c13`, `c14` | — | 66 (65 y la 39 omitida), 48, 48 y 48, nada en rojo |
| `c15`, `c18`, `s1`, `p1` | — | 71 de 71, 15 de 15, 8 de 8 y 46 de 46 |

`c7-pruebas.sql` da 12 de 21 en la pegada, con las mismas nueve en rojo (4,
5, 7, 9, 10, 11, 14, 18 y 19) que en la base como producción antes de pegar
y que en la limpia: no es de esta tanda. Además: `c6-concurrencia.sh`, 62
«ok»; `c3-concurrencia.sh`, 41; `c3-pegado.sh`, 14; `bandeja-e2e.mjs`, 44 de
44; `partir-c6.py --comprobar` y `arreglo-23dic.py --comprobar`, los dos con
0.

El catálogo de la pegada, comparado con el de la limpia: las 104 funciones
de c3, las 157 de c6 y las 90 de c17, iguales en su cuerpo, sus permisos y
su comentario, menos `fn_banco_huellas()`. Esa, `fn_libro_huellas()` y
`fn_estados_huellas()` guardan el sello de su propia base —la huella de una
vista sale de su árbol guardado, que lleva los números internos de esa
base—, así que son distintas entre dos bases hechas por separado; con la
base como producción a la que se le pegan las capas enteras, su cuerpo es
idéntico y solo cambia el comentario con la hora del sellado. Lo demás del
catálogo, igual línea a línea (6.914 líneas). Funciones con permisos de
dueño de la base: 75 antes y después. `es_dueno()`, sin tocar.

Las pruebas 167, 186 y 188 de c17 se retocaron el 24-dic: daban por hecho
que la base no tenía otras tarjetas esperando ni facturas grandes por
cobrar, y encima de la Bandeja llena salían en rojo sin que hubiera nada
mal. Con las capas de antes de la revisión siguen fallando las mismas 29 que
antes del retoque.

**La Bandeja llena** (`c17-volumen.sh`), el 24-dic, con las capas que se
entregan, a solas y con la máquina tranquila: 53 «ok» y 0 en rojo. Con 414
pendientes se lee en 4 llamadas (se admiten 6), la peor de 331 ms; con 1.035,
en 8 (se admiten 14), la peor de 467 ms; la de un cierre, la peor de 605 ms
(tope de 800). La regla del gasto sin foto, para todos a la vez, 102 y 150 ms
(tope de 250). `c17-pruebas.sql` encima de esa Bandeja llena: 207 de 207. No
se subió ningún tope. (Una corrida anterior, con `pantalla.js` a la vez en la
máquina, dio cinco en rojo, las cinco del reloj: era la máquina.)

**La tercera revisión (24-dic).** Encontró dos cosas, y es lo que cambia en
los archivos que se entregan:

- **El corte del banco.** «APLPAY SQ *CITY ELEC…» o «APLPAY THE HARBOR FR…»
  entraban solos como la cadena que empieza así, y podían ser otro negocio.
  Desde aquí, el corte del banco en la letra veinte solo vale como cadena si
  no hay un procesador de tarjetas delante y si al nombre le faltan como mucho
  dos letras; lo demás cortado, pregunta. Una sola frase dice que no se puede
  asegurar el comercio («…y no puedo asegurar que sea el mismo comercio»).
- **Anular el gasto que sobra.** Después de «Deshacer» con la foto ya
  subida, la app mandaba a anular ese gasto y tocar «Casar otra vez», y el
  aviso rojo del banco tapaba ese botón. Ahora el botón va en el mismo aviso
  rojo, cuando casar es lo que lo arregla. Es de la pantalla: vale desde que
  se publica, con la base de antes y con la de hoy.

Y unos textos que no eran ciertos en todos los casos (pruebas de la 204 a la
207).

### El cargo que es la suma de varios gastos (24-dic, C-F47 a C-F50 y C-F46)

Las tres capas (c3, c6 y c17) llevan la marca 2026122401. **Nada de esto
está en producción.** Hasta hoy, si un cargo del banco pagaba varios gastos
a la vez (la misma factura repartida en dos obras), se registraba a mano y
al subir las fotos el dinero quedaba dos veces en el libro. Ahora la Bandeja
propone la suma o la pregunta; nunca entra sola. Y mientras no se contesta,
el gasto que puede ser parte de un cargo ya registrado espera (`en_suma`).

**Qué guarda cada prueba nueva.**

- `c3-pruebas.sql`, de la 156 a la 165. La foto de una parte de un cargo ya
  registrado a mano espera, y con el «no» entra (156); la factura entera y
  sus partes: entra un lado u otro, en los tres órdenes (157); los que
  esperan se miran otra vez, y uno que falla no para a los demás (158); la
  foto que sube un empleado y lee el servidor tiene el mismo freno (159);
  sin c17, c3 funciona como siempre (160); los «no» de un mismo toque llevan
  la misma hora (161). Y de la revisión del cierre: anulado un recibo
  repetido, el otro entra (162); y si el cargo ya está registrado a mano, al
  anular la factura entera sus partes esperan la suma, no entran de una en una
  (163). Y del repaso: dicho que son gastos distintos, entran todos y ninguno
  vuelve a esperar por esa factura (164); y eso vale para esos gastos con esos
  totales: si cambian, se pregunta otra vez (165).
- `c6-pruebas.sql`, de la 224 a la 240. Registrar con los gastos que lo
  suman: un asiento, una línea por gasto (224); a mano se frena y los nombra
  (225); «es otra compra» descarta solo el recibo enseñado (226, C-F48);
  «son dos compras» no se vuelve a casar ni a proponer (227, C-F49); un
  recibo de otra tienda no casa solo (228, C-F50); «sí, son esos gastos» con
  el mes cerrado y el cargo conciliado (229); la conciliación no se confirma
  con dinero doble (230) y, confirmada, no se mueve (232); con un gasto ya en
  el libro, solo lo que falta (231); si cambia el recibo, «Casar» lo sana
  (233); un gasto de otra cuenta no se registra, y lo dice (234); la regla se
  llama una sola vez por pasada (235). Y de la revisión: un «no» dice solo lo
  que se preguntó (236); dos cargos iguales, el «no» que llega tarde y el
  freno a mano (237). Y de la última: el cuadre 57 se calla con el «no» en ese
  mismo toque, y no con el «no» a otro recibo ni a una sola de las partes de
  una foto (238); registrar con sus gastos no se frena por otro del mismo monto
  que ya se dijo que no es, y sí por el que no se ha contestado (239); el freno
  a mano nombra los gastos de la tienda que nombra el banco (240).
- `c17-pruebas.sql`, de la 208 a la 242. La regla, caso por caso (208), y
  que conteste lo mismo por cargo, por gasto y para todos, con 420 gastos
  (218); se propone y nunca entra sola (209); «Así es» deja el dinero una vez
  (210); el cargo ya registrado a mano, sí y no (211); lo que está doble sale
  en rojo y se quita (212); una tarjeta vieja no hace lo que ya no se ve
  (213); el nombre, su memoria y «¿Es su recibo?» (214 y 215, C-F50); el
  corte del banco en un espacio (216, C-F46); el gasto que además cuadra solo
  con otro cargo (217); entera o por partes (219); varias maneras de sumarlo
  (220); el «no» se quita de un toque (221) y dice antes lo que hará (222);
  los controles 28, 68 y 69 (223); con poco tiempo, primero lo que falta por
  mirar (224). Y de la revisión del cierre: anulado el lado que sobra, el otro
  entra, y el control 64 dice cuál se quedó esperando (225); «No es su recibo»
  de uno no contesta la suma (226); otro recibo de esa tienda con otro total
  se dice antes y no frena (227); la foto de una parte que llega como un
  recibo nuevo (228); las maneras de sumarlo, con la cuenta que no lleva obra y
  con dos tiendas (229); «Sí» con lo que se vio, y «No» diciendo qué pasa con
  cada gasto (230); la memoria no vale para una línea que no nombra a nadie
  (231); dos cargos iguales, y la misma pregunta en dos ventanas (232). Y de la
  última: «de esa tienda» se dice solo del recibo que el banco nombra; del que
  solo se parece en el monto se dice eso (233). Y de lo que está dos veces,
  que ahora sale en la Bandeja (abajo): la factura entera y por partes en el
  libro, en rojo, hasta que se anula un lado (234); el lado que sobra y
  espera, y que no se diga dos veces (235); el recibo que se quedó fuera
  (236); las filas 27, 67 y 68 siguen sin salir ahí (237). Y del repaso: tres
  compras distintas con el mismo número, que el rojo pregunta y no afirma, con
  su botón (238); sin foto y con el cargo de las tres, lo pregunta su tarjeta
  (239); cada una con su cargo, dos facturas a la vez y la que cambió mientras
  se miraba (240). Y de la ronda siguiente: la respuesta «son distintos» vale
  solo para esos gastos y esos totales (241); con dos iguales entre ellos entran
  los dos, y la caja de confirmar dice de qué factura habla (242).

**Qué se corrió**, sobre las capas de verdad (no las del diseño), en una
base limpia y en una como producción:

| | limpia | como producción | con las capas de antes |
|---|---|---|---|
| `c3-pruebas.sql` | 165: 163 y la 45 y la 90 omitidas (sin Storage) | lo mismo | en rojo de la 156 a la 165 |
| `c6-pruebas.sql` | 240 de 240 | 237; en rojo la 39, la 191 y la 193 | en rojo la 106 y de la 224 a la 240 |
| `c17-pruebas.sql` | 242 de 242 | 241; en rojo la 7 | en rojo la 1, la 26, la 188 y de la 208 a la 242 |

Las cuatro rojas de la base como producción salen igual con las capas y las
pruebas de antes: son de esa base. Las demás suites (c2, c4, c7 a c16, c18,
p1 y s1), comparadas prueba a prueba en las dos bases con las capas de antes
y con las nuevas: las 803 pruebas de cada base dan lo mismo.

- `c3-pegado.sh`, 14 «ok»; `c6-partes.sh`, 68; `c3-concurrencia.sh`, 41;
  `c6-concurrencia.sh`, 76; `c6-volumen.sh` (`MOVS=2500 AL_DIA=9`, 200 por
  mes), 25; `c17-volumen.sh`, 78; `c3-volumen.sh` (3.000), 7. Ninguno falla.
- Los 55 guiones del diseño y la carrera de dos sesiones: en el libro queda
  lo que dice el diseño, igual que con su prototipo. Después de la revisión
  del cierre se corrieron otra vez: cambian los textos, y ningún monto.
- `pantalla.js`, entera: **2008 ✓ y 0 ✗**. Se recapturaron f12, f15, f16,
  f19 y suma47: cambian ids, fechas, versiones y el orden de los empates.
- Los controles de siempre, iguales fila a fila; solo hay cinco filas nuevas
  (27, 28, 67, 68 y 69). Funciones con permisos de dueño: las mismas 75 en
  `public` (contando `net` y `vault`, que son de Supabase, salen 78).

**Dos cosas que se arreglaron al juntarlo** (las dos en `c17-bandeja.sql`):

- **El compilador JIT.** Este banco no lo tiene, y un servidor puede tenerlo.
  En uno que lo tiene (se montó aparte, un Postgres 16), `fn_bandeja_suma`
  tardaba 7 s por llamada, y guardar la foto que lee el servidor, 8,8 s: la
  API corta a los 8. Lleva `jit = off`, como `fn_estados_control`, y guardar
  esa foto tarda 27 ms. La 208 mira que lo lleve puesto; medirlo, aquí no se
  puede.
- **Leer la Bandeja.** Cada llamada calculaba las cinco filas nuevas del
  control, que no enseña. Con 1.035 pendientes, la peor llamada había pasado
  de 622 a 832 ms (mediana de 25 lecturas alternando las capas). Ya no se
  calculan ahí (`mx_bandeja.control`): 680 ms, contra 651 de las de antes en
  esa misma tanda. Lo guarda la 223. (Las tres que sí salen en la pantalla
  desde el 25-dic, 28, 64 y 69, las pide `fn_bandeja_leer` aparte: abajo.)

**Y se afinó, para que la app no vaya más lenta** (la misma marca,
2026122401; sin tablas, columnas ni índices nuevos, y sin subir un tope):

- **La regla de la suma (`fn_bandeja_suma`) mira primero si hay algo que
  sumar.** Casi nunca dos gastos sueltos comparten foto, factura o tienda y
  día, y entonces acaba ahí, sin mirar los cargos uno por uno. Si comparten,
  y lo que suman no es el monto de ningún cargo, también. Con 1.035
  pendientes, para todos a la vez: de 17 a 28 ms antes, de 3 a 6 ahora.
- **La factura entera y sus partes (`fn_puentes_factura_partes`, en c3) se
  pregunta con cada recibo que entra.** Leía todos los recibos; ahora busca
  los de su número por el índice de los tickets duplicados
  (`recibos_ticket_idx`, que ya estaba) y, si no son tres, contesta que no.
  Por recibo, de 1,9 a 4,4 ms antes y menos de 0,1 ahora (con 250 y con
  1.500); meter 3.000 recibos, de 39 a 45 s antes y de 26 a 27 ahora. Para que
  la base use el índice también con pocos recibos, la función lleva
  `enable_seqscan = off`, y con eso **tiene que llevar `jit = off`**: el costo
  calculado se dispara y, donde hay compilador JIT, cada llamada compilaría.
  Aquí no se puede medir (el banco de pruebas no lo tiene): lo mira la 208.
- **«Se parece a…» (`fn_bandeja_sin_foto_de`)** compara cada pareja de
  nombres una vez, no en cada par de cargo y gasto.
- **Son las mismas respuestas.** La regla de antes y la nueva, en la misma
  base: 21 montajes del diseño (6.614 preguntas de la suma —para todos, por
  cargo y por recibo— y 4.784 de la factura en partes) y 18 al azar (9.420
  de la suma, 1.028 con algo que decir). Ninguna distinta. (Se midió antes de
  la revisión del cierre, que sí cambia algunas a propósito: abajo.)
- **Un tropiezo que conviene no repetir.** Al ahorrar una pregunta de menos
  de un milisegundo («solo si el gasto trae número»), la base cambió de plan
  en `fn_bandeja_en_banco` y pasó de 0,2 a 4,5 s con 4.320 gastos. Lo cazó el
  extremo de `c17-volumen.sh`, y se quitó.

**Dos textos que no siempre eran verdad** (`c17-bandeja.sql`). «Cada uno va a
su obra» salía aunque un gasto fuera de una cuenta que no lleva obra, como la
gasolina: ahora dice «Cada uno va a su cuenta, y a su obra el que la lleva»,
y el botón de las partes, «Sus partes, una por una». Y al «Quitar» un «no» de
varios gastos: «ya no está dicho que esos gastos son otras compras» (el de un
gasto solo sigue hablando de dos). Lo guardan la 211, la 219 y la 221, que
salen en rojo con el c17 de antes.

**La revisión del cierre** (dos revisores, uno del dinero y otro de la
pantalla; la misma marca, 2026122401, y nada de esto se había pegado). Lo que
se corrigió, con la prueba que sale en rojo sin el arreglo:

- **El dinero que se quedaba fuera.** Con la factura anotada entera y por
  partes, o con dos recibos iguales, al anular el que sobraba el otro se
  quedaba esperando para siempre, sin que nada lo dijera. Ahora entra en ese
  momento (`fn_puente_recibos_repetidos_mirar`, en c3), o espera a la suma si
  el cargo ya está registrado; y el control 64 nombra al que siga esperando por
  un recibo que ya no está (c3 162 y 163, c17 225).
- **Un «no» dice solo lo que se preguntó.** «No es su recibo» de un gasto
  apagaba también la pregunta de la suma, y el dinero podía quedar dos veces.
  Contesta la suma solo el «no» que se dio a varios de una vez; y decir que no
  a un recibo que cuadra solo ya no escribe el «no» de los que lo sumarían
  (c6 236, c17 226). Volver a poner un recibo anulado pasa por el mismo freno
  (c17 226).
- **«Sí, son esos gastos» que no hacía nada.** Con otro recibo de esa tienda y
  otro total esperando, el toque se paraba y mandaba a una tarjeta que no
  tenía salida. Ahora se nombra antes de tocar, y el toque es la respuesta
  (c17 227). Lo mismo con dos cargos iguales, uno al lado del otro (c6 237,
  c17 232).
- **Lo que se vio es lo que se registra**, también en el aviso del cargo ya
  registrado y en dos ventanas abiertas a la vez (c17 230 y 232, c6 237).
- **La foto de una parte que llega como un recibo nuevo** no manda a
  corregirle el total, y «Es su recibo» dice qué suma se suelta (c17 228).
- **La memoria** de «¿Es su recibo?» no vale para «CHECK» o «ACH DEBIT»: no
  nombran a nadie (c17 231).
- **Los textos** (c3 156; c17 209, 220, 229 y 230): la obra, solo de la cuenta
  que la lleva; dos tiendas, con su nombre; el número de la factura, como se
  escribió; con más de seis maneras, no se manda a borrar gastos que están
  bien; la pregunta, al final; y qué pasa con cada gasto si se dice «No».
- **La consulta previa** (`docs/conta/consultas/`): sin las tres pegadas del
  23-dic da un error, y su cabecera dice cuál es y que no cambió nada; y
  separa lo que la Bandeja **propondría** de lo que **preguntaría**. Con 420
  gastos inventados, las mismas 51 sumas que `fn_bandeja_suma`.
- **La pantalla** (`js/conta.js`; las escenas, `SOLO=cf47`): con más de tres
  gastos, el aviso verde es corto («Registrado: 12 gastos, $744.60»), y la nota
  bajo «Lo que contestaste estos días» explica también el renglón «no es de
  estos gastos».

**La última revisión** (siete hallazgos, comprobados uno a uno; la misma
marca, y nada de esto se había pegado). Cinco eran de las capas:

- **El cuadre 57 seguía en rojo después de contestar.** Con «No, son otras
  compras» o «No es su recibo: es otra compra», el recibo entraba y el 57
  volvía a pedir lo que ya estaba contestado, hasta «Casar otra vez» y abrir la
  Bandeja; con un recibo de otro total, siempre, y eso detenía el cierre del
  mes. Ahora mira el «no» vivo de ese recibo con ese cargo. En la foto de
  varias partes calla solo si a todas se les dijo que no (c6 238).
- **«Sí, son esos gastos» se paraba por un gasto que ya tenía su «no»**, del
  mismo monto que el cargo (c6 239).
- **El freno a mano nombraba los gastos de otra tienda** cuando dos tiendas
  sumaban lo mismo: elegía la primera manera. Ahora, la de la tienda que nombra
  el banco (c6 240).
- **«Otro recibo que puede ser de esa tienda»** se decía también del que solo
  se parece en el monto. Ahora dice «con un total parecido», y su tienda
  (c17 233; la 227 cambió de texto).

Los otros eran de lo escrito: la tabla de recibos parada mientras se pega
(abajo, en «Lo que tarda») y la excepción de la factura entera y por partes,
que estaba aquí y no en `LEEME.md` ni en la cabecera del archivo.

**Queda dicho.**

- **`c17-volumen.sh` aún puede salir en rojo por el número de llamadas.** Con
  1.035 pendientes, la regla para todos a la vez tardó 131, 135, 166 y 215 ms
  (tope de 250; sin afinar, de 174 a 261; con las capas de antes, de 149 a
  229). De esas cuatro corridas enteras, tres en verde y una en rojo: 8
  llamadas de 6, ninguna de más de 511 ms. (La última, con las capas ya
  cerradas, en verde.) Una llamada de leer que solo decide
  su primera tanda ya tarda unos 270 ms, y su reloj es de 250: en un rato lento
  de la máquina, las llamadas se doblan. En 18 lecturas alternadas de cada una
  pasaron de 14 llamadas 4 con lo de ahora, 5 sin afinar y 3 con las capas de
  antes. Lo que más pesa ahí no es la suma (3,5 ms de 280): son las reglas de
  lectura de `recibos` y `proyectos`, que preguntan `es_dueno()` fila por fila
  (80 ms), y eso ya estaba.
- La 113 de `c4-pruebas.sql` mide una proporción de tiempos y sale en rojo a
  ratos con las dos: medida sola, 5 de 12 veces con las capas de antes y 2 de
  12 con las nuevas.
- `c6-pruebas.sql` encima de un año de banco tarda de 40 a 44 s: avisa (40) y
  no falla (60). «Casar otra vez», con la Bandeja atrasada, pasa de unos 250 a
  unos 330 ms (tope de 800), y `fn_bandeja_recibos`, de 814 a 1.067 ms (se
  informa, sin tope).
- **`c3-puentes.sql` queda a 78 bytes del máximo de un pegado (650.000).** En
  ese archivo ya no cabe nada: lo próximo que crezca obliga a partirlo antes.
- `arreglo-23dic.py --comprobar` da ahora 1, porque las capas ya no son las
  de aquel arreglo. Sus dos archivos se quedan como se entregaron: no se
  rehacen. El de esto es otro (abajo, «El archivo del 24-dic»).
- El número de versión de la app no se tocó: se sube al publicar. **La app
  nueva (v330) se publica ANTES de pegar 2026122401**: con la de antes, la
  franja de arriba dice «cada compra está una sola vez en el libro» encima de
  un aviso que dice que está dos.
- Con la factura entera ya en el libro, la primera de sus partes que llega con
  foto, si la otra todavía no está anotada, también entra: con una sola no hay
  nada que sumar. Al llegar la otra lo dice la Bandeja, arriba y en rojo (el
  control 28), y se arregla anulando en Operaciones el lado que no vale.
- **Con el iPad acostado (de 1024 a 1210 px) el nombre se partía en renglones
  de dos letras.** Era de antes, y era la Bandeja (no Movimientos): 25 px a
  1024 y 181 a 1180. Lo mismo en «Costo por obra» y «Facturas» (0 px a 1024) y
  en la cédula de corte (16). Arreglado el 25-dic en `css/conta.css`: en esas
  cuatro listas la tabla empieza en 1280 px, y por debajo van las tarjetas del
  iPad de pie. Lo guarda `SOLO=ancho` de `pantalla.js` (con el css de antes, 8
  en rojo). Estrechar las columnas no bastaba: a 1024 la tarjeta se salía 31 px
  de la pantalla. Siguen igual, a esos anchos, la tabla del WIP, el DR-15
  y la comparación con QuickBooks de la cédula, que se deslizan de lado, y la
  columna «Cómo» de Movimientos, que es estrecha (también con el iPad de pie).

**Lo que está dos veces se ve en la Bandeja (25-dic).** La misma marca,
2026122401: no se ha pegado en ningún sitio. Antes, el cuadre 28 solo salía en
el control, al cerrar el mes y en la fila 7 del pegado: con la factura entera
y sus partes en el libro, el dueño no lo veía hasta que el cierre se paraba.
Ahora `fn_bandeja_leer` enseña arriba tres cosas más, cada una con la tienda,
el número como se escribió y cada monto con su obra (hasta tres casos, y «y N
más»), y qué hacer y dónde:

- **En rojo, el 28**: una factura que está en el libro entera ($… a …) y además
  por partes ($… a … y $… a …). Pregunta, no lo da por hecho (abajo, «El repaso
  del cierre»): si es una sola compra, se anula en Operaciones el lado que
  sobra; si son gastos distintos, se dice ahí mismo con un botón. Si un lado ya
  tiene su cargo del banco y el otro no, dice cuál sobraría.
- **En amarillo, el 69**: un lado ya entró y el otro sigue esperando (con el
  mismo botón). Si ya lo
  dice una tarjeta («¿Entera o por partes?») o un aviso con botones, no sale.
- **En amarillo, el 64**: un recibo que se quedó fuera del libro como repetido
  de otro que ya no es igual (le corrigieron el total).

Los tres salen de una función nueva, `fn_bandeja_repetidos`, que leen la
pantalla y el control: lo que dice el control no cambió. El 27, el 67 y el 68
siguen sin salir ahí: las sumas ya tienen sus botones. **Un rojo no frena la
Bandeja**: lo demás se registra igual (lo prueba `SOLO=cf47`); lo que para es
el cierre del mes (fila 184), como con los otros cuadres. En `js/conta.js`
cambiaron dos cosas (van en la v330): con algo en rojo, la franja de los
gastos ya no dice «Hoy cada compra está una sola vez en el libro»; y el botón
que trae un aviso del control sale debajo de él.

**Lo que cuesta**, por llamada, con 1.035 pendientes (la base de
`c17-volumen.sh`; ocho rondas alternando las capas de antes y las de ahora, 120
llamadas `{"ids": []}` por lado, que es la que no trae tarjetas). En ms, la
llamada más rápida de cada lado —la mediana baila más que la diferencia: había
otro trabajo en la máquina— y, entre paréntesis, la mediana:

| La base | Antes | Ahora |
|---|---|---|
| 51 recibos (la de `c17-volumen.sh`), nada que decir | 52 (56) | 52 (66) |
| 81 recibos; dos facturas repetidas y cuatro recibos esperando | 74 (84) | 78 (86) |
| 1.551 recibos, nada que decir | 261 (281) | 257 (272) |
| 1.581 recibos; dos facturas repetidas y cuatro recibos esperando | 268 (287) | 281 (301) |

En otra tanda de ocho rondas, con la máquina más tranquila y el 64 sin afinar
todavía, las medianas de las dos primeras: 57 y 55; 77 y 83. O sea: sin nada
que decir no cuesta nada, y con algo que decir, unos 5 ms. **La última fila pasa de los 10 ms que se pusieron de tope**:
con 1.581 recibos y uno que se quedó fuera del libro son 13 más (sobre 268),
porque hay que buscar en toda la tabla de recibos si queda otro igual. Solo
pasa mientras ese aviso (el 64) tiene algo que decir; al arreglarlo, se va.

- `fn_puentes_factura_partes` se sigue llamando una vez por llamada: la hace
  el lote de `fn_bandeja_leer` y se la pasa a la función nueva. Leerla dos
  veces costaba 20 ms con 1.500 recibos.
- **De paso, un atasco que nadie había visto.** La fila 64 del control
  llamaba a esa función una vez por cada recibo de la tabla: con 1.581 recibos
  y 15 esperando como repetidos, `fn_bandeja_control()` pedido con la sesión
  del dueño no acababa en 40 s. Ahora, 0,3 s. (Al cerrar el mes se pide ese
  control.) La fila nueva contesta lo mismo que la de antes en 120 mezclas al
  azar de fotos, números, totales y anulados.

**El repaso del cierre (25-dic).** Dos revisores, ocho hallazgos, repetidos uno a
uno antes de tocar nada. La misma marca, 2026122401. Lo que se arregló, con la
prueba que sale en rojo sin el arreglo:

- **Una compra de verdad en tres recibos no es «la factura entera y sus
  partes».** La regla de c3 reconoce la factura doble porque un recibo es
  justo lo que suman los demás de su número. Pero una compra de $200 en $100,
  $60 y $40 tiene la misma forma. Se daba por doble: un recibo se quedaba
  fuera del libro, el rojo mandaba anular uno bueno, y la tarjeta del cargo de
  $200 no decía nada. Los montos no pueden distinguirlo; lo sabe el dueño. Ahora:
  - el 28 y el 69 **preguntan**, y llevan un botón, «Son 3 gastos distintos»
    (dos toques: el segundo dice lo que se va a anotar). Queda escrito en
    `puente_revisados` por la puerta de c3 (`fn_puentes_confirmar`, código
    `partes`), y lo que esperaba por eso entra;
  - si el banco cobró de una vez la suma de **todos**, el aviso lo dice, y la
    tarjeta de ese cargo pregunta «¿Son distintos?» (`fn_bandeja_factura_cargo`,
    en c17). Con el «sí», los propone como cualquier suma: sigue sin entrar solo;
  - si los gastos cambiaron mientras se miraba, no se anota nada y lo dice.

  Lo guardan c3 164, c17 238 a 240 y, en la pantalla, `SOLO=cf47` (la etapa
  `factura` de `pantalla-suma47.json`). `fn_bandeja_suma` no se tocó.
- **«Deshacer» con un recibo repartido en varias obras.** El banco lo casa otra
  vez solo con sus fotos, y la pantalla hablaba de «un recibo». Ahora dice que
  se quedó con «sus 3 recibos» y por qué (`js/conta.js`; `SOLO=rev23`).
- **La consulta previa puede tardar demasiado** con miles de gastos sin foto
  (con 1.800, 334 cargos y 150 registrados a mano, no acabó en 50 s). No cambia
  nada en la base, así que solo se dijo: su cabecera explica que no se insista,
  que las filas 6 y 7 del archivo cuentan lo mismo (en esa base, 2,3 s) y qué
  es lo único que se queda sin ver.
- **«Success» sin filas** no es siempre que entró: si lo copiado se cortó dentro
  de los comentarios del principio, sale igual y no puso nada. En los dos casos,
  lo mismo: pegarlo entero otra vez. Lo dicen el archivo, `LEEME.md` y los pasos.
- La consulta de `LEEME.md` que compara con el 23-dic vale solo **antes** de
  pegar: ya lo dice.

Con esto cerrado se corrió otra vez, entero: c3, c6 y c17 (la tabla de arriba),
c4, c9, c10 y c16, `c3-pegado.sh`, `c6-partes.sh`, los dos `-concurrencia.sh`,
`c17-volumen.sh` (con 1.035 pendientes, 8 llamadas y la peor de 483 ms),
`pantalla.js` y lo del archivo (abajo). `c3-volumen.sh`, `c6-volumen.sh` y las
demás suites no se repitieron.

**La ronda siguiente (25-dic, por la noche).** Otra revisión independiente, diez
hallazgos, repetidos uno a uno antes de tocar nada; los diez eran verdad. La
misma marca, 2026122401. Lo que se arregló, con la prueba que sale en rojo sin
el arreglo:

- **«Son 3 gastos distintos» valía para siempre.** Se guardaba solo con el gasto
  mayor (`partes:<el mayor>`). Si después se anulaban los otros dos y llegaban
  dos nuevos que también lo sumaban, si se corregían los totales, o si ese gasto
  pasaba a otra factura, las dos caras de la misma compra entraban y nadie decía
  nada. Ahora queda guardado con **esos gastos y esos totales**
  (`partes:<el mayor>:<gasto>=<total>,…`; lo da `fn_puentes_factura_partes`, en
  su columna nueva `dato`). Si cambia uno, se vuelve a preguntar; también si se
  anula uno de ellos y quedan el mayor y otra parte. Si llega (o se anula) otro
  de ese número que no entra en la cuenta, no. Lo guardan c3 165 y c17 241, y lo
  dicen el botón y la tarjeta: «no te lo pregunto otra vez mientras no cambie
  ninguno».
- **Dos partes del mismo total** ($100.10 = $50.05 + $50.05, el mismo número). El
  botón prometía que contaban los tres y el segundo de $50.05 se quedaba fuera,
  por «el mismo ticket». El toque lo contesta también (`fn_bandeja_unir`). Si
  tiene la misma foto, o es igual además a un gasto de fuera de esos, sigue
  esperando y la respuesta lo dice (c17 242).
- **La caja de confirmar dice de qué factura habla**: con dos facturas repetidas
  sale debajo de todos los botones (c17 242).
- **La pantalla mandaba a tocar «Casar otra vez»** («Llegó el recibo…») encima de
  la pregunta de la suma que lo arreglaba, y tocarlo no hacía nada. Si ese rojo
  (el 57) es solo de cargos por los que ya se pregunta, no sale
  (`bnFaltaRecibo`, en `js/conta.js`; `SOLO=cf47`, en rojo con la de antes).
- **La app de hoy (329) con la base nueva** enseña «dilo aquí:» sin el botón. No
  se arregla en la base: la 330 se publica antes de pegar, y se mira la versión.

`fn_puentes_factura_partes` devuelve ahora una columna más, y una función así no
se puede cambiar encima: `c3-puentes.sql` la quita y la crea. El archivo que se
pega no quita nada (en producción no existe): sobre una base con una versión
anterior de este mismo archivo, se niega; las capas enteras sí entran. La
consulta previa no se tocó: se corre antes de pegar, cuando todavía no hay
ninguna de esas respuestas.

Con esto cerrado se corrió otra vez, entero: c3, c6 y c17 (la tabla de arriba);
c4 (116 de 116) y c10 (84 de 84), en la limpia y en la como producción; c9 y
c16; `c3-concurrencia.sh` (41 «ok»), `c6-concurrencia.sh` (76), `c3-pegado.sh`
(14), `c6-partes.sh` (68), `c17-volumen.sh` (con 1.035 pendientes, la peor de
leer, 419 ms), `pantalla.js` (2.009 comprobaciones, ninguna en rojo) y una
muestra de lo del archivo (abajo). En c9 sale en rojo la 35 y se omiten cuatro
(6, 23, 24 y 27), y en la limpia, en c16, la 24: es de las plantillas, que traen
papeles sin pasar por los puentes y ninguna obra con costo, y salía igual en las
rondas de antes; con los puentes pasados (`select fn_puentes_correr();`), c9 da
41 de 41. Al azar, 354 historias inventadas con el archivo pegado, con semillas
de la revisión (de las 350 mixtas, 156): los fallos son de las mismas clases que
con el archivo de antes, ya conocidas (un «son distintos» o un registro a mano
que no eran verdad, y lo que queda propuesto abajo). Una semilla no da siempre la
misma historia; seis de las que salieron distintas se repitieron con los dos
archivos, y no se vio nada propio del nuevo.

**Queda propuesto, de esa ronda** (no se tocó; son menores):

- «Son 3 gastos distintos» no sale en «Lo que contestaste estos días» ni tiene
  «Quitar» (`puente_revisados` no se borra). Si fue un error, se anula lo que
  sobra: al anular uno, la pregunta vuelve. Se propone: su renglón, con un
  «Quitar» que anote que ya no vale.
- Con un cuarto gasto suelto del mismo número, que no entra en la cuenta, la
  factura entera y sus partes no se reconocen, y entran todos (ya pasaba). Se
  propone: buscar la entera entre los grupos, no solo contra todos los demás; y
  que el 64 no diga «ese otro ya no es igual» de uno que esperaba por esto.
- Dicho que son distintos, con el cargo de todos ya registrado a mano, el rojo 27
  sale después de «Casar otra vez» y no en la misma respuesta (ya pasaba). Se
  propone: mirarlo al contestar.
- Dos compras del mismo número y el mismo total en dos tiendas distintas: la
  segunda espera como repetida y nada lo dice arriba (ya pasaba). Se propone: que
  lo diga el 64. Lo mismo si dos gastos iguales se contestaron sin foto y sus
  fotos llegan antes de registrar el cargo: el segundo espera, y la tarjeta del
  cargo manda a corregir un total que está bien. Hoy se sale poniéndole una
  letra detrás del número de recibo, en Operaciones.
- En el iPhone, si la base contesta que no dentro de la caja de confirmar, el
  mensaje puede quedar tapado por la barra de abajo (ya pasaba, en toda la
  Bandeja). Se propone: subirlo al centro al salir.

**Lo que ya pasaba antes de esta entrega, y sigue** (se repitió también en la
base del 23-dic; no se tocó, queda propuesto):

- **La factura entera tiene su cargo del banco y se anula la entera.** La parte
  que esperaba entra, y en el libro quedan el cargo y las partes: el doble.
  Solo lo dice el 66, que es un aviso. Se propone: al anular un gasto que tiene
  su cargo vivo, sus partes no entran solas; o que el 66 pase a rojo.
- **Una parte subida dos veces.** El recibo repetido cuenta en la suma de las
  partes, la cuenta ya no da, y la entera entra con ellas sin aviso. Se propone:
  que la regla no cuente el recibo que espera como repetido de otro.

### El archivo del 24-dic: un solo pegado, y seis funciones por tramos

Lleva a producción C-F47 a C-F50 y C-F46(s): de las marcas que dejan las tres
pegadas del 23-dic (2026122301, las capas de 556ab95) a 2026122401 las tres.
Se pega `docs/conta/arreglos/2026-12-24-cargo-de-varios-gastos.sql` (612.616
bytes, md5 `ca0ab4b92df9b7d0cbca47fecb984597`); el orden de la entrega y lo que
hay que ver, en `docs/conta/en-curso/2026-12-24/LEEME.md`. **No está en
producción.**

**Lo hace un guion.** `python3 pruebas/conta/arreglo-24dic.py` lo escribe con
las capas de hoy, la tabla de «antes»
(`pruebas/conta/arreglo-24dic/antes-556ab95.txt`, que `--tabla-de-git` rehace)
y las plantillas de `pruebas/conta/arreglo-24dic/`; de `arreglo-23dic.py` usa
lo que lee SQL. Con `--comprobar` no escribe nada: 0 si el archivo es el que
sale de las capas, 1 si no. Se corre después de tocar c3, c6 o c17.

**Qué lleva.** 52 funciones (8 de c3, 14 de c6 y 30 de c17; 17 nuevas), con
sus permisos, su configuración y su comentario, y el disparador de `recibos`,
que ahora avisa también al borrar. Ni tablas, ni índices, ni permisos de
dueño nuevos.

**Por qué uno, y por tramos.** Enteras, las funciones que cambian suman
943.000 bytes, y el tope de este archivo es 640.000. Se probó a partirlo:

- la Bandeja primero, como decía el diseño (apartado 12): c17 no se crea sin
  la c3 nueva; y dándole la función que le falta, en medio `c17-pruebas.sql`
  da 206 de 232 y un cargo de 200.35 acaba en 400.70 en el libro;
- los puentes y el banco primero: en medio, todo como antes (la suite de c17
  de antes, 206 de 207, con la misma roja de esa base). Vale si algún día no
  cupiera.

Se eligió un archivo, sin nada en medio. Seis funciones enormes en las que
cambian pocas líneas (`POR_TRAMOS` en el guion; la sexta, `fn_banco_casar_con`,
desde el repaso del cierre: con cinco, el archivo se iba a 645.077 bytes) van con las líneas nuevas, y
las demás se copian de la función que ya está en la base. El bloque mira la
huella y el número de líneas de esa función antes, y la huella de la de hoy
después; el guion hace la misma cuenta, línea a línea, antes de escribir. Si la
base tiene el mismo cuerpo con otros renglones, se niega.

**Lo que se probó**, sobre la base como producción con los dos archivos del
23-dic pegados de verdad, como el SQL Editor (un solo mensaje, con un rol que
no es superusuario):

- **Es lo mismo que pegar las tres capas enteras**: el catálogo (cuerpo letra
  por letra, permisos, configuración, comentario, disparadores, huellas,
  columnas y reglas de lectura), igual línea a línea menos la hora del sello
  en el comentario de `fn_banco_huellas()` y `fn_libro_huellas()`. Contra la
  base de antes, cambian las 52 y esas dos, y un disparador.
- **Una y dos veces**: 8 filas; la segunda dice «ya tenía» y no cambia nada.
- **Con sumas ya en el libro** (27 y 28 en rojo): entra, y las filas 6 y 7
  cuentan lo mismo que la consulta previa. Las 143 tablas, iguales antes y
  después. Los controles, fila a fila, iguales: solo aparecen las seis filas
  nuevas (27, 28, 64, 67, 68 y 69). Después, los botones y anular la factura
  entera dejan el 27, el 28 y el 67 en verde.
- **Se niega, en español y sin tocar nada**: sin los del 23-dic, solo con
  25-1, con marcas de después o a medias, con una función cambiada a mano
  (entera, por tramos, del banco, del libro), una que falta, otros renglones,
  un permiso de más, el disparador apagado o quitado, un resto de una versión
  intermedia y `es_dueno()` cambiada. Y 25-1 y 25-2, pegados después, también
  se niegan.
- **Con la app ocupada**: con `recibos` tomada 4 s, espera y entra; con 14 s,
  se niega a los 5. Con otro pegado sin acabar, igual. En dos sesiones a la
  vez entra una, y la otra lo dice. Si alguien anota un gasto mientras se
  pega, se niega; al repetirlo, entra. Con «Casar otra vez» en bucle, 10 de 10
  a la primera.
- **Cortado**: 1.030 cortes dentro del bloque y 61 en la consulta del final,
  siempre error de sintaxis y nada puesto. Hay dos que no dan error y salen
  sin filas: en los comentarios del principio (nada puesto) y justo donde acaba
  el bloque (entró entero). Pegado otra vez, entra, o dice «ya tenía». Por
  tiempo (15 topes, de 20 ms a 1,3 s), cancelado desde fuera (5) y con la
  sesión matada: nada puesto. Con la conexión cerrada a medias (5 momentos,
  `editor-cortado.py`) la base lo acabó y entró entero.
- **Suites de hoy después de pegar**: `c3` 163 de 165 y 2 omitidas (45 y 90),
  `c6` 237 de 240 (39, 191 y 193) y `c17` 241 de 242 (la 7): las mismas rojas
  de esa base que con las capas enteras. En la base limpia con las capas de
  antes y los tres archivos encima: 163 y 2 omitidas, 240 de 240 y 242 de 242.
- **Rehecho en la ronda siguiente** (md5 de arriba) se repitió una muestra: una
  y dos veces, con sumas ya en el libro, el catálogo contra las capas enteras
  (igual), 11 negativas, 121 cortes y dos sesiones a la vez. Lo del tiempo, la
  app ocupada, las cancelaciones y los 1.091 cortes son del archivo anterior,
  que solo cambia en seis funciones.
- **Lo que tarda**: 1,4 s, y otro tanto al repetirlo; en una base
  inventada muy cargada (4.000 gastos sin foto, 2.009 movimientos), 2,1 s; y con
  9.003 asientos además, 8,0 a 9,1 s: casi todo son los controles de antes y de
  después. **La tabla de recibos está parada desde que cambia su disparador
  hasta el final**, de la mitad a dos tercios: 0,7 s de 1,4, 1,3 de 2,1 y 5,1 de
  8,0 (un lector pidiendo `recibos` sin parar mientras se pega). En ese
  rato no se lee ni se anota un gasto; por eso se pega cuando nadie los está
  anotando.

**Lo que aquí no se puede saber**: cuánto tarda en Supabase (el banco va unas
diez veces más rápido) y el efecto del compilador JIT, que el banco no tiene
(el bloque lo apaga). Tampoco se miró producción: `LEEME.md` trae una consulta
de solo lectura que dice si las seis de los tramos están como se espera.

### La factura sale como se escribe (26-dic, C-P3)

Lo que arregla: un Enter dentro de «Notas al cliente», «How to pay» o
«Términos» salía como «?» en el PDF del cliente; en el teléfono, cuando
«Hacer el PDF» o «Mandar» fallaban, el mensaje quedaba tapado por la barra de
abajo; y nada avisaba de un signo que la letra del PDF no sabe escribir. Son
dos piezas que van por separado y en este orden: la función `facturas`
(«facturas 2026-12-26.1»; la del PDF no cambia de versión, porque la factura
de siempre sale idéntica) y la pantalla (`js/conta.js`, versión 331 de la
app).

**Puesto en producción el 26-dic, con el sí de Edgar a las dos cosas.** La
función quedó como versión 3 en Supabase (`verify_jwt` apagado, como estaba);
los dos archivos desplegados se leyeron de vuelta y son idénticos, byte a
byte, a los del repositorio, y `?accion=salud` contesta «facturas
2026-12-26.1» con `falta` vacío. Después se publicó la v331 (casco v238):
`index.html`, `sw.js` y `js/conta.js`, sobre lo que había publicado; antes
pasaron las 26 pruebas de las otras apps y `pantalla.js` entera (2,035 ✓, 0 ✗)
sobre ese mismo juego de archivos, y la página pública sirve ya esa
`js/conta.js`, idéntica a la probada.

**La regla del texto está en dos sitios que tienen que decir lo mismo**:
`PDF_LETRA`, `PDF_CAMBIA` y `EN_BLANCO` en `js/conta.js`, y la regla del texto
de `supabase/functions/facturas/pdf.ts` (su comentario la enumera). Si se
cambia una, se cambia la otra, y se repite el cruce de las dos sobre todo
Unicode (la última vez, 1,112,063 puntos de código: ninguna diferencia).

**Las pruebas** (todo en el banco local; nada en producción):

- `facturas-e2e.mjs`: 72 de 72 en la base limpia y en la «como producción», y
  73 de 73 con `FACTURAS_ANTES` (la función del 5-dic al lado). Con la función
  del 5-dic y estas mismas pruebas, 14 en rojo (F40, de la F47 a la F55, F50b,
  F58, F59 y F60) y la guarda F56 en verde.
- La factura corriente es el mismo archivo que antes, byte a byte: 600 de 600
  y 584 de 584 en dos barridos, además de las tres huellas fijas de la F56.
- `pantalla.js`, escena `SOLO=c11`: 134 ✓ y 0 ✗ (con la pantalla publicada
  antes, v330, 24 en rojo); `pantalla.js` entera: 2,035 ✓ y 0 ✗. Miran, con la
  página arriba del todo y en cinco tamaños de pantalla, que el mensaje de lo
  que falla se vea entero con su botón tocable (también el correo que falla,
  «Probar la llave» de Conexiones y con el aviso flotante todavía en
  pantalla); que la línea ámbar diga qué signos, dónde están y qué se cambia en
  Ajustes; y que la vista previa no enseñe renglones en blanco al principio o
  al final ni un «Notes» vacío. La base de mentira limpia los ajustes como la
  de verdad (`btrim`: solo espacios, no los Enter), para que el recorte del
  «How to pay» y de los términos también lo vigile una prueba.
- Las dos mezclas de versiones (función nueva con la pantalla de antes, y al
  revés) se probaron con respuestas de verdad de las dos funciones.
- Las dos consultas de solo lectura de `docs/conta/consultas/`
  (`2026-12-25-preparacion-facturas.sql` y `2026-12-31-antes-del-corte.sql`):
  una sola sentencia cada una, corren dentro de una transacción de solo
  lectura y no llaman a ninguna función de la app.

**Lo que no se pudo probar aquí**: Safari de un iPhone de verdad con el teclado
abierto, la función desplegada en Supabase, la página de pago de Stripe y cómo
pinta cada programa de correo el mensaje. Eso lo cubre el ensayo de Edgar
(`docs/conta/guia-ensayo-facturacion.md`).

**Lo que queda dicho y no hecho** (para enero, porque cambia el archivo de las
facturas a las que les pase, o es de forma): «≠» sale «=» sin avisar (la regla
«sin el acento» también alcanza a tres signos); un dato de la empresa hecho
solo de signos que se quitan deja un separador de más; el emoji de tecla se
describe como «un signo que no se ve»; al girar la pantalla el mensaje puede
quedar fuera de la vista hasta la siguiente acción; y «Mandar» sin PDF hace uno
y lo manda aunque traiga un «?» (por eso la guía pide hacer el PDF y mirarlo
antes).

### El archivo del 31-dic: el hito que quizá ya se facturó en QuickBooks (C-F54)

Lo que arregla: hasta el corte se facturó por QuickBooks, y una factura de
allá puede cobrar un hito que en la ficha sigue «por facturar»; al facturarlo
desde la app, el cliente recibiría dos facturas por lo mismo, y nada lo decía.
Ahora, al abrir el borrador de un hito, `fn_emision_revisar` mira las facturas
de esa obra que no salieron de la app y «Cobrado», y avisa. **No está en
producción ni publicado**: está en la rama.

**Qué cambia.** Tres funciones de `docs/conta/c11-emision.sql`, ninguna nueva,
ninguna tabla y ninguna fila del control (siguen siendo 16):

- `fn_emision_revisar`: cinco avisos nuevos, solo en el borrador de un hito
  que se puede facturar (pendiente, con monto, sin factura viva). Uno frena,
  `quiza_ya_facturado` (una factura de fuera, sin hito, por el monto del hito
  ± $1, que ningún otro hito ya marcado explica). Cuatro no frenan:
  `factura_sin_hito`, `factura_cobra_de_mas`, `cobrado_corto` y
  `cobrado_sin_factura`.
- `fn_emision_emitir`: la opción `quickbooks_revisado` (solo el `true` de
  JSON) levanta ese freno; sin ella, MX011 con un mensaje corto.
- `fn_emision_precondiciones`: pide además la columna `cobrado` de
  `finanzas_proyecto`, que la capa ahora lee.

Y la pantalla (`js/conta.js`): con ese rojo, «Emitir la factura» sigue
encendido y la confirmación pide la casilla «Ya miré en QuickBooks: no es este
hito». **La frase de la casilla está en dos sitios** (la constante
`FAC_CASILLA_QB` de `js/conta.js` y el texto del aviso en la capa):
`pantalla.js` comprueba que son la misma.

**El orden al publicar: primero la app, después el SQL.** Con el SQL puesto y
la app de antes en un aparato, el hito que salga con el aviso rojo se queda
con «Emitir la factura» apagado en ese aparato (la app de antes no enseña la
casilla) hasta cerrarla y abrirla otra vez. No se emite nada de más. Al revés
(la app nueva y el SQL sin pegar) todo sigue como antes. Lo dice también la
cabecera del archivo, su última fila y `docs/conta/OPERACION.md` §8.2.

**El archivo lo hace un guion.** `python3 pruebas/conta/arreglo-31dic.py`
escribe `docs/conta/arreglos/2026-12-31-hito-quiza-ya-cobrado.sql` (92.690
bytes, md5 `aacf153f5de7d4a8826128f3f36abb54`: el que se probó) con la capa
de hoy, la tabla de «antes» (`pruebas/conta/arreglo-31dic/antes-65b05fc.txt`,
que `--tabla-de-git` rehace) y las plantillas de `pruebas/conta/arreglo-31dic/`.
Está hecho sobre `arreglo-24dic.py`, del que usa lo que lee SQL. Con
`--comprobar` no escribe nada: 0 si el archivo es el que sale de la capa, 1 si
no. Se corre después de tocar c11. Como el del 24-dic, el archivo es una sola
orden y detrás solo la consulta de las filas. Lo que tiene distinto:

- **c11 no lleva marca de versión**, y no se le inventó una: la base se
  reconoce por la huella del cuerpo de las tres funciones (la que calcula la
  base, sin contar los blancos). Las tres de antes (la capa de 65b05fc, la que
  dejó el arreglo del 9-dic): se aplica. Las tres de hoy: «ya tenía». Otra
  cosa: se niega.
- **Lo demás de c11 no se toca**, pero la fila 3 dice si alguna de sus otras
  34 funciones no es la de la capa de hoy (con un «OJO»; no se niega por eso).
- El guion se para si la capa trae una función nueva, si cambia algo que no
  es de una función, o si el bloque, fuera de las piezas de la capa, lleva una
  orden que cambie algo.

**Lo que se probó** (todo en el banco local; nada en producción). La base
«como producción» son las capas de HEAD (`git archive HEAD`), la cadena entera
de c1 a c18; el archivo se pega como el SQL Editor (un solo mensaje, con
`editor_sql`, con la conexión de `editor-cortado.py`):

- **Es lo mismo que pegar la capa entera**: el catálogo de `public` (cada
  función con su definición entera, permisos, configuración y comentario; las
  vistas, los disparadores, las columnas y las reglas de lectura: 3.440
  líneas) es el de una base hecha con la capa nueva desde cero. Solo difieren
  las tres funciones del sello (`fn_banco_huellas`, `fn_libro_huellas` y
  `fn_estados_huellas`), que llevan su hora. Contra la base de antes cambian
  las tres funciones y nada más. Ningún sello del libro ni del banco nombra
  una función de la facturación: no hay nada que volver a sellar.
- **Una y dos veces**: 6 filas «ok:»; la primera vez «PUESTO», la segunda «ya
  tenía este arreglo … no se cambió nada», con el catálogo igual. Con
  `editor-cortado.py` tal cual: `C×2 T×1 D×6 Z×1` (dos sentencias, una tabla,
  seis filas), en 0,1 s.
- **Con borradores ya hechos** (tres de hito y uno por porcentaje, y una
  factura de fuera en dos obras): entra; la fila 5 dice «HOY hay 3 borradores
  de la factura de un hito: 1 sale con el aviso en ROJO…; y 1 sale con un
  aviso en amarillo de los nuevos…»; y las facturas, los borradores, los hitos,
  «Cobrado», los asientos y los ajustes quedan iguales (la misma huella antes
  y después).
- **Se niega, en español y sin tocar nada** (el catálogo, igual antes y
  después): con la revisión cambiada a mano; a medias (una función de hoy y
  dos de antes); en una base sin la facturación; con un permiso de más
  (`anon`); sin la columna `cobrado`; sin una función que la revisión llama; y
  con otro pegado a la vez (cuando ese acaba, entra).
- **Otra función de c11 tocada a mano** (`fn_emision_usd`): entra, y la fila
  3 lo dice con su «OJO».
- **Cortado** en 198 sitios (cada 487 caracteres y los delicados): 179 dan
  error de sintaxis y no queda nada puesto; 14 caen en los comentarios del
  principio (sin error, sin filas, nada puesto); 3, justo donde acaba el
  bloque (sin error, sin filas, todo puesto); y 2 son el archivo entero.
- **Las suites después**: `c11-pruebas.sql`, 71 filas: 70 en true y 1 omitida
  (la 39: en el banco el control 85 ya está en rojo), igual en la base con el
  archivo pegado que en la hecha con la capa nueva; con la capa de antes se
  niega con MX000 y nombra este archivo. Las 66 pruebas de antes, contra la
  capa nueva: 65 y la misma omitida. Las cinco nuevas, contra la capa de
  antes: 0 de 5. `c12-pruebas.sql`, 48 de 48, y `c3-pruebas.sql`, 164 y 1
  omitida (la 45), igual que con la capa de antes. `facturas-e2e.mjs`, 70 de
  70 (sin Deno ni `FACTURAS_ANTES`: la F36 y las F57 salen omitidas).
- **La pantalla** (`pantalla.js`, `SOLO=c11`): 146 ✓ y 0 ✗ (134 de antes y 12
  nuevas). Con la pantalla de antes (`js/conta.js` de HEAD) las nuevas salen
  en rojo y la escena se para al buscar la casilla. La base de mentira
  aprendió los cinco avisos, la opción y su MX011, con los textos de la capa
  (una comprobación los coteja con `c11-emision.sql`).

**De paso**, en `pantalla.js`: la comprobación de «cuántos días faltan» para
el corte pedía «días» en plural, y el 31 de diciembre la pantalla dice, bien,
«faltan 1 día»; ahora admite el singular. Las escenas de «antes del corte»
tienen el corte escrito (1-ene-2027): desde ese día hay que ponerlas al día.

**Lo que aquí no se puede saber**: que las tres funciones de producción sean
las de 65b05fc (el archivo lo mira él mismo y, si no, se niega y lo dice); y
cuántos hitos de las obras de verdad van a salir con aviso (la consulta
`docs/conta/consultas/2026-12-31-antes-del-corte.sql`, parte 4, da una idea).

**Lo que queda dicho y no hecho**: no hay un botón para unir una factura de
fuera a su hito ni para decir «esta factura suelta es un extra» (un aviso por
una factura así sale cada vez); el control no tiene una fila para esto; no
avisa en las facturas por porcentaje, las de horas y materiales ni las de la
retención; y no ve una factura de fuera por menos que el hito ni lo que solo
está en QuickBooks (`docs/conta/OPERACION.md` §8.2 dice cómo mirarlo a mano).

## 0b. La prueba final en el banco, de cero

Lo mismo que los pasos 1 a 11 de arriba, sin tocar producción. Tarda segundos:

```bash
cd /home/user/max-power-panel/pruebas/conta
D=../../docs/conta

# De cero: las cinco entregas, los puentes corridos (como el paso 6) y las
# cuatro suites (sin Storage: 45 y 90 de c3 salen «omitida»; con
# 03-storage-simulacro.sql delante salen en verde).
./correr.sh final_mia 03-storage-simulacro.sql $D/c1-plan-de-cuentas.sql $D/c2-libro.sql \
                      $D/c3-puentes.sql $D/c4-estados.sql $D/c6-banco.sql 05-puentes-correr.sql \
                      $D/c2-pruebas.sql $D/c3-pruebas.sql $D/c4-pruebas.sql $D/c6-pruebas.sql
#   → PRUEBAS total=83 ok=83 fallan=0 omitidas=0
#   → PRUEBAS total=120 ok=120 fallan=0 omitidas=0
#   → PRUEBAS total=113 ok=113 fallan=0 omitidas=0   (en 17.6; en 16, ok=112
#     omitidas=1: la 109, MAINTAIN, es de Postgres 17)
#   → PRUEBAS total=161 ok=161 fallan=0 omitidas=0
# (Con las partes de c6 en vez del entero —$D/c6-banco-parte1.sql
# $D/c6-banco-parte2.sql $D/c6-banco-parte3.sql, en ese orden—, lo mismo.)

# Idempotencia: sobre la MISMA base, volver a pegar c1, c2, c3, c4 y c6
# (dos veces) y las pruebas otra vez; tiene que seguir todo en verde.
for i in 1 2; do for f in c1-plan-de-cuentas c2-libro c3-puentes c4-estados c6-banco; do
  PGPASSWORD=editor_sql psql -X -q -h 127.0.0.1 -U editor_sql -d final_mia \
    -v ON_ERROR_STOP=1 -1 -o /dev/null -f $D/$f.sql || echo "FALLÓ $f"
done; done

# El camino de producción: c1–c6 como están pegados HOY (d80c9de: c6 con
# su marca 2026092704), con el banco en uso (un mes de Chase importado,
# casado, clasificado y su conciliación confirmada, la póliza, la nómina,
# un ticket de CED), y encima, como Edgar, c2 y c4 nuevos y el c6 nuevo
# dos veces (en la ronda 4 cambian c2 y c4, grupo 4; en la 4b, la 4c y la
# 4d solo c6; c1 y c3 no); las
# cuatro suites en verde, cada una sola. La foto de los movimientos, los
# casados, las conciliaciones, el historial, los saldos, el mapeo de c4,
# los períodos y los puentes, igual antes y después del pegado.
P=/tmp/prod_mia; mkdir -p $P
for f in c1-plan-de-cuentas c2-libro c3-puentes c4-estados c6-banco; do
  git show d80c9de:docs/conta/$f.sql > $P/$f.sql; done
./correr.sh final_prod 03-storage-simulacro.sql $P/c1-plan-de-cuentas.sql $P/c2-libro.sql \
            $P/c3-puentes.sql $P/c4-estados.sql $P/c6-banco.sql 05-puentes-correr.sql
#   (aquí, el banco en uso, como Edgar: cada pestaña en su transacción)
for f in $D/c2-libro.sql $D/c4-estados.sql $D/c6-banco.sql $D/c6-banco.sql \
         $D/c2-pruebas.sql $D/c3-pruebas.sql $D/c4-pruebas.sql $D/c6-pruebas.sql; do
  PGPASSWORD=editor_sql psql -X -q -h 127.0.0.1 -U editor_sql -d final_prod \
    -v ON_ERROR_STOP=1 -1 -o /dev/null -f $f || echo "FALLÓ $f"
done   # (los resultados, en pruebas.c2_resultado … c6_resultado)
# Y el c6 nuevo pegado solo sobre c2 y c4 de producción: para con MX000 y
# dice qué volver a pegar (c2-libro.sql y c4-estados.sql), sin tocar nada.
# Encima de la 4c (9849564: c2 y c4 ya son los de la ronda 4), lo mismo con
# git show 9849564:… y solo el c6 nuevo (dos veces) y las cuatro suites;
# después, «Casar» y EL CONTROL (paso 1 de «Después de c6», «Lo casado que
# se contradice»). Con la cuenta personal y la reserva dadas de alta antes
# de las suites, c6-pruebas sigue en verde (ronda 4c). Los dos caminos,
# también con las dos partes de c6 en vez del entero (ronda 4d).

# El archivo entero y sus partes (ronda 4d; tres desde el 14-dic, C-F21):
# el partidor (las partes de hoy, de su tamaño, lo de c6-banco.sql que
# llevan, el margen —100 KB más en una sección siguen cabiendo— y que no
# corta entre una función y su revoke), las partes dejan la base igual que
# el entero (la foto del catálogo: funciones, tablas, índices, policies,
# triggers y huellas), una parte sin la de antes para con MX000 sin tocar
# nada (la 2 o la 3 solas; la 3 después de la 1), cada parte dos veces no
# cambia nada, encima del entero se puede pegar cualquiera, y c6-pruebas en
# verde encima (crea y borra sus bases; con PLANTILLA=<bd>, de una base
# que ya tiene el banco: la de producción simulada, con la versión
# anterior y sus datos):
./c6-partes.sh final_c6p
python3 partir-c6.py --comprobar     # ¿las partes son las de c6-banco.sql de hoy?

# Varias sesiones, volver a pegar con reglas tocadas, y volumen:
./c2-pegado.sh final_c2p; ./c3-pegado.sh final_c3p
./c2-concurrencia.sh final_c2c; ./c3-concurrencia.sh final_c3c; ./c4-concurrencia.sh final_c4c
./c6-concurrencia.sh final_c6c
./c6-en-uso.sh final_c6u              # las cuatro suites con octubre en uso (y noviembre)
./c3-volumen.sh final_c3v 3000
./c4-volumen.sh final_c4v             # ≈ 10.000 asientos por los puentes (unos 10 minutos)
./c6-volumen.sh final_c6v             # y un año de estados de cuenta encima (unos 10 minutos)
# El año de Edgar (unos 200 papeles por mes y 2.500 movimientos), donde lo
# de producción se exige (ronda 4 de c6): cada pantalla de cifras, con el
# tope por reloj, en llamadas de 0,8 s o menos (8 s en producción).
CONSERVAR=1 SOLO_MEDIR=1 ./c4-volumen.sh final_c4e 200
PLANTILLA=final_c4e MOVS=2500 AL_DIA=12 ./c6-volumen.sh final_c6e 200
./correr.sh --borrar final_c4e

./correr.sh --borrar final_mia
```

Con la apertura de verdad ya posteada (una balanza, su mapeo y
`fn_apertura`, confirmados antes de las suites) tiene que salir igual de
verde: c2 con la 61 «omitida» (y, con la apertura ya cerrada, la 37 y la
48), c3 con la 115 y la 117 «omitidas» (más la
45 en producción), c4 con la 29 a la 36, 50, 51, 53, 56, 61,
62, 69, 73, 76, 81, 84, 86, 91, 93, 94, 98, 102, 105 y 107 «omitidas»,
c6 con la 109, la 129, la 130 y la 140 «omitidas» (postean una apertura
de prueba; su prueba 30 usa entonces la apertura de verdad), nada en
rojo. Y con el reloj del servidor después del día 15 del primer mes
abierto (3-oct: un cluster 17.6 bajo libfaketime, `FAKETIME=+17d`), las
cuatro suites también en verde: la 45 de c4 corre en noviembre (antes
salía «omitida»). Y con datos de verdad en el mes (un depósito normal que se
parece a un cobro de prueba, la renta, un pago de préstamo, una
distribución, tickets de Home Depot, la balanza de octubre cargada): las
pruebas de c4 miden lo que cambia su escenario, no el total del mes. El 25-sep se corrió así también, en 16 y en 17.6
(`c4-volumen.sh` corre c4-pruebas sobre 10.000 asientos con su apertura).

Para comprobar que las pruebas no dejan rastro, se saca una «foto» de la
base (cuántas filas y un md5 de cada tabla de `public`, `auth` y `storage`,
el `last_value` de cada secuencia, y las definiciones y permisos de
funciones, triggers, policies, vistas y columnas) antes y después de
correr `c2-pruebas.sql`, `c3-pruebas.sql` y `c4-pruebas.sql`: las fotos
tienen que ser idénticas. La prueba final del 24-sep lo hizo así, también
con asientos y bandeja ya llenos (después de `fn_puentes_correr()`), y
salieron iguales. La del 25-sep (con c4) también, en 16 y en 17.6, en tres
estados de la base: recién pegados c1–c4, con `fn_puentes_correr()` ya
corrido, y con la apertura de verdad posteada; la foto tenía además las
restricciones, índices, comentarios, ajustes de los roles
(`rolconfig`, `pg_db_role_setting`), privilegios por defecto y miembros
de roles. Las tres suites seguidas: foto igual antes y después de cada una.
La del 26-sep (con c6) también, en 16 y en 17.6: c6-pruebas termina con
su propia foto (la 61: el libro, los papeles, el banco y su historial, las
reglas, los contadores, las secuencias, los eventos y las huellas de c2 y
del banco), igual a la del principio.
Al VOLVER a pegar c1–c4 (y c6) encima, lo único que cambia es lo que tiene
que cambiar: la hora del sello en el comentario de `fn_libro_huellas()`,
de `fn_estados_huellas()` y de `fn_banco_huellas()` («selladas por el
último pegado, el … (Miami)») y los oid de las vistas de c4 (el pegado las
rehace). Desde la ronda 4 de c6 (grupo 4) cambia también el CUERPO de
`fn_estados_huellas()`: las huellas de las vistas se toman de su árbol
guardado (`pg_rewrite`), que lleva esos oid, y el pegado las vuelve a
sellar (comprobado el 3-oct: es la única definición que cambia). Filas,
secuencias, las demás definiciones y los permisos, iguales.

## 1. Arrancar el cluster

Postgres 16 ya está instalado. Como root:

```bash
pg_ctlcluster 16 main start      # arranca (si ya está arriba, avisa y no pasa nada)
pg_lsclusters                    # debe decir "online" en 5432
```

Si no existiera el cluster: `pg_createcluster 16 main --start`.

`correr.sh` entra como superusuario por el socket local (`runuser -u postgres
-- psql`) y como `editor_sql` por TCP a `127.0.0.1:5432` con contraseña
`editor_sql` (la `pg_hba.conf` de Ubuntu ya pide scram en 127.0.0.1: no hay
que tocarla).

## 2. Correr

```bash
cd /home/user/max-power-panel/pruebas/conta

# Solo el banco, para comprobar que imita bien (18/18 ok):
./correr.sh banco_mio c0-banco-pruebas.sql

# Lo que se va a entregar, y luego sus pruebas:
./correr.sh c2_agente ../../docs/conta/c1-plan-de-cuentas.sql \
                      ../../docs/conta/c2-libro.sql \
                      ../../docs/conta/c2-pruebas.sql

# Rojo primero: solo el bloque A (tablas), las pruebas deben fallar
# por el código esperado; luego el bloque B (invariantes) y en verde.
./correr.sh c2_rojo  ../../docs/conta/c2-libro.sql:A ../../docs/conta/c2-pruebas.sql
./correr.sh c2_verde ../../docs/conta/c2-libro.sql:A ../../docs/conta/c2-libro.sql:B ../../docs/conta/c2-pruebas.sql

# ¿Idempotente? Pégalo dos veces:
./correr.sh c2_dos ../../docs/conta/c2-libro.sql ../../docs/conta/c2-libro.sql

# Los puentes (c3), encima del libro, con el Storage de mentira y las dos
# suites (c2-pruebas también tiene que seguir en verde con c3 pegado):
./correr.sh c3_agente 03-storage-simulacro.sql ../../docs/conta/c1-plan-de-cuentas.sql \
                      ../../docs/conta/c2-libro.sql ../../docs/conta/c3-puentes.sql \
                      ../../docs/conta/c3-puentes.sql \
                      ../../docs/conta/c2-pruebas.sql ../../docs/conta/c3-pruebas.sql
# Rojo de c3: solo su bloque A (tablas, reglas, funciones mínimas):
./correr.sh c3_rojo 03-storage-simulacro.sql ../../docs/conta/c1-plan-de-cuentas.sql \
                    ../../docs/conta/c2-libro.sql ../../docs/conta/c3-puentes.sql:A ../../docs/conta/c3-pruebas.sql
# Varias sesiones a la vez contra los puentes (crea y borra su base):
./c3-concurrencia.sh c3_conc_mia
# Volver a pegar c3 con las reglas ya tocadas (crea y borra su base):
./c3-pegado.sh c3_pegado_mio
# Muchos papeles, con el tope de 8 s de la API (crea y borra su base):
./c3-volumen.sh c3_volumen_mio 3000

# Los estados (c4), encima de los puentes, con las tres suites (c2 y c3
# tienen que seguir en verde con c4 pegado), y c4 pegado dos veces:
./correr.sh c4_agente 03-storage-simulacro.sql ../../docs/conta/c1-plan-de-cuentas.sql \
                      ../../docs/conta/c2-libro.sql ../../docs/conta/c3-puentes.sql \
                      ../../docs/conta/c4-estados.sql ../../docs/conta/c4-estados.sql \
                      ../../docs/conta/c2-pruebas.sql ../../docs/conta/c3-pruebas.sql \
                      ../../docs/conta/c4-pruebas.sql
# Dos sesiones a la vez con la apertura (crea y borra su base):
./c4-concurrencia.sh c4_conc_mia
# Los estados con un libro de verdad, como los lee la app, y c4-pruebas
# encima con un teléfono subiendo tickets (crea y borra su base):
./c4-volumen.sh c4_volumen_mio

# El banco (c6), encima de los estados, con las cuatro suites (c2, c3 y c4
# tienen que seguir en verde con c6 pegado), y c6 pegado dos veces:
./correr.sh c6_agente 03-storage-simulacro.sql ../../docs/conta/c1-plan-de-cuentas.sql \
                      ../../docs/conta/c2-libro.sql ../../docs/conta/c3-puentes.sql \
                      ../../docs/conta/c4-estados.sql ../../docs/conta/c6-banco.sql \
                      ../../docs/conta/c6-banco.sql ../../docs/conta/c2-pruebas.sql \
                      ../../docs/conta/c3-pruebas.sql ../../docs/conta/c4-pruebas.sql \
                      ../../docs/conta/c6-pruebas.sql
# Varias sesiones a la vez contra el banco (crea y borra su base):
./c6-concurrencia.sh c6_conc_mia
# Las cuatro suites con octubre ya en uso: la póliza de QuickBooks con su
# saldo al 30-sep, la nómina de octubre con su journal y un ticket de la
# segunda obra, con la apertura todavía sin postear (crea y borra su base):
./c6-en-uso.sh c6_en_uso_mio
# Un año de estados de cuenta sobre el libro de c4-volumen, como Edgar
# (crea y borra su base; con PLANTILLA=<bd> copia un libro ya hecho):
./c6-volumen.sh c6_volumen_mio

# Al terminar, borra TU base:
./correr.sh --borrar banco_mio
```

- **Una base por agente**, con nombre propio (minúsculas, dígitos y `_`).
  `correr.sh` la borra y la crea de cero cada vez; los roles son del cluster y
  se comparten (el script aguanta que varios agentes corran a la vez).
- Cada archivo se carga como `editor_sql`, con `ON_ERROR_STOP=1` y **en una
  sola transacción** (`psql -1`), como el SQL Editor, que manda todo lo pegado
  en una petición: si una sentencia falla no queda nada, y `now()` vale lo
  mismo en todo el archivo. `BANCO_SIN_TRANSACCION=1 ./correr.sh …` lo carga
  sentencia a sentencia.
- `archivo.sql:A` carga hasta la línea `-- ==== BLOQUE B ====` (sin ella);
  `archivo.sql:B`, desde ella hasta el final.
- Para los `c*-pruebas.sql` calla la salida propia del archivo y enseña la
  tabla `_pruebas` legible y la línea
  `PRUEBAS total=N ok=N fallan=N omitidas=N`.
  Avisa si la última sentencia no es `select * from _pruebas order by n;`.
- Avisa si un archivo trae metacomandos de psql (`\i`, `\set`…): en el SQL
  Editor no existen.
- Salida: `0` todo bien · `1` alguna prueba falla · `2` un archivo abortó con
  error de SQL · `64` uso incorrecto.

## 3. Datos sembrados

| Quién | uuid | rol | activo |
|---|---|---|---|
| Edgar | `00000000-0000-4000-a000-000000000001` | `dueno` | sí |
| Gustavo (el «equipo») | `00000000-0000-4000-a000-000000000002` | `campo` | sí |
| Pedro | `00000000-0000-4000-a000-000000000003` | `campo` | **no** |

- Obras: `casa-perez-k3m9` (residencial) y `oficina-nch-7xq2` (comercial).
- Los 20 `codigos_partida`. **Reales** (salen en `catalogo_items.codigo` y en
  los docs): 01-DEMO, 03-UG, 05-PANEL, 06-FEED, 07-GND, 08-ROUGH, 09-COND,
  10-DEV, 11-LIGHT, 13-LV, 15-GEN, 20-MISC. **Inventados** con el mismo
  formato: 02-TEMP, 04-SERV, 12-FA, 14-HVAC, 16-SOLAR, 17-EV, 18-SITE,
  19-PERMIT. Nombres y `categoria` son del banco.
- Recibos 1–9: `por_leer` con y sin total, `leido` con tarjeta / `Account` /
  `APPLE PAY ??` / sin `metodo_pago`, uno con total de 4 decimales y `tax`
  nulo, `anulado` con y sin total, y el 9 fechado en **septiembre**.
- Facturas 1–4: 1101 pagada, 1102 y 1103 abiertas, 1098 de **septiembre** y pagada.
- Horas 1–7: del dueño y del equipo; la 4 con `correccion_estado = 'aprobada'`;
  la 6 y la 7 en **septiembre** (la 7 de Pedro, cuando trabajaba).
- También: `costos_equipo`, `externos_equipo`, `trabajos_externos` (uno de
  septiembre), `hitos`, `finanzas_proyecto`, `materiales` (el 2 ya marcado
  `comprado` por el recibo 2), `pendientes`, `asistente_ajustes`, `asistente_uso`.

## 4. Suplantar a un usuario a mano

```bash
PGPASSWORD=editor_sql psql -h 127.0.0.1 -U editor_sql -d banco_mio
```

```sql
begin;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-a000-000000000002","role":"authenticated"}', true);
set local role authenticated;
select auth.uid(), es_dueno(), es_activo();
select count(*) from facturas;         -- 0: RLS
select * from recibos_equipo;           -- la vista sin montos
rollback;                               -- vuelve a editor_sql y deshace todo
```

`anon`: `'{"role":"anon"}'` y `set local role anon`. Service role:
`set local role service_role` (se salta RLS, como la edge function).

## 5. El molde de un `c*-pruebas.sql`

Mira `c0-banco-pruebas.sql`. Cada ataque:

```sql
do $$
declare v_obt text;
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', <uuid>, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    -- … el ataque; el resultado se guarda en v_obt …
    raise exception using errcode = 'MXT00';         -- deshace todo lo escrito
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate;              -- o el SQLSTATE esperado
  end;
  insert into _pruebas values (n, 'qué', 'esperado', v_obt, v_obt = 'esperado');
end $$;
```

Las variables de plpgsql no se deshacen con la subtransacción: por eso el
resultado sobrevive al `MXT00`. Al salir del `begin … end` interno ya se es
otra vez el editor, que puede escribir en `_pruebas`.

## 5b. El reloj fingido

Un período se cierra cuando ya terminó (hora de Miami, `fn_fecha_miami`), y
las pruebas cierran meses que todavía no terminan. Dos formas, las dos sin
tocar `docs/conta/c2-libro.sql`:

- **En `c2-pruebas.sql`**: dentro de la subtransacción de la prueba,
  `pg_temp.mx_fingir_hoy(fecha)` rehace `fn_fecha_miami` con
  `greatest(hoy de verdad, fecha)`; el `MXT00` la deshace. Mientras dura, el
  control `triggers` sale en rojo por esa función (por eso esas pruebas miran
  solo el control que prueban). `pg_temp.mx_cerrar_hasta(periodo)` finge el
  día siguiente, pone el asiento de apertura si falta y cierra en orden.
- **En `c3-pruebas.sql`**: lo mismo, con `pg_temp.c3_fingir_hoy(fecha)` y
  `pg_temp.c3_cerrar_hasta(periodo)` (la prueba toma antes
  `lock table public.periodos in exclusive mode`).
- **En `c2-concurrencia.sh`** (varias sesiones: lo fingido tiene que estar
  confirmado): carga una COPIA de `c2-libro.sql` con `fn_fecha_miami` en
  `greatest(hoy, '2027-01-15')`, y sus huellas se sellan con esa copia. La
  base es de usar y tirar.

## 6. Lo que el banco NO imita

- **Llaves foráneas, unique y CHECK**: desde el 24-sep sí están, las de
  producción (`02b-restricciones-produccion.sql`). Antes no estaban, y por
  eso la primera corrida de `c3-pruebas.sql` en producción falló en 72
  pruebas (categorías y formas de pago inventadas, ids escritos en tablas
  GENERATED ALWAYS) sin haber probado nada: si producción cambia sus
  restricciones, se vuelven a leer y se actualiza ese archivo.
- **Policies SUPUESTAS** (marcadas en 01): `contratistas`, `gastos_generales`,
  `catalogo_items`, `escenarios`, `estimados`, `asistente_ajustes` (solo
  dueño) y `pendientes` (el equipo lee, crea y resuelve). Las demás son las
  reales.
- **Triggers con cuerpo inventado o vacío**: `fn_cartero` (stub),
  `fn_avisar_horas` y `fn_avisa_correccion` (llaman al stub),
  `fn_nto_al_apuntar_horas` (no-op). **No existen**: los de `proyectos`
  (llave de portal, NTO), `trg_perfil_inactivo`, `trg_co_firmado`.
- **Vistas**: solo `recibos_equipo` (real) y `asistente_costo_mes`
  (aproximada). No están `proyectos_equipo`, `materiales_equipo`,
  `alcances_equipo`, `documentos_equipo`.
- **Tablas**: solo las 21 que tocan los libros; las otras ~44 de producción no.
- **Storage** (`storage.objects` y sus policies) no existe, salvo que se
  cargue `03-storage-simulacro.sql`: una tabla y tres policies supuestas
  (sus nombres reales no se leyeron). No hay archivos ni la API de Storage:
  borrar es un `delete` en la tabla, con RLS.
- **PostgREST** no existe: no hay `/rest/v1/rpc`, ni conversión de errores a
  HTTP, ni `Prefer: return=representation`. «anon puede ejecutar la función»
  se prueba con `has_function_privilege` y `set role anon`, no con HTTP.
- **`net.http_post`** no manda nada (devuelve 0). La firma es la de pg_net
  (`url, body, params, headers, timeout_milliseconds`): las llamadas con
  nombre funcionan; una llamada posicional `(url, headers, body)` se aceptaría
  pero con los argumentos cruzados.
- **Versión**: el banco es Postgres **16.13**; producción es **17.6**. Evita
  sintaxis solo de 17 (p. ej. `json_table`, `merge … returning`) y ojo con
  diferencias finas del planificador. Para probar en la versión de
  producción, `./pg17.sh` monta un Postgres **17.6** en el puerto 5433 y
  cualquier script corre allí con `PGPORT=5433`. El 24-sep se corrió así
  todo: c2-pruebas 78/78, c3-pruebas 113/113 (con Storage), pegado,
  concurrencia y volumen, en verde en 16 y en 17. El 25-sep, con c4:
  c2-pruebas 78/78, c3-pruebas 113/113 y c4-pruebas 39/39 en 16 y en 17,
  también con c1–c4 pegados dos veces encima y con la apertura de verdad
  ya posteada; y c4-volumen con 3.000 y 10.000 asientos en los dos. Y en
  la segunda ronda de c4 (25-sep): c2-pruebas 79/79, c3-pruebas 114/114 y
  c4-pruebas 68/68 en 16 y en 17.6, con c4 pegado dos veces y encima de la
  versión anterior; c4-concurrencia y c4-volumen (10.000 asientos por los
  puentes, con c4-pruebas encima y un teléfono) en los dos. Y en la
  tercera ronda de c4, con sus correcciones (25-sep): c2-pruebas 79/79,
  c3-pruebas 117/117 y c4-pruebas 91/91 en 16 y en 17.6, también con c1–c4
  pegados dos veces más y con c3 y c4 pegados encima de sus versiones
  anteriores (la de la ronda 2 y la instantánea 0718d99); los scripts del
  banco (pegado y concurrencia de c2, c3 y c4, c3-volumen), y c4-volumen
  con cuatro teléfonos, c3-pruebas encima y 2026 abierto y cerrado (con
  un ajuste del CPA a diciembre), en los dos. Y en la cuarta ronda de c4
  (25-sep): c2-pruebas 80/80, c3-pruebas 118/118 y c4-pruebas 110/110 en
  17.6 (en 16, 109 y la 109 «omitida»: MAINTAIN es de 17), también con
  c1–c4 pegados dos veces más y encima de las versiones de la ronda 3
  (también c4 nuevo antes que c2 y c3 nuevos: su fila «c2 y c3 al día»
  sale en false hasta volver a pegarlos); los scripts del banco (pegado
  y concurrencia de c2, c3 y c4 —con la vuelta 4, pegar c4 con el
  tablero leyendo—, c3-volumen) y c4-volumen con 10.000 asientos, en los
  dos; y `SOLO_MEDIR=1 ./c4-volumen.sh bd 1332` (20.553 asientos) en 17.6:
  todo bajo su tope, el control del Panel en 6,7 s.
- **La prueba final de c4, de cero (25-sep, noche)**, con los archivos de
  la cuarta ronda, en 16.13 y en 17.6:
  - Carga completa (`03-storage-simulacro`, c1, c2, c3, c4 y las tres
    suites): c2-pruebas 80/80, c3-pruebas 118/118, c4-pruebas 110/110 en
    17.6 y 109 + la 109 «omitida» en 16. El pegado de c4 enseña sus 9
    filas, todas en true salvo `c4 · apertura` y «apertura en el libro».
  - Idempotencia: c1, c2, c3 y c4 pegados dos veces más sobre la misma
    base, y las suites otra vez: iguales. Y como en producción: c1 + c2 y
    c3 de producción (los del 24-sep, 16c37fa) con el puente corrido, y
    encima c2, c3 y c4 nuevos; lo mismo con el c4 del diseñador (16c37fa)
    ya pegado, con la instantánea de la ronda 3 (0718d99, c2, c3 y c4), y
    con c4 nuevo pegado ANTES que c2 y c3 nuevos (sale «c2 y c3 al día»
    en false y «protecciones de c4» en rojo, diciendo qué volver a pegar;
    pegados c2 y c3, todo en verde). Las tres suites en verde en los
    cuatro casos, en 16 y en 17.6.
  - Sin rastro: la foto (arriba) igual antes y después de cada suite, en
    los tres estados de la base, en 16 y en 17.6. Con la apertura de
    verdad: c2 79 + la 61 omitida, c3 116 + la 115 y la 117 omitidas, c4
    83 + las 27 de la lista (16: 82 + 28, con la 109), nada en rojo.
  - Scripts del banco, en los dos: c2-pegado (18 ok), c3-pegado (14),
    c2-concurrencia (12), c3-concurrencia (34), c4-concurrencia (17),
    c3-volumen con 3.000 recibos (reintentar 1,5 s / 1,8 s; controles
    2,1 s / 2,2 s), c4-volumen con 10.333 asientos (ninguna vista por
    encima de 0,65 s; el control del Panel 3,4 s en 16 y 3,7 s en 17.6;
    todas las vistas 4,8 s / 5,8 s; volver a pegar c4 sobre el libro
    lleno 0,7 s / 0,8 s; con cuatro teléfonos subiendo, la subida más
    lenta 5,4 s / 6,3 s mientras corre c3-pruebas y 3,2 s como mucho
    mientras corre c4-pruebas; nada en rojo). c0-banco-pruebas 18/18.
    Sin Storage, c3-pruebas da 116 + la 45 y la 90 omitidas.
- **La prueba final de c6, de cero (27-sep, tarde)**, con los archivos de
  la ronda 3 de c6 (c6-banco marca 2026092704; c2 2026092701; c3 y c4
  2026092601), en 16.13 y en 17.6:
  - Carga completa (`03-storage-simulacro`, c1, c2, c3, c4, c6,
    `05-puentes-correr` y las cuatro suites): c2-pruebas 82/82, c3-pruebas
    120/120, c4-pruebas 111/111 en 17.6 (110 + la 109 «omitida» en 16) y
    c6-pruebas 100/100. El pegado de c6 enseña sus 7 filas, todas en true
    («13 tablas», «8 vistas», «21 funciones», el reparto de c2, «2 filas»
    en `v_banco_saldos`, y las dos protecciones «bien»); el de c4, sus 9
    con `c4 · apertura` y «apertura en el libro» en false (lo esperado).
    c6-pruebas sola: 15,9 s en 16 y 19,4 s en 17.6 (con un año de banco,
    en `c6-volumen.sh`: 31,5 s y 38,0 s).
  - Idempotencia: c1, c2, c3, c4 y c6 pegados dos veces más sobre la misma
    base y las cuatro suites otra vez: iguales. La foto antes y después de
    los dos pegados solo cambia la hora del sello en el comentario de
    `fn_libro_huellas()`, `fn_estados_huellas()` y `fn_banco_huellas()`.
    Y c6 de hoy encima del c6 del diseñador (marca 2026092601) y encima de
    los de las rondas 2 y 3 (2026092701 y 2026092703): entra, sus 7 filas
    en true y las suites en verde. Y el camino de producción (arriba, 0b):
    c1–c4 del 26-sep con sus suites de entonces (80/80, 118/118, 110/110;
    109 + 1 en 16), encima c2, c3, c4 nuevos, c6 y el puente, y las cuatro
    suites de hoy: 82, 120, 111 (110 + 1) y 100, todas en verde. c6 pegado
    directamente sobre c2–c4 de producción, sobre c1 solo, o sobre un c4
    sin marca: para con MX000 y dice qué volver a pegar.
  - Sin rastro: la foto de la base (filas y md5 de cada tabla de `public`,
    `auth`, `storage`, `extensions` y `net`, secuencias, funciones con su
    cuerpo, permisos y ajustes, triggers, policies, vistas, columnas,
    restricciones, índices, comentarios, roles y sus ajustes, privilegios
    por defecto) igual antes y después de cada una de las cuatro suites,
    en 16 y en 17.6, en la base recargada y en la del camino de
    producción. Lo único que queda es el esquema `pruebas` con
    `c2_resultado` … `c6_resultado`.
  - Scripts del banco, en los dos: c0-banco-pruebas 18/18, c2-pegado (18
    ok), c3-pegado (14), c2-concurrencia (12), c3-concurrencia (34),
    c4-concurrencia (17), c6-concurrencia (24; importar y casar dos veces
    1,3 s, 29 subidas, la más lenta 0,38 s), c6-en-uso (las cuatro suites
    con octubre en uso y otra vez con noviembre: nada en rojo),
    c3-volumen con 3.000 recibos (reintentar 1,4 s / 1,8 s; controles
    1,9 s / 2,1 s), c4-volumen con 10.333 asientos (ninguna vista por
    encima de 0,72 s; el control del Panel 3,3 s en 16 y 4,0 s en 17.6;
    con cuatro teléfonos, la subida más lenta 5,4 s / 7,5 s mientras corre
    c3-pruebas —cerca del tope de 8 s en 17.6, con los dos clusters
    midiendo a la vez— y 3,4 s / 4,2 s mientras corre c4-pruebas) y
    c6-volumen (9.990 movimientos, 36 archivos: casar como mucho 2,4 s
    por mes y 3,1 s con los meses 13 y 14 juntos, la bandeja 0,5 s,
    conciliar 0,6 s, `fn_banco_control` 0,5 s, el
    re-pegado de c6 2,0 s / 2,7 s, `fn_banco_verificar` 3,2 s / 3,6 s,
    «Cuadrar» con dos meses sin casar 1,1 s; c6-pruebas con cuatro
    teléfonos 38,1 s / 42,4 s, la subida más lenta 2,5 s / 3,0 s). Todos en
    verde.
- **La prueba final de la ronda 4 de c6, grupo 1 (2-oct)**, con c6-banco
  marca 2026100201 (c2, c3 y c4 sin cambios), en 16.13 y en 17.6:
  carga completa y las cuatro suites: c2-pruebas 82/82, c3-pruebas 120/120,
  c4-pruebas 111/111 en 17.6 (110 + la 109 «omitida» en 16) y c6-pruebas
  117/117 (16 s y 17 s). Las 17 nuevas, contra el c6 de producción
  (2026092704), salen las 17 en rojo. El camino de producción (0b): c1–c6
  de d80c9de con el banco en uso (un mes de Chase importado, casado,
  clasificado, el pago a CED y la conciliación de 1010 confirmada) y el c6
  nuevo pegado dos veces encima: sin error, sus 7 filas en true, la foto
  de movimientos, propuestas, casados, conciliaciones, partidas, historial,
  archivos, asientos y saldos igual antes y después (y después de casar
  otra vez), y las cuatro suites, cada una sola, en verde. c6-en-uso (con
  octubre y con noviembre en uso) y c6-concurrencia (24) en verde en los
  dos; c6-volumen en 17.6 en verde (casar como mucho 2,8 s por mes,
  c6-pruebas sola 34,7 s con la 109 «omitida»: ese libro trae su apertura).
- **La prueba final de la ronda 4 de c6, grupo 2 (3-oct)**, con c6-banco
  marca 2026100201 (la misma del grupo 1; c2, c3 y c4 sin cambios), en
  16.13 y en 17.6: carga completa y las cuatro suites: c2-pruebas 82/82,
  c3-pruebas 120/120, c4-pruebas 111/111 en 17.6 (110 + la 109 «omitida»
  en 16) y c6-pruebas 128/128 (17 s y 18 s). Las 11 nuevas (118 a 128),
  contra el c6 del grupo 1, salen en rojo. El camino de producción (0b):
  c1–c6 de d80c9de con el banco en uso (un mes de Chase importado, casado,
  clasificado, el pago a CED y la conciliación de 1010 confirmada; y
  además la Gold con su QFX, un lote de Plaid con un posible duplicado ya
  dicho, una compra clasificada, otra que espera y un descriptor ajustado
  por Edgar) y el c6 nuevo pegado dos veces encima: sin error, sus 7
  filas en true, la foto igual antes y después del pegado; al casar otra
  vez cambia solo la propuesta del único pendiente (se rehace una vez:
  la firma de las propuestas cambió en la ronda 4; el mismo motivo,
  «sin_ticket»), y las cuatro suites, cada una sola, en verde, con la
  foto igual después. c6-en-uso (octubre y noviembre en uso) y
  c6-concurrencia (24; 32 subidas, la más lenta 0,15 s) en verde en los
  dos. c6-volumen en 17.6 en verde: la llamada media de la bandeja de
  0,05 a 0,07 s (como con el grupo 1; rehaciendo siempre la propuesta al
  clasificar eran 0,23 s), casar como mucho de 1,9 a 2,8 s según la
  corrida, fn_banco_verificar 3,0 s, c6-pruebas sola 38,4 s y con cuatro
  teléfonos 43,9 s (la subida más lenta, 2,3 s). En esa base, clasificar
  sin motivo un cargo con la propuesta al día tarda 33 ms; con la
  propuesta vieja (la rehace), 219 ms.
- **La prueba final de la ronda 4 de c6, grupo 4 (3-oct)**, con c2-libro
  y c4-estados marca 2026100201 (c3 sin cambios, 2026092601) y c6-banco
  2026100201, en 16.13 y en 17.6: de cero, las cuatro suites, cada una
  sola: c2-pruebas 83/83 (3,4 s y 3,8 s), c3-pruebas 120/120, c4-pruebas
  113/113 en 17.6 (112 + la 109 «omitida» en 16; 36,6 s y 40,7 s) y
  c6-pruebas 134/134 (19 s y 20 s); y otra vez después de pegar c1, c2,
  c3, c4 y c6 dos veces más encima, igual. Las nuevas, contra lo de
  antes, en rojo: la 113 de c4 y la 83 de c2 (con una función «del banco»
  de 4 MB sellada por c6, el control tardaba lo mismo que sin sellarla:
  la releía), la 112 de c4 (ningún «Sigue» con el tope) y la 134 de c6
  (fn_banco_control nombraba funciones de c4 con su paréntesis). El
  camino de producción
  (0b), en los dos: c1–c6 de d80c9de con el banco en uso; el c6 nuevo
  pegado solo sobre c2 y c4 de producción para con MX000 nombrando
  c2-libro.sql y c4-estados.sql, sin tocar nada (la foto igual); después
  c2 (sus 10 controles en true), c4 (9 filas: en false solo las dos de la
  apertura, que no está) y c6 dos veces (7 filas en true); las marcas,
  2026100201; la foto igual después del pegado, de casar otra vez (sin
  rehacer ninguna propuesta) y de las cuatro suites, cada una sola y en
  verde. El c6 nuevo pegado encima del de antes con un año de banco
  (2.313 pendientes): la firma de las propuestas, igual, y «Casar» no
  rehízo ninguna. Scripts del banco, en los dos: c0-banco-pruebas 18/18,
  c2-pegado (18 ok), c3-pegado (14), c2-concurrencia (12),
  c3-concurrencia (34), c4-concurrencia (17), c6-concurrencia (24;
  importar y casar dos veces 0,9 s, 32 y 33 subidas, la más lenta
  0,14 s),
  c6-en-uso (las cuatro suites con octubre en uso y otra vez c3- y
  c6-pruebas con noviembre: nada en rojo) y c3-volumen con 3.000 recibos;
  c4-volumen con 10.333 asientos (ver «ÍNDICES Y TIEMPOS» en
  c4-estados.sql: nada en rojo, el control del Panel en una llamada
  1,6 s y 1,9 s, y como en producción —se informa— en siete a nueve
  llamadas), c6-volumen con 9.990 movimientos (c6-pruebas sola 32,4 s y
  38,1 s, bajo su tope de 40 s; con cuatro teléfonos 37,1 s y 43,2 s, la
  subida más lenta 2,1 s y 2,5 s) y, con el año de Edgar (200 papeles por
  mes y 2.473 movimientos, en 17.6), c4-volumen y c6-volumen exigiendo lo
  de producción: cada pantalla de cifras en llamadas de 0,6 s o menos
  (el Panel en cuatro, 'hoy' y los estados en dos). Todos en verde.
- **La prueba final de la ronda 4 de c6, entera (3-oct)**, después de los
  cuatro grupos de correctores, con los archivos del commit 9669f18 (c2 y
  c4 marca 2026100201, c3 2026092601, c6 2026100201), en 16.13 y en 17.6:
  - De cero (la carga completa de §0b): c2-pruebas 83/83 (3,8 s en 17.6 y
    3,3 s en 16), c3-pruebas 120/120 (4,0 s y 3,7 s), c4-pruebas 113/113
    en 17.6 (36,5 s; en 16, 112 y la 109 «omitida», 33,2 s) y c6-pruebas
    134/134 (21,6 s y 17,3 s). Con el reloj del servidor al 20-oct (un
    cluster 17.6 bajo libfaketime, `FAKETIME=+17d`): 83, 120, 113 (la 45
    corre) y 134, en verde.
  - Los 37 hallazgos de la ronda, cada repro tal cual contra los archivos
    de hoy (en 16 y en 17.6 salen iguales, salvo los ids): en 36 el defecto
    ya no sale y su prueba nueva está en verde. El del primer QFX subido a
    la cuenta equivocada del grupo del importador se rechazó por ser el
    mismo que el del grupo 1 (la 111): su camino de vuelta
    (`fn_banco_archivo_retirar` y otra vez a la suya) se probó de punta a
    punta. Las partes rechazadas a propósito siguen como dicen sus
    secciones (el mensaje de c2 sobre el ajuste a la apertura abierta,
    ningún «puente» anotado solo, el aviso de 0,2 s por vista). El Panel
    con un año real, medido como en producción: de 3 a 4 llamadas, la más
    lenta de 0,47 a 0,52 s; una sola llamada sin el tope por reloj tarda
    todavía de 0,84 a 0,90 s en el banco (unos 9 s allí): el tope por reloj
    es lo que lo hace caber, y conta.js tiene que volver a pedir lo que
    sale «Sigue».
  - Encontró dos cosas nuevas, las dos de la bandeja del banco, que no
    tocan nada de lo ya guardado (quedaron para c6 y las arregló la 4b:
    §0, «La ronda 4b de c6»): (a) un depósito de
    la cuenta personal de Edgar del mismo monto que una factura abierta:
    sus botones «préstamo del accionista · 2900» y «Aportación · 3100»
    (grupo 1) no piden motivo, y después el cuadre «depósitos nunca a
    ingreso» (grupo 2) sale en rojo diciendo que lo explica la factura;
    con el motivo escrito, en verde. (b) El primer pase de Chase a la
    reserva antes de subir el primer estado de cuenta de la reserva: su
    número no es todavía de la empresa, sale como dinero a la cuenta
    personal de Edgar y su primer botón es «distribución · 3200», sin
    motivo; pulsado, ningún control lo ve, y el abono de la reserva queda
    después «transferencia de un lado». Con el número de la reserva dado
    de alta antes (un lote vacío con `confirmo_cuenta`), el pase sale
    «A 1030» y casa solo con su otro lado; ese alta no pone nada en rojo.
  - Idempotencia: c1, c2, c3, c4 y c6 pegados dos veces más sobre la misma
    base y las cuatro suites otra vez, cada una sola (17.6: 3,7 s, 4,3 s,
    37,2 s y 19,7 s; 16: 3,5 s, 3,9 s, 34,0 s y 17,3 s), en verde. La foto
    antes y después de los dos pegados solo cambia el comentario de
    `fn_libro_huellas()`, `fn_estados_huellas()` y `fn_banco_huellas()` y
    el cuerpo de `fn_estados_huellas()` (ver §0b).
  - El camino de producción (§0b), en los dos: c1–c6 de d80c9de (marcas
    2026092701, 2026092601, 2026092601 y 2026092704) con el banco en uso:
    la póliza de QuickBooks, la nómina de octubre con su journal, un ticket
    de CED, las dos Amex, el Chase de octubre con seis movimientos y la
    Gold de octubre, la bandeja resuelta, un des-casado con la comisión de
    R7, las conciliaciones de 1010 y de la Gold confirmadas y un pendiente
    de noviembre. El c6 nuevo pegado antes que c2 y c4 para con MX000
    nombrando c2-libro.sql y c4-estados.sql, y la foto y el catálogo
    quedan iguales. Después, como Edgar: c2 (sus 10 controles en true),
    c4 (sus 9 filas; en false solo las dos de la apertura, que no está) y
    c6 (sus 7 filas en true), de 0,2 a 0,6 s cada uno, y c6 otra vez; las
    marcas, 2026100201, 2026092601, 2026100201 y 2026100201. La foto de lo
    guardado, igual después del pegado; al casar otra vez solo cambia la
    propuesta del pendiente (se rehace una vez); las cuatro suites, cada
    una sola y en verde (17.6: 3,9 s, 4,7 s, 38,3 s y 20,4 s; 16: 3,3 s,
    4,0 s, 33,7 s y 18,2 s), con la foto igual después de cada una.
  - Sin rastro: la foto de la base (arriba) igual antes y después de cada
    suite, en la base recargada y en la del camino de producción; lo único
    que queda es el esquema `pruebas`. Las 21 funciones del banco que
    llama la app, solo para el dueño (el equipo lee 0 filas; anon no
    entra); las tablas con su RLS y solo su policy de lectura; las vistas,
    security_invoker.
  - Scripts del banco, en 16 y en 17.6, todos en verde: c0-banco-pruebas
    18/18, c2-pegado (18 ok), c3-pegado (14), c2-concurrencia (12),
    c3-concurrencia (34), c4-concurrencia (17), c6-concurrencia (24;
    importar y casar dos veces 1,0 s; 33 y 34 subidas, la más lenta 0,2 s),
    c6-en-uso (las cuatro suites con octubre en uso, y c3- y c6-pruebas
    otra vez con noviembre: 113 + 7 y 131 + 3 «omitidas», nada en rojo),
    c3-volumen con 3.000 recibos (reintentar 1,3 s y 1,1 s; controles
    1,5 s y 1,4 s), c4-volumen con 10.333 asientos (las vistas, 0,54 s y
    0,46 s como mucho; el Panel en una llamada, 1,8 s y 1,7 s; como en
    producción —se informa: es tres veces lo de Edgar— el Panel no terminó
    en 9 llamadas en 17.6 y tardó 7 en 16, y 'hoy' y los estados llegan a
    llamadas de 0,85 s y 0,92 s; con cuatro teléfonos, la subida más lenta
    2,3 s y 2,0 s mientras corre c4-pruebas y 4,9 s y 4,3 s mientras corre
    c3-pruebas) y c6-volumen con 9.990 movimientos (casar como mucho 2,1 s
    y 2,0 s por mes, la bandeja 0,38 s, `fn_banco_verificar` 3,0 s y
    2,7 s, c6-pruebas sola 38,5 s y 32,1 s —bajo su tope de 40 s— y con
    cuatro teléfonos 43,0 s y 38,1 s, la subida más lenta 2,5 s y 2,1 s;
    los meses 13 y 14 sin casar, «Cuadrar» 0,85 s y casar 2,9 s como
    mucho). Con el año de Edgar en 17.6 (200 papeles por mes y 2.473
    movimientos), lo de producción exigido: c4-volumen (3.167 asientos; el
    Panel en 4 llamadas, la más lenta 0,56 s; 'hoy' en 3 y los estados y el
    año en 2, 0,58 s como mucho) y c6-volumen (casar 0,73 s por mes como
    mucho, la bandeja 0,16 s, el Panel con el banco en uso en 4 llamadas
    de 0,53 s como mucho, c6-pruebas sola 25,7 s y con cuatro teléfonos
    31,1 s).
  - Lo ajeno (R1), en 17.6 con la base recién pegada: el Panel, 431-451 ms
    sin c6 y 445-489 ms con c6; 'hoy', 190-196 ms y 200-212 ms;
    `fn_verificar_cadena`, 70 ms y 85-95 ms; c4-pruebas con cuatro
    teléfonos a 800 ms: ninguna subida cortada (antes de la ronda, 11).
- **La prueba de la ronda 4b de c6 (3-oct)**, con c6-banco marca
  2026100301 (c2 y c4, los de la ronda 4, 2026100201; c3 sin cambios,
  2026092601), en 16.13 y en 17.6:
  - De cero, las cuatro suites: c2-pruebas 83/83, c3-pruebas 120/120,
    c4-pruebas 113/113 en 17.6 (112 + la 109 «omitida» en 16) y
    c6-pruebas 142/142. Contra el c6 de la ronda 4 salen en rojo las 8
    nuevas (135 a 142) y la 16, la 113 y la 119 (lo que esperan cambió a
    propósito). Idempotencia: c1–c6 pegados dos veces más y las cuatro
    suites otra vez, cada una sola (17.6: 3,9 s, 4,2 s, 37,6 s y 19,1 s;
    16: 3,3 s, 3,9 s, 35,2 s y 17,4 s), en verde; la foto antes y después
    de los pegados cambia solo lo de siempre (el comentario de las tres
    huellas y el cuerpo de `fn_estados_huellas()`) y ninguna suite la
    cambia.
  - Los 35 repros de la prueba final de la ronda 4 (h01–h17, e01–e12,
    p01–p06) y sus extras (x01–x16, y las variantes de la 4b), en los dos:
    ningún defecto vuelve. Contra la prueba final cambia solo lo que la 4b
    cambia a propósito: la H13 y la x13b (los botones 2900 y 3100 del
    depósito desde ····7781 pulsados tal cual, MX008; con su motivo
    entran y el control sigue en verde), la x07, la x12 y la x14
    («cuenta_desconocida» en vez de «transferencia_personal»; en la x14,
    al llegar el estado de cuenta de la reserva, los dos lados casan solos
    como transferencia), la H08 (el anticipo sin notas, MX008: «lo
    explican las facturas #2008 y #2009 cobradas con tarjeta…»), la H09
    (la «falta» de octubre dice que falta la conciliación de apertura) y
    la H16 (los botones del Zelle de Edgar dicen «(con su motivo)»). Los
    de 16 y 17.6, iguales, salvo el orden de las partidas en la «falta» de
    la apertura de la H09, que no es fijo (§0, «Lo que se vio y no se
    tocó»).
  - c6-en-uso (octubre y noviembre en uso; 17.6: 4,3 s, 5,4 s, 39,2 s y
    18,9 s; 16: 3,5 s, 4,2 s, 36,9 s y 17,5 s; noviembre, 113 + 7 y
    139 + 3 «omitidas») y c6-concurrencia (24; 32 subidas, la más lenta
    0,17 s y 0,18 s), en verde en los dos.
  - c6-volumen (666 por mes, 9.990 movimientos), en verde en los dos:
    casar como mucho 2,15 s y 2,0 s por mes, la bandeja 0,36 s y 0,37 s,
    `fn_banco_verificar` 3,1 s y 2,9 s, c6-pruebas sola 35,5 s y 32,3 s y
    con cuatro teléfonos 40,3 s y 35,7 s (la subida más lenta, 2,4 s y
    2,0 s). Antes de lo del tiempo de la 4b (§0, «La ronda 4b»), en 17.6,
    sola: 41,7 s y 42,0 s, por encima de su tope (la de la ronda 4, ese
    día y sobre la misma base, de 41,3 a 41,5 s). El año de Edgar en 17.6
    (200 por mes y 2.500 movimientos): casar 0,82 s por mes como mucho, la
    bandeja 0,15 s, el Panel con el banco en uso en 4 llamadas de 0,48 s
    como mucho (a hoy, 2 de 0,49 s; los estados, 2 de 0,53 s), c6-pruebas
    sola 27,2 s y con cuatro teléfonos 33,4 s.
  - El camino de producción (§0b), en los dos: c1–c6 de d80c9de (marcas
    2026092701, 2026092601, 2026092601 y 2026092704) con el banco en uso
    (la póliza, la nómina de octubre con su journal, un ticket de CED, las
    dos Amex, el Chase de octubre y la Gold, la bandeja resuelta, un
    des-casado con la comisión de R7, las conciliaciones de 1010 y de la
    Gold confirmadas y un pendiente de noviembre). El c6 nuevo pegado
    antes que c2 y c4 para con MX000 y la foto y el catálogo quedan
    iguales; después, como Edgar, c2 (sus 10 controles en true), c4 (sus 9
    filas; en false solo las dos de la apertura) y c6 (sus 7 filas en
    true, «14 tablas»), de 0,2 a 0,6 s cada uno, y c6 otra vez (7 en
    true); las marcas, 2026100201, 2026092601, 2026100201 y 2026100301. La
    foto de lo guardado, igual después del pegado; al casar otra vez solo
    cambia la propuesta del pendiente (se rehace una vez: su firma cambió;
    el mismo motivo, «sin_ticket»); las cuatro suites, cada una sola y en
    verde (17.6: 4,2 s, 4,5 s, 38,8 s y 19,5 s; 16: 3,7 s, 4,1 s, 36,4 s y
    17,8 s), con la foto igual después de cada una. El control, con ese
    banco y sin la apertura, en rojo solo por «prepagados» (lo esperado,
    como en la ronda 4).
- **La prueba final de la ronda 4b de c6, entera (3-oct)**, de cero, con
  los archivos de la entrega (c6-banco.sql y c6-pruebas.sql de la 4b,
  marca 2026100301; c2 y c4 2026100201; c3 2026092601; sin commit encima
  de 9d0c387), en 16.13 y en 17.6:
  - De cero (la carga completa de §0b): c2-pruebas 83/83 (4,2 s en 17.6 y
    3,6 s en 16), c3-pruebas 120/120 (4,6 s y 4,2 s), c4-pruebas 113/113
    en 17.6 (38,6 s; en 16, 112 y la 109 «omitida», 35,1 s) y c6-pruebas
    142/142 (18,8 s y 17,3 s). Los resúmenes del pegado, como dice §0
    (c6: 7 filas en true, «14 tablas»).
  - Los repros de la ronda 4 (h01–h17, e01–e12, p01–p06; la R01, ninguna
    función de c6 nombra una de c4 con su paréntesis), sus extras
    (x01–x16) y lo que encontró su prueba final ((1) el depósito desde la
    personal del monto de una factura, x13b y x13c; (2) el primer pase a la
    reserva antes de su estado de cuenta, x14, x15 y x16; (3) la «falta» de
    octubre sin la conciliación de apertura; (4) el anticipo de la H08):
    ninguno reproduce, en 16 y en 17.6 (salidas iguales salvo los ids). La
    del primer QFX subido a la cuenta equivocada del grupo del importador
    sigue rechazada (es la H11). Lo que la 4b vio y no tocó sigue así:
    «TO CHK ...7781» se lee como el cheque 7781 (con la apertura posteada
    sin conciliar, un pase de los primeros 30 días pide motivo en todos sus
    botones), y la «falta» de la conciliación de apertura nombra sus
    partidas en un orden que no es fijo (la H09 salió en otro orden).
  - **El ataque al principio** (en `scratchpad/ronda4/final-4b/atq`: un
    arnés pulsa cada botón sin «pide_motivo» tal cual, en una subtransacción
    que se deshace, y mira si falla, si deja una línea al patrimonio sin
    motivo ni cuenta personal, y si pone un cuadre en rojo). **Aguanta**:
    ningún botón pulsado tal cual pone el control en rojo; la cuenta
    personal dada de alta (también por Plaid, con los montos al revés) da
    sus botones al patrimonio sin motivo y el control en verde aunque haya
    una factura del mismo monto; un número que no se conoce (la reserva sin
    alta, una tarjeta nueva, la línea de crédito, una cuenta de otro banco)
    sale «cuenta_desconocida» y sus botones al patrimonio piden motivo; los
    intereses y la devolución con la débito del monto de una factura piden
    motivo; el cajero y el Zelle de Edgar, también; dar de baja la cuenta
    personal frena en vivo (MX008) los botones viejos hasta el siguiente
    «Casar», que los rehace; y en sus guardas: dar de alta como personal
    un número de la empresa (MX004), sin nombre o sin motivo de baja, subir
    el estado de cuenta de la personal (OFX, Plaid, lote confirmado: MX004),
    la nómina con 3200 sin motivo, un préstamo en 1130, 2900 o 3100 y un
    descriptor al patrimonio, la tabla por fuera de su función (MX003), su
    policy (solo lectura del dueño; el equipo lee 0, anon no entra) y
    `fn_banco_cuenta_personal` sin grant a la app. **Encontró** (iguales en
    16 y en 17.6; lo de R3 de la (a), la (c) y la (d) pasaban ya con la
    ronda 4 —el c6 de 23cb777, con los mismos pasos—; la (b), la (e), la
    (f) y la (g) son de lo que trae la 4b —la cuenta personal dada de alta,
    el texto de «cuenta_desconocida», su cabecera, «otro_lado_clasificado»—;
    la 4b no cubre ninguna):
    (a) **importante**: R3 junta solo un lado que nombra un número que no
    se conoce con el movimiento de otra cuenta propia cuyo número sí se
    conoce y es otro —«TO CHK ...7781» con el depósito de la reserva
    ····1097 (y al llegar el pase de verdad, «A 1030» sin motivo deja la
    reserva con 2,000.00 en tránsito para siempre), «CARD ENDING IN 5555»
    con el pago recibido de la Gold ····2013, «FROM CHK ...7781» en la
    reserva con el pase de Chase—; si no los junta, el botón «Es la
    transferencia con …» no pide motivo, ni `fn_banco_casar_con`
    `{"movimiento"}`; (b) **importante**: aun con la cuenta (o la tarjeta)
    personal dada de alta, «Desde 1010» —sin motivo— en el depósito de la
    reserva o en el pago recibido de la Gold casa solo, en la misma llamada
    («R3 la otra mitad de la transferencia»), el pase de Chase a la cuenta o
    tarjeta personal, que «Es la transferencia con 1010 …» pedía con
    motivo; y al revés (la reserva antes que Chase: «Desde 1010» es su
    único botón), al llegar Chase su pase a la personal casa solo al
    «Casar» con el asiento de «Desde 1010» (la consulta del paso 1 de
    «Después de c6» lo enseña); (c) **importante**: con el estado de
    cuenta de la reserva antes que el de Chase, su depósito «FROM CHK
    ...4392» (Chase, conocido) sale «deposito_parcial» con «Parte de la
    factura #…» primero y sin motivo, y «Desde 1010» al final; pulsado el
    primero, la factura queda
    cobrada con dinero de Chase y el pase de Chase después, «A 1030», sin
    motivo; (d) menor: un pase nombrado por su nombre («TO EDGAR M
    PERSONAL») ofrece «A 2100-2009» y «A 2100-2013» sin «pide_motivo», y
    pulsados fallan (MX008); (e) menor: la línea de crédito no se puede dar
    de alta (el lote vacío a 2510, MX004), aunque el texto de
    «cuenta_desconocida» lo proponga; (f) menor: la cabecera de c6 dice
    que en «cuenta_desconocida» van «primero las cuentas propias», y en un
    depósito van al final, detrás del patrimonio y de las facturas (las
    cuentas propias y el patrimonio, con su motivo); y (g) menor: con el
    depósito de la reserva («FROM EDGAR M MARTINEZ») ya clasificado a 3100
    con su motivo, el pase de Chase a la cuenta personal dada de alta sale
    «otro_lado_clasificado» («Des-casar el depósito … es el otro lado de
    esta transferencia» y «A 1030», los dos con motivo) y no ofrece su
    distribución (3200); a mano, `fn_banco_clasificar` a 3200 entra sin
    motivo y el control sigue en verde. Y una observación: dada
    de baja la cuenta personal, la bandeja enseña sus botones viejos sin
    motivo hasta el siguiente «Casar»; pulsados, MX008 (el principio se mira
    en vivo). Ninguno toca lo guardado ni pone el control en rojo;
    quedaron para c6 y los arregla la 4c (§0, «La ronda 4c de c6»; los
    remedios de mientras ya no están en «Después de c6»).
  - Idempotencia: c1, c2, c3, c4 y c6 pegados dos veces más sobre la misma
    base (0,1 a 0,6 s cada uno) y las cuatro suites otra vez, cada una sola
    (17.6: 3,9 s, 4,6 s, 37,8 s y 19,6 s; 16: 3,4 s, 3,8 s, 34,7 s y
    17,3 s), en verde; la foto cambia solo lo de siempre (el comentario de
    las tres huellas y el cuerpo de `fn_estados_huellas()`).
  - El camino de producción (§0b), en los dos: c1–c6 de d80c9de con el
    banco en uso (lo de la ronda 4, más dos pases de noviembre con la
    cuenta personal sin dar de alta y uno a la reserva sin su número: la
    versión de producción los propone «A 1030», «A 2100-…» y «Desde 1030»
    sin motivo). El c6 nuevo antes que c2 y c4 para con MX000 sin tocar
    nada; después c2 (10 en true), c4 (9; en false solo las dos de la
    apertura) y c6 (7 en true, «14 tablas»), de 0,2 a 0,6 s, y c6 otra vez;
    las marcas, 2026100201, 2026092601, 2026100201 y 2026100301; la foto de
    lo guardado, igual después del pegado; el primer «Casar» solo cambia la
    propuesta de lo pendiente (los tres pases, ahora «cuenta_desconocida»
    con todo con motivo); las cuatro suites, cada una sola y en verde (17.6:
    4,1 s, 4,3 s, 38,5 s y 18,1 s; 16: 3,6 s, 3,9 s, 35,5 s y 17,9 s), con la
    foto igual después de cada una. Después, lo de «Después de c6»: la
    cuenta personal dada de alta (sus pases, «transferencia_personal») y el
    número de la reserva con su lote vacío («A 1030» sin motivo). El
    control, sin la apertura, en rojo solo por «prepagados».
  - Sin rastro: la foto de la base igual antes y después de cada suite, en
    la base de cero y en la del camino de producción.
  - Scripts, en 16 y en 17.6, en verde: c2-pegado (18 ok),
    c4-concurrencia (17), c6-concurrencia (24; importar y casar dos veces
    1,1 s, la subida más lenta 0,19 s en 17.6 y 0,17 s en 16) y c6-en-uso
    (21; octubre: 4,0 s, 4,7 s, 38,6 s y 18,7 s en 17.6; noviembre, 113 + 7
    y 139 + 3 «omitidas»). En 17.6, c3-volumen con 3.000 recibos (reintentar 1,5 s,
    controles 1,8 s) y c4-volumen con 10.333 asientos (las vistas, 0,51 s
    como mucho; el Panel en una llamada 2,1 s; como en producción —se
    informa: tres veces lo de Edgar— el Panel no terminó en 9 llamadas, y
    'hoy', los estados y el año llegan a llamadas de 0,88 s, 0,97 s y
    1,06 s; c4-pruebas 83,8 s con 2026 abierto y 90,0 s cerrado, c3-pruebas
    98,2 s, la subida más lenta 3,5 s y 5,0 s; medido con el ataque
    corriendo a ratos). c6-volumen con la plantilla del libro (9.990
    movimientos), 17.6 y 16: casar 1,95 s por mes como mucho, la bandeja
    0,37 s y 0,36 s, conciliar 0,38 s, el control 0,52 s y 0,46 s,
    `fn_banco_verificar` 3,1 s y 2,9 s, volver a pegar c6 2,0 s y 1,6 s,
    **c6-pruebas sola 36,0 s y 30,5 s (bajo su tope de 40 s)** y con cuatro
    teléfonos 40,7 s y 34,5 s (la subida más lenta 2,6 s y 2,0 s); los
    meses 13 y 14 sin casar, «Cuadrar» 1,0 s y 0,9 s y casar 2,9 s y 2,7 s.
    El año de Edgar en 17.6 (200 papeles por mes, 3.167 asientos y 2.473
    movimientos), lo de producción exigido: el Panel en 4 llamadas (la más
    lenta 0,46 s), 'hoy', los estados y el año en 2 (0,50 s como mucho);
    con el banco en uso, el Panel en 4 llamadas de 0,49 s como mucho; casar
    0,79 s por mes como mucho, la bandeja 0,13 s, el control 0,30 s,
    c6-pruebas sola 25,1 s y con cuatro teléfonos 29,7 s. Lo ajeno (R01),
    en 17.6 con la base recién pegada, sin c6 y con c6: el Panel, de 400 a
    494 ms y de 432 a 504 ms; 'hoy', de 190 a 196 ms y de 217 a 221 ms;
    `fn_verificar_cadena`, de 69 a 76 ms y de 88 a 97 ms.
- **La ronda 4c de c6 (3-oct)**, con c6-banco marca 2026100302 (c2 y c4,
  2026100201; c3, 2026092601; sin commit, encima de 594054b), en 16.13 y
  en 17.6:
  - De cero (la carga completa de §0b), con los archivos de la entrega:
    c2-pruebas 83/83, c3-pruebas 120/120 (4,4 s en 17.6 y 4,1 s en 16),
    c4-pruebas 113/113 en 17.6 (37,3 s; en 16, 112 y la 109 «omitida»,
    38,6 s) y c6-pruebas 153/153 (19,9 s en 17.6 y 19,4 s en 16). Los resúmenes del pegado, como dice §0 (c6: 7 filas en
    true, «14 tablas»). Contra el c6 de la 4b (594054b) salen en rojo las
    11 nuevas (143 a 153) y las 142 de antes siguen en verde.
  - **El arnés de la prueba final de la 4b, como puerta**
    (`scratchpad/ronda4/final-4b/atq`, con sus plantillas rehechas con la
    carga de hoy, y siete escenarios nuevos, K1 a K7, uno por camino
    tocado: «Desde 1010» con su motivo y la personal dada de alta; la
    línea de crédito 2510 dada de alta y su «Casar»; un préstamo 2520 por
    su número; la tarjeta personal; R2 con un cobro anotado y el depósito
    de una cuenta propia; R3 con «DEPOSIT» y con «TO SAVINGS» / «FROM
    CHECKING»; el cheque que no es cheque y el aviso de la apertura): en
    los 28 escenarios, ningún botón ofrecido sin «pide_motivo», pulsado
    tal cual, falla, pone un cuadre en rojo o lleva dinero al patrimonio
    sin motivo (al patrimonio, solo con la cuenta personal dada de alta:
    9 botones en A, 6 en I y 3 en K1); R3 solo junta lo que los dos lados
    confirman (el pase a ····1097 con el depósito que nombra ····4392,
    «DEPOSIT» con el pase que lo nombra, «TO SAVINGS» con «FROM
    CHECKING»). Lo que encontró la prueba final de la 4b ya no se
    reproduce: C, C3 y C4 (R3 no los junta: pendientes, y juntarlos a mano
    pide motivo); C2 (MX008 sin motivo, con él entra); C2t, C2u y C3s
    («Desde 1010» pide motivo, y con él, el pase a la personal no casa
    solo: la bandeja propone juntarlos con su motivo o des-casar); H y H2
    (el depósito «FROM CHK ...4392» es su transferencia: «Desde 1010»
    primero, la factura con motivo; cobrarlo tal cual, MX008; al llegar
    Chase, R3 casa los dos); F («otro_lado_nombrado», sin botones que
    fallen); E (la línea de crédito se da de alta por su número:
    «deuda_propia»); C2v («transferencia_personal», con su 3200 tal cual);
    G (la baja rehace las propuestas). Salidas iguales en 16 y en 17.6.
  - Los repros de la ronda 4 (h01–h17, e01–e12, p01–p06), sus extras
    (x01–x16) y lo que encontró la prueba final de la 4b ((1) x13b y x13c
    —que pulsan «el botón 1» por su lugar, y el primero es ahora «Desde
    1030» con su motivo: x13d los busca por su cuenta: el 2900 tal cual,
    MX008, y con su motivo entra y el control sigue en verde—, (2) x14 a
    x16, (3) la «falta» de octubre, (4) el anticipo de la H08): ninguno
    reproduce, en 16 y en 17.6. Contra la 4b cambia solo lo buscado: «Lo
    que falta: …», el orden de un depósito de un número que no se conoce
    («Desde 1030» primero), un pase que no es el pago de una tarjeta ya no
    ofrece «A 2100-…», y la firma de las propuestas.
  - Idempotencia: c1–c6 pegados dos veces más sobre la base de cero (0,1 a
    0,6 s cada uno) y las cuatro suites otra vez, cada una sola (17.6: 4,0
    s, 4,1 s, 39,1 s y 20,9 s; 16: 3,4 s, 4,0 s, 34,4 s y 17,7 s), en
    verde; la foto cambia solo lo de siempre (el comentario de las tres
    huellas y el cuerpo de `fn_estados_huellas()`) y ninguna suite la
    cambia.
  - **El camino de producción desde d80c9de** (§0b), en los dos: c1–c6 de
    d80c9de con el banco en uso (lo de la 4b). El c6 nuevo antes que c2 y
    c4 para con MX000 sin tocar nada (foto y catálogo iguales); después c2
    (0,2 a 0,3 s), c4 (0,5 a 0,6 s) y c6 (0,5 a 0,6 s; sus 7 filas en
    true, «14 tablas»), y c6 otra vez; las marcas, 2026100201, 2026092601,
    2026100201 y 2026100302; la foto de lo guardado, igual; el primer
    «Casar» rehace solo las propuestas de lo pendiente; las cuatro suites,
    cada una sola y en verde (17.6: 4,0 s, 5,6 s, 40,4 s y 21,8 s; 16: 3,6
    s, 4,0 s, 35,2 s y 18,7 s), con la foto igual después de cada una.
    Después, lo de «Después de c6»: la cuenta personal («Rehecha la
    propuesta de 2 movimiento(s) pendiente(s) que la nombran»: sus dos
    pases, «transferencia_personal») y el número de la reserva («A 1030»
    sin motivo). La consulta de «Lo ya casado por la 4b», sin filas. El
    control, sin la apertura, en rojo solo por «prepagados» (como en la 4b).
  - **Encima de la 4b (594054b), con el banco en uso** (en los dos): lo de
    arriba más la cuenta personal ····7781 y el número de la reserva
    ····1097 dados de alta como decía su README, la reserva de noviembre
    (el pase de Chase por su número, que R3 casa; dos depósitos «FROM
    EDGAR M MARTINEZ»), «Desde 1010» pulsado en uno —y, al llegar Chase,
    su pase a la personal casado solo, «R3 la otra mitad»— y el pago a una
    tarjeta ····5555 que R3 casó con el pago recibido de la Gold; las
    conciliaciones de octubre de 1010 y de la Gold, confirmadas. Solo c6
    (0,5 s; sus 7 filas en true); la foto de lo guardado, igual; el primer
    «Casar» rehace las 4 propuestas pendientes (el otro depósito «FROM EDGAR
    M MARTINEZ», «otro_lado_nombrado», todo con su motivo); la consulta de
    «Lo ya casado por la 4b» da 3 filas (el pase a la personal y las dos
    mitades del pago a ····5555; el pase por su número, no); las cuatro
    suites en verde (17.6: 3,9 s, 4,3 s, 38,5 s y 21,3 s; 16: 3,5 s, 4,1 s,
    34,8 s y 20,8 s) con la foto igual; c6 otra vez, igual. Y el remedio
    del README: des-casar las filas una a una (dos llamadas: la otra mitad
    del pago se suelta con ella), el botón «Des-casar el depósito …: no es
    el otro lado de este» que la bandeja da al pase, su 3100 con motivo y
    el 3200 del pase tal cual: la consulta, sin filas, y el control como
    antes. **Lo encontró esta prueba** (y se arregló en c6-pruebas): con
    la personal ····7781 y la reserva ····1097 dadas de alta, 38 pruebas
    salían en rojo (MX004: son números de las pruebas); `c6_montar` los
    aparta ahora dentro de cada prueba. Y que la firma no llevaba la marca
    de la versión (la 153).
  - Sin rastro: la foto de la base igual antes y después de cada suite, en
    la base de cero y en las de los dos caminos de actualización.
  - Scripts, en 16 y en 17.6, en verde: c6-en-uso (21 ok; octubre: 4,2 s,
    4,6 s, 42,7 s y 20,7 s en 17.6 y 3,4 s, 5,1 s, 34,4 s y 18,5 s en 16;
    noviembre, 113 + 7 y 150 + 3 «omitidas»), c6-concurrencia (24 ok;
    importar y casar dos veces 1,0 s y 1,2 s, la subida más lenta 0,17 s y
    0,22 s) y c6-volumen con la plantilla del libro (9.990 movimientos):
    casar 2,2 s y 2,5 s por mes como mucho, la bandeja 0,41 s, conciliar
    0,43 s y 0,34 s, `fn_banco_verificar` 3,1 s y 2,9 s, volver a pegar
    c6 1,9 s y 1,6 s, **c6-pruebas sola 37,5 s en 17.6 y 34,5 s en 16
    (bajo su tope de 40 s)** y con cuatro teléfonos 44,5 s y 39,7 s (la
    subida más lenta 2,4 s y 2,1 s). Ese día la de la 4b, sobre la misma
    base del año en 17.6, tardaba de 36,4 a 38,1 s: lo que añade la 4c son
    sus 11 pruebas (2,1 s, medidas una a una); por llamada, «Casar», el
    contexto y la firma tardan lo mismo que en la 4b. El banco de pruebas
    varía de una corrida a otra: en copias de esa base hechas aparte
    (frías, o calientes después de otra corrida), la de la 4c dio de 38,7
    a 41,2 s en 17.6, y la de la 4b de 36,4 a 38,1 s; la medida de
    `c6-volumen.sh` es la de la base caliente y asentada (37,5 s; la
    primera vez, con la 144 de antes, 38,0 s).
- **La prueba final de la ronda 4c de c6, entera (3-oct)**, de cero, con
  los archivos de la entrega (c6-banco.sql, marca 2026100302, y
  c6-pruebas.sql de la 4c; c2 y c4 2026100201; c3 2026092601; sin commit,
  encima de 74ad44f), en 16.13 y en 17.6:
  - De cero (la carga completa de §0b): c2-pruebas 83/83 (4,3 s en 17.6 y
    3,5 s en 16), c3-pruebas 120/120 (4,5 s y 3,9 s), c4-pruebas 113/113
    en 17.6 (38,7 s; en 16, 112 y la 109 «omitida», 34,2 s) y c6-pruebas
    153/153 (20,3 s y 18,3 s). Los resúmenes del pegado, como dice §0 (c6:
    7 filas en true, «14 tablas»).
  - Los repros de la ronda 4 (h01–h17, e01–e12, p01–p06), sus extras
    (x01–x16; x13b y x13c pulsan «el botón 1» por su lugar, y x13d los
    busca por su cuenta), lo que encontró la prueba final de la 4b (de la
    (1) a la (4)) y el arnés de la 4b, con sus 21 escenarios y los K1 a K7
    del corrector: ninguno reproduce, en 16 y en 17.6. Salidas iguales a
    las del corrector salvo la hora del aviso «Este archivo ya entró el
    …», el orden de las partidas de la falta de la apertura (la H09: sin
    orden fijo, ya dicho) y una huella. En el arnés, ningún botón ofrecido
    sin «pide_motivo», pulsado tal cual, falla, pone un cuadre en rojo o
    lleva dinero al patrimonio sin motivo (al patrimonio, solo con la
    cuenta personal dada de alta: 9 botones en A, 6 en I y 3 en K1). La
    del primer QFX en la cuenta equivocada del grupo sigue rechazada (es la
    H11), y lo que rechazó el corrector sigue igual: en el pago recibido de
    la Gold, «Desde 1030» sin motivo y el primero con la reserva sin abrir
    (pulsado, 1030, sin estado de cuenta, queda en negativo y nada lo dice
    hasta que la reserva traiga el suyo), y en un depósito que nombra a una
    persona sin número, sus facturas sin motivo.
  - **El ataque a EL CRITERIO** (en `scratchpad/ronda4/final-4c/atq`, de
    L01 a L17 y L02b: el arnés de la 4b y un auditor que mira EL CRITERIO
    en cada transferencia casada que queda guardada y busca dinero del
    banco al patrimonio sin motivo ni cuenta personal). **Aguanta**: R3 no
    junta nada que se contradiga —montos redondos repetidos el mismo día a
    la reserva y a tu cuenta personal, el orden al revés, el otro lado
    bueno y uno que lo contradice llegando juntos (empate: se propone)—, y
    el «DEPOSIT» a secas, solo con el pase que lo nombra; juntar a mano lo
    que se contradice pide motivo, y des-casado, «Casar» no lo vuelve a
    juntar; tu cuenta personal dada de alta, de baja y de alta otra vez
    rehace sus botones en cada paso, con el control en verde; la tarjeta
    personal del mismo emisor que las de la empresa, nombrada «CARD ENDING
    …», es personal; la línea de crédito y un préstamo por su número
    («deuda_propia»; un número repetido, MX004 en los tres sentidos); un
    depósito desde una cuenta propia por su número con facturas abiertas o
    cobros que lo suman: «Desde …» primero, lo demás con motivo, y R2 no lo
    junta con los cobros. **Encontró** (iguales en 16 y en 17.6; ninguno
    pone el control en rojo):
    (1) **importante**: R1 casa sola la línea de un **asiento escrito a
    mano** (`fn_postear` desde el SQL Editor: clase «asiento») sin mirar
    EL CRITERIO. Un pase a la reserva anotado a mano (Dr 1030 / Cr 1010,
    2,000.00) casa solo con el depósito de la reserva que el banco dice
    que viene de tu cuenta personal dada de alta («ONLINE TRANSFER FROM
    CHK ...7781»), y con el retiro de Chase a ella («TO CHK ...7781»); un
    pago de la Gold anotado a mano, con el pago de Chase a una tarjeta
    ····5555 que no se conoce; dos aportaciones tuyas anotadas a mano (Dr
    1010 / Cr 3100), con el pase desde la reserva por su número («FROM SAV
    ...1097»: el dinero de la reserva, como tu aportación) y con un
    depósito por lo que la factura #1101 tiene abierto (la factura sigue
    abierta). Todos «R1 cruce exacto con el libro», solos; y sin el número
    dado de alta, el botón «Confirmar cruce con asiento …» no pide motivo
    (L02, L02b, L16).
    (2) **importante**: el **cobro que c3 registra con su movimiento**
    (`fn_cobro_registrar` con `"movimiento_id"`, con grant a la app) casa
    solo, «R2 el cobro dice este movimiento», aunque el depósito de la
    reserva diga que viene de Chase por su número (lo que la 4c frena en
    `fn_banco_cobrar` y en `fn_banco_casar_con`); al llegar Chase, su
    pase sale «A 1030» sin motivo y es su único botón, y pulsado, 1030
    queda con 4,000.00 en libros y 2,000.00 en el banco (el pase, «en
    tránsito»), con el control en verde: la (c) de la 4b por otro camino
    (L03). La consulta de «Lo ya casado por la 4b» lo enseña.
    (3) **menores**: (3a) tu tarjeta personal dada de alta, nombrada por
    sus 4 últimos sueltos («AMEX EPAYMENT ACH PMT 1006»), no cuenta (los
    sueltos solo se leen de las tarjetas de la empresa) y R3 junta ese
    pago con el pago recibido de la Gold por lo mismo (L06); (3b) el pago
    de una tarjeta de otro emisor («CHASE CREDIT CRD AUTOPAY», «BANK OF
    AMERICA CREDIT CARD BILL PAYMENT»; las de la empresa son Amex) sale
    «entre cuentas propias» y R3 lo junta con un pago recibido de la Gold
    del mismo monto en su ventana (L13); (3c) con «Desde 1010» en la
    reserva («FROM CHK ...4392»), un cheque de Chase por lo mismo tres días
    antes casa solo como «R3 la otra mitad» (la regla del «DEPOSIT» a
    secas vale también para un cheque; L14); (3d) la partida en tránsito
    de la conciliación de apertura (el cheque de un cliente) casa sola, la
    primera semana, con un depósito que el banco dice que viene de tu
    cuenta personal dada de alta (L17); (3e) Plaid con el nombre corto
    («Online Transfer to CHK», sin número) da «A 1030» sin motivo, y el
    QFX del mismo movimiento, con el número de tu cuenta personal, entra
    como «posible_duplicado» y «Es el mismo (no entra)» lo descarta sin
    decir que contradice lo casado (L10); (3f) el nombre de QuickBooks de
    la Gold («1007») hace de ····1007 un número de la Gold: una cuenta
    ····1007 de otro sale «propia», y una personal ····1007 no se podría
    dar de alta (MX004; L15); (3g) dar de alta un número con el lote vacío
    (la reserva, la línea de crédito) no rehace lo pendiente que lo nombra
    —la cuenta personal sí—: hasta el siguiente «Casar», sus botones
    viejos («Factura #…», sin motivo) dicen MX008 (L01); (3h) el
    desembolso de la línea de crédito por lo que una factura tiene abierto
    pide motivo (bien), pero su texto dice primero «sin motivo» (L01b), y
    clasificado a un gasto entra sin motivo (L12); (3i) a un depósito del
    3-nov se le ofrece «Es la transferencia con 1010 del 9-nov», un retiro
    posterior (L08); (3j) después del pegado, hasta el primer «Casar», la
    bandeja enseña los botones de antes, y pulsados dicen MX008 sin tocar
    nada (encima de 594054b, el «Desde 1010» sin motivo de la 4b; encima
    de d80c9de, sus «A 1030» y «A 2100-…»); (3k) en «Lo ya casado por la
    4b», des-casar primero el depósito de un par que R3 juntó suelta solo
    ese: el retiro (el que puso el asiento) queda «en_transito» y sale de
    la consulta, y el README decía que se soltaban los dos. (3j) y (3k), y
    el «Casar» después del lote vacío, ya los dicen §0 y «Después de c6»;
    lo demás queda para c6.
  - Idempotencia: c1–c6 pegados dos veces más sobre la base de cero (0,1 a
    0,6 s cada uno) y las cuatro suites otra vez, cada una sola (17.6: 3,7
    s, 4,3 s, 37,5 s y 20,8 s; 16: 3,5 s, 3,9 s, 34,6 s y 18,4 s), en
    verde; la foto cambia solo lo de siempre (el comentario de las tres
    huellas y el cuerpo de `fn_estados_huellas()`), y ninguna suite la
    cambia.
  - **El camino de producción desde d80c9de** (§0b), en los dos: c1–c6 de
    d80c9de con el banco en uso (lo de la 4b: octubre de Chase y de la
    Gold casado, clasificado y conciliado, la póliza, la nómina, un ticket
    de CED, y noviembre con pases a tu cuenta personal sin dar de alta y a
    la reserva sin su número). El c6 nuevo antes que c2 y c4 para con
    MX000 (nombra c2-libro.sql y c4-estados.sql) sin tocar nada (foto y
    catálogo iguales); después c2 (0,2 s; sus 10 en true), c4 (0,5 a 0,6
    s; 9, en false solo las dos de la apertura) y c6 (0,5 s; 7 en true,
    «14 tablas»), y c6 otra vez; las marcas, 2026100201, 2026092601,
    2026100201 y 2026100302; la foto de lo guardado, igual; el primer
    «Casar» rehace solo las propuestas de los 4 pendientes; las cuatro
    suites, cada una sola y en verde (17.6: 4,0 s, 4,3 s, 38,6 s y 20,1 s;
    16: 3,5 s, 4,0 s, 34,6 s y 18,1 s), con la foto igual después de cada
    una. Después, lo de «Después de c6»: la cuenta personal (sus dos pases,
    «transferencia_personal») y el número de la reserva («A 1030» sin
    motivo). La consulta de «Lo ya casado por la 4b», sin filas. El
    control, sin la apertura, en rojo solo por «prepagados» (el escenario,
    como en la 4b).
  - **Encima de la 4b (594054b), con el banco en uso** (en los dos): lo de
    arriba, la cuenta personal ····7781 y el número de la reserva ····1097
    dados de alta como decía su README, lo que la 4b casaba solo y se
    contradice (el pase a la personal con el «Desde 1010» de la reserva; el
    pago a ····5555 con el pago recibido de la Gold) y otro pago a ····5555
    de 720 que la Gold trae un día antes que Chase. Solo c6 (0,5 s; 7 en
    true); la foto de lo guardado, igual; antes del primer «Casar», el
    «Desde 1010» sin motivo de la 4b dice MX008 (3j); «Casar» rehace las 4
    propuestas pendientes; la consulta de «Lo ya casado por la 4b» da 5
    filas (el pase a la personal y las dos mitades de los dos pagos a
    ····5555); las cuatro suites en verde (17.6: 3,9 s, 4,4 s, 36,7 s y
    21,0 s; 16: 3,5 s, 3,8 s, 33,0 s y 18,5 s) con la foto igual; c6 otra
    vez, igual. El remedio, una fila cada vez: el pase a la personal y el
    pago de 640 (su retiro suelta las dos mitades), bien; del de 720 la
    primera fila es el depósito de la Gold, y des-casarlo soltó solo ese
    (3k); des-casado después el retiro, los dos pendientes. El control,
    solo «prepagados».
  - Sin rastro: la foto de la base igual antes y después de cada suite, en
    la base de cero y en las de los dos caminos de actualización.
  - Scripts, en 16 y en 17.6, en verde: c6-en-uso (21 ok; octubre: 3,9 s,
    5,1 s, 37,8 s y 19,3 s en 17.6 y 3,5 s, 4,9 s, 34,6 s y 17,9 s en 16;
    noviembre, 113 + 7 y 150 + 3 «omitidas»), c6-concurrencia (24 ok;
    importar y casar dos veces 1,0 s y 0,9 s, la subida más lenta 0,14 s
    y 0,16 s), c2-pegado (18 ok) y c4-concurrencia (17 ok). En 17.6,
    c3-volumen con 3.000 recibos (reintentar 1,3 s, controles 1,6 s) y
    c4-volumen con 10.333 asientos (las vistas, 0,51 s como mucho; el
    Panel en una llamada 2,0 s; como en producción —se informa— el Panel
    no terminó en 9 llamadas, y 'hoy', los estados y el año llegan a
    llamadas de 0,97 s, 0,92 s y 0,95 s; c4-pruebas 77,0 s con 2026
    abierto y 88,0 s cerrado, c3-pruebas 96,5 s; con cuatro teléfonos, la
    subida más lenta 2,2 s, 5,0 s y 2,4 s). c6-volumen con la plantilla
    del libro (9.990 movimientos), 17.6 y 16: casar 2,9 s y 2,0 s por mes
    como mucho, la llamada más lenta de la bandeja 0,37 s y 0,32 s,
    conciliar 0,39 s y 0,38 s, el control 0,55 s y 0,45 s,
    `fn_banco_verificar` 3,2 s y 2,8 s, volver a pegar c6 2,0 s y 1,5 s,
    **c6-pruebas sola 37,5 s y 32,8 s (bajo su tope de 40 s)** y con
    cuatro teléfonos 42,6 s y 36,7 s (la subida más lenta 2,4 s y 2,1 s);
    los meses 13 y 14 sin casar, «Cuadrar» de 0,6 a 0,9 s y casar 2,8 s y
    2,6 s.
- **La ronda 4d de c6 (3-oct)**, con c6-banco marca 2026100303 (c2 y c4,
  2026100201; c3, 2026092601; sin commit, encima de 9849564), en 16.13 y
  en 17.6, con el archivo entero y con sus dos partes:
  - De cero (la carga completa de §0b): c2-pruebas 83/83, c3-pruebas
    120/120, c4-pruebas 113/113 en 17.6 (en 16, 112 y la 109 «omitida») y
    c6-pruebas 161/161 (22,2 s en 17.6 y 20,2 s en 16); con las dos partes de
    c6 en vez del entero, lo mismo (22,4 s y 20,6 s). Los resúmenes del
    pegado, como dice §0 (c6: 7 filas en true, «14 tablas»; la parte 1, su
    fila «c6 · parte 1 de 2»). Contra la 4c (9849564; durante la ronda, la
    154 a la 161 sin su comprobación de la marca) salen en rojo las ocho
    nuevas; la 154 dice lo que pasaba: con los diez casados que se
    contradicen, el control entero en verde y la conciliación confirmada.
  - **Las dos partes** (`c6-partes.sh`, en los dos): la foto del catálogo
    de la base con las dos partes es la del archivo entero (1.230 objetos:
    cada función con su definición, sus permisos y su search_path, tablas,
    vistas, índices, policies, triggers, comentarios, las huellas del
    banco y de c2); la parte 2 sola para con MX000 y la base no cambia;
    cada parte otra vez, la foto igual; c6-pruebas encima, 161/161.
  - Los repros de la ronda 4 (h01–h17, e01–e12, p01–p06), sus extras
    (x01–x16, x13b, x13c y x13d) y lo que encontró la prueba final de la
    4b (de la (1) a la (4)): ninguno reproduce, en 16 y en 17.6, salidas
    iguales en los dos. Contra la 4c cambia solo lo buscado: el control y
    la revisión traen su fila nueva («el otro lado de cada casado»), la
    revisión con cuentas pedidas ya no trae los cuadres del control, la
    firma de las propuestas (lleva la marca), el orden de lo que falta en
    la conciliación de apertura (la H09) y la huella del banco; y en la h02
    —un cobro de 1,000.00 al que se le pone a mano el movimiento de su
    depósito neto, 970.70, en una transacción que se deshace— la propuesta
    es ahora «cobro_que_lo_nombra» (antes «deposito_parcial»): sin el
    botón de su comisión, que se puede pedir con `fn_banco_casar_con` y
    `"comision"` (por el camino de c3 el cobro y el movimiento son del
    mismo monto). **Lo encontró esta verificación** (la e07, y se arregló):
    el aviso nuevo del duplicado salía siempre, vacío («Ojo: si es el
    mismo, aquel está mal casado: .»), y el de `fn_banco_clasificar` de la
    4c también («Ojo: . Si no es este dinero…»): `format` con un argumento
    nulo da '' y no nulo. Ahora solo cuando se contradicen (la 158,
    ampliada: con el c6 de antes del arreglo sale en rojo).
  - **El arnés** (el de la prueba final de la 4b, sus 21 escenarios; los
    K1 a K7 de la 4c; y los L01 a L17 y L02b de la prueba final de la 4c,
    en `scratchpad/ronda4/corregir-4d/atq`), en los dos, salidas iguales:
    ningún botón ofrecido sin «pide_motivo», pulsado tal cual, falla, pone
    un cuadre en rojo o lleva dinero al patrimonio sin motivo (al
    patrimonio, solo con la cuenta personal dada de alta: 9 en A, 6 en I,
    3 en K1, 6 en L05, L06 y L08, 3 en L11); el auditor (EL CRITERIO sobre
    lo guardado al final) no encuentra nada, y el control, nada en rojo.
    Lo que encontró la prueba final de la 4c ya no se reproduce: L02, L02b
    y L16 (R1 no casa solo el asiento escrito a mano: se propone, y
    confirmarlo pide motivo), L03 (el cobro de c3 con su movimiento:
    «cobro_que_lo_nombra»; el pase de Chase propone anular ese cobro, sin
    «A 1030»), L06, L13 y L14 (la tarjeta personal por sus 4 últimos, el
    emisor, el cheque: R3 no los junta), L17 (la partida de la apertura no
    casa sola con lo de la personal), L10 (el duplicado con el número:
    «Es el mismo» pide motivo), L15, L01, L01b, L12, L08 y los botones de
    antes.
  - Idempotencia: c1–c6 —el entero y sus dos partes— pegados dos veces
    más sobre la base de cero (de 0,1 a 0,6 s cada uno) y las cuatro
    suites otra vez, cada una sola, en verde (17.6: 3,8 s, 4,3 s, 37,3 s y
    23,2 s; 16: 3,5 s, 4,1 s, 34,7 s y 20,3 s); la foto cambia solo lo de
    siempre (el comentario de las tres huellas y el cuerpo de
    `fn_estados_huellas()`), y ninguna suite la cambia.
  - **El camino de producción desde d80c9de** (§0b), en los dos, con el
    entero y con las partes: c1–c6 de d80c9de con el banco en uso (lo de
    la 4b). El c6 nuevo antes que c2 y c4 —el entero o su parte 1— para
    con MX000 y nombra c2-libro.sql y c4-estados.sql; la parte 2 sola, con
    MX000 («antes va la parte 1 de esta misma versión»); sin tocar nada
    (foto y catálogo iguales). Después c2 (0,2 s), c4 (0,5 a 0,6 s) y c6
    (0,5 a 0,6 s; sus 7 filas en true), y c6 otra vez; las marcas,
    2026100201, 2026092601, 2026100201 y 2026100303; la foto de lo
    guardado, igual; el primer «Casar» rehace solo las propuestas de lo
    pendiente; **EL CONTROL, en verde** (nada de lo que d80c9de casó se
    contradice: la aportación clasificada con su motivo, tampoco); las
    cuatro suites, cada una sola y en verde (17.6: 4,1 s, 4,7 s, 37,4 s y 23,3 s; 16: 3,5 s, 4,3 s, 35,2 s y 20,4 s), con la foto igual
    después de cada una; el catálogo, igual después del segundo pegado.
    Después, lo de «Después de c6» (la cuenta personal, el número de la
    reserva, «Casar»). El control, sin la apertura, en rojo solo por
    «prepagados» (como en la 4c).
  - **Encima de la 4c (9849564), con el banco en uso** (en los dos, con el
    entero y con las partes): lo de arriba más la cuenta personal ····7781
    y el número de la reserva ····1097 dados de alta, la reserva de
    noviembre, y lo que la 4c dejaba casar solo: un pase a la reserva
    escrito a mano (`fn_postear`) que R1 casó con lo que llegó de la
    personal, el cobro de la #1103 que la app registró con el pase de
    Chase («R2 el cobro dice este movimiento») y una aportación escrita a
    mano casada con el cheque de un cliente; la conciliación de noviembre
    de la reserva, confirmada con la 4c. Solo c6 (0,5 a 0,6 s; sus 7
    filas en true; la parte 2 sola, MX000); la foto de lo guardado,
    igual; **EL CONTROL dice los tres** («esperaba 0… y hay 3», cada uno
    con su movimiento, su casado, qué dice el banco y qué dice el libro);
    las cuatro suites en verde con ellos en la base (17.6: 4,1 s, 4,6 s, 39,1 s y 23,2 s; 16: 3,5 s, 4,1 s, 34,3 s y 21,0 s). El remedio
    del README, paso a paso: des-casar dentro de la conciliación
    confirmada dice cuál reabrir; reabierta, confirmarla otra vez no se
    deja («Lo que falta: 2 movimiento(s) casado(s) donde … se
    contradicen»); el pase a mano, des-casado y reversado, y «Casar»: tu
    préstamo (2900), sin motivo; el cobro, des-casado —queda vigente, sin
    su movimiento— y anulado, y «Casar»: «Desde 1010», sin motivo; la
    aportación, su motivo escrito (`{"casado": …}`). El control en verde,
    la revisión entera también, y la conciliación confirmada otra vez.
  - Sin rastro: la foto de la base igual antes y después de cada suite, en
    la base de cero y en las de los dos caminos de actualización.
  - Scripts, en 16 y en 17.6, en verde: c6-en-uso (21 ok; octubre: 4,0 s,
    4,3 s, 38,7 s y 21,7 s en 17.6 y 3,6 s, 4,1 s, 34,3 s y 19,0 s en 16;
    noviembre, 113 + 7 y 158 + 3 «omitidas»), c6-concurrencia (24 ok;
    importar y casar dos veces 1,1 s y 1,0 s, la subida más lenta 0,16 s
    y 0,18 s) y c6-volumen con la plantilla del libro (9.990 movimientos):
    casar 3,2 s y 2,3 s por mes como mucho, la llamada más lenta de la
    bandeja 0,41 s y 0,31 s, conciliar 0,45 s y 0,35 s, confirmar 0,46 s y
    0,39 s (27 confirmadas), el control 0,59 s y 0,50 s,
    `fn_banco_verificar` 3,1 s y 2,9 s, volver a pegar c6 2,0 s y 1,6 s,
    **c6-pruebas sola 36,8 s y 33,7 s (bajo su tope de 40 s)** y con
    cuatro teléfonos 43,5 s y 38,8 s (la subida más lenta 2,4 s y 1,9 s);
    los meses 13 y 14 sin casar, «Cuadrar» de 0,7 a 0,9 s y casar 4,0 s y
    3,6 s. En otra corrida ese día (antes de ampliar la 158), 38,4 s y
    36,0 s sola, y 43,9 s y 40,7 s con los teléfonos. Ese día, la de la 4c en la misma máquina y con la misma
    plantilla, en 17.6: 38,5 s sola y 44,5 s con los teléfonos. La 4d, la
    primera vez, 41,1 s (en rojo): `fn_banco_verificar` con cuentas pedidas
    pedía los cuadres del control, que miran todo el banco (un cuarto de
    segundo por llamada; c6-pruebas la llama nueve veces); ya no, y la 39
    se los pide al control.
- **La prueba final de la 4d (4-oct)**, con c6-banco marca 2026100303 (c2 y
  c4, 2026100201; c3, 2026092601), en 16.13 y en 17.6, con el archivo entero
  y con sus dos partes. El contenedor se reinició cuando le quedaban los
  scripts de las partes y el resumen; esos los terminó la sesión a mano.
  - De cero: c2-pruebas 83/83, c3-pruebas 120/120, c4-pruebas 113/113 (en
    16, 112 y la 109 «omitida») y c6-pruebas 161/161; con las dos partes de
    c6, lo mismo. La parte 2 sola para con MX000 y no toca nada.
  - Los repros de la ronda 4, sus extras, los (1)-(4) de la 4b y los
    escenarios A–I, K1–K7, L01–L17 y L02b (`ataques/`): ninguno reproduce;
    al final de cada uno el cuadre 59 y `fn_banco_verificar` en verde.
  - Idempotente (c1–c6 dos veces más y las suites otra vez) y sin rastro.
  - La actualización con el banco en uso, desde d80c9de (c2, c4 y c6, el
    entero y las partes) y desde 9849564 (solo c6): foto igual, resúmenes
    en true, suites en verde. EL CONTROL ve exactamente los tres casados
    que la 4c dejaba casar solos y se contradicen, y el remedio de §0 los
    limpia; uno dentro de una conciliación confirmada se arregla
    escribiendo su motivo.
  - Scripts, en verde en los dos: c6-en-uso, c6-concurrencia, c2-pegado,
    c4-concurrencia, c6-volumen (c6-pruebas sola con un año de banco:
    37,4 s en 17.6 y 32,6 s en 16; con cuatro teléfonos, 40,7 s y 37,9 s)
    y `c6-partes.sh` (las partes dejan la base igual que el entero;
    c6-pruebas encima, 161/161); en 17.6, c3-volumen y c4-volumen (666 por
    mes: nada en rojo).
  - El ataque a EL CONTROL (escenarios M de `ataques/`) encontró caminos que
    el control todavía no mira: la cuota de un préstamo registrada antes que
    el banco (M02, M03), el cheque devuelto registrado desde cobros con un
    movimiento ajeno o sin movimiento (M01, M01b), un pase por número casado
    solo con el ticket de una compra de la débito cuando llega antes que
    ella (M05; con Plaid o un QFX a media semana) y el motivo automático de
    rehacer una transferencia (M10); y tres menores (M04, M06, M08). Lo de
    mientras, en §0 («Lo que encontró la prueba final de la 4d»).
- **JIT**: el Postgres del banco trae el compilador JIT encendido (lo de
  fábrica). Con consultas grandes compila más de lo que corre (una vista
  del tablero leída como el editor, 16 s con JIT y 0,15 s sin él; la
  gráfica del Panel, 2,5 s con 10.000 asientos, casi todo compilando):
  `fn_estados_control` y `c4-pruebas.sql` lo apagan para sí (`set jit =
  off`), y `c4-estados.sql` lo apaga para la app: `alter role
  authenticated set jit = off`, para el rol ENTERO (PostgREST aplica en
  cada consulta los ajustes del rol que lee de `pg_roles.rolconfig`, que
  son los de todas las bases —uno puesto `in database …` no lo ve—, como su
  tope de 8 s; y `notify pgrst, 'reload config'` se los hace releer). La
  versión anterior lo ponía `in database …`: la prueba 88 y `c4 · jit`
  salían en verde y PostgREST seguía compilando. Para eso el que pega tiene
  que ser dueño del rol o tener ADMIN sobre él: el `00-shim` del banco se lo
  da a `editor_sql` (en Supabase, el SQL Editor lo es: es lo mismo que su
  statement_timeout). En el banco queda puesto para todo el cluster (el
  rol es del cluster), sin daño. `c4-volumen.sh` lee las vistas como
  PostgREST, con esos ajustes y solo esos.
- **pg_cron** no está (tampoco en producción hasta la Fase 8).
- El rol `editor_sql` no es superusuario y tiene `BYPASSRLS`, `CREATEROLE` y
  `CREATEDB`, que es como entendemos al `postgres` de Supabase (no se
  comprobó en producción; para las tablas que él mismo crea da igual: el
  dueño de una tabla ya se salta RLS). No existen los esquemas internos de
  Supabase (`supabase_functions`, `realtime`, `vault`…) ni `supabase_admin`.
- Los privilegios por defecto aplican a lo que **`editor_sql`** crea en
  `public`. Lo que cree el superusuario no los recibe: carga siempre como
  `editor_sql` (que es lo que hace `correr.sh`).
- **Que el SQL Editor corra lo pegado en una sola transacción** es como
  entendemos su funcionamiento (una petición con varias sentencias); el
  banco lo imita con `psql -1`. Si algún día no fuera así, corre también con
  `BANCO_SIN_TRANSACCION=1`.
