# Guía del ensayo de facturación — una hora, entre el 15 y el 17 de diciembre

Para Edgar. Es el ensayo en vivo del punto 7 del plan de C-P3: hacer una
factura de prueba de punta a punta desde la app, con una obra inventada, y
dejar todo como estaba.

Los nombres y los montos de esta guía son inventados («ZZ Test Project»,
«Test Client», 5 dólares). Use esos mismos.

**Qué prueba el ensayo.** Cuatro cosas que ninguna prueba nuestra puede ver,
porque viven en sus cuentas:

- que Stripe deja crear el enlace de pago;
- que el enlace solo ofrece pagar con cuenta de banco;
- que el correo sale de verdad y llega;
- que el PDF se guarda y se abre.

**Qué queda para siempre después del ensayo.** No se borra nada, porque el
libro no se borra nunca:

- la factura `MXP-2026-0001`, anulada;
- su nota de crédito `NC-2026-0001`; las dos juntas suman cero en diciembre;
- la obra «ZZ Test Project», marcada como terminada;
- el PDF de prueba, guardado.

En enero la primera factura de verdad sale igual con el número
`MXP-2027-0001`.

---

## Reglas del ensayo (léalas antes de empezar)

1. **Hágalo un día en que no vaya a facturar nada en QuickBooks.**
2. **Hágalo de corrido, en una hora.** No lo deje a medias de un día para
   otro.
3. **Mientras dure el ensayo, no toque «Facturar» en ninguna obra de
   verdad.** Durante esa hora, ese botón abre la factura en la app y ya no la
   manda a QuickBooks.
4. **NO pague la factura de prueba.** Solo se mira el enlace. Si se paga, la
   factura ya no se puede anular (ver el paso 9).
5. **No siga adelante si un paso no sale como dice aquí.** Apunte lo que vio
   y avísenos ese mismo día. Al final hay una hoja para apuntar.
6. Entre a la app **con el código del teléfono**. Emitir, mandar y anular lo
   piden.

---

## Antes del ensayo (el día anterior, 15 minutos)

Si algo de esta parte no está, el ensayo no se hace todavía.

### A1. Que nosotros le hayamos dicho «ya está»

Tres cosas son nuestras o de quien despliega. Pregúntenos si están:

- el arreglo `2026-12-05-facturas-a.sql` pegado;
- la función `facturas` nueva desplegada;
- la app publicada con la pantalla nueva.

Cómo comprobarlo usted: en el paso A3, el botón «Comprobar» tiene que
existir. Si no lo ve en Ajustes, la app publicada es la de antes: avísenos.

### A2. Ajustes llenos

1. Abra **Contabilidad**.
2. Toque la pestaña **Facturas**.
3. Toque **Ajustes**.
   - Debe ver: una tarjeta titulada «Lo que sale en la factura».
4. Revise que estén llenos, **en inglés**:
   - «Nombre de la empresa (como sale en la factura) · obligatorio»;
   - «Licencia» (solo el número);
   - «Dirección», «Teléfono», «Web»;
   - «Correo (el de las facturas)»: de su dominio verificado, no un Gmail;
   - «How to pay (en inglés) · obligatorio»;
   - «Días para pagar (0 = Due on receipt)»: 0;
   - la casilla «Ofrecer el pago en línea por cuenta de banco (ACH, con
     Stripe)»: marcada.
5. Si cambió algo, toque **«Guardar los ajustes»**.
   - Debe ver el aviso «Ajustes de la factura guardados».
6. Suba al principio de la página.
   - Debe ver la tarjeta «Hasta el corte se factura por QuickBooks», con la
     etiqueta «faltan … días».
   - **No** debe ver una franja amarilla que empiece por «Para emitir
     falta…».

Si sale otra cosa:

- Sale «Para emitir falta…»: falta el nombre de la empresa o el «How to
  pay». Toque «Ponerlos en Ajustes» y llénelos.
- Debajo del «How to pay» sale un aviso amarillo que dice que «habla de un
  enlace de pago»: quite de ese texto las palabras link, click, button,
  Stripe, QR o «pay online». La app pone el enlace sola.

Qué apuntar: nada, si todo está.

### A3. «Comprobar»

1. En esa misma página de Ajustes, baje hasta «¿Sale el correo y el pago en
   línea?».
2. Toque **«Comprobar»**.
   - Debe ver tres renglones en verde:
     - «El correo (Resend): la llave está.»
     - el de quién manda el correo, que puede decir una de dos cosas, y
       las dos valen si están en verde:
       - «Quién manda el correo: el correo de la empresa (Ajustes): …» con
         el nombre de su empresa y su correo de facturas; o
       - «Quién manda el correo: FACTURAS_REMITENTE (puesto).» Quiere decir
         que el remitente lo pusimos nosotros en Supabase, y manda ese en
         vez del correo de Ajustes.
     - «Los cobros en línea (Stripe): la llave real (restringida) y sus
       secretos están.»
   - Debajo siempre sale una nota gris: «Lo que esto no puede ver…». Es
     normal: eso es justo lo que prueba el ensayo.

Si sale otra cosa:

- Un renglón rojo que empieza por «Falta:» o «falta la llave»: no haga el
  ensayo. Mándenos el texto tal cual.
- «Quién manda el correo: ninguno.»: falta el correo en Ajustes (paso A2).
- «Quién manda el correo: FACTURAS_REMITENTE (no vale).» en rojo, con otro
  renglón «Falta: FACTURAS_REMITENTE no tiene la forma…»: el remitente que
  pusimos en Supabase está mal escrito. No haga el ensayo y avísenos: lo
  arreglamos nosotros.
- «La función «facturas» no está desplegada…» o «…es la de antes»: falta el
  despliegue (paso A1). Avísenos.
- «…la llave es de PRUEBA (rk_test_)…»: avísenos. Con esa llave los enlaces
  no cobran y la app no registra nada.

Qué apuntar: cuál de las dos formas salió en «Quién manda el correo», y los
renglones que no salgan en verde, copiados.

### A4. «Probar la llave»

1. En Contabilidad, toque la pestaña **Conexiones**.
2. Baje a la tarjeta **«Cobros en línea (Stripe)»**.
   - Debe ver las etiquetas «conectado» y «cuadra». **No** debe ver «modo de
     prueba».
3. Toque **«Probar la llave»**.
   - Debe ver: «La llave contesta en todo lo que la app usa (modo real).» y
     debajo una lista con una ✓ en cada renglón.

Si sale otra cosa:

- Algún renglón con ✗: la propia pantalla dice qué permiso falta y dónde se
  pone (Stripe → Developers → API keys). Apunte cuál y avísenos.
- El botón está apagado: entró sin el código del teléfono. Salga y entre
  con él.

Ojo: esta prueba no ve si la llave puede **crear enlaces**. Eso lo dice el
paso 5 del ensayo.

### A5. En Stripe: el pago por cuenta de banco

Esto se mira en la página de Stripe, no en la app. No lo pudimos comprobar
desde aquí; los nombres de los menús pueden variar.

1. Entre a su cuenta de Stripe.
2. Busque los métodos de pago (Settings → Payment methods).
3. Mire que **ACH Direct Debit** (cuenta de banco de EE. UU.) esté activo.
4. Mire cuánto le deja cobrar Stripe por pago y por semana con ACH.

Si ACH no está activo, o el tope es más bajo que una factura normal suya:
pídale a Stripe que lo active o lo suba, y avísenos. El ensayo se puede
hacer igual, pero el paso 5 va a fallar y lo dirá.

Qué apuntar: activo sí o no, y el tope.

---

## El ensayo (una hora)

### Paso 1. Crear la obra de prueba (5 min)

1. Abra **Proyectos**.
2. Toque **«+ Nuevo proyecto»**.
   - Debe ver una ventana titulada «Nuevo Proyecto».
3. Llene así:
   - «Nombre del proyecto»: `ZZ Test Project`
   - «Categoría»: **Servicio**
   - «Etapa inicial»: **En ejecución**
   - «Cliente»: **déjelo vacío** (es a propósito, para el paso 4)
   - «Correo del cliente»: su propio correo
   - lo demás, vacío.
4. Toque **«Crear proyecto»**.
   - Debe ver el aviso «Proyecto creado ✓» y la ficha de la obra.

Ojo: el equipo verá «ZZ Test Project» en la lista de proyectos desde este
momento (el propio formulario lo dice: «…lo ve todo el equipo al
instante»). Avíseles antes de que es una prueba y que no la toquen.

Por qué «Servicio»: una obra de servicio no entra en el avance de obra
(WIP), así que la prueba no ensucia el cierre.

Si sale otra cosa: «No se pudo crear: …». Apunte el texto y pare.

Qué apuntar: nada, si todo salió.

**Sobre el hito de prueba.** La ficha no tiene un botón para añadir un hito
a mano: los hitos nacen del estimado o del contrato. Por eso el ensayo usa
una factura **por horas (T&M)**, que no necesita hito. Prueba lo mismo:
Stripe, el correo y el PDF no dependen de la forma de la factura. La
factura por hito se explica en `OPERACION.md` (§8.2) y ya está probada en
nuestras copias.

### Paso 2. Poner la fecha de cambio en hoy (3 min)

1. Vaya a **Contabilidad → Facturas → Ajustes**.
2. Baje y abra **«El corte y el número»**.
3. En «Desde qué día se factura aquí (antes, por QuickBooks)» ponga **la
   fecha de hoy**.
4. Toque **«Guardar los ajustes»**.
   - Debe ver una pregunta que dice: «Con el corte en el … , desde HOY el 🧾
     de cada hito abre la factura aquí y ya **no** la manda a QuickBooks. Si
     es solo para probar, vuelve a poner el corte en su día cuando
     termines.»
5. Toque **«Sí, mover el corte»**.
   - Debe ver arriba la tarjeta **«Se factura aquí»**, con la etiqueta «por
     la app».
   - Debajo del título de la página debe decir: «la siguiente,
     `MXP-2026-0001`».

Si sale otra cosa:

- Sigue diciendo «Hasta el corte se factura por QuickBooks»: la fecha que
  puso es de mañana o después. Repita con la de hoy.
- El número que sigue no es `MXP-2026-0001`: apunte cuál es y pare. Puede
  que ya exista una factura con ese número hecha por fuera.

Qué apuntar: la hora a la que movió el corte.

### Paso 3. Preparar el borrador por horas (5 min)

1. En Facturas, toque **«Por facturar»**.
2. En «Buscar» escriba `ZZ`.
   - Debe ver la tarjeta «ZZ Test Project», con «Sin hitos de pago: se
     factura por porcentaje o T&M.»
   - **No** debe ver un aviso amarillo que diga «La regla de ingreso de su
     tipo de obra («servicio») no está confirmada».
3. Toque **«T&M…»**.
4. Llene la línea **así, con la descripción en español a propósito**:
   - «Descripción (en inglés)»: `Horas de electricista`
   - «Tipo»: Horas
   - «Cantidad»: `1`
   - «Unidad (en inglés)»: `hr`
   - «Precio»: `5.00`
5. Toque **«Preparar el borrador»**.
   - Debe ver el aviso «Borrador listo: míralo antes de emitir».
   - Debe ver la tarjeta «Borrador · ZZ Test Project» y, debajo, la factura
     como la verá el cliente, con la palabra «DRAFT».

Si sale otra cosa:

- Sale el aviso de la regla de ingreso: pare y avísenos. Hay que confirmar
  esa regla antes de enero de todos modos.
- No aparece la obra: quite lo escrito en «Buscar» y toque «Todas».

Qué apuntar: nada, si todo salió. Si salió el aviso de la regla de ingreso,
su texto.

### Paso 4. Los avisos del borrador (10 min)

El borrador debe traer **dos avisos en rojo**. Son los dos que queremos ver
funcionar.

**Aviso 1, «Por confirmar».** Debe decir:

> Falta a quién se le factura (el nombre del cliente o del contratista):
> ponlo en el borrador o en la obra.

Sale porque dejó el cliente vacío. La app guarda «Por confirmar» en la obra
y eso ya no llega a la factura como si fuera un nombre.

Mire también la factura de abajo: en «Bill to» **no** debe decir «Por
confirmar». Debe salir una raya (—) y su correo.

**Aviso 2, el español.** Debe decir:

> Parece que hay texto en español (una línea) y lo que ve el cliente va en
> inglés: cámbialo, o confirma que está bien así.

Además, el botón **«Emitir la factura»** debe estar apagado, y debajo debe
decir «No se emite todavía: lo que está en rojo lo frena (2 cosas).»

Ahora arregle los dos:

1. Toque **«Cambiar»**.
2. En la línea, cambie la descripción a: `Electrician labor (test)`
3. En «A quién se factura», en «Nombre», escriba: `Test Client`
4. Mire que en «Correo» esté su correo.
5. Toque **«Guardar el borrador»**.
   - Debe ver el aviso «Borrador guardado: mira cómo queda».
   - Los dos avisos rojos deben haber desaparecido.
   - Puede quedar un aviso **amarillo** que dice que a quién se factura en
     el borrador «no es lo que tiene la obra ahora». Es normal aquí: lo
     escribió a mano. No frena.
   - El botón «Emitir la factura» debe estar encendido.
6. Mire la factura de abajo, despacio:
   - arriba, el nombre, la licencia y los datos de su empresa;
   - «INVOICE» y «DRAFT · the number is set when issued»;
   - «Bill to»: Test Client y su correo;
   - «Project»: ZZ Test Project;
   - una línea «Electrician labor (test)», 1 hr × $5.00, $5.00;
   - «How to pay»: su texto;
   - «Amount due»: $5.00;
   - «Terms»: «Payment is due on receipt.» y su texto;
   - **nada en español**.

Si sale otra cosa:

- No sale el aviso del español con «Horas de electricista»: apúntelo. Es
  una falla nuestra.
- En «Bill to» sale «Por confirmar»: apúntelo. Es una falla nuestra.
- Algo de su empresa está mal escrito: corríjalo en Ajustes **ahora**,
  vuelva al borrador y toque «Cambiar» y «Guardar el borrador» para que lo
  tome. Después de emitir ya no cambia.

Qué apuntar: si salieron los dos avisos (sí o no), y cualquier cosa de la
factura que no le guste.

### Paso 5. Emitir (3 min)

1. Toque **«Emitir la factura»**.
   - Debe ver: «Vas a emitir la factura a **Test Client** por **$5.00**.
     Recibe su número (el siguiente: `MXP-2026-0001`), la fecha de hoy y
     entra al libro. **Después ya no se cambia**…»
2. Marque **«La revisé y se emite así»**.
3. Toque **«Emitir»**.
   - Debe ver el aviso «Emitida la factura MXP-2026-0001».
   - En la tarjeta: «Emitida MXP-2026-0001 (asiento …). Ahora, el PDF y
     mandarla.»
   - La etiqueta de la factura pasa a «emitida».
   - Un renglón gris: «Se paga en línea por cuenta de banco (ACH): el
     enlace se pide al hacer el PDF.»

Si sale otra cosa:

- «Emitir pone la factura en el libro: pide el código del teléfono…»: salga
  y entre con el código.
- Un mensaje que dice que lo que se ve cambió y hay que mirarlo otra vez:
  mírelo y vuelva a tocar «Emitir la factura». No es una falla.
- Cualquier otro mensaje rojo: no quedó nada hecho (emitir es todo o nada).
  Apunte el texto y pare.

Qué apuntar: el número de la factura y el del asiento.

### Paso 6. El PDF y el enlace de pago (7 min)

1. En «El PDF», toque **«Hacer el PDF»**.
   - Debe ver «Haciendo el PDF (y el enlace de pago)…» unos segundos.
   - Después: el aviso «PDF 1 listo con su enlace de pago (solo cuenta de
     banco)».
   - En la lista: «PDF 1», la etiqueta «el que vale» y «con enlace de pago
     (solo cuenta de banco) por $5.00».
   - Un renglón verde: «PDF listo: ver el PDF (el enlace dura 10 minutos).»
2. Toque **«ver el PDF»**.
   - Debe abrirse el PDF. Mire: el número `MXP-2026-0001`, sus datos, Test
     Client, la línea, «Amount due $5.00», el «How to pay», y un renglón
     «Pay $5.00 online by bank transfer (ACH)» con el enlace y un código QR.

**Este es el paso que prueba Stripe.** Si aquí sale el enlace, la llave
puede crear enlaces.

Si sale otra cosa:

- Un aviso amarillo que nombra a Stripe («A la llave de Stripe le falta el
  permiso de escribir Payment Links…», «Stripe no dejó el enlace solo por
  cuenta de banco…», «Stripe no contestó…»): **apunte el texto entero**. Es
  lo más importante del ensayo. Después toque el botón que sale al lado,
  **«Hacer el PDF sin enlace de pago»**, y siga con el paso 7. El resto del
  ensayo vale igual.
- «La función «facturas» no está desplegada…»: pare y avísenos. Vaya al
  paso 9 para anular.
- «Falta el código del teléfono…»: entre con él.
- El PDF se abre pero algo se ve mal (el logo, un texto cortado): apúntelo,
  con una captura de pantalla si puede. Siga.

Qué apuntar: si salió con enlace (sí o no) y, si no, el mensaje.

### Paso 7. Mandársela a usted mismo (7 min)

1. En «Envíos», toque **«Mandar por correo»**.
   - Debe ver un formulario con «Para», «Copia a alguien más (opcional)»,
     «Asunto (en inglés)» y «Mensaje (opcional, en inglés)».
   - «Para» ya trae su correo. El asunto ya dice «Invoice MXP-2026-0001
     from …» con el nombre de su empresa.
2. Mire que en «Para» esté **su propio correo** y ninguno más.
3. Deje el mensaje vacío.
4. Toque **«Mandar»**.
   - Debe ver «Mandando el correo (con el PDF)…».
   - Después: el aviso «Mandada la MXP-2026-0001».
   - En «Envíos»: «Correo a …» con su dirección, la hora y un código de
     Resend.
5. Abra su correo. Espere hasta cinco minutos. Mire también en spam.
   - **De:** el nombre de su empresa y su correo de facturas. Si en el
     paso A3 salió «FACTURAS_REMITENTE (puesto)», el «De» es el que pusimos
     nosotros en Supabase y puede no ser igual al de Ajustes: es normal.
   - **Asunto:** «Invoice MXP-2026-0001 from …».
   - Arriba, el membrete de la empresa.
   - «Hello Test Client,» y «Please find attached invoice MXP-2026-0001
     from … for ZZ Test Project.»
   - Una tabla: Invoice, Date, Due («On receipt»), Amount due ($5.00).
   - Un botón azul: **«Pay $5.00 by bank transfer»**.
   - «How to pay» con su texto.
   - «Please reference invoice MXP-2026-0001.»
   - Adjunto: `Invoice-MXP-2026-0001.pdf`. Ábralo: es el mismo PDF.
6. Toque «Responder» en ese correo, sin mandar nada. Mire a qué dirección
   contestaría: debe ser su correo de facturas.

Si sale otra cosa:

- «Falta quién manda el correo…»: falta el correo en Ajustes. Póngalo,
  guarde y vuelva a tocar «Mandar por correo».
- «Resend no aceptó la llave o el remitente (…): mira RESEND_API_KEY y que
  el dominio del remitente esté verificado.»: el correo de Ajustes no es de
  su dominio verificado. Apunte el texto. Corrija el correo en Ajustes y
  mande otra vez.
- «El servicio de correo (Resend) no contestó: no salió nada…»: espere dos
  minutos y mande otra vez.
- Un aviso que nombra a Stripe y el botón **«Mandar sin enlace de pago»**:
  tóquelo. Sale el mismo correo, sin el botón azul. Apunte el texto del
  aviso.
- «El asunto o el mensaje parecen español…»: escriba el mensaje en inglés.
- «El correo salió (…) pero no quedó apuntado…»: toque **«Apuntar el
  envío»**. No vuelva a mandar.
- La app dice «Mandada» y a los diez minutos no hay correo, ni en spam:
  apúntelo, con la hora. No lo mande cinco veces.
- El membrete no se ve (un cuadro roto): apúntelo. No frena.

Qué apuntar: la hora del envío, si llegó, cuánto tardó, si cayó en spam, y
cómo se ve el «De».

### Paso 8. Mirar el enlace de pago, sin pagar (5 min)

1. En el correo, toque el botón **«Pay $5.00 by bank transfer»**.
   - Debe abrirse una página de Stripe con el nombre de su empresa, «Invoice
     MXP-2026-0001» y $5.00.
   - **Solo** debe ofrecer pagar con cuenta de banco (US bank account).
     **No** debe ofrecer tarjeta.
2. **Cierre la página. No pague.**

Por qué no se paga, y por qué no hay «modo de prueba»:

- Su Stripe está con la llave de verdad. El modo de prueba pide cambiar las
  llaves en Supabase, y con una llave de prueba la app no registra nada
  (lo dice ella misma: «La función tiene una llave de prueba (rk_test_): no
  se registra nada»). No sirve para ensayar.
- Un pago de verdad por cuenta de banco tarda unos cuatro días hábiles.
  Mientras va en camino, la factura no se puede anular. Cuando entra, queda
  cobrada y tampoco se puede anular. El ensayo no quedaría limpio.

**Por eso el cobro no se ensaya en diciembre.** Lo que verá en enero con el
primer cobro de verdad está en `OPERACION.md` (§8.5). Esa parte sí está
probada en nuestras copias, con pagos simulados.

Si sale otra cosa:

- La página ofrece **tarjeta**: apúntelo y avísenos **ese mismo día**. Es
  grave: la app no sabe registrar el recargo de la tarjeta.
- La página dice que el enlace no está activo: apúntelo.

Qué apuntar: qué formas de pago ofreció la página.

**Mire también Cobros en línea (2 min).** En Contabilidad, toque la pestaña
**Cobros**. En «Facturas por cobrar» debe estar la `MXP-2026-0001` con
«Debe $5.00» y la etiqueta «enlace activo». No toque nada ahí.

### Paso 9. Anular con nota de crédito (5 min)

1. Vuelva a **Facturas** y abra la `MXP-2026-0001`.
2. Toque **«Anular con nota de crédito»**.
   - Debe ver: «Anular la MXP-2026-0001: no se borra; se hace su nota de
     crédito (el espejo del asiento) y la buena se hace aparte, con número
     nuevo. Lo que el cliente recibió no cambia: avísale.»
3. En «Por qué» escriba: `Ensayo de facturación`
4. Deje la fecha vacía.
5. Toque **«Anular»**.
   - Debe ver el aviso «Anulada la MXP-2026-0001».
   - En la tarjeta: «Anulada MXP-2026-0001 con la nota de crédito
     NC-2026-0001 (asiento …).»
   - La etiqueta pasa a «anulada», en rojo.
   - «Debe hoy»: $0.00.
   - Un aviso amarillo: «Su enlace de pago sigue activo en Stripe:
     desactívalo para que nadie la pague.»
6. Toque **«Desactivar el enlace»**.
   - Debe ver el aviso «Enlace de pago desactivado».
7. Abra otra vez el botón azul del correo.
   - La página de Stripe debe decir que el enlace ya no está activo.

Si sale otra cosa:

- «La factura … tiene un pago por cuenta de banco … : no se anula ahora.» o
  «…tiene cobros aplicados…»: alguien pagó. No intente nada más. Avísenos
  ese mismo día; el corte se queda en hoy hasta que lo resolvamos.
- No sale el aviso del enlace: si en el paso 6 hizo el PDF sin enlace, es
  lo normal. Si lo hizo con enlace, vaya a **Cobros**, busque la factura y
  toque **«Desactivar»**. Apúntelo.
- Ojo: el PDF que ya le llegó por correo **no** dice que está anulada. Con
  un cliente de verdad hay que avisarle. Lo arreglamos en enero.

Qué apuntar: el número de la nota de crédito y si el enlace quedó
desactivado.

### Paso 10. Dejar todo limpio (5 min)

Aquí no se borra nada. Se anula y se cierra.

**Primero, devolver la fecha de cambio. No se levante sin hacer esto.**

1. Vaya a **Facturas → Ajustes → «El corte y el número»**.
2. Ponga la fecha en **1 de enero de 2027**.
3. Toque **«Guardar los ajustes»**.
   - Debe ver: «Con el corte en el … , el 🧾 de cada hito vuelve a mandar la
     factura a QuickBooks hasta ese día; aquí solo se preparan borradores.»
4. Toque **«Sí, mover el corte»**.
   - Debe ver arriba «Hasta el corte se factura por QuickBooks».
   - Debajo del título: «se numeran desde el corte (…): la primera,
     `MXP-2027-0001`».

Si sale otra cosa:

- «Hay facturas emitidas por la app (y sin anular) desde el … : el corte no
  se pone después de esa fecha. Si fueron de prueba, anúlalas primero.»:
  la factura de prueba no quedó anulada. Vuelva al paso 9.
- La primera no es `MXP-2027-0001`: apúntelo y avísenos.

**Después, lo demás:**

5. En **Facturas**, toque el filtro «Borradores».
   - Debe decir «Borradores (0)». Si quedó alguno de prueba, ábralo y toque
     **«Tirar el borrador»** y después **«Tirarlo»**. Un borrador sí se
     tira: no tiene número ni está en el libro.
6. Toque el filtro «Anuladas».
   - Debe estar la `MXP-2026-0001`, con «nota de crédito NC-2026-0001».
7. Mire arriba de la página de Facturas.
   - **No** debe haber ninguna tarjeta roja ni avisos amarillos nuevos.
8. Abra **Proyectos**, la ficha de «ZZ Test Project», y toque **«Marcar
   completado»**.
   - Antes pregunta: «¿Marcar «ZZ Test Project» como completada?». Diga
     que sí.
   - La obra no se puede borrar: ya tiene movimientos en el libro. Si lo
     intenta, la app dice «…ya tiene movimientos en el libro contable: no se
     puede borrar. Si ya no se trabaja en ella, márcala Completado (o No
     aprobado).» Es lo correcto.
9. Borre el correo de prueba de su bandeja, si quiere. Eso no toca nada.

Qué apuntar: la hora a la que devolvió el corte.

---

## Lo que depende del paquete B (todavía no está en producción)

El «paquete B» es el arreglo que hace que la ficha de la obra se entere sola
de un cobro. **No hace falta para el ensayo**, porque en el ensayo no se
cobra nada. Mientras no esté pegado:

- **[Paquete B]** Cuando un cliente paga, el hito de la ficha **no** pasa
  solo de «facturado» a «cobrado».
- **[Paquete B]** Cuando el cliente paga por el enlace, la factura **no**
  queda marcada «pagada» en la ficha, y «Cobrado» de la obra no sube solo.
- **[Paquete B]** El portal del cliente enseña el hito como «Invoiced» y no
  como «Paid» hasta que usted lo marque.

Qué se hace a mano mientras tanto está en `OPERACION.md` (§8.5). En el
ensayo no hay nada que marcar en la ficha: la factura de prueba se anula
sin cobrarse.

---

## Hoja para apuntar

Cópiela y mándenosla por el chat al terminar.

```
Día y hora de inicio:
A3 Comprobar: ¿los tres renglones en verde? (si no, el texto):
A4 Probar la llave: ¿todo con ✓? (si no, cuál falta):
A5 Stripe: ¿ACH activo?            Tope por pago:
Paso 2: hora en que puse el corte en hoy:        ¿decía MXP-2026-0001?
Paso 4: ¿salió el aviso de «Falta a quién se le factura»?
        ¿salió el aviso del español?
        ¿algo mal en la vista previa?
Paso 5: número de la factura:          asiento:
Paso 6: ¿PDF con enlace? (si no, el mensaje entero):
Paso 7: hora del envío:        ¿llegó?        ¿en cuánto?        ¿spam?
        «De» del correo:
        ¿se ve el membrete?
Paso 8: formas de pago que ofreció Stripe:
Paso 9: nota de crédito:           ¿enlace desactivado?
Paso 10: hora en que devolví el corte al 1-ene-2027:
         ¿dice que la primera es MXP-2027-0001?
Cualquier mensaje rojo que no esté en la guía (copiado tal cual):
```

---

## Si algo se tuerce y no sabe cómo seguir

1. No toque «Facturar» en ninguna obra de verdad.
2. Si la factura de prueba está emitida: anúlela (paso 9).
3. Devuelva el corte al 1 de enero de 2027 (paso 10).
4. Avísenos con la hoja de arriba.

Si no puede anular ni devolver el corte: déjelo así, **no facture nada ese
día** y avísenos. Mientras el corte esté en hoy, una factura hecha en
QuickBooks enciende un aviso en la app («desde el corte, todas salen de la
app»). No rompe nada, pero es mejor evitarlo.

---

*Para nosotros.* Cada botón y cada mensaje de esta guía se comprobó contra
`js/conta.js`, `js/app.js`, `index.html` y `supabase/functions/facturas/index.ts`
(base ea5f4ac), y el recorrido entero (Ajustes, obra de servicio, corte en
hoy, borrador T&M con sus dos avisos, emitir, anular, corte de vuelta, la
obra que no se borra) se corrió el 9-dic en una copia armada como
producción; los textos de la base son los que devolvió. No se pudo
comprobar: la página de pago de Stripe, sus menús, y cómo pinta cada
programa de correo el mensaje. El plan: `C-P3`, punto I13. La fase:
`docs/conta/fases/f10-facturacion-wip.md`.
