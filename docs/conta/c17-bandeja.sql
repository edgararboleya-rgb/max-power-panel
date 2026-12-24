-- =====================================================================
-- c17-bandeja.sql — LA BANDEJA NUEVA (Fase 7, «Dímelo con tus palabras»).
-- 22-nov-2026 (sexta vuelta: la línea de crédito aparte del préstamo a plazo y
-- la pregunta con botones iguales; y su segunda pasada, la 6b: la coma
-- decimal, el pago de la línea por el «Dímelo», lo que el banco escribe de
-- una tercera forma, y los cargos de una línea de uno en uno).
-- 27-nov-2026 (C-F2: un monto escrito con un espacio dentro, como «6 50», ya
-- no se lee como 650.00: se dice que no es un monto; marca 2026112204).
-- 5-dic-2026 (C-F3: EL FRENO DEL PRESTAMISTA TAMBIÉN EN LA PUERTA DE LA IA DE
-- ANTES. fn_bandeja_freno_c8 dice si lo que c8 va a registrar es de un
-- prestamista y no baja ninguna deuda; fn_contador_clasificar, la de
-- c8-contador.sql de hoy, se lo pregunta antes de tocar el libro. Y el
-- cuadre 45 mira que esa puerta traiga el candado. Marca 2026120501. Ver
-- «C-F3», abajo, en la sección 7).
-- 9-dic-2026 (marca 2026120901; dos cosas:
--   · C-P3 PAQUETE B: «COBRADO», «PAGADA» Y EL HITO, DESPUÉS DEL CORTE. Al
--     quedar cobrada una factura por un cobro de la Bandeja, su hito pasa de
--     «facturado» a «cobrado» (la regla de la función de QuickBooks: el
--     monto cuadra a ±$1; nunca hacia atrás), y Deshacer lo devuelve. Y lo
--     que el libro cobra sin pasar por una tarjeta —un pago en línea, que p1
--     no deja dicho en la ficha— lo deja dicho la rutina
--     (fn_bandeja_cobradas, desde fn_bandeja_solo): la factura cobrada,
--     «Cobrado» de la obra sin contarlo dos veces, y su hito. Ver «COBRADO Y
--     EL HITO, DESPUÉS DEL CORTE», antes de fn_bandeja_proyectos.
--   · C-F28 (2): EL FRENO DE c8, MÁS ESTRECHO. fn_bandeja_freno_c8 dejaba
--     pasar lo de un prestamista con que ALGUNA línea fuera a CUALQUIER
--     pasivo, aunque fuera un centavo; ahora, solo lo que reparte el
--     movimiento entero entre la deuda de ESE prestamista y sus intereses.
--     Su firma y lo que devuelve no cambian.
--   Revisión del mismo día: la rutina hace UNA consulta por paso (no una por
--   factura abierta) y DEJA ESCRITO lo que marca (bandeja_config.solo_ultimo
--   → cobradas: lo enseña la Bandeja y lo consulta Deshacer, que ahora
--   devuelve a «facturado» también el hito que pasó la rutina); y la tarea
--   de la base la corre aunque «entra solo» esté apagado.
--   Retoques de la segunda revisión (misma marca: aún no se había pegado en
--   ningún sitio): (1) en una obra con «Cobrado» atrasado, lo que una factura
--   le sube tiene por tope EL DINERO NUEVO DE ESA FACTURA (lo cobrado en el
--   libro menos el abono que ya tenía contado), no todo lo cobrado, y no se
--   suma otra vez lo que esta capa ya sumó por esa misma factura si nadie lo
--   bajó (fn_bandeja_cobrado_tope: la factura que se desmarcó a mano sin
--   bajar «Cobrado» y se vuelve a cobrar); (2) el fallo de la rutina de lo cobrado dentro de fn_bandeja_solo
--   queda también en solo_ultimo.error (lo ve el control 80); (3) el rastro
--   se arma con la fila de bandeja_config tomada («for update»): dos pasadas
--   a la vez ya no se pisan.)
-- 14-dic-2026 (C-F29, marca 2026121401): LA OBRA DE ESE DÍA, SOLO EN LO QUE
--   PUEDE LLEVARLA. La tarjeta proponía la obra donde estuvo la cuadrilla
--   ese día (o la de la visita que vio c6) en cualquier cargo cuya cuenta
--   pidiera obra, viniera de donde viniera esa cuenta (la IA de antes, lo
--   recordado, el nombre): al preparar el cierre de octubre y noviembre salía
--   en la hipoteca, cuotas de un prestamista, seguros, la suscripción del
--   programa de contabilidad, compras a plazos, Zelle personales, peajes,
--   gasolina, la renta de un contenedor y una impresora. Ahora la obra de
--   ese día se propone solo si la contraparte puede llevarla
--   (fn_bandeja_obra_dia_no): no si no es una compra (nómina, traspaso,
--   cajero, lo que c6 ya reconoce como una cuota), si va a un prestamista,
--   si se repite cada mes por el mismo monto, si lo que Edgar dijo o lo que
--   ya se registró de esa contraparte no va a una obra, o si el nombre del
--   comercio dice que es algo personal o un gasto sin obra. Entonces la
--   tarjeta pide la obra y dice por qué no la propone («No te propongo la
--   obra de ese día: …»), sin hablar de la cuadrilla; decidir el grupo no
--   se la pone (se queda y pide su obra, y dice por qué), y el «Dímelo» no
--   la recibe (ni lo que c6 escribe de la obra de la visita: «Obra
--   propuesta: …»). Una tienda de material sigue con su obra del día. Ver
--   «LA OBRA DEL DÍA», en la sección 7. En producción, el arreglo
--   docs/conta/arreglos/2026-12-14-obra-del-dia.sql.
--   (Revisión del mismo día, la misma marca.) (1) UN GRUPO SIGUE CON «LA DEL
--   DÍA DE CADA UNO» aunque a alguna de sus compras no se le proponga: antes
--   bastaba con una para que el grupo entero de una tienda de material
--   dejara de ofrecerla y su texto diera, para todas, una razón que era de
--   una sola. Ahora el grupo deja de ofrecerla solo si no le pondría la obra
--   a ninguna (fn_bandeja_grupo_rec, con {n, de, por}; falta_obra); si no,
--   el texto dice cuántas se quedan, y cada tarjeta, en la lista, dice si se
--   queda y por qué (obra_no, también de una tarjeta cuya recomendación no
--   miró la obra). (2) «SE REPITE CADA MES» es el mismo monto AL CENTAVO,
--   cerca del mismo día del mes y sin otro por ese monto fuera de ese paso:
--   un monto parecido (69.00 contra 69.08) ya no cuenta, ni lo que se paga
--   cada semana (el Zelle a un subcontratista). (3) Quien se queda al
--   decidir el grupo dice por qué («No te propongo la obra de ese día: …»).
--   (Segunda revisión del mismo día, la misma marca: el arreglo todavía no
--   se había pegado.) (1) LO DE ANTES DEL CORTE CUENTA en «se repite cada
--   mes»: lo del 30-sep y antes entra ignorado, y sin él la hipoteca del
--   día 20 tenía en el cierre de octubre y noviembre un solo cargo hermano;
--   se cuenta como lo cuenta c6 (lo ignorado de antes del corte, sí). Y con
--   UN solo mes más en el paso basta si esa contraparte no tiene otro cargo
--   por otro monto en esas semanas (un cargo fijo: la hipoteca, el seguro,
--   la renta de un contenedor); en una tienda donde se compra a menudo
--   siempre los hay. (2) LA LECTURA NO SE ALARGA: con la Bandeja de un
--   cierre (cientos de compras de una tienda en días con la cuadrilla y el
--   libro con su historia) la primera lectura —la que recomienda entero el
--   grupo más grande— pasaba del tope de la casa. Lo ya registrado de una
--   contraparte se mira una vez por grupo (fn_bandeja_obra_dia_hist), y
--   «se repite cada mes» de todas las compras de un grupo en una sola
--   consulta (fn_bandeja_obra_dia_mes: el monto no se puede buscar por su
--   índice con la sesión de Edgar, y tarjeta por tarjeta se leía la cuenta
--   entera en cada una); lo contestado en la Bandeja va por un índice nuevo
--   (bandeja_hechos_clave_idx) y el libro solo se mira si la Bandeja no
--   dijo ya que lleva obra, y solo en lo que no se registró por la Bandeja.
-- 14-dic-2026 (C-F31, marca 2026121402): «APLICAR A LOS QUE ESPERAN». Una
--   regla «que lo siguiente entre solo» vale para lo que el banco trae
--   DESPUÉS de ponerla (solo_desde): los cargos de ese comercio que ya
--   esperaban se quedaban esperando (en producción, decenas de compras a
--   plazos, peajes y una suscripción, con su regla ya puesta). Ahora, con el toque de
--   Edgar en esa regla («Lo que recuerdo», o el grupo de ese comercio), la
--   rutina que registra sola pasa por TODOS los cargos pendientes de esa
--   clave, también los que ya esperaban, con los mismos controles de lo que
--   entra solo (menos «llegó después»), y los registra con lo que dice la
--   regla; el que no, se queda y dice por qué. Lo decidió él: queda como una
--   decisión suya de grupo (una tanda, que se deshace entera), no como
--   «registrado solo». Corta por reloj y dice «sigue», como un grupo
--   (fn_bandeja_solo con {clave, ya_esperaban}; fn_bandeja_hacer lo vuelve a
--   comprobar con ya_esperaban). No toca ninguna tabla. Ver «APLICAR A LOS
--   QUE ESPERAN», en la sección 12. En producción, el arreglo
--   docs/conta/arreglos/2026-12-14-aplicar-esperan.sql.
-- 14-dic-2026 (C-F30, marca 2026121403): UN CARGO DE MILES NO VA A UNA OBRA
--   CHICA, Y UN PAGO SE PUEDE REPARTIR ENTRE OBRAS. En producción, a dos
--   cargos de miles de un proveedor de material la tarjeta les proponía la
--   obra de ese día, una visita de servicio cuyo contrato es de unos
--   cientos. Ahora:
--   · EL TOPE DE SENSATEZ (fn_bandeja_obra_cabe, con fn_bandeja_obra_topes):
--     la obra que se iba a proponer (la del día de la cuadrilla, la de la
--     visita que vio c6 o la que traía firme la IA de antes) no se propone
--     si el cargo no cabe en ella: si es más que todo su contrato, o si con
--     él lo gastado en esa obra pasaría de su contrato; sin contrato y si es
--     material, con su presupuesto de material (más que todo él, o el
--     material pasaría del doble). Sin esos datos en la ficha, no hay tope. La tarjeta lo dice en
--     llano («No te propongo la obra de ese día: este cargo (…) es más que
--     todo el contrato de la obra …») y ofrece las salidas: repartirlo entre
--     obras, «Material en bodega» y, si el proveedor tiene recibos a su
--     cuenta sin pagar, el pago de su cuenta (grande). El grupo («la del
--     día de cada uno») lo deja esperando, y al «Dímelo» no le llega esa obra.
--   · REPARTIR ENTRE OBRAS: «gasto» con {cuenta, partes: [{proyecto_id,
--     monto}]}, de dos a doce obras distintas que suman el cargo al centavo.
--     La puerta de c6 (fn_banco_clasificar) ya registra varias líneas, cada
--     una con su obra: un asiento, y Deshacer lo deshace entero. No se
--     decide por grupo, no se recuerda la parte de cada obra (solo la
--     cuenta) y nunca entra solo.
--   · «MATERIAL EN BODEGA» (1300, si está en el plan): una categoría más de
--     Costo de obra, para lo que se compra sin obra todavía. Es un activo:
--     no entra solo. Pasarlo después a una obra no se hace desde aquí (lo
--     dice el texto).
--   · LO QUE YA ESTÁ EN EL LIBRO POR SUS RECIBOS: si c6 dice que ese
--     proveedor tiene recibos subidos a su cuenta sin pagar, la tarjeta de
--     un gasto lo avisa (registrarlo como material lo pondría dos veces) y
--     dónde está su pago. Ver «C-F30», en la sección 7. En producción, el
--     arreglo docs/conta/arreglos/2026-12-14-tope-obra.sql.
--   (Revisión del mismo día, con la misma marca.) EL PAGO A UN
--   SUBCONTRATISTA no se compara con el presupuesto de MATERIAL de la obra
--   (solo con su contrato) y no tiene las salidas de una compra: un Zelle a
--   un subcontratista se quedaba sin su obra y la tarjeta le ofrecía
--   «Material en bodega» (con «Así es», el pago iba a la bodega, sin obra y
--   sin su nombre para el 1099). Ahora el presupuesto de material solo
--   cuenta para un gasto de material (51xx); el pago a un subcontratista,
--   otra cuenta de obra o lo que no se sabe qué es, solo con el contrato (a
--   la IA del «Dímelo», lo más estricto: como si fuera material). Repartir y
--   la bodega, solo en un gasto, y la bodega solo en material (también en la
--   pantalla). En la obra por tiempo y material (de servicio, o marcada «tm»
--   en el WIP) solo cuenta «más que todo su contrato»: lo gastado de más se
--   le cobra al cliente. Al leer, la tarjeta de un grupo sin recomendación
--   también se mira (antes no: con la recomendación nula no se miraba nada).
--   Si la tarjeta viene de la IA de antes, repartirlo se dice que está en
--   «Más opciones». El «Ojo» del proveedor con recibos sin pagar sale
--   marcado. La validación de la bodega admite solo su cuenta (1300), no
--   otra del inventario.
--   (C-F29, tercera revisión del mismo día, con la misma marca 2026121403:
--   los arreglos de la obra de ese día y del tope de la obra se rehicieron,
--   sin pegarse todavía.) AL LEER LA BANDEJA, LA TARJETA DE UN GRUPO SIN
--   RECOMENDACIÓN, O CON SOLO UN AVISO (la cuota de un prestamista, la
--   propuesta de la IA de antes repartida en dos cuentas), TAMBIÉN MIRA SI
--   SE LE PUEDE PROPONER LA OBRA DE ESE DÍA (fn_bandeja_obra_dia_no), no
--   solo el tope: con la recomendación nula, la condición que decide si «la
--   recomendación ya la miró» salía nula y se saltaba. La tarjeta seguía con
--   la obra de la cuadrilla (obra_dia), sin decir por qué no, y el grupo
--   nunca decía falta_obra: la pantalla ofrecía «la del día de cada uno» y
--   la lista decía «a <obra> (donde estuvo la cuadrilla ese día)» en cargos
--   que después el grupo dejaba todos esperando. La revisión de C-F30 lo
--   había dejado fuera a propósito porque alargaba la lectura de un cierre;
--   ahora lo de cada contraparte ya se mira una vez por grupo (lo ya
--   registrado y «se repite cada mes») y lo que queda por tarjeta es poco
--   (medido con la Bandeja de un cierre: ver pruebas/conta/README.md).
-- 14-dic-2026 (integración de la semana, marca 2026121404): LO QUE EL BANCO
--   (c6, desde su marca 2026121406) YA SABE DE UN DEPÓSITO, EN LA TARJETA.
--   Solo cambia la recomendación de un depósito (fn_bandeja_recomendar) y lo
--   que dice un freno del banco (fn_bandeja_hacer); con un c6 anterior (sin
--   esas claves en su propuesta) todo sigue como antes. NADA SE REGISTRA
--   SOLO: son recomendaciones con su «Así es».
--   · QUIÉN PAGA POR UN CLIENTE (C-F33): si Edgar ya dijo que un pagador
--     paga por un cliente y c6 puso primero lo de ese cliente por el monto
--     EXACTO (propuesta.pagador.exacta, la opción marcada «pagador»), la
--     tarjeta recomienda esa opción («Me dijiste que «…» paga por …: es lo
--     suyo por este monto exacto»), también cuando dos facturas abiertas
--     tienen ese mismo monto (antes no recomendaba nada: «varias»). No si
--     hay dos opciones suyas, ni si es una factura y además hay un cobro ya
--     anotado (de otro) por este mismo monto: ahí se pregunta como antes.
--   · EL PAGO EN LÍNEA DE QUICKBOOKS (C-F36): un depósito de QuickBooks
--     Payments (propuesta.pago_qb, clase «pago») llega ENTERO, una factura
--     (o dos o tres juntas): no se le aplican las tarifas de un procesador
--     ni su aviso («lo que tus clientes pagaron con tarjeta… con la
--     comisión ya descontada»). Con lo que c6 encontró: una factura (o una
--     suma) que QuickBooks marcó pagada por este monto, se recomienda esa
--     (si un cobro anotado de otro monto sigue libre, pide su nota, como
--     pide la puerta del banco); varias, se pregunta cuál, con el número de
--     cada factura y el día en que QuickBooks la marcó pagada; ninguna, el
--     texto de c6 (mirar en QuickBooks), sin proponer un anticipo; un cobro
--     ya anotado por este monto, ese (casarlo). Y el freno del banco de un
--     depósito así ya no habla de «un cobro ya anotado que explica este
--     depósito» cuando lo que lo explica es la factura de QuickBooks.
--   Lo que Edgar deshizo de un depósito así no se le recomienda otra vez.
--   En producción, el arreglo docs/conta/arreglos/2026-12-14-bandeja-cobros.sql
--   (después del de C-F30 y del del pago en línea de c6).
-- 18-dic-2026 (C-F32, marca 2026121801): LO QUE COBRA LA PROPIA TARJETA NO
--   ESPERA UN RECIBO. Los intereses, la anualidad o su renovación, el
--   recargo por pagar tarde, la comisión por comprar fuera… los cobra el
--   emisor de la tarjeta (o el banco): no tienen ni tendrán recibo, ni obra.
--   El banco (c6) reconoce los que nombra su descriptor; los demás (en
--   producción, «RENEWAL MEMBERSHIP FEE») se quedaban «sin ticket», como la
--   compra de un comercio, cada uno con su grupo. Ahora la Bandeja los
--   reconoce por la descripción ENTERA (fn_bandeja_emisor: todas sus
--   palabras son de las que usa un emisor —«INTEREST CHARGE ON PURCHASES»,
--   «LATE PAYMENT FEE»—; con una sola palabra de otro, el nombre de un
--   comercio, no: «ZZ GYM ANNUAL MEMBERSHIP FEE» es de ese comercio), los
--   junta en dos contrapartes («C:EMISOR INTERESES» y «C:EMISOR CARGOS») y
--   propone su gasto sin obra: los intereses a la cuenta de los intereses
--   de la tarjeta (la del descriptor de c6: 7100) y lo demás a la de los
--   cargos del banco y de la tarjeta (6130). Solo en un CARGO (nunca en un
--   depósito), solo si c6 no dice otra cosa de él, y después de lo que
--   Edgar haya dicho de ellos (lo recordado manda). NADA ENTRA SOLO por
--   esto: es una recomendación con su «Así es» (o la decisión del grupo).
--   La recomendación lleva `emisor` («interes» o «cargo»): la pantalla
--   puede no pedir el recibo. En producción, el arreglo
--   docs/conta/arreglos/2026-12-18-cargos-emisor.sql.
-- 18-dic-2026 (C-F34, marca 2026121802): UN COMERCIO, UN GRUPO. El banco
--   escribe el mismo comercio de varias formas (con la cartera del teléfono
--   delante —«AplPay»—, con el nombre cortado a veinte letras y la ciudad
--   pegada —«THE HOME DEPOTAMPA FL»—, con un número pegado, con otra
--   ortografía —«WAL-MART», «WM SUPERCENTER», «WALMART»—) y cada forma era
--   una contraparte: en la Bandeja, una cadena salía partida en cuatro
--   grupos, cada uno con su decisión y su regla. fn_bandeja_comercio ahora:
--   quita también la cartera («APLPAY», «GGLPAY»…) y lo que pone el
--   procesador («BT», o dos letras y un número: «PC 9999 …»); reconoce
--   una cadena cortada con la ciudad pegada SOLO donde el banco corta de
--   verdad (con la cartera del teléfono delante, el estado al final y el
--   corte en la letra veinte, en mitad de una palabra: ahí el nombre que
--   queda tiene que ser, entero, el comienzo de una cadena de la lista);
--   junta las formas de una misma cadena (c_alias; con ellas entran en la
--   lista «WM SUPERCENTER», «SAMSCLUB», «O REILLY», «WALGREENS» y «CVS»,
--   que como las demás solo se reconocen escritas enteras: «CVS ZZ MOTORS»
--   es «CVS»); quita la ciudad de dos o tres palabras («SAN FRANCISCO»,
--   «WEST PALM BEACH», «MIAMI BEACH») y no solo la de una, sin dejar por
--   eso el nombre en una sola palabra; del primer nombre con un número
--   LARGO pegado (seis cifras o más, una referencia) se queda con el
--   nombre; y «GOOGLE GOOGLE ONE» es «GOOGLE ONE». (Revisión, misma marca:
--   aún no se había pegado. La primera versión reconocía la cadena por
--   cómo EMPIEZA el nombre, en cualquier sitio, y quitaba cualquier número
--   pegado: «CITY ELECTRONICS REPAIR» salía «CITY ELECTRIC», «HOME DEPOSIT»
--   «HOME DEPOT», y «SUPER8 MOTEL» y «SUPER1 FOODS», «SUPER». Como la
--   clave decide el grupo, lo recordado y lo que entra solo, una regla
--   «que entre solo» de la cadena habría registrado el cargo del otro. Ya
--   no: empezar como una cadena no es serlo.) LO QUE NO CAMBIA: una financiadora (Klarna,
--   Affirm, Afterpay, y ahora Sezzle) es ELLA, una sola contraparte, nunca
--   el comercio de detrás; PayPal sigue con su tienda de detrás («PAYPAL
--   CANVA», que no es «CANVA»); una marca corta o que es también una palabra
--   (TARGET, SHELL, SUBWAY) solo se reconoce entera; y el nombre sigue
--   siendo de tres palabras. LO QUE NO SE PUEDE: cuando el banco corta a
--   veinte letras el nombre de un comercio que NO es de la lista y le pega
--   la ciudad («ZZ TACOS GRILZZTOWN FL»), no se sabe dónde acaba el nombre:
--   esa forma sigue siendo otra contraparte; y un comercio de una sola
--   palabra con la ciudad de dos («ZZBODEGA SAN DIEGO CA») se queda con la
--   primera de la ciudad. Y un comercio que no es de la cadena pero que, con
--   la cartera delante, el banco cortó justo donde su nombre coincide con
--   el de ella («APLPAY THE HOME DEPO…» de una «Home Deposit») no se puede
--   distinguir: el banco los escribe igual. OJO: lo recordado va por la
--   clave; una regla guardada con una clave de las de antes («C:APLPAY …»)
--   deja de aplicarse (no se borra): la primera respuesta a ese comercio la
--   guarda con la clave nueva. Sin expresiones regulares nuevas: medido con
--   la Bandeja de un cierre, leerla tarda lo mismo (ver
--   pruebas/conta/README.md). En producción, el arreglo
--   docs/conta/arreglos/2026-12-18-un-comercio-un-grupo.sql. (Y las reglas
--   que ya había en producción con una clave de las de antes las pasa a la
--   de ahora, una vez, docs/conta/arreglos/2026-12-18-reglas-nombre-nuevo.sql:
--   no cambia nada de este archivo.)
-- 18-dic-2026 (C-F38, marca 2026121803): DESMARCAR UNA FACTURA COBRADA POR
--   ERROR. Varios avisos dicen «desmarca la factura en la obra, devuelve su
--   hito a «facturado» y corrige «Cobrado»», pero la ficha no tiene con qué:
--   solo se podía desde la consola. fn_bandeja_factura_desmarcar(factura,
--   motivo) lo hace de una vez, para el dueño con su sesión (por la API;
--   nunca anon ni service_role; no es SECURITY DEFINER: escribe la ficha con
--   los permisos del dueño, como cuando esta capa la marca): la factura deja
--   de estar marcada (su abono queda en lo que el libro tiene cobrado de
--   ella), su hito vuelve de «cobrado» a «facturado» (si es el suyo, cuadra
--   a ±$1 y ninguna otra factura cobrada lo sostiene) y «Cobrado» de la obra
--   baja lo que le sobre respecto de lo que dicen sus facturas, nunca más
--   que el dinero de esta. Con su motivo, que queda escrito (bandeja_config
--   .solo_ultimo → desmarcadas, las últimas 100, con cómo estaba). NO TOCA
--   EL LIBRO, y por eso NO DESMARCA LA QUE EL LIBRO TIENE COBRADA ENTERA por
--   sus cobros (la rutina la marcaría otra vez): contesta `bloqueada`, con
--   cada cobro y qué hacer con él (deshacer su registro en la Bandeja, el
--   casado de su depósito en el banco, o anular el cobro anotado). Ver
--   «DESMARCAR», después de fn_bandeja_cobradas. (Revisión, misma marca: aún
--   no se había pegado. LO ESCRITO NO SE PIERDE: fn_bandeja_solo_programado,
--   que con «entra solo» encendido reescribe solo_ultimo con su corrida,
--   se quedaba solo con «cobradas» y borraba «desmarcadas» en la primera
--   pasada de la rutina; ahora conserva las dos. Las demás escrituras de
--   solo_ultimo —fn_bandeja_cobradas, fn_bandeja_deshacer y la rama de
--   «apagado» de la rutina— añaden o quitan una clave, no lo reescriben.)
--   En producción, el arreglo
--   docs/conta/arreglos/2026-12-18-desmarcar-factura.sql.
-- 20-dic-2026 (C-F43, marca 2026122001): EL CARGO QUE CUADRA CON UN GASTO DE
--   OPERACIONES SIN FOTO. Edgar anota en Operaciones una compra sin su ticket
--   (con su total, su obra y su CO) y el cargo del banco por ese monto se
--   quedaba esperando la foto: la tarjeta decía «ya subiste el recibo… le
--   falta un dato» y no había nada que tocar (20-dic: «sí, cambia la
--   regla»). Ahora:
--   · LA REGLA, UNA SOLA (fn_bandeja_sin_foto): qué gasto sin foto cuadra
--     EXACTO con qué cargo pendiente. El mismo monto al centavo; la misma
--     tarjeta (sus 4 últimos, de una tarjeta dada de alta de esa cuenta) o
--     la misma clase de cuenta cuando el gasto dice cómo se pagó; la fecha
--     del gasto cerca de la del banco (la ventana con que c6 espera un
--     ticket: desde 3 días antes del día de la compra, si el banco lo trae,
--     o 7 antes del día en que la asentó, hasta 3 después); el gasto sin
--     enlazar, sin anular, sin asiento propio, con obra y con una categoría
--     que dice a qué cuenta va; nunca efectivo ni a la cuenta del
--     proveedor. Y cuándo es EL ÚNICO caso sin dudas (`unico`): UN gasto
--     para ese cargo y UN cargo para ese gasto, respaldado por la tarjeta o
--     porque el banco nombra al comercio, la fecha del gasto no posterior a
--     la del banco, la regla de su categoría CONFIRMADA, sin otro recibo
--     esperando por ese monto, sin otra opción del banco (el pago a un
--     proveedor, un prestamista), no un Zelle, su mes sin conciliar. Si no,
--     dice por qué (`por`). La leen la tarjeta, la validación, la rutina y
--     LA PUERTA DE c6, que es quien decide (fn_banco_clasificar la llama
--     antes de registrar: nadie entra por esta capa con una regla distinta).
--     Vive aquí y no en c6 porque c6 no deja que la app llame a ninguna
--     función suya que no esté en su lista (su control «protecciones»), y
--     c17 es de quien tiene la sesión: no es SECURITY DEFINER, lee con los
--     permisos del dueño.
--     (EN QUÉ SE APARTA DEL DISEÑO, y por qué. El diseño la ponía en c6,
--     con el nombre fn_banco_sin_foto y permiso para la app, y a la vez
--     pedía no tocar fn_banco_control. Las dos cosas no caben: el cuadre
--     «protecciones del banco» pone en rojo toda fn_banco_* que la app
--     pueda ejecutar y no esté en su lista fija, y esa lista está dentro de
--     fn_banco_control. Se eligió no tocar el control —el del 20-dic, con
--     su prueba de que ve lo mismo que el de antes, c6-ajeno.sh— y poner
--     la regla aquí. c6 se pega antes que esta capa y sigue valiendo sin
--     ella: sin c17 su puerta no acepta la línea {"recibo": N} y lo dice
--     (MX008), y todo lo demás es letra por letra lo de antes; lo prueba
--     la 217 de c6-pruebas.sql. Y esta capa, sin el c3 y el c6 de hoy, no
--     encuentra ningún candidato: todo sigue como antes. Además de las
--     razones del diseño hay una más precisa, `otro_recibo`: otro recibo
--     de ese monto espera un dato; el diseño lo contaba como «dos gastos».)
--     «sin_asignar» —como el conector deja una compra cuya obra no se
--     sabe; en la base es una obra más— NO es una obra: ese gasto no
--     cuadra con ningún cargo (se dice «sin obra»), como hace c3.
--   · LA TARJETA (fn_bandeja_sin_foto_rec, dentro de fn_bandeja_recomendar):
--     con UN gasto que cuadra, la recomendación «gasto» con SU recibo: la
--     cuenta de su categoría, su obra y su CO, y de dónde sale («De
--     Operaciones · el día · la obra · CO · «la nota» · sin foto»); y, si no
--     entró solo, por qué. Con DOS O MÁS gastos, o un gasto que cuadra con
--     dos cargos, o un registro que Edgar deshizo: no afirma nada, pregunta
--     con un botón por gasto. Si ninguno cuadra pero alguno se le parece
--     (otro total, otra tarjeta, sin obra, sin cuenta, otra forma de pago,
--     anulado, una parte de un gasto mayor), lo dice y dice qué corregir en
--     Operaciones; nunca lo une.
--   · REGISTRARLO (la acción «gasto» con `recibo` en sus datos, por
--     fn_bandeja_validar, fn_bandeja_puerta y fn_bandeja_hacer): la cuenta,
--     la obra y el CO son los del gasto, leídos en ese momento; si la
--     pantalla manda los que la tarjeta enseñaba y ya no son esos (el gasto
--     cambió en Operaciones), la validación no registra: dice que cambió y
--     la tarjeta se lee otra vez. La puerta de c6 los toma otra vez del
--     gasto, ya quieto, y frena si cambiaron entre una cosa y la otra;
--     no se «recuerda» (no es lo de ese comercio: es ese gasto). El texto
--     que queda escrito lo dice: «Es el gasto que anotaste en Operaciones el
--     D: $X de «Cuenta» a la obra O (CO c). El banco prueba el pago; si
--     después subes su foto, se queda con este registro y no entra otra
--     vez.» Un gasto a mano con esa misma cuenta y obra se une a él igual
--     (24-dic: solo si es claro que es el suyo, fn_bandeja_gasto_claro; y «El
--     banco prueba el pago» solo se dice si nombra al proveedor en una compra).
--     La foto que llega después se queda como comprobante de ese registro:
--     c3 (2026122001) no contabiliza un recibo enlazado.
--   · ENTRA SOLO (fn_bandeja_solo, antes de lo de los comercios con regla)
--     SOLO EL CASO ÚNICO de arriba, con «entra solo» encendido y su casilla
--     propia (bandeja_config.solo_sin_foto, encendida de fábrica; se apaga
--     con fn_bandeja_config), y nunca lo que Edgar deshizo. Es LA EXCEPCIÓN
--     a «nada inseguro entra solo» (un costo de obra no entraba solo nunca),
--     y es segura por lo mismo que aquella regla: la obra, el CO y la
--     categoría no los adivina la app, LOS ESCRIBIÓ EDGAR en ese gasto, y el
--     banco confirma el monto al centavo y la tarjeta o el comercio. Sin
--     tope de monto (el tope de «entra solo» es para lo que la app deduce de
--     una regla; aquí el monto lo puso Edgar y lo confirmó el banco). Todo
--     lo demás se pregunta. Se deshace como cualquier registro, en
--     «Registrado solo».
--   · EL CONTROL (fn_bandeja_control): el cuadre 25, «ningún gasto de
--     Operaciones está dos veces en el libro» (un recibo enlazado a un cargo
--     no tiene además asiento propio ni otro cargo vivo), y el aviso 66,
--     «los gastos de Operaciones con que entró un cargo siguen como
--     entonces» (si su total, su obra, su CO o su categoría cambiaron
--     después, lo dice: deshacer y registrar otra vez). El cuadre 20 sabe
--     que esos registros llevan la obra del gasto.
--   Encima de producción (c17 2026121803): este archivo DESPUÉS de c3 y de
--   c6 de hoy, o solo el arreglo del 23-dic en sus dos partes, que lleva
--   esto y lo demás de ese día:
--   docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql (c3
--   y c6) y después -2de2.sql (este archivo). (El arreglo del 20-dic que
--   había solo para esto nunca se pegó y se quitó del repositorio el
--   23-dic.) Pruebas, de c17-pruebas.sql: de la 120 a la 126 (con
--   la c17 de antes fallan las siete; la 126 son las razones que no tocan
--   las demás: sin obra, «sin_asignar», sin cuenta, un prestamista y una
--   conciliación confirmada). Dos sesiones a la vez (la puerta y la foto,
--   deshacer y la foto): la escena 7 de pruebas/conta/c6-concurrencia.sh.
--   (23-dic-2026, REVISIÓN de C-F43, misma marca: no había llegado a
--   producción.) Lo que encontró la revisión y cambia aquí:
--   · «el banco nombra al comercio» aceptaba cualquier palabra del proveedor
--     en cualquier parte de lo que escribe el banco (la ciudad, las palabras
--     del banco): un cargo de otro comercio de la misma ciudad por el mismo
--     monto entraba solo con la obra de ese gasto. Ahora se comparan los
--     nombres (fn_bandeja_nombra, nueva; la explicación, en la sección 7b);
--   · el cargo que fue un «posible duplicado» ya contestado: la regla lo
--     daba por único y la puerta de «entra solo» lo negaba. Ahora la regla
--     dice lo mismo que la puerta (por: fue_duplicado) y se confirma de un
--     toque;
--   · el cargo de ese gasto ya registrado a mano sin unir no contaba, y otro
--     pendiente del mismo monto entraba solo (el gasto, dos veces). Ahora
--     cuenta (por: ya_registrado) y la tarjeta pregunta «¿es este?»;
--   · con la tarjeta ya leída, si el gasto cambiaba de obra en Operaciones,
--     «Así es» registraba a la obra NUEVA sin decir nada. Ahora la
--     validación compara lo que la pantalla enseñaba con lo que dice el
--     gasto y, si no es lo mismo, no registra y la tarjeta se lee otra vez
--     (cambio); los botones de «¿Cuál es?» y «¿Es este?» llevan también su
--     cuenta, su obra y su CO. Con `partes` y `recibo` a la vez, lo mismo;
--   · los frenos de la puerta de c6 por el gasto (ya no existe, llegaron
--     otros datos, ya no cuadra, ya no es el único) salían con el número
--     interno del gasto y «míralo en su tarjeta». Ahora fn_bandeja_hacer los
--     dice con el día y la obra del gasto, y con `cambio`: la tarjeta se lee
--     otra vez.
--   Pruebas: de la 127 a la 137 de c17-pruebas.sql.
--   (23-dic-2026, CIERRE de C-F43, misma marca: tampoco había llegado a
--   producción.) Lo que encontró la segunda revisión y cambia aquí:
--   · LO LENTO. Cada tarjeta calculaba otra vez la regla entera (todos los
--     pares de todos los cargos, y el nombre de cada par): con la Bandeja
--     llena y unos pocos gastos sin foto, la primera lectura pasaba de su
--     tope y la lectura entera tardaba cuatro o cinco veces más. Ahora la
--     regla se calcula UNA VEZ por lectura (fn_bandeja_sin_foto_lote, nueva:
--     la llama fn_bandeja_leer) y a cada tarjeta se le da lo suyo
--     (fn_bandeja_sin_foto_de, nueva; fn_bandeja_recomendar lo recibe en
--     p_ctx.sf y se lo pasa a fn_bandeja_sin_foto_rec, que cambia de firma:
--     (uuid, jsonb)). Mirada para un solo cargo, solo se comparan los gastos
--     de su monto; y sin ningún gasto sin foto en esas fechas, no se mira
--     nada. Las respuestas son las mismas, letra por letra. Lo que se
--     REGISTRA no usa lo de la lectura: la validación y la puerta de c6 miran
--     la regla de ese cargo en el momento (fn_bandeja_sin_foto(uuid), la de
--     siempre);
--   · «el banco nombra al comercio» todavía aceptaba a OTRO comercio que
--     compartiera dos palabras seguidas con el proveedor, o a un proveedor
--     de una palabra cualquiera: sin los 4 últimos de la tarjeta, entraba
--     solo. Ahora lo que coincide tiene que llevar la primera palabra PROPIA
--     del proveedor (fn_bandeja_nombra_cuadra, nueva, con
--     fn_bandeja_nombra_palabras; la explicación, en la sección 7b). Lo que
--     deja de contar se pregunta de un toque (por: sin_respaldo);
--   · con `recibo` y sin `cuenta`, otra obra u otro CO se cambiaban por los
--     del gasto sin decirlo. Ahora cada uno de los tres (cuenta, obra, CO)
--     que llega se compara con el del gasto, y si alguno no es el mismo no
--     se registra y la tarjeta se lee otra vez (cambio). Lo dice
--     fn_bandeja_sin_foto_validar (nueva: la usan la validación y la
--     tarjeta, con las mismas palabras);
--   · la tarjeta del cargo «ya registrado sin unir» mandaba a «Lo
--     contestado»; esa parte de la pantalla se llama «Lo que contestaste
--     estos días»;
--   · al unir el gasto a uno de dos cargos, la tarjeta del otro seguía
--     diciendo «Ya subiste el recibo de esta compra… se casa solo con él»
--     hasta la siguiente pasada del banco. Ahora fn_bandeja_hacer le pide al
--     banco que mire en el momento los otros cargos que esperaban ese gasto
--     (fn_banco_casar, de c6, sin cambios).
--   Pruebas: de la 138 a la 141 de c17-pruebas.sql (y la 129, por el texto);
--   con muchos pendientes, pruebas/conta/c17-volumen.sh, que ahora siembra
--   gastos sin foto.
-- 23-dic-2026 (C-F44, marca 2026122301): EL GASTO DE OPERACIONES SIN FOTO CUYO
-- CARGO YA ESTABA REGISTRADO, Y QUÉ LE FALTA AL RECIBO QUE ESPERA. Pide los
-- puentes y el banco de hoy (c3 y c6 con la marca 2026122301: la tabla del
-- enlace, puente_en_banco, y la puerta que la escribe son suyas); sin ellos
-- este archivo no se aplica (MX000). No hay tabla, columna ni permiso
-- nuevos sobre tablas en esta capa.
--   · EL OTRO ORDEN. C-F43 une el gasto sin foto con un cargo PENDIENTE (el
--     cargo entra con la obra del gasto). Pero si el cargo se registró ANTES
--     de anotarse el gasto (a mano, o por una regla de comercio), nada los
--     unía: el gasto esperaba su foto para siempre y, si la foto llegaba,
--     entraba al libro otra vez (la compra dos veces hasta contestar «Llegó
--     su recibo»). Ahora se unen SIN MOVER EL LIBRO: una fila en la tabla
--     del enlace, que escribe solo la puerta del banco (fn_banco_casar_con
--     con {recibo, une | separa | no | quita_no}); con ella c3 dice del
--     gasto «ya está en el libro por el cargo de su banco» y su foto,
--     cuando llegue, queda de comprobante. Una unión NO es un registro de
--     la Bandeja: no hay fila en bandeja_hechos.
--   · LA REGLA (fn_bandeja_en_banco, nueva; solo lee): el gasto y el cargo
--     ya registrado por el mismo monto, con la ventana de días y la
--     condición de la cuenta de C-F43. SE UNEN SOLOS (fn_bandeja_solo, antes
--     que todo lo demás; devuelve `unidos`) si es un solo par de cada lado,
--     el registro dice lo mismo que el gasto (la cuenta de su categoría, su
--     obra y su CO: lo dice c3), el gasto no cuadra además con un cargo
--     pendiente, su fecha no es posterior a la del cargo, el mes del cargo
--     está abierto, su cuenta no está conciliada hasta ese día y lo de
--     «entra solo» y su casilla de los gastos sin foto están encendidos. Si
--     no, UN AVISO POR GASTO en la lectura entera (fn_bandeja_leer:
--     en_banco.avisos), con su motivo y sus botones: «Sí, es este» · «Son
--     dos compras» si dicen lo mismo (mes cerrado, cuenta conciliada, fecha
--     posterior, lo de solo apagado, o dos gastos para un cargo); si
--     difieren en la obra o el CO, «Vale lo del gasto: corrige el registro»
--     · «Vale lo registrado: cambia el gasto» · «Son dos compras»; si
--     difieren en la cuenta o el registro está repartido, sin «cambia el
--     gasto»; con dos cargos, un botón por cargo. El gasto que cuadra
--     además con un cargo pendiente se pregunta en la tarjeta de ese cargo
--     (un solo sitio por gasto), que ahora trae dos botones: «Es este
--     cargo» · «Es el que ya registré».
--   · LO QUE EDGAR CONTESTA (fn_bandeja_unir, nueva): une, separa (con su
--     motivo: el gasto vuelve a esperar su foto, o entra al libro como otra
--     compra si ya la tiene), «son dos compras» (con su motivo: ni se unen
--     solos ni se pregunta otra vez), quitar ese «no», corregir el registro
--     con lo del gasto (deshace y registra otra vez por la puerta de C-F43,
--     todo o nada) o cambiar la obra y el CO del gasto por los del registro.
--     Lo que la regla no deja devuelve {hecho: false, por_que}.
--   · LOS RENGLONES (fn_bandeja_uniones, nueva; fn_bandeja_leer): lo que la
--     rutina unió sale en «Registrado solo» y lo que Edgar contestó en «Lo
--     que contestaste estos días», con `union` y sin hecho_id: su botón es
--     «Separar» (o «Quitar», del «son dos compras»), no «Deshacer».
--   · LO YA CONTESTADO NO SE PREGUNTA OTRA VEZ (fn_bandeja_recibos): si
--     después de «son dos compras» sube la foto de ese gasto y el banco
--     dice del cargo «llegó su recibo», se contesta solo con lo que él dijo.
--   · LA REGLA DE C-F43 MIRA TAMBIÉN LA TABLA (fn_bandeja_sin_foto_lote): el
--     gasto ya unido no cuadra con ningún otro cargo; el par del que Edgar
--     dijo «son dos compras» no es un par; y `otro_registrado` ya no es un
--     día: es {movimiento, fecha, igual, difs}.
--   · EL CONTROL (fn_bandeja_control): el 25 cuenta también los enlaces de
--     la tabla; el 26, nuevo (cuadre), «los gastos unidos a un cargo ya
--     registrado siguen diciendo lo mismo»; el 66 avisa también del gasto
--     unido que cambió, se anuló o ya no existe.
--   · QUÉ LE FALTA AL RECIBO QUE ESPERA (C1: fn_bandeja_falta_llano y
--     fn_bandeja_espera_llano, nuevas; las usan fn_bandeja_recomendar y
--     fn_bandeja_freno_llano). La tarjeta y el freno decían siempre «ya
--     subiste el recibo… le falta un dato», sin decir cuál ni dónde se pone.
--     Ahora dicen qué falta y dónde se arregla, por el código (y el motivo)
--     con que c3 lo tiene esperando. Y del gasto anotado SIN FOTO ya no
--     dicen «ya subiste el recibo» ni «le falta un dato» (no era verdad):
--     dicen que esa compra parece la que ya se anotó en Operaciones sin
--     foto, que su tarjeta la registra junto con ese gasto, una sola vez, y
--     que de otra forma se contaría dos veces.
--   Pruebas: de la 142 a la 151 de c17-pruebas.sql (y la 129, por la tarjeta
--   de dos botones); dos sesiones a la vez, pruebas/conta/c6-concurrencia.sh
--   (escena 8); con muchos pendientes, pruebas/conta/c17-volumen.sh.
-- 23-dic-2026 (C-F45, la misma marca 2026122301): «ES MÍO, NO DE LA EMPRESA»
-- EN UN DEPÓSITO. Dinero o un ingreso personal de Edgar que cayó en la
-- cuenta de la empresa (lo que una persona le paga a él por algo suyo). No
-- hay acción, cuenta, tabla, columna ni permiso nuevos sobre tablas: sigue
-- siendo la acción «personal» contra 3200, que en un depósito lleva un dato
-- más, `tipo`: «mio» o «devolucion». Sin `tipo` es la devolución, letra por
-- letra como antes (la pantalla y la IA de antes no cambian).
--   · LA OPCIÓN, A PRIMER NIVEL (fn_bandeja_cat): grupo nuevo «Es mío» en un
--     depósito, después de «Cobro de obra», con «Es mío, no de la empresa
--     (dinero mío que cayó aquí)» y «La devolución de algo mío», que se muda
--     desde «Otros ingresos». Esas dos y las dos de «Préstamo o aporte»
--     llevan una línea (`pista`) que dice en qué se diferencian.
--   · LA PRIMERA VEZ, SU LÍNEA Y UN «ASÍ ES» (fn_bandeja_hacer): si el banco
--     solo SUPONE un pago a cuenta (su motivo deposito_parcial, sin nombrar
--     factura) y nada por cobrar casa justo, entra en una llamada con la
--     línea que Edgar escribe (antes pedía dos pasos).
--   · EL SIGUIENTE, DE MEMORIA Y CON UN TOQUE (fn_bandeja_recordar,
--     fn_bandeja_recomendar): lo que manda esa persona por Zelle se recuerda
--     como suyo y se propone; «Así es» lo registra sin escribir nada y en el
--     libro queda que es una regla suya. Nunca entra solo. Como suyo solo se
--     recuerda lo que manda una persona por Zelle, y no se pisa lo recordado
--     de ese remitente como cobro o anticipo (la nota del registro lo dice).
--   · LO EXACTO FRENA (fn_bandeja_deposito_exacto, nueva; solo lee):
--     un cobro anotado sin su depósito, una factura que tiene por cobrar
--     justo ese monto (fechada hasta 3 días después), varias que lo suman,
--     un pagador de un cliente, lo recordado de ese remitente como cobro, o
--     un remitente que se llama como un cliente con facturas por cobrar. Con
--     algo así, «ES MÍO» no es un toque: la recomendación se vuelve un aviso
--     y registrar pide el porqué escrito DESPUÉS de leer el freno; ahí se
--     mira siempre. En la devolución, el aporte y el otro ingreso se mira
--     solo si el banco ya había frenado con su suposición de un pago a
--     cuenta (antes pasaba por freno flojo; con algo exacto, ya no): si el
--     banco no frena nada, esas tres entran sin mirar lo exacto. Y
--     fn_bandeja_aprobar ya no precarga la frase del «Dímelo» en ese freno
--     (`exacto`).
--   · «DÍMELO» SIN PUNTO MUERTO (fn_bandeja_frase_mia, nueva: reconoce «es
--     mío / es personal / no es de la empresa»; fn_bandeja_dimelo_guardar):
--     si la IA no dejó nada listo y la frase lo dice claro, la propuesta
--     queda lista como suya, desde la base; si la IA iba a dejarlo como un
--     ingreso del negocio o como un aporte y la frase dice que es suyo, no
--     queda listo: se pregunta, con respuestas para tocar (`respuestas`, que
--     se guardan en la fila sin propuesta). La IA propone y nunca registra.
--     La función de borde no cambia: lo que un asistente desplegado mandaría
--     (`tipo`, `respuestas`) la base ya lo entiende.
--   Pruebas: de la 152 a la 164 de c17-pruebas.sql (y la 5 y la 25, por la
--   lista de categorías).
--   (Revisión del 23-dic, la misma marca) Cuatro arreglos de la revisión:
--   el reconocedor pasa a LISTA CORTA («si» solo si lo dice de frente y
--   todas sus palabras son de la lista: la duda, la pregunta, otra persona,
--   el nombre Mía y la plantilla ya no pasan); en el abono de una tarjeta la
--   frase «es mío» no tumba la devolución que la IA dejó; el porqué de la IA
--   no acompaña a un «mío» que puso la base; y lo exacto frena también con
--   una factura emitida, sin cobrar, que no está en el libro. Pruebas: la
--   160 y la 161 (cambian) y de la 172 a la 181.
--   (Revisión del 23-dic de C-F43 y C-F44, la misma marca) Lo demás que
--   corrigió la revisión de la entrega única va contado junto a sus
--   funciones; aquí, dónde está y qué pruebas lo guardan:
--   · EL MISMO NOMBRE, ENTERO (sección 7b: fn_bandeja_nombra_palabras y
--     fn_bandeja_nombra_cuadra): con el nombre como único respaldo, el
--     banco «nombra» al comercio solo si es el mismo nombre entero; si no,
--     se pregunta. Pruebas: la 127 y la 138 (cambian).
--   · LOS GASTOS SIN FOTO: lo que entró solo y se deshizo en Banco deja de
--     contar en el cuadre 20 y de salir en «Registrado solo»
--     (fn_bandeja_solo_de_mas, nueva, que usan el control y la lectura);
--     lo que tiene en rojo el cuadre 20 o el 26 sale en su lista aunque
--     pase de 14 días; la rutina trata cada tarjeta aparte y apunta la que
--     falla (solo_ultimo → fallidas, control 80); el cargo de un mes ya
--     cerrado se pregunta y dice con qué fecha queda; y el cuadre 25
--     también se le cuenta al dueño. Pruebas: de la 165 a la 171 y la 144
--     (cambia); y en c6-pruebas.sql, la 222 y la 223 (la puerta
--     fn_banco_unir_gasto).
--   (Cierre de la revisión del 23-dic, la misma marca) Lo que quedaba:
--   · CONTESTADO UN GASTO SIN FOTO, EL OTRO CARGO QUE LO NOMBRABA SE MIRA
--     OTRA VEZ (fn_bandeja_unir, y la unión que hace sola fn_bandeja_solo):
--     al unir, separar o quitar un «son dos compras», los cargos pendientes
--     cuya propuesta nombra ese gasto se miran en ese momento (hasta 12; lo
--     que falle al mirar no tumba la respuesta). Su tarjeta seguía diciendo
--     «parece la que ya anotaste en Operaciones sin foto» hasta la
--     siguiente pasada del banco. Prueba: la 182.
--   · LO QUE ENTRÓ SOLO POR SU COMERCIO Y SE DESHIZO EN BANCO NO VUELVE A
--     ENTRAR SOLO (fn_bandeja_solo, fn_bandeja_hacer con fuente «solo» y
--     «esperan», y la razón de la tarjeta en fn_bandeja_recomendar): la
--     guarda «nadie deshizo antes un registro de este cargo» que ya tenía
--     el gasto sin foto vale ahora también para la regla de un comercio
--     (deshacer en Banco no toca la fila de bandeja_hechos, y la rutina lo
--     registraba otra vez). Prueba: la 183.
--   · «¿CUÁL ES?» CON UNA CUENTA QUE NO LLEVA OBRA (fn_bandeja_sin_foto_rec):
--     ni el aviso ni los botones nombran la obra ni el CO; el botón lleva
--     la nota del gasto. Prueba: la 184.
--   · «ES EL QUE YA REGISTRÉ» CON AQUEL REGISTRO EN UN MES CERRADO
--     (fn_bandeja_sin_foto_rec): su confirmación dice con qué fecha quedan
--     lo deshecho y el registro nuevo. Prueba: la 185.
--   · EL DEPÓSITO QUE CASA JUSTO CON UNA FACTURA QUE NO ESTÁ EN EL LIBRO
--     (fn_bandeja_hacer y fn_bandeja_recomendar): ni el aviso ni el «Ojo»
--     mandan a «El pago de una factura», que con esa factura dice que no;
--     dicen que lo deje esperando y avise. Prueba: la 181 (cambia).
--   · «DÍMELO» (fn_bandeja_dimelo_guardar): a la frase que solo duda no se
--     le dice «Escribiste que es tuyo» («No me quedó claro si es tuyo o de
--     la empresa: elige tú cuál es.»), y si la IA entendió un aporte y la
--     frase solo duda, también se pregunta (salvo que la frase misma diga
--     que lo presta, lo aporta, lo pone o lo mete: ahí queda listo, como
--     antes). Pruebas: la 161 y la 163 (cambian) y la 24 (una frase).
--   · EL PORQUÉ DE «ES MÍO, NO DE LA EMPRESA» (fn_bandeja_hacer): con menos
--     de 3 letras o números no vale, como los demás porqués. Prueba: la 186.
--   · LO QUE LA BANDEJA LEE (fn_bandeja_leer): su `config` trae
--     `solo_sin_foto`. Prueba: la 187.
--   La 188 no guarda un arreglo: es una caracterización de lo que pasa hoy
--   con un cargo que es la suma de dos gastos sin foto (C-F47, sin hacer).
-- 24-dic-2026 (SEGUNDA REVISIÓN de la entrega única; la misma marca
-- 2026122301: no había llegado a producción). LA REGLA, EN UNA FRASE: un
-- cargo entra solo con un gasto sin foto, o se une solo a él, únicamente si
-- EL BANCO NOMBRA AL PROVEEDOR QUE EL GASTO DICE Y EL MOVIMIENTO ES UNA
-- COMPRA, además de todo lo que ya se pedía. Lo demás se pregunta con un
-- toque, y la tarjeta dice por qué en palabras llanas.
--   · EL NOMBRE SE PRUEBA CON LO QUE SE RECONOCE (fn_bandeja_nombra_palabras
--     y fn_bandeja_nombra_cuadra, sección 7b): detrás del nombre solo valen
--     números, teléfonos, fechas, el estado y una ciudad conocida de él;
--     cualquier otra palabra es parte del nombre. Cambia la lista de palabras
--     malas por una de cosas sabidas. Pruebas: la 127 y la 138.
--   · LOS ÚLTIMOS 4 DE LA TARJETA YA NO RESPALDAN; QUE SEA UNA COMPRA, SÍ
--     (fn_bandeja_no_compra, nueva; fn_bandeja_sin_foto_lote; el cuadre 20,
--     fn_bandeja_solo_de_mas; y lo mismo para unir, fn_bandeja_en_banco).
--     «El banco prueba el pago» solo se dice cuando es verdad. Pruebas: de la
--     189 a la 191. Y contestar un cargo A MANO con la cuenta y la obra de su
--     gasto sin foto lo une a él sin preguntar solo si pasa lo mismo
--     (fn_bandeja_gasto_claro, nueva). Prueba: la 201.
--   · EL DÍA DE LA COMPRA (fn_bandeja_dia_compra, nueva), si el banco lo da:
--     un gasto fechado más de un día después pregunta. Prueba: la 192.
--   · LO QUE LA PUERTA DEL BANCO VA A DECIR, SABIDO DE ANTES (por:
--     recibo_en_libro y otro_recibo_tienda; fn_bandeja_misma_tienda, nueva):
--     la rutina no lo intenta y la tarjeta lo dice. Con un recibo de la misma
--     tienda y otro total, el «Así es» que lo leyó basta (fn_bandeja_hacer,
--     otros_recibos); con uno por el mismo monto no se ofrecen botones: se
--     manda a «Casar otra vez». Pruebas: la 193 y la 194.
--   · LOS TEXTOS: el CO se dice una vez (fn_bandeja_co, nueva: la app lo
--     guarda «CO #3») y a quien no deshizo nada no se le dice «lo deshiciste»
--     (fn_bandeja_lo_deshizo, nueva). Pruebas: la 195 y la 196. (Cierre) Y si
--     el banco nombra a un prestamista, la tarjeta del gasto sin foto dice
--     antes de tocar que va a pedir el porqué (fn_bandeja_sin_foto_rec): el
--     freno ya lo pedía sin avisar. Prueba: la 202.
--   · «ES MÍO» (C-F45): el «otro ingreso» dice que sube lo que gana la
--     empresa y que no es dinero suyo; lo que huele a su vida sin decir «mío»
--     (la renta, su casa, su carro, su familia, «mine», «pesonal») se
--     pregunta (fn_bandeja_frase_mia); y el depósito de un procesador de
--     tarjetas frena aunque ninguna factura case (fn_bandeja_deposito_exacto).
--     Pruebas: de la 197 a la 200, y la 160, la 176 y la 177 (cambian).
--   · LA PRIMERA LECTURA (fn_bandeja_leer) no tarda más que antes: de quién es
--     cada pendiente se mira una vez por texto distinto y no por cargo, y la
--     obra del día, una vez por fecha. Lo que contesta es lo mismo.
--   LO QUE QUEDA DICHO: otro comercio cuyo texto en el banco es exactamente
--   el nombre anotado, y nada más que números, ciudad y estado, no lo
--   distingue nadie.
--   (Tercera revisión del 24-dic, la misma marca.) EL CORTE DE LA LETRA
--   VEINTE solo vale por una cadena si no hay un procesador delante y al
--   nombre le faltan como mucho dos letras (fn_bandeja_nombra_palabras):
--   «APLPAY SQ *CITY ELEC…» o «APLPAY THE HARBOR FR…» entraban solos como la
--   cadena y podían ser otro negocio; lo demás se pregunta. Prueba: la 203. Y
--   LOS TEXTOS que no eran ciertos en todos los casos: la frase de los dos
--   nombres («…y no puedo asegurar que sea el mismo comercio»), el «Ojo» de
--   «Lo deshiciste», el gasto mayor de un comercio que se llama parecido, lo
--   que se promete al arreglar un gasto (204), el renglón de una unión sin
--   archivo o con el gasto anulado (205), el depósito de un procesador que es
--   una devolución o un préstamo (206) y lo repartido entre cuentas (207).
-- Se pega en el SQL Editor de Supabase DESPUÉS de c1…c16 (pide c1, c2, c3, c6 y c8;
-- c10 y lo demás, si están, se usan). No cambia ninguna capa anterior: no
-- toca sus tablas, sus funciones ni sus permisos; todo lo de aquí se llama
-- bandeja_*, fn_bandeja_* y v_bandeja_*.
--
-- QUÉ RESUELVE. La Bandeja de c6 enseñaba, por cada movimiento del banco,
-- un párrafo de contabilidad y una lista larga de botones; Edgar (el dueño:
-- electricista, no contable, con el teléfono) no sabía cuál tocar. Con esta
-- capa cada tarjeta lleva:
--   1. UNA recomendación en palabras llanas y con los montos, y su «Así es».
--   2. Debajo, «¿Qué es? Dímelo con tus palabras»: la frase de Edgar va a la
--      IA (la función de borde «contador», acción «dimelo») con lo que la app
--      ya sabe, y vuelve UNA propuesta de la LISTA CERRADA de abajo, con
--      «Así es» y «No, es otra cosa». Si no la encuentra, dice qué le falta.
--   3. «Más opciones»: la lista de siempre de c6, detrás. (Cuarta vuelta)
--      Sus botones del banco se registran por ESTA capa (la acción «banco»,
--      con la huella de la opción: con sus frenos, su rastro y Proyectos al
--      día); y lo que de verdad se registra por el camino de antes («Según
--      yo», «Otra cosa…») se ANOTA aquí después (fn_bandeja_anotar): sale
--      en «Lo que contestaste estos días», se deshace y se recuerda.
-- Y arriba, POR COMERCIO: una decisión para todos los CARGOS de un mismo
-- comercio (los depósitos se contestan de uno en uno: cada uno paga sus
-- facturas), y lo que llegue después de ese comercio y NO lleve obra puede
-- entrar solo («Registrado solo», con «Deshacer»).
--
-- LAS CUATRO REGLAS QUE NO SE NEGOCIAN
--   · LA IA PROPONE Y NUNCA POSTEA. Lo que contesta se valida aquí contra la
--     lista cerrada, las cuentas, las obras, las facturas y los montos de la
--     base (fn_bandeja_validar) y queda guardado como propuesta. El asiento
--     lo hace una puerta de c6 (o de c10), con sus guardas de siempre, y solo
--     cuando el dueño toca «Así es» (fn_bandeja_aprobar, por la API, con su
--     sesión y su código del teléfono). El texto que Edgar lee lo escribe
--     ESTA capa con los datos ya validados; lo que la IA explica va aparte,
--     marcado como suyo. Lo que la IA diga de «recordarlo» solo deja marcada
--     la casilla: recordar lo decide Edgar.
--   · LO QUE ESCRIBE EL BANCO Y LO QUE ESCRIBE EDGAR SON DATOS, nunca
--     instrucciones: van en el mensaje, no en las instrucciones (tampoco lo
--     ya recordado, que lleva el nombre que escribió el banco), y todo pasa
--     antes por la máscara (fn_bandeja_sin_datos: la de c8 —correos,
--     teléfonos, números de cuenta— y además el número que va detrás de la
--     palabra que dice lo que es —cuenta, tarjeta, ssn…—, una tarjeta
--     escrita en grupos, un SSN o un ITIN, un EIN y un teléfono de siete
--     dígitos; desde la cuarta vuelta, también el teléfono escrito 3 + 7,
--     con barras, de dos en dos o internacional, la cuenta con el banco en
--     medio, la licencia de conducir, y lo que el banco parte en renglones;
--     el nombre de quien paga por Zelle sale de la descripción ya tapada: a
--     veces es un correo). Lo que la IA escribe y Edgar va a leer se guarda
--     sin enlaces, y el nombre de un prestamista que escribió la IA se
--     enseña entre comillas y dicho de quién es.
--   · UN MOTIVO NO SE INVENTA NI SE HEREDA. Las puertas de c6 frenan lo que
--     puede estar dos veces en el libro o va a donde no debe («si de verdad
--     es otra cosa, dilo en el motivo»): para c6, un motivo escrito es «lo
--     leí y aun así». Por eso aquí la puerta se llama SIEMPRE PRIMERO SIN
--     MOTIVO; si frena, la tarjeta enseña lo que dijo, en llano, y solo
--     entonces deja escribir un porqué, que viaja con la huella de ESE freno
--     (fn_bandeja_hacer: «visto»). La frase que Edgar le dijo a la IA no es
--     un motivo; la línea que esta capa escribe en «es mío» (c6 la pide
--     siempre) solo se usa después de ENSAYAR la puerta sin motivo
--     (fn_bandeja_ensayo); y una opción de c6 se registra solo si sigue
--     siendo la que se enseñó (su huella), no la que hoy ocupe su número.
--     Y ESTA CAPA TIENE SU PROPIO FRENO: cuando el banco mismo dice que un
--     depósito lo pone un prestamista, o el propio Edgar, cualquier
--     respuesta que lo trate como dinero de un cliente (el cobro de una
--     factura, un anticipo, un ingreso, el botón del banco que cobra) frena
--     igual, con su huella, venga de la lista, de la IA o de un botón (los
--     botones del banco de «Más opciones» pasan por aquí). (Cuarta vuelta)
--     Y lo que SALE hacia un prestamista es la cuota de un préstamo: frena
--     registrarlo como un gasto, como algo personal o como un pago por
--     trabajo (y no se recuerda así); y el desembolso de un prestamista
--     tampoco entra como «dinero mío» ni como un traspaso sin su porqué.
--     La caja del porqué sale con la frase que Edgar le dijo a la IA solo
--     cuando esa frase contesta al freno (el flojo: «podría ser una parte
--     de una factura», o lo que lleva siempre su línea); en los demás, vacía.
--     (Quinta vuelta) Lo que dentro de la tarjeta nueva NO pasa por esta capa
--     —la propuesta de la IA de antes (c8), «Según yo» y «Otra cosa… →
--     clasificarlo a una cuenta»: los registran c8 y c6 por sus puertas y
--     aquí solo se anotan después— ya no se pinta en un movimiento del que
--     la app sabe de quién es (un prestamista, o Edgar: `sabe`): eso se
--     contesta en la lista, que sí frena. (C-F3, 5-dic: y lo de c8 frena ya
--     en la base, pinte lo que pinte la pantalla: fn_bandeja_freno_c8.) La
--     validación de una opción de c6
--     devuelve además la opción que validó (su puerta y sus argumentos): la
--     pantalla la compara con el botón que Edgar tocó. El depósito casado
--     con un cobro anotado «neto de su comisión» se recomienda solo si lo
--     deposita un procesador de tarjetas y lo que falta es una de sus
--     tarifas (si no, se pregunta), se dice siempre con sus montos, y
--     deshecho no se propone otra vez. Y «Es otro movimiento» (el posible
--     duplicado que no lo es) queda anotado y se dice, en vez de «no se
--     registró».
--   · LA PRIMERA OPCIÓN DEL BANCO NO SE DA POR HECHA (cuarta vuelta). Lo que
--     c6 «ya reconoce» se recomienda solo si su primera opción es la ÚNICA
--     de su puerta que no pide un porqué. Con dos o más igual de válidas (el
--     pago de la tarjeta, con dos tarjetas dadas de alta) se PREGUNTA cuál,
--     con un botón por cada una; una opción «con su motivo» no se recomienda
--     nunca; y un abono en la tarjeta que no dice que es un pago es la
--     devolución de una compra, no «el pago de esta tarjeta».
--   · NADA INSEGURO ENTRA SOLO. Solo entra solo un CARGO de un comercio con
--     una regla que Edgar puso con «que entre solo», de algo personal o de un
--     gasto que NO LLEVA OBRA, hasta el tope de bandeja_config.solo_tope,
--     cuando c6 no tiene nada mejor que decir de él (su motivo es «sin
--     ticket»), no parece un duplicado, y la puerta de c6, HOY y sin motivo,
--     lo acepta. Y «lo SIGUIENTE» es lo que el banco trae DESPUÉS de que
--     Edgar pone la regla (bandeja_memoria.solo_desde): lo que ya esperaba
--     en la Bandeja se propone con lo recordado, no entra solo (C-F31: salvo
--     que Edgar toque «Aplicar a los que esperan» en esa regla: entonces
--     entra, con los mismos controles, como una decisión suya). (20-dic-2026,
--     C-F43: LA ÚNICA EXCEPCIÓN es el cargo que cuadra EXACTO y sin dudas con
--     un gasto que Edgar anotó en Operaciones sin foto: entra solo con la
--     obra y el CO que Edgar escribió en ese gasto —no los deduce la app—, y
--     queda enlazado a él; ver «20-dic-2026», arriba.) Un costo de
--     obra, un depósito, un Zelle, un cheque, un retiro de cajero, la
--     nómina, un traspaso, un préstamo o su cuota (lo que sale hacia un
--     prestamista, lo diga la regla o no: se mira la descripción) NUNCA
--     entran solos por esta capa: solo se proponen. (Los Zelle a la
--     cuadrilla los registra c10 con sus propias reglas, si Edgar las tiene
--     encendidas: «la cuadrilla, sola»; esta capa no los toca.) Lo que Edgar
--     YA contestó no lo cambia nadie más que él: el recibo que llega después
--     de registrar su cargo se pregunta (arriba, de un toque), no se cambia
--     solo. Y deshacer una respuesta apaga «que lo siguiente entre solo» de
--     ese comercio; lo deshecho no se le recomienda otra vez, y puede llevar
--     «y olvida lo que te dije de ese comercio».
--
-- LA LISTA CERRADA (lo que el banco ya sabe registrar; cada una, su puerta):
--   gasto         un gasto o un costo (o, en un cargo, la compra de un
--                 equipo), con su obra si la cuenta la pide
--                 (fn_banco_clasificar). En un depósito es la devolución de
--                 una compra. (C-F30) En un cargo, también REPARTIDO ENTRE
--                 OBRAS (partes: dos o más obras, cada una con su parte,
--                 que suman el cargo al centavo: una línea por obra), y el
--                 material que se queda EN LA BODEGA (13xx), sin obra.
--   personal     un cargo personal pagado desde la empresa: retiro del
--                 accionista, 3200 (fn_banco_clasificar, con la línea de
--                 esta capa, después del ensayo). En un depósito es la
--                 devolución de algo suyo (baja lo retirado), con su línea
--                 escrita.
--   cobro         el cobro de una o varias facturas con saldo en el libro
--                 (entero, una parte, o su retención), con la comisión del
--                 procesador si llegó neto y quien deposita ES un procesador
--                 (fn_banco_cobrar); la factura queda cobrada también en
--                 Proyectos.
--   anticipo      el anticipo de una obra, dinero a cuenta sin aplicarlo a
--                 ninguna factura (fn_banco_cobrar con la obra).
--   prestamo      dinero que entra de un prestamista: deuda, no un cobro
--                 (fn_banco_clasificar a la cuenta del préstamo). (Sexta
--                 vuelta) Y lo de una LÍNEA DE CRÉDITO dada de alta
--                 (fn_bandeja_linea, desde el SQL Editor): su desembolso
--                 sube la deuda de la línea, y su PAGO —el único dinero que
--                 SALE por esta acción— la baja, con los intereses que diga
--                 su estado de cuenta a su gasto (se piden en la tarjeta:
--                 `pide: [p_interes]`; fn_banco_clasificar con una o dos
--                 líneas). Una línea no es un préstamo a plazo: no va en
--                 la tabla prestamos de c6 ni tiene cuotas. (6b) Lo que el
--                 banco escribe de un prestamista que YA tiene algo dado de
--                 alta (un préstamo, una línea) de una forma que no es la
--                 de ninguno NO se registra por esta acción (ni eligiendo
--                 el préstamo en la lista): se avisa, sin «Así es». Y un
--                 monto escrito con coma decimal («61,37») no se lee: se
--                 pide con punto (fn_bandeja_monto_escrito). (C-F2) Ni
--                 con un espacio dentro del número («6 50»): se dice que
--                 no es un monto.
--   aporte        dinero de Edgar a la empresa: préstamo del accionista
--                 (2900) o aportación (3100), con su línea escrita.
--   traspaso      dinero entre cuentas propias, o el pago de la tarjeta
--                 (fn_banco_transferencia).
--   cuadrilla     el pago a alguien de la cuadrilla: lo reparte c10 por sus
--                 horas (fn_jornal_pago). Solo con c10.
--   contratista   el pago a un subcontratista por una obra (5200, con la
--                 obra y, si se sabe, el proveedor).
--   otro_ingreso  otros ingresos (4900) o intereses del banco (4910), con su
--                 línea escrita.
--   banco         una de las opciones que c6 ya propone para ESE movimiento
--                 (casar con lo que ya está en el libro, la cuota de un
--                 préstamo, un cheque devuelto, un duplicado, el recibo que
--                 llegó después…): se llama tal cual la guardó c6, nunca con
--                 argumentos que vengan de fuera, y solo si es la misma que
--                 se enseñó.
--   falta         nada que registrar: dice qué falta.
-- Nada más. Ignorar un movimiento, el use tax, la nómina o un asiento a mano
-- no están en la lista: siguen donde estaban.
--
-- UNA SOLA APP (lo que esta capa conecta con Proyectos)
--   · La factura que Edgar marcó cobrada en Proyectos es la respuesta del
--     depósito que la paga: va primero entre las candidatas. La respuesta
--     tiene que ser ÚNICA entre TODAS las facturas con saldo (no entre las
--     más cercanas): una sola, o el lote de un procesador de tarjetas (hasta
--     4 facturas) con la comisión que ese procesador cobra de verdad,
--     factura a factura (bandeja_config.tarifas: todas las de la lista se
--     prueban siempre, las que Edgar ya confirmó delante; una que no está
--     se apunta solo de un LOTE de dos facturas o más con un tanto por
--     ciento limpio, y se puede olvidar). Una comisión que ninguna tarifa
--     explica no se recomienda («aproximado» cerraba la factura que no
--     era). Con dos respuestas posibles no se recomienda ninguna. Y el
--     cobro que YA estaba anotado y espera su depósito va antes que
--     cualquier factura.
--   · Al registrar un cobro (también por una opción de c6), Proyectos queda
--     al día: la factura sin saldo, cobrada (pagada, cobrada_el); la pagada
--     a cuenta, con su abono; y «Cobrado» de la obra sube lo que haga falta.
--     Deshacer deja Proyectos como dice el libro en ese momento (con dos
--     pagos a cuenta, lo que quede del otro) y le resta a «Cobrado» lo que
--     ese registro le sumó, en lo que la factura deja de estar cobrada (al
--     deshacer el depósito de un cobro que ya estaba anotado, nada: el cobro
--     sigue vivo).
--   · Un depósito de un prestamista (los de la tabla prestamos, por su
--     descriptor o su nombre entero, y las marcas corrientes del oficio) se
--     propone como préstamo ANTES de mirar facturas; el dinero que manda el
--     propio Edgar, como dinero suyo: nunca como el pago de un cliente (y
--     si Edgar contesta que sí lo es, frena: el freno de esta capa).
--   · Un cargo de un comercio de obra, sin recibo, en un día en que la
--     cuadrilla reportó horas en UNA sola obra: se PROPONE esa obra. (C-F29)
--     Solo si ese cargo puede llevarla: no la cuota de un préstamo, lo que se
--     repite cada mes por el mismo monto, lo personal ni un gasto general.
--     (C-F30) Y solo si cabe en esa obra: no un cargo que es más que todo
--     su contrato (o con el que lo gastado pasaría de él, salvo en una obra
--     por tiempo y material).
--   · El recibo subido a una obra sigue casando su cargo con esa obra por c6
--     («primero casar»). Y si el recibo llega DESPUÉS de registrar el cargo
--     aquí, la Bandeja lo enseña arriba con «Es su recibo: cámbialo» (el
--     gasto queda una vez, en la obra del recibo) / «Es otra compra»: se
--     contesta de un toque, y nada se cambia solo (fn_bandeja_recibos solo
--     pide a c6 que lo mire: para c6, un cargo pendiente con un recibo libre
--     de su monto ES el de ese recibo, y lo cambiado solo no tenía vuelta).
--   · El pago a la cuadrilla que repartió c10 se deshace por la puerta de
--     c10 (su reparto queda deshecho).
--
-- LAS CATEGORÍAS EN DOS NIVELES (fn_bandeja_categorias): lo que Edgar ve.
--   Gastos:   Costo de obra · Gastos generales · Otros gastos · Personal
--   Ingresos: Cobro de obra · Otros ingresos · Préstamo o aporte · Entre tus
--             cuentas
-- La cuenta exacta la pone la app (la de la categoría, la de la regla de ese
-- comercio o la que sugiere la descripción del banco) y se puede cambiar en
-- la tarjeta.
--
-- LO QUE SE RECUERDA (bandeja_memoria): por contraparte del banco (el
-- comercio, a quién va o de quién viene un Zelle, quién deposita —nunca el
-- canal del pago ni un procesador de tarjetas, que deposita lo de muchos—),
-- lo que Edgar dijo que es. La próxima vez SE PROPONE con eso; entra solo
-- únicamente lo del párrafo «nada inseguro». Una regla nunca fija una obra:
-- la obra se propone cada vez (la del día de la cuadrilla) o se pregunta.
-- Un ayuntamiento o un condado cobran cosas distintas con el mismo nombre
-- (la luz, un permiso): son contrapartes distintas. Y lo recordado de un
-- comercio no se aplica (ni entra solo) cuando la descripción de ahora
-- sugiere otra cosa que la de cuando Edgar lo dijo.
--
-- CON LA BANDEJA LLENA (tercera vuelta). La API corta cada llamada a los 8
-- segundos y producción va unas diez veces más despacio que el banco de
-- pruebas. Por eso:
--   · fn_bandeja_leer recomienda POR UNIDADES (un grupo de cargos, entero;
--     lo demás, de uno en uno) y por reloj (2.5 s de fábrica): lo que no dio
--     tiempo vuelve en «faltan», con su tarjeta «pensando», y la pantalla lo
--     pide otra vez con {ids} (solo lo pedido se mira). Siempre al menos una
--     unidad por llamada: avanza.
--   · decidir un grupo, deshacer una tanda y la rutina que registra sola
--     cortan por su reloj (3 s) y dicen «sigue»; la pantalla llama otra vez.
--   · nada de expresiones regulares en lo que se hace por cada tarjeta
--     (Postgres guarda compiladas solo 32: con más, se recompilaban todas
--     en cada movimiento).
-- Lo mide pruebas/conta/c17-volumen.sh con 400 y con 1,000 pendientes.
--
-- CÓMO ESTÁ HECHA
--   · Lo determinista (leer, recomendar, hacer, deshacer, decidir por grupo,
--     registrar solo) son funciones SECURITY INVOKER que la pantalla llama
--     por la API como el dueño (como c10): cada una empieza por
--     fn_bandeja_exigir_dueno(), y las tablas se escriben solo con la marca
--     de la transacción (mx_bandeja.escribe), que ponen estas funciones.
--     Ninguna función es SECURITY DEFINER.
--   · Lo de la IA (fn_bandeja_dimelo_contexto y fn_bandeja_dimelo_guardar)
--     lo llama solo la función de borde, conectada como postgres (como c8:
--     fn_contador_exigir); no está en la API. Su gasto se anota donde el de
--     c8 (acción «contador_dimelo») y cuenta contra el mismo tope del mes.
--   · La tarea sin pantalla (fn_bandeja_solo_programado, pg_cron 11:18 y
--     20:54 UTC: después del jornal de c10 y antes de la IA de c8) corre la
--     rutina en nombre del dueño que la encendió, como la de c10.
--   · Lo que deja abierto de c8 (su propuesta pendiente para un cargo que ya
--     se registró) se devuelve (propuestas_ia) para que la pantalla lo cierre
--     por la función de borde; la tarea lo cierra por la puerta de c8.
--
-- AL PEGAR: MX000 sin tocar nada si falta algo; se puede volver a pegar (no
-- pisa la configuración ni lo recordado). La última sentencia es
-- «select * from fn_bandeja_pegado();»: todas sus filas dicen «ok».
-- Sus pruebas: docs/conta/c17-pruebas.sql.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. Las guardas, y lo que este archivo da por hecho (MX000 sin tocar nada)
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_precondiciones() returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_falta text[] := '{}';
  v_x     text;
  c_tablas constant text[] := array['bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos'];
  c_vistas constant text[] := array['v_bandeja_control'];
begin
  foreach v_x in array array['es_dueno()', 'fn_desde_editor()', 'fn_fecha_miami(timestamptz)',
                             'fn_banco_clasificar(uuid,jsonb,text)', 'fn_banco_cobrar(uuid,jsonb,text)',
                             'fn_banco_transferencia(uuid,text,text)', 'fn_banco_descasar(uuid,text)', 'fn_banco_casar(uuid)',
                             'fn_cobro_anular(uuid,text)',
                             'fn_banco_dice_nomina(text,text)', 'fn_contador_exigir()', 'fn_contador_cfg()',
                             'fn_contador_sin_datos(text)', 'fn_contador_sin_datos_norm(text,text,text)',
                             'fn_contador_sin_datos_jsonb(jsonb)', 'fn_contador_tope()',
                             -- (23-dic, C-F44) lo de c3 y de c6 con que un gasto se une a su cargo ya registrado
                             'fn_puentes_en_banco_igual(bigint,uuid)', 'fn_puentes_en_banco_sello(puente_en_banco)',
                             'fn_banco_casar_con(uuid,jsonb,text)', 'fn_banco_duplicado(uuid,boolean,text)',
                             'fn_puente_version()', 'fn_banco_version()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_falta := v_falta || v_x;
    end if;
  end loop;
  foreach v_x in array array['cuentas', 'periodos', 'asientos', 'asiento_lineas', 'perfiles', 'proyectos', 'facturas', 'recibos',
                             'horas', 'movimientos_banco', 'banco_casados', 'prestamos', 'tarjetas', 'puente_cuentas',
                             'contador_config', 'contador_propuestas', 'contador_reglas', 'asistente_uso', 'v_banco_bandeja',
                             'facturas_cobro', 'v_contador_cuentas', 'puente_documentos', 'puente_en_banco', 'conciliaciones'] loop
    if to_regclass('public.' || v_x) is null then
      v_falta := v_falta || v_x;
    end if;
  end loop;
  if cardinality(v_falta) > 0 then
    return format('c17 se pega después de c1, c2, c3, c6 y c8 (y de las demás capas si se usan), con las tablas de la app: falta %s.',
                  array_to_string(v_falta, ', '));
  end if;
  -- (23-dic, C-F44) los puentes y el banco de hoy: la tabla del enlace y la puerta que la escribe son suyas
  if fn_puente_version() < 2026122301 or fn_banco_version() < 2026122301 then
    return format('c17 pide los puentes y el banco del 23-dic-2026 (c3-puentes.sql y c6-banco.sql con la marca 2026122301 o mayor; '
                  'aquí están la %s y la %s): pégalos antes, en ese orden.', fn_puente_version(), fn_banco_version());
  end if;
  -- Las columnas de otras capas y de la app que esta capa lee por su nombre.
  select string_agg(x.t || '.' || x.c, ', ' order by x.t, x.c) into v_x
    from (values ('movimientos_banco', 'desc_norm'), ('movimientos_banco', 'propuesta'), ('movimientos_banco', 'estado'),
                 ('movimientos_banco', 'posible_duplicado_de'), ('movimientos_banco', 'duplicado'), ('movimientos_banco', 'asiento_id'),
                 ('movimientos_banco', 'tipo_banco'), ('movimientos_banco', 'cheque'), ('movimientos_banco', 'fecha_transaccion'),
                 ('facturas', 'pagada'), ('facturas', 'cobrada_el'), ('facturas', 'metodo_cobro'), ('facturas', 'estado'),
                 ('facturas_cobro', 'saldo_cxc'), ('facturas_cobro', 'saldo_retencion'), ('facturas_cobro', 'saldo_libro'),
                 ('proyectos', 'nombre'), ('proyectos', 'cliente'), ('proyectos', 'estado'),
                 ('horas', 'fecha'), ('horas', 'proyecto_id'), ('horas', 'horas'),
                 ('prestamos', 'prestamista'), ('prestamos', 'descriptor'), ('prestamos', 'cuenta'), ('prestamos', 'estado'),
                 ('tarjetas', 'cuenta'), ('tarjetas', 'activa'), ('tarjetas', 'ultimos4'), ('perfiles', 'rol'), ('perfiles', 'activo'),
                 ('perfiles', 'nombre'), ('recibos', 'contabilizado_en'), ('facturas', 'cobrado'),
                 ('cuentas', 'tipo'), ('cuentas', 'regla_obra'), ('cuentas', 'imputable'), ('cuentas', 'nombre_en'),
                 ('contador_propuestas', 'movimiento_id'), ('contador_propuestas', 'estado'), ('contador_config', 'modelo'),
                 ('asistente_uso', 'accion'), ('asistente_uso', 'costo_centavos')) as x(t, c)
   where not exists (select 1 from information_schema.columns k
                      where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_x is not null then
    return format('faltan columnas que esta capa lee: %s. ¿Es la base de la app, con c3, c6 y c8 pegados?', v_x);
  end if;
  -- Una tabla con el nombre de las de c17 que no sea de c17: se para antes de
  -- tocar nada.
  foreach v_x in array array['bandeja_config:solo_tope', 'bandeja_memoria:clave', 'bandeja_dimelo:frase', 'bandeja_hechos:fuente'] loop
    if to_regclass('public.' || split_part(v_x, ':', 1)) is not null
       and not exists (select 1 from information_schema.columns
                        where table_schema = 'public' and table_name = split_part(v_x, ':', 1) and column_name = split_part(v_x, ':', 2)) then
      return format('la tabla %s ya existe en esta base y no es la de c17 (no tiene la columna %s): otra cosa usa ese nombre. No la '
                    'toco; avisa antes de seguir.', split_part(v_x, ':', 1), split_part(v_x, ':', 2));
    end if;
  end loop;
  -- Una vista o una función con nombre de c17 que no sea de c17: «create or
  -- replace» la pisaría sin avisar.
  select string_agg(x.que, ', ' order by x.que) into v_x
    from (select 'la vista ' || c.relname as que
            from pg_class c
           where c.relnamespace = 'public'::regnamespace and c.relkind in ('v', 'm') and c.relname = any (c_vistas)
             and coalesce(obj_description(c.oid, 'pg_class'), '') not like 'c17: %'
          union all
          select 'la función ' || p.oid::regprocedure::text
            from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
             and coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c17: %') x;
  if v_x is not null then
    return format('ya hay en esta base, con nombre de c17 y sin ser de c17: %s. No lo piso; avisa antes de seguir.', v_x);
  end if;
  if not fn_desde_editor() then
    return 'Pégalo en el SQL Editor de Supabase: desde la app no se instala nada.';
  end if;
  if not exists (select 1 from perfiles p where p.rol = 'dueno' and coalesce(p.activo, true)) then
    return 'no hay un dueño activo en perfiles: la Bandeja la contesta el dueño.';
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_precondiciones() from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_precondiciones() is 'c17: lo que falta para pegar c17-bandeja.sql (nulo = nada).';

do $$
declare
  v text;
begin
  v := public.fn_bandeja_precondiciones();
  if v is not null then
    raise exception using errcode = 'MX000',
      message = 'c17-bandeja NO se aplicó, no se tocó nada: ' || v,
      hint    = 'El orden de pegado es c1 … c16 y después este archivo (docs/conta/PEGAR-21NOV.md).';
  end if;
end $$;

-- La marca de la versión pegada (la pantalla y las pruebas la leen).
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026122301::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

-- ¿Quién llama por la API? Solo el dueño (es_dueno). El SQL Editor pasa.
create or replace function public.fn_bandeja_exigir_dueno() returns void
language plpgsql stable
set search_path = public, pg_temp
as $$
begin
  if current_user in ('authenticated', 'anon') and not coalesce(es_dueno(), false) then
    raise exception using errcode = '42501',
      message = 'La Bandeja de Contabilidad la ve y la contesta solo Edgar (el dueño).';
  end if;
end $$;
revoke execute on function public.fn_bandeja_exigir_dueno() from public, anon, service_role;
grant  execute on function public.fn_bandeja_exigir_dueno() to authenticated;
comment on function public.fn_bandeja_exigir_dueno() is 'c17: la guarda de lo que llama la pantalla: por la API solo el dueño (es_dueno); el SQL Editor pasa.';

-- Lo que registra o recuerda algo lo dice ALGUIEN: queda escrito quién. El
-- SQL Editor a secas (sin sesión) no; la tarea de pg_cron fija al dueño.
create or replace function public.fn_bandeja_quien() returns uuid
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v uuid := auth.uid();
begin
  perform fn_bandeja_exigir_dueno();
  if v is null or not exists (select 1 from perfiles p where p.id = v and p.rol = 'dueno' and coalesce(p.activo, true)) then
    raise exception using errcode = '42501',
      message = 'Esto lo hace el dueño con su sesión (queda escrito quién): desde el SQL Editor a secas, no.';
  end if;
  return v;
end $$;
revoke execute on function public.fn_bandeja_quien() from public, anon, service_role;
grant  execute on function public.fn_bandeja_quien() to authenticated;
comment on function public.fn_bandeja_quien() is 'c17: el dueño con sesión que registra, recuerda o deshace (auth.uid); sin sesión de dueño, 42501.';


-- ---------------------------------------------------------------------
-- 1. Las tablas (nacen cerradas: solo el dueño lee; se escriben solo por
--    las funciones de aquí, con la marca de la transacción). Sin llaves
--    foráneas a las tablas de c6 ni de la app: no se les cuelga nada que
--    cambie cómo se borran (lo que quede suelto lo dice el control).
-- ---------------------------------------------------------------------
-- La configuración: una sola fila. solo: lo de «entra solo», encendido de
-- fábrica (sin reglas con «que entre solo» no entra nada). solo_tope: el
-- cargo más grande que entra solo. dimelo: la caja «Dímelo con tus
-- palabras»; su esfuerzo (el de c8 es «low» para clasificar en ráfaga; aquí
-- es UNA llamada que tiene que entender una frase: «medium»).
create table if not exists public.bandeja_config (
  id               int           primary key,
  solo             boolean       not null default true,
  solo_tope        numeric(14,2) not null default 500.00,
  solo_por         uuid,
  solo_el          timestamptz,
  solo_ultimo      jsonb,
  dimelo           boolean       not null default true,
  dimelo_effort    text          not null default 'medium',
  actualizado      timestamptz   not null default now(),
  actualizado_por  uuid,
  constraint bandeja_config_una    check (id = 1),
  constraint bandeja_config_tope   check (solo_tope between 0 and 5000),
  constraint bandeja_config_effort check (dimelo_effort in ('low', 'medium', 'high'))
);
comment on table public.bandeja_config is 'c17: la configuración de la Bandeja nueva (una fila): si lo que tiene regla «que entre solo» entra solo (solo), hasta qué monto (solo_tope), quién lo encendió y cómo fue la última corrida de la tarea (solo_ultimo), y la caja «Dímelo con tus palabras» (dimelo, dimelo_effort).';

-- LO QUE EDGAR YA DIJO de una contraparte del banco (el comercio, a quién
-- va o de quién viene un Zelle, quién deposita). clave: la de
-- fn_bandeja_contraparte («C:HOME DEPOT», «Z>:ZZ JUAN», «D:ZZ ALFA LLC»).
-- accion + datos: la plantilla de la lista cerrada (sin obra fija ni
-- factura: eso se resuelve con cada movimiento). solo: que entre solo lo que
-- llegue después (solo un comercio, y solo algo personal o un gasto que NO
-- lleva obra: lo comprueba fn_bandeja_recordar). No se borra: se da de baja
-- (activa = false).
create table if not exists public.bandeja_memoria (
  clave         text        primary key,
  nombre        text        not null,
  clase         text        not null,
  accion        text        not null,
  datos         jsonb       not null default '{}'::jsonb,
  texto         text        not null,
  solo          boolean     not null default false,
  activa        boolean     not null default true,
  origen        text        not null default 'tarjeta',
  veces         int         not null default 0,
  ultima_vez    timestamptz,
  creada_por    uuid,
  creada_el     timestamptz not null default now(),
  cambiada_por  uuid,
  cambiada_el   timestamptz,
  constraint bandeja_memoria_clase  check (clase in ('comercio', 'zelle_a', 'zelle_de', 'deposito', 'procesador')),
  constraint bandeja_memoria_accion check (accion in ('gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso',
                                                      'cuadrilla', 'contratista', 'otro_ingreso')),
  constraint bandeja_memoria_origen check (origen in ('tarjeta', 'grupo', 'dimelo')),
  constraint bandeja_memoria_solo   check (not solo or (clase = 'comercio' and accion in ('gasto', 'personal') and not (datos ? 'obra')))
);
comment on table public.bandeja_memoria is 'c17: lo que Edgar ya dijo de una contraparte del banco (el comercio, el destinatario o el remitente de un Zelle, quien deposita): la acción de la lista cerrada y sus datos (sin obra fija ni factura). La próxima vez se propone con eso; «solo» (que entre solo) únicamente un comercio con algo personal o con un gasto que no lleva obra.';

-- LAS PROPUESTAS DEL «DÍMELO» (la traza de la IA): lo que Edgar escribió
-- (tapado), lo que se le dio a la IA (entrada, tapada) y lo que contestó
-- (salida, cruda), con qué modelo, esfuerzo y versión de las instrucciones;
-- la acción YA VALIDADA (accion, datos) y el texto que Edgar leyó; y cómo
-- acabó. «sin_propuesta»: la IA no la encontró o la base no la aceptó
-- (falta dice por qué).
create table if not exists public.bandeja_dimelo (
  id               uuid        primary key default gen_random_uuid(),
  movimiento_id    uuid        not null,
  frase            text        not null,
  grupo            boolean     not null default false,
  modelo           text,
  effort           text,
  prompt_version   text,
  entrada          jsonb,
  salida           jsonb,
  accion           text,
  datos            jsonb,
  texto            text,
  porque           text,
  falta            text,
  recordar         boolean     not null default false,
  estado           text        not null default 'pendiente',
  centavos         int         not null default 0,
  uso              jsonb,
  pedido_por       uuid,
  creado_el        timestamptz not null default now(),
  resuelto_por     uuid,
  resuelto_el      timestamptz,
  resuelto_motivo  text,
  hecho_id         uuid,
  constraint bandeja_dimelo_estado check (estado in ('pendiente', 'aprobada', 'rechazada', 'caducada', 'sin_propuesta')),
  constraint bandeja_dimelo_accion check (estado = 'sin_propuesta' or (accion is not null and datos is not null and texto is not null))
);
create index if not exists bandeja_dimelo_mov_idx on public.bandeja_dimelo (movimiento_id, creado_el desc);
create unique index if not exists bandeja_dimelo_una_idx on public.bandeja_dimelo (movimiento_id) where estado = 'pendiente';
comment on table public.bandeja_dimelo is 'c17: las propuestas de «Dímelo con tus palabras»: la frase de Edgar y lo que se le dio a la IA (tapados), su respuesta cruda, el sello (modelo, esfuerzo, versión), la acción de la lista cerrada ya validada por la base, el texto que Edgar leyó y cómo acabó. Una pendiente por movimiento. La IA nunca postea: aprobar es fn_bandeja_aprobar, del dueño.';

-- LO QUE LA BANDEJA NUEVA REGISTRÓ (el rastro): cada «Así es» de una
-- recomendación, de un «Dímelo» o de un grupo, y cada cosa que entró sola.
-- solo = entró sin que nadie la tocara (por una regla de Edgar). Deshacer
-- (fn_bandeja_deshacer) lo marca; lo deshecho no vuelve a entrar solo.
create table if not exists public.bandeja_hechos (
  id               uuid          primary key default gen_random_uuid(),
  movimiento_id    uuid          not null,
  accion           text          not null,
  datos            jsonb         not null default '{}'::jsonb,
  texto            text          not null,
  fuente           text          not null,
  solo             boolean       not null default false,
  memoria_clave    text,
  dimelo_id        uuid,
  monto            numeric(14,2) not null,
  asiento_id       uuid,
  corrio           text          not null default 'pantalla',
  por              uuid,
  el               timestamptz   not null default now(),
  deshecho_el      timestamptz,
  deshecho_por     uuid,
  deshecho_motivo  text,
  constraint bandeja_hechos_fuente check (fuente in ('recomendacion', 'dimelo', 'grupo', 'solo', 'mas')),
  constraint bandeja_hechos_solo   check (solo = (fuente = 'solo')),
  constraint bandeja_hechos_corrio check (corrio in ('pantalla', 'rutina'))
);
create index if not exists bandeja_hechos_mov_idx on public.bandeja_hechos (movimiento_id, el desc);
create index if not exists bandeja_hechos_solo_idx on public.bandeja_hechos (el desc) where solo;
comment on table public.bandeja_hechos is 'c17: lo que la Bandeja nueva registró: el movimiento, la acción de la lista cerrada y sus datos (o «mano»: lo que Edgar registró por el camino de antes dentro de «Más opciones» y quedó anotado), el texto llano, de dónde vino (recomendación, dímelo, grupo, solo, más opciones), quién y cuándo, su asiento, y si se deshizo (con su motivo). Lo que entró solo (solo = true) es «Registrado solo».';
-- (21-nov, segunda vuelta) Lo que se añade a las tablas de arriba; con «if not
-- exists»: volver a pegar no pisa nada.
--   bandeja_config.tarifas   lo que se queda cada procesador de tarjetas por
--     cada cobro: [{proc, pct, fijo, tope?}]. Con ellas se reconoce el LOTE de
--     un procesador (qué facturas junta un depósito neto de comisiones) al
--     centavo, factura a factura, y no «lo que quepa hasta un 3.5 %». Las de
--     fábrica son las públicas de cada uno; la que no esté se aprende del
--     primer lote que Edgar confirme (origen «aprendida»).
--   bandeja_hechos.tanda     la decisión de grupo a la que pertenece un
--     registro («Así es para los 25»): se deshace entera, con un solo motivo.
alter table public.bandeja_config add column if not exists tarifas jsonb not null default '[
  {"proc": "INTUIT", "pct": 2.99, "fijo": 0},    {"proc": "INTUIT", "pct": 2.5, "fijo": 0},
  {"proc": "INTUIT", "pct": 3.5, "fijo": 0},     {"proc": "INTUIT", "pct": 1, "fijo": 0},
  {"proc": "INTUIT", "pct": 1, "fijo": 0, "tope": 15},
  {"proc": "INTUIT", "pct": 2.9, "fijo": 0.25},  {"proc": "INTUIT", "pct": 2.4, "fijo": 0.25},
  {"proc": "INTUIT", "pct": 3.4, "fijo": 0.25},
  {"proc": "STRIPE", "pct": 2.9, "fijo": 0.30},  {"proc": "STRIPE", "pct": 0.8, "fijo": 0, "tope": 5},
  {"proc": "SQUARE", "pct": 2.6, "fijo": 0.15},  {"proc": "SQUARE", "pct": 2.6, "fijo": 0.10},
  {"proc": "SQUARE", "pct": 2.9, "fijo": 0.30},  {"proc": "SQUARE", "pct": 3.3, "fijo": 0.30},
  {"proc": "SQUARE", "pct": 3.5, "fijo": 0.15},
  {"proc": "PAYPAL", "pct": 3.49, "fijo": 0.49}, {"proc": "PAYPAL", "pct": 2.99, "fijo": 0.49},
  {"proc": "CLOVER", "pct": 2.6, "fijo": 0.10},  {"proc": "CLOVER", "pct": 3.5, "fijo": 0.10}]'::jsonb;
alter table public.bandeja_hechos add column if not exists tanda uuid;
create index if not exists bandeja_hechos_tanda_idx on public.bandeja_hechos (tanda) where tanda is not null;
-- (21-nov, tercera vuelta)
--   bandeja_memoria.sugerida   lo que SUGERÍA la descripción del banco del
--     movimiento con que Edgar enseñó esa regla («gasto|6110»; nulo: nada). Lo
--     recordado vale para lo que el banco describe como entonces: si la
--     descripción de ahora sugiere OTRA cosa que la de entonces (la factura de
--     la luz y el permiso de obra de una misma ciudad, que comparten nombre),
--     lo recordado no se aplica ni entra solo: se propone por la descripción.
alter table public.bandeja_memoria add column if not exists sugerida text;
--   bandeja_memoria.privado    el nombre de esa contraparte sale de un CORREO
--     (un Zelle a o de «alguien@…»): es de aquí, para reconocer su próximo
--     movimiento, pero no va a la IA (lo ya enseñado se le manda sin él).
alter table public.bandeja_memoria add column if not exists privado boolean not null default false;
-- (22-nov, cuarta vuelta)
--   bandeja_memoria.solo_desde   desde cuándo «entra solo» lo de esa
--     contraparte (el reloj de verdad, no el de la transacción). «Que lo
--     SIGUIENTE entre solo» es lo que el banco traiga DESPUÉS: los cargos de
--     ese comercio que ya esperaban en la Bandeja cuando Edgar puso la regla
--     contestando UNA tarjeta no entran solos (antes entraban en la siguiente
--     pasada sin su «Así es»): se proponen con lo recordado.
alter table public.bandeja_memoria add column if not exists solo_desde timestamptz;
-- (22-nov, sexta vuelta)
--   bandeja_config.lineas   LAS LÍNEAS DE CRÉDITO de la empresa: [{nombre,
--     descriptor, cuenta, cuenta_interes, activa}]. Una línea no es un
--     préstamo a plazo (no tiene cuota fija ni tabla: se saca y se devuelve),
--     así que no va en la tabla prestamos de c6; y el banco no escribe su
--     número: se reconoce por CÓMO ESCRIBE EL BANCO sus movimientos
--     (descriptor: una expresión regular sobre la descripción normalizada).
--     Se da de alta desde el SQL Editor (fn_bandeja_linea).
alter table public.bandeja_config add column if not exists lineas jsonb not null default '[]'::jsonb;
-- (20-dic-2026, C-F43)
--   bandeja_config.solo_sin_foto   que el cargo que cuadra EXACTO con un gasto
--     de Operaciones sin foto, y es el único (fn_bandeja_sin_foto: unico),
--     entre solo con la obra de ese gasto. De fábrica sí; vale solo con lo de
--     «entra solo» encendido (solo). Se apaga con fn_bandeja_config
--     ({"solo_sin_foto": false}): entonces esos cargos se proponen, con su
--     «Así es».
alter table public.bandeja_config add column if not exists solo_sin_foto boolean not null default true;
do $$
begin
  -- (las reglas «que entre solo» de una vuelta anterior: desde que se pusieron)
  if exists (select 1 from public.bandeja_memoria where solo and solo_desde is null) then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update public.bandeja_memoria set solo_desde = coalesce(cambiada_el, creada_el) where solo and solo_desde is null;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
end $$;
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'bandeja_config_tarifas' and conrelid = 'public.bandeja_config'::regclass) then
    alter table public.bandeja_config add constraint bandeja_config_tarifas check (jsonb_typeof(tarifas) = 'array');
  end if;
  if not exists (select 1 from pg_constraint where conname = 'bandeja_config_lineas' and conrelid = 'public.bandeja_config'::regclass) then
    alter table public.bandeja_config add constraint bandeja_config_lineas check (jsonb_typeof(lineas) = 'array');
  end if;
  -- una regla «que entre solo» NO lleva obra (apartado 12): lo que hubiera de antes deja de entrar solo, y la tabla lo impide
  if exists (select 1 from pg_constraint where conname = 'bandeja_memoria_solo' and conrelid = 'public.bandeja_memoria'::regclass
                and pg_get_constraintdef(oid) not like '%obra%') then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update public.bandeja_memoria set solo = false where solo and datos ? 'obra';
    perform set_config('mx_bandeja.escribe', '', true);
    alter table public.bandeja_memoria drop constraint bandeja_memoria_solo;
    alter table public.bandeja_memoria add constraint bandeja_memoria_solo
      check (not solo or (clase = 'comercio' and accion in ('gasto', 'personal') and not (datos ? 'obra')));
  end if;
end $$;


-- ---------------------------------------------------------------------
-- 2. La guarda de las tablas (la de c10, en su forma): se escriben solo con
--    la marca de la transacción (mx_bandeja.escribe = el nombre de la
--    tabla). Lo que es rastro no se borra ni se reescribe.
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_guarda()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_marca text := coalesce(current_setting('mx_bandeja.escribe', true), '');
  c_dim   constant text[] := array['estado', 'resuelto_por', 'resuelto_el', 'resuelto_motivo', 'hecho_id'];
  c_hec   constant text[] := array['deshecho_el', 'deshecho_por', 'deshecho_motivo'];
begin
  if tg_op = 'TRUNCATE' then
    raise exception using errcode = 'MX003', message = format('%s no se trunca: es rastro de la Bandeja.', tg_table_name);
  end if;
  if tg_op = 'DELETE' then
    raise exception using errcode = 'MX003',
      message = format('%s no se borra: %s', tg_table_name,
                       case tg_table_name
                         when 'bandeja_config' then 'es la configuración (una fila); se cambia con fn_bandeja_config.'
                         when 'bandeja_memoria' then 'lo recordado se da de baja (fn_bandeja_memoria con activa = false) y queda.'
                         when 'bandeja_dimelo' then 'es la traza de lo que se le pidió a la IA.'
                         else 'lo registrado se deshace con su motivo (fn_bandeja_deshacer) y queda.' end);
  end if;
  if v_marca <> tg_table_name then
    raise exception using errcode = 'MX003',
      message = format('%s se escribe solo desde las funciones de la Bandeja, no a mano.', tg_table_name);
  end if;
  if tg_op = 'UPDATE' then
    if tg_table_name = 'bandeja_hechos' then
      if (to_jsonb(old)->>'deshecho_el') is not null or (to_jsonb(new)->>'deshecho_el') is null
         or (to_jsonb(new) - c_hec) is distinct from (to_jsonb(old) - c_hec) then
        raise exception using errcode = 'MX003', message = 'Lo registrado no se edita: se deshace con su motivo, una vez.';
      end if;
    elsif tg_table_name = 'bandeja_dimelo' then
      if (to_jsonb(old)->>'estado') <> 'pendiente' or (to_jsonb(new)->>'estado') = 'pendiente'
         or (to_jsonb(new) - c_dim) is distinct from (to_jsonb(old) - c_dim) then
        raise exception using errcode = 'MX003', message = 'Una propuesta del «Dímelo» no se edita: se aprueba, se rechaza o caduca, una vez.';
      end if;
    elsif tg_table_name = 'bandeja_memoria' and (to_jsonb(new)->>'clave') is distinct from (to_jsonb(old)->>'clave') then
      raise exception using errcode = 'MX003', message = 'Lo recordado de una contraparte no cambia de contraparte.';
    end if;
  end if;
  return new;
end $$;
revoke execute on function public.fn_bandeja_guarda() from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_guarda() is 'c17: la guarda de las tablas de c17: se escriben solo con la marca de la transacción (mx_bandeja.escribe) que ponen sus funciones; lo registrado solo pasa a deshecho y una propuesta solo se resuelve, una vez; nada se borra.';

do $$
declare
  t text;
begin
  foreach t in array array['bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos'] loop
    execute format('create or replace trigger trg_%s_guarda before insert or update or delete on public.%I '
                   'for each row execute function public.fn_bandeja_guarda()', t, t);
    execute format('create or replace trigger trg_%s_sin_truncate before truncate on public.%I '
                   'for each statement execute function public.fn_bandeja_guarda()', t, t);
  end loop;
end $$;


-- ---------------------------------------------------------------------
-- 3. Los permisos: RLS, «solo el dueño lee», y la policy de escritura del
--    dueño donde escribe una función INVOKER (con la guarda delante: la
--    policy dice quién, la marca dice por dónde). anon y service_role, nada.
-- ---------------------------------------------------------------------
do $$
declare
  t text;
  p record;
begin
  foreach t in array array['bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated, service_role', t);
    for p in select pl.policyname from pg_policies pl where pl.schemaname = 'public' and pl.tablename = t loop
      execute format('drop policy %I on public.%I', p.policyname, t);
    end loop;
    execute format('create policy %I on public.%I for select to authenticated using ((select es_dueno()))', t || '_dueno', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('create policy %I on public.%I for update to authenticated using ((select es_dueno())) with check ((select es_dueno()))',
                   t || '_dueno_edita', t);
    execute format('grant update on public.%I to authenticated', t);
  end loop;
  foreach t in array array['bandeja_memoria', 'bandeja_hechos'] loop
    execute format('create policy %I on public.%I for insert to authenticated with check ((select es_dueno()))',
                   t || '_dueno_anade', t);
    execute format('grant insert on public.%I to authenticated', t);
  end loop;
end $$;

-- La fila de la configuración (con la marca): al volver a pegar no se pisa.
do $$
begin
  if not exists (select 1 from public.bandeja_config where id = 1) then
    perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
    insert into public.bandeja_config (id) values (1);
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
end $$;


-- ---------------------------------------------------------------------
-- 4. Lo común: dinero y fechas en llano, y los textos de c6 sin jerga.
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_usd(p numeric) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when p is null then '$?'
              when p < 0 then '−$' || to_char(abs(p), 'FM999,999,999,990.00')
              else '$' || to_char(p, 'FM999,999,999,990.00') end
$$;
revoke execute on function public.fn_bandeja_usd(numeric) from public, anon, service_role;
grant  execute on function public.fn_bandeja_usd(numeric) to authenticated;
comment on function public.fn_bandeja_usd(numeric) is 'c17: dinero en texto: $1,234.50.';

create or replace function public.fn_bandeja_dia(p date) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when p is null then '' else
    extract(day from p)::int || ' ' ||
    (array['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'])[extract(month from p)::int] end
$$;
revoke execute on function public.fn_bandeja_dia(date) from public, anon, service_role;
grant  execute on function public.fn_bandeja_dia(date) to authenticated;
comment on function public.fn_bandeja_dia(date) is 'c17: una fecha en llano: 5 nov.';

-- Un texto de c6 (una opción, un aviso) sin jerga: sin nombres de funciones
-- ni sus ejemplos entre paréntesis, sin nombres de argumentos («(p_notas)»)
-- ni códigos sueltos entre paréntesis («(categoria_borrador)», «(1050)»),
-- sin «· 6130» detrás de una cuenta ni «(con su motivo)». Lo que queda es
-- lo que Edgar puede leer.
create or replace function public.fn_bandeja_llano(p text) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select nullif(btrim(regexp_replace(
           regexp_replace(
             regexp_replace(
               regexp_replace(
                 regexp_replace(
                   regexp_replace(
                     regexp_replace(
                       regexp_replace(coalesce(p, ''), '\s*\([^()]*(fn_|puentes_bandeja|\{"|select |\mp_[a-z_]+)[^()]*\)', '', 'g'),
                       '\s*\((con su motivo( escrito)?|[a-z]+(_[a-z0-9]+)+)\)', '', 'g'),
                     '\s*\([0-9]{4}(-[0-9]{4})?(\s*(/|,|y|o)\s*[0-9]{4}(-[0-9]{4})?)*(,[^()]*)?\)', '', 'g'),
                   '\s*·\s*[0-9]{4}(-[0-9]{4})?\M', '', 'g'),
                 '\mfn_[a-z0-9_]+\M', 'la app', 'g'),
               'dilo en (el motivo|las notas)|di por qué en las notas', 'escribe por qué', 'g'),
             'la bandeja de los puentes', 'la lista de recibos por completar', 'g'),
           '\s{2,}', ' ', 'g')), '')
$$;
revoke execute on function public.fn_bandeja_llano(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_llano(text) to authenticated;
comment on function public.fn_bandeja_llano(text) is 'c17: un texto de c6 sin jerga (nombres de funciones y de argumentos, códigos entre paréntesis o detrás de una cuenta, «con su motivo»).';

-- (23-dic-2026, C-F44, C1) QUÉ LE FALTA A UN RECIBO QUE ESPERA, Y DÓNDE SE
-- ARREGLA. La tarjeta y el freno decían siempre «le falta un dato», sin
-- decir cuál ni dónde se pone; lo que c3 escribe de cada recibo (su código y
-- su motivo) habla del SQL Editor y no sirve tal cual. Aquí cada código de c3
-- (y, donde hace falta, el arranque de su motivo) tiene su frase para Edgar:
-- «qué falta. Dónde se arregla.». Sin motivo (el freno de c6 solo escribe el
-- código) dice lo que se sabe por el código. Un código que no se conoce: «le
-- falta un dato. Míralo en Operaciones.». Solo mira el texto.
create or replace function public.fn_bandeja_falta_llano(p_codigo text, p_motivo text default null) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case
    when x.c = 'sin_foto' then 'no le falta nada: lo anotaste sin foto.'
    when x.c = 'sin_obra' then 'le falta la obra. Se le pone en Operaciones, en ese recibo, con 📌.'
    when x.c = 'obra' then 'su obra ya no existe. Se le pone otra en Operaciones, con 📌.'
    when x.c = 'categoria' and x.m like 'Sin categoría%' then 'no dice qué se compró. Se arregla en Operaciones, con ✎.'
    when x.c in ('categoria_borrador', 'cuenta') or (x.c = 'categoria' and x.m <> '')
      then 'su tipo de compra todavía no tiene cuenta en el libro. Eso no tiene pantalla: avisa a quien lleva el sistema.'
    when x.c = 'categoria' then 'no está claro qué se compró (su categoría). Míralo en Operaciones, con ✎.'
    when x.c in ('sin_total', 'total_cero') then 'le falta el total. Se arregla en Operaciones, con ✎.'
    when x.c = 'metodo_pago' and x.m like '%la lectura trajo%'
      then 'no dice con qué se pagó, y trae los últimos 4 de una tarjeta que no está dada de alta. Eso no tiene pantalla todavía: avisa '
           'a quien lleva el sistema.'
    when x.c = 'metodo_pago' and (x.m = '' or x.m like 'Sin forma de pago%')
      then 'no dice con qué se pagó. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c in ('metodo_pago', 'metodo_pago_borrador')
      then 'su forma de pago todavía no está reconocida. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'tarjeta' and x.m like 'Pagado con tarjeta, pero%'
      then 'le faltan los últimos 4 de la tarjeta. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'tarjeta' and x.m like '%no son 4 dígitos%'
      then 'los últimos 4 de la tarjeta se leyeron mal. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'tarjeta' and x.m like '%está inactiva%'
      then format('la tarjeta%s está de baja. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.', x.n)
    when x.c = 'tarjeta' and x.m like '%no está dada de alta%'
      then format('la tarjeta%s no está dada de alta. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.', x.n)
    when x.c = 'tarjeta'
      then 'falta saber con qué tarjeta se pagó. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'proveedor' and x.m like '%no dice cuál%' then 'no dice a qué proveedor se le debe. Se arregla en Operaciones, con ✎.'
    when x.c = 'proveedor' and x.m like '%está inactivo%' then 'ese proveedor está de baja. Se arregla en Contabilidad.'
    when x.c = 'proveedor' and x.m like '%no está dado de alta%' then 'ese proveedor no está dado de alta. Se da de alta en Contabilidad.'
    when x.c = 'proveedor' then 'falta saber a qué proveedor se le debe. Míralo en Operaciones, con ✎.'
    when x.c = 'efectivo' then 'se pagó en efectivo y falta decir de qué caja. Avisa a quien lleva el sistema.'
    when x.c = 'reembolso' then 'es un reembolso y no dice a quién. Avisa a quien lleva el sistema.'
    when x.c = 'duplicado' then 'se parece a otro recibo que ya está: hay que decir si es el mismo. Se dice en Operaciones.'
    when x.c = 'impuesto' then 'el impuesto no cuadra. Se arregla en Operaciones, con ✎.'
    when x.c = 'devolucion' then 'dice devolución y su total es positivo. Se arregla en Operaciones, con ✎.'
    when x.c in ('fecha_posterior_a_subida', 'fecha_antes_del_corte') then 'su fecha no puede ser. Se arregla en Operaciones, con ✎.'
    when x.c = 'en_apertura' then 'puede estar ya en los saldos con que se abrió el libro. Se mira en Contabilidad.'
    when x.c = 'en_banco_cambio' then 'cambió después de entrar por su cargo del banco. Se resuelve aquí, en «Registrado solo».'
    else 'le falta un dato. Míralo en Operaciones.' end
    from (select coalesce(p_codigo, '') as c, coalesce(p_motivo, '') as m,
                 coalesce(' terminada en ' || substring(coalesce(p_motivo, '') from 'terminada en ([0-9]{4})'), '') as n) x
$$;
revoke execute on function public.fn_bandeja_falta_llano(text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_falta_llano(text, text) to authenticated;
comment on function public.fn_bandeja_falta_llano(text, text) is 'c17: (C-F44, C1) qué le falta a un recibo que espera en la lista de c3, y dónde se arregla, en llano: por su código (y el arranque de su motivo, si se tiene). Solo mira el texto.';

-- LA FRASE ENTERA del recibo que espera, para la tarjeta (fn_bandeja_recomendar)
-- y para el freno (fn_bandeja_freno_llano, p_freno): «Ya subiste el recibo de
-- esta compra (el del D por T), pero todavía no entra al libro: qué falta.
-- Dónde. Cuando lo termines, este cargo se casa solo con él y con su obra»
-- (y en el freno, «si lo registro ahora, el gasto quedaría dos veces…»).
-- EL GASTO ANOTADO SIN FOTO (código sin_foto) tiene su frase: no se subió
-- ningún recibo y no le falta ningún dato. Lo que hay es un gasto ya anotado
-- en Operaciones, sin foto, y esta tarjeta lo registra junto con él, una
-- sola vez. Nunca «ya subiste el recibo» ni «le falta un dato». (Cuando ese
-- gasto cuadra con el cargo y se puede unir, fn_bandeja_hacer ya lo dice con
-- su obra: aquí llega lo demás —el gasto sin obra, el de otra tarjeta, el
-- par del que se dijo «son dos compras»…—, y por eso «si todavía no lo
-- propone, su aviso dice por qué».)
create or replace function public.fn_bandeja_espera_llano(p_codigo text, p_motivo text, p_fecha date, p_total numeric,
                                                          p_freno boolean default false) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case
    -- (23-dic, revisión) EL OTRO GASTO SIN FOTO POR EL MISMO MONTO: el cargo se registra con el gasto que su tarjeta propone y lo
    -- que frena es OTRO gasto anotado por ese monto (p_fecha: su día; p_motivo: su obra). Antes salía la frase de abajo, que
    -- mandaba a tocar «Así es» en lo que la tarjeta propone: lo que Edgar acababa de tocar
    when p_codigo = 'sin_foto_otro' then
      format('Anotaste en Operaciones otro gasto sin foto por este mismo monto%s. Este cargo es la compra de uno solo de los dos. Si '
             'es la del gasto con el que lo vas a registrar, escribe por qué (qué los distingue) y lo registro con él; el otro gasto '
             'se queda como está, esperando.',
             case when p_fecha is not null
                  then format(' (el del %s%s)', fn_bandeja_dia(p_fecha), coalesce(', de la obra ' || nullif(btrim(p_motivo), ''), ''))
                  else '' end)
    when p_codigo = 'sin_foto' then
      format('Esta compra parece la que ya anotaste en Operaciones sin foto%s. Esta tarjeta la registra junto con ese gasto, una sola vez, ',
             case when p_fecha is not null and p_total is not null
                  then format(' (el gasto del %s por %s)', fn_bandeja_dia(p_fecha), fn_bandeja_usd(p_total)) else '' end)
      || case when coalesce(p_freno, false)
              then 'con «Así es» en lo que ella propone; si todavía no lo propone, su aviso dice por qué. Si la registro de otra forma, '
                   'el gasto quedaría dos veces. Si de verdad es otra compra, escribe por qué.'
              else 'con «Así es» cuando lo propone; registrarla de otra forma la contaría dos veces.' end
    else
      format('Ya subiste el recibo de esta compra%s, pero todavía no entra al libro: %s Cuando lo termines, este cargo se casa solo con él '
             'y con su obra',
             case when p_fecha is not null and p_total is not null
                  then format(' (el del %s por %s)', fn_bandeja_dia(p_fecha), fn_bandeja_usd(p_total)) else '' end,
             fn_bandeja_falta_llano(p_codigo, p_motivo))
      || case when coalesce(p_freno, false)
              then '; si lo registro ahora, el gasto quedaría dos veces. Si de verdad es otra compra, escribe por qué.'
              else '.' end end
$$;
revoke execute on function public.fn_bandeja_espera_llano(text, text, date, numeric, boolean) from public, anon, service_role;
grant  execute on function public.fn_bandeja_espera_llano(text, text, date, numeric, boolean) to authenticated;
comment on function public.fn_bandeja_espera_llano(text, text, date, numeric, boolean) is 'c17: (C-F44, C1) la frase del recibo de una compra que espera en la lista de c3 (cuál es, qué le falta y dónde se arregla), para la tarjeta y para el freno; el gasto anotado sin foto tiene la suya (no se subió ningún recibo ni le falta un dato). Solo mira lo que le dan.';

-- LO QUE DICE UNA PUERTA DE c6 CUANDO FRENA, en llano. Las puertas del banco
-- frenan con frases escritas para quien usa el SQL Editor («cásalo
-- (fn_banco_casar_con)…, dilo en el motivo»). Aquí cada freno conocido tiene
-- su frase para Edgar, con lo que importa (qué recibo, qué factura, cuánto)
-- y sin nombres de funciones ni códigos; el que no se conoce pasa por
-- fn_bandeja_llano. Es el texto que la tarjeta enseña ANTES de dejar escribir
-- un motivo (ver «EL FRENO», en el apartado 10). p_c6: lo que c6 pensaba del
-- movimiento (el motivo de su propuesta). Con él, el freno de un depósito
-- dice lo que hay de verdad: c6 frena igual «una factura por ese monto», «un
-- cobro ya anotado» y «alguna factura mayor que el depósito, por si fuera
-- una parte» (deposito_parcial), y en producción, con facturas abiertas, lo
-- último sale en casi todo depósito que no es un cobro (el efectivo del
-- cajero, dinero de Edgar): decir ahí «hay una factura que explica este
-- depósito» no era verdad.
drop function if exists public.fn_bandeja_freno_llano(text);
create or replace function public.fn_bandeja_freno_llano(p text, p_c6 text default null) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  v  text := coalesce(p, '');
  m  text[];
  mc text[];
  d  text;
  c_si constant text := ' Si de verdad es otra cosa, escribe por qué.';
begin
  if v = '' then
    return 'El banco no lo aceptó.';
  end if;
  -- su recibo, del día D por T (lo que c6 escribe «el recibo 123 del 2026-11-05 por 107.00»)
  m := regexp_match(v, 'el recibo -?[0-9]+ del ([0-9]{4}-[0-9]{2}-[0-9]{2}) por ([0-9]+(?:\.[0-9]+)?)');
  d := case when m is not null then format(' (el del %s por %s)', fn_bandeja_dia(m[1]::date), fn_bandeja_usd(m[2]::numeric)) else '' end;
  if v ~ '^Su ticket ya está subido' then
    -- (23-dic, C-F44, C1) QUÉ le falta y DÓNDE se arregla: c6 escribe, de cada recibo que espera, su código de c3 entre
    -- paréntesis («el recibo 123 del 2026-11-05 por 107.00 (sin_obra); el recibo …»). Se dice lo del primero al que le falta
    -- algo; si todos son gastos anotados SIN FOTO (sin_foto), su frase propia: a esos no les falta ningún dato ni se subió
    -- ningún recibo (antes decía «ya subiste el recibo… y le falta un dato» de todos, sin decir cuál, y del gasto sin foto no
    -- era verdad)
    select t.x into mc
      from regexp_matches(v, 'el recibo -?[0-9]+ del ([0-9]{4}-[0-9]{2}-[0-9]{2}) por ([0-9]+(?:\.[0-9]+)?)[^(;]*\(([a-z_0-9]+)[):]', 'g')
             with ordinality as t(x, n)
     order by (t.x[3] = 'sin_foto'), t.n
     limit 1;
    if mc is not null then
      return fn_bandeja_espera_llano(mc[3], null, mc[1]::date, mc[2]::numeric, true);
    end if;
    return fn_bandeja_espera_llano(null, null, case when m is not null then m[1]::date end, case when m is not null then m[2]::numeric end, true);
  elsif v ~ '^Puede ser su ticket con OTRO total' then
    return format('Hay un recibo que se le parece, pero con otro total%s. ¿Se leyó sin el impuesto? Corrige el total del recibo en la app y '
                  'este cargo se casa solo con él; si lo registro ahora, el gasto quedaría dos veces. Si de verdad es otra compra, escribe '
                  'por qué.', d);
  elsif v ~ '^Este movimiento casa solo' then
    return 'Esto ya estaba en el libro y casa solo con ello: no hay que registrarlo otra vez. Toca «Casar otra vez», arriba.';
  elsif v ~ '^Esto ya está en el libro' then
    return format('Esto ya está en el libro%s: no hay que registrarlo otra vez (quedaría dos veces). Toca «Casar otra vez», arriba, o cásalo '
                  'en «Más opciones».', case when v ~ 'el recibo' then replace(d, ' (el', ' (su recibo,') when v ~ 'un cobro' then ' (un cobro ya anotado)'
                                             when v ~ 'la transferencia' then ' (un traspaso ya registrado)' else '' end);
  elsif v ~ '^Puede ser esto del libro' then
    return 'Puede ser algo que ya está en el libro por el mismo monto (un cheque que tardó en cobrarse). Si lo es, cásalo con él en «Más '
           'opciones»: registrarlo aquí lo pondría dos veces.' || c_si;
  elsif v ~ '^Ya está registrada' then
    return 'La cuota de ese préstamo ya está registrada y espera su cargo del banco: cásala con él en «Más opciones». Registrarla aquí la '
           'pondría dos veces.' || c_si;
  elsif v ~ 'Un anticipo de la obra dejaría' then
    return 'Hay facturas por cobrar que explican este depósito: un anticipo las dejaría sin cobrar y al cliente con un saldo a favor que no '
           'es. Si es el pago de esas facturas, regístralo como su cobro. Si de verdad es un anticipo, escribe por qué.';
  elsif v ~ '(propone un cobro o una factura que explica este depósito|Este depósito lo explica)' then
    m := regexp_match(v, 'la factura #(\S+) \([^)]*\), abierta por ([0-9]+(?:\.[0-9]+)?)');
    if m is null and v !~ 'el cobro del' and p_c6 = 'deposito_parcial' then
      -- (c6 solo SUPONE un pago a cuenta: ninguna factura tiene ese monto)
      return 'Hay facturas por cobrar mayores que este depósito: podría ser una parte de una de ellas (un pago a cuenta). Si lo es, '
             'regístralo como el cobro de esa factura.' || c_si;
    end if;
    return format('Hay %s que explica este depósito. Si es el pago de un cliente, regístralo como %s.%s',
                  case when m is not null then format('una factura por cobrar (la #%s, por %s)', m[1], fn_bandeja_usd(m[2]::numeric))
                       when v ~ 'el cobro del' or p_c6 in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro')
                         then 'un cobro ya anotado, sin su depósito,'
                       when p_c6 = 'deposito_sin_cobro' then 'una factura por cobrar por ese mismo monto'
                       else 'una factura por cobrar (o un cobro ya anotado)' end,
                  case when v ~ 'el cobro del' or p_c6 in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro')
                       then 'el depósito de ese cobro (está en «Más opciones»)' else 'el cobro de esa factura' end, c_si);
  elsif v ~ 'es del patrimonio del accionista' then
    return 'Es dinero tuyo (lo que sacas de la empresa o pones en ella): escribe en una línea de qué es, para que quede en el libro.'
           || case when v ~ 'este depósito lo explica' then ' Ojo: hay una factura por cobrar por ese mismo monto; si es el pago de un cliente, es su cobro.'
                   else '' end;
  elsif v ~ '^Es un depósito devuelto' then
    return 'Parece un cheque que el banco devolvió: se devuelve su cobro (en «Más opciones») y la factura vuelve a quedar por cobrar. No es '
           'un gasto.' || c_si;
  elsif v ~ '^Es un (débito|depósito) de nómina' then
    return 'Es de la nómina (Gusto): se casa desde Contabilidad → Nómina, no aquí.' || c_si;
  elsif v ~ '(partida en tránsito de la conciliación de apertura|lo que QuickBooks tenía en tránsito)' then
    return 'Puede ser algo que venía de QuickBooks, de antes del 1 de octubre: ya está contado en el saldo con que arrancó la app, y '
           'registrarlo lo pondría dos veces.' || c_si;
  elsif v ~ 'es dinero entre cuentas propias, una transferencia' then
    return 'El banco dice que es dinero entre tus cuentas (un traspaso), no un gasto ni un cobro: regístralo como traspaso.' || c_si;
  elsif v ~ 'una deuda de la empresa, dada de alta por su número' then
    return 'El banco dice que este dinero es de una deuda de la empresa que ya está dada de alta (lo que entra de ella es deuda; lo que se '
           'le paga, baja la deuda).' || c_si;
  elsif v ~ 'viene de tu cuenta personal' then
    return 'El banco dice que este depósito viene de tu cuenta personal: es dinero tuyo a la empresa, no el cobro de un cliente.' || c_si;
  elsif v ~ '^Parece un pago a un proveedor con partidas abiertas' then
    return 'Parece el pago a un proveedor al que le debes: su gasto ya entró con sus recibos, y registrarlo como gasto lo pondría dos '
           'veces. Si de verdad es otra compra, escribe por qué.';
  elsif v ~ '^Parece el reembolso de un proveedor' then
    return 'Parece un reembolso de un proveedor que te debía dinero: va contra lo que tenía a tu favor. Si de verdad es la devolución de '
           'otra compra, escribe por qué.';
  elsif v ~ 'es más de lo que se queda un procesador' then
    m := regexp_match(v, '^La comisión \(([0-9]+(?:\.[0-9]+)?), el ([0-9.]+) %');
    return format('La diferencia%s es más de lo que se queda un procesador de tarjetas (como mucho un 3.5 %% más 30 centavos por factura). '
                  'Si el cliente pagó menos, es un pago parcial. Si de verdad es la comisión, escribe por qué.',
                  case when m is not null then format(' (%s, el %s %%)', fn_bandeja_usd(m[1]::numeric), m[2]) else '' end);
  elsif v ~ 'no nombra a ningún procesador de tarjetas' then
    return 'Este depósito no viene de un procesador de tarjetas: lo que falta para cubrir la factura puede ser que el cliente pagó menos '
           '(un pago parcial), no una comisión. Si de verdad es la comisión, escribe por qué.';
  elsif v ~ '^Las facturas suman .* si es un cobro con tarjeta depositado neto' then
    return 'Las facturas suman más que el depósito. Si pagaron con tarjeta, lo que falta es la comisión del procesador (dilo así); si no, '
           'es un pago parcial: di cuánto va a cada factura.';
  elsif v ~ '^Hay cobros anotados sin su depósito' then
    return 'Hay un cobro ya anotado, de otro monto, que espera su depósito: si es este mismo dinero, cásalo con él en «Más opciones» '
           '(registrar otro lo pondría dos veces). Si de verdad es otro, escribe por qué.';
  elsif v ~ '^Un abono en la tarjeta que no dice que es un pago' then
    return 'Un abono en la tarjeta que no dice que es un pago suele ser la devolución de una compra. Si de verdad fue un pago a la '
           'tarjeta, escribe por qué.';
  elsif v ~ 'no dice que sea dinero entre cuentas propias' then
    return 'El banco no dice que esto sea un traspaso entre tus cuentas: un cobro automático (la luz, el seguro) es un gasto. Si de verdad '
           'es un traspaso, escribe por qué.';
  elsif v ~ '^(No se postea como transferencia|En .* su otro lado ya se casó como otra cosa|Una tarjeta que manda dinero a un banco)' then
    return 'El banco no confirma que esto sea un traspaso con esa cuenta (su otro lado no aparece, o ya se registró como otra cosa). Si de '
           'verdad lo es, escribe por qué.';
  elsif v ~ '^Di por qué no es su ticket' then
    return 'Si es otra compra, el gasto queda dos veces en el libro a propósito (la que registraste y la del recibo). Escribe en una '
           'línea por qué es otra compra: queda escrito.';
  -- (cuarta vuelta) el recibo que esta compra esperaba ya casó con OTRO cargo (de dos iguales, el primero dijo «es su recibo»)
  elsif v ~ 'ya casa con otro movimiento' or v ~ '^Ese cargo ya está clasificado y no tiene un ticket que haya llegado después' then
    return 'Ese recibo ya quedó con otra compra (o ya dijiste que no era el suyo): esta se queda como la registraste.';
  elsif v ~ '^Corregir un cobro anotado por otro monto' then
    return 'Hay un cobro ya anotado por otro monto: si este depósito es ese cobro, se corrige con él. Escribe por qué el monto era otro.';
  elsif v ~ 'ya está (casado|ignorado|en_transito)' then
    return 'Ese movimiento ya no está en la Bandeja.';
  elsif v ~ 'puede ser el mismo que otro que ya entró' then
    return 'Se parece a otro movimiento que ya está: dime primero si es el mismo o es otro, en «Más opciones».';
  end if;
  return coalesce(fn_bandeja_llano(v), 'El banco no lo aceptó.');
end $$;
revoke execute on function public.fn_bandeja_freno_llano(text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_freno_llano(text, text) to authenticated;
comment on function public.fn_bandeja_freno_llano(text, text) is 'c17: lo que dice una puerta de c6 cuando frena, en palabras de Edgar (qué recibo, qué factura, cuánto), sin nombres de funciones ni códigos; con lo que c6 pensaba del movimiento (p_c6), el freno de un depósito dice si hay una factura por ese monto, un cobro ya anotado o solo alguna factura mayor.';


-- ---------------------------------------------------------------------
-- 5. LA CONTRAPARTE: quién es el otro lado de un movimiento, sacado de lo
--    que escribió el banco (desc_norm, la descripción ya normalizada por
--    c6: mayúsculas, sin signos). De ahí sale el GRUPO (la clave) y la
--    CLASE, que decide qué se puede hacer solo con él.
-- ---------------------------------------------------------------------
-- EL NOMBRE DEL COMERCIO: las primeras palabras hasta la primera que trae
-- un número (el de la tienda), sin lo que el banco pone delante (la forma
-- de pago —«POS DEBIT», «SQ», «TST»—, la fecha —«11/02»— o el número de la
-- tarjeta —«XXXXX1234»—), sin la ciudad y el estado del final («ZZ TACOS
-- OCALA FL» → «ZZ TACOS»), sin la palabra de cómo se paga («VERIZON
-- WIRELESS AUTOPAY» y «VERIZON WIRELESS PAYMENTS» son «VERIZON WIRELESS»)
-- y con tres palabras como mucho. Un ACH dice quién cobra después de «ORIG
-- CO NAME». Una CADENA conocida es siempre su marca, la tienda que sea
-- («HOME DEPOT WEST PALM» → «HOME DEPOT»; «LOWE'S», que c6 deja en «LOWE
-- S», → «LOWES»). Las tiendas dentro de una plataforma («DOORDASH
-- BURGERKING», «AMZN MKTP») se quedan en la plataforma; las de USO MIXTO
-- llevan qué es («GOOGLE ADS» no es «GOOGLE YOUTUBE» ni «MICROSOFT XBOX» es
-- «MICROSOFT»), y PayPal, la tienda de detrás. Nulo si no queda nada con
-- sentido (una palabra del banco sola: «DEPOSIT»).
-- (18-dic, C-F34) UN COMERCIO, UNA CLAVE, lo escriba el banco como lo
-- escriba: tampoco cuenta la cartera del teléfono («APLPAY»), lo que pone el
-- procesador («BT», «PC 9999»), la ciudad de dos o tres palabras ni el
-- número largo pegado al nombre; la cadena se reconoce también cortada con
-- la ciudad pegada, pero solo donde el banco corta (con la cartera delante,
-- en la letra veinte: «APLPAY THE HOME DEPOZZTOWN FL») y escrita de otra
-- forma («WAL MART», «WM SUPERCENTER» → «WALMART»: c_alias). Empezar como
-- una cadena no es serlo: «CITY ELECTRONICS» no es «CITY ELECTRIC». Una
-- financiadora (KLARNA, AFFIRM, AFTERPAY, SEZZLE) es ella sola, nunca el
-- comercio de detrás.
-- (Tercera vuelta) SIN EXPRESIONES REGULARES en el camino corriente: Postgres
-- guarda compiladas solo las 32 últimas, y entre esta función, la
-- contraparte, el prestamista y lo que sugiere la descripción se usaban más
-- de cuarenta por movimiento: con la Bandeja llena cada una se volvía a
-- compilar en cada tarjeta (de 2 a 3 ms por movimiento solo en eso).
create or replace function public.fn_bandeja_comercio(p text) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  c_delante   constant text[] := array['POS', 'DEBIT', 'CREDIT', 'PURCHASE', 'CHECKCARD', 'CARD', 'DBT', 'CRD', 'VISA', 'MASTERCARD',
                                       'RECURRING', 'ONLINE', 'ACH', 'WEB', 'PPD', 'CCD', 'ELECTRONIC', 'WITHDRAWAL', 'EXTERNAL',
                                       'PAYMENT', 'PMT', 'BILL', 'BILLPAY', 'SQ', 'TST', 'PP', 'SP', 'PY', 'DD', 'THE', 'PREAUTHORIZED',
                                       'DIRECT', 'DEP', 'MISC', 'INTERNET', 'AUTHORIZED', 'ON',
                                       -- (18-dic, C-F34) la cartera del teléfono y lo que pone delante el procesador del cobro
                                       'APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY', 'BT'];
  -- (sin los que también son una palabra o una sigla de empresa: CO, PA, IN, LA, ME, OR, OK, DE, AL, HI, OH, ID. «ZZ LUMBER CO» no
  -- es una ferretería de Colorado)
  c_estados   constant text[] := array['AK', 'AZ', 'AR', 'CA', 'CT', 'FL', 'GA', 'IL', 'IA', 'KS', 'KY', 'MD', 'MA', 'MI', 'MN', 'MS',
                                       'MO', 'MT', 'NE', 'NV', 'NH', 'NJ', 'NM', 'NY', 'NC', 'ND', 'RI', 'SC', 'SD', 'TN', 'TX', 'UT',
                                       'VT', 'VA', 'WA', 'WV', 'WI', 'WY', 'DC', 'PR'];
  c_sueltas   constant text[] := array['WWW', 'COM', 'NET', 'ORG', 'HTTPS', 'HTTP', 'INC', 'LLC', 'CORP', 'LTD'];
  -- (cómo se paga, no a quién: detrás del nombre no cuenta; tampoco las siglas de un cobro por ACH)
  c_ruido     constant text[] := array['AUTOPAY', 'PAYMENT', 'PAYMENTS', 'PMT', 'PMTS', 'PYMT', 'EPAY', 'EPAYMENT', 'BILLPAY', 'PPD', 'CCD', 'ACH',
                                       'ID'];
  c_genericas constant text[] := array['CHECK', 'CHEQUE', 'CHK', 'ATM', 'DEPOSIT', 'TRANSFER', 'XFER', 'FEE', 'WIRE', 'ZELLE', 'VENMO',
                                       'CASHAPP', 'MOBILE', 'REMOTE', 'CASH', 'COUNTER', 'BRANCH', 'TELLER', 'INTEREST', 'ID', 'REF',
                                       'NUMBER', 'NO', 'PAYMENT', 'PURCHASE', 'DEBIT', 'CREDIT', 'CARD', 'ONLINE', 'WITHDRAWAL',
                                       'FEDWIRE', 'RTP', 'CHIPS', 'THANK', 'AUTOPAY'];
  c_una       constant text[] := array['DOORDASH', 'GRUBHUB', 'INSTACART', 'LYFT', 'AMAZON', 'NETFLIX', 'SPOTIFY', 'KLARNA', 'AFFIRM',
                                       'AFTERPAY', 'SEZZLE', 'APPLE', 'SUNPASS', 'HULU'];
  c_marcas    constant text[] := array['HOME DEPOT', 'LOWES', 'ACE HARDWARE', 'HARBOR FREIGHT', 'NORTHERN TOOL', 'CITY ELECTRIC',
                                       'GRAYBAR', 'FERGUSON', 'GRAINGER', 'WESCO', 'REXEL', 'WALMART', 'WAL MART', 'SAMS CLUB', 'COSTCO',
                                       'TARGET', 'PUBLIX', 'WINN DIXIE', 'WAWA', 'RACETRAC', 'CIRCLE K', '7 ELEVEN', 'SHELL', 'CHEVRON',
                                       'EXXON', 'EXXONMOBIL', 'MOBIL', 'SUNOCO', 'MARATHON', 'SPEEDWAY', 'MURPHY', 'CITGO', 'VALERO',
                                       'MCDONALDS', 'BURGER KING', 'WENDYS', 'CHICK FIL A', 'SUBWAY', 'STARBUCKS', 'DUNKIN', 'TACO BELL',
                                       'CHIPOTLE', 'POLLO TROPICAL', 'AUTOZONE', 'OREILLY', 'ADVANCE AUTO', 'SUNBELT', 'UNITED RENTALS',
                                       -- (18-dic, C-F34) y las otras formas en que el banco escribe algunas (abajo, c_alias)
                                       'WALMART', 'WM SUPERCENTER', 'SAMSCLUB', 'O REILLY', 'WALGREENS', 'WALGREEN', 'CVS'];
  -- (18-dic, C-F34) LA MISMA CADENA ESCRITA DE OTRA FORMA: «forma=marca»
  c_alias     constant text[] := array['WAL MART=WALMART', 'WM SUPERCENTER=WALMART', 'SAMSCLUB=SAMS CLUB', 'O REILLY=OREILLY',
                                       'WALGREEN=WALGREENS'];
  -- (18-dic, C-F34) LA CARTERA DEL TELÉFONO. Con ella delante, el banco escribe el nombre en veinte letras justas y le pega la
  -- ciudad: «APLPAY THE HOME DEPO» + «ZZTOWN FL». Solo ahí (abajo) se reconoce una cadena cortada
  c_cartera   constant text[] := array['APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'];
  c_letras    constant text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  -- (18-dic, C-F34) LA CIUDAD DE DOS O TRES PALABRAS delante del estado: por cómo empieza («SAN FRANCISCO», «NEW PORT RICHEY»,
  -- «WEST PALM BEACH») o por cómo acaba («MIAMI BEACH», «LAKE CITY»)
  c_ciudad    constant text[] := array['SAN', 'SAINT', 'ST', 'SANTA', 'FORT', 'FT', 'NEW', 'PORT', 'LAS', 'LOS', 'BOCA', 'CAPE', 'PUNTA',
                                       'WINTER', 'CORAL', 'PALM', 'LAKE', 'WEST', 'NORTH', 'SOUTH', 'EAST'];
  c_ciudad_f  constant text[] := array['BEACH', 'CITY', 'SPRINGS', 'PARK', 'GARDENS', 'LAKES', 'HEIGHTS', 'HILLS', 'HARBOR', 'SHORES'];
  c_union     constant text[] := array['DE', 'DEL', 'LA', 'LAS', 'LOS', 'EL', 'Y', 'OF', 'AND', 'THE'];
  c_dig       constant text := '0123456789';
  v  text := upper(btrim(coalesce(p, '')));
  v0 text;
  s  text;
  e  text;
  m  text[];
  w  text[];
  r  text[] := '{}';
  x  text;
  y  text;
  i  int := 1;
  n  int;
  k  int;
begin
  if v = '' then
    return null;
  end if;
  if position('ORIG CO NAME ' in v) > 0 then
    m := regexp_match(v, 'ORIG CO NAME (.+?)(?: ORIG ID| CO ENTRY| SEC | DESC | IND ID| IND NAME| TRN |$)');
    if m is not null then
      v := m[1];
    end if;
  end if;
  v := translate(v, '#*&', '   ');
  v0 := btrim(v);
  -- (el apóstrofo que c6 volvió un espacio: «LOWE S» → «LOWES», «MCDONALD S» → «MCDONALDS»)
  if position(' S ' in v || ' ') > 0 then
    v := regexp_replace(v, '\m([A-Z]{3,}) S\M', '\1S', 'g');
  end if;
  w := array_remove(string_to_array(btrim(v), ' '), '');
  n := coalesce(array_length(w, 1), 0);
  e := ' ' || v || ' ';
  -- lo que el banco pone delante (la forma de pago, la fecha, el número de la tarjeta), fuera; nunca hasta dejarlo vacío
  while i < n loop
    x := w[i];
    if x = any (c_delante) or (length(x) >= 4 and translate(x, c_dig, '') = '')
       or (left(x, 1) = 'X' and ltrim(x, 'X') <> '' and translate(ltrim(x, 'X'), c_dig, '') = '') then
      i := i + 1;
    elsif length(x) <= 2 and translate(x, c_dig, '') = '' and length(w[i + 1]) <= 2 and translate(w[i + 1], c_dig, '') = '' and i + 1 < n then
      i := i + 2;   -- una fecha: «11 02»
    elsif length(x) <= 2 and translate(x, c_dig, '') = x and length(w[i + 1]) >= 3 and translate(w[i + 1], c_dig, '') = '' and i + 1 < n then
      i := i + 2;   -- (18-dic, C-F34) dos letras del procesador y su número delante del nombre: «PC 9999 ZZ SUPPLY»
    else
      exit;
    end if;
  end loop;
  -- (18-dic, C-F34) UNA CADENA CORTADA CON LA CIUDAD PEGADA («APLPAY THE HOME DEPOZZTOWN FL», «APLPAY BT DD DOORDAZZTOWN FL»).
  -- Solo donde el banco corta de verdad: con la cartera del teléfono delante, el estado al final y el corte en la letra veinte,
  -- en mitad de una palabra (o hasta tres letras antes: una por cada cosa del procesador que había delante con su signo, que c6
  -- dejó en un espacio menos). Ahí, lo que queda del nombre tiene que ser, ENTERO, el comienzo de una cadena conocida (seis
  -- letras o más), o una plataforma (de siete letras o más) con la tienda de detrás pegada. En cualquier otro sitio un nombre
  -- que empieza como una cadena es OTRO comercio («CITY ELECTRONICS REPAIR» no es «CITY ELECTRIC», ni «HOME DEPOSIT» es «HOME
  -- DEPOT»): la clave decide el grupo, lo recordado y lo que entra solo, y ahí no se adivina
  y := null;
  if n >= 3 and i >= 2 and w[1] = any (c_cartera) and w[n] = any (c_estados) then
    k := 0;
    for j in 2 .. i - 1 loop
      k := k + case when w[j] = 'THE' then 0 else 1 end;
    end loop;
    for j in reverse 20 .. 20 - least(k, 3) loop
      continue when position(substr(v0, j, 1) in c_letras) = 0 or position(substr(v0, j + 1, 1) in c_letras) = 0;
      m := array_remove(string_to_array(left(v0, j), ' '), '');
      s := array_to_string(m[i:], ' ');
      continue when length(s) < 6;
      select b.b into y from unnest(c_marcas || c_una) as b(b)
       where left(b.b, length(s)) = s or (length(b.b) >= 7 and b.b = any (c_una) and left(s, length(b.b)) = b.b)
       order by length(b.b) desc limit 1;
      exit when y is not null;
    end loop;
  end if;
  if y is not null then
    r := string_to_array(y, ' ');
  else
    for j in i .. n loop
      x := w[j];
      exit when translate(x, c_dig, '') <> x and cardinality(r) > 0;
      continue when x = any (c_sueltas) or (cardinality(r) > 0 and x = any (c_ruido));
      -- (18-dic, C-F34) la primera palabra con un número LARGO pegado detrás (seis cifras o más: una referencia, «ZZMART200099999999»):
      -- la palabra, y ahí acaba el nombre. Con un número corto es parte del nombre («SUPER8 MOTEL» no es «SUPER1 FOODS»)
      if cardinality(r) = 0 and translate(x, c_dig, '') <> x then
        y := rtrim(x, c_dig);
        if length(y) >= 4 and translate(y, c_dig, '') = y and length(x) - length(y) >= 6 then
          r := r || y;
          exit;
        end if;
      end if;
      -- (la plataforma escrita dos veces seguidas: «GOOGLE GOOGLE ONE»)
      continue when cardinality(r) = 1 and x = r[1];
      r := r || x;
      -- (18-dic, C-F34: hasta siete, para ver la ciudad y el estado detrás de un nombre de tres palabras; el nombre sigue siendo de tres)
      exit when cardinality(r) >= 7;
    end loop;
  end if;
  if cardinality(r) = 0 then
    return null;
  end if;
  if r[1] = 'AMZN' then
    r[1] := 'AMAZON';
  elsif r[1] = 'MSFT' then
    r[1] := 'MICROSOFT';
  end if;
  if r[1] = 'GOOGLE' then
    -- (por la descripción entera: «GOOGLE ADS1234567» trae el número pegado, y la palabra con números ya no está en el nombre)
    r := case when position(' GOOGLE ADS' in e) > 0 or position(' GOOGLE ADWORDS' in e) > 0 then array['GOOGLE', 'ADS']
              when position(' GOOGLE YOUTUBE' in e) > 0 then array['GOOGLE', 'YOUTUBE']
              when r[2] in ('WORKSPACE', 'GSUITE', 'STORAGE', 'CLOUD', 'ONE', 'DOMAINS', 'FI', 'PLAY', 'NEST', 'VOICE') then r[1:2]
              else r[1:1] end;
  elsif r[1] = 'MICROSOFT' then
    r := case when 'XBOX' = any (r) then array['MICROSOFT', 'XBOX'] else r[1:1] end;
  elsif r[1] = 'INTUIT' then
    r := case when position('QBOOKS' in e) > 0 or position('QUICKBOOKS' in e) > 0 or position(' QB ' in e) > 0 or position(' QBO ' in e) > 0
              then array['INTUIT', 'QUICKBOOKS'] else r[1:1] end;
  elsif r[1] = 'PAYPAL' then
    r := r[1:least(3, cardinality(r))];
  elsif r[1] = any (c_una) then
    r := r[1:1];
  elsif r[1] = 'UBER' then
    r := case when cardinality(r) > 1 and r[2] = 'EATS' then r[1:2] else r[1:1] end;
  else
    select b.b into x from unnest(c_marcas) as b(b) where array_to_string(r, ' ') || ' ' like b.b || ' %' order by length(b.b) desc limit 1;
    if x is not null then
      -- (18-dic, C-F34) la misma cadena escrita de otra forma: una sola marca
      select split_part(a.a, '=', 2) into y from unnest(c_alias) as a(a) where split_part(a.a, '=', 1) = x;
      r := string_to_array(coalesce(y, x), ' ');
    elsif cardinality(r) >= 3 and r[cardinality(r)] = any (c_estados) then
      -- (18-dic, C-F34) el estado y su ciudad: de una palabra, o de dos o tres si empieza o acaba como las que lo son («SAN
      -- FRANCISCO», «MIAMI BEACH», «NEW PORT RICHEY»). Por la ciudad de más de una palabra el nombre nunca baja de DOS: «ZZ WEST
      -- ELECTRIC FL» y «ZZ NORTH PLUMBING FL» no son la misma «ZZ» (esas palabras también son de nombres de empresa)
      k := cardinality(r) - 2;
      if k >= 3 and (r[k] = any (c_ciudad) or r[k + 1] = any (c_ciudad_f)) then
        k := k - 1;
        if k >= 3 and r[k] = any (c_ciudad) then
          k := k - 1;
        end if;
      end if;
      r := r[1:k];
    elsif cardinality(r) = 2 and r[2] = any (c_estados) then
      r := r[1:1];
    end if;
    if cardinality(r) > 3 then
      r := case when r[3] = any (c_union) then r[1:4] else r[1:3] end;
    end if;
  end if;
  x := array_to_string(r, ' ');
  if length(x) < 3 or translate(x, c_dig || ' ', '') = '' or r[1] = any (c_genericas) then
    return null;
  end if;
  return x;
end $$;
revoke execute on function public.fn_bandeja_comercio(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_comercio(text) to authenticated;
comment on function public.fn_bandeja_comercio(text) is 'c17: el nombre del comercio de una descripción normalizada del banco (sin la forma de pago ni la cartera del teléfono, la fecha, el número de tienda, la ciudad ni el estado; una cadena conocida, su marca, también escrita de otra forma o cortada por el banco con la ciudad pegada; una financiadora, ella sola; una plataforma de uso mixto, con qué es; tres palabras como mucho); nulo si no hay comercio.';

-- (18-dic, C-F32) LO QUE COBRA EL PROPIO EMISOR de la tarjeta (o el banco):
-- intereses, la anualidad o su renovación, el recargo por pagar tarde, la
-- comisión por comprar fuera, por un adelanto de efectivo… No tiene recibo
-- ni obra. Devuelve «interes», «cargo» o nulo. ES DEL EMISOR SOLO SI TODA LA
-- DESCRIPCIÓN LO ES: cada palabra tiene que ser de las que usa un emisor
-- para esto (la lista de abajo) o un número (una fecha, un tanto por
-- ciento). Con una sola palabra de otro —el nombre de un comercio— es nulo:
-- «ZZ GYM ANNUAL MEMBERSHIP FEE» lo cobra ese comercio, y «INTEREST» en el
-- nombre de una tienda no es un interés. Los intereses piden «INTEREST» con
-- «CHARGE» (o «FINANCE CHARGE»); un cargo, «FEE» (o «LATE CHARGE») y la
-- palabra que dice cuál (ANNUAL, RENEWAL, MEMBERSHIP, LATE, FOREIGN…): un
-- «FEE» solo no dice nada. Sin expresiones regulares (se llama por cada
-- cargo pendiente en cada lectura), y lo primero que mira descarta casi
-- todo: sin «FEE», «INTEREST» ni «CHARGE» no hay nada que mirar.
create or replace function public.fn_bandeja_emisor(p_desc_norm text) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  c_voc constant text[] := array[
    'INTEREST', 'CHARGE', 'CHARGES', 'CHARGED', 'FINANCE', 'FEE', 'FEES',
    'ON', 'FOR', 'OF', 'TO', 'THE', 'AND',
    'PURCHASE', 'PURCHASES', 'PURCH', 'PAY', 'OVER', 'TIME', 'STANDARD', 'MINIMUM', 'PLAN', 'PROMOTIONAL', 'DEFERRED', 'BILLED',
    'CASH', 'ADVANCE', 'ADVANCES', 'BALANCE', 'BALANCES', 'TRANSFER', 'TRANSFERS',
    'ANNUAL', 'YEARLY', 'RENEWAL', 'MEMBERSHIP', 'CARD', 'CARDMEMBER', 'ACCOUNT',
    'LATE', 'PAYMENT', 'PAST', 'DUE', 'PENALTY', 'RETURNED', 'OVERLIMIT', 'LIMIT',
    'FOREIGN', 'TRANSACTION', 'TRANSACTIONS', 'INTERNATIONAL', 'INTL', 'CURRENCY', 'CONVERSION'];
  c_cual constant text[] := array['ANNUAL', 'YEARLY', 'RENEWAL', 'MEMBERSHIP', 'LATE', 'PAST', 'PENALTY', 'RETURNED', 'OVERLIMIT', 'LIMIT',
                                  'FOREIGN', 'INTERNATIONAL', 'INTL', 'CURRENCY', 'ADVANCE', 'ADVANCES', 'TRANSFER', 'TRANSFERS'];
  v     text := upper(btrim(coalesce(p_desc_norm, '')));
  w     text[];
  x     text;
  v_q   boolean := false;
  v_int boolean;
  v_fee boolean;
begin
  if v = '' or length(v) > 90
     or not (position('FEE' in v) > 0 or position('INTEREST' in v) > 0 or position('CHARGE' in v) > 0) then
    return null;
  end if;
  w := array_remove(string_to_array(translate(v, '#&*.,;:/\-_()[]''"+=!?@$%', '                          '), ' '), '');
  if w is null or cardinality(w) = 0 or cardinality(w) > 12 then
    return null;
  end if;
  foreach x in array w loop
    continue when translate(x, '0123456789', '') = '';
    if not (x = any (c_voc)) then
      return null;
    end if;
    v_q := v_q or x = any (c_cual);
  end loop;
  v_int := ('INTEREST' = any (w) or 'FINANCE' = any (w)) and w && array['CHARGE', 'CHARGES', 'CHARGED'];
  v_fee := w && array['FEE', 'FEES'] or ('LATE' = any (w) and w && array['CHARGE', 'CHARGES']);
  return case when v_int and not (w && array['FEE', 'FEES']) then 'interes'
              when v_fee and v_q and not ('INTEREST' = any (w)) and not ('FINANCE' = any (w)) then 'cargo' end;
end $$;
revoke execute on function public.fn_bandeja_emisor(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_emisor(text) to authenticated;
comment on function public.fn_bandeja_emisor(text) is 'c17: si un cargo lo cobra el propio emisor de la tarjeta o el banco, por su descripción normalizada ENTERA (todas sus palabras son de las de un emisor; con el nombre de un comercio, no): «interes» (intereses), «cargo» (la anualidad o su renovación, un recargo, una comisión) o nulo. No lleva recibo ni obra.';

-- LA CONTRAPARTE de un movimiento: {clase, clave, nombre}.
--   cheque         un cheque (no dice a quién): sin clave.
--   cajero         un retiro o un depósito de efectivo en el cajero: sin clave.
--   zelle_a/_de    un Zelle (o Venmo, Cash App) a alguien o de alguien: la
--                  clave lleva su nombre como lo escribe el banco.
--   nomina         lo que c6 reconoce como nómina (Gusto).
--   transferencia  entre cuentas propias, o el pago de una tarjeta. «AUTOPAY»
--                  y «THANK YOU» solos NO lo son: el cobro automático de la
--                  luz, del teléfono o del seguro es un gasto de su comercio
--                  («VERIZON WIRELESS AUTOPAY»). Solo cuando el texto nombra
--                  una tarjeta (la emisora, o los cuatro últimos de una dada
--                  de alta), o es el abono que la tarjeta recibe.
--   procesador     el depósito de un procesador de tarjetas (Intuit,
--                  Stripe, Square…): junta cobros de clientes.
--   deposito       cualquier otro depósito, con clave SOLO si dice quién
--                  paga: en una transferencia o un pago inmediato el nombre
--                  va detrás de «BNF=», «B/O:» u «ORIG CO NAME»; el nombre
--                  del canal («REAL TIME PAYMENT», «FEDWIRE») no es de nadie
--                  (con él por clave, lo recordado de un cliente valdría
--                  para todos los que pagan por ese canal).
--   comercio       un cargo de un comercio: la clave es su nombre. Lo que
--                  un procesador de tarjetas COBRA por sus cobros lleva su
--                  propia clave («INTUIT COMISIONES»): no es la suscripción
--                  de QuickBooks. Y UN AYUNTAMIENTO O UN CONDADO cobra cosas
--                  distintas con el mismo nombre (la luz y el agua, un
--                  permiso de obra): su clave lleva cuál, cuando la
--                  descripción lo dice («CITY OF OCALA PERMISOS», «CITY OF
--                  OCALA SERVICIOS»). Con una sola clave, recordar la
--                  factura de la luz mandaba los permisos a «Luz, agua y
--                  servicios» (y, con «que entre solo», sin un toque).
--                  (18-dic, C-F32) Y LO QUE COBRA EL PROPIO EMISOR de la
--                  tarjeta o el banco (fn_bandeja_emisor) son dos
--                  contrapartes, la escriba como la escriba: «C:EMISOR
--                  INTERESES» y «C:EMISOR CARGOS» (con `emisor`). Solo un
--                  cargo: un abono con esas palabras es otra cosa.
--   otro           un cargo que no dice de quién.
-- Solo un «comercio» puede entrar solo (y solo si Edgar lo dijo).
create or replace function public.fn_bandeja_contraparte(p_desc_norm text, p_memo text, p_monto numeric, p_tipo text, p_cheque text)
returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_proc constant text := '(?:^| )(INTUIT|QBPAYMENTS|QUICKBOOKS|QB PAYMENTS|STRIPE|SQUARE|SQ|PAYPAL|CLOVER|BANKCARD|MERCHANT|WORLDPAY)(?: |$)';
  v    text := upper(btrim(coalesce(p_desc_norm, '')));
  e    text;    -- con un espacio a cada lado: «( |^)X( |$)» es « X »
  t    text;    -- y además sin # ni &: el borde de una palabra es un espacio
  m    text[];
  r    text[] := '{}';
  x    text;
  v_n  text;
  sg   jsonb;
begin
  e := ' ' || v || ' ';
  t := translate(e, '#&', '  ');
  if coalesce(p_tipo, '') = 'CHECK' or nullif(btrim(coalesce(p_cheque, '')), '') is not null
     or split_part(v, ' ', 1) in ('CHECK', 'CHEQUE', 'CHK') then
    return jsonb_build_object('clase', 'cheque', 'nombre', 'Cheque' || coalesce(' ' || nullif(btrim(p_cheque), ''), ''));
  end if;
  -- (18-dic, C-F32) lo que cobra el propio emisor de la tarjeta (o el banco): antes que nada más, porque sus palabras («CASH
  -- ADVANCE FEE», «BALANCE TRANSFER FEE», «LATE PAYMENT FEE») son también las de un cajero, un traspaso o un pago
  if p_monto < 0 then
    x := fn_bandeja_emisor(v);
    if x is not null then
      return jsonb_build_object('clase', 'comercio', 'emisor', x,
                                'clave', 'C:EMISOR ' || case x when 'interes' then 'INTERESES' else 'CARGOS' end,
                                'nombre', case x when 'interes' then 'Intereses de la tarjeta' else 'Cargos de la tarjeta o del banco' end);
    end if;
  end if;
  if coalesce(p_tipo, '') = 'ATM' or position(' ATM ' in e) > 0 or position('CASH WITHDRAWAL' in v) > 0 or position('CASH DEPOSIT' in v) > 0 then
    return jsonb_build_object('clase', 'cajero', 'nombre', case when p_monto > 0 then 'Depósito de efectivo' else 'Retiro de cajero' end);
  end if;
  if position('ZELLE' in v) > 0 or position('VENMO' in v) > 0 or position('CASH' in v) > 0 then
    m := regexp_match(v, '(?:^| )(?:ZELLE|VENMO|CASH ?APP)(?: (?:PAYMENT|TRANSFER|INSTANT|PMT))* (?:TO|FROM) (.+)$');
    if m is not null or position(' ZELLE ' in e) > 0 or position(' VENMO ' in e) > 0 then
      if m is not null then
        foreach x in array string_to_array(m[1], ' ') loop
          continue when x = '';
          exit when translate(x, '0123456789', '') <> x or x in ('CONF', 'CONFIRMATION', 'REF', 'ID', 'MEMO', 'JPM', 'BAC', 'WFCT', 'ON', 'FOR', 'VIA');
          r := r || x;
          exit when cardinality(r) >= 4;
        end loop;
      end if;
      v_n := nullif(array_to_string(r, ' '), '');
      return jsonb_strip_nulls(jsonb_build_object(
        'clase', case when p_monto < 0 then 'zelle_a' else 'zelle_de' end,
        'clave', case when v_n is not null then 'Z' || case when p_monto < 0 then '>' else '<' end || ':' || v_n end,
        -- (el nombre como se escribe: «Zz Alfa Holdings Llc» no; las siglas —LLC, INC, lo que no lleva vocales— se quedan en mayúsculas)
        'nombre', coalesce((select string_agg(case when z.w in ('LLC', 'INC', 'CORP', 'LLP', 'PLLC', 'LP', 'PA', 'USA', 'DBA')
                                                        or translate(z.w, 'AEIOUY', '') = z.w then z.w else initcap(z.w) end,
                                              ' ' order by z.i)
                              from unnest(r) with ordinality as z(w, i)), 'Zelle')));
    end if;
    m := null;
  end if;
  if fn_banco_dice_nomina(v, p_memo) then
    return jsonb_build_object('clase', 'nomina', 'nombre', 'Nómina');
  end if;
  if coalesce(p_tipo, '') = 'XFER'
     or position('ONLINE TRANSFER' in v) > 0 or position('TRANSFER TO' in v) > 0 or position('TRANSFER FROM' in v) > 0
     or position(' XFER ' in e) > 0 or position(' AMEX ' in e) > 0 or position('AMERICAN EXPRESS' in v) > 0
     or position('CREDIT CARD' in v) > 0 or position('CREDIT CRD' in v) > 0
     or position('CARDMEMBER SERV' in v) > 0 or position('CARD MEMBER SERV' in v) > 0 then
    return jsonb_build_object('clase', 'transferencia', 'nombre', 'Entre cuentas');
  end if;
  -- («AUTOPAY» y «THANK YOU»: el abono que recibe la tarjeta, o un cargo que nombra una tarjeta. El cobro automático de un comercio, no)
  if (position('THANK YOU' in v) > 0 or position('AUTOPAY' in v) > 0)
     and (p_monto > 0
          or position('CHASE CARD' in v) > 0 or position('CAPITAL ONE' in v) > 0 or position('CITI CARD' in v) > 0
          or position('CITICARD' in v) > 0 or position(' DISCOVER ' in t) > 0 or position('BARCLAY' in v) > 0
          or position('EPAYMENT' in v) > 0 or position(' CARD ' in t) > 0
          or exists (select 1 from tarjetas tj
                      where coalesce(tj.activa, true) and nullif(btrim(coalesce(tj.ultimos4, '')), '') is not null
                        and position(' ' || tj.ultimos4 || ' ' in t) > 0)) then
    return jsonb_build_object('clase', 'transferencia', 'nombre', 'Entre cuentas');
  end if;
  if position('INTUIT' in v) > 0 or position('QBPAYMENTS' in v) > 0 or position('QUICKBOOKS' in v) > 0 or position('QB PAYMENTS' in v) > 0
     or position('STRIPE' in v) > 0 or position('SQUARE' in v) > 0 or position(' SQ ' in e) > 0 or position('PAYPAL' in v) > 0
     or position('CLOVER' in v) > 0 or position('BANKCARD' in v) > 0 or position('MERCHANT' in v) > 0 or position('WORLDPAY' in v) > 0 then
    m := regexp_match(v, c_proc);
  end if;
  if m is not null then
    x := case when m[1] in ('INTUIT', 'QBPAYMENTS', 'QUICKBOOKS', 'QB PAYMENTS') then 'INTUIT'
              when m[1] in ('SQUARE', 'SQ') then 'SQUARE'
              when m[1] in ('BANKCARD', 'MERCHANT') then 'TARJETAS' else m[1] end;
    v_n := case x when 'INTUIT' then 'Intuit Payments (QuickBooks)' when 'TARJETAS' then 'Cobros con tarjeta' else initcap(x) end;
  end if;
  if p_monto > 0 then
    if m is not null then
      return jsonb_build_object('clase', 'procesador', 'clave', 'P:' || x, 'nombre', v_n, 'proc', x);
    end if;
    -- quién paga: detrás de la marca del banco, si la hay; el nombre del canal no es de nadie
    m := regexp_match(v, '^(?:.* )?(?:BNF|B O|ORIGINATOR|REMITTER|ORDERING CUSTOMER) (.+)$');
    if m is null then
      m := regexp_match(v, '^(?:.* )?(?:RECD FROM|RECEIVED FROM|DEPOSIT FROM|PAYMENT FROM|CREDIT FROM) (.+)$');
    end if;
    if m is not null then
      v_n := fn_bandeja_comercio(regexp_replace(m[1], ' (REF|TRN|ID|SRF|OBI|RFB|IMAD|OMAD|BBI|SSN|ORIG ID|CO ENTRY|SEC|DESC|IND ID|IND NAME)( .*)?$', ''));
    elsif v ~ '^(REAL TIME (PAYMENT|TRANSFER)|RTP|FEDWIRE|FED WIRE|INCOMING (WIRE|DOMESTIC)|WIRE (TRANSFER|TYPE|IN|FROM)|DOMESTIC WIRE|INTERNATIONAL WIRE|CHIPS|BOOK TRANSFER|FUNDS TRANSFER|ACH CREDIT|ELECTRONIC DEPOSIT)( |$)' then
      v_n := null;
    else
      v_n := fn_bandeja_comercio(v);
    end if;
    return jsonb_strip_nulls(jsonb_build_object('clase', 'deposito', 'clave', 'D:' || v_n, 'nombre', coalesce(v_n, 'Depósito')));
  end if;
  -- lo que el procesador COBRA por los cobros con tarjeta: su propia clave
  if m is not null and (position(' FEE' in t) > 0 or position('DISCOUNT' in v) > 0 or position('PROCESSING' in v) > 0 or position(' MERCH' in t) > 0) then
    return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || x || ' COMISIONES', 'nombre', v_n || ' · comisiones de tarjeta', 'comision', true);
  end if;
  v_n := fn_bandeja_comercio(v);
  if v_n is null then
    return jsonb_build_object('clase', 'otro', 'nombre', 'Sin nombre');
  end if;
  -- un ayuntamiento o un condado: la clave lleva QUÉ cobra, si la descripción lo dice (un permiso, o la luz y el agua)
  if position(' CITY OF ' in t) > 0 or position(' COUNTY ' in t) > 0 or position(' TOWN OF ' in t) > 0 or position(' VILLAGE OF ' in t) > 0 then
    sg := fn_bandeja_sugerida(v);
    if sg->>'cuenta' = '5400' then
      return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || v_n || ' PERMISOS', 'nombre', v_n || ' · permisos');
    elsif sg->>'cuenta' = '6110' then
      return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || v_n || ' SERVICIOS', 'nombre', v_n || ' · luz y agua');
    end if;
  end if;
  return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || v_n, 'nombre', v_n);
end $$;
revoke execute on function public.fn_bandeja_contraparte(text, text, numeric, text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_contraparte(text, text, numeric, text, text) to authenticated;
comment on function public.fn_bandeja_contraparte(text, text, numeric, text, text) is 'c17: la contraparte de un movimiento del banco: {clase (cheque, cajero, zelle_a, zelle_de, nomina, transferencia, procesador, deposito, comercio, otro), clave (el grupo; nula si no dice quién: el canal de un pago no es de nadie; la de un ayuntamiento o un condado lleva qué cobra: PERMISOS o SERVICIOS; lo que cobra el propio emisor de la tarjeta, EMISOR INTERESES o EMISOR CARGOS, con `emisor`), nombre}.';


-- ---------------------------------------------------------------------
-- 6. LAS CATEGORÍAS EN DOS NIVELES (lo que Edgar ve) y la cuenta de cada
--    una. La cuenta exacta se puede cambiar en la tarjeta; lo que se guarda
--    en el libro es siempre la cuenta, con su nombre de siempre.
-- ---------------------------------------------------------------------
-- El catálogo, fila a fila (lo fijo: sin leer nada de la base).
-- (23-dic, C-F45) EL GRUPO «ES MÍO» DE UN DEPÓSITO: «Es mío, no de la empresa»
-- (dinero o un ingreso personal de Edgar que cayó en la cuenta de la empresa)
-- y «La devolución de algo mío», que se muda aquí desde «Otros ingresos». Las
-- dos son la acción «personal» contra 3200 y se distinguen por `tipo` («mio»
-- o «devolucion»). `pista`: la línea que dice en qué se diferencia cada una
-- de las cuatro respuestas que hablan de dinero de Edgar (la pantalla la
-- enseña al elegirla).
create or replace function public.fn_bandeja_cat()
returns table (orden int, grupo text, grupo_nombre text, lado text, clave text, nombre text, accion text, cuenta text, extra jsonb)
language sql immutable
set search_path = public, pg_temp
as $$
  select * from (values
    (101, 'costo',    'Costo de obra',     'gasto',   'material',      'Material',                              'gasto',        '5100', null::jsonb),
    (102, 'costo',    'Costo de obra',     'gasto',   'subcontratos',  'Subcontratos',                          'contratista',  '5200', null),
    (103, 'costo',    'Costo de obra',     'gasto',   'cuadrilla',     'Cuadrilla (mano de obra)',              'cuadrilla',    null,   null),
    (104, 'costo',    'Costo de obra',     'gasto',   'permisos',      'Permisos e inspecciones',               'gasto',        '5400', null),
    (105, 'costo',    'Costo de obra',     'gasto',   'equipo',        'Equipo y renta',                        'gasto',        '5300', null),
    (106, 'costo',    'Costo de obra',     'gasto',   'consumibles',   'Consumibles',                           'gasto',        '5500', null),
    (107, 'costo',    'Costo de obra',     'gasto',   'flete',         'Flete',                                 'gasto',        '5600', null),
    -- (14-dic, C-F30) lo que se compra sin obra todavía (para varias, o para tenerlo): un activo, no un gasto del mes
    (108, 'costo',    'Costo de obra',     'gasto',   'bodega',        'Material en bodega',                    'gasto',        '1300', null),
    (201, 'general',  'Gastos generales',  'gasto',   'camioneta',     'Camioneta y gasolina',                  'gasto',        '6300', null),
    (202, 'general',  'Gastos generales',  'gasto',   'peajes',        'Peajes',                                'gasto',        '6300', null),
    (203, 'general',  'Gastos generales',  'gasto',   'seguros',       'Seguros',                               'gasto',        '6200', null),
    (204, 'general',  'Gastos generales',  'gasto',   'telefono',      'Teléfono e internet',                   'gasto',        '6120', null),
    (205, 'general',  'Gastos generales',  'gasto',   'oficina',       'Oficina y software',                    'gasto',        '6500', null),
    (206, 'general',  'Gastos generales',  'gasto',   'comidas',       'Comidas',                               'gasto',        '6350', null),
    (207, 'general',  'Gastos generales',  'gasto',   'publicidad',    'Publicidad',                            'gasto',        '6700', null),
    (208, 'general',  'Gastos generales',  'gasto',   'profesionales', 'Profesionales (contador, abogado)',     'gasto',        '6600', null),
    (209, 'general',  'Gastos generales',  'gasto',   'herramienta',   'Herramienta menor y uniformes',         'gasto',        '6400', null),
    (210, 'general',  'Gastos generales',  'gasto',   'renta',         'Renta del local',                       'gasto',        '6100', null),
    (211, 'general',  'Gastos generales',  'gasto',   'servicios',     'Luz, agua y servicios',                 'gasto',        '6110', null),
    (212, 'general',  'Gastos generales',  'gasto',   'licencias',     'Licencias y cuotas',                    'gasto',        '6800', null),
    (213, 'general',  'Gastos generales',  'gasto',   'viajes',        'Viajes y alojamiento',                  'gasto',        '6360', null),
    (214, 'general',  'Gastos generales',  'gasto',   'banco',         'Cargos del banco y de la tarjeta',      'gasto',        '6130', null),
    (215, 'general',  'Gastos generales',  'gasto',   'impuestos',     'Impuestos y tasas de la empresa',       'gasto',        '9000', null),
    (301, 'otros',    'Otros gastos',      'gasto',   'intereses',     'Intereses',                             'gasto',        '7100', null),
    (302, 'otros',    'Otros gastos',      'gasto',   'multas',        'Multas y recargos',                     'gasto',        '7920', null),
    (303, 'otros',    'Otros gastos',      'gasto',   'donaciones',    'Donaciones',                            'gasto',        '7910', null),
    (304, 'otros',    'Otros gastos',      'gasto',   'otros_gastos',  'Otro gasto',                            'gasto',        '7900', null),
    (401, 'personal', 'Personal',          'gasto',   'retiro',        'Es mío, no de la empresa (retiro del accionista)', 'personal', '3200', null),
    (501, 'cobro',    'Cobro de obra',     'ingreso', 'factura',       'El pago de una factura',                'cobro',        null,   null),
    (502, 'cobro',    'Cobro de obra',     'ingreso', 'anticipo',      'Un anticipo de una obra (sin factura todavía)', 'anticipo', null, null),
    (550, 'mio',      'Es mío',            'ingreso', 'mio',           'Es mío, no de la empresa (dinero mío que cayó aquí)', 'personal', '3200',
       '{"tipo": "mio", "pista": "Dinero tuyo (un ingreso tuyo, un pago que era para ti) que entró a esta cuenta. Baja lo que llevas retirado. No es una venta ni un ingreso del negocio, y la empresa no te lo queda debiendo."}'),
    (551, 'mio',      'Es mío',            'ingreso', 'devolucion_mia', 'La devolución de algo mío (un cargo personal)', 'personal', '3200',
       '{"tipo": "devolucion", "devolucion": true, "pista": "Un cargo personal que pagaste desde la empresa y te devolvieron. Baja lo que llevas retirado."}'),
    (601, 'ingresos', 'Otros ingresos',    'ingreso', 'otro_ingreso',  'Otro ingreso (una recompensa, un premio)', 'otro_ingreso', '4900', null),
    (602, 'ingresos', 'Otros ingresos',    'ingreso', 'intereses_banco', 'Intereses que paga el banco',         'otro_ingreso', '4910', null),
    (603, 'ingresos', 'Otros ingresos',    'ingreso', 'devolucion',    'La devolución de una compra',           'gasto',        null,   '{"devolucion": true}'),
    (701, 'prestamo', 'Préstamo o aporte', 'ingreso', 'prestamo',      'Dinero de un préstamo',                 'prestamo',     '2540', null),
    (702, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_prestado',  'Dinero mío que le presto a la empresa', 'aporte',       '2900', '{"tipo": "prestamo_accionista", "pista": "Lo pones tú para que la empresa lo use, y la empresa te lo queda debiendo."}'),
    (703, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_aportado',  'Dinero mío que aporto a la empresa',    'aporte',       '3100', '{"tipo": "aportacion", "pista": "Lo pones tú como capital de la empresa: la empresa no te lo queda debiendo."}'),
    (801, 'cuentas',  'Entre tus cuentas', 'ambos',   'traspaso',      'Un traspaso entre mis cuentas o el pago de mi tarjeta', 'traspaso', null, null)) as t(orden, grupo, grupo_nombre, lado, clave, nombre, accion, cuenta, extra)
$$;
revoke execute on function public.fn_bandeja_cat() from public, anon, service_role;
grant  execute on function public.fn_bandeja_cat() to authenticated;
comment on function public.fn_bandeja_cat() is 'c17: el catálogo de categorías de la Bandeja, fila a fila (grupo, categoría, acción de la lista cerrada, cuenta de fábrica y, en `extra`, lo que la distingue: el tipo, la pista que la explica).';

create or replace function public.fn_bandeja_categorias() returns jsonb
language sql stable
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_agg(z.g order by z.orden), '[]'::jsonb)
    from (select min(c.orden) as orden,
                 jsonb_build_object('clave', c.grupo, 'nombre', c.grupo_nombre, 'lado', c.lado,
                                    'sub', jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                             'clave', c.clave, 'nombre', c.nombre, 'accion', c.accion, 'cuenta', c.cuenta,
                                             'cuenta_nombre', k.nombre, 'cuenta_en', k.nombre_en,
                                             'obra', case when k.regla_obra = 'obligatoria' or c.accion = 'contratista' then true end))
                                           || coalesce(c.extra, '{}'::jsonb) order by c.orden)) as g
            from fn_bandeja_cat() c
            left join cuentas k on k.codigo = c.cuenta
           where c.cuenta is null or (k.codigo is not null and k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true))
           group by c.grupo, c.grupo_nombre, c.lado) z
$$;
revoke execute on function public.fn_bandeja_categorias() from public, anon, service_role;
grant  execute on function public.fn_bandeja_categorias() to authenticated;
comment on function public.fn_bandeja_categorias() is 'c17: las categorías en dos niveles que ve Edgar (Costo de obra, Gastos generales, Otros gastos, Personal; Cobro de obra, Es mío, Otros ingresos, Préstamo o aporte, Entre tus cuentas), cada una con su acción de la lista cerrada y su cuenta de fábrica.';

-- El nombre llano de una cuenta: el de su categoría («Material»,
-- «Camioneta y gasolina») o, si no tiene, el de la cuenta. (Tercera vuelta:
-- los nombres van aquí en su propia lista —la primera categoría de cada
-- cuenta del catálogo de arriba; la prueba 5 comprueba que digan lo mismo—
-- porque esta función se llama una o dos veces por tarjeta, y leyendo el
-- catálogo cada vez se iba en ella la cuarta parte de la lectura de la
-- Bandeja.)
create or replace function public.fn_bandeja_cuenta_llana(p_cuenta text) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v text;
begin
  v := case p_cuenta
         when '5100' then 'Material'
         when '5200' then 'Subcontratos'
         when '5400' then 'Permisos e inspecciones'
         when '5300' then 'Equipo y renta'
         when '5500' then 'Consumibles'
         when '5600' then 'Flete'
         when '1300' then 'Material en bodega'
         when '6300' then 'Camioneta y gasolina'
         when '6200' then 'Seguros'
         when '6120' then 'Teléfono e internet'
         when '6500' then 'Oficina y software'
         when '6350' then 'Comidas'
         when '6700' then 'Publicidad'
         when '6600' then 'Profesionales (contador, abogado)'
         when '6400' then 'Herramienta menor y uniformes'
         when '6100' then 'Renta del local'
         when '6110' then 'Luz, agua y servicios'
         when '6800' then 'Licencias y cuotas'
         when '6360' then 'Viajes y alojamiento'
         when '6130' then 'Cargos del banco y de la tarjeta'
         when '9000' then 'Impuestos y tasas de la empresa'
         when '7100' then 'Intereses'
         when '7920' then 'Multas y recargos'
         when '7910' then 'Donaciones'
         when '7900' then 'Otro gasto'
         when '3200' then 'Es mío, no de la empresa (retiro del accionista)'
         when '4900' then 'Otro ingreso (una recompensa, un premio)'
         when '4910' then 'Intereses que paga el banco'
       end;
  if v is null then
    select k.nombre into v from cuentas k where k.codigo = p_cuenta;
  end if;
  return coalesce(v, p_cuenta);
end $$;
revoke execute on function public.fn_bandeja_cuenta_llana(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cuenta_llana(text) to authenticated;
comment on function public.fn_bandeja_cuenta_llana(text) is 'c17: el nombre llano de una cuenta (el de su categoría de la Bandeja, o el de la cuenta).';

-- LO QUE SUGIERE LA DESCRIPCIÓN del banco, antes de que Edgar diga nada: las
-- marcas corrientes del oficio y de la casa. Mira la descripción ENTERA
-- (normalizada), no el nombre ya recortado: «GOOGLE *YOUTUBE» y «MICROSOFT
-- *XBOX» son de la casa, «GOOGLE ADS» es publicidad, y una plataforma sola
-- («GOOGLE», «MICROSOFT», «APPLE», «AMAZON») no sugiere nada. Lo de un
-- ayuntamiento o un condado es un permiso solo si lo dice (PERMIT, BLDG,
-- BUILDING, BOCC…): su recibo de luz y agua va a servicios, la renovación de
-- la licencia (DBPR) a licencias, y el recaudador (TAX COLLECTOR), a nada.
-- Es solo una sugerencia: nunca entra sola por esto. {accion, cuenta} o nulo.
-- CÓMO ESTÁ HECHA (tercera vuelta): una lista de palabras por regla, y se
-- busca cada una en la descripción (sin expresiones regulares: eran quince,
-- y con las de la contraparte pasaban de las 32 que Postgres guarda
-- compiladas). Cada entrada lleva delante las dos letras de su regla; un
-- espacio delante de la palabra quiere decir «empieza una palabra» y uno
-- detrás, «la termina» (« HULU » es la palabra entera; « TOLL», lo que
-- empieza por TOLL; «DISNEY», en cualquier sitio). Las reglas se miran en
-- el orden de abajo y gana la primera.
create or replace function public.fn_bandeja_sugerida(p_desc text) returns jsonb
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  c_pat constant text[] := array[
    -- pe: lo personal (la casa, los juegos, la comida a domicilio, lo comprado a plazos, la hipoteca)
    'peNETFLIX', 'peSPOTIFY', 'pe HULU ', 'peDISNEY', 'pe HBO ', 'pePARAMOUNT', 'pePEACOCK', 'peYOUTUBE', 'pePLAYSTATION', 'pe XBOX ',
    'peGAME PASS', 'peNINTENDO', 'pe STEAM', 'peEPIC GAMES', 'peROBLOX', 'peTWITCH', 'peDOORDASH', 'peUBER EATS', 'peGRUBHUB',
    'peINSTACART', 'peKLARNA', 'peAFFIRM', 'peAFTERPAY', 'peSEZZLE', 'peMORTGAGE',
    -- pu: publicidad
    'puFACEBK', 'puFACEBOOK', 'puMETA ADS', 'puGOOGLE ADS', 'pu ADWORDS ', 'pu YELP ', 'pu ANGI ', 'puTHUMBTACK', 'puHOMEADVISOR',
    'puVISTAPRINT',
    -- pr + fe: lo que un procesador de tarjetas COBRA por los cobros (no es la suscripción de QuickBooks)
    'pr INTUIT ', 'prQBPAYMENTS', 'prQUICKBOOKS', 'prQB PAYMENTS', 'pr STRIPE ', 'pr SQUARE ', 'pr PAYPAL ', 'pr CLOVER ', 'prBANKCARD',
    'pr MERCHANT ', 'prWORLDPAY',
    'fe FEE', 'feDISCOUNT', 'fePROCESSING', 'fe MERCH',
    -- ma: material de obra
    'maHOME DEPOT', 'ma LOWES ', 'ma LOWE S ', 'ma CED ', 'maGRAYBAR', 'ma PLATT ', 'ma REXEL ', 'maELECTRIC SUPPLY', 'maELECTRICAL SUPPLY',
    'maCITY ELECTRIC', 'ma CES ', 'maFERGUSON', 'maGRAINGER', 'maACE HARDWARE', 'maMENARDS', 'ma WESCO ', 'maWINSUPPLY',
    'maELLIOTT ELECTRIC', 'maMAYER ELECTRIC',
    -- he: herramienta menor · re: renta de equipo
    'heHARBOR FREIGHT', 'heNORTHERN TOOL',
    'reSUNBELT', 'reUNITED RENTALS', 'reHERC RENTALS',
    -- ga: la camioneta (gasolina, peajes, refacciones)
    'ga SHELL ', 'gaCHEVRON', 'gaEXXON', 'ga MOBIL ', 'ga BP ', 'ga WAWA ', 'gaRACETRAC', 'gaSUNOCO', 'gaMARATHON', 'gaCIRCLE K',
    'ga7 ELEVEN', 'gaSPEEDWAY', 'gaMURPHY', 'gaBUC EE', 'ga CITGO ', 'ga VALERO ', 'gaSUNPASS', 'ga E PASS ', 'ga EPASS ', 'ga TOLL',
    'gaAUTOZONE', 'gaO REILLY', 'gaOREILLY', 'gaADVANCE AUTO', 'gaJIFFY LUBE', 'gaDISCOUNT TIRE',
    -- go + ut: los servicios de un ayuntamiento o un condado · lu: la compañía de la luz
    'go CITY OF ', 'go COUNTY ', 'go TOWN OF ', 'go VILLAGE OF ',
    'utUTILIT', 'ut WATER ', 'utSEWER', 'ut ELECTRIC ', 'utSOLID WASTE', 'utGARBAGE',
    'lu FPL ', 'luFLORIDA POWER', 'luDUKE ENERGY', 'lu TECO ',
    -- tx: el recaudador (no se sugiere nada) · li: licencias · pm: permisos
    'txTAX COLLECTOR',
    'li DBPR ',
    'pm PERMIT', 'pm BLDG ', 'pmBUILDING DEP', 'pmBUILDING DIV', 'pmBUILDING SERV', 'pmBUILDING SAFETY', 'pmBUILDING INSP', 'pm BOCC ',
    'pm INSPECTION', 'pmGROWTH M', 'pmCODE ENF', 'pm ZONING',
    -- te: teléfono e internet · se: seguros
    'teVERIZON', 'teT MOBILE', 'teTMOBILE', 'te ATT ', 'teCOMCAST', 'teXFINITY', 'teSPECTRUM',
    'sePROGRESSIVE', 'se GEICO ', 'seSTATE FARM', 'seALLSTATE', 'seINSURANCE', 'se NEXT INS',
    -- of: oficina y software
    'ofQUICKBOOKS', 'ofQBOOKS', 'of INTUIT ', 'ofGOOGLE WORKSPACE', 'ofGOOGLE GSUITE', 'ofGOOGLE STORAGE', 'ofGOOGLE CLOUD', 'ofGOOGLE ONE',
    'ofGOOGLE DOMAINS', 'of GSUITE ', 'ofMICROSOFT 365', 'ofMICROSOFT OFFICE', 'ofOFFICE 365', 'of ADOBE ', 'ofDROPBOX', 'of ZOOM ',
    'ofOPENAI', 'ofANTHROPIC', 'ofGODADDY', 'of WIX ', 'ofSUPABASE', 'ofGITHUB',
    -- co: comidas
    'coMCDONALD', 'coBURGER KING', 'co WENDY', 'coCHICK FIL', 'co SUBWAY ', 'coSTARBUCKS', 'coDUNKIN', 'coTACO BELL', 'coCHIPOTLE',
    'coPOLLO TROPICAL', 'coRESTAURANT', 'co PIZZA', 'co GRILL ', 'co CAFE '];
  p  text;
  h  text[];
begin
  if p_desc is null then
    return null;
  end if;
  -- (lo que no es letra ni número separa palabras, como en la descripción normalizada de c6)
  p := ' ' || translate(upper(p_desc), '#&*.,;:/\-_()[]''"+=!?@$%', '                          ') || ' ';
  select array_agg(distinct left(x.x, 2)) into h from unnest(c_pat) as x(x) where position(substr(x.x, 3) in p) > 0;
  if h is null then
    return null;
  end if;
  return case
    when 'pe' = any (h) then jsonb_build_object('accion', 'personal', 'cuenta', '3200')
    when 'pu' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6700')
    when 'pr' = any (h) and 'fe' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6130')
    when 'ma' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '5100')
    when 'he' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6400')
    when 're' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '5300')
    when 'ga' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6300')
    -- lo de un ayuntamiento, un condado o la compañía de la luz: los servicios no son un permiso
    when ('go' = any (h) and 'ut' = any (h)) or 'lu' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6110')
    when 'tx' = any (h) then null
    when 'li' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6800')
    when 'pm' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '5400')
    when 'te' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6120')
    when 'se' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6200')
    when 'of' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6500')
    when 'co' = any (h) then jsonb_build_object('accion', 'gasto', 'cuenta', '6350')
  end;
end $$;
revoke execute on function public.fn_bandeja_sugerida(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sugerida(text) to authenticated;
comment on function public.fn_bandeja_sugerida(text) is 'c17: lo que sugiere la descripción del banco de un comercio corriente (material, gasolina, permisos, servicios, lo personal…): {accion, cuenta} o nulo. Solo sugiere: nada entra solo por esto.';

-- ¿VALE LO RECORDADO PARA ESTE CARGO? Lo que Edgar dijo de un comercio vale
-- para lo que el banco describe como entonces. Si la descripción de AHORA
-- sugiere algo (un permiso) que no es ni lo recordado (la luz) ni lo que
-- sugería la descripción con que se enseñó (bandeja_memoria.sugerida), es
-- otra cosa con el mismo nombre: lo recordado no se aplica ni entra solo; se
-- propone por la descripción y se pregunta. p_recordado y p_sugerida:
-- «accion|cuenta» (lo que la regla dice, y lo que sugería entonces).
create or replace function public.fn_bandeja_memoria_vale(p_recordado text, p_sugerida text, p_desc_norm text) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  sg jsonb := fn_bandeja_sugerida(p_desc_norm);
  v  text;
begin
  if sg is null then
    return true;
  end if;
  v := (sg->>'accion') || '|' || coalesce(sg->>'cuenta', '');
  return v = coalesce(p_recordado, '') or v = coalesce(p_sugerida, '');
end $$;
revoke execute on function public.fn_bandeja_memoria_vale(text, text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_memoria_vale(text, text, text) to authenticated;
comment on function public.fn_bandeja_memoria_vale(text, text, text) is 'c17: si lo recordado de un comercio vale para un cargo: no, cuando la descripción de ahora sugiere otra cosa que lo recordado y que lo que sugería la descripción con que se enseñó (el permiso y la luz de una misma ciudad).';


-- LAS CUENTAS PROPIAS entre las que se traspasa dinero: los bancos (10xx) y
-- las tarjetas dadas de alta; sin las cuentas de paso de los cobros en
-- línea (las de stripe_config, si p1 está pegado: ahí no se traspasa a mano).
create or replace function public.fn_bandeja_cuentas_propias() returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_paso text[] := '{}';
begin
  if to_regclass('public.stripe_config') is not null then
    begin
      execute 'select array_remove(array[max(cuenta_puente), max(cuenta_paso)], null) from public.stripe_config' into v_paso;
    exception when others then
      v_paso := '{}';
    end;
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('codigo', k.codigo, 'nombre', k.nombre,
                                                       'tarjeta', exists (select 1 from tarjetas t where t.cuenta = k.codigo))
                                    order by k.codigo), '[]'::jsonb)
            from cuentas k
           where k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true) and not (k.codigo = any (coalesce(v_paso, '{}')))
             and (k.codigo ~ '^10[0-9]{2}$' or exists (select 1 from tarjetas t where t.cuenta = k.codigo)));
end $$;
revoke execute on function public.fn_bandeja_cuentas_propias() from public, anon, service_role;
grant  execute on function public.fn_bandeja_cuentas_propias() to authenticated;
comment on function public.fn_bandeja_cuentas_propias() is 'c17: las cuentas propias entre las que se traspasa dinero (bancos 10xx y tarjetas dadas de alta, sin las de paso de Stripe): [{codigo, nombre, tarjeta}].';


-- ---------------------------------------------------------------------
-- 7. LO QUE LA APP YA SABE y conecta: las facturas con saldo (y cuáles marcó
--    Edgar cobradas en Proyectos), los prestamistas, la obra del día.
-- ---------------------------------------------------------------------
-- Un monto que llega como texto o número en un JSON: nulo si no lo es.
create or replace function public.fn_bandeja_num(p text) returns numeric
language sql immutable
set search_path = public, pg_temp
as $$ select case when btrim(coalesce(p, '')) ~ '^-?[0-9]{1,12}(\.[0-9]{1,4})?$' then round(btrim(p)::numeric, 2) end $$;
revoke execute on function public.fn_bandeja_num(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_num(text) to authenticated;
comment on function public.fn_bandeja_num(text) is 'c17: un monto de un JSON (texto o número) a numeric con dos decimales; nulo si no es un monto.';

-- (Sexta vuelta, 6b) UN MONTO ESCRITO POR EDGAR en una casilla de la Bandeja
-- (los intereses de un pago de la línea; el capital y el interés de una
-- cuota, según su estado de cuenta). «61.37», «$61.37» y «1,000.00» valen.
-- Una coma que NO es de miles («61,37», «6,5») NO SE LEE: antes las comas se
-- quitaban sin mirar, y «6,50» entraba como $650.00 de intereses.
-- (C-F2, 27-nov) UN BLANCO DENTRO DEL NÚMERO TAMPOCO SE LEE: antes se
-- quitaban todos los espacios (y los «$») de donde estuvieran, y «6 50»
-- entraba como $650.00. Ahora de dentro del número NO SE QUITA NADA, salvo
-- las comas de miles: se quitan solo los blancos de los extremos, un «$»
-- delante o detrás y los blancos pegados a él («61.37», «$61.37»,
-- «$ 61.37», « 61.37 », «61.37 $»). Blanco es un espacio, un tabulador o un
-- salto de línea, los espacios de no separación (U+00A0, U+2007, U+202F),
-- los demás espacios de Unicode y los de ancho cero (U+200B, U+200C, U+200D,
-- U+2060, U+FEFF). Van escritos por su código: lo que [[:space:]] toma por
-- espacio depende de la base (con C.UTF-8 no lo son ni U+00A0 ni los de
-- ancho cero). Lo demás que no se ve NO es un blanco y no se quita ni de los
-- extremos (una marca de dirección como U+202E puede dar la vuelta a las
-- cifras en la pantalla: se leería otro monto que el que se ve): con ello el
-- texto no es un número. No se admite signo. Devuelve el texto limpio (sin
-- «$», sin los blancos de los extremos y sin las comas de miles), para
-- fn_bandeja_num; «coma» si trae una coma que no es de miles; «espacio» si
-- queda un blanco dentro; nulo si no hay nada escrito.
create or replace function public.fn_bandeja_monto_escrito(p text) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when z.t = '' then null
              when position(' ' in z.t) > 0 then 'espacio'
              when position(',' in z.t) > 0 and z.t !~ '^[0-9]{1,3}(,[0-9]{3})+(\.[0-9]{1,2})?$' then 'coma'
              else replace(z.t, ',', '') end
    from (select regexp_replace(regexp_replace(btrim(regexp_replace(coalesce(p, ''),
                   '[\u0009-\u000D\u0085\u00A0\u1680\u2000-\u200D\u2028\u2029\u202F\u205F\u2060\u3000\uFEFF]', ' ', 'g')),
                 '^[$] *', ''), ' *[$]$', '') as t) z
$$;
revoke execute on function public.fn_bandeja_monto_escrito(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_monto_escrito(text) to authenticated;
comment on function public.fn_bandeja_monto_escrito(text) is 'c17: un monto escrito por Edgar en una casilla de la Bandeja, limpio para leerlo («$1,000.00» → «1000.00»; solo se quitan los blancos de los extremos, un «$» delante o detrás y las comas de miles); «coma» si trae una coma que no es de miles («61,37»: no se lee, se pide con punto); «espacio» si trae un blanco dentro del número («6 50»: no se lee, no es un monto); nulo si está vacío.';

-- LAS FACTURAS CON SALDO EN EL LIBRO (las que un depósito puede pagar: las
-- del puente y las de antes del corte que entraron con la apertura), con su
-- obra, su cliente y si Edgar ya la marcó cobrada en Proyectos.
create or replace function public.fn_bandeja_facturas() returns jsonb
language sql stable
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
           'id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id, 'obra', p.nombre, 'cliente', p.cliente, 'fecha', f.fecha,
           'monto', f.monto, 'saldo', coalesce(f.saldo_cxc, 0), 'retencion', nullif(coalesce(f.saldo_retencion, 0), 0),
           'marcada', coalesce(f.pagada, false) or f.cobrada_el is not null,
           'cobrada_el', (f.cobrada_el at time zone 'America/New_York')::date, 'metodo', fa.metodo_cobro))
           order by f.fecha desc, f.id desc), '[]'::jsonb)
    from facturas_cobro f
    join facturas fa on fa.id = f.id
    left join proyectos p on p.id = f.proyecto_id
   where coalesce(f.estado, 'emitida') <> 'anulada' and (coalesce(f.saldo_cxc, 0) > 0 or coalesce(f.saldo_retencion, 0) > 0)
$$;
revoke execute on function public.fn_bandeja_facturas() from public, anon, service_role;
grant  execute on function public.fn_bandeja_facturas() to authenticated;
comment on function public.fn_bandeja_facturas() is 'c17: las facturas con saldo en el libro (lo que un depósito puede pagar), con su obra, su cliente y si están marcadas cobradas en Proyectos.';

-- ¿QUÉ FACTURAS PAGA ESTE DEPÓSITO? Entre TODAS las que tienen saldo y son
-- de su fecha o anteriores (no las doce más cercanas: con más facturas
-- abiertas que esas, «la única» no lo era), UNA sola o varias juntas que:
--   · sumen el depósito AL CENTAVO; o,
--   · si lo deposita un procesador de tarjetas (p_proc: INTUIT, STRIPE,
--     SQUARE…), lo sumen NETO DE SU COMISIÓN, calculada factura a factura
--     con UNA de las tarifas de ese procesador (bandeja_config.tarifas: un
--     tanto por ciento más un fijo). No «lo que quepa hasta un 3.5 %»: con
--     una docena de facturas abiertas casi cualquier depósito cabía en
--     alguna combinación, y la app recomendaba facturas equivocadas más
--     veces de las que acertaba.
-- CUÁNTAS FACTURAS JUNTAS se buscan lo decide CUÁNTAS HAY: con muchas
-- facturas por cobrar, que tres o cuatro sumen un depósito al centavo puede
-- ser pura casualidad (con cien, casi cualquier monto es la suma de algunas
-- cuatro). Se buscan juegos de hasta cuatro solo mientras las combinaciones
-- posibles (por las tarifas que se prueban) no pasen de veinte mil; si no,
-- de tres, de dos, o la factura sola. Lo que no se busca no se recomienda:
-- se pregunta (y Edgar lo dice con sus palabras).
-- Primero entre las MARCADAS COBRADAS en Proyectos (Edgar ya dijo que esas
-- se pagaron); si entre ellas no hay respuesta, entre todas. Solo contesta
-- si la respuesta es ÚNICA en su escalón: exacto, antes que con una tarifa
-- que Edgar ya CONFIRMÓ (la de un lote que aprobó: veces), antes que con las
-- demás de la lista (NO «menos facturas antes que más»): {facturas: [{id,
-- num, obra, monto}], comision, bruto, marcadas, tarifa}. Con varias igual
-- de buenas, {varias: n}: se pregunta. Sin ninguna, nulo.
-- (Tercera vuelta) LAS TARIFAS DE LA LISTA SE PRUEBAN SIEMPRE: antes, con una
-- confirmada solo se probaban las confirmadas, y confirmar el primer lote de
-- tarjeta (2.99 %) dejaba sin reconocer el depósito pagado por transferencia
-- (1 %); y una «comisión» rara aprendida de un solo cobro apagaba todas las
-- buenas. Y YA NO HAY «RESPALDO» (la única combinación que cabía hasta el
-- 3.5 %, «míralo bien»): con diez facturas por cobrar acertaba tres de cada
-- cuatro veces y las demás recomendaba facturas que no eran. Un procesador
-- con una tarifa que no está en la lista se contesta una vez a mano (o
-- diciéndolo) y su tarifa queda apuntada: el siguiente lote ya se reconoce.
drop function if exists public.fn_bandeja_cobro_de(jsonb, numeric, date, boolean);
create or replace function public.fn_bandeja_cobro_de(p_facturas jsonb, p_monto numeric, p_fecha date, p_proc text default null)
returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_f     jsonb;
  v_fn    jsonb;
  v_tar   jsonb := '[]'::jsonb;
  v_res   jsonb;
  v_n     int;
  v_t     int;
  v_k     int;
  n       numeric;
  n_marc  int;
  c_tope  constant numeric := 20000;
begin
  if p_monto is null or p_monto <= 0 or jsonb_typeof(p_facturas) is distinct from 'array' then
    return null;
  end if;
  -- (lo que a cada factura se le puede cobrar: su saldo; y a la que ya solo le queda su retención, la retención)
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', (x->>'id')::bigint, 'num', x->>'num', 'saldo', y.s, 'obra', x->>'obra', 'fecha', x->>'fecha',
           'marcada', coalesce((x->>'marcada')::boolean, false)
                      and (x->>'cobrada_el' is null or (x->>'cobrada_el')::date between p_fecha - 12 and p_fecha + 3))), '[]'::jsonb)
    into v_f
    from jsonb_array_elements(p_facturas) x
    cross join lateral (select case when coalesce((x->>'saldo')::numeric, 0) > 0 then (x->>'saldo')::numeric
                                    else coalesce((x->>'retencion')::numeric, 0) end as s) y
   where y.s > 0 and (x->>'fecha')::date <= p_fecha and y.s <= p_monto * 1.05 + 5;
  if jsonb_array_length(v_f) = 0 then
    return null;
  end if;
  if p_proc is not null then
    -- las tarifas de ese procesador, todas; «conf»: la que Edgar ya confirmó con un lote (una de la lista, una vez; una aprendida, dos)
    select coalesce(jsonb_agg(y || jsonb_build_object('conf', coalesce((y->>'veces')::int, 0) >= case when y->>'origen' = 'aprendida' then 2 else 1 end)),
                    '[]'::jsonb)
      into v_tar
      from bandeja_config g, jsonb_array_elements(g.tarifas) y
     where g.id = 1 and y->>'proc' = p_proc and jsonb_typeof(y->'pct') = 'number';
  end if;
  v_t := 1 + jsonb_array_length(v_tar);
  select count(*) into n_marc from jsonb_array_elements(v_f) x where (x->>'marcada')::boolean;
  -- nivel 1: solo las marcadas cobradas en Proyectos; nivel 2: todas
  for v_niv in 1 .. 2 loop
    if v_niv = 1 then
      continue when n_marc = 0;
      select jsonb_agg(x) into v_fn from jsonb_array_elements(v_f) x where (x->>'marcada')::boolean;
    else
      continue when n_marc = jsonb_array_length(v_f);
      v_fn := v_f;
    end if;
    n := jsonb_array_length(v_fn);
    -- hasta cuántas juntas: mientras las combinaciones (por cada tarifa que se prueba) no pasen del tope
    v_k := case when n * (n - 1) * (n - 2) * (n - 3) / 24 * v_t <= c_tope then 4
                when n * (n - 1) * (n - 2) / 6 * v_t <= c_tope then 3
                when n * (n - 1) / 2 * v_t <= c_tope then 2
                else 1 end;
    with f as materialized (
      select * from jsonb_to_recordset(v_fn) as x(id bigint, num text, saldo numeric, obra text, fecha date, marcada boolean)),
    t as materialized (
      -- (esc: el escalón de la respuesta. 0: suman al centavo; 1: con una tarifa confirmada; 2: con otra de la lista)
      select 0 as tn, 0::numeric as pct, 0::numeric as fijo, null::numeric as tope, 0 as esc
      union all
      select (row_number() over ())::int, (y->>'pct')::numeric, coalesce((y->>'fijo')::numeric, 0), (y->>'tope')::numeric,
             case when (y->>'conf')::boolean then 1 else 2 end
        from jsonb_array_elements(v_tar) y),
    -- cada factura con cada tarifa: lo que llega al banco de ella
    i as materialized (
      select f.id, t.tn,
             f.saldo - case when t.tn = 0 then 0 else least(round(f.saldo * t.pct / 100 + t.fijo, 2), coalesce(t.tope, f.saldo)) end as neto
        from f cross join t),
    p as materialized (
      select a.tn, a.id as i1, b.id as i2, a.neto + b.neto as neto
        from i a join i b on b.tn = a.tn and b.id > a.id
       where v_k >= 2 and a.neto + b.neto <= p_monto + 0.02),
    sol as (
      -- (con comisión, un centavo de holgura: cómo redondea cada procesador el medio centavo no se sabe)
      select array[i.id] as ids, i.tn from i where abs(i.neto - p_monto) <= case when i.tn = 0 then 0 else 0.01 end
      union all
      select array[p.i1, p.i2], p.tn from p where abs(p.neto - p_monto) <= case when p.tn = 0 then 0 else 0.01 end
      union all
      select array[p.i1, p.i2, i.id], p.tn
        from p
        cross join generate_series(-1, 1) as o(c)
        join i on i.tn = p.tn and i.neto = p_monto - p.neto + o.c / 100.0 and i.id > p.i2
       where v_k >= 3 and (p.tn > 0 or o.c = 0)
      union all
      select array[a.i1, a.i2, b.i1, b.i2], a.tn
        from p a
        cross join generate_series(-1, 1) as o(c)
        join p b on b.tn = a.tn and b.neto = p_monto - a.neto + o.c / 100.0 and b.i1 > a.i2
       where v_k >= 4 and (a.tn > 0 or o.c = 0)),
    -- (un mismo juego de facturas puede casar con dos tarifas: es UNA respuesta; la de mejor escalón)
    s2 as (select distinct on (s.ids) s.ids, s.tn, t.esc from sol s join t on t.tn = s.tn order by s.ids, t.esc, s.tn),
    s3 as (select s2.ids, s2.tn, s2.esc, cardinality(s2.ids) as cnt,
                  (select count(*) from f where f.id = any (s2.ids) and f.marcada) as marc,
                  (select sum(f.saldo) from f where f.id = any (s2.ids)) as suma
             from s2),
    mejor as (select * from s3 where s3.esc = (select min(z.esc) from s3 z))
    select (select count(*) from mejor),
           (select jsonb_build_object(
                     'facturas', (select jsonb_agg(jsonb_build_object('id', f.id, 'num', f.num, 'obra', f.obra, 'monto', f.saldo) order by f.fecha, f.id)
                                    from f where f.id = any (m.ids)),
                     'comision', nullif(m.suma - p_monto, 0), 'bruto', m.suma, 'marcadas', m.marc,
                     'tarifa', (select jsonb_strip_nulls(jsonb_build_object('pct', t.pct, 'fijo', t.fijo, 'tope', t.tope)) from t where t.tn = m.tn and t.tn > 0))
              from mejor m limit 1)
      into v_n, v_res;
    if v_n = 1 then
      return jsonb_strip_nulls(v_res);
    elsif v_n > 1 then
      return jsonb_build_object('varias', v_n);
    end if;
  end loop;
  return null;
end $$;
revoke execute on function public.fn_bandeja_cobro_de(jsonb, numeric, date, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cobro_de(jsonb, numeric, date, text) to authenticated;
comment on function public.fn_bandeja_cobro_de(jsonb, numeric, date, text) is 'c17: las facturas con saldo (una, o varias juntas: hasta cuatro mientras haya pocas por cobrar; con muchas, menos, para que una suma no cuadre por casualidad) que explican un depósito al centavo o, de un procesador de tarjetas, netas de su comisión según una de sus tarifas (factura a factura; las confirmadas, antes); primero entre las marcadas cobradas en Proyectos. Solo si la respuesta es única; {varias} si hay que preguntar.';

-- (23-dic-2026, C-F45) LO QUE HAY POR COBRAR QUE CASA JUSTO CON UN DEPÓSITO.
-- «Es mío, no de la empresa» (y la devolución, el aporte y el otro ingreso)
-- dicen que un depósito NO es el pago de un cliente. Si hay algo por cobrar
-- que casa justo con él, eso no se contesta con un toque ni se da por una
-- suposición: la recomendación se vuelve un aviso y registrar pide el porqué
-- escrito después de leerlo (fn_bandeja_recomendar, fn_bandeja_hacer). c6
-- mira las facturas fechadas hasta el día del depósito, de una en una o de
-- dos en dos; aquí se miran también la fechada hasta 3 días después, las que
-- lo suman entre varias, el pagador de un cliente, lo recordado de ese
-- remitente como cobro y el remitente que se llama como un cliente con
-- facturas por cobrar. (24-dic) Y el depósito de un procesador de tarjetas
-- (Stripe, Intuit…), aunque ninguna factura case: es lo que pagan los
-- clientes. Devuelve una frase llana (la primera que encuentre, en ese
-- orden) o nulo. p_facturas: las de fn_bandeja_facturas(), si ya se
-- tienen. Solo lee.
-- (Revisión del 23-dic) Las facturas de fn_bandeja_facturas() son las que
-- tienen saldo EN EL LIBRO. Una factura emitida que no está en el libro (de
-- antes del corte, o que todavía no ha entrado), ni cobrada ni anulada, por
-- justo el monto del depósito también frena: se mira aparte (paso 2b), una
-- por una, y la frase dice que no está en el libro.
create or replace function public.fn_bandeja_deposito_exacto(p_movimiento uuid, p_facturas jsonb default null)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  m    movimientos_banco;
  c    jsonb;
  f    jsonb;
  cb   jsonb;
  v    text;
  n    text[];
  c_no constant text[] := array['LLC', 'INC', 'CORP', 'LLP', 'PLLC', 'THE', 'AND', 'DEL', 'LOS', 'LAS', 'ZELLE'];
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto <= 0 then
    return null;
  end if;
  -- 1. un cobro anotado, vigente y sin su depósito, de esta cuenta y este monto (la regla de c6: 30 días antes, 3 después)
  select format('hay un cobro anotado el %s por %s que todavía no tiene su depósito', fn_bandeja_dia(k.fecha), fn_bandeja_usd(k.monto)) into v
    from cobros k
   where k.estado = 'vigente' and k.movimiento_id is null and k.cuenta = m.cuenta and k.monto = m.monto
     and k.fecha between m.fecha - 30 and m.fecha + 3
   order by k.fecha, k.id limit 1;
  if v is not null then
    return v;
  end if;
  f := case when jsonb_typeof(p_facturas) = 'array' then p_facturas else fn_bandeja_facturas() end;
  -- 2. UNA factura que tiene por cobrar justo este monto (su saldo, su retención o los dos), fechada hasta 3 días después
  select format('la factura #%s%s tiene por cobrar justo este monto', x->>'num', coalesce(' de ' || (x->>'obra'), '')) into v
    from jsonb_array_elements(f) x
   where (x->>'fecha')::date <= m.fecha + 3
     and m.monto in ((x->>'saldo')::numeric, coalesce((x->>'retencion')::numeric, 0),
                     (x->>'saldo')::numeric + coalesce((x->>'retencion')::numeric, 0))
   order by (x->>'fecha')::date desc, (x->>'id')::bigint limit 1;
  if v is not null then
    return v;
  end if;
  -- 2b. (revisión del 23-dic) UNA factura emitida que NO está en el libro (de antes del corte, o que todavía no ha entrado), ni
  --     cobrada ni anulada, por justo este monto (entera, sin su retención, o su retención): las que «Dímelo» le da a la IA como
  --     facturas_fuera_del_libro (hasta 200 días atrás) menos las marcadas cobradas y las que están en borrador, fechadas hasta
  --     3 días después del depósito (los mismos días de gracia del paso 2)
  select format(case when m.monto = round(z.monto, 2) then 'la factura #%s%s es justo por este monto y no está en el libro'
                     when m.monto = round(z.monto - coalesce(z.retencion, 0), 2)
                       then 'la factura #%s%s, sin su retención, es justo por este monto y no está en el libro'
                     else 'la retención de la factura #%s%s es justo este monto, y esa factura no está en el libro' end,
                z.num, coalesce(' de ' || p.nombre, '')) into v
    from facturas_cobro z
    left join proyectos p on p.id = z.proyecto_id
   where coalesce(z.estado, 'emitida') = 'emitida' and not coalesce(z.pagada, false) and z.cobrada_el is null
     and z.contabilizado_en is null and coalesce(z.saldo_libro, 0) = 0 and coalesce(z.cobrado_libro, 0) = 0
     and z.fecha > m.fecha - 200 and z.fecha <= m.fecha + 3
     and m.monto in (round(z.monto, 2), round(z.monto - coalesce(z.retencion, 0), 2), nullif(round(z.retencion, 2), 0))
   order by z.fecha desc, z.id limit 1;
  if v is not null then
    return v;
  end if;
  -- 3. VARIAS facturas que suman justo el depósito (la misma búsqueda de la recomendación, con los 3 días de gracia)
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  cb := fn_bandeja_cobro_de(f, m.monto, m.fecha + 3, case when c->>'clase' = 'procesador' then c->>'proc' end);
  if coalesce(cb, '{}'::jsonb) ? 'facturas' then
    return format('las facturas %s suman justo este depósito',
                  (select string_agg('#' || (y->>'num'), ', ' order by y->>'num') from jsonb_array_elements(cb->'facturas') y));
  elsif coalesce(cb, '{}'::jsonb) ? 'varias' then
    return 'hay varias combinaciones de facturas por cobrar que suman justo este depósito';
  end if;
  -- 4. quien lo manda paga por un cliente (lo dijo Edgar: banco_pagadores, o lo recordado de ese remitente es un cobro)
  if jsonb_typeof(m.propuesta->'pagador') = 'object' then
    return 'me dijiste que quien lo manda paga por un cliente';
  end if;
  if c ? 'clave' then
    select format('lo que recuerdo de %s es otra cosa (%s)', bm.nombre, bm.texto) into v
      from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo');
    if v is not null then
      return v;
    end if;
  end if;
  -- 5. quien lo manda se llama como un cliente con facturas por cobrar
  if c->>'clase' in ('zelle_de', 'deposito') then
    n := array(select w from regexp_split_to_table(upper(translate(coalesce(c->>'nombre', ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z]+') w
                where length(w) >= 3 and w <> all (c_no));
    if cardinality(n) > 0 then
      select x->>'cliente' into v
        from jsonb_array_elements(f) x
        cross join lateral (select array(select w from regexp_split_to_table(upper(translate(coalesce(x->>'cliente', ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z]+') w
                                          where length(w) >= 3 and w <> all (c_no)) as k) z
        cross join lateral (select count(*) as comunes, max(length(a)) as largo from unnest(n) a where a = any (z.k)) q
       where q.comunes >= 2 or (q.comunes = 1 and q.largo >= 5 and least(cardinality(n), cardinality(z.k)) = 1)
       order by (x->>'fecha')::date desc limit 1;
      if v is not null then
        return format('quien lo manda se llama como tu cliente %s, que tiene facturas por cobrar', v);
      end if;
    end if;
  end if;
  -- 6. (24-dic) quien lo deposita es UN PROCESADOR DE TARJETAS: casi siempre es lo que los clientes pagaron con tarjeta, aunque
  --    ninguna factura case con él (la comisión no es de las conocidas, o la factura no está en el libro). PayPal no: ahí también cae
  --    lo de cada uno. (Tercera revisión) Pero las mismas empresas devuelven impuestos (TurboTax es de Intuit), devuelven cobros y
  --    prestan dinero: si el banco escribe algo de eso, frena igual y no se dice que lo pagó un cliente
  if c->>'clase' = 'procesador' and c->>'proc' in ('INTUIT', 'STRIPE', 'SQUARE', 'CLOVER', 'WORLDPAY', 'TARJETAS') then
    return format(case when upper(concat_ws(' ', m.desc_norm, m.memo)) ~ '(TAX|REFUND|CAPITAL|LOAN)'
                       then 'quien lo deposita es %s, y por lo que escribe el banco puede ser una devolución o un préstamo'
                       else 'quien lo deposita es %s: casi siempre es lo que tus clientes te pagan con tarjeta' end,
                  case when c->>'proc' = 'TARJETAS' then 'el servicio que te cobra las tarjetas' else c->>'nombre' end);
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_deposito_exacto(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_deposito_exacto(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_deposito_exacto(uuid, jsonb) is 'c17: (C-F45) lo que hay por cobrar que casa JUSTO con un depósito (un cobro anotado sin su depósito, una factura por ese monto fechada hasta 3 días después —con saldo en el libro, o emitida, sin cobrar y todavía fuera del libro—, varias que lo suman, un pagador de un cliente, lo recordado de ese remitente como cobro, o un remitente que se llama como un cliente con facturas por cobrar, o un procesador de tarjetas: casi siempre, lo que pagan los clientes; si el banco escribe una devolución o un préstamo, se dice eso), en una frase llana; nulo si no hay nada. Solo lee.';

-- La tarifa de un procesador que explica una comisión: de las suyas en
-- bandeja_config.tarifas, la primera que, factura a factura, da esa comisión
-- (con un centavo de holgura por factura; las confirmadas, antes). Nulo si
-- ninguna.
create or replace function public.fn_bandeja_tarifa(p_proc text, p_montos numeric[], p_comision numeric) returns jsonb
language sql stable
set search_path = public, pg_temp
as $$
  select y.y || jsonb_build_object('n', y.n)
    from bandeja_config g
    cross join lateral jsonb_array_elements(g.tarifas) with ordinality as y(y, n)
   where g.id = 1 and y.y->>'proc' = p_proc and jsonb_typeof(y.y->'pct') = 'number' and coalesce(p_comision, 0) > 0
     and abs((select sum(least(round(s * (y.y->>'pct')::numeric / 100 + coalesce((y.y->>'fijo')::numeric, 0), 2), coalesce((y.y->>'tope')::numeric, s)))
                from unnest(p_montos) s) - p_comision) <= 0.01 * cardinality(p_montos)
   order by coalesce((y.y->>'veces')::int, 0) desc, y.n
   limit 1
$$;
revoke execute on function public.fn_bandeja_tarifa(text, numeric[], numeric) from public, anon, service_role;
grant  execute on function public.fn_bandeja_tarifa(text, numeric[], numeric) to authenticated;
comment on function public.fn_bandeja_tarifa(text, numeric[], numeric) is 'c17: la tarifa de un procesador de tarjetas (de bandeja_config.tarifas) que, factura a factura, da esa comisión (las confirmadas, antes), con su lugar en la lista (n); nulo si ninguna.';

-- APRENDER del cobro con comisión que Edgar confirmó (facturas ENTERAS: de
-- un pago a cuenta no se aprende nada, lo decide quien llama):
--   · si una tarifa de la lista lo explica, queda CONFIRMADA una vez más
--     (veces): sus lotes se recomiendan antes que los de las demás;
--   · si ninguna lo explicaba, es un LOTE (dos facturas o más: de una sola
--     «comisión» escrita a mano no se saca una tarifa) y la comisión es un
--     tanto por ciento limpio (dos decimales, sin fijo) de cada factura, se
--     APUNTA (origen «aprendida», veces 1): desde entonces se prueba como
--     las de la lista, y con el segundo lote que la confirme pasa delante.
-- Devuelve la tarifa tocada ({proc, pct, fijo, tope?, origen?, veces}) o
-- nulo: fn_bandeja_hacer la deja en su registro, y deshacerlo le quita esa
-- vez (fn_bandeja_tarifa_olvidar).
create or replace function public.fn_bandeja_tarifa_aprender(p_proc text, p_montos numeric[], p_comision numeric) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_pct numeric;
  v_t   jsonb;
begin
  perform fn_bandeja_quien();
  if p_proc is null or coalesce(p_comision, 0) <= 0 or coalesce(cardinality(p_montos), 0) = 0 then
    return null;
  end if;
  v_t := fn_bandeja_tarifa(p_proc, p_montos, p_comision);
  if v_t is not null then
    -- la tarifa de la lista que explica este cobro queda confirmada (una vez más)
    perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
    update bandeja_config
       set tarifas = jsonb_set(tarifas, array[((v_t->>'n')::int - 1)::text, 'veces'], to_jsonb(coalesce((v_t->>'veces')::int, 0) + 1)),
           actualizado = now()
     where id = 1;
    perform set_config('mx_bandeja.escribe', '', true);
    return (v_t - 'n') || jsonb_build_object('veces', coalesce((v_t->>'veces')::int, 0) + 1);
  end if;
  if cardinality(p_montos) < 2 then
    return null;   -- una sola factura con una comisión que no es de la lista: puede ser un pago corto; no se aprende
  end if;
  v_pct := round(p_comision / (select sum(s) from unnest(p_montos) s) * 100, 2);
  if v_pct < 0.25 or v_pct > 3.5
     or abs((select sum(round(s * v_pct / 100, 2)) from unnest(p_montos) s) - p_comision) > 0.01 * cardinality(p_montos) then
    return null;   -- no es un tanto por ciento limpio de cada factura: no se aprende nada de un caso raro
  end if;
  v_t := jsonb_build_object('proc', p_proc, 'pct', v_pct, 'fijo', 0, 'origen', 'aprendida', 'veces', 1);
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config set tarifas = tarifas || jsonb_build_array(v_t), actualizado = now() where id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  return v_t;
end $$;
revoke execute on function public.fn_bandeja_tarifa_aprender(text, numeric[], numeric) from public, anon, service_role;
grant  execute on function public.fn_bandeja_tarifa_aprender(text, numeric[], numeric) to authenticated;
comment on function public.fn_bandeja_tarifa_aprender(text, numeric[], numeric) is 'c17: aprende del cobro con comisión que Edgar confirmó: la tarifa de la lista que lo explica queda confirmada (veces) y, si ninguna lo explicaba, es un lote de dos facturas o más y es un tanto por ciento limpio de cada una, se apunta en bandeja_config.tarifas (origen «aprendida»). Devuelve la tarifa tocada. Solo el dueño, con su sesión.';

-- OLVIDAR lo que un cobro enseñó de una tarifa: al deshacerlo (p_todo falso:
-- se le quita esa vez; la aprendida que se queda sin ninguna se borra de la
-- lista) o porque Edgar la quita de «Lo que recuerdo» (p_todo: la aprendida
-- se borra; a una de la lista se le quitan sus confirmaciones). p: {proc,
-- pct, fijo, tope}. Devuelve {proc, pct, quitada | veces} o nulo si no está.
create or replace function public.fn_bandeja_tarifa_olvidar(p jsonb, p_todo boolean default false) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_i   int;
  v_t   jsonb;
  v_n   int;
  v_fue boolean;
begin
  perform fn_bandeja_quien();
  select y.n::int - 1, y.y into v_i, v_t
    from bandeja_config g
    cross join lateral jsonb_array_elements(g.tarifas) with ordinality as y(y, n)
   where g.id = 1 and y.y->>'proc' = p->>'proc' and (y.y->>'pct')::numeric = (p->>'pct')::numeric
     and coalesce((y.y->>'fijo')::numeric, 0) = coalesce((p->>'fijo')::numeric, 0)
     and (y.y->>'tope')::numeric is not distinct from (p->>'tope')::numeric
   order by (y.y->>'origen' = 'aprendida') desc nulls last, y.n
   limit 1;
  if v_i is null then
    return null;
  end if;
  v_n := case when coalesce(p_todo, false) then 0 else greatest(coalesce((v_t->>'veces')::int, 0) - 1, 0) end;
  v_fue := coalesce(v_t->>'origen' = 'aprendida', false) and v_n = 0;
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config
     set tarifas = case when v_fue then tarifas - v_i
                        when v_n = 0 then jsonb_set(tarifas, array[v_i::text], (tarifas->v_i) - 'veces')
                        else jsonb_set(tarifas, array[v_i::text, 'veces'], to_jsonb(v_n)) end,
         actualizado = now()
   where id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_strip_nulls(jsonb_build_object('proc', v_t->>'proc', 'pct', (v_t->>'pct')::numeric, 'quitada', case when v_fue then true end,
                                              'veces', case when not v_fue then v_n end));
end $$;
revoke execute on function public.fn_bandeja_tarifa_olvidar(jsonb, boolean) from public, anon, service_role;
grant  execute on function public.fn_bandeja_tarifa_olvidar(jsonb, boolean) to authenticated;
comment on function public.fn_bandeja_tarifa_olvidar(jsonb, boolean) is 'c17: olvida lo que un cobro enseñó de la tarifa de un procesador: le quita una confirmación (al deshacer ese cobro) o todas (p_todo: la quita Edgar); la aprendida que se queda sin ninguna se borra de la lista. Solo el dueño, con su sesión.';

-- ¿ES DE UN PRESTAMISTA? Los préstamos dados de alta, por su DESCRIPTOR (lo
-- que escribe el banco, dicho al darlo de alta) o por su NOMBRE ENTERO (todas
-- sus palabras, en orden y seguidas: «ZZ CAPITAL UNO»); y, si no, las marcas
-- corrientes de un préstamo de negocio (si esa marca es la de UN préstamo
-- dado de alta, es ese). UNA palabra del nombre no basta: un cliente que se
-- apellida como el banco del préstamo, o el banco de origen de una
-- transferencia, salían como un préstamo. Un Zelle (o Venmo, Cash App) lo
-- manda una persona o un cliente, nunca un prestamista. {prestamo_id,
-- prestamista, cuenta, conocido, por (descriptor | nombre | marca)} o nulo.
-- Un depósito así NO es el cobro de un cliente: fn_bandeja_recomendar lo
-- propone como préstamo y fn_bandeja_hacer FRENA cualquier otra respuesta
-- que lo trate como dinero de un cliente (venga de donde venga: la lista,
-- lo que entendió la IA o una opción de c6).
-- (Sexta vuelta) UNA LÍNEA DE CRÉDITO dada de alta (bandeja_config.lineas,
-- fn_bandeja_linea) se mira ANTES que los préstamos: lo que el banco escribe
-- como lo de la línea es de la línea ({linea: true, prestamista, cuenta,
-- conocido, por: 'linea'}), aunque el prestamista sea el mismo de un préstamo
-- a plazo dado de alta. Y «la marca de UN préstamo dado de alta» cuenta
-- también sus líneas: con un préstamo y una línea del mismo prestamista, lo
-- que el banco escriba de una tercera forma no se le supone a ninguno.
-- (ZZLEND no existe: es el prestamista de las pruebas, que así no dependen
-- de los préstamos que tenga dados de alta la base donde corren.)
create or replace function public.fn_bandeja_prestamista(p_desc_norm text) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v      text := upper(coalesce(p_desc_norm, ''));
  e      text;
  r      record;
  m      text[];
  v_nom  text;
  v_n    int;
  v_nl   int;
  v_id   uuid;
  l      record;
begin
  e := ' ' || v || ' ';
  if v = '' or position(' ZELLE ' in e) > 0 or position(' VENMO ' in e) > 0 or position(' CASHAPP ' in e) > 0 or position(' CASH APP ' in e) > 0 then
    return null;
  end if;
  for l in select y.y->>'nombre' as nombre, y.y->>'descriptor' as descriptor, y.y->>'cuenta' as cuenta
             from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) with ordinality as y(y, n)
            where g.id = 1 and coalesce(y.y->>'activa', 'true') = 'true'
            order by y.n loop
    begin
      if nullif(btrim(coalesce(l.descriptor, '')), '') is not null and v ~* l.descriptor then
        return jsonb_build_object('linea', true, 'prestamista', l.nombre, 'cuenta', l.cuenta, 'conocido', true, 'por', 'linea');
      end if;
    exception when others then
      null;  -- un descriptor que no es una expresión regular válida: no casa
    end;
  end loop;
  for r in select p.id, p.prestamista, p.cuenta, p.descriptor from prestamos p order by p.creado_el, p.id loop
    begin
      if nullif(btrim(coalesce(r.descriptor, '')), '') is not null and v ~* r.descriptor then
        return jsonb_build_object('prestamo_id', r.id, 'prestamista', r.prestamista, 'cuenta', r.cuenta, 'conocido', true, 'por', 'descriptor');
      end if;
    exception when others then
      null;  -- un descriptor que no es una expresión regular válida: no casa
    end;
    v_nom := btrim(regexp_replace(upper(coalesce(r.prestamista, '')), '[^[:alnum:]]+', ' ', 'g'));
    v_nom := btrim(regexp_replace(v_nom, '( (INC|LLC|CORP|CO|LTD|NA))+$', ''));
    if position(' ' in v_nom) > 0 and position(' ' || v_nom || ' ' in e) > 0 then
      return jsonb_build_object('prestamo_id', r.id, 'prestamista', r.prestamista, 'cuenta', r.cuenta, 'conocido', true, 'por', 'nombre');
    end if;
  end loop;
  m := regexp_match(v, '\m(ONDECK|ON DECK|ZZLEND|KABBAGE|BLUEVINE|FUNDBOX|KAPITUS|LENDINGCLUB|LENDING CLUB|FUNDING CIRCLE|CREDIBLY|RAPID FINANCE|NATIONAL FUNDING|FORWARD FINANCING|HEADWAY CAPITAL|SQUARE CAPITAL|SQ CAPITAL|QUICKBOOKS CAPITAL|QB CAPITAL|INTUIT FINANCING)\M');
  if m is not null then
    select count(*), min(p.id::text)::uuid into v_n, v_id
      from prestamos p
     where regexp_replace(upper(coalesce(p.prestamista, '')), '[^[:alnum:]]+', '', 'g') like '%' || replace(m[1], ' ', '') || '%';
    -- (sexta vuelta) una línea de crédito de esa marca también es un producto de ese prestamista
    v_nl := (select count(*) from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) y
              where g.id = 1 and coalesce(y->>'activa', 'true') = 'true'
                and regexp_replace(upper(coalesce(y->>'nombre', '')), '[^[:alnum:]]+', '', 'g') like '%' || replace(m[1], ' ', '') || '%');
    if v_n = 1 and v_nl = 0 then
      return (select jsonb_build_object('prestamo_id', p.id, 'prestamista', p.prestamista, 'cuenta', p.cuenta, 'conocido', true, 'por', 'marca')
                from prestamos p where p.id = v_id);
    end if;
    -- (6b) ESA MARCA YA TIENE ALGO DADO DE ALTA (un préstamo y una línea, dos préstamos, o solo una línea) y el banco escribe
    -- este movimiento de una forma que no es la de ninguno: `otra_forma` (y `tiene`: lo que tiene, en llano). No se le supone a
    -- ninguno ni se toma por «un préstamo sin dar de alta»: ni el cargo ni el depósito se recomiendan, y como dinero de un
    -- préstamo no se registra desde la Bandeja (antes el depósito salía con su «Así es» e iba a la cuenta de los préstamos sin
    -- alta, que puede ser la de un préstamo que sí lo está)
    return jsonb_strip_nulls(jsonb_build_object(
      'prestamista', case when m[1] in ('ONDECK', 'ON DECK') then 'OnDeck' else initcap(m[1]) end,
      'cuenta', '2540', 'conocido', false, 'por', 'marca',
      'otra_forma', case when v_n + v_nl > 0 then true end,
      'tiene', case when v_n + v_nl > 0
                    then concat_ws(' y ', case when v_n = 1 then 'un préstamo' when v_n > 1 then v_n || ' préstamos' end,
                                          case when v_nl = 1 then 'una línea de crédito' when v_nl > 1 then v_nl || ' líneas de crédito' end)
                         || case when v_n > 0 then ' dados de alta' when v_nl = 1 then ' dada de alta' else ' dadas de alta' end end));
  end if;
  m := regexp_match(v, '\m(SBAD TREAS|SBA EIDL|WORKING CAPITAL|LOAN PROCEEDS|LOAN FUNDING|LOAN DISBURSEMENT|LOAN ADVANCE|CAPITAL ADVANCE|MERCHANT CASH ADVANCE)\M');
  if m is not null then
    return jsonb_build_object('prestamista', initcap(m[1]), 'cuenta', '2540', 'conocido', false, 'por', 'marca');
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_prestamista(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_prestamista(text) to authenticated;
comment on function public.fn_bandeja_prestamista(text) is 'c17: si la descripción del banco nombra a un prestamista (una línea de crédito dada de alta, por su descriptor; los dados de alta en prestamos, por su descriptor o su nombre entero; o las marcas corrientes de un préstamo de negocio): {prestamo_id, prestamista, cuenta, conocido, por, linea, otra_forma y tiene (esa marca ya tiene algo dado de alta y el banco escribe esto de otra forma)} o nulo. Nunca por una palabra suelta ni en un Zelle.';

-- LOS PENDIENTES QUE PUEDEN SER DE UN PRESTAMISTA, de una vez: los que
-- nombran una marca de préstamo, o casan con el descriptor o con el nombre
-- entero de un préstamo dado de alta. Es para fn_bandeja_leer: mirar eso
-- movimiento a movimiento (un descriptor por préstamo, cada uno una
-- expresión regular) costaba más que todo lo demás de la tarjeta; aquí cada
-- descriptor se mira una vez contra todos. Devuelve {<movimiento>: true}
-- de los que HAY QUE MIRAR con fn_bandeja_prestamista (de más, nunca de
-- menos); los demás no son de un prestamista.
create or replace function public.fn_bandeja_prestamista_quiza(p_ids uuid[] default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v      uuid[];
  x      uuid[];
  r      record;
  v_nom  text;
begin
  perform fn_bandeja_exigir_dueno();
  select coalesce(array_agg(mb.id), '{}') into v
    from movimientos_banco mb
   where mb.estado = 'pendiente' and (p_ids is null or mb.id = any (p_ids))
     and upper(mb.desc_norm) ~ '\m(ONDECK|ON DECK|ZZLEND|KABBAGE|BLUEVINE|FUNDBOX|KAPITUS|LENDINGCLUB|LENDING CLUB|FUNDING CIRCLE|CREDIBLY|RAPID FINANCE|NATIONAL FUNDING|FORWARD FINANCING|HEADWAY CAPITAL|SQUARE CAPITAL|SQ CAPITAL|QUICKBOOKS CAPITAL|QB CAPITAL|INTUIT FINANCING|SBAD TREAS|SBA EIDL|WORKING CAPITAL|LOAN PROCEEDS|LOAN FUNDING|LOAN DISBURSEMENT|LOAN ADVANCE|CAPITAL ADVANCE|MERCHANT CASH ADVANCE)\M';
  -- (sexta vuelta) y los que casan con el descriptor de una línea de crédito dada de alta
  for v_nom in select y->>'descriptor' from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) y
                where g.id = 1 and coalesce(y->>'activa', 'true') = 'true' and nullif(btrim(coalesce(y->>'descriptor', '')), '') is not null loop
    begin
      select array_agg(mb.id) into x
        from movimientos_banco mb
       where mb.estado = 'pendiente' and (p_ids is null or mb.id = any (p_ids)) and upper(mb.desc_norm) ~* v_nom;
      v := v || coalesce(x, '{}');
    exception when others then
      null;
    end;
  end loop;
  for r in select p.prestamista, p.descriptor from prestamos p loop
    begin
      if nullif(btrim(coalesce(r.descriptor, '')), '') is not null then
        select array_agg(mb.id) into x
          from movimientos_banco mb
         where mb.estado = 'pendiente' and (p_ids is null or mb.id = any (p_ids)) and upper(mb.desc_norm) ~* r.descriptor;
        v := v || coalesce(x, '{}');
      end if;
    exception when others then
      null;  -- un descriptor que no es una expresión regular válida: no casa con nada
    end;
    v_nom := btrim(regexp_replace(upper(coalesce(r.prestamista, '')), '[^[:alnum:]]+', ' ', 'g'));
    v_nom := btrim(regexp_replace(v_nom, '( (INC|LLC|CORP|CO|LTD|NA))+$', ''));
    if position(' ' in v_nom) > 0 then
      select array_agg(mb.id) into x
        from movimientos_banco mb
       where mb.estado = 'pendiente' and (p_ids is null or mb.id = any (p_ids))
         and position(' ' || v_nom || ' ' in ' ' || upper(mb.desc_norm) || ' ') > 0;
      v := v || coalesce(x, '{}');
    end if;
  end loop;
  return (select coalesce(jsonb_object_agg(u.id, true), '{}'::jsonb) from (select distinct unnest(v) as id) u);
end $$;
revoke execute on function public.fn_bandeja_prestamista_quiza(uuid[]) from public, anon, service_role;
grant  execute on function public.fn_bandeja_prestamista_quiza(uuid[]) to authenticated;
comment on function public.fn_bandeja_prestamista_quiza(uuid[]) is 'c17: los movimientos pendientes que pueden ser de un prestamista ({id: true}), mirados de una vez (cada descriptor contra todos): los únicos que fn_bandeja_leer manda mirar con fn_bandeja_prestamista.';

-- (C-F3, 5-dic) EL FRENO DEL PRESTAMISTA EN LA PUERTA DE LA IA DE ANTES (c8).
-- El freno de esta capa (fn_bandeja_hacer: lo que el banco dice que es de un
-- prestamista no entra como un gasto, algo personal o un pago por trabajo
-- sin leerlo y escribir por qué) no alcanzaba a lo que se registra por la
-- puerta de c8: «Según la IA · ✓ Así es» y «Según yo» van por la función de
-- borde a fn_contador_clasificar, que llama a c6 SIEMPRE con un motivo, y
-- para c6 un motivo escrito es «lo leí y aun así». Desde la quinta vuelta la
-- pantalla no pinta esos botones en un movimiento de un prestamista, pero
-- eso depende de que la Bandeja nueva cargue (`sabe`): si su lectura falla,
-- la página vuelve a las tarjetas de antes, con el botón, y la cuota entraba
-- entera como un gasto de un toque (y c8 aprendía la regla para las
-- siguientes). El candado tiene que estar en la base.
-- ESTA FUNCIÓN ES LO QUE c8 PREGUNTA antes de tocar nada (su
-- fn_contador_clasificar de hoy la llama por su nombre si existe: c8 se pega
-- antes que esta capa y no depende de ella). Con el MISMO criterio de «es un
-- prestamista» (fn_bandeja_prestamista: una línea de crédito o un préstamo
-- dados de alta, o una marca de préstamo de negocio; nunca un Zelle ni una
-- palabra suelta), de un movimiento PENDIENTE devuelve NULO (deja pasar) o
-- EL TEXTO DEL FRENO, en llano y para Edgar; c8 lo lanza como MX008 y no
-- registra nada, ni cierra su propuesta, ni aprende la regla.
-- (C-F28, 9-dic) QUÉ DEJA PASAR. Hasta el 9-dic bastaba con que ALGUNA línea
-- fuera a CUALQUIER pasivo: un centavo a una tarjeta, a lo que se debe a un
-- proveedor o a un préstamo de otro, y el resto de la cuota entraba como un
-- gasto. Ahora deja pasar SOLO lo que reparte el movimiento ENTERO entre LA
-- DEUDA DE ESE PRESTAMISTA y SUS INTERESES:
--   · la deuda de ese prestamista: la cuenta de su línea de crédito
--     (bandeja_config.lineas: cuenta); la de su préstamo dado de alta
--     (prestamos.cuenta y cuenta_largo); y, de uno sin dar de alta, la 2540
--     (la de los préstamos de negocio sin alta: la que usa esta capa);
--   · sus intereses: la cuenta de intereses de esa línea o de ese préstamo
--     (cuenta_interes); sin alta, la 7100;
--   · TODAS las líneas van a una de esas cuentas y suman el movimiento al
--     centavo (una sola línea sin monto es el movimiento entero; con varias,
--     cada una dice el suyo): ni un centavo a un gasto, a algo del dueño, a
--     un pago por trabajo o a otra deuda;
--   · alguna parte baja (o sube) la deuda;
--   · LO QUE SALE (una cuota, un pago): los intereses tienen un tope. De un
--     préstamo dado de alta, lo que ese préstamo puede cobrar de intereses
--     en DOS períodos sobre lo que se debía al empezar el libro
--     (saldo_inicial × tasa_anual / cuotas_al_anio × 2: el doble, por la
--     cuota atrasada y porque el prestamista cuenta por días; con tasa 0,
--     nada). De una línea de crédito o de un prestamista sin dar de alta (no
--     se sabe su tasa), a la deuda va al menos LA MITAD del movimiento: el
--     pago de una línea que es casi todo intereses se contesta en su
--     tarjeta, que pregunta por ellos;
--   · LO QUE ENTRA (un desembolso) va ENTERO a la deuda: no lleva intereses.
-- Todo entero a la deuda pasa (como hasta hoy): es el error que no infla
-- ningún gasto, y lo dice el control «préstamos» de c6 contra el estado de
-- cuenta. Lo demás frena, y el texto dice por qué. Vale igual para lo que
-- SALE hacia un prestamista (su cuota, el pago de la línea) y para lo que
-- ENTRA de uno (su desembolso: es una deuda).
-- POR LA PUERTA DE c8 ESE FRENO NO SE LEVANTA: su motivo se escribe antes de
-- leerlo. Se levanta donde siempre, en la tarjeta de la Bandeja nueva
-- (fn_bandeja_hacer: lo enseña, y solo entra con el porqué escrito después,
-- junto a la huella de ese freno); el texto lo dice. Esta capa no pasa por
-- c8 para registrar nada (va derecho a las puertas de c6): no se frena a sí
-- misma. No es de la API (la llama c8, desde la función de borde); solo lee,
-- y solo tablas y funciones que el dueño puede leer por la API (prestamos,
-- bandeja_config, cuentas): quien la llame con la sesión del dueño no
-- tropieza con un permiso. SU FIRMA Y LO QUE DEVUELVE NO CAMBIAN: (uuid,
-- jsonb) → nulo = deja pasar; un texto = frena, y es lo que lee Edgar.
create or replace function public.fn_bandeja_freno_c8(p_movimiento uuid, p_lineas jsonb) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m     movimientos_banco;
  pr    jsonb;
  p     prestamos;
  v_deu text[];           -- las cuentas de la deuda de ese prestamista
  v_int text;             -- su cuenta de intereses
  v_abs numeric;
  v_n   int;              -- las líneas
  v_sm  int;              -- las que no dicen un monto que se lea
  v_nd  int;              -- las que van a su deuda
  v_d   numeric;          -- lo que va a su deuda
  v_i   numeric;          -- lo que va a sus intereses
  v_ot  text;             -- las demás cuentas, en llano
  v_op  boolean;          -- alguna de las demás es otra deuda (un pasivo)
  v_max numeric;
  v_mal text;
  c_d constant text := ' No se registró nada. Se contesta en la tarjeta nueva de ese movimiento, en la Bandeja: ahí, si de verdad es otra '
                       'cosa, lo eliges en la lista y te pregunto por qué. Si ahora no te sale así, vuelve a abrir la Bandeja en un rato.';
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' or m.monto = 0 then
    return null;
  end if;
  pr := fn_bandeja_prestamista(m.desc_norm);
  if pr is null then
    return null;
  end if;
  v_abs := abs(m.monto);
  -- LA DEUDA DE ESE PRESTAMISTA Y SUS INTERESES
  if pr->>'por' = 'linea' then
    select array[coalesce(nullif(btrim(y.y->>'cuenta'), ''), '2510')], coalesce(nullif(btrim(y.y->>'cuenta_interes'), ''), '7100')
      into v_deu, v_int
      from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) as y(y)
     where g.id = 1 and coalesce(y.y->>'activa', 'true') = 'true' and lower(y.y->>'nombre') = lower(pr->>'prestamista')
     limit 1;
  elsif pr->>'prestamo_id' is not null then
    select * into p from prestamos where id = (pr->>'prestamo_id')::uuid;
    if found then
      v_deu := array_remove(array[p.cuenta, p.cuenta_largo], null);
      v_int := p.cuenta_interes;
    end if;
  end if;
  v_deu := coalesce(v_deu, array[coalesce(nullif(btrim(pr->>'cuenta'), ''), '2540')]);
  v_int := coalesce(v_int, '7100');
  -- LAS LÍNEAS (lo que no es una lista no tiene líneas): cuánto va a su deuda, cuánto a sus intereses y qué va a otra cuenta
  select count(*), count(*) filter (where z.monto is null), count(*) filter (where z.cuenta = any (v_deu)),
         coalesce(sum(z.monto) filter (where z.cuenta = any (v_deu)), 0),
         coalesce(sum(z.monto) filter (where z.cuenta = v_int and z.cuenta <> all (v_deu)), 0),
         string_agg(distinct coalesce(fn_bandeja_cuenta_llana(z.cuenta), 'una cuenta que no se lee'), ', ')
           filter (where z.cuenta <> all (v_deu) and z.cuenta <> v_int),
         coalesce(bool_or(k.tipo = 'pasivo') filter (where z.cuenta <> all (v_deu) and z.cuenta <> v_int), false)
    into v_n, v_sm, v_nd, v_d, v_i, v_ot, v_op
    from (select btrim(coalesce(x->>'cuenta', '')) as cuenta,
                 case when replace(btrim(coalesce(x->>'monto', '')), ',', '') ~ '^[0-9]{1,12}(\.[0-9]{1,2})?$'
                      then replace(btrim(x->>'monto'), ',', '')::numeric
                      -- (una sola línea sin monto es el movimiento entero: así las manda c8)
                      when nullif(btrim(coalesce(x->>'monto', '')), '') is null and count(*) over () = 1 then v_abs end as monto
            from jsonb_array_elements(case when jsonb_typeof(p_lineas) = 'array' then p_lineas else '[]'::jsonb end) x) z
    left join cuentas k on k.codigo = z.cuenta;
  if v_nd > 0 and v_ot is null and v_sm = 0 and v_d > 0 and v_d + v_i = v_abs then
    if m.monto > 0 then
      v_mal := case when v_i > 0 then format('%s irían a intereses, y el dinero que entra de un prestamista sube la deuda entero', fn_bandeja_usd(v_i)) end;
    elsif p.id is not null then
      v_max := round(p.saldo_inicial * p.tasa_anual / 100 / p.cuotas_al_anio * 2, 2);
      v_mal := case when v_i > v_max and p.tasa_anual = 0
                    then format('%s irían a intereses, y ese préstamo está dado de alta sin intereses (tasa 0)', fn_bandeja_usd(v_i))
                    when v_i > v_max
                    then format('%s irían a intereses, y ese préstamo (se debían %s, al %s %% al año) no cobra más de %s ni en dos cuotas',
                                fn_bandeja_usd(v_i), fn_bandeja_usd(p.saldo_inicial), trim_scale(p.tasa_anual), fn_bandeja_usd(v_max)) end;
    else
      v_mal := case when v_d * 2 < v_abs
                    then format('a la deuda irían solo %s de %s, menos de la mitad, y lo demás a intereses', fn_bandeja_usd(v_d), fn_bandeja_usd(v_abs)) end;
    end if;
    if v_mal is null then
      return null;
    end if;
  elsif v_nd > 0 or v_op then
    -- algo va a una deuda, pero no como corresponde
    v_mal := case when v_ot is not null and v_nd = 0 then format('iría a %s, que no es la deuda de ese prestamista', v_ot)
                  when v_ot is not null then format('una parte iría a %s, que no es la deuda de ese prestamista ni sus intereses', v_ot)
                  when v_sm > 0 then 'no dice cuánto va a cada cuenta'
                  when v_d <= 0 then 'nada baja la deuda'
                  else format('las líneas suman %s y el movimiento es de %s', fn_bandeja_usd(v_d + v_i), fn_bandeja_usd(v_abs)) end;
  end if;
  if v_mal is not null then
    -- (C-F28) algo va a una deuda, pero no reparte el movimiento entre la de ese prestamista y sus intereses
    if m.monto < 0 and pr->>'por' = 'linea' then
      return format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda va a su '
                    'cuenta y sus intereses a la suya—, y por aquí no quedaría así: %s.', pr->>'prestamista', v_mal) || c_d;
    elsif m.monto < 0 then
      return format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                    'son intereses—, y por aquí no quedaría así: %s.',
                    pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end, v_mal) || c_d;
    elsif pr->>'por' = 'linea' then
      return format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, y por aquí no quedaría así: %s.',
                    pr->>'prestamista', v_mal) || c_d;
    end if;
    return format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, y por aquí no quedaría así: %s.',
                  pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end, v_mal) || c_d;
  end if;
  -- ninguna línea toca una deuda: todo a un gasto, a un costo, a un activo o a lo del dueño
  if m.monto < 0 and pr->>'por' = 'linea' then
    return format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda no es un '
                  'gasto, y sus intereses se dicen en su tarjeta—, y por aquí entraría entero como un gasto, como algo tuyo o como un '
                  'pago por trabajo.', pr->>'prestamista') || c_d;
  elsif m.monto < 0 then
    return format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                  'son intereses—, y por aquí entraría entera como un gasto, como algo tuyo o como un pago por trabajo.',
                  pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) || c_d;
  elsif pr->>'por' = 'linea' then
    return format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, y por aquí entraría como otra cosa.',
                  pr->>'prestamista') || c_d;
  end if;
  return format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, y por aquí entraría como otra cosa.',
                pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) || c_d;
end $$;
revoke execute on function public.fn_bandeja_freno_c8(uuid, jsonb) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_freno_c8(uuid, jsonb) is 'c17: (C-F3) lo que la puerta de la IA de antes (c8: fn_contador_clasificar) pregunta antes de registrar: si el movimiento pendiente es de un prestamista (fn_bandeja_prestamista), deja pasar (nulo) solo lo que reparte el movimiento entero entre la deuda de ese prestamista y sus intereses (C-F28: todas las líneas a esas cuentas, al centavo; lo que sale, con un tope de intereses o al menos la mitad a la deuda; lo que entra, entero a la deuda); si no, el texto del freno, en llano (c8 lo lanza como MX008 y no registra). Por esa puerta no se levanta: se contesta en la tarjeta de la Bandeja, que pide el porqué después de leerlo. No es de la API; solo lee.';


-- (Sexta vuelta) LA LÍNEA DE CRÉDITO, DADA DE ALTA. Desde el SQL Editor (no
-- es de la API):
--   select fn_bandeja_linea('{"nombre": "ZZ Banco", "descriptor": "\\mZZBANCO LINEA\\M"}');
-- nombre: el del prestamista, como lo conoce Edgar (es lo que dicen sus
-- tarjetas: «tu línea de crédito de …»); descriptor: cómo escribe el banco
-- sus movimientos —los pagos y los desembolsos—, una expresión regular sobre
-- la descripción normalizada (mayúsculas, sin signos); cuenta: la deuda de la
-- línea (2510 si no se dice; de pasivo, 25xx, y que NO sea la de un préstamo
-- dado de alta: el saldo de un préstamo lo llevan sus cuotas); cuenta_interes:
-- 7100 si no se dice; activa: false la da de baja (queda escrita). Con el
-- mismo nombre, cambia la que hay. NO SE DA DE ALTA si el banco escribe algún
-- movimiento de una forma que casa a la vez con la línea y con el descriptor
-- de un préstamo dado de alta (se estrecha antes el del préstamo), ni si ese
-- descriptor tomaría por la línea un movimiento que ya es la cuota registrada
-- de un préstamo. Desde entonces: un depósito así es dinero de la línea (sube
-- la deuda) y un cargo así es su pago: lo que baja la deuda a su cuenta y sus
-- intereses —lo que diga su estado de cuenta, que se le pide a Edgar en la
-- tarjeta— a su gasto. Todo por la puerta de c6 (fn_banco_clasificar).
create or replace function public.fn_bandeja_linea(p jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_sobra text;
  v_nom   text;
  v_des   text;
  v_cta   text;
  v_int   text;
  v_act   boolean;
  v_i     int;
  v_old   jsonb;
  v_new   jsonb;
  r       record;
  v_n     bigint;
begin
  if not fn_desde_editor() then
    raise exception using errcode = '42501', message = 'Una línea de crédito se da de alta desde el SQL Editor.';
  end if;
  if p is null or jsonb_typeof(p) <> 'object' then
    raise exception using errcode = '22023', message = 'La línea de crédito va como objeto JSON: {"nombre", "descriptor", "cuenta"}.';
  end if;
  select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(p) k
   where k not in ('nombre', 'descriptor', 'cuenta', 'cuenta_interes', 'activa');
  if v_sobra is not null then
    raise exception using errcode = '22023', message = format('Clave desconocida en la línea de crédito: %s.', v_sobra);
  end if;
  v_nom := nullif(left(btrim(regexp_replace(regexp_replace(coalesce(p->>'nombre', ''), '[^[:alnum:] .&''-]+', ' ', 'g'), '\s+', ' ', 'g')), 40), '');
  if v_nom is null then
    raise exception using errcode = '22023', message = 'Falta el nombre del prestamista de la línea, como lo conoce Edgar («ZZ Banco»).';
  end if;
  select y.n::int - 1, y.y into v_i, v_old
    from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) with ordinality as y(y, n)
   where g.id = 1 and lower(y.y->>'nombre') = lower(v_nom)
   limit 1;
  v_des := case when p ? 'descriptor' then nullif(btrim(coalesce(p->>'descriptor', '')), '') else v_old->>'descriptor' end;
  v_cta := coalesce(nullif(btrim(coalesce(p->>'cuenta', '')), ''), v_old->>'cuenta', '2510');
  v_int := coalesce(nullif(btrim(coalesce(p->>'cuenta_interes', '')), ''), v_old->>'cuenta_interes', '7100');
  if p ? 'activa' and coalesce(p->>'activa', '') not in ('true', 'false') then
    raise exception using errcode = '22023', message = 'activa es true o false.';
  end if;
  v_act := coalesce((p->>'activa')::boolean, (v_old->>'activa')::boolean, true);
  if v_des is null then
    raise exception using errcode = '22023',
      message = 'Falta el descriptor: cómo escribe el banco los movimientos de esa línea (una expresión regular sobre la descripción en '
                'mayúsculas y sin signos).';
  end if;
  begin
    if length(v_des) < 6 or '' ~* v_des or 'ZZ QQ 00 XX' ~* v_des then
      raise exception using errcode = '22023',
        message = 'Ese descriptor casa con cualquier movimiento: tiene que decir cómo escribe el banco los de ESTA línea, y solo los suyos.';
    end if;
  exception
    when sqlstate '22023' then raise;
    when others then
      raise exception using errcode = '22023', message = format('El descriptor no es una expresión regular válida: %s', sqlerrm);
  end;
  if not exists (select 1 from cuentas c where c.codigo = v_cta and c.imputable and c.tipo = 'pasivo' and left(c.codigo, 2) = '25'
                    and coalesce(c.etiqueta_fiscal, '') not in ('accionista', 'distribucion')) then
    raise exception using errcode = 'MX004',
      message = format('%s no vale para una línea de crédito: su cuenta es una deuda de la empresa con un banco (2510).', v_cta);
  end if;
  select p2.prestamista into v_sobra from prestamos p2 where p2.estado <> 'cancelado' and v_cta in (p2.cuenta, p2.cuenta_largo) limit 1;
  if v_sobra is not null then
    raise exception using errcode = 'MX004',
      message = format('%s es la cuenta del préstamo de %s: la línea de crédito lleva la suya (2510), aparte. Juntas, el saldo del '
                       'préstamo —que lo llevan sus cuotas— dejaría de cuadrar.', v_cta, v_sobra);
  end if;
  if not exists (select 1 from cuentas c where c.codigo = v_int and c.imputable and c.tipo in ('gasto', 'otro_gasto')) then
    raise exception using errcode = 'MX004', message = format('%s no vale para los intereses de la línea: son un gasto (7100).', v_int);
  end if;
  if v_act then
    -- lo que el banco YA escribió, contra los préstamos dados de alta: ningún movimiento puede ser de los dos
    for r in select p2.prestamista, p2.descriptor from prestamos p2
              where p2.estado <> 'cancelado' and nullif(btrim(coalesce(p2.descriptor, '')), '') is not null loop
      begin
        select count(*) into v_n from movimientos_banco mb where upper(mb.desc_norm) ~* v_des and upper(mb.desc_norm) ~* r.descriptor;
      exception when others then
        v_n := 0;   -- (el descriptor de ese préstamo no es una expresión regular válida: no casa con nada)
      end;
      if v_n > 0 then
        raise exception using errcode = 'MX008',
          message = format('No se dio de alta: el banco escribe %s movimiento(s) de una forma que casa a la vez con esta línea y con el '
                           'préstamo de %s (su descriptor es «%s»). Estrecha antes el del préstamo para que solo case con sus cuotas '
                           '(fn_prestamo_guardar con su id y el descriptor nuevo) y vuelve a darla de alta.', v_n, r.prestamista, r.descriptor);
      end if;
    end loop;
    select count(*) into v_n
      from prestamo_cuotas q join movimientos_banco mb on mb.id = q.movimiento_id
     where q.anulada_el is null and upper(mb.desc_norm) ~* v_des;
    if v_n > 0 then
      raise exception using errcode = 'MX008',
        message = format('No se dio de alta: ese descriptor tomaría por la línea %s movimiento(s) que ya son la cuota registrada de un '
                         'préstamo. Tiene que casar solo con lo de la línea.', v_n);
    end if;
  end if;
  v_new := jsonb_build_object('nombre', v_nom, 'descriptor', v_des, 'cuenta', v_cta, 'cuenta_interes', v_int, 'activa', v_act,
                              'alta_el', coalesce(v_old->>'alta_el', to_char(clock_timestamp() at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')));
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config
     set lineas = case when v_i is null then lineas || jsonb_build_array(v_new) else jsonb_set(lineas, array[v_i::text], v_new) end,
         actualizado = now()
   where id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  return v_new || jsonb_build_object(
    'nueva', v_i is null,
    'cambio', v_i is not null and (v_old - 'alta_el') is distinct from (v_new - 'alta_el'),
    'pendientes', (select count(*) from movimientos_banco mb where mb.estado = 'pendiente' and upper(mb.desc_norm) ~* v_des));
end $$;
revoke execute on function public.fn_bandeja_linea(jsonb) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_linea(jsonb) is 'c17: da de alta (o cambia, o da de baja) una línea de crédito de la empresa desde el SQL Editor: {nombre, descriptor (cómo escribe el banco sus movimientos), cuenta (2510), cuenta_interes (7100), activa}. No se da de alta si su descriptor casa con movimientos que también casan con un préstamo dado de alta. Desde entonces la Bandeja propone sus depósitos como dinero de la línea y sus cargos como su pago, pidiendo los intereses.';

-- LA OBRA DEL DÍA: si ese día la cuadrilla reportó horas en UNA sola obra,
-- esa obra. Con dos o más, o con ninguna, nulo (se pregunta).
create or replace function public.fn_bandeja_obra_del_dia(p_fecha date) returns jsonb
language sql stable
set search_path = public, pg_temp
as $$
  select case when count(*) = 1
              then jsonb_build_object('proyecto_id', min(x.id), 'nombre', min(x.nombre),
                                      'por', format('ese día (%s) la cuadrilla trabajó solo en esa obra', fn_bandeja_dia(p_fecha))) end
    from (select p.id, p.nombre
            from horas h
            join proyectos p on p.id = h.proyecto_id
           where h.fecha = p_fecha and coalesce(h.horas, 0) > 0
           group by p.id, p.nombre) x
$$;
revoke execute on function public.fn_bandeja_obra_del_dia(date) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_del_dia(date) to authenticated;
comment on function public.fn_bandeja_obra_del_dia(date) is 'c17: la única obra en la que la cuadrilla reportó horas ese día ({proyecto_id, nombre, por}), o nulo si fueron varias o ninguna.';

-- (14-dic, C-F29) ¿SE PUEDE PROPONER LA OBRA DE ESE DÍA EN ESTE CARGO?
-- La obra donde estuvo la cuadrilla ese día (o la de la visita que vio c6)
-- es una buena pista para una compra de material, y una mala para todo lo
-- demás. Al preparar el cierre de octubre y noviembre la Bandeja proponía
-- «la obra: ese día la cuadrilla trabajó solo en esa obra» en la hipoteca de
-- la casa, cuotas de un prestamista, seguros, la suscripción del programa de
-- contabilidad, compras a plazos, Zelle personales, peajes, gasolina, cosas
-- de la casa, la renta de un contenedor y una impresora: bastaba con que la
-- cuenta que salía (la de la IA de antes, la de lo recordado o la del
-- nombre) fuera de las que piden obra. Esta función dice si la contraparte
-- de ESE cargo puede llevar la obra de ese día: nulo si puede; si no, el
-- porqué en palabras de Edgar (va detrás de «No te propongo la obra de ese
-- día: …»). Quien llama ya miró que la cuenta que propone pida obra
-- (regla_obra obligatoria, o un pago a un subcontratista): con una cuenta
-- que la prohíbe no hay nada que proponer. Por orden:
--   1. lo que no es una compra: la nómina, dinero entre tus cuentas, el
--      cajero (la contraparte), y lo que c6 ya reconoce como la cuota de un
--      préstamo, un traspaso o un cargo del banco o de la tarjeta;
--   2. lo que va a un prestamista (fn_bandeja_prestamista: los préstamos y
--      las líneas dados de alta, y las marcas del oficio);
--   3. LO QUE SE REPITE CADA MES POR EL MISMO MONTO (una cuota, un seguro,
--      una suscripción, una renta): otros dos cargos o más de esa misma
--      contraparte por el MISMO monto, al centavo, en meses distintos y
--      cerca del mismo día del mes (cuatro días arriba o abajo), pendientes
--      o ya registrados, y NINGUNO más por ese monto fuera de ese paso.
--      (Revisión del 14-dic: antes bastaba un monto parecido —a un 1 %— a
--      unos treinta días, y en una tienda donde se compra mucho salían
--      compras de material como «cada mes» —69.00 contra 68.99, 69.05 y
--      69.08—; y un pago de cada semana por lo mismo, como el Zelle a un
--      subcontratista, caía dentro de esos treinta días. Ahora un monto
--      parecido no es el mismo, y lo que se paga cada semana o cada
--      quincena, o se compra a menudo por el mismo precio, no es «cada
--      mes».)
--      (Segunda revisión del 14-dic.) LO DE ANTES DEL CORTE TAMBIÉN CUENTA:
--      lo del 30-sep y antes entra al banco «ignorado» (está en QuickBooks),
--      y sin él la hipoteca del día 20, en el cierre de octubre y noviembre,
--      tenía un solo cargo hermano después del corte y seguía llevando la
--      obra del día. Se cuenta como c6 cuenta sus duplicados: lo ignorado
--      de antes del corte sí (sin el que ya se dijo que era el mismo que
--      otro), lo ignorado después, no. Y basta UN mes más por el mismo monto
--      en el paso (la hipoteca de octubre y la de noviembre, sin septiembre)
--      si en esas semanas no hay otro cargo de esa contraparte por otro
--      monto: así es un cargo fijo de cada mes; en una tienda donde se
--      compra a menudo siempre hay otros, y su compra repetida sigue con su
--      obra. Se buscan en la MISMA cuenta del banco (como c6): por su
--      índice de cuenta y monto, sin leer el banco entero en cada tarjeta;
--   4. lo que Edgar dijo de esa contraparte (bandeja_memoria, si vale para
--      lo que el banco describe ahora): si lleva obra, se propone la del día
--      (manda sobre lo que diga el nombre); si es algo suyo o un gasto que
--      no va a una obra, no;
--   5. lo que ya se registró de esa contraparte (fn_bandeja_obra_dia_hist):
--      lo contestado en la Bandeja (bandeja_hechos, sin lo deshecho) y lo
--      que está en el libro (los últimos cargos suyos ya casados: las
--      cuentas de su asiento). Si algo llevaba obra, se propone; si todo
--      fue algo suyo o un gasto que no va a una obra, no;
--   6. lo que sugiere el nombre del comercio (fn_bandeja_sugerida): algo
--      personal (la hipoteca, las compras a plazos, las plataformas de la
--      casa) o un gasto que no va a una obra (gasolina y peajes, seguros, el
--      teléfono, el programa de la oficina…).
-- Una tienda de material (o un proveedor que no dice nada de esto) sigue
-- con su obra del día. Lo 3 y lo 5 leen otros movimientos: por eso esta
-- función se llama SOLO cuando hay una obra del día que proponer (la tarjeta
-- de una compra con la cuenta de obra; y, al leer la Bandeja, la de un cargo
-- de un grupo cuya recomendación no la miró, porque Edgar puede elegir para
-- el grupo una cuenta de obra), no en cada tarjeta. p_ctx: lo que
-- fn_bandeja_leer ya calculó ({c: la contraparte, prest: qué pendientes
-- pueden ser de un prestamista, hist: {clave, v} lo del paso 5 de esa
-- contraparte, que es el mismo para todas las tarjetas de un grupo});
-- sin él, lo mira. Solo lee.
-- (Segunda revisión del 14-dic: con la Bandeja de un cierre —cientos de
-- compras de una tienda en días con la cuadrilla y el libro con su
-- historia— esta función costaba 6 ms por tarjeta y la primera lectura,
-- la que recomienda entero el grupo más grande, pasaba del tope de la
-- casa. Lo caro era leer, en CADA compra del grupo, lo ya registrado de la
-- misma tienda: ahora se lee una vez por grupo (hist), lo contestado en la
-- Bandeja va por su índice y el libro solo se mira si la Bandeja no dijo
-- ya que lleva obra, y solo en lo que no se registró por la Bandeja; y lo
-- del paso 3 va por el índice de cuenta y monto.)
create or replace function public.fn_bandeja_obra_dia_no(p_movimiento uuid, p_ctx jsonb default null) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  mem    bandeja_memoria;
  c      jsonb;
  pr     jsonb;
  sg     jsonb;
  v_mot  text;
  v_cl   text;
  v_hist text;
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto >= 0 then
    return null;   -- (solo los cargos: de un depósito no se propone la obra por el día en que llegó)
  end if;
  c := coalesce(p_ctx->'c', fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque));
  v_cl := c->>'clave';
  -- 1. LO QUE NO ES UNA COMPRA
  if c->>'clase' = 'nomina' then
    return 'es de la nómina';
  elsif c->>'clase' = 'transferencia' then
    return 'es dinero entre tus cuentas';
  elsif c->>'clase' = 'cajero' then
    return 'es un retiro de cajero';
  end if;
  v_mot := coalesce(m.propuesta->>'motivo', '');
  if v_mot = 'cuota_prestamo'
     or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'
                                                        else '[]'::jsonb end) o
                 where o->>'llamar' = 'fn_prestamo_cuota') then
    return 'el banco lo reconoce como la cuota de un préstamo';
  elsif v_mot = 'nomina' then
    return 'es de la nómina';
  elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado') then
    return 'el banco lo reconoce como dinero entre tus cuentas';
  elsif v_mot in ('interes_tarjeta', 'cargo_banco') then
    return 'el banco lo reconoce como un cargo del banco o de la tarjeta';
  end if;
  -- 2. LO QUE VA A UN PRESTAMISTA
  pr := case when p_ctx ? 'prest' and not (p_ctx->'prest' ? m.id::text) then null else fn_bandeja_prestamista(m.desc_norm) end;
  if pr->>'por' = 'linea' then
    return format('es un pago de tu línea de crédito de %s', pr->>'prestamista');
  elsif pr is not null then
    return format('va a %s, un prestamista: es la cuota de un préstamo', pr->>'prestamista');
  end if;
  if v_cl is not null then
    -- 3. CADA MES POR EL MISMO MONTO, AL CENTAVO (fn_bandeja_obra_dia_mes): lo que leer la Bandeja ya miró de todas sus tarjetas en
    --    UNA consulta (mes: {movimiento: sí o no}), o se mira aquí
    if coalesce(case when p_ctx->'mes' ? m.id::text then (p_ctx->'mes'->>m.id::text)::boolean
                     else (fn_bandeja_obra_dia_mes(jsonb_build_object(m.id::text, v_cl))->>m.id::text)::boolean end, false) then
      return 'se repite cada mes por el mismo monto, como una cuota, un seguro o una suscripción';
    end if;
    -- 4. LO QUE EDGAR DIJO de esa contraparte (si vale para lo que el banco describe ahora)
    select * into mem from bandeja_memoria bm where bm.clave = v_cl and bm.activa;
    if found and fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                         mem.sugerida, m.desc_norm) then
      if mem.accion in ('contratista', 'cuadrilla')
         or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria') then
        return null;
      end if;
      return case mem.accion
               when 'personal' then format('me dijiste que lo de «%s» es tuyo', c->>'nombre')
               when 'gasto' then format('me dijiste que lo de «%s» es «%s», que no va a una obra', c->>'nombre',
                                        fn_bandeja_cuenta_llana(mem.datos->>'cuenta'))
               when 'traspaso' then format('me dijiste que lo de «%s» es dinero entre tus cuentas', c->>'nombre')
               when 'prestamo' then format('me dijiste que lo de «%s» es dinero de un préstamo', c->>'nombre')
               else format('lo que me dijiste de «%s» no va a una obra', c->>'nombre') end;
    end if;
    -- 5. LO QUE YA SE REGISTRÓ de esa contraparte (en la Bandeja y en el libro): lo que ya calculó quien llama para todo su grupo,
    --    o se mira aquí
    v_hist := case when p_ctx->'hist'->>'clave' = v_cl then p_ctx->'hist'->>'v' else fn_bandeja_obra_dia_hist(v_cl) end;
    if v_hist = 'con' then
      return null;   -- (algo de lo de antes llevaba obra: se propone la del día, diga lo que diga el nombre)
    elsif v_hist = 'sin' then
      return format('lo que ya se registró de «%s» no iba a una obra', c->>'nombre');
    end if;
  end if;
  -- 6. LO QUE SUGIERE EL NOMBRE DEL COMERCIO
  sg := fn_bandeja_sugerida(m.desc_norm);
  if sg->>'accion' = 'personal' then
    return format('por el nombre del comercio (%s), es algo tuyo', c->>'nombre');
  elsif sg->>'accion' = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = sg->>'cuenta') = 'prohibida' then
    return format('por el nombre del comercio (%s), es «%s», que no va a una obra', c->>'nombre', fn_bandeja_cuenta_llana(sg->>'cuenta'));
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_obra_dia_no(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_dia_no(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_obra_dia_no(uuid, jsonb) is 'c17: si en un cargo se puede proponer la obra de ese día (la de las horas de la cuadrilla o la de la visita): nulo si se puede; si no, el porqué en llano (no es una compra, va a un prestamista, se repite cada mes por el mismo monto —también con lo de antes del corte—, lo que Edgar dijo o lo que ya se registró de esa contraparte no va a una obra, o el nombre del comercio dice que no). p_ctx puede traer lo ya calculado ({c, prest, hist}). Solo lee.';

-- (14-dic, C-F29, segunda revisión) LO YA REGISTRADO DE UNA CONTRAPARTE,
-- ¿llevaba obra? El paso 5 de fn_bandeja_obra_dia_no, aparte: depende solo
-- de la contraparte (p_clave), así que fn_bandeja_leer y fn_bandeja_grupo
-- lo miran UNA vez por grupo y se lo pasan a cada tarjeta (antes se leía en
-- cada compra de la tienda, y con cientos de compras en días con la
-- cuadrilla la primera lectura de la Bandeja pasaba del tope). Devuelve
-- 'con' si algo de lo de antes llevaba obra (un pago a un subcontratista o
-- a la cuadrilla, o un gasto con su obra), 'sin' si todo fue algo de Edgar
-- o un gasto que no va a una obra, y nulo si no hay nada que mirar. Mira:
--   · lo contestado en la Bandeja (bandeja_hechos, sin lo deshecho y sin lo
--     de un movimiento que sigue esperando —ese no se registró—), los seis
--     últimos, por su índice;
--   · y, si eso no dijo ya que lleva obra, lo que está en el libro por otro
--     camino (la pantalla de antes, la IA de antes): los últimos cargos
--     suyos ya casados que la Bandeja no registró (lo de la Bandeja ya se
--     miró arriba), por la palabra más larga de su nombre, y las cuentas de
--     su asiento.
-- Solo lee.
create index if not exists bandeja_hechos_clave_idx on public.bandeja_hechos (memoria_clave, el desc) where deshecho_el is null;
create or replace function public.fn_bandeja_obra_dia_hist(p_clave text) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  x     record;
  v_tok text;
  v_o   boolean;
  v_p   boolean;
  v_sin boolean := false;
begin
  if p_clave is null then
    return null;
  end if;
  -- en la Bandeja
  for x in select h.accion, h.datos
             from bandeja_hechos h
            where h.memoria_clave = p_clave and h.deshecho_el is null
              and not exists (select 1 from movimientos_banco mb where mb.id = h.movimiento_id and mb.estado = 'pendiente')
            order by h.el desc
            limit 6 loop
    if x.accion in ('contratista', 'cuadrilla') or x.datos ? 'proyecto_id' then
      return 'con';
    elsif x.accion in ('personal', 'traspaso', 'prestamo', 'aporte')
          or (x.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = x.datos->>'cuenta') = 'prohibida') then
      v_sin := true;
    end if;
  end loop;
  -- … y en el libro, lo registrado por otro camino (los candidatos, por la palabra más larga de su nombre)
  select w.w into v_tok
    from unnest(string_to_array(substr(p_clave, position(':' in p_clave) + 1), ' ')) as w(w)
   where length(w.w) >= 3 and w.w not in ('PERMISOS', 'SERVICIOS', 'COMISIONES')
   order by length(w.w) desc, w.w
   limit 1;
  if v_tok is not null then
    for x in select y.cuenta, y.asiento_id
               from (select z.desc_norm, z.memo, z.monto, z.tipo_banco, z.cheque, z.cuenta, z.asiento_id
                       from movimientos_banco z
                      where z.monto < 0 and z.estado in ('casado', 'en_transito') and z.asiento_id is not null
                        and position(v_tok in upper(z.desc_norm)) > 0
                        and not exists (select 1 from bandeja_hechos h where h.movimiento_id = z.id and h.deshecho_el is null)
                      order by z.fecha desc
                      limit 12) y
              where fn_bandeja_contraparte(y.desc_norm, y.memo, y.monto, y.tipo_banco, y.cheque)->>'clave' = p_clave
              limit 6 loop
      select coalesce(bool_or(k.regla_obra = 'obligatoria'), false), coalesce(bool_and(k.regla_obra = 'prohibida'), false) into v_o, v_p
        from asiento_lineas l
        join cuentas k on k.codigo = l.cuenta
       where l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta;
      if v_o then
        return 'con';
      elsif v_p then
        v_sin := true;
      end if;
    end loop;
  end if;
  return case when v_sin then 'sin' end;
end $$;
revoke execute on function public.fn_bandeja_obra_dia_hist(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_dia_hist(text) to authenticated;
comment on function public.fn_bandeja_obra_dia_hist(text) is 'c17: lo ya registrado de una contraparte (lo contestado en la Bandeja y lo del libro por otro camino): con si algo llevaba obra, sin si todo fue algo de Edgar o un gasto que no va a una obra, nulo si no hay nada. El paso 5 de fn_bandeja_obra_dia_no, que leer la Bandeja y decidir un grupo miran una vez por grupo. Solo lee.';

-- (14-dic, C-F29, segunda revisión) ¿SE REPITE CADA MES POR EL MISMO MONTO?
-- El paso 3 de fn_bandeja_obra_dia_no, para MUCHOS cargos en UNA consulta.
-- p: {movimiento: clave de su contraparte}. Devuelve {movimiento: true si
-- se repite cada mes, false si no} (solo de los cargos de p). Es «cada
-- mes» si otros cargos de esa misma contraparte, en la MISMA cuenta, por
-- el MISMO monto al centavo, caen en meses distintos y cerca del mismo día
-- del mes (cuatro días arriba o abajo) y NINGUNO por ese monto cae fuera
-- de ese paso (otro a una, dos o tres semanas, o a mitad de mes, dice que
-- se paga cada semana o que se compra a menudo por ese precio; el mismo
-- día no cuenta: dos compras iguales en la misma visita no dicen nada):
--   · con dos meses o más en el paso;
--   · o con UNO solo (la de octubre y la de noviembre, sin septiembre) si
--     en esas semanas (35 días arriba o abajo) esa contraparte no tiene
--     otro cargo por otro monto: así es un cargo fijo de cada mes; en una
--     tienda donde se compra a menudo siempre los hay.
-- Lo ignorado de antes del corte CUENTA (como en c6: es la historia, que
-- está en QuickBooks; sin el que ya se dijo que era el mismo que otro); lo
-- ignorado después del corte, no (Edgar lo apartó). De cada cargo se miran
-- los 24 candidatos más cercanos por ese monto, y de esos, los que de
-- verdad son de su contraparte (de cada texto distinto se pregunta una
-- vez); los otros cargos por otro monto se buscan por las palabras del
-- nombre de la contraparte.
-- POR QUÉ ASÍ: el monto no se puede buscar por su índice con la sesión de
-- Edgar (la regla de la tabla va antes, y la comparación de montos no es de
-- las que pueden ir antes de ella), así que buscarlo cargo por cargo leía
-- la cuenta entera en cada tarjeta: con la Bandeja de un cierre, la
-- primera lectura pasaba del tope. Aquí se lee el banco UNA vez para todas.
-- Solo lee.
create or replace function public.fn_bandeja_obra_dia_mes(p jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
-- (en plpgsql y no en sql: así su plan se guarda y no se vuelve a hacer en cada llamada)
declare
  r jsonb;
begin
  with corte as (
    select coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01') as d),
  m as (
    -- (las palabras del nombre de su contraparte, para buscar sus otros cargos sin pasar cada movimiento por fn_bandeja_contraparte:
    -- cualquiera de ellas, porque el nombre de una marca conocida puede no estar entero en el texto —QBOOKS es QUICKBOOKS—)
    select mb.id, mb.cuenta, mb.monto, mb.fecha, e.value as cl,
           array(select w.w from unnest(string_to_array(substr(e.value, position(':' in e.value) + 1), ' ')) as w(w)
                  where length(w.w) >= 3 and w.w not in ('PERMISOS', 'SERVICIOS', 'COMISIONES')) as pal
      from jsonb_each_text(case when jsonb_typeof(p) = 'object' then p else '{}'::jsonb end) e
      join movimientos_banco mb
        on mb.id = case when e.key ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then e.key::uuid end
     where mb.monto < 0 and e.value is not null),
  -- LOS CANDIDATOS: la misma cuenta y el mismo monto (en un solo recorrido del banco para todos); los 24 más cercanos de cada cargo
  z as (
    select x.* from (
      select m.id, m.cl, m.fecha as mf, z.fecha, z.desc_norm, z.memo, z.tipo_banco, z.cheque,
             row_number() over (partition by m.id order by abs(z.fecha - m.fecha), z.id) as r
        from m
        cross join corte
        join movimientos_banco z on z.cuenta = m.cuenta and z.monto = m.monto
       where z.id <> m.id and z.fecha <> m.fecha and z.fecha between m.fecha - 400 and m.fecha + 400
         and (z.estado <> 'ignorado' or (z.fecha < corte.d and z.duplicado is null))) x
     where x.r <= 24),
  -- (de quién es cada texto distinto, una vez —materialized: si no, el plan puede volver a preguntarlo en cada fila—: muchos
  -- candidatos dicen lo mismo, el mismo cargo de cada mes)
  zk as materialized (
    select t.desc_norm, t.memo, t.tipo_banco, t.cheque,
           fn_bandeja_contraparte(t.desc_norm, t.memo, -1, t.tipo_banco, t.cheque)->>'clave' as cl
      from (select distinct z.desc_norm, z.memo, z.tipo_banco, z.cheque from z) t),
  y as (
    select z.id, x.k, x.k <> 0 and abs(z.fecha - (z.mf + make_interval(months => x.k))::date) <= 4 as paso
      from z
      join zk on zk.desc_norm is not distinct from z.desc_norm and zk.memo is not distinct from z.memo
             and zk.tipo_banco is not distinct from z.tipo_banco and zk.cheque is not distinct from z.cheque
      cross join lateral (select round((z.fecha - z.mf) / 30.44)::int as k) x
     where zk.cl = z.cl),
  v as materialized (
    select m.id, m.cuenta, m.monto, m.fecha, m.cl, m.pal,
           count(distinct y.k) filter (where y.paso) as n, count(y.id) filter (where not y.paso) as fue
      from m left join y on y.id = m.id
     group by m.id, m.cuenta, m.monto, m.fecha, m.cl, m.pal),
  -- CON UN SOLO MES MÁS EN EL PASO, los otros cargos de esa contraparte por otro monto en esas semanas: se leen una vez por
  -- contraparte (y no cargo por cargo; los que llevan alguna palabra de su nombre) y se mira cada cargo contra ellos
  g as (
    select v.cuenta, v.cl, v.pal, min(v.fecha) - 35 as desde, max(v.fecha) + 35 as hasta
      from v where v.n = 1 and v.fue = 0 and cardinality(v.pal) > 0
     group by v.cuenta, v.cl, v.pal),
  gz as (
    select g.cl, z.fecha, z.monto, z.desc_norm, z.memo, z.tipo_banco, z.cheque
      from g
      cross join corte
      join movimientos_banco z on z.cuenta = g.cuenta and z.fecha between g.desde and g.hasta
     where z.monto < 0 and (z.estado <> 'ignorado' or (z.fecha < corte.d and z.duplicado is null))
       and exists (select 1 from unnest(g.pal) w(w) where position(w.w in z.desc_norm) > 0 or position(w.w in upper(coalesce(z.memo, ''))) > 0)),
  gk as materialized (
    select t.desc_norm, t.memo, t.tipo_banco, t.cheque,
           fn_bandeja_contraparte(t.desc_norm, t.memo, -1, t.tipo_banco, t.cheque)->>'clave' as cl
      from (select distinct gz.desc_norm, gz.memo, gz.tipo_banco, gz.cheque from gz) t),
  gd as materialized (
    select gz.cl, gz.fecha, gz.monto
      from gz
      join gk on gk.desc_norm is not distinct from gz.desc_norm and gk.memo is not distinct from gz.memo
             and gk.tipo_banco is not distinct from gz.tipo_banco and gk.cheque is not distinct from gz.cheque
     where gk.cl = gz.cl)
  select coalesce(jsonb_object_agg(v.id::text,
           case when v.fue > 0 or v.n = 0 then false
                when v.n >= 2 then true
                when cardinality(v.pal) = 0 then false
                else not exists (select 1 from gd where gd.cl = v.cl and gd.monto <> v.monto and abs(gd.fecha - v.fecha) <= 35) end),
         '{}'::jsonb) into r
    from v;
  return r;
end $$;
revoke execute on function public.fn_bandeja_obra_dia_mes(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_dia_mes(jsonb) to authenticated;
comment on function public.fn_bandeja_obra_dia_mes(jsonb) is 'c17: de muchos cargos a la vez ({movimiento: clave de su contraparte}), si cada uno se repite cada mes por el mismo monto al centavo en la misma cuenta (dos meses o más en el paso, o uno solo sin otros cargos de esa contraparte por otro monto en esas semanas; ninguno fuera del paso; lo ignorado de antes del corte cuenta): {movimiento: true o false}. El paso 3 de fn_bandeja_obra_dia_no, que leer la Bandeja mira una vez para todas sus tarjetas. Solo lee.';

-- (14-dic, C-F30) ¿CABE ESTE CARGO EN ESA OBRA? EL TOPE DE SENSATEZ.
-- En producción, a dos cargos de miles de un proveedor de material (unos
-- 8,100 y unos 4,000) la tarjeta les proponía la obra de ese día: una
-- visita de servicio cuyo contrato es de unos cientos. La obra de ese día
-- (o la de la visita, o la que la IA de antes trae firme) es una pista
-- para una compra que cabe en esa obra; un cargo mucho mayor que lo que la
-- obra puede llevar es material para varias obras, para la bodega, o el
-- pago de la cuenta del proveedor. Lo que cada obra puede llevar sale de su
-- ficha y del libro (fn_bandeja_obra_topes):
--   · el contrato (finanzas_proyecto.contrato, el mismo precio que usan el
--     WIP de c12 y el costo por obra de c10) y lo gastado en ella (sus
--     líneas de costo en el libro, con obra: lo que ya se registró, con sus
--     reversos);
--   · sin contrato, el presupuesto de material de la ficha
--     (finanzas_proyecto.presupuesto_materiales) y el material ya registrado
--     en ella (51xx).
-- NO CABE (fn_bandeja_obra_cabe devuelve el porqué, en llano, detrás de «No
-- te propongo la obra de ese día: …»):
--   · con contrato: si el cargo es más que todo el contrato, o si con él lo
--     gastado en esa obra pasaría del contrato (la obra costaría más de lo
--     que se cobra por ella);
--   · sin contrato y con presupuesto de material, SOLO SI LO QUE SE REGISTRA
--     ES MATERIAL (un gasto a una cuenta 51xx): si el cargo es más que todo
--     ese presupuesto, o si con él el material de la obra pasaría del doble
--     de lo presupuestado (un presupuesto es una estimación: pasarse un poco
--     es normal, el doble no).
-- (14-dic, C-F30, revisión) p_cuenta es la cuenta a la que iría el cargo.
-- Solo el material (51xx) se compara con el presupuesto de material; otra
-- (el pago a un subcontratista va a 5200, el equipo a 5300…) o nula (no se
-- sabe qué es: al leer, la tarjeta de un grupo sin recomendación), solo con
-- el contrato: un Zelle a un subcontratista no es material, y compararlo
-- con lo presupuestado de material lo dejaba sin su obra (y la tarjeta le
-- ofrecía la bodega). Quien quiera lo más estricto con algo que todavía no
-- se sabe qué es (lo que se le da a la IA del «Dímelo», que puede ponerlo
-- como material) pasa la cuenta del material, 5100.
-- Y LA OBRA POR TIEMPO Y MATERIAL (la de servicio, o la que c12 marca «tm»:
-- su contrato es una estimación y lo gastado de más se le cobra al cliente):
-- solo «más que todo su contrato»; que lo gastado pase de él no dice nada.
-- Sin contrato ni presupuesto en la ficha no hay con qué comparar: cabe (se
-- propone como siempre). Es solo para PROPONER: Edgar puede elegir esa obra
-- igual (su respuesta no se frena por esto).
-- p_topes: lo que fn_bandeja_obra_topes ya leyó ({obra: {…}}: leer la
-- Bandeja lo lee una vez para todas las obras de ese día); sin él, se lee
-- aquí. Solo lee.
create or replace function public.fn_bandeja_obra_topes(p_ids text[]) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  r jsonb;
begin
  if coalesce(cardinality(p_ids), 0) = 0 then
    return '{}'::jsonb;
  end if;
  -- (lo gastado: las líneas de costo con esa obra, por su índice de obra; el contrato y el presupuesto, de la ficha de la app,
  -- si está en esta base)
  with o as (select p.id, p.nombre from proyectos p where p.id = any (p_ids)),
       g as (select l.proyecto_id, sum(l.monto) as costo, sum(l.monto) filter (where l.cuenta like '51%') as material
               from asiento_lineas l
               join cuentas k on k.codigo = l.cuenta and k.tipo = 'costo'
              where l.proyecto_id = any (p_ids)
              group by l.proyecto_id)
  select coalesce(jsonb_object_agg(o.id, jsonb_build_object('nombre', o.nombre, 'gastado', round(coalesce(g.costo, 0), 2),
                                                            'gastado_material', round(coalesce(g.material, 0), 2))), '{}'::jsonb)
    into r
    from o left join g on g.proyecto_id = o.id;
  if to_regclass('public.finanzas_proyecto') is not null then
    select r || coalesce(jsonb_object_agg(f.proyecto_id, (r->f.proyecto_id) || jsonb_strip_nulls(jsonb_build_object(
                  'contrato', case when f.contrato > 0 then round(f.contrato, 2) end,
                  'material', case when f.presupuesto_materiales > 0 then round(f.presupuesto_materiales, 2) end))), '{}'::jsonb)
      into r
      from finanzas_proyecto f
     where f.proyecto_id = any (p_ids) and r ? f.proyecto_id;
  end if;
  -- (C-F30, revisión) LA OBRA POR TIEMPO Y MATERIAL, como la ve el WIP de c12: la que su marca dice «tm», o la de servicio sin la
  -- marca «contrato» (sin c12 en esta base, solo la de servicio). Su contrato es una estimación
  if to_regclass('public.wip_obras') is not null then
    select r || coalesce(jsonb_object_agg(p.id, (r->p.id) || jsonb_build_object('tm', true)), '{}'::jsonb)
      into r
      from proyectos p
      left join wip_obras o on o.proyecto_id = p.id
     where p.id = any (p_ids) and r ? p.id
       and coalesce(o.modo = 'tm', lower(btrim(coalesce(p.tipo, ''))) = 'servicio');
  else
    select r || coalesce(jsonb_object_agg(p.id, (r->p.id) || jsonb_build_object('tm', true)), '{}'::jsonb)
      into r
      from proyectos p
     where p.id = any (p_ids) and r ? p.id and lower(btrim(coalesce(p.tipo, ''))) = 'servicio';
  end if;
  return r;
end $$;
revoke execute on function public.fn_bandeja_obra_topes(text[]) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_topes(text[]) to authenticated;
comment on function public.fn_bandeja_obra_topes(text[]) is 'c17: lo que cada obra puede llevar, para el tope de sensatez de la obra propuesta (C-F30): {obra: {nombre, contrato (el de su ficha), material (su presupuesto de material), gastado (sus líneas de costo en el libro), gastado_material (51xx), tm (por tiempo y material: de servicio o marcada «tm» en el WIP; su contrato es una estimación)}}. Solo lee.';

create or replace function public.fn_bandeja_obra_cabe(p_proyecto text, p_monto numeric, p_cuenta text default null, p_topes jsonb default null)
returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  t    jsonb;
  v_m  numeric := abs(coalesce(p_monto, 0));
  v_c  numeric;
  v_p  numeric;
  v_g  numeric;
  v_gm numeric;
  v_n  text;
  v_tm boolean;
begin
  if p_proyecto is null or v_m = 0 then
    return null;
  end if;
  t := case when jsonb_typeof(p_topes) = 'object' and p_topes ? p_proyecto then p_topes->p_proyecto
            else fn_bandeja_obra_topes(array[p_proyecto])->p_proyecto end;
  if t is null then
    return null;   -- (esa obra no está en Proyectos: lo dirá la validación)
  end if;
  v_n := t->>'nombre';
  v_c := fn_bandeja_num(t->>'contrato');
  v_p := fn_bandeja_num(t->>'material');
  v_g := coalesce(fn_bandeja_num(t->>'gastado'), 0);
  v_gm := coalesce(fn_bandeja_num(t->>'gastado_material'), 0);
  -- (C-F30, revisión) la obra por tiempo y material: su contrato es una estimación; solo cuenta «más que todo él»
  v_tm := coalesce((t->>'tm')::boolean, false);
  if v_c is not null then
    if v_m > v_c then
      return format('este cargo (%s) es más que todo el contrato de la obra %s (%s)', fn_bandeja_usd(v_m), v_n, fn_bandeja_usd(v_c));
    elsif v_g + v_m > v_c and not v_tm then
      return format('con este cargo (%s), lo gastado en la obra %s llegaría a %s, más que todo su contrato (%s)', fn_bandeja_usd(v_m), v_n,
                    fn_bandeja_usd(v_g + v_m), fn_bandeja_usd(v_c));
    end if;
  -- (C-F30, revisión) el presupuesto de MATERIAL, solo con lo que es material (un gasto a una cuenta 51xx): no con el pago a un
  -- subcontratista (5200), ni con otra cuenta de obra, ni con lo que todavía no se sabe qué es (p_cuenta nula)
  elsif v_p is not null and coalesce(p_cuenta, '') like '51%' then
    if v_m > v_p then
      return format('este cargo (%s) es más que todo el material presupuestado para la obra %s (%s)', fn_bandeja_usd(v_m), v_n,
                    fn_bandeja_usd(v_p));
    elsif v_gm + v_m > 2 * v_p and not v_tm then
      return format('con este cargo (%s), el material de la obra %s llegaría a %s, más del doble de lo presupuestado (%s)', fn_bandeja_usd(v_m),
                    v_n, fn_bandeja_usd(v_gm + v_m), fn_bandeja_usd(v_p));
    end if;
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_obra_cabe(text, numeric, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_cabe(text, numeric, text, jsonb) to authenticated;
comment on function public.fn_bandeja_obra_cabe(text, numeric, text, jsonb) is 'c17: el tope de sensatez de la obra que se iba a proponer en un cargo (C-F30): nulo si cabe (o si su ficha no tiene contrato ni presupuesto de material con que comparar); si no, el porqué en llano (es más que todo su contrato, o con él lo gastado pasaría de su contrato —no en una obra por tiempo y material—; sin contrato, lo mismo con su presupuesto de material y el doble, solo si p_cuenta es material —51xx—: el pago a un subcontratista, 5200, otra cuenta o p_cuenta nula, no se sabe qué es, solo con el contrato). p_topes: lo ya leído por fn_bandeja_obra_topes. Solo lee.';

-- (14-dic, C-F30) LO QUE YA ESTÁ EN EL LIBRO POR SUS RECIBOS: si c6 propone
-- para un cargo el pago de la cuenta de un proveedor (fn_banco_pagar_proveedor:
-- ese proveedor tiene recibos subidos a su cuenta, con su material ya en el
-- libro, sin pagar), a quién y cuánto se le debe (lo que c6 guardó con la
-- opción). Con varios, el que más se le debe. Nada si no hay.
create or replace function public.fn_bandeja_cuenta_prov(p_opciones jsonb)
returns table (nombre text, debe numeric)
language sql stable
set search_path = public, pg_temp
as $$
  select coalesce((select pv.nombre from proveedores pv where pv.id::text = o->>'proveedor'),
                  nullif(regexp_replace(coalesce(o->>'texto', ''), '^(Pago a|Abono a) ([^(]+?)( \(.*)?$', '\2'), '')),
         (select coalesce(sum(fn_bandeja_num(i->>'saldo')), 0)
            from jsonb_array_elements(case when jsonb_typeof(o->'partidas_abiertas') = 'array' then o->'partidas_abiertas' else '[]'::jsonb end) i)
    from jsonb_array_elements(case when jsonb_typeof(p_opciones) = 'array' then p_opciones else '[]'::jsonb end) o
   where o->>'llamar' = 'fn_banco_pagar_proveedor'
     -- (solo si de verdad se le debe algo: c6 nombra también al proveedor que no tiene nada abierto)
     and (select coalesce(sum(fn_bandeja_num(i->>'saldo')), 0)
            from jsonb_array_elements(case when jsonb_typeof(o->'partidas_abiertas') = 'array' then o->'partidas_abiertas' else '[]'::jsonb end) i) > 0
   order by 2 desc
   limit 1
$$;
revoke execute on function public.fn_bandeja_cuenta_prov(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cuenta_prov(jsonb) to authenticated;
comment on function public.fn_bandeja_cuenta_prov(jsonb) is 'c17: de las opciones de c6 de un cargo, el proveedor con recibos a su cuenta sin pagar (la opción de pagarle) y cuánto se le debe; con varios, el que más (C-F30). Solo lee.';

-- (14-dic, C-F30) LAS SALIDAS de una COMPRA que no cabe en la obra que se
-- iba a proponer: «Material en bodega» (si esa categoría está en esta base)
-- y, si c6 dice que ese proveedor tiene recibos subidos a su cuenta sin
-- pagar (una opción de pagarle), a quién y cuánto se le debe. Repartirla
-- entre obras se puede siempre en un gasto de obra. (Revisión del mismo día:
-- solo los datos; lo que se le dice a Edgar lo escribe la recomendación,
-- que sabe qué es el cargo: solo un gasto tiene estas salidas, y la bodega
-- solo el material.) Devuelve {bodega (la cuenta), proveedor (su nombre),
-- debe}.
create or replace function public.fn_bandeja_grande(p_movimiento uuid) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  v_bod  text;
  v_prov text;
  v_debe numeric;
begin
  select * into m from movimientos_banco where id = p_movimiento;
  select c.cuenta into v_bod
    from fn_bandeja_cat() c join cuentas k on k.codigo = c.cuenta
   where c.clave = 'bodega' and k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true);
  select x.nombre, x.debe into v_prov, v_debe from fn_bandeja_cuenta_prov(m.propuesta->'opciones') x;
  return jsonb_strip_nulls(jsonb_build_object('bodega', v_bod, 'proveedor', v_prov, 'debe', v_debe));
end $$;
revoke execute on function public.fn_bandeja_grande(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_grande(uuid) to authenticated;
comment on function public.fn_bandeja_grande(uuid) is 'c17: las salidas de una compra que no cabe en la obra que se iba a proponer (C-F30): {bodega (la cuenta de «Material en bodega», si está en el plan), proveedor y debe (si c6 dice que ese proveedor tiene recibos a su cuenta sin pagar)}. Lo que se le dice a Edgar lo escribe fn_bandeja_recomendar (solo en un gasto; la bodega, solo en material). Solo lee.';



-- ---------------------------------------------------------------------
-- 7b. (20-dic-2026, C-F43) EL GASTO DE OPERACIONES SIN FOTO Y SU CARGO DEL
--     BANCO. Muchas compras se anotan en Operaciones por obra SIN foto
--     (recibos.estado = 'sin_foto', con su obra, su CO, su total, su fecha y
--     su tarjeta o su forma de pago). Por la regla de la foto no entran al
--     libro, y su cargo del banco o de la tarjeta esperaba aquí sin obra.
--     Desde hoy, cuando un cargo pendiente CUADRA EXACTO con uno de esos
--     gastos, se registra con la cuenta, la obra y el CO de ESE gasto, y el
--     gasto queda ENLAZADO a ese registro (en el asiento del banco:
--     procedencia.recibos_sin_foto; c3 lo lee del libro y no lo mete otra
--     vez): el banco prueba el pago, y la foto, si llega después, queda como
--     su comprobante. LA REGLA VIVE UNA SOLA VEZ, aquí (fn_bandeja_sin_foto),
--     y se calcula en el momento, nunca se guarda: la usan la recomendación,
--     la validación, la rutina que registra sola y LA PUERTA DEL BANCO
--     (fn_banco_clasificar, de c6, que la llama por su nombre con el cargo y
--     el recibo ya tomados, antes de escribir nada). No es de c6 porque el
--     control del banco no deja que la API ejecute ninguna fn_banco_* que no
--     esté en su lista fija, y esta la tiene que poder leer la Bandeja con
--     la sesión del dueño (c17 no tiene ninguna SECURITY DEFINER).
--
--     EL CARGO: pendiente, dinero que salió, sin un «posible duplicado» por
--     decir, y del que c6 no dice otra cosa (su motivo es «ticket en la
--     bandeja» o «sin ticket»). (Para saber si es el ÚNICO cargo de un gasto
--     se cuentan TODOS los cargos pendientes, también los demás, y los ya
--     registrados a mano que no están unidos a ningún gasto.)
--     EL GASTO ES CANDIDATO (estricto) si: está 'sin_foto' y c3 lo tiene
--     esperando justo por eso (pendiente / sin_foto: así no está anulado, es
--     de después del corte y no se está leyendo); tiene total mayor que
--     cero; no tiene asiento propio ni está ya enlazado a otro cargo; su
--     obra existe (y no es «sin_asignar», que es como el conector deja una
--     compra sin obra); su categoría tiene cuenta (activa, de costo, de gasto o
--     un activo que se compra); su total es el del cargo AL CENTAVO; si dice
--     con qué se pagó, es esta cuenta (los últimos 4 de una tarjeta dada de
--     alta y activa de ESTA cuenta; si no los dice, «credito» es una tarjeta
--     y «debito» o «zelle» un banco; efectivo y a cuenta del proveedor,
--     nunca); y su fecha cae en la ventana de la compra, la de c6 (desde 3
--     días antes del día de la compra que dice el banco —o 7 antes del
--     cargo, si no lo dice— hasta 3 después del cargo).
--     ENTRA SOLO (unico) solo si, además (24-dic: así, y en una frase, EL
--     BANCO NOMBRA AL PROVEEDOR QUE EL GASTO DICE Y EL MOVIMIENTO ES UNA
--     COMPRA): no hay en el libro nada por ese mismo monto esperando su cargo
--     (el recibo con foto de otra compra igual); es el ÚNICO gasto que cuadra
--     con ese cargo y no hay otro recibo de ese monto esperando un dato; ese
--     cargo es el ÚNICO pendiente que cuadra con ese gasto; ningún otro cargo
--     de ese monto, ya registrado a mano y sin unir, pudo ser el de ese
--     gasto; no hay en el libro un recibo de esa tienda, con otro total,
--     esperando su cargo (la puerta del banco lo pregunta); el gasto está
--     fechado EL DÍA DEL CARGO O ANTES y, si el banco da el día de la compra,
--     no más de un día después de ella; el cargo es UNA COMPRA
--     (fn_bandeja_no_compra); EL BANCO NOMBRA AL PROVEEDOR DEL GASTO
--     (fn_bandeja_nombra; un gasto sin proveedor pregunta, y los últimos 4 de
--     la tarjeta, que siguen teniendo que cuadrar, ya no bastan); la regla de
--     su categoría está CONFIRMADA; no es un Zelle; el banco no ofrece otra
--     salida (el pago de la cuenta de un proveedor); el cargo no está dentro
--     de una conciliación confirmada; y no fue un «posible duplicado». Si
--     no, `por` dice la primera razón, en este orden: recibo_en_libro,
--     dos_gastos, otro_recibo, dos_cargos, ya_registrado,
--     otro_recibo_tienda, fecha_despues, no_es_compra, sin_respaldo,
--     regla_borrador, zelle, otras_opciones, mes_cerrado, conciliada,
--     fue_duplicado. Y con él, lo que hace falta para decirlo: no_compra (qué
--     es), compra (el día), en_libro (lo que hay por ese monto), tienda (los
--     recibos con otro total) y espera_dato (otro recibo de ese monto que
--     espera un dato, aunque la primera razón sea otra).
--     LO QUE SE LE PARECE Y NO SE UNE (cerca; la tarjeta dice por qué):
--     otro_total (del mismo comercio o de la tarjeta de esta cuenta, a 12 %
--     o menos), tarjeta (sus últimos 4 son de otra cuenta, o de una tarjeta
--     sin dar de alta), forma (efectivo, a cuenta del proveedor, o una
--     tarjeta contra un banco), sin_obra, sin_cuenta, anulado y parte (del
--     mismo comercio, por más: un presupuesto pagado en varios cargos).
--     La suma de varios gastos, un cargo como parte de un gasto y aceptar
--     otro total NO están en esta versión: siguen preguntando.
--     Con un movimiento devuelve {estrictos: [...], unico, por, cerca:
--     [...]}; sin él, la lista de los cargos pendientes que tienen algún
--     candidato estricto, cada uno {movimiento, fecha, monto, descripcion,
--     cuenta, estrictos, unico, por}. Solo lee. Sin el c3 y el c6 de hoy no
--     encuentra nada (todo sigue como antes).
--
--     (23-dic-2026, revisión de C-F43) TRES COSAS QUE LA REGLA DEJABA PASAR:
--     · «EL BANCO NOMBRA A SU COMERCIO» se miraba contra TODO lo que el banco
--       escribe: bastaba una palabra del proveedor en la ciudad («… OCALA
--       FL») o en las palabras del propio banco («DEBIT CARD PURCHASE») para
--       que un cargo de OTRO comercio, por el mismo monto, entrara solo con
--       la obra de ese gasto. Ahora se comparan los NOMBRES (fn_bandeja_nombra,
--       aquí abajo): la ciudad y las palabras del banco no cuentan.
--     · EL CARGO QUE FUE UN «POSIBLE DUPLICADO» y Edgar contestó «no es el
--       mismo»: la regla lo daba por único y la puerta de «entra solo» lo
--       negaba (la rutina lo intentaba en cada pasada y la tarjeta anunciaba
--       algo que no iba a pasar). Ahora la regla dice lo mismo que la
--       puerta: no entra solo (por: fue_duplicado), se confirma de un toque.
--     · EL CARGO DE ESE GASTO QUE YA SE REGISTRÓ A MANO, sin unirlo (antes
--       de anotar el gasto, o con otra obra y su porqué): no contaba, y otro
--       cargo pendiente del mismo monto entraba solo —el gasto, dos veces en
--       el libro—. Ahora cuenta como el otro cargo que es (por:
--       ya_registrado; el estricto dice su día en `otro_registrado`): se
--       pregunta «¿es este?».
--
--     (24-dic-2026, SEGUNDA REVISIÓN) LO QUE TODAVÍA ENTRABA SOLO CON DUDA:
--     · el cargo de OTRA tienda, o uno sin tienda en el gasto, si los últimos
--       4 de la tarjeta cuadraban: la misma tarjeta paga en todas partes;
--     · un Zelle, un cheque, un impuesto, una cuota: con el nombre o con la
--       tarjeta, entraban como la compra del gasto;
--     · otro comercio con el nombre dentro del suyo y un número, o una
--       palabra antes del estado, o cortado en la letra veinte;
--     · el gasto anotado días después de la compra, si el banco asentó el
--       cargo más tarde;
--     · y dos casos en que la puerta del banco dice que no (hay un recibo con
--       foto en el libro, por el mismo monto o de la misma tienda con otro
--       total): la regla los daba por buenos, la rutina lo intentaba en cada
--       pasada y la tarjeta no decía por qué.
--     Todo eso se pregunta ahora, con un toque y diciendo por qué.
-- ---------------------------------------------------------------------
-- ¿EL BANCO NOMBRA AL COMERCIO DE ESE GASTO? (24-dic-2026, segunda revisión de
-- la entrega única; sustituye a las tres comparaciones de antes.) Es lo ÚNICO
-- que respalda que un cargo entre solo o se una solo, así que se prueba con
-- LO QUE SE SABE QUE EL TEXTO DICE, y no con una lista de palabras malas:
--   · DEL TEXTO DEL BANCO se quita solo lo que se RECONOCE. Delante: la forma
--     de pago (POS, DEBIT, CHECKCARD, VISA…), la cartera del teléfono, las
--     letras del procesador (SQ, TST, PC 1234) y su fecha o su número.
--     Detrás, desde el final: números y referencias, el teléfono, la fecha,
--     el estado y, justo delante de él, una CIUDAD CONOCIDA DE ESE ESTADO
--     (c_fl, c_fl_num, c_otras; también pegada a un número).
--   · LO QUE QUEDA ES EL NOMBRE, ENTERO. Una palabra que no se reconoce está en
--     él, y ya no es el nombre anotado: «ZZPERAL 24 HOUR LOCKSMITH», «ZZPERAL
--     DENTAL FL», «ZZPERAL QWERTYVILLE FL» no son «Zzperal». La ciudad sin su
--     estado, o de otro estado, tampoco se reconoce.
--   · EL PROVEEDOR, tal como se anotó, y ese nombre tienen que ser el mismo:
--     las mismas palabras en el mismo orden, sin las de relleno (THE, INC,
--     LLC, COM…), comparadas pegadas («Wal-Mart» es WALMART). Lo de detrás
--     que se reconoció puede ser parte del nombre anotado («Home Depot
--     Tampa»).
--   · LAS CADENAS CONOCIDAS (c_cadena), por su marca y con el apellido con que
--     las escribe el banco: «SHELL OIL», «COSTCO WHSE», «LOWE S OF OCALA FL».
--     Solo nombres enteros: «SHELL ZZ HARDWARE» no es SHELL. AMAZON se lee
--     aparte, con lo que escribe de una compra suya («MKTPL», «NAMZN COM BILL
--     WA»).
--   · EL CORTE DE LA LETRA VEINTE. El banco escribe el nombre en veinte letras
--     y le pega la ciudad («THE HOME DEPO» + «TAMPA FL»). Se reconoce solo si
--     se cumplen las tres: (a) no hay delante un procesador de tarjetas (SQ,
--     TST, SP, PAYPAL…: una cadena no cobra con el de otro, y el que cobra así
--     es otro negocio); (b) lo que queda a la izquierda es, exacto, el nombre
--     de una cadena al que le faltan COMO MUCHO DOS LETRAS; y (c) lo de la
--     derecha es una ciudad conocida con su estado. Todo lo demás que venga
--     cortado se pregunta: con la cartera del teléfono y un «THE» delante
--     quedan ocho letras, y «CITY ELEC», «HARBOR FR» o «UNITED RE» pueden ser
--     de otro. Un nombre que no es de una cadena y acaba justo ahí, sin un
--     número detrás, no se sabe si acabó
--     o si lo cortaron: «+», y no casa con nada. Tampoco el que acaba en «Y»,
--     «AND», «OF»; ni el texto que se acaba con el nombre a esa altura.
--   · Y UNA PALABRA PROPIA: tres letras o más, solo letras, que no sea de las
--     que llevan muchos comercios (c_comun), en los dos nombres; o una cadena
--     conocida. «Gasolina», «Tile Depot» o «ZQ Electric Supply» no son el
--     nombre de nadie.
-- LO QUE QUEDA, dicho y aceptado: otro comercio que se llame exactamente
-- igual, con su ciudad y su estado, no lo distingue nadie por el texto; y
-- uno que, cortado en la letra veinte y sin procesador delante, escriba las
-- mismas letras que una cadena con una o dos de menos («THE HOME DEPO…»),
-- tampoco. De los honrados preguntan los que el banco cortó o los que él
-- escribe con más o con menos palabras que el gasto: nunca se pierden, se
-- confirman de un toque.
--   · fn_bandeja_nombra_palabras(texto, es_proveedor): las palabras de un
--     nombre («=» delante de la marca de una cadena; en el del banco, «~»
--     delante de cada cosa reconocida detrás del nombre, y «+» al final si no
--     se sabe cómo acaba). Se saca UNA vez por gasto y UNA por texto distinto.
--   · fn_bandeja_nombra_cuadra(proveedor, banco, parecido): la comparación.
--     Con «parecido» (solo para AVISAR: «se parece a un gasto…») basta con
--     que un nombre empiece por el otro, palabra a palabra; lo que registra o
--     une usa siempre la entera.
-- Solo comparan textos: no leen ninguna tabla.
create or replace function public.fn_bandeja_nombra_palabras(p_texto text, p_proveedor boolean) returns text[]
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  -- LAS DE RELLENO: no son del nombre de nadie (la forma de la empresa, la unión y lo de una dirección de internet)
  c_relleno  constant text[] := array['THE', 'OF', 'AND', 'Y', 'E', 'INC', 'LLC', 'CORP', 'LTD', 'CO', 'COMPANY', 'COM', 'WWW', 'NET', 'ORG',
                                      'HTTP', 'HTTPS'];
  c_union    constant text[] := array['THE', 'OF', 'AND', 'Y', 'E'];
  -- LAS CADENAS: «|como se escribe entero, pegado=la marca|». Su marca, su apellido de siempre y las otras formas en que el banco
  -- las escribe. Solo nombres ENTEROS: lo que empieza como una cadena y sigue con otra cosa no es la cadena
  c_cadena   constant text := '|HOMEDEPOT=HOMEDEPOT|LOWES=LOWES|LOWESHOMECENTERS=LOWES|LOWESHOMECENTER=LOWES|LOWESHOMEIMPROVEMENT=LOWES|'
              'ACEHARDWARE=ACEHARDWARE|HARBORFREIGHT=HARBORFREIGHT|HARBORFREIGHTTOOLS=HARBORFREIGHT|NORTHERNTOOL=NORTHERNTOOL|'
              'NORTHERNTOOLEQUIP=NORTHERNTOOL|NORTHERNTOOLEQUIPMENT=NORTHERNTOOL|CITYELECTRIC=CITYELECTRIC|CITYELECTRICSUPPLY=CITYELECTRIC|'
              'GRAYBAR=GRAYBAR|GRAYBARELECTRIC=GRAYBAR|FERGUSON=FERGUSON|FERGUSONENT=FERGUSON|FERGUSONENTERPRISES=FERGUSON|'
              'GRAINGER=GRAINGER|WWGRAINGER=GRAINGER|WESCO=WESCO|WESCODIST=WESCO|WESCODISTRIBUTION=WESCO|REXEL=REXEL|REXELUSA=REXEL|'
              'HDSUPPLY=HDSUPPLY|ULINE=ULINE|ULINESHIPSUPPLIES=ULINE|SUNBELT=SUNBELT|SUNBELTRENTALS=SUNBELT|UNITEDRENTALS=UNITEDRENTALS|'
              'SHERWINWILLIAMS=SHERWINWILLIAMS|WALMART=WALMART|WALMARTSUPERCENTER=WALMART|WMSUPERCENTER=WALMART|SAMSCLUB=SAMSCLUB|'
              'COSTCO=COSTCO|COSTCOWHSE=COSTCO|COSTCOWHOLESALE=COSTCO|TARGET=TARGET|TARGETT=TARGET|PUBLIX=PUBLIX|PUBLIXSUPERMAR=PUBLIX|'
              'PUBLIXSUPERMARKET=PUBLIX|PUBLIXSUPERMARKETS=PUBLIX|WINNDIXIE=WINNDIXIE|DOLLARGENERAL=DOLLARGENERAL|DOLLARTREE=DOLLARTREE|'
              'FAMILYDOLLAR=FAMILYDOLLAR|OFFICEDEPOT=OFFICEDEPOT|STAPLES=STAPLES|WALGREEN=WALGREENS|WALGREENS=WALGREENS|CVS=CVS|'
              'CVSPHARMACY=CVS|WAWA=WAWA|RACETRAC=RACETRAC|RACETRACPETROLEUM=RACETRAC|CIRCLEK=CIRCLEK|7ELEVEN=7ELEVEN|SEVENELEVEN=7ELEVEN|SHELL=SHELL|'
              'SHELLOIL=SHELL|SHELLSERVICE=SHELL|SHELLSERVICESTATION=SHELL|SHELLGAS=SHELL|SHELLGASSTATION=SHELL|CHEVRON=CHEVRON|EXXON=EXXON|'
              'EXXONMOBIL=EXXON|MOBIL=MOBIL|SUNOCO=SUNOCO|MARATHON=MARATHON|MARATHONPETRO=MARATHON|MARATHONPETROLEUM=MARATHON|'
              'SPEEDWAY=SPEEDWAY|MURPHY=MURPHY|MURPHYUSA=MURPHY|MURPHYEXPRESS=MURPHY|CITGO=CITGO|VALERO=VALERO|BP=BP|MCDONALDS=MCDONALDS|'
              'BURGERKING=BURGERKING|WENDYS=WENDYS|CHICKFILA=CHICKFILA|SUBWAY=SUBWAY|STARBUCKS=STARBUCKS|DUNKIN=DUNKIN|DUNKINDONUTS=DUNKIN|'
              'TACOBELL=TACOBELL|CHIPOTLE=CHIPOTLE|POLLOTROPICAL=POLLOTROPICAL|AUTOZONE=AUTOZONE|OREILLY=OREILLY|OREILLYAUTOPARTS=OREILLY|'
              'ADVANCEAUTO=ADVANCEAUTO|ADVANCEAUTOPARTS=ADVANCEAUTO|NAPAAUTOPARTS=NAPA|NAPA=NAPA|AMAZON=AMAZON|AMAZONMARKETPLACE=AMAZON|'
              'AMAZONMKTPL=AMAZON|AMAZONMKTPLACE=AMAZON|WORLDELECTRIC=WORLDELECTRIC|WORLDELECTRICSUPPLY=WORLDELECTRIC|84LUMBER=84LUMBER|'
              'FASTENAL=FASTENAL|BESTBUY=BESTBUY|PEPBOYS=PEPBOYS|';
  -- LO QUE EL BANCO PONE DELANTE DEL NOMBRE: la forma de pago, la cartera del teléfono y las letras del procesador
  c_delante  constant text[] := array['POS', 'DEBIT', 'PURCHASE', 'CHECKCARD', 'DBT', 'CRD', 'VISA', 'MASTERCARD', 'RECURRING', 'PREAUTHORIZED',
                                      'AUTHORIZED', 'PIN', 'SQ', 'TST', 'SP', 'PY', 'PP', 'DD', 'BT',
                                      'APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'];
  c_proc     constant text[] := array['SQ', 'TST', 'SP', 'PY', 'PP', 'DD', 'BT'];
  c_cartera  constant text[] := array['APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'];
  -- LO QUE ESCRIBE DE UNA COMPRA EN AMAZON, además de su nombre, los números y su referencia
  c_amazon   constant text[] := array['AMAZON', 'AMZN', 'NAMZN', 'MKTP', 'MKTPL', 'MKTPLACE', 'MARKETPLACE', 'US', 'COM', 'BILL', 'RETAIL', 'RETA',
                                      'NPAYMENTS', 'SEATTLE', 'WA'];
  c_estados  constant text := '|AL|AK|AZ|AR|CA|CO|CT|DE|FL|GA|HI|ID|IL|IN|IA|KS|KY|LA|ME|MD|MA|MI|MN|MS|MO|MT|NE|NV|NH|NJ|NM|NY|NC|ND|OH|OK|OR|'
              'PA|RI|SC|SD|TN|TX|UT|VT|VA|WA|WV|WI|WY|DC|PR|';
  -- LAS CIUDADES QUE SE CONOCEN: las de Florida (los municipios y los sitios de siempre sin ayuntamiento), y las grandes de otros
  -- estados con el suyo. c_fl_num: los pueblos cuyo nombre es también un apellido o una palabra de negocio: solo detrás de un número
  c_fl       constant text := '|ALACHUA|ALFORD|ALLENTOWN|ALTAMONTE SPRINGS|ALTHA|ALTOONA|ALVA|ANNA MARIA|APALACHICOLA|APOLLO BEACH|APOPKA|ARCADIA|ARCHER|'
              'ASTATULA|ATLANTIC BEACH|ATLANTIS|AUBURNDALE|AVENTURA|AVON PARK|AZALEA PARK|BABSON PARK|BAL HARBOUR|BALDWIN|BARTOW|'
              'BAY HARBOR ISLANDS|BAYONET POINT|BAYSHORE GARDENS|BEACON SQUARE|BELLE GLADE|BELLE ISLE|BELLEAIR|BELLEAIR BEACH|BELLEAIR BLUFFS|'
              'BELLEAIR SHORE|BELLEVIEW|BELLVIEW|BEVERLY BEACH|BEVERLY HILLS|BIG PINE KEY|BISCAYNE PARK|BITHLO|BLOOMINGDALE|BLOUNTSTOWN|'
              'BOCA RATON|BOKEELIA|BONIFAY|BONITA|BONITA SPRINGS|BOWLING GREEN|BOYNTON BEACH|BRADENTON|BRADENTON BEACH|BRANDON|BRANFORD|'
              'BRINY BREEZES|BRONSON|BROOKER|BROOKSVILLE|BUCKHEAD RIDGE|BUENAVENTURA LAKES|BUNNELL|BUSHNELL|CALLAHAN|CALLAWAY|CAMPBELLTON|'
              'CANTONMENT|CAPE CANAVERAL|CAPE CORAL|CAPTIVA|CARRABELLE|CARROLLWOOD|CARYVILLE|CASSELBERRY|CEDAR KEY|CENTER HILL|CHAMPIONS GATE|'
              'CHAMPIONSGATE|CHATTAHOOCHEE|CHIEFLAND|CHIPLEY|CHOKOLOSKEE|CHULUOTA|CINCO BAYOU|CITRA|CITRUS PARK|CITRUS SPRINGS|CLARCONA|'
              'CLEARWATER|CLERMONT|CLEWISTON|CLOUD LAKE|COCOA|COCOA BEACH|COCONUT CREEK|COOPER CITY|CORAL GABLES|CORAL SPRINGS|COTTONDALE|'
              'CRAWFORDVILLE|CRESCENT CITY|CRESTVIEW|CROSS CITY|CRYSTAL BEACH|CRYSTAL RIVER|CUTLER BAY|DADE CITY|DANIA BEACH|DAVENPORT|DAVIE|'
              'DAYTONA BEACH|DAYTONA BEACH SHORES|DE LEON SPRINGS|DEBARY|DEERFIELD BEACH|DEFUNIAK SPRINGS|DELAND|DELEON SPRINGS|DELRAY BEACH|'
              'DELTONA|DESTIN|DOCTORS PHILLIPS|DORAL|DUNEDIN|DUNNELLON|EAGLE LAKE|EATONVILLE|EBRO|EDGEWATER|EGYPT LAKE|EL PORTAL|ELFERS|'
              'ELLENTON|ENGLEWOOD|ENSLEY|ESTERO|EUSTIS|EVERGLADES CITY|FANNING SPRINGS|FELLSMERE|FERN PARK|FERNANDINA BEACH|FERRY PASS|'
              'FISHER ISLAND|FLAGLER BEACH|FLEMING ISLAND|FLORIDA CITY|FORT LAUDERDALE|FORT MCCOY|FORT MEADE|FORT MYERS|FORT MYERS BEACH|'
              'FORT PIERCE|FORT WALTON BEACH|FORT WHITE|FOUNTAINEBLEAU|FREEPORT|FROSTPROOF|FRUIT COVE|FRUITLAND PARK|FRUITVILLE|GAINESVILLE|'
              'GIBSONTON|GLEN RIDGE|GLEN SAINT MARY|GOLDEN BEACH|GOLDENROD|GOTHA|GRACEVILLE|GRAND RIDGE|GREATER CARROLLWOOD|GREEN COVE SPRINGS|'
              'GREENACRES|GREENSBORO|GREENVILLE|GRETNA|GROVELAND|GULF BREEZE|GULF STREAM|GULFPORT|HAINES CITY|HALLANDALE|HALLANDALE BEACH|'
              'HASTINGS|HAVERHILL|HERNANDO|HERNANDO BEACH|HIALEAH|HIALEAH GARDENS|HIGH SPRINGS|HIGHLAND BEACH|HIGHLAND PARK|HILLCREST HEIGHTS|'
              'HILLIARD|HILLSBORO BEACH|HOBE SOUND|HOLDEN HEIGHTS|HOLLY HILL|HOLLYWOOD|HOLMES BEACH|HOMESTEAD|HOMOSASSA|HOMOSASSA SPRINGS|'
              'HORSESHOE BEACH|HOWEY IN THE HILLS|HUNTERS CREEK|HYPOLUXO|IMMOKALEE|INDIALANTIC|INDIAN CREEK|INDIAN HARBOUR BEACH|'
              'INDIAN RIVER SHORES|INDIAN ROCKS BEACH|INDIAN SHORES|INDIANTOWN|INGLIS|INTERCESSION CITY|INTERLACHEN|INVERNESS|ISLAMORADA|'
              'IVES ESTATES|JACKSONVILLE|JACKSONVILLE BEACH|JACOB CITY|JENSEN BEACH|JUNO BEACH|JUPITER|JUPITER INLET COLONY|JUPITER ISLAND|'
              'KATHLEEN|KENDALL|KENNETH CITY|KEY BISCAYNE|KEY COLONY BEACH|KEY LARGO|KEY WEST|KEYSTONE HEIGHTS|KISSIMMEE|LA CROSSE|LABELLE|'
              'LACOOCHEE|LADY LAKE|LAKE ALFRED|LAKE BUENA VISTA|LAKE BUTLER|LAKE CITY|LAKE CLARKE SHORES|LAKE HAMILTON|LAKE HELEN|'
              'LAKE MAGDALENE|LAKE MARY|LAKE PANASOFFKEE|LAKE PARK|LAKE PLACID|LAKE WALES|LAKE WORTH|LAKE WORTH BEACH|LAKELAND|LAKEWOOD RANCH|'
              'LANARK VILLAGE|LAND O LAKES|LANTANA|LARGO|LAUDERDALE BY THE SEA|LAUDERDALE LAKES|LAUDERHILL|LAUREL HILL|LAWTEY|LAZY LAKE|'
              'LECANTO|LEESBURG|LEHIGH ACRES|LELY|LIGHTHOUSE POINT|LITHIA|LIVE OAK|LONGBOAT KEY|LONGWOOD|LORIDA|LOUGHMAN|LOXAHATCHEE|'
              'LOXAHATCHEE GROVES|LUTZ|LYNN HAVEN|MACCLENNY|MADEIRA BEACH|MAITLAND|MALABAR|MANALAPAN|MANGONIA PARK|MARCO ISLAND|MARGATE|'
              'MARIANNA|MARINELAND|MARY ESTHER|MASCOTTE|MCINTOSH|MEDLEY|MELBOURNE|MELBOURNE BEACH|MELBOURNE VILLAGE|MEXICO BEACH|MIAMI|'
              'MIAMI BEACH|MIAMI GARDENS|MIAMI LAKES|MIAMI SHORES|MIAMI SPRINGS|MICANOPY|MIDDLEBURG|MILTON|MIMS|MINNEOLA|MIRAMAR|MIRAMAR BEACH|'
              'MOLINO|MONTICELLO|MONTVERDE|MOORE HAVEN|MOUNT DORA|MOUNT PLYMOUTH|MURDOCK|NALCREST|NAPLES|NARCOOSSEE|NAVARRE|NEPTUNE BEACH|'
              'NEW PORT RICHEY|NEW SMYRNA BEACH|NEWBERRY|NICEVILLE|NOBLETON|NOCATEE|NOKOMIS|NORTH BAY VILLAGE|NORTH FORT MYERS|'
              'NORTH LAUDERDALE|NORTH MIAMI|NORTH MIAMI BEACH|NORTH PALM BEACH|NORTH PORT|NORTH REDINGTON BEACH|OAK HILL|OAKLAND|OAKLAND PARK|'
              'OAKLEAF PLANTATION|OCALA|OCEAN BREEZE|OCEAN RIDGE|OCHOPEE|OCKLAWAHA|OCOEE|ODESSA|OKAHUMPKA|OKEECHOBEE|OLDSMAR|OLUSTEE|ONECO|'
              'OPA LOCKA|ORANGE CITY|ORANGE PARK|ORANGE SPRINGS|ORLANDO|ORMOND BEACH|ORMOND BY THE SEA|OSTEEN|OTTER CREEK|OVIEDO|PAHOKEE|'
              'PAISLEY|PALATKA|PALM BAY|PALM BEACH|PALM BEACH GARDENS|PALM BEACH SHORES|PALM CITY|PALM COAST|PALM HARBOR|PALM RIVER|'
              'PALM SHORES|PALM SPRINGS|PALMETTO|PALMETTO BAY|PANACEA|PANAMA CITY|PANAMA CITY BEACH|PARKLAND|PARRISH|PATRICK AFB|PAXTON|'
              'PEMBROKE PARK|PEMBROKE PINES|PENNEY FARMS|PENSACOLA|PERRY|PINE HILLS|PINE ISLAND|PINECREST|PINELAND|PINELLAS PARK|PINETTA|'
              'PLACIDA|PLANT CITY|PLANTATION|PLANTATION KEY|POINCIANA|POLK CITY|POMONA PARK|POMPANO BEACH|PONCE DE LEON|PONCE INLET|'
              'PONTE VEDRA|PONTE VEDRA BEACH|PORT CHARLOTTE|PORT ORANGE|PORT RICHEY|PORT SAINT JOE|PORT SAINT LUCIE|PORT SALERNO|POTTSBURG|'
              'PUNTA GORDA|PUTNAM HALL|QUINCY|RAIFORD|REDDICK|REDINGTON BEACH|REDINGTON SHORES|RIDGE MANOR|RIVERVIEW|RIVIERA BEACH|ROCKLEDGE|'
              'ROSEMARY BEACH|ROTONDA WEST|ROYAL PALM|ROYAL PALM BEACH|RUSKIN|SAFETY HARBOR|SAINT AUGUSTINE|SAINT AUGUSTINE BEACH|SAINT CLOUD|'
              'SAINT JAMES CITY|SAINT JOHNS|SAINT LEO|SAINT LUCIE VILLAGE|SAINT MARKS|SAINT PETE|SAINT PETE BEACH|SAINT PETERSBURG|SAN ANTONIO|'
              'SAN MATEO|SANFORD|SANIBEL|SANTA ROSA BEACH|SARASOTA|SARASOTA SPRINGS|SATELLITE BEACH|SATSUMA|SEA RANCH LAKES|SEBASTIAN|SEBRING|'
              'SEFFNER|SEMINOLE|SEWALLS POINT|SHADY HILLS|SHALIMAR|SILVER SPRINGS|SILVER SPRINGS SHORES|SNEADS|SOPCHOPPY|SORRENTO|SOUTH BAY|'
              'SOUTH DAYTONA|SOUTH MIAMI|SOUTH PALM BEACH|SOUTH PASADENA|SOUTHWEST RANCHES|SPARR|SPRING HILL|STARKE|STUART|SUGARLOAF KEY|'
              'SUMMERFIELD|SUMMERLAND KEY|SUMTERVILLE|SUN CITY|SUN CITY CENTER|SUNNY ISLES|SUNNY ISLES BEACH|SUNRISE|SUNSET BEACH|SWEETWATER|'
              'SWITZERLAND|TALLAHASSEE|TAMARAC|TAMIAMI|TAMPA|TARPON SPRINGS|TAVARES|TAVERNIER|TELOGIA|TEMPLE TERRACE|TEQUESTA|TERRA CEIA|'
              'THE VILLAGES|THONOTOSASSA|TIERRA VERDE|TITUSVILLE|TOWN N COUNTRY|TREASURE ISLAND|TRENTON|TRILBY|UMATILLA|UNIVERSITY PARK|'
              'VALPARAISO|VALRICO|VAMO|VENICE|VERO BEACH|VIRGINIA GARDENS|WABASSO|WAKULLA SPRINGS|WALNUT HILL|WARRINGTON|WATERSOUND|WAUCHULA|'
              'WAUSAU|WEEKI WACHEE|WEIRSDALE|WEKIWA SPRINGS|WELAKA|WELLINGTON|WESLEY CHAPEL|WEST MELBOURNE|WEST MIAMI|WEST PALM BEACH|'
              'WEST PARK|WESTCHASE|WESTCHESTER|WESTLAKE|WESTON|WESTVILLE|WESTWOOD LAKES|WEWAHITCHKA|WHITE SPRINGS|WILDWOOD|WILLISTON|'
              'WILTON MANORS|WIMAUMA|WINDERMERE|WINTER BEACH|WINTER GARDEN|WINTER HAVEN|WINTER PARK|WINTER SPRINGS|WORTHINGTON SPRINGS|YALAHA|'
              'YANKEETOWN|YBOR CITY|YULEE|ZELLWOOD|ZEPHYRHILLS|ZOLFO SPRINGS|';
  c_fl_num   constant text := '|BALM|BRENT|BRISTOL|CELEBRATION|CENTURY|COLEMAN|CONWAY|CORTEZ|DOVER|DUNDEE|EASTPOINT|EDGEWOOD|ESTO|FOREST CITY|GENEVA|'
              'GOLDEN GATE|GOLF|GRANT|GREENWOOD|HAMPTON|HAVANA|HAWTHORNE|HOLIDAY|HOLT|HUDSON|JASPER|JAY|JENNINGS|KEYSTONE|LAKESIDE|LAYTON|LEE|'
              'MADISON|MALONE|MANGO|MARATHON|MAYO|MIDWAY|MULBERRY|NOMA|OLD TOWN|ONA|ORCHID|OSPREY|OXFORD|PACE|PARKER|PIERSON|PLYMOUTH|'
              'PRINCETON|REUNION|RIO|SEVILLE|SPRINGFIELD|SURFSIDE|SYDNEY|TAFT|TANGERINE|TRINITY|VENUS|VERNON|WALDO|WEBSTER|WHITE CITY|';
  c_otras    constant text := '|AL AUBURN|AL BIRMINGHAM|AL DAPHNE|AL DOTHAN|AL FOLEY|AL GULF SHORES|AL HUNTSVILLE|AL MOBILE|AL MONTGOMERY|AL ORANGE BEACH|'
              'AL TUSCALOOSA|AR BENTONVILLE|AR LITTLE ROCK|AZ PHOENIX|AZ TEMPE|CA LOS ANGELES|CA MOUNTAIN VIEW|CA SACRAMENTO|CA SAN DIEGO|'
              'CA SAN FRANCISCO|CA SAN JOSE|CO DENVER|DC WASHINGTON|GA ALBANY|GA ALPHARETTA|GA ATHENS|GA ATLANTA|GA AUGUSTA|GA BRUNSWICK|'
              'GA COLUMBUS|GA DECATUR|GA DULUTH|GA KENNESAW|GA KINGSLAND|GA LAWRENCEVILLE|GA MACON|GA MARIETTA|GA NORCROSS|GA ROSWELL|'
              'GA SAINT MARYS|GA SANDY SPRINGS|GA SAVANNAH|GA SMYRNA|GA THOMASVILLE|GA TIFTON|GA VALDOSTA|GA WAYCROSS|IL CHICAGO|'
              'IL LAKE FOREST|IN INDIANAPOLIS|KY LOUISVILLE|LA BATON ROUGE|LA LAFAYETTE|LA NEW ORLEANS|LA SHREVEPORT|MA BOSTON|MD BALTIMORE|'
              'MI DETROIT|MN MINNEAPOLIS|MO KANSAS CITY|MO SAINT LOUIS|MS BILOXI|MS GULFPORT|MS JACKSON|NC ASHEVILLE|NC CARY|NC CHARLOTTE|'
              'NC DURHAM|NC FAYETTEVILLE|NC GREENSBORO|NC MOORESVILLE|NC RALEIGH|NC WILKESBORO|NC WILMINGTON|NC WINSTON SALEM|NJ NEWARK|'
              'NV LAS VEGAS|NY BROOKLYN|NY NEW YORK|OH CINCINNATI|OH CLEVELAND|OH COLUMBUS|OR PORTLAND|PA PHILADELPHIA|PA PITTSBURGH|'
              'SC CHARLESTON|SC COLUMBIA|SC FORT MILL|SC GREENVILLE|SC HILTON HEAD|SC MYRTLE BEACH|SC NORTH CHARLESTON|SC ROCK HILL|'
              'SC SPARTANBURG|TN CHATTANOOGA|TN FRANKLIN|TN GOODLETTSVILLE|TN KNOXVILLE|TN MEMPHIS|TN NASHVILLE|TX AUSTIN|TX DALLAS|TX EL PASO|'
              'TX FORT WORTH|TX HOUSTON|TX IRVING|TX PLANO|TX SAN ANTONIO|UT SALT LAKE CITY|VA NORFOLK|VA RESTON|VA RICHMOND|VA VIRGINIA BEACH|'
              'WA BELLEVUE|WA ISSAQUAH|WA SEATTLE|WA TACOMA|WI MILWAUKEE|WI PLEASANT PRAIRIE|';
  -- (cómo abrevia el banco las palabras de una ciudad)
  c_abrev    constant text := '|ST=SAINT|FT=FORT|PT=PORT|N=NORTH|S=SOUTH|E=EAST|W=WEST|MT=MOUNT|BCH=BEACH|SPGS=SPRINGS|HTS=HEIGHTS|GDNS=GARDENS|PK=PARK|';
  c_letras   constant text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  c_dig      constant text := '0123456789';
  v0     text;             -- (el texto del banco, sin quitarle ni ponerle letras: donde se cuenta el corte)
  x      text;
  y      text;
  z      text;
  m      text[];
  w      text[] := '{}';   -- (sus palabras)
  f      int[] := '{}';    -- (dónde acaba cada una en v0)
  r      text[] := '{}';   -- (las del nombre)
  v_it   text[] := '{}';   -- (lo de detrás del nombre que se reconoció, por su orden)
  n      int;
  p      int := 0;
  s      int := 1;         -- (dónde empieza el nombre)
  e      int;              -- (dónde acaba)
  q      int;
  k      int;
  c      int := 0;         -- (la primera palabra de la ciudad; 0: no hay ciudad)
  v_mas  boolean := false; -- (no se sabe cómo acaba)
  v_pre  boolean := false;
  v_menos int := 0;        -- (los signos que el banco escribió delante y aquí ya no están)
  v_otro boolean := false; -- (delante va la forma de pago de otro banco, que no corta el nombre ahí)
  v_num  boolean := false; -- (detrás del nombre va un número)
  v_ciu  text;
  v_est  text;
begin
  if coalesce(p_proveedor, false) then
    -- EL PROVEEDOR, como se anotó: sin acentos ni signos, y «LOWE S» es LOWES
    x := btrim(regexp_replace(upper(translate(coalesce(p_texto, ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z0-9]+', ' ', 'g'));
    if position(' S ' in x || ' ') > 0 then
      x := regexp_replace(x, '\m([A-Z]{3,}) S\M', '\1S', 'g');
    end if;
    foreach y in array string_to_array(x, ' ') loop
      if y <> '' and y <> all (c_relleno) then
        r := r || y;
      end if;
    end loop;
    y := array_to_string(r, '');
    p := position('|' || y || '=' in c_cadena);
    return case when p > 0 and y <> '' then array['=' || split_part(substr(c_cadena, p + length(y) + 2), '|', 1)] else r end;
  end if;

  -- EL BANCO. 1. Sus palabras, y dónde acaba cada una (los signos que se usan aquí por dentro no pueden venir del texto)
  v0 := upper(translate(btrim(translate(coalesce(p_texto, ''), '?+|=~#*', '       ')), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN'));
  v0 := translate(replace(v0 || ' ', ' & ', ' + '), '&', ' ');
  foreach x in array string_to_array(v0, ' ') loop
    p := p + length(x) + 1;
    continue when x = '';
    n := cardinality(w);
    if x = 'S' and n > 0 and length(w[n]) >= 3 and translate(w[n], c_letras, '') = '' then
      w[n] := w[n] || 'S';   -- (el apóstrofo que se volvió un espacio: «LOWE S»)
      f[n] := p - 1;
    else
      w := w || case when x = '+' then 'AND' else x end;
      f := f || (p - 1);
    end if;
  end loop;
  n := cardinality(w);
  if n = 0 then
    return '{}';
  end if;

  -- 2. LO DE DELANTE: solo lo que se conoce. Un número de cuatro cifras o más, o una fecha, solo junto a una palabra de esas
  while s < n loop
    x := w[s];
    if x = any (c_delante) then
      v_menos := v_menos + case when x = any (c_proc) then 1 else 0 end;
      v_otro := v_otro or not (x = any (c_proc) or x = any (c_cartera));
      v_pre := true;
      s := s + 1;
    elsif x = 'THE' then
      s := s + 1;
    elsif (x = 'CARD' and ((s > 1 and w[s - 1] in ('DEBIT', 'VISA')) or w[s + 1] = 'PURCHASE')) or (x = 'ON' and s > 1 and w[s - 1] = 'AUTHORIZED')
          or (x = 'PAYMENT' and s > 1 and w[s - 1] = 'RECURRING') or (x = 'WITH' and w[s + 1] = 'PIN') then
      s := s + 1;
    elsif x = 'PC' and length(w[s + 1]) >= 3 and translate(w[s + 1], c_dig, '') = '' and s + 1 < n then
      v_menos := v_menos + 2;
      v_pre := true;
      s := s + 2;
    elsif translate(x, c_dig, '') = '' and (v_pre or w[s + 1] = any (c_delante)) and length(x) >= 4 then
      s := s + 1;
    elsif translate(x, c_dig, '') = '' and v_pre and length(x) <= 2 and length(w[s + 1]) <= 2 and translate(w[s + 1], c_dig, '') = '' and s + 1 < n then
      s := s + 2;            -- (una fecha: «12 07», y su año)
      if s < n and w[s] between '23' and '39' and length(w[s]) = 2 and translate(w[s], c_dig, '') = '' then
        s := s + 1;
      end if;
    elsif left(x, 1) = 'X' and ltrim(x, 'X') <> '' and translate(ltrim(x, 'X'), c_dig, '') = '' then
      s := s + 1;            -- (la tarjeta tapada: «XXXXX1234»)
    else
      exit;
    end if;
  end loop;

  -- 3. AMAZON se lee entero: su nombre y, detrás, solo lo que escribe de una compra suya
  if w[s] in ('AMAZON', 'AMZN') then
    for i in s + 1 .. n loop
      x := w[i];
      if not (x = any (c_amazon) or translate(x, c_dig, '') = '' or (length(x) >= 7 and translate(x, c_dig, '') <> x)) then
        v_mas := true;
      end if;
    end loop;
    return case when v_mas then array['=AMAZON', '+'] else array['=AMAZON'] end;
  end if;

  -- 4. LO DE DETRÁS, desde el final. EL ESTADO: detrás de él solo números, referencias y los cuatro últimos de la tarjeta
  e := n;
  q := n;
  while q > s loop
    x := w[q];
    exit when position('|' || x || '|' in c_estados) > 0;
    if translate(x, c_dig, '') = '' or (x in ('US', 'USA') and q = n) or (x = 'CARD' and q < n and translate(w[q + 1], c_dig, '') = '')
       or ltrim(x, 'X') = '' or (left(x, 1) = 'X' and translate(ltrim(x, 'X'), c_dig, '') = '')
       or (length(x) >= 5 and translate(left(x, 1), c_letras, '') = '' and translate(substr(x, 4), c_dig, '') = '' and translate(x, c_dig, '') <> x) then
      q := q - 1;
    else
      q := 0;
    end if;
  end loop;
  if q > s then
    v_est := w[q];
    -- SU CIUDAD: la más larga que se conozca justo delante (hasta cuatro palabras; a la primera le puede venir un número pegado:
    -- «000042OCALA»), sin llevarse nunca el nombre entero
    for j in reverse least(4, q - s - 1) .. 0 loop
      exit when j = 0;
      z := '';
      y := '';
      for i in q - j .. q - 1 loop
        x := w[i];
        if i = q - j then
          x := ltrim(x, c_dig);
          exit when x = '';
        end if;
        y := y || case when y = '' then '' else ' ' end || x;
        p := position('|' || x || '=' in c_abrev);
        z := z || case when z = '' then '' else ' ' end
               || case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
      end loop;
      continue when z = '' or translate(z, c_dig, '') <> z;
      v_num := translate(left(w[q - j], 1), c_dig, '') = '' or translate(w[q - j - 1], c_dig, '') = '';
      if (v_est = 'FL' and (position('|' || z || '|' in c_fl) > 0 or (v_num and position('|' || z || '|' in c_fl_num) > 0)
                            -- (y la que el banco cortó a trece letras: «FORT LAUDERDA»)
                            or (length(y) = 13 and position('|' || z in c_fl) > 0)))
         or (v_est <> 'FL' and (position('|' || v_est || ' ' || z || '|' in c_otras) > 0
                                or (length(y) = 13 and position('|' || v_est || ' ' || z in c_otras) > 0))) then
        c := q - j;
        v_ciu := z;
        exit;
      end if;
    end loop;
    if c > 0 then
      e := c - 1;
      if translate(left(w[c], 1), c_dig, '') = '' then
        v_it := array['~' || left(w[c], length(w[c]) - length(ltrim(w[c], c_dig)))];
        w[c] := ltrim(w[c], c_dig);
        v_num := true;
      else
        v_num := false;
      end if;
      v_it := v_it || ('~' || array_to_string(w[c:q - 1], ''));
    elsif v_est = 'FL' or translate(w[q - 1], c_dig, '') = '' then
      e := q - 1;            -- (sin ciudad: detrás de un número —el teléfono—, o el de aquí)
      v_num := false;
    else
      v_est := null;
    end if;
  end if;
  if v_est is null then
    e := n;                  -- (sin un estado que se reconozca, lo de detrás es del nombre: de ahí solo se quitan los números)
    v_it := '{}';
    v_num := false;
  else
    v_it := v_it || ('~' || v_est);
  end if;
  -- LOS NÚMEROS entre el nombre y la ciudad: el de la tienda, el teléfono, la referencia, la fecha («Q35», solo detrás de otro)
  while e > s loop
    x := w[e];
    exit when not (translate(x, c_dig, '') = ''
                   or (length(x) >= 3 and translate(left(x, 1), c_letras, '') = '' and translate(substr(x, 2), c_dig, '') = ''
                       and e - 1 > s and translate(w[e - 1], c_dig, '') = '')
                   or (length(x) - length(ltrim(x, c_letras)) between 1 and 3 and length(x) >= 8 and translate(ltrim(x, c_letras), c_dig, '') = ''));
    v_it := ('~' || x) || v_it;
    v_num := true;
    e := e - 1;
  end loop;

  -- (y el que va pegado a la última palabra del nombre: «ZZMART0042»; de una o dos cifras puede ser el nombre: «SUPER8»)
  x := rtrim(w[e], c_dig);
  if length(w[e]) - length(x) >= 3 and length(x) >= 3 and translate(x, c_letras, '') = '' then
    v_it := ('~' || substr(w[e], length(x) + 1)) || v_it;
    w[e] := x;
    v_num := true;
  end if;

  -- 5. EL NOMBRE: lo que queda, entero
  for i in s .. e loop
    if w[i] <> all (c_relleno) then
      r := r || w[i];
    end if;
  end loop;
  if cardinality(r) = 0 then
    return '{}';
  end if;
  -- ¿UNA CADENA? Entera, con «STORE» o su número pegado de una letra detrás («F12345»), o «de» la ciudad que sigue («LOWE S OF OCALA FL»)
  y := array_to_string(r, '');
  if position('|' || y || '=' in c_cadena) = 0 and cardinality(r) > 1 then
    if r[cardinality(r)] = 'STORE'
       or (length(r[cardinality(r)]) >= 4 and translate(left(r[cardinality(r)], 1), c_letras, '') = '' and translate(substr(r[cardinality(r)], 2), c_dig, '') = '') then
      z := array_to_string(r[1:cardinality(r) - 1], '');
      if position('|' || z || '=' in c_cadena) > 0 then
        y := z;
      end if;
    end if;
  end if;
  k := position('|' || y || '=' in c_cadena);
  if k > 0 and not (w[e] = any (c_union) and not (w[e] = 'OF' and c > 0)) then
    return array['=' || split_part(substr(c_cadena, k + length(y) + 2), '|', 1)] || v_it;
  end if;
  -- EL CORTE DEL BANCO: escribe el nombre en veinte letras justas y le pega la ciudad («… THE HOME DEPO» + «OCALA FL»). Donde cayó (la
  -- letra veinte, o la de antes) lo de la izquierda tiene que ser, exacto, el nombre de una cadena al que le faltan como mucho dos
  -- letras (o la cadena y «OF» con el comienzo de esa ciudad: «LOWE S OF PALM» + «PALM COAST FL»), y lo de la derecha, una ciudad
  -- conocida con su estado. (24-dic, tercera revisión) Y SIN PROCESADOR DELANTE (v_menos cuenta sus signos): con «APLPAY SQ *» quedan
  -- ocho letras, y «CITY ELEC…» o «HARBOR FR…» puede ser otro negocio: una cadena no cobra con el procesador de otro. Con procesador,
  -- o con más letras de menos, se pregunta
  if q > s and v_menos = 0 then
    for j in reverse 20 .. 19 loop
      continue when j >= length(v0) or j <= f[s] - length(w[s]) or j >= f[q];
      -- (con una palabra partida, el corte es ahí; entre dos palabras, solo si es «OF» y el comienzo de la ciudad)
      z := '';
      y := '';
      for i in s .. q - 1 loop
        x := w[i];
        k := f[i] - length(x);                     -- (dónde empieza, menos uno)
        if f[i] <= j then
          z := z || case when x = any (c_relleno) and x <> 'OF' then '' when x = 'OF' then '>' else x end;
        elsif k >= j then
          p := position('|' || x || '=' in c_abrev);
          y := y || case when y = '' then '' else ' ' end || case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
        else
          z := z || left(x, j - k);
          x := substr(x, j - k + 1);
          p := position('|' || x || '=' in c_abrev);
          y := y || case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
        end if;
      end loop;
      continue when y = '' or translate(y, c_dig, '') <> y
                    or not case when v_est = 'FL' or w[q] = 'FL' then position('|' || y || '|' in c_fl) > 0 or position('|' || y || '|' in c_fl_num) > 0
                                else position('|' || w[q] || ' ' || y || '|' in c_otras) > 0 end;
      if position('>' in z) > 0 then
        x := split_part(z, '>', 2);
        p := position('|' || x || '=' in c_abrev);
        x := case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
        k := position('|' || split_part(z, '>', 1) || '=' in c_cadena);
        if k > 0 and split_part(z, '>', 3) = '' and left(replace(y, ' ', ''), length(x)) = x then
          return array['=' || split_part(substr(c_cadena, k + length(split_part(z, '>', 1)) + 2), '|', 1), '~' || y, '~' || w[q]];
        end if;
      elsif length(z) >= 8 and position('|' || z in c_cadena) > 0 and substr(v0, j, 1) <> ' ' and substr(v0, j + 1, 1) <> ' ' then
        -- (de los nombres de cadena que empiezan así, el más corto: el que menos letras pierde)
        select split_part(t.n, '=', 2) into x
          from unnest(string_to_array(c_cadena, '|')) as t(n)
         where left(split_part(t.n, '=', 1), length(z)) = z and length(split_part(t.n, '=', 1)) - length(z) <= 2
         order by length(split_part(t.n, '=', 1)) limit 1;
        if x is not null then
          return array['=' || x, '~' || y, '~' || w[q]];
        end if;
      end if;
    end loop;
  end if;
  -- ¿SE SABE CÓMO ACABA? No, si acaba en una unión («RUIZ AND», «RUIZ Y CO»: falta algo); si acaba justo donde el banco corta y detrás
  -- no va un número; o si el texto entero se acaba con el nombre y ya es así de largo (lo pudo cortar)
  k := e;
  while k > s and w[k] = any (c_relleno) and w[k] <> all (c_union) loop
    k := k - 1;
  end loop;
  if w[k] = any (c_union)
     or (not v_num and ((not v_otro and f[e] between 19 - least(v_menos, 3) and 20) or (e = n and f[e] >= 19 - least(v_menos, 3)))) then
    return r || v_it || '+'::text;
  end if;
  return r || v_it;
end $$;
revoke execute on function public.fn_bandeja_nombra_palabras(text, boolean) from public, anon, service_role;
grant  execute on function public.fn_bandeja_nombra_palabras(text, boolean) to authenticated;
comment on function public.fn_bandeja_nombra_palabras(text, boolean) is 'c17: (C-F43, 24-dic) las palabras del nombre de un comercio, en su orden y sin las de relleno: del proveedor anotado en un gasto (verdadero), tal como se anotó, o del que escribe el banco (su desc_norm). Al texto del banco se le quita solo lo que se reconoce (la forma de pago, delante; números, referencias, una ciudad conocida y su estado, detrás) y lo demás es del nombre. Una cadena conocida, por su marca («=»). En el del banco: «~» delante de cada cosa reconocida detrás del nombre, y «+» al final si no se sabe cómo acaba. Solo mira el texto.';

-- (el tercer dato va siempre dicho, sin valor de fábrica: la de dos datos fue de un borrador de este mismo arreglo que no llegó a producción)
create or replace function public.fn_bandeja_nombra_cuadra(p_proveedor text[], p_banco text[], p_parecido boolean) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  -- LAS PALABRAS QUE LLEVAN MUCHOS COMERCIOS: lo que venden, lo que son, dónde están. No son el nombre de ninguno
  c_comun constant text[] := array[
    -- (qué clase de comercio es)
    'SUPPLY', 'SUPPLIES', 'STORE', 'STORES', 'SHOP', 'SHOPS', 'MARKET', 'MART', 'DEPOT', 'HOME', 'CENTER', 'CENTRE', 'WAREHOUSE', 'OUTLET',
    'WHOLESALE', 'DISCOUNT', 'DOLLAR', 'CLUB', 'PLAZA', 'MALL', 'EXPRESS', 'STATION', 'SUPER', 'SUPERMARKET', 'GROCERY', 'GROCERIES',
    'PHARMACY', 'OFFICE', 'ONLINE', 'SERVICE', 'SERVICES', 'GROUP', 'SALES', 'TRADING', 'DISTRIBUTORS', 'DISTRIBUTION', 'ENTERPRISES',
    'SOLUTIONS', 'PRODUCTS', 'INDUSTRIAL', 'INDUSTRIES', 'CONSTRUCTION', 'CONTRACTOR', 'CONTRACTORS', 'BUILDER', 'BUILDERS', 'BUILDING',
    'IMPROVEMENT', 'EQUIPMENT', 'RENTAL', 'RENTALS', 'RENT', 'LEASING', 'REPAIR', 'INSTALLATION', 'DELIVERY', 'SHIPPING', 'STORAGE',
    'TIENDA', 'TIENDAS', 'MERCADO', 'SUPERMERCADO', 'FERRETERIA', 'ALMACEN', 'BODEGA', 'DEPOSITO', 'CASA', 'CENTRO', 'FARMACIA', 'OFICINA',
    'TALLER', 'DISTRIBUIDORA', 'COMERCIAL', 'SERVICIO', 'SERVICIOS', 'CONSTRUCCION', 'ALQUILER', 'RENTA', 'EQUIPO', 'EQUIPOS', 'ENVIO',
    'FLETE',
    -- (lo que venden: la obra)
    'MATERIAL', 'MATERIALS', 'MATERIALES', 'HARDWARE', 'LUMBER', 'WOOD', 'PLUMBING', 'ELECTRIC', 'ELECTRICAL', 'ELECTRICA', 'ELECTRICO',
    'ELECTRICOS', 'ELECTRICIDAD', 'ELECTRONICS', 'LIGHTING', 'LIGHTS', 'LAMPS', 'PAINT', 'PAINTS', 'PAINTING', 'TOOL', 'TOOLS', 'PARTS',
    'TILE', 'TILES', 'FLOOR', 'FLOORS', 'FLOORING', 'CARPET', 'STONE', 'MARBLE', 'GRANITE', 'CABINET', 'CABINETS', 'KITCHEN', 'KITCHENS',
    'BATH', 'DOOR', 'DOORS', 'WINDOW', 'WINDOWS', 'GLASS', 'ROOF', 'ROOFING', 'CONCRETE', 'CEMENT', 'BLOCK', 'SAND', 'STEEL', 'METAL',
    'METALS', 'IRON', 'FENCE', 'POOL', 'POOLS', 'LAWN', 'GARDEN', 'NURSERY', 'LANDSCAPE', 'LANDSCAPING', 'APPLIANCE', 'APPLIANCES',
    'FURNITURE', 'DRYWALL', 'INSULATION', 'CABLE', 'CABLES', 'FASTENERS', 'SCREWS', 'AIR', 'COOLING', 'HEATING', 'WASTE', 'DUMPSTER',
    'CLEANING', 'PERMIT', 'PERMITS',
    'PINTURA', 'PINTURAS', 'MADERA', 'MADERAS', 'PLOMERIA', 'HERRAMIENTA', 'HERRAMIENTAS', 'AZULEJO', 'AZULEJOS', 'LOSA', 'LOSAS', 'PISO',
    'PISOS', 'CEMENTO', 'CONCRETO', 'ARENA', 'BLOQUES', 'PUERTAS', 'VENTANAS', 'COCINA', 'COCINAS', 'BANO', 'BANOS', 'LUCES', 'LAMPARAS',
    'TORNILLOS', 'SUMINISTROS', 'LIMPIEZA', 'BASURA', 'PERMISO', 'PERMISOS', 'PIEZAS', 'REPUESTOS',
    -- (el carro, la comida y lo demás de cada día)
    'AUTO', 'CAR', 'TRUCK', 'TRUCKS', 'TIRE', 'TIRES', 'WASH', 'PARKING', 'TOLL', 'TOLLS', 'TOWING', 'GAS', 'GASOLINE', 'FUEL', 'FUELS',
    'DIESEL', 'OIL', 'PETROLEUM', 'FOOD', 'FOODS', 'RESTAURANT', 'CAFE', 'COFFEE', 'BAKERY', 'DELI', 'BAR', 'PIZZA', 'GRILL', 'BURGER',
    'BURGERS', 'TACO', 'TACOS', 'CHICKEN', 'LUNCH', 'DINNER', 'BREAKFAST', 'LIQUOR', 'WATER', 'ICE', 'HOTEL', 'MOTEL', 'INN', 'LAUNDRY',
    'INSURANCE', 'PHONE', 'WIRELESS', 'INTERNET', 'PRINTING',
    'GASOLINA', 'GASOLINERA', 'COMBUSTIBLE', 'ACEITE', 'LLANTAS', 'GOMAS', 'LAVADO', 'PEAJE', 'PEAJES', 'PARQUEO', 'ESTACIONAMIENTO',
    'CAMION', 'COMIDA', 'COMIDAS', 'ALMUERZO', 'DESAYUNO', 'CENA', 'RESTAURANTE', 'CAFETERIA', 'PANADERIA', 'CARNICERIA', 'AGUA', 'HIELO',
    'SEGURO', 'TELEFONO',
    -- (lo que pone el banco, lo que se escribe por decir algo, y dónde queda)
    'PAYMENT', 'PURCHASE', 'CARD', 'DEBIT', 'CREDIT', 'COMPRA', 'COMPRAS', 'GASTO', 'GASTOS', 'PAGO', 'PAGOS', 'TARJETA', 'MAS', 'USA',
    'AMERICA', 'AMERICAN', 'NATIONAL', 'INTERNATIONAL', 'GLOBAL', 'GENERAL', 'FLORIDA', 'CITY', 'COUNTY',
    -- (lo que se anota por no decir el nombre: antes eran de relleno; ahora no son el nombre de nadie)
    'SIN', 'DECIR', 'NOMBRE', 'PROVEEDOR', 'VARIOS', 'OTRO', 'OTROS', 'PARA', 'CON', 'DEL', 'LOS', 'LAS', 'POR', 'UNA', 'FOTO', 'RECIBO'];
  c_letras constant text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  v_p   text[] := coalesce(p_proveedor, '{}');
  v_n   text[] := coalesce(p_banco, '{}');
  v_pro text;
  v_nom text := '';   -- (el nombre que escribe el banco, y detrás lo que se reconoció)
  v_sin text := '';   -- (lo mismo, sin los números)
  v_ok  boolean := false;
  x     text;
begin
  if cardinality(v_p) = 0 or cardinality(v_n) = 0 then
    return false;
  end if;
  if coalesce(p_parecido, false) then
    -- (SE LE PARECE, para avisar: uno de los dos nombres empieza por el otro, palabra a palabra)
    v_n := array(select t.x from unnest(v_n) with ordinality as t(x, i) where left(t.x, 1) not in ('~', '+') order by t.i);
    x := ltrim(array_to_string(v_p, ' '), '=') || ' ';
    v_nom := ltrim(array_to_string(v_n, ' '), '=') || ' ';
    if not (left(v_nom, length(x)) = x or left(x, length(v_nom)) = v_nom) then
      return false;
    end if;
    if length(v_nom) < length(x) then
      v_p := v_n;
    end if;
  else
    -- «+»: no se sabe cómo acaba el nombre que escribe el banco. No casa con nada
    if v_n[cardinality(v_n)] = '+' then
      return false;
    end if;
    -- EL MISMO NOMBRE, ENTERO (pegado: «WAL MART» es WALMART). Lo de detrás que se reconoció (~) puede ser parte del nombre anotado,
    -- por su orden y con o sin su número («Super 8», «Home Depot Tampa»)
    v_pro := replace(array_to_string(v_p, ''), '=', '');
    foreach x in array v_n loop
      if left(x, 1) = '~' then
        v_ok := v_ok or v_nom = v_pro or v_sin = v_pro;
        v_nom := v_nom || substr(x, 2);
        v_sin := v_sin || rtrim(substr(x, 2), '0123456789');
      else
        v_nom := v_nom || ltrim(x, '=');
        v_sin := v_nom;
      end if;
    end loop;
    if not (v_ok or v_nom = v_pro or v_sin = v_pro) then
      return false;
    end if;
    -- (y lo que el banco escribe como NOMBRE lleva una palabra propia: «Tile Depot Ocala» no es «TILE DEPOT … OCALA FL»)
    v_ok := false;
    foreach x in array v_n loop
      exit when left(x, 1) = '~';
      v_ok := v_ok or left(x, 1) = '=' or (length(x) >= 3 and translate(x, c_letras, '') = '' and x <> all (c_comun));
    end loop;
    if not v_ok then
      return false;
    end if;
  end if;
  -- y con una palabra PROPIA (tres letras o más, solo letras, que no lleven muchos comercios): «Gasolina», «Tile Depot» o «ZQ
  -- Electric Supply» no son el nombre de nadie. Una cadena conocida («=») lo es siempre
  foreach x in array v_p loop
    if left(x, 1) = '=' or (length(x) >= 3 and translate(x, c_letras, '') = '' and x <> all (c_comun)) then
      return true;
    end if;
  end loop;
  return false;
end $$;
revoke execute on function public.fn_bandeja_nombra_cuadra(text[], text[], boolean) from public, anon, service_role;
grant  execute on function public.fn_bandeja_nombra_cuadra(text[], text[], boolean) to authenticated;
comment on function public.fn_bandeja_nombra_cuadra(text[], text[], boolean) is 'c17: (C-F43, 24-dic) ¿dos nombres, ya en palabras (fn_bandeja_nombra_palabras), son el mismo comercio?: el del proveedor anotado y el que escribe el banco tienen que ser el mismo nombre, entero, con una palabra propia (o una cadena conocida). Con p_parecido, para avisar y nunca para registrar, basta con que uno empiece por el otro. Solo compara las palabras.';

create or replace function public.fn_bandeja_nombra(p_proveedor text, p_desc_norm text) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
begin
  return fn_bandeja_nombra_cuadra(fn_bandeja_nombra_palabras(p_proveedor, true), fn_bandeja_nombra_palabras(p_desc_norm, false), false);
end $$;
revoke execute on function public.fn_bandeja_nombra(text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_nombra(text, text) to authenticated;
comment on function public.fn_bandeja_nombra(text, text) is 'c17: (C-F43, 24-dic) ¿el banco nombra al comercio de ese gasto?: compara el proveedor anotado con el nombre del comercio que el banco escribe, y cuenta solo si son el mismo nombre, entero, y todo lo demás que dice el banco se reconoce (la forma de pago, números, una ciudad conocida y su estado). Solo compara textos.';

-- ---------------------------------------------------------------------
-- (24-dic-2026, segunda revisión de la entrega única) LO QUE FALTABA PARA «SIN
-- NINGUNA DUDA»: que el movimiento sea UNA COMPRA, y de qué día.
-- ---------------------------------------------------------------------
-- ¿QUÉ ES ESTE CARGO, SI NO ES UNA COMPRA? Nulo: el banco lo escribe como una
-- compra (o no dice otra cosa). Si no, qué es, en llano y con su artículo,
-- para decirlo en la tarjeta («el banco dice que es un cheque»): un Zelle o
-- otro envío de dinero, un cheque, una transferencia, un pago de impuestos,
-- un retiro o un adelanto de efectivo, un saldo pasado de otra tarjeta,
-- intereses, un cargo del banco, una cuota de un plan de pagos, el pago de un
-- préstamo, uno de nómina. Un gasto de Operaciones es una compra: lo que no lo
-- es nunca entra solo con él, aunque el monto, el día y la tarjeta cuadren y
-- el banco escriba el mismo nombre («ZELLE TO ZZPERAL»). Usa lo que la capa ya
-- sabe de un texto (fn_bandeja_contraparte, fn_bandeja_prestamista, el tipo
-- que manda el banco) y añade lo que ellas no miran. Un texto de más solo hace
-- que se pregunte.
create or replace function public.fn_bandeja_no_compra(p_desc_norm text, p_memo text, p_monto numeric, p_tipo text, p_cheque text) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  t     text := ' ' || btrim(regexp_replace(upper(concat_ws(' ', p_desc_norm, p_memo)), '[^[:alnum:]]+', ' ', 'g')) || ' ';
  v_tip text := upper(btrim(coalesce(p_tipo, '')));
  v_com boolean;
  c     jsonb;
begin
  -- (lo escribe con las palabras de una compra con la tarjeta: «POS WITHDRAWAL», «CHECK CARD PURCHASE»)
  v_com := t ~ ' (POS|PURCHASE|CHECKCARD|CHECK CARD|DEBIT CARD) ';
  if t ~ ' ZELLE ' then
    return 'un Zelle';
  elsif t ~ ' VENMO ' then
    return 'un pago por Venmo';
  elsif t ~ ' (CASH APP|CASHAPP) ' then
    return 'un pago por Cash App';
  elsif t ~ ' (APPLE CASH|WESTERN UNION|MONEYGRAM|REMITLY|XOOM) ' then
    return 'un envío de dinero';
  elsif v_tip = 'CHECK' or ltrim(coalesce(p_cheque, ''), '0 ') ~ '^[0-9]+$' or t ~ '(^ (CHECK|CHK|CHEQUE) ([0-9]| ?$|NO |NUMBER |PAID )| (CASHIERS|CASHIER S|CERTIFIED|OFFICIAL) CHECK )' then
    return 'un cheque';
  elsif v_tip in ('FEE', 'SRVCHG')
        or t ~ ' (LATE|ANNUAL|MEMBERSHIP|PLAN|TRANSACTION|SERVICE|MONTHLY|MAINTENANCE|OVERDRAFT|WIRE|TRANSFER|ADVANCE|ITEM|NSF|ATM|PAYMENT|INTEREST) (FEE|FEES|CHARGE|CHARGES|CHARGED) '
        or t ~ ' (NSF|OVERDRAFT|FINANCE CHARGE) ' then
    return case when t ~ ' (INTEREST|FINANCE) (CHARGE|CHARGES|CHARGED) ' then 'intereses' else 'un cargo del banco' end;
  elsif t ~ ' (WIRE (TRANSFER|OUT|TRF|TRSF|XFER|PAYMENT|TYPE|DEBIT|REF)|(DOMESTIC|INTERNATIONAL|INTL|OUTGOING|OUTBOUND|ONLINE|BOOK) WIRE|FEDWIRE|FEDNOW|RTP|REAL TIME (PAYMENT|PMT|TRANSFER)) ' then
    return 'una transferencia';
  elsif t ~ ' (IRS|USATAXPYMT|USATAX|EFTPS|TAXPYMT|TREAS|US TREASURY|(DEPT|DEPARTMENT) (OF )?REVENUE|DEPT REV|TAX (PAYMENT|PYMT|PMT|DEPOSIT|COLLECTOR)|(SALES|STATE|PAYROLL|PROPERTY|FRANCHISE|FEDERAL|INCOME|FL|FLA) TAX) ' then
    return 'un pago de impuestos';
  elsif t ~ ' (CASH ADVANCE|CASH ADV|QUASI CASH) ' then
    return 'un adelanto de efectivo';
  elsif t ~ ' (BALANCE TRANSFER|BAL TRANSFER|BAL TRF) ' then
    return 'un saldo pasado de otra tarjeta';
  elsif v_tip in ('ATM', 'CASH') or (not v_com and t ~ ' (ATM|WITHDRAWAL|WITHDRAW|WITHDRWL|WTHDRWL|WDRL|RETIRO) ') then
    return 'un retiro de efectivo';
  elsif v_tip = 'INT' then
    return 'intereses';
  elsif t ~ ' (INSTALLMENT|INSTALLMENTS|INSTALMENT|AFFIRM|KLARNA|AFTERPAY|SEZZLE|QUADPAY|SPLITIT|SUNBIT|WISETACK|PAY OVER TIME|PLAN IT|MY CHASE PLAN|PLAN PAYMENT|PLAN PMT|PAY IN 4) ' then
    return 'una cuota de un plan de pagos';
  elsif t ~ ' (LOAN|MORTGAGE|LINE OF CREDIT) (PAYMENT|PMT|PYMT) ' or fn_bandeja_prestamista(p_desc_norm) is not null then
    return 'el pago de un préstamo';
  elsif v_tip = 'XFER' then
    return 'una transferencia';
  end if;
  c := fn_bandeja_contraparte(p_desc_norm, p_memo, p_monto, p_tipo, p_cheque);
  return case when c->>'emisor' = 'interes' then 'intereses'
              when c->>'emisor' is not null or c ? 'comision' then 'un cargo del banco'
              when c->>'clase' = 'cheque' and not v_com then 'un cheque'
              when c->>'clase' = 'cajero' then 'un retiro de efectivo'
              when c->>'clase' in ('zelle_a', 'zelle_de') then 'un envío de dinero'
              when c->>'clase' = 'transferencia' then 'una transferencia o el pago de una tarjeta'
              when c->>'clase' = 'nomina' then 'un pago de nómina' end;
end $$;
revoke execute on function public.fn_bandeja_no_compra(text, text, numeric, text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_no_compra(text, text, numeric, text, text) to authenticated;
comment on function public.fn_bandeja_no_compra(text, text, numeric, text, text) is 'c17: (C-F43, 24-dic) qué es un cargo que NO es una compra, en llano (un Zelle, un cheque, una transferencia, un pago de impuestos, un retiro o un adelanto de efectivo, intereses, un cargo del banco, una cuota, el pago de un préstamo…), por lo que escribe el banco y el tipo que manda; nulo si es una compra. Lo que no es una compra nunca entra solo ni se une solo a un gasto de Operaciones. Solo lee.';

-- EL DÍA DE LA COMPRA, si el banco lo da: el que manda aparte, o el «MM/DD» que
-- escribe en su descripción o en su nota, si cae en los diez días de antes. Si
-- no lo da, nulo: no se inventa. (La misma cuenta que hace c6 para casar un
-- recibo, fn_banco_fecha_compra, que no se puede llamar desde aquí.)
create or replace function public.fn_bandeja_dia_compra(p_fecha date, p_transaccion date, p_memo text, p_descripcion text) returns date
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  r   text[];
  v_m int;
  v_d int;
  v_a int;
  v_f date;
begin
  if p_transaccion is not null or p_fecha is null then
    return p_transaccion;
  end if;
  r := regexp_match(concat_ws(' ', p_memo, p_descripcion),
                    '(?:^|[^0-9/])(0?[1-9]|1[0-2])/(0?[1-9]|[12][0-9]|3[01])(?:/(?:20)?[0-9]{2})?(?:[^0-9/]|$)');
  if r is null then
    return null;
  end if;
  v_m := r[1]::int;
  v_d := r[2]::int;
  v_a := extract(year from p_fecha)::int
         - case when (v_m, v_d) > (extract(month from p_fecha)::int, extract(day from p_fecha)::int) then 1 else 0 end;
  if v_d > extract(day from (make_date(v_a, v_m, 1) + interval '1 month' - interval '1 day')) then
    return null;
  end if;
  v_f := make_date(v_a, v_m, v_d);
  return case when v_f between p_fecha - 10 and p_fecha then v_f end;
end $$;
revoke execute on function public.fn_bandeja_dia_compra(date, date, text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_dia_compra(date, date, text, text) to authenticated;
comment on function public.fn_bandeja_dia_compra(date, date, text, text) is 'c17: (C-F43, 24-dic) el día de la compra de un movimiento, si el banco lo da: el que manda aparte, o el «MM/DD» de su nota o su descripción si cae en los diez días de antes; si no, nulo. Solo mira lo que le dan.';

-- ¿ES LA MISMA TIENDA, PARA LA PUERTA DEL BANCO? La pregunta que hace c6 cuando
-- hay un recibo con OTRO total esperando su cargo (fn_banco_comercio, que no se
-- puede llamar desde aquí): una palabra de cuatro letras o más del proveedor
-- está en lo que escribe el banco. Es mucho más ancha que fn_bandeja_nombra, y
-- NO respalda nada: solo sirve para saber de antes lo que la puerta va a decir.
create or replace function public.fn_bandeja_misma_tienda(p_proveedor text, p_desc_norm text) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  x text;
begin
  foreach x in array string_to_array(btrim(regexp_replace(upper(coalesce(p_proveedor, '')), '[^[:alnum:]#&]+', ' ', 'g')), ' ') loop
    if length(x) >= 4 and x not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')
       and position(' ' || x || ' ' in ' ' || coalesce(p_desc_norm, '') || ' ') > 0 then
      return true;
    end if;
  end loop;
  return false;
end $$;
revoke execute on function public.fn_bandeja_misma_tienda(text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_misma_tienda(text, text) to authenticated;
comment on function public.fn_bandeja_misma_tienda(text, text) is 'c17: (C-F43, 24-dic) la pregunta que hace la puerta del banco para un recibo con otro total (¿una palabra del proveedor está en lo que escribe el banco?): para saber de antes lo que va a decir. No respalda nada: eso es fn_bandeja_nombra. Solo compara textos.';

-- EL CO, COMO SE DICE: la app lo guarda «CO #3», y otros lo escriben «3» o
-- «#3». Aquí sale siempre una vez («CO #3»), no «CO CO #3». Nulo si no tiene.
create or replace function public.fn_bandeja_co(p text) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when upper(btrim(p)) ~ '^CO([^[:alpha:]]|$)' then btrim(p) else 'CO ' || nullif(btrim(p), '') end
$$;
revoke execute on function public.fn_bandeja_co(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_co(text) to authenticated;
comment on function public.fn_bandeja_co(text) is 'c17: el CO de un gasto o de un registro, como se dice en una frase: con «CO » delante solo si no lo trae ya. Nulo si no tiene.';

-- ¿LO DESHIZO EDGAR? Un cargo puede volver a esperar sin que él deshiciera
-- nada: casó con un recibo y ese recibo se anuló o cambió (el banco lo suelta
-- solo), o lo que se había registrado aquí se cambió por su recibo y luego el
-- recibo se fue. En ninguno de los dos entra nada solo otra vez, pero no se le
-- dice «lo deshiciste».
create or replace function public.fn_bandeja_lo_deshizo(p_movimiento uuid) returns boolean
language sql stable
set search_path = public, pg_temp
as $$
  select exists (select 1 from bandeja_hechos h
                  where h.movimiento_id = p_movimiento and h.deshecho_el is not null
                    and h.deshecho_motivo is distinct from 'Llegó su recibo: lo registrado se cambió por él')
         or exists (select 1 from banco_casados bc
                     where bc.movimiento_id = p_movimiento and bc.deshecho_el is not null
                       and coalesce(bc.deshecho_motivo, '') !~ '(^Su papel se (rehízo|reversó)|Llegó su ticket \()')
$$;
revoke execute on function public.fn_bandeja_lo_deshizo(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_lo_deshizo(uuid) to authenticated;
comment on function public.fn_bandeja_lo_deshizo(uuid) is 'c17: (24-dic) ¿el registro que tuvo este movimiento lo deshizo el dueño (aquí o en Banco)?: no, si el banco lo soltó solo porque su recibo se anuló o cambió, o si se cambió por su recibo. Para no decirle que deshizo algo que no deshizo. Solo lee.';

-- (23-dic-2026, cierre de C-F43) LA REGLA, CALCULADA UNA VEZ PARA TODOS LOS
-- CARGOS (o para uno). Hasta hoy fn_bandeja_sin_foto hacía todas las cuentas
-- —todos los cargos pendientes contra todos los gastos sin foto— cada vez
-- que una tarjeta la pedía: con la Bandeja llena y unos pocos gastos sin
-- foto, la primera lectura pasaba del tope y leerla entera tardaba cuatro o
-- cinco veces más. Ahora, en dos pasos:
--   · EL LOTE (fn_bandeja_sin_foto_lote), una vez: los gastos candidatos, y
--     de los cargos pendientes solo los que tienen EL MONTO de alguno (los
--     demás no pueden cuadrar con nada); lo que mira cada par (el otro
--     recibo que espera, el cargo ya registrado a mano) se lee una vez para
--     todos. Con un movimiento, además, solo los gastos de SUS días (lo
--     único que su respuesta mira). Devuelve {cargos: {id del cargo: lo
--     suyo (estrictos, unico, por)}, cerca: [los gastos sin foto que no
--     tienen cargo, con lo que hace falta para decir si se parecen a uno]}.
--   · LO DE UNOS CARGOS (fn_bandeja_sin_foto_de), con ese lote: la
--     respuesta entera de cada uno (lo que cuadra y lo que se le parece),
--     de un grupo de tarjetas a la vez. El nombre que escribe el banco se
--     saca una vez por texto distinto (las compras de una misma tienda lo
--     comparten) y solo si hace falta. No lee los gastos otra vez.
--   · fn_bandeja_sin_foto(movimiento), la de siempre (la validación, la
--     rutina y la puerta del banco la llaman igual): el lote de ESE cargo,
--     mirado en el momento, y lo suyo. fn_bandeja_leer pide el lote UNA vez
--     por llamada y, grupo a grupo, lo de sus tarjetas (a cada una le pasa
--     lo suyo en p_ctx.sf): lo que la tarjeta ENSEÑA sale de ahí; lo que se
--     REGISTRA lo vuelve a mirar la validación en el momento, y la puerta
--     del banco otra vez.
-- Las respuestas son las mismas que antes, letra por letra (medido cargo a
-- cargo en la base de volumen: pruebas/conta/README.md).
create or replace function public.fn_bandeja_sin_foto_lote(p_movimiento uuid default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_nada  constant jsonb := jsonb_build_object('cargos', '{}'::jsonb, 'cerca', '[]'::jsonb);
  v_car   jsonb;
  v_tod   jsonb;
  v_cer   jsonb;
  v_desde date;
  v_hasta date;
begin
  perform fn_bandeja_exigir_dueno();
  if to_regprocedure('public.fn_puente_recibo_en_banco(bigint)') is null
     or coalesce((select position('recibos_sin_foto' in pp.prosrc) from pg_proc pp
                   where pp.oid = to_regprocedure('public.fn_banco_clasificar(uuid,jsonb,text)')), 0) = 0 then
    return c_nada;
  end if;
  -- LOS DÍAS QUE SE MIRAN: los de ese cargo (su ventana, la de c6), o los de todos los cargos pendientes (del primero al último, con
  -- sus siete días de antes: fuera de ahí ningún gasto cuadra ni se parece a ninguno)
  if p_movimiento is not null then
    select case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end, mb.fecha + 3
      into v_desde, v_hasta
      from movimientos_banco mb
     where mb.id = p_movimiento and mb.estado = 'pendiente' and mb.monto < 0;
  else
    select min(least(mb.fecha, coalesce(mb.fecha_transaccion, mb.fecha))) - 7, max(mb.fecha) + 3
      into v_desde, v_hasta
      from movimientos_banco mb
     where mb.estado = 'pendiente' and mb.monto < 0;
  end if;
  if v_desde is null then
    return c_nada;
  end if;
  -- (lo barato primero: sin ningún gasto sin foto —o anulado— de esos días por registrar, no hay nada que mirar)
  if not exists (select 1 from recibos r
                  where r.estado in ('sin_foto', 'anulado') and r.total is not null and r.contabilizado_en is null
                    and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta) then
    return c_nada;
  end if;
  -- 1. LOS QUE CUADRAN EXACTO (estrictos), cargo por cargo
  with gastos as materialized (
         select r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
                p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, mc.categoria, mc.confirmado_el is not null as confirmada,
                nullif(btrim(regexp_replace(coalesce(r.notas, ''), '\s+', ' ', 'g')), '') as nota, nullif(btrim(r.proveedor), '') as proveedor,
                lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
                nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') as u4
           from recibos r
           join puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
           join proyectos p on p.id = btrim(r.proyecto_id)
           join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
           join cuentas kc on kc.codigo = mc.cuenta
          where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
            and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta
            -- («sin_asignar» es como el conector deja una compra sin obra: para c3 es sin obra, y aquí también, aunque hubiera una
            -- obra con ese nombre)
            and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
            and kc.activa and kc.imputable
            and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))
            and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
            and not exists (select 1 from asientos a
                             where a.origen_tabla = 'recibos' and a.origen_id = r.id::text and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
            and not exists (select 1 from asientos a
                             where a.procedencia ? 'recibos_sin_foto'
                               and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', r.id))
                               and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
            -- (23-dic, C-F44) ni el que ya está UNIDO a un cargo registrado (la tabla del enlace, con su asiento vivo)
            and not exists (select 1 from puente_en_banco u
                              join asientos a on a.id = u.asiento_id
                             where u.recibo_id = r.id and u.suelto_el is null and u.origen <> 'no'
                               and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))),
       cargos as materialized (
         -- (TODOS los cargos pendientes DE ESOS MONTOS: «el único cargo que cuadra con ese gasto» se cuenta entre todos, también los
         -- que tienen un posible duplicado por decir o los que c6 explica de otra forma; `elegible`: los que esta regla puede
         -- registrar. Un cargo de otro monto no cuadra con ningún gasto: no hace falta traerlo)
         select mb.id, mb.cuenta, mb.fecha, mb.fecha_transaccion, mb.monto, mb.desc_norm, mb.descripcion, mb.memo, mb.tipo_banco, mb.cheque,
                mb.propuesta, k.tipo,
                (not (mb.posible_duplicado_de is not null and mb.duplicado is null)
                 and coalesce(mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket'), false)) as elegible,
                -- (23-dic) el que fue un posible duplicado, ya contestado «no es el mismo»: se propone, pero no entra solo (lo mismo
                -- que exige la puerta de «entra solo» en fn_bandeja_hacer)
                (mb.posible_duplicado_de is not null) as fue_dup
           from movimientos_banco mb
           join cuentas k on k.codigo = mb.cuenta
          where mb.estado = 'pendiente' and mb.monto < 0
            and mb.monto in (select -g.total from gastos g)),
       pares as materialized (
         select c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.monto, c.descripcion, c.desc_norm, c.memo, c.tipo_banco,
                c.cheque, c.cuenta as mov_cuenta, c.propuesta, c.elegible, c.fue_dup, g.*,
                (g.dice_u4 and exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)) as por_tarjeta
           from cargos c
           join gastos g
             on -g.total = c.monto
            and g.fecha between (case when c.fecha_transaccion is not null then least(c.fecha_transaccion, c.fecha) - 3 else c.fecha - 7 end)
                            and c.fecha + 3
            and case when g.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)
                     when g.metodo = 'credito' then c.tipo = 'pasivo'
                     when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                     else true end
          -- (23-dic, C-F44) el par del que Edgar dijo «son dos compras» no es un par: ni entra solo ni se pregunta otra vez
          where not exists (select 1 from puente_en_banco n
                             where n.origen = 'no' and n.suelto_el is null and n.recibo_id = g.id and n.movimiento_id = c.id)),
       marc as (
         select p.*, count(*) over (partition by p.mov) as n_gastos, count(*) over (partition by p.id) as n_cargos
           from pares p),
       -- (24-dic) LOS PARES QUE SE CONTESTAN AQUÍ: los de los cargos que esta regla puede registrar (o los de ESE cargo)
       suyos as materialized (
         select q.* from marc q where q.elegible and (p_movimiento is null or q.mov = p_movimiento)),
       -- (24-dic) DE CADA NOMBRE Y DE CADA CARGO, UNA VEZ: las palabras del proveedor de cada gasto, las del nombre que escribe el
       -- banco (las compras de una misma tienda lo comparten), y de cada cargo si es una compra y de qué día
       nom_g as materialized (
         select x.proveedor, fn_bandeja_nombra_palabras(x.proveedor, true) as pal from (select distinct s.proveedor from suyos s) x),
       nom_b as materialized (
         select x.desc_norm, fn_bandeja_nombra_palabras(x.desc_norm, false) as pal from (select distinct s.desc_norm from suyos s) x),
       del as materialized (
         select x.mov, fn_bandeja_no_compra(x.desc_norm, x.memo, x.monto, x.tipo_banco, x.cheque) as no_compra,
                fn_bandeja_dia_compra(x.mov_fecha, x.mov_ftx, x.memo, x.descripcion) as compra
           from (select distinct s.mov, s.desc_norm, s.memo, s.monto, s.tipo_banco, s.cheque, s.mov_fecha, s.mov_ftx, s.descripcion from suyos s) x),
       -- (24-dic) LO QUE YA ESTÁ EN EL LIBRO Y ESPERA SU CARGO, de las cuentas de esos cargos: lo que la puerta del banco mira antes
       -- de registrar nada (fn_banco_clasificar): una línea por el MISMO monto (no deja: se casa) o un recibo de la misma tienda, o
       -- que se le parece, con OTRO total (lo pregunta). Con la misma ventana de días y las mismas cuentas que ella
       libres as materialized (
         select a.id as asiento_id, l.orden, l.cuenta, l.monto, a.numero, a.origen_tabla,
                case when a.origen_tabla = 'recibos' and a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end as recibo,
                coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                              then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc
           from asiento_lineas l
           join asientos a on a.id = l.asiento_id
          where l.cuenta = any (array(select distinct s.mov_cuenta from suyos s)) and l.monto < 0
            and a.fecha_contable >= greatest((select min(least(s.mov_fecha, coalesce(s.mov_ftx, s.mov_fecha))) from suyos s) - 60,
                                             coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01'))
            and (a.origen_tabla = 'recibos' or l.monto = any (array(select distinct s.monto from suyos s)))
            and a.camino not in ('reverso', 'reverso_automatico') and a.tipo <> 'apertura' and not a.reversible
            and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino in ('reverso', 'reverso_automatico'))
            and not exists (select 1 from banco_casado_lineas cl where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)),
       puerta as materialized (
         select x.mov,
                (select jsonb_strip_nulls(jsonb_build_object('recibo', b.recibo, 'fecha', b.fdoc, 'total', -b.monto, 'numero', b.numero,
                                                             'obra', (select p5.nombre from recibos r5 join proyectos p5 on p5.id = btrim(r5.proyecto_id)
                                                                       where r5.id = b.recibo)))
                   from libres b
                  where b.cuenta = x.mov_cuenta and b.monto = x.monto and b.fdoc between x.desde and x.mov_fecha + 3
                  order by (b.recibo is null), b.fdoc, b.numero limit 1) as en_libro,
                (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('recibo', b.recibo, 'fecha', b.fdoc, 'total', -b.monto,
                                                                       'proveedor', nullif(btrim(rb.proveedor), ''))) order by b.fdoc, b.numero)
                   from libres b
                   join recibos rb on rb.id = b.recibo
                  where b.cuenta = x.mov_cuenta and b.monto <> x.monto and b.fdoc between x.desde and x.mov_fecha + 3
                    and (abs(b.monto - x.monto) <= 0.12 * greatest(abs(b.monto), abs(x.monto)) or fn_bandeja_misma_tienda(rb.proveedor, x.desc_norm))
                    and not (coalesce(x.propuesta->'descartados', '[]'::jsonb) ? (b.asiento_id::text || ':' || b.orden))
                    -- (no, si ese recibo es el de OTRO cargo que ya espera, por su mismo monto)
                    and not exists (select 1 from movimientos_banco o
                                     where o.cuenta = x.mov_cuenta and o.monto = b.monto and o.estado = 'pendiente' and o.id <> x.mov
                                       and (b.fdoc between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3
                                                                 else o.fecha - 7 end) and o.fecha + 3
                                            or (o.cheque ~ '^[0-9]+$' and ltrim(o.cheque, '0') <> '' and b.fdoc between o.fecha - 60 and o.fecha + 3)))) as tienda
           from (select distinct on (s.mov) s.mov, s.mov_cuenta, s.monto, s.mov_fecha, s.desc_norm, s.propuesta,
                        case when s.mov_ftx is not null then least(s.mov_ftx, s.mov_fecha) - 3 else s.mov_fecha - 7 end as desde
                   from suyos s order by s.mov) x),
       -- (lo que mira cada par se lee UNA vez para todos, y solo de los montos de esos cargos)
       -- LOS OTROS RECIBOS de esos montos que esperan un dato en la lista de c3 (lo que mira la puerta de c6); tcta: la cuenta de la
       -- tarjeta que dice, si dice una dada de alta
       esperan_d as materialized (
         select distinct case when d2.documento_id ~ '^-?[0-9]{1,18}$' then d2.documento_id::bigint end as recibo
           from puente_documentos d2
          where d2.tabla = 'recibos' and d2.estado in ('pendiente', 'espera', 'error')),
       esperan as materialized (
         select r2.id, -round(r2.total, 2) as monto, coalesce(r2.fecha, fn_fecha_miami(r2.creado)) as fecha,
                (select t.cuenta from tarjetas t where t.ultimos4 = btrim(r2.ultimos4)) as tcta
           from esperan_d d2
           join recibos r2 on r2.id = d2.recibo
          where r2.contabilizado_en is null and r2.estado is distinct from 'anulado'
            and r2.total is not null and -round(r2.total, 2) in (select c.monto from cargos c)
            and coalesce(r2.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')),
       -- (23-dic) LOS CARGOS de esos montos que YA ESTÁN REGISTRADOS a mano y sin unir (su asiento no lleva el enlace; C-F44: ni
       -- está unido a otro gasto por la tabla del enlace)
       ya as materialized (
         select m2.id as mov, m2.asiento_id, m2.monto, m2.fecha, m2.fecha_transaccion, m2.cuenta, k2.tipo
           from movimientos_banco m2
           join cuentas k2 on k2.codigo = m2.cuenta
           join asientos a2 on a2.id = m2.asiento_id
          where m2.estado = 'casado' and m2.casado_clase = 'clasificado'
            and not (a2.procedencia ? 'recibos_sin_foto')
            and not exists (select 1 from puente_en_banco u
                              join recibos ru on ru.id = u.recibo_id
                             where u.asiento_id = a2.id and u.suelto_el is null and u.origen <> 'no' and ru.estado is distinct from 'anulado')
            and m2.monto in (select c.monto from cargos c)),
       mira as materialized (
         select q.*, d1.no_compra, d1.compra, p1.en_libro, p1.tienda,
                fn_bandeja_nombra_cuadra(g1.pal, b1.pal, false) as nombra,
                -- otro recibo de ese monto que espera un dato en la lista de c3 y no es uno de estos gastos: de los días de este
                -- cargo, y no de una tarjeta de OTRA cuenta
                exists (select 1
                          from esperan e
                         where e.monto = q.monto
                           and e.fecha between (case when q.mov_ftx is not null then least(q.mov_ftx, q.mov_fecha) - 3 else q.mov_fecha - 7 end)
                                           and q.mov_fecha + 3
                           and not coalesce(e.tcta <> q.mov_cuenta, false)
                           and not exists (select 1 from pares p3 where p3.mov = q.mov and p3.id = e.id)) as otro_recibo,
                (select min(p4.mov_fecha) from pares p4 where p4.id = q.id and p4.mov <> q.mov) as otra_fecha,
                -- (23-dic) OTRO CARGO de ese gasto que YA ESTÁ REGISTRADO a mano y sin unir: del mismo monto, con el gasto dentro de SU
                -- ventana y de la cuenta que el gasto dice (la misma condición que une a un cargo pendiente con ese gasto, arriba).
                -- Puede ser la compra de verdad: este no entra solo. El día de ese otro cargo, y (C-F44) cuál es, con su asiento:
                -- la tarjeta ofrece unirlo a él. El par del que Edgar dijo «son dos compras» no cuenta
                y1.fecha as ya_fecha, y1.mov as ya_mov, y1.asiento_id as ya_asiento
           from suyos q
           left join nom_g g1 on g1.proveedor is not distinct from q.proveedor
           left join nom_b b1 on b1.desc_norm is not distinct from q.desc_norm
           left join del d1 on d1.mov = q.mov
           left join puerta p1 on p1.mov = q.mov
           left join lateral (
                select y.fecha, y.mov, y.asiento_id
                  from ya y
                 where y.monto = q.monto
                   and q.fecha between (case when y.fecha_transaccion is not null then least(y.fecha_transaccion, y.fecha) - 3 else y.fecha - 7 end)
                                   and y.fecha + 3
                   and case when q.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = q.u4 and t.activa and t.cuenta = y.cuenta)
                            when q.metodo = 'credito' then y.tipo = 'pasivo'
                            when q.metodo in ('debito', 'zelle') then y.tipo = 'activo'
                            else true end
                   and not exists (select 1 from puente_en_banco n
                                    where n.origen = 'no' and n.suelto_el is null and n.recibo_id = q.id and n.movimiento_id = y.mov)
                 order by y.fecha, y.mov
                 limit 1) y1 on true),
       fin as materialized (
         select f.*,
                -- (24-dic) lo primero, lo que la puerta del banco no va a dejar: ya hay algo en el libro por este mismo monto
                case when f.en_libro is not null then 'recibo_en_libro'
                     when f.n_gastos > 1 then 'dos_gastos'
                     when f.otro_recibo then 'otro_recibo'
                     when f.n_cargos > 1 then 'dos_cargos'
                     when f.ya_fecha is not null then 'ya_registrado'
                     -- (24-dic) y lo que la puerta va a preguntar: un recibo de esa tienda, con otro total, que espera su cargo
                     when f.tienda is not null then 'otro_recibo_tienda'
                     -- (24-dic) con el día de la compra, si el banco lo da: un gasto fechado más de un día después no es esa compra
                     when f.fecha > f.mov_fecha or f.fecha > f.compra + 1 then 'fecha_despues'
                     when f.no_compra is not null then 'no_es_compra'
                     -- (24-dic) LO ÚNICO QUE RESPALDA: que el banco nombre al proveedor que el gasto dice. Los últimos 4 de la tarjeta
                     -- filtran el par (arriba), pero ya no bastan: la misma tarjeta paga en todas las tiendas
                     when not coalesce(f.nombra, false) then 'sin_respaldo'
                     when not f.confirmada then 'regla_borrador'
                     when f.metodo = 'zelle' then 'zelle'
                     -- (el banco ofrece otra salida; lo de un prestamista ya es «no es una compra»)
                     when jsonb_array_length(case when jsonb_typeof(f.propuesta->'opciones') = 'array' then f.propuesta->'opciones'
                                                  else '[]'::jsonb end) > 0 then 'otras_opciones'
                     -- (23-dic, revisión) EL MES DEL CARGO YA ESTÁ CERRADO: su registro llevaría la fecha del primer día abierto (la
                     -- regla del documento tardío de c3, fn_puente_fecha). No entra solo: se pregunta, y la tarjeta dice con qué
                     -- fecha queda (entra_el, abajo)
                     when exists (select 1 from periodos pe
                                   where pe.tipo <> 'anio' and pe.estado is distinct from 'abierto'
                                     and f.mov_fecha between pe.desde and pe.hasta) then 'mes_cerrado'
                     when exists (select 1 from conciliaciones cc
                                   where cc.cuenta = f.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= f.mov_fecha) then 'conciliada'
                     when f.fue_dup then 'fue_duplicado' end as por
           from mira f)
  select coalesce(jsonb_object_agg(z.mov::text, z.o), '{}'::jsonb),
         -- (todos los gastos que cuadran exacto con ALGÚN cargo pendiente: tienen su cargo, no «se parecen» a otro)
         (select coalesce(jsonb_agg(distinct p9.id), '[]'::jsonb) from pares p9)
    into v_car, v_tod
    from (select f.mov,
                 jsonb_strip_nulls(jsonb_build_object(
                   'movimiento', f.mov, 'fecha', f.mov_fecha, 'monto', f.monto, 'descripcion', f.descripcion, 'cuenta', f.mov_cuenta,
                   'unico', bool_and(f.por is null), 'por', (array_agg(f.por order by f.fecha, f.id))[1],
                   -- (24-dic) lo que hace falta para decirlo: qué es si no es una compra, el día de la compra, lo que ya está en el
                   -- libro por este monto, los recibos de esa tienda con otro total, y si otro recibo de este monto espera un dato
                   'no_compra', min(f.no_compra), 'compra', min(f.compra), 'en_libro', (array_agg(f.en_libro))[1],
                   'tienda', (array_agg(f.tienda))[1], 'espera_dato', case when bool_or(f.otro_recibo) then true end,
                   -- (23-dic, revisión) el mes del cargo ya está cerrado: el día con que entraría al libro (el primer día del
                   -- primer mes abierto posterior, como lo fecha la puerta del banco)
                   'entra_el', (select min(pa.desde) from periodos pa
                                 where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > f.mov_fecha
                                   and exists (select 1 from periodos pe
                                                where pe.tipo <> 'anio' and pe.estado is distinct from 'abierto'
                                                  and f.mov_fecha between pe.desde and pe.hasta))))
                 || jsonb_build_object('estrictos', jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                      'recibo', f.id, 'fecha', f.fecha, 'total', f.total, 'proyecto_id', f.proyecto_id, 'obra', f.obra, 'co', f.co,
                      'cuenta', f.cuenta, 'categoria', f.categoria, 'confirmada', f.confirmada, 'nota', f.nota, 'proveedor', f.proveedor,
                      'ultimos4', f.u4, 'metodo_pago', nullif(f.metodo, ''), 'por_tarjeta', f.por_tarjeta, 'nombra', f.nombra,
                      'cargos', f.n_cargos, 'otro_cargo', f.otra_fecha,
                      -- (23-dic, C-F44) el otro cargo, YA REGISTRADO, con el que también cuadra: cuál es, su día y si su registro dice
                      -- lo mismo que el gasto (lo dice c3). Antes era solo su día
                      'otro_registrado', case when f.ya_mov is not null
                                              then jsonb_build_object('movimiento', f.ya_mov, 'fecha', f.ya_fecha)
                                                   || (coalesce(fn_puentes_en_banco_igual(f.id, f.ya_asiento), '{}'::jsonb) - 'linea' - 'cuenta_gasto')
                                              end)) order by f.fecha, f.id)) as o
            from fin f
           group by f.mov, f.mov_fecha, f.monto, f.descripcion, f.mov_cuenta) z;
  -- 2. LOS GASTOS SIN FOTO (O ANULADOS) DE ESOS DÍAS QUE NO TIENEN CARGO: lo que puede «parecerse» a uno (cerca). De cada uno, lo que
  --    no depende del cargo, ya hecho: sus datos, la cuenta de la tarjeta que dice (tcta), si su categoría tiene cuenta y las
  --    palabras de su proveedor (pal)
  select coalesce(jsonb_agg(jsonb_build_object(
                    'id', x.id, 'estado', x.estado, 'total', x.total, 'fecha', x.fecha, 'proyecto_id', x.proyecto_id, 'obra', x.obra,
                    'nota', x.nota, 'proveedor', x.proveedor, 'metodo', x.metodo, 'u4raw', x.u4raw, 'cat', x.cat, 'tcta', x.tcta,
                    'con_cuenta', x.con_cuenta, 'pal', array_to_string(fn_bandeja_nombra_palabras(x.proveedor, true), ' '))
                  order by x.id), '[]'::jsonb)
    into v_cer
    from (select r.id, r.estado, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha,
                 nullif(btrim(r.proyecto_id), '') as proyecto_id, p.nombre as obra,
                 nullif(btrim(regexp_replace(coalesce(r.notas, ''), '\s+', ' ', 'g')), '') as nota,
                 nullif(btrim(r.proveedor), '') as proveedor, lower(btrim(coalesce(r.metodo_pago, ''))) as metodo,
                 nullif(btrim(r.ultimos4), '') as u4raw, nullif(btrim(r.categoria), '') as cat,
                 (select t.cuenta from tarjetas t
                   where t.ultimos4 = nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') and t.activa) as tcta,
                 exists (select 1 from mapeo_categoria_recibo mc join cuentas kc on kc.codigo = mc.cuenta
                          where mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
                            and kc.activa and kc.imputable
                            and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))) as con_cuenta,
                 (round(r.total, 2) > 0 and not (v_tod @> to_jsonb(r.id))
                  and not exists (select 1 from asientos a
                                   where a.procedencia ? 'recibos_sin_foto'
                                     and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', r.id))
                                     and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                                     and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
                  -- (23-dic, C-F44) ni el que ya está unido a un cargo registrado
                  and not exists (select 1 from puente_en_banco u
                                    join asientos a on a.id = u.asiento_id
                                   where u.recibo_id = r.id and u.suelto_el is null and u.origen <> 'no'
                                     and a.camino not in ('reverso', 'reverso_automatico')
                                     and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))) as vale
            from recibos r
            left join proyectos p on p.id = btrim(r.proyecto_id) and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
           where r.estado in ('sin_foto', 'anulado') and nullif(btrim(r.ruta), '') is null
             and r.total is not null and r.contabilizado_en is null
             and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta) x
   where x.vale;
  return jsonb_build_object('cargos', v_car, 'cerca', v_cer);
end $$;
revoke execute on function public.fn_bandeja_sin_foto_lote(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sin_foto_lote(uuid) to authenticated;
comment on function public.fn_bandeja_sin_foto_lote(uuid) is 'c17: (C-F43, 23-dic) la regla del gasto de Operaciones sin foto, calculada UNA vez para todos los cargos pendientes (o para uno, con los gastos de sus días): {cargos: {id del cargo: sus gastos que cuadran, unico, por}, cerca: [los gastos sin foto sin cargo, con lo que hace falta para decir si se parecen a uno]}. La pide fn_bandeja_leer una vez por llamada, y fn_bandeja_sin_foto para un cargo; lo de cada cargo lo saca fn_bandeja_sin_foto_de. Solo lee.';

-- LO DE UNOS CARGOS dentro de un lote de la regla: {id del cargo: {estrictos,
-- unico, por, cerca}}, solo de los que tienen algo (un gasto que cuadra, o
-- uno que se le parece y no se une: cerca, con su razón, cuatro como mucho).
-- De los gastos sin cargo del lote, los de los días de cada cargo que esta
-- regla puede mirar (pendiente, sin un posible duplicado por decir, y que
-- c6 no explica de otra forma).
create or replace function public.fn_bandeja_sin_foto_de(p_movimientos uuid[], p_lote jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_vacio constant jsonb := jsonb_build_object('estrictos', '[]'::jsonb, 'unico', false);
  v_cer   jsonb := '{}'::jsonb;
  v       jsonb;
begin
  perform fn_bandeja_exigir_dueno();
  if p_movimientos is null or p_lote is null
     or (coalesce(p_lote->'cargos', '{}'::jsonb) = '{}'::jsonb and jsonb_array_length(coalesce(p_lote->'cerca', '[]'::jsonb)) = 0) then
    return '{}'::jsonb;   -- (ningún gasto sin foto: nada de nadie)
  end if;
  if jsonb_array_length(coalesce(p_lote->'cerca', '[]'::jsonb)) > 0 then
    with cer as materialized (
           select t.*
             from jsonb_to_recordset(p_lote->'cerca')
                    as t(id bigint, estado text, total numeric, fecha date, proyecto_id text, obra text, nota text, proveedor text,
                         metodo text, u4raw text, cat text, tcta text, con_cuenta boolean, pal text)),
         car as materialized (
           select mb.id, mb.monto, mb.fecha, mb.cuenta, mb.desc_norm, k.tipo,
                  case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end as desde
             from movimientos_banco mb
             left join cuentas k on k.codigo = mb.cuenta
            where mb.id = any (p_movimientos) and mb.estado = 'pendiente' and mb.monto < 0
              and not (mb.posible_duplicado_de is not null and mb.duplicado is null)
              and mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket')),
         par as materialized (
           select q.*,
                  -- (hace falta el nombre que escribe el banco: otro total —a 12 % o menos— que no es de la tarjeta de esta cuenta, o un
                  -- gasto mayor; nunca lo pagado en efectivo o a la cuenta del proveedor, ni lo de la tarjeta de otra cuenta)
                  (q.estado <> 'anulado' and -q.total <> q.monto
                   and not (q.metodo in ('efectivo', 'cuenta_proveedor') or (q.u4raw is not null and not q.por_tarjeta))
                   and not (q.casi and q.por_tarjeta) and (q.casi or q.total > abs(q.monto)) and q.pal <> '') as pide_nombre
             from (select c.id as mov, c.monto, c.desc_norm, c.tipo, x.*,
                          (x.u4raw is not null and coalesce(x.tcta = c.cuenta, false)) as por_tarjeta,
                          abs(x.total + c.monto) <= 0.12 * greatest(x.total, abs(c.monto)) as casi
                     from car c
                     join cer x on x.fecha between c.desde and c.fecha + 3) q),
         nom as materialized (
           select d.desc_norm, fn_bandeja_nombra_palabras(d.desc_norm, false) as pal
             from (select distinct p.desc_norm from par p where p.pide_nombre) d),
         cal as (
           select p.*,
                  case
                    when p.estado = 'anulado' then case when -p.total = p.monto then 'anulado' end
                    when -p.total = p.monto then
                      case when p.metodo in ('efectivo', 'cuenta_proveedor') then 'forma'
                           when p.u4raw is not null and not p.por_tarjeta then 'tarjeta'
                           when p.u4raw is null
                                and ((p.metodo = 'credito' and p.tipo is distinct from 'pasivo')
                                     or (p.metodo in ('debito', 'zelle') and p.tipo is distinct from 'activo')) then 'forma'
                           when p.obra is null then 'sin_obra'
                           when not p.con_cuenta then 'sin_cuenta' end
                    when p.metodo in ('efectivo', 'cuenta_proveedor') or (p.u4raw is not null and not p.por_tarjeta) then null
                    -- (otro total de la tarjeta de esta cuenta o del mismo comercio; o un gasto mayor del mismo comercio)
                    when p.casi and p.por_tarjeta then 'otro_total'
                    when p.pide_nombre
                         -- (solo para avisar «se parece a…»: basta con que un nombre empiece por el otro. Lo barato primero: si no
                         -- empiezan por la misma palabra, no; con la Bandeja llena son miles de pares)
                         and split_part(ltrim(p.pal, '='), ' ', 1) = split_part(ltrim(n.pal[1], '='), ' ', 1)
                         and fn_bandeja_nombra_cuadra(string_to_array(p.pal, ' '), n.pal, true)
                         then case when p.casi then 'otro_total' else 'parte' end
                  end as por
             from par p
             left join nom n on n.desc_norm = p.desc_norm),
         ord as (
           select c.mov, c.id, c.fecha, w.pri,
                  row_number() over (partition by c.mov order by w.pri, c.fecha, c.id) as rn,
                  jsonb_strip_nulls(jsonb_build_object('recibo', c.id, 'por', c.por, 'fecha', c.fecha, 'total', c.total, 'obra', c.obra,
                                                       'proyecto_id', c.proyecto_id, 'nota', c.nota, 'proveedor', c.proveedor,
                                                       'ultimos4', c.u4raw, 'metodo_pago', nullif(c.metodo, ''), 'categoria', c.cat)) as o
             from cal c
             cross join lateral (select case c.por when 'otro_total' then 1 when 'tarjeta' then 2 when 'sin_obra' then 3 when 'sin_cuenta' then 4
                                                   when 'forma' then 5 when 'anulado' then 6 else 7 end as pri) w
            where c.por is not null)
    select coalesce(jsonb_object_agg(z.mov::text, z.a), '{}'::jsonb) into v_cer
      from (select o.mov, jsonb_agg(o.o order by o.pri, o.fecha, o.id) as a
              from ord o
             where o.rn <= 4
             group by o.mov) z;
  end if;
  select coalesce(jsonb_object_agg(k.id, coalesce(p_lote->'cargos'->k.id, c_vacio) || jsonb_build_object('cerca', coalesce(v_cer->k.id, '[]'::jsonb))),
                  '{}'::jsonb)
    into v
    from (select u.id::text as id from unnest(p_movimientos) u(id) where p_lote->'cargos' ? u.id::text
          union
          select jsonb_object_keys(v_cer)) k;
  return v;
end $$;
revoke execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) to authenticated;
comment on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) is 'c17: (C-F43, 23-dic) lo de UNOS cargos dentro de un lote de la regla (fn_bandeja_sin_foto_lote): {id del cargo: {estrictos, unico, por, cerca (lo que se le parece y no se une, con su razón)}}, solo de los que tienen algo. No lee los gastos otra vez: es lo que la tarjeta enseña; lo que se registra lo mira la validación en el momento.';

create or replace function public.fn_bandeja_sin_foto(p_movimiento uuid default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v   jsonb;
begin
  perform fn_bandeja_exigir_dueno();
  if p_movimiento is null then
    -- (los cargos con algún candidato, por fecha: lo que la rutina recorre)
    select coalesce(jsonb_agg(e.value order by (e.value->>'fecha')::date, (e.value->>'movimiento')::uuid), '[]'::jsonb) into v
      from jsonb_each(fn_bandeja_sin_foto_lote(null)->'cargos') e;
    return v;
  end if;
  return coalesce(fn_bandeja_sin_foto_de(array[p_movimiento], fn_bandeja_sin_foto_lote(p_movimiento))->(p_movimiento::text),
                  jsonb_build_object('estrictos', '[]'::jsonb, 'unico', false, 'cerca', '[]'::jsonb));
end $$;
revoke execute on function public.fn_bandeja_sin_foto(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sin_foto(uuid) to authenticated;
comment on function public.fn_bandeja_sin_foto(uuid) is 'c17: (C-F43) LA REGLA del cargo que cuadra exacto con un gasto de Operaciones sin foto, calculada en el momento (nunca guardada): de un movimiento, {estrictos (los gastos que cuadran: recibo, fecha, total, obra, CO, cuenta…), unico (el único caso que entra solo), por (por qué no), cerca (lo que se le parece y no se une, con su razón)}; sin movimiento, los cargos pendientes con algún candidato. Solo lee. La usan la recomendación, la validación, la rutina y la puerta del banco (c6), que la llama por su nombre.';

-- ¿CLARAMENTE ES SU GASTO? (24-dic) Un cargo contestado A MANO con la cuenta y la
-- obra de su gasto sin foto se une a él sin preguntar (fn_bandeja_validar): eso
-- es unir solo, y vale lo mismo que para lo demás que entra solo. Verdadero si
-- con el cargo cuadra UN gasto, el banco nombra a su proveedor, es una compra y
-- el gasto no es de después de ella. Si no, no se une: la puerta del banco frena
-- y Edgar dice cuál es (el «Así es» de su tarjeta, o su porqué si es otra
-- compra). p_sf: lo que devuelve fn_bandeja_sin_foto de ese cargo.
create or replace function public.fn_bandeja_gasto_claro(p_sf jsonb) returns boolean
language sql immutable
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_array_length(p_sf->'estrictos') = 1
                  and (p_sf->'estrictos'->0->>'nombra')::boolean and not (p_sf ? 'no_compra')
                  and not ((p_sf->'estrictos'->0->>'fecha')::date > (p_sf->>'fecha')::date
                           or coalesce((p_sf->'estrictos'->0->>'fecha')::date > (p_sf->>'compra')::date + 1, false)), false)
$$;
revoke execute on function public.fn_bandeja_gasto_claro(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_gasto_claro(jsonb) to authenticated;
comment on function public.fn_bandeja_gasto_claro(jsonb) is 'c17: (C-F43, 24-dic) ¿el único gasto de Operaciones sin foto que cuadra con un cargo es claramente el suyo? (el banco nombra a su proveedor, es una compra y el gasto no es de después): solo entonces un cargo contestado a mano con la misma cuenta y obra se une a él sin preguntar. Solo mira lo que le dan.';

-- LO QUE DICE LA VALIDACIÓN DE «ES ESE GASTO DE OPERACIONES», con la regla de
-- ese cargo ya mirada (p_sf: lo que devuelve fn_bandeja_sin_foto de él): {datos
-- (la cuenta, la obra y el CO de ESE gasto, su recibo, y `exacto` si es el
-- único caso que entra solo), texto (lo que Edgar lee), falta (si no vale),
-- cambio (lo que se enseñó ya no es lo que hay: la tarjeta se lee otra vez)}.
-- La llaman fn_bandeja_validar, con la regla mirada EN ESE MOMENTO (lo que se
-- registra), y la tarjeta (fn_bandeja_sin_foto_rec), con la que ya trae: las
-- dos dicen lo mismo con las mismas palabras, y la tarjeta no hace las
-- cuentas otra vez. Solo mira lo que le dan; no escribe nada.
create or replace function public.fn_bandeja_sin_foto_validar(p_monto numeric, p_datos jsonb, p_sf jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  d        jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  o        jsonb;
  x        jsonb;
  v_falta  text;
  v_texto  text;
  v_cambio boolean := false;
  v_sob    boolean;
begin
  perform fn_bandeja_exigir_dueno();
  select t.g into x from jsonb_array_elements(coalesce(p_sf->'estrictos', '[]'::jsonb)) as t(g) where t.g->>'recibo' = (d->>'recibo');
  -- (23-dic, revisión) LA CUENTA DE ESE GASTO NO LLEVA OBRA (la gasolina, un activo): su línea del libro va sin obra y sin CO, y
  -- la frase no los nombra (antes decía «a la obra X (CO Y)», que no es lo que queda escrito)
  v_sob := coalesce((select k.regla_obra = 'prohibida' from cuentas k where k.codigo = x->>'cuenta'), false);
  o := jsonb_build_object('recibo', d->'recibo');
  if p_monto >= 0 then
    v_falta := 'Un gasto de Operaciones se une a un cargo (dinero que salió), no a un depósito.';
  elsif x is null then
    v_falta := 'Ese gasto de Operaciones ya no cuadra con este cargo (cambió su total, su tarjeta, su fecha o su obra, o ya está en el libro).';
    v_cambio := true;
  elsif d ? 'partes' then
    -- (23-dic) con su gasto de Operaciones no se reparte: entra entero, a la obra de ese gasto (antes las partes se ignoraban
    -- sin decirlo)
    v_falta := 'Con su gasto de Operaciones este cargo entra entero, a la obra de ese gasto: no se reparte entre obras. Mira su '
               'tarjeta otra vez.';
    v_cambio := true;
  elsif (d ? 'cuenta' and (d->>'cuenta' is distinct from x->>'cuenta' or d->>'proyecto_id' is distinct from x->>'proyecto_id'
                           or d->>'co' is distinct from x->>'co'))
        or (d ? 'proyecto_id' and d->>'proyecto_id' is distinct from x->>'proyecto_id')
        or (d ? 'co' and d->>'co' is distinct from x->>'co') then
    -- (23-dic) LO QUE SE ENSEÑÓ YA NO ES LO QUE DICE EL GASTO: la pantalla manda la cuenta, la obra y el CO que la tarjeta
    -- enseñaba; si el gasto cambió en Operaciones con la tarjeta ya leída (otra obra, otro CO, otra categoría), no se registra
    -- con lo nuevo sin que Edgar lo vea: se dice, y la tarjeta se lee otra vez (antes entraba a la obra nueva, sin avisar).
    -- (23-dic, cierre) CADA DATO QUE LLEGA SE COMPARA: antes, con el recibo y OTRA obra u OTRO CO pero sin la cuenta, lo que
    -- llegaba se cambiaba por lo del gasto sin decirlo, y se registraba. Con la cuenta llegan los tres (el que falta es «no
    -- tiene»: si el gasto ganó un CO con la tarjeta leída, también se dice); solo con el recibo (la rutina), se toman los del gasto
    v_falta := format('Ese gasto cambió en Operaciones después de que abriste esta tarjeta (ahora dice: «%s»%s). No registré '
                      'nada: mira su tarjeta otra vez.', fn_bandeja_cuenta_llana(x->>'cuenta'),
                      case when v_sob then '' else ', obra ' || coalesce(x->>'obra', '') || coalesce(', ' || fn_bandeja_co(x->>'co'), '') end);
    v_cambio := true;
  else
    o := jsonb_strip_nulls(jsonb_build_object('cuenta', x->>'cuenta', 'proyecto_id', x->>'proyecto_id', 'co', x->>'co', 'recibo', x->'recibo',
                                              'exacto', case when coalesce((p_sf->>'unico')::boolean, false) then true end));
    -- (24-dic) lo que respalda que entre solo, con lo que se registra: el proveedor que el banco nombra (lo mira el cuadre 20)
    if o ? 'exacto' then
      o := o || jsonb_build_object('proveedor', x->>'proveedor');
    end if;
    -- (24-dic) los recibos de esa tienda, con otro total, que la tarjeta nombró: si la puerta del banco pregunta por ellos, el toque
    -- de Edgar ya lo contestó (fn_bandeja_hacer)
    if jsonb_typeof(d->'otros_recibos') = 'array' then
      o := o || jsonb_build_object('otros_recibos', d->'otros_recibos');
    end if;
    -- (24-dic) «EL BANCO PRUEBA EL PAGO» solo se dice si es verdad: el banco nombra a ese proveedor y es una compra
    v_texto := format('Es el gasto que anotaste en Operaciones el %s: %s de «%s»%s.%s %s después subes '
                      'su foto, se queda con este registro y no entra otra vez.', fn_bandeja_dia((x->>'fecha')::date),
                      fn_bandeja_usd(abs(p_monto)), fn_bandeja_cuenta_llana(x->>'cuenta'),
                      case when v_sob then ''
                           else ' a la obra ' || coalesce(x->>'obra', '') || coalesce(' (' || fn_bandeja_co(x->>'co') || ')', '') end,
                      -- (23-dic, revisión) EL MES DEL CARGO YA ESTÁ CERRADO: su registro lleva la fecha del primer día abierto
                      -- (p_sf.entra_el, de la regla). Lo dicen la tarjeta, la confirmación y lo que queda escrito
                      case when p_sf->>'entra_el' is not null
                           then format(' El mes de este cargo ya está cerrado: en el libro queda con fecha del %s, el primer día abierto.',
                                       fn_bandeja_dia((p_sf->>'entra_el')::date))
                           else '' end,
                      case when coalesce((x->>'nombra')::boolean, false) and not (p_sf ? 'no_compra') then 'El banco prueba el pago; si'
                           else 'Si' end);
  end if;
  return jsonb_strip_nulls(jsonb_build_object('datos', o, 'texto', v_texto, 'falta', v_falta, 'cambio', case when v_cambio then true end));
end $$;
revoke execute on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) to authenticated;
comment on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) is 'c17: (C-F43, 23-dic) lo que dice la validación de «es ese gasto de Operaciones sin foto» para un cargo, con la regla de ese cargo ya mirada (lo que devuelve fn_bandeja_sin_foto): {datos (cuenta, obra, CO y recibo de ese gasto; exacto), texto, falta, cambio}. La usan fn_bandeja_validar (con la regla del momento) y la tarjeta (con la que ya trae). Solo mira lo que le dan.';

-- LA TARJETA de un cargo que cuadra (o casi) con un gasto de Operaciones sin
-- foto: la recomendación que fn_bandeja_recomendar devuelve tal cual, o nulo
-- (no hay nada de esto: la tarjeta sigue como siempre), o {nota} (algo que
-- se le parece y no se une: se añade al porqué de lo que la tarjeta diga).
--   · un solo gasto que cuadra: «gasto» con {cuenta, proyecto_id, co,
--     recibo (y exacto, si es el único caso que entra solo)}, su texto, y
--     en el porqué la línea de Operaciones (día, obra, CO, nota) y por qué
--     no entró solo, si no entró;
--   · ese gasto cuadra con dos cargos (otro pendiente, o uno ya registrado
--     a mano sin unir), o Edgar ya deshizo ese registro: se pregunta con un
--     botón («Sí, es este» / «Es ese gasto»);
--   · dos o más gastos cuadran: se pregunta cuál, con un botón por gasto;
--   · ninguno cuadra pero uno se le parece: se dice por qué no se une.
-- Los botones (elige) llevan su accion y sus datos: {accion: gasto, datos:
-- {cuenta, proyecto_id, co, recibo}, texto, boton}: lo mismo que enseñan.
-- No escribe nada.
-- (23-dic, cierre de C-F43) p_sf: LO DE ESTE CARGO en la regla ya calculada
-- para toda la Bandeja (fn_bandeja_sin_foto_lote y fn_bandeja_sin_foto_de,
-- que fn_bandeja_leer pide una vez por llamada y por grupo; a cada tarjeta
-- le pasa lo suyo en p_ctx.sf): la tarjeta no hace las cuentas otra vez. Un
-- nulo de JSON dice «ya se miró: nada». Sin él (una tarjeta suelta), las
-- hace para su cargo. Dice lo mismo de las dos formas. (La firma de antes,
-- con un solo dato, se quita: quedarían dos funciones con el mismo nombre.)
drop function if exists public.fn_bandeja_sin_foto_rec(uuid);
create or replace function public.fn_bandeja_sin_foto_rec(p_movimiento uuid, p_sf jsonb default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  sf     jsonb;
  e      jsonb;
  x      jsonb;
  v      jsonb;
  v_n    int;
  v_mot  text;
  v_usd  text;
  v_lin  text;
  v_raz  text;
  v_el   jsonb;
  v_des  boolean;
  v_suyo boolean;
  v_nom  text;
  v_tie  text;
  v_oid  jsonb;
  v_esp  text;
  v_pre  text;
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' or m.monto >= 0 then
    return null;
  end if;
  v_mot := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  if v_mot not in ('ticket_en_bandeja', 'sin_ticket') then
    return null;
  end if;
  if p_sf is not null then
    -- (con la regla ya calculada para toda la Bandeja: lo de este cargo viene dado; si no hay nada suyo, nada que decir)
    if jsonb_typeof(p_sf) <> 'object' then
      return null;
    end if;
    sf := p_sf;
  else
    -- (lo barato primero: sin ningún gasto sin foto —o anulado sin foto— de esos días, no hay nada que mirar)
    if not exists (select 1 from recibos r
                    where r.estado in ('sin_foto', 'anulado') and nullif(btrim(r.ruta), '') is null and r.total is not null
                      and r.contabilizado_en is null
                      and coalesce(r.fecha, fn_fecha_miami(r.creado)) between least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 7 and m.fecha + 3) then
      return null;
    end if;
    sf := fn_bandeja_sin_foto(m.id);
  end if;
  v_n := jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb));
  v_usd := fn_bandeja_usd(abs(m.monto));
  -- (24-dic) YA HAY ALGO EN EL LIBRO POR ESTE MISMO MONTO que espera su cargo (casi siempre, el recibo con foto de otra compra
  -- igual). La puerta del banco no deja registrar este cargo hasta que eso se case, ni con un porqué: no se ofrece ningún botón que
  -- vaya a decir que no. Se dice qué hay y el camino que sí vale: «Casar otra vez» lo casa si solo puede ser un cargo, y si puede ser
  -- más de uno, la tarjeta pasa a preguntarlo («Es su recibo»). Casado ese, los demás vuelven a preguntar por su gasto
  if v_n > 0 and sf->>'por' = 'recibo_en_libro' then
    return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', 'Antes, su recibo',
      'aviso', case when sf->'en_libro' ? 'recibo'
                    then format('Hay un recibo con su foto por este mismo monto (%s, del %s%s) que ya está en el libro y espera su cargo: puede '
                                'ser este.', v_usd, fn_bandeja_dia((sf->'en_libro'->>'fecha')::date), coalesce(', ' || (sf->'en_libro'->>'obra'), ''))
                    else format('Ya hay algo en el libro por este mismo monto (%s, del %s) que espera su cargo del banco: puede ser este.', v_usd,
                                fn_bandeja_dia((sf->'en_libro'->>'fecha')::date)) end
               || ' Toca «Casar otra vez», arriba: si es de este cargo, queda casado; si puede ser de varios, te pregunto de cuál. Después te '
               || case when v_n = 1 then 'pregunto por el gasto sin foto que anotaste en Operaciones por ese mismo monto.'
                       else format('pregunto por los %s gastos sin foto que anotaste en Operaciones por ese mismo monto.', v_n) end);
  end if;
  -- (24-dic) LO QUE LA PUERTA DEL BANCO VA A PREGUNTAR, dicho antes de tocar: los recibos de esa tienda, con otro total, que esperan su
  -- cargo. Los botones los llevan apuntados (otros_recibos): el toque de Edgar, con esto a la vista, es la respuesta
  if jsonb_typeof(sf->'tienda') = 'array' then
    select string_agg(format('%s%s del %s', case when t.o->>'proveedor' is not null then '«' || left(t.o->>'proveedor', 40) || '», ' else '' end,
                             fn_bandeja_usd((t.o->>'total')::numeric), fn_bandeja_dia((t.o->>'fecha')::date)), '; ' order by t.n) filter (where t.n <= 3),
           jsonb_agg(t.o->'recibo' order by t.n)
      into v_tie, v_oid
      from jsonb_array_elements(sf->'tienda') with ordinality as t(o, n);
    v_tie := format('hay %s esperando su cargo, con otro total (%s%s)',
                    case when jsonb_array_length(v_oid) = 1 then 'otro recibo que puede ser de esa tienda'
                         else jsonb_array_length(v_oid) || ' recibos que pueden ser de esa tienda' end, v_tie,
                    case when jsonb_array_length(v_oid) > 3 then '; y más' else '' end);
  end if;
  -- (24-dic) y si otro recibo de ESTE monto espera un dato: la puerta pide un porqué
  v_esp := case when sf ? 'espera_dato'
                then 'hay además otro recibo por ese monto al que le falta un dato (complétalo en Operaciones si este cargo es ese)' end;
  -- (24-dic, cierre) EL BANCO NOMBRA A UN PRESTAMISTA: registrar ese cargo como un gasto entero pide siempre un porqué (fn_bandeja_hacer:
  -- puede ser la cuota de un préstamo). Se dice antes de tocar, en las tres formas de la tarjeta que traen botón
  v_pre := case when v_n > 0 and sf ? 'no_compra' and fn_bandeja_prestamista(m.desc_norm) is not null
                then ' Como el banco nombra a un prestamista, te voy a pedir que escribas por qué.' else '' end;
  if v_n = 1 then
    e := sf->'estrictos'->0;
    -- (lo que la validación diría de él, con la regla que ya se tiene: las mismas palabras, sin hacer las cuentas otra vez)
    v := fn_bandeja_sin_foto_validar(m.monto, jsonb_build_object('recibo', e->'recibo'), sf);
    if v ? 'falta' then
      return null;
    end if;
    -- (23-dic, revisión) la cuenta de ese gasto no lleva obra: ni la línea de Operaciones ni los avisos nombran su obra ni su CO
    -- (lo que se registra no los lleva)
    if coalesce((select k.regla_obra = 'prohibida' from cuentas k where k.codigo = e->>'cuenta'), false) then
      e := e - 'obra' - 'co';
    end if;
    -- (24-dic) LOS DOS NOMBRES, cuando no se puede asegurar que sean el mismo: lo que el gasto dice y lo que escribe el banco, para
    -- que Edgar decida. La frase es una sola y vale siempre: también con «Home Depot» y «THE HOME DEPOT» cortado o con un procesador
    v_nom := case when coalesce((e->>'nombra')::boolean, false) then null
                  when e->>'proveedor' is null then format('el gasto no dice en qué comercio fue, y el banco escribe «%s»', btrim(coalesce(m.descripcion, '')))
                  else format('el gasto dice «%s» y el banco escribe «%s», y no puedo asegurar que sea el mismo comercio',
                              left(e->>'proveedor', 60), btrim(coalesce(m.descripcion, ''))) end;
    v_lin := concat_ws(' · ', 'De Operaciones', fn_bandeja_dia((e->>'fecha')::date), e->>'obra', fn_bandeja_co(e->>'co'),
                       '«' || left(e->>'nota', 80) || case when length(e->>'nota') > 80 then '…' else '' end || '»', 'sin foto') || '.';
    -- (lo que Edgar deshizo no entra solo otra vez ni se le afirma: se le ofrece el mismo gasto, con un botón)
    v_des := exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
             or exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null);
    -- (24-dic) … y si no lo deshizo él (el recibo con que estaba casado se anuló o cambió, y el banco lo soltó), no se le achaca
    v_suyo := v_des and fn_bandeja_lo_deshizo(m.id);
    if v_oid is not null then
      v := jsonb_set(v, '{datos,otros_recibos}', v_oid);
    end if;
    -- (23-dic) y si OTRO cargo de ese monto ya está registrado a mano, sin unir a ningún gasto, y pudo ser el de este: se pregunta
    -- igual, diciendo cuál es el otro y qué hacer si la compra era aquella. Cada botón lleva lo que enseña (la cuenta, la obra y
    -- el CO de ese gasto, además de su recibo): si el gasto cambia en Operaciones con la tarjeta ya leída, la validación lo nota
    if v_des or sf->>'por' in ('dos_cargos', 'ya_registrado') then
      return jsonb_build_object(
        'fuente', 'app', 'sin_foto', true, 'pill', case when v_suyo then 'Lo deshiciste' else '¿Es este?' end,
        'aviso', case when v_des
                      then format('%s Anotaste en Operaciones un gasto que cuadra con él: %s de %s, el %s%s.',
                                  case when v_suyo then 'Deshiciste el registro de este cargo.'
                                       else 'Este cargo ya estuvo en el libro y volvió a la Bandeja (el recibo con que estaba se anuló o cambió).' end,
                                  v_usd, coalesce(e->>'proveedor', 'un comercio que no dice'),
                                  fn_bandeja_dia((e->>'fecha')::date), coalesce(', a la obra ' || (e->>'obra'), ''))
                      -- (23-dic, C-F44) ya no manda a deshacer aquel registro: lo une a él con un botón
                      when sf->>'por' = 'ya_registrado'
                      then format('El gasto de %s que anotaste en Operaciones el %s%s cuadra con este cargo y con otro del %s que ya '
                                  'registraste%s. ¿Cuál es su compra?', coalesce(e->>'proveedor', v_usd),
                                  fn_bandeja_dia((e->>'fecha')::date), coalesce(' (' || (e->>'obra') || ')', ''),
                                  fn_bandeja_dia((e->'otro_registrado'->>'fecha')::date),
                                  case when coalesce((e->'otro_registrado'->>'igual')::boolean, false) then ''
                                       else ' (aquel registro no dice lo mismo que el gasto)' end)
                      else format('El gasto de %s que anotaste en Operaciones el %s%s cuadra con dos cargos del banco: este y el del %s. '
                                  'No lo registro solo: ¿es este?', v_usd, fn_bandeja_dia((e->>'fecha')::date),
                                  coalesce(' (' || (e->>'obra') || ')', ''), fn_bandeja_dia((e->>'otro_cargo')::date)) end
                 -- (24-dic) lo que además hay que saber antes de tocar: los dos nombres si no son el mismo, qué es si no es una compra,
                 -- y los recibos que la puerta del banco va a nombrar
                 || case when coalesce(v_nom, sf->>'no_compra', v_tie, v_esp) is not null
                         then ' Ojo: ' || concat_ws('; ', v_nom, 'el banco dice que es ' || (sf->>'no_compra') || ', no una compra', v_tie, v_esp) || '.'
                         else '' end
                 || v_pre
                 -- (24-dic, tercera revisión) y lo último, lo que manda al botón: sus dos puntos van pegados a él
                 || case when v_des then case when v_suyo then ' Si era ese, únelo otra vez:' else ' Si es ese, únelo:' end else '' end,
        'elige', jsonb_build_array(jsonb_build_object('accion', 'gasto', 'datos', (v->'datos') - 'exacto',
                                                      'texto', v->>'texto',
                                                      'boton', case when v_des then 'Es ese gasto'
                                                                    when sf->>'por' = 'ya_registrado' then 'Es este cargo'
                                                                    else 'Sí, es este' end))
                 -- (23-dic, C-F44) «Es el que ya registré»: el gasto se une a AQUEL cargo (fn_bandeja_unir), sin mover el libro; si
                 -- aquel registro no dice lo mismo que el gasto, el botón lo corrige con lo del gasto (deshace y registra otra vez),
                 -- y lo dice antes (confirma)
                 || case when not v_des and sf->>'por' = 'ya_registrado' and e->'otro_registrado' ? 'movimiento'
                         then jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                                'boton', 'Es el que ya registré',
                                'une', jsonb_build_object('movimiento', e->'otro_registrado'->>'movimiento', 'recibo', e->'recibo'),
                                'op', case when coalesce((e->'otro_registrado'->>'igual')::boolean, false)
                                           then jsonb_build_object('une', true) else jsonb_build_object('corrige', 'registro') end,
                                'texto', case when coalesce((e->'otro_registrado'->>'igual')::boolean, false)
                                              then format('El gasto queda unido al cargo del %s que ya registraste. El libro no cambia.',
                                                          fn_bandeja_dia((e->'otro_registrado'->>'fecha')::date)) end,
                                'confirma', case when not coalesce((e->'otro_registrado'->>'igual')::boolean, false)
                                                 then format('Aquel registro no dice lo mismo que el gasto. Voy a deshacer el registro de ese '
                                                             'cargo y a registrarlo otra vez con lo del gasto (%s«%s»). Lo de antes queda '
                                                             'anulado y escrito.', coalesce((e->>'obra') || coalesce(', ' || fn_bandeja_co(e->>'co'), '') || ', ', ''),
                                                             fn_bandeja_cuenta_llana(e->>'cuenta'))
                                                      -- (23-dic, revisión) EL MES DE AQUEL REGISTRO YA ESTÁ CERRADO: lo deshecho y el registro
                                                      -- nuevo llevan la fecha del primer día abierto. Se dice antes de tocar, con las
                                                      -- mismas palabras que el aviso del gasto (fn_bandeja_en_banco)
                                                      || coalesce((select format(' El mes de ese cargo ya está cerrado: lo deshecho y el registro '
                                                                                 'nuevo quedan con fecha del %s, el primer día abierto.',
                                                                                 fn_bandeja_dia(min(pa.desde)))
                                                                     from movimientos_banco m2
                                                                     join asientos a2 on a2.id = m2.asiento_id
                                                                     join periodos pa on pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > a2.fecha_contable
                                                                    where m2.id::text = e->'otro_registrado'->>'movimiento'
                                                                      and not exists (select 1 from periodos pe
                                                                                       where pe.tipo = 'mes' and pe.estado = 'abierto'
                                                                                         and a2.fecha_contable between pe.desde and pe.hasta)
                                                                   having min(pa.desde) is not null), '') end)))
                         else '[]'::jsonb end);
    end if;
    v_raz := case sf->>'por'
               when 'otro_recibo' then 'No lo registro solo: ' || v_esp || '. Si es este gasto, toca «Así es» y te pido que escribas por qué.'
               when 'otro_recibo_tienda' then 'No lo registro solo: ' || v_tie || '. Si este cargo es de ese recibo, corrige su total en la app; si '
                                              'es este gasto, toca «Así es».'
               -- (24-dic) después de la compra (si el banco da el día) o después del cargo: cada una, con su verdad
               when 'fecha_despues' then case when sf ? 'compra' and (e->>'fecha')::date > (sf->>'compra')::date
                                              then format('No lo registro solo: el gasto tiene fecha del %s y el banco dice que la compra fue el %s.',
                                                          fn_bandeja_dia((e->>'fecha')::date), fn_bandeja_dia((sf->>'compra')::date))
                                              else format('No lo registro solo: el gasto tiene fecha del %s y el cargo es del %s, de antes.',
                                                          fn_bandeja_dia((e->>'fecha')::date), fn_bandeja_dia(m.fecha)) end
               when 'no_es_compra' then format('No lo registro solo: el banco dice que esto es %s, no una compra. Si así pagaste ese gasto, toca '
                                               '«Así es».', sf->>'no_compra')
               when 'sin_respaldo' then 'No lo registro solo: ' || v_nom || '. Si es la misma compra, toca «Así es».'
               when 'regla_borrador' then 'No lo registro solo: la regla de esa categoría está sin confirmar.'
               when 'zelle' then 'No lo registro solo: es un Zelle.'
               when 'otras_opciones' then 'No lo registro solo: el banco también lo ve como otra cosa (el pago a un proveedor): míralo en «Más opciones».'
               when 'mes_cerrado' then 'No lo registro solo: su mes ya está cerrado.'
               when 'conciliada' then 'No lo registro solo: su mes ya está conciliado.'
               when 'fue_duplicado' then 'No lo registro solo: este cargo se parecía a otro y dijiste que no era el mismo; confírmalo tú.'
               else case when not coalesce((select g.solo and g.solo_sin_foto from bandeja_config g where g.id = 1), false)
                         then 'No entró solo porque lo de «entra solo» está apagado.' end end;
    -- (24-dic) la primera razón manda; y si además el banco no nombra a ese comercio, también se dice
    if v_nom is not null and v_raz is not null and sf->>'por' <> 'sin_respaldo' then
      v_raz := v_raz || ' Además, ' || v_nom || '.';
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'accion', 'gasto', 'datos', v->'datos', 'texto', v->>'texto', 'porque', concat_ws(' ', v_lin, v_raz) || v_pre, 'fuente', 'app',
      'sin_foto', true));
  elsif v_n >= 2 then
    select jsonb_agg(jsonb_build_object(
             'accion', 'gasto',
             'datos', jsonb_strip_nulls(jsonb_build_object('cuenta', t.g->>'cuenta', 'proyecto_id', t.g->>'proyecto_id', 'co', t.g->>'co',
                                                           'recibo', t.g->'recibo', 'otros_recibos', v_oid)),
             'texto', fn_bandeja_sin_foto_validar(m.monto, jsonb_build_object('recibo', t.g->'recibo'), sf)->>'texto',
             -- (23-dic, revisión) LA CUENTA DE ESE GASTO NO LLEVA OBRA (la gasolina, un activo): su botón no nombra la obra ni el CO
             -- (lo que se registra no los lleva; como la tarjeta de un solo gasto). En su lugar, la nota del gasto, si la tiene
             'boton', concat_ws(' · ', fn_bandeja_cuenta_llana(t.g->>'cuenta'),
                                case when k.sob then '«' || nullif(left(btrim(coalesce(t.g->>'nota', '')), 40), '') || '»' else t.g->>'obra' end,
                                case when not k.sob then fn_bandeja_co(t.g->>'co') end,
                                fn_bandeja_dia((t.g->>'fecha')::date))) order by t.n)
      into v_el
      from jsonb_array_elements(sf->'estrictos') with ordinality as t(g, n)
      cross join lateral (select coalesce((select c2.regla_obra = 'prohibida' from cuentas c2 where c2.codigo = t.g->>'cuenta'), false) as sob) k
     where t.n <= 6;
    return jsonb_build_object(
      'fuente', 'app', 'sin_foto', true, 'pill', '¿Cuál es?', 'elige', v_el,
      'aviso', format('Anotaste en Operaciones %s gastos de %s esos días: %s. ¿Cuál es este cargo? (Si es el mismo anotado dos veces, '
                      'anula uno en Operaciones.)', case v_n when 2 then 'dos' when 3 then 'tres' else v_n::text end, v_usd,
                      (select string_agg(case when coalesce((select c2.regla_obra = 'prohibida' from cuentas c2 where c2.codigo = t.g->>'cuenta'), false)
                                              then format('%s de «%s» (%s)', case when t.n = 1 then 'uno' else 'otro' end,
                                                          fn_bandeja_cuenta_llana(t.g->>'cuenta'), fn_bandeja_dia((t.g->>'fecha')::date))
                                              else format('%s a %s (%s)', case when t.n = 1 then 'uno' else 'otro' end, t.g->>'obra',
                                                          fn_bandeja_dia((t.g->>'fecha')::date)) end,
                                         case when t.n = v_n then ' y ' else ', ' end order by t.n)
                         from jsonb_array_elements(sf->'estrictos') with ordinality as t(g, n)))
               -- (24-dic) y lo que hay que saber antes de elegir (lo que la puerta del banco va a nombrar)
               || case when coalesce(v_tie, v_esp) is not null
                       then ' Ojo: ' || concat_ws('; ', v_tie || ': si este cargo es de ese recibo, corrige su total en la app', v_esp) || '.' else '' end
               || v_pre);
  end if;
  -- ninguno cuadra: lo que se le parece, y por qué no se une
  x := sf->'cerca'->0;
  if x is null then
    return null;
  end if;
  v_lin := format('(%s%s)', coalesce(x->>'obra' || ', ', ''), fn_bandeja_dia((x->>'fecha')::date));
  if x->>'por' in ('forma', 'anulado', 'parte') then
    return jsonb_build_object('nota', case x->>'por'
      when 'anulado' then format('Había un gasto de %s en Operaciones por este monto %s, pero está anulado: no lo uso.', v_usd, v_lin)
      -- (24-dic, tercera revisión) «de ese comercio», solo si el banco lo nombra: aquí basta con que un nombre empiece por el otro
      when 'parte' then format('Ojo: anotaste en Operaciones un gasto %s %s %s, más que este cargo. Si este cargo es una '
                               'parte de él, no lo uno solo: regístralo con su obra.',
                               case when fn_bandeja_nombra(x->>'proveedor', m.desc_norm) then 'de ese comercio por'
                                    else 'de un comercio que se llama parecido, por' end,
                               fn_bandeja_usd((x->>'total')::numeric), v_lin)
      else format('Anotaste en Operaciones un gasto por este monto %s, pero dice que se pagó %s: no lo uno a este cargo. Si sí es este, '
                  'corrige su forma de pago en Operaciones.', v_lin,
                  case x->>'metodo_pago' when 'efectivo' then 'en efectivo' when 'cuenta_proveedor' then 'a la cuenta del proveedor'
                                         when 'credito' then 'con tarjeta de crédito, y este cargo es del banco'
                                         else 'desde el banco, y este cargo es de una tarjeta' end) end);
  end if;
  -- (con «ticket en la bandeja», solo si lo que espera en la lista de c3 son gastos sin foto: si espera un recibo con su foto al
  -- que le falta un dato, la tarjeta sigue diciendo lo de siempre)
  if v_mot = 'ticket_en_bandeja'
     and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array'
                                                         then m.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                  where t->>'codigo' is distinct from 'sin_foto') then
    return null;
  end if;
  -- (24-dic, tercera revisión) arreglado el gasto, el cargo cuadra con él y «se podrá registrar»: que entre solo depende además del
  -- nombre, de que sea una compra y de la casilla, y eso no se promete
  return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', 'Gasto de Operaciones',
    'aviso', case x->>'por'
      when 'otro_total' then format('Anotaste en Operaciones un gasto parecido %s por %s, y el banco cobró %s. Si es el mismo, corrige el '
                                    'total del gasto en Operaciones y este cargo se podrá registrar con su obra.', v_lin,
                                    fn_bandeja_usd((x->>'total')::numeric), v_usd)
      when 'tarjeta' then format('Anotaste en Operaciones un gasto por este monto %s, pero dice que se pagó con la tarjeta ····%s, que es de '
                                 'otra cuenta (o no está dada de alta): corrígelo en el gasto y este cargo se podrá registrar con su obra.', v_lin,
                                 right(regexp_replace(coalesce(x->>'ultimos4', ''), '[^0-9]', '', 'g'), 4))
      when 'sin_obra' then format('Anotaste en Operaciones un gasto por este monto (%s%s), pero sin obra: ponle su obra allí y este cargo '
                                  'se podrá registrar con ella.', fn_bandeja_dia((x->>'fecha')::date), coalesce(', «' || left(x->>'nota', 60) || '»', ''))
      else format('Anotaste en Operaciones un gasto por este monto %s, pero su categoría (%s) no dice a qué cuenta va: corrígela en el '
                  'gasto y este cargo se podrá registrar con su obra.', v_lin, coalesce('«' || (x->>'categoria') || '»', 'no tiene')) end);
end $$;
revoke execute on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) is 'c17: (C-F43) la tarjeta de un cargo que cuadra (o casi) con un gasto de Operaciones sin foto: la recomendación «gasto» con su recibo, su obra y su CO (y por qué no entró solo), la pregunta con un botón por gasto si cuadran varios o si ese registro se deshizo, el aviso de lo que se le parece y no se une, {nota} si solo es algo que decir, o nulo. Con lo de ese cargo ya calculado (fn_bandeja_sin_foto_de) no hace las cuentas otra vez; sin ello, las hace para su cargo. No escribe nada. (Cierre de la revisión del 23-dic) La pregunta con un botón por gasto no nombra la obra ni el CO si la cuenta de ese gasto no los lleva (el botón lleva su nota); y la confirmación de «Es el que ya registré» dice con qué fecha quedan lo deshecho y el registro nuevo si el mes de aquel registro ya cerró.';

-- ---------------------------------------------------------------------
-- 7c. (23-dic-2026, C-F44) EL GASTO DE OPERACIONES SIN FOTO CUYO CARGO YA
--     ESTABA REGISTRADO. El caso de arriba (7b) une el gasto con un cargo
--     PENDIENTE: el cargo entra con la obra, el CO y la cuenta del gasto.
--     Este es el otro orden: el cargo ya está en el libro (se registró a
--     mano antes de anotar el gasto, o entró por una regla de comercio) y
--     el gasto se anota después. Nada los unía: el gasto esperaba su foto
--     para siempre y, si la foto llegaba, entraba al libro otra vez: la
--     compra dos veces hasta contestar «Llegó su recibo».
--     Ahora se UNEN SIN MOVER EL LIBRO: el enlace es una fila de la tabla
--     de c3 (puente_en_banco), que solo escribe la puerta del banco
--     (fn_banco_casar_con con {recibo, une | separa | no | quita_no}); con
--     ella c3 dice del gasto «ya está en el libro por el cargo de su banco»
--     y la foto, cuando llegue, queda de comprobante. El enlace vale
--     mientras su fila no esté soltada y el asiento del cargo siga vivo.
--     Una unión NO es un registro de la Bandeja (no escribe
--     bandeja_hechos): sus renglones los arma fn_bandeja_leer con la tabla.
--
-- LA REGLA (fn_bandeja_en_banco; no escribe nada):
--   · GASTOS: los mismos del caso de arriba (sin foto, c3 dice que espera
--     su foto, obra dada de alta, categoría con cuenta, ni en efectivo ni a
--     cuenta de un proveedor, sin asiento propio y sin enlace vivo).
--   · CARGOS: ya registrados a mano (casado / clasificado), del corte para
--     acá, con su asiento vivo, sin enlace en el asiento ni en la tabla.
--   · PAR: el mismo monto al centavo, la ventana de días y la condición de
--     la cuenta del caso de arriba, y sin un «no» vivo del dueño. De cada
--     par, c3 dice si el registro DICE LO MISMO que el gasto
--     (fn_puentes_en_banco_igual: una sola línea por ese monto, a la cuenta
--     de su categoría, con su obra y su CO; en una cuenta que no lleva
--     obra, sin obra ni CO es lo mismo).
--   · SE UNE SOLO (unir) si TODO: un solo par de cada lado; dice lo mismo;
--     el gasto no cuadra además con un cargo PENDIENTE; su fecha no es
--     posterior a la del cargo; el mes del cargo está abierto y su cuenta
--     no está conciliada hasta ese día; y lo de «entra solo» y su casilla
--     de los gastos sin foto están encendidos.
--   · SI NO, UN AVISO POR GASTO (avisos), con el primer motivo que aplique:
--     cargo_pendiente (sin aviso aquí: se pregunta en la tarjeta de ese
--     cargo, un solo sitio por gasto); dos_cargos / dos_gastos; otra_obra,
--     otro_co, otra_cuenta, partido (qué difiere); fecha_despues,
--     mes_cerrado, conciliada, apagado (iguales, pero no se unen solos).
-- Devuelve {unir: [{recibo, movimiento, asiento, fecha, monto, descripcion,
-- obra, texto}], avisos: [{recibo, por, texto, candidatos: [{movimiento,
-- fecha, descripcion, numero, igual, difs, registrado: {obra, co, cuenta},
-- gasto: {obra, co, cuenta}}], botones: [{boton, op, movimientos, confirma,
-- pide_motivo}]}]}. Cada botón lleva lo que hay que mandar a
-- fn_bandeja_unir (op), a qué cargos, y lo que se le dice a Edgar antes
-- (confirma; con pide_motivo, escribe su porqué). p: {recibos: [...],
-- movimientos: [...]} limita lo que se DEVUELVE a esos gastos y a esos
-- cargos (las pruebas, que corren también sobre datos de verdad, miran solo
-- lo suyo); los pares se cuentan siempre entre todos.
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_en_banco(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_nada   constant jsonb := jsonb_build_object('unir', '[]'::jsonb, 'avisos', '[]'::jsonb);
  c_no     constant text := 'No los uno, ni solo ni te lo pregunto otra vez. El gasto sigue esperando su foto. Escribe por qué.';
  cfg      bandeja_config;
  v_enc    boolean;
  v_corte  date;
  v_rs     jsonb := case when jsonb_typeof(p->'recibos') = 'array' then p->'recibos' end;
  v_ms     jsonb := case when jsonb_typeof(p->'movimientos') = 'array' then p->'movimientos' end;
  v_unir   jsonb := '[]'::jsonb;
  v_av     jsonb := '[]'::jsonb;
  e        record;
  c0       jsonb;
  x        jsonb;
  v_n      int;
  v_por    text;
  v_g      text;
  v_p      text;
  v_txt    text;
  v_bot    jsonb;
  v_fo     text;
  v_fc     text;
  v_fk     text;
  v_corr   jsonb;
  v_gasto  jsonb;
  v_si     jsonb;
  v_nob    jsonb;
  v_todos  jsonb;
  v_cf     text;
  v_nom    text;
  c_cerr   constant text := ' El mes de ese cargo ya está cerrado: lo deshecho y el registro nuevo quedan con fecha del %s, el primer '
                            'día abierto.';
begin
  perform fn_bandeja_exigir_dueno();
  if to_regclass('public.puente_en_banco') is null
     or to_regprocedure('public.fn_puentes_en_banco_igual(bigint,uuid)') is null then
    return c_nada;
  end if;
  -- (lo barato primero: sin ningún gasto que espere su foto, no hay nada que mirar)
  if not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'sin_foto') then
    return c_nada;
  end if;
  select * into cfg from bandeja_config where id = 1;
  v_enc := coalesce(cfg.solo, false) and coalesce(cfg.solo_sin_foto, false);
  v_corte := coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01');
  for e in
    with gastos as materialized (
           select r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
                  p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, nullif(btrim(r.proveedor), '') as proveedor,
                  lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
                  nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') as u4
             from recibos r
             join puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
             join proyectos p on p.id = btrim(r.proyecto_id)
             join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
             join cuentas kc on kc.codigo = mc.cuenta
            where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
              and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
              and kc.activa and kc.imputable
              and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))
              and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
              and not exists (select 1 from asientos a
                               where a.origen_tabla = 'recibos' and a.origen_id = r.id::text and a.camino not in ('reverso', 'reverso_automatico')
                                 and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
              and not exists (select 1 from asientos a
                               where a.procedencia ? 'recibos_sin_foto'
                                 and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', r.id))
                                 and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                                 and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
              and not exists (select 1 from puente_en_banco u
                                join asientos a on a.id = u.asiento_id
                               where u.recibo_id = r.id and u.suelto_el is null and u.origen <> 'no'
                                 and a.camino not in ('reverso', 'reverso_automatico')
                                 and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))),
         -- LOS CARGOS YA REGISTRADOS a mano, de esos montos: con su asiento vivo y sin enlace (ni en el asiento ni en la tabla; la
         -- fila sin soltar de un gasto que se anuló o ya no existe no cuenta: la puerta la suelta al unir)
         cargos as materialized (
           select m2.id, m2.cuenta, m2.fecha, m2.fecha_transaccion, m2.monto, m2.descripcion, m2.desc_norm, m2.memo, m2.tipo_banco, m2.cheque,
                  m2.asiento_id, a2.numero, a2.fecha_contable, k2.tipo
             from movimientos_banco m2
             join cuentas k2 on k2.codigo = m2.cuenta
             join asientos a2 on a2.id = m2.asiento_id
            where m2.estado = 'casado' and m2.casado_clase = 'clasificado' and m2.monto < 0 and m2.fecha >= v_corte
              and m2.monto in (select -g.total from gastos g)
              and a2.camino not in ('reverso', 'reverso_automatico')
              and not exists (select 1 from asientos z where z.reversa_a = a2.id and z.camino = 'reverso')
              and not (a2.procedencia ? 'recibos_sin_foto')
              and not exists (select 1 from puente_en_banco u
                                join recibos ru on ru.id = u.recibo_id
                               where u.asiento_id = a2.id and u.suelto_el is null and u.origen <> 'no'
                                 and ru.estado is distinct from 'anulado')),
         -- (y los PENDIENTES de esos montos: el gasto que cuadra además con uno se pregunta en la tarjeta de ese cargo)
         pend as materialized (
           select mp.id, mp.cuenta, mp.fecha, mp.fecha_transaccion, mp.monto, kp.tipo
             from movimientos_banco mp
             join cuentas kp on kp.codigo = mp.cuenta
            where mp.estado = 'pendiente' and mp.monto < 0
              and mp.monto in (select -g.total from gastos g)),
         pares as materialized (
           select g.*, c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.descripcion, c.desc_norm, c.memo, c.tipo_banco, c.cheque,
                  c.asiento_id, c.numero, c.fecha_contable, c.cuenta as mov_cuenta
             from gastos g
             join cargos c
               on -g.total = c.monto
              and g.fecha between (case when c.fecha_transaccion is not null then least(c.fecha_transaccion, c.fecha) - 3 else c.fecha - 7 end)
                              and c.fecha + 3
              and case when g.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)
                       when g.metodo = 'credito' then c.tipo = 'pasivo'
                       when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                       else true end
            where not exists (select 1 from puente_en_banco n
                               where n.origen = 'no' and n.suelto_el is null and n.recibo_id = g.id and n.movimiento_id = c.id)),
         marc as materialized (
           select q.*, count(*) over (partition by q.id) as n_cargos, count(*) over (partition by q.mov) as n_gastos,
                  fn_puentes_en_banco_igual(q.id, q.asiento_id) as ig,
                  -- (24-dic) EL MISMO RESPALDO QUE EL CARGO PENDIENTE (7b): que el banco nombre al proveedor del gasto, que sea una
                  -- compra, y de qué día
                  fn_bandeja_nombra(q.proveedor, q.desc_norm) as nombra,
                  fn_bandeja_no_compra(q.desc_norm, q.memo, -q.total, q.tipo_banco, q.cheque) as no_compra,
                  fn_bandeja_dia_compra(q.mov_fecha, q.mov_ftx, q.memo, q.descripcion) as compra,
                  exists (select 1 from periodos pe
                           where pe.tipo = 'mes' and pe.estado = 'abierto' and q.fecha_contable between pe.desde and pe.hasta) as mes_abierto,
                  exists (select 1 from conciliaciones cc
                           where cc.cuenta = q.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= q.mov_fecha) as conciliada,
                  -- (23-dic, revisión) con el mes de ese registro cerrado: el primer día abierto (la fecha que llevarían su
                  -- reverso y el registro nuevo, si se corrige)
                  (select min(pa.desde) from periodos pa
                    where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > q.fecha_contable) as abre
             from pares q)
    select z.id, z.total, z.fecha, z.proyecto_id, z.obra, z.co, z.cuenta, z.proveedor,
           exists (select 1 from pend y
                    where y.monto = -z.total
                      and z.fecha between (case when y.fecha_transaccion is not null then least(y.fecha_transaccion, y.fecha) - 3 else y.fecha - 7 end)
                                      and y.fecha + 3
                      and case when z.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = z.u4 and t.activa and t.cuenta = y.cuenta)
                               when z.metodo = 'credito' then y.tipo = 'pasivo'
                               when z.metodo in ('debito', 'zelle') then y.tipo = 'activo'
                               else true end
                      and not exists (select 1 from puente_en_banco n
                                       where n.origen = 'no' and n.suelto_el is null and n.recibo_id = z.id and n.movimiento_id = y.id)) as pendiente,
           z.cands
      from (select q.id, q.total, q.fecha, q.proyecto_id, q.obra, q.co, q.cuenta, q.proveedor, q.dice_u4, q.u4, q.metodo,
                   jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                               'movimiento', q.mov, 'fecha', q.mov_fecha, 'descripcion', q.descripcion, 'numero', q.numero,
                               'asiento', q.asiento_id, 'monto', -q.total, 'igual', coalesce((q.ig->>'igual')::boolean, false),
                               'difs', coalesce(q.ig->'difs', '[]'::jsonb), 'n_gastos', q.n_gastos, 'mes_abierto', q.mes_abierto,
                               'conciliada', q.conciliada, 'abre', case when not q.mes_abierto then q.abre end,
                               'nombra', q.nombra, 'no_compra', q.no_compra, 'compra', q.compra,
                               'gasto', jsonb_strip_nulls(jsonb_build_object('obra', q.obra, 'co', q.co, 'cuenta', q.cuenta)),
                               'registrado', jsonb_strip_nulls(jsonb_build_object(
                                               'obra', (select pr.nombre from proyectos pr where pr.id = q.ig->'linea'->>'proyecto_id'),
                                               'proyecto_id', q.ig->'linea'->>'proyecto_id', 'co', q.ig->'linea'->>'co',
                                               'cuenta', q.ig->'linea'->>'cuenta'))))
                             order by q.mov_fecha, q.mov) as cands
              from marc q
             group by q.id, q.total, q.fecha, q.proyecto_id, q.obra, q.co, q.cuenta, q.proveedor, q.dice_u4, q.u4, q.metodo) z
     order by z.fecha, z.id
  loop
    -- 1. cuadra además con un cargo PENDIENTE: se pregunta allí, en la tarjeta de ese cargo
    continue when e.pendiente;
    -- (el alcance: solo lo pedido)
    continue when v_rs is not null and not (v_rs @> to_jsonb(e.id) or v_rs ? e.id::text);
    continue when v_ms is not null and not exists (select 1 from jsonb_array_elements(e.cands) t where v_ms ? (t->>'movimiento'));
    v_n := jsonb_array_length(e.cands);
    c0 := e.cands->0;
    v_por := case
      when v_n > 1 then 'dos_cargos'
      when (c0->>'n_gastos')::int > 1 then 'dos_gastos'
      when not (c0->>'igual')::boolean
        then case when c0->'difs' ? 'partido' then 'partido' when c0->'difs' ? 'cuenta' then 'otra_cuenta'
                  when c0->'difs' ? 'obra' then 'otra_obra' else 'otro_co' end
      -- (24-dic) las mismas razones, en el mismo orden, que las del cargo pendiente
      when e.fecha > (c0->>'fecha')::date or e.fecha > (c0->>'compra')::date + 1 then 'fecha_despues'
      when c0 ? 'no_compra' then 'no_es_compra'
      when not coalesce((c0->>'nombra')::boolean, false) then 'sin_respaldo'
      when not (c0->>'mes_abierto')::boolean then 'mes_cerrado'
      when (c0->>'conciliada')::boolean then 'conciliada'
      when not v_enc then 'apagado' end;
    if v_por is null then
      v_unir := v_unir || jsonb_build_object(
        'recibo', e.id, 'movimiento', c0->>'movimiento', 'asiento', c0->>'asiento', 'fecha', c0->>'fecha', 'monto', -e.total,
        'descripcion', c0->>'descripcion', 'obra', e.obra,
        'texto', format('Gasto%s que anotaste en Operaciones el %s (%s): es el cargo del %s que ya estaba registrado. No moví el libro; '
                        'si subes su foto queda como comprobante.', coalesce(' de ' || e.proveedor, ''), fn_bandeja_dia(e.fecha), e.obra,
                        fn_bandeja_dia((c0->>'fecha')::date)));
      continue;
    end if;
    v_g := format('El gasto%s por %s que anotaste en Operaciones el %s (%s)', coalesce(' de ' || e.proveedor, ''), fn_bandeja_usd(e.total),
                  fn_bandeja_dia(e.fecha), e.obra);
    v_p := format(' parece el cargo del %s que ya registraste', fn_bandeja_dia((c0->>'fecha')::date));
    -- (24-dic) LOS DOS NOMBRES, si no se puede asegurar que sean el mismo (la misma frase que la tarjeta del cargo), y qué es el cargo
    -- si no es una compra: con el primer motivo que sea, se dice
    v_nom := concat_ws('; ',
               case when v_por <> 'dos_cargos' and not coalesce((c0->>'nombra')::boolean, false)
                    then case when e.proveedor is null then format('el gasto no dice en qué comercio fue, y el banco escribe «%s»', btrim(coalesce(c0->>'descripcion', '')))
                              else format('el gasto dice «%s» y el banco escribe «%s», y no puedo asegurar que sea el mismo comercio',
                                          left(e.proveedor, 60), btrim(coalesce(c0->>'descripcion', ''))) end end,
               case when v_por <> 'dos_cargos' and c0 ? 'no_compra' then format('el banco dice que ese cargo es %s, no una compra', c0->>'no_compra') end);
    -- (los botones de siempre, de UN candidato)
    v_si := jsonb_build_object('boton', 'Sí, es este', 'op', jsonb_build_object('une', true),
                               'movimientos', jsonb_build_array(c0->>'movimiento'));
    v_todos := (select jsonb_agg(t->>'movimiento') from jsonb_array_elements(e.cands) t);
    v_nob := jsonb_build_object('boton', 'Son dos compras', 'op', jsonb_build_object('no', true), 'movimientos', v_todos,
                                'pide_motivo', true, 'confirma', c_no);
    v_cf := format('Voy a deshacer el registro de ese cargo y a registrarlo otra vez con lo del gasto (%s, «%s»). Lo de antes queda '
                   'anulado y escrito.', e.obra || coalesce(', ' || fn_bandeja_co(e.co), ''), fn_bandeja_cuenta_llana(e.cuenta));
    -- (23-dic, revisión) CON EL MES DE ESE CARGO CERRADO, lo deshecho y el registro nuevo llevan la fecha del primer día abierto:
    -- se dice antes de tocar (antes la confirmación no lo decía)
    v_corr := jsonb_build_object(
      'boton', 'Vale lo del gasto: corrige el registro', 'op', jsonb_build_object('corrige', 'registro'),
      'movimientos', jsonb_build_array(c0->>'movimiento'),
      'confirma', v_cf || case when c0->>'abre' is not null then format(c_cerr, fn_bandeja_dia((c0->>'abre')::date)) else '' end);
    -- (lo que difiere, dicho: la obra, el CO, la cuenta)
    v_fo := case when c0->'registrado'->>'obra' is null then format('el gasto dice %s y el registro no tiene obra', e.obra)
                 else format('el gasto dice %s y el registro dice %s', e.obra, c0->'registrado'->>'obra') end;
    v_fc := case when e.co is null then format('el gasto no tiene CO y el registro dice el %s', fn_bandeja_co(c0->'registrado'->>'co'))
                 when c0->'registrado'->>'co' is null then format('el gasto dice el %s y el registro no tiene CO', fn_bandeja_co(e.co))
                 else format('el gasto dice el %s y el registro dice el %s', fn_bandeja_co(e.co), fn_bandeja_co(c0->'registrado'->>'co')) end;
    v_fk := format('el gasto es de «%s» y el registro fue a «%s»', fn_bandeja_cuenta_llana(e.cuenta),
                   fn_bandeja_cuenta_llana(c0->'registrado'->>'cuenta'));
    -- («cambia el gasto»: solo si lo único que difiere es la obra o el CO, y el registro tiene una obra dada de alta)
    v_gasto := case when v_por in ('otra_obra', 'otro_co') and c0->'registrado'->>'obra' is not null
                         and lower(c0->'registrado'->>'proyecto_id') not in ('sin_asignar', 'sin asignar')
                    then jsonb_build_object(
                           'boton', 'Vale lo registrado: cambia el gasto', 'op', jsonb_build_object('corrige', 'gasto'),
                           'movimientos', jsonb_build_array(c0->>'movimiento'),
                           'confirma', concat_ws(' y ',
                                         case when c0->'difs' ? 'obra'
                                              then format('Voy a cambiar la obra del gasto en Operaciones a %s', c0->'registrado'->>'obra') end,
                                         case when c0->'difs' ? 'co'
                                              then case when c0->'difs' ? 'obra' then '' else 'Voy ' end
                                                   || case when c0->'registrado'->>'co' is null then 'a quitarle el CO'
                                                           else format('a ponerle el %s', fn_bandeja_co(c0->'registrado'->>'co')) end
                                                   || case when c0->'difs' ? 'obra' then '' else ' al gasto en Operaciones' end end)
                                       || '. El libro no se toca.') end;
    if v_por = 'dos_cargos' then
      v_txt := v_g || format(' cuadra con %s cargos que ya registraste (%s). ¿Cuál es?',
                             case v_n when 2 then 'dos' when 3 then 'tres' else v_n::text end,
                             (select string_agg('el del ' || fn_bandeja_dia((t.c->>'fecha')::date),
                                                case when t.n = v_n then ' y ' else ', ' end order by t.n)
                                from jsonb_array_elements(e.cands) with ordinality as t(c, n)));
      -- (un botón por cargo: su día y cómo lo escribe el banco; si dos se llaman igual, «1.º» y «2.º», por su orden)
      select jsonb_agg(case when (q.c->>'igual')::boolean
                            then jsonb_build_object('boton', q.et, 'op', jsonb_build_object('une', true),
                                                    'movimientos', jsonb_build_array(q.c->>'movimiento'))
                            else jsonb_build_object('boton', q.et || ' (corrige su registro)',
                                                    'op', jsonb_build_object('corrige', 'registro'),
                                                    'movimientos', jsonb_build_array(q.c->>'movimiento'),
                                                    'confirma', v_cf || case when q.c->>'abre' is not null
                                                                             then format(c_cerr, fn_bandeja_dia((q.c->>'abre')::date))
                                                                             else '' end) end order by q.n)
        into v_bot
        from (select t.c, t.n,
                     w.et || case when count(*) over (partition by w.et) > 1
                                  then format(' · %s.º', row_number() over (partition by w.et order by t.n)) else '' end as et
                from jsonb_array_elements(e.cands) with ordinality as t(c, n)
               cross join lateral (select format('El del %s · %s', fn_bandeja_dia((t.c->>'fecha')::date),
                                                 btrim(left(coalesce(t.c->>'descripcion', ''), 22))) as et) w
               where t.n <= 4) q;
      v_bot := v_bot || (v_nob || jsonb_build_object('boton', 'Ninguno: son otras compras'));
    elsif v_por = 'dos_gastos' then
      v_txt := v_g || v_p || ', y anotaste otro gasto por ese monto que también cuadra con él. ¿Es este?';
      v_bot := jsonb_build_array(case when (c0->>'igual')::boolean then v_si else v_corr end, v_nob);
    elsif v_por = 'partido' then
      v_txt := v_g || v_p || ', pero ese registro está repartido entre varias obras o cuentas.';
      v_bot := jsonb_build_array(v_corr, v_nob);
    elsif v_por = 'otra_cuenta' then
      v_txt := v_g || v_p || ', pero ' || v_fk
               || case when c0->'difs' ? 'obra' then '; además, ' || v_fo when c0->'difs' ? 'co' then '; además, ' || v_fc else '' end || '.';
      v_bot := jsonb_build_array(v_corr, v_nob);
    elsif v_por = 'otra_obra' then
      v_txt := v_g || v_p || ', pero ' || v_fo || case when c0->'difs' ? 'co' then '; además, ' || v_fc else '' end || '.';
      v_bot := jsonb_build_array(v_corr) || coalesce(jsonb_build_array(v_gasto), '[]'::jsonb) || jsonb_build_array(v_nob);
    elsif v_por = 'otro_co' then
      v_txt := v_g || v_p || ', pero ' || v_fc || '.';
      v_bot := jsonb_build_array(v_corr) || coalesce(jsonb_build_array(v_gasto), '[]'::jsonb) || jsonb_build_array(v_nob);
    else
      v_txt := v_g || v_p
               || case v_por when 'mes_cerrado' then ' (su mes ya está cerrado: unirlo no mueve el libro)'
                             when 'conciliada' then ' (esa cuenta ya está conciliada: unirlo no mueve el libro)'
                             when 'fecha_despues' then case when c0 ? 'compra' and e.fecha > (c0->>'compra')::date
                                                              then format(' (el gasto tiene fecha del %s y el banco dice que la compra fue el %s)',
                                                                          fn_bandeja_dia(e.fecha), fn_bandeja_dia((c0->>'compra')::date))
                                                            else ' (el gasto tiene fecha posterior al cargo)' end
                             else '' end
               || case when v_por in ('no_es_compra', 'sin_respaldo') then ', pero ' || v_nom || '. ¿Es la misma compra?' else '. ¿Es este?' end;
      v_bot := jsonb_build_array(v_si, v_nob);
    end if;
    -- (24-dic) con otro motivo por delante, los dos nombres se dicen igual
    if v_por not in ('no_es_compra', 'sin_respaldo') and v_nom <> '' then
      v_txt := v_txt || ' Ojo: ' || v_nom || '.';
    end if;
    v_av := v_av || jsonb_strip_nulls(jsonb_build_object(
      'recibo', e.id, 'por', v_por, 'texto', v_txt, 'fecha', e.fecha, 'total', e.total, 'proveedor', e.proveedor, 'obra', e.obra,
      'candidatos', (select jsonb_agg(t - 'n_gastos' - 'mes_abierto' - 'conciliada' - 'asiento' - 'monto' - 'abre' - 'nombra' - 'no_compra' - 'compra') from jsonb_array_elements(e.cands) t),
      'botones', v_bot));
  end loop;
  return jsonb_build_object('unir', v_unir, 'avisos', v_av);
end $$;
revoke execute on function public.fn_bandeja_en_banco(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_en_banco(jsonb) to authenticated;
comment on function public.fn_bandeja_en_banco(jsonb) is 'c17: (C-F44) LA REGLA del gasto de Operaciones sin foto cuyo cargo YA estaba registrado, calculada en el momento: {unir (los pares que se unen solos: un solo par, dicen lo mismo, el banco nombra al proveedor del gasto, es una compra, el gasto no es de después, mes abierto, sin conciliar y «entra solo» encendido), avisos (uno por gasto, con su motivo, su texto, sus candidatos y sus botones)}. p {recibos, movimientos} limita lo que devuelve. Solo lee.';

-- LO QUE EDGAR CONTESTA DE UN GASTO Y SU CARGO YA REGISTRADO (fn_bandeja_unir):
-- los botones de los avisos de fn_bandeja_en_banco y los de los renglones
-- de una unión («Separar», «Quitar»). p_op lleva UNA de estas llaves:
--   {"une": true}                    «Sí, es este»: los une (toque del dueño).
--                                    No mueve el libro: vale también en un
--                                    mes cerrado o en una cuenta conciliada.
--   {"separa": true, "motivo": "…"}  «Separar» una unión: la suelta, queda
--                                    dicho que son dos compras, y el gasto
--                                    vuelve a esperar su foto (con su foto
--                                    ya subida y completo, entra al libro
--                                    AHORA como otra compra: gasto.entro).
--   {"no": true, "motivo": "…"}      «Son dos compras»: no se unen, ni solos
--                                    ni se pregunta otra vez.
--   {"quita_no": true}               «Quitar» ese «no».
--   {"corrige": "registro"}          «Vale lo del gasto»: deshace el registro
--                                    del cargo (como «Deshacer»: reverso, con
--                                    su motivo; lo de «entra solo» de ese
--                                    comercio NO se toca) y lo registra otra
--                                    vez con su gasto, por la puerta de
--                                    siempre (C-F43). Si lo segundo no se
--                                    puede, no se hace NADA (todo o nada).
--   {"corrige": "gasto"}             «Vale lo registrado»: le pone al gasto,
--                                    en Operaciones, la obra y el CO del
--                                    registro (solo si eso es lo único que
--                                    difiere y el registro tiene una obra
--                                    dada de alta) y los une. El libro no
--                                    se toca.
-- Todo pasa por las puertas del banco (fn_banco_casar_con con {recibo, une
-- | separa | no | quita_no}; fn_bandeja_deshacer y fn_bandeja_hacer para
-- «corrige el registro»): esta función no escribe el enlace ni el libro, y
-- una unión no deja fila en bandeja_hechos. Lo que la regla no deja (el
-- cargo ya no está registrado, el gasto ya está unido a otro, el mes
-- cerrado no deja deshacer…) NO es un error: devuelve {hecho: false,
-- por_que} y no cambia nada. Devuelve {hecho: true, que, movimiento_id,
-- recibo, texto, gasto: {estado, codigo, entro} (al separar), asiento}.
create or replace function public.fn_bandeja_unir(p_mov uuid, p_recibo bigint, p_op jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  c_regla  constant text := '^(MX[0-9A-Z]+|22023|22007|23514)$';
  op       jsonb := case when jsonb_typeof(p_op) = 'object' then p_op else '{}'::jsonb end;
  v_quien  uuid;
  v_mot    text := nullif(btrim(coalesce(op->>'motivo', '')), '');
  v_que    text;
  v_n      int;
  m        movimientos_banco;
  h        bandeja_hechos;
  v_res    jsonb;
  v_ig     jsonb;
  v_txt    text;
  v_obra   text;
  v_por    text;
  v_cod    text;
  v_num    text;
  v_otro   uuid;
begin
  v_quien := fn_bandeja_quien();
  if p_mov is null or p_recibo is null then
    raise exception using errcode = '22023', message = 'Falta el gasto o el cargo.';
  end if;
  select count(*), min(k) into v_n, v_que from jsonb_object_keys(op) k where k in ('une', 'separa', 'no', 'quita_no', 'corrige');
  if v_n <> 1
     or (v_que <> 'corrige' and op->v_que is distinct from 'true'::jsonb)
     or (v_que = 'corrige' and coalesce(op->>'corrige', '') not in ('registro', 'gasto')) then
    raise exception using errcode = '22023', message = 'Di UNA cosa: unir, separar, que son dos compras, quitar eso, o qué se corrige.';
  end if;
  if v_que = 'corrige' then
    v_que := 'corrige_' || (op->>'corrige');
  end if;
  if v_que in ('separa', 'no') and coalesce(length(v_mot), 0) < 3 then
    return jsonb_build_object('hecho', false, 'movimiento_id', p_mov, 'recibo', p_recibo, 'pide_motivo', true,
                              'por_que', 'Escribe por qué no son la misma compra (queda escrito).');
  end if;
  -- (el mismo candado de «Así es» y de «Deshacer»: dos toques a la vez sobre el mismo cargo, uno detrás del otro)
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_mov::text));
  begin
    if v_que = 'une' then
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
      v_txt := 'Unido: el gasto queda con el cargo que ya estaba registrado. El libro no cambió.';
    elsif v_que = 'separa' then
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'separa', true), v_mot);
      v_txt := case when coalesce((v_res->'gasto'->>'entro')::boolean, false) then 'Separado: el gasto entró al libro como otra compra.'
                    when v_res->'gasto'->>'codigo' = 'sin_foto' then 'Separado: el gasto espera su foto.'
                    else 'Separado: el gasto vuelve a esperar (le falta algo para entrar al libro: míralo en Operaciones).' end;
    elsif v_que = 'no' then
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'no', true), v_mot);
      v_txt := 'Anotado: son dos compras. No los uno ni te lo pregunto otra vez.';
    elsif v_que = 'quita_no' then
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'quita_no', true), null);
      v_txt := 'Quitado: ya no está dicho que son dos compras.';
    else
      select * into m from movimientos_banco where id = p_mov;
      if m.id is null or m.estado <> 'casado' or m.casado_clase is distinct from 'clasificado' or m.asiento_id is null then
        raise exception using errcode = 'MX008', message = 'Ese cargo ya no está registrado como estaba: míralo otra vez.';
      end if;
      v_ig := fn_puentes_en_banco_igual(p_recibo, m.asiento_id);
      if v_ig is null then
        raise exception using errcode = 'MX008', message = 'Ese gasto de Operaciones ya no existe.';
      end if;
      if v_que = 'corrige_registro' then
        if coalesce((v_ig->>'igual')::boolean, false) then
          -- (ya dicen lo mismo: no hay nada que corregir, se unen)
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
          v_txt := 'Unido: el gasto y el registro ya decían lo mismo. El libro no cambió.';
        else
          v_mot := coalesce(v_mot, 'Lo corrijo con lo que dice su gasto de Operaciones');
          select x.* into h from bandeja_hechos x
           where x.movimiento_id = m.id and x.deshecho_el is null and x.asiento_id = m.asiento_id
           order by x.el desc limit 1;
          if h.id is not null then
            perform fn_bandeja_deshacer(h.id, v_mot, jsonb_build_object('deja_solo', false));
          else
            perform fn_banco_descasar(m.id, v_mot);
          end if;
          v_res := fn_bandeja_hacer(m.id, 'gasto', jsonb_build_object('recibo', p_recibo), jsonb_build_object('fuente', 'recomendacion'));
          if not coalesce((v_res->>'hecho')::boolean, false) then
            -- (todo o nada: lo deshecho se queda como estaba)
            raise exception using errcode = 'MX008',
              message = 'No pude registrarlo otra vez con lo del gasto, así que no cambié nada. '
                        || coalesce(v_res->>'por_que', 'Mira ese cargo en Banco.');
          end if;
          select p.nombre into v_obra from recibos r join proyectos p on p.id = btrim(r.proyecto_id) where r.id = p_recibo;
          v_txt := format('Corregido: el cargo quedó registrado con lo del gasto (%s, «%s»). Lo de antes quedó anulado y escrito.',
                          coalesce(v_obra, 'su obra'), fn_bandeja_cuenta_llana(v_ig->>'cuenta_gasto'));
        end if;
      else
        if coalesce((v_ig->>'igual')::boolean, false) then
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
          v_txt := 'Unido: el gasto y el registro ya decían lo mismo. El libro no cambió.';
        else
          if exists (select 1 from jsonb_array_elements_text(coalesce(v_ig->'difs', '[]'::jsonb)) t where t not in ('obra', 'co'))
             or jsonb_array_length(coalesce(v_ig->'difs', '[]'::jsonb)) = 0 then
            raise exception using errcode = 'MX008',
              message = 'El gasto y el registro de ese cargo no difieren solo en la obra: el gasto no se cambia desde aquí. Corrige el '
                        'registro, o di que son dos compras.';
          end if;
          select p.nombre into v_obra from proyectos p
           where p.id = v_ig->'linea'->>'proyecto_id' and lower(btrim(p.id)) not in ('sin_asignar', 'sin asignar');
          if v_obra is null then
            raise exception using errcode = 'MX008',
              message = 'El registro de ese cargo no tiene una obra dada de alta: no hay con qué cambiar el gasto. Corrige el registro, '
                        'o di que son dos compras.';
          end if;
          -- (el gasto es de Operaciones: lo cambia el dueño, con su permiso de siempre sobre los recibos; el libro no se toca)
          update recibos set proyecto_id = v_ig->'linea'->>'proyecto_id', co = nullif(btrim(coalesce(v_ig->'linea'->>'co', '')), '')
           where id = p_recibo;
          if not found then
            raise exception using errcode = 'MX008', message = 'Ese gasto de Operaciones ya no existe.';
          end if;
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
          v_txt := format('Cambiado: el gasto ahora dice %s%s y quedó unido a su cargo. El libro no cambió.', v_obra,
                          coalesce(', ' || fn_bandeja_co(v_ig->'linea'->>'co'), ''));
        end if;
      end if;
    end if;
  exception when others then
    if sqlstate !~ c_regla then
      raise;
    end if;
    v_cod := sqlstate;
    v_por := sqlerrm;
    return jsonb_build_object('hecho', false, 'movimiento_id', p_mov, 'recibo', p_recibo, 'codigo', v_cod,
                              'por_que', case when v_por like 'Ese gasto y el registro de ese cargo no dicen lo mismo%'
                                                then 'Ese gasto y el registro de ese cargo ya no dicen lo mismo: míralo otra vez.'
                                              else coalesce(fn_bandeja_llano(regexp_replace(v_por, '\s*\(asiento [^)]*\)', '', 'g')), v_por) end);
  end;
  -- (23-dic, revisión) LOS OTROS CARGOS QUE NOMBRABAN ESE GASTO SE MIRAN OTRA VEZ, AHORA. Un cargo PENDIENTE del mismo monto guarda en
  -- su propuesta «parece la compra de ese gasto»; contestado aquí el gasto (unido a otro cargo, separado, o dicho que son dos
  -- compras), esa tarjeta seguía diciendo «Esta compra parece la que ya anotaste en Operaciones sin foto…» hasta la siguiente
  -- pasada del banco, y ya no era verdad. Como hace fn_bandeja_hacer en su caso: pocos (12), y lo que falle al mirar no tumba la
  -- respuesta, que ya está dada (la siguiente pasada del banco lo mira). Una cancelación no se traga nunca
  for v_otro in
    select mm.id from movimientos_banco mm
     where mm.estado = 'pendiente' and mm.id <> p_mov and mm.propuesta->>'motivo' = 'ticket_en_bandeja'
       and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mm.propuesta->'tickets_bandeja') = 'array'
                                                           then mm.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                    where t->>'recibo' = p_recibo::text)
     order by mm.fecha, mm.id limit 12
  loop
    begin
      perform fn_banco_casar(v_otro);
    exception when others then
      if sqlstate like '57%' then
        raise;
      end if;
    end;
  end loop;
  select a.numero into v_num from movimientos_banco mb join asientos a on a.id = mb.asiento_id where mb.id = p_mov;
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'que', v_que, 'movimiento_id', p_mov, 'recibo', p_recibo, 'texto', v_txt,
    'gasto', case when v_que = 'separa' then v_res->'gasto' end,
    'hecho_id', case when v_que = 'corrige_registro' then v_res->>'hecho_id' end, 'asiento', v_num));
end $$;
revoke execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) to authenticated;
comment on function public.fn_bandeja_unir(uuid, bigint, jsonb) is 'c17: (C-F44) lo que el dueño contesta de un gasto de Operaciones sin foto y su cargo YA registrado: unirlos (el libro no se mueve), separarlos o decir que son dos compras (con su motivo), quitar ese «no», corregir el registro con lo del gasto (deshace y registra otra vez, todo o nada) o cambiar la obra del gasto por la del registro. Todo por las puertas del banco; lo que la regla no deja devuelve {hecho: false, por_que} sin cambiar nada. (Cierre de la revisión del 23-dic) Hecha la respuesta, los otros cargos pendientes cuya propuesta nombraba ese gasto se miran otra vez en ese momento (hasta 12; lo que falle al mirar no tumba la respuesta): su tarjeta deja de decir que parecen la compra de ese gasto.';

-- ---------------------------------------------------------------------
-- 8. VALIDAR una acción de la LISTA CERRADA para un movimiento: lo que
--    conteste la IA, lo que recomiende la app y lo que elija Edgar pasan
--    todos por aquí antes de enseñarse o de registrarse. Devuelve {ok,
--    accion, datos (ya limpios: solo lo que la acción lleva), texto (lo que
--    Edgar lee, en llano y con los montos), falta (si no vale: qué falta),
--    pide_obra}. No escribe nada.
-- ---------------------------------------------------------------------
-- Las puertas de c6 que una opción suya puede llamar por la acción «banco».
create or replace function public.fn_bandeja_puertas() returns text[]
language sql immutable
set search_path = public, pg_temp
as $$
  select array['fn_banco_clasificar', 'fn_banco_cobrar', 'fn_banco_casar_con', 'fn_banco_transferencia', 'fn_banco_pagar_proveedor',
               'fn_banco_duplicado', 'fn_banco_devolver', 'fn_prestamo_cuota']
$$;
revoke execute on function public.fn_bandeja_puertas() from public, anon, service_role;
grant  execute on function public.fn_bandeja_puertas() to authenticated;
comment on function public.fn_bandeja_puertas() is 'c17: las puertas de c6 que la acción «banco» puede llamar (las de una opción que c6 guardó para ese movimiento); ninguna otra.';

-- Lo que pide una opción de c6 antes de llamarse: sus campos (pide) o su
-- motivo (pide_motivo), como la pantalla de siempre.
create or replace function public.fn_bandeja_opcion_pide(p_opcion jsonb) returns text[]
language sql immutable
set search_path = public, pg_temp
as $$
  select coalesce(array_agg(distinct t.p), '{}')
    from (select jsonb_array_elements_text(case when jsonb_typeof(p_opcion->'pide') = 'array' then p_opcion->'pide' else '[]'::jsonb end) as p
          union all
          select 'p_motivo'
           where p_opcion->>'pide_motivo' = 'true'
             and not (jsonb_typeof(p_opcion->'pide') = 'array' and jsonb_array_length(p_opcion->'pide') > 0)) t
$$;
revoke execute on function public.fn_bandeja_opcion_pide(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_opcion_pide(jsonb) to authenticated;
comment on function public.fn_bandeja_opcion_pide(jsonb) is 'c17: lo que una opción de c6 pide antes de llamarse (p_motivo, p_notas, p_capital, p_interes, p_partidas.motivo).';

-- LA HUELLA de una opción de c6: a qué puerta llama y con qué. c6 rehace las
-- opciones de un pendiente en cada «Casar» (al importar, cada mañana con
-- Plaid, con el botón): el NÚMERO de una opción puede pasar a ser otra cosa
-- entre que Edgar la lee y la toca. La huella viaja con lo que se enseñó y
-- se compara al registrar: lo que se registra es lo que Edgar leyó, o nada.
create or replace function public.fn_bandeja_opcion_huella(p_opcion jsonb) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  -- (sexta vuelta) y LO QUE LA OPCIÓN PIDE a quien la toca (el capital y el interés de su estado de cuenta): «la cuota más un
  -- abono» y «con el capital y el interés del estado de cuenta» llaman a la misma puerta con los mismos argumentos y tenían LA
  -- MISMA huella, siendo dos respuestas distintas. La opción que no pide ningún dato conserva la huella de siempre (un porqué
  -- escrito no es un dato de la opción: no entra)
  select md5(coalesce(p_opcion->>'llamar', '') || '|' || coalesce((p_opcion->'args')::text, '')
             || coalesce((select '|pide:' || string_agg(e, ',' order by e)
                            from jsonb_array_elements_text(case when jsonb_typeof(p_opcion->'pide') = 'array' then p_opcion->'pide'
                                                                else '[]'::jsonb end) e
                           where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo')), ''))
$$;
revoke execute on function public.fn_bandeja_opcion_huella(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_opcion_huella(jsonb) to authenticated;
comment on function public.fn_bandeja_opcion_huella(jsonb) is 'c17: la huella de una opción de c6 (la puerta que llama, sus argumentos y los datos que pide): lo que se registra es la opción que Edgar leyó, no la que haya hoy en ese número.';

-- Una opción de c6 dicha en llano: no la etiqueta corta de su botón («A
-- 2100-2013 (Amex Business Gold)», «Cuota de ZZ Capital Uno»), sino lo que
-- la opción HACE (la puerta que llama y sus argumentos), con el monto y sin
-- códigos de cuenta: «Es el pago de tu tarjeta Amex Business Gold:
-- $4,305.89 (sale del banco y baja lo que debes en la tarjeta)».
drop function if exists public.fn_bandeja_opcion_texto(jsonb, numeric);
create or replace function public.fn_bandeja_opcion_texto(p_opcion jsonb, p_monto numeric, p_movimiento uuid default null) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_fn   text := coalesce(p_opcion->>'llamar', '');
  a      jsonb := case when jsonb_typeof(p_opcion->'args') = 'object' then p_opcion->'args' else '{}'::jsonb end;
  v_usd  text := fn_bandeja_usd(abs(p_monto));
  m      movimientos_banco;
  x      jsonb;
  r      record;
  v_cta  text;
  v_nom  text;
  v_obra text;
  v_tipo text;
  v_tarj boolean;
  v_f    date;
  v_num  numeric;
  v_com  numeric := 0;
  v_id   uuid;
  v_n    int;
  v_txt  text[] := '{}';
  v_t    text;
begin
  if p_movimiento is not null then
    select * into m from movimientos_banco where id = p_movimiento;
  end if;
  if v_fn = 'fn_banco_clasificar' and jsonb_typeof(a->'p_lineas') = 'array' and jsonb_array_length(a->'p_lineas') = 1 then
    x := a->'p_lineas'->0;
    v_cta := x->>'cuenta';
    if x ? 'factura_id' then
      return format('Es un cheque devuelto de la factura #%s: vuelve a quedar por cobrar (%s).',
                    coalesce((select f.num from facturas f where f.id = case when x->>'factura_id' ~ '^-?[0-9]{1,18}$' then (x->>'factura_id')::bigint end), '?'), v_usd);
    end if;
    select k.tipo, k.nombre into v_tipo, v_nom from cuentas k where k.codigo = v_cta;
    v_obra := (select p.nombre from proyectos p where p.id = x->>'proyecto_id');
    return case
             when v_cta = '3200' then format('Es tuyo, no de la empresa: %s que salen como retiro tuyo.', v_usd)
             when v_cta = '2900' then format('Es dinero tuyo que le prestas a la empresa: %s.', v_usd)
             when v_cta = '3100' then format('Es dinero tuyo que aportas a la empresa: %s.', v_usd)
             when v_cta = '1050' then format('Es efectivo para la caja chica: %s.', v_usd)
             when v_tipo = 'pasivo' and p_monto < 0 then format('Es un pago a «%s»: %s (baja lo que se debe).', coalesce(v_nom, 'una deuda'), v_usd)
             when v_tipo = 'pasivo' then format('Es dinero de «%s»: %s (sube lo que se debe; no es un ingreso).', coalesce(v_nom, 'una deuda'), v_usd)
             when p_monto > 0 and v_tipo in ('costo', 'gasto', 'otro_gasto')
               then format('Es la devolución de una compra de «%s»%s: entran %s.', fn_bandeja_cuenta_llana(v_cta), coalesce(' de la obra ' || v_obra, ''), v_usd)
             else format('Es «%s»%s: %s.', fn_bandeja_cuenta_llana(v_cta), coalesce(' de la obra ' || v_obra, ''), v_usd) end;
  elsif v_fn = 'fn_banco_transferencia' then
    select k.nombre, exists (select 1 from tarjetas t where t.cuenta = k.codigo) into v_nom, v_tarj
      from cuentas k where k.codigo = a->>'p_cuenta';
    if v_nom is not null then
      return case when v_tarj and p_monto < 0
                    then format('Es el pago de tu tarjeta %s: %s (sale del banco y baja lo que debes en la tarjeta).', v_nom, v_usd)
                  when p_monto > 0 and m.id is not null and exists (select 1 from tarjetas t where t.cuenta = m.cuenta)
                    then format('Es el pago de esta tarjeta, hecho desde %s: %s.', v_nom, v_usd)
                  when p_monto < 0 then format('Es dinero que pasaste a tu cuenta %s: %s (un traspaso, no un gasto).', v_nom, v_usd)
                  else format('Es dinero que llegó de tu cuenta %s: %s (un traspaso, no un ingreso).', v_nom, v_usd) end;
    end if;
  elsif v_fn = 'fn_banco_casar_con' and jsonb_typeof(a->'p_con') = 'object' then
    x := a->'p_con';
    if coalesce(x->>'movimiento', '') ~ c_uuid then
      select mb.fecha, k.nombre into v_f, v_nom
        from movimientos_banco mb join cuentas k on k.codigo = mb.cuenta where mb.id = (x->>'movimiento')::uuid;
      return format('Es un traspaso entre tus cuentas (%s): su otro lado es el movimiento del %s en %s.', v_usd, fn_bandeja_dia(v_f),
                    coalesce(v_nom, 'tu otra cuenta'));
    elsif coalesce(x->>'cobro', '') ~ c_uuid then
      select c.fecha, c.monto into v_f, v_num from cobros c where c.id = (x->>'cobro')::uuid;
      -- (quinta vuelta) EL COBRO ANOTADO POR OTRO MONTO se dice CON SUS MONTOS. Antes las dos lecturas de c6 («depositado neto de su
      -- comisión» y «anotado por otro monto: corrígelo») decían la misma frase, sin decir que la diferencia iba a comisiones
      if x ? 'comision' then
        return format('Es el depósito de un cobro que ya estaba anotado (el del %s por %s): llegaron %s, y los %s que faltan se registran como '
                      'la comisión del procesador de tarjetas.', fn_bandeja_dia(v_f), fn_bandeja_usd(v_num), v_usd,
                      fn_bandeja_usd(coalesce(fn_bandeja_num(x->>'comision'), v_num - abs(p_monto))));
      elsif x->>'corrige' = 'true' then
        select a.factura_id, fc.num, coalesce(fc.saldo_cxc, 0) + a.monto - abs(p_monto) as queda, a.es_retencion into r
          from aplicaciones_cobro a left join facturas_cobro fc on fc.id = a.factura_id
         where a.cobro_id = (x->>'cobro')::uuid
         limit 1;
        return format('Es el cobro que anotaste el %s por %s, pero al banco llegaron %s: el cobro se corrige a %s (el anotado se anula y se '
                      'registra el bueno con este depósito)%s.', fn_bandeja_dia(v_f), fn_bandeja_usd(v_num), v_usd, v_usd,
                      case when r.factura_id is not null and not coalesce(r.es_retencion, false) and r.queda > 0
                           then format(', y a su factura (#%s) le quedan %s por cobrar', r.num, fn_bandeja_usd(r.queda)) else '' end);
      end if;
      return format('Es el depósito de un cobro que ya estaba anotado (el del %s por %s).', fn_bandeja_dia(v_f), fn_bandeja_usd(v_num));
    elsif x ? 'partida_apertura' then
      return 'Es algo que venía de QuickBooks, de antes del 1 de octubre: ya está contado en el saldo con que arrancó la app.';
    end if;
    v_id := coalesce(case when coalesce(x->>'asiento', '') ~ c_uuid then (x->>'asiento')::uuid end,
                     case when jsonb_typeof(x->'lineas') = 'array' and coalesce(x->'lineas'->0->>'asiento_id', '') ~ c_uuid
                          then (x->'lineas'->0->>'asiento_id')::uuid end,
                     (select rc.contabilizado_en from recibos rc
                       where rc.id = case when x->>'recibo' ~ '^-?[0-9]{1,18}$' then (x->>'recibo')::bigint end));
    select z.origen_tabla, z.origen_id, z.fecha_contable into r from asientos z where z.id = v_id;
    if r.origen_tabla = 'recibos' then
      v_n := coalesce((select count(distinct l->>'asiento_id') from jsonb_array_elements(case when jsonb_typeof(x->'lineas') = 'array' then x->'lineas'
                                                                                               else '[]'::jsonb end) l), 1);
      select coalesce(rc.fecha, r.fecha_contable), rc.total, p.nombre into v_f, v_num, v_obra
        from recibos rc left join proyectos p on p.id = rc.proyecto_id
       where rc.id = case when r.origen_id ~ '^-?[0-9]{1,18}$' then r.origen_id::bigint end;
      return case when v_n > 1 then format('Es su recibo, repartido entre %s obras (la misma foto, %s).', v_n, v_usd)
                  else format('Es su recibo: el del %s por %s%s.', fn_bandeja_dia(v_f), fn_bandeja_usd(coalesce(v_num, abs(p_monto))),
                              coalesce(', de la obra ' || v_obra, '')) end
             || case when m.estado = 'casado' then ' Se cambia lo que se había registrado por el recibo (el gasto queda una sola vez).' else '' end;
    elsif r.origen_tabla = 'cobros' then
      return format('Es el depósito de un cobro que ya estaba anotado (del %s).', fn_bandeja_dia(r.fecha_contable));
    elsif v_id is not null and exists (select 1 from prestamo_cuotas q where q.asiento_id = v_id) then
      return (select format('Es la cuota de %s del %s, que ya estaba registrada: se casa con ella.', p.prestamista, fn_bandeja_dia(q.fecha))
                from prestamo_cuotas q join prestamos p on p.id = q.prestamo_id where q.asiento_id = v_id limit 1);
    elsif v_id is not null then
      return format('Ya está en el libro: es el otro lado de un traspaso del %s (%s).', fn_bandeja_dia(r.fecha_contable), v_usd);
    end if;
  elsif v_fn = 'fn_banco_cobrar' and jsonb_typeof(a->'p_aplicaciones') = 'array' then
    v_n := (select count(*) from jsonb_array_elements(a->'p_aplicaciones') y where y ? 'factura_id' or y ? 'proyecto_id');
    select coalesce(sum(fn_bandeja_num(y->>'comision')), 0) into v_com from jsonb_array_elements(a->'p_aplicaciones') y where y ? 'comision';
    for x in select value from jsonb_array_elements(a->'p_aplicaciones') loop
      if x ? 'factura_id' then
        select fc.num, coalesce(fc.saldo_cxc, 0) as saldo, coalesce(fc.saldo_retencion, 0) as ret, p.nombre as obra into r
          from facturas_cobro fc left join proyectos p on p.id = fc.proyecto_id
         where fc.id = case when x->>'factura_id' ~ '^-?[0-9]{1,18}$' then (x->>'factura_id')::bigint end;
        v_num := coalesce(fn_bandeja_num(x->>'monto'), case when v_n = 1 then p_monto + v_com end);
        v_txt := v_txt || case
          when coalesce((x->>'es_retencion')::boolean, false)
            then format('la retención de la factura #%s de %s (%s)', r.num, coalesce(r.obra, 'una obra'), fn_bandeja_usd(v_num))
          when v_num < r.saldo
            then format('una parte de la factura #%s de %s (%s de los %s que le quedan: quedarían %s por cobrar)', r.num, coalesce(r.obra, 'una obra'),
                        fn_bandeja_usd(v_num), fn_bandeja_usd(r.saldo), fn_bandeja_usd(r.saldo - v_num))
          else format('la factura #%s de %s (%s)', r.num, coalesce(r.obra, 'una obra'), fn_bandeja_usd(v_num)) end;
      elsif x ? 'proyecto_id' then
        v_txt := v_txt || format('un anticipo de la obra %s (%s)', coalesce((select p.nombre from proyectos p where p.id = x->>'proyecto_id'), '?'),
                                 fn_bandeja_usd(coalesce(fn_bandeja_num(x->>'monto'), p_monto)));
      end if;
    end loop;
    if cardinality(v_txt) > 0 then
      return format('Es el cobro de %s.', array_to_string(v_txt, ' y de '))
             || case when v_com > 0 then format(' Pagaron con tarjeta: el procesador se quedó %s de comisión y llegaron %s.', fn_bandeja_usd(v_com), v_usd)
                     else '' end;
    end if;
  elsif v_fn = 'fn_banco_pagar_proveedor' then
    v_nom := (select pv.nombre from proveedores pv where pv.id = case when coalesce(a->>'p_proveedor', '') ~ c_uuid then (a->>'p_proveedor')::uuid end);
    if v_nom is not null then
      return case when p_monto < 0 then format('Es el pago a %s: %s (baja lo que le debes; su gasto ya entró con sus recibos).', v_nom, v_usd)
                  else format('Es un reembolso de %s: %s (contra lo que tenía a tu favor).', v_nom, v_usd) end;
    end if;
  elsif v_fn = 'fn_banco_duplicado' then
    return case when coalesce((a->>'p_es_el_mismo')::boolean, false) then 'Es el mismo movimiento que ya entró por otro lado: este no cuenta.'
                when m.estado = 'casado' then 'No es su recibo: es otra compra (las dos cuentan).'
                else 'Es otro movimiento, distinto del que ya estaba: los dos cuentan.' end;
  elsif v_fn = 'fn_banco_devolver' and coalesce(a->>'p_cobro', '') ~ c_uuid then
    select c.fecha, c.monto into v_f, v_num from cobros c where c.id = (a->>'p_cobro')::uuid;
    return format('Es un cheque que el banco devolvió: se deshace el cobro del %s por %s y la factura vuelve a quedar por cobrar.',
                  fn_bandeja_dia(v_f), fn_bandeja_usd(v_num));
  elsif v_fn = 'fn_prestamo_cuota' and coalesce(a->>'p_prestamo', '') ~ c_uuid then
    v_nom := (select p.prestamista from prestamos p where p.id = (a->>'p_prestamo')::uuid);
    if p_opcion->'pide' ?| array['p_capital', 'p_interes'] then
      return format('Es un pago a %s: %s. Dime cuánto bajó la deuda y cuánto fue de intereses (lo dice su estado de cuenta).',
                    coalesce(v_nom, 'un préstamo'), v_usd);
    end if;
    x := case when a ? 'p_capital' then jsonb_build_object('capital', a->>'p_capital', 'interes', a->>'p_interes') else m.propuesta->'particion' end;
    return format('Es la cuota de %s: %s%s.', coalesce(v_nom, 'un préstamo'), v_usd,
                  case when fn_bandeja_num(x->>'capital') is not null and fn_bandeja_num(x->>'interes') is not null
                       then format(' (%s bajan la deuda y %s son intereses)', fn_bandeja_usd(fn_bandeja_num(x->>'capital')),
                                   fn_bandeja_usd(fn_bandeja_num(x->>'interes'))) else '' end);
  end if;
  -- lo demás: el texto de c6, sin jerga y con el nombre de la obra donde trae su identificador
  v_t := coalesce(regexp_replace(fn_bandeja_llano(p_opcion->>'texto'), '[.:;, ]+$', ''), 'Lo que propone el banco');
  for r in select distinct p.id, p.nombre from regexp_matches(v_t, '\(([a-z0-9]+(?:-[a-z0-9]+)+)\)', 'g') g join proyectos p on p.id = g[1] loop
    v_t := replace(v_t, '(' || r.id || ')', '(' || r.nombre || ')');
  end loop;
  return v_t || '.';
end $$;
revoke execute on function public.fn_bandeja_opcion_texto(jsonb, numeric, uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_opcion_texto(jsonb, numeric, uuid) to authenticated;
comment on function public.fn_bandeja_opcion_texto(jsonb, numeric, uuid) is 'c17: una opción de c6 en palabras llanas, por lo que HACE (su puerta y sus argumentos) y con el monto: sin códigos de cuenta ni nombres de funciones.';

create or replace function public.fn_bandeja_validar(p_movimiento uuid, p_accion text, p_datos jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  d        jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  o        jsonb := '{}'::jsonb;
  k        cuentas;
  f        record;
  x        jsonb;
  c        jsonb;
  v_falta  text;
  v_texto  text;
  v_obra   text;
  v_est    text;
  v_pide   boolean := false;
  v_cambio boolean := false;
  v_usd    text;
  v_apps   jsonb := '[]'::jsonb;
  v_suma   numeric := 0;
  v_tope   numeric := 0;
  v_com    numeric;
  v_n      int;
  v_m      numeric;
  v_rt     numeric;
  v_txt    text[] := '{}';
  v_nom    text;
  v_cta    text;
  v_id     text;
  v_i      int;
  v_op     jsonb;
  v_tarj   boolean;
  v_cta_a  boolean := false;
  v_fuera  boolean := false;
  v_int    text;
  v_cti    text;
  pr       jsonb;
  sf       jsonb;
  c_uuid   constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  c_activa constant text[] := array['aprobado', 'ejecucion', 'pausa'];
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    return jsonb_build_object('ok', false, 'falta', 'Ese movimiento ya no existe.');
  end if;
  -- (un cargo ya registrado cuyo recibo llegó después se contesta con las opciones que c6 le puso: «es su recibo» o «es otra compra»)
  if m.estado <> 'pendiente' and not (coalesce(p_accion, '') = 'banco' and m.estado = 'casado' and m.propuesta->>'motivo' = 'llego_su_ticket') then
    -- (fuera: ya no espera respuesta —se registró desde otra pestaña, o la contestación de antes se perdió por el camino—; la
    -- pantalla no lo da por «no guardado»: vuelve a leer la Bandeja)
    return jsonb_build_object('ok', false, 'fuera', true, 'falta', 'Ese movimiento ya no está en la Bandeja: ya estaba contestado.');
  end if;
  v_usd := fn_bandeja_usd(abs(m.monto));
  case coalesce(p_accion, '')
    when 'gasto' then
      select * into k from cuentas c2 where c2.codigo = nullif(btrim(coalesce(d->>'cuenta', '')), '');
      if d ? 'recibo' then
        -- (20-dic, C-F43) CON EL GASTO DE OPERACIONES SIN FOTO que cuadra exacto con este cargo: la cuenta, la obra y el CO son los
        -- de ESE gasto, mirado en este momento (fn_bandeja_sin_foto). `exacto`: es el único caso que puede entrar solo. Si ya no
        -- cuadra, o si con el recibo llegan una cuenta, una obra o un CO que ya no son los del gasto, se dice y la tarjeta se lee
        -- otra vez (cambio). Solo con el recibo (la rutina), se toman los del gasto
        sf := fn_bandeja_sin_foto(m.id);
        x := fn_bandeja_sin_foto_validar(m.monto, d, sf);
        o := coalesce(x->'datos', '{}'::jsonb);
        v_texto := x->>'texto';
        v_falta := x->>'falta';
        v_cambio := coalesce((x->>'cambio')::boolean, false);
      elsif not found then
        v_falta := 'Falta decir qué tipo de gasto es.';
      elsif k.codigo in ('3200', '1130') or not exists (select 1 from v_contador_cuentas c2 where c2.codigo = k.codigo)
            -- (un gasto es un costo o un gasto; en un cargo, también la compra de un equipo —15xx—. Una deuda, el patrimonio o lo
            -- que se debe de nómina tienen su propia respuesta, no «gasto». C-F30: y el material en bodega, que se compra o se
            -- devuelve: la cuenta de esa categoría, 1300, no otra del inventario)
            or not (k.tipo in ('costo', 'gasto', 'otro_gasto') or (m.monto < 0 and k.tipo = 'activo' and k.codigo like '15%')
                    or (k.tipo = 'activo' and k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega'))) then
        v_falta := format('«%s» no se puede usar desde la Bandeja como un gasto.', k.nombre);
      elsif d ? 'partes' then
        -- (14-dic, C-F30) REPARTIR ENTRE OBRAS: un cargo que paga material de varias obras (la tarjeta con la que se pagan varias
        -- facturas de un proveedor). Cada parte, su obra y su monto; de dos a doce obras distintas, y suman el cargo al centavo. La
        -- puerta de c6 ya registra varias líneas, cada una con su obra (fn_banco_clasificar): un asiento, que se deshace entero
        o := jsonb_build_object('cuenta', k.codigo);
        if m.monto >= 0 then
          v_falta := 'Repartir entre obras es para un cargo (dinero que salió).';
        elsif k.regla_obra not in ('obligatoria', 'opcional') then
          v_falta := format('«%s» no va a una obra: no se reparte entre obras.', fn_bandeja_cuenta_llana(k.codigo));
        elsif jsonb_typeof(d->'partes') is distinct from 'array' or jsonb_array_length(d->'partes') < 2 then
          v_falta := 'Para repartirlo, di al menos dos obras, cada una con su parte.';
        elsif jsonb_array_length(d->'partes') > 12 then
          v_falta := 'Como mucho doce obras en un mismo cargo.';
        else
          for x in select value from jsonb_array_elements(d->'partes') loop
            exit when v_falta is not null;
            v_id := case when jsonb_typeof(x) = 'object' then nullif(btrim(coalesce(x->>'proyecto_id', '')), '') end;
            v_int := fn_bandeja_monto_escrito(case when jsonb_typeof(x) = 'object' then x->>'monto' end);
            v_m := case when v_int is distinct from 'coma' and v_int is distinct from 'espacio' then fn_bandeja_num(v_int) end;
            v_obra := null;
            select p.nombre, p.estado into v_obra, v_est from proyectos p where p.id = v_id;
            if v_id is null then
              v_falta := 'Falta la obra de una de las partes.';
            elsif v_obra is null then
              v_falta := 'Una de las obras no existe en Proyectos.';
            elsif v_int = 'coma' then
              v_falta := 'Escribe los centavos con punto, como 61.37.';
            elsif v_m is null or v_m <= 0 or v_int ~ '\.[0-9]{3,}$' then
              v_falta := format('Falta cuánto va a la obra %s: un monto mayor que cero, como 123.45.', v_obra);
            elsif exists (select 1 from jsonb_array_elements(v_apps) y where y->>'proyecto_id' = v_id) then
              v_falta := format('La obra %s está dos veces: junta sus montos en una sola parte.', v_obra);
            else
              v_apps := v_apps || jsonb_build_object('proyecto_id', v_id, 'monto', to_char(v_m, 'FM999999999990.00'));
              v_suma := v_suma + v_m;
              v_txt := v_txt || format('%s%s %s', v_obra, case when v_est = any (c_activa) then '' else ' (que ya no está en marcha)' end,
                                       fn_bandeja_usd(v_m));
            end if;
          end loop;
          if v_falta is null and v_suma <> abs(m.monto) then
            v_falta := format('Las partes suman %s y el cargo es de %s: tienen que sumar lo mismo, al centavo (%s %s).', fn_bandeja_usd(v_suma),
                              v_usd, case when v_suma < abs(m.monto) then 'faltan' else 'sobran' end, fn_bandeja_usd(abs(abs(m.monto) - v_suma)));
          end if;
          if v_falta is null then
            o := o || jsonb_build_object('partes', v_apps);
          end if;
        end if;
        v_texto := format('Es un gasto de «%s» repartido entre %s obras: %s (en total, %s).', fn_bandeja_cuenta_llana(k.codigo),
                          coalesce(nullif(jsonb_array_length(v_apps), 0), jsonb_array_length(case when jsonb_typeof(d->'partes') = 'array'
                                                                                                  then d->'partes' else '[]'::jsonb end)),
                          coalesce(nullif(array_to_string(v_txt, ', '), ''), '…'), v_usd);
      else
        o := jsonb_build_object('cuenta', k.codigo);
        v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
        if k.regla_obra in ('obligatoria', 'opcional') and v_id is not null then
          select p.nombre, p.estado into v_obra, v_est from proyectos p where p.id = v_id;
          if v_obra is null then
            v_falta := 'Esa obra no existe en Proyectos.';
          else
            o := o || jsonb_build_object('proyecto_id', v_id);
            v_obra := v_obra || case when v_est = any (c_activa) then '' else ' (que ya no está en marcha)' end;
          end if;
        end if;
        if v_falta is null and k.regla_obra = 'obligatoria' and not (o ? 'proyecto_id') then
          v_falta := format('Falta decir de qué obra es: «%s» va siempre a una obra.', fn_bandeja_cuenta_llana(k.codigo));
          v_pide := true;
        end if;
        v_texto := case when k.tipo = 'activo' and k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega')
                        -- (14-dic, C-F30) EL MATERIAL EN BODEGA: lo que se compra sin obra todavía. Queda en la bodega (un activo), no en
                        -- el costo de una obra; pasarlo a una obra cuando se use no se hace desde la Bandeja
                        then case when m.monto < 0
                                  then format('Es material que se queda en la bodega («%s»): %s. No va todavía al costo de ninguna obra; cuando lo '
                                              'uses en una, pídele a quien te lleva la app que lo pase a esa obra.',
                                              fn_bandeja_cuenta_llana(k.codigo), v_usd)
                                  else format('Es la devolución de material de la bodega («%s»): entran %s y baja lo que hay en la bodega.',
                                              fn_bandeja_cuenta_llana(k.codigo), v_usd) end
                        when m.monto < 0 and k.tipo = 'activo'
                        -- (cuarta vuelta: una compra que va al activo fijo —15xx— no es «un gasto de Vehículos»)
                        then format('Es la compra de un equipo que se queda en la empresa («%s»): %s. No es un gasto del mes.',
                                    fn_bandeja_cuenta_llana(k.codigo), v_usd)
                        when m.monto < 0
                        then format('Es un gasto de «%s»%s: %s.', fn_bandeja_cuenta_llana(k.codigo),
                                    coalesce(' de la obra ' || v_obra, case when v_pide then ' (falta la obra)' else '' end), v_usd)
                        else format('Es la devolución de una compra de «%s»%s: entran %s.', fn_bandeja_cuenta_llana(k.codigo),
                                    coalesce(' de la obra ' || v_obra, case when v_pide then ' (falta la obra)' else '' end), v_usd) end;
        -- (20-dic, C-F43) LO MISMO QUE DICE SU GASTO DE OPERACIONES SIN FOTO: si este cargo cuadra con UN solo gasto sin foto y lo que
        -- se contesta es justo su cuenta y su obra, el registro se une a ese gasto (lleva su recibo y su CO) en vez de frenarse por
        -- «su recibo espera»: es la misma compra, dicha igual. Con otra cuenta u otra obra no se une (la puerta del banco frena)
        -- (24-dic) Y SOLO SI ES CLARO QUE ES SU GASTO (fn_bandeja_gasto_claro). Con el nombre de otra tienda, un Zelle o un gasto de
        -- después de la compra se unía callado, aunque Edgar acabara de decir que era otra compra: ahora se pregunta
        if v_falta is null and m.monto < 0 and o ? 'proyecto_id' and coalesce(m.propuesta->>'motivo', '') in ('ticket_en_bandeja', 'sin_ticket')
           and exists (select 1 from recibos r
                        where r.estado = 'sin_foto' and r.total is not null and -round(r.total, 2) = m.monto and r.contabilizado_en is null
                          and btrim(r.proyecto_id) = o->>'proyecto_id') then
          sf := fn_bandeja_sin_foto(m.id);
          if fn_bandeja_gasto_claro(sf) and sf->'estrictos'->0->>'cuenta' = k.codigo
             and sf->'estrictos'->0->>'proyecto_id' = o->>'proyecto_id' then
            o := o || jsonb_strip_nulls(jsonb_build_object('recibo', sf->'estrictos'->0->'recibo', 'co', sf->'estrictos'->0->>'co'));
            v_texto := v_texto || format(' Lo uno al gasto que anotaste en Operaciones el %s (sin foto): si después subes su foto, no entra '
                                         'otra vez.', fn_bandeja_dia((sf->'estrictos'->0->>'fecha')::date));
          end if;
        end if;
      end if;
    when 'personal' then
      o := jsonb_build_object('cuenta', '3200');
      if m.monto < 0 then
        v_texto := format('Es tuyo, no de la empresa: %s que salen como retiro tuyo (no es un gasto del negocio).', v_usd);
      -- (23-dic, C-F45) EN UN DEPÓSITO, `tipo` dice cuál de las dos: «mio» (dinero o un ingreso personal de Edgar que cayó en la
      -- cuenta de la empresa; solo en una cuenta de banco) o «devolucion» (le devuelven un cargo personal). Sin `tipo`, la
      -- devolución, como siempre (la pantalla y la IA de antes no lo mandan). En un cargo no se mira
      elsif coalesce(d->>'tipo', 'devolucion') not in ('mio', 'devolucion') then
        v_falta := 'Dime si es dinero tuyo que cayó en esta cuenta o la devolución de algo tuyo: las dos están en «Más opciones».';
      elsif d->>'tipo' = 'mio' and left(m.cuenta, 2) <> '10' then
        v_falta := 'Eso es para dinero que entra a una cuenta de banco. Si te devolvieron un cargo personal, elige «La devolución de algo mío».';
      elsif d->>'tipo' = 'mio' then
        o := o || jsonb_build_object('tipo', 'mio');
        v_texto := format('Es tuyo, no de la empresa: %s que entran y bajan lo que llevas retirado (no es una venta ni un ingreso del negocio).', v_usd);
      else
        if d->>'tipo' = 'devolucion' then
          o := o || jsonb_build_object('tipo', 'devolucion');
        end if;
        -- (la devolución de un cargo personal: lo que salió como retiro tuyo, vuelve; no es un ingreso del negocio)
        v_texto := format('Es la devolución de algo tuyo (un cargo personal que te devolvieron): entran %s y baja lo que llevas '
                          'retirado. No es un ingreso del negocio.', v_usd);
      end if;
    when 'cobro' then
      if m.monto <= 0 then
        v_falta := 'Un cobro es dinero que entra, y esto es dinero que salió.';
      elsif jsonb_typeof(d->'facturas') is distinct from 'array' or jsonb_array_length(d->'facturas') = 0 then
        v_falta := 'Falta decir qué factura paga este depósito.';
      else
        v_com := coalesce(fn_bandeja_num(d->>'comision'), 0);
        v_n := jsonb_array_length(d->'facturas');
        c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
        if v_com < 0 then
          v_falta := 'La comisión no puede ser negativa.';
        elsif v_com > 0 and c->>'clase' is distinct from 'procesador' then
          -- (una comisión es lo que se queda un procesador de tarjetas: un Zelle o un cheque corto es un pago parcial)
          v_falta := 'Este depósito no viene de un procesador de tarjetas: lo que falta para cubrir la factura no es una comisión. Si el '
                     'cliente pagó menos, es un pago parcial: di cuánto va a cada factura.';
        elsif v_com >= m.monto then
          v_falta := 'La comisión no puede ser más que lo que llegó al banco.';
        end if;
        for x in select value from jsonb_array_elements(d->'facturas') loop
          exit when v_falta is not null;
          v_id := case when jsonb_typeof(x) = 'object' then x->>'id' else x #>> '{}' end;
          select fc.id, fc.num, fc.proyecto_id, coalesce(fc.saldo_cxc, 0) as saldo, coalesce(fc.saldo_retencion, 0) as ret,
                 coalesce(fc.estado, 'emitida') as estado, p.nombre as obra
            into f
            from facturas_cobro fc
            left join proyectos p on p.id = fc.proyecto_id
           where fc.id = case when v_id ~ '^-?[0-9]{1,18}$' then v_id::bigint end;
          if not found then
            v_falta := 'Una de las facturas no existe en Proyectos.';
          elsif f.estado = 'anulada' then
            v_falta := format('La factura #%s está anulada.', f.num);
          elsif f.saldo <= 0 and f.ret <= 0 then
            v_falta := format('La factura #%s no tiene nada por cobrar en el libro: ya está cobrada allí, o todavía no ha entrado.', f.num);
          else
            -- lo que se le aplica: primero a lo que se le debe y, lo que pase de eso, a su retención
            v_m := coalesce(case when jsonb_typeof(x) = 'object' then fn_bandeja_num(x->>'monto') end,
                            case when v_n = 1 then m.monto + v_com when f.saldo > 0 then f.saldo else f.ret end);
            v_rt := greatest(v_m - f.saldo, 0);
            if v_m <= 0 or v_rt > f.ret then
              v_falta := case when f.saldo <= 0
                              then format('A la factura #%s solo le queda su retención (%s), y aquí le tocarían %s.', f.num, fn_bandeja_usd(f.ret),
                                          fn_bandeja_usd(v_m))
                              else format('A la factura #%s le quedan %s por cobrar%s, y aquí le tocarían %s.', f.num, fn_bandeja_usd(f.saldo),
                                          case when f.ret > 0 then format(' (más %s de retención)', fn_bandeja_usd(f.ret)) else '' end,
                                          fn_bandeja_usd(v_m)) end;
            else
              v_apps := v_apps || jsonb_strip_nulls(jsonb_build_object('id', f.id, 'num', f.num, 'obra', f.obra, 'proyecto_id', f.proyecto_id,
                                                                       'monto', v_m, 'retencion', nullif(v_rt, 0)));
              v_cta_a := v_cta_a or (f.saldo > 0 and v_m < f.saldo);
              v_suma := v_suma + v_m;
              v_tope := v_tope + round(0.035 * v_m + 0.30, 2);
              v_txt := v_txt || case when f.saldo <= 0
                                       then format('#%s de %s, su retención (%s)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m))
                                     when v_rt > 0
                                       then format('#%s de %s (%s, con su retención)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m))
                                     when v_m < f.saldo
                                       then format('#%s de %s (%s de los %s que le quedan)', f.num, coalesce(f.obra, 'una obra'),
                                                   fn_bandeja_usd(v_m), fn_bandeja_usd(f.saldo))
                                     else format('#%s de %s (%s)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m)) end;
            end if;
          end if;
        end loop;
        if v_falta is null and (select count(distinct a->>'id') from jsonb_array_elements(v_apps) a) <> jsonb_array_length(v_apps) then
          v_falta := 'La misma factura está dos veces.';
        end if;
        if v_falta is null and v_suma - v_com <> m.monto then
          v_falta := format('Las facturas suman %s%s y el depósito es de %s: no cuadra.', fn_bandeja_usd(v_suma),
                            case when v_com > 0 then format(' (menos %s de comisión)', fn_bandeja_usd(v_com)) else '' end, v_usd);
        end if;
        -- (el tope de c6, factura a factura: 3.5 % más 30 centavos de cada una)
        if v_falta is null and v_com > v_tope then
          v_falta := format('La diferencia (%s) es más de lo que se queda un procesador de tarjetas (como mucho un 3.5 %% más 30 centavos '
                            'por factura: %s). Si el cliente pagó menos, es un pago parcial: di cuánto va a cada factura.',
                            fn_bandeja_usd(v_com), fn_bandeja_usd(v_tope));
        end if;
        -- (a_cuenta: alguna factura no queda saldada. De un pago a cuenta no se aprende la tarifa de un procesador)
        o := jsonb_strip_nulls(jsonb_build_object('facturas', v_apps, 'comision', nullif(v_com, 0), 'a_cuenta', case when v_cta_a then true end));
        v_texto := case when v_n = 1 then format('Es el cobro de la factura %s.', v_txt[1])
                        else format('Es el cobro de %s facturas: %s.', v_n, array_to_string(v_txt, ', ')) end
                   || case when v_com > 0
                           then format(' Pagaron con tarjeta: %s se quedó %s de comisión y llegaron %s.',
                                       coalesce(c->>'nombre', 'el procesador'), fn_bandeja_usd(v_com), v_usd)
                           else '' end;
      end if;
    when 'anticipo' then
      v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
      select p.nombre into v_obra from proyectos p where p.id = v_id;
      if m.monto <= 0 then
        v_falta := 'Un anticipo es dinero que entra, y esto es dinero que salió.';
      elsif v_obra is null then
        v_falta := 'Falta decir de qué obra es el anticipo.';
        v_pide := true;
      else
        o := jsonb_build_object('proyecto_id', v_id);
      end if;
      v_texto := format('Es un anticipo de la obra %s (dinero a cuenta, sin aplicarlo a ninguna factura): %s.', coalesce(v_obra, '(falta la obra)'), v_usd);
    when 'prestamo' then
      pr := fn_bandeja_prestamista(m.desc_norm);
      if m.monto < 0 and pr->>'por' = 'linea' then
        -- (sexta vuelta) EL PAGO DE UNA LÍNEA DE CRÉDITO dada de alta (fn_bandeja_linea). No es la cuota de un préstamo a plazo (no
        -- hay cuota fija ni tabla que la reparta): lo que baja la deuda va a la cuenta de la línea y sus intereses a su gasto. Cuánto
        -- fue de intereses lo dice su estado de cuenta: se le pide a Edgar en la tarjeta (0 si no hubo), y sin eso no se registra
        v_nom := pr->>'prestamista';
        v_cta := pr->>'cuenta';
        v_cti := coalesce((select y->>'cuenta_interes' from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) y
                            where g.id = 1 and y->>'nombre' = v_nom limit 1), '7100');
        -- (6b) lo que Edgar escribió, leído con fn_bandeja_monto_escrito: una coma que no es de miles no se quita (ni se lee)
        -- (C-F2) ni un blanco dentro del número («6 50» entraba como $650.00 de intereses)
        v_int := fn_bandeja_monto_escrito(coalesce(d->'campos'->>'p_interes', d->>'interes'));
        v_m := case when v_int is distinct from 'coma' and v_int is distinct from 'espacio' then fn_bandeja_num(v_int) end;
        o := jsonb_build_object('linea', true, 'prestamista', v_nom, 'cuenta', v_cta);
        if not exists (select 1 from cuentas c2 where c2.codigo = v_cta and c2.imputable)
           or not exists (select 1 from cuentas c2 where c2.codigo = v_cti and c2.imputable) then
          v_falta := 'La cuenta de esa línea de crédito no está en el plan de cuentas.';
        elsif v_int is null then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          -- (6b: «Pon abajo…», no «Dime…», que invitaba a contestarlo en la caja del «Dímelo»)
          v_texto := format('Es un pago a tu línea de crédito de %s: %s. Pon abajo cuánto de este pago fueron intereses (lo dice su estado de '
                            'cuenta; si no hubo, pon 0): lo demás baja lo que debes en la línea.', v_nom, v_usd);
        elsif v_int = 'coma' then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := 'Escribe los centavos con punto, como 61.37.';
        elsif v_int = 'espacio' then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := 'Eso no es un monto: escríbelo con números, como 61.37.';
        elsif v_m is null or v_m < 0 or v_m > abs(m.monto) then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := format('Los intereses de este pago son un monto entre 0 y %s (lo dice el estado de cuenta de la línea).', v_usd);
        else
          o := o || jsonb_build_object('interes', to_char(v_m, 'FM999999999990.00'), 'cuenta_interes', v_cti);
          v_texto := format('Es un pago a tu línea de crédito de %s: %s%s', v_nom, v_usd,
                            case when v_m = 0 then '. Todo baja lo que debes en la línea.'
                                 when v_m = abs(m.monto) then '. Todo son intereses: lo que debes en la línea no baja.'
                                 else format(' (%s bajan lo que debes en la línea y %s son intereses).', fn_bandeja_usd(abs(m.monto) - v_m),
                                             fn_bandeja_usd(v_m)) end);
        end if;
      elsif m.monto <= 0 then
        v_falta := 'Un préstamo recibido es dinero que entra; la cuota de un préstamo tiene su propia opción.';
      else
        if pr->>'por' = 'linea' then
          -- (sexta vuelta) el banco lo escribe como lo de una LÍNEA DE CRÉDITO dada de alta: es dinero de la línea, a su cuenta. Antes
          -- que nada: tampoco lo cambia elegir en la lista «de qué préstamo» (ahí salen solo los préstamos a plazo, y el del mismo
          -- prestamista es el que se elegiría sin querer: el desembolso de la línea acabaría en la cuenta del préstamo)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          o := jsonb_build_object('linea', true);
        elsif coalesce((pr->>'otra_forma')::boolean, false) then
          -- (6b) ESE PRESTAMISTA YA TIENE ALGO DADO DE ALTA y el banco escribe este depósito de una forma que no es la de
          -- ninguno: no se sabe de cuál es. No se registra como dinero de un préstamo desde la Bandeja, tampoco eligiendo el
          -- préstamo en la lista ni si lo propone la IA (iría a la cuenta de un préstamo que lleva su saldo por sus cuotas)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          v_falta := format('%s tiene %s y el banco escribe este depósito de otra forma: no lo contestes y avisa a quien te lleva la app.',
                            pr->>'prestamista', pr->>'tiene');
        elsif coalesce(d->>'prestamo_id', '') ~ c_uuid then
          select p.prestamista, p.cuenta into v_nom, v_cta from prestamos p where p.id = (d->>'prestamo_id')::uuid;
          if v_nom is null then
            v_falta := 'Ese préstamo no está dado de alta.';
          else
            o := jsonb_build_object('prestamo_id', d->>'prestamo_id');
          end if;
        elsif coalesce((pr->>'conocido')::boolean, false) then
          -- (el banco mismo nombra a uno DADO DE ALTA: es ese, con su cuenta, aunque de fuera venga solo un nombre. Antes salía
          -- «todavía no está dado de alta» de un préstamo que sí lo estaba, y su dinero iba a la cuenta de los que no)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          o := jsonb_build_object('prestamo_id', pr->>'prestamo_id');
        else
          -- (el nombre puede venir de la IA: solo letras, números y . & ' -, sin números largos, cuarenta letras)
          v_nom := regexp_replace(coalesce(d->>'prestamista', ''), '[0-9][0-9 .()-]{6,}[0-9]', ' ', 'g');
          v_nom := nullif(left(btrim(regexp_replace(regexp_replace(v_nom, '[^[:alnum:] .&''-]+', ' ', 'g'), '\s+', ' ', 'g')), 40), '');
          v_cta := case when d->>'cuenta' in ('2510', '2520', '2540') then d->>'cuenta' else '2540' end;
          if v_nom is null then
            v_falta := 'Falta decir de quién es el préstamo.';
          end if;
          -- (cuarta vuelta) ¿ese nombre lo dice el banco, o viene de fuera (lo escribió Edgar, o lo entendió la IA)? De fuera va
          -- entre comillas, y si es de la IA se dice: antes salía dentro de la frase de la app como si la app lo supiera
          v_fuera := v_nom is not null and (pr is null or lower(pr->>'prestamista') is distinct from lower(v_nom));
        end if;
        if v_falta is null and not exists (select 1 from cuentas c2 where c2.codigo = v_cta and c2.imputable) then
          v_falta := 'La cuenta de ese préstamo no está en el plan de cuentas.';
        end if;
        o := o || jsonb_strip_nulls(jsonb_build_object('prestamista', v_nom, 'cuenta', v_cta,
                                                       'nombre_de', case when v_fuera and d->>'nombre_de' = 'ia' then 'ia' end));
        v_texto := case when o ? 'linea'
                        then format('Es dinero de tu línea de crédito de %s: %s. Sube lo que debes en la línea; no es el pago de un cliente.',
                                    v_nom, v_usd)
                        else format('Es dinero de un préstamo de %s: %s. Es una deuda, no el pago de un cliente.%s',
                          case when v_nom is null then '…'
                               when v_fuera and d->>'nombre_de' = 'ia' then '«' || v_nom || '» (el nombre es lo que entendió la IA: el banco no lo dice)'
                               when v_fuera then '«' || v_nom || '»'
                               else v_nom end, v_usd,
                          case when o ? 'prestamo_id' or v_nom is null then '' else ' (Ese préstamo todavía no está dado de alta en la app.)' end) end;
      end if;
    when 'aporte' then
      if m.monto <= 0 then
        v_falta := 'Dinero tuyo a la empresa es dinero que entra, y esto es dinero que salió.';
      else
        v_cta := case when d->>'tipo' = 'aportacion' then '3100' else '2900' end;
        o := jsonb_build_object('tipo', case when v_cta = '3100' then 'aportacion' else 'prestamo_accionista' end, 'cuenta', v_cta);
        v_texto := case when v_cta = '3100' then format('Es dinero tuyo que aportas a la empresa: %s.', v_usd)
                        else format('Es dinero tuyo que le prestas a la empresa: %s (la empresa te lo debe).', v_usd) end;
      end if;
    when 'traspaso' then
      v_cta := nullif(btrim(coalesce(d->>'cuenta', '')), '');
      -- (las cuentas entre las que se traspasa: los bancos y las tarjetas, sin las de paso de los cobros en línea)
      select y->>'nombre', (y->>'tarjeta')::boolean into v_nom, v_tarj
        from jsonb_array_elements(fn_bandeja_cuentas_propias()) y
       where y->>'codigo' = v_cta and y->>'codigo' <> m.cuenta;
      if v_nom is null then
        v_falta := 'Falta decir con cuál de tus cuentas es el traspaso.';
      else
        o := jsonb_build_object('cuenta', v_cta);
        v_texto := case when v_tarj and m.monto < 0 then format('Es el pago de tu tarjeta %s: %s.', v_nom, v_usd)
                        when exists (select 1 from tarjetas t where t.cuenta = m.cuenta) and m.monto > 0
                          then format('Es el pago de esta tarjeta, hecho desde %s: %s.', v_nom, v_usd)
                        when m.monto < 0 then format('Es un traspaso a tu cuenta %s: %s.', v_nom, v_usd)
                        else format('Es un traspaso desde tu cuenta %s: %s.', v_nom, v_usd) end;
      end if;
    when 'cuadrilla' then
      if m.monto >= 0 then
        v_falta := 'El pago a la cuadrilla es dinero que sale, y esto es dinero que entró.';
      elsif to_regprocedure('public.fn_jornal_pago(jsonb)') is null then
        v_falta := 'El reparto de la mano de obra por horas todavía no está instalado.';
      else
        if coalesce(d->>'usuario_id', '') ~ c_uuid then
          select p.nombre into v_nom from perfiles p where p.id = (d->>'usuario_id')::uuid and p.rol <> 'dueno' and coalesce(p.activo, true);
        end if;
        if v_nom is null then
          v_falta := 'Falta decir a quién de la cuadrilla se le pagó (alguien que siga dado de alta).';
        else
          o := jsonb_build_object('usuario_id', d->>'usuario_id');
          v_texto := format('Es el pago a %s, de la cuadrilla: %s. Se reparte entre las obras según sus horas.', v_nom, v_usd);
        end if;
      end if;
    when 'contratista' then
      v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
      select p.nombre || case when p.estado = any (c_activa) then '' else ' (que ya no está en marcha)' end into v_obra from proyectos p where p.id = v_id;
      if coalesce(d->>'proveedor_id', '') ~ c_uuid then
        select p.nombre into v_nom from proveedores p where p.id = (d->>'proveedor_id')::uuid;
      end if;
      if m.monto >= 0 then
        v_falta := 'El pago a un subcontratista es dinero que sale, y esto es dinero que entró.';
      elsif v_obra is null then
        v_falta := 'Falta decir de qué obra es el pago al subcontratista.';
        v_pide := true;
      end if;
      o := jsonb_strip_nulls(jsonb_build_object('cuenta', '5200', 'proyecto_id', case when v_obra is not null then v_id end,
                                                'proveedor_id', case when v_nom is not null then d->>'proveedor_id' end));
      v_texto := format('Es el pago a un subcontratista%s por la obra %s: %s.', coalesce(' (' || v_nom || ')', ''),
                        coalesce(v_obra, '(falta la obra)'), v_usd);
    when 'otro_ingreso' then
      if m.monto <= 0 then
        v_falta := 'Un ingreso es dinero que entra, y esto es dinero que salió.';
      else
        v_cta := case when d->>'cuenta' = '4910' then '4910' else '4900' end;
        o := jsonb_build_object('cuenta', v_cta);
        -- (24-dic) QUE CUENTA COMO GANANCIA DEL NEGOCIO se dice: sin eso, lo suyo (la renta de una casa) pasaba por aquí sin que se notara
        v_texto := format('%s: %s. Sube lo que gana la empresa. No es el pago de una factura ni dinero tuyo.',
                          case when v_cta = '4910' then 'Son intereses que el banco le paga al negocio' else 'Es otro ingreso del negocio (una recompensa, un premio)' end,
                          v_usd);
      end if;
    when 'banco' then
      v_i := case when coalesce(d->>'opcion', '') ~ '^[0-9]{1,2}$' then (d->>'opcion')::int end;
      v_op := case when v_i is not null and jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'->v_i end;
      if v_op is null or jsonb_typeof(v_op) <> 'object' then
        v_falta := 'Esa opción ya no está entre las que el banco propone para este movimiento.';
        v_cambio := d ? 'huella';
      elsif d ? 'huella' and d->>'huella' is distinct from fn_bandeja_opcion_huella(v_op) then
        -- (c6 rehízo sus opciones desde que se enseñó: lo que hay hoy en ese número es otra cosa)
        v_falta := 'Lo que el banco proponía para este movimiento cambió desde que lo viste: mira lo que propone ahora.';
        v_cambio := true;
      elsif not (coalesce(v_op->>'llamar', '') = any (fn_bandeja_puertas())) then
        v_falta := 'Esa opción se contesta en «Más opciones».';
      elsif v_op->>'llamar' = 'fn_banco_cobrar' and jsonb_typeof(v_op->'args'->'p_aplicaciones') = 'array'
            and exists (select 1
                          from jsonb_array_elements(v_op->'args'->'p_aplicaciones') y
                          join facturas_cobro fc on fc.id = case when y->>'factura_id' ~ '^-?[0-9]{1,18}$' then (y->>'factura_id')::bigint end
                         where coalesce(fc.saldo_cxc, 0) + coalesce(fc.saldo_retencion, 0) <= 0) then
        -- (quinta vuelta) LA OPCIÓN SE QUEDÓ VIEJA: c6 no rehace sus opciones hasta el siguiente «Casar», y esa factura ya quedó
        -- cobrada por otro lado (otra respuesta de esta misma sesión). Antes la caja la daba por buena («Es el cobro de la factura
        -- #…») y al tocar «Así es» salía el texto crudo de la puerta («…tiene abiertos 0.00 en 1110 y esta aplicación le cobra…»)
        v_falta := format('La factura #%s ya quedó cobrada: lo que el banco proponía aquí se quedó viejo. Dime abajo qué es este depósito, o '
                          'elígelo en la lista.',
                          (select fc.num from jsonb_array_elements(v_op->'args'->'p_aplicaciones') y
                             join facturas_cobro fc on fc.id = case when y->>'factura_id' ~ '^-?[0-9]{1,18}$' then (y->>'factura_id')::bigint end
                            where coalesce(fc.saldo_cxc, 0) + coalesce(fc.saldo_retencion, 0) <= 0 limit 1));
      else
        -- (6b) LOS MONTOS QUE LA OPCIÓN PIDE y Edgar escribe (el capital y el interés de su estado de cuenta) se leen aquí, antes
        -- de llegar a la puerta: con coma decimal no se leen (se pide con punto), y lo que entra a la puerta va limpio («1,000.00»
        -- → «1000.00»). (C-F2) Con un blanco dentro del número («1 400.00») tampoco se leen: no es un monto
        c := case when jsonb_typeof(d->'campos') = 'object' then d->'campos' end;
        if c is not null then
          foreach v_id in array fn_bandeja_opcion_pide(v_op) loop
            if v_id in ('p_capital', 'p_interes') and nullif(btrim(coalesce(c->>v_id, '')), '') is not null then
              v_int := fn_bandeja_monto_escrito(c->>v_id);
              if v_int = 'coma' then
                v_falta := 'Escribe los centavos con punto, como 61.37.';
              elsif v_int = 'espacio' or fn_bandeja_num(v_int) is null or fn_bandeja_num(v_int) < 0 then
                v_falta := coalesce(v_falta, 'Eso no es un monto: escríbelo con números, como 61.37.');
              else
                c := c || jsonb_build_object(v_id, v_int);
              end if;
            end if;
          end loop;
        end if;
        o := jsonb_strip_nulls(jsonb_build_object(
               'opcion', v_i, 'llamar', v_op->>'llamar', 'huella', fn_bandeja_opcion_huella(v_op),
               'pide', nullif(to_jsonb(fn_bandeja_opcion_pide(v_op)), '[]'::jsonb),
               'campos', c));
        v_texto := fn_bandeja_opcion_texto(v_op, m.monto, m.id);
        -- (6b) «CON LO QUE DICE SU ESTADO DE CUENTA», con los dos montos ya escritos: el texto dice LO QUE ENTRA (es lo que queda en
        -- «Registrado: …» y en «Lo que contestaste estos días»), no la pregunta («Dime cuánto bajó la deuda…»)
        if v_falta is null and v_op->>'llamar' = 'fn_prestamo_cuota' and v_op->'pide' ?& array['p_capital', 'p_interes']
           and fn_bandeja_num(c->>'p_capital') is not null and fn_bandeja_num(c->>'p_interes') is not null then
          v_texto := format('Es un pago a %s: %s (%s bajan la deuda y %s son intereses, según su estado de cuenta).',
                            coalesce((select p.prestamista from prestamos p
                                       where p.id = case when coalesce(v_op->'args'->>'p_prestamo', '') ~ c_uuid
                                                         then (v_op->'args'->>'p_prestamo')::uuid end), 'un préstamo'),
                            v_usd, fn_bandeja_usd(fn_bandeja_num(c->>'p_capital')), fn_bandeja_usd(fn_bandeja_num(c->>'p_interes')));
        end if;
      end if;
    else
      raise exception using errcode = '22023',
        message = format('«%s» no está en la lista de lo que la Bandeja sabe registrar.', coalesce(p_accion, ''));
  end case;
  return jsonb_strip_nulls(jsonb_build_object(
    'ok', v_falta is null, 'accion', p_accion, 'datos', o, 'texto', v_texto, 'falta', v_falta, 'pide_obra', case when v_pide then true end,
    'cambio', case when v_cambio then true end,
    -- (quinta vuelta) LA OPCIÓN DEL BANCO QUE SE VALIDÓ, tal cual la guarda c6 (su puerta y sus argumentos): la pantalla la compara
    -- con el botón que Edgar tocó y, si no es la misma, no enseña la caja (el segundo candado de «el botón que toco es lo que se
    -- registra»; el primero es el número de la opción EN LA BASE, que la pantalla ya no cuenta sobre su lista recortada)
    'opcion_banco', case when p_accion = 'banco' and v_falta is null
                         then jsonb_build_object('llamar', v_op->>'llamar', 'args', coalesce(v_op->'args', '{}'::jsonb)) end));
end $$;
revoke execute on function public.fn_bandeja_validar(uuid, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_validar(uuid, text, jsonb) to authenticated;
comment on function public.fn_bandeja_validar(uuid, text, jsonb) is 'c17: valida una acción de la lista cerrada para un movimiento pendiente contra las cuentas, las obras, las facturas y los montos de la base: {ok, accion, datos, texto llano, falta, pide_obra, cambio, opcion_banco (de una opción de c6: su puerta y sus argumentos)}. No escribe nada. Otra acción, 22023.';


-- ---------------------------------------------------------------------
-- 9. RECORDAR lo que Edgar dijo de una contraparte (bandeja_memoria).
-- ---------------------------------------------------------------------
-- La plantilla de una acción ya validada: lo que vale para el próximo
-- movimiento de esa contraparte. Nunca una obra fija ni una factura: un
-- gasto de obra guarda «obra: dia» (la del día de la cuadrilla, o se
-- pregunta); un cobro o un anticipo guardan la obra del cliente (para
-- buscar SUS facturas la próxima vez).
create or replace function public.fn_bandeja_recordar(p_movimiento uuid, p_accion text, p_datos jsonb, p_solo boolean, p_origen text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  m       movimientos_banco;
  c       jsonb;
  t       jsonb;
  v_txt   text;
  v_solo  boolean;
  v_pid   text;
  v_sg    text;
  sg      jsonb;
  r       bandeja_memoria;
begin
  v_quien := fn_bandeja_quien();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    return null;
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (lo que sugería la descripción de ESTE movimiento: con ello se sabe después si otro del mismo nombre es lo mismo)
  sg := case when m.monto < 0 then fn_bandeja_sugerida(m.desc_norm) end;
  v_sg := case when sg is not null then (sg->>'accion') || '|' || coalesce(sg->>'cuenta', '') end;
  if not (c ? 'clave') or (c->>'clase') not in ('comercio', 'zelle_a', 'zelle_de', 'deposito', 'procesador')
     or p_accion not in ('gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista', 'otro_ingreso') then
    return null;   -- no dice quién (un cheque, el cajero) o no es algo que se recuerde (una opción de c6)
  end if;
  -- (un procesador de tarjetas deposita lo de MUCHOS clientes: de él no se recuerda «paga la obra X»)
  if c->>'clase' = 'procesador' and p_accion in ('cobro', 'anticipo') then
    return null;
  end if;
  -- (cuarta vuelta) LO QUE SALE HACIA UN PRESTAMISTA es la cuota de un préstamo: de él no se recuerda «es un gasto» (las cuotas
  -- siguientes dejaban de avisar y salían como «Intereses · ya me lo dijiste», y con «que entre solo» entraban sin un toque)
  if m.monto < 0 and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla') and fn_bandeja_prestamista(m.desc_norm) is not null then
    return null;
  end if;
  -- (sexta vuelta) ni lo de una línea de crédito dada de alta: la app ya la reconoce por cómo la escribe el banco, y la clave de
  -- su contraparte puede ser la misma que la de las cuotas de un préstamo a plazo del mismo prestamista
  -- (6b: sea cual sea la respuesta —también la que entra con su porqué—: la tarjeta de una línea no ofrece «Recordarlo», y lo
  -- dice fn_bandeja_leer con `no_recordar`)
  if (p_accion = 'prestamo' and coalesce(p_datos->>'linea', '') = 'true') or fn_bandeja_prestamista(m.desc_norm)->>'por' = 'linea' then
    return null;
  end if;
  case p_accion
    when 'gasto' then
      t := jsonb_strip_nulls(jsonb_build_object(
             'cuenta', p_datos->>'cuenta',
             'obra', case when (select k.regla_obra from cuentas k where k.codigo = p_datos->>'cuenta') = 'obligatoria' then 'dia' end));
      v_txt := format('%s → %s%s', c->>'nombre', fn_bandeja_cuenta_llana(p_datos->>'cuenta'),
                      case when t ? 'obra' then ' (la obra, la del día de la cuadrilla; si no, te la pregunto)' else '' end);
    when 'personal' then
      -- (23-dic, C-F45) EN UN DEPÓSITO: lo recordado de ese remitente como cobro o anticipo NO se pisa (fn_bandeja_hacer lo dice en
      -- la nota); y «mío» solo se recuerda de una persona por Zelle (lo siguiente de un depósito sin nombre, o de una empresa,
      -- puede ser otra cosa). Se guarda cuál de las dos era (`tipo`)
      if m.monto > 0 and exists (select 1 from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo')) then
        return null;
      end if;
      if m.monto > 0 and p_datos->>'tipo' = 'mio' and c->>'clase' <> 'zelle_de' then
        return null;
      end if;
      t := case when m.monto > 0 and p_datos->>'tipo' in ('mio', 'devolucion') then jsonb_build_object('tipo', p_datos->>'tipo') else '{}'::jsonb end;
      v_txt := case when t->>'tipo' = 'mio' then format('%s → lo que te manda es tuyo, no de la empresa', c->>'nombre')
                    else format('%s → es tuyo, no de la empresa', c->>'nombre') end;
    when 'cobro', 'anticipo' then
      select min(x->>'proyecto_id') into v_pid from jsonb_array_elements(coalesce(p_datos->'facturas', '[]'::jsonb)) x
      having count(distinct x->>'proyecto_id') = 1;
      v_pid := coalesce(p_datos->>'proyecto_id', v_pid);
      if v_pid is null then
        return null;   -- cobró facturas de varias obras: no hay un cliente que recordar
      end if;
      t := jsonb_build_object('proyecto_id', v_pid);
      v_txt := format('%s → paga la obra %s', c->>'nombre', coalesce((select p.nombre from proyectos p where p.id = v_pid), v_pid));
      p_accion := 'cobro';
    when 'prestamo' then
      t := jsonb_strip_nulls(jsonb_build_object('prestamo_id', p_datos->>'prestamo_id', 'prestamista', p_datos->>'prestamista',
                                                'cuenta', p_datos->>'cuenta'));
      v_txt := format('%s → dinero de un préstamo (%s)', c->>'nombre', coalesce(p_datos->>'prestamista', 'un prestamista'));
    when 'aporte' then
      t := jsonb_build_object('tipo', p_datos->>'tipo');
      v_txt := format('%s → dinero tuyo a la empresa', c->>'nombre');
    when 'traspaso' then
      t := jsonb_build_object('cuenta', p_datos->>'cuenta');
      v_txt := format('%s → entre tus cuentas (%s)', c->>'nombre', coalesce((select k.nombre from cuentas k where k.codigo = p_datos->>'cuenta'), ''));
    when 'cuadrilla' then
      t := jsonb_build_object('usuario_id', p_datos->>'usuario_id');
      v_txt := format('%s → pago a la cuadrilla', c->>'nombre');
    when 'contratista' then
      t := jsonb_strip_nulls(jsonb_build_object('proveedor_id', p_datos->>'proveedor_id'));
      v_txt := format('%s → pago a un subcontratista (te pregunto la obra)', c->>'nombre');
    else
      t := jsonb_build_object('cuenta', p_datos->>'cuenta');
      v_txt := format('%s → otros ingresos', c->>'nombre');
  end case;
  -- «que entre solo»: solo un comercio, y solo lo que NO lleva obra (un gasto general, o algo personal). Un costo de obra se
  -- PROPONE cada vez con la obra del día: qué obra fue no lo sabe una regla, y de esas compras suele llegar el recibo
  -- (14-dic, C-F30) ni el material a la bodega (13xx): es material de obras, que se decide cada vez
  v_solo := coalesce(p_solo, false) and c->>'clase' = 'comercio'
            and (p_accion = 'personal' or (p_accion = 'gasto' and not (t ? 'obra') and coalesce(t->>'cuenta', '') not like '13%'));
  perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
  insert into bandeja_memoria as bm (clave, nombre, clase, accion, datos, texto, solo, activa, origen, creada_por, sugerida, privado, solo_desde)
  values (c->>'clave', c->>'nombre', c->>'clase', p_accion, t, v_txt, v_solo, true,
          case when p_origen in ('grupo', 'dimelo') then p_origen else 'tarjeta' end, v_quien, v_sg,
          -- (el nombre de quien manda o recibe sale de un correo: no va a la IA)
          c->>'clase' in ('zelle_a', 'zelle_de', 'deposito')
          and concat_ws(' ', m.descripcion, m.memo) ~ '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}',
          case when v_solo then clock_timestamp() end)
  on conflict (clave) do update
     set accion = excluded.accion, datos = excluded.datos, texto = excluded.texto, nombre = excluded.nombre, clase = excluded.clase,
         sugerida = excluded.sugerida, privado = excluded.privado,
         -- (lo que ya entraba solo sigue entrando solo si la acción es la misma; si cambia, hay que volver a decirlo)
         solo = excluded.solo or (bm.solo and bm.accion = excluded.accion and bm.datos = excluded.datos and p_solo is null
                                  and not (excluded.datos ? 'obra')),
         -- (desde cuándo: si ya entraba solo con esto mismo, desde entonces; si se enciende ahora, desde ahora)
         solo_desde = case when bm.solo and bm.accion = excluded.accion and bm.datos = excluded.datos and not (excluded.datos ? 'obra')
                                and (excluded.solo or p_solo is null) then coalesce(bm.solo_desde, clock_timestamp())
                           when excluded.solo then clock_timestamp() end,
         activa = true, origen = excluded.origen, cambiada_por = v_quien, cambiada_el = now()
  returning * into r;
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_strip_nulls(jsonb_build_object(
    'clave', r.clave, 'nombre', r.nombre, 'texto', r.texto, 'solo', r.solo,
    'solo_no', case when coalesce(p_solo, false) and not r.solo
                    then case when t ? 'obra' then 'Lo que va a una obra no entra solo: te lo propongo cada vez con la obra del día.'
                              when coalesce(t->>'cuenta', '') like '13%' then 'El material a la bodega no entra solo: te lo pregunto cada vez.'
                              else 'Solo los cargos de un comercio (un gasto general o algo personal) pueden entrar solos.' end end));
end $$;
revoke execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) to authenticated;
comment on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) is 'c17: guarda en bandeja_memoria lo que Edgar dijo de la contraparte de ese movimiento (la plantilla de la acción, sin obra fija ni factura); «solo» únicamente para un comercio con un gasto que no lleva obra o con algo personal. Nulo si la contraparte no dice quién, si es un procesador de tarjetas (cobra por muchos clientes) o si la acción no se recuerda; y, de un depósito personal (C-F45), si lo recordado de ese remitente es un cobro o un anticipo (no se pisa) o si «mío» no viene de una persona por Zelle.';

-- Lo que Edgar cambia de lo recordado: {clave, activa} (darlo de baja o de
-- alta otra vez) y/o {clave, solo} (que entre solo, o que deje de entrar).
create or replace function public.fn_bandeja_memoria(p jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  r       bandeja_memoria;
begin
  v_quien := fn_bandeja_quien();
  select * into r from bandeja_memoria where clave = p->>'clave';
  if not found then
    raise exception using errcode = '22023', message = 'Eso no está entre lo que la Bandeja recuerda.';
  end if;
  if p ? 'solo' and (p->>'solo')::boolean and not (r.clase = 'comercio' and r.accion in ('gasto', 'personal')) then
    raise exception using errcode = 'MX008',
      message = 'Solo los cargos de un comercio (un gasto o algo personal) pueden entrar solos: un depósito, un Zelle o un préstamo siempre se te preguntan.';
  end if;
  if p ? 'solo' and (p->>'solo')::boolean and r.datos ? 'obra' then
    raise exception using errcode = 'MX008',
      message = 'Lo que va a una obra no entra solo: te lo propongo cada vez con la obra del día (qué obra fue no lo sabe una regla, y de esas compras suele llegar el recibo).';
  end if;
  -- (cuarta vuelta) lo que se le paga a un prestamista es la cuota de un préstamo: nunca entra solo
  if p ? 'solo' and (p->>'solo')::boolean and fn_bandeja_prestamista(r.nombre) is not null then
    raise exception using errcode = 'MX008',
      message = 'Lo que se le paga a un prestamista es la cuota de un préstamo (una parte baja la deuda y otra son intereses): no entra solo, se te pregunta.';
  end if;
  perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
  update bandeja_memoria
     set activa = coalesce((p->>'activa')::boolean, activa),
         solo = coalesce((p->>'solo')::boolean, solo) and coalesce((p->>'activa')::boolean, activa),
         -- (desde cuándo entra solo: si se enciende ahora, desde ahora; lo que ya esperaba en la Bandeja no entra)
         solo_desde = case when coalesce((p->>'solo')::boolean, solo) and coalesce((p->>'activa')::boolean, activa)
                           then case when solo then coalesce(solo_desde, clock_timestamp()) else clock_timestamp() end end,
         cambiada_por = v_quien, cambiada_el = now()
   where clave = r.clave
  returning * into r;
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_build_object('clave', r.clave, 'nombre', r.nombre, 'texto', r.texto, 'solo', r.solo, 'activa', r.activa);
end $$;
revoke execute on function public.fn_bandeja_memoria(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_memoria(jsonb) to authenticated;
comment on function public.fn_bandeja_memoria(jsonb) is 'c17: cambia lo recordado de una contraparte: {clave, activa} (baja o alta) y/o {clave, solo} (que entre solo o no; solo un comercio con gasto o personal: si no, MX008).';

-- La configuración: {solo: true|false} (lo de «entra solo»), {solo_tope:
-- "500.00"} y {dimelo: true|false}. Queda escrito quién encendió lo de solo.
create or replace function public.fn_bandeja_config(p jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  v_tope  numeric;
  r       bandeja_config;
begin
  v_quien := fn_bandeja_quien();
  if p ? 'solo_tope' then
    v_tope := fn_bandeja_num(p->>'solo_tope');
    if v_tope is null or v_tope < 0 or v_tope > 5000 then
      raise exception using errcode = '22023', message = 'El tope de lo que entra solo es un monto entre 0 y 5,000.00.';
    end if;
  end if;
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config
     set solo = coalesce((p->>'solo')::boolean, solo),
         solo_por = case when (p->>'solo')::boolean then v_quien else solo_por end,
         solo_el = case when (p->>'solo')::boolean then now() else solo_el end,
         solo_tope = coalesce(v_tope, solo_tope),
         dimelo = coalesce((p->>'dimelo')::boolean, dimelo),
         -- (20-dic, C-F43) que el cargo que cuadra exacto con un gasto de Operaciones sin foto entre solo
         solo_sin_foto = coalesce((p->>'solo_sin_foto')::boolean, solo_sin_foto),
         actualizado = now(), actualizado_por = v_quien
   where id = 1
  returning * into r;
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_build_object('solo', r.solo, 'solo_tope', r.solo_tope, 'dimelo', r.dimelo)
         || case when p ? 'solo_sin_foto' then jsonb_build_object('solo_sin_foto', r.solo_sin_foto) else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_bandeja_config(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_config(jsonb) to authenticated;
comment on function public.fn_bandeja_config(jsonb) is 'c17: cambia la configuración de la Bandeja nueva: {solo}, {solo_tope}, {dimelo}, {solo_sin_foto}. Solo el dueño, con su sesión.';


-- ---------------------------------------------------------------------
-- 10. «ASÍ ES»: REGISTRAR una acción de la lista cerrada. Es la única
--     función de esta capa que hace que algo entre al libro, y no escribe
--     en él: valida (fn_bandeja_validar) y llama a la puerta de c6 (o de
--     c10) que corresponde, con las guardas de esa puerta. Devuelve SIEMPRE
--     un resultado (no lanza por lo que la puerta rechace):
--       {hecho: true, hecho_id, estado, asiento, texto, facturas_cobradas,
--        recordado, propuestas_ia, propuestas_ia_iguales}
--       {hecho: false, por_que, pide_motivo?, freno?, sugerido?, pide_obra?,
--        campos?, cambio?, resuelto?, dicho?, fuera?}
--     (cambio: lo que el banco proponía ya es otra cosa; resuelto: casó solo
--     con lo que ya estaba en el libro; dicho: c10 apuntó de quién es el
--     pago y ahora toca repartirlo; fuera: ya no espera respuesta. En los
--     cuatro la pantalla vuelve a leer la Bandeja en vez de insistir.)
--     y nada queda a medias: lo que la puerta rechaza se deshace entero.
--     p_opciones: {fuente (recomendacion | dimelo | grupo | solo | mas),
--     motivo (lo que Edgar escribió), visto (la huella del freno que vio),
--     recordar, solo, dimelo_id, corrio, tanda, ya_esperaban (C-F31: la regla
--     de un comercio aplicada por Edgar a lo que ya esperaba; con fuente
--     «grupo»)}.
--
--     EL FRENO. Las puertas de c6 frenan lo que puede estar dos veces en el
--     libro o va a donde no debe, con un «si de verdad es otra cosa, dilo en
--     el motivo»: para c6, un motivo escrito es «lo leí y aun así». Por eso
--     aquí la puerta se llama SIEMPRE PRIMERO SIN MOTIVO, venga de donde
--     venga la respuesta (la recomendación, la lista, un grupo, lo que
--     entendió la IA). Si la puerta frena, se devuelve lo que dijo, en llano
--     (por_que), con pide_motivo y la HUELLA de ese freno; y un motivo solo lo
--     levanta si llega JUNTO con esa huella (visto): Edgar lo escribió después
--     de leerlo. La frase que Edgar le dijo a la IA NO es un motivo: la
--     escribió antes de saber que había un freno, y no lo contesta. (Antes
--     viajaba como motivo y apagaba todos los frenos: el gasto de un recibo
--     ya subido entraba dos veces, la nómina a un gasto, y una «comisión» del
--     45 % cerraba la factura de un cliente que pagó la mitad.)
--
--     LO QUE c6 SIEMPRE PIDE POR ESCRITO (lo que va al patrimonio del dueño
--     —«es mío», dinero suyo a la empresa— y los otros ingresos) lleva su
--     línea: la que Edgar escribe o, en «es mío», la de esta capa (es SU
--     respuesta, o su regla). Pero una línea escrita apagaría también los
--     demás frenos de la puerta; así que ANTES se ENSAYA la puerta sin motivo
--     con una cuenta de gasto corriente, en una subtransacción que siempre se
--     deshace (fn_bandeja_ensayo): solo si c6 no tiene nada que decir de ese
--     movimiento se registra con la línea. Lo que ENTRA SOLO pasa por lo
--     mismo: nada entra solo si la puerta, hoy, lo frenaría.
--
--     EL FRENO DE ESTA CAPA (tercera vuelta). Lo que la app sabe de un
--     DEPÓSITO —el banco mismo nombra a un prestamista, o c6 reconoce que lo
--     manda el propio Edgar— antes solo lo miraba la recomendación: con una
--     factura por ese mismo monto, «es el cobro de esa factura» (de la
--     lista, de la IA o del botón de c6 que cobra) entraba sin un aviso. Ahora
--     la respuesta que lo trata como dinero de un cliente (cobro, anticipo,
--     otro ingreso, la devolución de una compra, la opción de c6 que cobra)
--     FRENA aquí, en llano y con su huella como los frenos de c6 (la puerta
--     real se ENSAYA para decir de una vez lo que diga también c6): solo
--     entra si Edgar lo lee y escribe por qué. Y cuando la respuesta ES la que
--     dice el banco (un préstamo, dinero suyo) y c6 la frena por si fuera un
--     cobro, el texto no manda a cobrar la factura: dice que el banco mismo
--     lo tiene por un préstamo (o por dinero de Edgar) y pide confirmarlo.
-- ---------------------------------------------------------------------
-- LA PUERTA de una acción ya validada: la de c6 (o la de c10) que le toca,
-- con el motivo que se le dé (o ninguno). Lo que la puerta rechace, lo lanza.
create or replace function public.fn_bandeja_puerta(p_movimiento uuid, p_accion text, p_datos jsonb, p_motivo text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  d       jsonb := coalesce(p_datos, '{}'::jsonb);
  m       movimientos_banco;
  x       jsonb;
  v_args  jsonb;
  v_fn    text;
  v_sql   text;
  v_res   jsonb;
  p       text;
begin
  perform fn_bandeja_quien();
  select * into m from movimientos_banco where id = p_movimiento;
  case p_accion
    when 'gasto' then
      -- (14-dic, C-F30) REPARTIDO ENTRE OBRAS: una línea por obra, con su parte (ya validadas: suman el cargo al centavo)
      if jsonb_typeof(d->'partes') = 'array' then
        return fn_banco_clasificar(m.id, (select jsonb_agg(jsonb_build_object('cuenta', d->>'cuenta', 'proyecto_id', t.a->>'proyecto_id',
                                                                              'monto', t.a->>'monto') order by t.n)
                                            from jsonb_array_elements(d->'partes') with ordinality as t(a, n)), p_motivo);
      end if;
      -- (20-dic, C-F43) CON SU GASTO DE OPERACIONES SIN FOTO: la línea lleva el recibo (y «exacto», si entra solo: la puerta exige
      -- entonces que siga siendo el único). La cuenta, la obra y el CO que van aquí son los que la validación acaba de leer del
      -- gasto (fn_bandeja_validar: si la pantalla mandó otros, ya contestó «cambió» y no se llega aquí). La puerta los toma otra
      -- vez del gasto, con él ya quieto, y si entre la validación y el candado cambiaron, no registra
      if d ? 'recibo' then
        return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                 'cuenta', d->>'cuenta', 'proyecto_id', d->>'proyecto_id', 'co', d->>'co', 'recibo', d->'recibo',
                 'exacto', case when d->>'exacto' = 'true' then true end))), p_motivo);
      end if;
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'cuenta', d->>'cuenta', 'proyecto_id', d->>'proyecto_id'))), p_motivo);
    when 'personal' then
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_build_object('cuenta', '3200')), p_motivo);
    when 'cobro' then
      -- cada factura: lo que va a lo que se le debe y, si lo hay, lo que va a su retención
      select jsonb_agg(z.a order by z.n, z.k) into v_args
        from (select t.n, 1 as k,
                     jsonb_build_object('factura_id', (t.a->>'id')::bigint,
                                        'monto', ((t.a->>'monto')::numeric - coalesce((t.a->>'retencion')::numeric, 0))::text) as a
                from jsonb_array_elements(d->'facturas') with ordinality as t(a, n)
               where (t.a->>'monto')::numeric - coalesce((t.a->>'retencion')::numeric, 0) > 0
              union all
              select t.n, 2, jsonb_build_object('factura_id', (t.a->>'id')::bigint, 'monto', t.a->>'retencion', 'es_retencion', true)
                from jsonb_array_elements(d->'facturas') with ordinality as t(a, n)
               where coalesce((t.a->>'retencion')::numeric, 0) > 0) z;
      if d ? 'comision' then
        v_args := v_args || jsonb_build_array(jsonb_build_object('comision', d->>'comision'));
      end if;
      return fn_banco_cobrar(m.id, v_args, p_motivo);
    when 'anticipo' then
      return fn_banco_cobrar(m.id, jsonb_build_array(jsonb_build_object('proyecto_id', d->>'proyecto_id', 'monto', m.monto::text)), p_motivo);
    when 'prestamo', 'aporte', 'otro_ingreso' then
      -- (sexta vuelta) el pago de una línea de crédito con intereses: lo que baja la deuda a su cuenta y los intereses a su gasto
      -- (las dos líneas suman el cargo al centavo; si todo fue de intereses, una sola)
      if p_accion = 'prestamo' and m.monto < 0 and coalesce(fn_bandeja_num(d->>'interes'), 0) > 0 then
        return fn_banco_clasificar(m.id, case when fn_bandeja_num(d->>'interes') >= abs(m.monto)
                 then jsonb_build_array(jsonb_build_object('cuenta', d->>'cuenta_interes'))
                 else jsonb_build_array(
                        jsonb_build_object('cuenta', d->>'cuenta', 'monto', (abs(m.monto) - fn_bandeja_num(d->>'interes'))::text),
                        jsonb_build_object('cuenta', d->>'cuenta_interes', 'monto', fn_bandeja_num(d->>'interes')::text)) end, p_motivo);
      end if;
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_build_object('cuenta', d->>'cuenta')), p_motivo);
    when 'traspaso' then
      return fn_banco_transferencia(m.id, d->>'cuenta', p_motivo);
    when 'cuadrilla' then
      execute 'select public.fn_jornal_pago($1)'
        using jsonb_build_object('movimiento_id', m.id, 'usuario_id', d->>'usuario_id') into v_res;
      return v_res;
    when 'contratista' then
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'cuenta', '5200', 'proyecto_id', d->>'proyecto_id',
               'tercero_tipo', case when d ? 'proveedor_id' then 'proveedor' end, 'tercero_id', d->>'proveedor_id'))), p_motivo);
    when 'banco' then
      -- la opción de c6, TAL CUAL la guardó (la huella ya se comprobó al validar): su puerta y sus argumentos; de fuera solo
      -- entran los datos que ella misma pide (el capital y el interés de una cuota) y el motivo
      x := m.propuesta->'opciones'->((d->>'opcion')::int);
      v_fn := x->>'llamar';
      v_args := coalesce(x->'args', '{}'::jsonb) || jsonb_build_object('p_movimiento', m.id);
      foreach p in array fn_bandeja_opcion_pide(x) loop
        if p not in ('p_motivo', 'p_notas', 'p_partidas.motivo') then
          v_args := v_args || jsonb_build_object(p, btrim(d->'campos'->>p));
        end if;
      end loop;
      if p_motivo is not null then
        if v_fn = 'fn_banco_pagar_proveedor' then
          v_args := v_args || jsonb_build_object('p_partidas', jsonb_build_object(
                      'motivo', p_motivo,
                      'partidas', case when jsonb_typeof(v_args->'p_partidas') = 'array' then v_args->'p_partidas'
                                       else v_args->'p_partidas'->'partidas' end));
        else
          v_args := v_args || jsonb_build_object(case when v_fn = 'fn_banco_cobrar' then 'p_notas' else 'p_motivo' end, p_motivo);
        end if;
      end if;
      select format('select public.%I(%s)', pr.proname,
                    string_agg(format('%I => %s', a.nombre,
                                      case when a.tipo = 'jsonb'::regtype::oid then format('($1->%L)', a.nombre)
                                           else format('($1->>%L)::%s', a.nombre, a.tipo::regtype) end), ', ' order by a.i))
        into v_sql
        from pg_proc pr
        cross join lateral (select n.nombre, t.tipo, n.i
                              from unnest(pr.proargnames) with ordinality as n(nombre, i)
                              join unnest(pr.proargtypes::oid[]) with ordinality as t(tipo, i) using (i)) a
       where pr.pronamespace = 'public'::regnamespace and pr.proname = v_fn and v_fn = any (fn_bandeja_puertas())
         and v_args ? a.nombre
       group by pr.oid, pr.proname
       limit 1;
      if v_sql is null then
        raise exception using errcode = 'MX008', message = 'Esa opción se contesta en «Más opciones».';
      end if;
      execute v_sql using v_args into v_res;
      return v_res;
    else
      raise exception using errcode = '22023', message = 'Esa acción no tiene puerta.';
  end case;
end $$;
revoke execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) to authenticated;
comment on function public.fn_bandeja_puerta(uuid, text, jsonb, text) is 'c17: llama a la puerta de c6 (o de c10) de una acción ya validada, con el motivo que se le dé (o ninguno). Lo que la puerta rechace, lo lanza. La usa fn_bandeja_hacer; por sí sola no deja rastro.';

-- EL ENSAYO: ¿qué diría la puerta de c6 de este movimiento SIN motivo, si la
-- respuesta fuera un gasto corriente? Se la llama de verdad con una cuenta
-- neutra («Otros gastos») dentro de una subtransacción que SIEMPRE se
-- deshace: nada queda. Nulo = c6 no tiene nada que decir (ni su recibo, ni
-- una factura que lo explique, ni la nómina, ni una partida de antes del
-- corte…); si frena, {codigo, mensaje} con lo que dijo.
create or replace function public.fn_bandeja_ensayo(p_movimiento uuid) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_neutra text;
begin
  perform fn_bandeja_quien();
  select k.codigo into v_neutra
    from cuentas k
   where k.codigo in ('7900', '6500', '6130') and k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true)
     and k.tipo in ('gasto', 'otro_gasto') and k.regla_obra is distinct from 'obligatoria'
   order by (k.codigo = '7900') desc, k.codigo
   limit 1;
  if v_neutra is null then
    return jsonb_build_object('codigo', 'MX004', 'mensaje', 'No hay en el plan una cuenta de gasto corriente con la que comprobar este movimiento.');
  end if;
  begin
    perform fn_banco_clasificar(p_movimiento, jsonb_build_array(jsonb_build_object('cuenta', v_neutra)), null);
    raise exception using errcode = 'MXB00', message = 'el ensayo se deshace siempre';
  exception
    when sqlstate 'MXB00' then
      return null;
    when others then
      if sqlstate !~ '^MX' and sqlstate not in ('22023', '22007', '23514') then
        raise;
      end if;
      return jsonb_build_object('codigo', sqlstate, 'mensaje', sqlerrm);
  end;
end $$;
revoke execute on function public.fn_bandeja_ensayo(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_ensayo(uuid) to authenticated;
comment on function public.fn_bandeja_ensayo(uuid) is 'c17: ensaya la puerta de c6 sin motivo con una cuenta de gasto corriente, en una subtransacción que siempre se deshace: nulo si c6 no frenaría ese movimiento; si no, {codigo, mensaje}. Nada queda.';

-- UNA SOLA APP, al cobrar: lo que un cobro del libro deja dicho en
-- Proyectos, para cada factura que ese cobro tocó:
--   · sin saldo en el libro → queda cobrada (pagada, cobrada_el);
--   · con saldo todavía (un pago a cuenta) → queda lo abonado (cobrado);
--   · y «Cobrado» del proyecto (finanzas_proyecto.cobrado, la casilla que
--     Edgar lleva a mano: la app pregunta al marcar una factura) sube lo
--     que haga falta para no quedar por debajo de lo que sus facturas dicen
--     cobrado, y nunca más que lo que este cobro aplicó. (La #1110 no
--     cuenta en lo cobrado de la obra: la regla 5 de Proyectos.)
--   · (C-P3 paquete B, 9-dic) y EL HITO de la factura que queda cobrada pasa
--     de «facturado» a «cobrado» (fn_bandeja_hito_cobrado, abajo).
-- Devuelve lo que cambió, con cómo estaba: [{id, num, que, pagada,
-- cobrada_el, cobrado, proyecto_id, sumado, cobrado_obra (en cuánto quedó
-- «Cobrado» de la obra, si sumó), hito: {id, antes}}]. Deshacer lo
-- devuelve.
--
-- (C-P3 paquete B, 9-dic) «COBRADO» Y EL HITO, DESPUÉS DEL CORTE. Hasta el
-- corte de la facturación (1-ene-2027) quien dejaba dicho en la ficha que
-- una factura se cobró era la función de QuickBooks (qb): la marcaba pagada
-- y, si su monto cuadraba con su hito a ±$1, pasaba el hito a «cobrado» y le
-- sumaba el total a «Cobrado». De las facturas que emite la app, qb no sabe
-- nada. Y ya en diciembre, cuando esta capa marcaba primero la factura, qb
-- no tocaba el hito («ya la había marcado otro»): se quedaba en «facturado»
-- (el portal del cliente dice «Invoiced» en vez de «Paid») hasta que Edgar
-- tocaba «Ya cobré», y entonces la app le ofrecía sumar OTRA VEZ ese dinero
-- a «Cobrado». Un pago en línea (p1) ni siquiera marcaba la factura: p1 no
-- toca la ficha. Ahora:
--   · EL HITO (fn_bandeja_hito_cobrado): la MISMA regla de qb. La factura ya
--     está marcada cobrada, no está anulada, tiene hito, su monto cuadra con
--     el del hito a ±$1, y el hito está en «facturado»: pasa a «cobrado».
--     NUNCA HACIA ATRÁS: uno ya cobrado no se toca, uno «pendiente» tampoco
--     (alguien lo devolvió a mano), y si el monto no cuadra se queda como
--     está (lo dice el control 64 de la facturación, y lo marca Edgar). NO
--     SUMA NADA a «Cobrado»: lo cobrado lo sube quien marca la factura, una
--     vez, con la regla de abajo.
--   · «COBRADO» (fn_bandeja_cobrado_sube): la regla de siempre de esta capa,
--     ahora en un solo sitio: sube lo que falte para llegar a lo que las
--     facturas de la obra dicen cobrado (las marcadas, enteras; las demás,
--     su abono; sin la #1110 ni las anuladas), y nunca más que el tope que
--     se le da (lo que aplicó el cobro). Si «Cobrado» ya lo tenía contado
--     (Edgar lo sumó a mano), no sube nada: NO SE CUENTA DOS VECES. Solo en
--     las obras con contrato escrito en su ficha.
--   · EL TOPE (fn_bandeja_cobrado_tope; 9-dic, segunda revisión). En una
--     obra AL DÍA («Cobrado» no va por detrás de lo que dicen las DEMÁS
--     facturas) la regla de arriba es exacta, y el tope es el de siempre:
--     todo el dinero de la factura (y nunca más que lo que aplicó el cobro).
--     En una obra ATRASADA (un atraso viejo, de Edgar: «Cobrado» por detrás
--     de sus facturas marcadas) la regla no distinguía el dinero nuevo del
--     atraso viejo: con una factura subía también parte del atraso, y la que
--     se desmarcó a mano (su pago se devolvió) sin bajar «Cobrado» y se
--     cobraba otra vez se sumaba OTRA VEZ. Ahí el tope es EL DINERO NUEVO DE
--     ESA FACTURA: lo que el libro tiene cobrado de ella MENOS el abono que
--     la ficha ya le tenía contado (facturas.cobrado: al marcarla, la ficha
--     lo deja en su monto; quien la desmarca sin tocarlo lo deja ahí). Y LO
--     QUE ESTA CAPA RECUERDA de esa factura: cada marca apunta cuánto sumó y
--     en cuánto dejó «Cobrado» (sumado y cobrado_obra, en el registro de la
--     tarjeta y en el rastro de la rutina); al marcarla otra vez, si
--     «Cobrado» no ha bajado de como quedó entonces, lo que aquella marca
--     sumó sigue dentro y no se suma otra vez (aunque alguien pusiera su
--     abono en cero); y si bajó (Edgar lo restó a mano al desmarcarla), ese
--     dinero vuelve (aunque el abono se quedara puesto). El atraso viejo NO
--     lo pone al día esta capa: lo avisa la ficha («Cobrado no cuadra») y lo
--     corrige Edgar. La memoria es la de esta capa: los registros sin
--     deshacer y el rastro de la rutina (sus últimos 100 renglones).
--   · LO QUE COBRÓ EL LIBRO SIN PASAR POR UNA TARJETA (fn_bandeja_cobradas:
--     un pago en línea, un anticipo aplicado): la rutina de fn_bandeja_solo
--     lo deja dicho igual. Más abajo.
--   · DESHACER (fn_bandeja_deshacer) devuelve el hito a «facturado» solo si
--     lo movió un registro de esta capa y su factura deja de estar cobrada.
create or replace function public.fn_bandeja_hito_cobrado(p_factura bigint) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  f record;
  h record;
begin
  perform fn_bandeja_quien();
  select x.id, x.hito_id, x.monto, coalesce(x.pagada, false) as pagada, coalesce(x.estado, 'emitida') as estado
    into f from facturas x where x.id = p_factura;
  if not found or f.hito_id is null or not f.pagada or f.estado = 'anulada' or f.monto is null then
    return null;
  end if;
  select y.id, y.estado, y.monto into h from hitos y where y.id = f.hito_id for update;
  if not found or h.estado is distinct from 'facturado' or h.monto is null or abs(round(f.monto, 2) - round(h.monto, 2)) > 1 then
    return null;
  end if;
  update hitos set estado = 'cobrado' where id = h.id and estado = 'facturado';
  if not found then
    return null;
  end if;
  return jsonb_build_object('id', h.id, 'antes', 'facturado');
end $$;
revoke execute on function public.fn_bandeja_hito_cobrado(bigint) from public, anon, service_role;
grant  execute on function public.fn_bandeja_hito_cobrado(bigint) to authenticated;
comment on function public.fn_bandeja_hito_cobrado(bigint) is 'c17: (C-P3 paquete B) el hito de una factura que ya está marcada cobrada pasa de «facturado» a «cobrado» si su monto cuadra con el de la factura a ±$1 (la regla de la función de QuickBooks). Nunca hacia atrás: uno cobrado o pendiente no se toca. No suma nada a «Cobrado». Devuelve {id, antes} o nulo. Solo el dueño, con su sesión.';

create or replace function public.fn_bandeja_cobrado_sube(p_proyecto text, p_tope numeric) returns numeric
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_cob numeric;
  v_obj numeric;
  v_sum numeric := 0;
begin
  perform fn_bandeja_quien();
  select fp.cobrado into v_cob from finanzas_proyecto fp where fp.proyecto_id = p_proyecto and fp.contrato is not null for update;
  if found then
    select coalesce(sum(case when coalesce(f2.pagada, false) then coalesce(f2.monto, 0) else coalesce(f2.cobrado, 0) end), 0) into v_obj
      from facturas f2
     where f2.proyecto_id = p_proyecto and f2.num is distinct from '1110' and coalesce(f2.estado, 'emitida') <> 'anulada';
    v_sum := least(greatest(v_obj - coalesce(v_cob, 0), 0), greatest(coalesce(p_tope, 0), 0));
    if v_sum > 0 then
      update finanzas_proyecto set cobrado = round(coalesce(cobrado, 0) + v_sum, 2) where proyecto_id = p_proyecto;
    end if;
  end if;
  return v_sum;
end $$;
revoke execute on function public.fn_bandeja_cobrado_sube(text, numeric) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cobrado_sube(text, numeric) to authenticated;
comment on function public.fn_bandeja_cobrado_sube(text, numeric) is 'c17: sube «Cobrado» de una obra con contrato (finanzas_proyecto.cobrado) lo que falte para llegar a lo que sus facturas dicen cobrado (las marcadas, enteras; las demás, su abono; sin la #1110 ni las anuladas), y nunca más que el tope (fn_bandeja_cobrado_tope): si ya estaba contado, nada. Devuelve lo que sumó. Solo el dueño, con su sesión.';

create or replace function public.fn_bandeja_cobrado_tope(p_factura bigint, p_dinero numeric, p_abono numeric) returns numeric
language plpgsql
set search_path = public, pg_temp
as $$
declare
  f      record;
  v_cob  numeric;
  v_obj  numeric;
  v_base numeric;
  v_sum  numeric;
  v_que  numeric;
begin
  perform fn_bandeja_quien();
  if coalesce(p_dinero, 0) <= 0 then
    return 0;
  end if;
  select x.proyecto_id, coalesce(x.pagada, false) as pagada,
         case when coalesce(x.pagada, false) then coalesce(x.monto, 0) else coalesce(x.cobrado, 0) end as dice
    into f from facturas x where x.id = p_factura;
  if not found then
    return p_dinero;
  end if;
  select coalesce(fp.cobrado, 0) into v_cob from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id and fp.contrato is not null;
  if not found then
    return p_dinero;
  end if;
  -- lo que dicen cobrado las facturas de la obra, ya con esta marcada
  select coalesce(sum(case when coalesce(f2.pagada, false) then coalesce(f2.monto, 0) else coalesce(f2.cobrado, 0) end), 0) into v_obj
    from facturas f2
   where f2.proyecto_id = f.proyecto_id and f2.num is distinct from '1110' and coalesce(f2.estado, 'emitida') <> 'anulada';
  -- AL DÍA con las demás facturas: la regla de siempre es exacta; el tope, todo su dinero
  if v_cob >= v_obj - f.dice then
    return p_dinero;
  end if;
  -- ATRASADA: su dinero nuevo (lo cobrado menos el abono que la ficha ya le tenía contado)
  v_base := greatest(p_dinero - coalesce(p_abono, 0), 0);
  -- y lo que esta capa recuerda: su última marca en pie que sumó (un registro sin deshacer, o el rastro de la rutina)
  if f.pagada then
    select t.sumado, t.quedo into v_sum, v_que
      from (select (y->>'sumado')::numeric as sumado, (y->>'cobrado_obra')::numeric as quedo, o.el
              from bandeja_hechos o
             cross join lateral jsonb_array_elements(case when jsonb_typeof(o.datos->'marcadas') = 'array'
                                                          then o.datos->'marcadas' else '[]'::jsonb end) y
             where o.deshecho_el is null and y->>'id' = p_factura::text and y->>'que' = 'cobrada'
               and y ? 'sumado' and y ? 'cobrado_obra'
            union all
            select (y->>'sumado')::numeric, (y->>'cobrado_obra')::numeric, (y->>'el')::timestamptz
              from bandeja_config g
             cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array'
                                                          then g.solo_ultimo->'cobradas' else '[]'::jsonb end) y
             where g.id = 1 and y->>'id' = p_factura::text and y->>'que' = 'cobrada' and not (y ? 'deshecho_el')
               and y ? 'sumado' and y ? 'cobrado_obra') t
     order by t.el desc nulls last
     limit 1;
    if found and coalesce(v_sum, 0) > 0 and v_que is not null then
      if v_cob >= v_que then
        -- «Cobrado» no ha bajado de como quedó entonces: aquello sigue dentro
        v_base := greatest(v_base - v_sum, 0);
      else
        -- bajó (Edgar lo restó al desmarcarla): vuelve, aunque el abono se quedara puesto
        v_base := greatest(v_base, least(v_sum, p_dinero));
      end if;
    end if;
  end if;
  return v_base;
end $$;
revoke execute on function public.fn_bandeja_cobrado_tope(bigint, numeric, numeric) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cobrado_tope(bigint, numeric, numeric) to authenticated;
comment on function public.fn_bandeja_cobrado_tope(bigint, numeric, numeric) is 'c17: (C-P3 paquete B, segunda revisión) el tope de lo que una factura recién marcada puede subir a «Cobrado» de su obra. Obra al día con las demás facturas: todo su dinero en el libro. Obra atrasada: solo su DINERO NUEVO (lo cobrado menos el abono que la ficha ya le tenía; menos lo que esta capa ya sumó por ella si «Cobrado» no ha bajado desde entonces; si bajó, eso vuelve). Solo lee. Solo el dueño, con su sesión.';

create or replace function public.fn_bandeja_proyectos(p_cobro uuid, p_fecha date) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r       record;
  v_marc  jsonb := '[]'::jsonb;
  v_que   text;
  v_sum   numeric;
  v_hito  jsonb;
  v_tope  numeric;
  v_obra  numeric;
begin
  perform fn_bandeja_quien();
  for r in select f.id, f.num, f.proyecto_id, f.monto, coalesce(f.pagada, false) as pagada, f.cobrada_el, f.cobrado,
                  coalesce(fc.saldo_libro, 0) as saldo_libro, coalesce(fc.cobrado_libro, 0) as cobrado_libro, x.aplicado
             from (select a.factura_id, sum(a.monto) as aplicado from aplicaciones_cobro a
                    where a.cobro_id = p_cobro and a.factura_id is not null group by a.factura_id) x
             join facturas f on f.id = x.factura_id
             join facturas_cobro fc on fc.id = f.id
            where coalesce(fc.estado, 'emitida') <> 'anulada' and not coalesce(f.pagada, false)
            order by f.id loop
    if r.saldo_libro <= 0 then
      update facturas
         set pagada = true, cobrada_el = coalesce(cobrada_el, (p_fecha + time '12:00') at time zone 'America/New_York')
       where id = r.id;
      v_que := 'cobrada';
    elsif r.cobrado_libro > coalesce(r.cobrado, 0) then
      update facturas set cobrado = r.cobrado_libro where id = r.id;
      v_que := 'abono';
    else
      continue;
    end if;
    -- (segunda revisión) el tope: lo que aplicó este cobro y, en una obra atrasada, solo el dinero nuevo de esta factura
    v_sum := 0;
    v_obra := null;
    if r.num is distinct from '1110' then
      v_tope := least(r.aplicado, fn_bandeja_cobrado_tope(r.id, r.cobrado_libro, r.cobrado));
      v_sum := fn_bandeja_cobrado_sube(r.proyecto_id, v_tope);
      if v_sum > 0 then
        select fp.cobrado into v_obra from finanzas_proyecto fp where fp.proyecto_id = r.proyecto_id;
      end if;
    end if;
    -- (C-P3 paquete B) el hito de la que quedó cobrada: de «facturado» a «cobrado», si cuadra
    v_hito := case when v_que = 'cobrada' then fn_bandeja_hito_cobrado(r.id) end;
    v_marc := v_marc || jsonb_strip_nulls(jsonb_build_object(
                'id', r.id, 'num', r.num, 'que', v_que, 'proyecto_id', r.proyecto_id, 'sumado', nullif(v_sum, 0),
                'cobrado_obra', v_obra, 'hito', v_hito,
                'antes', jsonb_build_object('pagada', r.pagada, 'cobrada_el', r.cobrada_el, 'cobrado', r.cobrado)));
  end loop;
  return v_marc;
end $$;
revoke execute on function public.fn_bandeja_proyectos(uuid, date) from public, anon, service_role;
grant  execute on function public.fn_bandeja_proyectos(uuid, date) to authenticated;
comment on function public.fn_bandeja_proyectos(uuid, date) is 'c17: lo que un cobro del libro deja dicho en Proyectos: la factura sin saldo queda cobrada (y su hito, si cuadra, pasa de facturado a cobrado), la pagada a cuenta con su abono, y «Cobrado» del proyecto sube lo que haga falta. Devuelve lo que cambió y cómo estaba (para deshacerlo).';

-- (C-P3 paquete B, 9-dic) LO QUE EL LIBRO YA COBRÓ ENTERO Y LA FICHA NO DICE.
-- Un pago en línea (p1) entra solo al libro contra su factura y NO toca la
-- ficha (p1 no escribe la casilla «pagada», ni «Cobrado», ni el hito: así
-- está hecho, y no se cambia); un anticipo aplicado a una factura, tampoco.
-- Antes del corte lo dejaba dicho la función de QuickBooks; de las facturas
-- de la app no sabe nada. Esta rutina lo deja dicho con las MISMAS reglas de
-- fn_bandeja_proyectos, para cada factura EMITIDA y EN EL LIBRO que el libro
-- tiene cobrada ENTERA POR SUS COBROS (no debe nada en la cuenta por cobrar
-- ni en la retención por cobrar, y lo que entró por sus cobros —más el
-- descuento que se le dio al cobrar— es su monto, al centavo) y que en la
-- ficha sigue sin marcar:
--   · queda cobrada (pagada; cobrada_el, el día de su último cobro);
--   · «Cobrado» de la obra sube lo que falte y nunca más que lo que el libro
--     cobró de ella (fn_bandeja_cobrado_sube): si Edgar ya lo había sumado a
--     mano, nada; y en una obra atrasada, nunca más que EL DINERO NUEVO de
--     ella (fn_bandeja_cobrado_tope: sin el abono que la ficha ya le tenía ni
--     lo que esta capa ya sumó por ella y nadie bajó);
--   · su hito pasa a «cobrado» si cuadra (fn_bandeja_hito_cobrado).
-- Una factura que quedó sin saldo DE OTRA FORMA (un asiento a mano, un
-- incobrable) NO se marca: no la cobró nadie; la enseña el control 64 de la
-- facturación y la decide Edgar. Y, segunda pasada, EL HITO QUE SE QUEDÓ
-- ATRÁS: una factura ya marcada cobrada, que el libro tiene cobrada entera
-- igual, y con su hito todavía en «facturado» (las de diciembre: las marcó
-- esta capa antes del 9-dic) → el hito pasa a «cobrado», sin sumar nada (lo
-- cobrado ya lo subió quien la marcó).
-- NO HAY «DESHACER» de lo que marca la rutina (no es una respuesta de Edgar
-- a una tarjeta): si el pago en línea se devuelve después, el libro vuelve a
-- decir que la factura debe, la casilla se desmarca a mano (por eso la
-- casilla no se retira: f15) y lo avisan c3 («pagada en la app y abierta en
-- el libro») y Cobros en línea.
-- (9-dic, revisión) PERO QUEDA ESCRITO: cada pasada que marca algo lo deja
-- en bandeja_config.solo_ultimo → «cobradas» (las últimas 100: qué factura,
-- de qué obra, cuánto subió «Cobrado» y en cuánto quedó, qué hito, cuándo y
-- quién corrió —la pantalla o la tarea—). (Segunda revisión) El rastro se
-- arma con la fila de bandeja_config TOMADA («for update»): dos pasadas a la
-- vez (la pantalla y la tarea) ya no pierden renglones. La Bandeja lo enseña («Lo que la app marcó sola»),
-- así que lo que la tarea hizo de madrugada también se ve; y
-- fn_bandeja_deshacer lo consulta: si la factura que cerró la rutina deja
-- de estar cobrada al deshacer un pago a cuenta de la Bandeja, su hito
-- vuelve a «facturado» y el renglón queda con su «deshecho_el».
-- La llama fn_bandeja_solo (al abrir la Bandeja, con el código del teléfono)
-- y la tarea de la base, dos veces al día, ESTÉ O NO ENCENDIDO lo de «entra
-- solo» (fn_bandeja_solo_programado: con lo de solo apagado corre solo
-- esto). p: {ms (su reloj: 1.5 s de fábrica), corrio (pantalla | rutina)}.
-- Devuelve {marcadas: [{id, num, proyecto_id, sumado, cobrado_obra, hito}],
-- hitos: [{id, num, proyecto_id, hito}], completo}. UNA consulta por paso: la vista de lo
-- cobrado se calcula una vez y el bucle recorre solo las que califican.
create or replace function public.fn_bandeja_cobradas(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r       record;
  v_marc  jsonb := '[]'::jsonb;
  v_hit   jsonb := '[]'::jsonb;
  v_ids   bigint[] := '{}';
  v_fecha date;
  v_sum   numeric;
  v_hito  jsonb;
  v_ms    numeric;
  v_fin   timestamptz;
  v_comp  boolean := true;
  v_k     int := 0;
  v_cor   text := case when p->>'corrio' = 'rutina' then 'rutina' else 'pantalla' end;
  v_el    timestamptz := clock_timestamp();
  v_ras   jsonb;
  v_tope  numeric;
  v_obra  numeric;
begin
  perform fn_bandeja_quien();
  v_ms := least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 1500), 100), 25000);
  v_fin := clock_timestamp() + make_interval(secs => v_ms / 1000.0);
  -- 1. las cobradas enteras en el libro, por sus cobros, y sin marcar en la ficha. (9-dic, revisión) UNA sola consulta: la vista
  -- de lo cobrado se calcula una vez para todas, y el bucle recorre SOLO las que califican. Antes se preguntaba a la vista por
  -- cada factura abierta (cada pregunta recorre las líneas de todas las facturas del libro), y si el reloj cortaba, la pasada
  -- siguiente empezaba otra vez por las mismas que no califican: con muchas abiertas, las recién pagadas no llegaban nunca
  for r in select f.id, f.num, f.proyecto_id, f.cobrada_el, f.cobrado, coalesce(c.cobrado_libro, 0) as cob
             from facturas f
             join facturas_cobro c on c.id = f.id
            where not coalesce(f.pagada, false) and coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null
              and f.monto > 0
              and coalesce(c.saldo_cxc, 0) = 0 and coalesce(c.saldo_retencion, 0) = 0 and coalesce(c.cobrado_libro, 0) > 0
              and coalesce(c.cobrado_libro, 0) + coalesce(c.descuento_libro, 0) = round(f.monto, 2)
            order by f.id loop
    if v_k > 0 and clock_timestamp() > v_fin then
      v_comp := false;
      exit;
    end if;
    v_k := v_k + 1;
    select max(coalesce(a.fecha, k.fecha)) into v_fecha
      from aplicaciones_cobro a join cobros k on k.id = a.cobro_id
     where a.factura_id = r.id and k.estado = 'vigente';
    update facturas
       set pagada = true,
           cobrada_el = coalesce(cobrada_el, (coalesce(v_fecha, fn_fecha_miami(now())) + time '12:00') at time zone 'America/New_York')
     where id = r.id and not coalesce(pagada, false);
    continue when not found;
    v_ids := v_ids || r.id;
    -- (segunda revisión) el tope, en una obra atrasada, es solo el dinero nuevo de esta factura (antes, todo lo cobrado)
    v_sum := 0;
    v_obra := null;
    if r.num is distinct from '1110' then
      v_tope := fn_bandeja_cobrado_tope(r.id, r.cob, r.cobrado);
      v_sum := fn_bandeja_cobrado_sube(r.proyecto_id, v_tope);
      if v_sum > 0 then
        select fp.cobrado into v_obra from finanzas_proyecto fp where fp.proyecto_id = r.proyecto_id;
      end if;
    end if;
    v_hito := fn_bandeja_hito_cobrado(r.id);
    v_marc := v_marc || jsonb_strip_nulls(jsonb_build_object(
                'id', r.id, 'num', r.num, 'proyecto_id', r.proyecto_id, 'sumado', nullif(v_sum, 0), 'cobrado_obra', v_obra, 'hito', v_hito,
                'antes', jsonb_build_object('pagada', false, 'cobrada_el', r.cobrada_el, 'cobrado', r.cobrado)));
  end loop;
  -- 2. el hito que se quedó atrás: su factura ya está marcada y el libro la tiene cobrada entera igual (una sola consulta, también)
  if v_comp then
    for r in select f.id, f.num, f.proyecto_id
               from facturas f
               join hitos h on h.id = f.hito_id
               join facturas_cobro c on c.id = f.id
              where coalesce(f.pagada, false) and coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null
                and f.monto > 0 and h.estado = 'facturado' and abs(round(f.monto, 2) - round(h.monto, 2)) <= 1
                and f.id <> all (v_ids)
                and coalesce(c.saldo_cxc, 0) = 0 and coalesce(c.saldo_retencion, 0) = 0 and coalesce(c.cobrado_libro, 0) > 0
                and coalesce(c.cobrado_libro, 0) + coalesce(c.descuento_libro, 0) = round(f.monto, 2)
              order by f.id loop
      if v_k > 0 and clock_timestamp() > v_fin then
        v_comp := false;
        exit;
      end if;
      v_k := v_k + 1;
      v_hito := fn_bandeja_hito_cobrado(r.id);
      continue when v_hito is null;
      v_hit := v_hit || jsonb_build_object('id', r.id, 'num', r.num, 'proyecto_id', r.proyecto_id, 'hito', v_hito);
    end loop;
  end if;
  -- 3. (9-dic, revisión) EL RASTRO: lo que esta pasada dejó dicho queda escrito en bandeja_config.solo_ultimo → «cobradas» (las
  -- últimas 100: {el, corrio, que: cobrada | hito, id, num, proyecto_id, sumado, cobrado_obra, hito: {id, antes}}), corra desde
  -- la pantalla o desde la tarea. Lo enseña la Bandeja y lo consultan fn_bandeja_deshacer y fn_bandeja_cobrado_tope
  if v_marc <> '[]'::jsonb or v_hit <> '[]'::jsonb then
    -- (segunda revisión) la fila se TOMA antes de leer el rastro: dos pasadas a la vez no se pisan
    perform 1 from bandeja_config g where g.id = 1 for update;
    select coalesce(jsonb_agg(z.e order by z.n), '[]'::jsonb) into v_ras
      from (select y.e, y.n, row_number() over (order by y.n desc) as rn
              from (select e, n from jsonb_array_elements(
                             (select case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array' then g.solo_ultimo->'cobradas'
                                          else '[]'::jsonb end from bandeja_config g where g.id = 1)) with ordinality as o(e, n)
                    union all
                    select (e - 'antes') || jsonb_build_object('el', v_el, 'corrio', v_cor, 'que', 'cobrada'), 100000 + n
                      from jsonb_array_elements(v_marc) with ordinality as o(e, n)
                    union all
                    select e || jsonb_build_object('el', v_el, 'corrio', v_cor, 'que', 'hito'), 200000 + n
                      from jsonb_array_elements(v_hit) with ordinality as o(e, n)) y) z
     where z.rn <= 100;
    perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
    update bandeja_config g
       set solo_ultimo = coalesce(case when jsonb_typeof(g.solo_ultimo) = 'object' then g.solo_ultimo end, '{}'::jsonb)
                         || jsonb_build_object('cobradas', v_ras)
     where g.id = 1;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  return jsonb_build_object('marcadas', v_marc, 'hitos', v_hit, 'completo', v_comp);
end $$;
revoke execute on function public.fn_bandeja_cobradas(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cobradas(jsonb) to authenticated;
comment on function public.fn_bandeja_cobradas(jsonb) is 'c17: (C-P3 paquete B) LO QUE EL LIBRO YA COBRÓ ENTERO Y LA FICHA NO DICE (un pago en línea, un anticipo aplicado: no pasan por una tarjeta): cada factura emitida y en el libro, cobrada entera por sus cobros y sin marcar, queda cobrada, «Cobrado» de su obra sube lo que falte (nunca dos veces; en una obra atrasada, nunca más que el dinero nuevo de esa factura) y su hito pasa a cobrado si cuadra; y el hito que se quedó en facturado con su factura ya cobrada, a cobrado. La llama fn_bandeja_solo. Devuelve {marcadas, hitos, completo}. Solo el dueño, con su sesión.';

-- (18-dic, C-F38) DESMARCAR UNA FACTURA COBRADA POR ERROR, desde la ficha de
-- su obra. Lo contrario de lo que esta capa deja dicho en Proyectos al
-- cobrar (fn_bandeja_proyectos, fn_bandeja_cobradas), para lo que se marcó
-- sin que hubiera dinero: Edgar tocó «cobrada» en la que no era, o su pago
-- se devolvió y el libro ya lo sabe. De una vez:
--   · la factura deja de estar marcada (pagada, cobrada_el) y su abono queda
--     en lo que el libro tiene cobrado de ella (0, o su pago a cuenta);
--   · su hito vuelve de «cobrado» a «facturado»: solo si es el suyo, su
--     monto cuadra con el de la factura a ±$1 (la regla con que se movió) y
--     ninguna otra factura cobrada de ese hito lo sostiene;
--   · «Cobrado» de la obra (con contrato) baja lo que le SOBRE respecto de lo
--     que dicen sus facturas ya sin esta, y nunca más que el dinero de esta
--     (su monto menos lo que el libro sí cobró). Si «Cobrado» ya iba por
--     detrás, no baja nada: ese dinero nunca se contó.
-- CON SU MOTIVO (MX008 sin él), que queda escrito con cómo estaba todo:
-- bandeja_config.solo_ultimo → «desmarcadas» (las últimas 100).
-- NO TOCA EL LIBRO, ni un cobro, ni un movimiento del banco. Por eso NO
-- DESMARCA la factura que el libro tiene cobrada ENTERA por sus cobros (la
-- condición de fn_bandeja_cobradas: la rutina la marcaría otra vez en la
-- pasada siguiente): contesta {hecho: false, bloqueada: true, texto, cobros:
-- [{cobro_id, fecha, monto, medio, movimiento_id, hecho_id, que_hacer}]}:
-- primero se deshace ese cobro («deshacer»: su registro en la Bandeja, con
-- su hecho_id; «banco»: el casado de su depósito, en Banco → Movimientos;
-- «cobro»: el cobro anotado o el pago en línea, que se anula o se devuelve
-- por su camino), y entonces la ficha queda como el libro sola (Deshacer) o
-- con esta función.
-- Solo el dueño CON SU SESIÓN (fn_bandeja_quien: por la API; el SQL Editor a
-- secas, no; anon y service_role no la ejecutan). No es SECURITY DEFINER:
-- escribe la ficha con los permisos del dueño. Repetible: la que ya está sin
-- marcar contesta {hecho: false, ya: true}.
--   _rpc('fn_bandeja_factura_desmarcar', { p_factura, p_motivo })
-- Devuelve {hecho: true, factura: {id, num, proyecto_id}, antes: {pagada,
-- cobrada_el, cobrado, metodo_cobro}, ahora: {pagada: false, cobrado},
-- hito: {id, antes: 'cobrado', ahora: 'facturado'} | nada, cobrado_bajo,
-- cobrado_obra, texto, aviso}.
create or replace function public.fn_bandeja_factura_desmarcar(p_factura bigint, p_motivo text) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  f       facturas;
  c       record;
  h       record;
  v_cob   jsonb;
  v_lib   numeric := 0;
  v_ent   boolean := false;
  v_hito  jsonb;
  v_obj   numeric;
  v_fp    numeric;
  v_baja  numeric := 0;
  v_obra  numeric;
  v_ras   jsonb;
  v_el    timestamptz := clock_timestamp();
  v_txt   text;
  v_av    text;
begin
  v_quien := fn_bandeja_quien();
  select * into f from facturas x where x.id = p_factura for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe esa factura.';
  end if;
  if not coalesce(f.pagada, false) then
    return jsonb_build_object('hecho', false, 'ya', true, 'factura', jsonb_build_object('id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id),
                              'texto', format('La factura #%s ya estaba sin marcar: no cambié nada.', f.num));
  end if;
  if coalesce(btrim(p_motivo), '') = '' then
    raise exception using errcode = 'MX008',
      message = format('Para desmarcar la factura #%s, di por qué (queda escrito).', f.num);
  end if;
  -- LO QUE DICE EL LIBRO de esta factura (la misma vista y la misma condición que la rutina que marca)
  select coalesce(x.cobrado_libro, 0) as cob, coalesce(x.descuento_libro, 0) as des, coalesce(x.saldo_cxc, 0) as cxc,
         coalesce(x.saldo_retencion, 0) as ret
    into c from facturas_cobro x where x.id = f.id;
  if found then
    v_lib := greatest(c.cob, 0);
    v_ent := coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null and coalesce(f.monto, 0) > 0
             and c.cxc = 0 and c.ret = 0 and c.cob > 0 and c.cob + c.des = round(f.monto, 2);
  end if;
  if v_ent then
    -- EL LIBRO LA TIENE COBRADA ENTERA: no se desmarca aquí (la rutina la marcaría otra vez). Se dice qué cobro es y qué hacer
    select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                      'cobro_id', z.id, 'fecha', z.fecha, 'monto', z.monto, 'medio', z.medio, 'movimiento_id', z.movimiento_id,
                      'hecho_id', z.hecho_id,
                      'que_hacer', case when z.hecho_id is not null then 'deshacer' when z.movimiento_id is not null then 'banco' else 'cobro' end))
                    order by z.fecha, z.id), '[]'::jsonb) into v_cob
      from (select k.id, coalesce(max(a.fecha), k.fecha) as fecha, sum(a.monto) as monto, k.medio, nullif(k.movimiento_id, '') as movimiento_id,
                   (select bh.id from bandeja_hechos bh
                     where bh.movimiento_id::text = k.movimiento_id and bh.deshecho_el is null order by bh.el desc limit 1) as hecho_id
              from aplicaciones_cobro a join cobros k on k.id = a.cobro_id
             where a.factura_id = f.id and k.estado = 'vigente'
             group by k.id, k.fecha, k.medio, k.movimiento_id) z;
    return jsonb_build_object(
      'hecho', false, 'bloqueada', true, 'factura', jsonb_build_object('id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id),
      'cobros', v_cob,
      'texto', format('La factura #%s no se desmarca aquí: Contabilidad la tiene cobrada entera (%s), y la app la marcaría otra vez. Si ese '
                      'dinero se devolvió o no era de esta factura, primero se deshace su cobro: %s Después la obra queda como el libro.',
                      f.num, fn_bandeja_usd(v_lib),
                      case when exists (select 1 from jsonb_array_elements(v_cob) x where x->>'que_hacer' = 'deshacer')
                           then 'en Contabilidad → Bandeja, «Lo que contestaste estos días», toca «Deshacer» en ese depósito.'
                           when exists (select 1 from jsonb_array_elements(v_cob) x where x->>'que_hacer' = 'banco')
                           then 'su depósito está casado en Contabilidad → Banco → Movimientos: deshaz ahí ese casado (o, si el banco devolvió '
                                'el depósito, contesta el depósito devuelto en la Bandeja con «Devolver el cobro»).'
                           else 'es un cobro anotado o un pago en línea: se anula o se devuelve por su camino (un pago en línea devuelto '
                                'entra solo; para un cobro anotado, avisa a quien te lleva la app).' end));
  end if;
  -- LA FACTURA: sin marcar, con el abono que el libro sí tiene
  update facturas set pagada = false, cobrada_el = null, cobrado = least(v_lib, coalesce(monto, v_lib)) where id = f.id;
  -- SU HITO: de «cobrado» a «facturado», si es el suyo, cuadra y ninguna otra factura cobrada lo sostiene
  if f.hito_id is not null and coalesce(f.estado, 'emitida') <> 'anulada' and f.monto is not null then
    select y.id, y.estado, y.monto into h from hitos y where y.id = f.hito_id for update;
    if found and h.estado = 'cobrado' and h.monto is not null and abs(round(f.monto, 2) - round(h.monto, 2)) <= 1
       and not exists (select 1 from facturas f2
                        where f2.hito_id = f.hito_id and f2.id <> f.id and coalesce(f2.pagada, false)
                          and coalesce(f2.estado, 'emitida') <> 'anulada') then
      update hitos set estado = 'facturado' where id = h.id and estado = 'cobrado';
      if found then
        v_hito := jsonb_build_object('id', h.id, 'antes', 'cobrado', 'ahora', 'facturado');
      end if;
    end if;
  end if;
  -- «COBRADO» DE LA OBRA: baja lo que le sobre respecto de lo que dicen sus facturas (ya sin esta), y nunca más que el dinero
  -- de esta. Lo contrario de fn_bandeja_cobrado_sube; la #1110 y las anuladas no cuentan, como allí
  if f.num is distinct from '1110' and coalesce(f.estado, 'emitida') <> 'anulada' then
    select fp.cobrado into v_fp from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id and fp.contrato is not null for update;
    if found then
      select coalesce(sum(case when coalesce(f2.pagada, false) then coalesce(f2.monto, 0) else coalesce(f2.cobrado, 0) end), 0) into v_obj
        from facturas f2
       where f2.proyecto_id = f.proyecto_id and f2.num is distinct from '1110' and coalesce(f2.estado, 'emitida') <> 'anulada';
      v_baja := least(greatest(coalesce(v_fp, 0) - v_obj, 0), greatest(coalesce(f.monto, 0) - v_lib, 0));
      if v_baja > 0 then
        update finanzas_proyecto set cobrado = round(coalesce(cobrado, 0) - v_baja, 2) where proyecto_id = f.proyecto_id;
        select fp.cobrado into v_obra from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id;
      end if;
    end if;
  end if;
  -- EL RASTRO: quién, cuándo, por qué y cómo estaba (las últimas 100)
  perform 1 from bandeja_config g where g.id = 1 for update;
  select coalesce(jsonb_agg(z.e order by z.n), '[]'::jsonb) into v_ras
    from (select y.e, y.n, row_number() over (order by y.n desc) as rn
            from (select e, n from jsonb_array_elements(
                           (select case when jsonb_typeof(g.solo_ultimo->'desmarcadas') = 'array' then g.solo_ultimo->'desmarcadas'
                                        else '[]'::jsonb end from bandeja_config g where g.id = 1)) with ordinality as o(e, n)
                  union all
                  select jsonb_strip_nulls(jsonb_build_object(
                           'el', v_el, 'por', v_quien, 'id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id, 'motivo', left(btrim(p_motivo), 500),
                           'antes', jsonb_build_object('pagada', f.pagada, 'cobrada_el', f.cobrada_el, 'cobrado', f.cobrado,
                                                       'metodo_cobro', f.metodo_cobro),
                           'cobrado_libro', v_lib, 'hito', v_hito, 'bajado', nullif(v_baja, 0), 'cobrado_obra', v_obra)), 100000) y) z
   where z.rn <= 100;
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config g
     set solo_ultimo = coalesce(case when jsonb_typeof(g.solo_ultimo) = 'object' then g.solo_ultimo end, '{}'::jsonb)
                       || jsonb_build_object('desmarcadas', v_ras)
   where g.id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  v_txt := format('Desmarcada la factura #%s: vuelve a estar por cobrar%s.%s%s', f.num,
                  case when v_lib > 0 then format(' (con su pago a cuenta de %s, que Contabilidad sí tiene)', fn_bandeja_usd(v_lib)) else '' end,
                  case when v_hito is not null then ' Su hito volvió a «facturado».' else '' end,
                  case when v_baja > 0 then format(' «Cobrado» de la obra bajó %s (queda en %s).', fn_bandeja_usd(v_baja), fn_bandeja_usd(v_obra))
                       else '' end);
  v_av := nullif(concat_ws(' ',
            case when v_hito is null and f.hito_id is not null
                      and exists (select 1 from hitos y where y.id = f.hito_id and y.estado = 'cobrado')
                 then 'Su hito sigue como «cobrado» (su monto no cuadra con el de la factura, o lo sostiene otra factura cobrada): si no toca, cámbialo tú en la obra.' end,
            case when v_baja = 0 and f.num is distinct from '1110' and coalesce(f.monto, 0) - v_lib > 0
                      and exists (select 1 from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id and fp.contrato is not null)
                 then '«Cobrado» de la obra no bajó: no llevaba contado ese dinero. Míralo en la obra.' end,
            case when f.metodo_cobro = 'quickbooks'
                 then 'La había marcado QuickBooks: si allí sigue pagada, la volverá a marcar.' end), '');
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'factura', jsonb_build_object('id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id),
    'antes', jsonb_build_object('pagada', f.pagada, 'cobrada_el', f.cobrada_el, 'cobrado', f.cobrado, 'metodo_cobro', f.metodo_cobro),
    'ahora', jsonb_build_object('pagada', false, 'cobrado', least(v_lib, coalesce(f.monto, v_lib))),
    'hito', v_hito, 'cobrado_bajo', nullif(v_baja, 0), 'cobrado_obra', v_obra, 'texto', v_txt, 'aviso', v_av));
end $$;
revoke execute on function public.fn_bandeja_factura_desmarcar(bigint, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_factura_desmarcar(bigint, text) to authenticated;
comment on function public.fn_bandeja_factura_desmarcar(bigint, text) is 'c17: (C-F38) desmarca una factura marcada cobrada por error, desde la ficha de su obra: sin marcar y con el abono que el libro tiene, su hito de «cobrado» a «facturado» si cuadra y nada más lo sostiene, y «Cobrado» de la obra baja lo que le sobre (nunca más que el dinero de esta). Con motivo (MX008), que queda en bandeja_config.solo_ultimo → desmarcadas. No toca el libro: la que el libro tiene cobrada entera no se desmarca (bloqueada, con cada cobro y qué hacer). Solo el dueño con su sesión; no es SECURITY DEFINER.';

create or replace function public.fn_bandeja_hacer(p_movimiento uuid, p_accion text, p_datos jsonb default '{}'::jsonb,
                                                   p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien  uuid;
  op       jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  v_fuente text;
  v_motivo text;
  v_corrio text;
  m        movimientos_banco;
  mem      bandeja_memoria;
  v        jsonb;
  d        jsonb;
  c        jsonb;
  x        jsonb;
  pr       jsonb;
  v_res    jsonb;
  v_fr     jsonb;
  v_tok    text;
  v_mot    text;
  v_c6     text;
  v_c6f    text;
  v_propio text;
  v_txt    text;
  v_con    boolean := false;
  v_lev    boolean;
  v_libre  boolean;
  v_antes  boolean;
  v_cobra  boolean;
  v_as0    uuid;
  v_hecho  uuid := gen_random_uuid();
  v_marc   jsonb := '[]'::jsonb;
  v_cobro  uuid;
  v_nuevo  boolean := false;
  v_tanda  uuid;
  v_otro   uuid;
  v_ia     jsonb;
  v_ia_ig  jsonb;
  v_mem    jsonb;
  v_tar    jsonb;
  v_nota   text;
  v_num    text;
  v_fac    text[];
  v_hay    text;
  p        text;
  v_dup0   text;
  v_prop0  jsonb;
  v_esp    boolean;
  sf       jsonb;
  v_sft    text;
  v_mio    boolean := false;
  v_corto  boolean := false;   -- (23-dic, revisión) el porqué de «es mío» llegó con menos de 3 letras o números
  v_exa    text;
  v_flojo  boolean := false;
  v_visto  boolean := false;   -- (24-dic: la tarjeta ya nombró los recibos por los que la puerta pregunta)
  v_linea  text;
  v_regla  text;
  c_regla  constant text := '^(MX[0-9A-Z]+|22023|22007|23514)$';
  c_expl   constant text := '(propone un cobro o una factura que explica este depósito|Este depósito lo explica)';
begin
  v_quien := fn_bandeja_quien();
  v_fuente := coalesce(nullif(op->>'fuente', ''), 'recomendacion');
  v_motivo := nullif(btrim(regexp_replace(coalesce(op->>'motivo', ''), '\s+', ' ', 'g')), '');
  v_corrio := case when op->>'corrio' = 'rutina' then 'rutina' else 'pantalla' end;
  v_tanda := case when v_fuente = 'grupo' and coalesce(op->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'tanda')::uuid end;
  if p_movimiento is null then
    raise exception using errcode = '22023', message = 'Falta el movimiento.';
  end if;
  if v_fuente not in ('recomendacion', 'dimelo', 'grupo', 'solo', 'mas') then
    raise exception using errcode = '22023', message = 'La fuente no es una de las de la Bandeja.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_movimiento::text));
  v := fn_bandeja_validar(p_movimiento, p_accion, p_datos);
  if not coalesce((v->>'ok')::boolean, false) then
    return jsonb_strip_nulls(jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'por_que', v->>'falta',
                                                'pide_obra', v->'pide_obra', 'cambio', v->'cambio', 'fuera', v->'fuera'));
  end if;
  d := v->'datos';
  select * into m from movimientos_banco where id = p_movimiento;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  v_antes := m.estado <> 'pendiente';   -- (un cargo ya registrado cuyo recibo llegó después)
  v_as0 := m.asiento_id;
  v_dup0 := m.duplicado::text;
  v_prop0 := m.propuesta;
  -- (23-dic, C-F45) «ES MÍO, NO DE LA EMPRESA» EN UN DEPÓSITO (personal con tipo «mio»). v_regla: la línea que queda en el libro
  -- cuando lo de ese remitente ya está recordado como suyo (una persona por Zelle) y Edgar lo confirma con un toque
  v_mio := p_accion = 'personal' and m.monto > 0 and coalesce(d->>'tipo', '') = 'mio' and m.estado = 'pendiente';
  -- (23-dic, revisión) SU PORQUÉ NO ES UNA O DOS LETRAS. Los demás porqués de la app piden al menos 3 caracteres (deshacer, separar
  -- un gasto de su cargo, ignorar un movimiento); este entraba con «a», «..» o «12» y así quedaba escrito en el libro. Ahora, con
  -- menos de 3 letras o números, es como no haber escrito nada: no se registra, se dice que es muy corto y se pide otra vez (ni
  -- lo cubre la línea de su regla: si escribió algo, que diga algo). El freno que hubiera sigue en pie, con su huella
  v_corto := v_mio and v_motivo is not null and length(regexp_replace(v_motivo, '[^A-Za-z0-9áéíóúüñÁÉÍÓÚÜÑ]', '', 'g')) < 3;
  if v_corto then
    v_motivo := null;
  end if;
  if v_mio and not v_corto and v_fuente in ('recomendacion', 'dimelo', 'mas') and (c ? 'clave') and exists (select 1 from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion = 'personal'
                     and bm.clase = 'zelle_de' and coalesce(bm.datos->>'tipo', 'mio') = 'mio') then
    v_regla := format('Dinero personal del dueño que entró a la cuenta de la empresa (%s): regla suya en la Bandeja, confirmada con un toque', c->>'nombre');
  end if;
  -- ¿c6 no tenía otra explicación para este movimiento? (lo que guardó la última vez que lo miró)
  v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  -- (14-dic, integración, C-F36) lo que dice un freno del banco de un PAGO EN LÍNEA DE QUICKBOOKS que una factura (o una suma)
  -- explica: es esa factura, no «un cobro ya anotado» (aunque un cobro anotado de otro monto siga libre y el motivo de c6 lo diga)
  v_c6f := case when m.propuesta->'pago_qb'->>'clase' = 'pago' and m.propuesta->'pago_qb'->>'resultado' in ('unica', 'varias', 'suma', 'sumas')
                then 'deposito_sin_cobro' else v_c6 end;
  v_libre := v_c6 in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta')
             and not (m.posible_duplicado_de is not null and m.duplicado is null);
  -- LO QUE ENTRA SOLO se comprueba aquí otra vez, entero (la rutina ya lo
  -- filtró): un cargo de un comercio con regla «que entre solo», de algo
  -- personal o de un gasto que NO lleva obra, hasta el tope, sin otra
  -- explicación de c6, sin sospecha de duplicado, nunca deshecho, y descrito
  -- por el banco como cuando Edgar puso la regla (fn_bandeja_memoria_vale).
  -- Y no lleva un motivo escrito por nadie: si la puerta, hoy, lo frena, no
  -- entra.
  -- (14-dic, C-F31) LO QUE YA ESPERABA, CON LA REGLA: Edgar toca «Aplicar a
  -- los que esperan» en una regla «que entre solo» y fn_bandeja_solo le pasa
  -- aquí, uno a uno, los cargos de ese comercio (fuente «grupo», con su tanda
  -- y ya_esperaban: lo decidió él, de una vez). Se comprueba lo mismo que en
  -- lo que entra solo, menos «llegó después de la regla» (es justo lo que ya
  -- esperaba), y además que lo que se registra es lo que dice la regla (su
  -- cuenta). Tampoco lleva motivo.
  v_esp := v_fuente = 'grupo' and coalesce(op->>'ya_esperaban', '') = 'true';
  if v_fuente = 'solo' and d ? 'recibo' then
    -- (20-dic, C-F43) EL CARGO QUE ENTRA SOLO CON SU GASTO DE OPERACIONES SIN FOTO. No es de una regla de comercio, y lleva obra: la
    -- del gasto que Edgar anotó (no la supone nadie). Entra solo únicamente si la validación acaba de decir que es el caso exacto y
    -- único (`exacto`: fn_bandeja_sin_foto, mirado ahora; la puerta del banco lo exige otra vez con el cargo y el recibo tomados),
    -- con lo de «entra solo» y su casilla encendidos, sin sospecha de duplicado (ni contestada: la regla tampoco lo da por único
    -- —fue_duplicado—, y aquí se exige otra vez), y si nadie deshizo antes un registro de este cargo (ni aquí ni en Banco). Sin
    -- tope: la obra no es una suposición. Tampoco lleva motivo
    if not (m.monto < 0 and p_accion = 'gasto' and coalesce(d->>'exacto', '') = 'true' and not v_antes
            and m.posible_duplicado_de is null
            and coalesce((select g.solo and g.solo_sin_foto from bandeja_config g where g.id = 1), false)
            and not exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
            and not exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null)) then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'por_que', 'Esto no puede entrar solo: se te pregunta.');
    end if;
    v_motivo := null;
  elsif v_fuente = 'solo' or v_esp then
    select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.solo and bm.accion = p_accion;
    if not (m.monto < 0 and c->>'clase' = 'comercio' and p_accion in ('gasto', 'personal') and v_libre and v_c6 = 'sin_ticket'
            and m.posible_duplicado_de is null and not (d ? 'proyecto_id')
            -- (14-dic, C-F30) ni lo repartido entre obras, ni el material a la bodega: son de obras, se deciden cada vez
            and not (d ? 'partes') and coalesce(d->>'cuenta', '') not like '13%'
            -- (cuarta vuelta) ni lo que sale hacia un prestamista (la cuota de un préstamo), ni lo que ya esperaba en la Bandeja
            -- cuando se puso la regla («que lo SIGUIENTE entre solo»; C-F31: salvo con el toque de Edgar)
            and fn_bandeja_prestamista(m.desc_norm) is null
            and (v_esp or mem.solo_desde is null or m.importado_el > mem.solo_desde)
            and (not v_esp or p_accion = 'personal' or d->>'cuenta' is not distinct from mem.datos->>'cuenta')
            and (p_accion = 'personal' or (select k.regla_obra from cuentas k where k.codigo = d->>'cuenta') is distinct from 'obligatoria')
            and coalesce((select g.solo and abs(m.monto) <= g.solo_tope from bandeja_config g where g.id = 1), false)
            and mem.clave is not null
            and fn_bandeja_memoria_vale(p_accion || '|' || coalesce(d->>'cuenta', ''), mem.sugerida, m.desc_norm)
            and not exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
            -- (23-dic, revisión) ni si un registro de este cargo se deshizo EN BANCO (como arriba, con el gasto sin foto)
            and not exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null)) then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id,
                                'por_que', case when v_esp then 'Esto no cumple lo que me dijiste para que entre solo: contéstalo en su tarjeta.'
                                                else 'Esto no puede entrar solo: se te pregunta.' end);
    end if;
    v_motivo := null;
  end if;
  -- lo que una opción de c6 pide además del motivo (el capital y el interés de una cuota)
  if p_accion = 'banco' then
    foreach p in array fn_bandeja_opcion_pide(m.propuesta->'opciones'->((d->>'opcion')::int)) loop
      if p not in ('p_motivo', 'p_notas', 'p_partidas.motivo') and nullif(btrim(coalesce(d->'campos'->>p, '')), '') is null then
        return jsonb_build_object('hecho', false, 'movimiento_id', m.id,
                                  'campos', to_jsonb(fn_bandeja_opcion_pide(m.propuesta->'opciones'->((d->>'opcion')::int))),
                                  'por_que', 'Falta un dato que el banco pide para registrarlo.');
      end if;
    end loop;
  end if;
  -- (sexta vuelta) y el pago de una línea de crédito: cuánto fue de intereses (lo dice su estado de cuenta)
  if p_accion = 'prestamo' and d ? 'pide' then
    return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'campos', d->'pide',
                              'por_que', 'Falta decir cuánto de este pago fueron intereses (lo dice el estado de cuenta de la línea; si no '
                                         'hubo, pon 0).');
  end if;
  -- 0. LO QUE LA APP YA SABE DE ESE DEPÓSITO. Si el banco mismo nombra a un
  --    PRESTAMISTA, o dice que el dinero lo manda EL PROPIO EDGAR, la
  --    respuesta que lo trata como dinero de un cliente (el cobro de una
  --    factura, un anticipo, un ingreso, la devolución de una compra, o la
  --    opción de c6 que cobra) FRENA, venga de donde venga: de la lista, de
  --    lo que entendió la IA o de un botón del banco. Es el freno de ESTA
  --    capa (c6 no lo tiene en su puerta de cobrar), con su huella como los
  --    demás: Edgar lo lee y, si de verdad es eso, escribe por qué.
  --    (Cuarta vuelta) Y EL CARGO: si el banco mismo dice que ese dinero VA A un
  --    prestamista, es la cuota de un préstamo (una parte baja la deuda y otra
  --    son intereses): registrarlo como un gasto entero, como algo personal o
  --    como un pago por trabajo frena igual (antes entraba al primer toque:
  --    el capital entero quedaba como gasto y la deuda no bajaba). Y en el
  --    depósito de un prestamista también frenan «es dinero mío» y «es un
  --    traspaso»: el desembolso de un préstamo no es capital del dueño.
  if m.monto > 0 and not v_antes then
    v_cobra := p_accion in ('cobro', 'anticipo') or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_cobrar');
    if v_cobra or p_accion in ('otro_ingreso', 'gasto', 'personal', 'aporte', 'traspaso') then
      pr := fn_bandeja_prestamista(m.desc_norm);
      v_txt := case when v_cobra then 'el pago de un cliente' when p_accion = 'otro_ingreso' then 'un ingreso del negocio'
                    when p_accion = 'aporte' then 'dinero tuyo' when p_accion = 'traspaso' then 'dinero entre tus cuentas'
                    when v_mio then 'un ingreso tuyo que cayó aquí' else 'la devolución de una compra' end;
      if pr->>'por' = 'linea' then
        -- (sexta vuelta) lo que llega de una línea de crédito dada de alta
        v_propio := format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, no %s.', pr->>'prestamista', v_txt);
      elsif pr is not null then
        v_propio := format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, no %s.', pr->>'prestamista',
                           case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end, v_txt);
      elsif v_c6 = 'aporte_edgar' and p_accion <> 'aporte' then
        v_propio := format('El banco dice que este dinero lo mandaste tú: es dinero tuyo a la empresa, no %s.', v_txt);
      end if;
    end if;
  elsif m.monto < 0 and not v_antes and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla') then
    pr := fn_bandeja_prestamista(m.desc_norm);
    if pr->>'por' = 'linea' then
      -- (sexta vuelta) lo que sale hacia una línea de crédito dada de alta es su pago
      v_propio := format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda no es un '
                         'gasto, y sus intereses se dicen en su tarjeta—, no %s.', pr->>'prestamista',
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo' else 'un pago por trabajo' end);
    elsif pr is not null then
      v_propio := format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                         'son intereses—, no %s.%s', pr->>'prestamista',
                         case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end,
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo' else 'un pago por trabajo' end,
                         case when (pr->>'conocido')::boolean then ''
                              -- (6b) ese prestamista ya tiene algo dado de alta: no es «un préstamo sin dar de alta»
                              when coalesce((pr->>'otra_forma')::boolean, false)
                                then format(' %s tiene %s, pero el banco escribe este cargo de otra forma: avisa a quien te lleva la app '
                                            'antes de contestarlo.', pr->>'prestamista', pr->>'tiene')
                              else ' Ese préstamo todavía no está dado de alta en la app: hay que darlo de alta una vez, con su contrato, y '
                                   'sus cuotas se reparten solas.' end);
    end if;
  end if;
  -- 1. LA PUERTA, SIN MOTIVO: de verdad; o ENSAYADA (se deshace siempre) si la respuesta es de las que c6 pide siempre por
  --    escrito, o si esta capa ya tiene un freno que enseñar (para leer de una vez lo que diga también c6)
  if p_accion in ('personal', 'aporte', 'otro_ingreso') then
    v_fr := fn_bandeja_ensayo(m.id);
  elsif v_propio is not null then
    begin
      perform fn_bandeja_puerta(m.id, p_accion, d, null);
      raise exception using errcode = 'MXB00', message = 'el ensayo se deshace siempre';
    exception
      when sqlstate 'MXB00' then
        v_fr := null;
      when others then
        if sqlstate !~ c_regla then
          raise;
        end if;
        v_fr := jsonb_build_object('codigo', sqlstate, 'mensaje', sqlerrm);
    end;
  else
    begin
      v_res := fn_bandeja_puerta(m.id, p_accion, d, null);
    exception when others then
      if sqlstate !~ c_regla then
        raise;
      end if;
      v_fr := jsonb_build_object('codigo', sqlstate, 'mensaje', sqlerrm);
    end;
  end if;
  -- (23-dic, C-F45) «ES MÍO» Y HAY ALGO POR COBRAR QUE CASA JUSTO con el depósito, que c6 no nombra (él mira las facturas fechadas
  -- hasta el día del depósito, de una en una o de dos en dos): es un freno de ESTA capa, con su porqué escrito después de leerlo
  if v_mio and v_propio is null and not v_antes
     and (v_fr is null or (v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl and (v_fr->>'mensaje') !~ '(la factura #|el cobro del)')) then
    v_exa := fn_bandeja_deposito_exacto(m.id);
    if v_exa is not null then
      -- (23-dic, revisión) CON UNA FACTURA QUE NO ESTÁ EN EL LIBRO, «El pago de una factura» no la deja cobrar (no tiene nada por
      -- cobrar en el libro, y la lista ni la enseña): el freno no manda a un botón que va a decir que no. Dice lo que sí se puede:
      -- dejarlo esperando y avisar; o, si de verdad es suyo, escribir por qué
      v_propio := case when v_exa ~ 'no está en el libro$'
                       then format('Ojo: %s. Si este depósito es el pago de esa factura, déjalo esperando y avisa a quien te lleva la app: '
                                   'aquí no se puede registrar como su cobro mientras la factura no esté en el libro.', v_exa)
                       else format('Ojo: %s. Si este depósito es el pago de un cliente, regístralo como su cobro (está en «Más opciones»).', v_exa) end;
      v_fr := null;
    end if;
  end if;
  -- 2. EL FRENO: lo que la puerta dijo sin motivo, y lo que esta capa sabe
  if v_fr is not null or v_propio is not null then
    -- (ya estaba en el libro y casa solo —su recibo, su cobro—: se casa de verdad y no hay nada que registrar)
    if v_fr->>'mensaje' ~ '^Este movimiento casa solo' then
      perform fn_banco_casar(m.id);
      select * into m from movimientos_banco where id = p_movimiento;
      if m.estado <> 'pendiente' then
        return jsonb_build_object('hecho', false, 'resuelto', true, 'movimiento_id', m.id, 'estado', m.estado,
                                  'por_que', 'Esto ya estaba en el libro: quedó casado con ello y no hay que registrarlo otra vez.');
      end if;
    end if;
    -- (cuarta vuelta) un cargo ya registrado cuyo recibo YA QUEDÓ CON OTRA COMPRA (de dos iguales, la otra dijo «es su recibo»): lo
    -- que la tarjeta ofrecía ya no es verdad. c6 lo mira otra vez (quita la marca) y la pantalla se pone al día
    if v_antes and (v_fr->>'mensaje' ~ 'ya casa con otro movimiento'
                    or v_fr->>'mensaje' ~ '^Ese cargo ya está clasificado y no tiene un ticket que haya llegado después') then
      begin
        perform fn_banco_casar(m.id);
      exception when others then
        null;
      end;
      return jsonb_build_object('hecho', false, 'cambio', true, 'movimiento_id', m.id, 'por_que', fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f));
    end if;
    -- (23-dic, revisión de C-F43) LO QUE LA PUERTA DEL BANCO DICE DEL GASTO DE OPERACIONES con que se iba a registrar (ya no
    -- existe, su categoría ya no tiene cuenta, llegaron otra cuenta, otra obra u otro CO, ya no cuadra, ya no es el único): la
    -- tarjeta que se ve ya no vale. Antes salía con el número interno del gasto («El gasto 4311 de Operaciones…») y mandaba a
    -- «su tarjeta de la Bandeja», que es donde Edgar ya está. Ahora se dice con el día y la obra del gasto, y con `cambio`: la
    -- pantalla lee la tarjeta otra vez. Nada se registró
    if d ? 'recibo' and (v_fr->>'mensaje') ~ '^(El gasto -?[0-9]+ de Operaciones |Con el gasto -?[0-9]+ de Operaciones, )' then
      select format(' (el del %s%s)', fn_bandeja_dia(coalesce(r.fecha, fn_fecha_miami(r.creado))), coalesce(', obra ' || p2.nombre, ''))
        into v_sft
        from recibos r
        left join proyectos p2 on p2.id = btrim(r.proyecto_id)
       where r.id = (case when d->>'recibo' ~ '^-?[0-9]{1,18}$' then (d->>'recibo')::bigint end);
      return jsonb_build_object('hecho', false, 'cambio', true, 'movimiento_id', m.id, 'codigo', v_fr->>'codigo',
        'por_que', case when (v_fr->>'mensaje') ~ 'ya no existe' then 'El gasto de Operaciones de esta tarjeta ya no existe. No registré nada.'
                        when (v_fr->>'mensaje') ~ 'ya no es el único' then format('El gasto que anotaste en Operaciones%s ya no es el único '
                               'que cuadra con este cargo: no entra solo. No registré nada.', coalesce(v_sft, ''))
                        else format('El gasto que anotaste en Operaciones%s cambió, o ya no cuadra con este cargo. No registré nada.',
                                    coalesce(v_sft, '')) end
                   || ' Aquí tienes su tarjeta al día.');
    end if;
    v_tok := md5(m.id::text || '|' || p_accion || '|' || coalesce(v_propio, '') || '|' || coalesce(v_fr->>'mensaje', ''));
    v_lev := v_fr is null or ((v_fr->>'codigo') in ('MX008', '22023') and (v_fr->>'mensaje') ~* '(dilo en |di por qué|dice por qué)');
    -- (la factura que c6 nombra, si nombra una: se dice cuál)
    v_fac := regexp_match(coalesce(v_fr->>'mensaje', ''), 'la factura #(\S+) \([^)]*\), abierta por ([0-9]+(?:\.[0-9]+)?)');
    -- (23-dic, C-F45) EL FRENO FLOJO (c6 solo SUPONE un pago a cuenta de alguna factura mayor, sin nombrar ninguna) deja de
    -- serlo si ESTA capa encuentra algo que casa justo con el depósito: también para la devolución, el aporte y el otro ingreso
    v_flojo := v_propio is null and v_fr is not null and v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl
               and v_fac is null and (v_fr->>'mensaje') !~ 'el cobro del';
    if v_flojo and not v_mio and m.monto > 0 and not v_antes then
      v_exa := fn_bandeja_deposito_exacto(m.id);
      v_flojo := v_exa is null;
    end if;
    -- (23-dic, C-F45) «ES MÍO» CON FRENO FLOJO Y SU LÍNEA (la que Edgar escribió al elegirlo, o la de su regla): no hacen falta
    -- dos pasos. El banco mira el movimiento otra vez en el momento (por si ya casa con algo del libro) y, si sigue siendo
    -- solo una suposición y nada casa justo, entra en ESTA llamada con esa línea de motivo
    if v_mio and v_flojo and v_lev and v_fuente <> 'solo' and not (v_motivo is not null and coalesce(op->>'visto', '') = v_tok) then
      v_linea := coalesce(v_motivo, v_regla);
      if v_linea is not null then
        perform fn_banco_casar(m.id);
        select * into m from movimientos_banco where id = p_movimiento;
        if m.estado <> 'pendiente' then
          return jsonb_build_object('hecho', false, 'resuelto', true, 'movimiento_id', m.id, 'estado', m.estado,
                                    'por_que', 'Esto ya estaba en el libro: quedó casado con ello y no hay que registrarlo otra vez.');
        end if;
        v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
        v_c6f := v_c6;
        v_flojo := v_c6 = 'deposito_parcial' and fn_bandeja_deposito_exacto(m.id) is null;
      end if;
    end if;
    -- (24-dic) LO QUE LA PUERTA PREGUNTA YA ESTABA DICHO EN LA TARJETA: hay recibos de esa tienda, con otro total, esperando su cargo.
    -- La tarjeta los nombró (otros_recibos) y Edgar tocó «Así es» con eso a la vista: es la respuesta, y no se le pide que la escriba.
    -- Solo si los que la puerta nombra AHORA son de los que él vio, y si no hay nada más que preguntar de este cargo (otro recibo de
    -- este monto que espera un dato, una cuota que lo espera, una partida de antes de octubre): con un porqué escrito, la puerta ya
    -- no preguntaría por lo demás
    if v_lev and v_fuente <> 'solo' and v_motivo is null and v_propio is null and m.monto < 0 and p_accion = 'gasto' and d ? 'recibo'
       and jsonb_typeof(d->'otros_recibos') = 'array' and (v_fr->>'mensaje') ~ '^Puede ser su ticket con OTRO total'
       and not exists (select 1 from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]{1,18}) del', 'g') t(x)
                        where not ((d->'otros_recibos') @> to_jsonb(t.x[1]::bigint)))
       and not (fn_bandeja_sin_foto(m.id) ? 'espera_dato')
       and not exists (select 1 from prestamo_cuotas q where q.anulada_el is null and q.movimiento_id is null and q.monto = -m.monto)
       and not exists (select 1 from conciliacion_partidas pa where pa.resuelta_por_movimiento is null and pa.monto = m.monto) then
      v_visto := true;
      select format('Es el gasto de Operaciones del %s por %s. No es de los recibos de esa tienda que esperan su cargo con otro total (%s): '
                    'son otras compras (lo confirmó en la Bandeja)', fn_bandeja_dia(coalesce(r.fecha, fn_fecha_miami(r.creado))),
                    fn_bandeja_usd(abs(m.monto)),
                    (select string_agg(format('%s del %s', fn_bandeja_usd(r2.total), fn_bandeja_dia(coalesce(r2.fecha, fn_fecha_miami(r2.creado)))), ', '
                                       order by coalesce(r2.fecha, fn_fecha_miami(r2.creado)), r2.id)
                       from recibos r2 where (d->'otros_recibos') @> to_jsonb(r2.id)))
        into v_linea
        from recibos r
       where r.id = (d->>'recibo')::bigint;
    end if;
    if v_lev and v_fuente <> 'solo' and ((v_motivo is not null and coalesce(op->>'visto', '') = v_tok) or (v_mio and v_flojo and v_linea is not null)
                                         or (v_visto and v_linea is not null)) then
      -- Edgar leyó ESTE freno y escribió su porqué (o es «mío» con freno flojo y su línea): la puerta, con su motivo
      v_mot := coalesce(v_motivo, v_linea);
      v_con := true;
    else
      pr := case when p_accion = 'prestamo' then fn_bandeja_prestamista(m.desc_norm) end;
      v_hay := case when v_fac is not null
                    then format('Hay una factura por cobrar (la #%s, por %s), y el banco frena por si este depósito fuera un pago de ella.',
                                v_fac[1], fn_bandeja_usd(v_fac[2]::numeric))
                    else 'Hay facturas por cobrar, y el banco frena por si este depósito fuera el pago de una.' end;
      -- (20-dic, C-F43) lo que frena es SU GASTO DE OPERACIONES SIN FOTO (c6 lo llama «su ticket ya subido»): no le falta ningún dato
      -- ni hay que terminarlo; se dice cuál es y cómo registrarlo con él
      if v_propio is null and m.monto < 0 and not (d ? 'recibo') and (v_fr->>'mensaje') ~ '^Su ticket ya está subido' then
        sf := fn_bandeja_sin_foto(m.id);
        if jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb)) > 0 then
          -- (24-dic: «o elige esa misma obra» solo si contestarlo a mano lo une a ese gasto; si no es claro que es él, solo su tarjeta)
          v_sft := format('Anotaste en Operaciones un gasto por este mismo monto (el %s, a la obra %s%s, sin foto). Si es esa compra, '
                          'regístrala con ese gasto: está en su tarjeta%s. Si su obra está mal, corrígela en '
                          'Operaciones. Registrada de otra forma, el gasto quedaría dos veces cuando suba su foto. Si de verdad es otra '
                          'compra, escribe por qué.', fn_bandeja_dia((sf->'estrictos'->0->>'fecha')::date), sf->'estrictos'->0->>'obra',
                          coalesce(', ' || fn_bandeja_co(sf->'estrictos'->0->>'co'), ''),
                          case when fn_bandeja_gasto_claro(sf) then ', o elige esa misma obra' else '' end);
        -- (23-dic, C-F44) lo que espera son gastos sin foto de los que Edgar ya dijo que NO son la compra de este cargo: el
        -- freno de c6 sigue pidiendo el motivo, pero no se le dice que esta tarjeta lo registra con ese gasto
        elsif exists (select 1 from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]+) del [^(;]*\(([a-z_0-9]+)[):]', 'g') t(x))
              and not exists (select 1 from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]+) del [^(;]*\(([a-z_0-9]+)[):]', 'g') t(x)
                               where not (t.x[2] = 'sin_foto'
                                          and exists (select 1 from puente_en_banco u
                                                       where u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                                                         and u.recibo_id::text = t.x[1]))) then
          v_sft := 'Anotaste en Operaciones un gasto por este mismo monto y ya dijiste que no es la compra de este cargo. Si este '
                   'cargo es otra compra, escribe por qué y lo registro.';
        end if;
      end if;
      -- (23-dic, revisión) SE REGISTRA CON SU GASTO (lo que la tarjeta propone) y lo que frena es OTRO gasto sin foto por el mismo
      -- monto: se dice cuál es el otro (su día y su obra) y qué hacer. Antes la frase mandaba a tocar «Así es» en lo que la
      -- tarjeta propone, que es lo que Edgar acababa de tocar
      if v_propio is null and m.monto < 0 and d ? 'recibo' and (v_fr->>'mensaje') ~ '^Su ticket ya está subido' then
        select fn_bandeja_espera_llano('sin_foto_otro', p2.nombre, coalesce(r.fecha, fn_fecha_miami(r.creado)), round(r.total, 2), true)
          into v_sft
          from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]+) del [^(;]*\(([a-z_0-9]+)[):]', 'g') with ordinality as t(x, n)
          join recibos r on r.id::text = t.x[1]
          left join proyectos p2 on p2.id = btrim(r.proyecto_id)
         where t.x[2] = 'sin_foto' and t.x[1] is distinct from (d->>'recibo')
         order by t.n
         limit 1;
      end if;
      v_txt := case
        when v_mio and v_exa is not null then v_propio || ' Si de verdad es tuyo, escribe por qué.'
        when v_fr is null then v_propio || case when m.monto < 0 then ' Si de verdad es otra cosa, escribe por qué.'
                                                else ' Si de verdad es eso, escribe por qué.' end
        when v_propio is not null then v_propio || ' Además: ' || fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f)
        -- (la respuesta ES la que el banco mismo dice —un préstamo, dinero de Edgar— y c6 la frena por si fuera un cobro: el freno
        -- no manda a cobrar la factura)
        when p_accion = 'prestamo' and pr is not null and v_lev and (v_fr->>'mensaje') ~ c_expl
          then v_hay || case when pr->>'por' = 'linea'   -- (sexta vuelta: lo de una línea de crédito dada de alta)
                             then format(' Pero él mismo lo escribe como lo de tu línea de crédito de %s: si es dinero de la línea, confírmalo '
                                         'aquí abajo.', pr->>'prestamista')
                             else format(' Pero él mismo dice que lo deposita %s, un prestamista: si es el dinero del préstamo, confírmalo aquí '
                                         'abajo.', pr->>'prestamista') end
        when p_accion = 'aporte' and v_c6 = 'aporte_edgar' and v_lev and (v_fr->>'mensaje') ~ c_expl
          then v_hay || ' Pero él mismo dice que lo mandaste tú: si es dinero tuyo a la empresa, confírmalo aquí abajo.'
        when v_sft is not null then v_sft
        -- (23-dic, C-F45) la devolución, el aporte o el otro ingreso, con algo que casa justo: se dice qué es
        when v_exa ~ 'no está en el libro$'   -- (23-dic, revisión) … y esa factura no está en el libro: no se manda a cobrarla
          then format('Ojo: %s. Si este depósito es el pago de esa factura, déjalo esperando y avisa a quien te lleva la app: aquí no se '
                      'puede registrar como su cobro mientras la factura no esté en el libro. Si de verdad es otra cosa, escribe por qué.', v_exa)
        when v_exa is not null
          then format('Ojo: %s. Si este depósito es el pago de un cliente, regístralo como su cobro. Si de verdad es otra cosa, escribe por qué.', v_exa)
        else fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f) end;
      return jsonb_strip_nulls(jsonb_build_object(
        'hecho', false, 'movimiento_id', m.id, 'codigo', coalesce(v_fr->>'codigo', 'MX008'),
        'pide_motivo', case when v_lev and v_fuente <> 'solo' then true end,
        'freno', case when v_lev and v_fuente <> 'solo' then v_tok end,
        'por_que', case when v_corto then 'Lo que escribiste es muy corto para un porqué. ' else '' end || v_txt,
        -- (cuarta vuelta) propio: el freno es de ESTA capa (un prestamista, dinero de Edgar); flojo: c6 solo SUPONE un pago a
        -- cuenta de alguna factura mayor (en producción sale en casi todo depósito). Con eso fn_bandeja_aprobar sabe si la caja
        -- del porqué puede salir con la frase que Edgar ya dijo, o tiene que salir vacía. (C-F45) exacto: hay algo por cobrar que
        -- casa justo con el depósito (lo encontró esta capa, o c6 lo nombra): la caja sale vacía siempre
        'propio', case when v_propio is not null then true end,
        'flojo', case when v_flojo then true end,
        'exacto', case when v_exa is not null or (v_propio is null and (v_fr->>'mensaje') ~ c_expl and not v_flojo) then true end,
        -- (el banco mismo nombra al prestamista: la respuesta al freno ya está dicha; Edgar la confirma o la cambia)
        'sugerido', case when v_lev and pr->>'por' = 'linea'
                         then format('Es dinero de la línea de crédito de %s (lo dice el banco), no el pago de un cliente', pr->>'prestamista')
                         when v_lev and pr is not null
                         then format('Es un préstamo de %s (lo dice el banco), no el pago de un cliente', pr->>'prestamista') end));
    end if;
  elsif p_accion in ('personal', 'aporte', 'otro_ingreso') then
    -- (c6 no tiene nada que decir de este movimiento: la línea que estas respuestas llevan siempre. La de esta capa, solo en «es
    -- mío» y si c6 no tenía otra explicación: un retiro del cajero, por ejemplo, lleva la línea de Edgar)
    v_mot := coalesce(v_motivo,
                      case when p_accion = 'personal' and v_libre and m.monto < 0
                           then format('Gasto personal de Edgar pagado desde la empresa (%s): %s', c->>'nombre',
                                       case when v_fuente = 'solo' then 'regla suya en la Bandeja (entró solo)'
                                            when v_esp then 'regla suya en la Bandeja (él la aplicó a lo que ya esperaba)'
                                            else 'lo dijo en la Bandeja' end) end);
    -- (23-dic, C-F45) «es mío» de un remitente ya recordado como suyo: la línea la pone su regla
    if v_mot is null and v_mio then
      v_mot := v_regla;
    end if;
    if v_mot is null then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'pide_motivo', true,
               'por_que', case when p_accion = 'aporte'
                                 then 'Escribe en una línea de dónde salió ese dinero tuyo (queda escrito en el libro).'
                               when p_accion = 'otro_ingreso'
                                 then 'Escribe en una línea de qué es ese ingreso (queda escrito en el libro).'
                               when v_corto
                                 then 'Eso es muy corto: escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro).'
                               when v_mio
                                 then 'Escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro).'
                               when m.monto > 0
                                 then 'Escribe en una línea de qué era lo tuyo que te devolvieron (queda escrito en el libro).'
                               when c->>'clase' = 'cajero'
                                 then 'Es efectivo que salió del cajero. Si fue para ti, escribe en una línea para qué (queda escrito en el libro).'
                               else 'Para este movimiento el banco tenía otra explicación. Si de verdad es tuyo, escribe en una línea de qué '
                                    'fue (queda escrito en el libro).' end);
    end if;
    v_con := true;
  end if;
  if v_con then
    begin
      v_res := fn_bandeja_puerta(m.id, p_accion, d, v_mot);
    exception when others then
      if sqlstate !~ c_regla then
        raise;
      end if;
      return jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'codigo', sqlstate,
                                'por_que', fn_bandeja_freno_llano(sqlerrm, v_c6f));
    end;
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  if m.estado = 'pendiente' then
    -- (quinta vuelta) LA PUERTA CORRIÓ Y EL MOVIMIENTO SIGUE ESPERANDO PORQUE ESO ES LO QUE ESA RESPUESTA HACE: «Es otro movimiento»
    -- (el posible duplicado que no lo es) no registra nada; deja dicho que los dos cuentan y c6 pasa a proponer lo normal. Antes la
    -- respuesta quedaba guardada, pero esta capa contestaba «No se registró: sigue en la Bandeja.» y la tarjeta seguía preguntando
    -- lo mismo, con los mismos dos botones (un segundo toque daba «Esa opción ya no está…»). Ahora lo dice (`anotado`) y la tarjeta
    -- se pone al día (`cambio`: la pantalla la lee otra vez)
    if p_accion = 'banco' and d->>'llamar' = 'fn_banco_duplicado' and m.duplicado::text is distinct from v_dup0 then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'cambio', true, 'anotado', true,
                                'por_que', 'Anotado: es otro movimiento, distinto del que ya estaba, y los dos cuentan. Ahora dime qué es.');
    end if;
    -- la puerta no lo registró y lo dice (el pago a la cuadrilla que pide decidir algo); y si al llamarla cambió lo que el banco
    -- propone para ese movimiento, la tarjeta que se ve ya no vale (`cambio`)
    return jsonb_strip_nulls(jsonb_build_object(
      'hecho', false, 'movimiento_id', m.id, 'dicho', case when p_accion = 'cuadrilla' then true end,
      'cambio', case when p_accion = 'banco' and m.propuesta is distinct from v_prop0 then true end,
      'por_que', coalesce(v_res->>'por_que', v_res->>'nota', 'No se registró: sigue en la Bandeja.')));
  end if;
  -- UNA SOLA APP: si quedó casado con un cobro, lo que ese cobro deja dicho
  -- en Proyectos (la factura cobrada, o su abono, y «Cobrado» de la obra).
  -- Si no se puede, el cobro vale igual y se dice.
  if m.casado_clase = 'cobro' and coalesce(m.casado_ref, '') ~ '^[0-9a-fA-F-]{36}$' then
    v_cobro := m.casado_ref::uuid;
    -- (¿el cobro lo creó este registro, o ya estaba anotado y el depósito solo se casó con él? Deshacer anula solo el primero)
    v_nuevo := p_accion in ('cobro', 'anticipo') or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_cobrar');
    begin
      v_marc := fn_bandeja_proyectos(v_cobro, m.fecha);
    exception when others then
      v_marc := '[]'::jsonb;
      v_nota := 'El cobro quedó registrado, pero no pude dejarlo dicho en Proyectos: marca allí la factura como cobrada.';
    end;
    -- la tarifa del procesador que este cobro confirma (o enseña): de facturas ENTERAS; de un pago a cuenta no se aprende nada
    if p_accion = 'cobro' and d ? 'comision' and c->>'clase' = 'procesador' and not coalesce((d->>'a_cuenta')::boolean, false) then
      begin
        v_tar := fn_bandeja_tarifa_aprender(c->>'proc', (select array_agg((a->>'monto')::numeric) from jsonb_array_elements(d->'facturas') a),
                                            (d->>'comision')::numeric);
      exception when others then
        v_tar := null;
      end;
    end if;
  end if;
  select a.numero into v_num from asientos a where a.id = m.asiento_id;
  perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
  -- lo que este registro sustituye (el recibo que llegó después): lo anterior de ese movimiento queda deshecho, con su porqué
  update bandeja_hechos
     set deshecho_el = now(), deshecho_por = v_quien, deshecho_motivo = 'Llegó su recibo: lo registrado se cambió por él'
   where movimiento_id = m.id and deshecho_el is null and asiento_id is distinct from m.asiento_id;
  if not (v_antes and m.asiento_id is not distinct from v_as0) then
    insert into bandeja_hechos (id, movimiento_id, accion, datos, texto, fuente, solo, memoria_clave, dimelo_id, monto, asiento_id, corrio, por, tanda)
    values (v_hecho, m.id, p_accion,
            d || jsonb_strip_nulls(jsonb_build_object('marcadas', nullif(v_marc, '[]'::jsonb), 'cobro', v_cobro,
                                                      'cobro_nuevo', case when v_cobro is not null then v_nuevo end,
                                                      'motivo', case when v_con and (v_fr is not null or v_propio is not null) then v_mot end,
                                                      'tarifa', case when v_tar is not null then v_tar - 'veces' - 'origen' end,
                                                      -- (C-F31) entró con su regla, aplicada por Edgar a lo que ya esperaba
                                                      'ya_esperaban', case when v_esp then true end)),
            v->>'texto', v_fuente, v_fuente = 'solo', c->>'clave',
            case when coalesce(op->>'dimelo_id', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'dimelo_id')::uuid end,
            m.monto, m.asiento_id, v_corrio, v_quien, v_tanda);
  else
    v_hecho := null;
  end if;
  perform set_config('mx_bandeja.escribe', '', true);
  -- lo recordado: se guarda si Edgar lo pidió, y se cuenta si ya estaba
  -- (20-dic, C-F43: lo que se registró con un gasto de Operaciones no se recuerda —su obra es la de ESA compra—; y si un gasto
  -- contestado a mano se unió al suyo, se recuerda sin su recibo ni su CO)
  if coalesce((op->>'recordar')::boolean, false) and not v_antes
     and not (jsonb_typeof(p_datos) = 'object' and p_datos ? 'recibo') then
    v_mem := fn_bandeja_recordar(m.id, p_accion, d - 'recibo' - 'co' - 'exacto', case when op ? 'solo' then (op->>'solo')::boolean end, v_fuente);
    -- (23-dic, C-F45) lo que NO se recordó de un depósito personal, dicho: lo recordado de ese remitente es un cobro y no se
    -- pisa; o «mío» no viene de una persona por Zelle
    if v_mem is null and p_accion = 'personal' and m.monto > 0 and c ? 'clave' then
      v_nota := concat_ws(' · ', v_nota, coalesce(
                  (select format('no cambié lo que recuerdo de %s (%s): si ya no es así, quítalo en «Lo que recuerdo» y contéstalo otra vez', bm.nombre, bm.texto)
                     from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo')),
                  case when d->>'tipo' = 'mio' and c->>'clase' <> 'zelle_de'
                       then 'no lo dejo recordado: como tuyo solo recuerdo lo que te manda una persona por Zelle, y lo siguiente que llegue así puede ser otra cosa' end));
    end if;
  end if;
  if c ? 'clave' then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update bandeja_memoria set veces = veces + 1, ultima_vez = now() where clave = c->>'clave' and activa and accion = p_accion;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  -- lo de la IA de c8 que este registro deja abierto: lo cierra la pantalla
  -- por la función de borde, o la tarea por la puerta de c8. Y, de ellas, las
  -- que proponían LO MISMO que se acaba de registrar (una sola línea, a esta
  -- cuenta): c8 solo sabe cerrar una pendiente «rechazándola», pero su nota
  -- no tiene por qué decir que Edgar contestó otra cosa
  select jsonb_agg(q.id order by q.creado_el),
         jsonb_agg(q.id order by q.creado_el)
           filter (where d->>'cuenta' is not null and p_accion in ('gasto', 'personal', 'contratista')
                         and case when jsonb_typeof(q.propuesta->'lineas') = 'array' then jsonb_array_length(q.propuesta->'lineas') end = 1
                         and q.propuesta->'lineas'->0->>'cuenta' = d->>'cuenta')
    into v_ia, v_ia_ig
    from contador_propuestas q where q.movimiento_id = m.id and q.estado = 'pendiente';
  -- (cuarta vuelta) «ES SU RECIBO» EN UNO DE DOS CARGOS IGUALES: el recibo ya quedó con este, y el otro seguía arriba diciendo
  -- «llegó su recibo… el gasto está dos veces» (ya no era verdad), con dos botones que fallaban, hasta la siguiente pasada de la
  -- rutina. Ahora c6 mira los demás aquí mismo: el que ya no tiene un recibo libre deja de esperar
  if v_antes then
    begin
      perform fn_bandeja_recibos(jsonb_build_object('ms', 700));
    exception when others then
      null;   -- lo dirá la siguiente pasada de la rutina
    end;
  end if;
  -- (23-dic, cierre de C-F43) EL GASTO DE OPERACIONES SIN FOTO QUE YA QUEDÓ CON ESTE CARGO, EN LA TARJETA DE OTRO: si cuadraba
  -- también con otro cargo (o se le parecía), a ese el banco le seguía diciendo «su ticket ya está subido y espera», y su tarjeta,
  -- «Ya subiste el recibo de esta compra, pero le falta un dato… este cargo se casa solo con él»: ya no era verdad (ese gasto ya
  -- está en el libro, con este cargo), y seguía así hasta la siguiente pasada del banco. Ahora el banco mira esos otros aquí
  -- mismo (fn_banco_casar, lo que la pantalla del banco llama al abrir un movimiento: lo casa si casa solo, o rehace lo que
  -- propone). Pocos (los que nombran ese gasto), y si alguno no se puede mirar, lo dirá la siguiente pasada
  -- (24-dic) Y «ES SU RECIBO» EN UNO DE VARIOS CARGOS IGUALES QUE TODAVÍA NO ESTABAN REGISTRADOS: los demás seguían proponiendo ese
  -- mismo recibo, con un «Así es» que decía que no («ya quedó con otra compra»), y su gasto de Operaciones no se veía. Se miran igual
  if not v_antes and (d ? 'recibo' or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_casar_con')) then
    for v_otro in
      select mm.id
        from movimientos_banco mm
       where mm.estado = 'pendiente' and mm.id <> m.id
         and ((d ? 'recibo' and mm.propuesta->>'motivo' = 'ticket_en_bandeja'
               and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mm.propuesta->'tickets_bandeja') = 'array'
                                                                   then mm.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                            where t->>'recibo' = d->>'recibo'))
              or (p_accion = 'banco' and mm.propuesta->>'motivo' = 'varios_candidatos' and mm.cuenta = m.cuenta and mm.monto = m.monto))
       order by mm.fecha, mm.id
       limit 12
    loop
      begin
        perform fn_banco_casar(v_otro);
      exception when others then
        null;   -- lo dirá la siguiente pasada de la rutina
      end;
    end loop;
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'hecho_id', v_hecho, 'movimiento_id', m.id, 'estado', m.estado, 'asiento_id', m.asiento_id, 'asiento', v_num,
    'texto', v->>'texto', 'monto', m.monto,
    'facturas_cobradas', (select nullif(jsonb_agg(jsonb_build_object('id', y->'id', 'num', y->'num')), '[]'::jsonb)
                            from jsonb_array_elements(v_marc) y where y->>'que' = 'cobrada'),
    'cobrado_proyectos', (select nullif(sum((y->>'sumado')::numeric), 0) from jsonb_array_elements(v_marc) y),
    'recordado', v_mem, 'propuestas_ia', v_ia, 'propuestas_ia_iguales', v_ia_ig, 'nota', v_nota));
end $$;
revoke execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) to authenticated;
comment on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) is 'c17: «Así es»: valida una acción de la lista cerrada y la registra por la puerta de c6 (o de c10) que corresponde, SIEMPRE primero sin motivo: si la puerta frena (o esta capa: un depósito que el banco dice de un prestamista o del propio Edgar no entra como dinero de un cliente), devuelve lo que dijo (en llano) y la huella de ese freno, y un motivo solo lo levanta con ella. Devuelve {hecho: true, …} o {hecho: false, por_que, pide_motivo, freno, pide_obra, campos}; nada queda a medias. Deja el rastro en bandeja_hechos y, al cobrar, lo deja dicho en Proyectos. (C-F45) «Es mío, no de la empresa» en un depósito (personal con tipo «mio»): si c6 solo supone un pago a cuenta y nada por cobrar casa justo, entra en una llamada con su línea (la escrita, o la de la regla de ese remitente); si algo casa justo (fn_bandeja_deposito_exacto), frena siempre y lo dice (`exacto`), también para la devolución, el aporte y el otro ingreso. (Cierre de la revisión del 23-dic) El porqué de «es mío» pide al menos 3 letras o números (con menos, no registra y lo dice; el freno que hubiera sale igual, con su huella); si lo que casa justo es una factura que no está en el libro, el «Ojo» no manda a cobrarla (esa puerta la rechaza): dice que lo deje esperando y avise; y con fuente «solo» o «esperan» no entra lo que tiene un registro deshecho en Banco.';

-- LO QUE REGISTRÓ LA IA DE ANTES (c8) AL APROBAR SU PROPUESTA desde la
-- tarjeta nueva: el «Así es» de una recomendación que venía de una propuesta
-- pendiente de c8 se registra por SU camino de siempre (la función de borde
-- «contador», acción «aprobar»: ella clasifica, aprende su regla y cuenta el
-- acierto en su marcador). Pero ese camino no deja rastro aquí: la respuesta
-- no salía en «Lo que contestaste estos días», no se podía deshacer desde la
-- Bandeja y no ofrecía «Recordarlo». Esta función ANOTA ese registro: no
-- toca el libro. Comprueba que el movimiento quedó clasificado con el
-- asiento de una propuesta de c8 aprobada (o editada: Edgar cambió la obra)
-- y deja su fila en bandeja_hechos (la acción y los datos, leídos del
-- asiento: una sola línea de gasto, o «es mío»), con lo que Edgar pidió
-- recordar. p_opciones: {recordar, solo, fuente}. Devuelve {hecho: true,
-- hecho_id, texto, asiento, recordado} o {hecho: false, por_que}. Llamarla
-- dos veces no anota dos veces.
-- (Cuarta vuelta) Y LO QUE EDGAR REGISTRA POR EL CAMINO DE ANTES, dentro de
-- «Más opciones» (p_opciones {fuente: "mas"}): «Según yo → Clasificar» y el
-- «Así es» de la IA de antes (los registra c8), «Otra cosa…» (clasificar a
-- una cuenta, dinero entre cuentas, casarlo con un asiento: los registra c6)
-- y las opciones del banco cuya puerta no está en la lista de esta capa.
-- Antes nada de eso dejaba rastro: no salía en «Lo que contestaste estos
-- días», no tenía su «Deshacer» ni se recordaba. Aquí se anota lo que quedó,
-- leído del libro: un gasto o algo personal (una sola línea: se puede
-- recordar), o «a mano» (la acción «mano»: repartido entre varias cuentas,
-- un traspaso, casado con algo que ya estaba), con su texto llano. Tampoco
-- toca el libro, y deshacerlo es des-casarlo por c6, como todo lo demás.
create or replace function public.fn_bandeja_anotar(p_movimiento uuid, p_opciones jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  op      jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  v_mas   boolean;
  m       movimientos_banco;
  q       contador_propuestas;
  k       cuentas;
  c       jsonb;
  d       jsonb;
  v_ia    boolean;
  v_acc   text;
  v_txt   text;
  v_cta   text;
  v_pid   text;
  v_obra  text;
  v_n     int;
  v_id    uuid;
  v_mem   jsonb;
  v_num   text;
  v_usd   text;
begin
  v_quien := fn_bandeja_quien();
  v_mas := coalesce(op->>'fuente', '') = 'mas';
  if p_movimiento is null then
    raise exception using errcode = '22023', message = 'Falta el movimiento.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_movimiento::text));
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado not in ('casado', 'en_transito') or m.asiento_id is null
     or (not v_mas and (m.estado <> 'casado' or m.casado_clase is distinct from 'clasificado')) then
    return jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'por_que', 'Ese movimiento no quedó registrado.');
  end if;
  select * into q from contador_propuestas p
   where p.movimiento_id = m.id and p.asiento_id = m.asiento_id and p.estado in ('aprobada', 'editada')
   order by p.aprobado_el desc nulls last limit 1;
  v_ia := found;
  if not v_ia and not v_mas then
    return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'por_que', 'Eso no lo registró la IA al aprobar su propuesta.');
  end if;
  select h.id into v_id from bandeja_hechos h where h.movimiento_id = m.id and h.asiento_id = m.asiento_id and h.deshecho_el is null limit 1;
  select a.numero into v_num from asientos a where a.id = m.asiento_id;
  v_usd := fn_bandeja_usd(abs(m.monto));
  -- lo que entró, leído del asiento: las líneas que no son la del banco
  select count(*), min(l.cuenta), min(l.proyecto_id) into v_n, v_cta, v_pid
    from asiento_lineas l where l.asiento_id = m.asiento_id and l.cuenta <> m.cuenta;
  if v_n <> 1 and not v_mas then
    return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'asiento', v_num,
                              'por_que', 'Quedó registrado repartido entre varias cuentas: para deshacerlo, pídeselo a quien te lleva la app.');
  end if;
  select * into k from cuentas k2 where k2.codigo = v_cta;
  v_obra := (select p.nombre from proyectos p where p.id = v_pid);
  if m.casado_clase = 'clasificado' and v_n = 1 and v_cta = '3200' and m.monto < 0 then
    v_acc := 'personal';
    d := jsonb_build_object('cuenta', v_cta);
    v_txt := format('Es tuyo, no de la empresa: %s que salen como retiro tuyo (no es un gasto del negocio).', v_usd);
  elsif m.casado_clase = 'clasificado' and v_n = 1 and m.monto < 0
        and (k.tipo in ('costo', 'gasto', 'otro_gasto') or (k.tipo = 'activo' and k.codigo like '15%')) then
    v_acc := 'gasto';
    d := jsonb_strip_nulls(jsonb_build_object('cuenta', v_cta, 'proyecto_id', v_pid));
    v_txt := case when k.tipo = 'activo'
                  then format('Es la compra de un equipo que se queda en la empresa («%s»): %s. No es un gasto del mes.', fn_bandeja_cuenta_llana(v_cta), v_usd)
                  else format('Es un gasto de «%s»%s: %s.', fn_bandeja_cuenta_llana(v_cta), coalesce(' de la obra ' || v_obra, ''), v_usd) end;
  else
    -- «a mano»: lo que quedó, dicho en llano por la clase de su casado y las cuentas de su asiento
    v_acc := 'mano';
    d := jsonb_strip_nulls(jsonb_build_object('clase', m.casado_clase, 'cuenta', case when v_n = 1 then v_cta end,
                                              'proyecto_id', case when v_n = 1 then v_pid end));
    v_txt := case
      when m.casado_clase = 'transferencia' and v_n = 1
        then format('Es dinero entre tus cuentas (con %s): %s. No es un gasto ni un ingreso.', coalesce(k.nombre, 'otra cuenta tuya'), v_usd)
      when m.casado_clase = 'clasificado' and v_n = 1
        then fn_bandeja_opcion_texto(jsonb_build_object('llamar', 'fn_banco_clasificar', 'args', jsonb_build_object('p_lineas',
               jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', v_cta, 'proyecto_id', v_pid))))), m.monto, m.id)
      when m.casado_clase = 'clasificado'
        then format('Lo repartiste entre %s: %s.',
                    (select string_agg('«' || fn_bandeja_cuenta_llana(z.cuenta) || '»', ' y ' order by z.cuenta)
                       from (select distinct l.cuenta from asiento_lineas l where l.asiento_id = m.asiento_id and l.cuenta <> m.cuenta) z), v_usd)
      when m.casado_clase = 'cobro' then format('Es el cobro de un cliente: %s.', v_usd)
      else format('Lo casaste a mano con lo que ya estaba en el libro: %s.', v_usd) end;
  end if;
  if v_ia then
    d := d || jsonb_build_object('propuesta_ia', q.id);
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  if v_id is null then
    v_id := gen_random_uuid();
    perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
    insert into bandeja_hechos (id, movimiento_id, accion, datos, texto, fuente, solo, memoria_clave, monto, asiento_id, corrio, por)
    values (v_id, m.id, v_acc, d, v_txt, case when v_mas then 'mas' else 'recomendacion' end, false, c->>'clave', m.monto, m.asiento_id,
            'pantalla', v_quien);
    perform set_config('mx_bandeja.escribe', '', true);
    if coalesce((op->>'recordar')::boolean, false) and v_acc in ('gasto', 'personal') then
      v_mem := fn_bandeja_recordar(m.id, v_acc, d - 'propuesta_ia' - 'proyecto_id', case when op ? 'solo' then (op->>'solo')::boolean end, 'tarjeta');
    end if;
    if c ? 'clave' then
      perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
      update bandeja_memoria set veces = veces + 1, ultima_vez = now() where clave = c->>'clave' and activa and accion = v_acc;
      perform set_config('mx_bandeja.escribe', '', true);
    end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object('hecho', true, 'hecho_id', v_id, 'movimiento_id', m.id, 'estado', m.estado,
                                              'asiento_id', m.asiento_id, 'asiento', v_num, 'texto', v_txt, 'monto', m.monto,
                                              'recordado', v_mem));
end $$;
revoke execute on function public.fn_bandeja_anotar(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_anotar(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_anotar(uuid, jsonb) is 'c17: anota en el rastro de la Bandeja (bandeja_hechos) lo que quedó registrado por otro camino: lo que la IA de c8 registró al aprobar su propuesta desde la tarjeta nueva y, con {fuente: "mas"}, lo que Edgar registra por el camino de antes dentro de «Más opciones» («Según yo», «Otra cosa…»), para que salga en «Lo que contestaste estos días», se pueda deshacer y se recuerde como las demás respuestas. No toca el libro; dos veces no anota dos veces. Solo el dueño, con su sesión.';

-- DESHACER algo que la Bandeja registró (lo que entró solo, o un «Así es»
-- equivocado), con su motivo: se des-casa por la puerta de c6 (su asiento
-- se reversa y el movimiento vuelve a la Bandeja) y lo deshecho NO vuelve a
-- entrar solo. Además:
--   · EL PAGO A LA CUADRILLA que repartió c10 se deshace por la puerta de
--     c10 (fn_jornal_deshacer: su reparto queda deshecho y sus horas libres);
--     des-casarlo a secas dejaba el reparto «aplicado» con su asiento
--     reversado y el control de c10 en rojo.
--   · Si lo registrado creó un COBRO (el pago de una factura, un anticipo,
--     también por una opción de c6), ese cobro se anula por la puerta de c3
--     y la factura vuelve a quedar por cobrar; un cobro que ya estaba
--     anotado y con el que el depósito solo se casó, se queda.
--   · PROYECTOS queda como dice EL LIBRO en ese momento (no como la foto de
--     «antes» de ese registro: con dos pagos a cuenta de una factura,
--     deshacer el primero la dejaba con cero cobrado teniendo el libro el
--     segundo): cada factura que ese cobro tocó, cobrada solo si el libro no
--     le deja saldo, y con lo abonado que el libro diga; y a «Cobrado» de la
--     obra se le resta lo que ese registro le sumó.
--   · (C-P3 paquete B, 9-dic) EL HITO que esta capa pasó a «cobrado» al
--     quedar cobrada su factura vuelve a «facturado» si la factura deja de
--     estar cobrada. Solo el que movió un registro de esta capa: el que
--     marcó Edgar a mano no se toca.
--   · LA TARIFA del procesador que ese cobro confirmó pierde esa vez.
--   · «QUE LO SIGUIENTE ENTRE SOLO» de esa contraparte SE APAGA (la regla
--     sigue recordada: se propone): quien deshace una respuesta no quiere
--     que el siguiente cargo de ese comercio entre sin preguntar con la
--     misma respuesta. p_opciones {deja_solo: false} la deja encendida (el
--     cargo de más de un comercio cuya regla está bien).
-- Si el movimiento ya no está como lo dejó este registro (alguien lo
-- des-casó por otro lado), solo se marca. Devuelve {deshecho, estado,
-- cobro_anulado, solo_apagado (el nombre del comercio), ia_caducar (las
-- propuestas de c8 aprobadas cuyo asiento se acaba de reversar: la pantalla
-- las cierra por la función de borde)}.
drop function if exists public.fn_bandeja_deshacer(uuid, text);
create or replace function public.fn_bandeja_deshacer(p_hecho uuid, p_motivo text, p_opciones jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  op      jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  h       bandeja_hechos;
  m       movimientos_banco;
  v_res   jsonb;
  x       jsonb;
  v_cobro uuid;
  v_rep   uuid;
  v_anul  boolean := false;
  v_sl    numeric;
  v_cl    numeric;
  v_ia    jsonb;
  v_apag  text;
  v_olv   text;
  v_ok    boolean;
  v_a0    numeric;
  v_a1    numeric;
  v_baja  numeric;
  v_p0    boolean;
  v_mot   text := nullif(btrim(regexp_replace(coalesce(p_motivo, ''), '\s+', ' ', 'g')), '');
begin
  v_quien := fn_bandeja_quien();
  if v_mot is null or length(v_mot) < 3 then
    raise exception using errcode = '22023', message = 'Deshacer dice por qué (queda escrito).';
  end if;
  select * into h from bandeja_hechos where id = p_hecho;
  if not found then
    raise exception using errcode = '22023', message = 'Eso no está entre lo que la Bandeja registró.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || h.movimiento_id::text));
  select * into h from bandeja_hechos where id = p_hecho;
  if h.deshecho_el is not null then
    raise exception using errcode = 'MX008', message = 'Eso ya estaba deshecho.';
  end if;
  select * into m from movimientos_banco where id = h.movimiento_id;
  if found and m.estado <> 'pendiente' and m.asiento_id is not distinct from h.asiento_id then
    -- lo de la IA (c8) aprobado con este asiento: al reversarlo queda sin asiento vivo, y lo cierra la pantalla
    select jsonb_agg(q.id order by q.creado_el) into v_ia
      from contador_propuestas q
     where q.movimiento_id = m.id and q.asiento_id = h.asiento_id and q.estado in ('aprobada', 'editada');
    v_cobro := case when m.casado_clase = 'cobro' and coalesce(m.casado_ref, '') ~ '^[0-9a-fA-F-]{36}$' then m.casado_ref::uuid end;
    -- el pago a la cuadrilla que repartió c10: por la puerta de c10 (ella des-casa por c6 y deja su reparto deshecho)
    if to_regclass('public.jornal_repartos') is not null and to_regprocedure('public.fn_jornal_deshacer(uuid,text)') is not null then
      execute 'select r.id from public.jornal_repartos r where r.movimiento_id = $1 and r.asiento_id = $2 and r.estado = ''aplicado'' '
              'order by r.creado_el desc limit 1' into v_rep using m.id, h.asiento_id;
    end if;
    if v_rep is not null then
      execute 'select public.fn_jornal_deshacer($1, $2)' into v_res using v_rep, v_mot;
    else
      v_res := fn_banco_descasar(m.id, v_mot);
    end if;
    -- el cobro que ESTE registro creó: des-casar suelta el depósito pero deja el cobro anotado; se anula (la factura vuelve a
    -- quedar por cobrar) y c6 vuelve a proponer para el depósito
    if v_cobro is not null
       and (h.accion in ('cobro', 'anticipo') or coalesce((h.datos->>'cobro_nuevo')::boolean, false)
            or (h.accion = 'banco' and h.datos->>'llamar' = 'fn_banco_cobrar'))
       and exists (select 1 from cobros k where k.id = v_cobro and k.estado = 'vigente') then
      perform fn_cobro_anular(v_cobro, v_mot);
      perform fn_banco_casar(m.id);
      v_anul := true;
    end if;
    -- Proyectos, como dice EL LIBRO ahora: cada factura que este registro tocó.
    -- (Cuarta vuelta) A «Cobrado» de la obra se le resta lo que este registro le sumó SOLO EN LO QUE LA FACTURA DEJA DE ESTAR
    -- COBRADA en Proyectos. Al deshacer el casado de un depósito con un cobro que YA estaba anotado, el cobro sigue vivo y la
    -- factura sigue cobrada: antes se restaba igual, y al volver a tocar «Así es» ya no se sumaba (la factura ya estaba marcada):
    -- «Cobrado» y «Falta» de la obra quedaban mal
    for x in select value from jsonb_array_elements(coalesce(h.datos->'marcadas', '[]'::jsonb)) loop
      select coalesce(fc.saldo_libro, 0), coalesce(fc.cobrado_libro, 0) into v_sl, v_cl
        from facturas_cobro fc where fc.id = (x->>'id')::bigint;
      v_ok := found;
      select case when coalesce(f.pagada, false) then coalesce(f.monto, 0) else coalesce(f.cobrado, 0) end, coalesce(f.pagada, false)
        into v_a0, v_p0
        from facturas f where f.id = (x->>'id')::bigint;
      if v_ok and v_sl > 0 then
        update facturas f
           set pagada = false, cobrada_el = null, cobrado = v_cl
         where f.id = (x->>'id')::bigint
           and (coalesce(f.pagada, false) or coalesce(f.cobrado, 0) is distinct from v_cl);
      end if;
      select case when coalesce(f.pagada, false) then coalesce(f.monto, 0) else coalesce(f.cobrado, 0) end into v_a1
        from facturas f where f.id = (x->>'id')::bigint;
      v_baja := least(coalesce((x->>'sumado')::numeric, 0), greatest(coalesce(v_a0, 0) - coalesce(v_a1, 0), 0));
      if v_baja > 0 then
        update finanzas_proyecto
           set cobrado = round(greatest(coalesce(cobrado, 0) - v_baja, 0), 2)
         where proyecto_id = x->>'proyecto_id';
      end if;
      -- (C-P3 paquete B) EL HITO que un registro de esta capa pasó a «cobrado» vuelve a «facturado» SOLO si su factura deja de
      -- estar cobrada con este deshacer (la que sigue cobrada —el cobro ya estaba anotado y sigue vivo— conserva su hito). Lo
      -- movió este registro, u otro que sigue en pie (el segundo pago a cuenta cerró la factura y se deshace el primero). El que
      -- marcó Edgar a mano, o la función de QuickBooks, no lo lleva escrito ningún registro: no se toca.
      -- (9-dic, revisión) O LO MOVIÓ LA RUTINA (fn_bandeja_cobradas): un pago a cuenta por una tarjeta y el resto por un pago en
      -- línea; la rutina cerró la factura y pasó el hito, y ahora se deshace el pago a cuenta. Antes el hito se quedaba en
      -- «cobrado» (el portal decía «Paid» de una factura que debe): lo que la rutina movió está en su rastro
      -- (bandeja_config.solo_ultimo → cobradas), y ese renglón queda con su «deshecho_el»
      if coalesce(v_p0, false)
         and exists (select 1 from facturas f where f.id = (x->>'id')::bigint and not coalesce(f.pagada, false)) then
        update hitos hh
           set estado = 'facturado'
         where hh.estado = 'cobrado'
           and hh.id = (select f.hito_id from facturas f where f.id = (x->>'id')::bigint)
           and (exists (select 1
                          from bandeja_hechos o
                         cross join lateral jsonb_array_elements(case when jsonb_typeof(o.datos->'marcadas') = 'array'
                                                                      then o.datos->'marcadas' else '[]'::jsonb end) y
                         where (o.id = h.id or o.deshecho_el is null)
                           and y->>'id' = x->>'id' and y->'hito'->>'id' = hh.id::text)
                or exists (select 1
                             from bandeja_config g
                            cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array'
                                                                         then g.solo_ultimo->'cobradas' else '[]'::jsonb end) y
                            where g.id = 1 and y->>'id' = x->>'id' and y->'hito'->>'id' = hh.id::text
                              and not (y ? 'deshecho_el')));
        if exists (select 1
                     from bandeja_config g
                    cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array'
                                                                 then g.solo_ultimo->'cobradas' else '[]'::jsonb end) y
                    where g.id = 1 and y->>'id' = x->>'id' and not (y ? 'deshecho_el')) then
          perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
          update bandeja_config g
             set solo_ultimo = jsonb_set(g.solo_ultimo, '{cobradas}',
                   (select jsonb_agg(case when y.e->>'id' = x->>'id' and not (y.e ? 'deshecho_el')
                                          then y.e || jsonb_build_object('deshecho_el', clock_timestamp()) else y.e end order by y.n)
                      from jsonb_array_elements(g.solo_ultimo->'cobradas') with ordinality as y(e, n)))
           where g.id = 1;
          perform set_config('mx_bandeja.escribe', '', true);
        end if;
      end if;
    end loop;
    -- la tarifa del procesador que este cobro confirmó (o enseñó): pierde esa vez
    if h.datos ? 'tarifa' then
      begin
        perform fn_bandeja_tarifa_olvidar(h.datos->'tarifa', false);
      exception when others then
        null;
      end;
    end if;
  end if;
  perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
  update bandeja_hechos set deshecho_el = now(), deshecho_por = v_quien, deshecho_motivo = v_mot where id = h.id;
  perform set_config('mx_bandeja.escribe', '', true);
  -- «que lo siguiente entre solo» de esa contraparte se apaga (salvo que Edgar diga que siga)
  if coalesce((op->>'deja_solo')::boolean, true) and h.memoria_clave is not null then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update bandeja_memoria set solo = false, solo_desde = null, cambiada_por = v_quien, cambiada_el = now()
     where clave = h.memoria_clave and solo
    returning nombre into v_apag;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  -- (cuarta vuelta) «Y OLVIDA LO QUE TE DIJE DE X»: quien deshace para corregir no quiere que la tarjeta que vuelve (ni las
  -- siguientes de ese comercio) le recomiende otra vez lo que acaba de decir que estaba mal. Si Edgar lo marca, lo recordado de
  -- esa contraparte se da de baja aquí mismo
  if coalesce((op->>'olvida')::boolean, false) and h.memoria_clave is not null then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update bandeja_memoria set activa = false, solo = false, solo_desde = null, cambiada_por = v_quien, cambiada_el = now()
     where clave = h.memoria_clave and activa
    returning nombre into v_olv;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  select * into m from movimientos_banco where id = h.movimiento_id;
  return jsonb_strip_nulls(jsonb_build_object('deshecho', true, 'hecho_id', h.id, 'movimiento_id', h.movimiento_id, 'estado', m.estado,
                                              'cobro_anulado', case when v_anul then true end, 'banco', v_res,
                                              'solo_apagado', v_apag, 'olvidado', v_olv, 'ia_caducar', v_ia));
end $$;
revoke execute on function public.fn_bandeja_deshacer(uuid, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_deshacer(uuid, text, jsonb) to authenticated;
comment on function public.fn_bandeja_deshacer(uuid, text, jsonb) is 'c17: deshace, con su motivo, algo que la Bandeja registró: lo des-casa por c6 (el pago a la cuadrilla, por c10), anula el cobro que ese registro creó, deja Proyectos como dice el libro (la factura, su abono, «Cobrado» de la obra y el hito que este registro pasó a cobrado), quita la vez de la tarifa que confirmó, apaga «que entre solo» de esa contraparte (salvo deja_solo: false) y lo deja marcado: lo deshecho no vuelve a entrar solo.';

-- DESHACER UNA DECISIÓN DE GRUPO entera («Así es para los 25», con la obra
-- equivocada): todos los registros vivos de esa tanda, con UN motivo. Cada
-- uno pasa por fn_bandeja_deshacer (y «que entre solo» de ese comercio se
-- apaga, salvo deja_solo: false); el que no se pueda (un mes ya cerrado) se
-- queda y se dice. Corta por reloj mucho antes del corte de la API (3 s de
-- fábrica; p_opciones {ms}) y dice «sigue»: se la llama otra vez.
drop function if exists public.fn_bandeja_deshacer_tanda(uuid, text);
create or replace function public.fn_bandeja_deshacer_tanda(p_tanda uuid, p_motivo text, p_opciones jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  op       jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  h        record;
  r        jsonb;
  v_n      int := 0;
  v_quedan jsonb := '[]'::jsonb;
  v_ia     jsonb := '[]'::jsonb;
  v_apag   text;
  v_olv    text;
  v_sigue  boolean := false;
  v_fin    timestamptz;
begin
  perform fn_bandeja_quien();
  if p_tanda is null or nullif(btrim(coalesce(p_motivo, '')), '') is null or length(btrim(p_motivo)) < 3 then
    raise exception using errcode = '22023', message = 'Deshacer dice por qué (queda escrito).';
  end if;
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(op->>'ms'), 3000), 50), 6000) / 1000.0);
  for h in select b.id, b.movimiento_id from bandeja_hechos b where b.tanda = p_tanda and b.deshecho_el is null order by b.el, b.id loop
    if v_n > 0 and clock_timestamp() > v_fin then
      v_sigue := true;
      exit;
    end if;
    begin
      r := fn_bandeja_deshacer(h.id, p_motivo, jsonb_build_object('deja_solo', coalesce((op->>'deja_solo')::boolean, true),
                                                                  'olvida', coalesce((op->>'olvida')::boolean, false)));
      v_n := v_n + 1;
      v_ia := v_ia || coalesce(r->'ia_caducar', '[]'::jsonb);
      v_apag := coalesce(r->>'solo_apagado', v_apag);
      v_olv := coalesce(r->>'olvidado', v_olv);
    exception when others then
      if sqlstate !~ '^(MX[0-9A-Z]+|22023|22007|23514)$' then
        raise;
      end if;
      v_quedan := v_quedan || jsonb_build_object('hecho_id', h.id, 'movimiento_id', h.movimiento_id, 'por_que', fn_bandeja_freno_llano(sqlerrm));
    end;
  end loop;
  return jsonb_strip_nulls(jsonb_build_object('tanda', p_tanda, 'deshechos', v_n, 'quedan', v_quedan, 'sigue', case when v_sigue then true end,
                                              'solo_apagado', v_apag, 'olvidado', v_olv, 'ia_caducar', nullif(v_ia, '[]'::jsonb)));
end $$;
revoke execute on function public.fn_bandeja_deshacer_tanda(uuid, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_deshacer_tanda(uuid, text, jsonb) to authenticated;
comment on function public.fn_bandeja_deshacer_tanda(uuid, text, jsonb) is 'c17: deshace entera una decisión de grupo (todos los registros vivos de esa tanda) con un solo motivo; el que no se pueda se queda y se dice; corta por reloj (3 s de fábrica) y dice «sigue».';


-- ---------------------------------------------------------------------
-- 11. LA RECOMENDACIÓN: UNA sola, o ninguna. Por orden, en un DEPÓSITO: lo
--     que ya está en el libro (el otro lado de un traspaso, un cobro que lo
--     nombra); lo que el banco mismo dice que es un préstamo; lo que c6
--     reconoce con certeza (un traspaso, los intereses, dinero del propio
--     Edgar: nunca el cobro de un cliente); lo que Edgar ya dijo de esa
--     contraparte (la memoria: SUS facturas, o una parte de la única que
--     tiene por cobrar; si no cuadra con ninguna, se pregunta: nunca se
--     supone un anticipo); las facturas que explican el depósito, entre
--     TODAS las que tienen saldo (primero las marcadas cobradas en
--     Proyectos); y la única opción que c6 propone (la retención de una
--     factura). En un CARGO: lo que c6 reconoce con certeza (un traspaso,
--     los intereses, la cuota de un préstamo); lo que cobra el procesador
--     de tarjetas; el aviso de que va a un prestamista; lo que Edgar ya
--     dijo; la propuesta pendiente de la IA de c8; y lo que sugiere la
--     descripción del comercio.
--     Devuelve {accion, datos, texto, porque, fuente (banco | app | memoria
--     | ia | nombre), pide_obra, pide_motivo, pide} o {aviso} (nada que
--     tocar aquí: se contesta en otra parte, en «Más opciones» o diciéndolo)
--     o {aviso, elige: [{opcion, huella, texto, boton}], pill} (el banco lo
--     reconoce de varias formas igual de válidas: se pregunta cuál) o nulo
--     (no se sabe: «Dímelo»). No escribe nada.
--
--     (Cuarta vuelta) LA OPCIÓN 0 DE c6 NO SE DA POR HECHA. Antes, lo que el
--     banco «ya reconoce» salía afirmado con su primera opción aunque c6
--     ofreciera varias igual de válidas, y aunque esa primera fuera una
--     salida «con su motivo». Con las dos Amex del plan dadas de alta, el
--     pago de la Gold desde el banco salía «Es el pago de tu tarjeta Amex
--     Business Blue» (c6 las ordena por su código); y cuando después llegaba
--     el abono a la Gold, «Es el pago de esta tarjeta, hecho desde Banco
--     operativo»: dos «Así es» a dos frases seguras dejaban el pago dos veces
--     en el banco del libro y la Blue pagada sin haberse pagado, con todos
--     los controles en verde. Y la devolución de una compra en la tarjeta se
--     recomendaba como «pago de esta tarjeta». Ahora:
--       · la opción 0 se recomienda solo si es la ÚNICA de su puerta que no
--         pide un porqué (fn_bandeja_opcion_cero); con dos o más, se
--         PREGUNTA cuál, enseñándolas (elige), y una opción que c6 marca «con
--         su motivo» no se recomienda nunca;
--       · el abono en la tarjeta que no dice que es un pago se propone como
--         la devolución de una compra (la de su recibo, si c6 la encontró; si
--         no, por el nombre del comercio, pidiendo la obra) o se pregunta;
--       · y el abono que sí es un pago a esta tarjeta no se recomienda si hay
--         un pago por ese mismo monto, registrado hace poco como el de OTRA
--         tarjeta, que sigue sin llegar a ella: se avisa (puede ser este).
-- ---------------------------------------------------------------------
-- ¿SE PUEDE DAR POR BUENA LA OPCIÓN 0 DE c6? «unica»: es la única de su
-- puerta que no pide un porqué escrito; «varias»: hay dos o más así (igual
-- de válidas para c6: hay que preguntar cuál); «motivo»: la opción 0 pide su
-- porqué (para c6, «esto no es lo normal»); nulo: no hay opciones.
create or replace function public.fn_bandeja_opcion_cero(p_opciones jsonb) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when jsonb_typeof(p_opciones) is distinct from 'array' or jsonb_array_length(p_opciones) = 0 then null
              when not z.l0 then 'motivo'
              when z.k = 1 then 'unica'
              else 'varias' end
    from (select coalesce(bool_or(t.n = 1 and x.libre), false) as l0,
                 count(*) filter (where x.libre and t.o->>'llamar' is not distinct from p_opciones->0->>'llamar') as k
            from jsonb_array_elements(case when jsonb_typeof(p_opciones) = 'array' then p_opciones else '[]'::jsonb end) with ordinality as t(o, n)
            cross join lateral (select not coalesce(t.o->>'pide_motivo' = 'true', false)
                                       and not (fn_bandeja_opcion_pide(t.o) && array['p_motivo', 'p_notas', 'p_partidas.motivo']) as libre) x) z
$$;
revoke execute on function public.fn_bandeja_opcion_cero(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_opcion_cero(jsonb) to authenticated;
comment on function public.fn_bandeja_opcion_cero(jsonb) is 'c17: si la primera opción que c6 propone para un movimiento se puede dar por buena: «unica» (la única de su puerta que no pide un porqué), «varias» (dos o más igual de válidas: se pregunta cuál), «motivo» (pide su porqué: no se recomienda) o nulo (sin opciones).';

-- LAS OPCIONES ENTRE LAS QUE HAY QUE ELEGIR (las de la puerta de la opción 0
-- que no piden un porqué), con la pregunta en llano: {aviso, elige: [{opcion,
-- huella, texto, boton}], pill}. Cada una se registra por la acción «banco»
-- con su huella, como cualquier otra opción de c6.
create or replace function public.fn_bandeja_elige(p_movimiento uuid) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  ops    jsonb;
  v_ll   text;
  v_el   jsonb;
  v_tj   boolean;
  v_suya boolean;
  v_usd  text;
  v_uno  text;
  v_pn   text;
  v_pc   numeric;
  v_ex   numeric;
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  ops := case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones' else '[]'::jsonb end;
  if fn_bandeja_opcion_cero(ops) is distinct from 'varias' then
    return null;
  end if;
  v_ll := ops->0->>'llamar';
  v_usd := fn_bandeja_usd(abs(m.monto));
  -- (sexta vuelta) TODAS LAS OPCIONES SON DEL MISMO PRÉSTAMO (un pago que no es su cuota de siempre: «la cuota y lo demás a la
  -- deuda» o «con lo que dice su estado de cuenta»). Antes se preguntaba «puede ser de más de uno. ¿De cuál es?» con dos botones
  -- iguales (el nombre del préstamo, dos veces). Ahora se dice cómo registrarlo y cada botón dice lo que lo distingue
  if v_ll = 'fn_prestamo_cuota' then
    select case when count(distinct t.o->'args'->>'p_prestamo') = 1 and count(*) > 1 then min(t.o->'args'->>'p_prestamo') end into v_uno
      from jsonb_array_elements(ops) as t(o)
     where t.o->>'llamar' is not distinct from v_ll and not coalesce(t.o->>'pide_motivo' = 'true', false)
       and not (fn_bandeja_opcion_pide(t.o) && array['p_motivo', 'p_notas', 'p_partidas.motivo']);
    select p.prestamista, p.cuota into v_pn, v_pc from prestamos p where p.id::text = v_uno;
    v_ex := fn_bandeja_num(m.propuesta->'particion'->>'extra');
  end if;
  select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
           'opcion', (t.n - 1)::int, 'huella', fn_bandeja_opcion_huella(t.o), 'texto', fn_bandeja_opcion_texto(t.o, m.monto, m.id),
           -- (el botón: en dos palabras, lo que distingue a esta opción de las demás)
           'boton', case v_ll
                      when 'fn_banco_transferencia' then (select k.nombre from cuentas k where k.codigo = t.o->'args'->>'p_cuenta')
                      when 'fn_banco_clasificar'
                        then (select fn_bandeja_cuenta_llana(l->>'cuenta') || coalesce(' · ' || (select p.nombre from proyectos p where p.id = l->>'proyecto_id'), '')
                                from jsonb_array_elements(case when jsonb_typeof(t.o->'args'->'p_lineas') = 'array' then t.o->'args'->'p_lineas'
                                                               else '[]'::jsonb end) l limit 1)
                      when 'fn_prestamo_cuota'
                        then case when v_uno is null then (select p.prestamista from prestamos p where p.id::text = t.o->'args'->>'p_prestamo')
                                  when t.o->'pide' ?| array['p_capital', 'p_interes'] then 'Con lo que dice su estado de cuenta'
                                  when fn_bandeja_num(t.o->'args'->>'p_interes') = 0 then 'Todo baja la deuda (sin intereses)'
                                  when t.o->'args' ? 'p_capital'
                                    then format('%s a la deuda y %s de intereses', fn_bandeja_usd(fn_bandeja_num(t.o->'args'->>'p_capital')),
                                                fn_bandeja_usd(fn_bandeja_num(t.o->'args'->>'p_interes')))
                                  when v_ex > 0 then format('La cuota y %s más a la deuda', fn_bandeja_usd(v_ex))
                                  else 'La cuota, como la reparte la app' end end)) order by t.n),
         bool_and(v_ll = 'fn_banco_transferencia' and exists (select 1 from tarjetas tj where tj.cuenta = t.o->'args'->>'p_cuenta'))
    into v_el, v_tj
    from jsonb_array_elements(ops) with ordinality as t(o, n)
   where t.o->>'llamar' is not distinct from v_ll and not coalesce(t.o->>'pide_motivo' = 'true', false)
     and not (fn_bandeja_opcion_pide(t.o) && array['p_motivo', 'p_notas', 'p_partidas.motivo']);
  if v_el is null or not (v_ll = any (fn_bandeja_puertas())) then
    return null;
  end if;
  v_suya := exists (select 1 from tarjetas tj where tj.cuenta = m.cuenta);
  return jsonb_build_object(
    'fuente', 'banco', 'elige', v_el,
    'pill', case when v_ll = 'fn_banco_transferencia' and (coalesce(v_tj, false) or v_suya) then 'Pago de la tarjeta'
                 when v_ll = 'fn_banco_transferencia' then 'Entre tus cuentas'
                 when v_ll = 'fn_banco_clasificar' and m.monto > 0 then 'Devolución de una compra'
                 when v_ll = 'fn_banco_casar_con' then 'Ya está en el libro'
                 when v_ll = 'fn_prestamo_cuota' then 'Cuota de un préstamo'
                 else '¿Cuál es?' end,
    'aviso', case
      when v_ll = 'fn_banco_transferencia' and m.monto < 0 and coalesce(v_tj, false)
        then format('Es el pago de una de tus tarjetas (%s), pero el banco no dice de cuál. ¿De cuál es?', v_usd)
      when v_ll = 'fn_banco_transferencia' and m.monto < 0
        then format('Es dinero que pasaste a otra de tus cuentas (%s): un traspaso, no un gasto. ¿A cuál fue?', v_usd)
      when v_ll = 'fn_banco_transferencia' and v_suya
        then format('Es el pago de esta tarjeta (%s). ¿Desde cuál de tus cuentas lo hiciste?', v_usd)
      when v_ll = 'fn_banco_transferencia'
        then format('Es dinero que llegó de otra de tus cuentas (%s): un traspaso, no un ingreso. ¿De cuál vino?', v_usd)
      when v_ll = 'fn_banco_clasificar' and m.monto > 0
        then format('Parece la devolución de una compra (%s). ¿De cuál?', v_usd)
      when v_ll = 'fn_banco_casar_con'
        then format('Esto (%s) coincide con varias cosas que ya están en el libro. ¿Con cuál va?', v_usd)
      when v_ll = 'fn_prestamo_cuota' and v_uno is not null and v_ex > 0
        then format('Es un pago a %s (%s): su cuota de %s y %s más. Lo de más puede ser un abono que baja la deuda; si tienes su '
                    'estado de cuenta, él dice cuánto fue a la deuda y cuánto a intereses. ¿Cómo lo registro?', coalesce(v_pn, 'un préstamo'),
                    v_usd, fn_bandeja_usd(v_pc), fn_bandeja_usd(v_ex))
      when v_ll = 'fn_prestamo_cuota' and v_uno is not null
        then format('Es un pago a %s (%s) que no es su cuota de siempre. ¿Cómo lo registro?', coalesce(v_pn, 'un préstamo'), v_usd)
      when v_ll = 'fn_prestamo_cuota'
        then format('Es la cuota de un préstamo (%s), pero puede ser de más de uno. ¿De cuál es?', v_usd)
      else format('El banco reconoce este movimiento (%s) de varias formas. ¿Cuál es?', v_usd) end);
end $$;
revoke execute on function public.fn_bandeja_elige(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_elige(uuid) to authenticated;
comment on function public.fn_bandeja_elige(uuid) is 'c17: cuando c6 ofrece para un movimiento dos o más opciones igual de válidas (el pago de la tarjeta, con varias tarjetas; un pago a un préstamo que no es su cuota de siempre), la pregunta en llano y las opciones entre las que elegir: {aviso, elige: [{opcion, huella, texto, boton}], pill}; nulo si no es el caso. Solo lee.';

create or replace function public.fn_bandeja_recomendar(p_movimiento uuid, p_ctx jsonb default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  mem     bandeja_memoria;
  q       record;
  h       record;
  c       jsonb;
  ops     jsonb;
  v_fact  jsonb;
  v_suyas jsonb;
  cb      jsonb;
  pr      jsonb;
  ob      jsonb;
  sg      jsonb;
  v       jsonb;
  v_mot   text;
  v_acc   text;
  v_dat   jsonb := '{}'::jsonb;
  v_por   text;
  v_fte   text;
  v_dia   date;
  v_proc  text;
  v_cli   text;
  v_n     int;
  v_k     int;
  v_cta   text;
  v_tope  numeric;
  v_ia    uuid;
  v_oia   text;
  v_firme boolean := false;
  v_cero  text;
  v_unica boolean;
  v_varias boolean;
  v_otra  text;
  v_of    date;
  v_neto  boolean := false;
  v_netok boolean := false;
  v_cf    date;
  v_cm    numeric;
  v_obno  text;
  v_cabe  text;
  v_cabia boolean := false;
  v_caia  text;
  v_gran  jsonb;
  v_gtxt  text;
  v_pnom  text;
  v_pdebe numeric;
  v_qb    jsonb;
  v_qbi   int;
  v_pagi  int;
  v_pagk  int := 0;
  v_suyo  boolean := false;
  v_emi   text;
  v_sf    jsonb;
  v_exa   text;
  c_tr    constant text[] := array['transferencia_otro_lado', 'cobro_que_lo_nombra', 'otro_lado_clasificado'];
  -- (14-dic, integración) los motivos de c6 de un depósito que puede ser el cobro de un cliente
  c_dep   constant text[] := array['deposito_sin_cobro', 'deposito_parcial', 'deposito_sin_factura', 'deposito_cobro', 'deposito_cobros',
                                   'deposito_otro_cobro', 'varios_candidatos'];
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' then
    return null;
  end if;
  -- (fn_bandeja_leer ya calculó la contraparte de cada movimiento y qué pendientes pueden ser de un prestamista: no se repite)
  c := coalesce(p_ctx->'c', fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque));
  v_mot := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  ops := case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones' else '[]'::jsonb end;
  v_n := jsonb_array_length(ops);
  v_dia := coalesce(m.fecha_transaccion, m.fecha);
  v_proc := case when c->>'clase' = 'procesador' then c->>'proc' end;
  -- (14-dic, integración, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS (lo dice c6: propuesta.pago_qb, clase «pago»). QuickBooks Payments
  -- manda el pago ENTERO de una factura (o de dos o tres juntas) y su comisión llega aparte, en otro cargo: no es el depósito de un
  -- procesador que junta cobros con tarjeta ya descontada su comisión. Ni sus tarifas (fn_bandeja_tarifa), ni su aviso
  v_qb := case when m.monto > 0 and m.propuesta->'pago_qb'->>'clase' = 'pago' then m.propuesta->'pago_qb' end;
  if v_qb is not null then
    v_proc := null;
  end if;
  -- (14-dic, integración, C-F33) QUIÉN PAGA POR UN CLIENTE: c6 puso primero lo del cliente de un pagador que Edgar ya dijo, por el
  -- monto EXACTO, y lo marcó «pagador». Cuántas opciones así hay, y la primera
  if m.monto > 0 and coalesce(m.propuesta->'pagador'->>'exacta', '') = 'true' then
    select min(t.n)::int - 1, count(*) into v_pagi, v_pagk
      from jsonb_array_elements(ops) with ordinality as t(o, n)
     where coalesce(t.o->>'pagador', '') = 'true';
  end if;
  -- (cuarta vuelta) la opción 0 de c6: ¿la única de su puerta sin porqué, una de varias, o «con su motivo»?
  v_cero := case when v_n > 0 then fn_bandeja_opcion_cero(ops) end;
  v_unica := coalesce(v_cero = 'unica', false);
  v_varias := coalesce(v_cero = 'varias', false);
  -- (quinta vuelta) EL COBRO ANOTADO «DEPOSITADO NETO DE SU COMISIÓN» ES UNA SUPOSICIÓN DE c6, NO UNA CERTEZA. Para c6 vale con que
  -- al depósito le falte hasta un 3.5 % más 0.30 respecto de un cobro anotado sin depositar de los últimos 30 días: no mira quién
  -- deposita ni si el cobro fue con tarjeta. La cuarta vuelta lo recomendaba arriba, con su «Así es»: con un cheque anotado a mano y
  -- el Zelle de OTRA persona por un poco menos, un toque casaba ese Zelle con el cobro del cheque y mandaba la diferencia a
  -- comisiones (y el cheque, al llegar, ya no tenía con qué casar). Ahora se recomienda solo si lo deposita un PROCESADOR DE
  -- TARJETAS y lo que falta es lo que ese procesador se queda por un cobro así (una de sus tarifas: fn_bandeja_tarifa); si no, la
  -- tarjeta sigue su orden de siempre (lo recordado, las facturas) y, si nada lo explica, PREGUNTA (el aviso de abajo)
  v_neto := m.monto > 0 and v_mot = 'deposito_otro_cobro' and ops->0->>'llamar' = 'fn_banco_casar_con'
            and coalesce(ops->0->'args'->'p_con' ? 'comision', false);
  if v_neto then
    select k.fecha, k.monto into v_cf, v_cm from cobros k where k.id::text = ops->0->'args'->'p_con'->>'cobro';
    v_netok := v_proc is not null and v_cm is not null and fn_bandeja_tarifa(v_proc, array[v_cm], v_cm - m.monto) is not null;
  end if;
  -- Lo que se contesta en otra parte, o en «Más opciones»: se dice en llano.
  if m.posible_duplicado_de is not null and m.duplicado is null then
    return jsonb_build_object('fuente', 'banco',
      'aviso', 'Se parece a otro movimiento que ya está. Dime primero si es el mismo o es otro: está en «Más opciones».');
  end if;
  -- (20-dic, C-F43) EL GASTO DE OPERACIONES SIN FOTO que cuadra con este cargo (o casi): su tarjeta la arma fn_bandeja_sin_foto_rec
  -- (la recomendación con la obra y el CO de ese gasto, la pregunta si cuadran varios, o por qué no se une lo que se le parece).
  -- Antes que «ya subiste el recibo… le falta un dato»: a un gasto sin foto no le falta un dato. Si solo trae una nota (algo que
  -- se le parece y no se une), la tarjeta sigue como siempre y la nota se añade a su porqué
  if m.monto < 0 and v_mot in ('ticket_en_bandeja', 'sin_ticket') then
    -- (23-dic, cierre de C-F43: fn_bandeja_leer calcula la regla una vez para toda la Bandeja y trae en p_ctx.sf lo de este cargo;
    -- un nulo dice que ya se miró y no hay nada: ni se pregunta)
    if not coalesce(p_ctx ? 'sf', false) then
      v_sf := fn_bandeja_sin_foto_rec(m.id);
    elsif jsonb_typeof(p_ctx->'sf') = 'object' then
      v_sf := fn_bandeja_sin_foto_rec(m.id, p_ctx->'sf');
    end if;
    if v_sf is not null and not (v_sf ? 'nota') then
      return v_sf;
    end if;
  end if;
  -- (14-dic, integración, C-F33: varias cosas del libro por este monto, pero una sola es del cliente del pagador que Edgar dijo: esa
  -- se recomienda, abajo)
  -- (23-dic, C-F44) si lo único que espera en la lista de c3 son gastos anotados sin foto de los que Edgar YA DIJO que no son
  -- la compra de este cargo («Son dos compras»), no hay nada que avisar: la tarjeta sigue como la de un cargo sin recibo
  if v_mot = 'ticket_en_bandeja' and jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array'
     and exists (select 1 from jsonb_array_elements(m.propuesta->'tickets_bandeja') t(e)
                  where (t.e->>'monto')::numeric is not distinct from m.monto)
     and not exists (select 1 from jsonb_array_elements(m.propuesta->'tickets_bandeja') t(e)
                      where (t.e->>'monto')::numeric is not distinct from m.monto
                        and not (t.e->>'codigo' is not distinct from 'sin_foto'
                                 and exists (select 1 from puente_en_banco u
                                              where u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                                                and u.recibo_id::text = t.e->>'recibo'))) then
    v_mot := 'sin_ticket';
  end if;
  if v_mot in ('nomina', 'ticket_en_bandeja', 'otro_total', 'quitada', 'devolucion', 'partida_apertura', 'partidas')
     or (v_mot = 'varios_candidatos' and v_n <> 1 and not (v_pagk = 1 and ops->v_pagi->>'llamar' = 'fn_banco_casar_con')) then
    return jsonb_build_object('fuente', 'banco', 'aviso', case v_mot
      when 'nomina' then 'Es de la nómina (Gusto): se casa desde Contabilidad → Nómina, no aquí.'
      -- (23-dic, C-F44, C1) qué le falta y dónde se arregla, con lo que c6 guardó de ese recibo (su código y su motivo de c3): el
      -- primero al que le falta algo; si todos son gastos anotados sin foto, su frase propia (ni «ya subiste el recibo» ni «le
      -- falta un dato»: no es verdad de un gasto sin foto)
      when 'ticket_en_bandeja' then coalesce(
        (select fn_bandeja_espera_llano(t.e->>'codigo', t.e->>'motivo', (t.e->>'fecha')::date, abs((t.e->>'monto')::numeric), false)
           from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array' then m.propuesta->'tickets_bandeja'
                                          else '[]'::jsonb end) with ordinality as t(e, n)
          -- (los de ESTE monto: la lista de c6 trae también los del mismo comercio con otro total; y no el gasto sin foto del
          -- que Edgar ya dijo que no es la compra de este cargo)
          where (t.e->>'monto')::numeric is not distinct from m.monto
            and not (t.e->>'codigo' is not distinct from 'sin_foto'
                     and exists (select 1 from puente_en_banco u
                                  where u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                                    and u.recibo_id::text = t.e->>'recibo'))
          order by (t.e->>'codigo' is not distinct from 'sin_foto'), t.n
          limit 1),
        fn_bandeja_espera_llano(null, null, null, null, false))
        -- (y, si lo que espera son solo gastos sin foto y la regla dejó una nota de por qué no lo une —su forma de pago—, la nota)
        || case when v_sf ? 'nota'
                     and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array'
                                                                             then m.propuesta->'tickets_bandeja' else '[]'::jsonb end) t(e)
                                      where (t.e->>'monto')::numeric is not distinct from m.monto
                                        and t.e->>'codigo' is distinct from 'sin_foto')
                then ' ' || (v_sf->>'nota') else '' end
      when 'otro_total' then 'Hay un recibo que se le parece, pero con otro total. Corrige el total del recibo en la app y este cargo se casa solo con él.'
      when 'quitada' then 'El banco quitó este movimiento. Mira qué hacer con él en «Más opciones».'
      when 'devolucion' then 'Parece un cheque o un depósito que el banco devolvió. Dime de cuál es en «Más opciones».'
      when 'varios_candidatos' then 'Coincide con varias cosas que ya están en el libro. Elige cuál en «Más opciones».'
      else 'Puede ser algo que venía de QuickBooks, de antes del 1 de octubre. Míralo en «Más opciones».' end);
  end if;
  select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa;
  pr := case when p_ctx ? 'prest' and not (p_ctx->'prest' ? m.id::text) then null else fn_bandeja_prestamista(m.desc_norm) end;
  if m.monto > 0 then
    if v_mot = any (c_tr) and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot = any (c_tr) and v_varias then
      return fn_bandeja_elige(m.id);
    elsif coalesce((pr->>'otra_forma')::boolean, false) then
      -- (6b) LO QUE EL BANCO ESCRIBE DE UNA TERCERA FORMA de un prestamista que ya tiene algo dado de alta: tampoco el depósito
      -- se recomienda (antes salía «Es dinero de un préstamo de …» con su «Así es», e iba a la cuenta de un préstamo): se avisa
      return jsonb_build_object('fuente', 'app', 'pill', 'No lo contestes',
        'aviso', format('%s tiene %s y el banco escribe este depósito de otra forma: no lo contestes y avisa a quien te lleva la app. '
                        'No es el pago de un cliente.', pr->>'prestamista', pr->>'tiene'));
    elsif pr is not null then
      -- UN PRÉSTAMO NO ES UN COBRO: antes que cualquier factura (si c6 lo tomaba por el pago de una, lo dirá al tocar «Así es»)
      v_acc := 'prestamo'; v_dat := pr - 'conocido' - 'por'; v_fte := 'app';
      v_por := case when pr->>'por' = 'linea'
                    then format('El banco lo escribe como lo de tu línea de crédito de %s, que ya está dada de alta.', pr->>'prestamista')
                    else format('El banco dice que lo deposita %s, un prestamista%s.', pr->>'prestamista',
                                case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) end;
    elsif v_qb is not null and v_mot = any (c_dep) then
      -- (14-dic, integración, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS, con lo que c6 encontró entre las facturas que QuickBooks marcó
      -- pagadas esos días (sus opciones van marcadas «pago_qb»): UNA factura (o UNA suma de dos o tres) por este monto, esa; VARIAS,
      -- se pregunta cuál, con el número de cada factura y el día en que QuickBooks la marcó pagada; NINGUNA, lo que dice c6 (mirarlo
      -- en QuickBooks), sin proponer un anticipo ni hablar de comisiones; un cobro YA ANOTADO por este monto, ese (casarlo: otro
      -- cobro metería el mismo dinero dos veces). Si un cobro anotado de OTRO monto sigue libre, la opción de QuickBooks pide su nota
      -- (la puerta del banco la exige): la recomendación la pide también (pide_motivo)
      select min(t.n)::int - 1 into v_qbi
        from jsonb_array_elements(ops) with ordinality as t(o, n)
       where coalesce(t.o->>'pago_qb', '') = 'true';
      if v_qb->>'resultado' in ('unica', 'suma') and v_qbi is not null then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', v_qbi); v_fte := 'banco'; v_suyo := true;
        select case when count(*) = 0 then null
                    when count(*) = 1
                    then format('QuickBooks marcó pagada la factura %s el %s, justo por este monto: este depósito es ese pago (QuickBooks '
                                'Payments lo manda entero; su comisión llega aparte, en otro cargo).', min(x.f), min(x.d))
                    else format('QuickBooks marcó pagadas las facturas %s (%s), y juntas suman justo este depósito: QuickBooks a veces junta '
                                'varios pagos en uno.', string_agg(x.f, ' y ' order by x.k), string_agg('el ' || x.d, ', ' order by x.k)) end
          into v_por
          from (select '#' || (f->>'num') as f, fn_bandeja_dia((f->>'pagada_el')::date) as d, k
                  from jsonb_array_elements(coalesce(v_qb->'facturas', '[]'::jsonb)) with ordinality as t(f, k)
                 where (f->>'id') in (select e->>'factura_id'
                                        from jsonb_array_elements(coalesce(ops->v_qbi->'args'->'p_aplicaciones', '[]'::jsonb)) e)) x;
        if v_por is not null and fn_bandeja_opcion_pide(ops->v_qbi) && array['p_motivo', 'p_notas'] then
          v_por := v_por || ' Hay además un cobro anotado de otro monto que sigue sin su depósito: por eso te pido una nota que diga por '
                            'qué este dinero no es ese cobro.';
        end if;
      elsif v_qb->>'resultado' in ('varias', 'sumas') and v_qbi is not null then
        return jsonb_build_object(
          'fuente', 'banco', 'pill', 'Pago de QuickBooks',
          'aviso', case when v_qb->>'resultado' = 'varias'
                        then format('Es un pago en línea de QuickBooks (%s), y QuickBooks marcó pagadas varias facturas por este mismo monto '
                                    'esos días. ¿Cuál cobró? En QuickBooks, ese pago dice qué factura es.', fn_bandeja_usd(m.monto))
                        else format('Es un pago en línea de QuickBooks (%s). Ninguna factura sola es de este monto, pero hay varias '
                                    'combinaciones de facturas que QuickBooks marcó pagadas esos días y que juntas lo suman. ¿Cuál es? En '
                                    'QuickBooks, ese pago dice qué facturas cobró.', fn_bandeja_usd(m.monto)) end,
          'elige', (select jsonb_agg(jsonb_build_object(
                             'opcion', (t.n - 1)::int, 'huella', fn_bandeja_opcion_huella(t.o), 'texto', fn_bandeja_opcion_texto(t.o, m.monto, m.id),
                             -- (el botón: el número de cada factura y el día en que QuickBooks la marcó pagada)
                             'boton', coalesce((select string_agg(format('#%s (pagada el %s)', f->>'num', fn_bandeja_dia((f->>'pagada_el')::date)),
                                                                  ' + ' order by k)
                                                  from jsonb_array_elements(coalesce(v_qb->'facturas', '[]'::jsonb)) with ordinality as w(f, k)
                                                 where (f->>'id') in (select e->>'factura_id'
                                                                        from jsonb_array_elements(coalesce(t.o->'args'->'p_aplicaciones', '[]'::jsonb)) e)
                                                   -- (en una suma, cada factura una vez)
                                                   and k = (select min(k2) from jsonb_array_elements(v_qb->'facturas') with ordinality as w2(f2, k2)
                                                             where f2->>'id' = f->>'id')),
                                               t.o->>'texto'))
                           order by t.n)
                      from jsonb_array_elements(ops) with ordinality as t(o, n)
                     where coalesce(t.o->>'pago_qb', '') = 'true'));
      elsif v_qb->>'resultado' = 'cobro' and ops->0->>'llamar' = 'fn_banco_casar_con' and v_varias then
        return fn_bandeja_elige(m.id);
      elsif v_qb->>'resultado' = 'cobro' and ops->0->>'llamar' = 'fn_banco_casar_con' and v_unica then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco'; v_suyo := true;
        v_por := 'Es un pago en línea de QuickBooks, y ya hay un cobro anotado por este mismo monto (o algo en el libro) que lo explica: es '
                 'este dinero. Registrar otro cobro lo metería dos veces.';
      else
        return jsonb_build_object('fuente', 'banco', 'pill', 'Pago de QuickBooks',
          'aviso', coalesce(nullif(m.propuesta->>'texto', ''),
                            'Es un pago en línea de QuickBooks: mira en QuickBooks qué factura cobró y elígela en «Más opciones».'));
      end if;
    elsif v_pagk = 1 and v_mot = any (c_dep || array['otro_lado_nombrado'])
          -- (si lo suyo es una factura y además hay un cobro ya anotado por este mismo monto —de otro—, hay dos lecturas: se pregunta,
          -- como siempre, abajo)
          and not (ops->v_pagi->>'llamar' = 'fn_banco_cobrar'
                   and exists (select 1 from jsonb_array_elements(ops) with ordinality as t(o, n)
                                where t.n - 1 <> v_pagi and t.o->>'llamar' = 'fn_banco_casar_con'
                                  and not coalesce(t.o->'args'->'p_con' ? 'corrige', false)
                                  and not coalesce(t.o->'args'->'p_con' ? 'comision', false))) then
      -- (14-dic, integración, C-F33) LO DEL CLIENTE DE UN PAGADOR QUE EDGAR YA DIJO, POR EL MONTO EXACTO (c6 lo puso primero en su
      -- bloque y lo marcó «pagador»): se recomienda, aunque otra factura abierta tenga el mismo monto (antes, «varias»: nada). Sigue
      -- siendo una recomendación con su «Así es»: nada se registra solo. Con dos opciones suyas, no (se pregunta, como antes)
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', v_pagi); v_fte := 'banco'; v_suyo := true;
      select format('Me dijiste que %s paga por %s: es lo suyo por este monto exacto.',
                    string_agg(distinct '«' || (x->>'pagador') || '»', ' / '), string_agg(distinct x->>'cliente', ' o '))
        into v_por
        from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'pagador'->'alias') = 'array' then m.propuesta->'pagador'->'alias'
                                       else '[]'::jsonb end) x;
    elsif v_mot in ('transferencia_un_lado', 'interes') and (v_unica or v_varias) then
      -- (cuarta vuelta) EL PAGO QUE LLEGA A UNA TARJETA: si hace poco se registró un pago por ese mismo monto como el de OTRA
      -- tarjeta y sigue sin llegar a ella, puede ser este mismo dinero (Edgar se equivocó de tarjeta): otra transferencia sacaría
      -- el dinero del banco dos veces. No se recomienda: se avisa
      if v_mot = 'transferencia_un_lado' and exists (select 1 from tarjetas t where t.cuenta = m.cuenta) then
        select k.nombre, x.fecha into v_otra, v_of
          from movimientos_banco x
          join asiento_lineas l on l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta and l.cuenta <> m.cuenta
          join tarjetas t on t.cuenta = l.cuenta
          join cuentas k on k.codigo = l.cuenta
         where x.estado = 'en_transito' and x.monto = -m.monto and x.cuenta <> m.cuenta
           and x.fecha between m.fecha - 10 and m.fecha + 3
         order by x.fecha desc limit 1;
        if found then
          return jsonb_build_object('fuente', 'banco', 'pill', 'Pago de la tarjeta',
            'aviso', format('Es un pago a esta tarjeta por %s. Ojo: el %s registraste un pago por ese mismo monto como el de tu tarjeta %s, y '
                            'sigue sin llegar a esa tarjeta: puede ser este mismo dinero. Si te equivocaste de tarjeta, deshaz aquel en «Lo '
                            'que contestaste estos días» y este se casa solo. Si de verdad son dos pagos, elígelo en «Más opciones».',
                            fn_bandeja_usd(m.monto), fn_bandeja_dia(v_of), v_otra));
        end if;
      end if;
      if v_varias then
        return fn_bandeja_elige(m.id);
      end if;
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot = 'abono_tarjeta' then
      -- (cuarta vuelta) UN ABONO EN LA TARJETA QUE NO DICE QUE ES UN PAGO: la devolución de una compra. Si c6 encontró su recibo
      -- (una opción que la clasifica contra la cuenta y la obra de aquel gasto), esa; si encontró varias, se pregunta cuál. Si no
      -- (solo ofrece «fue un pago a la tarjeta», CON SU MOTIVO: nunca se recomienda), se propone la devolución por el nombre del
      -- comercio, pidiendo la obra, o se pregunta. Antes se afirmaba «Es el pago de esta tarjeta», y con un porqué cualquiera
      -- el dinero salía del banco del libro sin haber salido
      if v_unica and ops->0->>'llamar' = 'fn_banco_clasificar' then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
      elsif v_varias and ops->0->>'llamar' = 'fn_banco_clasificar' then
        return fn_bandeja_elige(m.id);
      else
        sg := fn_bandeja_sugerida(m.desc_norm);
        if sg->>'accion' = 'gasto' then
          v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', sg->>'cuenta'); v_fte := 'nombre';
          v_por := format('Un abono en la tarjeta que no dice que es un pago suele ser la devolución de una compra; por el nombre del '
                          'comercio (%s), de «%s».', c->>'nombre', fn_bandeja_cuenta_llana(sg->>'cuenta'));
        elsif sg->>'accion' = 'personal' then
          v_acc := 'personal'; v_dat := '{}'::jsonb; v_fte := 'nombre';
          v_por := format('Un abono en la tarjeta que no dice que es un pago suele ser una devolución; por el nombre del comercio (%s), de '
                          'algo tuyo.', c->>'nombre');
        else
          return jsonb_build_object('fuente', 'banco', 'pill', 'Devolución de una compra',
            'aviso', 'Es un abono en la tarjeta que no dice que es un pago: suele ser la devolución de una compra. Dime abajo de qué era '
                     '(y de qué obra), o elígelo en «Más opciones» («La devolución de una compra»). Si de verdad fue un pago a la '
                     'tarjeta, también está ahí.');
        end if;
      end if;
    elsif v_mot = 'aporte_edgar' then
      -- DINERO DEL PROPIO EDGAR: nunca el cobro de un cliente, aunque una factura tenga ese mismo monto
      v_acc := 'aporte'; v_dat := jsonb_build_object('tipo', 'prestamo_accionista'); v_fte := 'banco';
      v_por := 'El banco dice que este dinero lo mandaste tú: es dinero tuyo a la empresa, no el pago de un cliente.';
    elsif v_mot in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro') and (v_unica or v_varias) and ops->0->>'llamar' = 'fn_banco_casar_con'
          and (not v_neto or v_netok) then
      -- UN COBRO QUE YA ESTABA ANOTADO y espera su depósito (por ese monto, o neto de la comisión del procesador: c6 ya lo
      -- calculó): es lo que ya está en el libro. Pero si además una factura por cobrar tiene ese mismo monto, hay dos lecturas
      -- (casarlo con el cobro, o cobrar esa otra factura: el dinero quedaría dos veces): no se recomienda ninguna
      v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
      cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
      if cb is not null then
        return jsonb_build_object('fuente', 'banco',
          'aviso', 'Este depósito puede ser el de un cobro que ya estaba anotado por ese monto, o el pago de otra factura por cobrar '
                   'con ese mismo monto. Elige cuál en «Más opciones», o dímelo abajo: si se registran los dos, el dinero queda dos veces.');
      end if;
      if v_varias then
        return fn_bandeja_elige(m.id);
      end if;
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif mem.clave is not null then
      v_fte := 'memoria'; v_por := 'Ya me lo dijiste antes: ' || mem.texto || '.';
      if mem.accion = 'cobro' then
        v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
        -- SUS facturas: las de la obra recordada y las de las demás obras de ese mismo cliente
        v_cli := (select nullif(lower(btrim(p.cliente)), '') from proyectos p where p.id = mem.datos->>'proyecto_id');
        select coalesce(jsonb_agg(x), '[]'::jsonb) into v_suyas
          from jsonb_array_elements(v_fact) x
         where x->>'proyecto_id' = mem.datos->>'proyecto_id' or (v_cli is not null and lower(btrim(x->>'cliente')) = v_cli);
        cb := fn_bandeja_cobro_de(v_suyas, m.monto, m.fecha, v_proc);
        if coalesce(cb, '{}'::jsonb) ? 'facturas' then
          v_acc := 'cobro'; v_dat := jsonb_strip_nulls(jsonb_build_object('facturas', cb->'facturas', 'comision', cb->'comision'));
        else
          -- UN PAGO A CUENTA: no cuadra con una factura entera. Si de las suyas hay UNA sola por cobrar, y por más que el
          -- depósito, es una parte de ella
          select count(*), min(x->>'id') filter (where (x->>'saldo')::numeric > m.monto) into v_k, v_cta
            from jsonb_array_elements(v_suyas) x where (x->>'saldo')::numeric > 0 and (x->>'fecha')::date <= m.fecha;
          if v_k = 1 and v_cta is not null then
            v_acc := 'cobro'; v_dat := jsonb_build_object('facturas', jsonb_build_array(jsonb_build_object('id', v_cta::bigint, 'monto', m.monto)));
            v_por := v_por || ' No cuadra con una factura entera: va como una parte de la única que tiene por cobrar.';
          else
            -- ni entera ni a cuenta de las SUYAS. Si cuadra justo con la factura de OTRO cliente se propone esa, diciéndolo (no con
            -- la razón de lo recordado: antes salía «Ya me lo dijiste: paga la obra X» delante de la factura de otra obra); si
            -- no, se pregunta: un «anticipo» supuesto dejaría la factura entera por cobrar
            cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
            if coalesce(cb, '{}'::jsonb) ? 'facturas' and not (cb ? 'comision') then
              v_acc := 'cobro'; v_fte := 'app';
              v_dat := jsonb_build_object('facturas', cb->'facturas');
              v_por := format('Me dijiste que %s, pero este depósito no cuadra con ninguna factura suya: cuadra justo con %s, que es de '
                              'otra obra. Míralo bien antes de tocar.', mem.texto,
                              case when jsonb_array_length(cb->'facturas') = 1 then 'esta factura' else 'estas facturas' end);
            else
              return jsonb_build_object('fuente', 'memoria',
                'aviso', format('Ya me dijiste esto: %s. Pero este depósito no cuadra con ninguna factura suya por cobrar. Dime abajo qué es: '
                                'el pago de una factura, una parte de ella o un anticipo.', mem.texto));
            end if;
          end if;
        end if;
      elsif mem.accion = 'personal' then
        -- (23-dic, C-F45) LO DE ESE REMITENTE ES DE EDGAR («mío») o la devolución de algo suyo. Si hay algo por cobrar que casa
        -- JUSTO con este depósito, no se propone: se avisa (no se adivina con un toque). Una memoria de antes, sin `tipo`, es
        -- «mío» si es de una persona por Zelle y la devolución si no. «Mío» de memoria entra con un toque (la línea del libro
        -- la pone su regla) y la suposición del banco, si la hay, sigue a la vista en «Más opciones»
        v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
        v_exa := fn_bandeja_deposito_exacto(m.id, v_fact);
        if v_exa is not null then
          return jsonb_build_object('fuente', 'memoria',
            -- (23-dic, revisión) si lo que casa justo es una factura que NO está en el libro, «El pago de una factura» no la deja
            -- cobrar: el aviso no manda allí
            'aviso', case when v_exa ~ 'no está en el libro$'
                          then format('Lo de %s me dijiste que es tuyo, pero esta vez %s. No adivino: si es el pago de esa factura, déjalo '
                                      'esperando y avisa a quien te lleva la app (aquí no se puede registrar como su cobro mientras la factura '
                                      'no esté en el libro); si es tuyo, elige «Es mío, no de la empresa» en «Más opciones» y escribe por qué.',
                                      mem.nombre, v_exa)
                          else format(case when v_exa ~ '^quien lo deposita es' then 'Lo de %s me dijiste que es tuyo, pero %s. No adivino:' else 'Lo de %s me dijiste que es tuyo, pero esta vez %s. No adivino:' end || ' si es el pago de un cliente, elige «El pago de una factura»; '
                                      'si es tuyo, elige «Es mío, no de la empresa» y escribe por qué. Las dos están en «Más opciones».', mem.nombre, v_exa) end);
        end if;
        v_acc := 'personal';
        v_dat := jsonb_build_object('tipo', coalesce(mem.datos->>'tipo', case when mem.clase = 'zelle_de' then 'mio' else 'devolucion' end));
        if v_dat->>'tipo' = 'mio' then
          v_por := v_por || ' En el libro queda escrito que es una regla tuya.'
                   || case when v_mot = 'deposito_parcial' then ' Si esta vez fuera el pago de un cliente, está en «Más opciones».' else '' end;
        end if;
      else
        v_acc := mem.accion; v_dat := mem.datos;
      end if;
    elsif c->>'clase' <> 'cajero' then
      v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
      cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
      if coalesce(cb, '{}'::jsonb) ? 'facturas' then
        v_acc := 'cobro'; v_fte := 'app';
        v_dat := jsonb_strip_nulls(jsonb_build_object('facturas', cb->'facturas', 'comision', cb->'comision'));
        v_por := case when (cb->>'marcadas')::int = jsonb_array_length(cb->'facturas')
                      then case when jsonb_array_length(cb->'facturas') = 1 then 'La marcaste cobrada en Proyectos y su saldo es justo este depósito'
                                else 'Las marcaste cobradas en Proyectos y juntas suman este depósito' end
                      else case when jsonb_array_length(cb->'facturas') = 1 then 'Es la única factura por cobrar con ese monto'
                                else 'Son las únicas facturas por cobrar que juntas suman este depósito' end end
                 || case when cb ? 'comision'
                           then format(', menos la comisión de la tarjeta (el %s %%%s de cada factura).', cb->'tarifa'->>'pct',
                                       case when coalesce((cb->'tarifa'->>'fijo')::numeric, 0) > 0
                                            then ' más ' || fn_bandeja_usd((cb->'tarifa'->>'fijo')::numeric) else '' end)
                         else '.' end;
      elsif v_n = 1 and v_unica and not v_neto
            and v_mot in ('deposito_cobro', 'deposito_otro_cobro', 'deposito_sin_cobro', 'reembolso_proveedor', 'varios_candidatos') then
        -- (la única opción de c6, si no pide un porqué: el cobro que ya estaba anotado, la retención de una factura, el reembolso de
        -- un proveedor)
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
      elsif c->>'clase' = 'procesador' and not v_neto and v_qb is null then
        -- (cuarta vuelta) EL DEPÓSITO DE UN PROCESADOR DE TARJETAS sin facturas que cuadren: se dice lo que es y cómo contestarlo
        -- (antes, «Todavía no sé qué es este depósito», sin decir ni de quién era)
        return jsonb_build_object('fuente', 'app', 'pill', 'Cobros con tarjeta',
          'aviso', format('Es un depósito de %s: lo que tus clientes pagaron con tarjeta, junto y con la comisión ya descontada. %s '
                          'Márcalas en «Más opciones» («El pago de una factura»), o dímelo abajo.', c->>'nombre',
                          case when cb ? 'varias' then 'Hay varias combinaciones de facturas que podrían ser las que paga, y no adivino.'
                               else 'No encuentro qué facturas paga.' end));
      end if;
    end if;
  else
    if pr->>'por' = 'linea' then
      -- (sexta vuelta) EL PAGO DE UNA LÍNEA DE CRÉDITO dada de alta, antes que nada: lo que el banco escribe como lo de la línea
      -- es de la línea (si c6 lo tomara por la cuota de un préstamo a plazo del mismo prestamista, sus opciones siguen en «Más
      -- opciones»). Pide los intereses de ese pago; lo demás baja la deuda
      v_acc := 'prestamo'; v_dat := pr - 'conocido' - 'por'; v_fte := 'app';
      v_por := format('El banco lo escribe como lo de tu línea de crédito de %s, que ya está dada de alta.', pr->>'prestamista');
    elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado', 'interes_tarjeta', 'cargo_banco', 'cuota_prestamo',
                 'cobro_que_lo_nombra', 'otro_lado_clasificado') and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado', 'interes_tarjeta', 'cargo_banco', 'cuota_prestamo',
                    'cobro_que_lo_nombra', 'otro_lado_clasificado') and v_varias then
      -- (el pago de la tarjeta desde el banco, con dos tarjetas dadas de alta: ¿de cuál?)
      return fn_bandeja_elige(m.id);
    elsif v_mot in ('pago_proveedor', 'deuda_propia', 'varios_candidatos') and v_n = 1 and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif coalesce((c->>'comision')::boolean, false) and abs(m.monto) <= 500 then
      -- LO QUE COBRA EL PROCESADOR por los pagos con tarjeta (antes que lo recordado: no es la suscripción de QuickBooks)
      v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', '6130'); v_fte := 'app';
      v_por := 'Es lo que cobra el procesador de tarjetas por los pagos de tus clientes.';
    elsif coalesce((pr->>'otra_forma')::boolean, false) then
      -- (6b) y el CARGO de esa tercera forma: el mismo aviso (antes, «Parece la cuota de un préstamo de … que todavía no está
      -- dado de alta», de un prestamista que sí tiene lo suyo dado de alta; y el control mandaba a darlo de alta)
      return jsonb_build_object('fuente', 'app', 'pill', 'No lo contestes',
        'aviso', format('%s tiene %s y el banco escribe este cargo de otra forma: no lo contestes y avisa a quien te lleva la app. '
                        'No es un gasto entero.', pr->>'prestamista', pr->>'tiene'));
    elsif pr is not null then
      -- (cuarta vuelta: ANTES que lo recordado) LO QUE SALE HACIA UN PRESTAMISTA es la cuota de un préstamo. Si c6 la reconoce,
      -- salió arriba; si no (el préstamo no está dado de alta, o el banco lo escribe distinto), se avisa: nunca «es un gasto»
      return jsonb_strip_nulls(jsonb_build_object('fuente', 'app', 'pill', 'Cuota de un préstamo',
        'sin_alta', case when not coalesce((pr->>'conocido')::boolean, false) then pr->>'prestamista' end,
        'aviso', case when (pr->>'conocido')::boolean
                      then format('Parece un pago a %s, un préstamo que ya tienes dado de alta, pero el banco lo escribe distinto de como quedó '
                                  'apuntado: por eso no se reparte solo entre lo que baja la deuda y los intereses. Dímelo abajo, o míralo '
                                  'en «Más opciones». No es un gasto entero.', pr->>'prestamista')
                      else format('Parece la cuota de un préstamo de %s que todavía no está dado de alta en Contabilidad. No es un gasto '
                                  'entero: una parte baja la deuda y otra son intereses, y hasta que el préstamo se dé de alta (una vez, '
                                  'con su contrato: pídeselo a quien te lleva la app) no se puede repartir. Mientras tanto, este cargo '
                                  'espera aquí.', pr->>'prestamista') end));
    elsif mem.clave is not null
          -- (lo recordado vale para lo que el banco describe como entonces: el permiso y la luz de una misma ciudad no son lo mismo)
          and fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                      mem.sugerida, m.desc_norm) then
      v_acc := mem.accion; v_dat := mem.datos - 'obra'; v_fte := 'memoria';
      v_por := 'Ya me lo dijiste antes: ' || mem.texto || '.';
      if mem.solo then
        select g.solo_tope into v_tope from bandeja_config g where g.id = 1 and g.solo;
        v_por := v_por || case when v_tope is not null and abs(m.monto) > v_tope
                                 then format(' No entró solo porque pasa de %s.', fn_bandeja_usd(v_tope))
                               when exists (select 1 from bandeja_hechos h2 where h2.movimiento_id = m.id and h2.deshecho_el is not null)
                                    -- (23-dic, revisión) también si se deshizo en Banco: ya no entra solo otra vez
                                    or exists (select 1 from banco_casados bc2 where bc2.movimiento_id = m.id and bc2.deshecho_el is not null)
                                 then case when fn_bandeja_lo_deshizo(m.id) then ' No entró solo porque ya lo deshiciste una vez.'
                                           else ' No entró solo porque este cargo ya estuvo en el libro y volvió a la Bandeja.' end
                               when mem.solo_desde is not null and m.importado_el <= mem.solo_desde
                                 then ' No entró solo porque ya esperaba aquí cuando me dijiste que lo siguiente entrara solo.'
                               else '' end;
      end if;
    elsif c->>'emisor' in ('interes', 'cargo') and c->>'clase' = 'comercio'
          and v_mot in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta') then
      -- (18-dic, C-F32) LO QUE COBRA EL PROPIO EMISOR de la tarjeta (o el banco) y c6 no reconoció por su descriptor (la renovación
      -- de la anualidad, un recargo): no tiene ni tendrá recibo, ni obra. Se propone su gasto, a la cuenta que el banco ya usa para
      -- eso (la de su descriptor: los intereses de la tarjeta, o los cargos del banco y de la tarjeta). Después de lo recordado (lo
      -- que Edgar haya dicho de ellos manda) y antes de la IA de antes. Es una recomendación: con su «Así es»
      v_cta := coalesce((select d.cuenta from banco_descriptores d
                          where d.clave = case c->>'emisor' when 'interes' then 'interes_tarjeta' else 'cargo_banco' end),
                        case c->>'emisor' when 'interes' then '7100' else '6130' end);
      v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', v_cta); v_fte := 'app'; v_emi := c->>'emisor';
      v_por := case v_emi when 'interes' then 'Son intereses que cobra la propia tarjeta: no tienen recibo ni van a una obra.'
                          else 'Lo cobra la propia tarjeta (o el banco): la anualidad, un recargo o una comisión suya. No tiene recibo ni va a '
                               'una obra.' end;
    else
      select p.id, p.propuesta, p.fuente into q
        from contador_propuestas p
       where p.movimiento_id = m.id and p.estado = 'pendiente'
       order by p.creado_el desc limit 1;
      if found and jsonb_typeof(q.propuesta->'lineas') = 'array' and jsonb_array_length(q.propuesta->'lineas') = 1 then
        -- LA PROPUESTA PENDIENTE DE LA IA DE ANTES (c8), dicha como las demás: «es tuyo» si va a tu retiro, o el gasto de su
        -- categoría (con la obra que traía, si era firme). El porqué es fijo: el motivo libre de c8 trae códigos de cuenta y jerga.
        -- Se aprueba por SU camino (la función de borde: ella la registra, aprende su regla y cuenta el acierto) y la Bandeja
        -- anota el registro (fn_bandeja_anotar): por eso lleva propuesta_ia
        v_cta := q.propuesta->'lineas'->0->>'cuenta';
        v_ia := q.id; v_fte := 'ia';
        if v_cta = '3200' then
          v_acc := 'personal';
        else
          v_acc := 'gasto';
          -- (la obra de la propuesta se preselecciona SOLO si es firme —flags.obra_fuerte, lo mismo que mira la tarjeta de c8— y
          -- sigue en marcha. Una floja, o una que ya se cerró, SE PIDE: sin la obra de Edgar, la puerta de c8 registraría la
          -- que trae la línea, que no es la que esta tarjeta enseña)
          v_oia := nullif(q.propuesta->'lineas'->0->>'proyecto_id', '');
          v_firme := v_oia is not null and coalesce((q.propuesta->'flags'->>'obra_fuerte')::boolean, false)
                     and (select k.regla_obra from cuentas k where k.codigo = v_cta) in ('obligatoria', 'opcional')
                     and exists (select 1 from proyectos pj where pj.id = v_oia and pj.estado in ('aprobado', 'ejecucion', 'pausa'));
          -- (14-dic, C-F30) ni la obra firme de la IA de antes si el cargo no cabe en ella (el tope de sensatez): se pide, y se dice por qué
          if v_firme and m.monto < 0 then
            v_caia := fn_bandeja_obra_cabe(v_oia, m.monto, v_cta, p_ctx->'topes');
            if v_caia is not null then
              v_firme := false;
            end if;
          end if;
          v_dat := jsonb_strip_nulls(jsonb_build_object('cuenta', v_cta, 'proyecto_id', case when v_firme then v_oia end));
        end if;
        v_por := case q.fuente when 'regla' then 'Por una regla que la app ya aprendió de ti.'
                               when 'edgar' then 'Ya lo habías dicho tú.'
                               else 'Lo propone la IA, por el comercio y por lo que ya contestaste otras veces.' end
                 || case when v_dat ? 'proyecto_id' then ' La obra la propone ella: mírala.' else '' end;
      elsif found and jsonb_typeof(q.propuesta->'lineas') = 'array' and jsonb_array_length(q.propuesta->'lineas') > 1 then
        return jsonb_build_object('fuente', 'ia',
          'aviso', format('La IA propone repartirlo entre %s. Míralo en «Más opciones» (ahí está su «Así es»), o dímelo abajo.',
                          (select string_agg('«' || fn_bandeja_cuenta_llana(l->>'cuenta') || '»', ' y ' order by n)
                             from jsonb_array_elements(q.propuesta->'lineas') with ordinality as t(l, n))));
      else
        -- lo que sugiere la descripción ENTERA del banco (no el nombre ya recortado)
        sg := fn_bandeja_sugerida(m.desc_norm);
        if sg is not null and c->>'clase' = 'comercio' then
          v_acc := sg->>'accion'; v_dat := case when v_acc = 'gasto' then jsonb_build_object('cuenta', sg->>'cuenta') else '{}'::jsonb end;
          v_fte := 'nombre'; v_por := format('Por el nombre del comercio (%s).', c->>'nombre');
        end if;
      end if;
    end if;
  end if;
  if v_acc is null and v_neto then
    -- (quinta vuelta) nada más lo explica: se PREGUNTA, diciendo el cobro anotado que podría ser y cuánto le falta
    return jsonb_build_object('fuente', 'banco', 'pill', '¿Cobro que anotaste?',
      'aviso', case when v_proc is not null
        then format('Este depósito de %s (%s) puede ser el del cobro de %s que anotaste el %s, pero los %s que le faltan no cuadran con lo '
                    'que %s suele quedarse por un cobro así. Si es ese cobro, elígelo en «Más opciones»; si no, dime abajo qué es.',
                    c->>'nombre', fn_bandeja_usd(m.monto), fn_bandeja_usd(v_cm), fn_bandeja_dia(v_cf), fn_bandeja_usd(v_cm - m.monto),
                    c->>'nombre')
        else format('Este depósito (%s) puede ser el del cobro de %s que anotaste el %s: le faltarían %s. Así llega un pago con tarjeta, '
                    'cuando el procesador se queda su comisión; pero este depósito no viene de un procesador de tarjetas, así que puede '
                    'ser otra cosa. Si es ese cobro, elígelo en «Más opciones»; si no, dime abajo qué es.',
                    fn_bandeja_usd(m.monto), fn_bandeja_usd(v_cm), fn_bandeja_dia(v_cf), fn_bandeja_usd(v_cm - m.monto)) end);
  end if;
  if v_acc is null then
    -- (C-F43: sin nada que recomendar, lo que se le parece en Operaciones y no se une se dice igual)
    return case when v_sf ? 'nota' then jsonb_build_object('fuente', 'app', 'aviso', v_sf->>'nota') end;
  end if;
  -- la obra de un gasto de obra: la del día de la cuadrilla, o la de la visita que vio c6 (en una compra: de una devolución no
  -- se supone la obra por el día en que llegó el abono; se pide)
  if m.monto < 0 and v_acc in ('gasto', 'contratista') and not (v_dat ? 'proyecto_id')
     and (v_acc = 'contratista' or (select k.regla_obra from cuentas k where k.codigo = v_dat->>'cuenta') = 'obligatoria') then
    ob := coalesce(fn_bandeja_obra_del_dia(v_dia),
                   case when m.propuesta->'obra' ? 'proyecto_id'
                        then jsonb_build_object('proyecto_id', m.propuesta->'obra'->>'proyecto_id', 'nombre', m.propuesta->'obra'->>'nombre',
                                                'por', 'ese día hubo una visita a esa obra') end);
    -- (14-dic, C-F29) SOLO EN LO QUE PUEDE LLEVARLA: la hipoteca, la cuota de un prestamista, un seguro, una suscripción, lo
    -- personal, un peaje o la gasolina no van a la obra donde estuvo la cuadrilla aunque la cuenta que sale pida obra (la de la
    -- IA de antes, la de lo recordado o la del nombre). Entonces la obra se pide, y el porqué dice por qué no se propone
    -- (segunda revisión: con lo que leer la Bandeja ya miró de todas sus tarjetas —mes— y de esa contraparte para todo su grupo —hist—)
    if ob is not null then
      v_obno := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c)
                                             || case when p_ctx ? 'prest' then jsonb_build_object('prest', p_ctx->'prest') else '{}'::jsonb end
                                             || case when p_ctx ? 'hist' then jsonb_build_object('hist', p_ctx->'hist') else '{}'::jsonb end
                                             || case when p_ctx ? 'mes' then jsonb_build_object('mes', p_ctx->'mes') else '{}'::jsonb end);
      if v_obno is not null then
        ob := null;
      end if;
    end if;
    -- (14-dic, C-F30) Y SOLO SI EL CARGO CABE EN ESA OBRA (el tope de sensatez: fn_bandeja_obra_cabe): un cargo de miles no va a una
    -- visita de servicio de unos cientos. Entonces la obra se pide, el porqué lo dice y la tarjeta ofrece las salidas (grande)
    -- (revisión: con la cuenta a la que iría; el pago a un subcontratista va a 5200, y su presupuesto de material no cuenta)
    if ob is not null then
      v_cabe := fn_bandeja_obra_cabe(ob->>'proyecto_id', m.monto, case when v_acc = 'contratista' then '5200' else v_dat->>'cuenta' end,
                                     p_ctx->'topes');
      if v_cabe is not null then
        ob := null;
      end if;
    end if;
    if ob is not null then
      v_dat := v_dat || jsonb_build_object('proyecto_id', ob->>'proyecto_id');
    end if;
  end if;
  -- (la obra firme de la IA de antes que no cabía, si no se propone otra en su lugar)
  if v_cabe is null and ob is null and v_caia is not null then
    v_cabe := v_caia;
    v_cabia := true;
  end if;
  if v_cabe is not null then
    v_obno := v_cabe;
    -- (revisión del 14-dic) LAS SALIDAS SON DE UNA COMPRA (un gasto): repartirla entre obras y, si es material (51xx), la bodega. El
    -- pago a un subcontratista no se reparte ni se va a la bodega (perdería su obra y su nombre para el 1099): su obra se pide
    if v_acc = 'gasto' then
      v_gran := fn_bandeja_grande(m.id);
      if coalesce(v_dat->>'cuenta', '') not like '51%' then
        v_gran := v_gran - 'bodega';
      end if;
      v_gtxt := concat_ws(' ',
                  case when coalesce(v_dat->>'cuenta', '') like '51%' then 'Si es material para varias obras' else 'Si es de varias obras' end
                  -- (la tarjeta de una propuesta de la IA de antes se aprueba por su puerta, de una línea: repartirlo está en «Más opciones»)
                  || case when v_ia is not null
                          then format(', repártelo entre ellas (en «Más opciones», elige «%s» y toca «Repartir entre obras»)',
                                      fn_bandeja_cuenta_llana(v_dat->>'cuenta'))
                          else ', repártelo entre ellas («Repartir entre obras»)' end
                  || case when v_gran ? 'bodega' then '; si es para tenerlo en la bodega, ponlo como «Material en bodega».' else '.' end,
                  case when v_gran ? 'proveedor'
                       then format('Y si con él pagaste recibos de %s que ya subiste a su cuenta (le debes %s), es el pago de su cuenta: está en '
                                   '«Lo que dice el banco».', v_gran->>'proveedor', fn_bandeja_usd(fn_bandeja_num(v_gran->>'debe'))) end);
    end if;
  end if;
  -- (14-dic, C-F30) LO QUE YA ESTÁ EN EL LIBRO POR SUS RECIBOS: si c6 dice que ese proveedor tiene recibos subidos a su cuenta sin
  -- pagar (una opción de pagarle), un gasto lo avisa: si este cargo paga alguno, como gasto ese material quedaría dos veces (y el pago
  -- a un subcontratista, ese trabajo)
  if m.monto < 0 and v_acc in ('gasto', 'contratista') and v_gran is null
     and exists (select 1 from jsonb_array_elements(ops) o where o->>'llamar' = 'fn_banco_pagar_proveedor') then
    select x.nombre, x.debe into v_pnom, v_pdebe from fn_bandeja_cuenta_prov(ops) x;
  end if;
  v := fn_bandeja_validar(m.id, v_acc, v_dat);
  if not coalesce((v->>'ok')::boolean, false) and not coalesce((v->>'pide_obra')::boolean, false) then
    if v_ia is not null then
      -- (la IA de antes propuso algo que la tarjeta nueva no sabe decir: una cuenta que no es de gasto)
      return jsonb_build_object('fuente', 'ia', 'aviso', 'La IA tiene una propuesta para este cargo: mírala en «Más opciones» (ahí está su «Así es»), o dímelo abajo.');
    end if;
    return null;   -- lo recordado ya no vale (la cuenta, la persona o el préstamo cambiaron): se pregunta
  end if;
  -- (cuarta vuelta) LO QUE EDGAR ACABA DE DESHACER NO SE LE RECOMIENDA OTRA VEZ. Quien deshace para corregir encontraba, en la
  -- tarjeta que volvía, la misma respuesta con su «Así es» grande («Ya me lo dijiste antes…»). Si lo que saldría aquí (de lo
  -- recordado, del nombre, de la IA de antes o de las facturas) es lo mismo que él deshizo de ESTE movimiento, se pregunta
  -- (sexta vuelta: lo de una línea de crédito dada de alta SÍ se propone otra vez: se deshace para corregir sus intereses)
  if v_fte in ('memoria', 'nombre', 'ia', 'app') and not (v_dat ? 'linea') then
    select hh.texto, hh.deshecho_motivo into h
      from bandeja_hechos hh
     where hh.movimiento_id = m.id and hh.deshecho_el is not null and hh.accion = v_acc
       and coalesce(hh.datos->>'cuenta', '') = coalesce(v->'datos'->>'cuenta', v_dat->>'cuenta', '')
       and (v_acc <> 'cobro'
            or (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(hh.datos->'facturas', '[]'::jsonb)) x)
               = (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(v_dat->'facturas', '[]'::jsonb)) x))
     order by hh.deshecho_el desc limit 1;
    if found then
      return jsonb_build_object('fuente', v_fte, 'deshecha', true,
        'aviso', format('Lo habías registrado así: «%s» %s, no te lo propongo otra vez: dime qué es de verdad aquí abajo, '
                        'o elígelo en «Más opciones».', h.texto,
                        -- (24-dic) lo que se cambió por su recibo no lo deshizo él
                        case when h.deshecho_motivo = 'Llegó su recibo: lo registrado se cambió por él'
                             then 'Luego se cambió por su recibo, y ese recibo ya no está. Por eso' else 'Como lo deshiciste' end));
    end if;
  elsif v_acc = 'banco' and (v_suyo or (v->'datos'->>'llamar' = 'fn_banco_casar_con' and coalesce(ops->0->'args'->'p_con' ? 'cobro', false))) then
    -- (quinta vuelta) y EL DEPÓSITO CASADO CON UN COBRO ANOTADO que Edgar deshizo («no era ese depósito»): la tarjeta que volvía
    -- le proponía otra vez lo mismo (lo que viene del banco no entraba en «no te lo propongo otra vez»). La misma opción (su huella)
    -- deshecha en este movimiento ya no se recomienda: sigue en «Más opciones», si de verdad era. (14-dic, integración: también lo
    -- del cliente de un pagador y el pago en línea de QuickBooks)
    select hh.texto into h
      from bandeja_hechos hh
     where hh.movimiento_id = m.id and hh.deshecho_el is not null and hh.accion = 'banco' and hh.datos->>'huella' = v->'datos'->>'huella'
     order by hh.deshecho_el desc limit 1;
    if found then
      return jsonb_build_object('fuente', 'banco', 'deshecha', true,
        'aviso', format('Lo habías registrado así: «%s» Como lo deshiciste, no te lo propongo otra vez: dime qué es de verdad aquí abajo, '
                        'o elígelo en «Más opciones».', h.texto));
    end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'accion', v_acc, 'datos', case when (v->>'ok')::boolean then v->'datos' else v_dat end, 'texto', v->>'texto',
    'porque', nullif(concat_ws(' ', v_por, case when ob is not null then 'La obra: ' || (ob->>'por') || '.'
                                                when v_obno is not null and v_cabia then 'No te propongo la obra que proponía la IA: ' || v_obno || '.'
                                                when v_obno is not null then 'No te propongo la obra de ese día: ' || v_obno || '.' end,
                                 v_gtxt, v_sf->>'nota',
                                 case when v_pnom is not null
                                      then format('Ojo: %s tiene recibos a su cuenta sin pagar (le debes %s). Si este cargo paga alguno, es el '
                                                  'pago de su cuenta, en «Lo que dice el banco»: %s quedaría dos veces.',
                                                  v_pnom, fn_bandeja_usd(v_pdebe),
                                                  case when v_acc = 'contratista' then 'como pago a un subcontratista, ese trabajo'
                                                       else 'como gasto, ese material' end) end), ''),
    -- (la obra floja de una propuesta de c8, sin otra que poner en su lugar: hay que elegirla)
    'fuente', v_fte, 'pide_obra', case when v_oia is not null and not v_firme and not (v_dat ? 'proyecto_id') then to_jsonb(true)
                                       else v->'pide_obra' end,
    -- (14-dic, C-F29) por qué no se propuso la obra de ese día, habiéndola: la tarjeta no la enseña, y en su grupo «la del día de
    -- cada uno» la deja (se queda y pide su obra)
    'obra_no', v_obno,
    -- (14-dic, C-F30) el cargo no cabe en la obra que se iba a proponer: las salidas que la tarjeta ofrece (repartir entre obras, la
    -- bodega, el pago de la cuenta del proveedor); y el proveedor con recibos a su cuenta sin pagar, en un gasto que no es «grande»
    'grande', v_gran,
    'proveedor', case when v_pnom is not null then jsonb_build_object('nombre', v_pnom, 'debe', v_pdebe) end,
    'propuesta_ia', v_ia,
    -- (18-dic, C-F32) lo cobra el propio emisor de la tarjeta («interes» o «cargo»): no hay recibo que pedir
    'emisor', v_emi,
    'pide_motivo', case when v_acc in ('aporte', 'otro_ingreso') or (v_acc = 'personal' and m.monto > 0 and not (v_fte = 'memoria' and v->'datos'->>'tipo' = 'mio' and c->>'clase' = 'zelle_de'))
                             or (v_acc = 'banco' and v->'datos'->'pide' ?| array['p_motivo', 'p_notas', 'p_partidas.motivo']) then true end,
    'pide', case when v_acc = 'banco' then (select nullif(jsonb_agg(e), '[]'::jsonb) from jsonb_array_elements_text(coalesce(v->'datos'->'pide', '[]'::jsonb)) e
                                             where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo'))
                 -- (sexta vuelta) el pago de una línea de crédito pide sus intereses
                 when v_acc = 'prestamo' then v->'datos'->'pide' end));
end $$;
revoke execute on function public.fn_bandeja_recomendar(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_recomendar(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_recomendar(uuid, jsonb) is 'c17: LA recomendación de un movimiento pendiente (una o ninguna): {accion de la lista cerrada, datos, texto llano, porque, fuente (banco, app, memoria, ia, nombre), pide_obra, pide_motivo, pide, propuesta_ia (la propuesta pendiente de c8 de la que sale: se aprueba por su camino)}, o {aviso}, o {aviso, elige} (c6 ofrece varias opciones igual de válidas: se pregunta cuál), o nulo. La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué; un depósito de un prestamista se propone como préstamo antes de mirar facturas, y lo que sale hacia uno se avisa (es su cuota) antes que lo recordado; dinero del propio Edgar, nunca como el cobro de un cliente; un cobro ya anotado que espera su depósito, antes que cualquier factura; un pagador recordado sin factura que cuadre, se pregunta; lo recordado de un comercio no vale si la descripción de ahora sugiere otra cosa; lo que Edgar deshizo de ese movimiento no se le propone otra vez; y la obra de ese día (la de las horas de la cuadrilla o la de la visita) solo en un cargo que puede llevarla (si no, obra_no dice por qué y la obra se pide); lo del cliente de un pagador que Edgar ya dijo, por el monto exacto, se recomienda aunque otra factura tenga ese monto (C-F33); y un pago en línea de QuickBooks, con lo que c6 encontró entre lo que QuickBooks marcó pagado (una, se recomienda; varias, se pregunta; ninguna, se dice), sin las tarifas ni el aviso de un procesador (C-F36); y lo recordado de una persona por Zelle como dinero de Edgar («mío») se propone con un toque, sin pedir el porqué, salvo que algo por cobrar case justo con el depósito: entonces se avisa y no se propone (C-F45). No escribe nada. (Cierre de la revisión del 23-dic) Lo recordado de un comercio dice «No entró solo porque ya lo deshiciste una vez» también si se deshizo en Banco; y el aviso de un depósito que casa justo con una factura que no está en el libro no manda a «El pago de una factura».';


-- ---------------------------------------------------------------------
-- 12. DECIDIR POR GRUPO y LO QUE ENTRA SOLO.
-- ---------------------------------------------------------------------
-- UNA DECISIÓN PARA TODOS los CARGOS pendientes de una contraparte (p_clave:
-- «C:HOME DEPOT», «Z>:ZZ JUAN») o para el lote de un motivo de c6 (p_clave
-- «M:…», y solo estos cuatro: los intereses de la tarjeta, los cargos del
-- banco, los intereses que paga el banco y las cuotas de un préstamo: se
-- acepta la primera opción de c6 de cada uno). LOS DEPÓSITOS NO SE DECIDEN
-- POR GRUPO (MX008): cada depósito de un cliente o de un procesador de
-- tarjetas paga SUS facturas, y una respuesta para todos («un anticipo de
-- la obra X») registraba de un toque seis depósitos de Intuit en una sola
-- obra. Cada movimiento pasa por fn_bandeja_hacer con sus guardas (la
-- puerta, sin motivo): el que algo frena se queda en la Bandeja y se dice
-- por qué. p_opciones: {recordar (de fábrica sí), solo (que lo siguiente
-- entre solo), movimientos: [los que la pantalla enseñó: solo esos], tanda
-- (la de una llamada anterior que cortó por reloj), ms (el reloj: 3 s de
-- fábrica, muy por debajo del corte de la API)}. Sin obra en los datos,
-- cada gasto de obra va a la del día de la cuadrilla (Edgar lo eligió así
-- para el grupo); el que no tenga una sola, se queda (C-F30: y el que no
-- cabe en ella, el tope de sensatez, también; repartir entre obras no se
-- decide por grupo: 22023). Devuelve {clave,
-- tanda, hechos, monto, quedan: [{movimiento_id, por_que}], recordado,
-- propuestas_ia, propuestas_ia_iguales (de esas, las que proponían lo mismo
-- que se registró), sigue (cortó por reloj: llámala otra vez, con su tanda)}.
-- Lo ya mirado en una llamada anterior de la misma tanda (registrado, o
-- frenado) no se vuelve a mirar: la pantalla quita de «movimientos» los que
-- ya le contestaron.
create or replace function public.fn_bandeja_grupo(p_clave text, p_accion text default null, p_datos jsonb default '{}'::jsonb,
                                                   p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien  uuid;
  op       jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  d0       jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  v_lote   boolean := coalesce(p_clave, '') like 'M:%';
  v_fin    timestamptz;
  v_tanda  uuid := case when coalesce(op->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'tanda')::uuid else gen_random_uuid() end;
  m        movimientos_banco;
  c        jsonb;
  d        jsonb;
  r        jsonb;
  ob       jsonb;
  v_ono    text;
  v_hctx   jsonb;
  v_hechos jsonb := '[]'::jsonb;
  v_quedan jsonb := '[]'::jsonb;
  v_ia     jsonb := '[]'::jsonb;
  v_ia_ig  jsonb := '[]'::jsonb;
  v_mem    jsonb;
  v_monto  numeric := 0;
  v_sigue  boolean := false;
  v_ultimo uuid;
  v_obra   boolean := false;
  v_k      int := 0;
  v_topes  jsonb := '{}'::jsonb;
begin
  v_quien := fn_bandeja_quien();
  if coalesce(p_clave, '') !~ '^(C|D|P|M|Z[<>]):.+' then
    raise exception using errcode = '22023', message = 'Falta el grupo.';
  end if;
  if v_lote then
    if substring(p_clave from 3) not in ('interes_tarjeta', 'cargo_banco', 'interes', 'cuota_prestamo') then
      raise exception using errcode = '22023',
        message = 'De una vez solo se aceptan los intereses de la tarjeta, los cargos del banco, los intereses que paga el banco y las cuotas de un préstamo.';
    end if;
  else
    if p_clave ~ '^(D|P|Z<):' then
      raise exception using errcode = 'MX008',
        message = 'Los depósitos se contestan de uno en uno: cada uno paga sus propias facturas (o es otra cosa), y una respuesta para todos los registraría mal.';
    end if;
    if p_accion is null or p_accion not in ('gasto', 'personal', 'traspaso', 'cuadrilla', 'contratista') then
      raise exception using errcode = '22023', message = 'Falta decir qué son los cargos de ese grupo.';
    end if;
    -- (14-dic, C-F30) repartir entre obras es de un cargo: sus partes suman ESE cargo
    if d0 ? 'partes' then
      raise exception using errcode = '22023', message = 'Repartir entre obras se hace cargo por cargo, en su tarjeta: las partes suman ese cargo.';
    end if;
    v_obra := p_accion = 'contratista'
              or (p_accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = d0->>'cuenta') = 'obligatoria');
  end if;
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(op->>'ms'), 3000), 50), 6000) / 1000.0);
  for m in select mb.* from movimientos_banco mb
            where mb.estado = 'pendiente'
              -- (la pantalla manda los que enseñó: lo que llegó después, o lo que tiene su propia tarjeta, no entra en esta respuesta)
              and (jsonb_typeof(op->'movimientos') is distinct from 'array' or op->'movimientos' ? mb.id::text)
            order by mb.fecha, mb.id loop
    if v_lote then
      continue when coalesce(m.propuesta->>'motivo', '') <> substring(p_clave from 3)
                 or jsonb_typeof(m.propuesta->'opciones') is distinct from 'array' or jsonb_array_length(m.propuesta->'opciones') < 1;
    else
      c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
      continue when c->>'clave' is distinct from p_clave;
    end if;
    -- (el reloj: siempre al menos uno por llamada; los que falten, en la siguiente, con «sigue»)
    if v_k > 0 and clock_timestamp() > v_fin then
      v_sigue := true;
      exit;
    end if;
    v_k := v_k + 1;
    v_ultimo := m.id;
    if m.posible_duplicado_de is not null and m.duplicado is null then
      v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id, 'por_que', 'Se parece a otro movimiento: dime primero si es el mismo.');
      continue;
    end if;
    if v_lote then
      -- (cuarta vuelta) la primera opción de c6 solo se acepta de una vez si es la ÚNICA de su puerta que no pide un porqué
      if fn_bandeja_opcion_cero(m.propuesta->'opciones') is distinct from 'unica' then
        v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id,
                                                   'por_que', 'Para este el banco tiene más de una respuesta posible: míralo en su tarjeta.');
        continue;
      end if;
      r := fn_bandeja_hacer(m.id, 'banco', jsonb_build_object('opcion', 0), jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda));
    else
      -- (lo que c6 reconoce de otra forma —su recibo, un traspaso, la nómina— no es de este grupo: tiene su propia tarjeta)
      if coalesce(m.propuesta->>'motivo', 'sin_propuesta') not in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta') then
        v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id,
                                                   'por_que', 'Para este el banco tiene otra explicación: míralo aparte.');
        continue;
      end if;
      d := d0;
      v_ono := null;
      if v_obra and not (d ? 'proyecto_id') then
        ob := fn_bandeja_obra_del_dia(coalesce(m.fecha_transaccion, m.fecha));
        -- (14-dic, C-F29) «la del día de cada uno» solo en lo que puede llevarla (fn_bandeja_obra_dia_no): lo demás se queda y
        -- pide su obra
        -- (segunda revisión: lo ya registrado de la contraparte y «se repite cada mes» de los cargos que la pantalla enseñó, una vez
        -- por llamada y no en cada cargo: todos son del mismo grupo)
        if ob is not null then
          if v_hctx is null then
            v_hctx := jsonb_build_object('hist', jsonb_build_object('clave', p_clave, 'v', fn_bandeja_obra_dia_hist(p_clave)))
                      || case when jsonb_typeof(op->'movimientos') = 'array'
                              then jsonb_build_object('mes', fn_bandeja_obra_dia_mes(
                                     (select coalesce(jsonb_object_agg(e, p_clave), '{}'::jsonb)
                                        from jsonb_array_elements_text(op->'movimientos') e)))
                              else '{}'::jsonb end;
          end if;
          v_ono := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c) || v_hctx);
          -- (14-dic, C-F30) y solo si el cargo cabe en esa obra (el tope de sensatez): lo que cada obra puede llevar se lee una vez
          -- por obra en cada llamada (revisión: con la cuenta a la que va; el pago a un subcontratista, 5200, no se compara con el
          -- presupuesto de material)
          if v_ono is null then
            if not (v_topes ? (ob->>'proyecto_id')) then
              v_topes := v_topes || fn_bandeja_obra_topes(array[ob->>'proyecto_id']);
            end if;
            v_ono := fn_bandeja_obra_cabe(ob->>'proyecto_id', m.monto, case when p_accion = 'contratista' then '5200' else d0->>'cuenta' end,
                                          v_topes);
          end if;
          if v_ono is null then
            d := d || jsonb_build_object('proyecto_id', ob->>'proyecto_id');
          end if;
        end if;
      end if;
      r := fn_bandeja_hacer(m.id, p_accion, d, jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda));
    end if;
    if coalesce((r->>'hecho')::boolean, false) then
      v_hechos := v_hechos || jsonb_build_object('movimiento_id', m.id, 'hecho_id', r->>'hecho_id', 'monto', m.monto, 'texto', r->>'texto');
      v_monto := v_monto + m.monto;
      -- (C-F30: lo que acaba de entrar a esa obra cuenta para el tope de los siguientes cargos de esta llamada)
      if not v_lote and d ? 'proyecto_id' and v_topes ? (d->>'proyecto_id') then
        v_topes := jsonb_set(v_topes, array[d->>'proyecto_id'], (v_topes->(d->>'proyecto_id')) || jsonb_build_object(
                     'gastado', coalesce(fn_bandeja_num(v_topes->(d->>'proyecto_id')->>'gastado'), 0) + abs(m.monto),
                     'gastado_material', coalesce(fn_bandeja_num(v_topes->(d->>'proyecto_id')->>'gastado_material'), 0)
                                         + case when coalesce(d->>'cuenta', '') like '51%' then abs(m.monto) else 0 end));
      end if;
      v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
      v_ia_ig := v_ia_ig || coalesce(r->'propuestas_ia_iguales', '[]'::jsonb);
    else
      -- (14-dic, C-F29, revisión) el que se queda porque no se le propone la obra de ese día dice por qué, y que su obra se dice
      -- en su tarjeta (antes, solo «falta la obra»)
      v_quedan := v_quedan || jsonb_strip_nulls(jsonb_build_object('movimiento_id', m.id,
                    'por_que', case when not v_lote and v_ono is not null and coalesce((r->>'pide_obra')::boolean, false)
                                    then 'No te propongo la obra de ese día: ' || v_ono || '. Dime su obra en su tarjeta.'
                                    else r->>'por_que' end,
                    'pide_obra', r->'pide_obra', 'pide_motivo', r->'pide_motivo'));
    end if;
  end loop;
  -- lo que se recuerda del grupo, aunque ninguno haya entrado (a todos les falta la obra)
  if not v_lote and coalesce((op->>'recordar')::boolean, true) and v_ultimo is not null then
    v_mem := fn_bandeja_recordar(v_ultimo, p_accion, d0 - 'proyecto_id', case when op ? 'solo' then (op->>'solo')::boolean end, 'grupo');
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'clave', p_clave, 'tanda', v_tanda, 'hechos', jsonb_array_length(v_hechos), 'monto', v_monto, 'registrados', v_hechos, 'quedan', v_quedan,
    'recordado', v_mem, 'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'propuestas_ia_iguales', nullif(v_ia_ig, '[]'::jsonb),
    'sigue', case when v_sigue then true end));
end $$;
revoke execute on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) to authenticated;
comment on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) is 'c17: una decisión para todos los CARGOS pendientes de una contraparte (o el lote de uno de cuatro motivos de c6, «M:…»): cada uno pasa por fn_bandeja_hacer con sus guardas; el que algo frena se queda y se dice por qué. Los depósitos no se deciden por grupo (MX008). Guarda lo dicho en la memoria y deja su tanda (para deshacerla entera). Corta por reloj (3 s de fábrica) y dice «sigue».';

-- EL RECIBO QUE LLEGA DESPUÉS. Edgar (o una regla suya) registró un cargo
-- desde la Bandeja y, días después, la cuadrilla sube el recibo de esa
-- compra: el recibo entra al libro por su puente y el gasto queda DOS veces
-- (c6 lo dice: «llegó su ticket», y su control se pone rojo). Aquí, por cada
-- cargo que la Bandeja registró y que tiene un recibo libre por ese mismo
-- monto en su cuenta, se le pide a c6 que lo mire (fn_banco_casar: él decide
-- si puede ser su recibo, con su ventana de fechas) y queda con la propuesta
-- de c6 a la vista: fn_bandeja_leer lo da en «recibos» y la pantalla lo
-- enseña ARRIBA con sus dos respuestas, de un toque: «Es su recibo:
-- cámbialo» / «Es otra compra».
-- NADA SE CAMBIA SOLO (tercera vuelta). Antes, si c6 proponía un solo
-- recibo, lo registrado se cambiaba por él sin un toque. Pero que sea «su»
-- recibo c6 lo decide por el monto, la cuenta y la fecha (hasta tres días
-- DESPUÉS del cargo), sin mirar el comercio, y el cargo de verdad de un
-- recibo recién subido tarda días en llegar al banco: el «es mío» de un
-- cargo de 50.00 se perdía dos días después por el recibo de OTRA compra de
-- 50.00 (y esa compra entraba luego otra vez): un gasto dos veces y el
-- retiro perdido, sin un toque, con «entra solo» apagado y con los controles
-- en verde. Y NO SE PODÍA DESHACER: para c6, un cargo pendiente con un
-- recibo libre de su monto y su tarjeta ES el de ese recibo (su puerta no
-- deja clasificarlo, con motivo o sin él), así que lo cambiado no tenía
-- vuelta a «como Edgar lo dijo». «Es otra compra» solo existe mientras el
-- cargo sigue registrado como él lo dejó: por eso la pregunta se hace ANTES
-- de tocar nada, y lo que Edgar contestó no lo cambia nadie más que él.
-- Y LO QUE YA NO ESPERA: si el recibo casó después con SU cargo de verdad
-- (llegó al banco y c6 lo casó, o el recibo se anuló), el cargo de antes
-- seguía diciendo «llegó su recibo» hasta el siguiente «Casar» de su cuenta:
-- salía arriba con un «Es su recibo» que ya no podía ser. Ahora esos se le
-- dan a c6 otra vez, que quita la marca.
-- p: {ms (el reloj: 1.5 s de fábrica)}. Devuelve {esperan (cuántos tienen su
-- recibo esperando la respuesta de Edgar)}. La llama fn_bandeja_solo (al
-- abrir la Bandeja y en la tarea de la base); corre aunque lo de «entra
-- solo» esté apagado: no registra nada, solo pide a c6 que mire.
create or replace function public.fn_bandeja_recibos(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r      record;
  m      movimientos_banco;
  v_esp  int := 0;
  v_k    int := 0;
  v_fin  timestamptz;
  v_ids  uuid[] := '{}';
begin
  perform fn_bandeja_quien();
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 1500), 50), 20000) / 1000.0);
  for r in
    select distinct mb.id, x.libre
      from bandeja_hechos h
      join movimientos_banco mb on mb.id = h.movimiento_id
     -- (barato: una línea libre de un recibo por ese monto en su cuenta, de esos días; si puede ser SU recibo lo decide c6)
     cross join lateral (select exists (select 1 from asiento_lineas l join asientos a on a.id = l.asiento_id
                                         where l.cuenta = mb.cuenta and l.monto = mb.monto and a.origen_tabla = 'recibos'
                                           and a.fecha_contable between mb.fecha - 70 and mb.fecha + 35
                                           and a.camino not in ('reverso', 'reverso_automatico')
                                           and not exists (select 1 from asientos z where z.reversa_a = a.id)
                                           and not exists (select 1 from banco_casado_lineas bl
                                                            where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)) as libre) x
     where h.deshecho_el is null and h.accion in ('gasto', 'personal', 'contratista')
       and mb.estado = 'casado' and mb.casado_clase = 'clasificado' and mb.asiento_id is not distinct from h.asiento_id
       and mb.monto < 0 and mb.fecha >= fn_fecha_miami(now()) - 120
       -- (o el que ya decía «llegó su recibo» y ya no tiene ninguno libre: su recibo casó con otro cargo, o se anuló)
       and (x.libre or mb.propuesta->>'motivo' = 'llego_su_ticket')
     order by mb.id loop
    exit when v_k > 0 and clock_timestamp() > v_fin;
    v_k := v_k + 1;
    select * into m from movimientos_banco where id = r.id;
    -- (c6 ya lo tiene mirado y a la vista: no se le pide otra vez… salvo que el recibo que esperaba ya no esté libre: entonces c6 lo
    -- mira de nuevo y quita la marca, o la deja si el suyo es un recibo de otro total o repartido)
    if m.propuesta->>'motivo' is distinct from 'llego_su_ticket' or not r.libre then
      begin
        perform fn_banco_casar(r.id);
      exception when others then
        continue;   -- c6 no lo pudo mirar ahora: lo dirá su control, y la próxima pasada lo vuelve a intentar
      end;
      select * into m from movimientos_banco where id = r.id;
    end if;
    if m.estado = 'casado' and m.propuesta->>'motivo' = 'llego_su_ticket' then
      v_esp := v_esp + 1;
      v_ids := v_ids || m.id;
    end if;
  end loop;
  -- (23-dic, C-F44) LO YA CONTESTADO NO SE PREGUNTA OTRA VEZ. Edgar dijo de un gasto de Operaciones y de un cargo ya registrado
  -- que «son dos compras» (o los separó); después subió la foto de ese gasto: entra al libro por su recibo, y el banco diría de
  -- ese cargo «llegó su recibo». Si TODOS los recibos que le llegaron son gastos de los que ya dijo eso, se contesta aquí con lo
  -- que él dijo («es otra compra», con su motivo), por la puerta de siempre. Sale de la tabla del enlace (el «no» vivo de cada
  -- par), no de lo que la Bandeja registró: vale también para el cargo registrado en Banco. Antes se mira el cargo otra vez (que
  -- lo que se descarta sea lo de ahora); si la puerta no lo acepta, se queda preguntando
  for r in
    select mb.id, min(n.motivo) as motivo
      from puente_en_banco n
      join movimientos_banco mb on mb.id = n.movimiento_id
     where n.origen = 'no' and n.suelto_el is null
       and mb.estado = 'casado' and mb.casado_clase = 'clasificado' and mb.propuesta->>'motivo' = 'llego_su_ticket'
     group by mb.id
     order by mb.id loop
    exit when clock_timestamp() > v_fin and v_k > 0;
    v_k := v_k + 1;
    begin
      perform fn_banco_casar(r.id);
      select * into m from movimientos_banco where id = r.id;
      if m.estado = 'casado' and m.propuesta->>'motivo' = 'llego_su_ticket' and jsonb_typeof(m.propuesta->'tickets') = 'array'
         and jsonb_array_length(m.propuesta->'tickets') > 0
         and not exists (select 1 from jsonb_array_elements(m.propuesta->'tickets') t
                          where not exists (select 1 from puente_en_banco n
                                             where n.origen = 'no' and n.suelto_el is null and n.movimiento_id = m.id
                                               and n.recibo_id::text = t.value->>'recibo')) then
        perform fn_banco_duplicado(m.id, false, left('Ya dijiste que son dos compras: ' || coalesce(r.motivo, 'lo dijiste en la Bandeja'), 400));
      end if;
    exception when others then
      null;   -- no se pudo ahora: sigue preguntando arriba, y la próxima pasada lo intenta otra vez
    end;
  end loop;
  if cardinality(v_ids) > 0 then
    select count(*) into v_esp from movimientos_banco mb
     where mb.id = any (v_ids) and mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket';
  end if;
  return jsonb_build_object('esperan', v_esp);
end $$;
revoke execute on function public.fn_bandeja_recibos(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_recibos(jsonb) to authenticated;
comment on function public.fn_bandeja_recibos(jsonb) is 'c17: el recibo que llega después de registrar su cargo en la Bandeja: le pide a c6 que lo mire, para que salga arriba con «Es su recibo» / «Es otra compra». No cambia nada sola (lo que Edgar contestó solo lo cambia él, de un toque): devuelve {esperan}.';

-- LA RUTINA QUE REGISTRA SOLA. Primero, los recibos que llegaron después
-- (fn_bandeja_recibos: se miran siempre, para que salgan arriba con sus dos
-- botones; ninguno se cambia solo). Después entra solo, y solo, lo que
-- cumple TODO esto:
--   · bandeja_config.solo está encendido;
--   · es un CARGO (dinero que sale) de un COMERCIO (no un Zelle, un cheque,
--     el cajero, la nómina, un traspaso ni un prestamista: lo que el banco
--     dice que va a uno es la cuota de un préstamo, y se comprueba aquí por
--     la descripción entera, no solo por la regla);
--   · llegó del banco DESPUÉS de que Edgar pusiera la regla
--     (bandeja_memoria.solo_desde): «lo SIGUIENTE» no es lo que ya esperaba;
--   · ese comercio tiene una regla ACTIVA con «que entre solo» (la puso
--     Edgar), de algo personal o de un gasto que NO LLEVA OBRA (gasolina,
--     software, teléfono…). Un costo de obra nunca entra solo: a qué obra
--     fue no lo sabe una regla (la cuadrilla en una sola obra ese día es una
--     pista para PROPONERLA, no para darla por hecha), y de esas compras
--     suele llegar el recibo, que es quien dice la obra;
--   · el banco lo describe como cuando Edgar puso la regla: si la
--     descripción de ahora sugiere otra cosa (el permiso de una ciudad cuya
--     regla es de la luz), no entra: se propone por la descripción;
--   · no pasa del tope (bandeja_config.solo_tope);
--   · c6 no tiene nada mejor que decir de él (su motivo es «sin ticket») y
--     no lo señaló como posible duplicado;
--   · nadie lo deshizo antes;
--   · y la puerta de c6, HOY, no lo frena: se la llama sin motivo (o se la
--     ensaya, si es algo personal), y ella misma rehace lo que sabía si
--     estaba viejo. Su recibo ya subido, uno de otro total, un mes cerrado,
--     algo que puede estar ya en el libro: no entra.
-- Lo comprueba otra vez fn_bandeja_hacer con la fuente «solo». p: {ms (el
-- reloj de toda la llamada: 3 s de fábrica, muy por debajo del corte de la
-- API; la tarea de la base, sin ese corte, pide 20 s), corrio (pantalla |
-- rutina)}. Devuelve {encendido, registrados: [...], esperan (siempre 0: ya
-- nada espera a una obra), no (la puerta no los aceptó), completo (false:
-- cortó por reloj; se la llama otra vez), propuestas_ia, recibos:
-- {esperan}, cobradas (C-P3 paquete B: lo que fn_bandeja_cobradas dejó dicho
-- en Proyectos en esta pasada —{marcadas, hitos, completo}— o {error}; solo
-- si hizo algo: corre siempre, esté o no encendido lo de «entra solo»)}.
--
-- (14-dic, C-F31) «APLICAR A LOS QUE ESPERAN». «Que lo SIGUIENTE entre
-- solo» deja esperando lo que ya esperaba cuando Edgar puso la regla (es lo
-- de arriba: solo_desde); en producción esperaban así decenas de compras a
-- plazos, peajes y una suscripción, con su regla ya puesta. Con p {clave,
-- ya_esperaban: true} —el toque de Edgar en esa regla, en «Lo que recuerdo»
-- o en el grupo de ese comercio— ESTA MISMA RUTINA pasa por TODOS los
-- cargos pendientes de esa clave (no solo los de un grupo de la pantalla:
-- también uno suelto, o uno que la pantalla todavía no ha mirado), también
-- los que ya esperaban, con los MISMOS controles de arriba salvo «llegó
-- después de la regla», y registra los que los cumplen con lo que dice la
-- regla. No es «registrado solo»: lo decidió él, de una vez. Cada uno entra
-- por fn_bandeja_hacer como una decisión de grupo (fuente «grupo», con su
-- tanda y ya_esperaban, que vuelve a comprobar todo lo de lo que entra solo,
-- y la puerta de c6, cargo por cargo, sin motivo), y la tanda se deshace
-- entera (fn_bandeja_deshacer_tanda; y deshacerla apaga la regla, como un
-- grupo, salvo deja_solo: false). La regla tiene que ser una «que entre
-- solo» activa de un comercio, de algo personal o de un gasto que no va a
-- una obra ni a un prestamista, y lo de «entra solo» tiene que estar
-- encendido; si no, MX008 y nada se toca (lo que espera se contesta en su
-- grupo, con «Así es»). Lo que no entra se queda y dice por qué (quedan:
-- [{movimiento_id, por, por_que}], con por: duplicado | deshecho | sin_mirar
-- | otra | tope | prestamista | describe | puerta, y por_que en llano). Corta
-- por su reloj (ms: 3 s de fábrica, como un grupo; y, en las pruebas, por
-- «max»: cuántos cargos pasan por la puerta en una llamada) y dice «sigue»:
-- {f, id}, el último que miró; la pantalla la llama otra vez con su tanda y
-- {tras: sigue}, y lo ya mirado no se mira otra vez (cada llamada avanza al
-- menos uno). No mira los recibos que llegaron ni lo cobrado: eso lo hace la
-- pasada de siempre. Devuelve {clave, nombre, tanda, encendido, registrados,
-- hechos, monto, quedan, no, completo, sigue, propuestas_ia,
-- propuestas_ia_iguales}.
create or replace function public.fn_bandeja_solo(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  cfg     bandeja_config;
  mem     bandeja_memoria;
  m       movimientos_banco;
  c       jsonb;
  r       jsonb;
  v_rec   jsonb;
  v_cob   jsonb;
  v_reg   jsonb := '[]'::jsonb;
  v_ia    jsonb := '[]'::jsonb;
  v_no    int := 0;
  v_k     int := 0;
  v_comp  boolean := true;
  v_ms    numeric;
  v_fin   timestamptz;
  -- (C-F31) la regla de un comercio, aplicada con el toque de Edgar a lo que ya esperaba
  v_esp   boolean := jsonb_typeof(p) = 'object' and coalesce(p->>'ya_esperaban', '') = 'true';
  v_clave text;
  v_tanda uuid;
  v_max   int;
  v_tf    date;
  v_tid   uuid;
  v_uf    date;
  v_uid   uuid;
  v_por   text;
  v_qued  jsonb := '[]'::jsonb;
  v_ia_ig jsonb := '[]'::jsonb;
  v_monto numeric := 0;
  sx      jsonb;
  -- (23-dic, C-F44) los gastos de Operaciones que se unieron a su cargo ya registrado en esta pasada
  ux      jsonb;
  v_eb    jsonb;
  v_uni   jsonb := '[]'::jsonb;
  v_otro  uuid;
  -- (23-dic, revisión) lo que esta pasada NO PUDO registrar o unir por un fallo que no es una regla: cada uno va aparte
  v_fall  jsonb := '[]'::jsonb;
begin
  v_quien := fn_bandeja_quien();
  if v_esp then
    -- (C-F31) LA REGLA QUE SE APLICA: una «que entre solo» que Edgar puso (activa, de un comercio, de algo personal o de un gasto
    -- que no va a una obra ni a un prestamista), con lo de «entra solo» encendido. Si no, nada se toca
    v_clave := nullif(btrim(coalesce(p->>'clave', '')), '');
    if v_clave is null or left(v_clave, 2) <> 'C:' then
      raise exception using errcode = '22023', message = 'Falta qué regla aplicar (la de un comercio).';
    end if;
    select * into mem from bandeja_memoria bm where bm.clave = v_clave and bm.activa;
    if not found then
      raise exception using errcode = '22023', message = 'Eso no está entre lo que la Bandeja recuerda.';
    end if;
    if not (mem.solo and mem.clase = 'comercio' and mem.accion in ('gasto', 'personal')) then
      raise exception using errcode = 'MX008',
        message = format('Lo de %s no está marcado «que lo siguiente entre solo»: lo que espera de ahí se contesta en su grupo, con «Así es».',
                         mem.nombre);
    end if;
    if mem.datos ? 'obra' or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria') then
      raise exception using errcode = 'MX008',
        message = 'Lo que va a una obra no entra así: a qué obra fue cada compra no lo sabe una regla. Contéstalo en su grupo, con la obra.';
    end if;
    if fn_bandeja_prestamista(mem.nombre) is not null then
      raise exception using errcode = 'MX008',
        message = 'Lo que se le paga a un prestamista es la cuota de un préstamo (una parte baja la deuda y otra son intereses): no entra así, se contesta uno a uno.';
    end if;
    select * into cfg from bandeja_config where id = 1;
    if not coalesce(cfg.solo, false) then
      raise exception using errcode = 'MX008',
        message = 'Lo de «entra solo» está apagado (en «Lo que recuerdo»): enciéndelo para aplicar lo que me dijiste, o contesta cada grupo con «Así es».';
    end if;
    -- (la misma decisión aunque corte por reloj: una sola tanda; y desde el último que miró la llamada anterior)
    v_tanda := case when coalesce(p->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (p->>'tanda')::uuid else gen_random_uuid() end;
    v_max := case when coalesce(p->>'max', '') ~ '^[0-9]{1,5}$' and (p->>'max')::int > 0 then (p->>'max')::int end;
    if jsonb_typeof(p->'tras') = 'object' and coalesce(p->'tras'->>'f', '') ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
       and coalesce(p->'tras'->>'id', '') ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then
      v_tf := (p->'tras'->>'f')::date;
      v_tid := (p->'tras'->>'id')::uuid;
    end if;
    v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 3000), 50), 6000) / 1000.0);
  else
    -- (el reloj: «segundos» es el nombre de antes; «ms» manda)
    v_ms := least(greatest(coalesce(fn_bandeja_num(p->>'ms'), fn_bandeja_num(p->>'segundos') * 1000, 3000), 100), 25000);
    v_fin := clock_timestamp() + make_interval(secs => v_ms / 1000.0);
    begin
      v_rec := fn_bandeja_recibos(jsonb_build_object('ms', round(v_ms / 2)));
    exception when others then
      v_rec := jsonb_build_object('esperan', 0, 'error', left(sqlerrm, 300));
    end;
    -- (C-P3 paquete B) lo que el libro ya cobró entero y la ficha no dice (un pago en línea): se deja dicho aquí, esté o no
    -- encendido lo de «entra solo». Si no se puede, nada queda a medias y lo dice (`cobradas.error`); sale solo si hizo algo
    begin
      v_cob := fn_bandeja_cobradas(jsonb_build_object('ms', round(v_ms / 4), 'corrio', coalesce(p->>'corrio', 'pantalla')));
      if v_cob->'marcadas' = '[]'::jsonb and v_cob->'hitos' = '[]'::jsonb then
        v_cob := null;
      end if;
    exception when others then
      v_cob := jsonb_build_object('error', left(sqlerrm, 300));
    end;
    select * into cfg from bandeja_config where id = 1;
    -- (23-dic, C-F44) ANTES QUE NADA, LOS GASTOS DE OPERACIONES SIN FOTO CUYO CARGO YA ESTABA REGISTRADO: los que la regla deja
    -- unir solos (fn_bandeja_en_banco: unir) se unen por la puerta del banco, que lo comprueba todo otra vez con el cargo y el
    -- gasto tomados. NO MUEVE EL LIBRO ni deja fila en bandeja_hechos: una fila en la tabla del enlace, y el gasto deja de
    -- esperar su foto para entrar otra vez. Con lo de «entra solo» y su casilla de los gastos sin foto encendidos. Va antes que
    -- la pasada de abajo: así el cargo pendiente que también cuadrara con ese gasto ya no lo encuentra. p.movimientos y
    -- p.recibos: solo esos cargos y esos gastos (las pruebas). Lo que la puerta no une (cambió entre la mirada y la puerta) se
    -- queda como estaba: la siguiente lectura lo dice en su aviso. Devuelve `unidos`: [{recibo, movimiento_id, fecha, monto,
    -- descripcion, texto}]
    if coalesce(cfg.solo, false) and coalesce(cfg.solo_sin_foto, false) then
      begin
        v_eb := fn_bandeja_en_banco(jsonb_strip_nulls(jsonb_build_object(
                  'movimientos', case when jsonb_typeof(p->'movimientos') = 'array' then p->'movimientos' end,
                  'recibos', case when jsonb_typeof(p->'recibos') = 'array' then p->'recibos' end)));
      exception when others then
        v_eb := null;   -- no se pudo mirar ahora: la siguiente pasada lo mira
      end;
      for ux in select t.value
                  from jsonb_array_elements(coalesce(v_eb->'unir', '[]'::jsonb)) t
                 order by t.value->>'fecha', t.value->>'movimiento', t.value->>'recibo'
      loop
        if v_k > 0 and clock_timestamp() > v_fin then
          v_comp := false;
          exit;
        end if;
        v_k := v_k + 1;
        begin
          r := fn_banco_casar_con((ux->>'movimiento')::uuid, jsonb_build_object('recibo', ux->'recibo', 'une', 'solo'), null);
          if not coalesce((r->'unido'->>'ya')::boolean, false) then
            v_uni := v_uni || jsonb_build_object('recibo', ux->'recibo', 'movimiento_id', ux->>'movimiento', 'fecha', ux->>'fecha',
                                                 'monto', (ux->>'monto')::numeric, 'descripcion', ux->>'descripcion', 'texto', ux->>'texto');
          end if;
          -- (23-dic, revisión) y los cargos PENDIENTES que nombraban ese gasto en su propuesta se miran otra vez (como en
          -- fn_bandeja_unir): su tarjeta decía «parece la que ya anotaste en Operaciones sin foto», y ese gasto ya quedó con otro
          -- cargo. Pocos (12), y lo que falle al mirar no deshace la unión
          for v_otro in
            select mm.id from movimientos_banco mm
             where mm.estado = 'pendiente' and mm.id <> (ux->>'movimiento')::uuid and mm.propuesta->>'motivo' = 'ticket_en_bandeja'
               and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mm.propuesta->'tickets_bandeja') = 'array'
                                                                   then mm.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                            where t->>'recibo' = ux->>'recibo')
             order by mm.fecha, mm.id limit 12
          loop
            begin
              perform fn_banco_casar(v_otro);
            exception when others then
              if sqlstate like '57%' then
                raise;
              end if;
            end;
          end loop;
        exception when others then
          -- (23-dic, revisión) CADA UNO VA APARTE. Lo que la puerta no une por una regla suya se queda como estaba (la siguiente
          -- lectura lo dice en su aviso). Cualquier otro fallo deshace SOLO lo de ese par, queda anotado (fallidas: cuál y por
          -- qué) y la pasada sigue con los demás: antes paraba la rutina entera. Una cancelación no se traga nunca
          if sqlstate like '57%' then
            raise;
          end if;
          if sqlstate !~ '^(MX[0-9A-Z]+|22023|22007|23514)$' then
            v_fall := v_fall || jsonb_build_object('recibo', ux->'recibo', 'movimiento_id', ux->>'movimiento', 'fecha', ux->>'fecha',
                                                   'monto', (ux->>'monto')::numeric, 'descripcion', ux->>'descripcion',
                                                   'error', sqlstate || ': ' || left(sqlerrm, 300));
          end if;
        end;
      end loop;
    end if;
    -- (20-dic, C-F43) LA PRIMERA PASADA: LOS CARGOS QUE CUADRAN EXACTO CON UN GASTO DE OPERACIONES SIN FOTO, y son el único caso
    -- (fn_bandeja_sin_foto: unico), entran con la cuenta, la obra y el CO de ESE gasto. No hace falta ninguna regla de comercio (por
    -- eso va antes de la salida de abajo), pero sí lo de «entra solo» y su casilla (solo_sin_foto). Lo que Edgar deshizo antes (aquí
    -- o en Banco) no entra solo otra vez: se le ofrece en su tarjeta. Cada uno pasa por fn_bandeja_hacer con la fuente «solo» y su
    -- recibo, que lo comprueba todo otra vez, y la puerta del banco otra más, con el cargo y el recibo tomados. Comparte el reloj
    -- de la llamada. p.movimientos: solo esos cargos (las pruebas, que corren sobre datos de verdad, miran solo los suyos)
    if coalesce(cfg.solo, false) and coalesce(cfg.solo_sin_foto, false) then
      for sx in select t.value
                  from jsonb_array_elements(fn_bandeja_sin_foto(null)) t
                 where coalesce((t.value->>'unico')::boolean, false)
                   and (jsonb_typeof(p->'movimientos') is distinct from 'array' or (p->'movimientos') ? (t.value->>'movimiento'))
                   and not exists (select 1 from bandeja_hechos h
                                    where h.movimiento_id = (t.value->>'movimiento')::uuid and h.deshecho_el is not null)
                   and not exists (select 1 from banco_casados bc
                                    where bc.movimiento_id = (t.value->>'movimiento')::uuid and bc.deshecho_el is not null)
                 order by t.value->>'fecha', t.value->>'movimiento'
      loop
        if v_k > 0 and clock_timestamp() > v_fin then
          v_comp := false;
          exit;
        end if;
        v_k := v_k + 1;
        -- (23-dic, revisión) CADA CARGO VA APARTE, en su propio bloque: si uno falla (un fallo que no es una regla de la puerta:
        -- esas las contesta fn_bandeja_hacer con hecho = false), lo suyo se deshace entero, queda anotado (fallidas: cuál y por
        -- qué) y la pasada sigue con los demás. Antes un solo cargo que fallara paraba la rutina entera, cada vez, y nada entraba.
        -- El cargo sigue esperando en su tarjeta. Una cancelación no se traga nunca
        begin
          r := fn_bandeja_hacer((sx->>'movimiento')::uuid, 'gasto', jsonb_build_object('recibo', sx->'estrictos'->0->'recibo'),
                                jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')));
        exception when others then
          if sqlstate like '57%' then
            raise;
          end if;
          v_fall := v_fall || jsonb_build_object('movimiento_id', sx->>'movimiento', 'fecha', sx->>'fecha',
                                                 'monto', (sx->>'monto')::numeric, 'descripcion', sx->>'descripcion',
                                                 'error', sqlstate || ': ' || left(sqlerrm, 300));
          continue;
        end;
        if coalesce((r->>'hecho')::boolean, false) then
          v_reg := v_reg || jsonb_build_object('hecho_id', r->>'hecho_id', 'movimiento_id', sx->>'movimiento', 'fecha', sx->>'fecha',
                                               'monto', (sx->>'monto')::numeric, 'descripcion', sx->>'descripcion', 'texto', r->>'texto',
                                               'sin_foto', true);
          v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
        else
          v_no := v_no + 1;
        end if;
      end loop;
    end if;
    if not coalesce(cfg.solo, false) or not exists (select 1 from bandeja_memoria bm where bm.activa and bm.solo) then
      return jsonb_strip_nulls(jsonb_build_object('cobradas', v_cob, 'propuestas_ia', nullif(v_ia, '[]'::jsonb),
                                                  'unidos', nullif(v_uni, '[]'::jsonb), 'fallidas', nullif(v_fall, '[]'::jsonb)))
             || jsonb_build_object('encendido', coalesce(cfg.solo, false), 'registrados', v_reg, 'esperan', 0, 'no', v_no, 'completo', v_comp,
                                   'recibos', v_rec);
    end if;
  end if;
  for m in select mb.* from movimientos_banco mb
            where mb.estado = 'pendiente' and mb.monto < 0
              -- (lo que la pasada de siempre deja fuera antes de mirar nada; al aplicar una regla a lo que esperaba se mira abajo,
              -- cargo por cargo, para decir por qué se queda)
              and (v_esp or (abs(mb.monto) <= cfg.solo_tope
                             -- (cuarta vuelta: solo «sin ticket». «dudosa» no es hoy un motivo de c6; si lo fuera, no es para entrar solo)
                             and coalesce(mb.propuesta->>'motivo', '') = 'sin_ticket'
                             and mb.posible_duplicado_de is null
                             and not exists (select 1 from bandeja_hechos h where h.movimiento_id = mb.id and h.deshecho_el is not null)
                             -- (23-dic, revisión) NI LO QUE SE DESHIZO EN BANCO (como en la pasada de los gastos sin foto, arriba): el
                             -- cargo que entró solo y Edgar deshizo en Banco, no en la Bandeja, volvía a entrar solo en la siguiente
                             -- pasada, con lo mismo que él acababa de quitar. Ahora espera en su tarjeta, que dice por qué
                             and not exists (select 1 from banco_casados bc where bc.movimiento_id = mb.id and bc.deshecho_el is not null)))
              -- (C-F31: lo que una llamada anterior de la misma tanda ya miró no se mira otra vez)
              and (v_tf is null or (mb.fecha, mb.id) > (v_tf, v_tid))
            order by mb.fecha, mb.id loop
    c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
    continue when c->>'clase' <> 'comercio' or not (c ? 'clave');
    if v_esp then
      -- (C-F31) solo los de ESA clave, y lo que la pasada de siempre filtra antes de mirar, aquí dice por qué se queda
      continue when c->>'clave' is distinct from v_clave;
      v_por := case when m.posible_duplicado_de is not null then 'duplicado'
                    when exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
                         or exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null) then 'deshecho'
                    when coalesce(m.propuesta->>'motivo', 'sin_propuesta') = 'sin_propuesta' then 'sin_mirar'
                    when m.propuesta->>'motivo' <> 'sin_ticket' then 'otra'
                    when abs(m.monto) > cfg.solo_tope then 'tope' end;
    else
      select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.solo and bm.accion in ('gasto', 'personal');
      continue when not found;
      -- (cuarta vuelta) «QUE LO SIGUIENTE ENTRE SOLO» es lo que el banco trajo DESPUÉS de poner la regla: lo que ya esperaba en la
      -- Bandeja se propone con lo recordado, no entra solo (antes entraba en la siguiente pasada, sin su «Así es»). Lo que ya
      -- esperaba entra solo con el toque de Edgar (C-F31: ya_esperaban)
      continue when mem.solo_desde is not null and m.importado_el <= mem.solo_desde;
      v_por := null;
    end if;
    -- (lo mismo en las dos: ni lo que sale hacia un prestamista —es la cuota de un préstamo—; ni lo que va a una obra —se
    -- propone—; ni lo que el banco describe distinto de cuando se puso la regla —el permiso de una ciudad cuya regla es de la luz—)
    v_por := coalesce(v_por,
               case when fn_bandeja_prestamista(m.desc_norm) is not null then 'prestamista'
                    when mem.datos ? 'obra'
                         or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria')
                      then 'obra'
                    when not fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                                     mem.sugerida, m.desc_norm)
                      then 'describe' end);
    if v_por is not null then
      if v_esp then
        v_qued := v_qued || jsonb_build_object('movimiento_id', m.id, 'por', v_por, 'por_que', case v_por
                    when 'duplicado' then 'Se parece a otro movimiento: dime primero si es el mismo.'
                    when 'deshecho' then 'Ya estuvo en el libro y se deshizo: contéstalo en su tarjeta.'
                    when 'sin_mirar' then 'El banco todavía no lo ha mirado: toca «Casar otra vez» y vuelve a aplicarla.'
                    when 'otra' then 'Para este el banco tiene otra explicación (su recibo, un traspaso…): míralo en su tarjeta.'
                    when 'tope' then format('Pasa de %s, lo más que entra solo: contéstalo en su tarjeta.', fn_bandeja_usd(cfg.solo_tope))
                    when 'prestamista' then 'El banco dice que va a un prestamista: es la cuota de un préstamo, no un gasto entero.'
                    when 'obra' then 'Va a una obra, y a cuál fue no lo sabe una regla.'
                    else 'El banco lo describe distinto de cuando me lo dijiste: puede ser otra cosa. Míralo en su tarjeta.' end);
        v_uf := m.fecha;
        v_uid := m.id;
      end if;
      continue;
    end if;
    if v_k > 0 and (clock_timestamp() > v_fin or (v_max is not null and v_k >= v_max)) then
      v_comp := false;
      exit;
    end if;
    v_k := v_k + 1;
    -- (23-dic, revisión) CADA CARGO VA APARTE (como arriba): el que falla no escribe nada, queda anotado y la pasada sigue
    begin
      r := fn_bandeja_hacer(m.id, mem.accion, mem.datos - 'obra',
                            case when v_esp then jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda, 'ya_esperaban', true,
                                                                    'corrio', coalesce(p->>'corrio', 'pantalla'))
                                 else jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')) end);
    exception when others then
      if sqlstate like '57%' then
        raise;
      end if;
      v_fall := v_fall || jsonb_build_object('movimiento_id', m.id, 'fecha', m.fecha, 'monto', m.monto, 'descripcion', m.descripcion,
                                             'error', sqlstate || ': ' || left(sqlerrm, 300));
      if v_esp then
        v_uf := m.fecha;
        v_uid := m.id;
        v_qued := v_qued || jsonb_build_object('movimiento_id', m.id, 'por', 'fallo',
                                               'por_que', 'No se pudo registrar ahora: sigue en la Bandeja, contéstalo en su tarjeta.');
      end if;
      continue;
    end;
    if v_esp then
      v_uf := m.fecha;
      v_uid := m.id;
    end if;
    if coalesce((r->>'hecho')::boolean, false) then
      v_reg := v_reg || jsonb_build_object('hecho_id', r->>'hecho_id', 'movimiento_id', m.id, 'fecha', m.fecha, 'monto', m.monto,
                                           'descripcion', m.descripcion, 'texto', r->>'texto');
      v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
      v_ia_ig := v_ia_ig || coalesce(r->'propuestas_ia_iguales', '[]'::jsonb);
      v_monto := v_monto + m.monto;
    else
      v_no := v_no + 1;
      if v_esp then
        -- (la puerta del banco, hoy y sin motivo, lo frena: se queda, con lo que dijo en llano; su porqué se escribe en su tarjeta)
        v_qued := v_qued || jsonb_strip_nulls(jsonb_build_object('movimiento_id', m.id, 'por', 'puerta',
                    'por_que', coalesce(nullif(r->>'por_que', ''), 'No se registró: sigue en la Bandeja.'), 'pide_motivo', r->'pide_motivo'));
      end if;
    end if;
  end loop;
  if v_esp then
    return jsonb_strip_nulls(jsonb_build_object(
      'clave', v_clave, 'nombre', mem.nombre, 'tanda', v_tanda, 'encendido', true, 'registrados', v_reg, 'hechos', jsonb_array_length(v_reg),
      'monto', v_monto, 'quedan', v_qued, 'no', v_no, 'completo', v_comp,
      'sigue', case when not v_comp then jsonb_build_object('f', v_uf, 'id', v_uid) end,
      'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'propuestas_ia_iguales', nullif(v_ia_ig, '[]'::jsonb),
      'fallidas', nullif(v_fall, '[]'::jsonb)));
  end if;
  return jsonb_strip_nulls(jsonb_build_object('encendido', true, 'registrados', v_reg, 'esperan', 0, 'no', v_no, 'completo', v_comp,
                                              'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'recibos', v_rec, 'cobradas', v_cob,
                                              'unidos', nullif(v_uni, '[]'::jsonb), 'fallidas', nullif(v_fall, '[]'::jsonb)));
end $$;
revoke execute on function public.fn_bandeja_solo(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_solo(jsonb) to authenticated;
comment on function public.fn_bandeja_solo(jsonb) is 'c17: LA RUTINA QUE REGISTRA SOLA (una regla de Edgar, no la IA): primero mira si llegó el recibo de algún cargo que ya estaba registrado (no cambia ninguno: esperan arriba la respuesta de Edgar) y deja dicho en Proyectos lo que el libro ya cobró entero sin pasar por una tarjeta (fn_bandeja_cobradas: un pago en línea); después, los cargos de un comercio con regla «que entre solo» de algo personal o de un gasto que no lleva obra, descritos por el banco como cuando se puso la regla, hasta el tope, que c6 da por «sin ticket», sin sospecha de duplicado, nunca deshechos, y que la puerta de c6 hoy no frena. Nunca un depósito, un Zelle, un cheque, el cajero, la nómina, un traspaso ni un costo de obra. Corta por reloj (3 s de fábrica). (C-F31) Con {clave, ya_esperaban: true}, el toque de Edgar en una regla «que entre solo»: lo mismo, para TODOS los cargos pendientes de esa clave, también lo que ya esperaba cuando se puso la regla; cada uno como una decisión suya de grupo (una tanda, que se deshace entera); lo que no entra dice por qué (quedan); corta por reloj y dice «sigue» (desde dónde: tras). (Cierre de la revisión del 23-dic) Lo que se registró y se deshizo, en la Bandeja o en Banco, no vuelve a entrar solo: tampoco por la regla de un comercio (se pregunta, y su tarjeta dice por qué); y tras unir sola un gasto a su cargo ya registrado, los otros cargos pendientes que nombraban ese gasto se miran otra vez.';

-- LA TAREA SIN PANTALLA (pg_cron, o el SQL Editor; sin API): corre la
-- rutina EN NOMBRE DEL DUEÑO que encendió lo de solo (el mecanismo de c10,
-- copiado) y cierra por la puerta de c8 las propuestas de la IA que lo
-- registrado deja abiertas. NUNCA FALLA HACIA FUERA: lo que pase queda en
-- bandeja_config.solo_ultimo y lo dice el control.
-- (9-dic, revisión) CON «ENTRA SOLO» APAGADO ya no sale sin hacer nada: no
-- registra ningún cargo, pero deja dicho en Proyectos lo que el libro ya
-- cobró entero (fn_bandeja_cobradas, en nombre del dueño; 5 s). Devuelve
-- {encendido: false} si no había nada que marcar (como antes) y
-- {encendido: false, cobradas: n} si marcó; solo_ultimo no cuenta una
-- corrida que no hubo: solo guarda el rastro de lo marcado (lo escribe
-- fn_bandeja_cobradas) y, si eso falló, su error. Encendido, solo_ultimo
-- conserva ese rastro (cobradas) de una corrida a otra.
-- (9-dic, segunda revisión) ENCENDIDO, si lo de las cobradas falla DENTRO de
-- fn_bandeja_solo (que no falla hacia fuera: lo devuelve en cobradas.error),
-- ese fallo queda también en solo_ultimo.error («lo cobrado: …») y lo dice
-- el control 80: antes la tarea lo perdía. Y solo_ultimo se reescribe con la
-- fila TOMADA («for update»): no pisa el rastro que otra pasada acaba de
-- escribir.
create or replace function public.fn_bandeja_solo_programado() returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  cfg      bandeja_config;
  v_dueno  uuid;
  v_claims text;
  v_sub    text;
  v_res    jsonb;
  v_cerr   int := 0;
  v_err    text;
  v_ult    jsonb;
  i        text;
begin
  if not fn_desde_editor() then
    raise exception using errcode = '42501',
      message = 'La tarea que registra sola la dispara pg_cron (o el SQL Editor); la app llama a fn_bandeja_solo.';
  end if;
  select * into cfg from bandeja_config where id = 1;
  begin
    select p.id into v_dueno
      from perfiles p
     where p.rol = 'dueno' and coalesce(p.activo, true)
     order by (p.id is not distinct from cfg.solo_por) desc, p.creado, p.id
     limit 1;
    if v_dueno is null then
      raise exception using errcode = '42501', message = 'no hay un dueño activo en cuyo nombre registrar';
    end if;
    v_claims := current_setting('request.jwt.claims', true);
    v_sub    := current_setting('request.jwt.claim.sub', true);
    perform set_config('request.jwt.claims', jsonb_build_object('sub', v_dueno, 'role', 'authenticated', 'bandeja_solo', true)::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    if not es_dueno() then
      raise exception using errcode = '42501', message = 'el dueño en cuyo nombre se registra ya no es el dueño';
    end if;
    -- (9-dic, revisión) CON LO DE «ENTRA SOLO» APAGADO no se registra nada, pero lo que el libro ya cobró entero se deja dicho
    -- igual en Proyectos (fn_bandeja_cobradas: no registra nada en el libro): antes la tarea salía aquí sin hacer nada, y lo de
    -- un pago en línea esperaba a que Edgar abriera la Bandeja con su código
    if coalesce(cfg.solo, false) then
      v_res := fn_bandeja_solo(jsonb_build_object('ms', 20000, 'corrio', 'rutina'));
    else
      v_res := jsonb_build_object('cobradas', fn_bandeja_cobradas(jsonb_build_object('ms', 5000, 'corrio', 'rutina')));
    end if;
    if to_regprocedure('public.fn_contador_rechazar(uuid,uuid,text)') is not null then
      for i in select jsonb_array_elements_text(coalesce(v_res->'propuestas_ia', '[]'::jsonb)) loop
        begin
          execute 'select public.fn_contador_rechazar($1, $2, $3)'
            using i::uuid, v_dueno, 'Lo registró una regla de Edgar en la Bandeja (entró solo)';
          v_cerr := v_cerr + 1;
        exception when others then
          null;  -- sigue abierta: la pantalla la cierra al abrir la Bandeja
        end;
      end loop;
    end if;
    perform set_config('request.jwt.claims', coalesce(v_claims, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  exception when others then
    v_err := sqlstate || ': ' || sqlerrm;
    v_res := null;
    v_cerr := 0;
  end;
  -- (segunda revisión) encendido, el fallo de lo cobrado viene en cobradas.error: también va a solo_ultimo.error (control 80)
  if v_err is null and nullif(v_res->'cobradas'->>'error', '') is not null then
    v_err := 'lo cobrado: no se pudo dejar dicho en las obras lo que el libro ya cobró (' || (v_res->'cobradas'->>'error')
             || '). Lo demás de la corrida sí se hizo';
  end if;
  -- (el rastro de lo que la rutina dejó dicho en Proyectos lo escribe fn_bandeja_cobradas en solo_ultimo → cobradas: se conserva;
  -- segunda revisión: con la fila TOMADA, para no pisar el de otra pasada)
  select * into cfg from bandeja_config where id = 1 for update;
  if not coalesce(cfg.solo, false) then
    -- apagado: solo_ultimo no cuenta una corrida que no hubo; solo se anota (o se quita) el fallo de lo de las cobradas
    if v_err is not null or cfg.solo_ultimo ? 'error' then
      perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
      update bandeja_config
         set solo_ultimo = case when v_err is not null
                                then coalesce(solo_ultimo, '{}'::jsonb) || jsonb_build_object('el', clock_timestamp(), 'error', left(v_err, 600))
                                else solo_ultimo - 'error' end
       where id = 1;
      perform set_config('mx_bandeja.escribe', '', true);
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
             'encendido', false,
             'cobradas', nullif(coalesce(jsonb_array_length(v_res->'cobradas'->'marcadas'), 0)
                                + coalesce(jsonb_array_length(v_res->'cobradas'->'hitos'), 0), 0),
             'error', left(v_err, 600)));
  end if;
  v_ult := jsonb_strip_nulls(jsonb_build_object(
    'el', clock_timestamp(), 'registrados', coalesce(jsonb_array_length(v_res->'registrados'), 0),
    'monto', (select coalesce(sum((x->>'monto')::numeric), 0) from jsonb_array_elements(coalesce(v_res->'registrados', '[]'::jsonb)) x),
    'esperan', coalesce((v_res->>'esperan')::int, 0), 'no', coalesce((v_res->>'no')::int, 0),
    -- (23-dic, C-F44) los gastos de Operaciones que unió a su cargo ya registrado (no mueven el libro)
    'unidos', nullif(coalesce(jsonb_array_length(case when jsonb_typeof(v_res->'unidos') = 'array' then v_res->'unidos' end), 0), 0),
    'recibos', nullif(coalesce((v_res->'recibos'->>'esperan')::int, 0), 0),
    'completo', coalesce((v_res->>'completo')::boolean, v_err is null), 'ia_cerradas', v_cerr, 'error', left(v_err, 600),
    -- (23-dic, revisión) LO QUE ESTA CORRIDA NO PUDO REGISTRAR (cada cargo va aparte: los demás entraron): cuál y por qué, los
    -- 20 primeros. Se reescribe en cada corrida (no se acumula). Lo dicen el control 80 y la Bandeja mientras sigan esperando
    'fallidas', (select jsonb_agg(t.e order by t.n)
                   from jsonb_array_elements(case when jsonb_typeof(v_res->'fallidas') = 'array' then v_res->'fallidas' else '[]'::jsonb end)
                          with ordinality as t(e, n)
                  where t.n <= 20),
    'cobradas', case when jsonb_typeof(cfg.solo_ultimo->'cobradas') = 'array' then cfg.solo_ultimo->'cobradas' end,
    -- (18-dic, C-F38, revisión) y el rastro de las facturas desmarcadas (fn_bandeja_factura_desmarcar): TAMBIÉN se conserva. Esta
    -- reescritura se quedaba solo con «cobradas», y con «entra solo» encendido la primera corrida de la rutina borraba quién
    -- desmarcó qué, cuándo, por qué y cómo estaba
    'desmarcadas', case when jsonb_typeof(cfg.solo_ultimo->'desmarcadas') = 'array' then cfg.solo_ultimo->'desmarcadas' end));
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config set solo_ultimo = v_ult where id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  return (v_ult - 'cobradas' - 'desmarcadas' - 'fallidas') || jsonb_strip_nulls(jsonb_build_object(
           'fallidas', jsonb_array_length(case when jsonb_typeof(v_ult->'fallidas') = 'array' then v_ult->'fallidas' end),
           'encendido', true,
           'cobradas', nullif(coalesce(jsonb_array_length(v_res->'cobradas'->'marcadas'), 0)
                              + coalesce(jsonb_array_length(v_res->'cobradas'->'hitos'), 0), 0)));
end $$;
revoke execute on function public.fn_bandeja_solo_programado() from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_solo_programado() is 'c17: la tarea de madrugada y de la tarde (pg_cron, o el SQL Editor; sin API): corre fn_bandeja_solo (20 s) en nombre del dueño que lo encendió, cierra por la puerta de c8 las propuestas de la IA que deja abiertas y deja en bandeja_config.solo_ultimo lo que pasó. Con «entra solo» apagado no registra nada: solo deja dicho en Proyectos lo que el libro ya cobró entero (fn_bandeja_cobradas). Nunca falla hacia fuera.';

-- Las dos tareas, solo donde hay pg_cron (producción): a las 11:18 UTC
-- (después de Plaid, 11:00, y del jornal de c10, 11:12; antes de la IA de
-- c8, 11:25: así la IA no gasta en proponer para lo que ya entró solo) y a
-- las 20:54 UTC (después del jornal, 20:50; antes de la IA, 21:00).
do $$
begin
  if exists (select 1 from pg_namespace where nspname = 'cron') then
    perform cron.unschedule(j.jobid) from cron.job j where j.jobname in ('mxp-bandeja-solo-manana', 'mxp-bandeja-solo-tarde');
    perform cron.schedule('mxp-bandeja-solo-manana', '18 11 * * *', 'select public.fn_bandeja_solo_programado()');
    perform cron.schedule('mxp-bandeja-solo-tarde', '54 20 * * *', 'select public.fn_bandeja_solo_programado()');
  end if;
end $$;


-- ---------------------------------------------------------------------
-- 13. «DÍMELO CON TUS PALABRAS»: lo que llama la función de borde
--     «contador» (acción «dimelo»), conectada como postgres (la guarda de
--     c8: fn_contador_exigir; nada de esto está en la API), y lo que hace
--     el dueño con la propuesta (aprobar, rechazar: por la API).
-- ---------------------------------------------------------------------
-- LA MÁSCARA de lo que escribe Edgar (y de lo que escribió el banco) antes
-- de ir a la IA y de guardarse: la de c8 (fn_contador_sin_datos: correos,
-- teléfonos de diez dígitos, números de ocho o más) y, además, lo que una
-- caja de texto LIBRE puede traer y c8 no tapa:
--   · lo que va DETRÁS de la palabra que dice lo que es (cuenta, cta, acct,
--     account, routing, aba, iban, tarjeta, card, ssn, itin, ein, tin,
--     seguro social, licencia, pasaporte): aunque sea corto o lleve guiones
--     («la cuenta 1234-5678-90», «ACCT 123456»). Con cinco cifras o más: «va
--     a la cuenta 5100» es una cuenta del plan, no la del banco;
--   · una tarjeta escrita en grupos (4-4-4-4, o 4-6-5), con espacio, guion
--     o punto (o en renglones: un salto de línea vale como un espacio);
--   · un SSN o un ITIN (3-2-4) con guion, espacio o punto, aunque vaya
--     pegado a su etiqueta («SSN123-45-6789»); un EIN (2-7) con guion o
--     espacio;
--   · un teléfono de siete dígitos con guion o punto (555-0142), o con un
--     espacio o todo seguido si va detrás de «tel», «cel» o «llama»
--     («tel 5550142»). Un espacio suelto no:
--     «la factura 103 2640.80» son un número de factura y su monto, y
--     tapados la IA perdía los dos;
--   · y antes de nada, los guiones que no son el del teclado (pegados de un
--     correo o de un PDF: ‑ – —) se leen como «-».
-- (Cuarta vuelta) Y LO QUE TODAVÍA PASABA ENTERO, también con «cel» o «tel»
-- delante:
--   · antes de nada, los espacios de no separación, los saltos de línea y
--     los espacios repetidos son UN espacio (también en lo que escribió el
--     banco: un teléfono o un correo partidos por un salto de línea o por dos
--     espacios pasaban);
--   · detrás de la palabra que dice que es un teléfono (tel, cel, móvil,
--     whatsapp, llama…), cualquier tira de cifras y separadores con siete
--     cifras o más («su cel 30 55 55 01 42»);
--   · un teléfono de diez cifras escrito 3 + 7 («305-5550142», «305
--     5550142»), con espacios alrededor del guion («305 - 555 - 0142») o con
--     barras («305/555/0142»);
--   · un teléfono internacional («+52 55 1234 5678», «+53 5 2345678»);
--   · la cuenta con el banco en medio o con otra palabra («mi cuenta de
--     chase 1234567», «CHK 1234567», «SAV XXXXX1234567»);
--   · la licencia de conducir de Florida (una letra y doce cifras en grupos:
--     «P123-456-78-901-0»), con la palabra o sin ella.
-- No tapa el número de una tienda (#6341), una fecha (11/05, 2026-11-05),
-- un monto ($1,234.56), el número de un cheque (1043), un código postal
-- (33130-1234), una dirección («1234 SW 107 Ave apto 305») ni los cuatro
-- últimos de una tarjeta. La de c8 no se toca (la ráfaga sigue igual): esta
-- la envuelve, solo para el «Dímelo».
create or replace function public.fn_bandeja_sin_datos(p text) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  v text := p;
begin
  if v is null then
    return null;
  end if;
  -- (un hash o un uuid enteros no son un dato de nadie: los deja la máscara de c8, y aquí tampoco se tocan)
  if (v ~* '^([0-9a-f]{32}|[0-9a-f]{40}|[0-9a-f]{64})$' and v ~* '[a-f]')
     or v ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return fn_contador_sin_datos(v);
  end if;
  v := translate(v, U&'\2010\2011\2012\2013\2014\2015\2212', '-------');
  -- (quinta vuelta) lo que no se ve y parte un número pegado de WhatsApp (los espacios de ancho cero) se quita, y las cifras anchas
  -- (０-９) pasan a las de siempre: con ellos en medio, un teléfono salía entero aunque llevara «cel» delante.
  -- translate() empareja por PUESTO: las diez cifras anchas van primero (pasan a 0-9) y lo que no se ve va detrás, sin pareja, para
  -- que se BORRE (puesto delante, se volvía cifras: «1103» + ancho cero salía «11030»). La unión de los emojis (U+200D) solo se
  -- quita pegada a una cifra: en medio de un emoji compuesto (🤷‍♂️) se queda
  v := translate(v, U&'\FF10\FF11\FF12\FF13\FF14\FF15\FF16\FF17\FF18\FF19\200B\200C\2060\FEFF', '0123456789');
  v := regexp_replace(v, U&'([0-9])\200D+|\200D+(?=[0-9])', '\1', 'g');
  -- (cuarta vuelta) los espacios de no separación, los saltos de línea y los espacios repetidos, a UN espacio
  v := regexp_replace(translate(v, U&'\00A0\2007\202F', '   '), '\s+', ' ', 'g');
  -- un correo partido junto a su arroba (por un espacio, o por el salto de línea que acaba de volverse espacio)
  v := regexp_replace(v, '[A-Za-z0-9._%+-]+(?: @ ?|@ )[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}\M', '[correo]', 'g');
  v := regexp_replace(v, '(\m(?:cuenta|cta|acct|account|routing|aba|iban|tarjeta|card|ssn|itin|ein|tin|seguro social|social security|licencia|license|pasaporte|passport)\M(?:\s+(?:n[uú]mero|num|no|n[º°]))?[\s#:.]*)([A-Z]{0,2}[0-9][0-9 .-]{3,}[0-9])\M', '\1[número]', 'gi');
  -- (cuarta vuelta) la cuenta con el banco en medio, y las otras palabras de una cuenta («mi cuenta de chase 1234567», «CHK …», «SAV XXXXX…»)
  v := regexp_replace(v, '(\m(?:cuenta|cta|acct|account|checking|chk|savings|sav|cheques|ahorros?)\M(?:\s+(?:de|del|en)\s+\w+){0,2}[\s#:.]*(?:x+)?)([0-9][0-9 .-]{3,}[0-9])\M', '\1[número]', 'gi');
  -- detrás de la palabra que dice que es un teléfono: cualquier tira de cifras y separadores con siete cifras o más
  -- (quinta vuelta: «tlf» y «telf» también; y un monto con sus dos decimales no es un teléfono: «compré un cel 1199.00 con la tarjeta»)
  v := regexp_replace(v, '(\m(?:tel|telf|tlf|tel[eé]fono|cel|celular|m[oó]vil|phone|whatsapp|wsp|llama|ll[aá]mame|llamar)\M[\s#:.]*(?:(?:al|es|de \w+)\s+)?)(?![0-9]{1,6}[.,][0-9]{2}(?![0-9]|[.,-][0-9]))\+?[0-9(][0-9 ()./+-]{5,}[0-9]', '\1[teléfono]', 'gi');
  -- diez cifras en 3 + 7 («305-5550142», «305 5550142»); 3-3-4 con espacios alrededor del guion, o con barra; y el internacional
  v := regexp_replace(v, '\m\(?[0-9]{3}\)?[ ./-]{1,3}[0-9]{7}\M', '[teléfono]', 'g');
  v := regexp_replace(v, '\m\(?[0-9]{3}\)?\s*[-/]\s*[0-9]{3}\s*[-/]\s*[0-9]{4}\M', '[teléfono]', 'g');
  -- (quinta vuelta) el internacional: el «+» no va pegado a una cifra y detrás lleva de 8 a 15 cifras (pegado a una letra, a una
  -- coma o a un punto sí es un teléfono: «x+52 1 55 1234 5678», «,+52 55 1234 5678»). Antes tapaba cualquier «+» pegado a tres cifras: las SUMAS que Edgar escribe («paga la 1103+1104», «son
  -- 2640.80+1450.75», «2.99 %+0.30») perdían su segunda mitad camino de la IA
  v := regexp_replace(v, '(^|[^0-9])\+(?=(?:[ .-]?[0-9]){8,15}(?![0-9]))[0-9]{1,3}(?:[ .-]?[0-9]{1,4}){2,5}\M', '\1[teléfono]', 'g');
  -- la licencia de conducir de Florida (una letra y doce cifras en grupos), con su palabra o sin ella
  v := regexp_replace(v, '\m[A-Z][0-9]{3}-[0-9]{3}-[0-9]{2}-[0-9]{3}-[0-9]\M', '[número]', 'gi');
  v := regexp_replace(v, '\m[0-9]{4}([\s.-][0-9]{4}){3}\M', '[número]', 'g');
  v := regexp_replace(v, '\m[0-9]{4}[\s.-][0-9]{6}[\s.-][0-9]{5}\M', '[número]', 'g');
  v := regexp_replace(v, '(^|[^0-9])[0-9]{3}[-.\s][0-9]{2}[-.\s][0-9]{4}(?![0-9])', '\1[número]', 'g');
  v := regexp_replace(v, '\m[0-9]{2}[-\s][0-9]{7}\M', '[número]', 'g');
  v := fn_contador_sin_datos(v);
  v := regexp_replace(v, '(\m(?:tel|tel[eé]fono|cel|celular|m[oó]vil|phone|llama|ll[aá]mame|llamar)\M[\s#:.]*(?:al\s+)?)[0-9]{3} ?[0-9]{4}\M(?![.,][0-9])', '\1[teléfono]', 'gi');
  return regexp_replace(v, '\m[0-9]{3}[.-][0-9]{4}\M(?![.,][0-9])', '[teléfono]', 'g');
end $$;
revoke execute on function public.fn_bandeja_sin_datos(text) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_sin_datos(text) is 'c17: la máscara del «Dímelo»: la de c8 (correos, teléfonos, números largos) y además lo que va detrás de la palabra que dice lo que es (cuenta, tarjeta, ssn…), una tarjeta en grupos, un SSN o ITIN, un EIN y un teléfono de siete dígitos. Solo desde la función de borde.';

create or replace function public.fn_bandeja_sin_datos_jsonb(p jsonb) returns jsonb
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  v jsonb;
begin
  if p is null then
    return null;
  end if;
  if jsonb_typeof(p) = 'object' then
    -- (el sello, la huella de una opción y los identificadores de la base —el de una obra es su nombre corto con cuatro letras:
    -- «casa-742-1234» no es un teléfono— van enteros por su nombre: son llaves, y tapadas la IA devolvería una que no existe)
    select coalesce(jsonb_object_agg(e.key, case when e.key in ('prompt_version', 'prefijo_hash', 'reglas_version', 'huella')
                                                      or (e.key ~ '(^|_)id$' and jsonb_typeof(e.value) in ('string', 'number', 'null'))
                                                 then e.value
                                                 else fn_bandeja_sin_datos_jsonb(e.value) end), '{}'::jsonb)
      into v
      from jsonb_each(p) e;
    return v;
  elsif jsonb_typeof(p) = 'array' then
    select coalesce(jsonb_agg(fn_bandeja_sin_datos_jsonb(x.v) order by x.n), '[]'::jsonb) into v
      from jsonb_array_elements(p) with ordinality as x(v, n);
    return v;
  elsif jsonb_typeof(p) = 'string' then
    return to_jsonb(fn_bandeja_sin_datos(p #>> '{}'));
  end if;
  return p;
end $$;
revoke execute on function public.fn_bandeja_sin_datos_jsonb(jsonb) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_sin_datos_jsonb(jsonb) is 'c17: fn_bandeja_sin_datos en todo un árbol JSON (cada texto, tapado; el sello de la trazabilidad, la huella de una opción y los identificadores de la base, enteros). Solo desde la función de borde.';

-- (23-dic-2026, C-F45) ¿LA FRASE DE EDGAR DICE QUE EL DINERO ES SUYO? Para el
-- «Dímelo» de un depósito (fn_bandeja_dimelo_guardar): «si» (lo dice claro:
-- «es mío», «es personal», «no es de la empresa», con faltas), «duda» (habla
-- de lo suyo sin decirlo claro) o nulo (no habla de eso). Es ESTRICTA a
-- propósito: un «sí» de más dejaría lista como suya una propuesta que no lo
-- es; con «duda» solo se pregunta. No lee nada de la base.
-- (Revisión del 23-dic) Antes daba «si» a todo lo que hablara de lo suyo y no
-- llevara una de las palabras contadas que dudan: «dudo que sea mío», «tal
-- vez es mío», «lo mandó Mía», «personal de campo» o «no es de la empresa,
-- es de mi hermano» pasaban. Ahora es al revés, por LISTA CORTA. Da «si»
-- solo si (1) lo dice de frente —«mío» detrás de «es», al empezar o detrás
-- de su dinero; «mía» detrás de su renta o de su casa; «personal» que no sea
-- la plantilla («personal de…»); «es mi dinero»; o «no es de la empresa» al
-- final— y (2) TODAS las palabras de la frase son de la lista (lo suyo,
-- «es», la renta, la casa, el inquilino, el mes…). Una pregunta (con el
-- signo donde sea), una negación, otra persona y cualquier palabra de fuera
-- de la lista dan «duda»; el nombre Mía (con mayúscula en medio de la frase,
-- o detrás de «de», «señora», «lo mandó»…) no cuenta como «mía». Una frase
-- clara con una palabra de más cuesta un toque; nunca un «sí» de más.
-- (24-dic, segunda revisión) Y LO QUE HUELE A SU VIDA SIN DECIR «MÍO»: la
-- renta o el inquilino («rent», «tenant»), su casa, su carro, su familia, su
-- plata, «mine», «my money», «not company money», «no es de mi negocio» o
-- «pesonal» daban nulo, y si la IA contestaba «otro ingreso» quedaba lista a
-- un toque como ganancia de la empresa. Ahora son «duda» (se pregunta con
-- botones). No lo son la renta de un equipo que paga un cliente («pagó la
-- renta del generador»), la «casa club», ni una frase que habla de un
-- trabajo («mi hermano me pagó la factura de su panel»).
create or replace function public.fn_bandeja_frase_mia(p_frase text) returns text
language sql
immutable
set search_path = public, pg_temp
as $f$
  with o as (select regexp_replace(coalesce(p_frase, ''), '([a-záéíóúüñ,;:][[:space:]]+)M[ií]a(?![[:alpha:]áéíóúüñ])', '\1zznombre', 'g') as f),
       n as (select ' ' || btrim(regexp_replace(regexp_replace(regexp_replace(translate(lower(f), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunaeiouun'),
                                                                              '[?¿]+', ' ? ', 'g'), '[,;:.!¡]+', ' , ', 'g'), '[^a-z0-9?,]+', ' ', 'g')) || ' ' as t
               from o),
       s as (select regexp_replace(regexp_replace(t, ' o sea(?= )', '', 'g'),
                                   ' no (es |son |era |eran |fue |fueron )?(de la|del) (e[mn]presa|negocio|compan[iy]a)(?= )', ' #', 'g') as u
               from n),
       -- (24-dic) lo que huele a su vida, quitado lo que es del negocio (el equipo que se renta, la casa club)
       h as (select regexp_replace(regexp_replace(t,
                      ' (rentas?|alquiler|arriendo|rent|rental)( (de|del|of|for|the|a|el|la|los|las|un|una|unos|unas))* (equipos?|equipment|maquinas?|maquinaria|generador(es)?|generators?|lifts?|scissor|boom|escaleras?|ladders?|andamios?|scaffold(ing)?|herramientas?|tools?|excavadoras?|excavator|zanjadoras?|trencher|bobcat|skid|gruas?|crane|bucket|montacargas|forklift|canasta|plataforma|van|dumpster|contenedor|bano)(?= )',
                      ' ', 'g'),
                      ' ((equipment|tool|lift|generator|scissor lift) (rent|rentals?)|mi casa (club|modelo))(?= )', ' ', 'g') as z from n),
       q as (select z ~ ' (rentas?|alquiler|arriendo|rent|rental|mine|my (own )?(money|cash)|my own|belongs to me|mis? (plata|platita|lana|feria|ahorros?|bolsillo|sueldo)|pe(so|rs|ro|ros)?nn?al(es)?|person(la|l)|perosnal|persoanl) '
                    or z ~ ' not (from |for |of )?(the |a |my )?(company|business) '
                    or z ~ ' (que ver con|aparte de|aparte del) ((la|el|mi) )?(empresa|negocio|compania) '
                    or z ~ ' no (es |son |era |eran |fue |fueron )?de (mi|nuestr[oa]) (e[mn]presa|negocio|compan[iy]a) '
                    or (z ~ (' (inquilin[oa]s?|tenants?|mi (casa|casita|carro|carrito|troca|camioneta|coche|moto|mama|mami|papa|papi|hermano|hermana|esposa|esposo|mujer|marido|hijo|hija'
                             || '|suegro|suegra|cunado|cunada|primo|prima|tio|tia|abuelo|abuela|novia|novio|compadre|comadre|familia)'
                             || '|my (house|home|car|truck|mom|mother|dad|father|brother|sister|wife|husband|son|daughter|family|cousin|uncle|aunt)) ')
                        and z !~ (' (facturas?|invoices?|obras?|trabajos?|trabajito|jobs?|panel(es)?|rough|trim|cable|cableado|instal[a-z]*|breakers?|lamparas?|ventilador(es)?|abanicos?'
                                  || '|proyectos?|clientes?|clients?|customers?|permisos?|permit|service call|upgrade|medidor|repar[a-z]*|change order) ')) as vida
               from h),
       k as (select regexp_replace(regexp_replace(u,
                      ' (de|con|para|a|al|sra|senora|srita|srta|senorita|dona|llama|llamo|nombre|mando|envio|pago|deposito|transfirio|dio|paso|dijo|puso|trajo|manda|envia|paga|deposita|zelle|fue|soy) m+i+a(?= )',
                      ' \1 zznombre', 'g'),
                      '^ m+i+a (?!(,|\?|#|es|son|no|y|o|la|el|los|las|esa|esta|ese|este|eso|esto|toda|todo|tambien|pero|que) |$)', ' zznombre ') as w
               from s),
       -- lo dicho de frente se marca con «@»: «personal» (no la plantilla), «mío» tras «es», al empezar o tras su dinero, y «mía» tras su renta o su casa
       a as (select w, regexp_replace(regexp_replace(w,
                      ' (es|son|,|#|ingresos?|dinero|asunto|tema|uso|algo|cosa|titulo|caracter|indole|tipo|regalo|m+i+o+s?|muy|todo|totalmente|si|pues|claro) (per[sz]+o?n+a?l+|pre[sz]onal)(?= (?!(de|del|en|a|al) ))',
                      ' \1 @', 'g'),
                      '^ (per[sz]+o?n+a?l+|pre[sz]onal)(?= (?!(de|del|en|a|al) ))', ' @') as x from k),
       b as (select w, regexp_replace(regexp_replace(regexp_replace(regexp_replace(x,
                      ' (es|son|,|#|@|sino|todo|todos|dinero|dinerito|ingresos?|trailer|home|local|terreno|departamento|apartamento|cuarto|si|pues|claro) m+i+o+s?(?= )',
                      ' \1 @', 'g'),
                      '^ m+i+o+s?(?= )', ' @'),
                      ' (rentas?|casas?|casita|propiedad|propiedades|lana|plata|feria|traila)( es| son)? m+i+a+s?(?= )', ' \1\2 @', 'g'),
                      ' (inquilin[oa]s?) m+i+(o+|a+)s?(?= )', ' \1', 'g') as x from a)
  select case
           when w !~ ' (m+i+(o+|a+)s?|per[sz]+o?n+a?l+(es|mente)?|pre[sz]onal(es)?|mi dinero|#) ' then case when q.vida then 'duda' end
           when x ~ ('^( (,|#|@|es|son|si|pues|claro|ok|okay|hola|gracias|favor|bueno|mira|oye|eh|ah|asi|exacto|correcto|tambien|(ja)+|sino'
                     || '|es[eao]s?|est[eao]s?|el|la|lo|los|las|un|una|unos|unas|de|del|a|al|en|por|mi|mis|me|todo|toda|todos|todas|muy|totalmente'
                     || '|dinero|dinerito|ingresos?|rentas?|casas?|casita|propiedad|propiedades|trailer|traila|mobile|home|park|local|terreno|departamento|apartamento|cuarto'
                     || '|inquilin[oa]s?|lana|plata|feria|ganancias?|asunto|tema|cosa|algo|uso|titulo|caracter|indole|tipo|regalo|mes|atras|zelle'
                     || '|enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|setiembre|octubre|noviembre|diciembre'
                     || '|mando|mandaron|manda|mandan|envio|envia|dio|da|llego|entro|cayo))* $')
            and (x ~ ' @ ' or x ~ '(^| es| son| ,| #) mi dinero ' or x ~ ' #( ,)* $')
           then 'si' else 'duda' end
    from b cross join q
$f$;
revoke execute on function public.fn_bandeja_frase_mia(text) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_frase_mia(text) is 'c17: (C-F45) ¿la frase de Edgar dice que el dinero es suyo? «si» (lo dice de frente y solo con palabras de una lista corta), «duda» (habla de lo suyo sin decirlo claro: una duda, una pregunta, una negación, otra persona, cualquier palabra de fuera de la lista; o huele a su vida sin decir «mío»: la renta, su casa, su carro, su familia, «mine») o nulo. No lee nada.';

-- EL CONTEXTO que se le da a la IA para UN movimiento y UNA frase de Edgar.
-- {config: {modelo, effort}, tope, fijo: {…}, ya_enseno, movimiento: {…},
-- facturas_por_cobrar, facturas_no_enviadas, facturas_fuera_del_libro,
-- parecidos_ya_resueltos, frase}. «fijo» es lo que NO cambia de un
-- movimiento a otro (va en el prefijo de las instrucciones y se cachea): las
-- categorías con su cuenta, las cuentas, las obras, las cuentas propias y
-- las tarjetas, los préstamos, la cuadrilla y los proveedores. «ya_enseno»
-- (lo que Edgar ya dijo de cada contraparte) NO va en lo fijo: lleva el
-- nombre que escribió el banco (un texto de fuera: es un DATO, va en el
-- mensaje) y cambia cada vez que se recuerda algo (en el prefijo, rompía el
-- caché justo en el uso normal). LAS FACTURAS POR COBRAR son las 40 que le
-- SIRVEN a este movimiento, no las 40 más recientes (la factura vieja de una
-- obra terminada, que es la que nadie sabe casar, quedaba fuera): primero la
-- que Edgar nombra en su frase (su número, su obra o su cliente), las de
-- saldo igual al depósito (o que lo superan en una comisión creíble si lo
-- deposita un procesador), las marcadas cobradas en Proyectos esos días y
-- las de la obra o el cliente que esa contraparte tiene recordado; después,
-- las más cercanas en fecha. «facturas_no_enviadas» dice cuántas quedaron
-- fuera. TODO sale tapado por la máscara (fn_bandeja_sin_datos: la de c8 y
-- más), también la frase. Con el tope del mes gastado, {bloqueado, motivo}:
-- ni un token.
create or replace function public.fn_bandeja_dimelo_contexto(p_movimiento uuid, p_dueno uuid, p_frase text) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg8     contador_config;
  cfg      bandeja_config;
  m        movimientos_banco;
  mem      bandeja_memoria;
  c        jsonb;
  c_ia     jsonb;
  pr       jsonb;
  v_c6     text;
  v_frase  text := nullif(btrim(regexp_replace(coalesce(p_frase, ''), '\s+', ' ', 'g')), '');
  v_fl     text;
  v_tope   jsonb;
  v_fijo   jsonb;
  v_mov    jsonb;
  v_fact   jsonb;
  v_env    jsonb;
  v_cli    text;
  v_od     jsonb;
  v_t      text;
  v_i      int;
  v_j      int;
  v_no     boolean;
  c_max    constant int := 40;
begin
  perform fn_contador_exigir();
  if p_dueno is null or not exists (select 1 from perfiles p where p.id = p_dueno and p.rol = 'dueno' and coalesce(p.activo, true)) then
    raise exception using errcode = '42501', message = 'La Bandeja la contesta solo Edgar (el dueño).';
  end if;
  cfg8 := fn_contador_cfg();
  select * into cfg from bandeja_config where id = 1;
  if not coalesce(cfg.dimelo, false) then
    raise exception using errcode = 'MX008', message = 'La caja «Dímelo con tus palabras» está apagada.';
  end if;
  if v_frase is null or length(v_frase) < 3 or length(v_frase) > 600 then
    raise exception using errcode = '22023', message = 'Escribe qué es en una frase (hasta 600 letras).';
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' then
    raise exception using errcode = 'MX008', message = 'Ese movimiento ya no está en la Bandeja.';
  end if;
  v_tope := fn_contador_tope();
  if coalesce((v_tope->>'bloqueado')::boolean, false) then
    return jsonb_build_object('bloqueado', true, 'motivo', v_tope->>'motivo', 'tope', v_tope);
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (el NOMBRE de la contraparte que se le da a la IA sale de la descripción YA TAPADA: el de un Zelle es a veces un correo, que
  -- c6 deja normalizado —«JPEREZ OBRAS EJEMPLO COM»— y la máscara de texto ya no reconoce)
  c_ia := fn_bandeja_contraparte(fn_contador_sin_datos_norm(m.desc_norm, m.descripcion, m.memo), m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (lo que la app ya sabe de ese dinero: lo deposita un prestamista, o lo manda el propio Edgar; y —cuarta vuelta— también de un
  -- CARGO: va a un prestamista, o sea que es la cuota de un préstamo. Antes eso solo lo sabía la tarjeta: a la IA no se le decía,
  -- y «es un gasto de Intereses» quedaba pendiente)
  pr := fn_bandeja_prestamista(m.desc_norm);
  v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa;
  v_fact := fn_bandeja_facturas();
  v_fl := lower(v_frase);
  v_cli := (select nullif(lower(btrim(p.cliente)), '') from proyectos p where p.id = mem.datos->>'proyecto_id');
  -- LAS FACTURAS QUE LE SIRVEN A ESTE MOVIMIENTO (un depósito), por orden de lo que pueden explicarlo
  select coalesce(jsonb_agg(z.f - 'monto' order by z.orden, z.dias, z.n) filter (where z.pos <= c_max), '[]'::jsonb) into v_env
    from (select y.*, row_number() over (order by y.orden, y.dias, y.n) as pos
            from (select t.f, t.n,
                         abs((t.f->>'fecha')::date - m.fecha) as dias,
                         case when length(coalesce(t.f->>'num', '')) >= 3 and position(lower(t.f->>'num') in v_fl) > 0 then 0
                              when length(coalesce(t.f->>'obra', '')) >= 4 and position(lower(t.f->>'obra') in v_fl) > 0 then 0
                              when length(coalesce(t.f->>'cliente', '')) >= 4 and position(lower(t.f->>'cliente') in v_fl) > 0 then 0
                              when (t.f->>'saldo')::numeric = m.monto or coalesce((t.f->>'retencion')::numeric, 0) = m.monto then 1
                              when c->>'clase' = 'procesador' and (t.f->>'saldo')::numeric > m.monto
                                   and (t.f->>'saldo')::numeric - m.monto <= round(0.035 * (t.f->>'saldo')::numeric + 0.30, 2) then 1
                              when mem.accion = 'cobro' and (t.f->>'proyecto_id' = mem.datos->>'proyecto_id'
                                                             or (v_cli is not null and lower(btrim(t.f->>'cliente')) = v_cli)) then 2
                              when coalesce((t.f->>'marcada')::boolean, false)
                                   and (t.f->>'cobrada_el' is null or (t.f->>'cobrada_el')::date between m.fecha - 12 and m.fecha + 3) then 3
                              else 5 end as orden
                    from jsonb_array_elements(v_fact) with ordinality as t(f, n)
                   where m.monto > 0) y) z;
  v_fijo := jsonb_build_object(
    'categorias', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                            'grupo', g->>'nombre', 'categoria', s->>'nombre', 'accion', s->>'accion', 'cuenta', s->>'cuenta',
                            'tipo', s->>'tipo', 'pide_obra', s->'obra')) order by gi, si), '[]'::jsonb)
                     from jsonb_array_elements(fn_bandeja_categorias()) with ordinality as a(g, gi)
                     cross join lateral jsonb_array_elements(a.g->'sub') with ordinality as b(s, si)),
    'cuentas', (select coalesce(jsonb_agg(jsonb_build_object('cuenta', k.codigo, 'nombre', k.nombre, 'obra', k.regla_obra) order by k.codigo), '[]'::jsonb)
                  from v_contador_cuentas vc join cuentas k on k.codigo = vc.codigo
                 -- (C-F30: y el material en bodega, la cuenta de esa categoría, que la validación ya admite)
                 where k.tipo in ('costo', 'gasto', 'otro_gasto') or k.codigo ~ '^15'
                       or k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega')),
    'obras', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('id', x.id, 'nombre', x.nombre, 'cliente', x.cliente, 'estado', x.estado))
                                        order by x.act desc, x.nombre), '[]'::jsonb)
                from (select p.id, p.nombre, p.cliente, p.estado, (p.estado in ('aprobado', 'ejecucion', 'pausa')) as act
                        from proyectos p
                       where p.estado in ('aprobado', 'ejecucion', 'pausa')
                          or exists (select 1 from jsonb_array_elements(v_fact) f where f->>'proyecto_id' = p.id)
                          or p.actualizado > now() - interval '400 days'
                       order by (p.estado in ('aprobado', 'ejecucion', 'pausa')) desc, p.actualizado desc nulls last
                       limit 80) x),
    'cuentas_propias', (select coalesce(jsonb_agg(jsonb_build_object(
                                 'cuenta', x->>'codigo', 'nombre', x->>'nombre',
                                 'tipo', case when (x->>'tarjeta')::boolean then 'tarjeta' else 'banco' end) order by x->>'codigo'), '[]'::jsonb)
                          from jsonb_array_elements(fn_bandeja_cuentas_propias()) x),
    'prestamos', (select coalesce(jsonb_agg(jsonb_build_object('prestamo_id', p.id, 'prestamista', p.prestamista) order by p.creado_el), '[]'::jsonb)
                    from prestamos p),
    'cuadrilla', case when to_regprocedure('public.fn_jornal_pago(jsonb)') is null then '[]'::jsonb
                      else (select coalesce(jsonb_agg(jsonb_build_object('usuario_id', p.id, 'nombre', p.nombre) order by p.nombre), '[]'::jsonb)
                              from perfiles p where p.rol <> 'dueno' and coalesce(p.activo, true)) end,
    'proveedores', case when to_regclass('public.proveedores') is null then '[]'::jsonb
                        else (select coalesce(jsonb_agg(jsonb_build_object('proveedor_id', x.id, 'nombre', x.nombre) order by x.nombre), '[]'::jsonb)
                                from (select pv.id, pv.nombre from proveedores pv where coalesce(pv.activo, true) order by pv.creado_el desc limit 60) x) end);
  -- (14-dic, C-F29) LA OBRA DEL DÍA, en un cargo solo si puede llevarla (fn_bandeja_obra_dia_no): si no, la IA no la recibe y no
  -- la pone (la hipoteca, un seguro, lo que se repite cada mes, lo personal…: la obra se pregunta). Y lo que c6 escribe de la obra
  -- de la visita («Obra propuesta: … (la obra con visita…).»), tampoco: sale de lo que dice el banco
  -- (14-dic, C-F30) ni la obra en la que el cargo no cabe (el tope de sensatez: fn_bandeja_obra_cabe), la del día o la de la visita
  -- (revisión: lo más estricto, como si fuera material —5100—: todavía no se sabe qué es, y la IA puede ponerlo como material en esa
  -- obra. Si es el pago a un subcontratista, sin la obra la IA la pide: Edgar la elige)
  v_od := fn_bandeja_obra_del_dia(coalesce(m.fecha_transaccion, m.fecha));
  v_t := m.propuesta->>'texto';
  if m.monto < 0 and (v_od is not null or position(' Obra propuesta: ' in coalesce(v_t, '')) > 0) then
    v_no := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c)) is not null;
    if v_no or (v_od is not null and fn_bandeja_obra_cabe(v_od->>'proyecto_id', m.monto, '5100') is not null) then
      v_od := null;
    end if;
    v_i := position(' Obra propuesta: ' in coalesce(v_t, ''));
    if v_i > 0 and (v_no or fn_bandeja_obra_cabe(m.propuesta->'obra'->>'proyecto_id', m.monto, '5100') is not null) then
      v_j := position(').' in substr(v_t, v_i));
      v_t := left(v_t, v_i - 1) || case when v_j > 0 then substr(v_t, v_i + v_j + 1) else '' end;
    end if;
  end if;
  v_mov := jsonb_strip_nulls(jsonb_build_object(
    'fecha', m.fecha, 'monto', m.monto, 'es', case when m.monto < 0 then 'dinero que salió' else 'dinero que entró' end,
    'descripcion', m.descripcion, 'memo', m.memo,
    'cuenta', m.cuenta, 'cuenta_nombre', (select k.nombre from cuentas k where k.codigo = m.cuenta), 'tipo_banco', m.tipo_banco,
    'contraparte', jsonb_build_object('clase', c->>'clase', 'nombre', c_ia->>'nombre'),
    'obra_del_dia', v_od - 'por',
    'prestamista', pr - 'cuenta' - 'por',
    'lo_manda_edgar', case when m.monto > 0 and v_c6 = 'aporte_edgar' then true end,
    -- (de un prestamista, lo que c6 dice del depósito —«estas facturas abiertas lo explican»— no se le pasa a la IA: empujaría a cobrarlo)
    'lo_que_dice_el_banco', case when pr->>'por' = 'linea' and m.monto > 0
                                 then format('Viene de la línea de crédito de %s, que está dada de alta: es dinero prestado (una deuda de '
                                             'la empresa), no el pago de un cliente.', pr->>'prestamista')
                                 when pr->>'por' = 'linea'
                                 then format('Este dinero salió hacia la línea de crédito de %s, que está dada de alta: es un pago de la '
                                             'línea (baja lo que se debe; la parte de intereses la dice su estado de cuenta), no un gasto '
                                             'entero. Se registra con la recomendación de su tarjeta.', pr->>'prestamista')
                                 -- (6b) de un prestamista que ya tiene algo dado de alta, escrito de otra forma
                                 when coalesce((pr->>'otra_forma')::boolean, false)
                                 then format('Este dinero %s %s, un prestamista que tiene %s en la app, pero el banco escribe este '
                                             'movimiento de otra forma y no se sabe de cuál es: no se registra desde aquí hasta que lo '
                                             'revise quien lleva la app. No es %s.',
                                             case when m.monto > 0 then 'lo deposita' else 'salió hacia' end, pr->>'prestamista',
                                             pr->>'tiene', case when m.monto > 0 then 'el pago de un cliente' else 'un gasto' end)
                                 when pr is not null and m.monto > 0
                                 then format('Lo deposita %s, un prestamista: es dinero de un préstamo (una deuda de la empresa), no el pago de '
                                             'un cliente.', pr->>'prestamista')
                                 when pr is not null and v_c6 <> 'cuota_prestamo'
                                 then format('Este dinero salió hacia %s, un prestamista: es la cuota de un préstamo (una parte baja la deuda y '
                                             'otra son intereses), no un gasto. %s', pr->>'prestamista',
                                             case when (pr->>'conocido')::boolean
                                                  then 'El préstamo está dado de alta, pero el banco lo escribe distinto de como quedó apuntado.'
                                                  else 'Ese préstamo todavía no está dado de alta en la app: hay que darlo de alta (una vez, con '
                                                       'su contrato) antes de poder repartir sus cuotas.' end)
                                 else left(fn_bandeja_llano(v_t), 500) end,
    'opciones_del_banco', (select nullif(jsonb_agg(jsonb_build_object('opcion', (n - 1)::int, 'texto', fn_bandeja_opcion_texto(o, m.monto, m.id),
                                                                      'huella', fn_bandeja_opcion_huella(o)) order by n), '[]'::jsonb)
                             from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'
                                                            else '[]'::jsonb end) with ordinality as t(o, n)
                            where o->>'llamar' = any (fn_bandeja_puertas())
                              -- (un depósito de un prestamista, o del propio Edgar: las opciones de c6 que lo cobran como el pago
                              -- de un cliente no se le ofrecen a la IA. Si lo es de verdad, lo dirá Edgar, y la base frena)
                              and not ((pr is not null or v_c6 = 'aporte_edgar') and o->>'llamar' = 'fn_banco_cobrar'))));
  return fn_bandeja_sin_datos_jsonb(jsonb_build_object(
    'bloqueado', false,
    'config', jsonb_build_object('modelo', cfg8.modelo, 'effort', cfg.dimelo_effort),
    'tope', v_tope,
    'fijo', v_fijo,
    'ya_enseno', (select coalesce(jsonb_agg(x.t order by x.t), '[]'::jsonb)
                    -- (sin el nombre que sale de un correo: lo demás de lo recordado —qué es, de qué obra— sí va)
                    from (select case when bm.privado then replace(bm.texto, bm.nombre, '[correo]') else bm.texto end as t
                            from bandeja_memoria bm where bm.activa order by bm.ultima_vez desc nulls last limit 60) x),
    'movimiento', v_mov,
    'facturas_por_cobrar', v_env,
    'facturas_no_enviadas', case when m.monto > 0 then greatest(jsonb_array_length(v_fact) - jsonb_array_length(v_env), 0) else 0 end,
    'facturas_fuera_del_libro', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                          'num', fc.num, 'obra', p.nombre, 'cliente', p.cliente, 'fecha', fc.fecha, 'monto', fc.monto,
                                          'marcada_cobrada', coalesce(fc.pagada, false))) order by fc.fecha desc), '[]'::jsonb)
                                   from (select * from facturas_cobro z
                                          where coalesce(z.estado, 'emitida') <> 'anulada' and coalesce(z.saldo_libro, 0) = 0
                                            and coalesce(z.cobrado_libro, 0) = 0 and z.fecha > m.fecha - 200 and m.monto > 0
                                          order by z.fecha desc limit 15) fc
                                   left join proyectos p on p.id = fc.proyecto_id),
    'parecidos_ya_resueltos', (select coalesce(jsonb_agg(jsonb_build_object('fecha', x.fecha, 'monto', x.monto, 'fue', x.texto) order by x.el desc), '[]'::jsonb)
                                 from (select mb.fecha, h.monto, h.texto, h.el
                                         from bandeja_hechos h join movimientos_banco mb on mb.id = h.movimiento_id
                                        where h.deshecho_el is null and c ? 'clave' and h.memoria_clave = c->>'clave'
                                        order by h.el desc limit 6) x),
    'frase', v_frase));
end $$;
revoke execute on function public.fn_bandeja_dimelo_contexto(uuid, uuid, text) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_dimelo_contexto(uuid, uuid, text) is 'c17: lo que la función de borde le da a la IA para «Dímelo con tus palabras»: lo fijo (categorías, cuentas, obras, cuentas propias, préstamos, cuadrilla, proveedores), lo ya enseñado, el movimiento, las 40 facturas por cobrar que le sirven a ese movimiento (y cuántas quedaron fuera), las de fuera del libro, lo parecido ya resuelto y la frase; todo tapado por la máscara. Con el tope gastado, {bloqueado}. Solo desde la función de borde (fn_contador_exigir).';

-- GUARDAR lo que contestó la IA: se anota su gasto (acción
-- «contador_dimelo», donde lo anota c8: cuenta contra el mismo tope), la
-- propuesta anterior de ese movimiento caduca, y la respuesta se VALIDA
-- (fn_bandeja_validar) antes de guardarse como propuesta «pendiente». Lo
-- que no vale, o un «falta», queda «sin_propuesta» con su porqué. Nada se
-- registra en el libro aquí. p_respuesta: {accion, cuenta, proyecto_id,
-- facturas: [{id, monto}], comision, prestamo_id, prestamista, tipo,
-- cuenta_destino, usuario_id, proveedor_id, opcion, recordar, explicacion,
-- falta}. p_usage: {input, output, cache_creacion, cache_lectura}.
-- (Dos «Dímelo» a la vez del mismo movimiento —dos pestañas— van uno detrás
-- de otro: el candado del movimiento. Si validar la respuesta lanza, el
-- gasto ya anotado no se pierde: queda «sin propuesta». Y «recordar» se lee
-- sin convertirlo: algo que no sea true, es que no.)
create or replace function public.fn_bandeja_dimelo_guardar(p_movimiento uuid, p_dueno uuid, p_frase text, p_grupo boolean, p_entrada jsonb,
                                                            p_salida jsonb, p_respuesta jsonb, p_modelo text, p_effort text,
                                                            p_prompt_version text, p_usage jsonb, p_error text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r        jsonb := case when jsonb_typeof(p_respuesta) = 'object' then p_respuesta else null end;
  v_frase  text := fn_bandeja_sin_datos(nullif(btrim(regexp_replace(coalesce(p_frase, ''), '\s+', ' ', 'g')), ''));
  v_cent   int;
  v_k      char;
  v_acc    text;
  v_dat    jsonb;
  v        jsonb;
  v2       jsonb;              -- (revisión del 23-dic) «personal» comprobado otra vez sin el tipo «mio»
  v_falta  text;
  v_est    text := 'sin_propuesta';
  v_id     uuid := gen_random_uuid();
  v_s      jsonb;
  v_rec    boolean := false;
  v_de_ia  boolean := false;
  v_exp    text;
  v_mia    text;               -- (C-F45) ¿la frase dice que el dinero es suyo? (fn_bandeja_frase_mia)
  vm       jsonb;              -- (C-F45) «es mío» validado para ESTE movimiento, o nulo si no vale (un cargo, un abono de tarjeta)
  v_choque text;
  v_resp   jsonb;
  v_base   boolean := false;
  v_cual   boolean := false;
  c_dev    constant text := '(devol|devuel|reembols|regres|refund|cancel)';
  -- (23-dic, revisión) la frase misma dice que ese dinero lo presta, lo aporta, lo pone o lo mete (sin acentos, en minúsculas)
  c_pre    constant text := '(prest|aport|capital|\mmet(i|o|imos|er|iendo|ido)\M|\mpus(e|imos)\M|\mpon(go|er|emos|iendo)\M)';
  c_suyo   constant text := '(tuy[oa]s?|personal(es|mente)?|propi[oa]s?|e[mn]presa|negocio|compan[iy]a)';
  c_lista  constant text[] := array['gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista',
                                    'otro_ingreso', 'banco'];
begin
  perform fn_contador_exigir();
  if p_dueno is null or not exists (select 1 from perfiles p where p.id = p_dueno and p.rol = 'dueno' and coalesce(p.activo, true)) then
    raise exception using errcode = '42501', message = 'La Bandeja la contesta solo Edgar (el dueño).';
  end if;
  if v_frase is null then
    raise exception using errcode = '22023', message = 'Falta la frase.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_movimiento::text));
  -- el gasto (los precios de c8: entrada 400, caché creado 500, caché leído 20, salida 2000 centavos por millón)
  v_cent := round((coalesce((p_usage->>'input')::numeric, 0) * 400 + coalesce((p_usage->>'cache_creacion')::numeric, 0) * 500
                   + coalesce((p_usage->>'cache_lectura')::numeric, 0) * 20 + coalesce((p_usage->>'output')::numeric, 0) * 2000) / 1000000.0)::int;
  if coalesce((p_usage->>'input')::numeric, 0) + coalesce((p_usage->>'output')::numeric, 0)
     + coalesce((p_usage->>'cache_creacion')::numeric, 0) + coalesce((p_usage->>'cache_lectura')::numeric, 0) > 0 then
    select k.relkind into v_k from pg_class k where k.oid = to_regclass('public.asistente_costo_mes');
    if v_k = 'r' then
      execute 'insert into asistente_costo_mes (mes, accion, llamadas, centavos, entrada, salida, cache_lectura) values ($1, $2, 1, $3, $4, $5, $6) '
              'on conflict (mes, accion) do update set llamadas = asistente_costo_mes.llamadas + 1, centavos = asistente_costo_mes.centavos + excluded.centavos, '
              'entrada = asistente_costo_mes.entrada + excluded.entrada, salida = asistente_costo_mes.salida + excluded.salida, '
              'cache_lectura = asistente_costo_mes.cache_lectura + excluded.cache_lectura'
        using to_char(fn_fecha_miami(now()), 'YYYY-MM'), 'contador_dimelo', v_cent, coalesce((p_usage->>'input')::bigint, 0),
              coalesce((p_usage->>'output')::bigint, 0), coalesce((p_usage->>'cache_lectura')::bigint, 0);
    else
      insert into asistente_uso (usuario_id, rol, modelo, entrada, salida, vueltas, accion, cache_lectura, cache_escritura, resultado, costo_centavos)
      values (p_dueno, 'dueno', p_modelo, coalesce((p_usage->>'input')::int, 0), coalesce((p_usage->>'output')::int, 0), 1, 'contador_dimelo',
              coalesce((p_usage->>'cache_lectura')::int, 0), coalesce((p_usage->>'cache_creacion')::int, 0), coalesce(left(p_error, 200), 'ok'), v_cent);
    end if;
  end if;
  -- la respuesta, a una acción de la lista cerrada
  if p_error is not null or r is null then
    -- (el porqué técnico queda en «uso»; a Edgar, en llano)
    -- (primero el plazo: su mensaje también dice que la llamada «se cortó», y a Edgar se le decía «dímelo más corto»)
    v_falta := case when coalesce(p_error, '') ~* '(tiempo|plazo|no contestó|tard[oó])' then 'La IA tardó demasiado en contestar. Prueba otra vez, o elige en «Más opciones».'
                    when coalesce(p_error, '') ~* 'cort' then 'La IA se quedó a medias pensándolo. Dímelo más corto, o elige tú en «Más opciones».'
                    else 'La IA no pudo contestar esta vez. Prueba otra vez, o elige en «Más opciones».' end;
  else
    v_acc := r->>'accion';
    -- (el texto libre de la IA llega a la tarjeta marcado como suyo, tapado, corto y SIN ENLACES: una orden metida en la nota de
    -- un Zelle —«entra a esta dirección y escribe tu código»— que la IA repita no sale con la voz de la app ni con un enlace)
    v_exp := nullif(left(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'explicacion', '')),
                                                             '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 300), '');
    -- (23-dic, C-F45) «ES MÍO» EN UN DEPÓSITO. La base ensaya «personal» con tipo «mio» solo cuando hace falta: la IA no dio
    -- acción; o dijo otro ingreso y la frase habla de lo suyo, o aporte y la frase dice claro que es suyo (CHOQUE: no queda
    -- listo, se pregunta); o dijo «personal» sin decir cuál y la frase ni lo dice claro ni habla de una devolución (CUÁL). A la
    -- IA nunca se la pisa hacia un registro: solo hacia una pregunta
    -- (Revisión del 23-dic) También se ensaya si la IA dijo «personal» sin decir cuál y la frase dice claro que es suyo: la
    -- frase solo lo vuelve «mio» donde «mio» vale (dinero que entra a una cuenta de banco). En el abono de una tarjeta se queda
    -- como la IA lo dejó, la devolución de antes (quedaba sin propuesta: «mio» no vale en una tarjeta)
    v_mia := fn_bandeja_frase_mia(v_frase);
    -- (23-dic, revisión) y si la IA entendió un aporte y la frase solo DUDA de si es suyo («no es de la empresa, es de mi
    -- hermano», «es dinero mío de mi cuenta personal»), también se pregunta: antes quedaba listo el aporte, sin que nadie lo
    -- hubiera dicho. Salvo que la frase misma diga que lo presta, lo aporta, lo pone o lo mete («es dinero mío que le presto a la
    -- empresa», «es mío, lo puse para la nómina», «es dinero mío que metí para cubrir la semana»): ahí la IA entendió lo que
    -- Edgar dijo, y queda listo como antes (son las frases que el reconocedor deja en «duda» a propósito desde C-F45)
    if v_acc is null or not (v_acc = any (c_lista)) or (v_acc = 'otro_ingreso' and v_mia is not null)
       or (v_acc = 'aporte' and (v_mia = 'si' or (v_mia is not null and translate(lower(v_frase), 'áéíóúüñ', 'aeiouun') !~ c_pre)))
       or (v_acc = 'personal' and coalesce(r->>'tipo', '') not in ('mio', 'devolucion')
           and (v_mia = 'si' or translate(lower(v_frase), 'áéíóúüñ', 'aeiouun') !~ c_dev)) then
      begin
        v_s := fn_contador_suplantar();
        vm := fn_bandeja_validar(p_movimiento, 'personal', '{"tipo": "mio"}'::jsonb);
        perform fn_contador_soltar(v_s);
      exception when others then
        vm := null;
      end;
      if not coalesce((vm->>'ok')::boolean, false) or vm->'datos'->>'tipo' is distinct from 'mio' then
        vm := null;
      end if;
    end if;
    if vm is not null and v_acc in ('otro_ingreso', 'aporte') then
      v_choque := v_acc;
    elsif vm is not null and v_acc = 'personal' and v_mia is distinct from 'si' then
      v_cual := true;
    end if;
    if v_choque is not null then
      -- (23-dic, revisión) «Escribiste que es tuyo» solo si la frase lo dice claro; si solo lo duda, se dice que no quedó claro
      v_falta := case when v_mia is distinct from 'si' then 'No me quedó claro si es tuyo o de la empresa: elige tú cuál es.'
                      when v_choque = 'otro_ingreso'
                        then 'Escribiste que es tuyo, y la IA lo iba a dejar como un ingreso del negocio. No lo dejo listo así: elige tú cuál es.'
                      else 'Escribiste que es tuyo, y la IA entendió que se lo dejas a la empresa (un préstamo tuyo o un aporte). No es lo mismo: elige tú cuál es.' end;
      v_acc := null; v_exp := null;
    elsif v_cual then
      v_falta := 'Entendí que es tuyo. Falta saber si es dinero tuyo que cayó en esta cuenta o la devolución de un cargo personal: elige cuál.';
      v_acc := null; v_exp := null;
    elsif v_acc is null or not (v_acc = any (c_lista)) then
      v_falta := coalesce(nullif(left(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'falta', '')),
                                                                          '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 200), ''),
                          'No encontré a qué corresponde con lo que la app sabe. Dime algo más: la obra, el cliente o de qué fue.');
      -- (de_la_ia: ese «falta» lo escribió la IA, no la base: la tarjeta lo dice)
      v_de_ia := nullif(btrim(coalesce(r->>'falta', '')), '') is not null;
      v_acc := null;
      -- (23-dic, C-F45) la IA no dejó nada listo y la frase dice claro que es suyo: queda LISTA desde la base («Es tuyo, no de
      -- la empresa…»), sin porqué de la IA. No registra nada: falta su «Así es»
      if vm is not null and v_mia = 'si' then
        v_acc := 'personal'; v := vm; v_est := 'pendiente'; v_dat := vm->'datos'; v_falta := null; v_de_ia := false; v_base := true;
        v_exp := null;
      end if;
    else
      v_dat := jsonb_strip_nulls(case v_acc
        when 'gasto' then jsonb_build_object('cuenta', r->>'cuenta', 'proyecto_id', r->>'proyecto_id')
        when 'cobro' then jsonb_build_object('facturas', case when jsonb_typeof(r->'facturas') = 'array' then r->'facturas' end,
                                             'comision', r->>'comision')
        when 'anticipo' then jsonb_build_object('proyecto_id', r->>'proyecto_id')
        -- (el nombre del prestamista lo escribe la IA: la tarjeta lo dice entre comillas y como suyo)
        when 'prestamo' then jsonb_build_object('prestamo_id', r->>'prestamo_id', 'prestamista', r->>'prestamista',
                                                'nombre_de', case when nullif(btrim(coalesce(r->>'prestamista', '')), '') is not null then 'ia' end)
        when 'aporte' then jsonb_build_object('tipo', r->>'tipo')
        when 'traspaso' then jsonb_build_object('cuenta', r->>'cuenta_destino')
        when 'cuadrilla' then jsonb_build_object('usuario_id', r->>'usuario_id')
        when 'contratista' then jsonb_build_object('proyecto_id', r->>'proyecto_id', 'proveedor_id', r->>'proveedor_id')
        when 'otro_ingreso' then jsonb_build_object('cuenta', r->>'cuenta')
        -- (23-dic, C-F45) cuál de las dos: la que mande la IA (un asistente ya desplegado); si no, «mio» cuando la frase lo dice
        -- claro Y «mio» vale para este movimiento (el ensayo de arriba); si no, sin tipo (la devolución, como antes)
        when 'personal' then jsonb_build_object('tipo', case when r->>'tipo' in ('mio', 'devolucion') then r->>'tipo'
                                                             when v_mia = 'si' and vm is not null then 'mio' end)
        -- (la opción, con la huella de la que se le ENSEÑÓ a la IA: si c6 la cambió mientras pensaba, no vale)
        when 'banco' then jsonb_build_object('opcion', r->>'opcion',
                            'huella', coalesce((select o->>'huella'
                                                  from jsonb_array_elements(case when jsonb_typeof(p_entrada->'movimiento'->'opciones_del_banco') = 'array'
                                                                                 then p_entrada->'movimiento'->'opciones_del_banco' else '[]'::jsonb end) o
                                                 where o->>'opcion' = r->>'opcion' limit 1), 'no estaba entre las que se le dieron'))
        else '{}'::jsonb end);
      if v_acc = 'banco' and v_dat->>'huella' = 'no estaba entre las que se le dieron' then
        -- (cuarta vuelta) la IA eligió una opción del banco que NO se le dio (las que cobran, en un depósito de un prestamista). No
        -- es que el banco haya cambiado nada («lo que el banco proponía cambió desde que lo viste» no era verdad): no hay propuesta
        v := jsonb_build_object('ok', false, 'falta', 'No encontré a qué corresponde con lo que la app sabe. Dime algo más (la obra, el '
                                                      'cliente o de qué fue), o elige en «Más opciones».');
      else
        begin
          -- (la validación lee como el dueño: en su nombre, solo dentro de esta transacción)
          v_s := fn_contador_suplantar();
          v := fn_bandeja_validar(p_movimiento, v_acc, v_dat);
          perform fn_contador_soltar(v_s);
        exception when others then
          v := jsonb_build_object('ok', false, 'falta', 'No pude comprobar lo que entendió la IA. Prueba otra vez, o elige en «Más opciones».');
        end;
        -- (revisión del 23-dic) LA RED: «personal» con tipo «mio» que no vale aquí (lo mandó la IA en el abono de una tarjeta) se
        -- comprueba otra vez SIN el tipo —la devolución de antes—, y sin el porqué de la IA, que explicaba otra cosa
        if v_acc = 'personal' and v_dat->>'tipo' = 'mio' and not coalesce((v->>'ok')::boolean, false)
           and not coalesce((v->>'pide_obra')::boolean, false) then
          begin
            v_s := fn_contador_suplantar();
            v2 := fn_bandeja_validar(p_movimiento, v_acc, v_dat - 'tipo');
            perform fn_contador_soltar(v_s);
          exception when others then
            v2 := null;
          end;
          if coalesce((v2->>'ok')::boolean, false) then
            v := v2; v_exp := null;
          end if;
        end if;
      end if;
      if coalesce((v->>'ok')::boolean, false) or coalesce((v->>'pide_obra')::boolean, false) then
        v_est := 'pendiente';
        v_dat := v->'datos';
        v_falta := case when not (v->>'ok')::boolean then v->>'falta' end;
        -- (lo que la IA cree que vale «para siempre» solo deja MARCADA la casilla: recordar lo decide Edgar al aprobar)
        v_rec := coalesce(r->>'recordar', '') = 'true';
        -- (revisión del 23-dic) el tipo «mio» lo puso la base por la frase (la IA no lo mandó): el porqué de la IA explicaba
        -- otra cosa y no se enseña debajo de «Es tuyo, no de la empresa…» (como en el choque y en lo que la base deja listo)
        if v_acc = 'personal' and v_dat->>'tipo' = 'mio' and r->>'tipo' is distinct from 'mio' then
          v_exp := null;
        end if;
      else
        v_falta := coalesce(v->>'falta', 'No se puede registrar así.');
      end if;
    end if;
  end if;
  -- (23-dic, C-F45) LAS RESPUESTAS PARA TOCAR de un punto muerto en un depósito de banco (se guardan en la fila y la tarjeta las
  -- enseña como botones, que son atajos a «Más opciones»: nada se registra sin su «Así es»). Las que mande la IA (de la lista
  -- cerrada, en su orden; solo un asistente ya desplegado, y nunca con choque); si no, «Es mío, no de la empresa» siempre, y las
  -- otras dos cuando él o la pregunta hablan de lo suyo o de la empresa
  if v_est = 'sin_propuesta' and vm is not null then
    v_resp := case
      when v_cual then jsonb_build_array(jsonb_build_object('k', 'mio/mio', 'nombre', 'Es mío, no de la empresa'),
                                         jsonb_build_object('k', 'mio/devolucion_mia', 'nombre', 'Es la devolución de algo mío'))
      when jsonb_typeof(r->'respuestas') = 'array' and jsonb_array_length(r->'respuestas') > 0 and v_choque is null then
        (select nullif(jsonb_agg(jsonb_build_object('k', z.k, 'nombre', z.nombre) order by e.n), '[]'::jsonb)
           from jsonb_array_elements_text(r->'respuestas') with ordinality as e(v, n)
           join (values ('mio', 'mio/mio', 'Es mío, no de la empresa'), ('devolucion_mia', 'mio/devolucion_mia', 'Es la devolución de algo mío'),
                        ('mio_prestado', 'prestamo/mio_prestado', 'Se lo presto a la empresa'), ('mio_aportado', 'prestamo/mio_aportado', 'Lo aporto a la empresa'),
                        ('otro_ingreso', 'ingresos/otro_ingreso', 'Es de la empresa (otro ingreso del negocio)')) as z(v, k, nombre) on z.v = e.v)
      end;
    v_resp := coalesce(v_resp, jsonb_build_array(jsonb_build_object('k', 'mio/mio', 'nombre', 'Es mío, no de la empresa'))
                               || case when v_mia is not null or v_choque is not null
                                            or translate(lower(coalesce(v_falta, '')), 'áéíóúüñ', 'aeiouun') ~ ('(^|[^a-z])' || c_suyo || '([^a-z]|$)')
                                       then jsonb_build_array(jsonb_build_object('k', 'prestamo/mio_prestado', 'nombre', 'Se lo presto a la empresa'),
                                                              jsonb_build_object('k', 'ingresos/otro_ingreso', 'nombre', 'Es de la empresa (otro ingreso del negocio)'))
                                       else '[]'::jsonb end);
  end if;
  perform set_config('mx_bandeja.escribe', 'bandeja_dimelo', true);
  update bandeja_dimelo
     set estado = 'caducada', resuelto_por = p_dueno, resuelto_el = now(), resuelto_motivo = 'Edgar lo volvió a decir'
   where movimiento_id = p_movimiento and estado = 'pendiente';
  insert into bandeja_dimelo (id, movimiento_id, frase, grupo, modelo, effort, prompt_version, entrada, salida, accion, datos, texto, porque,
                              falta, recordar, estado, centavos, uso, pedido_por)
  values (v_id, p_movimiento, v_frase, coalesce(p_grupo, false), p_modelo, p_effort, nullif(btrim(coalesce(p_prompt_version, '')), ''),
          fn_bandeja_sin_datos_jsonb(p_entrada), p_salida,
          case when v_est = 'pendiente' then v_acc end,
          case when v_est = 'pendiente' then v_dat when v_resp is not null then jsonb_build_object('respuestas', v_resp) end,
          case when v_est = 'pendiente' then v->>'texto' end, v_exp, v_falta, v_rec, v_est, coalesce(v_cent, 0),
          -- (falta_de_la_ia se guarda aquí: la tarjeta lo sigue diciendo —«La IA dice»— cuando la Bandeja se lee otra vez)
          coalesce(p_usage, '{}'::jsonb) || jsonb_strip_nulls(jsonb_build_object('error', left(p_error, 300),
                                                                                 'falta_de_la_ia', case when v_de_ia then true end,
                                                                                 'de_la_base', case when v_base then true end, 'choque', coalesce(v_choque, case when v_cual then 'personal' end))), p_dueno);
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_strip_nulls(jsonb_build_object(
    'dimelo_id', v_id, 'movimiento_id', p_movimiento, 'estado', v_est, 'accion', case when v_est = 'pendiente' then v_acc end,
    'datos', case when v_est = 'pendiente' then v_dat end, 'texto', case when v_est = 'pendiente' then v->>'texto' end,
    'porque', v_exp, 'falta', v_falta, 'falta_de_la_ia', case when v_de_ia then true end, 'respuestas', v_resp,
    'pide_obra', case when v_est = 'pendiente' then v->'pide_obra' end,
    -- (lo que el banco pide para esa opción y no es el motivo: el capital y el interés de una cuota; se mandan al aprobar)
    -- (6b) y los intereses del pago de una línea de crédito (acción «prestamo»): sin ellos esa propuesta no se podía aprobar
    'pide', case when v_est = 'pendiente' and v_acc in ('banco', 'prestamo')
                 then (select nullif(jsonb_agg(e), '[]'::jsonb)
                         from jsonb_array_elements_text(case when jsonb_typeof(v->'datos'->'pide') = 'array' then v->'datos'->'pide'
                                                             else '[]'::jsonb end) e
                        where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo')) end,
    'pide_motivo', case when v_est = 'pendiente' and v_acc in ('aporte', 'otro_ingreso') then false end,
    'recordar', v_rec, 'centavos', coalesce(v_cent, 0), 'tope', fn_contador_tope()));
end $$;
revoke execute on function public.fn_bandeja_dimelo_guardar(uuid, uuid, text, boolean, jsonb, jsonb, jsonb, text, text, text, jsonb, text)
  from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_dimelo_guardar(uuid, uuid, text, boolean, jsonb, jsonb, jsonb, text, text, text, jsonb, text) is 'c17: guarda lo que la IA contestó a un «Dímelo»: anota su gasto (acción contador_dimelo), caduca la propuesta anterior de ese movimiento y valida la respuesta contra la lista cerrada y la base; lo que vale queda «pendiente» (lo aprueba el dueño con fn_bandeja_aprobar), lo demás «sin_propuesta» con su porqué. (C-F45) En un depósito de banco: si la IA no dejó nada listo y la frase dice claro que el dinero es de Edgar, queda lista como suya desde la base; si la IA iba a dejarlo como ingreso del negocio o aporte y la frase dice que es suyo, no queda lista y se pregunta; y toda fila sin propuesta lleva sus respuestas para tocar (datos.respuestas). (Revisión del 23-dic) La frase solo vuelve «mío» una respuesta «personal» donde «mío» vale (un depósito de banco): el abono de una tarjeta sigue siendo la devolución, lo diga la frase o lo mande la IA; y el porqué de la IA no acompaña a un «mío» que puso la base. No registra nada en el libro. Solo desde la función de borde. (Cierre de la revisión del 23-dic) Si la frase solo duda de que sea suyo, la pregunta no le atribuye haberlo escrito («No me quedó claro si es tuyo o de la empresa: elige tú cuál es.»), y también se pregunta si la IA entendió un aporte (salvo que la frase misma diga que lo presta, lo aporta, lo pone o lo mete: ahí queda listo, como antes).';

-- «ASÍ ES» de una propuesta del «Dímelo»: la registra fn_bandeja_hacer con
-- la acción YA VALIDADA que se guardó (nunca con algo que venga de fuera; si
-- era una opción de c6, la que la IA vio: su huella), y SIN MOTIVO: la frase
-- que Edgar le escribió a la IA no levanta ningún freno de la puerta (ver
-- «EL FRENO», arriba). Solo es su línea escrita donde la respuesta misma la
-- pide (dinero suyo a la empresa, otro ingreso), y después del ensayo. Si la
-- puerta frena, vuelve lo que dijo y su huella: Edgar escribe el porqué
-- después de leerlo y vuelve a tocar (p_opciones: {motivo, visto}).
-- p_opciones: {proyecto_id (la obra que faltaba), motivo y visto, campos (lo
-- que el banco pide para esa opción: el capital y el interés de una cuota),
-- recordar (solo si Edgar marcó la casilla: lo que la IA proponga recordar
-- no se recuerda solo), solo}. Devuelve lo de fn_bandeja_hacer; con hecho:
-- false la propuesta sigue pendiente (salvo que lo que el banco proponía
-- haya cambiado: caduca).
create or replace function public.fn_bandeja_aprobar(p_dimelo uuid, p_opciones jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  op      jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  q       bandeja_dimelo;
  d       jsonb;
  r       jsonb;
  v_mot   text;
begin
  v_quien := fn_bandeja_quien();
  select * into q from bandeja_dimelo where id = p_dimelo;
  if not found then
    raise exception using errcode = '22023', message = 'Esa propuesta no existe.';
  end if;
  if q.estado <> 'pendiente' then
    raise exception using errcode = 'MX008', message = 'Esa propuesta ya no está pendiente: vuelve a abrir la Bandeja.';
  end if;
  d := q.datos || case when nullif(btrim(coalesce(op->>'proyecto_id', '')), '') is not null
                            and q.accion in ('gasto', 'anticipo', 'contratista')
                       then jsonb_build_object('proyecto_id', btrim(op->>'proyecto_id')) else '{}'::jsonb end
              -- (6b) y a la propuesta del pago de una línea de crédito, sus intereses (`campos.p_interes`)
              || case when (q.accion = 'banco' or (q.accion = 'prestamo' and coalesce(q.datos->>'linea', '') = 'true'))
                           and jsonb_typeof(op->'campos') = 'object'
                      then jsonb_build_object('campos', op->'campos') else '{}'::jsonb end;
  -- (quinta vuelta) la frase que Edgar escribió ANTES de ver un freno no es su respuesta a ese freno: si la llamada trae la huella
  -- de un freno leído (`visto`), el porqué es el que él escriba, o ninguno (antes, con dinero suyo, otro ingreso o la devolución de
  -- algo suyo, una segunda llamada con solo la huella levantaba el freno del prestamista con «Edgar dijo: «…»»)
  v_mot := coalesce(nullif(btrim(coalesce(op->>'motivo', '')), ''),
                    case when not (op ? 'visto')
                              and (q.accion in ('aporte', 'otro_ingreso')
                                   or (q.accion = 'personal' and (select mb.monto from movimientos_banco mb where mb.id = q.movimiento_id) > 0))
                         then 'Edgar dijo: «' || q.frase || '»' end);
  r := fn_bandeja_hacer(q.movimiento_id, q.accion, d, jsonb_strip_nulls(jsonb_build_object(
         'fuente', 'dimelo', 'dimelo_id', q.id, 'motivo', v_mot, 'visto', op->>'visto',
         'recordar', coalesce((op->>'recordar')::boolean, false), 'solo', op->'solo')));
  -- (el banco frenó y deja seguir con un porqué: la caja sale con lo que Edgar YA le dijo a la IA, para que no lo escriba dos
  -- veces. No levanta nada sola: él lee el freno con su frase debajo y, si aun así es eso, vuelve a tocar, con la huella)
  -- (Cuarta vuelta) PERO SOLO CON EL FRENO FLOJO («podría ser una parte de una factura»: en producción sale en casi todo
  -- depósito) o cuando la respuesta lleva siempre su línea (dinero suyo, otro ingreso, la devolución de algo suyo). En los
  -- demás —el freno de esta capa por un prestamista, y los de «quedaría dos veces» de c6: su recibo ya subido, la nómina, la
  -- apertura, un proveedor con partidas— la caja sale VACÍA: la frase se escribió antes de ver el freno y no lo contesta, y
  -- rellena, un segundo «Así es» sin escribir nada la mandaba con la huella y entraba. Va solo como ejemplo
  if not coalesce((r->>'hecho')::boolean, false) and coalesce((r->>'pide_motivo')::boolean, false) and r ? 'freno'
     and not (r ? 'sugerido') and nullif(btrim(q.frase), '') is not null then
    -- (23-dic, C-F45) ni con algo por cobrar que casa justo con el depósito (`exacto`): la caja sale vacía, con la frase de ejemplo
    if not coalesce((r->>'propio')::boolean, false) and not coalesce((r->>'exacto')::boolean, false)
       and (coalesce((r->>'flojo')::boolean, false) or q.accion in ('aporte', 'otro_ingreso')
            or (q.accion = 'personal' and (select mb.monto from movimientos_banco mb where mb.id = q.movimiento_id) > 0)) then
      r := r || jsonb_build_object('sugerido', left(q.frase, 300));
    else
      r := r || jsonb_build_object('ejemplo', left(q.frase, 300));
    end if;
  end if;
  if coalesce((r->>'hecho')::boolean, false) or coalesce((r->>'cambio')::boolean, false) then
    perform set_config('mx_bandeja.escribe', 'bandeja_dimelo', true);
    update bandeja_dimelo
       set estado = case when (r->>'hecho')::boolean then 'aprobada' else 'caducada' end, resuelto_por = v_quien, resuelto_el = now(),
           hecho_id = (r->>'hecho_id')::uuid,
           resuelto_motivo = case when (r->>'hecho')::boolean then null else 'Lo que el banco proponía cambió antes de aprobarla' end
     where id = q.id;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  return r || jsonb_build_object('dimelo_id', q.id);
end $$;
revoke execute on function public.fn_bandeja_aprobar(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_aprobar(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_aprobar(uuid, jsonb) is 'c17: el «Así es» de una propuesta del «Dímelo» (solo el dueño, por la API): la registra fn_bandeja_hacer con la acción ya validada que se guardó, sin motivo (la frase no levanta frenos; solo es la línea de lo que la pide). Si la puerta frena, devuelve lo que dijo y su huella (con la frase ya escrita solo en un freno flojo; con algo por cobrar que casa justo, C-F45, la caja sale vacía). La IA nunca llega aquí.';

-- «NO, ES OTRA COSA»: la propuesta queda rechazada (con su motivo, si lo
-- hay) y el movimiento sigue en la Bandeja.
create or replace function public.fn_bandeja_rechazar(p_dimelo uuid, p_motivo text default null) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  q       bandeja_dimelo;
begin
  v_quien := fn_bandeja_quien();
  select * into q from bandeja_dimelo where id = p_dimelo;
  if not found then
    raise exception using errcode = '22023', message = 'Esa propuesta no existe.';
  end if;
  if q.estado = 'pendiente' then
    perform set_config('mx_bandeja.escribe', 'bandeja_dimelo', true);
    update bandeja_dimelo
       set estado = 'rechazada', resuelto_por = v_quien, resuelto_el = now(),
           resuelto_motivo = coalesce(nullif(left(btrim(coalesce(p_motivo, '')), 300), ''), 'No, es otra cosa')
     where id = q.id;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  return jsonb_build_object('dimelo_id', q.id, 'estado', 'rechazada', 'movimiento_id', q.movimiento_id);
end $$;
revoke execute on function public.fn_bandeja_rechazar(uuid, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_rechazar(uuid, text) to authenticated;
comment on function public.fn_bandeja_rechazar(uuid, text) is 'c17: «No, es otra cosa»: rechaza una propuesta pendiente del «Dímelo»; el movimiento sigue en la Bandeja.';


-- ---------------------------------------------------------------------
-- 14. LO QUE LEE LA PANTALLA: fn_bandeja_leer(p).
--     p: {} (todo), o {ids: [movimientos]} (solo esas tarjetas: lo que quedó
--     en «faltan», o las de una contraparte después de contestar una; la
--     pantalla conserva lo demás), ms (el reloj de las recomendaciones: 2.5 s
--     de fábrica, 4 s como mucho), max (cuántas recomendaciones como mucho),
--     entre (solo estos pendientes existen para la llamada: lo usan las
--     pruebas, para que valgan con lo que la base tenga pendiente).
--     {version, config, categorias, cuentas_propias, prestamos, cuadrilla,
--      proveedores (estos cinco, solo en la llamada entera),
--      tarjetas: {<movimiento_id>: {clave, nombre, clase, rec, dimelo,
--      deshecho, pensando (su recomendación no dio tiempo: viene en la
--      llamada siguiente), ops (cuarta vuelta: la huella de cada opción de
--      c6, en su orden: con ella los botones del banco de «Más opciones» se
--      registran por la acción «banco»), sabe (prestamista | edgar: lo que
--      la app sabe de ese dinero; la pantalla no ofrece cobrarlo a un
--      cliente ni «que entre solo»), linea (6b: es de una línea de crédito
--      dada de alta) y no_recordar (6b: de ese movimiento no se recuerda
--      nada: la pantalla no ofrece «Recordarlo»), obra_dia (el nombre de
--      la única obra con horas de la cuadrilla el día de esa compra: lo que
--      «la del día de cada uno» le pondría) y obra_no (14-dic, C-F29: ese día
--      hubo una obra, pero a este cargo no se le propone; el porqué, en
--      llano; C-F30: también si el cargo no cabe en esa obra, y entonces,
--      en un gasto, rec.grande trae las salidas: la bodega si es material,
--      el pago de la cuenta del proveedor; repartir, siempre)}} (rec puede ser {aviso, elige: [{opcion,
--      huella, texto, boton}], pill}: el banco lo reconoce de varias formas
--      y se pregunta cuál; o {aviso, deshecha}: es lo que Edgar deshizo),
--      grupos: [{clave, nombre, clase, n, total, movimientos (por fecha),
--      rec, mixto, pendiente (sus tarjetas no se han mirado todavía),
--      memoria, solo_ok, uno_a_uno, falta_obra (14-dic, C-F29: a ninguno
--      le pondría su obra «la del día de cada uno», y a alguno porque no se
--      le propone)}],
--      parte (se pidieron unas: ids), faltan: [los movimientos cuya
--      recomendación no dio tiempo, por unidades enteras y en su orden: se
--      piden otra vez con {ids}], parcial (quedó alguno),
--      recibos: [lo ya registrado cuyo recibo llegó después y espera a
--      Edgar: {movimiento_id, fecha, monto, descripcion, registrado, otro,
--      opciones: [{opcion, huella, es (recibo | otra), texto}]}],
--      solos: [lo que entró solo en 14 días],
--      recientes: [los «Así es» de 14 días, para deshacer; con su tanda],
--      tandas: [las decisiones por grupo de 14 días, para deshacerlas
--      enteras] (los dos, con la clave de su comercio: al deshacer se sabe
--      si hay una regla «que entre solo» que apagar), memoria: [...],
--      tarifas: [las de un procesador que Edgar confirmó o enseñó],
--      ia_abiertas: [propuestas de la IA (c8) que siguen pendientes en
--      movimientos que esta capa ya registró: la pantalla las cierra],
--      ia_caducar: [las aprobadas cuyo asiento deshizo la Bandeja: igual],
--      control: [lo del control de esta capa que Edgar tiene que saber, en
--      llano]}.
--     LAS RECOMENDACIONES VAN POR UNIDADES Y POR RELOJ: un grupo de cargos
--     de una contraparte (o un lote de c6) se recomienda entero o no se
--     recomienda (lo que dice el grupo sale de lo que dicen todas sus
--     tarjetas); lo demás, de uno en uno. Primero los grupos, del más grande
--     al más chico (lo que la pantalla enseña arriba); después el resto, por
--     fecha. El reloj se mira entre unidad y unidad, y siempre sale al menos
--     una: con la Bandeja llena la llamada contesta mucho antes del corte de
--     la API (antes lo recomendaba todo de una vez, con un reloj de 8 s: el
--     mismo corte), y la pantalla va pidiendo lo que falta.
--     LOS GRUPOS son solo de CARGOS (un comercio, un Zelle a alguien): los
--     depósitos de un mismo pagador se dan aparte (uno_a_uno: cada depósito
--     paga sus facturas; no se deciden de una vez). (6b) Y los cargos de una
--     línea de crédito dada de alta no entran en ningún grupo: cada pago
--     lleva sus intereses. Y la recomendación de un grupo es la de SUS
--     TARJETAS cuando coinciden (todas las que tienen una, y al menos seis
--     de cada diez): si unas dicen una cosa y otras otra (mixto), el grupo
--     no propone nada. Antes salía del nombre, y un
--     toque mandaba las comisiones del procesador a «Oficina y software».
--     Solo lee; a quien no es el dueño no le devuelve nada.
-- ---------------------------------------------------------------------
-- LO QUE RECOMIENDA UN GRUPO cuando sus tarjetas coinciden: la acción y los
-- datos que salen de la clave de sus tarjetas («gasto|5100», «personal|»,
-- «cuadrilla|<persona>»…) y su texto llano. p_falta_obra: a TODOS los del
-- grupo les falta la obra (ese día la cuadrilla no estuvo en una sola): el
-- texto lo dice, en vez de volver a ofrecer «la del día de cada uno».
-- (14-dic, C-F29, revisión) p_sin_dia: a cuántas de sus tarjetas no se les
-- propone la obra de ese día, y por qué ({n, de, por}: n de las «de» del
-- grupo; por, la razón, si es la misma para todas). Si a TODOS les falta la
-- obra (p_falta_obra), el texto dice por qué sin hablar de la cuadrilla
-- donde no toca, y el grupo no ofrece «la del día de cada uno». Si a otros
-- sí se les pone, el grupo la SIGUE ofreciendo y el texto dice cuántos se
-- quedan (cada uno dice por qué en la lista): antes bastaba con uno para que
-- el grupo entero de una tienda de material dejara de ofrecerla, aunque
-- casi todas sus compras la llevaran (fn_bandeja_grupo ya deja cada una que
-- no puede llevarla).
do $do$
begin
  -- (las de antes: la de tres argumentos y la del primer 14-dic, con la razón en texto; sin avisos si no están)
  if to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean)') is not null then
    drop function public.fn_bandeja_grupo_rec(text, text, boolean);
  end if;
  if to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean,text)') is not null then
    drop function public.fn_bandeja_grupo_rec(text, text, boolean, text);
  end if;
end $do$;
create or replace function public.fn_bandeja_grupo_rec(p_k text, p_fuente text, p_falta_obra boolean default false, p_sin_dia jsonb default null)
returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_acc  text := split_part(coalesce(p_k, ''), '|', 1);
  v_dato text := split_part(coalesce(p_k, ''), '|', 2);
  v_n    int := coalesce(case when p_sin_dia->>'n' ~ '^[0-9]{1,6}$' then (p_sin_dia->>'n')::int end, 0);
  v_de   int := coalesce(case when p_sin_dia->>'de' ~ '^[0-9]{1,6}$' then (p_sin_dia->>'de')::int end, 0);
  v_por  text := nullif(p_sin_dia->>'por', '');
  v_obra text;
begin
  if v_acc not in ('gasto', 'personal', 'cuadrilla', 'contratista', 'traspaso') then
    return null;
  end if;
  v_obra := case
    when coalesce(p_falta_obra, false) and v_n > 0 and v_n >= v_de
      then '. A estos no te propongo la obra de ese día' || coalesce(': ' || v_por, ' (en la lista dice por qué de cada uno)')
           || '. Elige la obra para todos, o contéstalos uno por uno'
    when coalesce(p_falta_obra, false) and v_n > 0
      then format('. A estos les falta la obra: a %s no te propongo la de ese día (en la lista dice por qué), y en los demás ese día la '
                  'cuadrilla no estuvo en una sola obra. Elige la obra para todos, o contéstalos uno por uno',
                  case when v_n = 1 then 'uno' else v_n::text end)
    when coalesce(p_falta_obra, false)
      then '. A estos les falta la obra: ese día la cuadrilla no estuvo en una sola. Elige la obra para todos, o '
           'contéstalos uno por uno'
    else '. Cada uno va a la obra donde estuvo la cuadrilla ese día (el que no tenga una sola, se queda para que '
         'digas la obra), o a la que tú digas para todos'
         || case when v_n = 1 then '. A uno no te propongo la obra de ese día: con «la del día» se queda para que digas la suya, y en '
                                   'la lista dice por qué'
                 when v_n > 1 then format('. A %s no te propongo la obra de ese día: con «la del día» se quedan para que digas la suya, y '
                                          'en la lista dice por qué', v_n)
                 else '' end end;
  return jsonb_build_object(
    'accion', v_acc, 'fuente', coalesce(p_fuente, 'app'),
    'datos', case v_acc
               when 'gasto' then jsonb_build_object('cuenta', v_dato)
               when 'traspaso' then jsonb_build_object('cuenta', v_dato)
               when 'cuadrilla' then jsonb_build_object('usuario_id', v_dato)
               when 'contratista' then jsonb_strip_nulls(jsonb_build_object('proveedor_id', nullif(v_dato, '')))
               else '{}'::jsonb end,
    'texto', case v_acc
               when 'personal' then 'Son tuyos, no de la empresa: salen como retiro tuyo, no como gasto del negocio.'
               when 'contratista' then 'Son pagos a un subcontratista' || v_obra || '.'
               when 'cuadrilla' then format('Son pagos a %s, de la cuadrilla: se reparten entre las obras según sus horas.',
                                            coalesce((select pf.nombre from perfiles pf where pf.id::text = v_dato), 'alguien de la cuadrilla'))
               when 'traspaso' then format('Son dinero entre tus cuentas (con %s): no son un gasto.',
                                           coalesce((select y->>'nombre' from jsonb_array_elements(fn_bandeja_cuentas_propias()) y
                                                      where y->>'codigo' = v_dato), 'otra cuenta tuya'))
               else format('Son «%s»%s.', fn_bandeja_cuenta_llana(v_dato),
                           case when (select k2.regla_obra from cuentas k2 where k2.codigo = v_dato) = 'obligatoria' then v_obra else '' end) end,
    'falta_obra', case when coalesce(p_falta_obra, false) then true end);
end $$;
revoke execute on function public.fn_bandeja_grupo_rec(text, text, boolean, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_grupo_rec(text, text, boolean, jsonb) to authenticated;
comment on function public.fn_bandeja_grupo_rec(text, text, boolean, jsonb) is 'c17: lo que recomienda un grupo de cargos cuyas tarjetas coinciden: {accion, datos, texto llano, fuente} a partir de la clave de sus tarjetas; dice cuándo a todos les falta la obra (falta_obra) y, si a algunos no se les propone la obra de ese día, cuántos y por qué (p_sin_dia {n, de, por}): sin falta_obra si a otros sí se les pone.';

-- (23-dic-2026, C-F44) LOS RENGLONES DE UNA UNIÓN, para «Registrado solo» y
-- «Lo que contestaste estos días» de fn_bandeja_leer: los gastos de
-- Operaciones unidos a su cargo ya registrado por la rutina (origen «solo»)
-- o con el toque de Edgar («toque»), y los pares de los que dijo «son dos
-- compras» («no»), de los últimos 14 días. Una unión no es un registro de la
-- Bandeja (no hay fila en bandeja_hechos, el libro no se movió): sale de la
-- tabla del enlace de c3, mientras valga (la fila sin soltar; para una
-- unión, el asiento del cargo vivo y el cargo casado con él). Cada renglón:
-- {union: {recibo, movimiento_id, fila, origen, tiene_foto, anulado},
-- movimiento_id, fecha, monto, descripcion, texto, el, asiento}; sin
-- hecho_id. (24-dic, tercera revisión) El texto habla de «su foto» solo si
-- el gasto tiene su archivo (un gasto puede estar «leído» sin él), y si el
-- gasto se anuló en Operaciones lo dice (`anulado`, que solo sale entonces).
-- tiene_foto es otra cosa: el gasto ya no espera su foto, y si se separa
-- entra al libro en ese momento; de uno anulado no, porque no entra.
create or replace function public.fn_bandeja_uniones(p_origenes text[]) returns table (el timestamptz, o jsonb)
language plpgsql stable
set search_path = public, pg_temp
as $$
begin
  perform fn_bandeja_exigir_dueno();
  return query
  select u.creado_el,
         jsonb_strip_nulls(jsonb_build_object(
           'union', jsonb_build_object('recibo', u.recibo_id, 'movimiento_id', u.movimiento_id, 'fila', u.id, 'origen', u.origen,
                                       'tiene_foto', x.foto, 'anulado', case when x.anulado then true end),
           'movimiento_id', u.movimiento_id, 'fecha', mb.fecha, 'monto', mb.monto, 'descripcion', mb.descripcion,
           'texto', case u.origen
                      when 'no' then format('Dijiste que el gasto%s del %s y el cargo del %s son dos compras.',
                                            coalesce(' de ' || x.proveedor, ''), fn_bandeja_dia(x.fecha), fn_bandeja_dia(mb.fecha))
                      when 'toque' then format('Gasto%s que anotaste en Operaciones el %s (%s): dijiste que es el cargo del %s que ya '
                                               'estaba registrado. No moví el libro.', coalesce(' de ' || x.proveedor, ''),
                                               fn_bandeja_dia(x.fecha), coalesce(p.nombre, 'sin obra'), fn_bandeja_dia(mb.fecha))
                      else format('Gasto%s que anotaste en Operaciones el %s (%s): es el cargo del %s que ya estaba registrado. No moví '
                                  'el libro%s.', coalesce(' de ' || x.proveedor, ''), fn_bandeja_dia(x.fecha),
                                  coalesce(p.nombre, 'sin obra'), fn_bandeja_dia(mb.fecha),
                                  case when x.anulado then '' when x.archivo then '; su foto queda como comprobante'
                                       else '; si subes su foto queda como comprobante' end) end
                    || case when x.anulado then ' Ojo: ese gasto está anulado en Operaciones.' else '' end,
           'el', u.creado_el, 'asiento', a.numero))
    from puente_en_banco u
    join movimientos_banco mb on mb.id = u.movimiento_id
    join recibos r on r.id = u.recibo_id
    left join proyectos p on p.id = btrim(r.proyecto_id)
    left join asientos a on a.id = u.asiento_id
    cross join lateral (select nullif(btrim(r.proveedor), '') as proveedor, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha,
                               nullif(btrim(r.ruta), '') is not null as archivo, coalesce(r.estado = 'anulado', false) as anulado,
                               (r.estado is distinct from 'anulado'
                                and (r.estado is distinct from 'sin_foto' or nullif(btrim(r.ruta), '') is not null)) as foto) x
   where u.origen = any (p_origenes) and u.suelto_el is null
     and (u.origen = 'no'
          or (a.camino not in ('reverso', 'reverso_automatico')
              and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')))
     -- (23-dic, revisión) las de los últimos 14 días que valen (su cargo casado con ESE asiento); Y LA QUE TIENE EN ROJO EL
     -- CUADRE 26 de fn_bandeja_control (su sello, su cargo ya no registrado con ese asiento, o el gasto ya no dice lo mismo que
     -- el registro), POR VIEJA QUE SEA: lo que frena el cierre tiene que poder separarse desde la pantalla. Las tres
     -- condiciones son las de ese cuadre
     and ((u.creado_el > now() - interval '14 days'
           and (u.origen = 'no' or (mb.estado = 'casado' and mb.asiento_id = u.asiento_id)))
          or (u.origen <> 'no'
              and (u.sello is distinct from fn_puentes_en_banco_sello(u)
                   or not (mb.estado = 'casado' and mb.asiento_id is not distinct from u.asiento_id)
                   or (r.estado is distinct from 'anulado'
                       and not coalesce((fn_puentes_en_banco_igual(u.recibo_id, u.asiento_id)->>'igual')::boolean, false)))));
end $$;
revoke execute on function public.fn_bandeja_uniones(text[]) from public, anon, service_role;
grant  execute on function public.fn_bandeja_uniones(text[]) to authenticated;
comment on function public.fn_bandeja_uniones(text[]) is 'c17: (C-F44) los renglones de las uniones de un gasto de Operaciones con su cargo ya registrado (por la rutina: solo; con el toque del dueño: toque) y de los pares de los que dijo «son dos compras» (no), de los últimos 14 días y mientras valgan (o más viejas, si tienen en rojo el cuadre 26), para fn_bandeja_leer. Solo lee.';

create or replace function public.fn_bandeja_leer(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg       bandeja_config;
  u         record;
  x         jsonb;
  c         jsonb;
  rec       jsonb;
  dim       jsonb;
  ctx       jsonb;
  v_k       text;
  v_id      uuid;
  v_base    jsonb;
  v_tarj    jsonb;
  v_tk      text[] := '{}';     -- (las tarjetas se juntan en arreglos y se arman al final: pegar jsonb a jsonb en cada vuelta
  v_tv      jsonb[] := '{}';    --  copia todo lo anterior, y con mil pendientes eso solo era un segundo)
  v_lista   jsonb[] := '{}';
  v_uids    uuid[];
  v_uentre  uuid[];
  v_grupos  jsonb := '[]'::jsonb;
  v_dep     jsonb := '[]'::jsonb;
  v_lotes   jsonb := '[]'::jsonb;
  v_ctl     jsonb := '[]'::jsonb;
  v_t80     text;
  v_sin     jsonb := '{}'::jsonb;
  v_faltan  uuid[] := '{}';
  v_res     jsonb;
  v_ids     jsonb := case when jsonb_typeof(p->'ids') = 'array' then p->'ids' end;
  v_entre   jsonb := case when jsonb_typeof(p->'entre') = 'array' then p->'entre' end;
  v_parte   boolean;
  v_max     int;
  v_n       int := 0;
  v_fin     timestamptz;
  v_corta   boolean := false;
  v_dias    jsonb := '{}'::jsonb;
  v_odia    jsonb;
  v_ono     text;
  v_hctx    jsonb := '{}'::jsonb;
  v_mes     jsonb;
  v_mesp    jsonb;
  v_mesu    jsonb;
  v_cctx    jsonb;
  v_eb      jsonb;              -- (23-dic, C-F44) los avisos de los gastos cuyo cargo ya estaba registrado (lectura entera)
  v_sf      jsonb;              -- (23-dic, cierre de C-F43) la regla de los gastos sin foto: el lote de esta llamada,
  v_sfo     uuid[];             --  los cargos que esa regla mira, en el orden en que se van a recomendar,
  v_sfg     jsonb;              --  lo de los cargos del grupo que se está recomendando,
  v_sfu     jsonb;              --  y lo de las tarjetas sueltas, de 24 en 24 (de la v_sfa a la v_sfb de v_sfo)
  v_sfa     int := 0;
  v_sfb     int := 0;
  v_sfi     int;
  v_sabe    text;
  c_libre   constant text[] := array['sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta'];
  c_lote    constant text[] := array['interes_tarjeta', 'cargo_banco', 'interes', 'cuota_prestamo'];
begin
  perform fn_bandeja_exigir_dueno();
  if current_user = 'service_role' then
    return null;
  end if;
  v_parte := v_ids is not null;
  v_max := case when coalesce(p->>'max', '') ~ '^[0-9]{1,5}$' then (p->>'max')::int end;
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 2500), 20), 4000) / 1000.0);
  select * into cfg from bandeja_config where id = 1;
  if v_ids is not null then
    select coalesce(array_agg(distinct e::uuid), '{}') into v_uids
      from jsonb_array_elements_text(v_ids) e where e ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$';
  end if;
  if v_entre is not null then
    select coalesce(array_agg(distinct e::uuid), '{}') into v_uentre
      from jsonb_array_elements_text(v_entre) e where e ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$';
  end if;
  -- (lo que las recomendaciones comparten: las facturas por cobrar, y qué pendientes pueden ser de un prestamista. 6b: va antes
  -- de lo barato, que lo usa para saber qué es de una línea de crédito)
  ctx := jsonb_build_object('facturas', fn_bandeja_facturas());
  begin
    ctx := ctx || jsonb_build_object('prest', fn_bandeja_prestamista_quiza(coalesce(v_uids, v_uentre)));
  exception when others then
    null;   -- sin eso, cada tarjeta lo mira por su cuenta (más lento, igual de bien)
  end;
  -- (23-dic, cierre de C-F43) LA REGLA DE LOS GASTOS DE OPERACIONES SIN FOTO, UNA VEZ POR LLAMADA para toda la Bandeja: de ella se
  -- saca, grupo a grupo, lo de sus tarjetas (abajo: v_sfu), y a cada una se le pasa lo suyo. Antes cada tarjeta hacía todas las
  -- cuentas otra vez: con la Bandeja llena y unos pocos gastos sin foto, la primera llamada pasaba del tope y la lectura entera
  -- tardaba cuatro o cinco veces más
  begin
    v_sf := fn_bandeja_sin_foto_lote(null);
  exception when others then
    v_sf := null;   -- sin eso, cada tarjeta lo mira por su cuenta (más lento, igual de bien)
  end;
  -- (23-dic, C-F44) LOS GASTOS DE OPERACIONES SIN FOTO CUYO CARGO YA ESTABA REGISTRADO y que no se unen solos: sus avisos, con sus
  -- botones (fn_bandeja_en_banco). Solo en la lectura entera: una llamada de seguir (ids) no los trae y la pantalla conserva los
  -- que tenía. Los que sí se unen solos los une la rutina (fn_bandeja_solo), que la pantalla llama al abrir
  if v_ids is null then
    begin
      v_eb := fn_bandeja_en_banco('{}'::jsonb)->'avisos';
    exception when others then
      v_eb := null;   -- no se pudo mirar ahora: la siguiente lectura lo dice
    end;
  end if;
  -- 1. LO BARATO de cada pendiente: de quién es (la contraparte) y qué pensaba c6. Con ello se sabe qué GRUPO forma con otros.
  --    (Cuando la pantalla pide unas tarjetas —ids—, solo las de esas: las pide por unidades enteras, como vinieron en «faltan» o
  --    todas las de una misma contraparte; así lo que cuesta una llamada de seguir va con lo pedido y no con la Bandeja entera)
  --    (24-dic) La contraparte, UNA vez por texto distinto y no por cargo (de) —las compras de una misma tienda lo comparten, y es lo
  --    que más cuesta de este paso—: lo que dice sale del texto, del tipo, del cheque y de si es un cargo o un abono, no del monto
  with mb as materialized (
         select b.id, b.fecha, b.fecha_transaccion, b.monto, b.propuesta, b.desc_norm, b.memo, b.tipo_banco, b.cheque,
                row(b.desc_norm, b.memo, sign(b.monto), b.tipo_banco, b.cheque)::text as clave
           from movimientos_banco b
          where b.estado = 'pendiente' and (v_uids is null or b.id = any (v_uids)) and (v_uentre is null or b.id = any (v_uentre))),
       de as materialized (
         select y.clave, fn_bandeja_contraparte(y.desc_norm, y.memo, y.monto, y.tipo_banco, y.cheque) as c
           from (select b.clave, min(b.desc_norm) as desc_norm, min(b.memo) as memo, min(b.monto) as monto, min(b.tipo_banco) as tipo_banco,
                        min(b.cheque) as cheque
                   from mb b group by b.clave) y)
  select coalesce(jsonb_agg(z.x order by z.fecha, z.id), '[]'::jsonb) into v_base
    from (select mb.id, mb.fecha,
                 jsonb_build_object('id', mb.id, 'f', mb.fecha, 'monto', mb.monto, 'motivo', coalesce(mb.propuesta->>'motivo', 'sin_propuesta'),
                                    'c', de.c,
                                    -- (cuarta vuelta) el día de la compra (para la obra del día) y la huella de cada opción de c6:
                                    -- con ella los botones de «Más opciones» registran por esta capa lo que Edgar leyó
                                    'fd', coalesce(mb.fecha_transaccion, mb.fecha),
                                    -- (6b) lo que la app sabe del prestamista de ese movimiento (solo de los pocos que pueden
                                    -- serlo): con ello la tarjeta dice `sabe` y `linea`, y lo de una línea no entra en un grupo
                                    'pr', case when ctx ? 'prest' and ctx->'prest' ? mb.id::text then fn_bandeja_prestamista(mb.desc_norm) end,
                                    'ops', (select jsonb_agg(fn_bandeja_opcion_huella(t.o) order by t.n)
                                              from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                             then mb.propuesta->'opciones' end) with ordinality as t(o, n))) as x
            from mb
            join de on de.clave = mb.clave) z;
  -- (23-dic, cierre de C-F43) los cargos que la regla de los gastos sin foto mira (los que c6 no explica de otra forma), en el
  -- orden en que las tarjetas sueltas se van a recomendar: por fecha, o como se pidieron (ids)
  if v_sf is not null then
    select coalesce(array_agg((t.x->>'id')::uuid order by i.pos, t.n), '{}') into v_sfo
      from jsonb_array_elements(v_base) with ordinality as t(x, n)
      left join (select e.id, min(e.pos) as pos
                   from jsonb_array_elements_text(coalesce(v_ids, '[]'::jsonb)) with ordinality as e(id, pos) group by e.id) i
        on i.id = t.x->>'id'
     where (t.x->>'monto')::numeric < 0 and t.x->>'motivo' in ('ticket_en_bandeja', 'sin_ticket');
  end if;
  -- (cuarta vuelta) LA OBRA DEL DÍA de cada fecha con cargos pendientes, una vez por llamada: la tarjeta la lleva (obra_dia) para
  -- que un grupo enseñe, compra por compra, a qué obra iría cada una con «la del día de cada uno» ANTES de confirmar
  -- (14-dic, C-F29, revisión: con el id de la obra, {id, nombre}: así se sabe si la recomendación de una tarjeta ya la miró)
  -- (24-dic: «materialized», para que de verdad sea UNA vez por fecha: sin él la base miraba la obra del día cargo por cargo)
  with d as materialized (
         select distinct t.x->>'fd' as f from jsonb_array_elements(v_base) as t(x)
          where (t.x->>'monto')::numeric < 0 and t.x->'c'->>'clase' in ('comercio', 'zelle_a') and t.x->>'fd' is not null),
       o as materialized (
         select d.f, fn_bandeja_obra_del_dia(d.f::date) as ob from d)
  select coalesce(jsonb_object_agg(o.f, jsonb_build_object('id', o.ob->>'proyecto_id', 'nombre', o.ob->>'nombre')), '{}'::jsonb) into v_dias
    from o
   where o.ob->>'nombre' is not null;
  -- (14-dic, C-F30) LO QUE CADA OBRA PUEDE LLEVAR (su contrato, su presupuesto de material y lo ya gastado), una vez por llamada
  -- para todas: el tope de sensatez de cada compra que se le propondría (fn_bandeja_obra_cabe). Las de esos días y las que están en
  -- marcha (la de una visita o la firme de la IA de antes también se miran: sin ellas aquí, cada tarjeta las leería otra vez)
  ctx := ctx || jsonb_build_object('topes', fn_bandeja_obra_topes(array(select e.value->>'id' from jsonb_each(v_dias) e
                                                                        union
                                                                        select pj.id from proyectos pj where pj.estado in ('aprobado', 'ejecucion', 'pausa'))));
  -- 2. LAS RECOMENDACIONES, por UNIDADES: un grupo de cargos de una misma contraparte (o un lote de c6) se recomienda ENTERO o
  --    no se recomienda (lo que dice el grupo sale de lo que dicen todas sus tarjetas); lo demás, de uno en uno. Primero los
  --    grupos, del más grande al más chico (es lo que la pantalla enseña arriba), y después el resto por fecha; o, si la
  --    pantalla pide unos (ids), las unidades de esos, en su orden. El reloj se mira entre unidad y unidad.
  for u in
    with b as (select t.x, t.n,
                      -- (6b) LO DE UNA LÍNEA DE CRÉDITO dada de alta va SIEMPRE de uno en uno: cada pago lleva sus intereses (con
                      -- dos pagos esperando salía un grupo «una respuesta vale para todos», que no podía registrar ninguno)
                      case when t.x->'pr'->>'por' = 'linea' then 'M:' || (t.x->>'id')
                           when t.x->>'motivo' = any (c_lote) then 'L:' || (t.x->>'motivo')
                           when t.x->'c'->>'clave' is not null and t.x->'c'->>'clase' in ('comercio', 'zelle_a')
                                and (t.x->>'monto')::numeric < 0 and t.x->>'motivo' = any (c_libre) then 'G:' || (t.x->'c'->>'clave')
                           else 'M:' || (t.x->>'id') end as uk
                 from jsonb_array_elements(v_base) with ordinality as t(x, n)),
         i as (select e.id, min(e.pos) as pos from jsonb_array_elements_text(coalesce(v_ids, '[]'::jsonb)) with ordinality as e(id, pos) group by e.id),
         un as (select b.uk, count(*) as n, sum(abs((b.x->>'monto')::numeric)) as total, min(b.n) as primero,
                       jsonb_agg(b.x order by b.n) as xs, min(i.pos) as pedido
                  from b left join i on i.id = b.x->>'id'
                 group by b.uk)
    select un.uk, un.xs
      from un
     where not v_parte or un.pedido is not null
     order by case when v_parte then un.pedido end,
              (un.n >= 2) desc, case when un.n >= 2 then un.n end desc, case when un.n >= 2 then un.total end desc, un.primero
  loop
    if v_n > 0 and (clock_timestamp() > v_fin or (v_max is not null and v_n >= v_max)) then
      v_corta := true;
    end if;
    -- (14-dic, C-F29, segunda revisión) LO QUE LA OBRA DE ESE DÍA PIDE MIRAR DE UN GRUPO, una vez por grupo y no en cada tarjeta:
    -- lo ya registrado de su contraparte (hist: fn_bandeja_obra_dia_hist) y si cada uno de sus cargos se repite cada mes por el
    -- mismo monto (mes: fn_bandeja_obra_dia_mes, todos en UNA consulta; tarjeta por tarjeta se leía la cuenta entera en cada una).
    -- Con la Bandeja de un cierre, mirarlo en cada compra de una tienda llevaba la primera lectura por encima del tope. Solo si
    -- alguno de sus cargos es de un día con la cuadrilla en una sola obra: es lo único que lo usa
    -- (El «cada mes» se mira grupo por grupo mientras van los grupos de varias compras —la primera lectura recomienda entero el más
    -- grande y corta por reloj: no se mira lo que no llegará a recomendar—; en una lectura por partes —ids—, o al llegar a la primera
    -- compra suelta, el de TODAS las que quedan, de una vez: v_mesp)
    v_hctx := '{}'::jsonb;
    v_mesu := '{}'::jsonb;
    if not v_corta and u.uk like 'G:%' then
      select coalesce(jsonb_object_agg(t.y->>'id', t.y->'c'->>'clave'), '{}'::jsonb) into v_mes
        from jsonb_array_elements(u.xs) t(y)
       where (t.y->>'monto')::numeric < 0 and v_dias ? (t.y->>'fd');
      if v_mes <> '{}'::jsonb then
        if v_mesp is null and (v_parte or jsonb_array_length(u.xs) = 1) then
          select fn_bandeja_obra_dia_mes(coalesce(jsonb_object_agg(t.x->>'id', t.x->'c'->>'clave'), '{}'::jsonb)) into v_mesp
            from jsonb_array_elements(v_base) as t(x)
           where (t.x->>'monto')::numeric < 0 and t.x->'c'->>'clase' in ('comercio', 'zelle_a') and t.x->'c'->>'clave' is not null
             and v_dias ? (t.x->>'fd');
        end if;
        v_hctx := jsonb_build_object('hist', jsonb_build_object('clave', substr(u.uk, 3), 'v', fn_bandeja_obra_dia_hist(substr(u.uk, 3))));
        v_mesu := case when v_mesp ?& array(select jsonb_object_keys(v_mes)) then v_mesp else fn_bandeja_obra_dia_mes(v_mes) end;
      end if;
    end if;
    -- (23-dic, cierre de C-F43) LO DE LOS CARGOS DE ESTA UNIDAD EN LA REGLA DE LOS GASTOS SIN FOTO (solo si se va a recomendar): lo
    -- de un grupo, de una vez; lo de una tarjeta suelta, con lo de las 23 que vienen detrás (pedirlo de una en una costaba medio
    -- milisegundo por tarjeta, casi todo en preparar la consulta)
    v_sfg := null;
    if not v_corta and v_sf is not null then
      if jsonb_array_length(u.xs) > 1 then
        v_sfg := fn_bandeja_sin_foto_de(array(select (t.y->>'id')::uuid from jsonb_array_elements(u.xs) t(y)
                                               where (t.y->>'monto')::numeric < 0), v_sf);
      else
        v_sfi := array_position(v_sfo, (u.xs->0->>'id')::uuid);
        if v_sfi is not null and not (v_sfi between v_sfa and v_sfb) then
          v_sfa := v_sfi;
          v_sfb := v_sfi + 23;
          v_sfu := fn_bandeja_sin_foto_de(v_sfo[v_sfa : v_sfb], v_sf);
        end if;
      end if;
    end if;
    for x in select value from jsonb_array_elements(u.xs) loop
      c := x->'c';
      v_id := (x->>'id')::uuid;
      -- (a cada tarjeta, solo lo suyo: pasarle lo de todo su grupo era copiar cientos de veces lo mismo)
      v_cctx := v_hctx || case when v_mesu ? (x->>'id') then jsonb_build_object('mes', jsonb_build_object(x->>'id', v_mesu->(x->>'id')))
                               else '{}'::jsonb end;
      if v_corta then
        v_faltan := v_faltan || v_id;
        rec := null;
        continue when v_parte;   -- (lo pedido que no dio tiempo: la pantalla conserva lo que tenía y lo vuelve a pedir)
      else
        -- (23-dic: y lo suyo de la regla de los gastos sin foto, si ya se miró arriba; un nulo dice «ya se miró: nada». Si no se
        -- miró —no se pudo, o no es un cargo de los de v_sfo—, la tarjeta lo mira por su cuenta si le toca)
        rec := fn_bandeja_recomendar(v_id, ctx || jsonb_build_object('c', c) || v_cctx
                                           || case when v_sfg is not null then jsonb_build_object('sf', v_sfg->(x->>'id'))
                                                   when v_sf is not null and jsonb_array_length(u.xs) = 1
                                                        and array_position(v_sfo, v_id) between v_sfa and v_sfb
                                                        then jsonb_build_object('sf', v_sfu->(x->>'id'))
                                                   else '{}'::jsonb end);
        v_n := v_n + 1;
      end if;
      select jsonb_strip_nulls(jsonb_build_object('dimelo_id', q.id, 'estado', q.estado, 'frase', q.frase, 'accion', q.accion, 'datos', q.datos,
                                                  'texto', q.texto, 'porque', q.porque, 'falta', q.falta, 'recordar', q.recordar,
                                                  -- (lo que le falta lo escribió la IA, no la base: la tarjeta lo dice)
                                                  'falta_de_la_ia', case when q.uso->>'falta_de_la_ia' = 'true' then true end,
                                                  -- (6b) el pago de una línea de crédito que entendió el «Dímelo»: pide sus intereses
                                                  'pide', case when q.estado = 'pendiente' and q.accion = 'prestamo'
                                                                    and jsonb_typeof(q.datos->'pide') = 'array' then q.datos->'pide' end,
                                                  'pide_obra', case when q.estado = 'pendiente' and q.falta is not null then true end))
        into dim
        from bandeja_dimelo q
       where q.movimiento_id = v_id and q.estado in ('pendiente', 'sin_propuesta') and q.creado_el > now() - interval '7 days'
         and not exists (select 1 from bandeja_dimelo z where z.movimiento_id = q.movimiento_id and z.creado_el > q.creado_el)
       order by q.creado_el desc limit 1;
      if not found then
        dim := null;
      end if;
      -- lo que la tarjeta recomienda, en una clave: con ella se ve si las de un grupo dicen lo mismo
      v_k := case rec->>'accion'
               when 'gasto' then 'gasto|' || coalesce(rec->'datos'->>'cuenta', '')
               when 'personal' then 'personal|'
               when 'cuadrilla' then 'cuadrilla|' || coalesce(rec->'datos'->>'usuario_id', '')
               when 'contratista' then 'contratista|' || coalesce(rec->'datos'->>'proveedor_id', '')
               when 'traspaso' then 'traspaso|' || coalesce(rec->'datos'->>'cuenta', '')
             end;
      if rec ? 'sin_alta' then
        v_sin := v_sin || jsonb_build_object(rec->>'sin_alta', coalesce((v_sin->>(rec->>'sin_alta'))::int, 0) + 1);
      end if;
      -- (cuarta vuelta) LO QUE LA APP SABE de ese dinero, para «Más opciones»: el banco mismo nombra a un prestamista, o dice que
      -- lo manda el propio Edgar. Con ello la pantalla no pinta los botones del banco que lo cobrarían como el pago de un cliente
      v_sabe := case when (x->>'monto')::numeric > 0 and x->>'motivo' = 'aporte_edgar' then 'edgar'
                     when jsonb_typeof(x->'pr') = 'object' then 'prestamista' end;
      -- (14-dic, C-F29, revisión) LA OBRA DEL DÍA DE ESTA TARJETA: la que le pondría «la del día de cada uno» de su grupo (la de
      -- las horas de la cuadrilla ese día), si este cargo puede llevarla; si no, por qué (obra_no). Lo dice su recomendación
      -- cuando la miró (una cuenta de obra sin obra propia). En un grupo, si la recomendación no la miró (es otra cosa, no la
      -- hay, es solo un aviso, o trae otra obra), se mira aquí: Edgar puede elegir para todo el grupo una cuenta de obra, y
      -- fn_bandeja_grupo deja entonces cada cargo que no puede llevarla. Mientras la tarjeta se piensa (pensando), no se sabe
      -- todavía
      -- (14-dic, C-F29, tercera revisión) «LA RECOMENDACIÓN YA LA MIRÓ» ES SÍ O NO, NUNCA NULO: sin recomendación (un comercio que
      -- no se reconoce) o con solo un aviso (la cuota de un prestamista, la IA de antes repartida en dos cuentas, lo que se
      -- deshizo), la condición salía nula, el «no» de abajo también, y no se miraba nada: la tarjeta seguía con la obra de la
      -- cuadrilla y el grupo nunca decía falta_obra (la revisión de C-F30 le había puesto solo el tope). Ahora nulo es «no la
      -- miró»: se mira aquí, con lo que ya se leyó una vez por grupo (lo ya registrado de su contraparte, «se repite cada mes»)
      v_odia := case when (x->>'monto')::numeric < 0 and c->>'clase' in ('comercio', 'zelle_a') then v_dias->(x->>'fd') end;
      v_ono := null;
      if v_odia is not null and not v_corta then
        if rec ? 'obra_no' then
          v_ono := rec->>'obra_no';
        elsif u.uk like 'G:%'
              and not coalesce((rec->>'accion' = 'contratista'
                                or (rec->>'accion' = 'gasto'
                                    and (select k.regla_obra from cuentas k where k.codigo = rec->'datos'->>'cuenta') = 'obligatoria'))
                               and coalesce(rec->'datos'->>'proyecto_id', v_odia->>'id') = v_odia->>'id', false) then
          v_ono := fn_bandeja_obra_dia_no(v_id, jsonb_build_object('c', c)
                                                || case when ctx ? 'prest' then jsonb_build_object('prest', ctx->'prest') else '{}'::jsonb end
                                                || v_cctx);
          -- (14-dic, C-F30) y si cabe en esa obra (el tope de sensatez), como lo mirará el grupo (con la cuenta de lo que la
          -- tarjeta recomienda: el pago a un subcontratista, 5200; otra cosa, o sin recomendación, no se sabe qué es: su contrato.
          -- Si Edgar decide el grupo como material, el grupo lo mira con esa cuenta y deja el que no cabe, diciendo por qué)
          if v_ono is null then
            v_ono := fn_bandeja_obra_cabe(v_odia->>'id', (x->>'monto')::numeric,
                                          case rec->>'accion' when 'gasto' then rec->'datos'->>'cuenta' when 'contratista' then '5200' end,
                                          ctx->'topes');
          end if;
        end if;
      end if;
      v_tk := v_tk || v_id::text;
      v_tv := v_tv || jsonb_strip_nulls(jsonb_build_object(
                  'clave', c->>'clave', 'nombre', c->>'nombre', 'clase', c->>'clase', 'rec', rec - 'sin_alta', 'dimelo', dim,
                  'ops', x->'ops', 'sabe', v_sabe,
                  -- (6b) LO DE UNA LÍNEA DE CRÉDITO dada de alta se dice (`linea`: la pantalla no habla de «la cuota de un
                  -- préstamo») y no se recuerda (`no_recordar`: la pantalla no ofrece la casilla; fn_bandeja_recordar no guarda nada)
                  'linea', case when x->'pr'->>'por' = 'linea' then true end,
                  'no_recordar', case when x->'pr'->>'por' = 'linea' then true end,
                  -- (14-dic, C-F29: no, si a esa tarjeta no se le propone la obra de ese día; obra_no dice por qué)
                  'obra_dia', case when v_ono is null then v_odia->>'nombre' end,
                  'obra_no', v_ono,
                  -- (pensando: su recomendación no dio tiempo en esta llamada; viene en la siguiente)
                  'pensando', case when v_corta then true end,
                  'deshecho', case when exists (select 1 from bandeja_hechos h where h.movimiento_id = v_id and h.deshecho_el is not null)
                                   then true end));
      v_lista := v_lista || jsonb_build_object('id', v_id, 'f', x->>'f', 'monto', x->'monto', 'clave', c->>'clave', 'nombre', c->>'nombre',
                                               'clase', c->>'clase', 'motivo', x->>'motivo', 'u', u.uk, 'ev', not v_corta,
                                               'acc', rec->>'accion', 'k', v_k, 'fte', rec->>'fuente', 'pide', rec->'pide',
                                               'pm', rec->'pide_motivo', 'po', rec->'pide_obra', 'no', v_ono,
                                               'od', case when v_odia is not null and v_ono is null then true end,
                                               'av', case when rec ? 'aviso' then true end);
    end loop;
  end loop;
  select coalesce(jsonb_object_agg(t.k, t.v), '{}'::jsonb) into v_tarj from unnest(v_tk, v_tv) as t(k, v);
  -- 3. LOS GRUPOS DE CARGOS: dos o más pendientes de la misma contraparte, de los que c6 no dice otra cosa. Su recomendación
  --    es la de SUS TARJETAS cuando coinciden (todas las que dicen algo, y al menos seis de cada diez); «pendiente» si todavía
  --    no dio tiempo a mirarlas.
  select coalesce(jsonb_agg(z.g order by z.n desc, z.total), '[]'::jsonb) into v_grupos
    from (select a.n, a.total,
                 jsonb_strip_nulls(jsonb_build_object(
                   'clave', a.clave, 'nombre', a.nombre, 'clase', a.clase, 'n', a.n, 'total', a.total, 'movimientos', a.movs,
                   'solo_ok', case when a.clase = 'comercio' then true end,
                   'pendiente', case when not a.ev then true end,
                   'mixto', case when a.ev and a.nk > 1 then true end,
                   'memoria', (select jsonb_build_object('accion', bm.accion, 'datos', bm.datos, 'texto', bm.texto, 'solo', bm.solo)
                                 from bandeja_memoria bm where bm.clave = a.clave and bm.activa),
                   -- (14-dic, C-F29, revisión) a cuántas de sus tarjetas no se les propone la obra de ese día, y por qué si es lo mismo
                   -- para todas: el texto lo dice, y a las demás «la del día de cada uno» les sigue poniendo la suya
                   'rec', case when a.ev and a.nk = 1 and a.nr * 10 >= a.n * 6
                               then fn_bandeja_grupo_rec(a.k, coalesce(a.fte, 'app'), a.npo = a.n,
                                                         case when a.nno > 0 then jsonb_strip_nulls(jsonb_build_object('n', a.nno, 'de', a.n, 'por', a.vno)) end) end,
                   -- (y si a NINGUNA se le pondría la obra de ese día porque a alguna no se le propone, el grupo no ofrece «la del día de
                   -- cada uno», tampoco con otra categoría que elija Edgar: no avanzaría. Con una sola que la lleve, la sigue ofreciendo)
                   'falta_obra', case when a.nno > 0 and a.nod = 0 then true end)) as g
            from (select y->>'clave' as clave, min(y->>'nombre') as nombre, min(y->>'clase') as clase, count(*) as n,
                         sum((y->>'monto')::numeric) as total, jsonb_agg(y->>'id' order by y->>'f', y->>'id') as movs,
                         count(distinct y->>'k') as nk, count(y->>'k') as nr, min(y->>'k') as k,
                         mode() within group (order by y->>'fte') as fte,
                         bool_and((y->>'ev')::boolean) as ev, count(*) filter (where y->>'po' = 'true') as npo,
                         count(*) filter (where y->>'no' is not null) as nno, count(*) filter (where y->>'od' = 'true') as nod,
                         case when count(distinct y->>'no') = 1 then min(y->>'no') end as vno
                    from unnest(v_lista) as y
                   -- (lo que el banco ya reconoce va en su lote; lo que se contesta en otra parte no entra en un grupo)
                   where y->>'u' like 'G:%' and (not (y->>'ev')::boolean or (y->>'acc' is distinct from 'banco' and y->>'av' is null))
                   group by y->>'clave'
                  having count(*) >= 2) a) z;
  -- LOS DEPÓSITOS DE UN MISMO PAGADOR (un procesador de tarjetas, un cliente por Zelle o por transferencia): juntos a la vista,
  -- pero cada uno con su respuesta
  if not v_parte then
    select coalesce(jsonb_agg(z.g order by z.n desc, z.total desc), '[]'::jsonb) into v_dep
      from (select count(*) as n, sum((y->>'monto')::numeric) as total,
                   jsonb_build_object('clave', y->>'clave', 'nombre', min(y->>'nombre'), 'clase', min(y->>'clase'), 'n', count(*),
                                      'total', sum((y->>'monto')::numeric), 'movimientos', jsonb_agg(y->>'id' order by y->>'f', y->>'id'),
                                      'uno_a_uno', true) as g
              from unnest(v_lista) as y
             where y->>'clave' is not null and y->>'clase' in ('zelle_de', 'deposito', 'procesador') and (y->>'monto')::numeric > 0
             group by y->>'clave'
            having count(*) >= 2) z;
  end if;
  -- LOS LOTES de c6: lo que c6 ya reconoce igual en varios (intereses, cargos del banco, cuotas): aceptar todos de una vez.
  select coalesce(jsonb_agg(z.g order by z.n desc), '[]'::jsonb) into v_lotes
    from (select count(*) as n,
                 jsonb_build_object('clave', 'M:' || (y->>'motivo'), 'clase', 'lote', 'n', count(*), 'total', sum((y->>'monto')::numeric),
                                    'movimientos', jsonb_agg(y->>'id' order by y->>'f', y->>'id'),
                                    'nombre', case y->>'motivo' when 'interes_tarjeta' then 'Intereses de la tarjeta'
                                                                when 'cargo_banco' then 'Cargos del banco'
                                                                when 'interes' then 'Intereses que paga el banco'
                                                                else 'Cuotas de préstamos' end,
                                    'rec', jsonb_build_object('accion', 'banco', 'fuente', 'banco',
                                                              'texto', 'El banco ya los reconoce: se registra cada uno como dice su tarjeta.')) as g
            from unnest(v_lista) as y
           where y->>'u' like 'L:%' and (y->>'ev')::boolean and y->>'acc' = 'banco' and y->>'pide' is null and y->>'pm' is null
           group by y->>'motivo'
          having count(*) >= 2) z;
  -- LO DEL CONTROL que Edgar tiene que saber, en llano (lo demás lo ve quien pega, en v_bandeja_control)
  -- (23-dic, revisión) LA TAREA QUE REGISTRA SOLA NO PUDO REGISTRAR ALGÚN CARGO (cada uno va aparte: los demás entraron): cuáles
  -- son (día, monto, cómo lo escribe el banco), de los que SIGUEN esperando, y que esperan su respuesta en su tarjeta
  select case when count(*) > 0
              then format('La tarea que registra sola no pudo registrar %s: %s%s. %s tu respuesta en su tarjeta.',
                          case when count(*) = 1 then 'un cargo' else count(*) || ' cargos' end,
                          string_agg(format('el del %s por %s («%s»)', fn_bandeja_dia(q.fecha), fn_bandeja_usd(abs(q.monto)),
                                            btrim(left(coalesce(q.descripcion, ''), 40))), '; ' order by q.n) filter (where q.n <= 3),
                          case when count(*) > 3 then format('; y %s más', count(*) - 3) else '' end,
                          case when count(*) = 1 then 'Espera' else 'Esperan' end) end
    into v_t80
    from (select mb.fecha, mb.monto, mb.descripcion, row_number() over (order by mb.fecha, abs(mb.monto), mb.id) as n
            from bandeja_config g
            cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'fallidas') = 'array'
                                                         then g.solo_ultimo->'fallidas' else '[]'::jsonb end) y(e)
            join movimientos_banco mb on mb.id::text = y.e->>'movimiento_id' and mb.estado = 'pendiente'
           where g.id = 1 and not (y.e ? 'recibo')) q;
  select coalesce(jsonb_agg(jsonb_build_object('orden', k.orden, 'nivel', k.nivel, 'texto', k.texto) order by k.orden), '[]'::jsonb) into v_ctl
    from (select t.orden, t.nivel,
                 case t.orden
                   when 20 then 'Algo entró solo que no debía entrar solo. Míralo abajo, en «Registrado solo», y deshazlo.'
                   -- (23-dic, revisión) el cuadre 25 también frena el cierre, y aquí no se decía (salía la frase de «no cuadra»)
                   when 25 then 'Un gasto de Operaciones está dos veces en el libro. Hay que deshacer uno de sus dos registros: si no lo '
                                'encuentras abajo, en lo que se registró, avisa a quien te lleva la app.'
                   when 26 then 'Un gasto unido a un cargo ya no dice lo mismo que su registro. Míralo abajo y sepáralo o corrígelo.'
                   when 50 then 'Hay una regla «que entre solo» que no debería estar. Apágala abajo, en «Lo que recuerdo».'
                   when 60 then format('%s cosa(s) que registraste aquí se cambiaron después por otro lado: vuelve a mirarlas en Banco → Movimientos.', t.filas)
                   when 70 then 'Registraste dinero de un préstamo que todavía no está dado de alta en la app. Darlo de alta no se hace desde '
                                'aquí: pídeselo a quien te lleva la app (una vez, con su contrato). Mientras tanto no se pierde nada: sus '
                                'cuotas se te preguntan una a una, y no se pueden repartir entre lo que baja la deuda y los intereses.'
                   -- (23-dic, revisión) ya no promete que «entra igual al abrir la Bandeja»: si el fallo es de un cargo, tampoco
                   -- entra desde la pantalla. Se dice cuál no entró y que espera su respuesta; y si la corrida entera falló, que
                   -- lo que no entró sigue en la Bandeja
                   when 80 then concat_ws(' ',
                     case when cfg.solo_ultimo ? 'error'
                          then 'La tarea que registra sola tuvo un fallo la última vez. Lo que no entró solo sigue en la Bandeja, '
                               'esperando tu respuesta en su tarjeta.' end,
                     v_t80,
                     case when not (cfg.solo_ultimo ? 'error') and v_t80 is null
                          then 'La tarea que registra sola no pudo unir un gasto de Operaciones a su cargo ya registrado: el gasto sigue '
                               'esperando.' end)
                   else 'El control de la Bandeja no cuadra: no registres nada más desde aquí hasta que se revise.' end as texto
            from fn_bandeja_control() t
           where not t.ok and t.orden in (10, 20, 25, 26, 30, 40, 50, 60, 70, 80)) k;
  select v_ctl || coalesce(jsonb_agg(jsonb_build_object('orden', 75, 'nivel', 'aviso', 'texto', format(
           '%s de un préstamo de %s que todavía no está dado de alta en la app. Darlo de alta no se hace desde aquí: pídeselo a quien te '
           'lleva la app (una vez, con su contrato). Desde entonces sus cuotas se reparten solas entre lo que baja la deuda y los '
           'intereses; mientras tanto %s.',
           case when e.value::int = 1 then '1 cargo parece la cuota' else e.value || ' cargos parecen cuotas' end, e.key,
           case when e.value::int = 1 then 'espera en la Bandeja, y no es un gasto entero' else 'esperan en la Bandeja, y no son un gasto entero' end))
           order by e.key),
           '[]'::jsonb)
    into v_ctl
    from jsonb_each_text(v_sin) e;
  v_res := jsonb_build_object(
    'version', fn_bandeja_version(),
    -- (23-dic, revisión) solo_sin_foto: la casilla de «que el cargo que cuadra exacto con un gasto de Operaciones sin foto entre
    -- solo» (fn_bandeja_config la cambia; hasta hoy la pantalla no podía saber cómo estaba)
    'config', jsonb_build_object('solo', cfg.solo, 'solo_tope', cfg.solo_tope, 'dimelo', cfg.dimelo,
                                 'solo_sin_foto', coalesce(cfg.solo_sin_foto, false),
                                 'c10', to_regprocedure('public.fn_jornal_pago(jsonb)') is not null, 'solo_ultimo', cfg.solo_ultimo),
    'tarjetas', v_tarj,
    'grupos', v_lotes || v_grupos || v_dep,
    -- (parte: la pantalla pidió unas tarjetas —ids—; lo demás lo conserva. faltan: las que no dio tiempo a recomendar, en su
    -- orden: se piden otra vez con {ids: faltan}. parcial: quedó alguna)
    'parte', v_parte,
    'faltan', to_jsonb(v_faltan),
    'parcial', cardinality(v_faltan) > 0,
    -- LO YA REGISTRADO CUYO RECIBO LLEGÓ DESPUÉS y no se cambió solo: el gasto está dos veces hasta que Edgar diga
    'recibos', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                         'movimiento_id', mb.id, 'fecha', mb.fecha, 'monto', mb.monto, 'descripcion', mb.descripcion,
                         'registrado', (select h.texto from bandeja_hechos h
                                         where h.movimiento_id = mb.id and h.deshecho_el is null order by h.el desc limit 1),
                         'otro', case when exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'tickets') = 'array'
                                                                                           then mb.propuesta->'tickets' else '[]'::jsonb end) t
                                                    where t ? 'otro_total')
                                      then 'Hay un recibo de ese comercio con otro total: ¿se leyó sin el impuesto? Corrige su total en la app y '
                                           'aquí saldrá para cambiarlo.' end,
                         'opciones', (select coalesce(jsonb_agg(jsonb_build_object(
                                               'opcion', (t.n - 1)::int, 'huella', fn_bandeja_opcion_huella(t.o),
                                               'es', case when t.o->>'llamar' = 'fn_banco_casar_con' then 'recibo' else 'otra' end,
                                               'texto', fn_bandeja_opcion_texto(t.o, mb.monto, mb.id)) order by t.n), '[]'::jsonb)
                                        from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                       then mb.propuesta->'opciones' else '[]'::jsonb end) with ordinality as t(o, n)
                                       where t.o->>'llamar' in ('fn_banco_casar_con', 'fn_banco_duplicado'))))
                         order by mb.fecha, mb.id), '[]'::jsonb)
                  from movimientos_banco mb
                 where mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket'),
    -- (23-dic, C-F44) y LOS GASTOS DE OPERACIONES QUE LA RUTINA UNIÓ A SU CARGO YA REGISTRADO: no son un registro (no hay fila en
    -- bandeja_hechos ni hecho_id: el libro no se movió); salen de la tabla del enlace, mientras la unión valga (sin soltar, con
    -- el asiento del cargo vivo y el cargo casado con él). Cada uno lleva `union` {recibo, movimiento_id, fila, origen,
    -- tiene_foto}: su botón es «Separar» (fn_bandeja_unir), no «Deshacer»
    'solos', (select coalesce(jsonb_agg(s.o order by s.el desc), '[]'::jsonb)
                from (select h.el,
                             jsonb_build_object('hecho_id', h.id, 'movimiento_id', h.movimiento_id, 'fecha', mb.fecha,
                                                'monto', h.monto, 'descripcion', mb.descripcion, 'texto', h.texto, 'el', h.el,
                                                'asiento', a.numero, 'corrio', h.corrio, 'clave', h.memoria_clave,
                                                'nombre', substring(h.memoria_clave from '^[A-Z]+[<>]?:(.*)$')) as o
                        from bandeja_hechos h
                        join movimientos_banco mb on mb.id = h.movimiento_id
                        left join asientos a on a.id = h.asiento_id
                       where h.solo and h.deshecho_el is null
                         -- (23-dic, revisión) SOLO LO QUE SIGUE REGISTRADO ASÍ (como «recientes»): lo que se deshizo en Banco ya
                         -- no está registrado y no se enseña como si lo estuviera (su cargo espera otra vez en su tarjeta)
                         -- de los últimos 14 días; Y LO QUE TIENE EN ROJO EL CUADRE 20, por viejo que sea: se deshace aquí
                         and ((mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                               and h.el > now() - interval '14 days')
                              or h.id in (select w.hecho_id from fn_bandeja_solo_de_mas() w))
                      union all
                      select w.el, w.o from fn_bandeja_uniones(array['solo']) w) s),
    -- (con su clave: al deshacer se sabe si lo de esa contraparte «entra solo», para apagarlo o preguntarlo)
    -- (23-dic, C-F44) y lo que Edgar contestó de un gasto y su cargo ya registrado: «Sí, es este» (la unión con su toque:
    -- «Separar») y «Son dos compras» (el «no» vivo de ese par: «Quitar»), con su `union`, sin hecho_id
    'recientes', (select coalesce(jsonb_agg(s.o order by s.el desc), '[]'::jsonb)
                    from (select z.el,
                                 jsonb_strip_nulls(jsonb_build_object(
                                   'hecho_id', z.id, 'movimiento_id', z.movimiento_id, 'fecha', z.fecha, 'monto', z.monto,
                                   'descripcion', z.descripcion, 'texto', z.texto, 'el', z.el, 'fuente', z.fuente, 'tanda', z.tanda,
                                   'clave', z.memoria_clave)) as o
                            from (select h.id, h.movimiento_id, mb.fecha, h.monto, mb.descripcion, h.texto, h.el, h.fuente, h.tanda, h.memoria_clave
                                    from bandeja_hechos h
                                    join movimientos_banco mb on mb.id = h.movimiento_id
                                   where not h.solo and h.deshecho_el is null and h.el > now() - interval '14 days'
                                     and mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                                   order by h.el desc limit 300) z
                          union all
                          select w.el, w.o from fn_bandeja_uniones(array['toque', 'no']) w) s),
    -- LAS DECISIONES POR GRUPO (su tanda), para deshacerlas enteras con un solo porqué
    'tandas', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('tanda', t.tanda, 'n', t.n, 'monto', t.monto, 'el', t.el,
                                                            'nombre', t.nombre, 'texto', t.que, 'clave', t.clave)) order by t.el desc), '[]'::jsonb)
                 from (select h.tanda, count(*) as n, sum(h.monto) as monto, max(h.el) as el,
                              case when min(h.accion) = 'banco'
                                     then case when bool_and(h.datos->>'llamar' = 'fn_prestamo_cuota') then 'Cuotas de préstamos'
                                               else 'Lo que el banco ya reconocía' end
                                   when count(distinct h.memoria_clave) = 1 then min(substring(h.memoria_clave from '^[A-Z]+[<>]?:(.*)$'))
                                   else 'Varios' end as nombre,
                              case when count(distinct h.memoria_clave) = 1 and min(h.accion) <> 'banco' then min(h.memoria_clave) end as clave,
                              case min(h.accion)
                                when 'personal' then 'tuyos (personales)'
                                when 'gasto' then case when count(distinct h.datos->>'cuenta') = 1 then '«' || fn_bandeja_cuenta_llana(min(h.datos->>'cuenta')) || '»'
                                                       else 'gastos' end
                                when 'cuadrilla' then 'pagos a la cuadrilla'
                                when 'contratista' then 'pagos a un subcontratista'
                                when 'traspaso' then 'dinero entre tus cuentas'
                                else 'como decía cada tarjeta' end as que
                         from bandeja_hechos h
                         join movimientos_banco mb on mb.id = h.movimiento_id
                        where h.tanda is not null and h.deshecho_el is null and h.el > now() - interval '14 days'
                          and mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                        group by h.tanda
                       having count(*) >= 2) t),
    -- (obra: lo recordado va a una obra —nunca entra solo: la pantalla no ofrece la casilla—)
    'memoria', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                            'clave', bm.clave, 'nombre', bm.nombre, 'clase', bm.clase, 'accion', bm.accion,
                                            'texto', bm.texto, 'solo', bm.solo, 'veces', bm.veces,
                                            'obra', case when bm.datos ? 'obra' or bm.accion = 'contratista'
                                                              or (bm.accion = 'gasto' and (select k.regla_obra from cuentas k
                                                                                            where k.codigo = bm.datos->>'cuenta') = 'obligatoria')
                                                         then true end)) order by bm.nombre), '[]'::jsonb)
                  from bandeja_memoria bm where bm.activa),
    -- LAS TARIFAS de los procesadores que Edgar confirmó con un cobro, o que la app apuntó de uno (se pueden olvidar)
    'tarifas', (select coalesce(jsonb_agg(y - 'conf' order by y->>'proc', (y->>'pct')::numeric), '[]'::jsonb)
                  from jsonb_array_elements(cfg.tarifas) y
                 where coalesce((y->>'veces')::int, 0) > 0 or y->>'origen' = 'aprendida'),
    -- lo de la IA (c8) que quedó abierto en movimientos que esta capa ya registró: la pantalla lo cierra por la función de borde
    'ia_abiertas', (select coalesce(jsonb_agg(q.id order by q.creado_el), '[]'::jsonb)
                      from contador_propuestas q
                     where q.estado = 'pendiente'
                       and exists (select 1 from bandeja_hechos h join movimientos_banco mb on mb.id = h.movimiento_id
                                    where h.movimiento_id = q.movimiento_id and h.deshecho_el is null and mb.estado <> 'pendiente')),
    -- y lo que la IA tenía APROBADO con un asiento que la Bandeja deshizo: ya no tiene asiento vivo; la pantalla lo cierra igual
    'ia_caducar', (select coalesce(jsonb_agg(q.id order by q.creado_el), '[]'::jsonb)
                     from contador_propuestas q
                    where q.estado in ('aprobada', 'editada') and q.asiento_id is not null
                      and exists (select 1 from bandeja_hechos h
                                   where h.movimiento_id = q.movimiento_id and h.asiento_id = q.asiento_id and h.deshecho_el is not null)
                      and exists (select 1 from asientos r where r.reversa_a = q.asiento_id and r.camino in ('reverso', 'reverso_automatico'))),
    'control', v_ctl);
  if not v_parte then
    -- (lo fijo, que la pantalla conserva entre una llamada y otra)
    v_res := v_res || jsonb_build_object(
      -- (23-dic, C-F44) los avisos de los gastos de Operaciones cuyo cargo ya estaba registrado y no se unen solos
      'en_banco', jsonb_build_object('avisos', coalesce(v_eb, '[]'::jsonb)),
      'categorias', fn_bandeja_categorias(),
      'cuentas_propias', fn_bandeja_cuentas_propias(),
      'prestamos', (select coalesce(jsonb_agg(jsonb_build_object('id', pr.id, 'prestamista', pr.prestamista) order by pr.creado_el), '[]'::jsonb)
                      from prestamos pr),
      'cuadrilla', case when to_regprocedure('public.fn_jornal_pago(jsonb)') is null then '[]'::jsonb
                        else (select coalesce(jsonb_agg(jsonb_build_object('usuario_id', pf.id, 'nombre', pf.nombre) order by pf.nombre), '[]'::jsonb)
                                from perfiles pf where pf.rol <> 'dueno' and coalesce(pf.activo, true)) end,
      -- (a quién se le paga un subcontrato: con él, el pago sale con su nombre en el 1099)
      'proveedores', (select coalesce(jsonb_agg(jsonb_build_object('proveedor_id', pv.id, 'nombre', pv.nombre) order by lower(pv.nombre)), '[]'::jsonb)
                        from proveedores pv where pv.activo));
  end if;
  return v_res;
end $$;
revoke execute on function public.fn_bandeja_leer(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_leer(jsonb) to authenticated;
comment on function public.fn_bandeja_leer(jsonb) is 'c17: lo que la Bandeja nueva lee: la tarjeta de cada movimiento pendiente (contraparte, recomendación y propuesta del «Dímelo»), los grupos de cargos con la recomendación de sus tarjetas (si coinciden) y los depósitos de un mismo pagador (uno a uno), lo registrado cuyo recibo llegó después y espera su respuesta, lo que entró solo y lo contestado (14 días, con sus tandas), lo recordado, las tarifas confirmadas y lo del control que el dueño tiene que saber. Las recomendaciones van por reloj (ms: 2.5 s de fábrica) y por unidades (un grupo, entero): lo que no dio tiempo se devuelve en «faltan» y se pide otra vez con {ids}. Solo lee. (Cierre de la revisión del 23-dic) Su `config` trae también `solo_sin_foto` (la casilla de los gastos de Operaciones sin foto).';


-- LO QUE ENTRÓ SOLO FUERA DE LO PERMITIDO, FILA A FILA (23-dic, revisión): lo
-- que cuenta el cuadre 20 de fn_bandeja_control, con el id de cada registro,
-- para que fn_bandeja_leer lo enseñe en «Registrado solo» POR VIEJO QUE SEA (lo
-- que tiene un cuadre en rojo y frena el cierre tiene que poder deshacerse desde
-- la pantalla; antes, pasados 14 días, no salía en ninguna lista). LO QUE SE
-- DESHIZO EN BANCO NO CUENTA: su asiento está reversado y su cargo ya no está
-- registrado con él (espera otra vez, o tiene otro asiento): ya no «entró
-- solo». Es del aviso 60, y no deja el cuadre en rojo ni frena el cierre (antes
-- sí: el cargo que entró con su gasto de Operaciones sin foto y se deshizo en
-- Banco quedaba en rojo sin nada que tocar).
create or replace function public.fn_bandeja_solo_de_mas()
returns table (hecho_id uuid, fecha date, monto numeric, descripcion text)
language sql stable
set search_path = public, pg_temp
as $$
  select v.id, v.fecha, v.monto, v.descripcion
    from (select h.*, mb.estado as mov_estado, mb.asiento_id as mov_asiento, mb.descripcion, mb.fecha, mb.desc_norm, mb.memo, mb.tipo_banco,
                 mb.cheque
            from bandeja_hechos h
            left join movimientos_banco mb on mb.id = h.movimiento_id
           where h.deshecho_el is null) v
   where v.solo
     and (select current_user not in ('authenticated', 'anon', 'service_role') or coalesce(es_dueno(), false))
     and not ((v.mov_estado is null or v.mov_estado = 'pendiente' or v.mov_asiento is distinct from v.asiento_id)
              and exists (select 1 from asientos z where z.reversa_a = v.asiento_id and z.camino = 'reverso'))
     -- (20-dic, C-F43) salvo el cargo que entró con SU gasto de Operaciones sin foto: lleva obra (la de ese gasto) y no
     -- es de una regla de comercio. Vale solo si su asiento, vivo, enlaza ESE recibo por ESE monto
     and not (v.accion = 'gasto' and v.monto < 0 and v.datos ? 'recibo'
              and exists (select 1
                            from asientos a
                            cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                         then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) e
                           where a.id = v.asiento_id and e->'recibo' = v.datos->'recibo' and (e->>'monto')::numeric = abs(v.monto)
                             and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
              -- (24-dic) … y si es lo que hoy puede entrar solo: una compra, y el banco nombra al proveedor que el gasto decía al
              -- registrarlo (queda escrito con él; el gasto se puede corregir después)
              and fn_bandeja_nombra(coalesce(v.datos->>'proveedor', (select rs.proveedor from recibos rs where rs.id::text = v.datos->>'recibo')), v.desc_norm)
              and fn_bandeja_no_compra(v.desc_norm, v.memo, v.monto, v.tipo_banco, v.cheque) is null)
     and (v.monto >= 0 or v.accion not in ('gasto', 'personal') or coalesce(v.memoria_clave, '') not like 'C:%'
          or abs(v.monto) > 5000 or v.datos ? 'proyecto_id'
          -- (14-dic, C-F30) ni lo repartido entre obras, ni el material a la bodega
          or v.datos ? 'partes' or coalesce(v.datos->>'cuenta', '') like '13%'
          or (v.accion = 'gasto'
              and (select k.regla_obra from cuentas k where k.codigo = v.datos->>'cuenta') = 'obligatoria')
          -- (cuarta vuelta) ni lo que el banco dice que va a un prestamista: la cuota de un préstamo
          or fn_bandeja_prestamista(v.desc_norm) is not null)
$$;
revoke execute on function public.fn_bandeja_solo_de_mas() from public, anon, service_role;
grant  execute on function public.fn_bandeja_solo_de_mas() to authenticated;
comment on function public.fn_bandeja_solo_de_mas() is 'c17: lo que entró solo fuera de lo permitido y sigue en el libro, fila a fila (el cuadre 20 de fn_bandeja_control): lo cuenta el control y lo enseña fn_bandeja_leer en «Registrado solo» por viejo que sea. Lo que se deshizo en Banco no cuenta (es del aviso 60). No escribe nada.';

-- ---------------------------------------------------------------------
-- 15. EL CONTROL de esta capa (como el de c8 y c10: «cuadre» si es un
--     hecho que tiene que cumplirse siempre; «aviso» si es algo que mirar).
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_control()
returns table (orden int, control text, nivel text, ok boolean, filas bigint, esperadas bigint, detalle text)
language sql stable
set search_path = public, pg_temp
as $$
  with ve as (select current_user not in ('authenticated', 'anon', 'service_role') or coalesce(es_dueno(), false) as si),
       cfg as (select * from bandeja_config where id = 1),
       vivo as (select h.*, mb.estado as mov_estado, mb.asiento_id as mov_asiento, mb.descripcion, mb.fecha, mb.desc_norm
                  from bandeja_hechos h left join movimientos_banco mb on mb.id = h.movimiento_id
                 where h.deshecho_el is null)
  select z.orden, z.control, z.nivel, z.ok, z.filas, z.esperadas, z.detalle
    from ve
    cross join lateral (
      select 10 as orden, 'bandeja: la configuración (una fila)'::text as control, 'cuadre'::text as nivel,
             (select count(*) from cfg) = 1 as ok, (select count(*) from cfg) as filas, 1::bigint as esperadas,
             case when (select count(*) from cfg) <> 1 then 'falta la fila de bandeja_config: vuelve a pegar c17-bandeja.sql' end as detalle
      union all
      -- 20: lo que entró solo es SOLO lo permitido: un cargo de un comercio, de algo personal o de un gasto que NO lleva obra,
      --     y que no va a un prestamista (el tope de entonces no se sabe: se mira el máximo que la tabla deja poner)
      select 20, 'bandeja: nada entró solo fuera de lo permitido', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → deshazlo en la Bandeja (Registrado solo → Deshacer) y avisa' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.id in (select w.hecho_id from fn_bandeja_solo_de_mas() w)) t
      union all
      -- 25 (20-dic, C-F43): NINGÚN GASTO DE OPERACIONES ESTÁ DOS VECES EN EL LIBRO: el que entró por el cargo de su banco (un asiento
      --     vivo del banco lo enlaza: procedencia.recibos_sin_foto) no tiene además su asiento propio (el de su puente), ni lo
      --     enlazan dos asientos vivos. La puerta del banco y el puente de c3 no lo dejan pasar; si pasara, aquí se ve (y frena el cierre)
      select 25, 'bandeja: ningún gasto de Operaciones está dos veces en el libro', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → deshaz el registro de uno de esos cargos (en la Bandeja o en Banco) y avisa' end
        from (select count(*) as n, left(string_agg(format('el recibo %s, %s', y.recibo, y.que), '; '), 1200) as d
                from (select e.recibo,
                             case when count(*) > 1 then format('enlazado en %s asientos del banco (%s)', count(*), string_agg(e.numero, ', '))
                                  else format('enlazado en el asiento %s y además con su asiento propio (%s)', min(e.numero), min(e.propio)) end as que
                        from (select l.recibo, l.numero,
                                     (select p.numero from asientos p
                                       where p.origen_tabla = 'recibos' and p.origen_id = l.recibo
                                         and p.camino not in ('reverso', 'reverso_automatico')
                                         and not exists (select 1 from asientos z where z.reversa_a = p.id and z.camino = 'reverso')
                                       limit 1) as propio
                                from (select x.v->>'recibo' as recibo, a.numero
                                        from asientos a
                                        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as x(v)
                                       where a.procedencia ? 'recibos_sin_foto' and a.origen_tabla = 'movimientos_banco'
                                         and a.camino not in ('reverso', 'reverso_automatico')
                                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')
                                      union all
                                      -- (23-dic, C-F44) y los enlaces de la tabla: el gasto unido a un cargo que ya estaba registrado
                                      select u.recibo_id::text, a.numero
                                        from puente_en_banco u
                                        join asientos a on a.id = u.asiento_id
                                       where u.suelto_el is null and u.origen <> 'no'
                                         and a.camino not in ('reverso', 'reverso_automatico')
                                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')) l) e
                       group by e.recibo
                      having count(*) > 1 or min(e.propio) is not null) y) t
      union all
      -- 26 (23-dic, C-F44): LOS GASTOS UNIDOS A UN CARGO YA REGISTRADO SIGUEN DICIENDO LO MISMO que su registro. De cada unión
      --     que vale (su fila sin soltar, el asiento del cargo vivo): la fila es la que se escribió (su sello), el cargo sigue
      --     casado con ESE asiento, y el gasto dice lo mismo que el registro (lo dice c3: la cuenta de su categoría, su obra y
      --     su CO, una sola línea por su monto). El gasto que cambió después de unirse deja esto en rojo (y frena el cierre)
      --     hasta que Edgar lo separe o lo corrija; el anulado o el que ya no existe son del aviso 66
      select 26, 'bandeja: los gastos unidos a un cargo ya registrado siguen diciendo lo mismo', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → en la Bandeja, sepáralo con «Separar» en la lista que se dice de cada uno, o corrige el gasto o el registro' end
        from (select count(*) as n,
                     left(string_agg(format('recibo %s, asiento %s: %s (está en %s)', e.recibo_id, e.numero, e.que, e.donde), '; '), 1200) as d
                from (select u.recibo_id, a.numero,
                             -- (23-dic, revisión) DÓNDE ESTÁ en la pantalla: lo que unió la rutina, en «Registrado solo»; lo que
                             -- Edgar unió con su toque, en «Lo que contestaste estos días» (antes mandaba siempre a «Registrado
                             -- solo»). fn_bandeja_uniones las trae aunque tengan más de 14 días
                             case when u.origen = 'solo' then '«Registrado solo»' else '«Lo que contestaste estos días»' end as donde,
                             case when u.sello is distinct from fn_puentes_en_banco_sello(u) then 'su fila no es la que se escribió'
                                  when not exists (select 1 from movimientos_banco mb
                                                    where mb.id = u.movimiento_id and mb.estado = 'casado' and mb.asiento_id = u.asiento_id)
                                    then 'su cargo ya no está registrado con ese asiento'
                                  when r.id is not null and r.estado is distinct from 'anulado'
                                       and not coalesce((fn_puentes_en_banco_igual(u.recibo_id, u.asiento_id)->>'igual')::boolean, false)
                                    then 'el gasto ya no dice lo mismo que el registro (su total, su obra, su CO o su categoría)' end as que
                        from puente_en_banco u
                        join asientos a on a.id = u.asiento_id
                        left join recibos r on r.id = u.recibo_id
                       where u.suelto_el is null and u.origen <> 'no'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')) e
               where e.que is not null) t
      union all
      -- 30: una propuesta del «Dímelo» aprobada tiene su registro
      select 30, 'bandeja: cada propuesta aprobada del «Dímelo» tiene su registro', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) aprobada(s) sin su registro en bandeja_hechos', t.n) end
        from (select count(*) as n from bandeja_dimelo q
               where q.estado = 'aprobada' and not exists (select 1 from bandeja_hechos h where h.id = q.hecho_id)) t
      union all
      -- 40: permisos: ninguna función de la capa es SECURITY DEFINER, las tablas con RLS, y anon no ejecuta nada
      select 40, 'bandeja: permisos (sin SECURITY DEFINER, RLS, nada para anon)', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → vuelve a pegar c17-bandeja.sql' end
        from (select count(*) as n, left(string_agg(x.que, '; '), 1200) as d
                from (select 'SECURITY DEFINER: ' || p.proname as que
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%' and p.prosecdef
                      union all
                      select 'anon ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                         and has_function_privilege('anon', p.oid, 'execute')
                      union all
                      select 'la API ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace
                         and p.proname in ('fn_bandeja_dimelo_contexto', 'fn_bandeja_dimelo_guardar', 'fn_bandeja_solo_programado',
                                           'fn_bandeja_precondiciones', 'fn_bandeja_guarda', 'fn_bandeja_sin_datos', 'fn_bandeja_sin_datos_jsonb',
                                           'fn_bandeja_freno_c8')
                         and (has_function_privilege('authenticated', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute'))
                      union all
                      select 'sin RLS: ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos') and not k.relrowsecurity
                      union all
                      select 'anon lee ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos')
                         and (has_table_privilege('anon', k.oid, 'select') or has_table_privilege('service_role', k.oid, 'select'))) x) t
      union all
      -- 45 (C-F3): la puerta de la IA de antes (c8: fn_contador_clasificar) trae el candado del prestamista: pregunta a
      --     fn_bandeja_freno_c8 antes de registrar. Si alguien vuelve a pegar una c8-contador.sql anterior al 5-dic, el candado
      --     se va sin avisar (la pantalla seguiría sin pintar el botón solo mientras la Bandeja nueva cargue): aquí se ve
      select 45, 'bandeja: el freno del prestamista está también en la puerta de la IA de antes', 'cuadre', t.ok, case when t.ok then 0 else 1 end, 0,
             case when not t.ok then 'fn_contador_clasificar (c8) no pregunta a fn_bandeja_freno_c8: la cuota de un préstamo puede entrar '
                                     'entera como un gasto por «Según la IA · ✓ Así es» → pega la c8-contador.sql de hoy (o el arreglo '
                                     'docs/conta/arreglos/2026-12-05-freno-prestamista.sql)' end
        from (select coalesce((select p.prosrc ~ 'fn_bandeja_freno_c8\(\$1, \$2\)'
                                 from pg_proc p
                                where p.oid = to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)')), false)
                     and to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null as ok) t
      union all
      -- 50: una regla «que entre solo» es de un comercio, y de algo personal o de un gasto que no lleva obra (lo impide la
      --     tabla, salvo la regla de la cuenta, que puede cambiar después; aquí se ve)
      select 50, 'bandeja: las reglas «que entre solo» son de comercios y no llevan obra', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → apágala en la Bandeja (Lo que recuerdo)' end
        from (select count(*) as n, left(string_agg(bm.clave, '; '), 600) as d
                from bandeja_memoria bm
               where bm.solo and not (bm.clase = 'comercio' and bm.accion in ('gasto', 'personal') and not (bm.datos ? 'obra')
                                      -- (C-F30: ni el material a la bodega)
                                      and coalesce(bm.datos->>'cuenta', '') not like '13%'
                                      and (bm.accion = 'personal'
                                           or (select k.regla_obra from cuentas k where k.codigo = bm.datos->>'cuenta') is distinct from 'obligatoria'))) t
      union all
      -- 60 (aviso): lo registrado que alguien des-casó por otro lado (sigue marcado como hecho)
      select 60, 'bandeja: lo registrado sigue como se dejó', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → se des-casó fuera de la Bandeja: vuelve a contestarlo allí' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.mov_estado is null or v.mov_estado = 'pendiente' or v.mov_asiento is distinct from v.asiento_id) t
      union all
      -- 65 (aviso): lo registrado cuyo recibo llegó después y espera a Edgar (el gasto está dos veces hasta que diga; c6 lo
      --     tiene en rojo en su control: aquí se dice dónde se contesta)
      select 65, 'bandeja: ningún recibo esperando por lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → abre la Bandeja: salen arriba con «Es su recibo» / «Es otra compra»' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', mb.fecha, mb.monto, coalesce(mb.descripcion, '')), '; '), 1200) as d
                from movimientos_banco mb
               where mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket') t
      union all
      -- 66 (aviso; 20-dic, C-F43): el gasto de Operaciones con que entró un cargo cambió después (su total, su obra, su CO o su
      --     categoría: lo dice c3, «en_banco_cambio»), se anuló o ya no existe. El cargo sigue registrado como entró
      select 66, 'bandeja: los gastos de Operaciones con que entró un cargo siguen como entonces', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → si ese cargo ya no es de ese gasto, deshaz su registro (en la Bandeja, o en Banco) y contéstalo otra vez' end
        from (select count(*) as n, left(string_agg(format('asiento %s, recibo %s: %s', e.numero, e.recibo, e.que), '; '), 1200) as d
                from (select a.numero, x.v->>'recibo' as recibo,
                             case when r.id is null then 'ya no existe'
                                  when r.estado = 'anulado' then 'está anulado en Operaciones (el cargo sigue registrado: el dinero salió)'
                                  else 'cambió después de entrar (su total, su obra, su CO o su categoría)' end as que
                        from asientos a
                        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as x(v)
                        left join recibos r on r.id = (case when x.v->>'recibo' ~ '^-?[0-9]{1,18}$' then (x.v->>'recibo')::bigint end)
                       where a.procedencia ? 'recibos_sin_foto' and a.origen_tabla = 'movimientos_banco'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')
                         and (r.id is null or r.estado = 'anulado'
                              or exists (select 1 from puente_documentos d
                                          where d.tabla = 'recibos' and d.documento_id = r.id::text and d.codigo = 'en_banco_cambio'))
                      union all
                      -- (23-dic, C-F44) y el gasto UNIDO a un cargo que ya estaba registrado (la tabla del enlace)
                      select a.numero, u.recibo_id::text,
                             case when r.id is null then 'ya no existe'
                                  when r.estado = 'anulado' then 'está anulado en Operaciones (el cargo sigue registrado: el dinero salió)'
                                  else 'cambió después de unirse (su total, su obra, su CO o su categoría)' end
                        from puente_en_banco u
                        join asientos a on a.id = u.asiento_id
                        left join recibos r on r.id = u.recibo_id
                       where u.suelto_el is null and u.origen <> 'no'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')
                         and (r.id is null or r.estado = 'anulado'
                              or exists (select 1 from puente_documentos d
                                          where d.tabla = 'recibos' and d.documento_id = r.id::text and d.codigo = 'en_banco_cambio'))) e) t
      union all
      -- 70 (aviso): dinero de un préstamo registrado sin que el préstamo esté dado de alta
      select 70, 'bandeja: los préstamos recibidos están dados de alta', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → da de alta el préstamo con su contrato (fn_prestamo_guardar, en el SQL Editor): sin eso sus cuotas no se reparten entre capital e intereses' end
        from (select count(*) as n, left(string_agg(format('%s %s de %s', v.fecha, v.monto, coalesce(v.datos->>'prestamista', '?')), '; '), 800) as d
                from vivo v
               where v.accion = 'prestamo' and not (v.datos ? 'prestamo_id') and not (v.datos ? 'linea')
                 and not exists (select 1 from prestamos p
                                  where position(upper(btrim(p.prestamista)) in upper(coalesce(v.datos->>'prestamista', '¿'))) > 0
                                     or position(upper(btrim(coalesce(v.datos->>'prestamista', '¿'))) in upper(p.prestamista)) > 0)) t
      union all
      -- 80 (aviso): la tarea que registra sola falló la última vez
      --     (23-dic, revisión) o no pudo registrar ALGÚN cargo (cada uno va aparte: los demás entraron) que sigue esperando:
      --     cuál y por qué (solo_ultimo → fallidas; el gasto que no pudo unir a su cargo ya registrado, mientras espere su foto)
      select 80, 'bandeja: la tarea que registra sola', 'aviso', (select (c.solo_ultimo->>'error') is null from cfg c) and f.n = 0, f.n, 0,
             nullif(concat_ws('; ',
                      (select 'la última corrida falló: ' || (c.solo_ultimo->>'error') from cfg c where c.solo_ultimo ? 'error'),
                      case when f.n > 0 then format('%s que la última corrida no pudo registrar y sigue(n) esperando: %s', f.n, f.d) end), '')
        from (select count(*) as n,
                     left(string_agg(format('%s %s «%s» (%s)', mb.fecha, mb.monto, coalesce(mb.descripcion, ''), y.e->>'error'), '; '
                                     order by mb.fecha, abs(mb.monto), mb.id), 1200) as d
                from cfg c
                cross join lateral jsonb_array_elements(case when jsonb_typeof(c.solo_ultimo->'fallidas') = 'array'
                                                             then c.solo_ultimo->'fallidas' else '[]'::jsonb end) y(e)
                join movimientos_banco mb on mb.id::text = y.e->>'movimiento_id'
               where case when y.e ? 'recibo'
                          then exists (select 1 from puente_documentos pd
                                        where pd.tabla = 'recibos' and pd.documento_id = y.e->>'recibo'
                                          and pd.estado = 'pendiente' and pd.codigo = 'sin_foto')
                          else mb.estado = 'pendiente' end) f
      union all
      -- 90 (aviso): lo de la IA (c8) que sigue pendiente en un movimiento que la Bandeja ya registró (la pantalla lo cierra
      --     al abrirse, y la tarea lo suyo; si queda, el cierre del mes lo cuenta como «esperando tu toque»)
      select 90, 'bandeja: ninguna propuesta de la IA abierta en lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) de la IA siguen pendientes en movimientos que ya se registraron desde la Bandeja → abre la Bandeja con el código del teléfono: se cierran solas', t.n) end
        from (select count(*) as n from contador_propuestas q
               where q.estado = 'pendiente'
                 and exists (select 1 from vivo v where v.movimiento_id = q.movimiento_id and v.mov_estado is distinct from 'pendiente'
                                                    and v.mov_estado is not null)) t
    ) z
   where ve.si
$$;
revoke execute on function public.fn_bandeja_control() from public, anon, service_role;
grant  execute on function public.fn_bandeja_control() to authenticated;
comment on function public.fn_bandeja_control() is 'c17: el control de la Bandeja nueva: la configuración, que nada entró solo fuera de lo permitido (nunca algo de obra), que cada propuesta aprobada tiene su registro, los permisos, que la puerta de la IA de antes trae el freno del prestamista (45, C-F3) y las reglas «que entre solo» (cuadres), y lo registrado que se des-casó por fuera, los recibos que llegaron después y esperan, los préstamos sin dar de alta, la tarea y lo de la IA que quedó abierto en lo ya registrado (avisos).';

drop view if exists public.v_bandeja_control;
create view public.v_bandeja_control with (security_invoker = true) as
  select * from public.fn_bandeja_control();
revoke all on public.v_bandeja_control from public, anon, authenticated, service_role;
grant select on public.v_bandeja_control to authenticated;
comment on view public.v_bandeja_control is 'c17: el control de la Bandeja nueva (fn_bandeja_control): una fila por cuadre o aviso.';


-- ---------------------------------------------------------------------
-- 16. Lo que debe verse al pegar: fn_bandeja_pegado().
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_pegado() returns table (que text, detalle text)
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_cron text := 'no hay pg_cron en esta base (el banco de pruebas): la rutina corre al abrir la Bandeja';
  v_rojo text;
  v_n    int;
begin
  if not fn_desde_editor() then
    raise exception using errcode = '42501', message = 'Esto se mira desde el SQL Editor.';
  end if;
  -- (cron.job solo existe donde hay pg_cron: por eso va con execute. Si falta alguna de las dos, la fila NO empieza por «ok»)
  if exists (select 1 from pg_namespace where nspname = 'cron') then
    begin
      execute $q$ select case when count(*) = 2 then 'ok: ' else 'FALTA alguna de las dos tareas (vuelve a pegar este archivo): ' end
                         || coalesce(string_agg(j.jobname || ' («' || j.schedule || '»)', ', ' order by j.jobname), 'no hay ninguna programada')
                    from cron.job j where j.jobname in ('mxp-bandeja-solo-manana', 'mxp-bandeja-solo-tarde') $q$ into v_cron;
    exception when others then
      v_cron := format('no se pudo leer pg_cron (%s): lo que tiene que entrar solo entra igual al abrir la Bandeja', sqlstate);
    end;
  end if;
  select string_agg(c.control || coalesce(': ' || c.detalle, ''), ' · ') into v_rojo from fn_bandeja_control() c where c.nivel = 'cuadre' and not c.ok;
  select count(*) into v_n from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%';
  return query
  select 'version'::text, 'ok: ' || fn_bandeja_version()
  union all
  select 'tablas', case when (select count(*) from pg_class k where k.relnamespace = 'public'::regnamespace and k.relkind = 'r'
                                 and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos') and k.relrowsecurity) = 4
                        then 'ok: bandeja_config, bandeja_memoria, bandeja_dimelo y bandeja_hechos, con RLS' else 'FALTA alguna tabla o su RLS' end
  union all
  select 'funciones', 'ok: ' || v_n || ' funciones fn_bandeja_*, ninguna SECURITY DEFINER'
  union all
  select 'configuracion', (select format('ok: lo de «entra solo» %s (tope %s); «Dímelo» %s (esfuerzo %s)',
                                         case when g.solo then 'encendido' else 'apagado' end, fn_bandeja_usd(g.solo_tope),
                                         case when g.dimelo then 'encendido' else 'apagado' end, g.dimelo_effort)
                             from bandeja_config g where g.id = 1)
  union all
  select 'categorias', 'ok: ' || (select count(*) from jsonb_array_elements(fn_bandeja_categorias())) || ' grupos, '
                       || (select count(*) from jsonb_array_elements(fn_bandeja_categorias()) g, jsonb_array_elements(g->'sub')) || ' categorías'
  union all
  select 'tareas', v_cron
  union all
  select 'control', case when v_rojo is null then 'ok: los cuadres de la Bandeja están en verde' else 'ROJO: ' || v_rojo end
  union all
  select 'siguiente', 'ok: ahora vuelve a desplegar la función «contador» (trae la acción «dimelo») y publica la app';
end $$;
revoke execute on function public.fn_bandeja_pegado() from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_pegado() is 'c17: lo que debe verse al pegar c17-bandeja.sql: una fila por pieza, todas «ok».';

-- (cada función de la capa lleva su comentario «c17: …»: la precondición lo usa para no pisar nada ajeno)
do $$
declare
  v text;
begin
  select string_agg(p.oid::regprocedure::text, ', ') into v
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c17: %';
  if v is not null then
    raise exception using errcode = 'MX000', message = 'c17-bandeja: funciones sin su comentario «c17: …»: ' || v;
  end if;
end $$;

select * from public.fn_bandeja_pegado();
