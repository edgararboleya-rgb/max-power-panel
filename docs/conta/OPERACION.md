# Operación de los libros — qué se toca y qué no cuando algo falla

Para Edgar, en llano. Es el criterio de la Fase 8 (`docs/conta/fases/f08-cierre.md`):
qué se toca y qué no cuando algo falla, cómo se restaura, qué hacer si la ronda
sale en rojo, y cómo se corrige un mes cerrado. Lo técnico está en las cabeceras
de `c2-libro.sql` (el libro) y `c9-cierre.sql` (el cierre y la ronda).

**Facturar desde la app (desde el 2 de enero de 2027): es el §8, al final.**
Cómo facturar, mandar, cobrar y anular, qué mirar el primer día y qué hacer
si algo falla. El ensayo de diciembre tiene su guía aparte:
`docs/conta/guia-ensayo-facturacion.md`.

**Para el día a día, vaya directo a estos tres apartados (al final):**

- **§9. El calendario del mes:** qué hacer cada semana, a fin de mes, cada
  trimestre y a fin de año.
- **§10. Los problemas típicos:** qué hacer si la Bandeja no carga, si algo
  sale en rojo, si un pegado se para, si el banco se desconecta, si un recibo
  no casa, si devuelven un cheque o si una factura salió mal.
- **§11. Las decisiones pendientes de la portada:** tres cosas que le toca
  decidir a usted, con nuestra recomendación.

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
   de restaurar, lo primero: comprobar que el libro es el mismo (§3.1) y,
   después, `select * from fn_verificar_cadena();` → los 10 en `true`, y
   `select * from fn_cierre_pegado();` para ver en qué quedó el cierre. Si
   algo sale en rojo, no se toca: se avisa. (Una sola excepción, que §3.1
   explica: recién restaurada una copia, el control «triggers» sale en rojo
   porque sus marcas son de la base vieja; se vuelven a sellar DESPUÉS de
   comprobar la huella.)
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

### 3.1. Después de restaurar una copia: comprobar que el libro es el mismo

**Con qué.** Con `docs/conta/consultas/huella-del-libro.sql`. Es una consulta
que solo lee: se pega entera en el SQL Editor, Run, y sale una tabla corta
(unas 200 filas) **sin nombres de nadie ni montos**: cuántos asientos y
líneas tiene cada mes, y una «huella» de cada cosa (una ristra de letras y
números que cambia entera si cambia un centavo, una fecha o una regla). Las
tres últimas filas son el resumen.

**Cuándo.**

- **Cada vez que cierras un mes** (y cuando quieras): córrela en la base de
  siempre y guarda el resultado (Export → CSV) con los papeles del cierre. Es
  lo que tendrás para comparar el día en que la base de siempre ya no esté.
- **En el ensayo de cada mes** (`tools/respaldo/RESTAURAR.md`, parte B),
  después de su paso 4.
- **El día malo** (parte C de ese mismo archivo), antes de volver a trabajar
  en la base nueva.

**Los pasos.**

1. En la base de siempre: pegar la consulta, Run, guardar el CSV. (Si la base
   de siempre ya no existe, vale la última huella guardada.)
2. En la base restaurada, **antes de tocarle nada**: lo mismo.
3. Comparar las dos últimas filas, letra por letra: **HUELLA DE LOS MESES
   CERRADOS** y **HUELLA TOTAL**.
4. Si coinciden, poner lo que no vuelve solo (la lista de abajo) y correr la
   consulta otra vez: ahora también tiene que coincidir la fila **LO QUE SE
   PONE A MANO**.
5. Solo entonces, volver a sellar las marcas de la base nueva (las marcas son
   lo que la app usa para avisar si alguien le cambia un candado; las de la
   copia son de la base vieja):

   ```sql
   select fn_libro_huellas_sellar('restauracion') as libro,
          fn_estados_huellas_sellar()              as estados,
          fn_banco_huellas_sellar()                as banco;
   ```

6. `select * from fn_verificar_cadena();` → los 10 en `true`.

El orden importa: la huella se mira **antes** de sellar. Sellar es decirle a
la app «así como está ahora, está bien»; si a la copia le faltara un candado
y se sellara sin mirar, la app ya no avisaría.

**Qué significa lo que sale.**

| Lo que ves | Qué quiere decir | Qué se hace |
|---|---|---|
| Las dos huellas del final son iguales | La copia es el mismo libro, con los mismos candados | Seguir con el paso 4 |
| La TOTAL cambia, la de LOS MESES CERRADOS no, y en la base de siempre se trabajó después de la copia | Lo normal: hay asientos nuevos en el mes abierto | Mirar que no cambie ninguna fila «4 estructura» ni ninguna «1 libro por período» de un mes cerrado |
| Cambia la fila «1 libro por período» de un mes cerrado | Ese mes no es el que se cerró | No se usa esa copia: se prueba con una anterior y se avisa |
| «2 cadena · enlaces» trae `enlaces_rotos`, `huecos` o `descuadrados` distinto de 0 | El libro está roto por dentro | No se toca nada: se avisa |
| Cambia una fila «3 tablas» | Esa tabla no tiene lo mismo (la fila dice cuál y cuántas filas) | Si no es por trabajo posterior a la copia, se avisa |
| Cambia una fila «4 estructura» | Falta, sobra o cambió un candado: una función, un trigger, una regla de seguridad, un permiso | **No se sella.** Se avisa; lo habitual es que falte pegar una capa |
| Las filas «5 se pone a mano» salen distintas recién restaurada | Lo esperado: es lo que no viaja con la copia | La lista de abajo |
| «quién mira» dice `ve_todas_las_filas=NO` | Se corrió con un usuario que no ve todo: lo que salió no vale | Correrla en el SQL Editor |
| No aparecen las filas «HUELLA…» al final | El editor cortó el resultado | Abajo, elegir «No limit» y Run otra vez |
| Recién restaurada, `fn_verificar_cadena()` trae «triggers» en rojo (y «protecciones» en el banco y en los estados) | Esperado: las marcas son de la base vieja | El paso 5, después de comprobar la huella |

**Lo que NO vuelve con la copia y la contabilidad necesita.** Cómo se pone
cada cosa está en `tools/respaldo/RESTAURAR.md`, parte C; aquí va qué deja de
funcionar si falta, para saber qué mirar:

- **Las tareas programadas** (traer el banco, la rutina del contador de la
  mañana y de la tarde, la ronda de cada mañana, los jornales, la Bandeja, el
  repaso de Stripe). Sin ellas nada da error: simplemente dejan de llegar
  movimientos y la ronda no corre. Vienen en el archivo `cron.sql` de la copia.
- **Las llaves del Vault.** La copia trae solo sus nombres
  (`vault-nombres.txt`), nunca sus valores. Las de las rutinas (banco,
  contador y Stripe) se ponen nuevas, y **el mismo valor** va en el secreto
  de la función de borde que le toca: si no coinciden, la tarea corre pero
  la función la rechaza. Las del banco no se pueden reponer: **hay que
  volver a conectar cada banco desde la app** (mientras tanto, el archivo
  del banco se sube a mano).
- **Las funciones de borde (Edge Functions) y sus secretos**: sin ellas no se
  trae el banco, no se leen los tickets, no entra Stripe y no salen los
  correos.
- **Los archivos de Storage** (tickets, PDF de los cierres, facturas
  emitidas). No van en la copia de la base: vuelven con la copia de archivos.
  La huella solo ve la lista; que estén se comprueba abriendo tres: un
  ticket, el PDF de un cierre y una factura.
- **Dos ajustes que ningún otro papel menciona** y que se pierden al
  restaurar en un proyecto nuevo:
  - **La puerta del código del teléfono.** Hay que volver a pegar
    `docs/conta/s1-mfa.sql`. Sin eso la app funciona igual, pero deja de
    exigir el código. En la huella se ve en la fila «rol authenticator»: sus
    ajustes tienen que incluir `pgrst.db_pre_request`.
  - `alter role authenticated set jit = off;` (lo pone c4; sin él, los
    estados financieros tardan de más en abrir en la app).
- **El usuario de las copias** (`respaldo`): para que la base nueva se siga
  copiando cada noche (RESTAURAR.md, parte C, punto 8).

La consulta está probada con una base inventada (`pruebas/conta/restaurar/`):
se vuelca como la vuelca el respaldo, se restaura en un Postgres vacío y la
huella sale idéntica; más de treinta cambios hechos a escondidas, uno a uno,
la cambian. **En la base de verdad todavía no se ha corrido**: la primera vez
que la corras, guarda lo que salga; si diera un error, no es del libro
(solo lee) y se avisa.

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

(Esta es la lista corta, con el porqué de cada paso. El mismo trabajo,
repartido por semanas y con el nombre exacto de cada botón, está en el §9:
cada punto de aquí tiene allí su paso.)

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
5. Facturas (con c11, desde el corte): las cobradas en el libro las marca sola
   la app en la ficha de la obra (§8.5). Si el aviso 64 sigue nombrando alguna
   después de abrir la Bandeja, se marca a mano en su obra.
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

Si el corte se queda en el 1 de enero o se mueve se decide el 31 de diciembre,
con la hoja `docs/conta/decision-1-enero.md`.

Todo está en **Contabilidad → Facturas**, que tiene tres partes: «Facturas»
(la lista), «Por facturar» (las obras y sus hitos) y «Ajustes». En el teléfono
las páginas de Contabilidad son pestañas («Cobros», «Conexiones»); en el iPad
acostado (y en el iPad grande, también de pie) están en el menú de la
izquierda, con el nombre largo («Cobros en línea», «Conexiones y seguridad»).

Siete reglas antes de empezar:

1. **Todo lo que lee el cliente va en inglés.** Si la app ve español, frena
   y lo dice.
2. **Una factura emitida no se cambia ni se borra.** Si salió mal, se anula
   con una nota de crédito y se hace otra, con número nuevo.
3. **Emitir, mandar y anular piden el código del teléfono.** Entre con él.
4. **Cada factura necesita su obra.** También un servicio suelto (§8.7).
5. **El Enter y los textos pegados ya no dan problemas.** Desde el 26 de
   diciembre de 2026, un Enter dentro de «Notas al cliente», «How to pay» o
   «Términos» sale en el PDF como un renglón nuevo, y los signos más
   corrientes que no se ven y entran al pegar un texto copiado se quitan
   solos. Antes de esa fecha cada Enter salía como un «?». Las caritas y el Ω
   siguen igual: eso es la regla 6.
6. **Nada de caritas ni signos raros** en lo que lee el cliente. Los emojis,
   el signo de ohmio (Ω) y parecidos salen en el PDF como «?». Escriba la
   palabra: `ohms`. Esta regla no se quita. Desde la versión 331 de la app,
   si un texto trae uno de esos signos, el borrador lo dice en un renglón
   amarillo que empieza por «El PDF no sabe escribir». No frena: cambie el signo antes de emitir. Ese renglón
   no avisa de los Enter, ni de los signos más corrientes que no se ven y
   entran al pegar: esos ya salen bien (regla 5).
7. **Si toca un botón y parece que no pasó nada, baje un poco.** En el
   teléfono el mensaje sale debajo del botón. Desde la versión 331 de la app,
   la pantalla baja sola cuando «Hacer el PDF» o «Mandar» fallan, y en
   «Probar la llave»; en las preguntas y en «Comprobar» hay que seguir
   bajando a mano.

### 8.1. Qué mirar el 2 de enero, antes de la primera factura

1. Abra **Contabilidad → Facturas**.
   - Arriba debe decir **«Se factura aquí»**, con la etiqueta «por la app».
   - Debajo del título debe decir: «0 emitidas · 0 borradores · 1 anulada ·
     la siguiente, `MXP-2027-0001`». La anulada es la del ensayo de diciembre
     (si el ensayo se repitió, dirá «2 anuladas»).
   - **No** debe haber una franja «Para emitir falta…».
   - **No** debe haber una tarjeta roja «La facturación no cuadra».
2. Toque **Ajustes** y después **«Comprobar»**.
   - Tres renglones en verde: el correo (Resend), quién manda el correo, y
     los cobros en línea (Stripe).
   - «Comprobar» **no** prueba el PDF. Eso lo probó el ensayo.
3. Haga la primera factura (§8.2) y mírela con calma antes de emitir. Si es de
   un hito que ya estaba pendiente en diciembre, mire antes que no se haya
   cobrado ya («Antes de facturar un hito», en §8.2).
4. Después de emitirla, hacer su PDF y mandarla (§8.4), vuelva a la lista de
   Facturas.
   - Debajo del título debe decir «1 emitida · 0 borradores · 1 anulada · la
     siguiente, `MXP-2027-0002`» (o «2 anuladas», si el ensayo se repitió).
   - Su renglón debe decir «PDF» y «mandada a …».
   - Arriba no debe haber salido ningún aviso nuevo.

Si arriba todavía dice «Hasta el corte se factura por QuickBooks»: el corte
no está en el 1 de enero. Mírelo en Ajustes → «El corte y el número» y
avísenos antes de facturar.

**El corte solo se puede poner más tarde antes de la primera factura de
verdad.** En cuanto emita una desde la app, el corte ya no puede quedar después
de la fecha de esa factura: primero habría que anularla con su nota de crédito.
Por eso se decide el 31 de diciembre. Las anuladas (la del ensayo) no cuentan.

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
| 64 | Las que el libro tiene cobradas están marcadas cobradas en su obra | Abra la Bandeja: la marca sola. Si después sigue el aviso, márquela en la obra: Dinero → la factura → «Marcar cobrada». |
| 72 | Desde el corte, ninguna factura se hizo fuera de la app | Es lo esperado si ese día usó el plan B (§8.8) y la factura ya está en la ficha de su obra. |
| 85 | Los datos de la empresa y el «How to pay» están puestos | Llénelos en Ajustes. |

Las filas 10, 20 y 30 (y la 40 y la 90) son «cuadres»: si una falla, la
página de Facturas no pinta nada y sale en rojo, y el cierre del mes se
detiene. Las demás son avisos: salen en amarillo arriba de la página y no
frenan. La 60 y la 62 no pueden encenderse el mismo día: cuentan dos días.

### 8.2. Cómo facturar

Hay tres formas. La app pone el número; usted nunca lo escribe.

**Antes de facturar un hito que viene de 2026.** La app solo sabe que un hito
ya se facturó si esa factura está en la ficha de la obra **y unida a su hito**.
Una factura hecha dentro de QuickBooks que no esté así no cuenta: la app
dejaría facturar el hito otra vez, y el cliente recibiría dos facturas por lo
mismo.

**Lo que el borrador avisa (con el arreglo del 31 de diciembre).** Para que
salgan estos avisos hacen falta dos cosas, en este orden: la app nueva
publicada (en cada teléfono y computadora se cierra y se abre otra vez), y
después el archivo `docs/conta/arreglos/2026-12-31-hito-quiza-ya-cobrado.sql`
pegado en el SQL Editor. Hasta entonces la app no avisa de nada de esto. Con
las dos cosas puestas, al abrir el borrador de un hito la app mira las facturas
de esa obra hechas fuera de la app y «Cobrado», y lo dice (los textos y qué
hacer con cada uno, en §8.3):

- en **rojo**, si en la obra hay una factura hecha fuera de la app, sin unir a
  ningún hito, por el mismo monto que este hito (un dólar arriba o abajo). No
  deja emitir hasta que usted marque «Ya miré en QuickBooks: no es este hito»;
- en **amarillo**, si hay una factura de fuera que cobra más que el hito (pudo
  llevar varias cosas juntas), o si «Cobrado» de la obra no cuadra con sus
  facturas por un monto que alcanza para este hito.

**Lo que la app no ve.** Estos avisos ayudan, pero no sustituyen mirar:

- una factura que está en QuickBooks y **no** está en la ficha de la obra;
- una factura de fuera por **menos** que el hito (un abono, un pago parcial);
- y al revés: una factura suelta que es de otra cosa (un extra) hace salir el
  aviso aunque el hito no se haya facturado. Ese aviso no se apaga solo: sale
  cada vez que prepare un hito de ese monto o menor en esa obra. El amarillo
  no frena; el rojo pide la casilla cada vez.

Por eso, con avisos o sin ellos, la primera vez que facture una obra en enero:

1. Abra la ficha de la obra y toque la pestaña **Dinero**.
2. Mire si sale la señal roja «Cobrado no cuadra». Si sale, pare:
   - si a «Cobrado» le **falta** dinero para llegar a las facturas ya cobradas,
     puede que ese hito ya se cobrara dentro de una factura de QuickBooks;
   - si le **sobra** dinero (pasa de todas las facturas juntas), puede faltar
     en la ficha una factura de QuickBooks. Si en esa obra usó «Ya cobré sin
     factura», puede ser por eso, y entonces está bien.
   - **Cuidado al usar «Ya cobré sin factura» en un hito cuyo dinero ya está
     dentro de «Cobrado»:** la app pregunta «¿Le sumo $… a lo cobrado del
     proyecto?». Conteste que **no**. Si dice que sí, ese dinero queda contado
     dos veces.
3. En QuickBooks, mire las facturas de ese cliente. ¿Alguna lleva dentro el
   trabajo de ese hito, aunque sea junto con otras cosas?
4. En Contabilidad → Facturas → «Por facturar», mire los hitos de la obra. El
   que ya tiene su factura la enseña al lado («factura …»). Si uno que ya se
   facturó no la enseña, **no lo facture**: avísenos y lo unimos nosotros. La
   app no tiene botón para eso.

La consulta `docs/conta/consultas/2026-12-31-antes-del-corte.sql` saca de una vez
lo que la app sabe de esas obras: un hito con una factura suelta del mismo
monto, y las obras donde «Cobrado» no cuadra. La corremos nosotros o quien le
ayude. Solo lee. Lo que solo está en QuickBooks no lo ve: el paso 3 hay que
hacerlo igual.

**a) Por hito** (lo normal en una obra con contrato)

1. Abra la ficha de la obra, toque la pestaña **Dinero** y, en «Hitos de
   pago», toque **«Facturar ▾»** en el hito. Se abre una hoja con dos opciones: toque **«Facturar»** (la
   otra, «Ya cobré sin factura», no es para esto). O bien: Contabilidad →
   Facturas → «Por facturar», busque la obra y toque «Facturar» en el hito.
   - Debe abrirse el borrador, con el aviso «Borrador del hito listo:
     míralo antes de emitir» (desde la ficha) o «Borrador listo: míralo
     antes de emitir» (desde «Por facturar»).
2. Lea los avisos del borrador (§8.3) y la factura de abajo.
3. Si el título del hito está en español (por ejemplo «Pago único al
   completar»), el borrador lo avisa. Toque **«Cambiar»** y pase a inglés
   **las dos cosas**: la «Descripción de la línea (en inglés)» y el «Detalle
   (opcional, en inglés)». El detalle también suele venir en español («Al
   terminar el trabajo»): si cambia solo la descripción, el aviso rojo sigue. Esa
   descripción sale también como «Milestone» en el
   recuadro de la obra.
4. Toque **«Emitir la factura»**, marque «La revisé y se emite así» y toque
   **«Emitir»**.
   - Si el borrador traía el aviso rojo de la factura hecha fuera de la app,
     sale además la casilla **«Ya miré en QuickBooks: no es este hito»**.
     Márquela solo después de abrir esa factura en QuickBooks y ver que cobra
     otra cosa. Si cobra este hito, no emita: tire el borrador y avísenos.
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

**En las tres:** mire el recuadro «Retención» del borrador. Si no le retienen
nada, debe decir $0.00.

**La retención, cuando el estimado la traía.** Si la obra nació de un estimado
con retención, sus hitos **ya vienen rebajados** y tienen al final un hito
aparte, «Retainage — … retenido». Pero la app vuelve a descontar la retención
al facturar: la descontaría **dos veces**, sin avisar. Lo arreglamos en enero.
Mientras tanto, en esas obras, una sola vez y antes de la primera factura:

1. Contabilidad → Facturas → «Por facturar» y busque la obra.
2. En «Retención: …» toque **«Cambiar»**, escriba `0` y toque **«Guardar la
   retención»**.
3. Si después el borrador avisa en amarillo «Es a un contratista y va sin
   retención: si él retiene un porcentaje, ponlo en la obra antes de emitir.»,
   **no le haga caso en esas obras**: la retención tiene que quedarse en 0.
4. El hito «Retainage» se factura al final, cuando le liberen ese dinero. Su
   texto está en español y puede salir así sin aviso: toque «Cambiar» y
   escríbalo en inglés.

Poner un porcentaje en «Retención» solo es correcto en una obra cuyos hitos
están enteros (suman el contrato completo) y no tiene ese hito aparte.

**Las facturas a un contratista** salen con el nombre del contratista y **sin
dirección** debajo de «Bill to». Su ficha no la guarda; es un límite conocido.
Si él la pide, toque «Cambiar» en el borrador y escríbala en «Dirección», en
«A quién se factura». Hay que hacerlo en cada factura.

### 8.3. Los avisos del borrador

En rojo frenan: el botón «Emitir la factura» queda apagado. Dos rojos son
distintos: el del texto en español y el de la factura hecha fuera de la app
dejan el botón encendido y se confirman con una casilla al emitir. En amarillo
solo avisan. Si no hay ninguno, dice «Nada lo frena: se puede emitir.»

| El aviso dice… | Qué hacer |
|---|---|
| «Falta a quién se le factura (el nombre del cliente o del contratista)…» | La obra no tiene el nombre del cliente («Por confirmar» no cuenta). Toque «Cambiar» y escríbalo en «A quién se factura». |
| «Parece que hay texto en español…» | Toque «Cambiar» y páselo a inglés. Si de verdad está bien (un nombre propio), al emitir marque «Lo mando así aunque parezca español (el cliente lo verá tal cual)». |
| «A quién se factura en este borrador … no es lo que tiene la obra ahora…» (amarillo) | Si lo escribió a propósito, siga. Si no, toque «Tomar el de la obra». |
| «El nombre de la obra («…») parece español, y el cliente lo lee…» (amarillo) | Saldrá en casi todas las obras con nombre en español. No frena: es un nombre propio y puede quedarse. Si prefiere que el cliente lo lea en inglés, cámbiele el nombre a la obra antes de emitir. |
| «La regla de ingreso de su tipo de obra … no está confirmada…» (en «Por facturar») | No se puede emitir en ese tipo de obra. Avísenos. |
| «Es a un contratista y va sin retención…» (amarillo) | Si no le retienen, siga. Si la obra tiene un hito «Retainage», siga también: la retención tiene que quedar en 0 (§8.2). |
| «El PDF no sabe escribir…» (amarillo; desde la versión 331) | Un texto trae un signo que saldría como «?» (regla 6). El aviso dice cuál y dónde está. Cámbielo antes de emitir. |
| «En esta obra hay una factura hecha fuera de la app (en QuickBooks) por el mismo monto que este hito y que no está unida a ningún hito…» (rojo; con el arreglo del 31-dic) | El aviso da el número, la fecha y el monto de esa factura. Ábrala en QuickBooks. Si cobra este hito, **no emita**: «Tirar el borrador» y avísenos para unir esa factura a su hito. Si cobra otra cosa, emita y marque «Ya miré en QuickBooks: no es este hito». Si esa casilla no sale, ese aparato tiene la app de antes: ciérrela y ábrala otra vez. |
| «…una factura hecha fuera de la app (en QuickBooks) que no está unida a ningún hito y cobra tanto como este hito o más…» (amarillo) | Mírela en QuickBooks. Si lleva dentro este hito, junto con otras cosas, no emita y avísenos. Si es de otra cosa, siga. |
| «…una factura hecha fuera de la app (en QuickBooks) que cobra más que el hito al que está unida, y lo que sobra alcanza para este hito…» (amarillo) | Lo mismo: mírela en QuickBooks. Si juntó varios hitos y este va dentro, no emita y avísenos. Si no, siga. |
| ««Cobrado» de esta obra dice … y sus facturas ya cobradas suman …: faltan … por contar…» (amarillo) | A «Cobrado» le falta dinero. En la ficha de la obra (Dinero), mire que este hito no esté ya cobrado dentro de otra factura, y ponga «Cobrado» al día: con eso el aviso deja de salir. |
| ««Cobrado» de esta obra dice … y todas sus facturas juntas suman …: sobran … que entraron sin ninguna factura en la ficha…» (amarillo) | Entró dinero que no tiene factura en la ficha. Si es de este hito, no lo facture: márquelo con «Ya cobré sin factura» y, cuando pregunte si lo suma a lo cobrado, diga que **no** (ya está contado). Si es de una factura que solo está en QuickBooks, avísenos para ponerla en la ficha. Si «Cobrado» está mal, corríjalo. |
| Al emitir: «No se emitió nada: en esta obra hay una factura hecha fuera de la app (en QuickBooks) por el mismo monto que este hito…» | Esa factura apareció en la ficha mientras usted tenía el borrador abierto. No se emitió nada. El borrador ya trae el aviso rojo: haga lo que dice y vuelva a emitir. |
| Aparece el botón «Refrescar el borrador» | Algo de la obra cambió desde que se hizo el borrador. Tóquelo y vuelva a mirar. |
| Al emitir, un mensaje de que ya no es lo que vio | Vuelva a mirar el borrador y emita otra vez. No se emitió nada. |

Un borrador que ya no sirve se tira: **«Tirar el borrador»** y **«Tirarlo»**.
No tiene número ni está en el libro.

Un borrador que se quedó abierto de un día para otro: ciérrelo y vuelva a
abrirlo antes de emitir, para ver la fecha de hoy.

### 8.4. Mandar

Haga el PDF y mírelo **antes** de mandar. «Mandar» hace el PDF por su cuenta
si todavía no hay ninguno. Si ese PDF trae un «?», usted se entera cuando el
correo ya salió.

1. Abra la factura emitida.
2. Toque **«Hacer el PDF»**.
   - Debe ver «PDF 1 listo con su enlace de pago (solo cuenta de banco)».
   - Para verlo: «ver el PDF» (el enlace dura 10 minutos), o «Ver» en la
     lista de PDF.
   - Mírelo entero. Si ve un «?» en medio de un texto, no anule la factura ni
     la mande todavía, aunque el aviso de la pantalla diga que la anule:
     avísenos. Si viene de un Enter, la factura vale y se
     vuelve a hacer el PDF. Si viene de un signo (Ω, una carita, o uno que no
     se ve y entró al pegar), casi siempre se anula y se hace otra sin él.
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

**La ficha se pone al día sola.** Cuando un cobro entra al libro, la factura
queda cobrada, el hito pasa a «cobrado» y «Cobrado» de la obra sube una sola
vez. **No marque nada a mano.**

- Si el cliente pagó por el enlace, eso pasa al abrir la Bandeja con el código
  del teléfono (o solo, dos veces al día). Lo ve en la Bandeja, en «Lo que la
  app marcó sola en tus obras».
- Si el cobro llegó a la Bandeja, pasa al tocar «Así es».

Si la ficha sigue como antes, cierre la app y vuelva a abrirla.

**a) El cliente paga por el enlace (cuenta de banco, ACH)**

1. No hay que hacer nada para que entre al libro. Mírelo en **Contabilidad →
   Cobros** (en el menú de la izquierda, «Cobros en línea»), en «Pagos en línea»:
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

Mientras un pago está «verificando la cuenta» o «en camino», la factura no
se puede anular ni se le pide otro enlace.

Si el banco devuelve un pago por cuenta de banco que ya había entrado, en la
obra la factura puede seguir como cobrada. Se arregla con **«Desmarcar el
cobro»** (§10.6, paso 5).

**b) El cliente paga con cheque**

1. Deposite el cheque en el banco como siempre.
2. Cuando el banco lo traiga, abra **Contabilidad → Bandeja**.
   - La tarjeta del depósito debe proponer: «Es el cobro de la factura
     MXP-2027-….»
3. Toque **«Así es»**.
   - Si la tarjeta propone otra cosa, no toque «Así es». Use «¿Qué es?
     Dímelo con tus palabras» y escriba, por ejemplo: «es el pago de la
     factura MXP-2027-0003».

**c) El cliente paga con depósito, Zelle o transferencia**

Igual que el cheque: llega a la Bandeja y «Así es».

**Si se equivocó al registrar un cobro en la Bandeja:** ábrala, baje a «Lo
que contestaste estos días» y toque «Deshacer» en ese movimiento.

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
- una factura con cobros ya aplicados. Si el cobro se registró en la Bandeja,
  deshágalo primero ahí («Lo que contestaste estos días» → «Deshacer») y
  después anule. Si entró por el enlace de pago, avísenos: para eso no hay
  botón;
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
| No sale el PDF, ni con enlace ni sin él, y **todavía no ha emitido** ninguna factura de verdad en la app | Mueva el corte (el paso, y qué día poner, están en `decision-1-enero.md`) y facture por QuickBooks como en diciembre. Avísenos. |
| No sale el PDF y **ya emitió** la factura | Esa factura vale y ya está en el libro. **No la repita en QuickBooks.** Se la manda en cuanto el PDF vuelva. Avísenos ese mismo día. |
| La página de Facturas sale en rojo («La facturación no cuadra») | No emita nada. Avísenos ese mismo día. |
| En la ficha, «Facturar» dice «La base no dijo si hoy se factura aquí o en QuickBooks: no se facturó nada…» | Toque otra vez en un momento. Si sigue, abra Contabilidad → Facturas y facture desde «Por facturar». |

**El plan B de último recurso: ese día, QuickBooks.** Si la app no puede
emitir y la factura no puede esperar a mañana:

1. Haga esa factura **dentro de QuickBooks**, a mano, como en diciembre. El
   botón «Facturar» de la app ya no manda a QuickBooks desde el 1 de enero:
   hay que entrar a QuickBooks.
2. Apunte la obra, el monto y el número que le dio QuickBooks.
3. Avísenos ese mismo día.
4. **Esa factura tiene que quedar en la ficha de su obra, unida a su hito.** La
   ponemos nosotros con lo que apuntó: no hay botón. Mientras no esté, la app
   cree que ese hito sigue sin facturar, lo deja facturar otra vez y **ningún
   aviso lo dice**. No facture ese hito en la app.
5. Cuando ya esté en la ficha, saldrá el aviso «Desde el corte, todas salen de
   la app» (fila 72). Es lo esperado: dice justo que esa factura se hizo por
   fuera.
6. Al día siguiente, con la app arreglada, se sigue en la app. **No** repita en
   la app la factura que ya hizo en QuickBooks: el cliente recibiría dos.

Este plan B solo sirve mientras la conexión con QuickBooks siga encendida. Por
ahora **QuickBooks no se apaga**: también hace falta para saber qué factura
vieja pagó un cliente en línea.

### 8.9. Cada día, cada semana y cada mes

- **Cada día que facture:** al terminar, mire arriba de la página de
  Facturas. Si dice «… factura emitida sin su PDF» o «… sin mandar»,
  termínelas.
- **Cada semana:** en Contabilidad → Cobros (en el menú de la izquierda, «Cobros en
  línea»), mire «Pagos en línea». Si arriba sale «Hay que mirar esto:», haga lo que dice cada renglón.
- **Cada mes, antes de cerrar:** lo de siempre (§6). La lista del cierre
  mira las facturas sola: un cuadre en rojo detiene (fila 172) y los avisos
  avisan (fila 173).

*Para nosotros.* Cada botón y cada mensaje de este §8 se comprobó en el código
de la pantalla de Contabilidad, de la ficha, de la función «facturas», de c11
y de c17, y se volvió a comprobar el 26-dic contra la app publicada (v330). El
§8.5 se corrió el 25-dic en una copia armada como producción: un pago por el
enlace deja sola la factura cobrada, el hito cobrado y «Cobrado» sumado una
vez. La regla 5 cambió el 26-dic, al desplegar la función `facturas` «facturas
2026-12-26.1» (parte los renglones y quita los signos pegados más corrientes
que no se ven, no todos; la 6 se queda) y publicar la app v331. Lo que hay que
quitar de aquí cuando se arregle: «La retención, cuando el estimado la traía»
(la doble retención, para enero). Que
una factura hecha en QuickBooks sin unir a su hito no la note ningún control
también queda para enero.

## 9. El calendario del mes

Para Edgar. Qué hacer y cuándo, con el nombre de cada botón tal como sale en
la app. Todo está en **Contabilidad**. Los ejemplos son inventados.

Un aviso sobre los nombres: la pestaña que se toca lleva el nombre corto
(Bancos, Estados, Cierre, WIP, Cédula, Cobros, Subs, Conexiones). Al
abrirla, el título de la página es el largo, que es el que usamos aquí
(Bancos y tarjetas, Estados financieros, Cierre del mes, WIP (obra en
curso), Cédula de corte, Cobros en línea, Subs y 1099, Conexiones y
seguridad). En el iPad acostado (y en el iPad grande, también de pie) no hay
pestañas: las páginas están en el menú de la izquierda, y Cobros y Conexiones
salen ahí con su nombre largo.

La app trabaja sola en dos momentos: el banco manda sus movimientos cada
mañana, y la ronda revisa los libros cada mañana (§4). Lo suyo es contestar
lo que la app pregunta y, una vez al mes, cerrar.

### 9.1. Dos o tres veces por semana (10 minutos)

1. Abra **Resumen** y lea **«Qué atender»**. Cada renglón lleva a su página.
2. Abra **Bandeja**. Cada movimiento del banco es una tarjeta:
   - si la app propone bien, toque **«Así es»**;
   - si propone otra cosa, escriba qué es en **«¿Qué es? Dímelo con tus
     palabras»**, o elija en **«Más opciones»**;
   - si hay muchos iguales, contéstelos de una vez en **«Decide por grupo»**;
   - si se equivocó: baje a **«Lo que contestaste estos días»** y toque
     **«Deshacer»**.
3. Los recibos: suba la foto de cada compra a su obra. Fuera de
   Contabilidad, en la obra, abra **«Materiales»**; en la tarjeta «Compras y
   recibos» toque **«Registrar compra»** y **«Con foto del recibo»**, elija
   la foto y toque **«Subir recibo»**. El cargo del banco se casa solo con
   su recibo. Si subió recibos y la Bandeja sigue igual, toque **«Casar otra
   vez»**, arriba.

Los pagos a quien cobra por horas salen como «Mano de obra · {persona}»: se
contestan con «Así es», nunca a mano (§6, punto 2).

### 9.2. Una vez por semana (15 minutos)

| Dónde | Qué mirar | Qué hacer |
|---|---|---|
| **Bandeja** | Que no quede nada de más de una semana | Contestarlo. Lo que no sepa, déjelo y pregúntenos: es mejor una tarjeta esperando que una mal contestada. |
| **Bandeja**, arriba | «Llegó el recibo de un cargo que ya habías registrado» | Diga cuál es: **«Es su recibo: cámbialo»** o **«Es otra compra»** (§10.5). |
| **Bandeja → «Registrado solo»** | Lo que entró solo esta semana | Leerlo. Si algo está mal, **«Deshacer»**. |
| **Conexiones y seguridad** | Cada banco debe decir **«activa»** | Si dice «con error»: §10.4. |
| **Cobros en línea** | Si arriba sale **«Hay que mirar esto:»** | Lo que dice cada renglón. |
| **Facturas** (desde enero de 2027) | Avisos arriba: «… sin su PDF», «… sin mandar» | Terminarlas (§8.4). |
| **Nómina** (desde enero de 2027), cada vez que Gusto paga | La nómina nueva | En la tarjeta «Subir el «Payroll journal» de Gusto», toque **«Elegir el archivo (CSV)»**. Abra la nómina y toque **«Postear»** (lo confirma con **«Sí, postearla»**). Después, en **«Cargos de Gusto»**, casar cada cargo del banco con su nómina. Pide el código del teléfono. |

### 9.3. A fin de mes (del día 1 al 5 del mes siguiente, una hora)

En este orden. Cada paso deja listo el siguiente.

1. **El banco, completo.** En **Bancos y tarjetas**, cada cuenta debe tener
   movimientos hasta el último día del mes. Si una no llega (una tarjeta que
   corta a mitad de mes, o un banco desconectado), baje su archivo del banco
   y súbalo con **«Importar un estado de cuenta»** y **«Subir y casar»**.
   El archivo tiene que ser QFX, OFX o QBO (el banco lo llama «Quicken» o
   «QuickBooks»). Un PDF o un CSV no sirve.
2. **La Bandeja, en cero** para ese mes. Nada del mes sin contestar.
3. **Conciliar.** En **Conciliar**, por cada cuenta: elija la cuenta, ponga
   la «Fecha de corte» (el último día del mes) y el «Saldo final del
   statement» tal como lo dice el banco, y toque **«Calcular»**.
   - Si cuadra, sale **«Confirmar la conciliación»**: tóquelo.
   - Si no cuadra, la página dice qué sobra o qué falta. Lo que está «En el
     banco y no en libros» se arregla con **«Resolverlos en la bandeja»**. No
     cambie el saldo para que cuadre.
4. **La nómina del mes** (desde enero de 2027): todas posteadas y con sus
   cargos casados. Después, en Nómina → **«Ajustes»**, toque **«Repartir a
   las obras»**.
5. **WIP** (obras de precio fijo). En **WIP (obra en curso)**, revise el
   costo total estimado de cada obra; la que no toca este mes, **«Dejarla
   fuera este mes»** (en algunas obras el botón dice «Dejarla fuera este mes
   (con su nota)»). La app le pide una nota: escriba por qué. Después toque **«Postear el ajuste de WIP»**. Si cambia
   algo de una obra después, el botón pasa a decir **«Volver a postear el
   ajuste»**: tóquelo otra vez.
6. **Depreciación**, si hay activos. En **Cierre del mes → «Activos fijos»**,
   toque **«Depreciar {mes}»** (por ejemplo, «Depreciar octubre 2026»).
7. **Facturas cobradas.** La app las marca sola en su obra (§8.5). Si la lista
   del cierre avisa de alguna, abra la **Bandeja** con el código del teléfono y
   vuelva a mirar. Si sigue, márquela usted: fuera de Contabilidad, en la
   obra, **Dinero** → la factura → **«Marcar cobrada»**. Solo avisa: no
   detiene el cierre.
8. **Subs y 1099.** En **Subs y 1099**: a cada pago «sin nombre», diga de
   quién es; de lo «sin clasificar», diga si fue un servicio o no; y tenga
   al día el COI de quien trabajó ese mes (§6, punto 6). Hágalo cada mes:
   en enero, con el año entero junto, cuesta mucho más. Solo avisa: no
   detiene el cierre.
9. **Cédula de corte.** En **Cédula de corte**, lo que salga «no cuadra» o
   sin auxiliar se explica ahí mismo. Solo avisa: no detiene el cierre.
10. **Cerrar.** En **Cierre del mes → «El cierre»**:
    - toque **«Volver a revisar»**;
    - la tarjeta «… lo que detiene el cierre» debe decir **«nada»**, en
      verde. Si lista algo, cada renglón dice dónde se arregla (§4);
    - toque el botón rojo **«Cerrar octubre 2026»** (con el mes que toque);
    - escriba la frase que pide, en mayúsculas: `CERRAR OCTUBRE 2026`;
    - toque **«Cerrar octubre 2026 para siempre»**.

    Cerrar pide el código del teléfono y no se deshace (§5).
11. **El paquete del mes para el contador.** Al cerrar, la app guarda sola el
    mayor, la balanza y los estados. En el mismo apartado toque
    **«Descargar el cierre»** y, si quiere el PDF, **«Imprimir los estados
    (PDF)»**. Guarde los archivos y mándeselos al contador desde su correo.
    (La app todavía no los manda sola por correo.) Si en vez de «Descargar
    el cierre» sale **«Volver a exportar»**, el guardado no terminó:
    tóquelo.
12. Mientras dure la comparación con QuickBooks: **Estados financieros →
    «Contra QuickBooks»**.

Un mes no cerrado no es una urgencia: se puede cerrar el día 10. Lo que no
se debe hacer es cerrar con algo sin entender.

### 9.4. Cada trimestre

- **Nómina → «941 · 940 · RT-6»**: teclee lo que presentó Gusto
  (**«Teclearla»**) y compare con el libro.
- **Cierre del mes → «Reserva»**: mire la reserva de impuestos. Cuando pague
  un estimado, **«Marcar un pago como estimado»**.
- **Cierre del mes → «DR-15»**: lo que toca declarar de use tax.

### 9.5. A fin de año, para el contador

1. Cierre diciembre como cualquier mes (§9.3).
2. **Estados financieros → «Para el contador»**: elija el año y el
   formulario de la empresa. Si el contador ya dijo cuál es, marque «El
   contador ya confirmó este formulario».
   - Si sale en rojo **«Algo de este paquete no cuadra»**, no lo mande:
     avísenos.
   - Si sale **«Este paquete NO es el año entero.»** (pasa con 2026: la app
     empieza en octubre), el contador necesita también lo de QuickBooks.
3. Descargue las tres cosas y mándeselas: **«Imprimir o guardar como PDF»**,
   **«Descargar la balanza con sus líneas (CSV)»** y **«Descargar el resumen
   por línea (CSV)»**.
4. **Subs y 1099 → «1099»**: la hoja del 1099, con cada pago ya dicho de
   quién es. Si lo hizo cada mes (§9.3, paso 8), aquí solo queda revisarla.

## 10. Los problemas típicos

Para Edgar. De cada cosa: qué se ve, qué hacer y qué **no** hacer. Los
mensajes van como salen en la app.

La regla para todos: **si no entiende un rojo, no toque nada, copie el
mensaje y avísenos.** Ninguna de estas cosas pierde datos por esperar un día.

### 10.1. La Bandeja no carga

| Qué se ve | Qué quiere decir | Qué hacer |
|---|---|---|
| Tarjeta roja **«Sin señal»** | No hay internet. La contabilidad no guarda nada en el teléfono. | Cuando vuelva la señal, **«Reintentar»** (o espere: lo reintenta sola). |
| Tarjeta roja **«La base no contestó bien»**, con un mensaje | La base tardó o falló esa vez. | Toque **«Reintentar»**. Si sigue igual, salga de Contabilidad y vuelva a entrar. Si sigue a los 10 minutos, copie el mensaje y avísenos. |
| Tarjeta roja **«El control del banco no cuadra»**, con una tabla (Vista, Trajo, Debía, Detalle) | Un control está en rojo y la página no pinta nada a propósito. | §10.2. |
| Franja amarilla **«Las recomendaciones de la Bandeja («Así es», «Dímelo» y lo que entra solo) no contestaron: …»** | La parte nueva de la Bandeja falló; los movimientos salen con sus opciones de siempre. | Puede seguir con esas opciones, o esperar y abrir la Bandeja más tarde. Si dura todo el día, avísenos. |
| **«No pude terminar de mirar … movimientos»** | Hay muchos pendientes y no dio tiempo. | Nada: se contestan igual con «Dímelo» o «Más opciones», y al abrir la Bandeja otra vez lo reintenta. |
| **«No pude poner la Bandeja al día (lo que contestaste sí se guardó).»** | Su respuesta quedó guardada; falló volver a leer la lista. | Si dice «Lo intento otra vez en un momento», espere. Si no, toque **«Casar otra vez»**, arriba. No conteste lo mismo otra vez. |
| Aviso amarillo **«Primero activa el código del teléfono (Conexiones y seguridad) y entra con él: «Así es» y «Dímelo» lo piden. Mientras tanto, «Más opciones» sigue aquí abajo.»** | «Así es» y «Dímelo» piden el código del teléfono, y usted entró sin él o todavía no lo tiene activado. | Si ya lo tiene activado: salga y entre otra vez con el código. Si no: actívelo en **Conexiones y seguridad** y entre con él. No cuente con «Más opciones» mientras tanto: sin el código, su lista «Elige de la lista qué es» y el «Así es» de los botones de «Lo que dice el banco» también salen apagados, así que casi no deja registrar nada. No es otro fallo: es el mismo código que falta. |
| Un título **«Falta … en la base»** (en otra página) | Esa parte todavía no está puesta en la base. | **«Reintentar»**; si sigue, avísenos. No es un error suyo. |

Lo que no se hace: registrar a mano en otro lado lo que la Bandeja no deja
contestar. Espera sin problema.

### 10.2. Un control en rojo

Cada página revisa sus números antes de pintarlos. Si algo no cuadra, **la
página no enseña cifras**: es a propósito, porque pintar una cifra dudosa
sería peor. El título dice de qué es:

- «El control del banco no cuadra» (Resumen, Bancos, Bandeja, Conciliar)
- «El control de los estados no cuadra» (Estados financieros)
- «El costo por obra no cuadra», «El WIP no cuadra»
- «La facturación no cuadra» (§8.8), «Los cobros en línea no cuadran»
- «La nómina no cuadra» (con su botón **«Volver a mirar»**)
- «La cédula no cuadra», «Los subs no cuadran», «La IA contable no cuadra»

Qué hacer:

1. Lea el **Detalle** de la tarjeta: casi siempre dice qué pasó y dónde.
2. Si el detalle manda a algo de todos los días (un cargo sin clasificar, un
   recibo que llegó tarde, una cuenta sin conciliar), hágalo en su página.
3. Si no lo entiende, o habla de «libro», de «cadena» o de un mes cerrado:
   **no toque nada** y avísenos con una foto de la tarjeta (§4).
4. Mientras esté en rojo, el mes no se cierra. Es lo esperado.

Hay un rojo que es normal y se arregla solo al contestar: el del recibo que
llegó después de registrar su cargo. Sale dentro de la Bandeja con sus dos
botones (§10.5) y no tapa la página.

Lo que no se hace nunca: cambiar un número para que el control se ponga
verde (§1, regla 3).

### 10.3. Un pegado en el SQL Editor se para con MX000

Cuando le pedimos pegar un archivo en el SQL Editor de Supabase, el archivo
comprueba primero que todo esté como espera. Si algo no lo está, **se para
solo** con un error que nombra `MX000` y una frase en español.

- **No quedó nada a medias.** Un archivo que se para con MX000 no cambió
  nada. No hay que deshacer nada.
- Lea la frase. Lo más frecuente es que pida pegar antes otro archivo, o que
  diga que ese arreglo ya no hace falta.
- Si pide otro archivo y lo tiene en la lista que le mandamos, péguelo y
  después repita este.
- Si no, copie el mensaje entero y mándenoslo. **No** cambie nada dentro del
  archivo, no lo pegue por trozos y no lo repita una y otra vez.

Cuando un pegado sale bien, contesta con filas que empiezan por «ok: …».
Compárelas con las que le mandamos: si falta una o dice otra cosa, avísenos
antes de seguir con el siguiente archivo.

Otra cosa distinta: con un archivo muy grande, el editor a veces enseña un
**error de red** aunque la base siga trabajando. No cierre la pestaña ni
cambie de ventana, espere unos minutos y avísenos antes de pegarlo otra vez.

### 10.4. Plaid desconectado (el banco no manda movimientos)

Cómo se nota: en Resumen → «Qué atender» sale **«{Banco} (Plaid) pide
volver a conectar.»**, o en Bancos y tarjetas una cuenta lleva días sin
movimientos nuevos.

1. Entre con el código del teléfono.
2. Abra **Conexiones y seguridad** (la pestaña «Conexiones») y busque
   «Conexión automática con el banco (Plaid)». El banco con problema dice **«con error»** y debajo
   «Error: …».
3. Toque **«Volver a conectar»**. Se abre la ventana segura de Plaid: entre
   con el usuario y la clave **del banco**. La app nunca los ve.
4. Toque **«Sincronizar ahora»**.
   - Debe ver «Sincronizado: … movimientos nuevos» o «Sincronizado: nada
     nuevo en el banco».
5. Si junto al banco dice **«… sin fijar»**: elija a qué cuenta va cada
   cuenta del banco. Hasta fijarlas todas no se sincroniza nada.

Si no se deja reconectar hoy, no pasa nada: baje el archivo de movimientos
desde la página del banco y súbalo en **Bancos y tarjetas → «Importar un
estado de cuenta» → «Subir y casar»**. Bájelo en formato QFX, OFX o QBO
(«Quicken» o «QuickBooks»); un PDF o un CSV no sirve.

Cuando Plaid vuelva, lo que ya entró por archivo **no se cuenta dos veces**,
pero puede que la app le pregunte:

- Si el banco lo describe igual que el archivo, la app lo reconoce sola. Al
  sincronizar lo dice: «… ya estaba(n)».
- Si lo describe distinto (pasa a menudo), entra en la Bandeja con el
  aviso «Se parece al del {día} «…»». Al sincronizar lo dice: «… posible(s) duplicado(s)». La tarjeta pide: «Se
  parece a otro movimiento que ya está. Dime primero si es el mismo o es
  otro: está en «Más opciones».»
  Para contestar, abra **«Más opciones»** en esa tarjeta. Abajo, en **«Lo
  que dice el banco»**, hay dos botones:
  - Es el mismo que subió por archivo (lo normal aquí): toque el botón que
    empieza por **«Es el mismo (no entra)»**. La app se lo repite en llano:
    «Es el mismo movimiento que ya entró por otro lado: este no cuenta.»
  - De verdad son dos (dos compras iguales esos días): toque **«Es otro
    movimiento»**. La app contesta: «Es otro movimiento, distinto del que ya
    estaba: los dos cuentan.»
  - Si la frase dice lo que usted quiere, toque **«Así es»**. Sin ese
    toque no se registra nada. Si se equivocó de botón, **«Cancelar»**.
    (Si la app pide un motivo, escríbalo en una frase.)
- **No** lo registre como un gasto nuevo ni diga que es otro «para quitarlo
  de la Bandeja»: el gasto quedaría dos veces. Si duda, compare con el
  estado de cuenta del banco: si ahí sale una sola vez, es el mismo.

Lo que no se hace: tocar **«Desconectar»** para «empezar de cero». Avísenos
antes.

### 10.5. Un recibo que no casa

**a) Hay un cargo en la Bandeja y no tiene recibo.** La tarjeta dice:
«¿Tienes la foto del recibo de esta compra? Súbela a su obra y este cargo
se casa solo con ella.»

1. Suba la foto a su obra: en la obra, **«Materiales»** → **«Registrar
   compra»** → **«Con foto del recibo»** → **«Subir recibo»** (§9.1).
2. Vuelva a la Bandeja y toque **«Casar otra vez»**.

**b) Subió el recibo y el cargo sigue sin casar.** Casi siempre es que el
monto o la fecha no son los del banco (una propina, dos tickets en un solo
cargo, un recibo leído con un número mal).

1. Mire el recibo en su obra («Materiales»). Si el monto se leyó mal,
   corríjalo ahí con el lápiz del recibo («Corregir total, proveedor o
   descripción») y, en la Bandeja, toque «Casar otra vez».
2. Si el recibo está bien y aun así no casa, dígalo en la tarjeta del cargo
   con **«¿Qué es? Dímelo con tus palabras»**. Por ejemplo: «es el recibo de
   ZZ Supply del martes, con propina».
3. **No** registre el cargo como un gasto nuevo «para salir del paso»: el
   gasto quedaría dos veces.

**c) Registró el cargo y el recibo llegó después.** Arriba de la Bandeja
sale **«Llegó el recibo de un cargo que ya habías registrado»**, con la
nota «Hasta que digas cuál de las dos cosas es, ese gasto está dos veces en
el libro.»

- Si es el recibo de ese cargo: **«Es su recibo: cámbialo»**.
- Si es otra compra del mismo monto: escriba el porqué y toque **«Es otra
  compra»**.

Mientras no conteste, el control del banco lo dice en rojo («ningún ticket
después de clasificar»). Es lo esperado y se quita al contestar.

### 10.6. Un cheque devuelto

Cómo se nota: el banco trae una salida por el monto de un cheque que usted
ya había depositado. En la Bandeja, su tarjeta dice: «Parece un cheque que
el banco devolvió: se devuelve su cobro (en «Más opciones») y la factura
vuelve a quedar por cobrar. No es un gasto.»

1. En esa tarjeta, toque **«Más opciones»**. Abajo, en **«Lo que dice el
   banco»**, toque el botón del cheque. Empieza de una de estas dos
   maneras:
   - **«Devolver el cobro del {día} por {monto}…»** (lo normal), o
   - **«Rebotó el cheque de la factura #…»**.

   Si hay varios botones «Devolver el cobro del…», elija el del día y el
   monto del depósito que rebotó.
2. Al tocarlo todavía no se registra nada. La app le repite en llano lo que
   va a hacer, con una de estas frases:
   - «Es un cheque que el banco devolvió: se deshace el cobro del {día} por
     {monto} y la factura vuelve a quedar por cobrar.»
   - o, si la factura es de QuickBooks y se cobró antes de octubre de 2026:
     «Es un cheque devuelto de la factura #…: vuelve a quedar por cobrar
     ($…).»

   Las dos hacen lo mismo para usted: la factura vuelve a quedar por
   cobrar. Si es eso, toque **«Así es»**. Si no, **«Cancelar»**.
   - Si «Así es» sale apagado, entró sin el código del teléfono: salga y
     entre con él (§10.1).
   - Si en «Lo que dice el banco» no hay ningún botón que empiece por
     «Devolver el cobro» o «Rebotó el cheque», no elija otro: avísenos.
3. **No** lo clasifique como un gasto. El dinero no se gastó: se lo siguen
   debiendo.
4. Si el banco cobra una comisión por la devolución, llega como otro cargo
   aparte. Ese sí es un gasto del banco.
5. El libro queda bien, pero en la obra la factura puede seguir marcada como
   cobrada. Si es así, quítele la marca: en **Contabilidad → Facturas**, baje
   al final de la lista y abra **«Facturas cobradas»** («para desmarcar un
   cobro…»). En esa factura toque **«Desmarcar el cobro»**, escriba «Por qué
   (queda escrito)» y toque otra vez **«Desmarcar el cobro»**.
   - Si la app no la deja y dice que el libro la tiene cobrada entera, el
     cobro no se deshizo: repita el paso 1, o avísenos.
6. Avísele al cliente. Cuando pague otra vez, el depósito llega a la
   Bandeja como un cobro nuevo de esa factura: «Así es».

### 10.7. Una factura mal emitida

Una factura emitida no se edita ni se borra. Se anula y se hace otra:

1. Abra la factura y toque **«Anular con nota de crédito»**, escriba por
   qué y toque **«Anular»**.
2. Si sale «Su enlace de pago sigue activo en Stripe…», toque
   **«Desactivar el enlace»**.
3. Avísele al cliente: el PDF que ya tiene no dice que está anulada.
4. Haga la buena desde cero. Lleva número nuevo.

Si todavía era un borrador, no hay nada que anular: **«Tirar el borrador»**.
Todos los casos (la que ya tiene un cobro, la que tiene un pago en camino,
la hecha en QuickBooks) están en el §8.6.

### 10.8. Otros casos, en una línea

| Qué pasa | Qué hacer |
|---|---|
| Contestó mal un movimiento en la Bandeja | «Lo que contestaste estos días» → **«Deshacer»**, y contéstelo bien. |
| Confirmó una conciliación y estaba mal | En Conciliar, ábrala y toque **«Reabrir (con su motivo)»**. |
| Posteó el WIP y después cambió algo de una obra | **«Volver a postear el ajuste»**. |
| Cerró el mes y apareció un papel de ese mes | Nada a mano: entra solo en el mes abierto (§5). |
| Cerró el mes y un asiento estaba mal | No se reabre. Avísenos: se corrige con un reverso en el mes abierto (§5). |
| Al cerrar, el guardado falló («Sin señal: no se exportó nada…») | El mes sí quedó cerrado. Con señal, **«Volver a exportar»**. |
| La app pide el código del teléfono y no lo tiene a mano | Sin él no se cierra, no se factura y no se conectan bancos. Si perdió el teléfono, avísenos (§7). |
| Algo «entró solo» y no debía | Bandeja → «Registrado solo» → **«Deshacer»**. Ahí mismo decide si lo de ese comercio deja de entrar solo. |
| «Dímelo» dice «La IA está apagada…» o «La IA llegó a su tope de gasto de este mes…» | Elija usted en «Más opciones». El tope se mira en Conexiones y seguridad. |

## 11. Decisiones pendientes de la portada

Para Edgar. La portada es **Contabilidad → Resumen**. Hay tres cosas que
hoy funcionan con un valor «de fábrica» y que le toca confirmar a usted.
**Ninguna frena nada ni cambia el libro:** solo cambian lo que la portada
enseña. Los estados financieros dicen lo mismo decida lo que decida.

### 11.1. ¿Se ve el dinero de la nómina sin el código del teléfono?

*En llano.* Quien entra a Contabilidad sin el código del teléfono, ¿puede
ver en la portada cuánto costó la nómina?

- **Hoy («libro», de fábrica):** sí ve los totales (lo que costó cada mes,
  lo que se debe). Lo de cada nómina **nunca** se ve sin el código, con
  ninguna de las dos opciones.
- **La otra («codigo»):** sin el código, la tarjeta de la nómina y la de
  gastos no escriben ese dinero; dicen «con el código del teléfono».

*Recomendación:* dejarlo en **«libro»**. Esconderlo en la portada no lo
protege de verdad, porque el mismo total sigue a la vista en Estados
financieros. Lo que de verdad protege es tener activo el código del
teléfono en su cuenta: con él activo, quien entra sin el código no ve nada
de Contabilidad.

*Si no se decide:* se queda en «libro». Nada se rompe. Si un día prefiere
«codigo», nos avisa: es cambiar una palabra y pegar un archivo.

### 11.2. Los términos de las facturas: ¿a cuántos días vencen?

*En llano.* La portada ordena lo que le deben por lo vencido que está
(corriente, 1–30 días, 31–60…). Para las facturas viejas de QuickBooks la
app no sabe a cuántos días las daba usted, así que usa el número de
**Facturas → Ajustes → «Días para pagar (0 = Due on receipt)»**. Hoy es 0:
toda factura cuenta como vencida desde el día siguiente.

Ojo: ese mismo número es el que pone la fecha de vencimiento en las
facturas nuevas que salgan de la app.

*Recomendación:* ponga ahí lo que de verdad dicen sus contratos. Si cobra
al entregar la factura, deje el 0. Si da 15 o 30 días, ponga 15 o 30: lo
vencido de la portada se acomoda solo. El archivo 29 deja 0 días y, en
«Términos (opcional, en inglés)», un año de garantía de mano de obra; eso es lo
que el cliente lee en la factura. Si quiere otra cosa, cámbielo **después del
ensayo y antes del 2 de enero** (sin tocar Enter dentro de los términos: §8,
regla 5). En el ensayo se deja como está, como dice su guía
(`docs/conta/guia-ensayo-facturacion.md`).

*Si no se decide:* se queda en 0. La portada enseñará como «vencido» dinero
que quizá todavía está en plazo, y las facturas nuevas dirán «Due on
receipt». No pasa nada grave, pero el cliente lee esa fecha.

### 11.3. La regla del WIP en ventas (para hablar con el contador)

*En llano.* El WIP es el ajuste de fin de mes de las obras de precio fijo:
corrige el ingreso para que cuente lo trabajado y no lo facturado. Se
postea el último día y se deshace solo el día 1. La pregunta es cómo lo
enseña la portada:

- **Hoy:** «Ventas» enseña lo facturado, **sin** el ajuste del WIP (el
  ajuste va al lado, dicho). «Resultados» sigue el libro, salvo ese
  «deshacer» del día 1 mientras el mes nuevo no tiene su propio ajuste: lo
  enseña aparte, para que el mes no empiece con una cifra rara.
- **Las otras:** todo el WIP dentro de las cifras, o todo aparte.

*Recomendación:* dejarlo como está y enseñárselo al contador cuando reciba
el primer paquete. Es la forma que menos confunde mes a mes. Si él prefiere
otra, se cambia en un solo sitio.

*Si no se decide:* sigue como hoy. Los estados financieros y el paquete del
contador no cambian con esta regla; solo cambia cómo se lee la portada.

*Para nosotros.* Los botones y mensajes de los §9 y §10 se comprobaron el
9-dic-2026 en el código de la pantalla de Contabilidad y de la ficha (base
34d3ab6). En «Más opciones → Lo que dice el banco» hay dos textos
distintos: el del **botón** es el de c6 (`v_banco_bandeja.opciones`, pasado
por `bnOpcionLlana`): «Devolver el cobro del…», «Rebotó el cheque de la
factura #…», «Es el mismo (no entra)», «Es otro movimiento»; el de la
**confirmación** (la caja con «Así es» y «Cancelar», que sale tras
`fn_bandeja_validar`) es el de c17 (`fn_bandeja_opcion_texto`: el cheque
devuelto tiene dos frases, la de `fn_banco_devolver` —lo normal— y la de
`fn_banco_clasificar` con `factura_id` —factura de QuickBooks cobrada antes
del corte—; el posible duplicado, las dos de `fn_banco_duplicado`). Sin el
código del teléfono, ese «Así es» y la lista de «Más opciones» salen
apagados.
Lo de Plaid y el archivo (§10.4) sigue las reglas 2 y 3 de la importación en
c6: repetido solo con la misma fecha, monto y descripción; si no, «posible
duplicado» y espera la respuesta. La foto del recibo se sube en la pantalla
«Materiales» de la ficha (no en «Gastos», que solo lista). Las tres decisiones salen de la
cabecera de `c16-tablero.sql` («▶ PARA DECIDIR» y
`fn_tablero_nomina_criterio()`) y de `docs/conta/fases/tablero-c16.md`; la
cuarta de esa lista (cómo proyectar lo vencido) no está en PENDIENTES
«C-P27» y no se trae aquí. El §10.6, paso 5, se puso al día el 26-dic: el
botón «Desmarcar el cobro» existe desde el 18-dic (C-F38).
