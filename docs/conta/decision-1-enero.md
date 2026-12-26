# El corte del 1 de enero: ¿se queda o se mueve?

Para Edgar. Se lee y se decide el **31 de diciembre**, con el ensayo ya hecho
(`guia-ensayo-facturacion.md`).

**Qué pasa solo.** A las 00:00 del 1 de enero de 2027, hora de Miami, el botón
«Facturar» de cada hito deja de mandar la factura a QuickBooks y la abre en la
app. No hay que tocar ni recargar nada. El reloj es el de la base, no el del
teléfono. A los empleados no les cambia nada.

## Deje el corte en el 1 de enero solo si todo esto es verdad

1. **Los Ajustes están llenos.** Contabilidad → Facturas no dice «Para emitir
   falta…». Están los datos de la empresa y el «How to pay» (los pone el
   archivo 29; también se pueden escribir en Facturas → Ajustes, y para eso no
   hace falta mover el corte).
2. **«Comprobar» sale limpio.** Facturas → Ajustes → «Comprobar»: tres
   renglones en verde. Ojo: «Comprobar» **no** prueba el PDF.
3. **Ya salió un PDF de prueba en la app de verdad.** Se hizo el ensayo, la
   factura de prueba quedó **anulada** y el corte volvió al 1 de enero. Sin PDF
   no hay factura que entregar: es lo único que no tiene otra salida. Mejor si
   también se probaron el correo y el enlace de pago.
4. **La app conoce todo lo ya facturado en QuickBooks.** En cada obra abierta:
   - lo facturado según la app es lo mismo que dice QuickBooks;
   - cada factura de QuickBooks está en la ficha de su obra, **unida a su
     hito**;
   - en la ficha de la obra no sale la señal roja «Cobrado no cuadra». Sale
     cuando «Cobrado» no llega a las facturas ya cobradas, y también cuando
     pasa de todas las facturas juntas. Ojo: si en esa obra usó «Ya cobré sin
     factura», puede salir por eso; entonces está bien;
   - en el inicio **no sale** la tarjeta «QuickBooks: mira esto» (cuando no
     hay nada que mirar, esa tarjeta no aparece).

   Si falta una factura, la app dejaría facturar ese hito otra vez y ningún
   aviso lo diría.
5. **La retención no se descuenta dos veces.** En las obras que nacieron de un
   estimado con retención (tienen al final un hito «Retainage»), la retención
   de la obra en Facturas está en **0**. Solo se pone un porcentaje si a usted
   le retienen de verdad y los hitos de esa obra están enteros. El paso está en
   `OPERACION.md`, §8.2.
6. **QuickBooks sigue conectado.** No se apaga todavía: hace falta para saber
   qué factura vieja pagó un cliente en línea, y como último recurso.
7. **La app está al día en sus aparatos.** Ciérrela y ábrala una vez ese día.
   La versión se ve tocando el círculo con su inicial, arriba a la derecha:
   «Versión 330» o un número mayor.

Los puntos 1, 3 y 5 los comprobamos nosotros de una vez con la consulta
`docs/conta/consultas/2026-12-31-antes-del-corte.sql`. Solo lee. Del punto 4,
la consulta enseña lo que la app sabe: un hito con una factura suelta del
mismo monto, las obras donde «Cobrado» no cuadra y lo facturado en cada obra.
Lo que solo está en QuickBooks no lo puede ver: eso se compara a mano, obra
por obra.

## Si el punto 3 no es verdad (no salió ningún PDF): mueva el corte

Hágalo **antes** de emitir la primera factura de verdad. El paso exacto:

1. Contabilidad → Facturas → **Ajustes**.
2. Abra **«El corte y el número»**.
3. En «Desde qué día se factura aquí (antes, por QuickBooks)» ponga el día
   que le digamos. Si no ha podido hablar con nosotros, ponga el **1 de
   febrero de 2027**: después se puede adelantar.
4. Toque **«Guardar los ajustes»**.
   - Si lo hace el 31 de diciembre o antes, se guarda sin preguntar nada.
     Debe ver el aviso «Ajustes de la factura guardados».
   - Si lo hace el 1 de enero o después, sale primero una pregunta: «Con el
     corte en el …, el 🧾 de cada hito vuelve a mandar la factura a
     QuickBooks hasta ese día; aquí solo se preparan borradores.» Toque
     **«Sí, mover el corte»**. En el iPhone la pregunta sale debajo del
     botón: baje.
5. Suba al principio de la página.
   - Debe ver «Hasta el corte se factura por QuickBooks» y, en ese mismo
     cuadro, el día nuevo: «se podrán emitir desde el …».

Hasta ese día el botón de cada hito manda a QuickBooks, igual que en
diciembre.

**Para adelantarlo después**, haga los pasos 1, 2 y 3 con el día que le
digamos y toque «Guardar los ajustes». Ponga hoy o un día que no haya llegado,
nunca uno que ya pasó.

- Si pone un día que no ha llegado, se guarda sin preguntar, aunque ya sea
  enero. Arriba sigue «Hasta el corte se factura por QuickBooks», con el día
  nuevo.
- Si pone el de hoy, sale una pregunta: «Con el corte en el …, desde HOY el 🧾
  de cada hito abre la factura aquí y ya no la manda a QuickBooks…». Toque
  **«Sí, mover el corte»**. Arriba debe decir «Se factura aquí».

El corte se puede mover las veces que haga falta mientras no haya ninguna
factura de la app viva. Las anuladas no cuentan.

**Si lo que no es verdad es el punto 2**, pregúntenos antes de mover nada. Si
falla solo el correo o Stripe, no es obligatorio mover el corte: hay otra
forma de seguir (abajo). Si «Comprobar» dice «La función «facturas» no está
desplegada…», no saldría el PDF: cuenta como el punto 3.

**Si lo que no es verdad es el 4 o el 5, y es de una sola obra**, no hace falta
mover el corte. No facture **esa** obra hasta arreglar su ficha. Las demás, sí.

## Lo que deja de tener vuelta fácil

Cuando emita la primera factura de verdad desde la app, el corte ya **no se
puede poner después de la fecha de esa factura**. Primero habría que anularla,
con su nota de crédito. Por eso se decide el 31 de diciembre y no el 2 de
enero.

## Si el 2 de enero algo falla, con el corte ya pasado

- **Falla el enlace de pago:** «Hacer el PDF sin enlace de pago», y al
  mandarla «Mandar sin enlace de pago». El cliente paga como dice el «How to
  pay».
- **Falla el correo:** abra el PDF, guárdelo, mándelo usted y toque «Entregada
  en mano».
- **No sale el PDF y todavía no emitió ninguna de verdad:** mueva el corte (el
  paso de arriba) y facture por QuickBooks como en diciembre. Avísenos.
- **No sale el PDF y ya emitió:** esa factura vale y ya está en el libro. **No
  la repita en QuickBooks.** Se manda en cuanto el PDF vuelva. Avísenos.
- **En el PDF sale un «?» en medio de un texto:** no anule la factura ni la
  mande todavía, aunque el aviso de la pantalla diga que la anule. Avísenos y
  le decimos cuál de las dos cosas es. Si viene de un
  Enter, la factura vale y el PDF se vuelve a hacer. Si viene de un signo (Ω,
  una carita, o uno que no se ve y entró al pegar), casi siempre se anula y se
  hace otra sin él: el signo ya quedó escrito en la factura.
- **Los Ajustes estaban vacíos:** llénelos en Facturas → Ajustes y emita. No
  hace falta mover nada.

Hasta que le avisemos, no toque Enter dentro de «Notas al cliente», «How to
pay» ni «Términos»: escriba todo seguido, en un solo renglón. Tampoco pegue en
la factura ni en los Ajustes un texto copiado de otro sitio: puede traer signos
que no se ven y que salen como «?». Cuando le avisemos, el Enter ya no dará
problemas, y casi ningún signo de los que no se ven. Las caritas y el signo de
ohmio (Ω) seguirán saliendo como «?»: no los use nunca.

Haga siempre el PDF y mírelo **antes** de mandar la factura.
