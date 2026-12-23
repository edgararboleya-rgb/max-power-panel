# La tanda del 23-dic-2026 (entrega única)

Los dos diseños de esta carpeta ya están **construidos y probados en la rama**, encima de C-F43 (la regla de los gastos sin foto) y con sus dos retoques. Todo va a producción en **una sola sentada**. Nada de esto está en producción todavía: hoy producción tiene los puentes en la marca 2026120901, el banco en la 2026121801 y la Bandeja en la 2026121803.

## Qué es la tanda

- **C-F43**: el cargo pendiente del banco que cuadra exacto con un gasto anotado en Operaciones sin foto entra al libro con ese gasto (su cuenta, su obra y su CO). Entra solo únicamente el caso sin dudas; lo demás se pregunta en su tarjeta, que dice por qué.
- **C-F44** (`cf44-diseno.md`): el gasto sin foto cuyo cargo YA estaba registrado se une a ese registro sin tocar el libro: solo, si dicen lo mismo; con su aviso, si algo difiere. Y el aviso «le falta un dato» dice cuál.
- **C-F45** (`cf45-diseno.md`): «Es mío, no de la empresa» en la tarjeta de un depósito, que lo deja registrado ahí mismo con su explicación; el siguiente depósito de la misma persona sale propuesto. Y la etiqueta «obra:» de la tarjeta dice la obra de lo que la tarjeta propone.

Las tres capas quedan con la misma marca: **2026122301** (c3, c6 y c17). Los diseños son la especificación; donde el código y el diseño no coinciden, lo dice `pruebas/conta/README.md` en el apartado de cada uno («Queda dicho»). Sus números de línea ya no valen: se busca por nombre de función. Los dos mencionan nombres de archivo que no llegaron a existir o que ya no están (`2026-12-23-gasto-ya-registrado.sql`, `2026-12-20-gasto-sin-foto.sql`): lo que se pega es lo de abajo.

## Qué se pega, y en qué orden

En el SQL Editor de Supabase, cada archivo **entero**, en una pestaña vacía, y **Run**; mejor con la app cerrada. Producción tiene que tener ya pegado `2026-12-20-control-rapido.sql` (si falta, el paso 1 se para y lo dice, sin tocar nada).

| Orden | Archivo | Tamaño | md5 |
|---|---|---|---|
| 1 | `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql` | 286.433 bytes | `6c43c5c21c80e66409e0f2db7c4e4579` |
| 2 | `docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-2de2.sql` | 468.778 bytes | `23e109bd0b0c5bd73a72a51b05a1e21a` |
| 3 | El archivo privado de los dos depósitos | (no está en este repositorio: lo prepara otra persona y se entrega aparte) | |
| 4 | Publicar la app de hoy (`js/conta.js` y el número de versión) | | |

- **Por qué el arreglo va en dos partes.** Se midió: lo que se copia tal cual de las capas (las 50 funciones con sus permisos y comentarios) ya suma 646.237 bytes, y con las comprobaciones una sola pieza pasaría de 690.000; un pegado tiene que quedar por debajo de 650.000. La primera parte pone los puentes y el banco (c3 y c6); la segunda, la Bandeja (c17).
- **Lo que hay que VER para seguir.** Después del primer archivo, 7 filas que empiezan por «ok:»; después del segundo, 10. Solo con eso se sigue. Cualquier otra cosa es parar y avisar: un «Success» sin filas, una fila que empieza por «NO:», un error en inglés. Un error en español empieza por «… NO se aplicó, no se tocó nada: …» y dice él mismo qué hacer.
- **Si sale un error en inglés que empieza por «canceling statement»**, no se aplicó nada: la base cortó el pegado. Se espera un minuto y se pega ese archivo otra vez, entero; si vuelve a salir, se avisa.
- **Cada parte es una sola orden: entra entera o no entra.** Todo va dentro de un solo bloque (lo que mira antes de tocar nada, lo nuevo, las marcas —que van después de todo lo nuevo—, los sellos y la comprobación del final), y detrás solo va la consulta que enseña las filas. Lo que el bloque encuentra mal, y lo que le falle mientras corre (la base ocupada, el tiempo del editor, algo que nadie esperaba), lo dice en español y no deja nada puesto. La segunda no entra si falta la primera, ni si la tabla nueva de la primera ya no está como ella la deja. Pegar cualquiera otra vez no cambia nada: dice «ya tenía».
- **Si al editor le llega el texto cortado** (solo el principio, hasta donde sea), tampoco queda nada a medias. Casi siempre la base lo rechaza entero con un error de sintaxis, en inglés, y no pone nada. Si el corte cae justo entre el bloque y la consulta del final, la parte entra entera y no enseña filas. Y si solo llegó la cabecera (los comentarios), no entra nada y tampoco hay filas. En los tres casos se avisa, y lo que sigue es pegar el archivo otra vez, entero: o entra, o dice «ya tenía»; y enseña sus filas.
- **Si el editor se queda sin contestar** o se cierra a media corrida, se pega esa parte otra vez: o dice «ya tenía» (había entrado entera) o entra. No queda a medias.
- **Entre la primera y la segunda** la app funciona como antes de pegar nada: la Bandeja sigue siendo la de antes y nada de lo nuevo se usa. No queda nada a medias, pero no se deja así: la segunda va enseguida.
- **El arreglo no registra ni une nada.** Lo que entra solo y lo que se reconoce solo pasa después, en las pasadas de la Bandeja: al abrirla, o con la tarea de la base, que corre sola dos veces al día. Unos cargos dejan paso a otros, así que no todo entra en la primera pasada.
- **La app se publica en la misma sentada.** Con la base nueva y la pantalla de antes, en la tarjeta de un cargo con su gasto hay botones que la base no obedece o que contestan que la opción ya no está, y «Es mío» en un depósito se registra con el texto de antes; nada se registra mal, pero no es para dejarlo así. Con la pantalla nueva y la base de antes no cambia nada. (Probado en su día: `pruebas/conta/README.md`, «El orden de publicar» en C-F43 y «La pantalla publicada con la base de hoy» en C-F45.) El archivo privado de los dos depósitos va después de las dos partes.

## Antes de pegar nada: dos consultas que solo leen

Para quien lleva la app. Cada una es UNA consulta, para la base de ANTES del arreglo; no cambia nada y se puede correr las veces que haga falta.

| Archivo | Tamaño | md5 | Qué dice |
|---|---|---|---|
| `docs/conta/consultas/2026-12-23-gasto-sin-foto-previa.sql` | 39.632 bytes | `fef3675a7615ac01eafde430bcde3a03` | Cada cargo pendiente que cuadra con un gasto sin foto: «entra solo» (y en qué pasada) o «espera tu «Así es»», con su porqué |
| `docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql` | 21.617 bytes | `00c267ce8b27de3ee242a6195064db07` | Cada gasto sin foto cuyo cargo ya está registrado: `se_reconoce_solo` o el motivo de su aviso, con lo que difiere |

Lo que anuncian es lo que después hace la Bandeja, mientras no cambien los datos ni frene la puerta del banco.

## Lo que se quitó

`docs/conta/arreglos/2026-12-20-gasto-sin-foto.sql` y `docs/conta/consultas/2026-12-20-gasto-sin-foto-previa.sql`: nunca se pegaron (llevaban las capas a la marca 2026122001, que no fue a producción) y los sustituye lo de arriba.

## Dónde está cada cosa

- Las capas y sus pruebas: `docs/conta/c3-puentes.sql`, `docs/conta/c6-banco.sql` (y sus tres partes), `docs/conta/c17-bandeja.sql`; `c3-pruebas.sql`, `c6-pruebas.sql` y `c17-pruebas.sql`.
- Las dos partes del arreglo no se editan a mano: las hace `pruebas/conta/arreglo-23dic.py` con las capas de hoy (`python3 pruebas/conta/arreglo-23dic.py`); con `--comprobar` no escribe nada y dice si las dos que hay son las que salen de las capas. Después de cambiar una capa se rehacen, se vuelven a probar en el banco de pruebas y se ponen aquí su tamaño y su md5 nuevos.
- La pantalla: `js/conta.js`, con `pruebas/conta/pantalla.js` y sus capturas.
- Cómo se probó todo, y cómo repetirlo: `pruebas/conta/README.md`, en «C-F43», «C-F44», «C-F45» y «La tanda del 23-dic: el arreglo en dos partes y sus dos consultas previas».
- El orden de la entrega y lo que falta decidir: `PENDIENTES.md`.
