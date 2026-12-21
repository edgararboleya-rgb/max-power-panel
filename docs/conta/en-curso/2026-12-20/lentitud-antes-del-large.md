# La lentitud: los números de antes de probar el servidor Large

Tomados en producción el 20-dic-2026 a las 8:47 pm (hora de Florida), solo leyendo, con el servidor en tamaño Nano (medio GB de memoria; la pantalla de Supabase lo confirmó esa noche, yo lo tenía por Micro) y el lote 3 ya pegado. Sirven para comparar después de la prueba del tamaño Large. No traen datos del negocio: son tiempos.

De `extensions.pg_stat_statements`, las lecturas que hace Contabilidad por la API. «Acumulado» es desde que la base empezó a contar; «últimas dos aperturas» son las de Edgar entre las 8:37 y las 8:47 pm, ya con el control nuevo.

| Lectura | queryid | Llamadas | Acumulado (ms) | Media (ms) | La más rápida (ms) | Últimas dos aperturas, media (ms) |
|---|---|---|---|---|---|---|
| fn_banco_control | -7880388394695740887 | 103 | 181205 | 1759 | 59 | 2060 |
| v_contador_bandeja | -1667560449270390234 | 70 | 158871 | 2270 | 318 | 1227 |
| v_jornal_pendientes | 7322827499391199822 | 59 | 144072 | 2442 | 503 | 859 |
| fn_bandeja_leer | 5610224305656836606 | 68 | 134862 | 1983 | 121 | 1341 |
| v_jornal_control | 3044923492079530294 | 65 | 57071 | 878 | 131 | 327 |
| v_contador_estado | -2912835561220384098 | 70 | 35004 | 500 | 51 | 156 |
| v_contador_control | -5095364860345303840 | 79 | 28223 | 357 | 26 | 72 |
| v_banco_bandeja | -4634887503565600527 | 69 | 21486 | 311 | 11 | 21 |
| fn_estados_control | 2230639376420366039 | 16 | 14610 | 913 | 443 | sin llamadas |
| v_banco_saldos | -2541004314952430508 | 54 | 12465 | 231 | 16 | 130 |
| fn_jornal_solo | -3282865567131941732 | 14 | 11452 | 818 | 351 | 703 |
| fn_tablero | -4594133363883675024 | 4 | 9544 | 2386 | 349 | sin llamadas |
| fn_bandeja_solo | 2740029233687558513 | 11 | 5595 | 509 | 92 | 337 |
| v_margen_control | -593007257620995727 | 2 | 4469 | 2234 | 1167 | sin llamadas |
| v_stripe_estado | -8951907868209827101 | 28 | 3020 | 111 | 20 | 101 |

## Lo que se vio

- El control del banco, solo y en la misma conexión, tarda 168 ms (lo midió su archivo al pegarse). Dentro de la app tardó 2,060 ms de media.
- Las conexiones de la API (PostgREST 14.5) tenían entre 1 y 44 segundos de vida, con el servidor encendido desde agosto: se cierran al poco de quedar sin uso y cada apertura empieza en frío. La base contaba 342,810 sesiones desde el 24-jul.
- Ajustes que tenía la base (tamaño Nano): `shared_buffers` 224 MB, `work_mem` 2 MB, `max_connections` 60. El rol de la app corta cada lectura a los 8 s.
- A las 8:33 pm, al vencer la sesión, la app cargó todas sus tablas dos veces en 3 segundos (unas 190 lecturas en un minuto) y abrió la Bandeja dos veces.

## Cómo comparar después

Con la misma consulta sobre `pg_stat_statements` y estos `queryid`: la media nueva de cada lectura es (acumulado de ahora − acumulado de la tabla) / (llamadas de ahora − llamadas de la tabla). Si el cambio de tamaño reinició la cuenta, la media nueva es la que salga directamente. Leer solo cuando Edgar no esté usando la app.

## El cambio

Edgar pasó el servidor a Large el 20-dic a las 9:06 pm (hora de Florida). Comprobado solo leyendo: la base arrancó a esa hora con `shared_buffers` 2 GB, `work_mem` 12 MB y `max_connections` 160; las marcas del banco y de la Bandeja, las mismas; ningún dato cambió por el reinicio. La cuenta de lecturas no se reinició. Entre la tabla de arriba y el cambio hubo unas pocas llamadas más con el Nano (el control pasó de 103 a 105), así que al comparar pesan muy poco.

## La primera apertura con el Large (20-dic, 9:09 pm)

Medido en los registros de la API (`edge_logs`, el tiempo que tarda el servidor en contestar cada lectura, `response.origin_time`), que separan bien un servidor del otro. Solo leyendo.

| Apertura | Servidor | Lecturas | Tiempo del servidor sumado | La más lenta | Más de 2 s | Errores |
|---|---|---|---|---|---|---|
| 8:33 pm (la sesión había vencido) | Nano | 113 | 77.8 s | 5.2 s | 9 | 0 |
| 8:46 a 8:48 pm | Nano | 133 | 202 s | 12.0 s | 25 | 2 |
| 9:00 a 9:01 pm | Nano | 66 | 69.4 s | 2.3 s | 13 | 0 |
| 9:09 pm | Large | 69 | 14.8 s | 1.5 s | 0 | 0 |

Las lecturas de Contabilidad, media con el Nano → con el Large: el control del banco 3,356 → 190 ms; las propuestas de la IA de la Bandeja 2,903 → 195; los pendientes de la cuadrilla 3,183 → 344; el control de la cuadrilla 2,989 → 127; las tarjetas de la Bandeja 1,665 → 642; el estado de la IA 2,239 → 132; el estado de Stripe 2,502 → 132. Las tablas de Operaciones, de 0.7 a 1.2 s → de 0.1 a 0.3 s.

Los dos errores del Nano (8:48 pm) fueron cortes por tiempo: una respuesta por grupo en la Bandeja (`fn_bandeja_grupo`, 12 s) y el control de la cuadrilla (10 s). Una respuesta cortada no deja nada a medias: entra entera o no entra.

Con el Large la apertura no cargó todo dos veces (la sesión no había vencido); solo se repiten `proyectos` y `perfiles` (3 veces) y `facturas` (2).

## Para comparar el jueves

Con los mismos registros: lecturas por apertura, tiempo sumado, la más lenta y cuántas pasan de 2 s, separando por la hora de cada cambio de tamaño. Ojo al bajar: Nano, Micro, Small y Medium tienen procesadores compartidos, y el Large, propios. El atasco del Nano tenía la forma de un procesador compartido sin fuerza (cada lectura, diez veces más lenta solo cuando llegaban juntas), así que un tamaño compartido puede ir bien un rato y frenarse en los picos. Hay que medirlo con aperturas de verdad, no con una sola.

## Decisión

El 20-dic por la noche Edgar decidió quedarse con el Large, porque las apps van a seguir creciendo. Las mediciones de arriba quedan como registro de antes y después; ya no se prueba bajar de tamaño.
