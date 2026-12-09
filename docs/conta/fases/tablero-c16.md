# El tablero de la portada (c16)

**No es una fase del plan.** La Fase 16 del plan es el contador de guardia
(`f16-contador-de-guardia.md`). Esto es un pedido de Edgar del 13-nov: que
Contabilidad → Resumen se vea como el «Business at a glance» de QuickBooks,
«con gráficas, datos, números y enlaces de interés». La capa se llama c16
porque es la capa 16 de la base. Por eso sus archivos de prueba llevan «f16».

## Lo construido (13-nov)

- **`docs/conta/c16-tablero.sql`** (marca 2026111303): son 59 funciones
  `fn_tablero_*`.
  - Todas solo leen: son STABLE y SECURITY INVOKER.
  - Las usa solo el dueño. El equipo recibe 42501, y anon y service_role no
    ejecutan nada.
  - No crea tablas, vistas, triggers ni índices, y no guarda nada.
  - La pantalla hace una sola llamada, `fn_tablero(p jsonb)`. Cada tarjeta
    corre en su propio bloque: si una falla, sale sola con su motivo y las
    demás siguen. Por la API tiene un tope por reloj de 4 s, y lo que no
    alcanza sale en «sigue».
  - Las capas que pueden faltar se leen por `to_regprocedure` y `execute`.
    Por eso da igual el orden en que se pegan, también antes o después de
    c15.
- **`docs/conta/c16-pruebas.sql`** (50 filas): cada tarjeta se compara al
  centavo contra una consulta independiente: el libro crudo y las vistas de
  c4, c6, c7, p1, c8, c9, c10 y c12. Prueba también:
  - los bordes;
  - la capa que falta;
  - la tarjeta que falla;
  - el tope por reloj;
  - lo mal pedido;
  - que solo lee;
  - que nada queda.
- **`pruebas/conta/c16-volumen.sh`**: corre con 3,647 asientos. La mediana
  da 860 ms y el peor caso 1,178 ms. La meta es 1 s de mediana y 2 s el
  peor caso.
- **La pantalla** (`js/conta.js`, `css/conta.css`): arriba van
  «Personalizar» (esconder tarjetas) y «Privacidad» (tapa todos los montos).
  Las dos se guardan en el navegador de quien mira. Debajo:
  - Las acciones rápidas con su contador: Crear una factura, Revisar la
    Bandeja, Conciliar, Pedir un pago en línea, Cerrar el mes y Estados
    financieros.
  - «Qué atender».
  - 14 tarjetas, cada una con su gráfica en SVG, su tabla «Ver los números»
    y su enlace a la página de donde sale:
    - Embudo de cobro (no pagado → cobrado → depositado).
    - Bancos y tarjetas.
    - Resultados (con su período).
    - Gastos por categoría.
    - Flujo de caja (con la caja de hoy y la proyección marcada como tal).
    - Facturas.
    - Ventas.
    - Por cobrar y Por pagar, por antigüedad.
    - Conexiones.
    - Cobros en línea.
    - Use tax (DR-15).
    - Préstamos.
    - Obras.

  Si la app nueva llega antes de pegar c16, sale la portada de siempre con
  una línea que dice qué pegar.
- **Las pruebas de la pantalla:** en `pruebas/conta/pantalla.js` hay 118
  comprobaciones del tablero. Corren contra una base simulada sacada del
  banco: `f16-capturar.js` y `f16-semilla.sql`, todo «ZZ…», guardado en
  `pantalla-f16.json`.

La pantalla no suma dinero: cada cifra es la de la base. Resultados, gastos
y ventas salen del libro con el mapeo de c4, y las pruebas los atan a
`v_resultados` al centavo. Por cobrar y por pagar salen de las partidas de
la antigüedad de c4, así que dicen lo mismo que Estados. La caja sale de
`v_flujo_real_por_mes`, igual que Estados → Flujo de caja. Antes del
30-sep-2026 no se pinta nada: eso vive en QuickBooks.

Quién lo hizo: Opus 5.5 en la base, la pantalla, la verificación, la
revisión de cada número y los arreglos (el tablero solo lee el libro). Fable
en la revisión final. Esa revisión encontró y arregló siete cosas, cada una
con su prueba de antes y después:

- la caja «hasta hoy» que era el mes entero;
- un total «según el banco» que sumaba saldos de días distintos;
- lo cobrado contado el día que Stripe cambió de estado;
- lo devuelto de cobros de antes, restado de lo cobrado;
- las tablas que se salían de la pantalla del teléfono;
- montos sin «$» a la vista con Privacidad puesta;
- la deuda de la nómina en negativo entre el cargo de Gusto y el día de
  pago.

## La nómina en el tablero (14-nov, Fase 11c)

Lo que el 13-nov quedó abierto. `c16-tablero.sql` pasa a la marca
2026111403: 66 funciones (ninguna SECURITY DEFINER, sin tablas ni vistas) y
65 pruebas.

- **La tarjeta «Nómina»** (la 16): la última nómina y la próxima, lo que se
  debe de ella según el libro y cuándo sale de la caja, los cargos de Gusto
  que esperan, las nóminas por postear, lo que costó cada mes y la bolsa del
  burden. **La acción rápida «Nómina»**, con su número. Lo suyo en «Qué
  atender».
- **La proyección de la caja** resta lo que el libro dice que se debe de la
  nómina: lo de una nómina ya posteada, su día de pago; lo demás, hoy.
- **El código del teléfono.** Lo de cada nómina (sus totales, cuántas
  personas, las por postear) solo llega con el código; sin él la tarjeta
  dice «con el código del teléfono», nunca un cero. Qué más se ve sin el
  código lo decide un solo sitio, `fn_tablero_nomina_criterio()`: «libro»
  (de fábrica) o «codigo».
- **Sin c15**, todo como antes: la tarjeta dice que la nómina no está
  pegada y su acción sale apagada. Con la app nueva y el c16 de antes, la
  tarjeta dice qué pegar.
- **Lo que arregló la verificación** (cada cosa con su prueba de antes y
  después):
  - Cuándo sale lo que se debe: lo que Gusto ya cobró se le quita a la
    nómina que pagó, no a lo más viejo de la cuenta. Con un cheque de papel
    sin cobrar de una nómina anterior, la portada mandaba esa deuda al día
    de pago de la siguiente.
  - Las vacaciones devengadas (2215) y lo demás del renglón «nómina por
    pagar» que ninguna nómina paga no cuentan en lo que se debe de la
    nómina ni salen de la caja hoy: van aparte, dichas.
  - La portada ya no arma la propuesta de cada cargo de Gusto para
    contarlos: lee dos lecturas ligeras de c15.
  - Gastos, con el criterio «codigo», dice una sola vez que las cuentas de
    la nómina van tapadas, y que van enteras.
  - La prueba 10 daba un rojo falso el último día de un mes de 30 que sigue
    a uno de 31.
- **La pantalla** (`js/conta.js`): la tarjeta, la acción, «Qué atender», la
  columna «Nómina» de la proyección y lo que va aparte, con las palabras de
  la base. Las bases simuladas (`pantalla-f16.json`, `-f12.json` y
  `-f15.json`) se sacaron otra vez del banco con las capas de hoy.

## Las semanas que cubre el dinero, la marca del libro y más margen (9-dic)

Tres puntos de `PENDIENTES.md`: C-D8, C-D7 y C-F22. `c16-tablero.sql` pasa a
la marca **2026120901**: 67 funciones (una más; ninguna SECURITY DEFINER, sin
tablas, vistas ni índices), 17 tarjetas y 69 pruebas. Se pega entero encima
del que haya, como siempre. La pantalla nueva funciona también con el c16 del
14-nov: solo que la franja de las semanas no sale hasta pegar el nuevo.

### C-D8 · «Con lo que tienes hoy en el banco cubres unas 5 semanas de gastos»

Una franja debajo de las acciones rápidas, con la frase de la base y un
«¿Por qué?» plegado: el porqué con sus cifras, lo que hay que saber y lo que
salió semana por semana. La pantalla no divide nada: todo lo dice
`fn_tablero_cobertura` (la tarjeta `cobertura` de `fn_tablero`).

Lo que se decidió, y por qué:

- **El dinero** es el efectivo **del libro** a hoy: el banco, la reserva de
  impuestos, lo de Stripe que todavía no llega y la caja chica. Es la «caja
  de hoy» de la tarjeta del flujo de caja, al centavo (la prueba 66 lo
  compara). No es lo que dice el banco: la portada ya enseña el libro.
- **El gasto de una semana** es el promedio de lo que **salió** de esas
  cuentas en las últimas **8 semanas completas**, de lunes a domingo. La
  última termina el domingo anterior a hoy: la semana en curso no cuenta.
- **Qué cuenta:** los gastos y costos pagados del banco, los pagos a
  proveedores, el pago de las tarjetas (ahí salen de la caja las compras
  hechas con ellas), la nómina, los impuestos, los intereses y una compra de
  equipo pagada del banco.
- **Qué no cuenta:** los retiros del dueño y lo demás de capital; el capital
  de los préstamos y de la línea de crédito; los traspasos entre cuentas de
  efectivo (ni salen); lo que sale hacia una cuenta por cobrar (un cheque de
  un cliente que rebota, un depósito de Stripe en camino); y un asiento
  reversado con su reverso.
- **Sin datos, sin número.** Con menos de 4 semanas completas de libro, sin
  la apertura en el libro (no se sabe cuánto dinero hay), sin ningún gasto en
  esas semanas o sin dinero, la franja dice por qué en llano y no escribe
  ninguna cifra.
- **La frase dice las semanas enteras, hacia abajo** («unas 5» con 5.8). La
  base trae además el número con un decimal.
- **Con el libro atrasado, tampoco hay número** (estado `sin_al_dia`; de la
  revisión del mismo 9-dic). Un promedio sacado de un libro que no está al
  día sale bajo y las semanas, infladas: con el libro parado dos meses la
  frase llegaba a decir «más de dos años». Es justo como va a estar
  producción al empezar. No hay número si pasa una de estas tres cosas, y la
  frase dice cuál y qué hacer:
  - la mitad o más de las semanas no tienen ningún gasto registrado;
  - las dos últimas semanas no tienen ninguno (el libro se paró);
  - los cargos que esperan en la Bandeja con fecha de esas semanas pasan del
    10 % del gasto registrado.
- **Con número, pero con un aviso a la vista.** Por debajo de esos topes (una
  semana suelta sin gastos, o unos pocos cargos esperando en la Bandeja) hay
  número, y la base manda un `aviso` que la pantalla pone **debajo de la
  frase, fuera de «¿Por qué?»**, con el botón «Abrir la Bandeja»: «Ojo, puede
  ser menos: en la Bandeja esperan 7 cargos de las últimas 8 semanas por
  $2,115.26 que todavía no están en el libro.»
- **Lo que no puede saber:** si un banco no se importó, sus cargos no están
  ni en el libro ni en la Bandeja. De eso solo avisan las semanas sin ningún
  gasto.
- **Las notas del porqué:** si el libro tiene menos de 8 semanas completas,
  con cuántas se hizo el promedio; y si más de la mitad de lo que salió fue
  en una sola semana, cuál («si fue un pago de una vez, el dinero cubre
  más»).
- **Es un promedio de lo que ya pasó**, no una proyección: no sabe de un pago
  grande que viene. Eso lo enseña la proyección del flujo de caja.

### C-D7 · La marca del libro

La primera cosa de la portada, con el tablero y sin él. No se esconde con
«Personalizar». Lleva su palabra y su icono, no solo el color:

- **«Libro sano»** (verde): la ronda de **hoy** encontró en verde los
  controles del libro y nada de la portada está en rojo. Dice a qué hora se
  miró: «Revisado hoy a las 6:45».
- **«En rojo»**: algo no cuadra. Su botón «Ver qué está en rojo» lleva a lo
  que está en rojo: su aviso en «Qué atender» (señalado, con el foco en el
  botón de su página) o su tarjeta.
- **«Sin revisar hoy»** (ámbar): nada en rojo, pero la ronda de hoy no ha
  corrido (antes de las 6:45, o `pg_cron` apagado). Dice cuándo fue la última
  y ofrece **«Revisar ahora»**, que corre los controles del libro en el
  momento y vale para hoy.

De dónde sale, sin pedirle nada nuevo a la base al abrir:

- **Los controles del libro** (`fn_verificar_cadena` de c2: la cadena, la
  numeración, las guardas y los permisos) los corre la ronda de cada mañana
  (c9) y los guarda. Son sus filas «libro: …» de `v_ronda_ultima`, que la
  portada ya leía para «Qué atender». Correrlos al abrir costaría 0.4 s con
  un año de libro; por eso solo se corren con «Revisar ahora».
- **Los de la portada** son los que esta página comprueba al abrirse: el
  control del banco, el recibo que llegó tarde (un gasto dos veces en el
  libro), los cuadres de Stripe y de la IA, y el cuadre con el libro de las
  tarjetas que lo traen (el embudo, por cobrar, por pagar y la caja).
- **Lo que pide atención sin ser un control roto** no pone la marca en rojo:
  los movimientos viejos de la Bandeja, el código del teléfono, lo que
  detiene el cierre. Sigue en «Qué atender», como antes.
- En «Qué atender», un control del libro en rojo va ahora el primero de la
  ronda y siempre a la vista.
- **Si la revisión de la ronda falló entera** (c9 escribe entonces una sola
  fila, «revisión: <período>», en rojo, sin las del libro), la marca se pone
  en rojo: nadie miró el libro. «Revisar ahora» no la quita, porque solo
  corre los controles del libro.

Límites, dichos: la marca está en la portada, no en las demás páginas de
Contabilidad (C-D7 pide «siempre visible»: queda pendiente, abajo). Si la
ronda corre un día en que el mes en curso no existe en `periodos`, no revisa
ningún período y no escribe las filas «libro: …»: la marca se queda en «Sin
revisar hoy» y «Revisar ahora» lo remedia a mano (para cubrirlo, la ronda
tendría que traer el control del libro en sus filas globales: eso es de
`c9-cierre.sql`). El cuadre de una tarjeta escondida con «Personalizar» no se
mira (la base no la calcula). Los controles de la mano de obra (c10) siguen
en «Qué atender» y no cuentan en la marca.

### C-F22 · Más margen de tiempo, sin cambiar lo que se enseña

Medido con `pruebas/conta/c16-volumen.sh` sobre el mismo libro (3,456
asientos), el antes y el después seguidos, dos veces, el 9-dic:

| | Antes | Después |
|---|---|---|
| Lo que espera la portada por su tablero | 633 y 655 ms (una llamada) | 330 y 385 ms (dos mitades a la vez) |
| La pasada entera de `fn_tablero`, cada una en su conexión | 633 y 655 ms (16 tarjetas) | 618 y 671 ms (17 tarjetas) |
| La pasada entera, en la misma conexión | 488 y 556 ms | 486 y 482 ms |
| Las demás lecturas de la portada | 7 viajes en fila tras el banco | a la vez que el banco |

Dicho claro: la pasada entera de la base queda donde estaba. Lo ganado al
leer una vez (unos 35 ms) se lo lleva la tarjeta nueva (unos 20 ms), y el
banco de pruebas, con otras sesiones, baila 50 ms. El margen lo gana la
portada: espera la mitad.

Qué se hizo:

- **En la base, calcular una vez.** El mapeo de las cuentas de c4 se leía 13
  veces en cada pasada; ahora, una (`fn_tablero` lo deja apuntado mientras
  dura su llamada y lo borra al terminar). Lo de Stripe leía seis veces la
  misma vista; ahora, una. Las cifras son las mismas y las pruebas de antes
  lo siguen comprobando.
- **En la pantalla, pedir a la vez.** Al abrir la portada el tablero se pide
  en dos mitades que corren al mismo tiempo. Una lleva lo que usa las
  partidas por cobrar y por pagar y lo que sale del libro por fechas; la
  otra, lo demás. No repiten lo que la base lee una vez por llamada, y pedir
  tarjetas sueltas da lo mismo que el tablero entero (`f16-capturar.js` lo
  comprueba con esas dos listas). Las otras lecturas de la portada (las
  conexiones, los controles de Stripe y de la IA, la ronda y la mano de
  obra) ya no van en fila detrás del control del banco. Nada se pinta hasta
  que el control del banco pasa, como siempre.
- **No se añadieron índices.** La capa no tiene tablas, y lo que pesa no se
  arregla con uno.

Lo que queda, que no es de esta capa:

- Las policies de `recibos`, `facturas` y `cuentas` llaman a `es_dueno()`
  fila por fila: unas 8,500 llamadas y 80 ms de cada pasada. Envuelta en
  `(select es_dueno())` se evaluaría una vez por consulta. Es de Operaciones.
- Las dos antigüedades de c4 (por pagar, 85 ms; por cobrar, 40 ms) y su flujo
  de caja por mes (50 ms solo en planear la vista).

Las pruebas: `c16-pruebas.sql` (69 filas; de la 66 a la 69 son nuevas; la 69
es la del libro atrasado),
`c16-volumen.sh` (mide además las dos mitades a la vez y dice el tiempo en
caliente) y `pantalla.js` (con `SOLO=f16` corre solo el tablero: las semanas,
la marca y los tiempos con la base tardando 300 ms en cada viaje).

## ▶ Lo que queda

- **La nómina sin el código del teléfono: «libro» o «codigo».** Lo decide
  Edgar. Con «codigo», la tarjeta de gastos esconde enteras las cuentas de
  la nómina (también lo que tengan que no sea de Gusto).
- **Para decidir** (están en la cabecera de c16, y ninguna frena nada):
  - Los términos de las facturas de QuickBooks: se toman de Facturas →
    Ajustes.
  - La regla del WIP en ventas y resultados (con el CPA).
  - Cómo proyectar lo vencido.
- **El tema oscuro.** La app entera no tiene tema oscuro: con el teléfono
  en oscuro se ve igual que en claro. Sería trabajo de `css/styles.css`,
  que es compartido.
- **El rendimiento.** Desde el 9-dic (C-F22) la portada tiene su tablero en
  un tercio de la meta de 1 s. Lo que queda por ganar no es de esta capa:
  está en el apartado del 9-dic.
- **Las semanas que cubre el dinero** (C-D8): si Edgar prefiere otro número
  de semanas que 8, o restar lo que se debe en las tarjetas, se cambia en
  `fn_tablero_cobertura`.
- **Las semanas, los topes del libro atrasado:** la mitad de las semanas sin
  gasto, las dos últimas, y el 10 % en la Bandeja. Son constantes de
  `fn_tablero_cobertura`.
- **▶ La marca del libro en todas las páginas** (C-D7 pide «siempre
  visible» y hoy solo está en la portada). Pendiente para quien tenga la
  cabecera de Contabilidad: la misma marca, en chico, en `cabPagina`
  (`saludDeHoy` ya da el estado; hace falta leer la ronda fuera de la
  portada).
- **▶ La ronda sin período** no escribe los controles del libro (arriba, en
  los límites de la marca). Es de `c9-cierre.sql`.
- **▶ `pruebas/conta/README.md`, pasos 34 y 35**, sin poner al día (lo edita
  quien integre): marca 2026120901, 67 funciones, «17 tarjetas: 17
  contestan», 69 filas, y la 67 y la 69 entre las omitidas mientras la
  apertura no esté en el libro.
