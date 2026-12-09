# Fase 4 · Los estados financieros y la apertura
**12 – 18 oct · 🔵 AZUL el mapeo, la comparación y el esqueleto de `conta.js` · 🟢 VERDE vistas y apertura · ▶ TÚ AUDITAS LA APERTURA**

> La primera prueba de verdad del proyecto — y ahora es cruzable.

## Tú

1. **Para el viernes 9-oct:** que el contador tenga **septiembre cerrado en
   QuickBooks**; la balanza al 30-sep en PDF y CSV; los statements de
   septiembre de cada supply, tarjeta y préstamo; la lista de facturas
   abiertas con su retención por obra (la app la tiene).
2. **Auditar la apertura contra la balanza de QuickBooks, cuenta por cuenta.**
   Si no amarra, no se pasa a la Fase 5. Esto no se negocia. Las diferencias de
   criterio (retención partida a 1120, lo que QuickBooks no modela) quedan
   escritas en la tabla de diferencias.

## 🔵 Azul — se crea (`/effort max`)

El mapeo del mayor a los estados (signos, contra-activos, arrastre: 3900 = 3900
de apertura + resultados de ejercicios cerrados; 3200 de ejercicios cerrados se
pliega a 3900 o se muestra aparte, según el CPA), con etiquetas ES/EN.

**La vista de comparación contra QuickBooks** (balanza importada contra balanza
del app, por cuenta y, si Edgar lleva Customer:Job, por obra) y **la tabla de
diferencias** con clasificación puente/mapeo/criterio y campo de explicación:
las reusan f08, f12, f13-14 y el cierre de enero. Más la vista «auxiliar por
obra = mayor» (5xxx).

Y **el esqueleto de `js/conta.js`** con el patrón de falla ruidosa:
`fn_estado(periodo)` como fila de control; si `cuadra = false` o `filas = 0`
donde el período tiene asientos, la pantalla se niega a pintar y dice cuál.

## 🟢 Verde — se trabaja encima (`/effort auto`)

`c4-estados.sql` como vistas; balanza, comparativos mes contra mes, el clic de
cualquier cifra hasta el asiento.

**La carga del asiento de apertura al 30-sep**: balance únicamente (los
resultados enero–septiembre de 2026 son de QuickBooks), documento = la balanza
en PDF, con dimensión donde hay cédula; 15xx y 1590 como totales hasta que
exista `activos_fijos` (f08); las partidas en tránsito al 30-sep como
conciliación de apertura (f06).

## Entregable
`docs/conta/c4-estados.sql` — todo como vistas. Postgres hace la matemática.

## Terminó cuando

1. Con asientos sintéticos: balanza en cero, activo = pasivo + capital +
   resultado del ejercicio, y un descuadre no entra.
2. El asiento de apertura **cuadra contra la balanza de QuickBooks al 30-sep**
   cuenta por cuenta, con las diferencias de criterio escritas.
3. Las cuentas que alimentan los puentes (4xxx desde `facturas`, 5100 desde
   `recibos`, 5200 desde `trabajos_externos`) del 1 al 15 de octubre suman lo
   mismo en el libro que en las tablas origen, SQL contra SQL.
4. El clic de cualquier cifra llega al asiento.

> La «misma utilidad que QuickBooks» se prueba en la **Fase 8** con octubre
> completo; la auditoría entera, en las Fases 13–14. En la semana 4 todavía no
> hay banco, ni nómina, ni categorización: pedirla aquí era una puerta que
> nadie podía cruzar.

## Lo construido (25-sep) — versión candidata, sin pegar
- `docs/conta/c4-estados.sql` (todo como vistas, 28) y `docs/conta/c4-pruebas.sql`
  (**110 pruebas**; la 109 solo corre en Postgres 17). Balanza (con arrastre y
  «por cerrar»), mayor con saldo corrido y clic al papel, balance general (activo −
  pasivo − capital = 0, 3900 = apertura + años cerrados, 3200 aparte o plegado por
  configuración), resultados (mes, mes anterior, variación, acumulado, ajustes del
  CPA), flujo de caja directo e indirecto (los dos = cambio del efectivo), las
  vistas del tablero (saldos de dinero, antigüedad de CxC y CxP con vencimientos,
  gasto por categoría y proveedor, costo y dinero por obra, flujo real por mes),
  `fn_estados_control` (lo esperado se cuenta desde el libro, no desde las
  vistas), la apertura desde la balanza de QuickBooks (`apertura_balanza_qb`,
  `apertura_mapeo_qb`, `fn_apertura_plan`, `fn_apertura_revisar`, `fn_apertura`:
  1110 por factura, 1120 por obra, 2010 por proveedor, resultado ene–sep a 3900,
  diferencias de criterio anotadas solas) y la comparación por mes
  (`comparacion_qb`, `v_comparacion`, `v_comparacion_obra`, `diferencias`).
- Bloque A del §6b: diseño + 3 rondas de ataque (45, 29 y 24 hallazgos, todos
  verificados; 86 corregidos, 5 rechazados con motivo). Prueba final de cero en
  Postgres 16 y 17.6: c2 80/80, c3 118/118, c4 110/110; idempotente; sin rastro;
  pegado, concurrencia y volumen (10.000 asientos: la vista más lenta 0,63 s) en
  verde. Repetido a mano el 25-sep con el mismo resultado.
- **c2 y c3 cambian (mínimo) y se vuelven a pegar antes de c4:** las policies de
  lectura pasan a `using ((select es_dueno()))` (una llamada por consulta, no por
  fila: las vistas bajan de 0,4–1,7 s a 0,1–0,4 s), marca de versión en su texto
  (c4 la lee al pegarse y avisa si c2 o c3 están viejos), y unos ajustes chicos
  del ataque a c4 (ver sus cabeceras «CAMBIOS PARA c4»). El camino de
  actualización desde la versión de producción se probó en el banco.
- Para conta.js: `fn_estados_control` se llama con la lista de vistas de la
  pantalla (`p_vistas`), no con las 24 de golpe (con 10.000 asientos pasa del
  tope de 8 s de la API).
- Dudas para Edgar y el CPA (del diseñador): la retención en QuickBooks (¿cuenta
  aparte o dentro de A/R?), Undeposited Funds → 1010 como depósito en tránsito,
  las tarjetas que traiga la balanza (dar de alta antes en c1), plegar 3200 al
  cerrar el año, una vista que sume ene–sep de QuickBooks + oct–dic del libro
  para la declaración de 2026, contrato y presupuesto al lado o dentro de
  `v_obras_dinero`.
- **En producción (26-sep):** c2, c3 y c4 pegados por Edgar en ese orden
  (13:50–13:52 UTC), todos en `true`; c2-pruebas y c3-pruebas corridas en el
  editor (sin error); c4-pruebas **110/110 en producción** (leídas de
  `pruebas.c4_resultado`, corrida de las 14:40 UTC, 7 minutos: el SQL Editor
  enseña «Failed to fetch» antes de que termine, y por eso las suites dejan
  ahora su resultado en el esquema `pruebas`). Sin rastro: 0 asientos,
  contadores en 0, ningún periodo cerrado, cadena 10/10, puentes 13/13,
  estados con el único rojo esperado («apertura en el libro»). Pendiente:
  que Edgar corra las versiones nuevas de c2-pruebas y c3-pruebas para que
  su resultado quede registrado, y la apertura real cuando llegue la
  balanza de QuickBooks al 30-sep.


## La apertura real (9-oct)
- La balanza al 30-sep se revisó entera contra los reportes de QuickBooks y
  traía once errores que se arreglaron en QuickBooks antes de abrir (los
  detalles y las cifras, fuera del repo: es público). Con la balanza
  arreglada, la apertura se probó en el banco (16 y 17.6): entra en 16 líneas,
  la comparación contra QuickBooks sale toda en `ok`, los controles de c2, c3,
  c4 y c6 en `true`. Los pasos y lo que debe verse, en
  `pruebas/conta/README.md`, «La apertura del 30-sep (9-oct)».
- El plan pasa a **90 cuentas**: 2540 y 2550 (préstamos de negocio, corriente
  y largo plazo) para el préstamo a plazo que no es de vehículo. El c4 del
  9-oct (marca 2026100901) propone la 2540 en pasivo circulante
  («prestamos_corto») y la 2550 a largo plazo, y las siembra al pegarse; el
  bloque 1 de la apertura repite el renglón de la 2540 (`fn_estados_mapeo`)
  por si la fila se guardó antes con el c4 anterior, que la ponía a largo
  plazo (lo guardado manda, y la fila `c4 · mapeo` del pegado dice qué
  guardado difiere de lo propuesto). Volver a pegar c4 no obliga a volver a
  pegar c6 (c6 pide c4 2026100201 al menos). También del 9-oct: el `alter
  role … jit = off` del pegado no se repite si ya está apagado (dos pegados
  a la vez en el mismo cluster chocaban) y, si no puede, avisa y sigue.
- c1, c4 y c6 pegados en producción el 15-oct (c4 y c6 en la marca
  2026100901; `pruebas/conta/resultados/2026-10-15-produccion/`).
- **La apertura, posteada en producción el 16-oct.** Con la balanza de
  arreglos-5 (Cowork, 15-oct: los últimos arreglos en QuickBooks, sin cifras
  aquí), los bloques 2 a 5 entraron a la primera: cuadra, 67 filas, el control
  del Balance Sheet coincide, el asiento de apertura es el 2026-000005 (los
  cuatro primeros son papeles de octubre que ya habían entrado por los
  puentes), `v_comparacion` 14 de 14, `fn_estados_control` 40 de 40 (también
  «apertura en el libro»), la cadena 10 de 10, los dos préstamos con su saldo
  igual al libro; y los dos papeles que esperaban en la bandeja entraron con
  `fn_puentes_correr` (una tarjeta personal dada de alta en 2900, una retención
  en 0). Evidencia en `pruebas/conta/resultados/2026-10-15-produccion/`.
- ▶ Pendiente: pegar los cinco bloques privados de la apertura.

## Un monto con un espacio dentro (C-F27, 9-dic) — sin pegar
- **Qué pasaba.** `fn_estados_monto` lee cada monto que llega de fuera a los
  estados: el debe, el haber, el saldo y la retención de cada fila de la
  balanza de QuickBooks (`fn_apertura_balanza_cargar`,
  `fn_comparacion_qb_cargar`) y el `p_monto` de `fn_diferencia_anotar`, que se
  teclea en el SQL Editor. Quitaba todos los espacios antes de leer: «6 50»
  entraba como 650.00, «25 000.00» como 25000.00 y «(1 234.56)» como
  -1234.56, sin avisar. Lo mismo que C-F2 (la Bandeja) y C-F23/C-F25 (el
  banco).
- **Ahora** (c4 con la marca **2026120901**) lee con el criterio de
  `fn_banco_saldo_texto` (c6): los blancos raros (tabulador, U+00A0, los que
  no se ven) cuentan como un espacio; los de los extremos y los pegados al
  «$» o al paréntesis se quitan; un blanco dentro del número para con MX005
  («… lleva un espacio dentro … escríbelo sin espacios, como 25000.00 o
  25,000.00.»); una coma que no es de miles («6,50», que ya no se leía) dice
  ahora «… escríbelo con punto: 6.50.»; y lo que no es un número, «… no es un
  monto.», con lo escrito (también «(-5)», que se leía +5, y «1$2», que se
  leía 12). Lo demás se lee igual: «25,000.00», «-1,029.33», «(1,234.56)»,
  «($1,234.56)», «$54,172.37», un número JSON; vacío = nulo.
  «- $ 5» se lee -5.00 (el blanco pegado al «$» se quita), y «- 5» o «$ - 5»
  paran con «lleva un espacio dentro»: es el criterio de c6.
- **Los blancos raros van por su código.** En `c4-estados.sql` y en el
  arreglo la clase de blancos está escrita como `\u00A0`, `\u2028`…, igual que
  en c6, no con el carácter: un editor (el SQL Editor avisa de los saltos de
  línea raros y ofrece quitarlos) no puede quitar ni cambiar ninguno al
  pegar. Ninguno de los dos archivos lleva un carácter que no se vea, y la
  114 lo vigila en la función ya pegada.
- **Qué no cambia.** Ninguna tabla, vista ni permiso; nada de lo ya cargado o
  anotado (no corrige hacia atrás). Nadie más llama a `fn_estados_monto`: c6,
  c9, c13, c16 y c18 no la usan, y la pantalla (`js/conta.js`) no carga
  balanzas ni anota diferencias (solo dice que se hace desde el SQL Editor).
  c6 y c16 piden la marca de c4 «o posterior»: no hay que volver a pegarlos.
- **Prueba:** la **114** de `c4-pruebas.sql` (ahora **114 filas**; en rojo con
  el c4 anterior). Mira también la balanza de apertura (el debe y la
  retención) y los blancos U+2028, U+2029, U+3000 y U+FEFF. `pruebas/conta/c6-nomina.sh` cuenta 114.
- **Para producción**, sin volver a pegar c4 entero:
  `docs/conta/arreglos/2026-12-09-monto-c4.sql` (se pega después del lote del
  9-dic; no depende de él). Comprueba la marca (2026100901), la huella de la
  función y las huellas y protecciones de c4 antes de tocar nada; cambia la
  función y la marca, vuelve a sellar las huellas de c4 y enseña sus filas
  «ok:». Pegado otra vez dice que ya lo tenía.

## El trimestre y el porcentaje de cada gasto (C-P23, 9-dic) — sin pegar
- **Qué se ve ahora en Contabilidad → Estados.**
  - En **Resultados** y en **Balance**, además de cada mes y del año, un
    botón por **trimestre** («Trimestre 4 · 2026»), detrás de sus meses. En
    Resultados está también «Trimestre en curso» (del primer día del
    trimestre a hoy); en el Balance eso es «Hoy», que ya estaba. El balance
    de un trimestre es el de su último día. El control es el mismo del mes
    (activo = pasivo + capital, y la utilidad del estado = la del balance):
    si no cuadra, no se pinta.
  - En Resultados, una columna más, **«% de ingresos»** («% of Income» con
    los nombres en inglés, como en QuickBooks): cuánto es cada renglón de
    los ingresos del período (el costo de obra sobre ventas, cada gasto
    sobre ventas, la utilidad sobre ventas). Si el período no tiene
    ingresos, va «—» (nunca 0 %) y una nota lo dice.
  - **Bajar desde un trimestre.** Al tocar una cuenta en Resultados o en
    Balance con un trimestre elegido se abre **el mayor del trimestre**:
    los movimientos de sus meses juntos, lo que traía la cuenta al empezar
    el trimestre y su saldo al corte (en una cuenta de resultados, la
    cifra del estado es lo que va de uno a otro, y la nota lo dice). El
    trimestre sigue elegido: al volver («‹ Resultados», «‹ Balance» o el
    «←» de la app) está el mismo trimestre. `v_mayor` y `v_balanza` no
    tienen trimestres ni `fn_estados_control` los acepta con ellas: la
    pantalla pide los meses del trimestre (`periodo=in.(…)`; el saldo
    corrido de `v_mayor` es de toda la historia y no cambia al filtrar) y
    el control de `v_mayor` **mes por mes**; el del asiento va con el
    último mes empezado del trimestre. No se tocó c4 para esto, y la
    pantalla no suma nada: «lo que trae» es el saldo inicial del primer
    mes en `v_balanza` y el saldo al corte el final del último.
  - La balanza, el flujo y la comparación con QuickBooks siguen por mes o
    por año: con un trimestre elegido, al pasar a ellos se enseña el último
    mes ya empezado de ese trimestre, y se dice.
  - En `trimestre` (el que va en curso), un ajuste del CPA fechado después
    de hoy que corrige un mes pasado sale en «posteriores» del estado de
    resultados; el balance de `trimestre` es el de `hoy`, sin ajustadas.
- **En la base** (c4 con la marca **2026120902**):
  - `v_trimestres` (la vista 29): los trimestres de los meses que el libro
    tiene (`2026-Q4`…) y `trimestre` (el que va en curso hasta hoy), con
    `desde`, `corte`, `estado` (cerrado si sus tres meses lo están) y
    `meses`. **No son períodos del libro**: `periodos` no cambia, y nada se
    postea ni se cierra en un trimestre. Como las demás: `security_invoker`
    y solo SELECT para `authenticated` (el equipo lee 0 filas).
  - `v_resultados` y `v_balance_general` dan también cada trimestre (se
    filtran igual: `periodo = '2026-Q4'`). En resultados, `mes` es el
    trimestre y `mes_anterior` el trimestre anterior entero; el balance es
    el de `corte`, con sus columnas ajustadas como un mes (en `trimestre`,
    como `hoy`: sin ajustes posteriores). Las filas de los meses, la
    apertura, los años y `hoy` salen idénticas (el arreglo lo comprueba,
    md5 de cada fila, antes y después).
  - `v_resultados.pct_ingresos` (la última columna): `round(100 × mes /
    ingresos del período, 1)`; nulo si los ingresos son 0 o negativos. Los
    ingresos son el subtotal de la sección `ingresos` (no los «otros
    ingresos»). Ninguna cifra se calcula en JavaScript.
  - `fn_estados_control` acepta un trimestre: controla `v_resultados`,
    `v_balance_general` y `v_estados_mapeo` (sin lista, esas tres), con los
    cuadres del mes; otra vista pedida con un trimestre sale en `false`
    («no va por trimestre»).
  - c16 y c18 leen `v_resultados` por sus columnas: no hay que volver a
    pegarlos (c16-pruebas 62/65 con 3 omitidas y c18-pruebas 15/15, igual
    antes y después).
- **La pantalla** (`js/conta.js`, solo la pestaña «Estados») lee
  `v_trimestres` junto con `v_cortes`. **Con un c4 anterior** la vista no
  existe (404): la pantalla lo nota una vez y sale como siempre, sin
  trimestres y sin pedir `pct_ingresos`. Es decir: la app de hoy no rompe
  nada si el arreglo todavía no se pegó, y el arreglo no rompe la app de
  antes.
- **Pruebas:** la **115** (el trimestre: cada fila = la suma de sus meses,
  el acumulado y el balance = los de su último mes, cada cifra baja a su
  asiento, el control con sus 6 cuadres, otra vista en rojo, el trimestre
  siguiente con su «anterior», y el que va en curso) y la **116** (el
  porcentaje: 100.0/25.0/10.0/33.3…, la fórmula en toda fila, sin ingresos
  y con ingresos en negativo todo nulo, y en el trimestre) de
  `c4-pruebas.sql` (ahora **116 filas**; la 1 y la 2 cuentan 29 vistas).
  Con el c4 anterior: 4 en rojo (1, 2, 115, 116). `c4-volumen.sh` mide el
  trimestre y su control (con el volumen de Edgar: 108 ms el estado de
  resultados, 169 ms el balance, 331 ms el control; los del mes no
  cambian). `pantalla.js`: la escena `escenaCP23` (`SOLO=cp23`), 24
  comprobaciones a 1280 px y 24 a 390 px (9 de ellas, la bajada desde el
  trimestre a la cuenta y al asiento y la vuelta).
- **Para producción**, sin volver a pegar c4 entero:
  `docs/conta/arreglos/2026-12-09-trimestre-c4.sql`. Va **después** del
  lote y de `2026-12-09-monto-c4.sql` (pide la marca 2026120901; con la
  2026100901 para y dice que falta ese arreglo). Pesa 192 KB (lleva
  `fn_estados_control` entera): se pega igual, entero, en el SQL Editor;
  en el banco de pruebas ya no cabe en `psql -c "$(cat …)"` (el sistema
  corta un argumento a los 128 KB) y se prueba mandándolo en un solo
  mensaje con libpq. Pegado otra vez dice que ya lo tenía.
- **A mano en `pruebas/conta/README.md`** (otra sesión lo tiene esta noche):
  el paso 10 dice «113 filas» de c4-pruebas y son **116**; donde diga 28
  vistas de c4, son 29.

### Cargar la balanza de QuickBooks desde la app — diseño (no se construyó)
No se hizo esta noche, a propósito: no cabe sin tocar lo que hoy protege a
esas tablas, y eso merece su propia vuelta con revisión.
- **Por qué no es un botón más.** Las tablas de c4 (`comparacion_qb`,
  `apertura_balanza_qb`, `diferencias`) no las escribe nadie desde la API:
  solo el SQL Editor (`fn_estados_exigir_dueno` pide `fn_desde_editor()`), y
  ninguna función de c4 es SECURITY DEFINER (lo vigilan la prueba 1 de c4 y
  el control «permisos» de c2). Para cargar desde la app hay dos caminos, y
  los dos cambian esa regla:
  1. **(el recomendado) una puerta SECURITY DEFINER, como las del banco**
     (`fn_banco_importar_filas` de c6): `fn_comparacion_qb_cargar_app
     (p_periodo, p_documento, p_filas, p_con_posteriores, p_al)`, con grant
     solo a `authenticated`, que exige dueño **y sesión aal2** (el código
     del teléfono: la misma comprobación de c15/c11, no solo el
     `db_pre_request`), llama a `fn_comparacion_qb_cargar` tal cual (misma
     lectura de montos, `fn_estados_monto`: «6 50» no entra; mismas guardas:
     no borra, no edita, la anterior queda desplazada con rastro) y deja en
     `estados_historial` que entró por la app. Hay que darla de alta en lo
     que c2 y c4 consideran «sellado» para que sus controles no la marquen.
  2. abrir INSERT por RLS a `authenticated` (dueño) en `comparacion_qb`:
     descartado; los triggers de quién/cuándo y las guardas llaman funciones
     que la API no ejecuta, y abriría la tabla a escrituras sin pasar por la
     función.
- **Solo la balanza del MES para comparar** (`comparacion_qb`, tipo
  `balanza` y `por_obra`). La de la **apertura** no: ya está posteada y no
  se recarga.
- **La pantalla** (Estados → Contra QuickBooks): «Cargar la balanza de
  QuickBooks de este mes» → elegir el CSV del Trial Balance → la app lo lee
  en el navegador y **enseña antes de mandar** las filas (cuenta, debe,
  haber o saldo), el total (debe = haber) y lo que no entendió; nada de
  montos reescritos: cada monto viaja como texto, tal como venía, y lo lee
  la base. El documento (el CSV) se sube a Storage, como hoy se pide su
  ruta. Al confirmar: una llamada; si la base para (una cuenta sin mapeo,
  un monto con un espacio, una fila total), se enseña su mensaje. Con una
  balanza vigente, avisa que la desplaza (no la borra) y pide confirmar.
  Sin el código del teléfono, el botón no está.
- **Lo que no hace:** no mapea cuentas nuevas de QuickBooks (sigue en el SQL
  Editor: `fn_apertura_mapeo_qb`), no retira balanzas, no anota diferencias.
- **Pruebas que harían falta:** en c4-pruebas, la puerta (equipo y anon
  42501, dueño sin aal2 no, «6 50» MX005, dos cargas no duplican, nada se
  borra), el control «permisos» de c2 y «protecciones de c4» en verde con
  ella; en pantalla.js, el archivo, la vista previa, el rojo de la base y
  el teléfono. Y un arreglo de producción propio.
- **Lo decide Edgar** (es de seguridad, no de dinero): si quiere una
  función más con permiso para escribir desde la app (camino 1). Mientras
  tanto la carga sigue como hoy, desde el SQL Editor, una vez al mes.
