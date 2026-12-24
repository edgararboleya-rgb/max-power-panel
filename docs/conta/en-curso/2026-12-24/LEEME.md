# Un cargo que es la suma de varios gastos (C-F47, C-F48, C-F49, C-F50 y C-F46(s))

Diseñado el 24-dic-2026, después de la entrega del 23-dic. **Aquí no hay nada en producción:** es el diseño y su prototipo, probado solo en el banco de pruebas con datos inventados.

| Archivo | Qué es |
|---|---|
| `cf47-diseno.md` | El diseño entero: la regla, función por función, los textos, las pruebas y el orden de la entrega. Lo revisó alguien que no lo escribió: 12 hallazgos, los 12 aceptados y ya corregidos (apartado 18) |
| `cf47-prototipo.tar.gz` | El prototipo que corre: `cambios/` (cada función, contra la de hoy), `sql/` (los guiones de cada caso), `previa/` (la consulta previa). Donde el diseño habla de la carpeta `cf47/final`, es lo que hay aquí dentro |

**Lo que hace, en llano**

- Si dos o más gastos sueltos de la misma compra suman un cargo al centavo, la Bandeja lo propone y se confirma con un toque. Nunca entra solo.
- Si un cargo ya se registró a mano y después llegan las fotos de sus gastos, ese dinero ya no puede entrar dos veces: la foto espera a que se conteste.
- La misma factura anotada entera y además por partes se pregunta una vez, y entra un solo lado.
- «Es otra compra» descarta solo lo que la tarjeta enseñó, y lo que se dijo que no es, el banco no lo vuelve a casar solo.
- Un recibo casa solo si el banco nombra a su comercio; si no, se pregunta una vez y se recuerda.

**Lo que se fijó antes de construir**

- Marca nueva de las tres capas: **2026122401**. App: **v330** (casco v237), que se publica **antes** de pegar.
- Va **después** de las tres pegadas del 23-dic. Se para si faltan.
- Se construye con las cuatro respuestas recomendadas del apartado 16. Si se contesta otra cosa, ahí dice qué cambia.
