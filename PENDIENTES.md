# Pendientes de max-power-panel

Última revisión: 20-dic-2026. Este archivo es la lista de trabajo de la app y se mantiene al día aquí.

**Reglas:** el uso se reinicia el viernes, y para mejorar las apps se usa como máximo el 60 %. Cada viernes se propone el plan de la semana, empezando por fallas y prioridad alta. El jueves se proponen puntos chicos si sobra uso. Nada se cambia sin que Edgar apruebe. Al terminar cada punto, se marca hecho con la fecha y se explica en español sencillo. Los puntos se hacen en Opus cuando da el mismo resultado; Fable solo en el punto que lo necesite para salir bien, y antes de empezar se dice por qué. Nunca se baja la calidad ni la seguridad por ahorrar uso.

**Códigos:** C- es contabilidad y O- es operaciones. F = falla, P = fase sin terminar, D = diseño, N = herramienta nueva.

## a. Fallas

- **C-F4**, media, chico: cuando le cuentas con tus palabras un pago de la línea de crédito, la IA dice que hay que darla de alta, y ya lo está.
- **C-F5**, media, mediano: la IA de antes no sabe de la nómina; si apruebas lo que propone para un cargo de Gusto, se salta la página de Nómina.
- **C-F6**, media, mediano: la IA gasta de más: propone en cargos que la Bandeja ya sabe qué son, y lo de una consulta que se corta no se suma al tope del mes.
- **C-F9**, media, mediano: algunos totales los suma el teléfono y no la base, y pueden no cuadrar con el libro por un centavo.
- **C-F10**, media, mediano: las horas de diciembre que se pagan en enero caen en el año siguiente; hay que preguntarle al CPA cómo lo quiere.
- **C-F11**, media, mediano: lo que le retienes a un subcontratista no queda como dinero que le debes; entra al costo el día que le pagas.
- **C-F12**, media, mediano: si rebota el cheque de un cliente, los libros quedan bien, pero en Proyectos la factura sigue como cobrada.
- **C-F13**, media, mediano: otros cargos de un prestamista, como un seguro o una comisión, salen cada mes como si fueran la cuota.
- **C-F14**, media, chico: si deshaces una corrección de monto en la Bandeja, la corrección se queda puesta y la app no te lo dice.
- **C-F15**, media, chico: si un préstamo nuevo del mismo prestamista llega con el nombre de la línea de crédito, la app lo toma por la línea y no deja corregirlo (depende de tu respuesta).
- **C-F29**, media, chico: la Bandeja propone una obra «porque la cuadrilla estuvo allí ese día» en cargos que nunca llevan obra: los préstamos, los seguros, las suscripciones y lo personal (salió al preparar el cierre de octubre y noviembre, 9-dic; semana del 11 al 17-dic). **Hecho y revisado del 13 al 15-dic; en producción desde el 16-dic (lote del 14-dic pegado y app v319 publicada).**
- **C-F30**, media, mediano: para un cargo de miles de dólares de un proveedor de material, la Bandeja propone una obra chica de servicio; falta un tope de sensatez y poder repartir por obra un pago que cubre varias facturas del proveedor (9-dic; semana del 11 al 17-dic). **Hecho y revisado del 13 al 15-dic; en producción desde el 16-dic (lote del 14-dic pegado y app v319 publicada).**
- **C-F31**, media, chico: lo que ya contestaste para que entre solo (por ejemplo, compras a plazos o peajes) no se aplica a los cargos que ya estaban esperando; falta un botón «aplicar a los que esperan» (9-dic; semana del 11 al 17-dic). **Hecho y revisado del 13 al 15-dic; en producción desde el 16-dic (lote del 14-dic pegado y app v319 publicada).**
- **C-F32**, baja, chico: cargos que la app ya sabe qué son siguen esperando en la Bandeja: los intereses y la anualidad de las tarjetas; hay que ver por qué (9-dic; semana del 18 al 24-dic). **Hecho y revisado el 17-dic (en Fable); en producción desde el 18-dic (archivos 12 a 15 pegados y la app v321 publicada).**
- **C-F33**, media, mediano: un cobro que llega con el nombre de la empresa del cliente, y no el suyo, no se casa con su factura aunque el monto sea exacto; falta poder decir «este pagador es este cliente» (9-dic; semana del 11 al 17-dic). **Hecho y revisado del 13 al 15-dic; en producción desde el 16-dic (lote del 14-dic pegado y app v319 publicada).**
- **C-F34**, baja, chico: el mismo comercio sale en varios grupos de la Bandeja (alguno en más de 10) porque el banco le pega códigos distintos (9-dic; semana del 18 al 24-dic). **Hecho y revisado el 17-dic (en Fable); en producción desde el 18-dic (archivos 12 a 15 pegados y la app v321 publicada).**
- **C-F35**, media, chico: un mismo cargo que llega por el archivo del banco y por la conexión automática con textos distintos no se detecta como repetido, y podría contarse dos veces (9-dic; semana del 11 al 17-dic). **Hecho y revisado del 13 al 15-dic; en producción desde el 16-dic (lote del 14-dic pegado y app v319 publicada).**
- **C-F36**, media, chico: las transferencias que te mandan los clientes llegan sin el nombre de quien paga; hay que ver si la conexión con el banco lo trae en otro campo (9-dic; semana del 11 al 17-dic). **Hecho y revisado del 13 al 15-dic; en producción desde el 16-dic (lote del 14-dic pegado y app v319 publicada).**
- **C-F37**, alta, chico: la conexión con QuickBooks no trajo a la app algunas facturas de octubre a diciembre: las de un cliente sin obra en la app y las partes de una factura con trabajos en varias casas; sin ellas sus cobros no tienen contra qué casar (9-dic; se arregla con tu sí, antes de cerrar noviembre). (15-dic: es la pregunta 56 de la lista.)
- **C-F38**, baja, chico: varios avisos dicen «desmarca la factura en la obra», pero la ficha no tiene un botón para desmarcar una factura cobrada; hoy solo se puede por la consola técnica (salió en la revisión del 9-dic; semana del 18 al 24-dic). **Hecho y revisado el 17-dic (en Fable); en producción desde el 18-dic (archivos 12 a 15 pegados y la app v321 publicada).**
- **C-F39**, media, chico: la base de verdad va bastante más lenta que la copia de pruebas, y el SQL Editor deja de esperar a los 3 minutos: la prueba de la facturación (c11) se corta sin guardar lo que salió, y dos pruebas a la vez se estorban. Además, varias pruebas de la Bandeja (c17) y del costo por obra (c10) llaman una sola vez a una rutina que corta a los 3 segundos y esperan que lo haga todo de una vez: con la base lenta, la 54 de la Bandeja salió en rojo el 11-dic (registró el primer cargo de prueba y se le acabó el tiempo antes del segundo; las otras causas posibles se miraron en la base y no están). Falta que las pruebas largas guarden su resultado aunque la pantalla deje de esperar y digan cuánto tardan, y que las que llaman a esas rutinas las vuelvan a llamar mientras digan que no terminaron, como hace la pantalla; el arreglo de la 54 ya se probó en una copia lenta y sale bien (salió el 11-dic; semana del 11 al 17-dic). **Hecho y revisado el 14-dic (solo pruebas): las pruebas largas guardan su resultado aunque la pantalla deje de esperar, dicen cuánto tardan, y las que llaman a una rutina con reloj la vuelven a llamar. Van en las pruebas P del lote del 14-dic.**
- **C-F40**, baja, chico: cuando tengas reglas «que lo siguiente entre solo» y la base vaya lenta, si al cargo más viejo con regla lo frena la puerta del banco, la pantalla deja de probar los demás en esa pasada; entran con la rutina de la madrugada o de la tarde, no se pierden (salió en la revisión del 11-dic; semana del 18 al 24-dic). **Hecho y revisado el 17-dic (en Fable); en producción desde el 18-dic (archivos 12 a 15 pegados y la app v321 publicada).**
- **C-F41**, alta, mediano: la app va lenta al cargar y al contestar (lo dijiste el 13-dic). **Lote 1 hecho y revisado el 14 y 15-dic**: en la pantalla, después de cada respuesta solo se releen las tarjetas que cambian y una vez todo cuando paras, el arranque no carga dos veces, el chat no se baja entero y Contabilidad no pide más de 4 lecturas a la vez; en la base, los permisos se revisan una vez por consulta y no una vez por fila, y el control de la cuadrilla va más rápido. En producción desde el 16-dic (archivos 09 y 10 y la app v319). Falta medir otra vez hacia el 25-dic; con eso se decide el lote 2 (índices, y una base más grande solo si hiciera falta). Para el lote 2 quedan tres detalles raros que la última revisión vio y que no bloquean: si sales de Movimientos y vuelves mientras la primera lectura sigue lenta, su error puede salir encima de la nueva; una página que espera la lectura más nueva de la Bandeja se queda en «Cargando…» si esa lectura se cuelga (se arregla volviendo a abrirla); y al terminar una acción de la Bandeja, si ya cambiaste de página, puede asomar «Cargando…» un momento. (17-dic: los tres detalles de la pantalla, hechos y revisados; publicados el 18-dic en la app v321.) (20-dic: en la base salieron 5 cortes por tiempo —el límite es de 8 s— al abrir Resumen y la Bandeja seguidas: la pantalla pide muchas cuentas pesadas a la vez y la base, que es la pequeña de Supabase —2 procesadores compartidos—, se queda sin fuerza unos segundos; la más pesada es el control del banco, unos 4 s aunque esté tranquila. Se está midiendo y arreglando en una copia con tus movimientos: aligerar esas cuentas sin cambiar ningún resultado y que la pantalla no las pida todas juntas. Lo decidiste el 20-dic: primero el arreglo; agrandar la base —el siguiente tamaño con más procesador es el Large, unos $100 más al mes— o un servidor propio, solo si después sigue lento.)
- **C-F43**, alta, mediano: los gastos que la cuadrilla dicta en Operaciones por obra sin la foto del recibo no casan con su cargo del banco o la tarjeta: la regla de los recibos decía que un gasto sin su papel no entra al libro, y el cargo se quedaba en la Bandeja sin obra (la «obra del día» falla cuando la cuadrilla estuvo en dos obras). Lo decidiste el 20-dic: «sí, cambia la regla». La regla nueva: cuando un cargo que espera tiene el mismo monto exacto, la misma tarjeta y fecha cercana que un solo gasto de Operaciones sin foto, la Bandeja lo registra con la obra (y la orden de cambio) de ese gasto y los deja unidos; cuando llegue la foto solo se pega a ese mismo gasto, sin contarlo dos veces. Si hay duda (dos gastos iguales, montos distintos, un presupuesto repartido), sigue preguntando y dice por qué. En marcha desde el 20-dic: diseño, pruebas y su arreglo para la base; luego pegar y publicar con tu sí.
- **C-F16**, baja, chico: varios textos de la Bandeja confunden: avisos que se contradicen, una pregunta que manda a la caja equivocada y mensajes técnicos.
- **C-F17**, baja, chico: una compra cuya descripción diga «Gusto» o «payroll» sale como cargo de nómina hasta que la clasificas a mano.
- **C-F18**, baja, mediano: si anulas la factura de un hito antes del 1 de enero, no hay forma de volver a facturarlo.
- **C-F19**, baja, chico: en el teléfono, una fila de la balanza del paquete del contador sale descolocada.
- **C-F21**, baja, chico: uno de los archivos del banco que se pegan está casi en su tamaño máximo (le quedan unos 900 bytes), y el próximo cambio ya no cabe sin partirlo de otra forma. **Hecho el 14-dic: el archivo del banco se pega en tres partes, con más de 200 KB de margen cada una.**
- **O-F1**, alta, chico: la tabla de horas estimadas de las obras quedó sin candado; cualquiera con una cuenta en la app, aunque esté dado de baja, las puede ver.
- **O-F2**, alta, mediano: el repositorio público trae nombres de obras y clientes, montos de estimados y tus precios, y cualquiera en internet los puede leer (decides tú cómo sacarlos).
- **O-F3**, alta, chico: la clave que manda los avisos al teléfono del equipo estuvo a la vista y no se ha cambiado; con ella alguien podría mandar avisos falsos.
- **O-F4**, media, chico: la función del código del teléfono se puede llamar sin haber entrado; hay que cerrarla con cuidado para no romper la entrada.
- **O-F5**, media, chico: revisar dos piezas de la base que se saltan el candado: una vista que no usa nada y la lista de qué horas pagó cada nómina.
- **O-F6**, media, chico: confirmar que el portal no le enseña al cliente una factura que anulaste.
- **O-F7**, baja, chico: el portal del cliente y el del contratista cargan una versión vieja del diseño.
- **O-F8**, baja, chico: si el servidor falla, el portal reintenta con la llave del cliente en la dirección, donde puede quedar guardada.
- **O-F9**, baja, chico: ajustes chicos de seguridad que pide Supabase: dos funciones sin su ruta fija y una extensión en el lugar público.
- **O-F10**, baja, mediano: a la base le faltan índices y algunas reglas se revisan de más; hoy no se nota, pero irá más lenta con más datos. (14-dic: lo de las reglas que se revisan de más está hecho y revisado; va en el lote del 14-dic, archivo 09. Faltan los índices.)

## b. Fases sin terminar

- **C-P1**, alta, mediano: cerrar octubre de verdad: Bandeja limpia, cada cuenta cuadrada con su estado de cuenta al 31-oct y los ingresos comparados con QuickBooks (en curso desde el 28-nov). (15-dic: con los archivos de la conciliación quedaron registrados 238 cargos de octubre a diciembre, cada uno con su obra o su cuenta, sin ningún asiento descuadrado; quedan 164 por contestar y las preguntas de la lista del 15-dic.)
- **C-P2**, alta, grande: cerrar noviembre igual que octubre: la Bandeja de noviembre limpia y cada cuenta cuadrada con su estado de cuenta al 30-nov, ya no contra QuickBooks (decidido el 3-dic). Empieza cuando octubre esté cerrado.
- **C-P3**, alta, chico: dejar lista la facturación desde la app para el 2 de enero (semana del 4 al 10-dic, decidido el 3-dic; en curso desde el 5-dic, en Opus). El 5-dic se probó de punta a punta en una copia: funciona. Para el 2 de enero faltan tus Ajustes, el correo remitente y un ensayo en vivo, y unos arreglos chicos nuestros. El 5-dic quedó hecho y revisado el primero de esos arreglos (el paquete A): la factura sale en inglés, la app avisa si algo está en español, el correo sale con tu remitente, se puede mandar sin enlace de pago y Ajustes se ve bien en el teléfono. El 9-dic quedó hecho y revisado el paquete B: al cobrar una factura en la Bandeja su hito pasa a «cobrado»; lo que entra por un pago en línea deja la factura cobrada, sube «Cobrado» una sola vez y queda apuntado en la Bandeja; y la app ya no ofrece sumar dos veces. También quedó escrita la guía del ensayo (`docs/conta/guia-ensayo-facturacion.md`) y el día a día desde el 2 de enero (`docs/conta/OPERACION.md`). Los dos paquetes quedaron pegados, la función de facturas nueva desplegada y la app publicada el 11-dic.
- **C-P4**, alta, chico: dejar lista la nómina para la primera corrida en Gusto, el 8 de enero.
- **C-P5**, alta, mediano: apagar QuickBooks a fin de año y probar de verdad que el respaldo de la base se puede recuperar.
- **C-P6**, media, mediano: en enero, cerrar diciembre en la app y sacar los 1099 de 2026 antes del 1 de febrero.
- **C-P7**, media, chico: poner el costo y lo facturado de las obras que ya iban antes del 30 de septiembre; sin eso, el cierre se detiene.
- **C-P8**, media, chico: terminar el costo por obra: faltan dos datos tuyos y validar una obra que conozcas.
- **C-P9**, media, chico: que la lista del cierre del mes revise también la Bandeja nueva y las cuentas en inglés (hecho y revisado el 9-dic: el cierre ya no deja cerrar con un cargo de la Bandeja nueva sin contestar, con una propuesta suya sin resolver o con un cargo registrado cuyo recibo sigue esperando; pegado el 11-dic con el lote del 9-dic).
- **C-P10**, media, mediano: dar de alta préstamos y líneas de crédito desde la app, sin la consola técnica.
- **C-P11**, media, mediano: poder cobrar desde la Bandeja una factura vieja de antes del cambio a la app.
- **C-P12**, media, mediano: que el paquete de cada cierre salga en inglés para el contador y te llegue por correo.
- **C-P13**, media, mediano: terminar el paquete de fin de año para el contador (balanza, mayor, activos y 1099).
- **C-P14**, media, grande: recordatorios de factura vencida, estado de cuenta mensual y aviso de pago recibido, como QuickBooks.
- **C-P15**, media, mediano: que el cliente pueda pagar con tarjeta, y con un botón «Pay now» dentro de su portal.
- **C-P16**, media, chico: que no se pueda pagar a un subcontratista sin W-9 o con el seguro vencido.
- **C-P17**, media, grande: facturar al contratista general por renglones (AIA), con la retención y los papeles, y amarrar cada orden de cambio a su factura.
- **C-P18**, media, grande: ver cuánto dinero vas a tener en las próximas semanas con lo que te deben y lo que debes.
- **C-P19**, media, grande: que cada obra terminada le proponga al estimador corregir precios y horas con lo que de verdad costó.
- **C-P20**, baja, grande: el contador de guardia: una IA que te explica por qué algo no cuadra y te avisa de lo raro, sin anotar sola.
- **C-P21**, baja, grande: preparar en la app los pagos a subs y proveedores, y mandarlos al banco en un solo lote.
- **C-P22**, baja, chico: un acceso de solo lectura para tu contador.
- **C-P23**, baja, mediano: detalles de los estados: ver un trimestre, el porcentaje de cada gasto y cargar la balanza de QuickBooks desde la app (el 9-dic quedaron hechos y revisados el trimestre y el «% de ingresos»; pegado y publicado el 11-dic. Cargar la balanza desde la app necesita una función con permiso de escribir: lo decides tú; mientras, se sigue haciendo en el SQL Editor una vez al mes).
- **C-P24**, baja, mediano: partir un Zelle que trae horas y reembolso, y corregir parte de una factura con una nota de crédito.
- **C-P25**, baja, chico: opciones que faltan en el banco: elegir qué facturas de un proveedor pagas y cambiar el tipo de una partida.
- **C-P26**, baja, chico: que los gastos fijos de cada mes se registren solos, y que la app lleve sola el impuesto de uso en vez de solo preguntarlo.
- **C-P27**, baja, chico: completar la guía de qué hacer si algo falla, y las decisiones pendientes de la portada (hecho y revisado el 9-dic: `docs/conta/OPERACION.md` trae el calendario de cada mes, los problemas típicos y qué hacer, y las decisiones de la portada).
- **O-P1**, media, mediano: guardar en el repositorio una copia del código del portal, el asistente y el correo, que hoy no tiene respaldo aquí.
- **O-P2**, media, grande: que la IA lea la cotización del proveedor renglón por renglón y te proponga antes de tocar el estimado.
- **O-P3**, baja, mediano: que un estimado congelado no recalcule sus renglones con los precios de hoy.
- **O-P4**, baja, mediano: ligar cada levantamiento a su obra.
- **O-P5**, baja, mediano: comparar un estimado grande de la app con uno hecho aparte, para calibrar la fórmula.
- **O-P6**, baja, chico: un margen propio para las cotizaciones del proveedor en un estimado concreto.
- **O-P7**, baja, grande: separar del todo las dos empresas dentro de la app (lo aplazaste tú).

## c. Diseño

- **C-D1**, media, mediano: letra y botones más grandes en Contabilidad, como en el resto de la app.
- **C-D2**, media, mediano: juntar las 15 pestañas de Contabilidad en 4 o 5 grupos con nombres sencillos.
- **C-D3**, media, mediano: revisar la Bandeja de uno en uno en el teléfono, con botones grandes y cuántos faltan.
- **C-D4**, media, mediano: menos texto en cada tarjeta, con lo demás detrás de «ver detalle».
- **C-D5**, media, mediano: el cierre del mes como un circuito que se enciende paso a paso.
- **C-D6**, media, grande: pasar la Bandeja vieja de «Más opciones» al lenguaje sencillo de la nueva, sin códigos de cuenta.
- **C-D7**, baja, chico: una marca siempre visible de que el libro está sano y revisado hoy (hecho y revisado el 9-dic en la portada: «LIBRO SANO», «EN ROJO» o «SIN REVISAR HOY»; publicado el 11-dic. Falta que se vea también en las demás páginas de Contabilidad).
- **C-D9**, baja, chico: poder decir con tus palabras qué es un grupo de cargos repetidos.
- **C-D10**, baja, mediano: que el anticipo de un cliente se vea en su obra.
- **C-D11**, media, chico: conciliar una tarjeta que corta a mitad de mes: que la pantalla ayude con «saldo del corte más lo que pasó después» (9-dic; semana del 11 al 17-dic). **Hecho y revisado el 14-dic; en producción desde el 16-dic (archivo 03 del lote del 14-dic).**
- **O-D1**, media, mediano: un botón «Aa» para agrandar la letra y subir el contraste, para leer al sol en la obra.
- **O-D2**, media, mediano: que el estimador te avise si el impuesto puesto no es el del condado de la obra.
- **O-D3**, baja, grande: modo oscuro en toda la app.
- **O-D4**, baja, mediano: iconos dibujados en vez de emojis en los botones.
- **O-D5**, baja, chico: que el portal del cliente se abra en su idioma.
- **O-D6**, baja, chico: si el cliente abre un enlace roto, un botón para llamarte o escribirte.
- **O-D7**, baja, chico: «Olvidé mi contraseña», para que el equipo no tenga que pedírtela.

## d. Herramientas nuevas

- **O-N1**, media, mediano: calculadoras eléctricas en el teléfono: carga del servicio, caída de tensión y llenado de tubería.
- **O-N2**, media, mediano: que la cuadrilla marque entrada y salida en la obra con la ubicación.
- **O-N3**, media, chico: recordarle solo al cliente la propuesta que no ha firmado.
- **O-N4**, media, mediano: fotos de obra con flechas, notas y antes y después.
- **O-N5**, media, mediano: financiamiento para que el cliente pague un panel o un generador a plazos.
- **O-N6**, media, grande: planes de mantenimiento anual que se cobran solos y agendan la visita.
- **O-N7**, baja, mediano: mensajes de texto al cliente: vamos en camino, la cita de mañana, la inspección.
- **O-N8**, baja, mediano: un formulario en tu página web para pedir servicio, que llegue directo a la app.
- **O-N9**, baja, mediano: hoja de trabajo extra que el cliente o el GC firma en tu teléfono ese mismo día.
- **C-N1**, media, mediano: cobrar el depósito en línea en el momento en que el cliente firma.
- **C-N2**, media, mediano: sacar sola la renuncia de gravamen (lien waiver) cada vez que pagas a un sub.
- **C-N3**, media, grande: ver por obra lo ya comprometido en órdenes de compra y subcontratos, contra lo presupuestado.
- **C-N4**, baja, mediano: reenviar a un correo los recibos de proveedores y que entren solos.
- **C-N5**, baja, chico: llevar las millas de la camioneta para los impuestos.
- **C-N6**, baja, chico: cobrar en la obra con un código QR en tu pantalla.
- **C-N7**, baja, mediano: guardar solos los cierres y reportes en tu Google Drive.
- **C-N8**, baja, mediano: mandar a la IA los cargos del mes de una vez, que sale más barato.

## Lo tuyo, sin gastar uso

La lista completa, con los datos del negocio y las 63 preguntas numeradas, va aparte, en la lista del 15-dic (no va aquí porque el repositorio es público). En corto:

- **En la Bandeja, ya:** cuatro tarjetas que dejó la conciliación (una compra chica de material y tres pagos de la cuadrilla con horas después del cierre de una obra). Otras dos de la cuadrilla esperan tus respuestas 10 y 12: no las toques.
- **Contestar las preguntas** de la lista del 15-dic: 54 de la conciliación (de dónde es cada cargo, qué semana paga cada Zelle, qué es tuyo) y 9 de la app y los papeles (una factura repetida en QuickBooks, las facturas que no trae la conexión, desde qué mes exige el cierre el WIP, la línea de crédito, las obras sin contrato y por tiempo y material, las cláusulas de los contratos y el plan de Supabase).
- **Subir la foto de 17 recibos** de la conciliación (sus cargos casan solos al subirlos).
- **El lote del 14-dic:** pegado (16-dic por la noche), la app v319 publicada y «Casar otra vez» tocado (17-dic). Pruebas: P2, P3, P4 y P6 pegadas y leídas en la base (lo que salió en rojo era una propuesta vieja de la IA, ya cerrada, y la conciliación de octubre que sigue pendiente). Falta: la P1, que no entra entera en el SQL Editor: va en dos partes (17-dic), una detrás de otra, nunca dos a la vez.
- **Facturas → Ajustes (17-dic):** te preparé el archivo 11 con los datos de la empresa, el «How to pay» (propuesta: cheques) y la garantía en los términos; el plazo se queda en «Due on receipt» (lo decidiste el 17-dic) y la retención sigue apagada salvo obra por obra. Falta: pegarlo, mirar Ajustes en la app, «Comprobar» y la foto; y saber qué dominio de correo usa el cartero (para que las facturas salgan de info@mxpes.com).
- **Facturación desde la app (C-P3)**, en este orden: los datos de Facturas → Ajustes en inglés (siguen vacíos; se pedían para el 17-dic a más tardar) con el correo puesto antes de emitir nada; «Comprobar» y mandarme la foto; preguntarle a Operaciones el dominio del correo; el ensayo de una hora con una obra de prueba (del 15 al 17-dic); en Stripe, el pago por cuenta de banco y «Probar la llave»; del 18 al 22-dic, sí o no al cambio del 1-ene; todo diciembre, seguir facturando en QuickBooks con la retención en blanco.
- **«Que entre solo» en Pilot, Wawa y Publix:** lo decidiste el 20-dic (Pilot y Wawa, combustible; Publix, comida de la casa, personal). Falta marcarlo: Contabilidad → Bandeja → «Lo que recuerdo», la casilla «entra solo» en los tres, y luego «registrarlos» en los 3 cargos que ya esperan (13, 15 y 18-dic). Cada cargo de más de $500 sigue esperando, por el tope de la Bandeja.
- **Affirm (20-dic):** los 16 cargos de Affirm que esperan en la Bandeja ya están casados con tus capturas (9 de trabajo: Amazon Business, Home Depot y VOLT Lighting; 7 personales). Para registrarlos falta: para qué obra fueron las lámparas de VOLT y lo de Home Depot (o si es material guardado), qué compraste en Amazon Business, y si quieres que la Bandeja reconozca los próximos pagos de Affirm por el monto.
- **CES (20-dic):** te preparo el archivo 19 con los cargos de CES que casan exacto con un gasto de Operaciones (con su obra) y el del pedido de Lutron repartido entre sus dos obras según la factura. Falta: pegarlo. Siete cargos de CES no tienen ni factura ni gasto en Operaciones y siguen esperando (de qué obra son: tú, José o la cuenta de CES en línea). Y dos cargos de CES de noviembre que salieron registrados en la obra equivocada: lo aprobaste el 20-dic («sí, corrige los dos cargos de CES»); te preparo el archivo 22, que los deshace con su reverso y los registra otra vez repartidos entre las dos obras de ese pedido de Lutron (nada se borra). Falta: pegarlo.
- **En QuickBooks:** marcar cobrada la factura cuyo depósito llegó el 8-dic (está en la lista).
- **Cerrar octubre (C-P1):** contestar lo que queda de octubre en la Bandeja, conciliar cada cuenta al 31-oct con su estado de cuenta y cerrar primero la apertura y después octubre.
- **Nómina (C-P4):** en Gusto, el Payroll journal en CSV, la plantilla de importación y dar de alta a los ayudantes (se pedía para el 11-dic); y poner nombre y apellido de los dos ayudantes en Costo por obra → Personas.
- **El contador:** si el formulario es el 1120 o el 1120-S; cómo quiere el avance de obra y si «costo a costo» al 31 de diciembre; dónde van las horas de diciembre que se pagan en enero; el 1099 de 2026 con QuickBooks más la app; y si el cierre de 2026 se hace igual.
- **Costo por obra (C-P8):** el porcentaje de carga de la mano de obra, a qué cuenta van las horas sin obra y una obra terminada que conozcas bien.
- **Seguridad:** encender en Supabase el freno a contraseñas filtradas; quitar del entorno de Claude el secreto viejo de api.supabase.com; decidir qué hacer con el repositorio público.

## Hecho

- 15-dic-2026 (C-P1): pegaste los archivos de la conciliación de octubre a diciembre: 238 cargos registrados, cada uno con su obra o su cuenta y su porqué, sin ningún asiento descuadrado; los números son los mismos que en la copia de prueba. La Bandeja aprendió 13 reglas que solo proponen. Quedan 164 movimientos por contestar (eran 401).
- 18-dic-2026 (el lote del 18-dic): pegaste los archivos 12 a 15 sin un rojo; en la base, las marcas del banco (2026121801) y de la Bandeja (2026121803). Pruebas en la base: las del banco (en dos partes), 204 bien y 4 omitidas porque la apertura ya está registrada, ninguna mal; las de la Bandeja (en dos partes), 117 de 118 bien. La que falló (la 118, «desmarcar una factura cobrada por error») es de la prueba, no de la app: armaba dos facturas vivas en un mismo hito y la base no lo deja (un hito, una sola factura viva); no quedó nada de ella en la base. Arreglada la prueba el mismo día (las copias de práctica ya tienen esa regla de la base) y, el 19-dic, pegada la parte 2 nueva: las pruebas de la Bandeja, 119 de 119 en la base (con la nueva del archivo 16). Publicada la app v321 (casco v228) encima de la v320 de Operaciones, en orden con las otras apps (por Duet): solo Contabilidad y los dos números de versión; antes de subir, todas las pruebas de la app sobre lo publicado más lo nuestro (la de la pantalla entera sin un error; de las otras, solo la falla de siempre del estimador, que sale igual sin lo nuestro). Ojo, del archivo 13: unas reglas que recuerdas («que entre solo») quedaron guardadas con el nombre viejo del comercio. El 19-dic pegaste el archivo 16, que las pasa al nombre nuevo: 4 pasaron (la del Rotary sigue entrando sola; DoorDash, Nextdoor Ads y Walgreens nunca entraban solas), nada se registró y los cuadres en verde. Las de Pilot, Wawa y Publix no se pasaron porque ya había una regla con el nombre nuevo que dice lo mismo pero no entra sola; queda en tus manos marcar «que entre solo» en esas tres, en «Lo que recuerdo» (ver «Lo tuyo»). Ningún asiento descuadrado (858).

- 17-dic-2026 (C-F32, C-F33 alta, C-F34, C-F38, C-F40 y C-F41 lote 2, en Fable): hechos, revisados uno por uno y juntos, y probados en una copia como producción y en otra con tus movimientos: los cargos de la propia tarjeta ya no esperan recibo, un comercio sale en un solo grupo, «este pagador es este cliente» propone al momento sus demás depósitos, el botón «Desmarcar el cobro» (en Contabilidad → Facturas y en la Bandeja; no toca el banco ni el libro), un cargo frenado ya no frena a los demás que entran solos y tres detalles de la pantalla cuando la base va lenta. Archivos 12 a 15 con sus PASOS. (18-dic: pegados y publicados; ver la entrada del 18-dic.)
- 17-dic-2026 (diciembre en los dos sistemas, del 1 al 17): comparado QuickBooks con la app, solo leyendo. Los ingresos de QuickBooks cuadran con su informe; la diferencia con la app son exactamente tres facturas hechas en QuickBooks que la app no tiene (una ya cobrada en el banco, espera la pregunta de esas facturas; dos de hoy, de una obra que la app sí tiene). Los cobros de QuickBooks Payments del mes están casados con su factura, y sus comisiones cuadran al centavo con QuickBooks (la del 1-dic es de un cobro de noviembre). En QuickBooks quedan por marcar dos cobros que ya llegaron al banco. Los gastos de diciembre solo están en la app.
- 16 y 17-dic-2026 (el lote del 14-dic y C-F41 lote 1): pegados los archivos 01 a 10 sin un rojo (el 07 dos veces, sin efecto; el 08 después). Comprobado en la base: las marcas del banco (2026121406) y de la Bandeja (2026121404), la tabla de quién paga por un cliente, el corte de la tarjeta, el pago en línea, ninguna regla de permiso que pregunte fila por fila, el control del jornal nuevo y ningún asiento descuadrado. Publicada la app v319 (casco v226) encima de la v318 de Operaciones, sin tocar la página del cliente. La revisión de repetidos entre el archivo del banco y la conexión automática (también a 4–7 días): nada cuenta dos veces en dinero.
- 14 y 15-dic-2026 (C-F21, C-F29, C-F30, C-F31, C-F33, C-F35, C-F36, C-F39, C-D11, C-F41 lote 1 y O-F10 en parte): el lote del 14-dic quedó hecho, junto y revisado tres veces en una copia como producción (la última, del 15-dic, sin nada que bloquee): archivos 01 a 10, pruebas P1 a P6 y la app v319 lista para publicarse encima de la que está. Falta pegarlo y publicarlo.
- 14-dic-2026 (C-P1): se pegó por error el archivo que deshace la conciliación; deshizo todo con su reverso, sin tocar las facturas ni las reglas, y al volver a pegar el archivo de registrar quedó como antes. Desde entonces los archivos para deshacer no van en las entregas.
- 14-dic-2026 (C-P1): 10 reglas nuevas en la Bandeja; 7 entran solas hasta $500 y 3 proponen.
- 11-dic-2026 (C-P3, C-F3, C-F22, C-D7, C-D8 y C-P23): con tu sí, publiqué la app y desplegué la función de facturas nueva. Ya se ve lo nuevo: la portada más rápida, la marca de libro sano, cuántas semanas cubre el dinero, el trimestre en los estados y la factura en inglés con tu remitente. La función que quedó en Supabase es, letra por letra, la que se probó, y contesta bien. De las pruebas: la del cierre (c9) salió en verde; 4 de sus filas esperan a que concilies octubre. La de la facturación (c11) tarda más de lo que el SQL Editor espera y se cortó sin guardar nada (C-F39); en su lugar revisé en la base sus 16 controles y están bien. Solo avisan que faltan los datos de la empresa y el «How to pay» en los Ajustes. La de la portada (c16) salió con 67 en verde y ninguna en rojo; 2 se saltaron porque todavía no hay pagos de Stripe. La de la Bandeja (c17) salió con 92 en verde y 1 en rojo, la 54, por el reloj de la rutina con la base lenta (C-F39): es de la prueba, no de la app, y hoy no tienes reglas «que entre solo». Las pruebas no dejaron nada en el libro.
- 11-dic-2026 (C-F25, C-F26, C-F3, C-P3 paquetes A y B, C-F28, C-F27, C-P9, C-F7, C-F8, C-P23, C-D8 y C-F22): pegaste el lote del 9-dic, los archivos 8 a 18, sin ningún error. Al pegar la retención en cero entró al libro una factura que esperaba. La app no tenía ninguna factura cobrada por poner al día. Lo que se ve en pantalla llegó al publicar la app (la entrada de arriba).
- 9-dic-2026 (C-F20): las pruebas de la contabilidad ya no salen en rojo ciertos días del mes. Usaban «hoy» y ahora usan una fecha fija. Solo cambiaron las pruebas; no hay nada que pegar para la app.
- 3-dic-2026 (C-P1, en curso): pegaste la retención en 0 (5 facturas a contratistas entraron al libro) y el ajuste de la factura que se anuló en noviembre. Los ingresos de octubre ya dan lo mismo que QuickBooks; noviembre sube lo mismo que bajó octubre y el año no cambia.
- 3-dic-2026 (C-F23): pegaste el arreglo del saldo. En Conciliar, un saldo con un espacio dentro («25 000.00») o con coma de decimales («6,50») ya no se lee mal: la app te dice cómo escribirlo. «25,000.00» y «-1,029.33» se siguen leyendo igual.
- 28-nov-2026 (C-F24): la prueba 54 de la Bandeja ya no sale en rojo cuando tu calendario tiene visitas a una sola obra. Ahora pone su cargo de prueba en un día de 2099 sin visitas ni horas. La 19 tenía el mismo fallo y también se arregló. Solo cambió la prueba: la app ya hacía bien en proponer esa obra. La próxima vez que pegues las pruebas de la Bandeja tienen que salir 86 de 86.
- 28-nov-2026 (C-F1): pegaste lo de la línea de crédito y quedó bien. La app ya no confunde las cuotas semanales del préstamo a plazo con los pagos y retiros de la línea de crédito: cada tarjeta dice cuál es, y el pago de la línea te pide sus intereses. Falta que contestes esas tarjetas (está en «Lo tuyo»).
- 27-nov-2026 (C-F2): si escribes un monto con un espacio en medio, como «6 50» en vez de «6.50», la app ya no lo toma por 650. No registra nada y te avisa: «Eso no es un monto: escríbelo con números, como 61.37». Un espacio delante o detrás, o entre el «$» y el número, no molesta. Publicado en la app (v311), y en tu base desde el 28-nov.
- 26-nov-2026: comprobado que el arreglo de permisos de la pestaña «Costos» ya estaba pegado; el cierre del mes ya no se frena por eso.
- 22-nov-2026: la línea de crédito aparte del préstamo a plazo, publicada en la app (v309). La pregunta con dos botones iguales ya dice qué hace cada uno, y las pruebas de la Bandeja ya no dependen de los préstamos que tengas. Pegado el 28-nov (C-F1).
- 21/22-nov-2026: la Bandeja nueva, con una recomendación por tarjeta y «Dímelo con tus palabras», y las cuentas y reportes en inglés para el contador, pegadas y en uso.
- 17-nov-2026: cuando falta el código del teléfono, la app ya lo dice claro en vez de dar un error confuso.
- 15-nov-2026: los pagos por Zelle a la cuadrilla entran solos al libro, repartidos por sus horas.

---

## Detalle para quien lo haga

Notas técnicas de cada punto y de dónde sale. Nada de datos reales aquí: el repositorio es público.

### Fallas

- **C-F3**: el freno a «Según la IA · ✓ Así es» en la cuota de un prestamista vive solo en la pantalla y depende de `sabe`. Si falla `fn_bandeja_leer`, vuelve a aparecer y registra por c8 sin el freno de c17. El candado de verdad va en la función contador o en c8. Fuente: `docs/conta/fases/f19-bandeja.md` (revisión de la quinta vuelta).
- **C-F4**: la regla 7 de las instrucciones de «Dímelo» en `supabase/functions/contador`: con `prestamista.linea` debe contestar «prestamo». Pide volver a desplegar la función y comprobar `prompt_version`.
- **C-F5**: c8 no conoce c15. Habría que excluir de la ráfaga de la IA los débitos de nómina, o mandarlos a Nómina. Fuente: `f11-nomina.md` (lo abierto de la 11b).
- **C-F6**: la IA vieja (c8) sigue proponiendo en cargos que c17 ya conoce. El gasto de una llamada cortada por tiempo no entra en `asistente_uso`, y los precios por token están escritos en dos sitios. Fuente: `f19-bandeja.md`, «Lo que queda pendiente».
- **C-F7**: c3 no ve como pagadas las horas de un Zelle clasificado fuera del reparto de c10, y el control «devengo» pide `fn_horas_devengar`. En el mismo bloque, el aviso 80 de c15 contradice a c3. Fuente: `f11-nomina.md` (11c).
- **C-F8**: el reconocimiento por nombre como palabra entera. Habría que exigir nombre y apellido, o el patrón en Costo por obra → Personas, antes de que entre solo. Fuente: `f09-costo-por-obra.md`.
- **C-F9**: hay `reduce` sobre montos en js/conta.js (Costo por obra, «Registrado solo», pagos a la cuadrilla). Esos totales deben salir de vistas de Postgres. Fuente: `CONTA-PLAN.md` §1 y `f11-nomina.md`.
- **C-F10**: c10 y c12 dan por pagadas las horas al postear la nómina; c15 sí corta a fin de mes. Se decide con el CPA antes del cierre de diciembre. Fuente: `f09` y `f11`.
- **C-F11**: la cuenta 2020 necesita un campo en la app y otra versión del puente de gastos de c3. Fuente: `f10-facturacion-wip.md`.
- **C-F12**: falta diseñar cómo se deshace el «Cobrado» de Proyectos cuando el cheque devuelto entra por la Bandeja. Fuente: `f19-bandeja.md` (quinta vuelta).
- **C-F13**: hay que distinguir por descriptor la cuota de los otros cargos del mismo prestamista; hoy pierden «Según yo» y «clasificar». Fuente: `f19-bandeja.md`.
- **C-F14**: deshacer «anotado por otro monto: corrígelo» deja la corrección. Fuente: `f19-bandeja.md`.
- **C-F15**: pregunta abierta a Edgar en `PEGAR-23NOV.md`. Si el dinero del préstamo a plazo llegó con el mismo texto que los desembolsos de la línea, hay que permitir elegir el préstamo en la lista con un porqué.
- **C-F16**: viene de la revisión 6b y de vueltas anteriores:
  - en la tarjeta de «otra forma», las frases fijas de `bnTextoBanco` y `bnSinIAHTML` contradicen el aviso, y `tiene` cuenta préstamos cancelados;
  - los desembolsos de una línea salen en «Decide por grupo» con la frase de facturas;
  - la pregunta de «Con lo que dice su estado de cuenta» empieza por «Dime cuánto…»;
  - una propuesta vieja de la IA se queda colgada;
  - el pago de tarjeta ofrece la cuenta de Stripe;
  - sale un mensaje técnico tras un cobro parcial;
  - el conteo de «rechazadas» sale inflado;
  - (revisión de C-F2, 27-nov) la casilla de «Casar con la nómina → decir a mano qué paga» (js/conta.js, tarjeta de un cargo de Gusto) quita «$», comas y espacios sin mirar: «6 50» y «6,50» salen como «650». No entra mal, porque c15 exige que las partes sumen el cargo al centavo, pero Edgar ve el error de la suma. Lleva signo, así que no es `montoEscrito` tal cual;
  - (revisión de C-F2) `abrirOpcion` frena el blanco y la coma, pero no exige cifras como `bnLeerCaja`: «6_50», «1e2» o «0x10» llegan a `fn_puente_monto` de c6, que los lee como número. c6 exige que capital más interés sumen la cuota al centavo. Pedirle a lo limpio `^\d+(\.\d{1,2})?$` antes de mandar;
  - (revisión de C-F2) lo que no es un número no tiene una sola frase: la tarjeta dice «Falta un monto (como 123.45)…» y la base, en el pago de la línea, «Los intereses de este pago son un monto entre 0 y …». Llamando a la base sin la pantalla, «61.375» entra como 61.38: `fn_bandeja_validar` debería rechazar más de dos decimales.
- **C-F17**: `fn_banco_dice_nomina` mira la palabra entera, salvo en los Zelle. Una salida es dejar fuera las cuentas de tarjeta, lo que cambia c6 y c15 a la vez. Fuente: `f11-nomina.md`.
- **C-F18**: el candado de `qb` no mira las anuladas. Hay que adelantar el corte o que Operaciones cambie `qb`. Fuente: `f10-facturacion-wip.md`. (5-dic: en producción el índice ya es `ux_facturas_hito_viva`, que no cuenta las anuladas, y la copia de `qb` v4.2 dice que su candado tampoco: puede que ya esté resuelto por Operaciones; falta comprobar `qb` desplegada.)
- **C-F19**: la balanza del paquete del contador a 390 px. Fuente: revisión de c18.
- **C-F20**: en c10-pruebas fallan las pruebas 31, 49 y 53, que dependen del día del mes. Y desde el 1-dic la 131 de c6-pruebas (obtiene «sin_mes=f», espera «sin_mes=t»: su tarjeta de prueba ····9996 no cubre el mes anterior al de hoy), con el c6 de antes y con el de C-F25; por eso `c6-nomina.sh` y `c6-partes.sh` salen en rojo solo por ella. Fuente: revisión de C-F25, 3-dic. Fuente: `pruebas/conta/README.md`. También `pruebas/conta/c6-en-uso.sh` (≈ línea 163): «c3-pruebas: las del devengo salen omitida» falla según el día, porque a final de mes el último día del mes siguiente ya cabe en el tope de fecha de c2. Fuente: revisión de C-F23, 28-nov.
- **C-F21**: desde C-F25 (3-dic) a `c6-banco-parte1.sql` le quedan 907 bytes hasta el tope de `pruebas/conta/partir-c6.py` (649,093 bytes; tras C-F23 eran 1,071). Ya no cabe otro cambio en las secciones 0 a 4, y no hay otro corte posible. Propuesta: que `partir-c6.py` corte dentro de la sección 4 (unos 360 KB), en cualquier frontera de sentencia, o partir el archivo en tres. Fuente: `f11-nomina.md` y C-F23.
- **C-F22**: la portada de Contabilidad cumple su tiempo con poco margen. Fuente: `tablero-c16.md`.
- **C-F26**: en c3 (`fn_puente_plan` de facturas), una factura con `a_contratista` y `retencion` nula espera en `puentes_bandeja` (codigo 'retencion') hasta un `update facturas set retencion = …`. Edgar no tiene retención (28-nov: su último hito, 10-20 %, se cobra con la inspección final). El 3-dic esperaban 5. Hecho el 3-dic en el plan del puente (c3, marca 2026120301; arreglo `docs/conta/arreglos/2026-12-03-retencion-cero.sql`): con la retención nula espera solo si su obra la tiene pactada en un estimado; si no, entra con 0 y el asiento lo dice. Queda por decidir aparte: c3 no mira `emision_obras` (la retención fijada por obra en Facturar, c11), así que una obra con retención solo en Facturar no hace esperar a la factura de fuera; hoy ninguna obra la tiene. Fuente: C-P1, 3-dic.
- **C-F26, pendiente de pruebas**: desde C-F26, `pruebas/conta/bandeja-e2e.mjs` sobre una base hecha con el c3 del árbol tiene facturas con saldo y la B17-02 corta la corrida (revisión de C-F3, 5-dic). Arreglar su semilla.
- **C-F25**: `fn_prestamo_guardar` (c6) lee `tasa_anual` con su propia lectura: quita todos los blancos («6 9» → 69, «1 5» → 15) y acepta «6,99». Hay que quitar solo los blancos de los extremos y los de junto al «%», y seguir admitiendo la coma. De paso: cuando el texto ni siquiera es un número, los mensajes de `fn_banco_saldo_texto` («(1,029.33)», «1,029.33 CR», «USD 25.00») hablan de la coma o del espacio, cuando deberían decir «no es un monto». Ojo con C-F21: depende de ese punto. Fuente: revisión de C-F23, 28-nov.
- **C-F27**: `fn_estados_monto` (c4, ≈ línea 6166) quita todos los espacios de dentro del número: «6 50» → 650.00, «25 000.00» → 25000.00, «(1 234.56)» → -1234.56. La usan `fn_diferencia_anotar` (el `p_monto` que se escribe en el SQL Editor) y la carga de la balanza de QuickBooks (debe, haber, saldo y retención). Arreglo: el criterio de `fn_banco_saldo_texto` de c6 (los blancos raros pasan a espacio; se quitan los de los extremos y los pegados al «$» o al paréntesis; si queda un blanco dentro y sin él es un número, MX005 «…escríbelo sin espacios»), con su prueba en c4-pruebas y la marca de c4. Fuente: revisión de C-F25, 3-dic.
- **C-F3**: hecho el 5-dic (Fable, revisado por otro en Fable). El candado va en la puerta de c8: `fn_contador_clasificar` pregunta a `fn_bandeja_freno_c8` de c17 (por su nombre, si existe) y lanza MX008. c17 marca 2026120501, cuadre 45. Arreglo `docs/conta/arreglos/2026-12-05-freno-prestamista.sql` (7 filas «ok:»). js/conta.js: con la Bandeja caída no ofrece el botón de antes en lo que puede ser de un prestamista (falta publicar la app con versión nueva). Pruebas: c8 39/39, c17 87/87, bandeja-e2e 44/44, contador-e2e 143/143, `SOLO=f19 pantalla.js` 246 ✓.
- **C-F28**: de la revisión de C-F3 (5-dic). (1) `fn_banco_clasificar` (c6) directo, lo que llama «Otra cosa… → Un gasto o un costo» y los botones del banco de la tarjeta de antes, no pasa por c8: la cuota de un prestamista entra entera como gasto, sin porqué (la pantalla solo lo esconde si la Bandeja cargó o contestó la pregunta ligera). Arreglo: el mismo candado en `fn_banco_clasificar`, con un pase cuando llama c17 (`fn_bandeja_puerta`, que ya levantó el freno con su porqué); toca la marca y las huellas de c6. (2) `fn_bandeja_freno_c8` no frena si alguna línea va a cualquier pasivo (`k.tipo = 'pasivo'`), aunque sea de 0.01 y no sea la cuenta del préstamo: estrecharlo a la cuenta del prestamista y una cuenta de intereses, o pedir una parte mínima a deuda. (3) `fn_jornal_pago` (c10) directo tampoco pasa por el freno (la pantalla solo lo ofrece en cheques).
- **O-F1**: `public.horas_estimadas_fase` tiene la política «leer horas_estimadas_fase» (`es_activo()`), pero RLS está apagado. `authenticated` tiene SELECT. Arreglo: `alter table … enable row level security`. Fuente: asesor de Supabase, 22 y 26-nov.
- **O-F2**: el README dice que no hay datos de clientes, pero `docs/ESTIMADOR-ESTADO-2026-09.md`, `docs/MARINERS-PLAN.md`, `docs/sql/` (carga de un estimado real) y `docs/precios/*.csv` traen nombres, montos y precios. `docs/sql/` es de la sesión de Operaciones.
- **O-F3**: E37 movió el secreto del cartero a Vault, pero su cambio por uno nuevo (E37b, desplegar `notificar`, E37c y la rutina de las 6 AM) no se hizo: al 26-nov solo existe `mxp_secreto_cartero`. `notificar` no verifica sesión. Fuente: `docs/sql/e37*.sql`.
- **O-F4**: `fn_mfa_exigir()` es la función que se corre antes de cada petición de PostgREST (pre-request), y anon puede ejecutarla. Si se le quita el permiso a anon, pueden caer las llamadas sin sesión: hay que probarlo antes en el banco. Fuente: asesor de Supabase y `docs/SECURITY-POLICY.md`.
- **O-F5**: de las 7 vistas SECURITY DEFINER, las 5 `*_equipo` lo son a propósito (E37) y `v_costos_revision` ya filtra por `es_dueno()`. Quedan dos por revisar:
  - `v_ia_medida`, que no la usa nada del repo;
  - `fn_nomina_horas_con_pago()`, que es SECURITY DEFINER, sin freno de dueño y la puede llamar cualquier usuario con sesión: devuelve qué horas pagó cada corrida y su día de pago, sin montos.

  De las 59 funciones SECURITY DEFINER que puede llamar un usuario con sesión, 57 sí frenan con `es_dueno` o con `fn_*_exigir_dueno` (comprobado el 26-nov). Las dos que no son `fn_nomina_horas_con_pago` y `fn_mfa_exigir`, que es la de O-F4.
- **O-F6**: hay que confirmar que la función `portal` filtra las facturas anuladas antes de la primera anulación real. Fuente: `f10-facturacion-wip.md`.
- **O-F7**: `cliente.html` pide `css/styles.css?v=238` y `gc.html` pide `?v=242`. Hay que subirlos con la app y añadirlo a la regla 3 de `docs/PUBLICAR.md`.
- **O-F8**: ante un 4xx, el portal repite por GET con `?t=` o `?g=&p=` (`cliente.html:294-310`, `gc.html:322-327`). Si `portal` ya acepta POST siempre, hay que quitar ese reintento.
- **O-F9**: falta el `search_path` en `fn_plaid_vault_nombre` y `fn_puente_recibo_doc`. `pg_net` está en `public`: se acepta el aviso.
- **O-F10**: según el asesor de rendimiento, hay 138 llaves foráneas sin índice, 42 políticas que reevalúan `auth.*` por fila, 14 tablas con políticas permisivas duplicadas y 13 índices sin uso.

### Fases sin terminar

- **C-P1**: la página de cierre (c9) ya está pegada. 28-nov (solo lectura): el arranque al 30-sep cuadra con QuickBooks al centavo. QuickBooks no tiene los gastos de octubre y ya no se lleva (decisión de Edgar, 28-nov), así que octubre se compara con QuickBooks solo en ingresos; los gastos y los saldos, contra los estados de cuenta. Las diferencias de ingresos son tres facturas: dos a contratistas que esperaban su retención en `puentes_bandeja` (Edgar: 0; su último hito no es retención; se arreglan con un update de `retencion`) y una anulada con nota de crédito en noviembre que en octubre seguía de ingreso (ajuste en dos asientos, 31-oct y el día de la nota, aprobado; el SQL de pegar es privado, fuera del repo; probado y aprobado por su revisor el 28-nov; pegado el 3-dic con la retención en 0: los ingresos de octubre ya dan lo mismo que QuickBooks). Los tres estados de cuenta de octubre (banco y dos tarjetas) cuadran movimiento a movimiento con la app; las tarjetas cortan a mitad de mes, así que su saldo al 31-oct se sacó con el estado de cuenta y los movimientos de esos días. Faltan: los movimientos de octubre en la Bandeja, 5 recibos de octubre en el puente (4 sin foto, 1 sin forma de pago), las conciliaciones al 31-oct y cerrar en c9 primero la apertura y después octubre. Fuente: `f08-cierre.md`.
- **C-P2**: f12b es el cuadre contra la balanza de QuickBooks al 30-nov, con la cédula de corte (c13); f13-14 es el paralelo de diciembre. El 28-nov Edgar dijo que QuickBooks ya no se pone al día: sin QuickBooks al día no hay balanza al 30-nov ni paralelo; hay que replantear el punto. 3-dic: Edgar decide cerrar noviembre como octubre, contra los estados de cuenta (sin la balanza de QuickBooks ni el paralelo); empieza con octubre cerrado. Fuente: `CONTA-PLAN.md` §6 y §9.
- **C-P3**: desplegar la función `facturas`, llenar los ajustes y probar con una obra de prueba. Fuente: `f10-facturacion-wip.md` («Tú»). Auditoría del 5-dic (4 auditores en Opus, banco local): c11 57/57, c12 48/48, facturas-e2e 44/44, pantalla c11 89 ✓. Paquete A hecho y revisado el 5-dic (Opus, con revisión independiente en cada vuelta): c11 66/66, c12 48/48, p1 46/46, facturas-e2e 57/57 (F36 y F37 en Deno), pantalla entera 1504 ✓ (SOLO=c11, 108 ✓); en producción va el arreglo `docs/conta/arreglos/2026-12-05-facturas-a.sql` (10 filas «ok:», idempotente, acepta sus versiones de 8405c15 y 5f32aee; con otra c11, MX000), la función `facturas` v2 (VERSION «facturas 2026-12-05.2») y `js/conta.js` y `css/conta.css`. En producción ya están c11, c12 y c9, la función `facturas` v1 (igual al repo) y el bucket; las reglas de ingreso confirmadas; 2026-12 y 2027-01 abiertos. Bloquea el 2-ene: (1) `emision_config` vacía (empresa y como_pagar: MX008); (2) el remitente de `facturas` (`FACTURAS_REMITENTE` o el correo de la empresa, de un dominio verificado en Resend; una factura emitida sin correo no se manda nunca); (3) comprobar en vivo Stripe (Payment Links, ACH) y Resend con un ensayo. Nuestro, paquete A (hecho y revisado el 5-dic; falta pegar el arreglo, desplegar v2 y publicar la app, con el sí de Edgar): «Mandar sin enlace» que se queda en bucle (conta.js), el remitente y «salud» en la función (v2), el título del hito en español en el PDF y el detector de español, «Por confirmar»/«Por definir» que llegan a la factura, la pantalla a 390 px y el enlace que queda vivo si falla la restricción a ACH. Paquete B (para el 23-dic, Opus, después de C-F3 porque toca c17): «cobrado» y «pagada» en la ficha después del corte (hoy los pone `qb`). Enero: el PDF y el correo de la anulación, anular una factura de QuickBooks después del corte (Fable) y la hoja del 1099 (Fable). Plan entero en el scratchpad de la sesión (cp3/plan.md).
- **C-P4**: fijar las columnas de c15 con el CSV real de Gusto y hacer escenas en pantalla.js. Fuente: `f11-nomina.md`.
- **C-P5**: f15 consiste en:
  - apagar `qb` y sus rutinas de pg_cron;
  - retirar la casilla «pagada»;
  - restaurar con pg_restore en un proyecto vacío;
  - poner al día `OPERACION.md`.

  Fuente: `CONTA-PLAN.md` §5.6 y §6.
- **C-P6**: el 1099 de 2026 sale de QuickBooks, que queda solo para consulta hasta abril. Fuente: `CONTA-PLAN.md`.
- **C-P7**: c12 exige desde `wip_config.exigir_desde`. Una apertura con saldo en 1200/2400 la decide el CPA. Fuente: `f10-facturacion-wip.md`.
- **C-P8**: faltan `burden_estandar_pct` y la cuenta de las horas sin obra. Fuente: `f09-costo-por-obra.md`.
- **C-P9**: `fn_verificar_cadena` y el cierre (c9) todavía no miran los controles de c17 ni de c18.
- **C-P10**: `fn_prestamo_guardar` y `fn_bandeja_linea` solo se usan desde el SQL Editor, y los avisos 70 y 75 son fijos. Fuente: `f19-bandeja.md`.
- **C-P11**: c17 no tiene camino para cobrar una factura fuera del libro. Fuente: `f19-bandeja.md`.
- **C-P12**: el paquete del cierre en inglés y por correo, con los adjuntos. Fuente: `f08-cierre.md`.
- **C-P13**: c18 es la primera pieza. El formulario (1120 o 1120-S) está pendiente del CPA. Fuente: `f17-paquete-fiscal.md`.
- **C-P14**: fuente: `QUICKBOOKS-BRECHA.md`.
- **C-P15**: p1 (Stripe) registraría el recargo como anticipo. Hace falta otra versión de p1 y confirmar las reglas de Florida. El «Pay now» del portal es de Operaciones. Fuente: `f10-facturacion-wip.md` y `QUICKBOOKS-BRECHA.md` §2.3.
- **C-P16**: c14 tiene las fichas y las filas 160 y 179 del cierre solo avisan. Fuente: `QUICKBOOKS-BRECHA.md` §3.4 y §4.3.
- **C-P17**: fuente: `CONTA-PLAN.md` y `f18-obra-flujo-caja.md`.
- **C-P18**: sin fechas inventadas. Fuente: `f18-obra-flujo-caja.md`.
- **C-P19**: cada cambio lo aprueba Edgar. Fuente: `f18-obra-flujo-caja.md`.
- **C-P20**: fuente: `f16-contador-de-guardia.md`.
- **C-P21**: un archivo de pagos en lote para el banco. Fuente: `QUICKBOOKS-BRECHA.md`.
- **C-P22**: un rol de solo lectura. Fuente: `QUICKBOOKS-BRECHA.md`.
- **C-P23**: fuente: `f04-estados.md`.
- **C-P24**: fuente: `f09-costo-por-obra.md` y `f10-facturacion-wip.md`.
- **C-P25**: fuente: `f06-banco.md`.
- **C-P26**: fuente: `QUICKBOOKS-BRECHA.md` y `f07-categorizacion.md`.
- **C-P27**: falta `OPERACION.md` (el calendario del mes y los problemas típicos). Las decisiones pendientes de la portada son:
  - `fn_tablero_nomina_criterio()`;
  - los términos de las facturas;
  - la regla del WIP en ventas.

  Fuente: `tablero-c16.md`.
- **O-P1**: la app llama a `portal`, `cerebro`, `correo`, `reparto` y `qb`, que no están en `supabase/functions/`, y tampoco están los SQL de etapa6. Hay que traer una copia sin secretos o dejar escrito dónde vive cada una.
- **O-P2 a O-P7**: fuente: `docs/ESTIMADOR-ESTADO-2026-09.md` y `js/alcance.js` (las cláusulas, en las líneas 6229-6233).

### Diseño y herramientas nuevas

- Los puntos de diseño salen de mirar la app a 390 px en Chromium, de la escena f19 de pantalla.js y de las notas de las fases (`f19-bandeja.md`, `tablero-c16.md`).
- Las herramientas nuevas salen de comparar con lo que traen hoy ServiceTitan, Jobber, Housecall Pro, Procore, Buildertrend, Knowify y QuickBooks, y de buscar que no exista ya en `js/` y `docs/`.
- Antes de empezar cualquiera, se confirma con Edgar el alcance.
