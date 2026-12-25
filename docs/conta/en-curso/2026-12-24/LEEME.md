# Un cargo que es la suma de varios gastos (C-F47, C-F48, C-F49, C-F50 y C-F46(s))

Diseñado el 24-dic-2026, después de la entrega del 23-dic. **Nada de esto está en producción todavía.** Está construido, probado solo en el banco de pruebas con datos inventados, y listo para pegar en **un solo archivo**, después de las tres pegadas del 23-dic.

| Archivo | Qué es |
|---|---|
| `cf47-diseno.md` | El diseño entero: la regla, función por función, los textos, las pruebas y el orden de la entrega. Lo revisó alguien que no lo escribió: 12 hallazgos, los 12 aceptados y ya corregidos (apartado 18) |
| `cf47-prototipo.tar.gz` | El prototipo que corre: `cambios/` (cada función, contra la de hoy), `sql/` (los guiones de cada caso), `previa/` (la consulta previa). Donde el diseño habla de la carpeta `cf47/final`, es lo que hay aquí dentro |

**Ya está construido** en `c3-puentes.sql`, `c6-banco.sql`, `c17-bandeja.sql` y `js/conta.js`. El diseño no se rehízo después: en la revisión del cierre cambiaron textos y algunos casos, y manda lo que dicen las capas, sus pruebas y `pruebas/conta/README.md` («El cargo que es la suma de varios gastos»).

## Lo que hace, en llano

- Si dos o más gastos sueltos de la misma compra suman un cargo al centavo, la Bandeja lo propone y se confirma con un toque. Nunca entra solo.
- Si un cargo ya se registró a mano y después llegan las fotos de sus gastos, ese dinero ya no puede entrar dos veces: la foto espera a que se conteste.
- La misma factura anotada entera y además por partes se pregunta una vez, y entra un solo lado. Si no es la misma (tres compras con el mismo número, y una suma justo lo que las otras dos), se dice con un botón, «Son 3 gastos distintos», y entra cada una; no se vuelve a preguntar mientras no cambie ninguno de esos gastos (si se anula uno, le corrigen el total o llega otra parte, se pregunta otra vez). **Con una excepción:** si la entera ya está en el libro y una de sus partes llega con foto cuando la otra todavía no está anotada, esa parte también entra (con una sola no hay nada que sumar). Al anotar la otra, sale arriba en la Bandeja, en rojo (el cuadre 28), con la tienda, el número y los montos; si es una sola compra, se arregla anulando en Operaciones el lado que no vale, y si no, con ese botón.
- «Es otra compra» descarta solo lo que la tarjeta enseñó, y lo que se dijo que no es, el banco no lo vuelve a casar solo.
- Un recibo casa solo si el banco nombra a su comercio; si no, se pregunta una vez y se recuerda.

## El orden de la entrega

| Orden | Qué | Tamaño | md5 |
|---|---|---|---|
| 1 | **Las tres pegadas del 23-dic**, si faltan: 25-1 y 25-2 (`2026-12-23-bandeja-gastos-y-depositos-1de2.sql` y `-2de2.sql`) y el archivo privado de los dos depósitos. Sin 25-1 y 25-2 este no entra, y lo dice. El privado va antes por orden; este archivo no lo necesita | | |
| 2 | **La consulta previa**, después de tocar «Casar otra vez»: `docs/conta/consultas/2026-12-24-cargo-de-varios-gastos-previa.sql`. Solo lee. Se miran las filas 0, 2, 3 y 6 (su cabecera dice qué significa cada una, y qué hacer si con miles de gastos sin foto tarda demasiado). **Si la fila «3 resumen» pasa del 20 %, no se pega todavía** | 39.293 bytes | `4d2c3ec35b4105542f3fd2b3118b6892` |
| 3 | **Publicar la app v330** (`js/conta.js`, `css/conta.css` y el número de versión), ANTES de pegar. **Hecho el 25-dic** (casco v237), comprobado en la página pública | | |
| 3 bis | En cada teléfono, iPad y computadora, ver **«Versión 330»** (tocando el círculo con las iniciales). Si dice 329, cerrarla del todo y abrirla otra vez | | |
| 4 | Pegar **`docs/conta/arreglos/2026-12-24-cargo-de-varios-gastos.sql`**, entero, en una pestaña vacía del SQL Editor, y Run; con la app cerrada y sin nadie anotando gastos | 612.616 bytes | `ca0ab4b92df9b7d0cbca47fecb984597` |
| 5 | En la app, en la misma sentada, **«Casar otra vez»**, arriba en la Bandeja | | |
| 6 | **Mirar**: contestar lo que salga arriba en la Bandeja, y (quien lleva la app, solo leyendo) `select * from fn_bandeja_control() where not ok;` | | |

- **Por qué la app va antes.** Con la app de antes y la base nueva, la franja de arriba diría «Hoy cada compra está una sola vez en el libro» encima de un aviso que dice que está dos.
- **Que nadie esté anotando gastos en Operaciones mientras se pega.** La tabla de recibos se queda parada desde que cambia su disparador hasta que acaba el pegado, de la mitad a dos tercios de lo que tarda (en el banco, 0,7 s de 1,4, y 5,1 s de 8,0 con el libro muy cargado; Supabase es más lento). Quien guarde un gasto en ese momento espera, y si es mucho le sale un error: que mire si quedó y, si no, lo anote otra vez.
- **Cuándo no pegar:** de 5:55 a 6:50 de la mañana ni de 3:45 a 4:05 de la tarde, hora de Miami (la base trabaja sola; la tabla de horas está en `../2026-12-23/LEEME.md`).

## Lo que hay que VER para seguir

**8 filas, todas empezando por «ok:».** Pegado otra vez, las mismas 8, y la primera dice «ok: ya tenía este arreglo…».

- La **6** dice cuántos cargos son HOY la suma de varios gastos, cuántos de los ya registrados a mano, y si hay dinero dos veces y cuánto. La **7**, cuántas facturas están enteras y además por partes, y cuáles entraron ya por los dos lados. Tienen que ser las mismas que en la consulta previa, si entre tanto no llegó ningún gasto ni ningún cargo.
- **Los cuadres nuevos 27 y 28 en rojo no detienen el pegado**: es dinero que ya estaba dos veces y ahora se ve. **Pero sí detienen el cierre del mes** (su fila 184) hasta que se arreglen.
- **El 28 sale también arriba en la Bandeja, en rojo**, con cada factura (hasta tres, y «y N más»): la tienda, el número como se escribió, cada monto con su obra, y qué lado sobra si uno de los dos ya tiene su cargo del banco. Pregunta si es una sola compra: si lo es, se arregla anulando en Operaciones el lado que no vale; si son gastos distintos, con el botón que trae («Son 3 gastos distintos»), y entran los que esperaban. No frena lo demás de la Bandeja; el cierre del mes, sí.
- **Y dos avisos en amarillo, en el mismo sitio**: un lado de una factura que sobra y sigue esperando (el 69, si no lo dice ya una tarjeta o un aviso con botones), y un recibo que se quedó fuera del libro porque era igual que otro al que después le corrigieron el total (el 64).
- Un error en español empieza por «El arreglo del 24-dic… NO se aplicó, no se tocó nada: …» y dice qué hacer. **Si sale «Success» sin filas, se pega otra vez el archivo entero: él dice si ya estaba puesto.** Una fila que empieza por «NO:» o un error en inglés es parar y avisar; si el inglés empieza por «canceling statement», se espera un minuto y se pega otra vez.
- **O entra todo o nada.** Es una sola orden. Lo único que puede despistar son dos cortes que no dan error y dejan un «Success» sin filas: en los comentarios del principio (no se puso nada) y justo donde acaba el bloque (se puso todo). Se pega otra vez, entero: o entra, o dice «ya tenía».

## Un solo archivo, y no dos

El apartado 12 del diseño decía un archivo si cabía en 640.000 bytes y, si no, dos, con la Bandeja (c17) primero. Las funciones que cambian suman 943.000 bytes. **Partido como dice el diseño no funciona** (se probó): la Bandeja sola ni siquiera entra, porque su control nombra una función nueva de los puentes; y dándosela, entre una parte y la otra la Bandeja propone la suma, el banco la rechaza y las fotos entran: el dinero queda dos veces. Al revés (los puentes y el banco primero, la Bandeja después) sí aguanta: entre medias todo sigue como antes. Queda como salida si algún día hiciera falta partirlo.

Por eso va en uno, y seis funciones enormes van **por tramos**: el archivo lleva las líneas que cambian y copia las demás de la función que ya está en la base (`fn_banco_casar_interno`, `fn_banco_casar_con`, `fn_banco_control`, `fn_bandeja_hacer`, `fn_bandeja_recomendar` y `fn_bandeja_leer`). Antes mira que cada una sea la del 23-dic, por su huella y por su número de líneas, y después que haya quedado la de la capa de hoy. Si no, se niega sin tocar nada, y entonces se pegan las capas enteras. Las otras 46 van enteras. Cómo se hace y cómo se probó: `pruebas/conta/README.md`, «El archivo del 24-dic».

**Para saberlo antes de la sentada** (solo lee; con las tres pegadas del 23-dic puestas, las seis filas tienen que decir «bien»; `fn_banco_casar_interno` y `fn_banco_control` ya deberían decirlo hoy, porque las del 23-dic no las tocan). **Después de pegar el 28 esta consulta ya no vale:** dirá «NO es la del 23-dic» en las seis, y es lo normal:

```sql
select e.f as funcion,
       case when p.oid is null then 'NO ESTÁ'
            when md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> e.h then 'NO es la del 23-dic'
            when cardinality(string_to_array(replace(p.prosrc, chr(13), ''), chr(10))) <> e.n then 'los mismos textos, con otros renglones'
            else 'bien' end as como_esta
  from (values ('fn_banco_casar_interno(text,date,uuid,boolean)', '6ee7205e6ab8a00e80043d75d2cf3f9d', 1211),
               ('fn_banco_casar_con(uuid,jsonb,text)',           'cdc1c8d3bf23078ba16edfbef845fec5', 519),
               ('fn_banco_control(text,text[])',                  '604d22168c09c7338ba6a335fee14501', 1741),
               ('fn_bandeja_hacer(uuid,text,jsonb,jsonb)',        '627f72dc08933d7fb5046ec15d32637d', 638),
               ('fn_bandeja_recomendar(uuid,jsonb)',              '3eeefc7797786593e71a5b2e25fbbb95', 725),
               ('fn_bandeja_leer(jsonb)',                         '2789cdcf9cb936d769ab9a7b71904e54', 590)) as e(f, h, n)
  left join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
 order by 1;
```

## Lo que se fijó antes de construir

- Marca nueva de las tres capas: **2026122401**. App: **v330** (casco v237), que se publica **antes** de pegar.
- Va **después** de las tres pegadas del 23-dic. Se para si faltan.
- Se construye con las cuatro respuestas recomendadas del apartado 16. Si se contesta otra cosa, ahí dice qué cambia.
