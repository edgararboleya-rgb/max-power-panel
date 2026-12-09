# Operación de los libros — qué se toca y qué no cuando algo falla

Para Edgar, en llano. Es el criterio de la Fase 8 (`docs/conta/fases/f08-cierre.md`):
qué se toca y qué no cuando algo falla, cómo se restaura, qué hacer si la ronda
sale en rojo, y cómo se corrige un mes cerrado. Lo técnico está en las cabeceras
de `c2-libro.sql` (el libro) y `c9-cierre.sql` (el cierre y la ronda).

**Facturar desde la app (desde el 2 de enero de 2027): es el §8, al final.**
Cómo facturar, mandar, cobrar y anular, qué mirar el primer día y qué hacer
si algo falla. El ensayo de diciembre tiene su guía aparte:
`docs/conta/guia-ensayo-facturacion.md`.

## 1. Las tres reglas que no se negocian

1. **El libro no se edita ni se borra.** Nunca un `update` ni un `delete` sobre
   `asientos` o `asiento_lineas`, ni desde el SQL Editor. La base lo impide
   (MX003), y si alguien lo lograra por debajo de las guardas, la ronda lo
   delata (`fn_verificar_cadena`). Un asiento equivocado se **reversa**
   (`fn_reversar`, con su motivo) y se postea el bueno.
2. **Un período cerrado no se reabre.** Nunca. Ni octubre, ni la apertura, ni
   un año. Lo que faltó o estaba mal entra en el mes abierto (abajo, §5).
3. **No se corrige a mano lo que un control pinta en rojo.** Un rojo dice qué
   pasó y qué hacer; si no se entiende, se para y se avisa. Corregir «para que
   se ponga verde» sin saber por qué estaba en rojo es cómo se pierde un libro.

## 2. Qué se toca y qué no

| Si pasa esto… | Se toca | NO se toca |
|---|---|---|
| Un cargo del banco quedó mal clasificado | La Bandeja: des-casar con su motivo y clasificar bien (c6 pone el reverso y el asiento nuevo) | El asiento, a mano |
| Un ticket entró con la cuenta equivocada | El recibo (✎ en la app) o la regla de su categoría; el puente lo rehace | El asiento, a mano |
| Un asiento a mano estaba mal | `fn_reversar(id, 'motivo')` y el asiento bueno | `update asientos` |
| La depreciación del mes salió mal | Reversar ese asiento (`fn_reversar`) y volver a tocar «Postear depreciación» | `activos_depreciaciones` a mano |
| Un activo se vendió o se perdió | `fn_activo_baja` con su fecha y motivo, y el asiento de la baja a mano (Dr 1590, Cr 15xx, 4920) | Borrar el activo |
| Un control de otra capa está en rojo | Lo que dice su detalle (cada uno lo trae) | El control |
| La ronda dice «cierre guardado: 2026-10 cambió» | NADA. Restaurar (§3) y avisar | Cualquier cosa del libro |
| Un pegado (c*.sql) dio MX000 | Lo que el mensaje pide (pegar antes la capa que falta) | Nada quedó: no hay que deshacer |
| Supabase cayó o la app no abre | Esperar; los libros están en Postgres y en el export | Nada |

## 3. La restauración: el respaldo de Postgres primero

El orden es siempre el mismo:

1. **Respaldo de Postgres.** Supabase guarda respaldos diarios (o PITR, según
   el plan del proyecto; si el plan es gratuito, la Fase 8 pide un `pg_dump`
   semanal automatizado a Storage: eso lo arma Edgar en Supabase, no está en
   este repo). Restaurar es volver a un momento anterior de TODA la base: el
   libro, el banco, las conciliaciones, los cierres, todo coherente. Después
   de restaurar, lo primero: `select * from fn_verificar_cadena();` → los 10
   en `true`, y `select * from fn_cierre_pegado();` para ver en qué quedó el
   cierre. Si algo sale en rojo, no se toca: se avisa (la Fase 15 ensaya la
   restauración de verdad).
2. **El export del cierre es el ancla, no la copia para restaurar.** Cada
   cierre deja en el bucket `cierres/AAAA-MM/` el mayor en CSV y el PDF, con
   su sha256 y el **hash del mayor**. Con eso se comprueba que lo restaurado
   es lo que había: `select fn_cierre_hash_mayor('2026-10');` tiene que dar lo
   que dice `v_cierres` para ese mes (y lo que salió por correo). Si da otra
   cosa, el respaldo restaurado no es el bueno: otro más viejo, o avisar.
3. **El CSV solo como último recurso legible.** Si mañana desaparecen Supabase
   y la app, los CSV del bucket (y los del correo) siguen siendo los libros,
   legibles en cualquier hoja de cálculo. Un CSV **no se vuelve a cargar** en
   la base como si fuera el libro: no trae los sellos ni la cadena. Sirve
   para leer, para el CPA, para el banco. Lo restaurable es el respaldo de
   Postgres (la Fase 15 lo prueba).

Lo que nunca se hace al restaurar: «arreglar» a mano los asientos que faltan
después de volver a un respaldo viejo. Lo que entró después del respaldo se
vuelve a importar del banco (Plaid lo trae otra vez; un QFX se vuelve a subir)
y los tickets se vuelven a leer. El libro se rehace por sus caminos, no a mano.

## 4. Si la ronda sale en rojo

La ronda corre sola cada mañana (6:45 en invierno, 7:45 en verano, hora de
Miami) y lo que encuentra se ve al abrir Contabilidad → Cierre; cada rojo
nuevo llega también al teléfono. Hay dos clases:

- **Avisos** (nivel «aviso»): no frenan nada. Las propuestas de la IA que
  esperan, un ticket sin foto, una partida en tránsito de más de 30 días, la
  reserva de impuestos corta, el estimado que vence en 15 días. Se atienden
  cuando se pueda; el detalle dice dónde (la Bandeja, Conciliar…).
- **Lo que detiene** (nivel «detiene»): el mes no se cierra hasta arreglarlo.
  Por orden de gravedad:
  1. **«libro: …» o «cierre guardado: …»** (la cadena, las guardas, los
     permisos, un mes cerrado que cambió). Esto no es del día a día: alguien
     o algo tocó el libro por debajo. No se corrige nada; se mira §3 y se
     avisa. La excepción es **«libro: permisos»** cuando dice que una función
     ajena es SECURITY DEFINER y la API la ejecuta (hoy pasa con una de otra
     sesión): eso lo arregla quien la escribió (o es SECURITY INVOKER, o se le
     quita la API con el `revoke` que trae el detalle). Hasta entonces no se
     cierra, a propósito.
  2. **«banco: …»** (cargos sin clasificar, cuentas sin conciliar al fin de
     mes, archivos que no llegan al último día, un casado que se contradice).
     Es trabajo normal: la Bandeja y Conciliar. Una tarjeta que corta su
     statement a mitad de mes se concilia igual al último día del mes con su
     actividad reciente importada hasta ese día.
  3. **«estados: …», «puentes: …», «obras: …», «activos: …»**: el detalle
     dice la cifra y dónde bajar a ella; casi siempre es un papel que falta o
     una regla que corregir.

Cuando todo lo que detiene está en verde, «Cerrar» pide la confirmación
escrita (`CERRAR OCTUBRE 2026`) y cierra. Si algo entró entre la revisión y el
toque, lo vuelve a revisar dentro del mismo cierre: nadie postea mientras.

## 5. Cómo se corrige un mes cerrado (la regla A)

Un mes cerrado **no se reabre**. Hay tres casos, y los tres entran en el mes
abierto:

1. **Un error en un asiento del mes cerrado** (la cuenta equivocada, un monto
   mal). `fn_reversar(id, 'motivo')`: el reverso cae en el primer mes abierto,
   enlazado al original, y después el asiento bueno. El mes cerrado no cambia
   (su hash y su balanza siguen iguales: por eso la ronda puede vigilarlos).
2. **Un documento que llegó tarde** (el ticket de octubre que apareció en
   noviembre). Su puente lo postea el primer día del mes abierto con la nota
   de documento tardío en la procedencia. Nada que hacer a mano.
3. **Los ajustes del CPA** (lo que el contador cambia al revisar el año, o la
   apertura). Entran fechados en el mes abierto en que los entrega, con
   `tipo = 'ajuste_cpa'`, `afecta_periodo` = el período cerrado que corrigen
   (`'2026-10'`, `'2026'`, `'2026-09-APERTURA'`) y su motivo; los estados de
   ese período los enseñan en la vista «con ajustes posteriores». Un ajuste a
   la apertura va solo con cuentas de balance, contra 3900. En la app: un
   asiento a mano con tipo «ajuste del CPA» y el período que corrige.

Lo que no existe: «reabrir octubre un momento», «borrar y volver a postear»,
«editar la fecha». Si alguien lo pide, la respuesta es uno de los tres casos de
arriba.

## 6. Lo que se hace cada mes, en orden

1. Importar el banco hasta el último día del mes (Plaid lo hace solo; una
   tarjeta que corta antes, su actividad reciente en QFX).
2. Bandeja: cada cargo casado o clasificado («Así es» a la propuesta de la IA).
   Los pagos a quien cobra por horas salen como «Mano de obra · {persona}»:
   se reparten por sus horas con «Así es» (no se clasifican a mano: el costo
   de la obra los contaría dos veces, y la lista del cierre lo avisa).
3. Conciliar: cada cuenta al último día del mes, y «Confirmar».
4. WIP (con c12): en cada obra de precio fijo, el **costo total estimado** a
   hoy (no puede ser menos que lo gastado); una obra que no toca este mes, «Dejarla
   fuera este mes» con su nota. Después «Postear el ajuste»: un asiento el
   último día del mes que se deshace solo el día 1. Si se mueve algo de la obra
   después de postear, se vuelve a postear (la lista del cierre lo pide).
5. Facturas (con c11, desde el corte): las que el aviso 64 dice cobradas en el
   libro se marcan pagadas en la ficha de la obra (todavía nada lo marca solo).
6. Subs y 1099 (con c14): a cada pago «sin nombre» decirle de quién es, de lo
   «sin clasificar» decir si fue servicio o no, y tener al día el COI de quien
   trabajó en el mes (filas 160 y 179 del cierre: avisan, no detienen).
   **Nunca se teclea un TIN en el SQL Editor**: va en la ficha, con el código
   del teléfono.
7. Nómina (con c15, desde enero de 2027): cada nómina subida, posteada y
   con sus cargos de Gusto casados (Nómina → Cargos de Gusto; la cuota
   mensual, «a su gasto»). Al terminar el mes, Nómina → Ajustes → «Repartir a
   las obras» la bolsa del burden. Cada trimestre, «941 · 940 · RT-6» con lo
   que presentó Gusto. Filas 180 a 183 del cierre: las tres primeras detienen.
   La nómina pide el código del teléfono.
8. Cédula de corte (con c13): al último día del mes, lo que salga «no cuadra»
   o «sin auxiliar» se explica ahí mismo o se le escribe su renglón a mano
   (fila 178 del cierre: avisa desde noviembre de 2026).
9. Cierre: la lista en verde → «CERRAR OCTUBRE 2026» → «Exportar» (el mayor y el
   PDF al bucket `cierres`, y por correo). El bucket pide el código del
   teléfono.
10. Si hay activos: «Postear depreciación» antes de cerrar (la lista lo pide).
11. Comparar con QuickBooks mientras dure el paralelo (Estados → QuickBooks).

## 7. Lo que apagar y encender, si hace falta

- La ronda: `select fn_cierre_config('{"ronda_activa": false}');` (y `true`).
- Los avisos al teléfono: `select fn_cierre_config('{"aviso_push": false}');`.
- El % de la reserva de impuestos (cuando lo diga el CPA):
  `select fn_cierre_config('{"reserva_pct": 25}');`.
- El código del teléfono en la entrada, de urgencia (nadie entra):
  `alter role authenticator reset pgrst.db_pre_request; notify pgrst, 'reload config';`
  (s1-mfa.sql).
- La IA contable: `update contador_config set activa = false where id = 1;`
  (c8); la Bandeja sigue como siempre.
- El tablero de la portada (c16) no se apaga: solo lee y no guarda nada. Si
  una tarjeta falla, sale sola con su motivo en llano y las demás siguen. Si
  hiciera falta quitarlo entero: `drop function if exists public.fn_tablero(jsonb);`
  (la app vuelve a la portada de siempre, con su línea de qué pegar); para
  volver, se pega `docs/conta/c16-tablero.sql` otra vez.
- La Bandeja nueva (c17), lo que entra solo: lo apaga Edgar desde la app
  (Bandeja → «Lo que recuerdo» → «Dejar que entre solo lo que yo marque
  aquí»). De urgencia, desde el SQL Editor (la tabla tiene guarda: hace falta
  la marca, en la misma transacción):
  `begin; select set_config('mx_bandeja.escribe', 'bandeja_config', true); update bandeja_config set solo = false where id = 1; commit;`
  Y las dos tareas: `select cron.unschedule('mxp-bandeja-solo-manana'); select cron.unschedule('mxp-bandeja-solo-tarde');`
  (vuelven al pegar `docs/conta/c17-bandeja.sql` otra vez). Lo que entró solo
  se deshace en la Bandeja («Registrado solo» → «Deshacer»); qué entró y
  cuándo: `select * from bandeja_hechos where solo order by el desc;`.
- El «Dímelo» (c17): `begin; select set_config('mx_bandeja.escribe', 'bandeja_config', true); update bandeja_config set dimelo = false where id = 1; commit;`
  (la caja desaparece de las tarjetas; «Así es» y «Más opciones» siguen). Su
  gasto cuenta contra el tope del contador (c8, acción `contador_dimelo`).
- Qué sale hacia la IA con el «Dímelo» (c17): la descripción y la nota del
  banco de ESE movimiento, la frase que Edgar escribe, los números y los
  montos de hasta cuarenta facturas por cobrar, y los NOMBRES de las obras, de
  sus clientes, de la cuadrilla y de los subcontratistas (sin ellos no puede
  decir de quién es un pago), más lo que Edgar ya enseñó de cada comercio.
  Antes de salir todo pasa por la máscara (`fn_bandeja_sin_datos`: correos,
  teléfonos, números de cuenta y de tarjeta, SSN, ITIN y EIN salen tapados
  cuando van escritos como tales: con su palabra delante —«cel», «tlf»,
  «cuenta»…— o con su forma —diez cifras de teléfono, un internacional con su
  «+», una tarjeta en grupos—; lo que no se distingue de un número cualquiera
  NO se tapa: siete cifras sueltas sin «tel» o «cel» delante, o un número de
  cuenta sin la palabra «cuenta». Las sumas que Edgar escribe —«la 1103+1104»,
  «2640.80+1450.75»— van enteras), y la frase queda guardada ya tapada. Lo que la IA contesta no registra nada:
  es una propuesta que la base valida y Edgar aprueba. (Tercera vuelta) Si el
  banco mismo dice que el depósito lo manda un prestamista, o el propio Edgar,
  se le dice a la IA como dato (`prestamista`, `lo_manda_edgar`), y la base no
  deja registrarlo como el cobro de un cliente sin un porqué leído. Lo que la
  IA escribe (su explicación, lo que le falta) llega a la tarjeta tapado,
  corto, sin enlaces y dicho que es suyo («La IA dice: …»).
- El recibo que llega después de registrar su cargo (c17): la rutina lo mira
  y NO cambia ninguno sola (tercera vuelta: el banco, c6, no deja volver a
  clasificar un cargo que tiene un recibo libre de su monto, así que lo
  cambiado solo no tenía deshacer); lo deja arriba en la Bandeja con sus dos
  botones («Es su recibo: cámbialo», un toque; «Es otra compra», con su
  porqué). Cuántos esperan: `select * from v_bandeja_control where orden = 65;`.
  Si el recibo casa después con su cargo de verdad (o se anula), el de antes
  deja de esperar solo al abrir la Bandeja o en la tarea (la rutina se lo da a
  c6 otra vez, que quita la marca). Y de dos cargos iguales con UN recibo, en
  cuanto Edgar dice «es su recibo» en uno, el otro deja de esperar en esa
  misma llamada (cuarta vuelta).
  El control del banco los dice en rojo («ningún ticket después de
  clasificar») hasta que Edgar conteste: es lo esperado, y la Bandeja y el
  Resumen siguen pintando.
- Las tarifas de los procesadores de tarjetas (c17), con las que se casa un
  depósito neto con sus facturas: `select tarifas from bandeja_config;`. Las
  que Edgar confirma con un lote («Así es») quedan marcadas (`veces`) y se
  prueban primero; las de fábrica se siguen probando después (un depósito
  pagado por transferencia, al 1 %, no deja de reconocerse por haber
  confirmado antes uno de tarjeta). Una tarifa que no estaba en la lista se
  apunta (`origen: aprendida`). Edgar las ve y las olvida en «Lo que
  recuerdo»; deshacer el cobro que confirmó una le quita esa vez.
- Deshacer en la Bandeja (c17): además de des-casar el movimiento, anula el
  cobro que ese registro creó (uno que ya estaba anotado se queda, y «Cobrado»
  de su obra no baja), deja Proyectos como dice el libro, deshace por
  c10 el reparto de un pago a la cuadrilla y APAGA «que entre solo» de esa
  contraparte (la regla sigue recordada: se propone). Para dejarla encendida:
  la casilla de la forma (o `fn_bandeja_deshacer(<hecho>, '<porqué>', '{"deja_solo": false}')`).
  Para olvidar además lo recordado de esa contraparte (cuarta vuelta): la
  otra casilla de la forma, «Y olvida lo que te dije de …» (o `'{"olvida": true}'`).
  Lo deshecho no se le recomienda otra vez en la tarjeta que vuelve.
- «Que entre solo» desde cuándo (c17, cuarta vuelta): la rutina solo toma lo
  que el banco trajo después de poner la regla. Cuándo se puso cada una:
  `select nombre, solo_desde from bandeja_memoria where solo order by solo_desde;`.
- Lo que el banco dice de un prestamista (c17, cuarta vuelta): el dinero que
  SALE hacia uno es la cuota de un préstamo. La tarjeta lo avisa y espera;
  registrarlo como un gasto, algo personal o un pago por trabajo frena y pide
  su porqué, y no se recuerda ni entra solo. Mientras el préstamo no esté
  dado de alta (`fn_prestamo_guardar`, con su contrato) la Bandeja lo dice
  arriba (avisos 70 y 75 de lo que lee la pantalla). Cuáles esperan:
  `select m.fecha, m.monto, m.descripcion from movimientos_banco m where m.estado = 'pendiente' and m.monto < 0 and fn_bandeja_prestamista(m.desc_norm) is not null;`.
- Lo que se registra por el camino de antes dentro de «Más opciones» (c17,
  cuarta vuelta): los botones de lo que propone el banco entran por
  `fn_bandeja_hacer` (acción «banco», con la huella de la opción); «Otra
  cosa…», «Según yo» y el «Así es» de la IA de antes registran por su puerta
  de siempre y la Bandeja lo anota después (`fn_bandeja_anotar` con
  `{"fuente": "mas"}`). Cuáles: `select * from bandeja_hechos where fuente = 'mas' order by el desc;`.
- Lo que la IA de antes (c8) registra desde la tarjeta nueva: el «Así es» va
  por su función de siempre (`contador`, «aprobar») y la Bandeja lo anota
  (`fn_bandeja_anotar`, no toca el libro) para que salga en «Lo que
  contestaste estos días» y se pueda deshacer; al deshacerlo, la propuesta
  aprobada vuelve en `ia_caducar` y la pantalla la cierra por la función.
  Cuáles: `select * from bandeja_hechos where datos ? 'propuesta_ia' order by el desc;`.
  Y la propuesta pendiente de c8 de un cargo que Edgar registra por otro
  camino (su grupo, «Más opciones», una regla que entra sola) se cierra por la
  función de c8 como «rechazada», con el motivo que dice cómo fue: «…de otra
  forma», «…con la misma categoría que proponía la IA» o «la registró una
  regla de Edgar». Cuántas de cada: `select motivo_edgar, count(*) from
  contador_propuestas where estado = 'rechazada' group by 1;`.
- La Bandeja con cientos de pendientes (c17): `fn_bandeja_leer` recomienda por
  reloj (2.5 s de fábrica) y por unidades, y devuelve en `faltan` lo que no le
  dio tiempo; la pantalla lo pide por partes con `{ids}`. Decidir un grupo,
  deshacer una tanda y la rutina cortan a los 3 s y dicen `sigue`. Cuánto
  falta ahora mismo: `select jsonb_array_length(fn_bandeja_leer('{}')->'faltan');`
  (como el dueño). Se mide en el banco con `pruebas/conta/c17-volumen.sh`
  (400 y 1,000 pendientes, cada llamada por debajo de 0.8 s).
- Si hiciera falta quitar la Bandeja nueva entera sin tocar datos:
  `drop function if exists public.fn_bandeja_leer(jsonb);` (la app vuelve a la
  Bandeja de antes; lo registrado no cambia). Para volver, se pega c17 otra
  vez.
- La forma de la entidad para el paquete del contador (c18): la cambia Edgar
  en Estados → «Para el contador». Cómo está:
  `select forma, confirmada, confirmada_el from fiscal_config;`. El control de
  las dos capas: `select * from v_bandeja_control;` y
  `select * from fn_fiscal_control();`.
- La balanza del paquete (c18, cuarta vuelta): el libro no postea asientos de
  cierre, así que desde el segundo año el paquete trae un renglón que no es
  una cuenta (el resultado de los años anteriores) y sus totales, que suman 0.
  Lo vigila el cuadre 36 de `fn_fiscal_control()`; el aviso 37 dice si el
  activo del Schedule L deja de ser el del balance general. Cuánto tarda el
  paquete con el año entero se mide en el banco con
  `pruebas/conta/c18-volumen.sh` (por debajo de 0.8 s).

## 8. Facturar desde la app: el día a día desde el 2 de enero de 2027

Para Edgar. Desde el 1 de enero de 2027 las facturas salen de la app y ya no
de QuickBooks. El cambio es automático a medianoche (hora de Miami): no hay
nada que tocar. Los nombres y los montos de los ejemplos son inventados
(«ZZ Test Project», «Test Client»).

Todo está en **Contabilidad → Facturas**, que tiene tres partes: «Facturas»
(la lista), «Por facturar» (las obras y sus hitos) y «Ajustes».

Cuatro reglas antes de empezar:

1. **Todo lo que lee el cliente va en inglés.** Si la app ve español, frena
   y lo dice.
2. **Una factura emitida no se cambia ni se borra.** Si salió mal, se anula
   con una nota de crédito y se hace otra, con número nuevo.
3. **Emitir, mandar y anular piden el código del teléfono.** Entre con él.
4. **Cada factura necesita su obra.** También un servicio suelto (§8.7).

### 8.1. Qué mirar el 2 de enero, antes de la primera factura

1. Abra **Contabilidad → Facturas**.
   - Arriba debe decir **«Se factura aquí»**, con la etiqueta «por la app».
   - Debajo del título debe decir: «la siguiente, `MXP-2027-0001`».
   - **No** debe haber una franja «Para emitir falta…».
   - **No** debe haber una tarjeta roja «La facturación no cuadra».
2. Toque **Ajustes** y después **«Comprobar»**.
   - Tres renglones en verde: el correo (Resend), quién manda el correo, y
     los cobros en línea (Stripe).
3. Haga la primera factura (§8.2) y mírela con calma antes de emitir.
4. Después de emitirla, hacer su PDF y mandarla (§8.4), vuelva a la lista de
   Facturas.
   - Debajo del título debe decir «1 emitida».
   - Su renglón debe decir «PDF» y «mandada a …».
   - Arriba no debe haber salido ningún aviso nuevo.

Si arriba todavía dice «Hasta el corte se factura por QuickBooks»: el corte
no está en el 1 de enero. Mírelo en Ajustes → «El corte y el número» y
avísenos antes de facturar.

**Los cuadres, por si quiere verlos uno a uno** (nosotros los miramos ese
día de todos modos). En el SQL Editor de Supabase:

```sql
select orden, nivel, ok, cuadre, detalle from v_emision_control order by orden;
```

Salen 16 filas y todas deben tener `ok` en `true`. Las que importan el
primer día:

| Fila | Qué vigila | Si sale en `false` |
|---|---|---|
| 10 | Cada factura emitida está en el libro con su asiento, al centavo | No emita más. Avísenos. |
| 20 | Los números van seguidos, sin huecos ni repetidos | No emita más. Avísenos. |
| 30 | Cada factura emitida sigue sellada, como se emitió | No emita más. Avísenos. |
| 60 | Ninguna emitida lleva más de 2 días sin su PDF | Ábrala y toque «Hacer el PDF». |
| 62 | Ninguna emitida lleva más de 2 días sin mandar | Mándela, o apunte que la entregó en mano. |
| 64 | Las que el libro tiene cobradas están marcadas cobradas en su obra | Márquela en la ficha (§8.5). |
| 72 | Desde el corte, ninguna factura se hizo fuera de la app | Es lo esperado si ese día usó el plan B (§8.8). |
| 85 | Los datos de la empresa y el «How to pay» están puestos | Llénelos en Ajustes. |

Las filas 10, 20 y 30 (y la 40 y la 90) son «cuadres»: si una falla, la
página de Facturas no pinta nada y sale en rojo, y el cierre del mes se
detiene. Las demás son avisos: salen en amarillo arriba de la página y no
frenan. La 60 y la 62 no pueden encenderse el mismo día: cuentan dos días.

### 8.2. Cómo facturar

Hay tres formas. La app pone el número; usted nunca lo escribe.

**a) Por hito** (lo normal en una obra con contrato)

1. Abra la ficha de la obra y, en «Hitos de pago», toque **«Facturar ▾»**
   en el hito. Se abre una hoja con dos opciones: toque **«Facturar»** (la
   otra, «Ya cobré sin factura», no es para esto). O bien: Contabilidad →
   Facturas → «Por facturar», busque la obra y toque «Facturar» en el hito.
   - Debe abrirse el borrador, con el aviso «Borrador del hito listo:
     míralo antes de emitir» (desde la ficha) o «Borrador listo: míralo
     antes de emitir» (desde «Por facturar»).
2. Lea los avisos del borrador (§8.3) y la factura de abajo.
3. Si el título del hito está en español (por ejemplo «Pago único al
   completar»), el borrador lo avisa. Toque **«Cambiar»** y escriba en
   inglés la «Descripción de la línea (en inglés)» y el «Detalle (opcional,
   en inglés)». Esa descripción sale también como «Milestone» en el
   recuadro de la obra.
4. Toque **«Emitir la factura»**, marque «La revisé y se emite así» y toque
   **«Emitir»**.
   - Debe ver «Emitida la factura MXP-2027-…».

Solo se factura un hito pendiente. Uno ya facturado o cobrado no enseña el
botón.

**b) Por porcentaje del contrato** (una obra que no factura por hitos)

1. En «Por facturar», en la tarjeta de la obra, toque **«Por porcentaje…»**.
   - Si el botón está apagado, la obra no tiene contrato puesto.
2. Escriba el porcentaje (30 quiere decir 30 %).
3. Toque **«Preparar el borrador»**.
   - La línea sale sola en inglés: «Progress billing — 30% of contract
     amount ($…)».
   - Si la obra tiene hitos pendientes, sale un aviso amarillo: «…una
     factura que no sale de un hito no mueve ninguno.» No frena, pero
     piénselo: el hito seguirá pendiente.
4. Revise y emita como en (a).

**c) T&M: horas y material** (un servicio, un extra)

1. En «Por facturar», en la tarjeta de la obra, toque **«T&M…»**.
2. Llene una línea por cosa, en inglés:
   - «Descripción (en inglés)»: por ejemplo `Electrician labor`
   - «Tipo»: Horas, Material u Otro
   - «Cantidad» y «Unidad (en inglés)»: por ejemplo `2` y `hr`
   - «Precio»: por ejemplo `95.00`
3. Para añadir más, toque **«Otra línea»**.
4. Toque **«Preparar el borrador»**.
5. Revise y emita como en (a).

**En las tres:** mire el recuadro «Retención» del borrador. Usted no
retiene, así que debe decir $0.00. Si dice otra cosa, la tomó de un
estimado: toque «Cambiar», ponga 0 en «Retención de este borrador (%)»,
guarde, y avísenos.

### 8.3. Los avisos del borrador

En rojo frenan: el botón «Emitir la factura» queda apagado. En amarillo
solo avisan. Si no hay ninguno, dice «Nada lo frena: se puede emitir.»

| El aviso dice… | Qué hacer |
|---|---|
| «Falta a quién se le factura (el nombre del cliente o del contratista)…» | La obra no tiene el nombre del cliente («Por confirmar» no cuenta). Toque «Cambiar» y escríbalo en «A quién se factura». |
| «Parece que hay texto en español…» | Toque «Cambiar» y páselo a inglés. Si de verdad está bien (un nombre propio), al emitir marque «Lo mando así aunque parezca español (el cliente lo verá tal cual)». |
| «A quién se factura en este borrador … no es lo que tiene la obra ahora…» (amarillo) | Si lo escribió a propósito, siga. Si no, toque «Tomar el de la obra». |
| «El nombre de la obra («…») parece español, y el cliente lo lee…» (amarillo) | Saldrá en casi todas las obras con nombre en español. No frena: es un nombre propio y puede quedarse. Si prefiere que el cliente lo lea en inglés, cámbiele el nombre a la obra antes de emitir. |
| «La regla de ingreso de su tipo de obra … no está confirmada…» (en «Por facturar») | No se puede emitir en ese tipo de obra. Avísenos. |
| Aparece el botón «Refrescar el borrador» | Algo de la obra cambió desde que se hizo el borrador. Tóquelo y vuelva a mirar. |
| Al emitir, un mensaje de que ya no es lo que vio | Vuelva a mirar el borrador y emita otra vez. No se emitió nada. |

Un borrador que ya no sirve se tira: **«Tirar el borrador»** y **«Tirarlo»**.
No tiene número ni está en el libro.

### 8.4. Mandar

1. Abra la factura emitida.
2. Toque **«Hacer el PDF»**.
   - Debe ver «PDF 1 listo con su enlace de pago (solo cuenta de banco)».
   - Para verlo: «ver el PDF» (el enlace dura 10 minutos), o «Ver» en la
     lista de PDF.
3. Toque **«Mandar por correo»**.
   - «Para» ya trae el correo del cliente. Puede poner varios, separados
     por comas.
   - El asunto y el mensaje, en inglés.
   - A usted le llega copia.
4. Toque **«Mandar»**.
   - Debe ver «Mandada la MXP-2027-…», y en «Envíos» el renglón «Correo a
     …».

Si la entrega en papel o por otro lado: toque **«Entregada en mano»**,
escriba quién la recibió y toque **«Apuntarlo»**. Así no salta el aviso de
«sin mandar».

Para mandarla otra vez: **«Reenviar por correo»**.

### 8.5. Cobrar

El saldo de cada factura lo lleva el libro. En la lista de Facturas, la
columna «Cobro» dice «debe $…» o «cobrada».

**Lo que hoy NO se hace solo [Paquete B].** El arreglo que avisa a la ficha
de la obra cuando entra un cobro (el «paquete B») todavía no está en
producción. Hasta que le digamos que ya está pegado, la ficha se marca a
mano como dice cada caso de abajo. El aviso «Las cobradas en el libro,
marcadas como cobradas en su obra» (fila 64) le recuerda cuáles faltan.
Cuando el paquete B esté puesto, esos pasos a mano sobran y se lo diremos.

**a) El cliente paga por el enlace (cuenta de banco, ACH)**

1. No hay que hacer nada para que entre al libro. Mírelo en **Contabilidad →
   Cobros**, en «Pagos en línea»:
   - «verificando la cuenta»: el cliente está confirmando su banco (hasta 10
     días);
   - «en camino»: el banco tarda unos 4 días hábiles; todavía no está en el
     libro;
   - «cobrado»: ya está en el libro;
   - «en el depósito de Stripe»: está en el libro y Stripe ya lo metió en
     un depósito, que todavía no llega a su banco;
   - «depositado»: Stripe ya lo depositó en su banco.
2. El depósito de Stripe casa solo con su movimiento del banco. No lo
   registre a mano como el cobro de un cliente.
3. **[Paquete B] A mano, cuando diga «cobrado», «en el depósito de Stripe»
   o «depositado»** (los tres quieren decir que ya está en el libro; se
   marca una sola vez):
   - en la ficha de la obra, en la factura, toque **«Marcar cobrada»**.
     Primero pregunta «¿Se cobró la factura #… ($…)?»: diga **sí**. Después
     pregunta «¿Le sumo $… … a lo cobrado del proyecto?»: diga **sí**;
   - si la obra no tiene contrato puesto (un servicio suelto, §8.7), la
     segunda pregunta no sale. Es normal: esa obra no lleva «Cobrado»;
   - si la factura era de un hito, toque **«Ya cobré»** en el hito; cuando
     vuelva a preguntar si lo suma, diga **no** (ya lo sumó en el paso
     anterior).

Mientras un pago está «verificando la cuenta» o «en camino», la factura no
se puede anular ni se le pide otro enlace.

**b) El cliente paga con cheque**

1. Deposite el cheque en el banco como siempre.
2. Cuando el banco lo traiga, abra **Contabilidad → Bandeja**.
   - La tarjeta del depósito debe proponer: «Es el cobro de la factura
     MXP-2027-….»
3. Toque **«Así es»**.
   - Si la tarjeta propone otra cosa, no toque «Así es». Use «¿Qué es?
     Dímelo con tus palabras» y escriba, por ejemplo: «es el pago de la
     factura MXP-2027-0003».
4. **[Paquete B] A mano:** si la factura era de un hito, toque **«Ya
   cobré»** en el hito. Cuando pregunte si lo suma a lo cobrado, diga **no**:
   la Bandeja ya lo sumó.

**c) El cliente paga con depósito, Zelle o transferencia**

Igual que el cheque: llega a la Bandeja, «Así es», y **[Paquete B]** el hito
a mano con «Ya cobré» y **no** a la pregunta de sumar.

**Si se equivocó al registrar un cobro en la Bandeja:** ábrala, baje a «Lo
que contestaste estos días» y toque «Deshacer» en ese movimiento.

**Regla para no contar dos veces.** «Cobrado» de la obra se sube **una sola
vez por cada pago**. Si la Bandeja registró el cobro, ya está sumado: diga
no. Si entró por el enlace de Stripe, no está sumado: diga sí una vez. En
una obra sin contrato puesto (un servicio suelto) la app no pregunta lo de
sumar: no hay nada que contestar.

### 8.6. Anular

Se anula cuando la factura salió mal (el monto, el cliente, la obra). No se
edita ni se borra.

1. Abra la factura y toque **«Anular con nota de crédito»**.
2. Escriba por qué. Queda escrito en la nota de crédito.
3. Toque **«Anular»**.
   - Debe ver «Anulada la MXP-2027-…», con su nota de crédito `NC-2027-…`.
   - Si era de un hito, el hito vuelve a «pendiente».
4. Si sale el aviso «Su enlace de pago sigue activo en Stripe…», toque
   **«Desactivar el enlace»**.
5. **Avísele al cliente.** El PDF que ya recibió no cambia ni dice que está
   anulada.
6. Haga la factura buena desde cero (§8.2). Lleva número nuevo.

Lo que **no** se puede anular, y la app lo dice:

- una factura con un pago por cuenta de banco empezado o en camino: espere
  a que entre o falle;
- una factura con cobros ya aplicados: avísenos, hoy no hay botón para eso;
- una parte de una factura: la nota de crédito es por la factura entera.

Una factura hecha en QuickBooks (las de diciembre y anteriores) no se anula
desde esta pantalla. Avísenos antes.

### 8.7. Un servicio suelto necesita su obra

Toda factura es de una obra. No hay factura «suelta»: los botones de
facturar viven dentro de la tarjeta de cada obra, y la base no acepta una
factura sin ella («Di de qué obra es la factura»).

Para una visita de servicio que no tiene obra todavía:

1. En **Proyectos**, toque **«+ Nuevo proyecto»**.
2. Ponga el nombre, «Categoría»: **Servicio**, «Etapa inicial»: **En
   ejecución**, el **nombre del cliente** y su correo.
   - Si deja el cliente vacío, la app guarda «Por confirmar» y el borrador
     frenará hasta que lo escriba.
3. Toque **«Crear proyecto»**.
4. Vaya a Contabilidad → Facturas → «Por facturar», busque la obra y toque
   **«T&M…»** (§8.2 c).
5. Cuando el trabajo esté cobrado, en la ficha toque **«Marcar
   completado»**.

Una obra con facturas ya no se puede borrar. Si la creó por error y ya
facturó, se anula la factura y la obra se marca completada.

### 8.8. Si algo falla: el plan B

De menos a más grave.

| Qué falla | Qué hacer ese día |
|---|---|
| No hay señal («Sin señal: no se hizo nada…») | Espere a tener señal y repita. |
| «Falta el código del teléfono…» | Salga y entre otra vez con el código. |
| Falla el enlace de pago (un aviso que nombra a Stripe) | Al hacer el PDF: **«Hacer el PDF sin enlace de pago»**. Al mandar: **«Mandar sin enlace de pago»**. El cliente paga con lo que dice el «How to pay». Avísenos. |
| El correo no sale (un aviso que nombra a Resend) | Espere unos minutos y repita. Si sigue: abra el PDF con «Ver», guárdelo, mándelo desde su correo de siempre y toque **«Entregada en mano»** para apuntarlo. Avísenos. |
| «El correo salió … pero no quedó apuntado en la factura…» | Toque **«Apuntar el envío»**. No lo mande otra vez. |
| «La función «facturas» no está desplegada…» | No hay PDF ni correo ese rato. La factura emitida es válida. Avísenos. |
| La factura no se deja emitir y el mensaje no se entiende | Copie el mensaje y avísenos. No insista. Emitir es todo o nada: no quedó ni el número. |
| La página de Facturas sale en rojo («La facturación no cuadra») | No emita nada. Avísenos ese mismo día. |
| En la ficha, «Facturar» dice «La base no dijo si hoy se factura aquí o en QuickBooks: no se facturó nada…» | Toque otra vez en un momento. Si sigue, abra Contabilidad → Facturas y facture desde «Por facturar». |

**El plan B de último recurso: ese día, QuickBooks.** Si la app no puede
emitir y la factura no puede esperar a mañana:

1. Haga esa factura **dentro de QuickBooks**, a mano, como en diciembre. El
   botón «Facturar» de la app ya no manda a QuickBooks desde el 1 de enero:
   hay que entrar a QuickBooks.
2. Apunte la obra, el monto y el número que le dio QuickBooks.
3. Avísenos ese mismo día.
4. En la app saldrá el aviso «Desde el corte, todas salen de la app» (fila
   72). Es lo esperado: dice justo que esa factura se hizo por fuera.
5. Al día siguiente, con la app arreglada, se sigue en la app. **No** repita
   en la app la factura que ya hizo en QuickBooks: el cliente recibiría dos.

Este plan B solo sirve mientras la conexión con QuickBooks siga encendida.
Por eso la recomendación es no apagarla el 1 de enero. **Las dos cosas las
decide usted:** el plan B, entre el 18 y el 22 de diciembre; y cuándo se
apaga la conexión, antes del 28. Si decide otra cosa, se cambia este
apartado.

### 8.9. Cada día, cada semana y cada mes

- **Cada día que facture:** al terminar, mire arriba de la página de
  Facturas. Si dice «… factura emitida sin su PDF» o «… sin mandar»,
  termínelas.
- **Cada semana:** en Contabilidad → Cobros, mire «Pagos en línea». Si
  arriba sale «Hay que mirar esto:», haga lo que dice cada renglón.
- **Cada mes, antes de cerrar:** lo de siempre (§6). La lista del cierre
  mira las facturas sola: un cuadre en rojo detiene (fila 172) y los avisos
  avisan (fila 173).

*Para nosotros.* Cada botón y cada mensaje de este §8 se comprobó en el
código de la pantalla de Contabilidad, de la ficha, de la función
«facturas», de c11 y de c17 (base ea5f4ac); los textos de la base,
corriéndolos el 9-dic en una copia armada como producción. Lo marcado
**[Paquete B]** es el punto I7 del plan de C-P3: cuando esté en producción
hay que quitar de §8.5 los pasos a mano y poner al día el punto 5 del §6.
El plan B de §8.8 está propuesto, no aprobado.
