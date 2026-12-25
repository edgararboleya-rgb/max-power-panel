-- =====================================================================
-- C3 · Las pruebas de los puentes — Max Power Electrical Solutions, Inc.
-- Supabase → SQL Editor. Se pega ENTERO, después de c1, c2-libro.sql y
-- c3-puentes.sql. Lo que enseña al final es la tabla de resultados: una
-- fila por prueba, con lo esperado, lo obtenido y ok. Todo en true = los
-- puentes aguantan y la app de obra sigue igual.
--
-- NO DEJA RASTRO. Cada prueba es un bloque «do» con una subtransacción
-- adentro: arma lo que necesita (una tarjeta, un proveedor, reglas y
-- papeles de prueba, con ids negativos y nombres «c3-pruebas»), suplanta
-- al usuario cuando la prueba es de un rol (request.jwt.claims + set local
-- role), ataca o usa, y al final lanza MXT00 para DESHACER todo lo escrito:
-- los papeles, sus asientos, los números, las reglas, los cierres. El
-- resultado viaja en variables, que no se deshacen, y se apunta en
-- _pruebas, que es temporal y muere con la sesión. Los papeles de prueba
-- entran con su id escrito («overriding system value»), así que tampoco
-- avanzan las secuencias de recibos, facturas ni horas. La última prueba
-- compara la foto del final con la del principio. (Lo único que puede
-- moverse fuera de estas tablas: si en producción los avisos de horas
-- llaman a pg_net, su cola interna gasta un número; la petición se deshace
-- con todo lo demás y no sale ningún aviso.)
--
-- CANDADOS BREVES: la prueba 39 apaga un instante el puente de recibos, la
-- 82 la guarda de puente_cuentas y la 99 la del cierre de periodos (alter
-- table, con lock_timeout de 2 s: si la app está usando la tabla, sale
-- «omitida» en vez de hacerla esperar), las que cierran meses toman
-- periodos en exclusiva, la 69 le
-- devuelve un instante la escritura a la vista recibos_equipo (grant) para
-- ver que la guarda del recibo la para igual, y la 90 le da al dueño un
-- instante un update en Storage (una policy) para ver que el papel no se
-- mueve igual. En el banco todo dura milisegundos y se deshace con la
-- prueba.
--
-- CON EL LIBRO LLENO (10.000 asientos: pruebas/conta/c4-volumen.sh la
-- corre sobre uno con cuatro teléfonos subiendo tickets): tarda cerca de
-- dos minutos, y las pruebas que miran los controles de todo el libro
-- (fn_puentes_verificar, unos 2 s cada vez con ese libro) tienen el libro
-- tomado hasta unos 4 s (5 en 17.6); ninguna subida se corta ni se queda
-- sin su asiento (la que más espera, unos 6 s). Ninguna barre el libro
-- entero dentro de su subtransacción salvo la 7 y la 114, que prueban
-- justo el barrido (la 114 en dos subtransacciones cortas; la 39 y la 94
-- pasan solo el puente de su papel). Aun así, córrela sin nadie usando la
-- app.
--
-- CON DATOS DE VERDAD: cada prueba mide lo suyo. Sus cobros entran
-- diciendo que son un duplicado confirmado (un depósito de verdad
-- parecido no la tumba; la 95, que prueba el detector, no); las que miran
-- un control de todo el libro (la 28, la 40 y la 100) cuentan solo sus
-- asientos (si el control ya estaba en rojo por lo que trae el libro,
-- mientras la prueba no le cambie nada, no la pone en rojo); y la 86
-- retira una cuenta de ingreso de prueba (la 4098), no la de verdad. Las
-- del DEVENGO (la 28, 57, 67, 74, 77 y 99) devengan en el primer mes
-- abierto SIN journal de nómina (mx3.mes_dev): en un mes con journal el
-- devengo se niega (MX008, la regla de c3), y con la nómina de octubre ya
-- en el libro (la del proveedor anterior, con fn_banco_nomina de c6) las
-- seis salían en rojo sin que nada estuviera roto. Sin ningún mes así,
-- salen «omitida» y lo dicen. (27-sep, la ronda 2 de c6; c3-puentes.sql
-- no cambia.) Y ese mes tiene que poder postearse: su último día no pasa
-- del tope de fecha de c2 (hoy + 45 días, o el fin del mes siguiente al
-- primer mes abierto). Con la nómina SEMANAL, en cuanto el mes en curso
-- tenía su primer journal y el anterior seguía abierto, el mes elegido era
-- el de después, pasado el tope, y las seis salían en rojo (MX002): ahora
-- salen «omitida» con el tope (la 120 lo vigila; ronda 3 de c6).
-- (C-F20, 9-dic-2026) LA FECHA DE REFERENCIA: ese tope sale de «hoy», así
-- que el mismo libro elige un mes del devengo u otro según el día en que
-- se corran las pruebas. Quien las corre sobre una base con fechas fijas
-- (pruebas/conta/c6-en-uso.sh: «noviembre en uso», el 6-nov-2026) puede
-- decir en qué día está esa base, ANTES de pegar este archivo y en la misma
-- sesión: set mx3.fecha_ref = '2026-11-06'; El mes del devengo se elige
-- entonces con el tope de ESE día (solo si es anterior a hoy: el tope de
-- verdad nunca es menor, así que lo que se elige se puede postear), y lo
-- que sale «omitida» lo dice. Sin ese ajuste (el SQL Editor), como siempre:
-- con el día de hoy. Ninguna prueba cambia.
--
-- CON LA NÓMINA DE GUSTO (c15, la Fase 11b, 13-nov-2026): c3 ya devenga un
-- mes con nómina (solo lo que ninguna nómina pagó). El mes del devengo de
-- las pruebas (mx3.mes_dev) es ahora el primer mes abierto QUE c3 DEJA
-- DEVENGAR: el que no tiene un journal de nómina que no diga qué horas pagó
-- (lo decide el plan del propio c3; con un c3 de antes, cualquier journal).
-- Con la nómina de verdad en el libro —todos los meses, desde enero de
-- 2027— las del devengo se siguen corriendo en el mes en curso en vez de
-- salir «omitida». Y miden lo suyo aunque ese mes traiga su devengo de
-- verdad: donde ya había uno, la 28, la 74 y de la 121 a la 125 esperan
-- «sustituido» (dentro de la prueba se rehace con su hora, y se deshace
-- con ella); y la 74 cuenta solo sus líneas (su CO), no las de la nómina de
-- verdad del mes siguiente (antes: «siguiente=992.31» en vez de 0.00).
-- De la 121 a la 125 prueban EL CORTE DE LA NÓMINA con una nómina DE
-- PRUEBA: su journal entra por la puerta de los puentes con el origen de
-- una corrida (como lo deja c15), y qué horas pagó lo dice la marca sin
-- dinero de c15, fn_nomina_horas_con_pago(), que la prueba pone DENTRO de
-- su subtransacción: una función con ese nombre que devuelve lo de la de
-- verdad (si c15 está) más los reportes de la prueba. Valen con c15 pegada
-- y sin ella, y la de verdad queda como estaba al deshacerse la prueba
-- (como el reloj fingido; la foto de la 118 lleva su huella). Poner y
-- quitar esa función pide un candado sobre ella: cada una de esas pruebas
-- se da MEDIO SEGUNDO (lock_timeout) para cualquier espera; si alguien la
-- tiene ocupada, sale «omitida» y lo dice. (14-nov-2026, la Fase 11c: la
-- marca de prueba se pone ENCIMA de la de verdad —«create or replace»—, sin
-- borrarla. Antes se borraba, y si algo de la base dependía de ella —una
-- vista— la base no dejaba, 2BP01, y de la 121 a la 125, la 132 y la 135
-- salían en rojo sin que nada estuviera roto. Ahora corren igual; solo la
-- 125, que tiene que QUITARLA, sale entonces «omitida» con ese porqué.) Lo
-- que solo se ve con una
-- nómina de verdad (importada, posteada y casada por la puerta del dueño,
-- con el código del teléfono y sin él) lo corre el banco:
-- pruebas/conta/c3-nomina.sh.
--
-- CON LOS JORNALES (c10, la Fase 11c, 14-nov-2026): c3 tampoco devenga las
-- horas que pagó un jornal dentro del mes (el pago por Zelle a quien cobra
-- por horas, repartido por sus horas), y el devengo se pone al día solo al
-- repartirlo, deshacerlo o des-casarlo. De la 127 a la 133, y la 136, lo prueban con
-- un JORNAL DE PRUEBA que entra por sus puertas de verdad, en nombre del
-- dueño: un Zelle como lo trae Plaid (c6: importar y «Casar» solo para él),
-- una persona de prueba («Zzjorn C3 PRUEBA», con su usuario, su perfil y su
-- tarifa: ninguna usa a una persona de verdad ni sus horas) dada de alta en
-- el jornal, y «Así es» (c10). Todo dentro de la subtransacción de cada
-- prueba: nada queda (ni la persona, ni sus horas, ni el movimiento del
-- banco, ni el reparto, ni un aviso al teléfono). c6 y c10 se pegan DESPUÉS
-- de c3 y son opcionales: sin ellos esas ocho salen «omitida» y lo dicen; y
-- si c6 o c10 no dejan montar el jornal de prueba en esta base (una
-- conciliación confirmada en esas fechas, un freno del banco), también, con
-- lo que dijeron. El devengo se pone al día en un trigger DIFERIDO, que
-- corre al confirmar la transacción del «Así es»; una prueba nunca confirma:
-- lo pone un instante en «immediate» con la sesión del dueño
-- (pg_temp.c3_confirmar). La 131 cierra meses: toma periodos en exclusiva,
-- como la 124, pero con el tope de MEDIO SEGUNDO puesto antes de pedirla (si
-- la app la tiene, sale «omitida» en vez de esperarla), y la guarda del
-- cierre la deja sin efecto cambiando su función dentro de la prueba, sin
-- «alter table». La 133 NO TOCA LAS TABLAS DE c10 (antes le cambiaba un
-- instante el nombre a una columna, y eso pide la tabla en exclusiva: quien
-- leyera Costo por obra esperaba): mira el corte de verdad con una lectura
-- que no puede hacer entera y, lo demás, con un corte de prueba (ver su
-- comentario). La 134 solo
-- lee el catálogo, y vale con c10 y sin él. La 135 mira que devengar toma su
-- turno en la cadena del libro ANTES de leer las horas (así una nómina o un
-- jornal que confirman en ese instante no dejan el devengo «de antes»): la
-- marca de la nómina, de prueba, apunta si la sesión ya tiene el candado
-- cuando el devengo la lee; vale con c10 y con c15, y sin ellos. Lo que solo
-- se ve con Zelle de verdad confirmados uno a uno, con nómina en el mismo
-- mes, con dos sesiones a la vez y con un mes grande, lo corre el banco:
-- pruebas/conta/c3-jornal.sh. La 136 (la revisión de la fase) mira el
-- devengo que se queda SIN HORAS —un jornal del mes pagó todo lo que
-- llevaba: se deshace— y que VUELVE solo cuando ese jornal se deshace o se
-- des-casa; corre si el mes de las pruebas no tiene otras horas de verdad
-- por devengar (con ellas el devengo no se queda sin horas: «omitida», y lo
-- mira el banco). Y las pruebas del devengo (la 28, la 74, de la 121 a la
-- 125 y las de esta fase) esperan «sustituido» también cuando el mes TUVO
-- un devengo que se deshizo sin sustituto (pg_temp.c3_dev_accion): antes
-- esperaban «posteado» y salían en rojo sin que nada estuviera roto.
--
-- EL DEVENGO QUE EL PUENTE DESHIZO Y VUELVE A TENER QUÉ DEVENGAR (14-nov-2026,
-- la segunda vuelta de la Fase 11c; piden el c3 de la marca 2026111402: con
-- el de antes, las tres FALLAN). Un mes que Edgar devengó, cuyo devengo
-- deshizo el propio puente (no quedaba nada que devengar, o convivía con un
-- journal de nómina que no decía qué pagó) y que después vuelve a tener horas
-- aprobadas y sin pagar: antes nadie lo decía y el mes se cerraba sin ese
-- costo; ahora lo dice el control devengo (y con él la fila «puentes:
-- devengo» del cierre), el mes no se cierra (MX008) y select
-- fn_horas_devengar('AAAA-MM'); lo deja otra vez en verde.
--   · La 137, LAS HORAS APROBADAS DESPUÉS, con una nómina DE PRUEBA que paga
--     dentro del mes todo lo que el devengo llevaba (como de la 121 a la
--     125: vale con c15 y sin ella, con c10 y sin él); y LO QUE NO SALTA: el
--     mes que nunca se devengó, el devengo retirado a mano y el que sigue
--     sin nada que devengar. Si c9 está, mira también la fila del cierre
--     (130 + el lugar de «devengo» entre los controles de los puentes en
--     rojo: la 131 si es el único); sin c9, lo dice («sin_c9»).
--   · La 138, LA NÓMINA ANULADA, con la nómina DE VERDAD de c15 por sus
--     puertas (importar su archivo, enlazar a la persona, postear y anular,
--     como el dueño con el código del teléfono): c15 deshace el devengo al
--     postear y NO lo vuelve a poner al anular. Sin c15 sale «omitida» y lo
--     dice; también si c15 no deja montar su nómina de prueba en esta base
--     (un mapeo cambiado, una nómina del mismo día), con lo que dijo; o si
--     el mes de las pruebas tiene otras horas de verdad por devengar (con
--     ellas el devengo no se queda sin horas), como la 136.
--   · La 139, LOS OTROS DOS CAMINOS y la marca: el journal de nómina que no
--     decía qué pagó (el del proveedor anterior) y que después se reversa; y
--     los repartos de los jornales que no se dejan leer con el devengo
--     deshecho (no se supone nada: se dice y no se cierra), con el corte de
--     prueba de la 133. Vale con c10 y sin él.
-- Las tres usan a la persona de prueba («Zzjorn C3 PRUEBA»: ninguna hora de
-- nadie de verdad se aprueba ni se toca); si el mes trae horas de verdad por
-- devengar, la 137 y la 139 las dan por pagadas con su nómina de prueba
-- (pg_temp.c3_paga_todo), para que el devengo de la prueba se quede sin
-- horas en cualquier base. Cada una va en VARIOS TRAMOS CORTOS, cada tramo
-- su subtransacción, que monta lo suyo, mira una o dos cosas y se deshace
-- (así, con el libro lleno, ninguna tiene el libro tomado más de unos
-- segundos: ver «LOS TRAMOS CORTOS», con sus ayudantes). Todos ponen el tope
-- de MEDIO SEGUNDO antes de pedir nada, como la 131; los que CIERRAN MESES
-- toman además los cajones de los recibos y periodos en exclusiva (si la app
-- los tiene, la prueba sale «omitida» en vez de esperarla). Ninguna apaga un
-- trigger.
--
-- EL PAGO CLASIFICADO A MANO A QUIEN COBRA POR HORAS (9-dic-2026, C-F7; piden
-- el c3 de la marca 2026120901: con el de antes, la 146 y la 147 FALLAN). Un
-- Zelle de un ayudante que Edgar clasificó a mano en la Bandeja (sin
-- repartirlo por horas) no dice qué horas pagó: el devengo del mes frena y
-- lo explica, en vez de contar ese costo dos veces. La 146: devengar no
-- devenga y dice el pago y las dos salidas; con «No es de la cuadrilla»
-- devenga esas horas, y con «Así es» las aparta. La 147: con el mes ya
-- devengado el control lo dice en rojo y el mes no se cierra; con el devengo
-- deshecho ya no manda a devengar; y la fila del cierre (c9) lo cuenta.
-- Salen «omitida» sin c10 o sin c6, o si la base no deja montar el Zelle de
-- prueba. Sus ayudantes: c3_zelle, c3_a_mano, c3_dice y c3_asi_es. La 134 se
-- puso al día: del pago el corte mira el signo, no la cifra.
--
-- LA FACTURA QUE NO DICE SU RETENCIÓN (3-dic-2026, C-F26; piden el c3 de la
-- marca 2026120301: con el de antes, de la 140 a la 145 FALLAN, salvo la
-- 142). Sin retención dicha, una factura espera en la bandeja solo si su
-- obra tiene la retención PACTADA en su estimado; si no, entra con 0,
-- también la de un contratista, y su asiento lo dice. La 140, la de un
-- contratista sin pacto; la 141, con pacto (a un contratista y no: espera,
-- y el mensaje dice el % y el monto); la 142, con la retención dicha (500 y
-- 0), aunque la obra la tenga pactada; la 143, la que no es a un contratista
-- (a_contratista en false y en nulo); la 144, EL REINTENTO: la que ya
-- esperaba como la dejó el c3 de antes entra cuando su puente vuelve a
-- pasar (lo que hace fn_puentes_correr con cada papel que no está al día),
-- en su fecha, y no se mueven ni la que ya estaba en el libro con la
-- retención nula, ni la de antes del corte, ni la que espera porque su obra
-- la tiene pactada; y la 145, con tres estimados con pactos distintos (uno
-- convertido, otro más viejo y otro más nuevo, los dos en borrador), el
-- mensaje cita el convertido, el mismo que elige c11 (si está, y la obra de
-- las pruebas no tiene su retención fijada en Facturar, también lo compara
-- con fn_emision_retencion_de). La 56 se puso al día: su factura a un GC
-- espera porque su obra tiene la retención pactada. El pacto de prueba es
-- un estimado de la obra de las pruebas (id negativo, «c3-pruebas:
-- estimado con retención», el 10 % como lo guarda la app: 0.10; en la 145,
-- el 12 %, el 8 % y el 5 %) que se deshace con cada prueba. Si esa obra ya
-- tiene retención pactada de verdad (todas las obras con tipo la tienen),
-- la 140, la 141, la 143, la 144 y la 145 salen «omitida».
--
-- EL CARGO QUE ES LA SUMA DE VARIOS GASTOS (24-dic-2026, C-F47; piden el c3
-- de la marca 2026122401, con el c6 y el c17 de la misma: con los de antes,
-- las diez FALLAN): de la 156 a la 165. La 156: el dueño registró a mano un
-- cargo que es la suma de dos gastos de Operaciones; al llegar la foto de
-- uno, NO entra otra vez: espera en la bandeja (pendiente/en_suma) y dice
-- con cuál, de qué cargo y qué contestar; con el «no» del dueño, entra. La
-- 157: la misma factura anotada entera y también en partes: entra la entera
-- o entran sus partes, en los tres órdenes, y lo que se confirma
-- («partes:<la entera>:…») vale para todos sus papeles. La 158: los que
-- esperan por una suma se miran otra vez (fn_puente_recibos_suma_mirar):
-- entra el que ya no suma, sigue el que suma, y uno que falla no tumba a
-- los demás. La 159: la foto que sube un empleado y lee el servidor tiene
-- el mismo freno. La 160: sin la regla (c17 se pega después de c3), todo
-- como siempre. La 161: los «no» de un mismo toque llevan la misma hora. La
-- 162: al anular el lado que sobra (la entera, sus partes, o uno de dos
-- recibos iguales) el que esperaba como repetido entra al libro. La 163:
-- soltados a la vez, la suma los ve juntos y no entran encima del cargo. La
-- 164: tres compras de verdad con el mismo número, y una es lo que suman las
-- otras dos: se dice «son distintas» desde cualquiera, y entran todas. La
-- 165: esa respuesta vale para esos gastos con esos totales: si después
-- cambia uno, llega otro o se anula uno, se vuelve a preguntar. La regla de las sumas es de la Bandeja y el cargo es del banco: sin c17 o
-- sin c6 salen «omitida». Los nombres, las facturas y los montos son
-- inventados.
--
-- LOS PUENTES SON DIFERIDOS: corren al confirmar la transacción. Una
-- prueba que nunca confirma los pone en «immediate» (set constraints
-- trg_puente_…_despues immediate) para verlos correr al terminar cada
-- sentencia, como si confirmara. Y las que prueban lo que pasa AL
-- CONFIRMAR ponen al final todo en immediate (set constraints all
-- immediate): así corren también los controles diferidos del libro.
--
-- EL RELOJ FINGIDO Y LOS CANDADOS: los de c2-pruebas.sql, con sus mismas
-- reglas (ver su cabecera), en el orden de la app: los de los recibos,
-- periodos y la cadena. Toda prueba que pone los puentes en immediate
-- (c3_inmediato) toma antes los 512 cajones de los candados de los
-- recibos (pg_temp.c3_candados_recibos, que explica por qué: sin eso, con
-- la app subiendo tickets a la vez, Postgres cortaba a uno de los dos y el
-- puente dejaba ese recibo en la bandeja; pedirlos tarde es MXT10, la
-- 106). La prueba que cierra meses toma antes, como primeras sentencias de
-- su subtransacción, esos cajones y «lock table public.periodos in
-- exclusive mode».
--
-- Rojo primero, SOLO en el banco de pruebas (pruebas/conta/correr.sh con
-- «c3-puentes.sql:A»): con solo el bloque A (tablas, reglas, funciones
-- mínimas, sin triggers ni puentes), estas pruebas fallan porque los
-- puentes no postean y los ataques entran, no porque falte una tabla.
-- Pasan igual en rojo las de regresión que no dependen de los puentes (la
-- corrección de horas, el trigger de materiales) y la de no dejar rastro.
--
-- Los datos se buscan, no se inventan: el dueño, uno del equipo (si no
-- hay, esas pruebas salen «omitidas»), una obra, el mes abierto más
-- antiguo desde el corte (y, para el devengo, el más antiguo sin journal
-- de nómina) y las cuentas de puente_cuentas.
-- =====================================================================

create temp table if not exists _pruebas(n int, prueba text, esperado text, obtenido text, ok boolean);
truncate _pruebas;

-- ---------------------------------------------------------------------
-- Antes de nada: lo que estas pruebas dan por hecho. Pegadas antes que
-- c3-puentes.sql, paran aquí con un mensaje en español.
-- ---------------------------------------------------------------------
do $$
begin
  if to_regclass('public.puente_documentos') is null or to_regclass('public.cobros') is null
     or to_regprocedure('public.fn_puentes_correr(date)') is null
     or to_regprocedure('public.fn_postear_interno(jsonb)') is null then
    raise exception using
      errcode = 'MX000',
      message = 'c3-pruebas NO se corrió: pega antes c1-plan-de-cuentas.sql, c2-libro.sql y c3-puentes.sql.';
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Los ayudantes (en pg_temp: mueren con la sesión y nadie más los ve; se
-- llaman con su esquema delante, y siempre como el editor).
--   · c3_foto(): cómo están el libro, los papeles, las reglas, los
--     historiales, los contadores, las secuencias de las tablas de la app
--     y las huellas. La última prueba la compara con la del principio.
--   · c3_montar(): lo que usan casi todas las pruebas, dentro de su
--     subtransacción (el MXT00 lo deshace): una tarjeta de prueba (cuenta
--     2100-9998, últimos 4 «9998»), las reglas que usan las pruebas
--     CONFIRMADAS sobre los valores que producción admite (su CHECK: las 7
--     categorías y las 5 formas de pago): material, combustible, credito,
--     cuenta_proveedor, zelle (banco) y efectivo (como reembolso, para
--     probarlo); la regla del tipo de la obra confirmada, un supply y un
--     ayudante (con su proveedor). Todo se deshace con la prueba: las
--     reglas de Edgar quedan como estaban.
--   · c3_recibo(json): un recibo de prueba con su id (negativo), como lo
--     deja la lectura de cerebro: leído, con total, fecha, categoría y forma
--     de pago; subido el día de su fecha, salvo que se diga «creado».
--   · c3_lineas(asiento): las líneas en una línea de texto, para comparar.
--   · el reloj fingido y los cierres: los de c2-pruebas.
-- ---------------------------------------------------------------------
create or replace function pg_temp.c3_foto() returns text
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_huellas text := '-';
  v_seq     text;
  v_rev     text := '-';
  v_marca   text := '-';
begin
  -- (puente_revisados, con SQL dinámico: así la foto también se saca con un
  -- c3-puentes.sql anterior, que no la tenía.)
  if to_regclass('public.puente_revisados') is not null then
    execute 'select count(*)::text from public.puente_revisados' into v_rev;
  end if;
  -- (Las devoluciones de cobros, igual: una versión anterior no las tenía.)
  if to_regclass('public.cobros_devoluciones') is not null then
    execute 'select ' || quote_literal(v_rev) || ' || ''/'' || count(*)::text from public.cobros_devoluciones' into v_rev;
  end if;
  -- (Las uniones de gastos con su cargo ya registrado, C-F44: lo mismo.)
  if to_regclass('public.puente_en_banco') is not null then
    execute 'select ' || quote_literal(v_rev) || ' || ''/'' || count(*)::text from public.puente_en_banco' into v_rev;
  end if;
  select left(md5(string_agg(h.tipo || ' ' || h.objeto || ' ' || h.md5, ',' order by h.tipo, h.objeto)), 12)
    into v_huellas
    from public.fn_libro_huellas_calcular() h;
  -- (La marca sin dinero de la nómina, si c15 está: de la 121 a la 125 la
  -- sustituyen dentro de su subtransacción, y tiene que quedar como estaba.)
  select coalesce((select left(md5(pg_get_functiondef(p.oid) || coalesce(p.proacl::text, '')), 12)
                     from pg_proc p where p.oid = to_regprocedure('public.fn_nomina_horas_con_pago()')), '-')
    into v_marca;
  select string_agg(format('%s=%s', t, coalesce((select s.last_value from pg_sequences s
                                                   where s.schemaname || '.' || s.sequencename = pg_get_serial_sequence('public.' || t, 'id')),
                                                  0)), ' ' order by t)
    into v_seq
    from unnest(array['recibos', 'facturas', 'horas', 'trabajos_externos', 'materiales', 'externos_equipo']) t;
  return format('asientos=%s lineas=%s contadores=%s cerrados=%s puente=%s cobros=%s aplic=%s notas=%s reglas=%s/%s/%s/%s/%s '
                'prov=%s alias=%s hist=%s horas_apr=%s aprobadas=%s recibos=%s facturas=%s externos=%s horas=%s cuentas=%s '
                'cont_en=%s revisados=%s sec=[%s] huellas=%s marca_nomina=%s',
                (select count(*) from asientos), (select count(*) from asiento_lineas),
                (select coalesce(sum(ultimo), 0) from contadores),
                (select count(*) from periodos where estado = 'cerrado'),
                (select count(*) || ':' || coalesce(sum(intentos), 0) from puente_documentos),
                (select count(*) from cobros), (select count(*) from aplicaciones_cobro), (select count(*) from notas_credito),
                (select count(*) from mapeo_categoria_recibo), (select count(*) from mapeo_metodo_pago),
                (select count(*) from mapeo_tipo_proyecto), (select count(*) from tarjetas), (select count(*) from puente_cuentas),
                (select count(*) from proveedores), (select count(*) from proveedores_alias),
                (select count(*) from puente_reglas_historial), (select count(*) from horas_aprobaciones),
                (select count(*) from horas where aprobado_el is not null),
                (select count(*) from recibos), (select count(*) from facturas), (select count(*) from trabajos_externos),
                (select count(*) from horas), (select count(*) from cuentas),
                (select count(*) from recibos where contabilizado_en is not null)
                  + (select count(*) from facturas where contabilizado_en is not null)
                  + (select count(*) from trabajos_externos where contabilizado_en is not null),
                v_rev, coalesce(v_seq, '-'), v_huellas, v_marca);
end $$;
revoke execute on function pg_temp.c3_foto() from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_montar() returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_obra text := current_setting('mx3.obra');
  v_tipo text;
  v_ing  text;
  v_prov uuid;
  v_pext uuid;
begin
  insert into cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
  values ('2100-9998', 'c3-pruebas: tarjeta de prueba', 'c3 test card', 'pasivo', 'haber', true, 'prohibida', 'prohibida')
  on conflict (codigo) do nothing;
  perform fn_tarjeta_alta('9998', '2100-9998', 'c3-pruebas: tarjeta');
  perform fn_mapeo_categoria('material', current_setting('mx3.material'));
  perform fn_mapeo_categoria('combustible', current_setting('mx3.vehiculo'));
  perform fn_mapeo_metodo_pago('credito', 'tarjeta');
  perform fn_mapeo_metodo_pago('cuenta_proveedor', 'cuenta_proveedor');
  perform fn_mapeo_metodo_pago('zelle', 'banco', fn_puente_cuenta_de('banco'));
  perform fn_mapeo_metodo_pago('efectivo', 'reembolso');
  select p.tipo into v_tipo from proyectos p where p.id = v_obra;
  select m.cuenta into v_ing from mapeo_tipo_proyecto m where m.tipo = fn_puente_normalizar(v_tipo);
  v_ing := coalesce(v_ing, (select c.codigo from cuentas c
                             where c.tipo = 'ingreso' and c.regla_obra = 'obligatoria' and c.activa and c.imputable
                             order by (c.codigo = '4010') desc, c.codigo limit 1));
  perform fn_mapeo_tipo_proyecto(v_tipo, v_ing);
  v_prov := fn_proveedor_alta('C3 PRUEBAS SUPPLY', 'Net 30', array['c3 pruebas supply inc']);
  insert into externos_equipo (id, nombre, costo_hora, activo) overriding system value
  values (-3900001, 'c3-pruebas ayudante', 20, true);
  v_pext := fn_proveedor_alta('C3 PRUEBAS AYUDANTE', null, '{}', -3900001);
  return jsonb_build_object('proveedor', v_prov, 'proveedor_ayudante', v_pext, 'externo', -3900001, 'ingreso', v_ing,
                            'tipo', v_tipo);
end $$;
revoke execute on function pg_temp.c3_montar() from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_recibo(p jsonb) returns bigint
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_id bigint;
begin
  insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, co, fecha, categoria, subtotal,
                       tax, num_recibo, metodo_pago, ultimos4)
  overriding system value
  values ((p->>'id')::bigint,
          case when p ? 'proyecto_id' then p->>'proyecto_id' else current_setting('mx3.obra') end,
          coalesce(p->>'ruta', 'recibos/c3-pruebas/' || (p->>'id') || '.jpg'),
          (p->>'total')::numeric, coalesce(p->>'proveedor', 'C3 PRUEBAS SUPPLY'), p->>'notas',
          coalesce(p->>'estado', 'leido'),
          coalesce((p->>'autor_id')::uuid, nullif(current_setting('mx3.dueno', true), '')::uuid),
          -- Subido el día de su fecha (a mediodía en Miami), salvo que la
          -- prueba diga otra cosa: el reloj de verdad del banco puede ser de
          -- antes del corte, y un recibo subido antes del corte es de antes
          -- del corte (c3, punto 6).
          coalesce((p->>'creado')::timestamptz,
                   (coalesce((p->>'fecha')::date, current_setting('mx3.desde')::date + 4) + time '12:00')
                     at time zone 'America/New_York'), p->>'co',
          case when p ? 'fecha' then (p->>'fecha')::date else current_setting('mx3.desde')::date + 4 end,
          coalesce(p->>'categoria', 'material'), (p->>'subtotal')::numeric, (p->>'tax')::numeric,
          coalesce(p->>'num_recibo', 'C3-' || (p->>'id')),
          case when p ? 'metodo_pago' then p->>'metodo_pago' else 'credito' end,
          case when p ? 'ultimos4' then p->>'ultimos4' else '9998' end)
  returning id into v_id;
  return v_id;
end $$;
revoke execute on function pg_temp.c3_recibo(jsonb) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_lineas(p_asiento uuid) returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(string_agg(concat_ws(':', l.cuenta, l.monto::text, coalesce(l.proyecto_id, '-'), coalesce(l.co, '-'),
                                       coalesce(l.tercero_tipo, '-'),
                                       coalesce(l.partida_tabla || '/' || l.partida_id, '-')), ' | ' order by l.orden), '(sin líneas)')
    from asiento_lineas l
   where l.asiento_id = p_asiento
$$;
revoke execute on function pg_temp.c3_lineas(uuid) from public, anon, authenticated, service_role;

-- El asiento vivo de un papel (sin su reverso de corrección), leído del
-- libro a mano (no con la ayudante del bloque B: en rojo no existe).
create or replace function pg_temp.c3_vivo(p_tabla text, p_id text) returns uuid
language sql
stable
set search_path = public, pg_temp
as $$
  select a.id
    from asientos a
   where a.origen_tabla = p_tabla and a.origen_id = p_id
     and a.camino not in ('reverso', 'reverso_automatico')
     and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
   order by a.cadena_pos desc
   limit 1
$$;
revoke execute on function pg_temp.c3_vivo(text, text) from public, anon, authenticated, service_role;

-- El reloj fingido y los cierres, como en c2-pruebas.sql.
create or replace function pg_temp.c3_fingir_hoy(p_hoy date) returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  execute format($f$
    create or replace function public.fn_fecha_miami(t timestamptz) returns date
    language sql stable
    set search_path = public, pg_temp
    as $b$ select greatest((t at time zone 'America/New_York')::date, %L::date) $b$
  $f$, p_hoy);
end $$;
revoke execute on function pg_temp.c3_fingir_hoy(date) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_cerrar_hasta(p_periodo text) returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_p  periodos;
  v_ap periodos;
  v_q  text;
begin
  if not exists (select 1 from pg_locks l
                  where l.locktype = 'relation' and l.relation = 'public.periodos'::regclass
                    and l.pid = pg_backend_pid() and l.granted
                    and l.mode in ('ExclusiveLock', 'AccessExclusiveLock')) then
    raise exception using errcode = 'MXT09',
      message = 'c3-pruebas: una prueba que cierra períodos toma antes lock table public.periodos in exclusive mode.';
  end if;
  select * into v_p from periodos where periodo = p_periodo;
  perform pg_temp.c3_fingir_hoy(v_p.hasta + 1);
  select * into v_ap from periodos where tipo = 'apertura' and estado = 'abierto' order by desde limit 1;
  if v_ap.periodo is not null
     and not exists (select 1 from asientos a
                      where a.periodo = v_ap.periodo and a.tipo = 'apertura' and a.reversa_a is null
                        and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')) then
    perform fn_postear(jsonb_build_object(
      'tipo', 'apertura', 'fecha', to_char(v_ap.desde, 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: apertura de prueba (se deshace)',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '1000.00'),
                                  jsonb_build_object('cuenta', current_setting('mx3.capital'), 'monto', '-1000.00'))));
  end if;
  for v_q in select p.periodo from periodos p
              where p.tipo in ('mes', 'apertura') and p.estado = 'abierto' and p.desde <= v_p.desde
              order by p.desde loop
    update periodos set estado = 'cerrado', cerrado_el = now() where periodo = v_q;
  end loop;
end $$;
revoke execute on function pg_temp.c3_cerrar_hasta(text) from public, anon, authenticated, service_role;

-- LOS CANDADOS EN EL ORDEN DE LA APP. Una subida de la app toma primero el
-- candado de la foto y el del ticket de su recibo (fn_puente_recibo_candados:
-- 512 cajones, la clave 820260925 y hashtext & 511), después las filas de
-- periodos («for share») y al final el candado de la cadena (c2). Una prueba
-- que ya había posteado (la cadena) o cerrado (periodos) y DESPUÉS subía un
-- recibo (o el segundo de dos) los pedía al revés: si un teléfono tenía el
-- cajón de ese recibo y esperaba la cadena, cada uno esperaba al otro, y
-- Postgres cortaba a uno (40P01, «deadlock detected»). El puente, que no
-- tumba la subida, dejaba ESE recibo en la bandeja con el error: el de la
-- prueba (en rojo) o el del teléfono (un recibo de verdad sin asiento hasta
-- «reintentar»; en c4-pruebas, con el libro lleno, pasó). Por eso toda
-- subtransacción que sube recibos toma ANTES los 512 cajones, en orden
-- (c3_inmediato lo hace; las que cierran, antes del candado de periodos):
-- el teléfono espera su cajón como antes esperaba la cadena, y nadie se
-- cruza. Se sueltan con el MXT00. Pedirlos tarde, con la cadena o periodos
-- ya tomados, es MXT10: una prueba nueva que lo haga sale en rojo en el
-- banco, sin necesitar un teléfono que la cruce.
create or replace function pg_temp.c3_candados_recibos() returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_k int;
begin
  if (select count(*) from pg_locks l
       where l.pid = pg_backend_pid() and l.granted and l.locktype = 'advisory'
         and l.classid::bigint = 820260925 and l.objsubid = 2) >= 512 then
    return;   -- ya los tiene
  end if;
  if exists (select 1 from pg_locks l
              where l.pid = pg_backend_pid() and l.granted
                and ((l.locktype = 'advisory' and l.classid::bigint = 0 and l.objid::bigint = 820260923 and l.objsubid = 1)
                     or (l.locktype = 'relation' and l.relation = 'public.periodos'::regclass
                         and l.mode <> 'AccessShareLock'))) then
    raise exception using errcode = 'MXT10',
      message = 'c3-pruebas: los candados de los recibos (pg_temp.c3_candados_recibos()) se toman antes que el de periodos y '
                'el de la cadena, como en la app.';
  end if;
  for v_k in 0 .. 511 loop
    perform pg_advisory_xact_lock(820260925, v_k);
  end loop;
end $$;
revoke execute on function pg_temp.c3_candados_recibos() from public, anon, authenticated, service_role;

-- Los tres puentes diferidos, en immediate (dentro de la subtransacción de
-- la prueba: el MXT00 los devuelve a diferidos). Solo los que existen: en
-- rojo no hay ninguno, y la prueba sigue y dice qué no pasó. Antes, los
-- candados de los recibos (arriba); p_candados = false solo en la 106, que
-- mira que el puente tome los suyos.
create or replace function pg_temp.c3_inmediato(p_candados boolean default true) returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_lista text;
begin
  if p_candados then
    perform pg_temp.c3_candados_recibos();
  end if;
  select string_agg(quote_ident(t.tgname), ', ' order by t.tgname) into v_lista
    from pg_trigger t
   where t.tgname in ('trg_puente_recibos_despues', 'trg_puente_externos_despues', 'trg_puente_facturas_despues')
     and t.tgconstraint <> 0;
  if v_lista is not null then
    execute 'set constraints ' || v_lista || ' immediate';
  end if;
end $$;
revoke execute on function pg_temp.c3_inmediato(boolean) from public, anon, authenticated, service_role;

-- La misma orden, en texto, para ejecutarla con OTRO rol (el de cerebro):
-- el puente corre como si ese rol confirmara.
create or replace function pg_temp.c3_inmediato_sql() returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce('set constraints ' || string_agg(quote_ident(t.tgname), ', ' order by t.tgname) || ' immediate', 'select 1')
    from pg_trigger t
   where t.tgname in ('trg_puente_recibos_despues', 'trg_puente_externos_despues', 'trg_puente_facturas_despues')
     and t.tgconstraint <> 0
$$;
revoke execute on function pg_temp.c3_inmediato_sql() from public, anon, authenticated, service_role;

-- El saldo de una partida en una cuenta, leído del libro (debe − haber).
create or replace function pg_temp.c3_saldo(p_cuenta text, p_tabla text, p_id text) returns numeric
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(sum(l.monto), 0)
    from asiento_lineas l
   where l.cuenta = p_cuenta and l.partida_tabla = p_tabla and l.partida_id = p_id
$$;
revoke execute on function pg_temp.c3_saldo(text, text, text) from public, anon, authenticated, service_role;

-- Cuántos asientos tiene un papel como origen, y cuántos de ellos son
-- reversos: «2/1» = el asiento y su reverso.
create or replace function pg_temp.c3_cuantos(p_tabla text, p_id text) returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select count(*) || '/' || count(*) filter (where a.camino in ('reverso', 'reverso_automatico'))
    from asientos a
   where a.origen_tabla = p_tabla and a.origen_id = p_id
$$;
revoke execute on function pg_temp.c3_cuantos(text, text) from public, anon, authenticated, service_role;

-- Una deuda de la APERTURA a nombre de un papel (partida tabla/id), como la
-- cargará f04: si la apertura sigue abierta, un asiento de apertura el día
-- de la apertura; si ya se cerró, un ajuste a la apertura (ajuste_cpa) en
-- el primer mes abierto. Contra el capital. Nulo si no hay apertura. Con
-- p_obra, la línea de la partida va con esa obra (una factura: 1110 con la
-- obra de la factura, como la cargará f04). Monto con el signo del capital:
-- una deuda (2010) va en positivo; una cuenta por cobrar (1110), en negativo.
drop function if exists pg_temp.c3_apertura(text, text, text, numeric, text, text);
create or replace function pg_temp.c3_apertura(p_tabla text, p_id text, p_cuenta text, p_monto numeric,
                                               p_tercero_tipo text, p_tercero_id text, p_obra text default null) returns text
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_ap  periodos;
  v_lin jsonb;
begin
  select * into v_ap from periodos where tipo = 'apertura' order by desde limit 1;
  if v_ap.periodo is null then
    return null;
  end if;
  v_lin := jsonb_build_array(
             jsonb_build_object('cuenta', current_setting('mx3.capital'), 'monto', p_monto::text),
             jsonb_strip_nulls(jsonb_build_object('cuenta', p_cuenta, 'monto', (-p_monto)::text, 'tercero_tipo', p_tercero_tipo,
                                                  'tercero_id', p_tercero_id, 'partida_tabla', p_tabla, 'partida_id', p_id,
                                                  'proyecto_id', p_obra)));
  if v_ap.estado = 'abierto' then
    return fn_postear(jsonb_build_object('tipo', 'apertura', 'fecha', to_char(v_ap.desde, 'YYYY-MM-DD'),
                                         'descripcion', 'c3-pruebas: apertura de prueba (se deshace)', 'lineas', v_lin))->>'numero';
  end if;
  return fn_postear(jsonb_build_object('tipo', 'ajuste_cpa', 'afecta_periodo', v_ap.periodo,
                                       'fecha', current_setting('mx3.desde'),
                                       'motivo', 'c3-pruebas: ajuste a la apertura de prueba (se deshace)',
                                       'descripcion', 'c3-pruebas: ajuste a la apertura (se deshace)', 'lineas', v_lin))->>'numero';
end $$;
revoke execute on function pg_temp.c3_apertura(text, text, text, numeric, text, text, text) from public, anon, authenticated, service_role;

-- El motivo de «omitida» de una prueba del DEVENGO (28, 57, 67, 74, 77, 99
-- y de la 121 a la 125) sin su mes: todos los meses abiertos desde el corte
-- tienen un journal de nómina que no dice qué horas pagó (y con uno así el
-- devengo estándar se niega, MX008: es la regla de c3, no un fallo), o falta
-- lo que dice p_falta.
create or replace function pg_temp.c3_sin_mes_devengo(p_falta text) returns text
language sql stable
set search_path = public, pg_temp
as $$
  select case when nullif(current_setting('mx3.mes', true), '') is not null
                   and nullif(current_setting('mx3.mes_dev', true), '') is null
                   and nullif(current_setting('mx3.mes_dev_tope', true), '') is not null
              then format('omitida: el primer mes abierto que c3 deja devengar (%s) pasa del tope de fecha de c2 (%s%s: no se '
                          'postea todavía; con un journal de nómina que no dice qué horas pagó, el devengo estándar se niega, '
                          'MX008)',
                          current_setting('mx3.mes_dev_tope', true), current_setting('mx3.tope', true),
                          -- (C-F20: con la fecha de referencia que puso quien corre las pruebas)
                          coalesce(', el del ' || nullif(current_setting('mx3.fecha_ref_vale', true), '')
                                   || ', la fecha de referencia de esta corrida', ''))
              when nullif(current_setting('mx3.mes', true), '') is not null
                   and nullif(current_setting('mx3.mes_dev', true), '') is null
              then 'omitida: todos los meses abiertos desde el corte tienen un journal de nómina que no dice qué horas pagó '
                   || '(con uno así, el devengo estándar se niega, MX008)'
              else 'omitida: ' || p_falta end
$$;
revoke execute on function pg_temp.c3_sin_mes_devengo(text) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- LA NÓMINA DE PRUEBA (13-nov-2026, la Fase 11b: las pruebas 121 a 125).
-- c3 devenga solo las horas que ninguna nómina pagó, y qué horas pagó cada
-- corrida lo dice la nómina (c15) con su marca sin dinero,
-- fn_nomina_horas_con_pago(): el reporte de horas, su corrida y su día de
-- pago. c15 se pega DESPUÉS de c3 y es opcional; estas pruebas valen con
-- ella y sin ella:
--   · c3_marca(filas, modo): pone la marca DE PRUEBA dentro de la
--     subtransacción de la prueba. 'ok': una función con ese nombre que
--     devuelve lo que dice la de verdad (si c15 está: así los meses con
--     nómina de verdad siguen viendo sus horas pagadas) MÁS las filas de la
--     prueba ([{horas_id, corrida_id, dia_pago}]); 'quitar': no está (como
--     con un c15 de antes del 13-nov, que no la trae); 'falla': está y no
--     contesta; 'mira' (la 135): como 'ok', y además apunta si la sesión ya
--     tiene el candado de la cadena del libro cuando el devengo la lee
--     (mx3.cadena_al_mirar). La de verdad queda como estaba al deshacerse la prueba
--     (como el reloj fingido); nadie más la ve cambiada. Como el SQL Editor.
--     Se pone ENCIMA de la de verdad, sin borrarla (lo que dependa de ella
--     sigue en pie); si hay que quitarla y algo depende de ella, MXT22: la
--     prueba sale «omitida» con ese porqué.
--   · c3_nomina(corrida, fecha, obra, co, monto): el journal de una nómina
--     de prueba, por la puerta de los puentes y con el origen de una corrida
--     (nomina_corridas, su id), como lo deja c15: Dr 5000 por obra y CO /
--     Cr 2210. Devuelve su número.
--   · c3_hora(id, fecha, horas, co): un reporte de horas de prueba del
--     equipo en la obra de las pruebas, aprobado (como el SQL Editor).
--   · c3_mo(mes, obra, co): el 5000 de esa obra y ese CO en ese mes (las
--     pruebas miden SUS líneas: su CO).
--   · c3_ctl_devengo(mes): el control devengo mirando solo ESE mes: 't' si
--     no nombra su devengo; si lo nombra, 'f' y por qué (/convive,
--     /pagadas:Nh, /en_el_cerrado:Nh, /desfasado; y, desde el 14-nov,
--     /jornal:Nh, /pagadas:Nh+jornal:Nh y /sin_leer). Y, desde la segunda
--     vuelta del 14-nov, el devengo que el puente deshizo y que vuelve a
--     tener qué devengar: /deshecho:Nh:IMPORTE (y /journal si se deshizo por
--     un journal que no decía qué pagó), o /deshecho/sin_leer si los
--     repartos de los jornales no se dejan leer.
--   · c3_sin_candado(): el motivo de «omitida» cuando no se consiguió un
--     candado en medio segundo.
-- ---------------------------------------------------------------------
create or replace function pg_temp.c3_marca(p_filas jsonb, p_modo text default 'ok') returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_real jsonb := '[]'::jsonb;
  v_hay  boolean := to_regprocedure('public.fn_nomina_horas_con_pago()') is not null;
  v_def  text;
  v_det  text;
begin
  if v_hay and p_modo in ('ok', 'mira') then
    begin
      execute 'select coalesce(jsonb_agg(jsonb_build_object(''horas_id'', n.horas_id, ''corrida_id'', n.corrida_id, '
           || '''dia_pago'', n.dia_pago)), ''[]''::jsonb) from public.fn_nomina_horas_con_pago() n'
        into v_real;
    exception when others then
      v_real := '[]'::jsonb;
    end;
  end if;
  if p_modo = 'quitar' then
    -- (como con un c15 de antes del 13-nov: la marca no está. Quitarla es lo
    -- único que aquí pide borrarla; si algo de la base depende de ella —una
    -- vista, otra función—, la base no deja y la prueba sale «omitida»: MXT22)
    if v_hay then
      begin
        execute 'drop function public.fn_nomina_horas_con_pago()';
      exception when dependent_objects_still_exist then
        get stacked diagnostics v_det = pg_exception_detail;
        raise exception using errcode = 'MXT22',
          message = format('algo de esta base depende de la marca de la nómina (fn_nomina_horas_con_pago: %s) y no se deja '
                           'quitar un instante para la prueba; nada se tocó', left(coalesce(nullif(v_det, ''), 'sin detalle'), 200));
      end;
    end if;
    return;
  end if;
  v_def := case p_modo
    when 'falla' then $f$
      create or replace function public.fn_nomina_horas_con_pago()
      returns table (horas_id bigint, corrida_id uuid, dia_pago date)
      language plpgsql stable
      set search_path = public, pg_temp
      as $b$ begin raise exception 'c3-pruebas: la marca de prueba no contesta'; end $b$
    $f$
    -- (la 135) Contesta como «ok» y, además, APUNTA si la sesión ya tiene el
    -- candado de la cadena del libro (el de c2) en el momento en que el
    -- devengo la lee: mx3.cadena_al_mirar = true / false.
    when 'mira' then format($f$
      create or replace function public.fn_nomina_horas_con_pago()
      returns table (horas_id bigint, corrida_id uuid, dia_pago date)
      language plpgsql
      set search_path = public, pg_temp
      as $b$
      begin
        perform set_config('mx3.cadena_al_mirar',
                           (exists (select 1 from pg_locks l
                                     where l.locktype = 'advisory' and l.pid = pg_backend_pid() and l.granted
                                       and l.database = (select d.oid from pg_database d where d.datname = current_database())
                                       and l.classid = 0 and l.objid = 820260923 and l.objsubid = 1))::text, true);
        return query select (x->>'horas_id')::bigint, (x->>'corrida_id')::uuid, (x->>'dia_pago')::date
                       from jsonb_array_elements(%L::jsonb) x;
      end $b$
    $f$, v_real || coalesce(p_filas, '[]'::jsonb))
    else format($f$
      create or replace function public.fn_nomina_horas_con_pago()
      returns table (horas_id bigint, corrida_id uuid, dia_pago date)
      language sql stable
      set search_path = public, pg_temp
      as $b$ select (x->>'horas_id')::bigint, (x->>'corrida_id')::uuid, (x->>'dia_pago')::date
               from jsonb_array_elements(%L::jsonb) x $b$
    $f$, v_real || coalesce(p_filas, '[]'::jsonb)) end;
  -- (14-nov-2026, la Fase 11c) LA MARCA DE PRUEBA SE PONE ENCIMA, SIN BORRAR
  -- LA DE VERDAD («create or replace»: la misma forma que la de c15, sus tres
  -- columnas). Antes se borraba y se creaba la de prueba, y si algo de la
  -- base dependía de ella (una vista, por ejemplo) la base no dejaba
  -- borrarla (2BP01) y la prueba salía en rojo sin que nada estuviera roto.
  -- Puesta encima, lo que dependa de ella sigue en pie y la prueba corre.
  -- Solo si la de verdad devuelve OTRA cosa (una nómina de otra versión:
  -- «create or replace» no deja cambiar lo que devuelve, 42P13) hay que
  -- quitarla antes; y si entonces algo depende de ella, «omitida» (MXT22).
  -- Todo se deshace con la prueba.
  begin
    execute v_def;
  exception when invalid_function_definition then
    begin
      execute 'drop function public.fn_nomina_horas_con_pago()';
    exception when dependent_objects_still_exist then
      get stacked diagnostics v_det = pg_exception_detail;
      raise exception using errcode = 'MXT22',
        message = format('la marca de la nómina de esta base (fn_nomina_horas_con_pago) devuelve otra cosa que la que c3 conoce, '
                         'y algo depende de ella (%s): no se deja cambiar un instante para la prueba; nada se tocó',
                         left(coalesce(nullif(v_det, ''), 'sin detalle'), 200));
    end;
    execute v_def;
  end;
  execute 'revoke execute on function public.fn_nomina_horas_con_pago() from public, anon, service_role';
  execute 'grant execute on function public.fn_nomina_horas_con_pago() to authenticated';
end $$;
revoke execute on function pg_temp.c3_marca(jsonb, text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_nomina(p_corrida uuid, p_fecha date, p_obra text, p_co text, p_monto numeric) returns text
language plpgsql
set search_path = public, pg_temp
as $$
begin
  return fn_postear_interno(jsonb_build_object(
    'camino', 'puente', 'fecha', to_char(p_fecha, 'YYYY-MM-DD'), 'origen_tabla', 'nomina_corridas', 'origen_id', p_corrida::text,
    'descripcion', 'c3-pruebas: el journal de una nómina de prueba (se deshace)',
    'lineas', jsonb_build_array(
      jsonb_build_object('cuenta', fn_puente_cuenta_de('mano_obra'), 'monto', p_monto::text, 'proyecto_id', p_obra, 'co', p_co),
      jsonb_build_object('cuenta', fn_puente_cuenta_de('sueldos_devengados'), 'monto', (-p_monto)::text)),
    'procedencia', jsonb_build_object('funcion', 'c3-pruebas')))->>'numero';
end $$;
revoke execute on function pg_temp.c3_nomina(uuid, date, text, text, numeric) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_hora(p_id bigint, p_fecha date, p_horas numeric, p_co text) returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
begin
  insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, co) overriding system value
  values (p_id, p_fecha, v_equipo, current_setting('mx3.obra'), p_horas, 'c3-pruebas', p_co);
  perform fn_horas_aprobar(v_equipo, p_fecha, p_fecha,
                           (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                              from horas h
                             where h.usuario_id = v_equipo and h.fecha = p_fecha and h.aprobado_el is null));
end $$;
revoke execute on function pg_temp.c3_hora(bigint, date, numeric, text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_mo(p_mes text, p_obra text, p_co text) returns numeric
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(sum(l.monto), 0)
    from asiento_lineas l join asientos a on a.id = l.asiento_id
   where a.periodo = p_mes and l.cuenta = (select pc.cuenta from puente_cuentas pc where pc.rol = 'mano_obra')
     and l.proyecto_id = p_obra and l.co = p_co
$$;
revoke execute on function pg_temp.c3_mo(text, text, text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_ctl_devengo(p_mes text) returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(
    (select 'f' || case -- (9-dic-2026, C-F7: un pago clasificado a mano a quien cobra por horas)
                        when f.v like '%se deshizo porque%' and f.v like '%clasificado(s) a mano en la Bandeja%'
                        then '/deshecho/a_mano:' || coalesce(substring(f.v from 'fue por esas horas \(([0-9.]+) h\)'), '?') || 'h'
                        when f.v like '%puede tener un costo dos veces%clasificado(s) a mano en la Bandeja%'
                        then '/a_mano:' || coalesce(substring(f.v from 'fue por esas horas \(([0-9.]+) h\)'), '?') || 'h'
                        when f.v like '%se deshizo porque%' and f.v like '%no se puede comprobar si ese mes%' then '/deshecho/sin_leer'
                        when f.v like '%se deshizo porque%'
                        then '/deshecho:' || coalesce(substring(f.v from 'tiene ([0-9.]+) h aprobadas y sin pagar'), '?') || 'h:'
                             || coalesce(substring(f.v from '\(([0-9.]+) a estándar\)'), '?')
                             || case when f.v like '%convivía con un journal de nómina%' then '/journal' else '' end
                        when f.v like '%se quedó en el mes cerrado%'
                        then '/en_el_cerrado' || coalesce(':' || substring(f.v from 'había pagado ([0-9.]+) h') || 'h', '')
                        when f.v like '%convive con el journal de nómina%' then '/convive'
                        when f.v like '%no se puede comprobar%' then '/sin_leer'
                        when f.v like '%que la nómina ya pagó dentro del mes%'
                        then '/pagadas:' || coalesce(substring(f.v from 'cuenta ([0-9.]+) h que la nómina'), '?') || 'h'
                             || case when f.v like '%que un jornal ya pagó dentro del mes%'
                                     then '+jornal:' || coalesce(substring(f.v from '([0-9.]+) h que un jornal'), '?') || 'h'
                                     else '' end
                        when f.v like '%que un jornal ya pagó dentro del mes%'
                        then '/jornal:' || coalesce(substring(f.v from 'cuenta ([0-9.]+) h que un jornal'), '?') || 'h'
                        when f.v like '%ya no es el de las horas aprobadas de hoy%' then '/desfasado'
                        else '/otro' end
       from fn_puentes_verificar() c
       cross join lateral jsonb_array_elements_text(coalesce(c.detalle->'fallan', '[]'::jsonb)) f(v)
      where c.control = 'devengo' and f.v like 'el devengo de ' || p_mes || ' %'
      limit 1), 't')
$$;
revoke execute on function pg_temp.c3_ctl_devengo(text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_sin_candado() returns text
language sql
immutable
as $$
  select 'omitida: no se consiguió un candado en medio segundo (alguien está usando la app o pegando un archivo en este '
         || 'momento); nada quedó a medias: vuelve a pegar este archivo en un rato'::text
$$;
revoke execute on function pg_temp.c3_sin_candado() from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- EL JORNAL DE PRUEBA (14-nov-2026, la Fase 11c: las pruebas 127 a 133, y
-- la 136).
-- c3 tampoco devenga las horas que pagó un JORNAL dentro del mes (el pago
-- por Zelle a quien cobra por horas, repartido por sus horas: c10), y el
-- devengo se pone al día solo al repartirlo, deshacerlo o des-casarlo. c10
-- (y c6, por donde entra) se pegan DESPUÉS de c3 y son opcionales: sin
-- ellos, estas pruebas salen «omitida» y lo dicen (sin c10 no hay pagos
-- repartidos por horas que apartar: c3 sigue como antes; lo comprueba la
-- 134). Con ellos, el jornal de prueba entra POR SUS PUERTAS DE VERDAD, en
-- nombre del dueño, y todo se deshace con la prueba:
--   · c3_jornal_falta(): por qué no se puede (nulo = se puede).
--   · c3_jpersona(): la persona de prueba («Zzjorn C3 PRUEBA»: nadie de la
--     cuadrilla; su usuario, su perfil de campo y su tarifa, 30 la hora).
--     Ninguna de estas pruebas usa a una persona de verdad ni sus horas: el
--     «Así es» de un jornal aprueba todos los reportes de su persona en sus
--     fechas.
--   · c3_jhora(id, fecha, horas, co, aprobada): un reporte de horas suyo en
--     la obra de las pruebas (id negativo: no gasta la secuencia).
--   · c3_jornal(n, fecha, monto, desde, hasta): su Zelle, como lo trae Plaid
--     (fn_banco_importar_filas y «Casar» solo para él), la persona dada de
--     alta (fn_jornal_persona) y «Así es» (fn_jornal_propuesta y
--     fn_jornal_aplicar, con su huella) por las horas de esas fechas.
--     Devuelve lo que dice fn_jornal_aplicar, más «movimiento». Las personas
--     de verdad cuyo patrón casara con el Zelle de prueba se aparcan dentro
--     de la prueba (como hace c10-pruebas). Si c6 o c10 no dejan montarlo en
--     esta base (una conciliación confirmada en esas fechas, un freno del
--     banco…), MXT21 con lo que dijeron: la prueba sale «omitida».
--   · c3_jornal_deshacer(reparto) y c3_jornal_descasar(movimiento): «Deshacer»
--     el reparto (fn_jornal_deshacer) y des-casar el pago en la Bandeja
--     (fn_banco_descasar), como el dueño.
--   · c3_confirmar(): LO QUE PASA AL CONFIRMAR. El devengo se pone al día en
--     un trigger DIFERIDO (corre al confirmar la transacción del «Así es»),
--     y una prueba nunca confirma: lo pone un instante en «immediate», con
--     la sesión del dueño por la API (como confirma la app), y lo devuelve a
--     diferido. Con un c3 de antes (sin ese trigger) no hace nada, y la
--     prueba dice qué no pasó.
--   · c3_c50(mes): el cuadre 50 de c10 mirando solo ESE mes ('t' si no lo
--     nombra; '-' sin c10).
--   · c3_pago(mes, obra, co): lo que el libro lleva de esa obra y ese CO en
--     ese mes FUERA de la mano de obra estándar (el pago real del jornal).
-- ---------------------------------------------------------------------
create or replace function pg_temp.c3_jornal_falta() returns text
language sql stable
set search_path = public, pg_temp
as $$
  select case when to_regclass('public.jornal_repartos') is null or to_regclass('public.jornal_reparto_horas') is null
                   or to_regclass('public.jornal_personas') is null
                   or to_regprocedure('public.fn_jornal_aplicar(uuid,date,date,text,jsonb)') is null
                   or to_regprocedure('public.fn_jornal_propuesta(uuid,date,date,jsonb)') is null
                   or to_regprocedure('public.fn_jornal_persona(jsonb)') is null
                   or to_regprocedure('public.fn_jornal_deshacer(uuid,text)') is null
              then 'omitida: el jornal (c10-costo-obra.sql) no está en esta base: sin él no hay pagos repartidos por horas que '
                   || 'apartar del devengo, y c3 sigue como antes'
              when to_regprocedure('public.fn_banco_importar_filas(jsonb)') is null
                   or to_regprocedure('public.fn_banco_casar(uuid)') is null
                   or to_regprocedure('public.fn_banco_descasar(uuid,text)') is null
              then 'omitida: el banco (c6-banco.sql) no está en esta base: el jornal de prueba entra por él'
         end
$$;
revoke execute on function pg_temp.c3_jornal_falta() from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_jpersona() returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_id   uuid := '00000000-0000-4000-a000-0000000c3a01';
  v_meta boolean := exists (select 1 from information_schema.columns
                             where table_schema = 'auth' and table_name = 'users' and column_name = 'raw_user_meta_data');
begin
  begin
    if v_meta then
      execute format('insert into auth.users (id, email, raw_user_meta_data) values (%L, %L, %L::jsonb) on conflict (id) do nothing',
                     v_id, 'c3-jornal@c3-pruebas.invalid',
                     json_build_object('nombre', 'Zzjorn C3 PRUEBA', 'name', 'Zzjorn C3 PRUEBA', 'full_name', 'Zzjorn C3 PRUEBA')::text);
    else
      execute format('insert into auth.users (id, email) values (%L, %L) on conflict (id) do nothing',
                     v_id, 'c3-jornal@c3-pruebas.invalid');
    end if;
    insert into perfiles (id, nombre, rol, activo) values (v_id, 'Zzjorn C3 PRUEBA', 'campo', true)
    on conflict (id) do update set nombre = excluded.nombre, rol = excluded.rol, activo = true;
    insert into costos_equipo (usuario_id, costo_hora) values (v_id, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
  exception
    when sqlstate '55P03' then raise;
    when others then
      raise exception using errcode = 'MXT21',
        message = format('esta base no deja crear la persona de prueba (%s: %s)', sqlstate, left(sqlerrm, 220));
  end;
  return v_id;
end $$;
revoke execute on function pg_temp.c3_jpersona() from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_jhora(p_id bigint, p_fecha date, p_horas numeric, p_co text, p_aprobada boolean default true)
returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_p uuid := '00000000-0000-4000-a000-0000000c3a01';
begin
  insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, co) overriding system value
  values (p_id, p_fecha, v_p, current_setting('mx3.obra'), p_horas, 'c3-pruebas', p_co);
  if p_aprobada then
    perform fn_horas_aprobar(v_p, p_fecha, p_fecha,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_p and h.fecha = p_fecha and h.aprobado_el is null));
  end if;
end $$;
revoke execute on function pg_temp.c3_jhora(bigint, date, numeric, text, boolean) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_jornal(p_n int, p_fecha date, p_monto numeric, p_desde date, p_hasta date) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_dueno uuid := current_setting('mx3.dueno')::uuid;
  v_p     uuid := '00000000-0000-4000-a000-0000000c3a01';
  v_ext   text := 'c3-pruebas-j' || p_n;
  v_op    jsonb := jsonb_build_object('motivo', 'c3-pruebas: el jornal de prueba (se deshace)');
  v_mov   uuid;
  v_txt   text;
  v_prop  jsonb;
  r       jsonb;
begin
  begin
    -- El Zelle, como lo trae Plaid, en nombre del dueño; y «Casar» solo para él.
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform fn_banco_importar_filas(jsonb_build_object(
      'origen', 'plaid', 'cuenta', current_setting('mx3.banco'), 'nombre', 'Plaid · c3-pruebas · ' || v_ext,
      'filas', jsonb_build_array(jsonb_build_object(
                 'id', v_ext, 'fecha', p_fecha::text, 'plaid_monto', p_monto::text,
                 'descripcion', 'Zelle payment to C3 PRUEBA ZZJORN ' || (9000 + p_n), 'tipo', 'DEBIT', 'pendiente', false))));
    select m.id into v_mov from movimientos_banco m where m.id_externo = v_ext order by m.importado_el desc limit 1;
    perform fn_banco_casar(v_mov);
    -- (las personas de verdad cuyo patrón casaría con el Zelle de prueba, aparcadas: se deshace con la prueba)
    select fn_jornal_texto(m.desc_norm, m.memo) into v_txt from movimientos_banco m where m.id = v_mov;
    perform set_config('mx_jornal.escribe', 'jornal_personas', true);
    update jornal_personas jp set activa = false where jp.activa and jp.usuario_id <> v_p and v_txt ~* jp.patron;
    perform set_config('mx_jornal.escribe', '', true);
    -- Como el dueño por la API: la persona dada de alta, la propuesta y «Así es».
    execute 'set local role authenticated';
    perform fn_jornal_persona(jsonb_build_object('usuario_id', v_p, 'patron', '\mPRUEBA ZZJORN\M'));
    v_prop := fn_jornal_propuesta(v_mov, p_desde, p_hasta, v_op);
    r := fn_jornal_aplicar(v_mov, p_desde, p_hasta, v_prop->>'visto', v_op);
    execute 'reset role';
  exception
    when sqlstate '55P03' then raise;
    when others then
      raise exception using errcode = 'MXT21',
        message = format('c6 o c10 no dejaron montar el jornal de prueba en esta base (%s: %s)', sqlstate, left(sqlerrm, 220));
  end;
  return r || jsonb_build_object('movimiento', v_mov);
end $$;
revoke execute on function pg_temp.c3_jornal(int, date, numeric, date, date) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_jornal_deshacer(p_reparto uuid) returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims',
                     json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
  execute 'set local role authenticated';
  perform fn_jornal_deshacer(p_reparto, 'c3-pruebas: se deshace el jornal de prueba');
  execute 'reset role';
end $$;
revoke execute on function pg_temp.c3_jornal_deshacer(uuid) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_jornal_descasar(p_movimiento uuid) returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims',
                     json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
  execute 'set local role authenticated';
  perform fn_banco_descasar(p_movimiento, 'c3-pruebas: des-casado en la Bandeja (se deshace)');
  execute 'reset role';
end $$;
revoke execute on function pg_temp.c3_jornal_descasar(uuid) from public, anon, authenticated, service_role;

-- EL PAGO CLASIFICADO A MANO (9-dic-2026, C-F7: las pruebas 146 y 147).
--   · c3_zelle(n, fecha, monto): el Zelle a la persona de prueba, como lo
--     trae Plaid, PENDIENTE en la Bandeja, y la persona dada de alta en el
--     jornal con su patrón (como en c3_jornal, sin repartirlo). Devuelve el
--     movimiento.
--   · c3_a_mano(mov): Edgar lo clasifica A MANO («Otra cosa… → un costo»):
--     a 5200 con la obra de las pruebas, por la puerta del banco
--     (fn_banco_clasificar), sin repartirlo por horas.
--   · c3_dice(mov, qué): lo que Edgar dice de ese pago en su tarjeta
--     (fn_jornal_pago): 'no_cuadrilla' o 'quitar'.
--   · c3_asi_es(mov, desde, hasta): «Así es» en su tarjeta (la propuesta y
--     aplicar: queda repartido por sus horas).
-- Todo como el dueño por la API; lo que c6 o c10 no dejen, MXT21 (la prueba
-- sale «omitida»).
create or replace function pg_temp.c3_zelle(p_n int, p_fecha date, p_monto numeric) returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_dueno uuid := current_setting('mx3.dueno')::uuid;
  v_p     uuid := '00000000-0000-4000-a000-0000000c3a01';
  v_ext   text := 'c3-pruebas-m' || p_n;
  v_mov   uuid;
  v_txt   text;
begin
  begin
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform fn_banco_importar_filas(jsonb_build_object(
      'origen', 'plaid', 'cuenta', current_setting('mx3.banco'), 'nombre', 'Plaid · c3-pruebas · ' || v_ext,
      'filas', jsonb_build_array(jsonb_build_object(
                 'id', v_ext, 'fecha', p_fecha::text, 'plaid_monto', p_monto::text,
                 'descripcion', 'Zelle payment to C3 PRUEBA ZZJORN ' || (9000 + p_n), 'tipo', 'DEBIT', 'pendiente', false))));
    select m.id into v_mov from movimientos_banco m where m.id_externo = v_ext order by m.importado_el desc limit 1;
    perform fn_banco_casar(v_mov);
    -- (las personas de verdad cuyo patrón casaría con el Zelle de prueba, aparcadas: se deshace con la prueba)
    select fn_jornal_texto(m.desc_norm, m.memo) into v_txt from movimientos_banco m where m.id = v_mov;
    perform set_config('mx_jornal.escribe', 'jornal_personas', true);
    update jornal_personas jp set activa = false where jp.activa and jp.usuario_id <> v_p and v_txt ~* jp.patron;
    perform set_config('mx_jornal.escribe', '', true);
    execute 'set local role authenticated';
    perform fn_jornal_persona(jsonb_build_object('usuario_id', v_p, 'patron', '\mPRUEBA ZZJORN\M'));
    execute 'reset role';
  exception
    when sqlstate '55P03' then raise;
    when others then
      raise exception using errcode = 'MXT21',
        message = format('c6 o c10 no dejaron montar el Zelle de prueba en esta base (%s: %s)', sqlstate, left(sqlerrm, 220));
  end;
  return v_mov;
end $$;
revoke execute on function pg_temp.c3_zelle(int, date, numeric) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_a_mano(p_mov uuid) returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  begin
    execute 'reset role';
    perform set_config('request.jwt.claims',
                       json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    perform fn_banco_clasificar(p_mov, jsonb_build_array(jsonb_build_object('cuenta', '5200', 'proyecto_id', current_setting('mx3.obra'))),
                                'c3-pruebas: clasificado a mano, sin repartir por horas (se deshace)');
    execute 'reset role';
  exception
    when sqlstate '55P03' then raise;
    when others then
      raise exception using errcode = 'MXT21',
        message = format('c6 no dejó clasificar a mano el Zelle de prueba en esta base (%s: %s)', sqlstate, left(sqlerrm, 220));
  end;
end $$;
revoke execute on function pg_temp.c3_a_mano(uuid) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_dice(p_mov uuid, p_que text) returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  begin
    execute 'reset role';
    perform set_config('request.jwt.claims',
                       json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', current_setting('mx3.dueno'), true);
    execute 'set local role authenticated';
    execute 'select public.fn_jornal_pago($1)' using jsonb_build_object('movimiento_id', p_mov, p_que, true);
    execute 'reset role';
  exception
    when sqlstate '55P03' then raise;
    when others then
      raise exception using errcode = 'MXT21',
        message = format('c10 no dejó decir «%s» del Zelle de prueba en esta base (%s: %s)', p_que, sqlstate, left(sqlerrm, 220));
  end;
end $$;
revoke execute on function pg_temp.c3_dice(uuid, text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_asi_es(p_mov uuid, p_desde date, p_hasta date) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_op   jsonb := jsonb_build_object('motivo', 'c3-pruebas: el jornal de prueba (se deshace)');
  v_prop jsonb;
  r      jsonb;
begin
  begin
    execute 'reset role';
    perform set_config('request.jwt.claims',
                       json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    v_prop := fn_jornal_propuesta(p_mov, p_desde, p_hasta, v_op);
    r := fn_jornal_aplicar(p_mov, p_desde, p_hasta, v_prop->>'visto', v_op);
    execute 'reset role';
  exception
    when sqlstate '55P03' then raise;
    when others then
      raise exception using errcode = 'MXT21',
        message = format('c6 o c10 no dejaron aceptar con «Así es» el Zelle de prueba en esta base (%s: %s)', sqlstate, left(sqlerrm, 220));
  end;
  return r;
end $$;
revoke execute on function pg_temp.c3_asi_es(uuid, date, date) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_confirmar() returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  if exists (select 1 from pg_trigger t
              where t.tgrelid = 'public.asientos'::regclass and t.tgname = 'trg_puente_asientos_jornal' and t.tgconstraint <> 0) then
    execute 'reset role';
    perform set_config('request.jwt.claims',
                       json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    execute 'set constraints public.trg_puente_asientos_jornal immediate';
    execute 'set constraints public.trg_puente_asientos_jornal deferred';
    execute 'reset role';
  end if;
end $$;
revoke execute on function pg_temp.c3_confirmar() from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_c50(p_mes text) returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v text;
begin
  if to_regclass('public.v_jornal_control') is null then
    return '-';
  end if;
  execute 'select case when k.ok or k.detalle not like ''%'' || $1 || '': el devengo %'' then ''t'' else ''f'' end '
       || 'from public.v_jornal_control k where k.orden = 50'
     into v using p_mes;
  return coalesce(v, '-');
end $$;
revoke execute on function pg_temp.c3_c50(text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_pago(p_mes text, p_obra text, p_co text) returns numeric
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(sum(l.monto), 0)
    from asiento_lineas l join asientos a on a.id = l.asiento_id
   where a.periodo = p_mes and l.cuenta <> (select pc.cuenta from puente_cuentas pc where pc.rol = 'mano_obra')
     and l.proyecto_id = p_obra and l.co = p_co
$$;
revoke execute on function pg_temp.c3_pago(text, text, text) from public, anon, authenticated, service_role;

-- EL MES DEL DEVENGO, CON SU HISTORIA (la revisión de la Fase 11c).
--   · c3_dev_accion(mes): lo que dirá fn_horas_devengar al poner en ese mes
--     el devengo de una prueba: «sustituido» si el mes ya tiene su devengo
--     (vivo) o lo tuvo y se deshizo sin sustituto (el nuevo dice a cuál
--     sustituye: c2), y «posteado» si nunca lo tuvo. Antes las pruebas del
--     devengo miraban solo el vivo, y en un mes cuyo devengo se había
--     deshecho (sin horas que devengar: una nómina o un jornal lo pagaron
--     todo) esperaban «posteado» y salían en rojo sin que nada estuviera
--     roto.
--   · c3_dev_dormido(mes): el mes no tiene devengo vivo, pero Edgar lo
--     devengó y el puente lo deshizo porque no quedaba nada sin pagar (su
--     papel: no_aplica / sin_horas). En un mes así, el jornal que deja horas
--     sin pagar vuelve a poner el devengo solo.
create or replace function pg_temp.c3_dev_accion(p_mes text) returns text
language sql stable
set search_path = public, pg_temp
as $$
  select case when p_mes is not null
                   and (pg_temp.c3_vivo('horas_devengo', p_mes) is not null
                        or fn_puente_sustituible('horas_devengo', p_mes) is not null)
              then 'sustituido' else 'posteado' end
$$;
revoke execute on function pg_temp.c3_dev_accion(text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_dev_dormido(p_mes text) returns boolean
language sql stable
set search_path = public, pg_temp
as $$
  select p_mes is not null and pg_temp.c3_vivo('horas_devengo', p_mes) is null
         and exists (select 1 from puente_documentos d
                      where d.tabla = 'horas_devengo' and d.documento_id = p_mes and d.estado = 'no_aplica' and d.codigo = 'sin_horas')
         and exists (select 1 from asientos a
                      where a.origen_tabla = 'horas_devengo' and a.origen_id = p_mes and a.camino = 'puente')
$$;
revoke execute on function pg_temp.c3_dev_dormido(text) from public, anon, authenticated, service_role;

-- EL DEVENGO QUE EL PUENTE DESHIZO Y VUELVE A TENER QUÉ DEVENGAR (14-nov-2026,
-- la segunda vuelta de la Fase 11c: las pruebas 137 a 139).
--   · c3_paga_todo(mes, corrida, fecha, co): la nómina DE PRUEBA (su journal,
--     c3_nomina, y la marca sin dinero de prueba, c3_marca) paga, con fecha
--     de ese día, TODO lo que el devengo del mes llevaría hoy: las horas de
--     la prueba y, si el mes trae horas de verdad por devengar, esas también.
--     Así el devengo de la prueba se queda sin horas en cualquier base (con
--     datos de verdad la 136 sale «omitida»; estas no). Todo se deshace con
--     la prueba.
--   · c3_dev_papel(mes): el papel del devengo de ese mes en el puente
--     (estado:código), o sin_papel.
--   · c3_cierre_devengo(mes): la fila del cierre (c9, fn_cierre_revisar) que
--     cuenta el control devengo de los puentes: su nivel y si va en su fila
--     (130 + el lugar de «devengo» entre los controles de los puentes en
--     rojo, por orden alfabético: la 131 si es el único), o 't' si no hay
--     ninguna en rojo. Sin c9 (se pega después y es opcional), 'sin_c9'.
--   · c3_cerrar_prueba(mes): intenta cerrar hasta ese mes (c3_cerrar_hasta)
--     DENTRO de una subtransacción que se deshace siempre, y dice qué pasó:
--     'cerrado', o el código del error; si es la guarda del devengo que el
--     puente deshizo, con /dice_como (manda a devengar ese mes) o
--     /dice_que_pegar (los repartos de los jornales no se dejan leer), y
--     /journal si se deshizo por un journal que no decía qué pagó. Quien la
--     llama tiene ya periodos en exclusiva (MXT09 si no).
create or replace function pg_temp.c3_paga_todo(p_mes text, p_corrida uuid, p_fecha date, p_co text) returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  perform pg_temp.c3_nomina(p_corrida, p_fecha, current_setting('mx3.obra'), p_co, 250.00);
  perform pg_temp.c3_marca(
    (select coalesce(jsonb_agg(jsonb_build_object('horas_id', (e->>'horas_id')::bigint, 'corrida_id', p_corrida, 'dia_pago', p_fecha)),
                     '[]'::jsonb)
       from jsonb_array_elements(coalesce(fn_puente_devengo_plan(p_mes)->'documento'->'horas', '[]'::jsonb)) e));
end $$;
revoke execute on function pg_temp.c3_paga_todo(text, uuid, date, text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_dev_papel(p_mes text) returns text
language sql stable
set search_path = public, pg_temp
as $$
  select coalesce((select d.estado || ':' || coalesce(d.codigo, '-') from puente_documentos d
                    where d.tabla = 'horas_devengo' and d.documento_id = p_mes), 'sin_papel')
$$;
revoke execute on function pg_temp.c3_dev_papel(text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_cierre_devengo(p_mes text) returns text
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_j jsonb;
  v   text;
begin
  if to_regprocedure('public.fn_cierre_revisar(text)') is null then
    return 'sin_c9';
  end if;
  -- (UNA sola revisión del cierre, y su lugar se cuenta en sus propias filas: con el libro lleno la revisión tarda
  -- segundos, y el tramo que la pide tiene el libro tomado mientras)
  execute 'select coalesce(jsonb_agg(jsonb_build_object(''orden'', r.orden, ''control'', r.control, ''nivel'', r.nivel)), ''[]''::jsonb) '
       ||   'from public.fn_cierre_revisar($1) r where r.control like ''puentes: %'' and not r.ok'
     into v_j using p_mes;
  select (e->>'nivel') || case when (e->>'orden')::int = 130 + (select count(*) from jsonb_array_elements(v_j) x
                                                                where substr(x->>'control', 10) <= 'devengo')
                               then '/en_su_fila' else '/fila_' || (e->>'orden') end
    into v
    from jsonb_array_elements(v_j) e
   where e->>'control' = 'puentes: devengo';
  return coalesce(v, 't');
end $$;
revoke execute on function pg_temp.c3_cierre_devengo(text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_cerrar_prueba(p_mes text) returns text
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v text;
begin
  begin
    perform pg_temp.c3_cerrar_hasta(p_mes);
    select p.estado into v from periodos p where p.periodo = p_mes;
    raise exception using errcode = 'MXT01';
  exception
    when sqlstate 'MXT01' then null;
    when sqlstate 'MXT09' then raise;
    when sqlstate '55P03' then raise;
    when others then
      v := sqlstate
           || case -- (9-dic-2026, C-F7: lo frena un pago clasificado a mano a quien cobra por horas, y dice cómo se resuelve)
                   when sqlerrm like '%' || p_mes || ' no se cierra%clasificado(s) a mano en la Bandeja%«Así es»%«No es de la cuadrilla»%'
                                     || 'fn_horas_devengar(''' || p_mes || ''')%'
                   then '/a_mano' || case when sqlerrm like '%se deshizo porque%' then '/deshecho' else '' end
                   when sqlerrm like '%' || p_mes || ' no se cierra así%se deshizo porque%'
                   then case when sqlerrm like '%no se puede comprobar%c10-costo-obra.sql%fn_horas_devengar(''' || p_mes || ''')%'
                             then '/dice_que_pegar'
                             when sqlerrm like '%Devéngalo antes: select fn_horas_devengar(''' || p_mes || ''')%' then '/dice_como'
                             else '/no_dice_como' end
                        || case when sqlerrm like '%convivía con un journal de nómina%' then '/journal' else '' end
                   else ': ' || left(sqlerrm, 80) end;
  end;
  return v;
end $$;
revoke execute on function pg_temp.c3_cerrar_prueba(text) from public, anon, authenticated, service_role;

-- LOS TRAMOS CORTOS de la 137, la 138 y la 139. Con el libro lleno (10.000
-- asientos) cada lectura del control de los puentes y cada cierre de un mes
-- tardan lo suyo, y una prueba que postea tiene el libro tomado (la cadena
-- de c2) hasta que su subtransacción se deshace. Para que ninguna subida de
-- la app espere más de unos segundos (pruebas/conta/README.md: ninguna
-- subtransacción de estas pruebas tiene el libro más de unos 5 s;
-- pruebas/conta/c4-volumen.sh lo mide con cuatro teléfonos subiendo
-- tickets), cada una de estas tres va en VARIOS TRAMOS, cada uno su
-- subtransacción (monta lo suyo, mira una o dos cosas y se deshace: suelta
-- sus candados), y no en uno largo.
--   · c3_dv_abrir(cierra): lo primero de cada tramo: el tope de MEDIO
--     SEGUNDO para cualquier espera (antes de pedir nada), la persona de
--     prueba y, si el tramo cierra meses, los cajones de los recibos y
--     periodos en exclusiva (en ese orden, el de la app; ver la cabecera).
--   · c3_devengar_dueno(mes): fn_horas_devengar como el dueño por la API,
--     sin el código del teléfono (aal1); devuelve lo que contesta.
--   · c3_dv_deshecho(mes, desde, corrida, co, id): deja el mes con su devengo
--     DESHECHO por falta de horas, como cuando una nómina paga dentro del
--     mes todo lo que llevaba: una hora de la persona de prueba (8 h × 30,
--     el día 12), el mes devengado, la nómina de prueba que lo paga todo
--     (c3_paga_todo, el día 14) y el devengo puesto al día (lo que hace c15
--     al postear): devuelve «reversado/no_aplica:sin_horas».
--   · c3_nomina_real(desde): LA NÓMINA DE VERDAD (c15) de la persona de
--     prueba, por sus puertas y como el dueño con el código del teléfono: su
--     archivo de Gusto (sintético: una persona, 8 h, bruto 240.00, cuadra al
--     centavo; período del día 1 al 14 y día de pago el 20 del mes de las
--     pruebas), importado, la persona enlazada y confirmada, la propuesta y
--     posteado lo visto. Devuelve {corrida, postear: lo que contestó}. Lo
--     que c15 no deje (un mapeo cambiado, otra nómina de ese día…), MXT23
--     con lo que dijo: la prueba sale «omitida».
--   · c3_nomina_real_anular(corrida): la anula (fn_nomina_anular), igual.
create or replace function pg_temp.c3_dv_abrir(p_cierra boolean default false) returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  perform set_config('lock_timeout', '500ms', true);
  if p_cierra then
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;   -- antes que el de la cadena (ver la cabecera)
  end if;
  perform pg_temp.c3_jpersona();
end $$;
revoke execute on function pg_temp.c3_dv_abrir(boolean) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_devengar_dueno(p_mes text) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r jsonb;
begin
  execute 'reset role';
  perform set_config('request.jwt.claims',
                     json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal1')::text, true);
  execute 'set local role authenticated';
  begin
    r := fn_horas_devengar(p_mes);
  exception when others then
    execute 'reset role';
    raise;
  end;
  execute 'reset role';
  return r;
end $$;
revoke execute on function pg_temp.c3_devengar_dueno(text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_dv_deshecho(p_mes text, p_desde date, p_corrida uuid, p_co text, p_id bigint) returns text
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v text;
begin
  perform pg_temp.c3_jhora(p_id, p_desde + 11, 8.0, p_co);
  perform fn_horas_devengar(p_mes);
  perform pg_temp.c3_paga_todo(p_mes, p_corrida, p_desde + 13, p_co);
  v := fn_horas_devengar(p_mes)->>'accion';
  return v || '/' || pg_temp.c3_dev_papel(p_mes);
end $$;
revoke execute on function pg_temp.c3_dv_deshecho(text, date, uuid, text, bigint) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_nomina_real(p_desde date) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_dueno uuid := current_setting('mx3.dueno')::uuid;
  v_p     uuid := '00000000-0000-4000-a000-0000000c3a01';
  v_csv   text;
  v_arch  jsonb;
  v_r     jsonb;
  v_k     uuid;
  v_prop  jsonb;
begin
  begin
    v_csv := 'Employee first name,Employee last name,Pay period start,Pay period end,Check date,Payroll type,Payment method,Regular hours,'
          || 'Regular earnings,Gross earnings,Employee federal income tax,Employee social security tax,Employee medicare tax,Employee taxes,'
          || 'Net pay,Check amount,Employer social security tax,Employer medicare tax,Employer FUTA tax,Employer SUTA tax,Employer taxes'
          || E'\n'
          || format('Zzjorn,C3 PRUEBA,%s,%s,%s,Regular,Direct Deposit,8.00,240.00,240.00,10.00,14.88,3.48,28.36,211.64,211.64,14.88,3.48,1.44,'
                    '6.48,26.28', to_char(p_desde, 'MM/DD/YYYY'), to_char(p_desde + 13, 'MM/DD/YYYY'), to_char(p_desde + 19, 'MM/DD/YYYY'));
    v_arch := jsonb_build_object('nombre', 'zz-c3-pruebas-nomina.csv', 'sha256', encode(sha256(convert_to(v_csv, 'UTF8')), 'hex'),
                                 'bytes', octet_length(v_csv),
                                 'filas', (select jsonb_agg(to_jsonb(string_to_array(t.l, ',')) order by t.n)
                                             from unnest(string_to_array(v_csv, E'\n')) with ordinality as t(l, n)));
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    execute 'set local role authenticated';
    execute 'select public.fn_nomina_importar($1, ''{}''::jsonb)' into v_r using v_arch;
    select (q->>'corrida')::uuid into v_k from jsonb_array_elements(v_r->'corridas') q where q->>'resultado' = 'nueva' limit 1;
    if v_k is null then
      raise exception using errcode = 'MXT23', message = format('al importarla dijo: %s', left(coalesce(v_r->>'mensaje', v_r::text), 200));
    end if;
    execute 'select public.fn_nomina_persona(jsonb_build_object(''id'', (select np.id from public.nomina_personas np '
         || 'where np.clave = public.fn_nomina_clave(''Zzjorn C3 PRUEBA'')), ''usuario_id'', $1, ''clase'', ''campo'', ''confirmar'', true))'
      using v_p;
    execute 'select public.fn_nomina_propuesta($1)' into v_prop using v_k;
    if not coalesce((v_prop->>'puede_postear')::boolean, false) then
      raise exception using errcode = 'MXT23',
        message = format('no la deja postear: %s',
                         left(coalesce((select string_agg(q->>'codigo', ', ') from jsonb_array_elements(v_prop->'frenos') q), 'sin frenos'), 200));
    end if;
    execute 'select public.fn_nomina_postear($1, $2)' into v_r using v_k, v_prop->>'visto';
    execute 'reset role';
  exception
    when sqlstate 'MXT23' then
      execute 'reset role';
      raise;
    when sqlstate '55P03' then
      execute 'reset role';
      raise;
    when others then
      execute 'reset role';
      raise exception using errcode = 'MXT23', message = format('%s: %s', sqlstate, left(sqlerrm, 220));
  end;
  return jsonb_build_object('corrida', v_k, 'postear', v_r);
end $$;
revoke execute on function pg_temp.c3_nomina_real(date) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_nomina_real_anular(p_corrida uuid) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_r jsonb;
begin
  begin
    execute 'reset role';
    perform set_config('request.jwt.claims',
                       json_build_object('sub', current_setting('mx3.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    execute 'select public.fn_nomina_anular($1, ''c3-pruebas: la nómina de prueba se anula y no se vuelve a subir (se deshace)'')'
       into v_r using p_corrida;
    execute 'reset role';
  exception
    when sqlstate '55P03' then
      execute 'reset role';
      raise;
    when others then
      execute 'reset role';
      raise exception using errcode = 'MXT23', message = format('al anularla: %s: %s', sqlstate, left(sqlerrm, 220));
  end;
  return v_r;
end $$;
revoke execute on function pg_temp.c3_nomina_real_anular(uuid) from public, anon, authenticated, service_role;

-- EL CORTE DE PRUEBA (la 133; 14-nov-2026, el arreglo de la Fase 11c). Para
-- ver qué hace c3 cuando los repartos de los jornales NO SE DEJAN LEER sin
-- tocar las tablas de c10 (cambiarles algo pide la tabla en exclusiva, y
-- quien estuviera leyendo Costo por obra esperaría): dentro de la
-- subtransacción de la prueba, el corte de verdad pasa a llamarse
-- fn_puente_devengo_corte_c3 y en su sitio queda uno de prueba que contesta
-- LO MISMO que el de verdad y, solo mientras la prueba lo pide
-- (mx3.jornales_sin_leer = 'si'), lo que el de verdad contesta de los
-- jornales cuando su lectura falla: jornales = error, con su porqué, y
-- ninguna hora pagada por un jornal. Cambiar el nombre de una función y
-- crear otra no le pide un candado a ninguna tabla, nadie más las ve y se
-- deshacen con la prueba (como el reloj fingido). Como el SQL Editor.
create or replace function pg_temp.c3_corte_de_prueba() returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  execute 'alter function public.fn_puente_devengo_corte(bigint[], date) rename to fn_puente_devengo_corte_c3';
  execute $f$
    create function public.fn_puente_devengo_corte(p_ids bigint[], p_hasta date) returns jsonb
    language sql stable
    set search_path = public, pg_temp
    as $b$
      select case when coalesce(current_setting('mx3.jornales_sin_leer', true), '') = 'si'
                  then c.v || jsonb_build_object('jornales', 'error',
                                                 'jornales_error', 'c3-pruebas: los repartos de prueba no se dejan leer',
                                                 'pagadas_jornal', '[]'::jsonb)
                  else c.v end
        from (select public.fn_puente_devengo_corte_c3(p_ids, p_hasta) as v) c
    $b$
  $f$;
  execute 'revoke execute on function public.fn_puente_devengo_corte(bigint[], date) from public, anon, authenticated, service_role';
end $$;
revoke execute on function pg_temp.c3_corte_de_prueba() from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- Preparación: solo lee. Lo que usan todas las pruebas, en ajustes de la
-- sesión (mx3.*), que mueren con ella.
-- ---------------------------------------------------------------------
do $$
declare
  v_dueno   uuid;
  v_equipo  uuid;
  v_obra    text;
  v_mes     text;
  v_desde   date;
  v_sig     text;
  v_mdev    text;
  v_ddev    date;
  v_sdev    text;
  v_tope    date;
  v_mtope   text;
  v_dentro  boolean;
  v_mat     text;
  v_veh     text;
  v_capital text;
  v_r       record;
  v_cod     text;
  v_con_plan boolean := to_regprocedure('public.fn_puente_devengo_plan(text)') is not null;
  v_hoy     date := fn_fecha_miami(now());
  v_ref     date;
begin
  select id into v_dueno from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1;
  select id into v_equipo from perfiles where rol <> 'dueno' and coalesce(activo, true) order by creado limit 1;
  -- Una obra con tipo; mejor una sin retención pactada en su estimado (una
  -- factura de prueba de una obra con retención esperaría a que se diga).
  select p.id into v_obra from proyectos p
   where nullif(btrim(p.tipo), '') is not null
   order by exists (select 1 from estimados e where e.proyecto_id = p.id and coalesce(e.retencion_pct, 0) > 0), p.id
   limit 1;
  select periodo, desde into v_mes, v_desde from periodos
   where tipo = 'mes' and estado = 'abierto' and desde >= fn_puente_corte() order by desde limit 1;
  select periodo into v_sig from periodos
   where tipo = 'mes' and estado = 'abierto' and desde = (v_desde + interval '1 month')::date;
  -- El mes del DEVENGO (las pruebas 28, 57, 67, 74, 77, 99 y de la 121 a la
  -- 125): el primer mes abierto desde el corte SIN un journal de nómina vivo
  -- que no diga qué horas pagó, con la misma regla de c3 (abajo; hasta el
  -- 13-nov, cualquier asiento vivo de origen «nomina…» fechado en el mes). En
  -- un mes así el devengo estándar se niega (MX008) y esas seis salían en
  -- rojo en producción desde la primera nómina (la del proveedor anterior,
  -- de octubre a diciembre, con fn_banco_nomina; y la de Gusto cada mes).
  -- Sin ninguno, salen «omitida» y lo dicen (c3_sin_mes_devengo).
  -- Y que se pueda postear: el devengo va el último día de su mes, y c2 no
  -- deja nada después de su tope (hoy + 45 días, o el fin del mes siguiente
  -- al primer mes abierto: el mismo cálculo de fn_asientos_al_insertar; la
  -- 99 postea en el mes siguiente después de cerrar con el reloj
  -- fingido, que mueve el tope). Con la nómina semanal, en
  -- cuanto el mes en curso tenía su primer journal y el anterior seguía
  -- abierto, el mes del devengo era el de después, pasaba del tope, y las
  -- seis salían en rojo (MX002) en vez de «omitida». (27-sep, la ronda 3
  -- de c6; c3-puentes.sql no cambia.)
  -- (C-F20, 9-dic) LA FECHA DE REFERENCIA (mx3.fecha_ref, si quien corre las
  -- pruebas la puso en esta sesión y es anterior a hoy): el tope con el que
  -- se elige el mes del devengo es el de ese día, y así la elección no
  -- depende del día en que se corre. Nunca pasa del tope de verdad.
  begin
    v_ref := nullif(btrim(coalesce(current_setting('mx3.fecha_ref', true), '')), '')::date;
  exception when others then
    raise exception using errcode = '22023',
      message = format('c3-pruebas: mx3.fecha_ref tiene que ser una fecha (AAAA-MM-DD), y dice «%s».', current_setting('mx3.fecha_ref', true));
  end;
  if v_ref is not null and v_ref < v_hoy then
    v_hoy := v_ref;
  else
    v_ref := null;
  end if;
  perform set_config('mx3.fecha_ref_vale', coalesce(v_ref::text, ''), false);
  v_tope := greatest(v_hoy + 45,
                     coalesce((select (date_trunc('month', min(p.desde)::timestamp) + interval '2 month')::date - 1
                                 from periodos p where p.tipo = 'mes' and p.estado = 'abierto'),
                              v_hoy + 45));
  -- (13-nov-2026, la Fase 11b) c3 ya devenga un mes con la nómina de c15:
  -- el mes del devengo es el primero que c3 DEJA DEVENGAR, y lo dice su
  -- propio plan (no «nomina_en_el_mes»: sin un journal de nómina que no diga
  -- qué horas pagó). Con un c3 de antes el plan dice eso de cualquier
  -- journal: la regla de siempre. Sin el plan (en rojo, solo el bloque A),
  -- la regla de siempre, escrita aquí.
  for v_r in select p.periodo, p.desde, p.hasta from periodos p
              where p.tipo = 'mes' and p.estado = 'abierto' and p.desde >= fn_puente_corte()
              order by p.desde loop
    if v_con_plan then
      execute 'select public.fn_puente_devengo_plan($1)->>' || quote_literal('codigo') into v_cod using v_r.periodo;
      continue when v_cod is not distinct from 'nomina_en_el_mes';
    else
      continue when exists (select 1 from asientos a
                             where coalesce(a.origen_tabla, '') like 'nomina%'
                               and a.fecha_contable between v_r.desde and v_r.hasta
                               and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso'));
    end if;
    v_mdev := v_r.periodo;
    v_ddev := v_r.desde;
    v_dentro := v_r.hasta <= v_tope;
    exit;
  end loop;
  if not coalesce(v_dentro, true) then
    v_mtope := v_mdev;
    v_mdev := null;
    v_ddev := null;
  end if;
  select periodo into v_sdev from periodos
   where tipo = 'mes' and estado = 'abierto' and desde = (v_ddev + interval '1 month')::date;
  select codigo into v_mat from cuentas
   where tipo = 'costo' and regla_obra = 'obligatoria' and regla_cost_code <> 'prohibida' and activa and imputable
   order by (codigo = '5100') desc, codigo limit 1;
  select codigo into v_veh from cuentas
   where tipo = 'gasto' and regla_obra = 'prohibida' and activa and imputable
   order by (codigo = '6300') desc, codigo limit 1;
  select codigo into v_capital from cuentas
   where tipo = 'capital' and regla_obra = 'prohibida' and activa and imputable
   order by (codigo = '3900') desc, codigo limit 1;
  perform set_config('mx3.dueno',    coalesce(v_dueno::text, ''), false);
  perform set_config('mx3.equipo',   coalesce(v_equipo::text, ''), false);
  perform set_config('mx3.obra',     coalesce(v_obra, ''), false);
  perform set_config('mx3.mes',      coalesce(v_mes, ''), false);
  perform set_config('mx3.desde',    coalesce(v_desde::text, ''), false);
  perform set_config('mx3.sig',      coalesce(v_sig, ''), false);
  perform set_config('mx3.mes_dev',   coalesce(v_mdev, ''), false);
  perform set_config('mx3.mes_dev_tope', coalesce(v_mtope, ''), false);
  perform set_config('mx3.tope',      coalesce(v_tope::text, ''), false);
  perform set_config('mx3.desde_dev', coalesce(v_ddev::text, ''), false);
  perform set_config('mx3.sig_dev',   coalesce(v_sdev, ''), false);
  perform set_config('mx3.material', coalesce(v_mat, ''), false);
  perform set_config('mx3.vehiculo', coalesce(v_veh, ''), false);
  perform set_config('mx3.capital',  coalesce(v_capital, ''), false);
  perform set_config('mx3.banco',    coalesce(fn_puente_cuenta_de('banco'), ''), false);
  perform set_config('mx3.foto',     pg_temp.c3_foto(), false);
end $$;


-- =====================================================================
-- Cada puente produce el asiento correcto
-- =====================================================================

-- 1. Un recibo con tarjeta, subido por Edgar desde la app (rol de la app):
--    Dr la cuenta del material por obra y CO, por el TOTAL con impuesto /
--    Cr la subcuenta de la tarjeta. Camino puente, con quién lo subió, y
--    el recibo apunta a su asiento.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mat   text := current_setting('mx3.material', true);
  v_id    uuid;
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('lineas=%s:245.37:%s:CO-9:-:- | 2100-9998:-245.37:-:-:-:- camino=puente rol=authenticated quien=dueño '
                  'papel=apunta estado=contabilizado', v_mat, v_obra);
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (1, 'recibo con tarjeta: Dr material por obra (total con impuesto) / Cr la tarjeta', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    -- (Subido el día de su fecha: el reloj del banco puede ser de antes del
    -- corte, y un recibo subido antes del corte es de antes del corte.)
    insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, co, fecha, categoria, subtotal, tax,
                         num_recibo, metodo_pago, ultimos4, creado)
    overriding system value
    values (-3100001, v_obra, 'recibos/c3/1.jpg', 245.37, 'C3 PRUEBAS SUPPLY', 'c3-pruebas', 'leido', v_dueno, 'CO-9',
            v_desde + 4, 'material', 229.32, 16.05, 'T-1', 'credito', '9998',
            ((v_desde + 4) + time '12:00') at time zone 'America/New_York');
    execute 'reset role';
    v_id := pg_temp.c3_vivo('recibos', '-3100001');
    select format('lineas=%s camino=%s rol=%s quien=%s papel=%s estado=%s', pg_temp.c3_lineas(v_id), a.camino, a.rol_bd,
                  case when a.usuario_id = v_dueno then 'dueño' else coalesce(a.usuario_id::text, '-') end,
                  case when r.contabilizado_en = v_id then 'apunta' else 'no apunta' end,
                  coalesce((select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100001'), '-'))
      into v_obt
      from recibos r left join asientos a on a.id = v_id
     where r.id = -3100001;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (1, 'recibo con tarjeta: Dr material por obra (total con impuesto) / Cr la tarjeta', v_esp,
                               coalesce(v_obt, 'no posteó'), coalesce(v_obt = v_esp, false));
end $$;

-- 2. Un recibo A CUENTA del supply: Cr 2010 a nombre del proveedor, con el
--    recibo como partida abierta. La CxP por proveedor lo enseña abierto.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mat   text := current_setting('mx3.material', true);
  v_f     jsonb;
  v_id    uuid;
  v_ter   text;
  v_cxp   numeric;
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('lineas=%s:1288.10:%s:-:-:- | %s:-1288.10:-:-:proveedor:recibos/-3100002 tercero=el supply cxp_abierta=1288.10',
                  v_mat, v_obra, fn_puente_cuenta_de('cxp'));
  if v_obra is null or v_desde is null then
    insert into _pruebas values (2, 'recibo a cuenta: Cr 2010 por proveedor, partida abierta', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100002, 'total', '1288.10', 'tax', '84.27',
                                                 'metodo_pago', 'cuenta_proveedor', 'ultimos4', null));
    v_id := pg_temp.c3_vivo('recibos', '-3100002');
    select case when l.tercero_id = v_f->>'proveedor' then 'el supply' else coalesce(l.tercero_id, '-') end into v_ter
      from asiento_lineas l where l.asiento_id = v_id and l.tercero_tipo is not null;
    select c.saldo into v_cxp from cxp_abierta c where c.partida_tabla = 'recibos' and c.partida_id = '-3100002';
    v_obt := format('lineas=%s tercero=%s cxp_abierta=%s', pg_temp.c3_lineas(v_id), coalesce(v_ter, '-'), coalesce(v_cxp::text, '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (2, 'recibo a cuenta: Cr 2010 por proveedor, partida abierta', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 3. Pagado por banco (cheque, ACH, Zelle): Cr la cuenta de banco. Y una
--    DEVOLUCIÓN (total en negativo, como la guarda la app): los signos se
--    dan vuelta solos.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mat   text := current_setting('mx3.material', true);
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('banco=%s:60.00:%s:-:-:- | %s:-60.00:-:-:-:- devolucion=%s:-45.99:%s:-:-:- | 2100-9998:45.99:-:-:-:-',
                  v_mat, v_obra, current_setting('mx3.banco', true), v_mat, v_obra);
  if v_obra is null or v_desde is null then
    insert into _pruebas values (3, 'pagado por banco, y una devolución', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100003, 'total', '60.00', 'metodo_pago', 'zelle', 'ultimos4', null));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100004, 'total', '-45.99', 'notas', 'DEVOLUCIÓN — c3-pruebas'));
    v_obt := format('banco=%s devolucion=%s', pg_temp.c3_lineas(pg_temp.c3_vivo('recibos', '-3100003')),
                    pg_temp.c3_lineas(pg_temp.c3_vivo('recibos', '-3100004')));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (3, 'pagado por banco, y una devolución', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 4. Reembolso: lo pagó de su bolsillo quien subió el recibo. Un empleado
--    → 2250 a su nombre; Edgar → 2900. Los dos abren su partida.
do $$
declare
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_ter    text;
  v_obt    text;
  v_esp    text;
begin
  v_esp := format('empleado=%s:-30.00:-:-:empleado:recibos/-3100005 a_nombre_de=el empleado dueno=%s:-40.00:-:-:-:recibos/-3100006',
                  fn_puente_cuenta_de('reembolso_empleado'), fn_puente_cuenta_de('reembolso_dueno'));
  if v_obra is null or v_desde is null or v_dueno is null or v_equipo is null then
    insert into _pruebas values (4, 'reembolso: empleado → 2250 a su nombre; Edgar → 2900', v_esp,
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100005, 'total', '30.00', 'metodo_pago', 'efectivo',
                                                 'ultimos4', null, 'autor_id', v_equipo));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100006, 'total', '40.00', 'metodo_pago', 'efectivo',
                                                 'ultimos4', null, 'autor_id', v_dueno));
    select case when l.tercero_id = v_equipo::text then 'el empleado' else coalesce(l.tercero_id, '-') end into v_ter
      from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('recibos', '-3100005') and l.monto < 0;
    v_obt := format('empleado=%s a_nombre_de=%s dueno=%s',
                    split_part(pg_temp.c3_lineas(pg_temp.c3_vivo('recibos', '-3100005')), ' | ', 2), coalesce(v_ter, '-'),
                    split_part(pg_temp.c3_lineas(pg_temp.c3_vivo('recibos', '-3100006')), ' | ', 2));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (4, 'reembolso: empleado → 2250 a su nombre; Edgar → 2900', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 5. Un trabajo externo (el ayudante por horas): Dr 5200 por obra / Cr 2010
--    con su propia partida, a nombre del proveedor enlazado al ayudante.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_ter   text;
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('lineas=%s:320.00:%s:-:-:- | %s:-320.00:-:-:proveedor:trabajos_externos/-3100007 tercero=el ayudante',
                  fn_puente_cuenta_de('subcontratos'), v_obra, fn_puente_cuenta_de('cxp'));
  if v_obra is null or v_desde is null then
    insert into _pruebas values (5, 'trabajo externo: Dr 5200 por obra / Cr 2010 con su partida', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, horas, costo, externo_id) overriding system value
    values (-3100007, v_obra, 'c3-pruebas ayudante, demolición 2 días', v_desde + 2, 'horas', 16, 320.00, -3900001);
    select case when l.tercero_id = v_f->>'proveedor_ayudante' then 'el ayudante' else coalesce(l.tercero_id, '-') end into v_ter
      from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('trabajos_externos', '-3100007') and l.monto < 0;
    v_obt := format('lineas=%s tercero=%s', pg_temp.c3_lineas(pg_temp.c3_vivo('trabajos_externos', '-3100007')), coalesce(v_ter, '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (5, 'trabajo externo: Dr 5200 por obra / Cr 2010 con su partida', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 6. Una factura emitida con retención: Dr 1110 lo que se cobra ahora y
--    1120 la retención (las dos con la factura como partida, por obra) / Cr
--    el ingreso del tipo de su obra, por el total.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_obt   text;
  v_esp   text;
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (6, 'factura con retención: Dr 1110 + 1120 / Cr el ingreso de su tipo de obra', '-',
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    v_esp := format('lineas=%s:9000.00:%s:-:-:facturas/-3100008 | %s:1000.00:%s:-:-:facturas/-3100008 | %s:-10000.00:%s:-:-:- estado=emitida',
                    fn_puente_cuenta_de('cxc'), v_obra, fn_puente_cuenta_de('retencion_cxc'), v_obra, v_f->>'ingreso', v_obra);
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3100008, v_obra, 'C3-8', v_desde + 9, 10000.00, 1000.00);
    select format('lineas=%s estado=%s', pg_temp.c3_lineas(pg_temp.c3_vivo('facturas', '-3100008')), f.estado) into v_obt
      from facturas f where f.id = -3100008;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (6, 'factura con retención: Dr 1110 + 1120 / Cr el ingreso de su tipo de obra', coalesce(v_esp, '-'),
                               v_obt, v_obt = v_esp);
end $$;


-- =====================================================================
-- El contrato: idempotencia, cuándo, cambios, anulado, borrado, corte,
-- tardío
-- =====================================================================

-- 7. Idempotencia: el trigger contabiliza el recibo; después Edgar corre
--    el backfill dos veces desde la app y le cambia la nota con ✎ (algo que
--    el libro no usa). Nada se duplica ni se reversa, y el estado del papel
--    ni se mueve.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_antes text;
  v_r1    jsonb;
  v_r2    jsonb;
  v_obt   text;
  v_esp   text := 'asientos=1/0 correr=2_veces_sin_error estado_igual=t';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (7, 'idempotencia: backfill dos veces y una nota nueva no duplican', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100009, 'total', '99.99'));
    select d.estado || d.intentos || coalesce(d.asiento_id::text, '') into v_antes
      from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100009';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_puentes_correr();
    v_r2 := fn_puentes_correr();
    update recibos set notas = 'c3-pruebas: otra nota' where id = -3100009;
    execute 'reset role';
    v_obt := format('asientos=%s correr=%s estado_igual=%s', pg_temp.c3_cuantos('recibos', '-3100009'),
                    case when v_r1 ? 'pasados' and v_r2 ? 'pasados' and (v_r1->>'errores') = '0' and (v_r2->>'errores') = '0'
                         then '2_veces_sin_error' else coalesce(v_r2::text, '-') end,
                    (select d.estado || d.intentos || coalesce(d.asiento_id::text, '') from puente_documentos d
                      where d.tabla = 'recibos' and d.documento_id = '-3100009') is not distinct from v_antes
                    and v_antes is not null);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (7, 'idempotencia: backfill dos veces y una nota nueva no duplican', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 8. Un recibo 'por_leer' NO se contabiliza, con o sin total: espera a la
--    lectura. No le toca a Edgar, así que no sale en la bandeja... salvo
--    que lleve más de dos días esperando (la rutina no lo leyó).
do $$
declare
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_hoy    bigint;
  v_obt    text;
  v_esp    text := 'sin_total=espera/por_leer con_total=espera/por_leer asientos=0 bandeja_hoy=0 bandeja_a_los_3_dias=2';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (8, 'un recibo por_leer no se contabiliza (con o sin total)', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- Como lo sube la app: sin total, sin fecha, sin forma de pago (subido
    -- el día 5 del mes, que es lo que cuenta sin fecha).
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100010, 'estado', 'por_leer', 'total', null, 'fecha', null,
                                                 'metodo_pago', null, 'ultimos4', null, 'proveedor', null, 'categoria', 'material',
                                                 'creado', ((v_desde + 4) + time '12:00')::text,
                                                 'autor_id', coalesce(v_equipo, nullif(current_setting('mx3.dueno', true), '')::uuid)));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100011, 'estado', 'por_leer', 'total', '412.00'));
    select count(*) into v_hoy from puentes_bandeja b where b.tabla = 'recibos' and b.documento_id in ('-3100010', '-3100011');
    update puente_documentos set actualizado = now() - interval '3 days'
     where tabla = 'recibos' and documento_id in ('-3100010', '-3100011');
    select format('sin_total=%s con_total=%s asientos=%s bandeja_hoy=%s bandeja_a_los_3_dias=%s',
                  (select d.estado || '/' || d.codigo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100010'),
                  (select d.estado || '/' || d.codigo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100011'),
                  (select count(*) from asientos where origen_tabla = 'recibos' and origen_id in ('-3100010', '-3100011')),
                  v_hoy,
                  (select count(*) from puentes_bandeja b where b.tabla = 'recibos' and b.documento_id in ('-3100010', '-3100011')))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (8, 'un recibo por_leer no se contabiliza (con o sin total)', v_esp, coalesce(v_obt, 'no pasó por el puente'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 9. Un metodo_pago que el mapeo no conoce o vacío NO postea: el recibo
--    queda en la bandeja, con el texto tal cual y qué hacer. Producción
--    solo admite 5 formas de pago (su CHECK): la «desconocida» es una de
--    ellas sin regla (aquí zelle, con su regla quitada dentro de la prueba). (Vacío y de un proveedor SIN cuenta abierta: con términos iría a
--    su cuenta, prueba 70.)
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'raro=pendiente/metodo_pago en_bandeja=t dice_el_texto=t vacio=pendiente/metodo_pago asientos=0';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (9, 'metodo_pago desconocido o vacío: a la bandeja, sin asiento', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    delete from mapeo_metodo_pago where metodo_pago = 'zelle';
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100012, 'total', '60.00', 'metodo_pago', 'zelle', 'ultimos4', '0092'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100013, 'total', '19.99', 'metodo_pago', null, 'ultimos4', null,
                                                 'proveedor', 'c3 pruebas sin cuenta'));
    select format('raro=%s en_bandeja=%s dice_el_texto=%s vacio=%s asientos=%s',
                  (select d.estado || '/' || d.codigo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100012'),
                  exists (select 1 from puentes_bandeja b where b.tabla = 'recibos' and b.documento_id = '-3100012'),
                  exists (select 1 from puentes_bandeja b where b.tabla = 'recibos' and b.documento_id = '-3100012'
                                                           and b.motivo like '%zelle%'),
                  (select d.estado || '/' || d.codigo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100013'),
                  (select count(*) from asientos where origen_tabla = 'recibos' and origen_id in ('-3100012', '-3100013')))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (9, 'metodo_pago desconocido o vacío: a la bandeja, sin asiento', v_esp, coalesce(v_obt, 'no pasó por el puente'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 10. Una regla en BORRADOR no postea: el recibo espera en la bandeja; Edgar
--     la confirma, corre el backfill y entra.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_antes text;
  v_obt   text;
  v_esp   text := 'borrador=pendiente/categoria_borrador confirmada=contabilizado asientos=1';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (10, 'una regla en borrador no postea; confirmada, el backfill la contabiliza', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- 'otro' es una de las 7 categorías de producción y no trae regla: se le
    -- pone una en borrador (quitando la que Edgar le haya dado).
    delete from mapeo_categoria_recibo where categoria = 'otro';
    insert into mapeo_categoria_recibo (categoria, cuenta) values ('otro', current_setting('mx3.material'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100014, 'total', '77.00', 'categoria', 'otro'));
    select d.estado || '/' || d.codigo into v_antes from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100014';
    perform fn_mapeo_confirmar('categoria', 'otro');
    perform fn_puentes_correr();
    select format('borrador=%s confirmada=%s asientos=%s', coalesce(v_antes, '-'), d.estado,
                  (select count(*) from asientos where origen_tabla = 'recibos' and origen_id = '-3100014'))
      into v_obt
      from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100014';
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (10, 'una regla en borrador no postea; confirmada, el backfill la contabiliza', v_esp,
                               coalesce(v_obt, 'no pasó por el puente'), coalesce(v_obt = v_esp, false));
end $$;

-- 11. Un recibo A CUENTA contabilizado y después ANULADO (como lo hace la
--     app o la lectura: estado 'anulado'): su asiento se reversa (el espejo
--     lleva el mismo proveedor y la misma partida, que queda en cero), el
--     recibo deja de apuntar a un asiento vivo, y el motivo lo dice.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_orig  uuid;
  v_obt   text;
  v_esp   text := 'reverso=espejo motivo=anulado vivo=ninguno papel=sin_asiento cxp_partida=cerrada estado=no_aplica';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (11, 'recibo anulado: reverso espejo (proveedor y partida incluidos)', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100015, 'total', '500.00', 'metodo_pago', 'cuenta_proveedor', 'ultimos4', null));
    v_orig := pg_temp.c3_vivo('recibos', '-3100015');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set estado = 'anulado' where id = -3100015;
    execute 'reset role';
    select format('reverso=%s motivo=%s vivo=%s papel=%s cxp_partida=%s estado=%s',
                  case when v_orig is not null and exists (
                         select 1 from asientos r where r.reversa_a = v_orig and r.camino = 'reverso'
                            and not exists ((select l.cuenta, -l.monto, l.tercero_tipo, l.tercero_id, l.partida_tabla, l.partida_id
                                               from asiento_lineas l where l.asiento_id = v_orig)
                                            except all
                                            (select l.cuenta, l.monto, l.tercero_tipo, l.tercero_id, l.partida_tabla, l.partida_id
                                               from asiento_lineas l where l.asiento_id = r.id)))
                       then 'espejo' else 'no' end,
                  coalesce((select case when r.motivo like '%anulado%' then 'anulado' else r.motivo end
                              from asientos r where r.reversa_a = v_orig and r.camino = 'reverso'), '-'),
                  coalesce(pg_temp.c3_vivo('recibos', '-3100015')::text, 'ninguno'),
                  (select case when r.contabilizado_en is null then 'sin_asiento' else 'apunta' end from recibos r where r.id = -3100015),
                  case when exists (select 1 from cxp_abierta c where c.partida_tabla = 'recibos' and c.partida_id = '-3100015')
                       then 'abierta' else 'cerrada' end,
                  (select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100015'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (11, 'recibo anulado: reverso espejo (proveedor y partida incluidos)', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 12. Edgar corrige el TOTAL de un recibo ya contabilizado con ✎ (lo de
--     siempre en la app): el libro no se edita. Queda el reverso (con qué
--     cambió) y un asiento nuevo que dice a cuál sustituye; el recibo
--     apunta al nuevo; y al confirmar, todo el libro sigue en verde. El
--     recibo trae subtotal y tax, como lo deja la lectura (el ✎ no los
--     tiene): el total que tecleó Edgar entra igual, y el descuadre queda
--     como aviso en la bandeja (antes el asiento viejo se quedaba).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_orig  uuid;
  v_nuevo uuid;
  v_ok    text;
  v_obt   text;
  v_esp   text := 'reverso=con_cambio sustituto=enlazado monto=247.37 papel=apunta_al_nuevo aviso=contabilizado/impuesto '
                  'confirma=t libro=t';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (12, 'editar el total de un recibo contabilizado: reverso + sustituto enlazados', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100016, 'total', '245.37', 'subtotal', '229.32', 'tax', '16.05'));
    v_orig := pg_temp.c3_vivo('recibos', '-3100016');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set total = 247.37, proveedor = 'C3 PRUEBAS SUPPLY', notas = 'corregido', estado = 'leido' where id = -3100016;
    execute 'reset role';
    v_nuevo := pg_temp.c3_vivo('recibos', '-3100016');
    set constraints all immediate;   -- lo que hace el commit
    select case when bool_and(v.ok) then 't' else 'f' end into v_ok from fn_verificar_cadena() v;
    select format('reverso=%s sustituto=%s monto=%s papel=%s aviso=%s confirma=t libro=%s',
                  coalesce((select case when r.motivo like '%total: 245.37 → 247.37%' then 'con_cambio' else r.motivo end
                              from asientos r where r.reversa_a = v_orig and r.camino = 'reverso'), '-'),
                  case when (select a.sustituye_a from asientos a where a.id = v_nuevo) = v_orig then 'enlazado' else 'no' end,
                  coalesce((select l.monto::text from asiento_lineas l where l.asiento_id = v_nuevo and l.monto > 0), '-'),
                  (select case when r.contabilizado_en = v_nuevo and v_nuevo <> v_orig then 'apunta_al_nuevo' else 'no' end
                     from recibos r where r.id = -3100016),
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3100016'), '-'),
                  v_ok)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (12, 'editar el total de un recibo contabilizado: reverso + sustituto enlazados', v_esp,
                               coalesce(v_obt, 'no posteó'), coalesce(v_obt = v_esp, false));
end $$;

-- 13. Borrar un recibo que ya está en el libro: NO, ni desde la app (Edgar)
--     ni desde el SQL Editor, y el mensaje dice qué hacer (el total en 0 con
--     ✎). Tampoco uno ya reversado: es el rastro de sus asientos. Uno que
--     nunca entró al libro se borra como siempre, y sale de la bandeja; y
--     uno guardado y borrado en la misma transacción no deja ni memoria.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_app   text;
  v_msg   text;
  v_ed    text;
  v_rev   text;
  v_libre text;
  v_misma text;
  v_obt   text;
  v_esp   text := 'app=MX003 dice_que_hacer=t editor=MX003 reversado=MX003 nunca_entro=borrado/sin_rastro_en_la_bandeja '
                  'misma_transaccion=sin_rastro';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (13, 'borrar un recibo del libro: rechazado con qué hacer; uno que nunca entró, sí', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    -- Guardado y borrado antes de confirmar (el puente, diferido, corre
    -- después, al ponerlo en immediate): no queda nada de él.
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100029, 'total', '55.00'));
    delete from recibos where id = -3100029;
    perform pg_temp.c3_inmediato();
    v_misma := case when exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100029')
                      or exists (select 1 from asientos a where a.origen_tabla = 'recibos' and a.origen_id = '-3100029')
                    then 'con_rastro' else 'sin_rastro' end;
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100017, 'total', '120.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100018, 'total', '130.00'));
    update recibos set estado = 'anulado' where id = -3100018;
    delete from mapeo_metodo_pago where metodo_pago = 'zelle';   -- una forma de pago sin regla: no entra al libro
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100019, 'total', '140.00', 'metodo_pago', 'zelle'));
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      delete from recibos where id = -3100017;
      v_app := 'entró';
    exception when others then
      v_app := sqlstate;
      v_msg := sqlerrm;
    end;
    begin
      delete from recibos where id = -3100019;
      v_libre := case when found then 'borrado' else 'no_borró' end;
    exception when others then
      v_libre := sqlstate;
    end;
    execute 'reset role';
    begin
      delete from recibos where id = -3100017;
      v_ed := 'entró';
    exception when others then
      v_ed := sqlstate;
    end;
    begin
      delete from recibos where id = -3100018;
      v_rev := 'entró';
    exception when others then
      v_rev := sqlstate;
    end;
    v_obt := format('app=%s dice_que_hacer=%s editor=%s reversado=%s nunca_entro=%s/%s misma_transaccion=%s', v_app,
                    coalesce(v_msg like '%no se borra%' and v_msg like '%total en 0%', false), v_ed, v_rev, v_libre,
                    case when exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100019')
                         then 'sigue_en_la_bandeja' else 'sin_rastro_en_la_bandeja' end,
                    v_misma);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (13, 'borrar un recibo del libro: rechazado con qué hacer; uno que nunca entró, sí', v_esp, v_obt,
                               v_obt = v_esp);
end $$;

-- 14. Anular desde la app es ponerle el total en 0 con ✎: el libro lo
--     reversa y el recibo se queda como rastro. Desde Contabilidad,
--     fn_recibo_anular con su motivo, que queda escrito en el reverso.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_r     jsonb;
  v_obt   text;
  v_esp   text := 'total_cero=2/1:no_aplica/total_cero papel=se_queda anular=2/1:no_aplica/anulado motivo_escrito=t estado=anulado';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (14, 'anular: total en 0 con ✎, o fn_recibo_anular con su motivo', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100020, 'total', '64.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100021, 'total', '81.00'));
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set total = 0, estado = 'leido', proveedor = 'C3 PRUEBAS SUPPLY', notas = 'c3-pruebas: repetido'
     where id = -3100020;
    v_r := fn_recibo_anular(-3100021, 'c3: se subió dos veces');
    execute 'reset role';
    select format('total_cero=%s:%s papel=%s anular=%s:%s motivo_escrito=%s estado=%s',
                  pg_temp.c3_cuantos('recibos', '-3100020'),
                  (select d.estado || '/' || d.codigo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100020'),
                  case when exists (select 1 from recibos where id = -3100020) then 'se_queda' else 'borrado' end,
                  pg_temp.c3_cuantos('recibos', '-3100021'),
                  (select d.estado || '/' || d.codigo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100021'),
                  exists (select 1 from asientos a
                           where a.origen_tabla = 'recibos' and a.origen_id = '-3100021' and a.camino = 'reverso'
                             and a.motivo like '%Motivo de Edgar: c3: se subió dos veces%'),
                  (select r.estado from recibos r where r.id = -3100021))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (14, 'anular: total en 0 con ✎, o fn_recibo_anular con su motivo', v_esp, coalesce(v_obt, '-'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 15. El GUARDARRAÍL: nada fechado antes del corte (1-oct-2026) entra por
--     puente. Un recibo, una factura y un trabajo externo de septiembre
--     quedan «no_aplica» (viven en QuickBooks y llegan con la apertura); el
--     backfill pedido desde el 1-sep empieza igual en el corte; y un cobro
--     de septiembre ni se registra.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_corte date := fn_puente_corte();
  v_r     jsonb;
  v_cob   text;
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('recibo=no_aplica/antes_del_corte factura=no_aplica/antes_del_corte externo=no_aplica/antes_del_corte '
                  'correr_desde=%s asientos_de_puente_antes_del_corte=0 cobro=MX002', v_corte);
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (15, 'guardarraíl: nada antes del corte entra por puente', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- Papeles de septiembre subidos en septiembre (creado antes del corte):
    -- los que se suben después con fecha de antes esperan en la bandeja
    -- (prueba 53).
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100022, 'total', '88.00', 'fecha', (v_corte - 3)::text,
                                                 'creado', (v_corte - 3)::text || ' 15:00-04'));
    insert into facturas (id, proyecto_id, num, fecha, monto) overriding system value
    values (-3100023, v_obra, 'C3-23', v_corte - 16, 1500.00);
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, horas, costo, externo_id, creado) overriding system value
    values (-3100024, v_obra, 'c3-pruebas: ayudante de septiembre', v_corte - 11, 'horas', 10, 200.00, -3900001,
            ((v_corte - 11)::text || ' 18:00-04')::timestamptz);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r := fn_puentes_correr(v_corte - 30);
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_corte - 1)::text, 'monto', '100.00', 'aplicaciones',
                                                    jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '100.00'))));
      v_cob := 'entró';
    exception when others then
      v_cob := sqlstate;
    end;
    execute 'reset role';
    select format('recibo=%s factura=%s externo=%s correr_desde=%s asientos_de_puente_antes_del_corte=%s cobro=%s',
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3100022'), '-'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3100023'), '-'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'trabajos_externos' and d.documento_id = '-3100024'), '-'),
                  coalesce(v_r->>'desde', '-'),
                  (select count(*) from asientos a where a.camino = 'puente' and a.fecha_contable < v_corte),
                  v_cob)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (15, 'guardarraíl: nada antes del corte entra por puente', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 16. Un documento TARDÍO: su mes ya está cerrado. Entra el primer día del
--     primer mes abierto, con la nota en su procedencia (§5.7 del plan). Y
--     un recibo de ese mes que se corrige después del cierre: su reverso y
--     su sustituto también van al mes abierto; el mes cerrado no se toca.
do $$
declare
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes', true), '');
  v_sig    text := nullif(current_setting('mx3.sig', true), '');
  v_sigd   date;
  v_orig   uuid;
  v_nuevo  uuid;
  v_n_mes  bigint;
  v_obt    text;
  v_esp    text;
begin
  select p.desde into v_sigd from periodos p where p.periodo = v_sig;
  v_esp := format('tardio=%1$s/%2$s/normal nota=t corregido: reverso=%1$s sustituto=%1$s/nota=t mes_cerrado_intacto=t', v_sigd, v_sig);
  if v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (16, 'documento tardío: al primer día del mes abierto, con la nota', v_esp,
                                 'omitida: falta obra, o el mes abierto y el siguiente', null);
    return;
  end if;
  begin
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100025, 'total', '70.00', 'fecha', (v_desde + 6)::text));
    v_orig := pg_temp.c3_vivo('recibos', '-3100025');
    perform pg_temp.c3_cerrar_hasta(v_mes);
    select count(*) into v_n_mes from asientos where periodo = v_mes;
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100026, 'total', '88.00', 'fecha', (v_desde + 19)::text));
    update recibos set total = 75.00 where id = -3100025;
    v_nuevo := pg_temp.c3_vivo('recibos', '-3100025');
    select format('tardio=%s/%s/%s nota=%s corregido: reverso=%s sustituto=%s/nota=%s mes_cerrado_intacto=%s',
                  a.fecha_contable, a.periodo, a.tipo,
                  coalesce(a.procedencia->'tardio'->>'nota' like format('Documento tardío del %s: su mes (%s) ya estaba cerrado%%',
                                                                        v_desde + 19, v_mes), false),
                  (select r.fecha_contable from asientos r where r.reversa_a = v_orig and r.camino = 'reverso'),
                  (select s.fecha_contable from asientos s where s.id = v_nuevo and s.sustituye_a = v_orig),
                  coalesce((select s.procedencia ? 'tardio' from asientos s where s.id = v_nuevo), false),
                  (select count(*) from asientos where periodo = v_mes) = v_n_mes)
      into v_obt
      from asientos a
     where a.id = pg_temp.c3_vivo('recibos', '-3100026');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (16, 'documento tardío: al primer día del mes abierto, con la nota', v_esp, coalesce(v_obt, 'no posteó'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 17. Un documento tardío de un EJERCICIO ANTERIOR (el año ya pasó y su
--     diciembre está cerrado): entra el primer día del año abierto como
--     ajuste de ese ejercicio (ajuste_cpa, afecta_periodo = su mes), para no
--     caer en el resultado del año nuevo. El mismo criterio que c2 usa para
--     el reverso de un ejercicio anterior.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_dic   text;
  v_dicd  date;
  v_ene   text;
  v_ened  date;
  v_obt   text;
  v_esp   text;
begin
  if v_desde is not null then
    select p.periodo, p.desde into v_dic, v_dicd from periodos p
     where p.tipo = 'mes' and p.desde = make_date(extract(year from v_desde)::int, 12, 1);
    select p.periodo, p.desde into v_ene, v_ened from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde = make_date(extract(year from v_desde)::int + 1, 1, 1);
  end if;
  v_esp := format('tipo=ajuste_cpa afecta=%s fecha=%s periodo=%s motivo=t', v_dic, v_ened, v_ene);
  if v_obra is null or v_dic is null or v_ene is null then
    insert into _pruebas values (17, 'tardío de un ejercicio anterior: ajuste_cpa de su mes', v_esp,
                                 'omitida: falta obra, o el diciembre del mes abierto y el enero siguiente', null);
    return;
  end if;
  begin
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_cerrar_hasta(v_dic);
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100027, 'total', '55.00', 'fecha', (v_dicd + 14)::text));
    select format('tipo=%s afecta=%s fecha=%s periodo=%s motivo=%s', a.tipo, a.afecta_periodo, a.fecha_contable, a.periodo,
                  coalesce(a.motivo like '%ejercicio anterior%', false))
      into v_obt
      from asientos a
     where a.id = pg_temp.c3_vivo('recibos', '-3100027');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (17, 'tardío de un ejercicio anterior: ajuste_cpa de su mes', v_esp, coalesce(v_obt, 'no posteó'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 18. Un cobro PARCIAL de una factura con retención, y después el cobro de
--     su retención: Dr el banco / Cr la partida de la factura en 1110 (o en
--     1120 la retención). Lo abierto baja con cada cobro; la retención no se
--     cobra de más; la casilla «pagada» de la app no se toca.
do $$
declare
  v_dueno   uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra    text := nullif(current_setting('mx3.obra', true), '');
  v_desde   date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cxc     text := fn_puente_cuenta_de('cxc');
  v_ret     text := fn_puente_cuenta_de('retencion_cxc');
  v_banco   text := current_setting('mx3.banco', true);
  v_r1      jsonb;
  v_r2      jsonb;
  v_abierto text;
  v_mas     text;
  v_obt     text;
  v_esp     text;
begin
  v_esp := format('parcial=%1$s:4000.00:-:-:-:- | %2$s:-4000.00:%4$s:-:-:facturas/-3100040 abierto=5000.00/1000.00 '
                  'retencion=%1$s:1000.00:-:-:-:- | %3$s:-1000.00:%4$s:-:-:facturas/-3100040 abierto=5000.00/0.00 '
                  'retencion_de_mas=MX008 libro=5000.00/5000.00 app=f/0.00',
                  v_banco, v_cxc, v_ret, v_obra);
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (18, 'cobro parcial y cobro de la retención', v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3100040, v_obra, 'C3-40', v_desde + 2, 10000.00, 1000.00);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
              'fecha', (v_desde + 10)::text, 'monto', '4000.00', 'medio', 'cheque', 'referencia', 'c3-1',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100040, 'monto', '4000.00'))));
    execute 'reset role';
    v_abierto := pg_temp.c3_saldo(v_cxc, 'facturas', '-3100040') || '/' || pg_temp.c3_saldo(v_ret, 'facturas', '-3100040');
    execute 'set local role authenticated';
    v_r2 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
              'fecha', (v_desde + 20)::text, 'monto', '1000.00', 'medio', 'ach',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100040, 'monto', '1000.00', 'es_retencion', true))));
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
                'fecha', (v_desde + 21)::text, 'monto', '1.00',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100040, 'monto', '1.00', 'es_retencion', true))));
      v_mas := 'entró';
    exception when others then
      v_mas := sqlstate;
    end;
    execute 'reset role';
    select format('parcial=%s abierto=%s retencion=%s abierto=%s retencion_de_mas=%s libro=%s/%s app=%s/%s',
                  pg_temp.c3_lineas(pg_temp.c3_vivo('cobros', v_r1->>'cobro')), v_abierto,
                  pg_temp.c3_lineas(pg_temp.c3_vivo('cobros', v_r2->>'cobro')),
                  pg_temp.c3_saldo(v_cxc, 'facturas', '-3100040') || '/' || pg_temp.c3_saldo(v_ret, 'facturas', '-3100040'),
                  v_mas, fc.saldo_libro, fc.cobrado_libro, fc.pagada, fc.cobrado_app)
      into v_obt
      from facturas_cobro fc
     where fc.id = -3100040;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (18, 'cobro parcial y cobro de la retención', v_esp, coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 19. Un cobro que paga DOS facturas, una con descuento: una línea por
--     factura, y el descuento baja el ingreso de la suya. Lo que no cabe se
--     rechaza: cobrar de más (MX008), aplicaciones que no suman el cobro
--     (MX001), milésimas (MX005), y anular una factura que ya tiene cobros
--     (MX008: primero se anula el cobro).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cxc   text := fn_puente_cuenta_de('cxc');
  v_banco text := current_setting('mx3.banco', true);
  v_f     jsonb;
  v_r     jsonb;
  v_mas   text;
  v_suma  text;
  v_mil   text;
  v_anu   text;
  v_obt   text;
  v_esp   text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (19, 'un cobro de dos facturas con descuento; lo que no cabe se rechaza', '-',
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    v_esp := format('lineas=%1$s:4950.00:-:-:-:- | %2$s:-3000.00:%3$s:-:-:facturas/-3100042 | %4$s:50.00:%3$s:-:-:- | '
                    '%2$s:-2000.00:%3$s:-:-:facturas/-3100041 saldos=0.00/0.00 de_mas=MX008 no_suma=MX001 milesimas=MX005 '
                    'anular_cobrada=MX008', v_banco, v_cxc, v_obra, v_f->>'ingreso');
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto) overriding system value
    values (-3100041, v_obra, 'C3-41', v_desde + 2, 2000.00), (-3100042, v_obra, 'C3-42', v_desde + 2, 3000.00);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
             'fecha', (v_desde + 12)::text, 'monto', '4950.00', 'medio', 'cheque', 'referencia', 'c3-2',
             'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100041, 'monto', '2000.00'),
                                               jsonb_build_object('factura_id', -3100042, 'monto', '2950.00', 'descuento', '50.00'))));
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
                'fecha', (v_desde + 13)::text, 'monto', '100.00',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100041, 'monto', '100.00'))));
      v_mas := 'entró';
    exception when others then
      v_mas := sqlstate;
    end;
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
                'fecha', (v_desde + 13)::text, 'monto', '100.00',
                'aplicaciones', jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '90.00'))));
      v_suma := 'entró';
    exception when others then
      v_suma := sqlstate;
    end;
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
                'fecha', (v_desde + 13)::text, 'monto', '10.005',
                'aplicaciones', jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '10.005'))));
      v_mil := 'entró';
    exception when others then
      v_mil := sqlstate;
    end;
    begin
      perform fn_factura_anular(-3100041, 'c3: se facturó mal', v_desde + 14);
      v_anu := 'entró';
    exception when others then
      v_anu := sqlstate;
    end;
    execute 'reset role';
    v_obt := format('lineas=%s saldos=%s/%s de_mas=%s no_suma=%s milesimas=%s anular_cobrada=%s',
                    pg_temp.c3_lineas(pg_temp.c3_vivo('cobros', v_r->>'cobro')),
                    pg_temp.c3_saldo(v_cxc, 'facturas', '-3100041'), pg_temp.c3_saldo(v_cxc, 'facturas', '-3100042'),
                    v_mas, v_suma, v_mil, v_anu);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (19, 'un cobro de dos facturas con descuento; lo que no cabe se rechaza', coalesce(v_esp, '-'),
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 20. Un ANTICIPO: un cobro sin factura queda a favor del cliente en su obra
--     (Cr 1110 con el cobro como partida). Después se aplica a una factura,
--     sin dinero nuevo y solo hasta lo que tiene; y si el cheque rebota,
--     anular el cobro reversa también lo aplicado. Un cobro no se edita ni
--     se borra.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cxc   text := fn_puente_cuenta_de('cxc');
  v_r     jsonb;
  v_c     text;
  v_ant   text;
  v_apl   text;
  v_mas   text;
  v_ed    text;
  v_bo    text;
  v_obt   text;
  v_esp   text := 'anticipo=-1500.00 aplicado=-500.00/0.00 de_mas=MX008 anulado=0.00/1000.00/anulado editar=MX003 borrar=MX003';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (20, 'anticipo: a favor del cliente, se aplica, y se anula con el cobro', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto) overriding system value
    values (-3100043, v_obra, 'C3-43', v_desde + 5, 1000.00), (-3100048, v_obra, 'C3-48', v_desde + 5, 600.00);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
             'fecha', (v_desde + 3)::text, 'monto', '1500.00', 'medio', 'zelle', 'referencia', 'c3-anticipo', 'proyecto_id', v_obra,
             'aplicaciones', jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '1500.00'))));
    v_c := v_r->>'cobro';
    execute 'reset role';
    v_ant := pg_temp.c3_saldo(v_cxc, 'cobros', v_c)::text;
    execute 'set local role authenticated';
    perform fn_anticipo_aplicar(v_c::uuid, -3100043, '1000.00', v_desde + 6);
    begin
      perform fn_anticipo_aplicar(v_c::uuid, -3100048, '600.00', v_desde + 6);
      v_mas := 'entró';
    exception when others then
      v_mas := sqlstate;
    end;
    execute 'reset role';
    v_apl := pg_temp.c3_saldo(v_cxc, 'cobros', v_c) || '/' || pg_temp.c3_saldo(v_cxc, 'facturas', '-3100043');
    execute 'set local role authenticated';
    perform fn_cobro_anular(v_c::uuid, 'c3: el cheque rebotó');
    execute 'reset role';
    begin
      update cobros set referencia = 'c3-otra' where id = v_c::uuid;
      v_ed := 'entró';
    exception when others then
      v_ed := sqlstate;
    end;
    begin
      delete from cobros where id = v_c::uuid;
      v_bo := 'entró';
    exception when others then
      v_bo := sqlstate;
    end;
    v_obt := format('anticipo=%s aplicado=%s de_mas=%s anulado=%s/%s/%s editar=%s borrar=%s', v_ant, v_apl, v_mas,
                    pg_temp.c3_saldo(v_cxc, 'cobros', v_c), pg_temp.c3_saldo(v_cxc, 'facturas', '-3100043'),
                    (select c.estado from cobros c where c.id = v_c::uuid), v_ed, v_bo);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (20, 'anticipo: a favor del cliente, se aplica, y se anula con el cobro', v_esp, coalesce(v_obt, '-'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 21. REGRESIÓN «marcar pagada»: Edgar toca ✓ en una factura contabilizada
--     (la app manda pagada = true). La app sigue igual: cobrado = monto (el
--     trigger de siempre). Y el libro no inventa dinero: ni asiento nuevo ni
--     reverso; el cobro llega con el banco (f06) o con fn_cobro_registrar, y
--     facturas_cobro lo avisa. Una factura que QuickBooks trae ya pagada
--     entra igual, y sin dinero.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'cobrado=800.00 asientos=1/0 aviso=t nace_pagada=500.00/1/0';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (21, 'marcar pagada: cobrado = monto como siempre, y sin dinero en el libro', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto) overriding system value
    values (-3100044, v_obra, 'C3-44', v_desde + 3, 800.00);
    insert into facturas (id, proyecto_id, num, fecha, monto, pagada) overriding system value
    values (-3100049, v_obra, 'C3-49', v_desde + 3, 500.00, true);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update facturas set pagada = true where id = -3100044;
    execute 'reset role';
    select format('cobrado=%s asientos=%s aviso=%s nace_pagada=%s/%s', f.cobrado, pg_temp.c3_cuantos('facturas', '-3100044'),
                  coalesce((select fc.aviso like 'pagada en la app y abierta en el libro%' from facturas_cobro fc where fc.id = -3100044),
                           false),
                  (select g.cobrado from facturas g where g.id = -3100049), pg_temp.c3_cuantos('facturas', '-3100049'))
      into v_obt
      from facturas f
     where f.id = -3100044;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (21, 'marcar pagada: cobrado = monto como siempre, y sin dinero en el libro', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 22. Una factura ya contabilizada: su monto no cambia (MX003, con cómo se
--     anula) y no se borra; lo de la app (pagada) sí cambia. Se anula con su
--     NOTA DE CRÉDITO: número propio sin huecos, el espejo exacto de su
--     asiento; la factura se queda (anulada, con su asiento vivo) y su
--     partida queda en cero. Una anulada no vuelve.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cxc   text := fn_puente_cuenta_de('cxc');
  v_anio  int;
  v_nc    text;
  v_fact  uuid;
  v_ncas  uuid;
  v_m     text;
  v_msg   text;
  v_p     text;
  v_b     text;
  v_v     text;
  v_r     jsonb;
  v_obt   text;
  v_esp   text;
begin
  if v_desde is not null then
    v_anio := extract(year from v_desde + 10)::int;
    v_nc := format('NC-%s-%s', v_anio,
                   lpad((coalesce((select c.ultimo from contadores c where c.serie = 'notas_credito-' || v_anio), 0) + 1)::text, 4, '0'));
  end if;
  v_esp := format('monto=MX003/dice_como pagada=ok borrar=MX003 nc=%s espejo=t factura_viva=t saldo=0.00 estado=anulada volver=MX003',
                  v_nc);
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (22, 'factura contabilizada: no se edita ni se borra; se anula con nota de crédito', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto) overriding system value
    values (-3100045, v_obra, 'C3-45', v_desde + 2, 1200.00);
    v_fact := pg_temp.c3_vivo('facturas', '-3100045');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update facturas set monto = 1300.00 where id = -3100045;
      v_m := 'entró';
    exception when others then
      v_m := sqlstate;
      v_msg := sqlerrm;
    end;
    begin
      update facturas set pagada = true where id = -3100045;
      v_p := 'ok';
    exception when others then
      v_p := sqlstate;
    end;
    begin
      delete from facturas where id = -3100045;
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    v_r := fn_factura_anular(-3100045, 'c3: se facturó dos veces', v_desde + 10);
    begin
      update facturas set estado = 'emitida' where id = -3100045;
      v_v := 'entró';
    exception when others then
      v_v := sqlstate;
    end;
    execute 'reset role';
    v_ncas := (select pg_temp.c3_vivo('notas_credito', n.id::text) from notas_credito n where n.anula_a = -3100045);
    select format('monto=%s pagada=%s borrar=%s nc=%s espejo=%s factura_viva=%s saldo=%s estado=%s volver=%s',
                  v_m || case when v_msg like '%fn_factura_anular%' then '/dice_como' else '' end, v_p, v_b,
                  coalesce(v_r->>'nota_credito', '-'),
                  v_ncas is not null
                  and (select count(*) from asiento_lineas l where l.asiento_id = v_ncas)
                      = (select count(*) from asiento_lineas l where l.asiento_id = v_fact)
                  and not exists ((select l.cuenta, -l.monto, l.proyecto_id, l.partida_tabla, l.partida_id
                                     from asiento_lineas l where l.asiento_id = v_fact)
                                  except all
                                  (select l.cuenta, l.monto, l.proyecto_id, l.partida_tabla, l.partida_id
                                     from asiento_lineas l where l.asiento_id = v_ncas)),
                  pg_temp.c3_vivo('facturas', '-3100045') is not distinct from v_fact and v_fact is not null,
                  pg_temp.c3_saldo(v_cxc, 'facturas', '-3100045'), f.estado, v_v)
      into v_obt
      from facturas f
     where f.id = -3100045;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (22, 'factura contabilizada: no se edita ni se borra; se anula con nota de crédito', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 23. Una factura en BORRADOR (la facturación propia de f10) no se
--     contabiliza: espera. Al emitirse, entra. Emitida y en el libro, no
--     vuelve a borrador.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_1     text;
  v_v     text;
  v_obt   text;
  v_esp   text := 'borrador=espera/borrador:0/0 emitida=contabilizado:1/0 volver=MX003';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (23, 'factura en borrador: espera; emitida, entra; no vuelve a borrador', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, estado) overriding system value
    values (-3100046, v_obra, 'C3-46', v_desde + 4, 700.00, 'borrador');
    select coalesce(d.estado || '/' || d.codigo, '-') || ':' || pg_temp.c3_cuantos('facturas', '-3100046') into v_1
      from (select 1) x left join puente_documentos d on d.tabla = 'facturas' and d.documento_id = '-3100046';
    update facturas set estado = 'emitida' where id = -3100046;
    begin
      update facturas set estado = 'borrador' where id = -3100046;
      v_v := 'entró';
    exception when others then
      v_v := sqlstate;
    end;
    select format('borrador=%s emitida=%s:%s volver=%s', v_1, coalesce(d.estado, '-'), pg_temp.c3_cuantos('facturas', '-3100046'), v_v)
      into v_obt
      from (select 1) x left join puente_documentos d on d.tabla = 'facturas' and d.documento_id = '-3100046';
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (23, 'factura en borrador: espera; emitida, entra; no vuelve a borrador', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 24. El doble toque sin señal: el teléfono manda el mismo recibo dos veces
--     con la misma llave, y la segunda no entra (23505, que la app ya dice
--     «Eso ya estaba guardado; no se apuntó dos veces»). Sin llave (la app
--     de hoy) entran como siempre. Y la llave de un recibo no cambia.
do $$
declare
  v_quien uuid := coalesce(nullif(current_setting('mx3.equipo', true), '')::uuid,
                           nullif(current_setting('mx3.dueno', true), '')::uuid);
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_2     text;
  v_c     text;
  v_obt   text;
  v_esp   text := 'segundo=23505 sin_llave=2 cambiar_llave=MX003';
begin
  if v_quien is null or v_obra is null then
    insert into _pruebas values (24, 'la llave del teléfono: el doble toque entra una vez', v_esp, 'omitida: falta alguien activo u obra', null);
    return;
  end if;
  begin
    perform pg_temp.c3_inmediato();
    perform set_config('request.jwt.claims', json_build_object('sub', v_quien, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    insert into recibos (id, proyecto_id, ruta, notas, co, autor_id, llave_cliente) overriding system value
    values (-3100200, v_obra, 'recibos/c3-pruebas/200.jpg', 'c3-pruebas', null, v_quien, 'c3-llave-1');
    begin
      insert into recibos (id, proyecto_id, ruta, notas, co, autor_id, llave_cliente) overriding system value
      values (-3100201, v_obra, 'recibos/c3-pruebas/200.jpg', 'c3-pruebas', null, v_quien, 'c3-llave-1');
      v_2 := 'entró';
    exception when others then
      v_2 := sqlstate;
    end;
    insert into recibos (id, proyecto_id, ruta, notas, autor_id) overriding system value
    values (-3100202, v_obra, 'recibos/c3-pruebas/202.jpg', 'c3-pruebas', v_quien),
           (-3100203, v_obra, 'recibos/c3-pruebas/203.jpg', 'c3-pruebas', v_quien);
    execute 'reset role';
    begin
      update recibos set llave_cliente = 'c3-llave-otra' where id = -3100200;
      v_c := 'entró';
    exception when others then
      v_c := sqlstate;
    end;
    v_obt := format('segundo=%s sin_llave=%s cambiar_llave=%s', v_2,
                    (select count(*) from recibos where id in (-3100202, -3100203)), v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (24, 'la llave del teléfono: el doble toque entra una vez', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 25. Las HORAS nunca postean dinero. Un trabajador reporta sus horas como
--     la app (con su llave, y leyendo lo que guardó); Edgar las aprueba con
--     un toque por empleado: quedan aprobado_por / aprobado_el, en la vista
--     de horas aprobadas por obra y período (horas, no dólares) y en su
--     rastro. El libro no se mueve.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes', true), '');
  v_dia    date;
  v_n0     bigint;
  v_otros  bigint;
  v_otrash numeric;
  v_id     bigint;
  v_ap     jsonb;
  v_obt    text;
  v_esp    text;
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (25, 'horas: el equipo reporta, Edgar aprueba; ni un dólar en el libro', '-',
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  v_dia := v_desde + 25;
  select count(*), coalesce(sum(h.horas), 0) into v_otros, v_otrash
    from horas h where h.usuario_id = v_equipo and h.fecha = v_dia and h.aprobado_el is null;
  v_esp := format('reporta=-3100300 asientos_nuevos=0 aprobar=%s/%s por=dueño vista=%s/8.5/1 rastro=aprobada',
                  v_otros + 1, v_otrash + 8.5, v_mes);
  begin
    select count(*) into v_n0 from asientos;
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    insert into horas (id, fecha, usuario_id, proyecto_id, fase, horas, notas, co, llave_cliente) overriding system value
    values (-3100300, v_dia, v_equipo, v_obra, 'rough-in', 8.5, 'c3-pruebas', 'C3-CO', 'c3-horas-1')
    returning id into v_id;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_ap := fn_horas_aprobar(v_equipo, v_dia, v_dia,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_dia and v_dia and h.aprobado_el is null));
    execute 'reset role';
    select format('reporta=%s asientos_nuevos=%s aprobar=%s/%s por=%s vista=%s rastro=%s', v_id,
                  (select count(*) from asientos) - v_n0, v_ap->>'reportes', v_ap->>'horas',
                  case when h.aprobado_por = v_dueno and h.aprobado_el is not null then 'dueño' else coalesce(h.aprobado_por::text, '-') end,
                  coalesce((select v.periodo || '/' || v.horas || '/' || v.reportes from horas_aprobadas_por_obra_periodo v
                             where v.usuario_id = v_equipo and v.proyecto_id = v_obra and v.co = 'C3-CO'), '-'),
                  coalesce((select string_agg(a.accion, '>' order by a.hecho_el) from horas_aprobaciones a where a.horas_id = -3100300),
                           '-'))
      into v_obt
      from horas h
     where h.id = -3100300;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (25, 'horas: el equipo reporta, Edgar aprueba; ni un dólar en el libro', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 26. Un trabajador no se aprueba sus horas, ni teniendo el permiso de
--     corrección de Edgar (42501). Si con ese permiso corrige unas horas
--     que ya estaban APROBADAS, la aprobación se cae sola (lo aprobado ya no
--     es lo que hay) y queda escrito.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_auto   text;
  v_cor    text;
  v_obt    text;
  v_esp    text := 'autoaprobarse=42501 corregir_aprobada=ok aprobacion=se_cayo rastro=aprobada>invalidada';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (26, 'horas: nadie se aprueba solo; corregir lo aprobado tumba la aprobación', v_esp,
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, correccion_estado) overriding system value
    values (-3100310, v_desde + 26, v_equipo, v_obra, 8.0, 'c3-pruebas', 'aprobada'),
           (-3100311, v_desde + 27, v_equipo, v_obra, 4.0, 'c3-pruebas', 'aprobada');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_equipo, v_desde + 27, v_desde + 27,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 27 and v_desde + 27 and h.aprobado_el is null));
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update horas set aprobado_por = v_equipo, aprobado_el = now() where id = -3100310;
      v_auto := case when found then 'entró' else 'no_tocó' end;
    exception when others then
      v_auto := sqlstate;
    end;
    begin
      update horas set horas = 3.5 where id = -3100311;
      v_cor := case when found then 'ok' else 'no_tocó' end;
    exception when others then
      v_cor := sqlstate;
    end;
    execute 'reset role';
    select format('autoaprobarse=%s corregir_aprobada=%s aprobacion=%s rastro=%s', v_auto, v_cor,
                  case when h.aprobado_el is null and h.aprobado_por is null then 'se_cayo' else 'sigue' end,
                  coalesce((select string_agg(a.accion, '>' order by a.hecho_el) from horas_aprobaciones a where a.horas_id = -3100311),
                           '-'))
      into v_obt
      from horas h
     where h.id = -3100311;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (26, 'horas: nadie se aprueba solo; corregir lo aprobado tumba la aprobación', v_esp, v_obt,
                               v_obt = v_esp);
end $$;

-- 27. REGRESIÓN, el flujo de corrección de horas de siempre
--     (trg_guarda_correccion no cambió): sin permiso, el mensaje de
--     siempre; pedir permiso con ✎ ('pedida') entra; con el permiso de Edgar
--     ('aprobada') se corrige UNA vez y el permiso se gasta.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_msg    text := 'Pídele permiso a Edgar para corregir este reporte (toca ✎ y confirma)';
  v_sin    text;
  v_pedir  text;
  v_otra   text;
  v_obt    text;
  v_esp    text;
begin
  v_esp := format('sin_permiso=%1$s pedir=pedida corregir=7.0/- otra_vez=%1$s', v_msg);
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (27, 'regresión: el permiso de corrección de horas funciona igual', v_esp,
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas) overriding system value
    values (-3100320, v_desde + 26, v_equipo, v_obra, 8.0, 'c3-pruebas');
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update horas set horas = 7.0 where id = -3100320;
      v_sin := 'entró';
    exception when others then
      v_sin := sqlerrm;
    end;
    update horas set correccion_estado = 'pedida' where id = -3100320;
    select h.correccion_estado into v_pedir from horas h where h.id = -3100320;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update horas set correccion_estado = 'aprobada' where id = -3100320;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update horas set horas = 7.0 where id = -3100320;
    begin
      update horas set horas = 6.0 where id = -3100320;
      v_otra := 'entró';
    exception when others then
      v_otra := sqlerrm;
    end;
    execute 'reset role';
    select format('sin_permiso=%s pedir=%s corregir=%s/%s otra_vez=%s', v_sin, v_pedir, h.horas, coalesce(h.correccion_estado, '-'),
                  v_otra)
      into v_obt
      from horas h
     where h.id = -3100320;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (27, 'regresión: el permiso de corrección de horas funciona igual', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 28. El devengo ESTÁNDAR opcional (fn_horas_devengar): Dr 5000 por obra y
--     CO / Cr 2210, por horas APROBADAS × costo por hora; etiquetado
--     estándar, reversible (su reverso automático, el día 1 del mes
--     siguiente, entra con él). Volver a pedirlo con las mismas horas no
--     hace nada, y el control de mano de obra no lo nombra (sigue en verde;
--     en un libro que ya lo tenía en rojo por otros asientos, el devengo
--     de la prueba no está entre ellos: la prueba mide lo suyo). (13-nov:
--     en un mes que ya trae su devengo de verdad —con la nómina de c15, el
--     mes en curso—, la acción es «sustituido».)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_sd     text := fn_puente_cuenta_de('sueldos_devengados');
  v_sigd   date;
  v_r1     jsonb;
  v_r2     jsonb;
  v_as     uuid;
  v_ctl    boolean;
  v_obt    text;
  v_esp    text;
begin
  select p.desde into v_sigd from periodos p where p.periodo = v_sig;
  -- (Si el mes ya trae su devengo de verdad, dentro de la prueba se rehace
  -- con la hora de la prueba: «sustituido»; se deshace con ella.)
  v_esp := format('accion=%s linea=%s:240.00:%s:C3-DEV reversible=t auto_reverso=%s estandar=t repetir=sin_cambios control=t',
                  pg_temp.c3_dev_accion(v_mes),
                  v_mo, v_obra, v_sigd);
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (28, 'devengo estándar: reversible, etiquetado, y no se duplica', v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  begin
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, co) overriding system value
    values (-3100330, v_desde + 11, v_equipo, v_obra, 8.0, 'c3-pruebas', 'C3-DEV');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_equipo, v_desde + 11, v_desde + 11,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 11 and v_desde + 11 and h.aprobado_el is null));
    v_r1 := fn_horas_devengar(v_mes);
    v_r2 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    select c.ok or not (coalesce(c.detalle->'asientos', '[]'::jsonb) ? (select a.numero from asientos a where a.id = v_as))
      into v_ctl from fn_puentes_verificar() c where c.control = 'mano_de_obra';
    select format('accion=%s linea=%s reversible=%s auto_reverso=%s estandar=%s repetir=%s control=%s',
                  v_r1->>'accion',
                  coalesce((select l.cuenta || ':' || l.monto || ':' || l.proyecto_id || ':' || l.co from asiento_lineas l
                             where l.asiento_id = v_as and l.co = 'C3-DEV'), '-'),
                  a.reversible,
                  (select r.fecha_contable from asientos r where r.reversa_a = v_as and r.camino = 'reverso_automatico'),
                  a.descripcion like '%ESTÁNDAR%' and a.procedencia->>'etiqueta' = 'estándar',
                  v_r2->>'accion', v_ctl)
      into v_obt
      from asientos a
     where a.id = v_as;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (28, 'devengo estándar: reversible, etiquetado, y no se duplica', v_esp, coalesce(v_obt, 'no posteó'),
                               coalesce(v_obt = v_esp, false));
end $$;


-- =====================================================================
-- REGRESIÓN: la app de obra sigue exactamente igual
-- =====================================================================

-- 29. Un trabajador sube un recibo como la app (foto, obra, nota, CO; sin
--     total): entra, espera la lectura, y él lo sigue viendo por
--     recibos_equipo (sin montos), como siempre. Nada en el libro.
do $$
declare
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_ins    text;
  v_ve     bigint;
  v_tabla  bigint;
  v_obt    text;
  v_esp    text;
begin
  -- Sin fecha, cuenta el día en que se subió (hoy): antes del corte, ni
  -- espera (vive en QuickBooks); desde el corte, espera la lectura.
  v_esp := format('subir=ok estado=por_leer puente=%s ve_en_recibos_equipo=1 ve_la_tabla=0 asientos=0/0',
                  case when fn_fecha_miami(now()) >= fn_puente_corte() then 'espera/por_leer' else 'no_aplica/antes_del_corte' end);
  if v_equipo is null or v_obra is null then
    insert into _pruebas values (29, 'regresión: el equipo sube un recibo como siempre', v_esp, 'omitida: falta alguien del equipo u obra', null);
    return;
  end if;
  begin
    perform pg_temp.c3_inmediato();
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      insert into recibos (id, proyecto_id, ruta, notas, co, autor_id) overriding system value
      values (-3100400, v_obra, 'recibos/c3-pruebas/400.jpg', 'c3-pruebas: cable y cajas', 'CO-2', v_equipo);
      v_ins := 'ok';
    exception when others then
      v_ins := sqlstate;
    end;
    select count(*) into v_ve from recibos_equipo where id = -3100400;
    select count(*) into v_tabla from recibos where id = -3100400;
    execute 'reset role';
    select format('subir=%s estado=%s puente=%s ve_en_recibos_equipo=%s ve_la_tabla=%s asientos=%s', v_ins,
                  coalesce((select r.estado from recibos r where r.id = -3100400), '-'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3100400'), '-'),
                  v_ve, v_tabla, pg_temp.c3_cuantos('recibos', '-3100400'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (29, 'regresión: el equipo sube un recibo como siempre', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 30. Edgar, desde la app, ANTES de que el recibo entre al libro: lo lee, le
--     pone el total con ✎ (entra), le asigna obra con 📌 a uno que no tenía
--     (entra), le pone la foto con 📷 a uno «sin_foto» (entra) y borra uno
--     que no va (se borra, como siempre).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_lee   bigint;
  v_borra bigint;
  v_antes text;
  v_obt   text;
  v_esp   text := 'lee=1 lapiz=espera/por_leer→contabilizado chincheta=pendiente/sin_obra→contabilizado '
                  'camara=pendiente/sin_foto→contabilizado borrar=1';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (30, 'regresión: Edgar lee, corrige (✎), asigna (📌), pone foto (📷) y borra', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- Lo que la lectura ya llenó, menos el total (✎); uno sin obra (📌);
    -- uno sin foto (📷); uno por leer que no va.
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100401, 'estado', 'por_leer', 'total', null));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100402, 'total', '52.10', 'proyecto_id', null));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100403, 'estado', 'sin_foto', 'total', '19.95', 'ruta', null));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100404, 'estado', 'por_leer', 'total', null));
    select string_agg(d.documento_id || '=' || d.estado || '/' || d.codigo, ' ' order by d.documento_id) into v_antes
      from puente_documentos d where d.tabla = 'recibos' and d.documento_id in ('-3100401', '-3100402', '-3100403');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    select count(*) into v_lee from recibos where id = -3100401 and total is null;
    update recibos set proveedor = 'C3 PRUEBAS SUPPLY', notas = 'c3-pruebas: breakers', total = 342.18, estado = 'leido'
     where id = -3100401;
    update recibos set proyecto_id = v_obra where id = -3100402;
    update recibos set ruta = 'recibos/c3-pruebas/403.jpg', estado = 'leido' where id = -3100403;
    delete from recibos where id = -3100404;
    get diagnostics v_borra = row_count;
    execute 'reset role';
    select format('lee=%s lapiz=%s→%s chincheta=%s→%s camara=%s→%s borrar=%s', v_lee,
                  substring(v_antes from '-3100401=(\S+)'),
                  (select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100401'),
                  substring(v_antes from '-3100402=(\S+)'),
                  (select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100402'),
                  substring(v_antes from '-3100403=(\S+)'),
                  (select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3100403'),
                  v_borra)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (30, 'regresión: Edgar lee, corrige (✎), asigna (📌), pone foto (📷) y borra', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 31. REGRESIÓN, el trigger de materiales: un recibo cuya nota nombra un
--     material que falta lo marca «comprado» (con su recibo); al anular el
--     recibo, vuelve a «falta». Igual que antes de los puentes.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_quien  uuid := coalesce(nullif(current_setting('mx3.equipo', true), '')::uuid, nullif(current_setting('mx3.dueno', true), '')::uuid);
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_subir  text;
  v_obt    text;
  v_esp    text := 'al_subir=comprado/-3100411 al_anular=falta/-';
begin
  if v_dueno is null or v_obra is null then
    insert into _pruebas values (31, 'regresión: el recibo marca el material comprado, y al anularlo vuelve a falta', v_esp,
                                 'omitida: falta dueño u obra', null);
    return;
  end if;
  begin
    perform pg_temp.c3_inmediato();
    insert into materiales (id, proyecto_id, descripcion, cantidad, estado, autor_id) overriding system value
    values (-3100410, v_obra, 'C3 BREAKER 20A GE', '4', 'falta', v_dueno);
    perform set_config('request.jwt.claims', json_build_object('sub', v_quien, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    insert into recibos (id, proyecto_id, ruta, notas, autor_id) overriding system value
    values (-3100411, v_obra, 'recibos/c3-pruebas/411.jpg', 'compré c3 breaker 20a ge x4 y cinta', v_quien);
    execute 'reset role';
    select m.estado || '/' || coalesce(m.recibo_id::text, '-') into v_subir from materiales m where m.id = -3100410;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_recibo_anular(-3100411, 'c3: no era de esta obra');
    execute 'reset role';
    select format('al_subir=%s al_anular=%s/%s', v_subir, m.estado, coalesce(m.recibo_id::text, '-'))
      into v_obt
      from materiales m
     where m.id = -3100410;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (31, 'regresión: el recibo marca el material comprado, y al anularlo vuelve a falta', v_esp, v_obt,
                               v_obt = v_esp);
end $$;

-- 32. La lectura de cerebro (service_role), en varios pasos dentro de la
--     misma transacción: el puente es diferido y corre al confirmar, con el
--     papel ya completo. Entra UNA vez, sin reversos de paso, con el rol de
--     quien escribió (service_role).
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mat   text := current_setting('mx3.material', true);
  v_inm   text;
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('asientos=1/0 camino=puente rol=service_role lineas=%s:312.40:%s:CO-3:-:- | 2100-9998:-312.40:-:-:-:-', v_mat, v_obra);
  if v_obra is null or v_desde is null then
    insert into _pruebas values (32, 'la lectura de cerebro en varios pasos entra una vez', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    v_inm := pg_temp.c3_inmediato_sql();
    -- Subido por la app, por leer (el puente todavía no corre: diferido).
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100420, 'estado', 'por_leer', 'total', null, 'fecha', null,
                                                 'metodo_pago', null, 'ultimos4', null, 'proveedor', null, 'categoria', 'material',
                                                 'creado', ((v_desde + 4) + time '12:00')::text));
    perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
    execute 'set local role service_role';
    update recibos set total = 312.40, subtotal = 291.96, tax = 20.44, fecha = v_desde + 4, proveedor = 'C3 PRUEBAS SUPPLY',
                       num_recibo = 'T-420', estado = 'leido'
     where id = -3100420;
    update recibos set categoria = 'material', metodo_pago = 'credito', ultimos4 = '9998', co = 'CO-3'
     where id = -3100420;
    -- «Confirmar» con el rol de cerebro puesto: corren los puentes pendientes.
    execute v_inm;
    execute 'reset role';
    select format('asientos=%s camino=%s rol=%s lineas=%s', pg_temp.c3_cuantos('recibos', '-3100420'), a.camino, a.rol_bd,
                  pg_temp.c3_lineas(a.id))
      into v_obt
      from asientos a
     where a.id = pg_temp.c3_vivo('recibos', '-3100420');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (32, 'la lectura de cerebro en varios pasos entra una vez', v_esp, coalesce(v_obt, 'no posteó'),
                               coalesce(v_obt = v_esp, false));
end $$;


-- =====================================================================
-- Quién puede qué
-- =====================================================================

-- 33. contabilizado_en solo lo pone el puente (ni Edgar desde la app ni el
--     SQL Editor); un trabajador no llama a las funciones de Edgar (42501);
--     la llave pública (anon) no ejecuta ninguna función de los puentes y
--     nadie de la API las internas; el equipo no ve nada de las tablas
--     nuevas y anon ni puede leerlas.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_as     uuid;
  v_a1     text;
  v_a2     text;
  v_a3     text;
  v_eq     text := '';
  v_ve     bigint;
  v_anon   text;
  v_fn     text;
  v_obt    text;
  v_esp    text := 'contabilizado_en=MX003/MX003/MX003 equipo=42501,42501,42501,42501,42501 anon_ejecuta=0 internas_api=0 equipo_ve=0 anon_lee=42501';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (33, 'quién puede qué: contabilizado_en, funciones de Edgar, anon, tablas nuevas', v_esp,
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100430, 'total', '33.00'));
    v_as := pg_temp.c3_vivo('recibos', '-3100430');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update recibos set contabilizado_en = null where id = -3100430;
      v_a1 := case when found then 'entró' else 'no_tocó' end;
    exception when others then
      v_a1 := sqlstate;
    end;
    begin
      insert into recibos (id, proyecto_id, ruta, notas, autor_id, contabilizado_en) overriding system value
      values (-3100431, v_obra, 'recibos/c3-pruebas/431.jpg', 'c3-pruebas', v_dueno, v_as);
      v_a2 := 'entró';
    exception when others then
      v_a2 := sqlstate;
    end;
    execute 'reset role';
    begin
      update recibos set contabilizado_en = null where id = -3100430;
      v_a3 := case when found then 'entró' else 'no_tocó' end;
    exception when others then
      v_a3 := sqlstate;
    end;
    -- El trabajador y las funciones de Edgar.
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    foreach v_fn in array array['select public.fn_mapeo_categoria(''c3 x'', ''5100'')',
                                'select public.fn_puentes_correr()',
                                'select public.fn_cobro_registrar(''{}''::jsonb)',
                                format('select public.fn_horas_aprobar(%L::uuid, %L::date, %L::date, ''{"reportes": 0, "horas": "0"}''::jsonb)',
                                       v_equipo, v_desde, v_desde),
                                'select public.fn_recibo_anular(-3100430, ''c3'')'] loop
      begin
        execute v_fn;
        v_eq := v_eq || ',entró';
      exception when others then
        v_eq := v_eq || ',' || sqlstate;
      end;
    end loop;
    select (select count(*) from cobros) + (select count(*) from aplicaciones_cobro) + (select count(*) from notas_credito)
         + (select count(*) from puente_documentos) + (select count(*) from proveedores) + (select count(*) from tarjetas)
         + (select count(*) from mapeo_metodo_pago) + (select count(*) from mapeo_categoria_recibo)
         + (select count(*) from puente_reglas_historial) + (select count(*) from horas_aprobaciones)
         + (select count(*) from puentes_bandeja) + (select count(*) from cxp_abierta) + (select count(*) from cxc_abierta)
         + (select count(*) from facturas_cobro)
      into v_ve;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
    execute 'set local role anon';
    begin
      perform count(*) from public.cobros;
      v_anon := 'entró';
    exception when others then
      v_anon := sqlstate;
    end;
    execute 'reset role';
    select format('contabilizado_en=%s/%s/%s equipo=%s anon_ejecuta=%s internas_api=%s equipo_ve=%s anon_lee=%s', v_a1, v_a2, v_a3,
                  substr(v_eq, 2),
                  (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                    where n.nspname = 'public'
                      and (p.proname like 'fn\_puente%' or p.proname in ('fn_factura_anular', 'fn_cobro_registrar', 'fn_cobro_anular',
                            'fn_anticipo_aplicar', 'fn_horas_aprobar', 'fn_horas_desaprobar', 'fn_horas_devengar', 'fn_recibo_anular',
                            'fn_externo_anular', 'fn_mapeo_categoria', 'fn_mapeo_metodo_pago', 'fn_mapeo_tipo_proyecto',
                            'fn_mapeo_confirmar', 'fn_tarjeta_alta', 'fn_proveedor_alta', 'fn_proveedor_alias'))
                      and has_function_privilege('anon', p.oid, 'execute')),
                  (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                    where n.nspname = 'public' and p.proname like 'fn\_puente\_%'
                      and (has_function_privilege('anon', p.oid, 'execute')
                           or has_function_privilege('authenticated', p.oid, 'execute')
                           or has_function_privilege('service_role', p.oid, 'execute'))),
                  v_ve, v_anon)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (33, 'quién puede qué: contabilizado_en, funciones de Edgar, anon, tablas nuevas', v_esp, v_obt,
                               v_obt = v_esp);
end $$;

-- 34. Nunca a 2300 (use tax) desde un recibo: ni una categoría, ni una
--     forma de pago «banco», ni una tarjeta pueden apuntar ahí (MX004), y el
--     control use_tax sigue en verde.
do $$
declare
  v_ut  text := fn_puente_cuenta_de('use_tax');
  v_c   text;
  v_b   text;
  v_t   text;
  v_ctl boolean;
  v_obt text;
  v_esp text := 'categoria=MX004 banco=MX004 tarjeta=MX004 control_use_tax=t';
begin
  if v_ut is null then
    insert into _pruebas values (34, 'nunca a 2300 desde un recibo', v_esp, 'omitida: no hay cuenta de use tax en puente_cuentas', null);
    return;
  end if;
  begin
    begin
      perform fn_mapeo_categoria('c3 pruebas impuesto', v_ut);
      v_c := 'entró';
    exception when others then
      v_c := sqlstate;
    end;
    begin
      perform fn_mapeo_metodo_pago('c3 pruebas impuesto', 'banco', v_ut);
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    begin
      perform fn_tarjeta_alta('9997', v_ut, 'c3-pruebas');
      v_t := 'entró';
    exception when others then
      v_t := sqlstate;
    end;
    select c.ok into v_ctl from fn_puentes_verificar() c where c.control = 'use_tax';
    v_obt := format('categoria=%s banco=%s tarjeta=%s control_use_tax=%s', v_c, v_b, v_t,
                    case when v_ctl then 't' when not v_ctl then 'f' else '-' end);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (34, 'nunca a 2300 desde un recibo', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 35. Un trabajo externo contabilizado: corregir su costo deja reverso +
--     sustituto; borrarlo, NO (MX003, que dice cómo se anula); anularlo con
--     fn_externo_anular deja el costo en 0, lo reversa con el motivo, y el
--     papel se queda.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_ed    text;
  v_bo    text;
  v_msg   text;
  v_obt   text;
  v_esp   text := 'editar=3/1:350.00 borrar=MX003/dice_como anular=4/2:no_aplica/costo_cero motivo=t papel=0';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (35, 'trabajo externo: se corrige y se anula; no se borra', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, horas, costo, externo_id) overriding system value
    values (-3100440, v_obra, 'c3-pruebas: ayudante', v_desde + 2, 'horas', 16, 320.00, -3900001);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update trabajos_externos set costo = 350.00 where id = -3100440;
    execute 'reset role';
    v_ed := pg_temp.c3_cuantos('trabajos_externos', '-3100440') || ':'
            || coalesce((select l.monto::text from asiento_lineas l
                          where l.asiento_id = pg_temp.c3_vivo('trabajos_externos', '-3100440') and l.monto > 0), '-');
    execute 'set local role authenticated';
    begin
      delete from trabajos_externos where id = -3100440;
      v_bo := 'entró';
    exception when others then
      v_bo := sqlstate;
      v_msg := sqlerrm;
    end;
    perform fn_externo_anular(-3100440, 'c3: el ayudante no vino');
    execute 'reset role';
    select format('editar=%s borrar=%s anular=%s:%s motivo=%s papel=%s', v_ed,
                  v_bo || case when v_msg like '%fn_externo_anular%' then '/dice_como' else '' end,
                  pg_temp.c3_cuantos('trabajos_externos', '-3100440'),
                  (select d.estado || '/' || d.codigo from puente_documentos d
                    where d.tabla = 'trabajos_externos' and d.documento_id = '-3100440'),
                  exists (select 1 from asientos a where a.origen_tabla = 'trabajos_externos' and a.origen_id = '-3100440'
                                                    and a.camino = 'reverso' and a.motivo like '%Motivo de Edgar: c3: el ayudante no vino%'),
                  x.costo)
      into v_obt
      from trabajos_externos x
     where x.id = -3100440;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (35, 'trabajo externo: se corrige y se anula; no se borra', v_esp, coalesce(v_obt, '-'),
                               coalesce(v_obt = v_esp, false));
end $$;


-- =====================================================================
-- Reglas, obras, controles
-- =====================================================================

-- 36. Una regla que cambia NO rehace lo ya contabilizado (ni con el
--     backfill): el asiento se queda con la cuenta con que entró, y el
--     cambio queda en el historial de la regla. Rehacerlo es a propósito,
--     papel por papel, con su motivo (fn_puentes_rehacer): reverso + asiento
--     nuevo con la regla de hoy, enlazados.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mat   text := current_setting('mx3.material', true);
  v_otra  text;
  v_orig  uuid;
  v_nuevo uuid;
  v_1     text;
  v_2     text;
  v_obt   text;
  v_esp   text;
begin
  select c.codigo into v_otra from cuentas c
   where c.tipo = 'costo' and c.regla_obra = 'obligatoria' and c.activa and c.imputable
     and c.codigo <> v_mat
     and c.codigo not in (select pc.cuenta from puente_cuentas pc where pc.rol in ('mano_obra', 'mano_obra_oficial', 'subcontratos'))
   order by (c.codigo = '5300') desc, c.codigo
   limit 1;
  v_esp := format('tras_cambiar_regla=%1$s tras_correr=%1$s rehecho=%2$s enlazado=t motivo=t historial=t', v_mat, v_otra);
  if v_dueno is null or v_obra is null or v_desde is null or v_otra is null then
    insert into _pruebas values (36, 'una regla nueva no rehace lo contabilizado; fn_puentes_rehacer sí, con motivo', v_esp,
                                 'omitida: falta dueño, obra, mes abierto u otra cuenta de costo', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100450, 'total', '80.00'));
    v_orig := pg_temp.c3_vivo('recibos', '-3100450');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_mapeo_categoria('material', v_otra);
    execute 'reset role';
    select l.cuenta into v_1 from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('recibos', '-3100450') and l.monto > 0;
    execute 'set local role authenticated';
    perform fn_puentes_correr();
    execute 'reset role';
    select l.cuenta into v_2 from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('recibos', '-3100450') and l.monto > 0;
    execute 'set local role authenticated';
    perform fn_puentes_rehacer('recibos', '-3100450', 'c3: la regla del material estaba mal');
    execute 'reset role';
    v_nuevo := pg_temp.c3_vivo('recibos', '-3100450');
    select format('tras_cambiar_regla=%s tras_correr=%s rehecho=%s enlazado=%s motivo=%s historial=%s', coalesce(v_1, '-'),
                  coalesce(v_2, '-'),
                  coalesce((select l.cuenta from asiento_lineas l where l.asiento_id = v_nuevo and l.monto > 0), '-'),
                  coalesce((select a.sustituye_a = v_orig from asientos a where a.id = v_nuevo), false),
                  exists (select 1 from asientos r
                           where r.reversa_a = v_orig and r.camino = 'reverso'
                             and r.motivo like 'Rehecho con las reglas de hoy%Motivo de Edgar: c3: la regla del material estaba mal'),
                  exists (select 1 from puente_reglas_historial h
                           where h.tabla = 'mapeo_categoria_recibo' and h.clave = 'material' and h.operacion = 'UPDATE'
                             and h.despues->>'cuenta' = v_otra and h.antes->>'cuenta' = v_mat))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (36, 'una regla nueva no rehace lo contabilizado; fn_puentes_rehacer sí, con motivo', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 37. Una obra con papeles en el libro no se borra (su borrado arrastraría
--     los papeles), aunque sus líneas no lleven la obra (la gasolina): MX003,
--     que dice qué hacer (marcarla Completado).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_b     text;
  v_msg   text;
  v_obt   text;
  v_esp   text := 'borrar_obra=MX003/dice_que_hacer';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (37, 'una obra con papeles en el libro no se borra', v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100460, 'total', '45.00', 'categoria', 'combustible'));
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      delete from proyectos where id = v_obra;
      v_b := case when found then 'entró' else 'no_tocó' end;
    exception when others then
      v_b := sqlstate;
      v_msg := sqlerrm;
    end;
    execute 'reset role';
    v_obt := 'borrar_obra=' || v_b || case when v_msg like '%Completado%' then '/dice_que_hacer' else '' end;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (37, 'una obra con papeles en el libro no se borra', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 38. Una categoría cuya cuenta NO va por obra (la gasolina, 6300: gasto
--     general): el recibo entra sin obra en la línea aunque la traiga, y la
--     obra queda escrita en la nota de la línea y en la procedencia.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_veh   text := nullif(current_setting('mx3.vehiculo', true), '');
  v_as    uuid;
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('lineas=%s:25.00:-:-:-:- | 2100-9998:-25.00:-:-:-:- obra_en_la_nota=t nota=t', v_veh);
  if v_obra is null or v_desde is null or v_veh is null then
    insert into _pruebas values (38, 'una cuenta sin obra (gasolina): la obra queda en la nota', v_esp,
                                 'omitida: falta obra, mes abierto o una cuenta de gasto sin obra', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100470, 'total', '25.00', 'categoria', 'combustible',
                                                 'proveedor', 'C3 PRUEBAS GAS'));
    v_as := pg_temp.c3_vivo('recibos', '-3100470');
    select format('lineas=%s obra_en_la_nota=%s nota=%s', pg_temp.c3_lineas(v_as),
                  exists (select 1 from asiento_lineas l where l.asiento_id = v_as and l.monto > 0 and l.memo like '%obra ' || v_obra || '%'),
                  coalesce((select a.procedencia->>'notas' like '%no va por obra%' from asientos a where a.id = v_as), false))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (38, 'una cuenta sin obra (gasolina): la obra queda en la nota', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 39. Si alguien APAGA el puente y edita un recibo por debajo, el libro no
--     se entera... pero el control sí: fn_puentes_verificar marca el trigger
--     apagado y el papel que ya no es lo que se contabilizó. Encendido otra
--     vez, su puente (lo que el backfill hace con cada papel que cambió) lo
--     pone al día (reverso + sustituto) y el control vuelve a verde. (Solo
--     el puente de ese papel, no el barrido del libro entero: la prueba
--     tiene la tabla recibos tomada, y con el libro lleno el barrido eran
--     1,5 s más de subidas esperando.)
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_trig  text;
  v_doc   text;
  v_doc2  text;
  v_omite text;
  v_obt   text;
  v_esp   text := 'apagado: triggers=f documentos=f/cambio_por_debajo backfill: documentos=t asientos=3/1';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (39, 'el puente apagado se detecta, y el backfill lo pone al día', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100480, 'total', '90.00'));
    if exists (select 1 from pg_trigger where tgname = 'trg_puente_recibos_despues') then
      -- Si la app está usando recibos, no se la hace esperar: omitida.
      execute 'set local lock_timeout = ''2s''';
      begin
        execute 'alter table public.recibos disable trigger trg_puente_recibos_despues';
      exception when lock_not_available then
        v_omite := 'la tabla recibos estaba en uso (se prueba en el banco)';
        raise exception using errcode = 'MXT00';
      end;
    end if;
    update recibos set total = 95.00 where id = -3100480;
    -- (Los dos controles de UNA pasada: con el libro lleno, cada pasada de
    -- fn_puentes_verificar es un segundo más con recibos tomada.)
    select case bool_and(c.ok) filter (where c.control = 'triggers') when true then 't' when false then 'f' else '-' end,
           case bool_and(c.ok) filter (where c.control = 'documentos') when true then 't' when false then 'f' else '-' end
           || case when bool_or(c.detalle::text like '%recibos -3100480 cambió por debajo de su puente%')
                          filter (where c.control = 'documentos') then '/cambio_por_debajo' else '' end
      into v_trig, v_doc
      from fn_puentes_verificar() c where c.control in ('triggers', 'documentos');
    if exists (select 1 from pg_trigger where tgname = 'trg_puente_recibos_despues') then
      execute 'alter table public.recibos enable trigger trg_puente_recibos_despues';
    end if;
    perform fn_puente_recibo(-3100480, 'correr');
    select case bool_and(c.ok) when true then 't' when false then 'f' else '-' end into v_doc2
      from fn_puentes_verificar() c where c.control = 'documentos';
    v_obt := format('apagado: triggers=%s documentos=%s backfill: documentos=%s asientos=%s', v_trig, v_doc, v_doc2,
                    pg_temp.c3_cuantos('recibos', '-3100480'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  if v_omite is not null then
    insert into _pruebas values (39, 'el puente apagado se detecta, y el backfill lo pone al día', v_esp, 'omitida: ' || v_omite, null);
  else
    insert into _pruebas values (39, 'el puente apagado se detecta, y el backfill lo pone al día', v_esp, v_obt, v_obt = v_esp);
  end if;
end $$;

-- 40. Después de una mezcla de todo (recibos que entran, se corrigen y se
--     anulan, una factura con retención y su cobro, un trabajo externo), al
--     confirmar: la cadena del libro entera en verde (sus diez controles) y
--     los controles de los puentes. (Un control de los puentes que ya
--     estaba en rojo ANTES por lo que el libro de verdad trae —con datos
--     reales, o el libro de c4-volumen.sh— cuenta como bien si la mezcla no
--     le cambió nada: la prueba mide lo suyo.)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_libro  text;
  v_puente text;
  v_antes  jsonb;
  v_obt    text;
  v_esp    text := 'libro=t puentes=documentos:t mano_de_obra:t reglas:t triggers:t use_tax:t';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (40, 'al confirmar una mezcla de todo: libro y puentes en verde', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    -- (Cómo estaban, antes de tocar nada.)
    select jsonb_object_agg(c.control, jsonb_build_object('ok', c.ok, 'detalle', c.detalle)) into v_antes
      from fn_puentes_verificar() c
     where c.control in ('triggers', 'documentos', 'reglas', 'use_tax', 'mano_de_obra');
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100490, 'total', '10.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100491, 'total', '20.00', 'metodo_pago', 'cuenta_proveedor', 'ultimos4', null));
    update recibos set total = 11.00 where id = -3100490;
    update recibos set estado = 'anulado' where id = -3100491;
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3100492, v_obra, 'C3-492', v_desde + 2, 1000.00, 100.00);
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, horas, costo) overriding system value
    values (-3100493, v_obra, 'c3-pruebas: subcontrato sin ayudante enlazado', v_desde + 2, 'ajuste', null, 100.00);
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
              'fecha', (v_desde + 9)::text, 'monto', '450.00', 'medio', 'cheque',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100492, 'monto', '450.00'))));
    set constraints all immediate;   -- lo que hace el commit
    select case when bool_and(v.ok) then 't' else 'f: ' || string_agg(v.control, ',') filter (where not v.ok) end
      into v_libro from fn_verificar_cadena() v;
    select string_agg(c.control || ':' || case when c.ok then 't'
                                               when not (v_antes->c.control->>'ok')::boolean
                                                    and v_antes->c.control->'detalle' = c.detalle then 't'
                                               else 'f' end, ' ' order by c.control) into v_puente
      from fn_puentes_verificar() c
     where c.control in ('triggers', 'documentos', 'reglas', 'use_tax', 'mano_de_obra');
    v_obt := format('libro=%s puentes=%s', v_libro, coalesce(v_puente, '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (40, 'al confirmar una mezcla de todo: libro y puentes en verde', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 41. Un trabajador no puede meter por la API un recibo ya «leído», con el
--     monto y la forma de pago que quiera (el puente lo contabilizaría: una
--     deuda a un supply, un reembolso a su nombre): 42501. Por la app sube
--     como siempre (prueba 29).
do $$
declare
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_1      text;
  v_2      text;
  v_obt    text;
  v_esp    text := 'leido_con_monto=42501 reembolso_a_si_mismo=42501 asientos=0';
begin
  if v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (41, 'el equipo no mete un recibo ya leído con su monto', v_esp,
                                 'omitida: falta alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      insert into recibos (id, proyecto_id, ruta, notas, autor_id, total, estado, fecha, categoria, metodo_pago, proveedor) overriding system value
      values (-3100610, v_obra, 'recibos/c3-pruebas/610.jpg', 'c3-pruebas', v_equipo, 5000.00, 'leido', v_desde + 4,
              'material', 'cuenta_proveedor', 'C3 PRUEBAS SUPPLY');
      v_1 := 'entró';
    exception when others then
      v_1 := sqlstate;
    end;
    begin
      insert into recibos (id, proyecto_id, ruta, notas, autor_id, total, estado, metodo_pago) overriding system value
      values (-3100611, v_obra, 'recibos/c3-pruebas/611.jpg', 'c3-pruebas', v_equipo, 900.00, 'leido', 'efectivo');
      v_2 := 'entró';
    exception when others then
      v_2 := sqlstate;
    end;
    execute 'reset role';
    v_obt := format('leido_con_monto=%s reembolso_a_si_mismo=%s asientos=%s', v_1, v_2,
                    (select count(*) from asientos where origen_tabla = 'recibos' and origen_id in ('-3100610', '-3100611')));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (41, 'el equipo no mete un recibo ya leído con su monto', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 42. Ningún puente de papel carga a MANO DE OBRA (el bloque 50xx: 5000,
--     5001 y su burden): una categoría de recibo no puede apuntar ahí, ni la
--     cuenta de subcontratos de los puentes (MX004). Los dólares de mano de
--     obra solo salen de la nómina (f11) o del devengo estándar.
do $$
declare
  v_mo  text := fn_puente_cuenta_de('mano_obra');
  v_bu  text;
  v_1   text;
  v_2   text;
  v_3   text;
  v_obt text;
  v_esp text := 'categoria_mano_de_obra=MX004 categoria_burden=MX004 subcontratos_a_mano_de_obra=MX004';
begin
  select c.codigo into v_bu from cuentas c
   where left(c.codigo, 2) = '50' and c.tipo = 'costo' and c.activa and c.imputable and c.regla_obra = 'obligatoria'
     and c.codigo not in (select pc.cuenta from puente_cuentas pc where pc.rol in ('mano_obra', 'mano_obra_oficial'))
   order by c.codigo
   limit 1;
  if v_mo is null or v_bu is null then
    insert into _pruebas values (42, 'ningún puente de papel carga a mano de obra', v_esp,
                                 'omitida: el plan no tiene la cuenta de mano de obra o la de burden', null);
    return;
  end if;
  begin
    begin
      perform fn_mapeo_categoria('c3 pruebas jornal', v_mo);
      v_1 := 'entró';
    exception when others then
      v_1 := sqlstate;
    end;
    begin
      perform fn_mapeo_categoria('c3 pruebas burden', v_bu);
      v_2 := 'entró';
    exception when others then
      v_2 := sqlstate;
    end;
    begin
      perform fn_puentes_cuenta('subcontratos', v_mo);
      v_3 := 'entró';
    exception when others then
      v_3 := sqlstate;
    end;
    v_obt := format('categoria_mano_de_obra=%s categoria_burden=%s subcontratos_a_mano_de_obra=%s', v_1, v_2, v_3);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (42, 'ningún puente de papel carga a mano de obra', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 43. El mismo dinero no entra dos veces cuando llegue el banco (f06): un
--     movimiento del banco casa con UN solo cobro vigente (el segundo,
--     MX008, en español); un cobro registrado a mano se casa después con su
--     movimiento, una vez, y eso ya no cambia (MX003).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_r     jsonb;
  v_2     text;
  v_casar text;
  v_camb  text;
  v_obt   text;
  v_esp   text := 'mismo_movimiento=MX008 casar=ok cambiar=MX003';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (43, 'un movimiento del banco casa con un solo cobro', v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto) overriding system value
    values (-3100620, v_obra, 'C3-620', v_desde + 2, 1000.00);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
              'fecha', (v_desde + 8)::text, 'monto', '400.00', 'medio', 'ach', 'movimiento_id', 'c3-pruebas-mov-1',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100620, 'monto', '400.00'))));
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
                'fecha', (v_desde + 8)::text, 'monto', '300.00', 'medio', 'ach', 'movimiento_id', 'c3-pruebas-mov-1',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100620, 'monto', '300.00'))));
      v_2 := 'entró';
    exception when others then
      v_2 := sqlstate;
    end;
    v_r := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 
             'fecha', (v_desde + 9)::text, 'monto', '100.00', 'medio', 'cheque',
             'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3100620, 'monto', '100.00'))));
    execute 'reset role';
    begin
      update cobros set movimiento_id = 'c3-pruebas-mov-2' where id = (v_r->>'cobro')::uuid;
      v_casar := case when found then 'ok' else 'no_tocó' end;
    exception when others then
      v_casar := sqlstate;
    end;
    begin
      update cobros set movimiento_id = 'c3-pruebas-mov-3' where id = (v_r->>'cobro')::uuid;
      v_camb := 'entró';
    exception when others then
      v_camb := sqlstate;
    end;
    v_obt := format('mismo_movimiento=%s casar=%s cambiar=%s', v_2, v_casar, v_camb);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (43, 'un movimiento del banco casa con un solo cobro', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 44. Nada queda en un limbo: una factura sin monto, una sin obra, una de
--     una obra cuyo tipo no tiene cuenta de ingreso y un recibo con una
--     categoría que nadie ha visto no postean, y los cuatro están en la
--     bandeja con su motivo.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_obt   text;
  v_esp   text := 'bandeja=-3100600:sin_monto -3100601:sin_obra -3100602:tipo_proyecto -3100603:categoria con_motivo=4 asientos=0';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (44, 'nada queda en un limbo: lo que no postea está en la bandeja', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- El tipo de la obra se queda sin cuenta de ingreso (solo aquí adentro).
    delete from mapeo_tipo_proyecto where tipo = fn_puente_normalizar(v_f->>'tipo');
    insert into facturas (id, proyecto_id, num, fecha, monto) overriding system value
    values (-3100600, v_obra, 'C3-600', v_desde + 2, null),
           (-3100601, null, 'C3-601', v_desde + 2, 100.00),
           (-3100602, v_obra, 'C3-602', v_desde + 2, 100.00);
    delete from mapeo_categoria_recibo where categoria = 'otro';   -- una categoría sin regla
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100603, 'total', '15.00', 'categoria', 'otro'));
    select format('bandeja=%s con_motivo=%s asientos=%s',
                  coalesce(string_agg(b.documento_id || ':' || b.codigo, ' ' order by b.documento_id), '-'),
                  count(*) filter (where coalesce(btrim(b.motivo), '') <> ''),
                  (select count(*) from asientos a
                    where (a.origen_tabla, a.origen_id) in (('facturas', '-3100600'), ('facturas', '-3100601'), ('facturas', '-3100602'),
                                                            ('recibos', '-3100603'))))
      into v_obt
      from puentes_bandeja b
     where b.documento_id in ('-3100600', '-3100601', '-3100602', '-3100603');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (44, 'nada queda en un limbo: lo que no postea está en la bandeja', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 45. El papel no se borra en Storage: la foto de un recibo (recibos/…) y
--     un documento del dueño (docs/…) no se borran por la API, ni siquiera
--     Edgar (la policy restrictiva se suma a la suya); una foto de obra
--     (otra carpeta) se borra como hoy. Sin Storage en la base, omitida.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_omite text;
  v_1     bigint;
  v_2     bigint;
  v_3     bigint;
  v_ctl   text;
  v_obt   text;
  v_esp   text := 'recibo=0 documento=0 foto_de_obra=1 control=t';
begin
  if to_regclass('storage.objects') is null or v_dueno is null or v_obra is null then
    insert into _pruebas values (45, 'el papel no se borra en Storage', v_esp,
                                 'omitida: no hay Storage en esta base (en el banco: 03-storage-simulacro.sql)', null);
    return;
  end if;
  begin
    begin
      execute 'insert into storage.objects (bucket_id, name, owner) values ($1, $2, $4), ($1, $3, $4), ($1, $5, $4)'
        using 'fotos', 'recibos/c3-pruebas/450.jpg', 'docs/c3-pruebas/450.pdf', v_dueno, v_obra || '/c3-pruebas-450.jpg';
    exception when others then
      v_omite := format('no se pudo simular un archivo en Storage (%s): %s', sqlstate, left(sqlerrm, 80));
    end;
    if v_omite is null then
      perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
      execute 'set local role authenticated';
      begin
        execute 'delete from storage.objects where bucket_id = $1 and name = $2' using 'fotos', v_obra || '/c3-pruebas-450.jpg';
        get diagnostics v_3 = row_count;
      exception when others then
        v_omite := format('esta base no deja borrar de Storage por SQL (%s): se prueba en el banco', sqlstate);
      end;
      if v_omite is null then
        execute 'delete from storage.objects where bucket_id = $1 and name = $2' using 'fotos', 'recibos/c3-pruebas/450.jpg';
        get diagnostics v_1 = row_count;
        execute 'delete from storage.objects where bucket_id = $1 and name = $2' using 'fotos', 'docs/c3-pruebas/450.pdf';
        get diagnostics v_2 = row_count;
      end if;
      execute 'reset role';
    end if;
    select case bool_and(c.ok) when true then 't' when false then 'f' else '-' end into v_ctl
      from fn_puentes_verificar() c where c.control = 'papel';
    v_obt := format('recibo=%s documento=%s foto_de_obra=%s control=%s', v_1, v_2, v_3, v_ctl);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  if v_omite is not null then
    insert into _pruebas values (45, 'el papel no se borra en Storage', v_esp, 'omitida: ' || v_omite, null);
  else
    insert into _pruebas values (45, 'el papel no se borra en Storage', v_esp, v_obt, v_obt = v_esp);
  end if;
end $$;

-- 46. Un proveedor con movimientos en el libro (el tercero de su CxP) no
--     se borra: MX003, que dice que se marca inactivo. Uno sin movimientos
--     se borra como cualquier regla.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_otro  uuid;
  v_1     text;
  v_msg   text;
  v_2     text;
  v_obt   text;
  v_esp   text := 'con_movimientos=MX003/dice_que_hacer sin_movimientos=borrado';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (46, 'un proveedor con movimientos en el libro no se borra', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3100630, 'total', '70.00', 'metodo_pago', 'cuenta_proveedor',
                                                 'ultimos4', null));
    v_otro := fn_proveedor_alta('C3 PRUEBAS OTRO SUPPLY', null, '{}');
    begin
      delete from proveedores_alias where proveedor_id = (v_f->>'proveedor')::uuid;
      delete from proveedores where id = (v_f->>'proveedor')::uuid;
      v_1 := 'entró';
    exception when others then
      v_1 := sqlstate;
      v_msg := sqlerrm;
    end;
    begin
      delete from proveedores_alias where proveedor_id = v_otro;
      delete from proveedores where id = v_otro;
      v_2 := case when found then 'borrado' else 'no_borró' end;
    exception when others then
      v_2 := sqlstate;
    end;
    v_obt := format('con_movimientos=%s sin_movimientos=%s',
                    v_1 || case when v_msg like '%inactivo%' then '/dice_que_hacer' else '' end, v_2);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (46, 'un proveedor con movimientos en el libro no se borra', v_esp, v_obt, v_obt = v_esp);
end $$;

-- =====================================================================
-- Ronda de arreglos (24-sep): cada prueba de aquí abajo habría fallado
-- con la versión anterior de c3-puentes.sql.
-- =====================================================================

-- 47. REGRESIÓN, el trigger de materiales y la escritura del puente: un
--     material nuevo en «falta» cuya descripción sale en las notas de un
--     recibo YA contabilizado sigue en «falta» cuando el puente vuelve a
--     escribir el asiento vivo del recibo (rehacer, reintentar): nadie lo
--     compró. (Antes, trg_recibo_marca_material corría con cualquier update
--     del recibo, también con el del puente, y se lo llevaba.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_r     jsonb;
  v_obt   text;
  v_esp   text := 'rehacer=sustituido material=falta/-';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (47, 'materiales: la escritura del puente no marca comprado un material nuevo', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200001, 'total', '120.00', 'notas', 'c3 cable thhn 12 rollo'));
    insert into materiales (id, proyecto_id, descripcion, cantidad, estado, autor_id) overriding system value
    values (-3200002, v_obra, 'C3 CABLE THHN 12', '1', 'falta', v_dueno);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r := fn_puentes_rehacer('recibos', '-3200001', 'c3: la regla estaba mal');
    execute 'reset role';
    select format('rehacer=%s material=%s/%s', coalesce(v_r->>'accion', '-'), m.estado, coalesce(m.recibo_id::text, '-'))
      into v_obt
      from materiales m
     where m.id = -3200002;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (47, 'materiales: la escritura del puente no marca comprado un material nuevo', v_esp, v_obt,
                               v_obt = v_esp);
end $$;

-- 48. Edgar aprueba y retira horas desde el SQL EDITOR (hasta que exista
--     conta.js es su único camino): un reporte normal y otro con el permiso
--     de corrección sin usar se aprueban los dos, sin «pídele permiso a
--     Edgar», y el permiso del trabajador se queda (aprobar no es corregir).
--     Retirar la aprobación también entra.
do $$
declare
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_dia    date;
  v_otros  bigint;
  v_antes  bigint;
  v_ap     jsonb;
  v_des    jsonb;
  v_perm   text;
  v_obt    text;
  v_esp    text;
begin
  if v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (48, 'horas: Edgar aprueba y retira desde el SQL Editor, y el permiso de corrección se queda', '-',
                                 'omitida: falta alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  v_dia := v_desde + 26;
  select count(*) filter (where h.aprobado_el is null), count(*) filter (where h.aprobado_el is not null)
    into v_otros, v_antes
    from horas h where h.usuario_id = v_equipo and h.fecha = v_dia;
  v_esp := format('aprobar=%s permiso=-/aprobada retirar=%s permiso_despues=-/aprobada', v_otros + 2, v_otros + v_antes + 2);
  begin
    insert into horas (id, fecha, usuario_id, proyecto_id, fase, horas, notas, correccion_estado, llave_cliente) overriding system value
    values (-3200010, v_dia, v_equipo, v_obra, 'rough', 8, 'c3-pruebas', null, 'c3-horas-10'),
           (-3200011, v_dia, v_equipo, v_obra, 'rough', 2, 'c3-pruebas', 'aprobada', 'c3-horas-11');
    -- El editor: sin sesión de la API (auth.uid() nulo).
    perform set_config('request.jwt.claims', '', true);
    v_ap := fn_horas_aprobar(v_equipo, v_dia, v_dia,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_dia and v_dia and h.aprobado_el is null));
    select string_agg(coalesce(h.correccion_estado, '-'), '/' order by h.id desc) into v_perm
      from horas h where h.id in (-3200010, -3200011);
    v_des := fn_horas_desaprobar(v_equipo, v_dia, v_dia, 'c3: retiro de prueba');
    select format('aprobar=%s permiso=%s retirar=%s permiso_despues=%s', v_ap->>'reportes', v_perm, v_des->>'reportes',
                  string_agg(coalesce(h.correccion_estado, '-'), '/' order by h.id desc))
      into v_obt
      from horas h where h.id in (-3200010, -3200011);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (48, 'horas: Edgar aprueba y retira desde el SQL Editor, y el permiso de corrección se queda', v_esp,
                               v_obt, v_obt = v_esp);
end $$;

-- 49. Una factura ANULADA con su nota de crédito no se deja marcar cobrada:
--     la app todavía no conoce el estado y la enseña «por cobrar», y ✓
--     cobrada le pondría cobrado = monto (MX003). facturas_cobro no dice
--     «cuadra»: dice anulada, con su nota.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cob   text;
  v_obt   text;
  v_esp   text := 'marcar=MX003 pagada=f cobrado=0.00 aviso=anulada/NC';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (49, 'factura anulada: no se marca cobrada, y facturas_cobro no dice cuadra', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200020, v_obra, 'C3-2020', v_desde + 2, 700.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_factura_anular(-3200020, 'c3: salió duplicada', v_desde + 3);
    begin
      update facturas set pagada = true where id = -3200020;
      v_cob := 'entró';
    exception when others then
      v_cob := sqlstate;
    end;
    execute 'reset role';
    select format('marcar=%s pagada=%s cobrado=%s aviso=%s', v_cob, f.pagada, f.cobrado,
                  case when fc.aviso like 'anulada con la nota de crédito NC-%' then 'anulada/NC' else coalesce(fc.aviso, '-') end)
      into v_obt
      from facturas f left join facturas_cobro fc on fc.id = f.id
     where f.id = -3200020;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (49, 'factura anulada: no se marca cobrada, y facturas_cobro no dice cuadra', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 50. Un ticket de septiembre que la APERTURA nombra (su deuda al 30-sep,
--     partida recibos/<id>): borrarlo da MX003 con lo que de verdad hay que
--     hacer (un ajuste a la apertura), no «ponle el total en 0»; y si se le
--     pone en 0, espera en la bandeja (en_apertura), porque la apertura
--     sigue debiendo.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_corte date := fn_puente_corte();
  v_f     jsonb;
  v_ap    text;
  v_del   text;
  v_obt   text;
  v_esp   text := 'borrar=MX003/apertura en_cero=pendiente/en_apertura';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (50, 'un recibo en la apertura: el MX003 dice la apertura, y en 0 espera en la bandeja', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200030, 'total', '310.00', 'fecha', (v_corte - 3)::text,
                                                 'creado', (v_corte - 3)::text || ' 15:00-04', 'metodo_pago', 'cuenta_proveedor'));
    v_ap := pg_temp.c3_apertura('recibos', '-3200030', fn_puente_cuenta_de('cxp'), 310.00, 'proveedor', v_f->>'proveedor');
    if v_ap is null then
      v_obt := 'omitida: no hay período de apertura';
      raise exception using errcode = 'MXT00';
    end if;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      delete from recibos where id = -3200030;
      v_del := 'borró';
    exception when others then
      v_del := sqlstate || case when sqlerrm like '%apertura%' and sqlerrm not like '%total en 0 con%' then '/apertura' else '/otro' end;
    end;
    update recibos set total = 0 where id = -3200030;
    execute 'reset role';
    select format('borrar=%s en_cero=%s', v_del,
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3200030'), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (50, 'un recibo en la apertura: el MX003 dice la apertura, y en 0 espera en la bandeja', v_esp, v_obt,
                               case when v_obt like 'omitida%' then null else v_obt = v_esp end);
end $$;

-- 51. REHACER es reverso + asiento nuevo, o nada: una factura anulada con su
--     nota de crédito no se rehace (MX008: la nota ya la compensa; antes el
--     ingreso salía dos veces), y una cuya obra se quedó sin regla de
--     ingreso tampoco (MX008; antes salía del libro con su cobro dentro).
--     Ninguna deja un reverso suelto.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_a     text;
  v_b     text;
  v_obt   text;
  v_esp   text := 'anulada=MX008 sin_regla=MX008 reversos=0 saldo_2041=400.00';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (51, 'rehacer: nunca un reverso suelto (factura anulada, obra sin regla)', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200040, v_obra, 'C3-2040', v_desde + 2, 900.00, 0),
           (-3200041, v_obra, 'C3-2041', v_desde + 2, 400.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_factura_anular(-3200040, 'c3: anulada', v_desde + 3);
    begin
      perform fn_puentes_rehacer('facturas', '-3200040', 'c3: la regla estaba mal');
      v_a := 'rehízo';
    exception when others then
      v_a := sqlstate;
    end;
    execute 'reset role';
    -- La regla del tipo de la obra vuelve a borrador (solo aquí adentro).
    update mapeo_tipo_proyecto set confirmado_el = null, confirmado_por = null, confirmado_rol = null
     where tipo = fn_puente_normalizar(v_f->>'tipo');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_puentes_rehacer('facturas', '-3200041', 'c3: la obra cambió');
      v_b := 'rehízo';
    exception when others then
      v_b := sqlstate;
    end;
    execute 'reset role';
    select format('anulada=%s sin_regla=%s reversos=%s saldo_2041=%s', v_a, v_b,
                  (select count(*) from asientos a
                    where a.origen_tabla = 'facturas' and a.origen_id in ('-3200040', '-3200041') and a.camino = 'reverso'),
                  pg_temp.c3_saldo(fn_puente_cuenta_de('cxc'), 'facturas', '-3200041'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (51, 'rehacer: nunca un reverso suelto (factura anulada, obra sin regla)', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 52. Anular una factura que ESTUVO en el libro y hoy no tiene asiento vivo
--     (se reversó —la mano ya no puede, fn_reversar dice MX007; aquí lo
--     simula el SQL Editor con fn_reversar_interno— y el puente todavía no
--     la repuso): con un cobro
--     aplicado, MX008 (primero el cobro); sin cobros, MX008 también (primero
--     se repone su asiento). Nunca «anulada sin nota de crédito».
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_a     text;
  v_b     text;
  v_obt   text;
  v_esp   text := 'con_cobro=MX008 sin_cobro=MX008 estados=emitida/emitida notas=0';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (52, 'anular una factura reversada: ni con cobros ni sin su nota de crédito', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200050, v_obra, 'C3-2050', v_desde + 2, 1000.00, 0),
           (-3200051, v_obra, 'C3-2051', v_desde + 2, 600.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '300.00',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200050, 'monto', '300.00'))));
    execute 'reset role';
    perform fn_reversar_interno((select f.contabilizado_en from facturas f where f.id = -3200050), 'c3: lo rehago', 'reverso',
                                '{"funcion": "c3-pruebas"}'::jsonb);
    perform fn_reversar_interno((select f.contabilizado_en from facturas f where f.id = -3200051), 'c3: lo rehago', 'reverso',
                                '{"funcion": "c3-pruebas"}'::jsonb);
    execute 'set local role authenticated';
    begin
      perform fn_factura_anular(-3200050, 'c3: la cambio por otra', v_desde + 6);
      v_a := 'anuló';
    exception when others then
      v_a := sqlstate;
    end;
    begin
      perform fn_factura_anular(-3200051, 'c3: la cambio por otra', v_desde + 6);
      v_b := 'anuló';
    exception when others then
      v_b := sqlstate;
    end;
    execute 'reset role';
    select format('con_cobro=%s sin_cobro=%s estados=%s notas=%s', v_a, v_b,
                  (select string_agg(f.estado, '/' order by f.id desc) from facturas f where f.id in (-3200050, -3200051)),
                  (select count(*) from notas_credito n where n.anula_a in (-3200050, -3200051)))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (52, 'anular una factura reversada: ni con cobros ni sin su nota de crédito', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 53. Fechado ANTES del corte pero subido DESPUÉS (un año mal leído, un
--     ticket de septiembre que llegó tarde): un recibo y un trabajo externo
--     así no se callan, esperan en la bandeja (fecha_antes_del_corte). Edgar
--     confirma uno (fn_puentes_antes_del_corte): pasa a no_aplica. Y el
--     ticket de septiembre subido en septiembre sigue como siempre
--     (no_aplica, sin bandeja).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_corte date := fn_puente_corte();
  v_obt   text;
  v_esp   text := '-3200060=pendiente/fecha_antes_del_corte -3200061=no_aplica/antes_del_corte '
                  '-3200062=no_aplica/antes_del_corte -3200063=pendiente/fecha_antes_del_corte bandeja=-3200060,-3200063';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (53, 'fechado antes del corte y subido después: a la bandeja, y Edgar lo confirma', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200060, 'total', '845.20', 'fecha', (v_corte - 354)::text,
                                                 'creado', (v_desde + 11)::text || ' 10:00-04'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200061, 'total', '1210.00', 'fecha', (v_corte - 2)::text,
                                                 'creado', (v_desde + 19)::text || ' 10:00-04'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200062, 'total', '99.00', 'fecha', (v_corte - 2)::text,
                                                 'creado', (v_corte - 2)::text || ' 15:00-04'));
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, horas, costo, creado) overriding system value
    values (-3200063, v_obra, 'c3-pruebas: zanja de septiembre', v_corte - 5, 'ajuste', null, 500.00,
            ((v_desde + 14)::text || ' 10:00-04')::timestamptz);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_puentes_antes_del_corte('recibos', -3200061, 'c3: ticket de septiembre, ya está en QuickBooks');
    execute 'reset role';
    select string_agg(x.documento_id || '=' || x.e, ' ' order by x.documento_id::bigint desc) || ' bandeja='
           || coalesce((select string_agg(b.documento_id, ',' order by b.documento_id::bigint desc) from puentes_bandeja b
                         where b.documento_id in ('-3200060', '-3200061', '-3200062', '-3200063')), '-')
      into v_obt
      from (select d.documento_id, d.estado || '/' || d.codigo as e from puente_documentos d
             where (d.tabla, d.documento_id) in (('recibos', '-3200060'), ('recibos', '-3200061'), ('recibos', '-3200062'),
                                                 ('trabajos_externos', '-3200063'))) x;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (53, 'fechado antes del corte y subido después: a la bandeja, y Edgar lo confirma', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 54. Una tarjeta y un proveedor que se marcan INACTIVOS frenan lo nuevo, no
--     lo que ya se les cargó: a un recibo contabilizado de cada uno se le
--     pone la foto (📷) y su deuda sigue en su cuenta (reverso + sustituto,
--     la misma cuenta); un recibo nuevo a la tarjeta inactiva espera en la
--     bandeja diciendo «inactiva» (no «no está dada de alta»).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_obt   text;
  v_esp   text := 'tarjeta=3/1:-245.37 cxp=3/1:-1288.10 nuevo=pendiente/tarjeta/inactiva';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (54, 'inactivos frenan lo nuevo, no la deuda que ya estaba', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200070, 'total', '245.37'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200071, 'total', '1288.10', 'metodo_pago', 'cuenta_proveedor'));
    update tarjetas set activa = false where ultimos4 = '9998';
    update proveedores set activo = false where id = (v_f->>'proveedor')::uuid;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set ruta = 'recibos/c3-pruebas/70-bis.jpg' where id = -3200070;
    update recibos set ruta = 'recibos/c3-pruebas/71-bis.jpg' where id = -3200071;
    execute 'reset role';
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200072, 'total', '20.00'));
    select format('tarjeta=%s:%s cxp=%s:%s nuevo=%s', pg_temp.c3_cuantos('recibos', '-3200070'),
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('recibos', '-3200070') and l.cuenta = '2100-9998'), '-'),
                  pg_temp.c3_cuantos('recibos', '-3200071'),
                  pg_temp.c3_saldo(fn_puente_cuenta_de('cxp'), 'recibos', '-3200071'),
                  coalesce((select d.estado || '/' || d.codigo || '/' || case when d.motivo like '%inactiva%' then 'inactiva' else 'otro' end
                              from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3200072'), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (54, 'inactivos frenan lo nuevo, no la deuda que ya estaba', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 55. Un ticket que ya está en la APERTURA (su deuda al 30-sep, partida
--     recibos/<id>) no vuelve a entrar por su puente cuando su fecha se
--     corrige al corte o después: espera en la bandeja (en_apertura) y la
--     partida debe lo que decía la apertura, no el doble. Y al revés (el
--     puente primero, la apertura después), el control partidas lo marca.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_corte date := fn_puente_corte();
  v_f     jsonb;
  v_ap    text;
  v_obt   text;
  v_esp   text := 'estado=pendiente/en_apertura partida=-500.00 propios=0/0 doble=false';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (55, 'lo que está en la apertura no entra dos veces', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- Subido el 2-oct con la fecha leída del 29-sep: es de septiembre y la
    -- apertura lo nombra (no_aplica). (Uno SUBIDO antes del corte es de
    -- antes del corte diga lo que diga la fecha: prueba 84.)
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200080, 'total', '500.00', 'fecha', (v_corte - 2)::text,
                                                 'creado', (v_corte + 1)::text || ' 17:00-04', 'metodo_pago', 'cuenta_proveedor'));
    v_ap := pg_temp.c3_apertura('recibos', '-3200080', fn_puente_cuenta_de('cxp'), 500.00, 'proveedor', v_f->>'proveedor');
    if v_ap is null then
      v_obt := 'omitida: no hay período de apertura';
      raise exception using errcode = 'MXT00';
    end if;
    -- La fecha estaba mal leída: la buena es la del corte.
    update recibos set fecha = v_desde where id = -3200080;
    -- Al revés: el puente lo contabiliza primero y la apertura lo nombra después.
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200081, 'total', '75.00', 'metodo_pago', 'cuenta_proveedor'));
    perform pg_temp.c3_apertura('recibos', '-3200081', fn_puente_cuenta_de('cxp'), 75.00, 'proveedor', v_f->>'proveedor');
    select format('estado=%s partida=%s propios=%s doble=%s',
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3200080'), '-'),
                  pg_temp.c3_saldo(fn_puente_cuenta_de('cxp'), 'recibos', '-3200080'),
                  pg_temp.c3_cuantos('recibos', '-3200080'),
                  coalesce((select v.ok::text from fn_puentes_verificar() v where v.control = 'partidas'), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (55, 'lo que está en la apertura no entra dos veces', v_esp, v_obt,
                               case when v_obt like 'omitida%' then null else v_obt = v_esp end);
end $$;

-- 56. La RETENCIÓN de una factura a un GC no entra entera a 1110: sin
--     retención dicha, y con la retención PACTADA en el estimado de su obra,
--     la factura espera en la bandeja (retencion); dicha, postea 1110 y 1120,
--     y su retención se cobra desde 1120. (3-dic-2026, C-F26: sin pacto ya
--     no espera, entra con 0 —la 140—; por eso aquí la obra lleva un estimado
--     de prueba con el 10 %, que se deshace con la prueba.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_antes text;
  v_obt   text;
  v_esp   text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (56, 'retención de un GC con retención pactada: espera a que se diga, y va a 1120', '-',
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_esp := format('antes=pendiente/retencion lineas=%s:9000.00:%s:-:-:facturas/-3200090 | %s:1000.00:%s:-:-:facturas/-3200090 | '
                    '%s:-10000.00:%s:-:-:- cobrada=0.00/0.00',
                    fn_puente_cuenta_de('cxc'), v_obra, fn_puente_cuenta_de('retencion_cxc'), v_obra, v_f->>'ingreso', v_obra);
    -- (C-F26) la retención pactada: un estimado de prueba de la obra con el
    -- 10 % (la app la guarda como fracción).
    insert into estimados (id, nombre, proyecto_id, retencion_pct, estado, escenario) overriding system value
    values (-3200091, 'c3-pruebas: estimado con retención', v_obra, 0.10, 'convertido', null);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista) overriding system value
    values (-3200090, v_obra, 'C3-2090', v_desde + 2, 10000.00, true);
    select d.estado || '/' || d.codigo into v_antes from puente_documentos d where d.tabla = 'facturas' and d.documento_id = '-3200090';
    update facturas set retencion = 1000.00 where id = -3200090;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '9000.00',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200090, 'monto', '9000.00'))));
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 6)::text, 'monto', '1000.00',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200090, 'monto', '1000.00', 'es_retencion', true))));
    execute 'reset role';
    select format('antes=%s lineas=%s cobrada=%s/%s', coalesce(v_antes, '-'),
                  pg_temp.c3_lineas(pg_temp.c3_vivo('facturas', '-3200090')),
                  pg_temp.c3_saldo(fn_puente_cuenta_de('cxc'), 'facturas', '-3200090'),
                  pg_temp.c3_saldo(fn_puente_cuenta_de('retencion_cxc'), 'facturas', '-3200090'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (56, 'retención de un GC con retención pactada: espera a que se diga, y va a 1120', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 57. El DEVENGO sigue a las horas aprobadas: si unas horas se pasan a otra
--     obra y se vuelven a aprobar, el control devengo lo marca y
--     fn_horas_devengar lo rehace (antes decía «sin_cambios» y el costo se
--     quedaba en la obra vieja).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_obra2  text;
  v_costo  numeric;
  v_ctl    text;
  v_r      jsonb;
  v_obt    text;
  v_esp    text;
begin
  select p.id into v_obra2 from proyectos p where p.id <> v_obra and nullif(btrim(p.tipo), '') is not null order by p.id limit 1;
  if v_dueno is null or v_equipo is null or v_obra is null or v_obra2 is null or v_desde is null or v_mes is null then
    insert into _pruebas values (57, 'devengo: si las horas cambian de obra, el control lo marca y se rehace', '-',
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, dos obras o mes abierto'), null);
    return;
  end if;
  begin
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00) on conflict (usuario_id) do nothing;
    select ce.costo_hora into v_costo from costos_equipo ce where ce.usuario_id = v_equipo;
    v_esp := format('antes=false accion=sustituido obra2=%s obra1=- despues=true', round(8 * v_costo, 2));
    insert into horas (id, fecha, usuario_id, proyecto_id, fase, horas, notas, co, llave_cliente) overriding system value
    values (-3200100, v_desde + 3, v_equipo, v_obra, 'rough', 8, 'c3-pruebas', 'C3-DEV', 'c3-horas-100');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_equipo, v_desde + 3, v_desde + 3,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 3 and v_desde + 3 and h.aprobado_el is null));
    perform fn_horas_devengar(v_mes);
    update horas set proyecto_id = v_obra2 where id = -3200100;
    perform fn_horas_aprobar(v_equipo, v_desde + 3, v_desde + 3,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 3 and v_desde + 3 and h.aprobado_el is null));
    execute 'reset role';
    select v.ok::text into v_ctl from fn_puentes_verificar() v where v.control = 'devengo';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r := fn_horas_devengar(v_mes);
    execute 'reset role';
    select format('antes=%s accion=%s obra2=%s obra1=%s despues=%s', coalesce(v_ctl, '-'), v_r->>'accion',
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.co = 'C3-DEV' and l.proyecto_id = v_obra2), '-'),
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.co = 'C3-DEV' and l.proyecto_id = v_obra), '-'),
                  coalesce((select v.ok::text from fn_puentes_verificar() v where v.control = 'devengo'), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (57, 'devengo: si las horas cambian de obra, el control lo marca y se rehace', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 58. Un trabajo externo «escrito libre» (sin ayudante de la nómina: lo
--     normal en un subcontrato) entra al costo de la obra, con un AVISO en
--     la bandeja (sin proveedor: su deuda no sale por proveedor ni en el
--     1099). Con su proveedor_id, la deuda queda a nombre del proveedor y el
--     aviso se va.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_f     jsonb;
  v_antes text;
  v_obt   text;
  v_esp   text := 'antes=aviso/sin_proveedor despues=fuera tercero=proveedor/suyo costo=2400.00';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (58, 'trabajo externo sin proveedor: aviso en la bandeja; con proveedor_id, a su nombre', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, horas, costo) overriding system value
    values (-3200110, v_obra, 'c3-pruebas: zanja a precio cerrado', v_desde + 4, 'ajuste', null, 2400.00);
    select b.estado || '/' || b.codigo into v_antes from puentes_bandeja b
     where b.tabla = 'trabajos_externos' and b.documento_id = '-3200110';
    update trabajos_externos set proveedor_id = (v_f->>'proveedor')::uuid where id = -3200110;
    select format('antes=%s despues=%s tercero=%s costo=%s', coalesce(v_antes, '-'),
                  coalesce((select b.estado || '/' || b.codigo from puentes_bandeja b
                             where b.tabla = 'trabajos_externos' and b.documento_id = '-3200110'), 'fuera'),
                  coalesce((select l.tercero_tipo || '/' || case when l.tercero_id = v_f->>'proveedor' then 'suyo' else 'otro' end
                              from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('trabajos_externos', '-3200110')
                               and l.cuenta = fn_puente_cuenta_de('cxp')), '-'),
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('trabajos_externos', '-3200110')
                               and l.cuenta = fn_puente_cuenta_de('subcontratos')), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (58, 'trabajo externo sin proveedor: aviso en la bandeja; con proveedor_id, a su nombre', v_esp, v_obt,
                               v_obt = v_esp);
end $$;

-- 59. Un cobro mal aplicado se ANULA y el bueno lleva el MISMO movimiento
--     del banco (el anulado lo conserva como rastro). Dos cobros VIGENTES con
--     el mismo movimiento, no (MX008, en español).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_r     jsonb;
  v_2     text;
  v_3     text;
  v_obt   text;
  v_esp   text := 'dos_vigentes=MX008 corregido=entró cobros=anulado/vigente';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (59, 'un cobro anulado deja su movimiento del banco al bueno', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200120, v_obra, 'C3-2120', v_desde + 2, 1000.00, 0),
           (-3200121, v_obra, 'C3-2121', v_desde + 2, 1000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '300.00', 'movimiento_id', 'c3-pruebas-mov-59',
             'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200120, 'monto', '300.00'))));
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '300.00', 'movimiento_id', 'c3-pruebas-mov-59',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200121, 'monto', '300.00'))));
      v_2 := 'entró';
    exception when others then
      v_2 := sqlstate;
    end;
    perform fn_cobro_anular((v_r->>'cobro')::uuid, 'c3: aplicado a la factura equivocada');
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '300.00', 'movimiento_id', 'c3-pruebas-mov-59',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200121, 'monto', '300.00'))));
      v_3 := 'entró';
    exception when others then
      v_3 := sqlstate;
    end;
    execute 'reset role';
    select format('dos_vigentes=%s corregido=%s cobros=%s', v_2, v_3, string_agg(c.estado, '/' order by c.estado))
      into v_obt
      from cobros c where c.movimiento_id = 'c3-pruebas-mov-59';
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (59, 'un cobro anulado deja su movimiento del banco al bueno', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 60. El devengo estándar no mete las horas de EDGAR: es el oficial de la
--     S-corp y cobra su salario por nómina (su parte de obra es 5001, del
--     journal). Sus horas aprobadas quedan fuera (oficial) y ninguna línea
--     del devengo es suya.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mes   text := nullif(current_setting('mx3.mes', true), '');
  v_ofi   int;
  v_obt   text;
  v_esp   text := 'oficial=si linea_de_edgar=0';
begin
  if v_dueno is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (60, 'devengo: las horas del dueño (oficial) no entran', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    insert into costos_equipo (usuario_id, costo_hora) values (v_dueno, 45.00) on conflict (usuario_id) do nothing;
    insert into horas (id, fecha, usuario_id, proyecto_id, fase, horas, notas, co, llave_cliente) overriding system value
    values (-3200130, v_desde + 3, v_dueno, v_obra, 'rough', 6, 'c3-pruebas', 'C3-OFI', 'c3-horas-130');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_dueno, v_desde + 3, v_desde + 3,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_dueno and h.fecha between v_desde + 3 and v_desde + 3 and h.aprobado_el is null));
    begin
      perform fn_horas_devengar(v_mes);
    exception when sqlstate 'MX008' then
      null;  -- sin otras horas en el mes: no hay devengo, y ninguna línea de Edgar
    end;
    execute 'reset role';
    -- El plan del devengo es del bloque B: en rojo no existe (y la prueba
    -- sigue y dice qué no pasó, sin fallar por una función que falta).
    if to_regprocedure('public.fn_puente_devengo_plan(text)') is not null then
      execute 'select coalesce((public.fn_puente_devengo_plan($1)->''fuera''->>''oficial'')::int, 0)' into v_ofi using v_mes;
    end if;
    select format('oficial=%s linea_de_edgar=%s',
                  case when coalesce(v_ofi, 0) >= 1 then 'si' else 'no' end,
                  (select count(*) from asiento_lineas l
                    where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.co = 'C3-OFI'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (60, 'devengo: las horas del dueño (oficial) no entran', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 61. Una factura que queda en NEGATIVO en el libro (su ingreso se reversó
--     —aquí con fn_reversar_interno desde el SQL Editor: la mano ya no
--     reversa el asiento de un puente— y tenía un cobro aplicado) no dice
--     «cuadra»: facturas_cobro lo avisa y el control partidas de
--     fn_puentes_verificar se pone en rojo.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'saldo=-400.00 aviso=en_negativo partidas=false';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (61, 'una factura en negativo no cuadra: aviso y control partidas', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200140, v_obra, 'C3-2140', v_desde + 2, 1000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '400.00',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200140, 'monto', '400.00'))));
    execute 'reset role';
    perform fn_reversar_interno((select f.contabilizado_en from facturas f where f.id = -3200140), 'c3: lo rehago', 'reverso',
                                '{"funcion": "c3-pruebas"}'::jsonb);
    select format('saldo=%s aviso=%s partidas=%s', fc.saldo_libro,
                  case when fc.aviso like 'en negativo en el libro%' then 'en_negativo' else fc.aviso end,
                  coalesce((select v.ok::text from fn_puentes_verificar() v where v.control = 'partidas'), '-'))
      into v_obt
      from facturas_cobro fc where fc.id = -3200140;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (61, 'una factura en negativo no cuadra: aviso y control partidas', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 62. Lo cobrado ANTES de la fecha de la factura no se le aplica (al cierre
--     de ese mes la cuenta por cobrar enseñaría una factura que aún no
--     existía): MX002, se deja de anticipo. Un anticipo tampoco se aplica
--     antes de la factura (MX002); desde su fecha, sí.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_ant   jsonb;
  v_a     text;
  v_b     text;
  v_c     text;
  v_obt   text;
  v_esp   text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (62, 'un cobro no se aplica a una factura posterior; el anticipo, desde su fecha', '-',
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  v_esp := format('cobro=MX002 anticipo_antes=MX002 anticipo_despues=%s', v_desde + 20);
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200150, v_obra, 'C3-2150', v_desde + 20, 800.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 10)::text, 'monto', '800.00',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200150, 'monto', '800.00'))));
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
    end;
    v_ant := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 10)::text, 'monto', '800.00',
               'aplicaciones', jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '800.00'))));
    begin
      perform fn_anticipo_aplicar((v_ant->>'cobro')::uuid, -3200150, '800.00', v_desde + 15);
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    begin
      v_c := fn_anticipo_aplicar((v_ant->>'cobro')::uuid, -3200150, '800.00', v_desde + 20)->>'fecha_contable';
    exception when others then
      v_c := sqlstate;
    end;
    execute 'reset role';
    v_obt := format('cobro=%s anticipo_antes=%s anticipo_despues=%s', v_a, v_b, coalesce(v_c, '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (62, 'un cobro no se aplica a una factura posterior; el anticipo, desde su fecha', v_esp, v_obt,
                               v_obt = v_esp);
end $$;

-- 63. Cada cuenta en su CLASE: un cobro no entra a la depreciación acumulada
--     ni a la cuenta del accionista (solo a un banco, 10xx); una forma de
--     pago «banco» no sale de la bodega; la cuenta por cobrar de los puentes
--     no puede ser un costo, ni la de por pagar un banco (MX004).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_activo text;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_obt    text;
  v_esp    text := 'cobro_no_banco=MX004 banco_no_banco=MX004 cxc_costo=MX004 cxp_banco=MX004';
begin
  -- Una cuenta de activo sin obra que NO es un banco (la depreciación
  -- acumulada, la bodega, la del accionista…).
  select c.codigo into v_activo from cuentas c
   where c.tipo = 'activo' and left(c.codigo, 2) <> '10' and c.regla_obra = 'prohibida' and c.activa and c.imputable
   order by (c.codigo = '1590') desc, c.codigo limit 1;
  if v_dueno is null or v_obra is null or v_desde is null or v_activo is null then
    insert into _pruebas values (63, 'cada cuenta de los puentes y del cobro es de su clase', v_esp,
                                 'omitida: falta dueño, obra, mes abierto o una cuenta de activo que no es banco', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200160, v_obra, 'C3-2160', v_desde + 2, 500.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '100.00', 'cuenta', v_activo,
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200160, 'monto', '100.00'))));
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
    end;
    begin
      perform fn_mapeo_metodo_pago('c3 pruebas banco raro', 'banco', v_activo);
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    begin
      perform fn_puentes_cuenta('cxc', current_setting('mx3.material'));
      v_c := 'entró';
    exception when others then
      v_c := sqlstate;
    end;
    begin
      perform fn_puentes_cuenta('cxp', current_setting('mx3.banco'));
      v_d := 'entró';
    exception when others then
      v_d := sqlstate;
    end;
    execute 'reset role';
    v_obt := format('cobro_no_banco=%s banco_no_banco=%s cxc_costo=%s cxp_banco=%s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (63, 'cada cuenta de los puentes y del cobro es de su clase', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 64. El BURDEN (5010-5019) también se vigila, como lo dice c1: un 5010 por
--     obra pagado desde el banco, o un 5015 (impuestos patronales) pagado
--     directo, se marcan en el control mano_de_obra; la amortización de la
--     prima de WC (5015 contra 1410) y el reparto a la obra (5010 contra
--     5015) no.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_n     text[] := '{}';
  v_mal   jsonb;
  v_obt   text;
  v_esp   text := 'obra_desde_banco=marcado real_desde_banco=marcado amortizacion_wc=no reparto=no';
begin
  if v_dueno is null or v_obra is null or v_desde is null
     or (select count(*) from cuentas c where c.codigo in ('5010', '5015', '1410') and c.activa and c.imputable) < 3 then
    insert into _pruebas values (64, 'el control de mano de obra vigila también el burden (5010-5019)', v_esp,
                                 'omitida: falta dueño, obra, mes abierto o las cuentas 5010, 5015 y 1410', null);
    return;
  end if;
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_n := v_n || (fn_postear(jsonb_build_object('fecha', (v_desde + 5)::text, 'descripcion', 'c3-pruebas: burden a ojo',
                     'lineas', jsonb_build_array(jsonb_build_object('cuenta', '5010', 'monto', '900.00', 'proyecto_id', v_obra),
                                                 jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-900.00'))))->>'numero');
    v_n := v_n || (fn_postear(jsonb_build_object('fecha', (v_desde + 5)::text, 'descripcion', 'c3-pruebas: impuestos patronales',
                     'lineas', jsonb_build_array(jsonb_build_object('cuenta', '5015', 'monto', '350.00'),
                                                 jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-350.00'))))->>'numero');
    v_n := v_n || (fn_postear(jsonb_build_object('fecha', (v_desde + 5)::text, 'descripcion', 'c3-pruebas: amortización de WC',
                     'lineas', jsonb_build_array(jsonb_build_object('cuenta', '5015', 'monto', '120.00'),
                                                 jsonb_build_object('cuenta', '1410', 'monto', '-120.00'))))->>'numero');
    v_n := v_n || (fn_postear(jsonb_build_object('fecha', (v_desde + 5)::text, 'descripcion', 'c3-pruebas: reparto del burden',
                     'lineas', jsonb_build_array(jsonb_build_object('cuenta', '5010', 'monto', '120.00', 'proyecto_id', v_obra),
                                                 jsonb_build_object('cuenta', '5015', 'monto', '-120.00'))))->>'numero');
    execute 'reset role';
    select v.detalle->'asientos' into v_mal from fn_puentes_verificar() v where v.control = 'mano_de_obra';
    v_obt := format('obra_desde_banco=%s real_desde_banco=%s amortizacion_wc=%s reparto=%s',
                    case when coalesce(v_mal ? v_n[1], false) then 'marcado' else 'no' end,
                    case when coalesce(v_mal ? v_n[2], false) then 'marcado' else 'no' end,
                    case when coalesce(v_mal ? v_n[3], false) then 'marcado' else 'no' end,
                    case when coalesce(v_mal ? v_n[4], false) then 'marcado' else 'no' end);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (64, 'el control de mano de obra vigila también el burden (5010-5019)', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 65. El MISMO cobro mandado dos veces (un doble toque, un reintento tras un
--     corte de red) entra UNA vez: con su llave_cliente, la segunda devuelve
--     el que ya estaba; con la misma llave y otros datos, MX008. Igual un
--     anticipo (sin factura que lo frene por saldo).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_1     jsonb;
  v_2     jsonb;
  v_3     text;
  v_a1    jsonb;
  v_a2    jsonb;
  v_obt   text;
  v_esp   text := 'segunda=true/mismo otra=MX008 anticipo=true/mismo cobros=2';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (65, 'el mismo cobro dos veces entra una (llave_cliente)', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200170, v_obra, 'C3-2170', v_desde + 2, 2000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_1 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '1000.00', 'medio', 'cheque',
             'referencia', '5521', 'llave_cliente', 'c3-pruebas-llave-65a',
             'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200170, 'monto', '1000.00'))));
    v_2 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '1000.00', 'medio', 'cheque',
             'referencia', '5521', 'llave_cliente', 'c3-pruebas-llave-65a',
             'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200170, 'monto', '1000.00'))));
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '900.00', 'llave_cliente', 'c3-pruebas-llave-65a',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3200170, 'monto', '900.00'))));
      v_3 := 'entró';
    exception when others then
      v_3 := sqlstate;
    end;
    v_a1 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 6)::text, 'monto', '2500.00', 'llave_cliente', 'c3-pruebas-llave-65b',
              'aplicaciones', jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '2500.00'))));
    v_a2 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 6)::text, 'monto', '2500.00', 'llave_cliente', 'c3-pruebas-llave-65b',
              'aplicaciones', jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '2500.00'))));
    execute 'reset role';
    select format('segunda=%s/%s otra=%s anticipo=%s/%s cobros=%s', coalesce(v_2->>'ya_estaba', '-'),
                  case when v_2->>'cobro' = v_1->>'cobro' then 'mismo' else 'otro' end, v_3,
                  coalesce(v_a2->>'ya_estaba', '-'), case when v_a2->>'cobro' = v_a1->>'cobro' then 'mismo' else 'otro' end,
                  (select count(*) from cobros c where c.llave_cliente in ('c3-pruebas-llave-65a', 'c3-pruebas-llave-65b')))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (65, 'el mismo cobro dos veces entra una (llave_cliente)', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 66. Los últimos 4 de la tarjeta como los imprime el ticket («*9998»,
--     «XXXX9998») casan con la tarjeta; unos que no traen 4 dígitos («*98»)
--     esperan diciendo qué corregir, sin proponer un alta que la tabla
--     rechaza; y fn_tarjeta_alta acepta «XXXX9997».
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_alta  text;
  v_obt   text;
  v_esp   text := '-3200180=contabilizado -3200181=contabilizado -3200182=pendiente/tarjeta/corrige alta=9997';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (66, 'últimos 4 con adornos: casan con la tarjeta', v_esp, 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200180, 'total', '23.00', 'ultimos4', '*9998'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200181, 'total', '24.00', 'ultimos4', 'XXXX9998'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200182, 'total', '25.00', 'ultimos4', '*98'));
    insert into cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
    values ('2100-9997', 'c3-pruebas: otra tarjeta', 'c3 test card 2', 'pasivo', 'haber', true, 'prohibida', 'prohibida')
    on conflict (codigo) do nothing;
    v_alta := fn_tarjeta_alta('XXXX9997', '2100-9997', 'c3-pruebas: otra')->>'ultimos4';
    select string_agg(d.documento_id || '=' || d.estado
                      || case when d.estado = 'pendiente'
                              then '/' || d.codigo || '/' || case when d.motivo like '%fn_tarjeta_alta%' then 'propone_alta' else 'corrige' end
                              else '' end, ' ' order by d.documento_id::bigint desc) || ' alta=' || coalesce(v_alta, '-')
      into v_obt
      from puente_documentos d
     where d.tabla = 'recibos' and d.documento_id in ('-3200180', '-3200181', '-3200182');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (66, 'últimos 4 con adornos: casan con la tarjeta', v_esp, coalesce(v_obt, '-'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 67. Si Edgar retira todas las aprobaciones de un mes con devengo, volver a
--     devengar lo DESHACE (reverso en su fecha, que anula su reverso del día
--     1): el mes queda en cero, no con un devengo sin horas detrás.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_r      jsonb;
  v_obt    text;
  v_esp    text := 'accion=reversado mes=0.00/0.00 estado=no_aplica/sin_horas';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (67, 'devengo: sin horas aprobadas, se deshace', v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra o mes abierto'), null);
    return;
  end if;
  begin
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00) on conflict (usuario_id) do nothing;
    insert into horas (id, fecha, usuario_id, proyecto_id, fase, horas, notas, llave_cliente) overriding system value
    values (-3200190, v_desde + 3, v_equipo, v_obra, 'rough', 8, 'c3-pruebas', 'c3-horas-190');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_equipo, v_desde + 3, v_desde + 3,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 3 and v_desde + 3 and h.aprobado_el is null));
    perform fn_horas_devengar(v_mes);
    -- Se retiran TODAS las aprobaciones del mes (solo aquí adentro).
    update horas set aprobado_por = null, aprobado_el = null
     where fecha between (select p.desde from periodos p where p.periodo = v_mes) and (select p.hasta from periodos p where p.periodo = v_mes)
       and aprobado_el is not null;
    v_r := fn_horas_devengar(v_mes);
    execute 'reset role';
    select format('accion=%s mes=%s/%s estado=%s', v_r->>'accion',
                  coalesce(sum(l.monto) filter (where l.cuenta = fn_puente_cuenta_de('mano_obra')), 0),
                  coalesce(sum(l.monto) filter (where l.cuenta = fn_puente_cuenta_de('sueldos_devengados')), 0),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'horas_devengo' and d.documento_id = v_mes), '-'))
      into v_obt
      from asiento_lineas l join asientos a on a.id = l.asiento_id
     where a.periodo = v_mes and a.origen_tabla = 'horas_devengo';
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (67, 'devengo: sin horas aprobadas, se deshace', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 68. Una factura SIN FECHA que se anula (nunca entró al libro) sale de la
--     bandeja: queda no_aplica, no pendiente pidiendo una fecha que ya no
--     importa.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_obt   text;
  v_esp   text := 'antes=pendiente/sin_fecha despues=no_aplica/anulada en_bandeja=0';
  v_antes text;
begin
  if v_dueno is null or v_obra is null then
    insert into _pruebas values (68, 'una factura sin fecha anulada sale de la bandeja', v_esp, 'omitida: falta dueño u obra', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3200200, v_obra, 'C3-2200', null, 900.00, 0);
    select d.estado || '/' || d.codigo into v_antes from puente_documentos d where d.tabla = 'facturas' and d.documento_id = '-3200200';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_factura_anular(-3200200, 'c3: se emitió por error');
    execute 'reset role';
    select format('antes=%s despues=%s en_bandeja=%s', coalesce(v_antes, '-'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3200200'), '-'),
                  (select count(*) from puentes_bandeja b where b.tabla = 'facturas' and b.documento_id = '-3200200'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (68, 'una factura sin fecha anulada sale de la bandeja', v_esp, v_obt, v_obt = v_esp);
end $$;

-- 69. El equipo no escribe por las VISTAS de la app (recibos_equipo corre con
--     los permisos de su dueño y se saltaba la RLS): ni editar un recibo, ni
--     borrarlo, ni meter uno a nombre de otro sin sesión (anon). Y aunque
--     alguien le vuelva a dar escritura a la vista, la guarda del recibo lo
--     para igual (42501) y el control vistas se pone en rojo.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_f      text;
  v_ctl    text;
  v_obt    text;
  v_esp    text := 'editar=42501 borrar=42501 anon=42501 con_escritura=42501/42501/42501 control=false asientos=1/0';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or to_regclass('public.recibos_equipo') is null then
    insert into _pruebas values (69, 'el equipo no escribe recibos por recibos_equipo', v_esp,
                                 'omitida: falta dueño, alguien del equipo, obra, mes abierto o la vista recibos_equipo', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3200210, 'total', '140.00'));
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update recibos_equipo set estado = 'anulado' where id = -3200210;
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
    end;
    begin
      delete from recibos_equipo where id = -3200210;
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
    execute 'set local role anon';
    begin
      insert into recibos_equipo (id, proyecto_id, ruta, estado, autor_id) overriding system value
      values (-3200211, v_obra, 'recibos/c3-pruebas/anon.jpg', 'por_leer', v_dueno);
      v_c := 'entró';
    exception when others then
      v_c := sqlstate;
    end;
    execute 'reset role';
    -- Alguien le vuelve a dar escritura a la vista (solo aquí adentro).
    grant insert, update, delete on public.recibos_equipo to anon, authenticated;
    select v.ok::text into v_ctl from fn_puentes_verificar() v where v.control = 'vistas';
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update recibos_equipo set estado = 'anulado' where id = -3200210;
      v_d := 'entró';
    exception when others then
      v_d := sqlstate;
    end;
    begin
      delete from recibos_equipo where id = -3200210;
      v_e := 'entró';
    exception when others then
      v_e := sqlstate;
    end;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
    execute 'set local role anon';
    begin
      insert into recibos_equipo (id, proyecto_id, ruta, estado, autor_id) overriding system value
      values (-3200211, v_obra, 'recibos/c3-pruebas/anon.jpg', 'por_leer', v_dueno);
      v_f := 'entró';
    exception when others then
      v_f := sqlstate;
    end;
    execute 'reset role';
    v_obt := format('editar=%s borrar=%s anon=%s con_escritura=%s/%s/%s control=%s asientos=%s', v_a, v_b, v_c, v_d, v_e, v_f,
                    coalesce(v_ctl, '-'), pg_temp.c3_cuantos('recibos', '-3200210'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (69, 'el equipo no escribe recibos por recibos_equipo', v_esp, v_obt, v_obt = v_esp);
end $$;

-- =====================================================================
-- Ronda 4: lo que la verificación encontró (cada prueba habría fallado
-- antes de su arreglo)
-- =====================================================================

-- 70. Un recibo leído SIN forma de pago (el total tecleado con ✎, o una
--     compra anotada a mano): si su proveedor tiene términos (una cuenta
--     abierta con él), va a su cuenta, y la procedencia dice que se derivó
--     de proveedores.terminos; si no, espera con el SQL exacto para
--     escribirla. Y uno por leer no invita a terminar la lectura con ✎: dice
--     que así queda sin forma de pago. Antes la bandeja mandaba al ✎, y
--     después pedía una forma de pago que la app no tiene dónde escribir.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text;
begin
  v_esp := format('con_terminos=contabilizado:%s:proveedor:proveedores.terminos sin_terminos=pendiente/metodo_pago da_el_sql=t '
                  'por_leer=espera/por_leer avisa=t', fn_puente_cuenta_de('cxp'));
  if v_obra is null or v_desde is null then
    insert into _pruebas values (70, 'sin forma de pago: a la cuenta del proveedor con términos, o espera con el SQL', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300001, 'total', '88.00', 'metodo_pago', null, 'ultimos4', null,
                                                 'proveedor', 'C3 Pruebas Supply Inc'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300002, 'total', '19.99', 'metodo_pago', null, 'ultimos4', null,
                                                 'proveedor', 'c3 pruebas sin cuenta'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300003, 'total', '50.00', 'estado', 'por_leer', 'metodo_pago', null,
                                                 'ultimos4', null));
    select format('con_terminos=%s:%s:%s:%s sin_terminos=%s da_el_sql=%s por_leer=%s avisa=%s',
                  coalesce((select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300001'), '-'),
                  coalesce((select l.cuenta from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('recibos', '-3300001') and l.monto < 0), '-'),
                  coalesce((select l.tercero_tipo from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('recibos', '-3300001') and l.monto < 0), '-'),
                  coalesce((select a.procedencia->'reglas'->'metodo_pago'->>'derivada_de' from asientos a
                             where a.id = pg_temp.c3_vivo('recibos', '-3300001')), '-'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3300002'), '-'),
                  coalesce((select d.motivo like '%update recibos set metodo_pago = %where id = -3300002;%' from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3300002'), false),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3300003'), '-'),
                  coalesce((select d.motivo like '%queda sin forma de pago%' from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3300003'), false))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (70, 'sin forma de pago: a la cuenta del proveedor con términos, o espera con el SQL', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 71. Un recibo REPETIDO sin obra (gasolina) que ya entró al libro: el 🗑
--     dice que se anula con fn_recibo_anular (lo único que lo saca de «📥
--     Por completar», que solo suelta un anulado o uno con obra). Si antes
--     se le puso el total en 0, el 🗑 ya no dice «no hace falta hacer más»:
--     dice que se anule para quitarlo de las listas. Anulado, sale de la
--     lista.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_b1    text;
  v_m1    text;
  v_tc    text;
  v_b2    text;
  v_m2    text;
  v_obt   text;
  v_esp   text := 'borrar=MX003/anular total_cero=no_aplica/total_cero borrar_otra_vez=MX003/anular/sin_no_hace_falta '
                  'anular=anulado por_completar=f';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (71, 'un repetido sin obra sale de «Por completar» anulándolo, y el 🗑 lo dice', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300010, 'total', '45.00', 'categoria', 'combustible',
                                                 'proyecto_id', null));
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      delete from recibos where id = -3300010;
      v_b1 := 'entró';
    exception when others then
      v_b1 := sqlstate;
      v_m1 := sqlerrm;
    end;
    -- Lo que decía el mensaje de antes: el total en 0 con ✎.
    update recibos set total = 0, estado = 'leido' where id = -3300010;
    v_tc := (select d.estado || '/' || d.codigo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300010');
    begin
      delete from recibos where id = -3300010;
      v_b2 := 'entró';
    exception when others then
      v_b2 := sqlstate;
      v_m2 := sqlerrm;
    end;
    perform fn_recibo_anular(-3300010, 'c3: se subió dos veces');
    execute 'reset role';
    select format('borrar=%s total_cero=%s borrar_otra_vez=%s anular=%s por_completar=%s',
                  v_b1 || case when v_m1 like '%fn_recibo_anular(-3300010,%' then '/anular' else '' end,
                  coalesce(v_tc, '-'),
                  v_b2 || case when v_m2 like '%fn_recibo_anular(-3300010,%' then '/anular' else '' end
                       || case when v_m2 not like '%no hace falta hacer más%' then '/sin_no_hace_falta' else '' end,
                  r.estado,
                  -- La lista de la app (pintarMateriales): no anulado, y sin foto o sin obra.
                  (r.estado is distinct from 'anulado' and (r.estado = 'sin_foto' or r.proyecto_id is null)))
      into v_obt
      from recibos r
     where r.id = -3300010;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (71, 'un repetido sin obra sale de «Por completar» anulándolo, y el 🗑 lo dice', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 72. La fecha de un recibo y de un trabajo externo contabilizados se
--     corrige de diciembre a enero, con los dos meses abiertos (un ticket
--     del 2 de enero leído como del 30 de diciembre): el reverso va en
--     diciembre y el asiento nuevo es NORMAL en enero, porque el papel ya es
--     de enero (el puente lo deja en procedencia.fecha_documento y c2 lo
--     mira). Antes: MX007 para siempre, y el arreglo a mano lo sacaba de los
--     dos años. Con el reloj fingido.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_dicd  date;
  v_ened  date;
  v_obt   text;
  v_esp   text;
begin
  if v_desde is not null then
    select p.desde into v_dicd from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde = make_date(extract(year from v_desde)::int, 12, 1);
    select p.desde into v_ened from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde = make_date(extract(year from v_desde)::int + 1, 1, 1);
  end if;
  v_esp := format('recibos: reverso=%1$s/normal nuevo=%3$s/normal/sustituye estado=contabilizado | '
                  'trabajos_externos: reverso=%2$s/normal nuevo=%3$s/normal/sustituye estado=contabilizado reversos=t',
                  v_dicd + 29, v_dicd + 30, v_ened + 1);
  if v_obra is null or v_dicd is null or v_ened is null then
    insert into _pruebas values (72, 'de diciembre a enero, con diciembre abierto: reverso en diciembre y asiento normal en enero',
                                 v_esp, 'omitida: falta obra, o el diciembre y el enero abiertos', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_fingir_hoy(v_ened + 3);   -- «hoy» es el 4 de enero; diciembre y enero, abiertos
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300020, 'total', '100.00', 'fecha', (v_dicd + 29)::text,
                                                 'creado', (v_ened + 2)::text || ' 10:00-05'));
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, costo, externo_id) overriding system value
    values (-3300021, v_obra, 'c3-pruebas zanja subcontratada', v_dicd + 30, 'ajuste', 500.00, -3900001);
    update recibos set fecha = v_ened + 1 where id = -3300020;
    update trabajos_externos set fecha = v_ened + 1 where id = -3300021;
    select string_agg(format('%s: reverso=%s nuevo=%s estado=%s', t.tabla,
                             coalesce((select r.fecha_contable || '/' || r.tipo || coalesce('/' || r.afecta_periodo, '')
                                         from asientos r where r.reversa_a = o.id and r.camino = 'reverso'), '-'),
                             coalesce((select s.fecha_contable || '/' || s.tipo
                                              || case when s.sustituye_a = o.id then '/sustituye' else '' end
                                         from asientos s where s.id = pg_temp.c3_vivo(t.tabla, t.id)), '-'),
                             coalesce((select d.estado || coalesce('/' || d.codigo, '') from puente_documentos d
                                        where d.tabla = t.tabla and d.documento_id = t.id), '-')), ' | ' order by t.tabla)
           || ' reversos=' || coalesce((select case when v.ok then 't' else 'f' end from fn_verificar_cadena() v
                                        where v.control = 'reversos'), '-')
      into v_obt
      from (values ('recibos', '-3300020'), ('trabajos_externos', '-3300021')) t(tabla, id)
      left join lateral (select a.id from asientos a
                          where a.origen_tabla = t.tabla and a.origen_id = t.id and a.camino = 'puente'
                          order by a.cadena_pos limit 1) o on true;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (72, 'de diciembre a enero, con diciembre abierto: reverso en diciembre y asiento normal en enero',
                               v_esp, coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 73. Lo mismo con diciembre ya CERRADO: el reverso va al primer día de
--     enero como ajuste de diciembre (c2: el reverso de un ejercicio
--     anterior), y el asiento nuevo, normal en enero (el papel es de
--     enero). Nada queda en error, y los dos años dicen lo que es de cada
--     uno. Con el reloj fingido.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_dic   text;
  v_dicd  date;
  v_ened  date;
  v_obt   text;
  v_esp   text;
begin
  if v_desde is not null then
    select p.periodo, p.desde into v_dic, v_dicd from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde = make_date(extract(year from v_desde)::int, 12, 1);
    select p.desde into v_ened from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde = make_date(extract(year from v_desde)::int + 1, 1, 1);
  end if;
  v_esp := format('recibos: reverso=%1$s/ajuste_cpa/%2$s nuevo=%3$s/normal/sustituye estado=contabilizado | '
                  'trabajos_externos: reverso=%1$s/ajuste_cpa/%2$s nuevo=%3$s/normal/sustituye estado=contabilizado reversos=t',
                  v_ened, v_dic, v_ened + 1);
  if v_obra is null or v_dic is null or v_ened is null then
    insert into _pruebas values (73, 'de diciembre (cerrado) a enero: reverso como ajuste de diciembre y asiento normal en enero',
                                 v_esp, 'omitida: falta obra, o el diciembre y el enero abiertos', null);
    return;
  end if;
  begin
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_fingir_hoy(v_ened + 3);   -- «hoy» es el 4 de enero
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300030, 'total', '100.00', 'fecha', (v_dicd + 29)::text,
                                                 'creado', (v_ened + 2)::text || ' 10:00-05'));
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, costo, externo_id) overriding system value
    values (-3300031, v_obra, 'c3-pruebas zanja subcontratada', v_dicd + 30, 'ajuste', 500.00, -3900001);
    perform pg_temp.c3_cerrar_hasta(v_dic);   -- diciembre, cerrado
    update recibos set fecha = v_ened + 1 where id = -3300030;
    update trabajos_externos set fecha = v_ened + 1 where id = -3300031;
    select string_agg(format('%s: reverso=%s nuevo=%s estado=%s', t.tabla,
                             coalesce((select r.fecha_contable || '/' || r.tipo || coalesce('/' || r.afecta_periodo, '')
                                         from asientos r where r.reversa_a = o.id and r.camino = 'reverso'), '-'),
                             coalesce((select s.fecha_contable || '/' || s.tipo
                                              || case when s.sustituye_a = o.id then '/sustituye' else '' end
                                         from asientos s where s.id = pg_temp.c3_vivo(t.tabla, t.id)), '-'),
                             coalesce((select d.estado || coalesce('/' || d.codigo, '') from puente_documentos d
                                        where d.tabla = t.tabla and d.documento_id = t.id), '-')), ' | ' order by t.tabla)
           || ' reversos=' || coalesce((select case when v.ok then 't' else 'f' end from fn_verificar_cadena() v
                                        where v.control = 'reversos'), '-')
      into v_obt
      from (values ('recibos', '-3300030'), ('trabajos_externos', '-3300031')) t(tabla, id)
      left join lateral (select a.id from asientos a
                          where a.origen_tabla = t.tabla and a.origen_id = t.id and a.camino = 'puente'
                          order by a.cadena_pos limit 1) o on true;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (73, 'de diciembre (cerrado) a enero: reverso como ajuste de diciembre y asiento normal en enero',
                               v_esp, coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 74. El devengo ESTÁNDAR no cuenta dos veces lo que la nómina ya pagó. Un
--     devengo hecho antes de que llegue un journal de nómina QUE NO DICE QUÉ
--     HORAS PAGÓ (el del proveedor anterior, registrado a mano: origen
--     nomina_proveedor) sale en rojo en cuanto el journal llega (control
--     devengo), y volver a devengar lo deshace; con ese journal en el mes,
--     devengar se niega (MX008). El 5000 del mes queda en lo que pagó el
--     journal, no el doble. Antes: 5000 doble y 2210 con sueldos ya pagados,
--     con los controles en verde. (Con la nómina de c15, que sí dice qué
--     horas pagó, el mes se devenga por lo que queda sin pagar: de la 121 a
--     la 125.)
--     (13-nov-2026) VALE CON UNA NÓMINA DE VERDAD EN EL LIBRO: mide SUS
--     líneas (el 5000 de su obra con su CO, C3-NOM: el journal de la prueba
--     lo lleva también), no todo el 5000 de la obra. Antes, con una nómina
--     de verdad en el mes siguiente que cargaba esa obra, esperaba
--     «siguiente=0.00» y salía «siguiente=992.31». Y donde el mes ya trae su
--     devengo de verdad, el primero es «sustituido».
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_r1     jsonb;
  v_c1     text;
  v_r2     jsonb;
  v_c2     text;
  v_r3     text;
  v_obt    text;
  v_esp    text;
begin
  v_esp := format('primero=%s control=f/convive deshacer=reversado control=t otra_vez=MX008/nomina mes=240.00 siguiente=0.00',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (74, 'el devengo estándar no cuenta dos veces lo que la nómina ya pagó', v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  begin
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, co) overriding system value
    values (-3300040, v_desde + 11, v_equipo, v_obra, 8.0, 'c3-pruebas', 'C3-NOM');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_equipo, v_desde + 11, v_desde + 11,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 11 and v_desde + 11 and h.aprobado_el is null));
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    -- El journal de nómina de esas horas que no dice cuáles pagó: el del
    -- proveedor anterior, registrado a mano (como lo deja fn_banco_nomina).
    perform fn_postear_interno(jsonb_build_object(
      'camino', 'puente', 'fecha', to_char(v_desde + 14, 'YYYY-MM-DD'), 'origen_tabla', 'nomina_proveedor',
      'origen_id', 'c3-pruebas-74', 'descripcion', 'c3-pruebas: nómina de la semana (journal del proveedor, se deshace)',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', v_mo, 'monto', '240.00', 'proyecto_id', v_obra, 'co', 'C3-NOM'),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-240.00'))));
    select case when c.ok then 't' else 'f' end
           || case when c.detalle::text like '%convive con el journal de nómina%' then '/convive' else '' end
      into v_c1
      from fn_puentes_verificar() c where c.control = 'devengo';
    execute 'set local role authenticated';
    v_r2 := fn_horas_devengar(v_mes);
    execute 'reset role';
    select case when c.ok then 't' else 'f' end into v_c2 from fn_puentes_verificar() c where c.control = 'devengo';
    execute 'set local role authenticated';
    begin
      perform fn_horas_devengar(v_mes);
      v_r3 := 'entró';
    exception when others then
      v_r3 := sqlstate || case when sqlerrm like '%journal de nómina%' then '/nomina' else '' end;
    end;
    execute 'reset role';
    -- (Sus líneas: el 5000 de su obra con su CO, en el mes y en el siguiente.)
    v_obt := format('primero=%s control=%s deshacer=%s control=%s otra_vez=%s mes=%s siguiente=%s',
                    v_r1->>'accion', v_c1, v_r2->>'accion', v_c2, v_r3,
                    (select coalesce(sum(l.monto), 0) from asiento_lineas l join asientos a on a.id = l.asiento_id
                      where a.periodo = v_mes and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-NOM'),
                    (select coalesce(sum(l.monto), 0) from asiento_lineas l join asientos a on a.id = l.asiento_id
                      where a.periodo = v_sig and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-NOM'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (74, 'el devengo estándar no cuenta dos veces lo que la nómina ya pagó', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 75. Anular una factura cuya retención se reclasificó a mano contra su
--     partida (Dr 1120 / Cr 1110, como piden la guarda y fn_cobro_registrar):
--     la nota de crédito salda la partida COMO ESTÁ HOY, cuenta por cuenta
--     (1110 y 1120 en cero). Si otro asiento movió la partida contra otra
--     cuenta (un castigo a incobrables), la nota no lo deshace: MX008, y el
--     mensaje nombra ese asiento. Y una anulada con saldo en una cuenta y lo
--     contrario en la otra (suma cero) no «cuadra»: el control partidas y
--     facturas_cobro la ven, cuenta por cuenta.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cxc   text := fn_puente_cuenta_de('cxc');
  v_ret   text := fn_puente_cuenta_de('retencion_cxc');
  v_anio  int;
  v_nc    text;
  v_cas   text;
  v_r     jsonb;
  v_c     text;
  v_m     text;
  v_uno   text;
  v_obt   text;
  v_esp   text;
begin
  if v_desde is not null then
    v_anio := extract(year from v_desde + 6)::int;
    v_nc := format('NC-%s-%s', v_anio,
                   lpad((coalesce((select c.ultimo from contadores c where c.serie = 'notas_credito-' || v_anio), 0) + 1)::text, 4, '0'));
  end if;
  v_esp := format('nota=%s saldos=0.00/0.00 aviso=anulada partidas=t castigo=MX008/nombra reclasificada_despues=f/con_saldo', v_nc);
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (75, 'la nota de crédito salda la partida como está hoy, cuenta por cuenta', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3300050, v_obra, 'C3-3350', v_desde + 2, 8000.00, 0),
           (-3300051, v_obra, 'C3-3351', v_desde + 2, 5000.00, 0);
    perform fn_postear(jsonb_build_object('fecha', to_char(v_desde + 5, 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: reclasifico la retención de la C3-3350 (se deshace)',
      'lineas', jsonb_build_array(
        jsonb_build_object('cuenta', v_ret, 'monto', '800.00', 'proyecto_id', v_obra, 'partida_tabla', 'facturas', 'partida_id', '-3300050'),
        jsonb_build_object('cuenta', v_cxc, 'monto', '-800.00', 'proyecto_id', v_obra, 'partida_tabla', 'facturas', 'partida_id', '-3300050'))));
    v_cas := fn_postear(jsonb_build_object('fecha', to_char(v_desde + 5, 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: castigo parcial de la C3-3351 (se deshace)',
      'lineas', jsonb_build_array(
        jsonb_build_object('cuenta', '6980', 'monto', '500.00'),
        jsonb_build_object('cuenta', v_cxc, 'monto', '-500.00', 'proyecto_id', v_obra, 'partida_tabla', 'facturas', 'partida_id', '-3300051'))))->>'numero';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r := fn_factura_anular(-3300050, 'c3: el GC la rechazó; se rehace', v_desde + 6);
    begin
      perform fn_factura_anular(-3300051, 'c3: se rehace', v_desde + 6);
      v_c := 'entró';
    exception when others then
      v_c := sqlstate;
      v_m := sqlerrm;
    end;
    execute 'reset role';
    select format('nota=%s saldos=%s/%s aviso=%s partidas=%s castigo=%s', coalesce(v_r->>'nota_credito', '-'),
                  pg_temp.c3_saldo(v_cxc, 'facturas', '-3300050'), pg_temp.c3_saldo(v_ret, 'facturas', '-3300050'),
                  case when fc.aviso like 'anulada con la nota de crédito%' then 'anulada' else fc.aviso end,
                  coalesce((select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'partidas'), '-'),
                  v_c || case when v_m like '%' || v_cas || '%' then '/nombra' else '' end)
      into v_uno
      from facturas_cobro fc where fc.id = -3300050;
    -- Después de anulada, alguien reclasifica otra vez a mano: 1110 −100 y
    -- 1120 +100 (la suma, cero).
    perform fn_postear(jsonb_build_object('fecha', to_char(v_desde + 7, 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: reclasificación sobre una anulada (se deshace)',
      'lineas', jsonb_build_array(
        jsonb_build_object('cuenta', v_ret, 'monto', '100.00', 'proyecto_id', v_obra, 'partida_tabla', 'facturas', 'partida_id', '-3300050'),
        jsonb_build_object('cuenta', v_cxc, 'monto', '-100.00', 'proyecto_id', v_obra, 'partida_tabla', 'facturas', 'partida_id', '-3300050'))));
    select v_uno || format(' reclasificada_despues=%s/%s',
                           coalesce((select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v
                                      where v.control = 'partidas' and v.detalle::text like '%C3-3350 está anulada y tiene%'), 't'),
                           case when fc.aviso like 'anulada y con saldo en el libro%' then 'con_saldo' else fc.aviso end)
      into v_obt
      from facturas_cobro fc where fc.id = -3300050;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (75, 'la nota de crédito salda la partida como está hoy, cuenta por cuenta', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 76. Un ✎ que deja al recibo SIN REGLA (el proveedor escrito con otro
--     nombre, una categoría nueva): su asiento vivo NO se reversa a nada. Se
--     queda (la deuda y el costo siguen siendo reales), el papel sale en la
--     bandeja como aviso con lo que falta, y el control documentos dice que
--     está retenido. Cuando Edgar arregla la regla, fn_puentes_correr hace
--     el reverso y el asiento nuevo. Antes: reverso suelto, la deuda con el
--     proveedor desaparecía y el recibo esperaba sin asiento.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cxp   text := fn_puente_cuenta_de('cxp');
  v_f     jsonb;
  v_uno   text;
  v_obt   text;
  v_esp   text := 'retenidos=1/0:contabilizado/proveedor 1/0:contabilizado/categoria deuda=-300.00 documentos=f/retenido bandeja=2 '
                  'arreglado=3/1 3/1 deuda=-300.00';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (76, 'un ✎ que deja al recibo sin regla no reversa su asiento: espera la regla', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300060, 'total', '300.00', 'metodo_pago', 'cuenta_proveedor'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300061, 'total', '150.00'));
    delete from mapeo_categoria_recibo where categoria = 'otro';   -- la categoría nueva, sin regla todavía
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set proveedor = 'C3 Pruebas Supplies LLC' where id = -3300060;
    update recibos set categoria = 'otro' where id = -3300061;
    execute 'reset role';
    select format('retenidos=%s:%s %s:%s deuda=%s documentos=%s bandeja=%s',
                  pg_temp.c3_cuantos('recibos', '-3300060'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3300060'), '-'),
                  pg_temp.c3_cuantos('recibos', '-3300061'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3300061'), '-'),
                  pg_temp.c3_saldo(v_cxp, 'recibos', '-3300060'),
                  coalesce((select case when v.ok then 't' else 'f' end
                                   || case when v.detalle::text like '%recibos -3300060 cambió y su asiento%se quedó como estaba%'
                                           then '/retenido' else '' end
                              from fn_puentes_verificar() v where v.control = 'documentos'), '-'),
                  (select count(*) from puentes_bandeja b
                    where b.tabla = 'recibos' and b.documento_id in ('-3300060', '-3300061') and b.estado = 'aviso'))
      into v_uno;
    -- Edgar arregla las reglas: el nombre nuevo es del mismo proveedor, y la
    -- categoría nueva tiene su cuenta. El backfill hace lo que faltaba.
    perform fn_proveedor_alias((v_f->>'proveedor')::uuid, 'C3 Pruebas Supplies LLC');
    perform fn_mapeo_categoria('otro', current_setting('mx3.material'));
    perform fn_puentes_correr();
    v_obt := v_uno || format(' arreglado=%s %s deuda=%s', pg_temp.c3_cuantos('recibos', '-3300060'),
                             pg_temp.c3_cuantos('recibos', '-3300061'), pg_temp.c3_saldo(v_cxp, 'recibos', '-3300060'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (76, 'un ✎ que deja al recibo sin regla no reversa su asiento: espera la regla', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 77. El control mano_de_obra no acepta cualquier asiento a mano marcado
--     «reversible»: 5001 (la parte de obra del sueldo de Edgar, solo del
--     journal) y 5000 pagados del banco salen en rojo. El devengo de
--     fn_horas_devengar (5000 contra 2210) sigue valiendo.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_a1     text;
  v_a2     text;
  v_dev    text;
  v_ok     boolean;
  v_det    jsonb;
  v_obt    text;
  v_esp    text := 'ok=f 5001_a_mano=t 5000_a_mano=t devengo=f';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (77, 'mano de obra: un asiento a mano «reversible» no pasa por devengo', v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra o mes abierto'), null);
    return;
  end if;
  begin
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, co) overriding system value
    values (-3300070, v_desde + 11, v_equipo, v_obra, 8.0, 'c3-pruebas', 'C3-MO');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_equipo, v_desde + 11, v_desde + 11,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 11 and v_desde + 11 and h.aprobado_el is null));
    perform fn_horas_devengar(v_mes);
    execute 'reset role';
    v_a1 := fn_postear(jsonb_build_object('fecha', to_char(v_desde + 14, 'YYYY-MM-DD'), 'reversible', true,
      'descripcion', 'c3-pruebas: pago a Edgar por la obra (se deshace)',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', fn_puente_cuenta_de('mano_obra_oficial'), 'monto', '1500.00',
                                                     'proyecto_id', v_obra),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-1500.00'))))->>'numero';
    v_a2 := fn_postear(jsonb_build_object('fecha', to_char(v_desde + 14, 'YYYY-MM-DD'), 'reversible', true,
      'descripcion', 'c3-pruebas: mano de obra pagada en efectivo (se deshace)',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', fn_puente_cuenta_de('mano_obra'), 'monto', '800.00',
                                                     'proyecto_id', v_obra),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-800.00'))))->>'numero';
    v_dev := (select a.numero from asientos a where a.id = pg_temp.c3_vivo('horas_devengo', v_mes));
    select c.ok, c.detalle->'asientos' into v_ok, v_det from fn_puentes_verificar() c where c.control = 'mano_de_obra';
    v_obt := format('ok=%s 5001_a_mano=%s 5000_a_mano=%s devengo=%s', case when v_ok then 't' else 'f' end,
                    coalesce(v_det ? v_a1, false), coalesce(v_det ? v_a2, false), coalesce(v_det ? v_dev, false));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (77, 'mano de obra: un asiento a mano «reversible» no pasa por devengo', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 78. El MISMO ticket subido dos veces (otro envío, otra llave; el mismo
--     proveedor, número y total, escritos distinto): el segundo no entra,
--     espera en la bandeja (duplicado) y el motivo nombra al otro y dice
--     cómo anularlo. Si Edgar confirma que son dos compras, entra. Y si dos
--     recibos YA contabilizados resultan ser el mismo ticket, el control
--     duplicados se pone en rojo. Antes: al empleado se le debía el doble.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_autor  uuid;
  v_uno    text;
  v_obt    text;
  v_esp    text := 'segundo=pendiente/duplicado nombra=t bandeja=t asientos=0/0 confirmado=contabilizado control=t '
                   'editado=contabilizado/duplicado control=f/los_dos';
begin
  v_autor := coalesce(v_equipo, v_dueno);
  if v_autor is null or v_obra is null or v_desde is null then
    insert into _pruebas values (78, 'el mismo ticket dos veces: el segundo espera (duplicado); el control lo ve', v_esp,
                                 'omitida: falta alguien, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300089, 'total', '212.40', 'metodo_pago', 'efectivo',
                                                 'autor_id', v_autor, 'proveedor', 'Home Depot c3', 'num_recibo', 'HD-4471-0092'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300088, 'total', '212.40', 'metodo_pago', 'efectivo',
                                                 'autor_id', v_autor, 'proveedor', 'HOME DEPOT C3', 'num_recibo', 'hd 4471 0092'));
    select format('segundo=%s nombra=%s bandeja=%s asientos=%s',
                  coalesce(d.estado || '/' || d.codigo, '-'),
                  coalesce(d.motivo like '%recibo -3300089%' and d.motivo like '%fn_recibo_anular(-3300088,%', false),
                  exists (select 1 from puentes_bandeja b
                           where b.tabla = 'recibos' and b.documento_id = '-3300088' and b.estado = 'pendiente'),
                  pg_temp.c3_cuantos('recibos', '-3300088'))
      into v_uno
      from (select 1) x
      left join puente_documentos d on d.tabla = 'recibos' and d.documento_id = '-3300088';
    perform fn_puentes_confirmar('recibos', -3300088, 'duplicado', 'c3: dos compras iguales el mismo día');
    v_uno := v_uno || format(' confirmado=%s control=%s',
                             coalesce((select d.estado from puente_documentos d
                                        where d.tabla = 'recibos' and d.documento_id = '-3300088'), '-'),
                             coalesce((select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v
                                        where v.control = 'duplicados'), '-'));
    -- Otro recibo, ya contabilizado, que se corrige y resulta el mismo ticket.
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300087, 'total', '212.40', 'metodo_pago', 'efectivo',
                                                 'autor_id', v_autor, 'proveedor', 'Otro c3', 'num_recibo', 'X-1'));
    update recibos set proveedor = 'Home Depot c3', num_recibo = 'HD-4471-0092' where id = -3300087;
    v_obt := v_uno || format(' editado=%s control=%s',
                             coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                                        where d.tabla = 'recibos' and d.documento_id = '-3300087'), '-'),
                             coalesce((select case when v.ok then 't' else 'f' end
                                              || case when v.detalle::text like '%recibo -3300089%recibo -3300087%' then '/los_dos' else '' end
                                         from fn_puentes_verificar() v where v.control = 'duplicados'), '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (78, 'el mismo ticket dos veces: el segundo espera (duplicado); el control lo ve', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 79. facturas_cobro no cuenta el DESCUENTO como dinero cobrado: un cobro de
--     7,600.00 con 400.00 de descuento a una factura de 8,000.00 da
--     cobrado_libro 7,600.00 (lo que casa con el banco) y el descuento en su
--     columna; con la casilla de la app marcada (cobrado 8,000.00), el aviso
--     no dice «cuadra».
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'app=8000.00 libro=7600.00 descuento=400.00 saldo=0.00 aviso=con_descuento';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (79, 'facturas_cobro: el descuento no es dinero cobrado', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3300090, v_obra, 'C3-3390', v_desde + 2, 8000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 10)::text, 'monto', '7600.00', 'medio', 'cheque',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3300090, 'monto', '7600.00',
                                                                   'descuento', '400.00'))));
    update facturas set pagada = true where id = -3300090;
    execute 'reset role';
    select format('app=%s libro=%s descuento=%s saldo=%s aviso=%s', fc.cobrado_app, fc.cobrado_libro, fc.descuento_libro,
                  fc.saldo_libro, case when fc.aviso like 'cobrada en el libro con descuento%' then 'con_descuento' else fc.aviso end)
      into v_obt
      from facturas_cobro fc where fc.id = -3300090;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (79, 'facturas_cobro: el descuento no es dinero cobrado', v_esp, coalesce(v_obt, '-'),
                               coalesce(v_obt = v_esp, false));
end $$;

-- 80. El IMPUESTO: un recibo cuyo subtotal + tax no es su total (la lectura
--     tomó el total sin el impuesto) no entra callado: espera en la bandeja
--     (impuesto) con los tres números. Si Edgar confirma que el total es lo
--     que se pagó, entra, y la procedencia lo dice. «Incluido en el total»
--     solo se escribe cuando se comprobó; sin tax, «no se pudo comprobar».
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_uno   text;
  v_obt   text;
  v_esp   text := 'no_cuadra=pendiente/impuesto cuadra=incluido sin_tax=no_se_pudo confirmado=contabilizado/confirmo';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (80, 'impuesto: subtotal + tax que no es el total espera; «incluido» solo si se comprobó', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300100, 'total', '200.00', 'subtotal', '200.00', 'tax', '14.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300101, 'total', '107.00', 'subtotal', '100.00', 'tax', '7.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300102, 'total', '60.00'));
    v_uno := coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                        where d.tabla = 'recibos' and d.documento_id = '-3300100'), '-');
    perform fn_puentes_confirmar('recibos', -3300100, 'impuesto', 'c3: el total del ticket es lo que se pagó (descuento en caja)');
    select format('no_cuadra=%s cuadra=%s sin_tax=%s confirmado=%s', v_uno,
                  coalesce((select case when a.procedencia->>'impuesto'
                                             like '%incluido en el total (subtotal 100.00 + tax 7.00 = total 107.00)%'
                                        then 'incluido' else a.procedencia->>'impuesto' end
                              from asientos a where a.id = pg_temp.c3_vivo('recibos', '-3300101')), '-'),
                  coalesce((select case when a.procedencia->>'impuesto' like '%no se pudo comprobar%'
                                        then 'no_se_pudo' else a.procedencia->>'impuesto' end
                              from asientos a where a.id = pg_temp.c3_vivo('recibos', '-3300102')), '-'),
                  coalesce((select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300100'), '-')
                  || coalesce((select case when a.procedencia->>'impuesto' like '%Edgar confirmó%' then '/confirmo' else '/no_dice' end
                                 from asientos a where a.id = pg_temp.c3_vivo('recibos', '-3300100')), ''))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (80, 'impuesto: subtotal + tax que no es el total espera; «incluido» solo si se comprobó', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 81. Una DEVOLUCIÓN (la marca que la app pone en las notas) con el total en
--     positivo no entra como compra: espera (devolucion). Con el total en
--     negativo entra como devolución. Si Edgar confirma que el positivo era
--     una compra, entra como compra.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mat   text := current_setting('mx3.material', true);
  v_uno   text;
  v_obt   text;
  v_esp   text := 'positiva=pendiente/devolucion negativa=contabilizado:-45.99 confirmada=contabilizado:45.99';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (81, 'una DEVOLUCIÓN con total positivo espera; con negativo entra como devolución', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300110, 'total', '45.99', 'notas', 'DEVOLUCIÓN — breaker equivocado'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300111, 'total', '-45.99', 'notas', 'DEVOLUCIÓN — breaker equivocado'));
    v_uno := coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                        where d.tabla = 'recibos' and d.documento_id = '-3300110'), '-');
    perform fn_puentes_confirmar('recibos', -3300110, 'devolucion', 'c3: es una compra; la nota se quedó de otro ticket');
    select format('positiva=%s negativa=%s:%s confirmada=%s:%s', v_uno,
                  coalesce((select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300111'), '-'),
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('recibos', '-3300111') and l.cuenta = v_mat), '-'),
                  coalesce((select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300110'), '-'),
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('recibos', '-3300110') and l.cuenta = v_mat), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (81, 'una DEVOLUCIÓN con total positivo espera; con negativo entra como devolución', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 82. Las REGLAS: dos papeles del puente no comparten cuenta (sueldos
--     devengados o use tax en 2010 → MX004); una categoría no carga al
--     banco, a la cuenta por cobrar ni a la depreciación acumulada (MX004),
--     y sí a la bodega (un activo que se compra); una tarjeta no va a la
--     cuenta de otro papel (MX004). Y una regla así escrita con la guarda
--     apagada (de antes de este parche) la ve el control reglas.
do $$
declare
  v_cxp   text := fn_puente_cuenta_de('cxp');
  v_a     text;
  v_b     text;
  v_c     text;
  v_d     text;
  v_e     text;
  v_g     text;
  v_h     text;
  v_ctl   text;
  v_omite text;
  v_obt   text;
  v_esp   text := 'sueldos_en_cxp=MX004 use_tax_en_cxp=MX004 categoria_banco=MX004 categoria_cxc=MX004 '
                  'categoria_depreciacion=MX004 categoria_bodega=ok tarjeta_en_sueldos=MX004 guarda_apagada=f/dos_papeles';
begin
  if v_cxp is null then
    insert into _pruebas values (82, 'reglas: cada papel con su cuenta; una categoría compra algo', v_esp,
                                 'omitida: faltan las cuentas del puente', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    begin
      update puente_cuentas set cuenta = v_cxp where rol = 'sueldos_devengados';
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
    end;
    begin
      perform fn_puentes_cuenta('use_tax', v_cxp);
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    begin
      perform fn_mapeo_categoria('c3 pruebas al banco', fn_puente_cuenta_de('banco'));
      v_c := 'entró';
    exception when others then
      v_c := sqlstate;
    end;
    begin
      perform fn_mapeo_categoria('c3 pruebas a cobrar', fn_puente_cuenta_de('cxc'));
      v_d := 'entró';
    exception when others then
      v_d := sqlstate;
    end;
    begin
      perform fn_mapeo_categoria('c3 pruebas depreciacion',
                                 (select c.codigo from cuentas c
                                   where c.tipo = 'activo' and c.saldo_normal = 'haber' and c.activa and c.imputable
                                   order by (c.codigo = '1590') desc, c.codigo limit 1));
      v_e := 'entró';
    exception when others then
      v_e := sqlstate;
    end;
    begin
      perform fn_mapeo_categoria('c3 pruebas bodega',
                                 (select c.codigo from cuentas c
                                   where c.tipo = 'activo' and c.saldo_normal = 'debe' and left(c.codigo, 2) = '13'
                                     and c.activa and c.imputable
                                   order by (c.codigo = '1300') desc, c.codigo limit 1));
      v_g := 'ok';
    exception when others then
      v_g := sqlstate;
    end;
    begin
      perform fn_tarjeta_alta('9990', fn_puente_cuenta_de('sueldos_devengados'), 'c3-pruebas');
      v_h := 'entró';
    exception when others then
      v_h := sqlstate;
    end;
    -- Con la guarda apagada un instante (si la tabla está en uso, omitida).
    -- Solo si la guarda existe: en rojo (bloque A) no hay guarda, el update
    -- entra igual y la prueba sigue y dice qué no pasó.
    if exists (select 1 from pg_trigger
                where tgname = 'trg_puente_cuentas_guarda' and tgrelid = 'public.puente_cuentas'::regclass) then
      execute 'set local lock_timeout = ''2s''';
      begin
        execute 'alter table public.puente_cuentas disable trigger trg_puente_cuentas_guarda';
      exception when lock_not_available then
        v_omite := 'la tabla puente_cuentas estaba en uso (se prueba en el banco)';
        raise exception using errcode = 'MXT00';
      end;
    end if;
    update puente_cuentas set cuenta = v_cxp where rol = 'sueldos_devengados';
    if exists (select 1 from pg_trigger
                where tgname = 'trg_puente_cuentas_guarda' and tgrelid = 'public.puente_cuentas'::regclass) then
      execute 'alter table public.puente_cuentas enable trigger trg_puente_cuentas_guarda';
    end if;
    select case when v.ok then 't' else 'f' end
           || case when v.detalle::text like '%es de dos papeles del puente%' then '/dos_papeles' else '' end
      into v_ctl
      from fn_puentes_verificar() v where v.control = 'reglas';
    v_obt := format('sueldos_en_cxp=%s use_tax_en_cxp=%s categoria_banco=%s categoria_cxc=%s categoria_depreciacion=%s '
                    'categoria_bodega=%s tarjeta_en_sueldos=%s guarda_apagada=%s', v_a, v_b, v_c, v_d, v_e, v_g, v_h,
                    coalesce(v_ctl, '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  if v_omite is not null then
    insert into _pruebas values (82, 'reglas: cada papel con su cuenta; una categoría compra algo', v_esp, 'omitida: ' || v_omite, null);
  else
    insert into _pruebas values (82, 'reglas: cada papel con su cuenta; una categoría compra algo', v_esp, coalesce(v_obt, '-'),
                                 coalesce(v_obt = v_esp, false));
  end if;
end $$;

-- 83. El ✎ de la app sobre un recibo ANULADO (manda total + estado 'leido'
--     + nota) no lo des-anula: la nota se guarda, el recibo sigue anulado y
--     no hay asiento nuevo. Des-anular es a propósito, con
--     fn_recibo_desanular y su motivo: el asiento nuevo sustituye al que se
--     reversó y dice qué cambió («estado: anulado → leido») y por qué.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_orig  uuid;
  v_uno   text;
  v_obt   text;
  v_esp   text := 'anulado=2/1 lapiz=anulado/2/1/nota_guardada desanular=leido/3/1 sustituye=t cambios=estado: anulado → leido motivo=t';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (83, 'el ✎ no des-anula un recibo; fn_recibo_desanular sí, con su rastro', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300130, 'total', '50.00'));
    v_orig := pg_temp.c3_vivo('recibos', '-3300130');
    perform fn_recibo_anular(-3300130, 'c3: parecía repetido');
    v_uno := 'anulado=' || pg_temp.c3_cuantos('recibos', '-3300130');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    -- Lo que manda el ✎ (js/app.js, .btn-recibo-total) cada vez que hay total.
    update recibos set total = 50.00, estado = 'leido', proveedor = 'C3 PRUEBAS SUPPLY', notas = 'c3: DUPLICADO del otro'
     where id = -3300130;
    execute 'reset role';
    select v_uno || format(' lapiz=%s/%s%s', r.estado, pg_temp.c3_cuantos('recibos', '-3300130'),
                           case when r.notas = 'c3: DUPLICADO del otro' then '/nota_guardada' else '' end)
      into v_uno
      from recibos r where r.id = -3300130;
    perform fn_recibo_desanular(-3300130, 'c3: no era repetido, son dos compras');
    select v_uno || format(' desanular=%s/%s sustituye=%s cambios=%s motivo=%s', r.estado, pg_temp.c3_cuantos('recibos', '-3300130'),
                           coalesce(a.sustituye_a = v_orig, false), coalesce(a.procedencia->>'cambios', '-'),
                           coalesce(a.procedencia->>'motivo_edgar' = 'c3: no era repetido, son dos compras', false))
      into v_obt
      from recibos r
      left join asientos a on a.id = pg_temp.c3_vivo('recibos', '-3300130')
     where r.id = -3300130;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (83, 'el ✎ no des-anula un recibo; fn_recibo_desanular sí, con su rastro', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 84. La FECHA LEÍDA contra el día en que se subió: una fecha de más de un
--     día después de la subida (¿mes y día cruzados?) espera
--     (fecha_posterior_a_subida) hasta que Edgar la corrija o la confirme;
--     un recibo SUBIDO antes del corte es de antes del corte aunque la
--     lectura diga octubre (no entra al libro nuevo); un día de margen (la
--     hora de la tienda) entra sin preguntar.
do $$
declare
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_corte date := fn_puente_corte();
  v_uno   text;
  v_obt   text;
  v_esp   text := 'posterior=pendiente/fecha_posterior_a_subida confirmada=contabilizado subido_antes=no_aplica/antes_del_corte/mal_leida '
                  'margen=contabilizado';
begin
  if v_obra is null or v_desde is null then
    insert into _pruebas values (84, 'fecha leída posterior a la subida: se pregunta; subido antes del corte: no entra', v_esp,
                                 'omitida: falta obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- Subido el 10-oct, la lectura dice 10-nov.
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300140, 'total', '75.00', 'fecha', (v_desde + 40)::text,
                                                 'creado', (v_desde + 9)::text || ' 10:00-04'));
    -- Subido el 11-ago (antes del corte), la lectura dice 8-oct (un «08/10»).
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300141, 'total', '64.00', 'fecha', (v_desde + 7)::text,
                                                 'creado', (v_corte - 51)::text || ' 10:00-04'));
    -- Subido el 11-oct por la noche, la lectura dice 12-oct: un día de margen.
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300142, 'total', '33.00', 'fecha', (v_desde + 11)::text,
                                                 'creado', (v_desde + 10)::text || ' 22:00-04'));
    v_uno := coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                        where d.tabla = 'recibos' and d.documento_id = '-3300140'), '-');
    perform fn_puentes_confirmar('recibos', -3300140, 'fecha_posterior_a_subida', 'c3: el ticket es del 10-nov, se subió antes');
    select format('posterior=%s confirmada=%s subido_antes=%s margen=%s', v_uno,
                  coalesce((select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300140'), '-'),
                  coalesce((select d.estado || '/' || d.codigo || case when d.motivo like '%mal leída%' then '/mal_leida' else '' end
                              from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300141'), '-'),
                  coalesce((select d.estado from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3300142'), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (84, 'fecha leída posterior a la subida: se pregunta; subido antes del corte: no entra', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 85. Una CUENTA retirada como dice c1 (la tarjeta se pagó y se cerró: sin
--     saldo, inactiva): cambiarle la foto a un recibo viejo de ella no lo
--     saca del libro (su asiento se queda, con el aviso en la bandeja), y
--     anularlo se niega antes de tocar nada (MX008): un reverso dejaría en
--     ella un saldo que nadie podría mover. El control cuentas_inactivas ve
--     una cuenta inactiva con saldo vivo.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_pago  uuid;
  v_foto  text;
  v_an    text;
  v_c1    text;
  v_obt   text;
  v_esp   text := 'foto=1/0:contabilizado/cuenta saldo=0.00 anular=MX008 control=t tras_reverso=f';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (85, 'una cuenta retirada: el recibo viejo no sale del libro ni deja saldo atrapado', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    insert into cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
    values ('2100-9997', 'c3-pruebas: tarjeta que se cierra', 'c3 closed card', 'pasivo', 'haber', true, 'prohibida', 'prohibida')
    on conflict (codigo) do nothing;
    perform fn_tarjeta_alta('9997', '2100-9997', 'c3-pruebas: tarjeta que se cierra');
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300150, 'total', '120.00', 'ultimos4', '9997'));
    v_pago := (fn_postear(jsonb_build_object('fecha', to_char(v_desde + 20, 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: se paga la tarjeta 9997 y se cierra (se deshace)',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', '2100-9997', 'monto', '120.00'),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-120.00'))))->>'id')::uuid;
    update cuentas set activa = false where codigo = '2100-9997';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set ruta = 'recibos/c3-pruebas/-3300150-bis.jpg' where id = -3300150;
    begin
      perform fn_recibo_anular(-3300150, 'c3: repetido');
      v_an := 'entró';
    exception when others then
      v_an := sqlstate;
    end;
    execute 'reset role';
    v_foto := pg_temp.c3_cuantos('recibos', '-3300150') || ':'
              || coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                            where d.tabla = 'recibos' and d.documento_id = '-3300150'), '-');
    select case when v.ok then 't' else 'f' end into v_c1 from fn_puentes_verificar() v where v.control = 'cuentas_inactivas';
    -- Un reverso sí entra en una cuenta inactiva (no se juzga contra el plan
    -- de hoy): el del pago deja ahí un saldo, y el control lo ve.
    perform fn_reversar(v_pago, 'c3-pruebas: el pago no era de esta tarjeta');
    v_obt := format('foto=%s saldo=%s anular=%s control=%s tras_reverso=%s', v_foto,
                    (select coalesce(sum(l.monto), 0) from asiento_lineas l where l.cuenta = '2100-9997'
                        and l.asiento_id <> (select r.id from asientos r where r.reversa_a = v_pago)),
                    v_an, coalesce(v_c1, '-'),
                    coalesce((select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v
                               where v.control = 'cuentas_inactivas'), '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (85, 'una cuenta retirada: el recibo viejo no sale del libro ni deja saldo atrapado', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 86. Una factura de un año ya CERRADO cuya cuenta de ingreso se retiró
--     (c1 lo deja: su saldo es de un ejercicio cerrado): anularla lo dice en
--     claro antes de numerar la nota (MX004, con el SQL para reactivarla),
--     en vez de un rechazo del libro a medio camino. Con el reloj fingido.
--     La cuenta de ingreso es una de PRUEBA (la 4098, para el tipo de la
--     obra, dentro de la prueba): la de verdad (4010) tiene saldo del año
--     siguiente en cuanto el libro trae enero con diciembre abierto, y c1
--     no deja retirarla (MX003): con datos reales esta prueba salía en
--     rojo sin haber probado nada.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_dic   text;
  v_ened  date;
  v_f     jsonb;
  v_a     text;
  v_m     text;
  v_obt   text;
  v_esp   text := 'anular=MX004/dice_como';
begin
  if v_desde is not null then
    select p.periodo into v_dic from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde = make_date(extract(year from v_desde)::int, 12, 1);
    select p.desde into v_ened from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde = make_date(extract(year from v_desde)::int + 1, 1, 1);
  end if;
  if v_dueno is null or v_obra is null or v_dic is null or v_ened is null then
    insert into _pruebas values (86, 'anular una factura con su cuenta de ingreso retirada: MX004 en claro', v_esp,
                                 'omitida: falta dueño, obra, o el diciembre y el enero abiertos', null);
    return;
  end if;
  if exists (select 1 from cuentas where codigo = '4098') then
    insert into _pruebas values (86, 'anular una factura con su cuenta de ingreso retirada: MX004 en claro', v_esp,
                                 'omitida: ya hay una cuenta 4098 (la de prueba no se puede poner)', null);
    return;
  end if;
  begin
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- La cuenta de ingreso de prueba, para el tipo de la obra.
    insert into cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
    values ('4098', 'c3-pruebas: ingreso de prueba', 'c3 test revenue', 'ingreso', 'haber', true, 'obligatoria', 'opcional');
    perform fn_mapeo_tipo_proyecto(v_f->>'tipo', '4098');
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3300160, v_obra, 'C3-3360', v_desde + 2, 900.00, 0);
    perform pg_temp.c3_cerrar_hasta(v_dic);
    update periodos set estado = 'cerrado', cerrado_el = now()
     where tipo = 'anio' and anio = extract(year from v_desde)::int;
    update cuentas set activa = false where codigo = '4098';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_factura_anular(-3300160, 'c3: se rehace', v_ened + 4);
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
      v_m := sqlerrm;
    end;
    execute 'reset role';
    v_obt := 'anular=' || v_a || case when v_m like '%update cuentas set activa = true where codigo in (%' then '/dice_como' else '' end;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (86, 'anular una factura con su cuenta de ingreso retirada: MX004 en claro', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 87. fn_cobro_registrar lee cada factura_id UNA vez: « -N» y «-N » son la
--     factura -N para el candado y para todo lo demás (antes el candado se
--     saltaba esas y dos cobros a la vez la cobraban dos veces: eso lo
--     prueba c3-concurrencia.sh); lo que no es un número entero → 22023.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_r1    jsonb;
  v_r2    jsonb;
  v_c     text;
  v_d     text;
  v_e     text;
  v_obt   text;
  v_esp   text := 'espacio=-3300170 detras=-3300170 letras=22023 largo=22023 decimal=22023 abierto=500.00';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (87, 'cobros: factura_id se lee una vez; lo que no es un entero, 22023', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3300170, v_obra, 'C3-3370', v_desde + 2, 1000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 5)::text, 'monto', '300.00',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', ' -3300170', 'monto', '300.00'))));
    v_r2 := fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 6)::text, 'monto', '200.00',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', '-3300170 ', 'monto', '200.00'))));
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 7)::text, 'monto', '1.00',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', 'x-3300170', 'monto', '1.00'))));
      v_c := 'entró';
    exception when others then
      v_c := sqlstate;
    end;
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 7)::text, 'monto', '1.00',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', '99999999999999999999', 'monto', '1.00'))));
      v_d := 'entró';
    exception when others then
      v_d := sqlstate;
    end;
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 7)::text, 'monto', '1.00',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', '-3300170.0', 'monto', '1.00'))));
      v_e := 'entró';
    exception when others then
      v_e := sqlstate;
    end;
    execute 'reset role';
    v_obt := format('espacio=%s detras=%s letras=%s largo=%s decimal=%s abierto=%s',
                    coalesce((select string_agg(ap.factura_id::text, ',') from aplicaciones_cobro ap
                               where ap.cobro_id = (v_r1->>'cobro')::uuid), '-'),
                    coalesce((select string_agg(ap.factura_id::text, ',') from aplicaciones_cobro ap
                               where ap.cobro_id = (v_r2->>'cobro')::uuid), '-'),
                    v_c, v_d, v_e, pg_temp.c3_saldo(fn_puente_cuenta_de('cxc'), 'facturas', '-3300170'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (87, 'cobros: factura_id se lee una vez; lo que no es un entero, 22023', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 88. La FOTO de un recibo es suya y nueva. Un trabajador no sube un
--     recibo «por leer» que apunta a la foto de OTRO recibo (la lectura lo
--     volvía a contabilizar, a la obra que él eligiera o como reembolso a su
--     nombre): 42501. Tampoco a un archivo fuera de recibos/ (un documento
--     del dueño), ni a una foto que subió otra persona. La suya, nueva,
--     entra como siempre. Y el 📷 de Edgar no le pone a un recibo la foto de
--     otro (MX003).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_sto    boolean := to_regclass('storage.objects') is not null;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_obt    text;
  v_esp    text;
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (88, 'la foto de un recibo es suya y nueva (ni la de otro recibo ni la de otro)',
                                 'ajena=42501 fuera_de_recibos=42501 foto_de_otro=42501 propia=ok camara_ajena=MX003',
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300180, 'total', '99.00', 'ruta', 'recibos/c3-pruebas/ajena-180.jpg'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3300181, 'total', '12.00'));
    -- Una foto que subió el dueño (en el almacén, a su nombre).
    if v_sto then
      begin
        execute 'insert into storage.objects (bucket_id, name, owner) values ($1, $2, $3)'
          using 'fotos', 'recibos/c3-pruebas/del-dueno-182.jpg', v_dueno;
      exception when others then
        v_sto := false;
      end;
    end if;
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      insert into recibos (id, proyecto_id, ruta, notas, co, autor_id) overriding system value
      values (-3300183, v_obra, 'recibos/c3-pruebas/ajena-180.jpg', 'c3-pruebas', 'CO-X', v_equipo);
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
    end;
    begin
      insert into recibos (id, proyecto_id, ruta, notas, co, autor_id) overriding system value
      values (-3300184, v_obra, 'docs/c3-pruebas/contrato.pdf', 'c3-pruebas', 'CO-X', v_equipo);
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    if v_sto then
      begin
        insert into recibos (id, proyecto_id, ruta, notas, co, autor_id) overriding system value
        values (-3300185, v_obra, 'recibos/c3-pruebas/del-dueno-182.jpg', 'c3-pruebas', 'CO-X', v_equipo);
        v_c := 'entró';
      exception when others then
        v_c := sqlstate;
      end;
    else
      v_c := 'sin_storage';
    end if;
    begin
      insert into recibos (id, proyecto_id, ruta, notas, co, autor_id) overriding system value
      values (-3300186, v_obra, 'recibos/c3-pruebas/propia-186.jpg', 'c3-pruebas', 'CO-X', v_equipo);
      v_d := 'ok';
    exception when others then
      v_d := sqlstate;
    end;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update recibos set ruta = 'recibos/c3-pruebas/ajena-180.jpg' where id = -3300181;
      v_e := 'entró';
    exception when others then
      v_e := sqlstate;
    end;
    execute 'reset role';
    v_obt := format('ajena=%s fuera_de_recibos=%s foto_de_otro=%s propia=%s camara_ajena=%s', v_a, v_b, v_c, v_d, v_e);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  v_esp := format('ajena=42501 fuera_de_recibos=42501 foto_de_otro=%s propia=ok camara_ajena=MX003',
                  case when v_sto then '42501' else 'sin_storage' end);
  insert into _pruebas values (88, 'la foto de un recibo es suya y nueva (ni la de otro recibo ni la de otro)', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 89. La guarda de horas: un reporte que está (o estuvo) aprobado no cambia
--     de número, ni el equipo renumera uno con su permiso de corrección
--     (MX003; en producción la id es GENERATED ALWAYS y la base ya lo
--     impide antes, con 428C9: las dos cosas son «no se renumera»). Y si
--     Edgar cambia las horas Y el sello en un solo cambio,
--     quedan escritas las dos cosas (invalidada lo de antes, aprobada lo de
--     ahora).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_a      text;
  v_b      text;
  v_obt    text;
  v_esp    text := 'equipo_renumera=no_se_renumera edgar_renumera_aprobada=no_se_renumera horas_y_sello=aprobada>invalidada>aprobada sigue_aprobada=t horas=6.0';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null then
    insert into _pruebas values (89, 'horas: no se renumeran; horas y sello a la vez quedan escritos', v_esp,
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, correccion_estado) overriding system value
    values (-3300190, v_desde + 26, v_equipo, v_obra, 8.0, 'c3-pruebas', null),
           (-3300191, v_desde + 27, v_equipo, v_obra, 4.0, 'c3-pruebas', 'aprobada');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_horas_aprobar(v_equipo, v_desde + 26, v_desde + 26,
                             (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                                from horas h
                               where h.usuario_id = v_equipo and h.fecha between v_desde + 26 and v_desde + 26 and h.aprobado_el is null));
    execute 'reset role';
    -- El trabajador, con su permiso de corrección, le cambia el número.
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update horas set id = -3300192 where id = -3300191;
      v_a := case when found then 'entró' else 'no_tocó' end;
    exception when others then
      v_a := case when sqlstate in ('MX003', '428C9') then 'no_se_renumera' else sqlstate end;
    end;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      update horas set id = -3300193 where id = -3300190;
      v_b := case when found then 'entró' else 'no_tocó' end;
    exception when others then
      v_b := case when sqlstate in ('MX003', '428C9') then 'no_se_renumera' else sqlstate end;
    end;
    -- Horas y sello en un solo update (por la API).
    update horas set horas = 6.0, aprobado_por = v_dueno, aprobado_el = clock_timestamp() where id = -3300190;
    execute 'reset role';
    select format('equipo_renumera=%s edgar_renumera_aprobada=%s horas_y_sello=%s sigue_aprobada=%s horas=%s', v_a, v_b,
                  coalesce((select string_agg(a.accion, '>' order by a.hecho_el) from horas_aprobaciones a where a.horas_id = -3300190),
                           '-'),
                  h.aprobado_el is not null, h.horas)
      into v_obt
      from horas h where h.id = -3300190;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (89, 'horas: no se renumeran; horas y sello a la vez quedan escritos', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 90. El papel no se MUEVE ni se reemplaza en Storage: con un update del
--     dueño permitido (ESQUEMA-REAL: «Dueño: todo»), mover la foto de un
--     recibo o un documento a otra carpeta (para borrarlos después), o
--     reescribirlos encima, no toca nada; meter otro archivo en recibos/
--     por update, tampoco (42501). Una foto de obra se mueve como hoy, la
--     subida de la app (un insert) sigue igual, y el control papel exige las
--     dos policies. Sin Storage, omitida.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_omite text;
  v_1     bigint;
  v_2     bigint;
  v_3     bigint;
  v_4     bigint;
  v_5     text;
  v_6     bigint;
  v_ctl   text;
  v_sin   text;
  v_obt   text;
  v_esp   text := 'mover_recibo=0 mover_documento=0 reemplazar=0 mover_foto_de_obra=1 meter_en_recibos=42501 subir=1 control=t '
                  'sin_la_policy=f';
begin
  if to_regclass('storage.objects') is null or v_dueno is null or v_obra is null then
    insert into _pruebas values (90, 'el papel no se mueve ni se reemplaza en Storage', v_esp,
                                 'omitida: no hay Storage en esta base (en el banco: 03-storage-simulacro.sql)', null);
    return;
  end if;
  begin
    begin
      execute 'insert into storage.objects (bucket_id, name, owner) values ($1, $2, $5), ($1, $3, $5), ($1, $4, $5)'
        using 'fotos', 'recibos/c3-pruebas/900.jpg', 'docs/c3-pruebas/900.pdf', v_obra || '/c3-pruebas-900.jpg', v_dueno;
      execute 'create policy "c3-pruebas: el dueño edita" on storage.objects for update to authenticated '
              'using (bucket_id = ''fotos'' and public.es_dueno()) with check (bucket_id = ''fotos'' and public.es_dueno())';
    exception when others then
      v_omite := format('no se pudo simular el update del dueño en Storage (%s): se prueba en el banco', sqlstate);
    end;
    if v_omite is null then
      perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
      execute 'set local role authenticated';
      execute 'update storage.objects set name = $1 where bucket_id = $2 and name = $3'
        using 'papelera/900.jpg', 'fotos', 'recibos/c3-pruebas/900.jpg';
      get diagnostics v_1 = row_count;
      execute 'update storage.objects set name = $1 where bucket_id = $2 and name = $3'
        using 'papelera/900.pdf', 'fotos', 'docs/c3-pruebas/900.pdf';
      get diagnostics v_2 = row_count;
      execute 'update storage.objects set metadata = $1 where bucket_id = $2 and name = $3'
        using '{"reemplazada": true}'::jsonb, 'fotos', 'recibos/c3-pruebas/900.jpg';
      get diagnostics v_3 = row_count;
      execute 'update storage.objects set name = $1 where bucket_id = $2 and name = $3'
        using v_obra || '/c3-pruebas-900-movida.jpg', 'fotos', v_obra || '/c3-pruebas-900.jpg';
      get diagnostics v_4 = row_count;
      begin
        execute 'update storage.objects set name = $1 where bucket_id = $2 and name = $3'
          using 'recibos/c3-pruebas/901-metida.jpg', 'fotos', v_obra || '/c3-pruebas-900-movida.jpg';
        v_5 := 'entró';
      exception when others then
        v_5 := sqlstate;
      end;
      execute 'insert into storage.objects (bucket_id, name, owner) values ($1, $2, $3)'
        using 'fotos', 'recibos/c3-pruebas/902.jpg', v_dueno;
      get diagnostics v_6 = row_count;
      execute 'reset role';
      select case when c.ok then 't' else 'f' end into v_ctl from fn_puentes_verificar() c where c.control = 'papel';
      begin
        execute 'drop policy "el papel no se mueve" on storage.objects';
        select case when c.ok then 't' else 'f' end into v_sin from fn_puentes_verificar() c where c.control = 'papel';
      exception when others then
        v_sin := 'no_se_pudo';
      end;
      v_obt := format('mover_recibo=%s mover_documento=%s reemplazar=%s mover_foto_de_obra=%s meter_en_recibos=%s subir=%s control=%s '
                      'sin_la_policy=%s', v_1, v_2, v_3, v_4, v_5, v_6, coalesce(v_ctl, '-'), coalesce(v_sin, '-'));
    end if;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  if v_omite is not null then
    insert into _pruebas values (90, 'el papel no se mueve ni se reemplaza en Storage', v_esp, 'omitida: ' || v_omite, null);
  else
    insert into _pruebas values (90, 'el papel no se mueve ni se reemplaza en Storage', v_esp, coalesce(v_obt, '-'),
                                 coalesce(v_obt = v_esp, false));
  end if;
end $$;

-- =====================================================================
-- Ronda 5: lo que se encontró después (una prueba por hallazgo)
-- =====================================================================

-- 91. El ✎ de Edgar sobre un recibo LEÍDO con subtotal y tax (como lo deja
--     la lectura; el ✎ no los tiene, así que el total nuevo ya no es su
--     suma): entra igual (lo que se pagó es lo que tecleó Edgar), con el
--     descuadre como aviso en la bandeja; y la foto nueva que le pone
--     después con 📷 también llega al libro (el recibo no se queda
--     congelado). Confirmar el aviso lo quita, y el libro no se mueve.
--     Antes: el libro se quedaba con el total viejo y la foto vieja, y el
--     control documentos en rojo.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_vivo  uuid;
  v_uno   text;
  v_obt   text;
  v_esp   text := 'total=243.57 aviso=contabilizado/impuesto foto=recibos/c3-pruebas/nueva-91.jpg asientos=5/2 documentos=t '
                  'confirmado=contabilizado/- asientos=5/2';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (91, 'el ✎ del total con subtotal y tax de la lectura entra (con aviso) y la foto nueva también',
                                 v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400001, 'total', '245.37', 'subtotal', '229.32', 'tax', '16.05'));
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    -- El ✎ (btn-recibo-total): proveedor, notas, total y estado.
    update recibos set proveedor = 'C3 PRUEBAS SUPPLY', notas = 'c3: corregido', total = 243.57, estado = 'leido'
     where id = -3400001;
    -- El 📷: la foto nueva.
    update recibos set ruta = 'recibos/c3-pruebas/nueva-91.jpg' where id = -3400001;
    execute 'reset role';
    v_vivo := pg_temp.c3_vivo('recibos', '-3400001');
    select format('total=%s aviso=%s foto=%s asientos=%s documentos=%s',
                  coalesce((select l.monto::text from asiento_lineas l where l.asiento_id = v_vivo and l.monto > 0), '-'),
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400001'), '-'),
                  coalesce((select a.documento_ruta from asientos a where a.id = v_vivo), '-'),
                  pg_temp.c3_cuantos('recibos', '-3400001'),
                  coalesce((select case when c.ok then 't' else 'f' end from fn_puentes_verificar() c
                             where c.control = 'documentos'), '-'))
      into v_uno;
    perform fn_puentes_confirmar('recibos', -3400001, 'impuesto', 'c3: el total es lo que se pagó');
    v_obt := v_uno || format(' confirmado=%s asientos=%s',
                             coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                                        where d.tabla = 'recibos' and d.documento_id = '-3400001'), '-'),
                             pg_temp.c3_cuantos('recibos', '-3400001'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (91, 'el ✎ del total con subtotal y tax de la lectura entra (con aviso) y la foto nueva también',
                               v_esp, coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 92. Un recibo ANULADO no vuelve con un update que solo le cambia el
--     estado (el editar_gasto del conector con estado 'leido'): MX003 y el
--     mensaje dice cómo (fn_recibo_desanular, con su motivo, solo Edgar),
--     en vez de «hecho» y seguir anulado. El ✎ que trae una nota la guarda
--     y el recibo sigue anulado. El conector no des-anula (42501: se lo
--     pide a Edgar); Edgar sí, y el recibo vuelve al libro.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_a     text;
  v_b     text;
  v_c     text;
  v_d     text;
  v_obt   text;
  v_esp   text := 'conector=MX003/dice_como nota=guardada/anulado desanular_conector=42501 desanular_edgar=leido/contabilizado';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (92, 'des-anular un recibo: el conector recibe MX003 con el camino, no un «hecho» callado', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400010, 'total', '50.00'));
    perform fn_recibo_anular(-3400010, 'c3: repetido');
    -- a) El conector (service_role): editar_gasto con estado 'leido'.
    begin
      perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
      execute 'set local role service_role';
      update recibos set estado = 'leido' where id = -3400010;
      v_a := 'hecho/' || (select r.estado from recibos r where r.id = -3400010);
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_a := sqlstate || case when sqlerrm like '%fn_recibo_desanular(-3400010%' then '/dice_como' else '' end;
    end;
    execute 'reset role';
    -- b) El ✎ de Edgar sobre el anulado, con su nota.
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set proveedor = 'C3 PRUEBAS SUPPLY', notas = 'c3: no era repetido', total = 50.00, estado = 'leido'
     where id = -3400010;
    execute 'reset role';
    select case when r.notas = 'c3: no era repetido' then 'guardada' else 'perdida' end || '/' || r.estado into v_b
      from recibos r where r.id = -3400010;
    -- c) La puerta, con el rol del conector.
    begin
      perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
      execute 'set local role service_role';
      perform fn_recibo_desanular(-3400010, 'c3: no era repetido');
      v_c := 'entró';
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_c := sqlstate;
    end;
    execute 'reset role';
    -- d) Edgar.
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_recibo_desanular(-3400010, 'c3: no era repetido');
    execute 'reset role';
    select r.estado || '/' || coalesce(d.estado, '-') into v_d
      from recibos r left join puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text
     where r.id = -3400010;
    v_obt := format('conector=%s nota=%s desanular_conector=%s desanular_edgar=%s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (92, 'des-anular un recibo: el conector recibe MX003 con el camino, no un «hecho» callado', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 93. El VOCABULARIO del conector Max Power (registrar_gasto /
--     importar_gastos): 'cuenta_proveedor', 'debito' y 'credito' como forma
--     de pago, 'renta_equipo' y 'labor_externo' como categoría, y
--     un gasto sin obra (el conector la deja vacía: en producción la obra es
--     llave foránea y 'sin_asignar' no existe). Vienen en el arranque (en borrador, como
--     todo); confirmados, sus gastos entran: el de cuenta_proveedor a la
--     cuenta de su proveedor, el de débito a su tarjeta, la renta de equipo
--     a su cuenta, y el sin_asignar sin obra (a la cuenta sin obra de su
--     categoría). Antes: todos en la bandeja.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (93, 'el vocabulario del conector entra: cuenta_proveedor, debito, credito, renta_equipo', '-',
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  v_esp := format('arranque=credito/tarjeta,cuenta_proveedor/cuenta_proveedor,debito/tarjeta,labor_externo/%s,renta_equipo/%s '
                  'cuenta_proveedor=%s debito=2100-9998 renta=%s sin_asignar=sin_obra',
                  (select m.cuenta from mapeo_categoria_recibo m where m.categoria = 'labor_externo'),
                  (select m.cuenta from mapeo_categoria_recibo m where m.categoria = 'renta_equipo'),
                  fn_puente_cuenta_de('cxp'),
                  (select m.cuenta from mapeo_categoria_recibo m where m.categoria = 'renta_equipo'));
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform fn_mapeo_confirmar('metodo_pago', 'cuenta_proveedor');
    perform fn_mapeo_confirmar('metodo_pago', 'debito');
    perform fn_mapeo_confirmar('metodo_pago', 'credito');
    perform fn_mapeo_confirmar('categoria', 'renta_equipo');
    -- Como los escribe el conector (service_role).
    perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
    execute 'set local role service_role';
    insert into recibos (id, proyecto_id, total, subtotal, tax, proveedor, notas, estado, autor_id, creado, fecha, categoria,
                         num_recibo, metodo_pago, ultimos4)
    overriding system value values
      (-3400020, v_obra, 107.00, 100.00, 7.00, 'C3 PRUEBAS SUPPLY', 'c3: statement', 'leido', v_dueno,
       ((v_desde + 13) + time '12:00') at time zone 'America/New_York', v_desde + 13, 'material', 'C3-9001',
       'cuenta_proveedor', null),
      (-3400021, v_obra, 53.50, 50.00, 3.50, 'C3 HD', 'c3: via Claude', 'leido', v_dueno,
       ((v_desde + 13) + time '12:00') at time zone 'America/New_York', v_desde + 13, 'material', 'C3-HD-1',
       'debito', '9998'),
      (-3400022, v_obra, 214.00, 200.00, 14.00, 'C3 SUNBELT', 'c3: via Claude', 'leido', v_dueno,
       ((v_desde + 13) + time '12:00') at time zone 'America/New_York', v_desde + 13, 'renta_equipo', 'C3-SB-7',
       'credito', '9998'),
      (-3400023, null, 20.00, null, null, 'C3 GAS', 'c3: via Claude', 'leido', v_dueno,
       ((v_desde + 13) + time '12:00') at time zone 'America/New_York', v_desde + 13, 'combustible', 'C3-G-1',
       'debito', '9998');
    execute 'reset role';
    select format('arranque=%s cuenta_proveedor=%s debito=%s renta=%s sin_asignar=%s',
                  (select string_agg(x, ',' order by x) from (
                     select m.metodo_pago || '/' || m.forma as x from mapeo_metodo_pago m
                      where m.metodo_pago in ('cuenta_proveedor', 'debito', 'credito')
                     union all
                     select m.categoria || '/' || m.cuenta from mapeo_categoria_recibo m
                      where m.categoria in ('renta_equipo', 'labor_externo')) q),
                  coalesce((select l.cuenta from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('recibos', '-3400020')
                              and l.monto < 0), (select d.estado || '/' || d.codigo from puente_documentos d
                                                   where d.tabla = 'recibos' and d.documento_id = '-3400020')),
                  coalesce((select l.cuenta from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('recibos', '-3400021')
                              and l.monto < 0), (select d.estado || '/' || d.codigo from puente_documentos d
                                                   where d.tabla = 'recibos' and d.documento_id = '-3400021')),
                  coalesce((select l.cuenta from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('recibos', '-3400022')
                              and l.monto > 0), (select d.estado || '/' || d.codigo from puente_documentos d
                                                   where d.tabla = 'recibos' and d.documento_id = '-3400022')),
                  coalesce((select case when l.proyecto_id is null then 'sin_obra' else l.proyecto_id end
                              from asiento_lineas l where l.asiento_id = pg_temp.c3_vivo('recibos', '-3400023') and l.monto > 0),
                           (select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400023')))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (93, 'el vocabulario del conector entra: cuenta_proveedor, debito, credito, renta_equipo', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 94. Una factura que la APERTURA ya trae (su partida facturas/<id>, con su
--     obra) no entra otra vez por su puente: si la apertura llega después
--     de que el puente la contabilizó, mientras está dos veces el control
--     partidas lo dice y no se deja cobrar el doble (MX008); la siguiente
--     pasada de su puente reversa el asiento del puente (no_aplica/
--     en_apertura) y queda lo de la apertura. Una que la apertura ya traía
--     no entra nunca. (La pasada es la del puente de esa factura, lo que el
--     backfill hace con ella: el barrido del libro entero, con el libro
--     lleno, era 1,5 s más con el libro tomado.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_ap    text;
  v_a     text;
  v_b     text;
  v_obt   text;
  v_esp   text := 'dos_veces=f cobrar_el_doble=MX008 pasada=no_aplica/en_apertura saldo=2000.00 partidas=t '
                  'ya_estaba=no_aplica/en_apertura asientos=0/0';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (94, 'una factura que la apertura ya trae no entra otra vez por su puente', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400040, v_obra, 'C3-4040', v_desde, 2000.00, 0);
    -- f04 carga la apertura DESPUÉS: 1110 por factura abierta, con su obra.
    v_ap := pg_temp.c3_apertura('facturas', '-3400040', fn_puente_cuenta_de('cxc'), -2000.00, null, null, v_obra);
    if v_ap is null then
      v_obt := 'omitida: sin apertura';
      raise exception using errcode = 'MXT00';
    end if;
    select case when c.ok then 't' else 'f' end into v_a from fn_puentes_verificar() c where c.control = 'partidas';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 9)::text, 'monto', '4000.00', 'medio', 'cheque',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400040, 'monto', '4000.00'))));
      v_b := 'entró';
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_b := sqlstate;
    end;
    execute 'reset role';
    perform fn_puente_factura(-3400040, 'correr');
    -- Una que la apertura ya traía antes de pasar por su puente: se guarda
    -- (su puente, diferido, espera al final), llega la apertura, y el
    -- puente corre al «confirmar».
    set constraints trg_puente_facturas_despues deferred;
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400041, v_obra, 'C3-4041', v_desde, 600.00, 0);
    perform pg_temp.c3_apertura('facturas', '-3400041', fn_puente_cuenta_de('cxc'), -600.00, null, null, v_obra);
    set constraints trg_puente_facturas_despues immediate;
    select format('dos_veces=%s cobrar_el_doble=%s pasada=%s saldo=%s partidas=%s ya_estaba=%s asientos=%s', v_a, v_b,
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3400040'), '-'),
                  pg_temp.c3_saldo(fn_puente_cuenta_de('cxc'), 'facturas', '-3400040'),
                  coalesce((select case when c.ok then 't' else 'f' end from fn_puentes_verificar() c
                             where c.control = 'partidas'), '-'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3400041'), '-'),
                  pg_temp.c3_cuantos('facturas', '-3400041'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  if v_obt like 'omitida:%' then
    insert into _pruebas values (94, 'una factura que la apertura ya trae no entra otra vez por su puente', v_esp, v_obt, null);
  else
    insert into _pruebas values (94, 'una factura que la apertura ya trae no entra otra vez por su puente', v_esp,
                                 coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
  end if;
end $$;

-- 95. El MISMO depósito dos veces: registrado a mano desde el teléfono y
--     después con su movimiento del banco (o a mano otra vez, con otra
--     llave). El segundo no entra (MX008): con su movimiento, el mensaje
--     trae el SQL para casarlo con el que ya está; si de verdad es otro
--     depósito, se dice (duplicado_confirmado) y entra, con su motivo
--     escrito. Y dos cobros vigentes iguales metidos por debajo salen en el
--     control duplicados.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cobro jsonb;
  v_a     text;
  v_b     text;
  v_c     text;
  v_d     text;
  v_obt   text;
  v_esp   text := 'banco=MX008/casar otra_llave=MX008 confirmado=entró/con_motivo duplicados=t por_debajo=f';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (95, 'el mismo depósito dos veces no entra; si es otro, se dice', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400050, v_obra, 'C3-4050', v_desde + 1, 5000.00, 0);
    -- (Un monto con centavos que no trae un depósito de verdad: el detector
    -- no se tropieza con uno real del mes; esta es la única prueba cuyos
    -- cobros van SIN "duplicado_confirmado".)
    v_cobro := jsonb_build_object('fecha', (v_desde + 10)::text, 'monto', '1047.83', 'medio', 'cheque', 'referencia', '4471',
                                  'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400050, 'monto', '1047.83')));
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(v_cobro || '{"llave_cliente": "c3-95-a"}'::jsonb);
    begin
      perform fn_cobro_registrar(v_cobro || jsonb_build_object('movimiento_id', 'C3-MOV-95', 'fecha', (v_desde + 11)::text,
                                                               'referencia', '#4471'));
      v_a := 'entró';
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_a := sqlstate || case when sqlerrm like '%update cobros set movimiento_id = ''C3-MOV-95''%' then '/casar'
                                               else '' end;
    end;
    begin
      perform fn_cobro_registrar(v_cobro || '{"llave_cliente": "c3-95-b"}'::jsonb);
      v_b := 'entró';
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_b := sqlstate;
    end;
    begin
      perform fn_cobro_registrar(v_cobro || '{"llave_cliente": "c3-95-c", "duplicado_confirmado": "c3: dos cheques iguales"}'::jsonb);
      v_c := 'entró/' || coalesce((select 'con_motivo' from cobros c
                                    where c.llave_cliente = 'c3-95-c' and c.duplicado_motivo = 'c3: dos cheques iguales'), 'sin');
    exception
      when others then v_c := sqlstate;
    end;
    execute 'reset role';
    select case when c.ok then 't' else 'f' end into v_d from fn_puentes_verificar() c where c.control = 'duplicados';
    -- Por debajo (sin fn_cobro_registrar): el mismo depósito otra vez.
    insert into cobros (fecha, monto, cuenta, medio, referencia, creado_por)
    values (v_desde + 10, 1047.83, fn_puente_cuenta_de('banco'), 'cheque', '4471', v_dueno);
    v_obt := format('banco=%s otra_llave=%s confirmado=%s duplicados=%s por_debajo=%s', v_a, v_b, v_c, v_d,
                    coalesce((select case when c.ok then 't' else 'f' end from fn_puentes_verificar() c
                               where c.control = 'duplicados'), '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (95, 'el mismo depósito dos veces no entra; si es otro, se dice', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 96. El mismo ticket leído con OTRO ALIAS de su proveedor (el nombre y
--     «c3 pruebas supply inc» son el mismo proveedor): el segundo espera
--     (duplicado) aunque sea de otro día, y el motivo dice que es el mismo
--     proveedor. El mismo número y total de OTRO proveedor y otro día sí
--     entra.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'alias=pendiente/duplicado mismo_proveedor=t otro_proveedor=contabilizado';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (96, 'el mismo ticket con otro alias del proveedor espera como duplicado', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400060, 'total', '107.00', 'proveedor', 'C3 PRUEBAS SUPPLY',
                                                 'num_recibo', 'CED-77', 'fecha', (v_desde + 4)::text));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400061, 'total', '107.00', 'proveedor', 'c3 pruebas supply inc',
                                                 'num_recibo', 'CED 77', 'fecha', (v_desde + 6)::text));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400062, 'total', '107.00', 'proveedor', 'C3 Otro',
                                                 'num_recibo', 'CED-77', 'fecha', (v_desde + 8)::text));
    select format('alias=%s mismo_proveedor=%s otro_proveedor=%s',
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400061'), '-'),
                  coalesce((select d.motivo like '%recibo -3400060%del mismo proveedor aunque se leyó%' from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400061'), false),
                  coalesce((select d.estado from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400062'), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (96, 'el mismo ticket con otro alias del proveedor espera como duplicado', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 97. Sin forma de pago, la cuenta del proveedor SOLO si sus términos dicen
--     crédito: «Contado» no abre una deuda (espera, y el mensaje dice por
--     qué); «Net 30» sí. Y un ticket que trae los 4 últimos de una tarjeta
--     dada de alta se pagó con ella: va a la tarjeta, no al proveedor.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (97, 'sin forma de pago: a cuenta solo con términos de crédito; con los 4 de una tarjeta, a ella',
                                 '-', 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  v_esp := format('contado=pendiente/metodo_pago dice_por_que=t net30=%s tarjeta=2100-9998/recibos.ultimos4 terminos=t,t,f,f,f,f',
                  fn_puente_cuenta_de('cxp'));
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform fn_proveedor_alta('C3 CONTADO', 'Contado');
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400070, 'total', '97.43', 'proveedor', 'C3 CONTADO',
                                                 'metodo_pago', null, 'ultimos4', null));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400071, 'total', '97.44', 'proveedor', 'C3 PRUEBAS SUPPLY',
                                                 'metodo_pago', null, 'ultimos4', null));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400072, 'total', '97.45', 'proveedor', 'C3 PRUEBAS SUPPLY',
                                                 'metodo_pago', null, 'ultimos4', '9998'));
    select format('contado=%s dice_por_que=%s net30=%s tarjeta=%s terminos=%s',
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400070'), '-'),
                  coalesce((select d.motivo like '%«Contado»: no dicen crédito%' from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400070'), false),
                  coalesce((select l.cuenta from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('recibos', '-3400071') and l.monto < 0), '-'),
                  coalesce((select l.cuenta || '/' || (a.procedencia->'reglas'->'metodo_pago'->>'derivada_de')
                              from asiento_lineas l join asientos a on a.id = l.asiento_id
                             where l.asiento_id = pg_temp.c3_vivo('recibos', '-3400072') and l.monto < 0), '-'),
                  (select string_agg(case when fn_puente_terminos_a_cuenta(t) then 't' else 'f' end, ',' order by n)
                     from unnest(array['Net 30', '2% 10 Net 30', 'Contado', 'COD', 'Due on receipt', 'lo que sea']) with ordinality x(t, n)))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (97, 'sin forma de pago: a cuenta solo con términos de crédito; con los 4 de una tarjeta, a ella',
                               v_esp, coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 98. Un cheque que REBOTA: su devolución (fn_cobro_devolver) va en SU
--     fecha, no en la del depósito. El depósito se queda en su día (el
--     banco lo tiene: no se reversa), la devolución sale el día que el
--     banco lo devolvió, y la factura vuelve a quedar por cobrar, con su
--     obra. Un cobro ya devuelto no se anula (MX008: saldría dos veces) ni
--     se devuelve otra vez.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cobro uuid;
  v_dev   jsonb;
  v_a     text;
  v_b     text;
  v_obt   text;
  v_esp   text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (98, 'un cheque rebotado se devuelve en su fecha: el depósito se queda en la suya', '-',
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  v_esp := format('deposito=%s/8000.00 reversos=0 devolucion=%s/-8000.00 factura=8000.00/%s cobrado=0.00 anular=MX008 '
                  'otra_vez=MX008', v_desde + 20, v_desde + 25, v_obra);
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400080, v_obra, 'C3-4080', v_desde + 1, 8000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_cobro := (fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 20)::text, 'monto', '8000.00', 'medio', 'cheque',
                  'referencia', '9001',
                  'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400080, 'monto', '8000.00'))))->>'cobro')::uuid;
    v_dev := fn_cobro_devolver(v_cobro, v_desde + 25, 'c3: el cheque 9001 rebotó', 'C3-MOV-98');
    begin
      perform fn_cobro_anular(v_cobro, 'c3: rebotó');
      v_a := 'anuló';
    exception when others then
      v_a := sqlstate;
    end;
    begin
      perform fn_cobro_devolver(v_cobro, v_desde + 26, 'c3: otra vez', null);
      v_b := 'entró';
    exception when others then
      v_b := sqlstate;
    end;
    execute 'reset role';
    select format('deposito=%s reversos=%s devolucion=%s factura=%s cobrado=%s anular=%s otra_vez=%s',
                  (select a.fecha_contable || '/' || l.monto from asientos a join asiento_lineas l on l.asiento_id = a.id
                    where a.origen_tabla = 'cobros' and a.origen_id = v_cobro::text and a.camino = 'puente'
                      and l.cuenta = fn_puente_cuenta_de('banco')),
                  (select count(*) from asientos a where a.origen_tabla = 'cobros' and a.origen_id = v_cobro::text
                      and a.camino = 'reverso'),
                  (select a.fecha_contable || '/' || l.monto from asientos a join asiento_lineas l on l.asiento_id = a.id
                    where a.origen_tabla = 'cobros_devoluciones' and a.origen_id = v_dev->>'devolucion'
                      and l.cuenta = fn_puente_cuenta_de('banco')),
                  (select sum(l.monto) || '/' || string_agg(distinct coalesce(l.proyecto_id, 'sin obra'), ',')
                     from asiento_lineas l
                    where l.partida_tabla = 'facturas' and l.partida_id = '-3400080' and l.cuenta = fn_puente_cuenta_de('cxc')),
                  (select fc.cobrado_libro from facturas_cobro fc where fc.id = -3400080),
                  v_a, v_b)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (98, 'un cheque rebotado se devuelve en su fecha: el depósito se queda en la suya', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 99. Un mes no se CIERRA con su devengo estándar y el journal de nómina
--     juntos (MX008, y el mensaje dice cómo deshacerlo); deshecho, se
--     cierra. Y un mes que ya quedó cerrado así (antes de esta guarda: se
--     simula apagándola un instante) no se pone en verde al cerrarse: el
--     control devengo lo sigue diciendo, hasta que un asiento lo corrige y
--     lo nombra en su motivo. (13-nov-2026: su journal lleva el origen de la
--     nómina pero NO el id de una corrida de c15 —«c3-pruebas-99a»—: no dice
--     qué horas pagó, con c15 pegada o sin ella. Con el journal de una
--     corrida de verdad el mes se cierra con su devengo al día: la 124.)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_dev    jsonb;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_obt    text;
  v_esp    text := 'cerrar=MX008/dice_como deshacer=reversado cerrar_despues=cerrado cerrado_con_los_dos=f/en_el_cerrado corregido=t';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (99, 'un mes no se cierra con devengo y journal juntos; el cerrado así sigue en rojo', v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  begin
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;   -- antes que el de la cadena (ver la cabecera)
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, co) overriding system value
    values (-3400090, v_desde + 11, v_equipo, v_obra, 8.0, 'c3-pruebas', 'C3-CIE');
    perform fn_horas_aprobar(v_equipo, v_desde + 11, v_desde + 11, '{"ids": [-3400090]}'::jsonb);
    -- a) Cerrar con los dos juntos: no.
    begin
      v_dev := fn_horas_devengar(v_mes);
      perform fn_postear_interno(jsonb_build_object(
        'camino', 'puente', 'fecha', to_char(v_desde + 14, 'YYYY-MM-DD'), 'origen_tabla', 'nomina_corridas',
        'origen_id', 'c3-pruebas-99a', 'descripcion', 'c3-pruebas: journal de nómina (se deshace)',
        'lineas', jsonb_build_array(jsonb_build_object('cuenta', v_mo, 'monto', '240.00', 'proyecto_id', v_obra),
                                    jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-240.00'))));
      begin
        perform pg_temp.c3_cerrar_hasta(v_mes);
        v_a := 'cerrado';
        raise exception using errcode = 'MXT01';
      exception
        when sqlstate 'MXT01' then null;
        when others then v_a := sqlstate || case when sqlerrm like '%fn_horas_devengar(%' then '/dice_como' else '' end;
      end;
      v_b := fn_horas_devengar(v_mes)->>'accion';
      perform pg_temp.c3_cerrar_hasta(v_mes);
      select p.estado into v_c from periodos p where p.periodo = v_mes;
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
    end;
    -- b) Un mes que ya quedó cerrado con los dos (la guarda, apagada).
    v_dev := fn_horas_devengar(v_mes);
    perform fn_postear_interno(jsonb_build_object(
      'camino', 'puente', 'fecha', to_char(v_desde + 14, 'YYYY-MM-DD'), 'origen_tabla', 'nomina_corridas',
      'origen_id', 'c3-pruebas-99b', 'descripcion', 'c3-pruebas: journal de nómina (se deshace)',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', v_mo, 'monto', '240.00', 'proyecto_id', v_obra),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-240.00'))));
    set local lock_timeout = '2s';
    alter table public.periodos disable trigger trg_puente_periodos_devengo;
    perform pg_temp.c3_cerrar_hasta(v_mes);
    alter table public.periodos enable trigger trg_puente_periodos_devengo;
    select case when c.ok then 't' else 'f' end
           || case when c.detalle::text like '%se quedó en el mes cerrado%' then '/en_el_cerrado' else '' end
      into v_d
      from fn_puentes_verificar() c where c.control = 'devengo';
    -- El ajuste, en el mes abierto, que lo nombra.
    perform fn_postear(jsonb_build_object(
      'fecha', to_char((select p.desde from periodos p where p.periodo = v_sig), 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: lo deja dicho (se deshace)',
      'motivo', 'c3: corrige el devengo ' || (v_dev->>'asiento') || ', que convivió con el journal',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', current_setting('mx3.vehiculo'), 'monto', '1.00'),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-1.00'))));
    select case when c.ok then 't' else 'f' end into v_e from fn_puentes_verificar() c where c.control = 'devengo';
    v_obt := format('cerrar=%s deshacer=%s cerrar_despues=%s cerrado_con_los_dos=%s corregido=%s', v_a, v_b, v_c, v_d, v_e);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := 'omitida: periodos en uso (lock_timeout)';
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  if v_obt like 'omitida:%' then
    insert into _pruebas values (99, 'un mes no se cierra con devengo y journal juntos; el cerrado así sigue en rojo', v_esp,
                                 v_obt, null);
  else
    insert into _pruebas values (99, 'un mes no se cierra con devengo y journal juntos; el cerrado así sigue en rojo', v_esp,
                                 coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
  end if;
end $$;

-- 100. Un asiento a mano marcado ajuste_cpa del MISMO ejercicio no exime a
--      la mano de obra: sueldos (5000), la parte de Edgar (5001) y el
--      burden (5015) pagados del banco salen en rojo igual que si fuera
--      normal. El ajuste que solo reclasifica entre costos (sin dinero ni
--      pasivos) sigue en verde (el control no lo nombra: en un libro que ya
--      lo tenía en rojo por otros asientos, no está entre ellos).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mes   text := nullif(current_setting('mx3.mes', true), '');
  v_sig   text := nullif(current_setting('mx3.sig', true), '');
  v_mat   text := current_setting('mx3.material', true);
  v_fecha date;
  v_num   text;
  v_a     text;
  v_b     text;
  v_rec   text;
  v_obt   text;
  v_esp   text := 'ajuste_mismo_ejercicio=f/nombrado reclasificacion=t';
begin
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (100, 'mano de obra: un ajuste_cpa del mismo ejercicio no la exime', v_esp,
                                 'omitida: falta dueño, obra, o el mes abierto y el siguiente', null);
    return;
  end if;
  begin
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;   -- antes que el de la cadena (ver la cabecera)
    perform pg_temp.c3_cerrar_hasta(v_mes);
    select p.desde into v_fecha from periodos p where p.periodo = v_sig;
    begin
      v_num := fn_postear(jsonb_build_object(
        'tipo', 'ajuste_cpa', 'afecta_periodo', v_mes, 'motivo', 'c3: sueldos del mes pagados con cheque',
        'fecha', to_char(v_fecha, 'YYYY-MM-DD'), 'descripcion', 'c3-pruebas: sueldos pagados con cheque (se deshace)',
        'lineas', jsonb_build_array(jsonb_build_object('cuenta', '5000', 'monto', '1500.00', 'proyecto_id', v_obra),
                                    jsonb_build_object('cuenta', '5001', 'monto', '900.00', 'proyecto_id', v_obra),
                                    jsonb_build_object('cuenta', '5015', 'monto', '300.00'),
                                    jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-2700.00'))))->>'numero';
      select case when c.ok then 't' else 'f' end
             || case when c.detalle->'asientos' ? v_num then '/nombrado' else '' end
        into v_a
        from fn_puentes_verificar() c where c.control = 'mano_de_obra';
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
    end;
    v_rec := fn_postear(jsonb_build_object(
      'tipo', 'ajuste_cpa', 'afecta_periodo', v_mes, 'motivo', 'c3: era material, no mano de obra',
      'fecha', to_char(v_fecha, 'YYYY-MM-DD'), 'descripcion', 'c3-pruebas: reclasificación (se deshace)',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', '5000', 'monto', '-100.00', 'proyecto_id', v_obra),
                                  jsonb_build_object('cuenta', v_mat, 'monto', '100.00', 'proyecto_id', v_obra))))->>'numero';
    select case when c.ok or not (coalesce(c.detalle->'asientos', '[]'::jsonb) ? v_rec) then 't' else 'f' end into v_b
      from fn_puentes_verificar() c where c.control = 'mano_de_obra';
    v_obt := format('ajuste_mismo_ejercicio=%s reclasificacion=%s', coalesce(v_a, '-'), coalesce(v_b, '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (100, 'mano de obra: un ajuste_cpa del mismo ejercicio no la exime', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 101. Una factura CON retención que el GC paga entera: el MX008 de
--      fn_cobro_registrar dice que lo que sobra es su retención (una
--      segunda aplicación con es_retencion), no «déjalo de anticipo». Y un
--      anticipo que sí era la retención se aplica a ella
--      (fn_anticipo_aplicar con es_retencion): sin la marca, el mensaje lo
--      dice; con ella, sale del anticipo y salda 1120. Antes: 1120 se
--      quedaba con la retención ya cobrada, y el anticipo no se podía
--      aplicar («tiene abiertos 0.00»).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cobro uuid;
  v_a     text;
  v_b     text;
  v_c     text;
  v_obt   text;
  v_esp   text := 'todo_junto=MX008/es_su_retencion sin_marca=MX008/aplicalo_a_ella con_marca=entró 1110=0.00 1120=0.00 '
                  'anticipo=0.00';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (101, 'retención cobrada con la factura: el mensaje la nombra y el anticipo se le aplica', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400110, v_obra, 'C3-4110', v_desde + 1, 3200.50, 320.05);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 20)::text, 'monto', '3200.50', 'medio', 'cheque',
                'referencia', '9101',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400110, 'monto', '3200.50'))));
      v_a := 'entró';
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_a := sqlstate || case when sqlerrm like '%"es_retencion": true%' and sqlerrm not like '%anticipo%'
                                               then '/es_su_retencion' else '' end;
    end;
    -- Como hacía Edgar siguiendo el mensaje de antes: lo que sobra, de anticipo.
    v_cobro := (fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 20)::text, 'monto', '3200.50', 'medio', 'cheque',
                  'referencia', '9101',
                  'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400110, 'monto', '2880.45'),
                                                    jsonb_build_object('proyecto_id', v_obra, 'monto', '320.05'))))->>'cobro')::uuid;
    begin
      perform fn_anticipo_aplicar(v_cobro, -3400110, '320.05', v_desde + 20);
      v_b := 'entró';
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_b := sqlstate || case when sqlerrm like '%aplícalo a ella%' then '/aplicalo_a_ella' else '' end;
    end;
    begin
      perform fn_anticipo_aplicar(v_cobro, -3400110, '320.05', v_desde + 20, true);
      v_c := 'entró';
    exception when others then
      v_c := sqlstate || ' ' || left(sqlerrm, 60);
    end;
    execute 'reset role';
    v_obt := format('todo_junto=%s sin_marca=%s con_marca=%s 1110=%s 1120=%s anticipo=%s', v_a, v_b, v_c,
                    pg_temp.c3_saldo(fn_puente_cuenta_de('cxc'), 'facturas', '-3400110'),
                    pg_temp.c3_saldo(fn_puente_cuenta_de('retencion_cxc'), 'facturas', '-3400110'),
                    pg_temp.c3_saldo(fn_puente_cuenta_de('cxc'), 'cobros', v_cobro::text));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (101, 'retención cobrada con la factura: el mensaje la nombra y el anticipo se le aplica', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 102. facturas_cobro con un cobro PARCIAL no dice «cuadra»: el libro tiene
--      3000 cobrados y la app nada (su casilla no lleva parciales): el
--      aviso dice que lo cobrado es distinto, y que lo que casa con el banco
--      es lo del libro.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'app=0.00 libro=3000.00 saldo=5000.00 aviso=cobrado_distinto/parcial';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (102, 'facturas_cobro: un cobro parcial no «cuadra»', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400120, v_obra, 'C3-4120', v_desde + 1, 8000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 12)::text, 'monto', '3000.00', 'medio', 'cheque',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400120, 'monto', '3000.00'))));
    execute 'reset role';
    select format('app=%s libro=%s saldo=%s aviso=%s', coalesce(fc.cobrado_app, 0.00), fc.cobrado_libro, fc.saldo_libro,
                  case when fc.aviso like 'cobrado distinto%cobro parcial%' then 'cobrado_distinto/parcial' else fc.aviso end)
      into v_obt
      from facturas_cobro fc where fc.id = -3400120;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (102, 'facturas_cobro: un cobro parcial no «cuadra»', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 103. Una factura es UNA partida por cobrar, con la obra de la factura:
--      una línea de 1110 contra facturas/<id> sin obra (una apertura que no
--      la trae) no entra (MX006, y el mensaje dice la obra); con su obra sí,
--      y su cobro de octubre la salda entera: cxc_abierta no la enseña
--      partida en dos (+2000 sin obra desde el 30-sep y −2000 en la obra).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_a     text;
  v_b     text;
  v_obt   text;
  v_esp   text := 'sin_obra=MX006/dice_la_obra con_obra=entró cobro=entró abiertas=0 por_obra=0.00/0.00';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (103, 'una factura, una partida, una obra: la apertura sin obra no entra', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400130, v_obra, 'C3-4130', fn_puente_corte() - 10, 2000.00, 0);
    begin
      v_a := pg_temp.c3_apertura('facturas', '-3400130', fn_puente_cuenta_de('cxc'), -2000.00, null, null);
      v_a := coalesce('entró ' || v_a, 'omitida: sin apertura');
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
      when others then v_a := sqlstate || case when sqlerrm like '%' || v_obra || '%' then '/dice_la_obra' else '' end;
    end;
    if v_a = 'omitida: sin apertura' then
      v_obt := v_a;
      raise exception using errcode = 'MXT00';
    end if;
    v_b := case when pg_temp.c3_apertura('facturas', '-3400130', fn_puente_cuenta_de('cxc'), -2000.00, null, null, v_obra) is not null
                then 'entró' else '-' end;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 7)::text, 'monto', '2000.00', 'medio', 'cheque',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400130, 'monto', '2000.00'))));
    execute 'reset role';
    v_obt := format('sin_obra=%s con_obra=%s cobro=entró abiertas=%s por_obra=%s/%s', v_a, v_b,
                    (select count(*) from cxc_abierta c where c.partida_tabla = 'facturas' and c.partida_id = '-3400130'),
                    (select coalesce(sum(l.monto), 0.00) from asiento_lineas l
                      where l.partida_tabla = 'facturas' and l.partida_id = '-3400130' and l.proyecto_id = v_obra),
                    (select coalesce(sum(l.monto), 0.00) from asiento_lineas l
                      where l.partida_tabla = 'facturas' and l.partida_id = '-3400130' and l.proyecto_id is null));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  if v_obt like 'omitida:%' then
    insert into _pruebas values (103, 'una factura, una partida, una obra: la apertura sin obra no entra', v_esp, v_obt, null);
  else
    insert into _pruebas values (103, 'una factura, una partida, una obra: la apertura sin obra no entra', v_esp,
                                 coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
  end if;
end $$;

-- 104. Una tarjeta o el efectivo no pagan desde un pasivo de NÓMINA (2220,
--      el 941; 2230, el RT-6) ni desde un préstamo (25xx): la guarda de las
--      reglas los rechaza (MX004). Una 2100-XXXX, un banco y el bolsillo de
--      Edgar sí.
do $$
declare
  v_dueno    uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_prestamo text;
  v_a        text;
  v_b        text;
  v_c        text;
  v_d        text;
  v_e        text;
  v_obt      text;
  v_esp      text := 'tarjeta_2220=MX004 efectivo_2230=MX004 prestamo=MX004 tarjeta_2900=entró efectivo_banco=entró reglas=t';
begin
  select c.codigo into v_prestamo from cuentas c
   where c.codigo like '25%' and c.tipo = 'pasivo' and c.imputable and c.activa order by c.codigo limit 1;
  if v_dueno is null or v_prestamo is null or not exists (select 1 from cuentas where codigo = '2220')
     or not exists (select 1 from cuentas where codigo = '2230') then
    insert into _pruebas values (104, 'una tarjeta o el efectivo no pagan desde un pasivo de nómina ni un préstamo', v_esp,
                                 'omitida: falta dueño, 2220, 2230 o un préstamo 25xx', null);
    return;
  end if;
  begin
    begin perform fn_tarjeta_alta('5555', '2220', 'c3-pruebas'); v_a := 'entró';
    exception when others then v_a := sqlstate; end;
    begin perform fn_mapeo_metodo_pago('c3 cash', 'efectivo', '2230'); v_b := 'entró';
    exception when others then v_b := sqlstate; end;
    begin perform fn_tarjeta_alta('5557', v_prestamo, 'c3-pruebas'); v_c := 'entró';
    exception when others then v_c := sqlstate; end;
    begin perform fn_tarjeta_alta('5556', fn_puente_cuenta_de('reembolso_dueno'), 'c3-pruebas: personal de Edgar'); v_d := 'entró';
    exception when others then v_d := sqlstate; end;
    begin perform fn_mapeo_metodo_pago('c3 cash', 'efectivo', fn_puente_cuenta_de('banco')); v_e := 'entró';
    exception when others then v_e := sqlstate; end;
    v_obt := format('tarjeta_2220=%s efectivo_2230=%s prestamo=%s tarjeta_2900=%s efectivo_banco=%s reglas=%s', v_a, v_b, v_c, v_d,
                    v_e, coalesce((select case when c.ok then 't' else 'f' end from fn_puentes_verificar() c
                                    where c.control = 'reglas'), '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (104, 'una tarjeta o el efectivo no pagan desde un pasivo de nómina ni un préstamo', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 105. El asiento de un PUENTE no se corrige a mano: fn_reversar sobre el de
--      un recibo, una factura o un cobro → MX007, y el mensaje dice el
--      camino bueno (fn_recibo_anular, la nota de crédito, fn_cobro_anular
--      o fn_cobro_devolver); tampoco se sustituye con fn_postear. Nada
--      cambia, y el siguiente backfill no pone nada doble. Antes: el
--      backfill volvía a postear el papel y la corrección quedaba doble.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_cobro uuid;
  v_ar    uuid;
  v_af    uuid;
  v_ac    uuid;
  v_a     text;
  v_b     text;
  v_c     text;
  v_d     text;
  v_obt   text;
  v_esp   text := 'recibo=MX007/anular factura=MX007/nota cobro=MX007/anular_o_devolver sustituir=MX007 backfill=1/0,1/0,1/0';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (105, 'el asiento de un puente no se reversa a mano: MX007 con el camino bueno', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400150, 'total', '245.37'));
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400151, v_obra, 'C3-4151', v_desde + 1, 1000.00, 0);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_cobro := (fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 8)::text, 'monto', '1000.00', 'medio', 'cheque',
                  'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400151, 'monto', '1000.00'))))->>'cobro')::uuid;
    execute 'reset role';
    v_ar := pg_temp.c3_vivo('recibos', '-3400150');
    v_af := pg_temp.c3_vivo('facturas', '-3400151');
    v_ac := pg_temp.c3_vivo('cobros', v_cobro::text);
    execute 'set local role authenticated';
    begin
      perform fn_reversar(v_ar, 'c3: mal clasificado');
      v_a := 'entró';
    exception when others then
      v_a := sqlstate || case when sqlerrm like '%fn_recibo_anular(-3400150%' then '/anular' else '' end;
    end;
    begin
      perform fn_reversar(v_af, 'c3: era una orden de cambio');
      v_b := 'entró';
    exception when others then
      v_b := sqlstate || case when sqlerrm like '%fn_factura_anular(-3400151%' then '/nota' else '' end;
    end;
    begin
      perform fn_reversar(v_ac, 'c3: la cuenta equivocada');
      v_c := 'entró';
    exception when others then
      v_c := sqlstate || case when sqlerrm like '%fn_cobro_anular(%' and sqlerrm like '%fn_cobro_devolver(%' then '/anular_o_devolver'
                              else '' end;
    end;
    begin
      perform fn_postear(jsonb_build_object(
        'fecha', to_char(v_desde + 4, 'YYYY-MM-DD'), 'descripcion', 'c3: corregido a mano',
        'origen_tabla', 'recibos', 'origen_id', '-3400150', 'sustituye_a', v_ar,
        'lineas', jsonb_build_array(jsonb_build_object('cuenta', current_setting('mx3.material'), 'monto', '245.37',
                                                       'proyecto_id', v_obra),
                                    jsonb_build_object('cuenta', '2100-9998', 'monto', '-245.37'))));
      v_d := 'entró';
    exception when others then
      v_d := sqlstate;
    end;
    perform fn_puentes_correr();
    execute 'reset role';
    v_obt := format('recibo=%s factura=%s cobro=%s sustituir=%s backfill=%s,%s,%s', v_a, v_b, v_c, v_d,
                    pg_temp.c3_cuantos('recibos', '-3400150'), pg_temp.c3_cuantos('facturas', '-3400151'),
                    pg_temp.c3_cuantos('cobros', v_cobro::text));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (105, 'el asiento de un puente no se reversa a mano: MX007 con el camino bueno', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 106. Antes de mirar si un recibo es un DUPLICADO, su puente toma los
--      candados de su foto y de su ticket (en su cajón: 820260925 y
--      hashtext & 511): dos lecturas del mismo ticket que confirman a la
--      vez se esperan, y la segunda ve a la primera (c3-concurrencia.sh,
--      escenario 9, lo prueba con dos sesiones). Aquí: pasado el puente de
--      un recibo, esta transacción tiene los dos (sin los cajones que las
--      pruebas toman antes: c3_inmediato(false)). Y las pruebas los piden
--      en el orden de la app (ver c3_candados_recibos): c3_inmediato toma
--      los 512 antes que nada, y pedirlos con la cadena ya tomada (un
--      asiento a mano) o con periodos es MXT10. Antes una prueba que
--      posteaba y después subía un recibo los pedía al revés, y con la app
--      subiendo tickets a la vez Postgres cortaba a uno de los dos.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_c     text;
  v_cad   text;
  v_per   text;
  v_esp   text := 'ticket=t foto=t pruebas: cajones=512 cadena=MXT10 periodos=MXT10';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (106, 'el puente de un recibo toma los candados de su foto y su ticket antes de mirar', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato(false);
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400160, 'total', '99.10', 'num_recibo', 'C3-T-106'));
    select format('ticket=%s foto=%s',
                  exists (select 1 from pg_locks l
                           where l.locktype = 'advisory' and l.pid = pg_backend_pid() and l.granted
                             and l.classid::bigint = 820260925
                             and l.objid::bigint = (hashtext('recibo.ticket:' || fn_puente_recibo_ticket('C3-T-106', 99.10)) & 511)),
                  exists (select 1 from pg_locks l
                           where l.locktype = 'advisory' and l.pid = pg_backend_pid() and l.granted
                             and l.classid::bigint = 820260925
                             and l.objid::bigint = (hashtext('recibo.ruta:recibos/c3-pruebas/-3400160.jpg') & 511)))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  -- Las pruebas: los 512 cajones con c3_inmediato.
  begin
    perform pg_temp.c3_inmediato();
    select count(*)::text into v_c
      from pg_locks l
     where l.pid = pg_backend_pid() and l.granted and l.locktype = 'advisory'
       and l.classid::bigint = 820260925 and l.objsubid = 2;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_c := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  -- Tarde: con la cadena ya tomada.
  begin
    perform fn_postear(jsonb_build_object('fecha', v_desde::text, 'descripcion', 'c3-pruebas: toma la cadena',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', current_setting('mx3.vehiculo'), 'monto', '1.00'),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-1.00'))));
    perform pg_temp.c3_candados_recibos();
    v_cad := 'los tomó';
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_cad := sqlstate;
  end;
  -- Tarde: con periodos ya tomado.
  begin
    lock table public.periodos in exclusive mode;
    perform pg_temp.c3_candados_recibos();
    v_per := 'los tomó';
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_per := sqlstate;
  end;
  v_obt := format('%s pruebas: cajones=%s cadena=%s periodos=%s', coalesce(v_obt, '-'), coalesce(v_c, '-'), coalesce(v_cad, '-'),
                  coalesce(v_per, '-'));
  insert into _pruebas values (106, 'el puente de un recibo toma los candados de su foto y su ticket antes de mirar', v_esp,
                               v_obt, v_obt = v_esp);
end $$;

-- 107. Un recibo que la LECTURA deja en total 0 (o que redondea a 0) y que
--      nunca entró al libro no desaparece callado: espera
--      (pendiente/total_cero) con la pregunta, igual si lo escribe cerebro
--      con service_role. El 0 que teclea Edgar con ✎ sigue siendo anularlo
--      (no_aplica), y el de uno que ya estaba en el libro lo reversa.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'lectura=pendiente/total_cero pregunta=t cerebro=pendiente/total_cero edgar=no_aplica/total_cero asientos=2/1';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (107, 'total 0 de la lectura: espera con la pregunta; el 0 de Edgar anula', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400170, 'total', '0.004', 'subtotal', '229.32', 'tax', '16.05'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400171, 'total', '50.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400172, 'total', null, 'estado', 'por_leer', 'metodo_pago', null,
                                                 'ultimos4', null));
    perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
    execute 'set local role service_role';
    update recibos set estado = 'leido', total = 0, subtotal = 229.32, tax = 16.05, metodo_pago = 'credito',
                       ultimos4 = '9998'
     where id = -3400172;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    update recibos set proveedor = 'C3 PRUEBAS SUPPLY', notas = 'c3: no va', total = 0, estado = 'leido' where id = -3400171;
    execute 'reset role';
    select format('lectura=%s pregunta=%s cerebro=%s edgar=%s asientos=%s',
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400170'), '-'),
                  coalesce((select d.motivo like '%¿la lectura no leyó el total?%fn_recibo_anular(-3400170%' from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400170'), false),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400172'), '-'),
                  coalesce((select d.estado || '/' || d.codigo from puente_documentos d
                             where d.tabla = 'recibos' and d.documento_id = '-3400171'), '-'),
                  pg_temp.c3_cuantos('recibos', '-3400171'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (107, 'total 0 de la lectura: espera con la pregunta; el 0 de Edgar anula', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 108. El backfill no vuelve a PLANEAR lo que no cambió: cada recibo
--      contabilizado cuyo papel es el de su asiento (y sin nada en la
--      bandeja) cuenta como «sin_cambios» sin pasar por su plan; y la
--      búsqueda de duplicados va por índice (recibos_ticket_idx,
--      recibos_ruta_idx). Antes, con 3.000 recibos, «reintentar puente» se
--      cortaba a los 8 s. (La prueba de volumen, con 3.000 recibos como
--      authenticated y 8 s de tope, es c3-volumen.sh.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_quietos int;
  v_res   jsonb;
  v_obt   text;
  v_esp   text := 'sin_cambios=todos_los_quietos indices=t/t';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (108, 'el backfill no vuelve a planear lo que no cambió; duplicados por índice', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400180, 'total', '11.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400181, 'total', '12.00'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400182, 'total', '13.00'));
    select count(*) into v_quietos
      from recibos r
      join puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text
     where r.contabilizado_en is not null and d.estado = 'contabilizado' and d.codigo is null;
    v_res := fn_puentes_correr();
    -- (Desde la ronda 3 de c4 también se saltan las facturas, los cobros…
    -- que no cambiaron: los recibos se cuentan aparte, en
    -- sin_cambios_por_tabla.)
    v_obt := format('sin_cambios=%s indices=%s/%s',
                    case when (v_res->'sin_cambios_por_tabla'->>'recibos')::int = v_quietos and v_quietos >= 3
                         then 'todos_los_quietos'
                         else format('%s de %s', v_res->'sin_cambios_por_tabla'->>'recibos', v_quietos) end,
                    to_regclass('public.recibos_ticket_idx') is not null, to_regclass('public.recibos_ruta_idx') is not null);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (108, 'el backfill no vuelve a planear lo que no cambió; duplicados por índice', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 109. Una foto, un recibo VIVO por obra: recibos_ruta_unica es por (foto,
--      obra) —un ticket repartido es la misma foto en otra obra, prueba
--      112— y deja fuera a los
--      anulados (un recibo anulado se queda con su foto como rastro, y
--      contarlo dejaba sin índice, para siempre, a la base que alguna vez
--      tuvo la misma foto dos veces). Y la foto de un anulado no se le da a
--      un recibo nuevo (la guarda lo dice).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_a     text;
  v_obt   text;
  v_esp   text := 'indice=unico/sin_anulados/por_obra foto_de_anulado=MX003';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (109, 'recibos_ruta_unica deja fuera a los anulados', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400190, 'total', '19.00', 'ruta', 'recibos/c3-pruebas/r109.jpg'));
    perform fn_recibo_anular(-3400190, 'c3: repetido');
    begin
      perform pg_temp.c3_recibo(jsonb_build_object('id', -3400191, 'total', '19.00', 'ruta', 'recibos/c3-pruebas/r109.jpg'));
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
    end;
    select format('indice=%s foto_de_anulado=%s',
                  coalesce((select case when i.indisunique then 'unico' else 'no_unico' end
                                   || case when pg_get_indexdef(i.indexrelid) like '%anulado%' then '/sin_anulados' else '/con_anulados' end
                                   || case when pg_get_indexdef(i.indexrelid) like '%proyecto_id%' then '/por_obra' else '/por_foto' end
                              from pg_index i where i.indexrelid = to_regclass('public.recibos_ruta_unica')), 'no_existe'),
                  v_a)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (109, 'recibos_ruta_unica deja fuera a los anulados', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 110. El SQL que da la bandeja se pega TAL CUAL aunque el papel traiga un
--      apóstrofo (Lowe's): va entre comillas bien escapadas. Se ejecuta el
--      que da para dar de alta al proveedor y el de la categoría, y el
--      recibo entra.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_sql   text;
  v_a     text;
  v_b     text;
  v_obt   text;
  v_esp   text := 'proveedor=pendiente/proveedor su_sql=corre categoria=pendiente/categoria su_sql=corre recibo=contabilizado';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (110, 'el SQL de la bandeja se pega tal cual con un apóstrofo (Lowe''s)', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400200, 'total', '88.20', 'proveedor', 'Lowe''s c3',
                                                 'metodo_pago', 'cuenta_proveedor', 'ultimos4', null));
    select d.estado || '/' || d.codigo, substring(d.motivo from '(select fn_proveedor_alta\(.*?\);)')
      into v_a, v_sql
      from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3400200';
    begin
      execute v_sql;
      v_a := v_a || ' su_sql=corre';
    exception when others then
      v_a := v_a || ' su_sql=' || sqlstate;
    end;
    delete from mapeo_categoria_recibo where categoria = 'otro';   -- una categoría sin regla
    update recibos set categoria = 'otro' where id = -3400200;
    select d.estado || '/' || d.codigo, substring(d.motivo from '(select fn_mapeo_categoria\(.*?\);)')
      into v_b, v_sql
      from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3400200';
    begin
      execute replace(v_sql, ', cuenta)', ', ' || quote_literal(current_setting('mx3.material')) || ')');
      v_b := v_b || ' su_sql=corre';
    exception when others then
      v_b := v_b || ' su_sql=' || sqlstate;
    end;
    perform fn_puente_recibo(-3400200, 'correr');
    v_obt := format('proveedor=%s categoria=%s recibo=%s', v_a, v_b,
                    coalesce((select d.estado from puente_documentos d
                               where d.tabla = 'recibos' and d.documento_id = '-3400200'), '-'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (110, 'el SQL de la bandeja se pega tal cual con un apóstrofo (Lowe''s)', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 111. Las horas del equipo tienen MEDIDA y Edgar aprueba LO QUE VIO: un
--      reporte de 4000 h, uno negativo o uno que pasa de 24 en el día no
--      entran (22023). Aprobar sin decir lo que se vio no aprueba nada
--      (22023); si alguien reportó entre medias, MX008 y nada aprobado; con
--      lo que hay, sí, y devuelve los reportes. Y unas horas fuera de
--      medida que haya escrito el dueño no entran al devengo (van a
--      «fuera»); en producción la tabla ni las deja escribir (su CHECK
--      horas_horas_check: más de 0 y hasta 16 por reporte), y entonces la
--      prueba dice «la_base_no_la_deja».
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes', true), '');
  v_visto  jsonb;
  v_ap     jsonb;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_obt    text;
  v_esp    text := 'cuatro_mil=22023 negativa=22023 mas_de_24=22023 sin_visto=22023 visto_viejo=MX008/0 aprobadas=t fuera_de_medida=la_base_no_la_deja';
  v_fuera  text;
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (111, 'horas con medida; se aprueba lo que se vio', v_esp,
                                 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas) overriding system value values (-3400210, v_desde + 22, v_equipo, v_obra, 4000, 'c3');
      v_a := 'entró';
    exception when others then v_a := sqlstate; end;
    begin
      insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas) overriding system value values (-3400211, v_desde + 22, v_equipo, v_obra, -300, 'c3');
      v_b := 'entró';
    exception when others then v_b := sqlstate; end;
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas) overriding system value values (-3400212, v_desde + 22, v_equipo, v_obra, 16, 'c3');
    begin
      insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas) overriding system value values (-3400213, v_desde + 22, v_equipo, v_obra, 9, 'c3');
      v_c := 'entró';
    exception when others then v_c := sqlstate; end;
    execute 'reset role';
    -- Lo que la pantalla de Edgar enseña.
    select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb)) into v_visto
      from horas h where h.usuario_id = v_equipo and h.fecha between v_desde + 22 and v_desde + 23 and h.aprobado_el is null;
    -- Entre medias, el trabajador reporta otra.
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas) overriding system value values (-3400214, v_desde + 23, v_equipo, v_obra, 2, 'c3');
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_horas_aprobar(v_equipo, v_desde + 22, v_desde + 23);
      v_d := 'entró';
    exception when others then v_d := sqlstate; end;
    begin
      perform fn_horas_aprobar(v_equipo, v_desde + 22, v_desde + 23, v_visto);
      v_e := 'entró';
    exception when others then
      v_e := sqlstate || '/' || (select count(*) from horas h where h.id in (-3400212, -3400214) and h.aprobado_el is not null);
    end;
    v_ap := fn_horas_aprobar(v_equipo, v_desde + 22, v_desde + 23,
              (select jsonb_build_object('ids', coalesce(jsonb_agg(h.id order by h.id), '[]'::jsonb))
                 from horas h where h.usuario_id = v_equipo and h.fecha between v_desde + 22 and v_desde + 23 and h.aprobado_el is null));
    execute 'reset role';
    -- Unas del dueño (el SQL Editor), aprobadas y fuera de medida: si la
    -- tabla las deja escribir, el devengo las aparta; si no, ni existen.
    begin
      insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, aprobado_el) overriding system value
      values (-3400215, v_desde + 24, v_equipo, v_obra, -5, 'c3: fuera de medida', now());
      v_fuera := case when (fn_puente_devengo_plan(v_mes)->'fuera'->>'fuera_de_medida') = '1' then 'la_aparta_el_devengo'
                      else 'entró_al_devengo' end;
    exception when check_violation then
      v_fuera := 'la_base_no_la_deja';
    end;
    v_obt := format('cuatro_mil=%s negativa=%s mas_de_24=%s sin_visto=%s visto_viejo=%s aprobadas=%s fuera_de_medida=%s',
                    v_a, v_b, v_c, v_d, v_e,
                    (v_ap->'ids') @> '[-3400212, -3400214]'::jsonb,
                    v_fuera);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (111, 'horas con medida; se aprueba lo que se vio', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;


-- 112. Un ticket REPARTIDO entre obras (24-sep: producción tenía cuatro,
--      p. ej. CES CWD/004675 entre Dejeneffe y Rambuild MLK): Edgar sube la
--      misma foto en un recibo de otra obra con su parte del total, y las
--      dos partes entran, cada una a su obra; el control duplicados sigue en
--      verde. La misma foto otra vez en la MISMA obra no entra (MX003); en
--      otra obra pero por el MISMO total espera como duplicado; y el equipo
--      no usa la foto de otro recibo (42501).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obra2  text;
  v_obra3  text;
  v_a      text;
  v_b      text;
  v_c      text;
  v_obt    text;
  v_esp    text := 'reparto=contabilizado:50.00 original=contabilizado:245.37 misma_obra=MX003 mismo_total=pendiente/duplicado '
                   'equipo=42501/foto control=t indice=t';
begin
  select p.id into v_obra2 from proyectos p where p.id <> v_obra and nullif(btrim(p.tipo), '') is not null order by p.id limit 1;
  select p.id into v_obra3 from proyectos p where p.id not in (v_obra, coalesce(v_obra2, '')) and nullif(btrim(p.tipo), '') is not null
   order by p.id limit 1;
  if v_dueno is null or v_equipo is null or v_obra is null or v_obra2 is null or v_obra3 is null or v_desde is null then
    insert into _pruebas values (112, 'un ticket repartido entre obras entra en cada una; el duplicado no', v_esp,
                                 'omitida: falta dueño, alguien del equipo, tres obras o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3400300, 'total', '245.37', 'ruta', 'recibos/c3-pruebas/r112.jpg',
                                                 'num_recibo', 'C3-REP-112'));
    -- Edgar, por la app: la otra parte del ticket, a otra obra.
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, num_recibo,
                         metodo_pago, ultimos4) overriding system value
    values (-3400301, v_obra2, 'recibos/c3-pruebas/r112.jpg', 50.00, 'C3 PRUEBAS SUPPLY', 'c3: PARTE de C3-REP-112 repartido',
            'leido', v_dueno, ((v_desde + 4) + time '12:00') at time zone 'America/New_York', v_desde + 4, 'material', 'C3-REP-112',
            'credito', '9998');
    begin
      insert into recibos (id, proyecto_id, ruta, total, proveedor, estado, autor_id, fecha, categoria, metodo_pago, ultimos4)
      overriding system value
      values (-3400302, v_obra, 'recibos/c3-pruebas/r112.jpg', 60.00, 'C3 PRUEBAS SUPPLY', 'leido', v_dueno, v_desde + 4,
              'material', 'credito', '9998');
      v_a := 'entró';
    exception when others then
      v_a := sqlstate;
    end;
    insert into recibos (id, proyecto_id, ruta, total, proveedor, estado, autor_id, creado, fecha, categoria, num_recibo,
                         metodo_pago, ultimos4) overriding system value
    values (-3400303, v_obra3, 'recibos/c3-pruebas/r112.jpg', 245.37, 'C3 PRUEBAS SUPPLY', 'leido', v_dueno,
            ((v_desde + 4) + time '12:00') at time zone 'America/New_York', v_desde + 4, 'material', 'C3-REP-112-B',
            'credito', '9998');
    execute 'reset role';
    -- El equipo, con la foto de ese ticket, a otra obra.
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    begin
      insert into recibos (id, proyecto_id, ruta, notas, autor_id) overriding system value
      values (-3400304, v_obra2, 'recibos/c3-pruebas/r112.jpg', 'c3', v_equipo);
      v_b := 'entró';
    exception when others then
      v_b := sqlstate || case when sqlerrm like '%foto%' then '/foto' else '' end;
    end;
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    select format('reparto=%s original=%s misma_obra=%s mismo_total=%s equipo=%s control=%s indice=%s',
                  (select d.estado || ':' || coalesce((select l.monto::text from asiento_lineas l
                                                        where l.asiento_id = r.contabilizado_en and l.monto > 0 limit 1), '-')
                     from puente_documentos d join recibos r on r.id::text = d.documento_id
                    where d.tabla = 'recibos' and d.documento_id = '-3400301'),
                  (select d.estado || ':' || coalesce((select l.monto::text from asiento_lineas l
                                                        where l.asiento_id = r.contabilizado_en and l.monto > 0 limit 1), '-')
                     from puente_documentos d join recibos r on r.id::text = d.documento_id
                    where d.tabla = 'recibos' and d.documento_id = '-3400300'),
                  v_a,
                  (select d.estado || '/' || d.codigo from puente_documentos d
                    where d.tabla = 'recibos' and d.documento_id = '-3400303'),
                  v_b,
                  (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'duplicados'),
                  to_regclass('public.recibos_ruta_unica') is not null)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (112, 'un ticket repartido entre obras entra en cada una; el duplicado no', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;


-- 113. Las policies de lectura de las tablas de c3 (A.7) son «(select
--      es_dueno())», como la del libro: el dueño lee y el equipo lee 0
--      filas (igual que antes), pero Postgres evalúa es_dueno() una vez
--      por consulta y no por fila (c4 lo necesita para no pasar del tope de
--      la API). Antes de este cambio la forma salía 0/15.
do $$
declare
  v_dueno  uuid;
  v_equipo uuid;
  v_forma  text;
  v_eq     bigint;
  v_du     bigint;
  v_obt    text;
  v_esp    text := 'forma=15/15 equipo=0 dueno=1';
begin
  select id into v_dueno from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1;
  select id into v_equipo from perfiles where rol <> 'dueno' and coalesce(activo, true) order by creado limit 1;
  if v_dueno is null or v_equipo is null then
    insert into _pruebas values (113, 'las policies de c3 se evalúan una vez por consulta (select es_dueno()) y dicen lo mismo', v_esp,
                                 'omitida: falta el dueño o alguien del equipo', null);
    return;
  end if;
  begin
    select count(*) filter (where regexp_replace(pl.qual, '[[:space:]]', '', 'g') = '(SELECTes_dueno()ASes_dueno)') || '/' || count(*)
      into v_forma
      from pg_policies pl
     where pl.schemaname = 'public' and pl.policyname = pl.tablename || '_dueno'
       and pl.tablename in ('puente_cuentas', 'mapeo_categoria_recibo', 'mapeo_metodo_pago', 'mapeo_tipo_proyecto', 'tarjetas',
                            'proveedores', 'proveedores_alias', 'puente_reglas_historial', 'cobros', 'aplicaciones_cobro',
                            'notas_credito', 'puente_documentos', 'horas_aprobaciones', 'puente_revisados', 'cobros_devoluciones');
    perform fn_proveedor_alta('C3 PRUEBAS POLICY', 'Net 30');
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    select count(*) into v_eq from proveedores where nombre = 'C3 PRUEBAS POLICY';
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    select count(*) into v_du from proveedores where nombre = 'C3 PRUEBAS POLICY';
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    v_obt := format('forma=%s equipo=%s dueno=%s', v_forma, v_eq, v_du);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (113, 'las policies de c3 se evalúan una vez por consulta (select es_dueno()) y dicen lo mismo', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;


-- 114. «Reintentar puente» (fn_puentes_correr) tampoco vuelve a PLANEAR
--      las facturas, los cobros ni los trabajos externos que no cambiaron
--      (los recibos, prueba 108): cada uno cuenta como «sin_cambios» de su
--      tabla y no pasa; uno con algo en la bandeja (un error) sí pasa, y
--      queda contabilizado. Y fn_puente_recibo_doc va sin «set
--      search_path» (así Postgres la mete en la consulta que la llama), y
--      el control documentos de fn_puentes_verificar sigue en verde.
--      Antes, con el libro de 10.000 asientos, «reintentar» tardaba de 10,6
--      a 12,5 s y la API lo cortaba a los 8 s (c3-volumen.sh lo mide con
--      facturas, cobros y trabajos externos). Dos subtransacciones cortas
--      (cada barrido del libro lleno tarda 1,5 s, y dentro de una
--      subtransacción que ya posteó tiene tomado el candado de la cadena):
--      la de lo que no cambió (dos barridos antes de postear nada, uno
--      después) y la del error (un barrido); el control, fuera de las dos.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_r0    jsonb;
  v_r1    jsonb;
  v_r2    jsonb;
  v_e0    text;
  v_sin   text;
  v_err   text;
  v_obt   text;
  v_esp   text := 'sin_cambios=facturas:+1,cobros:+1,trabajos_externos:+1 pasados=+0 con_error=pasa:contabilizado '
                  'recibo_doc=sin_set documentos=t';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (114, 'reintentar puente no vuelve a planear facturas, cobros ni externos sin cambios', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  -- Lo que no cambió: no se vuelve a planear.
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- (Dos pasadas antes: lo que ya había queda como vaya a quedar, y la
    -- segunda es la línea de base. Sin nada atrasado en la bandeja, ninguna
    -- de las dos postea: todavía no se tiene el candado de la cadena.)
    perform fn_puentes_correr();
    v_r0 := fn_puentes_correr();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400140, v_obra, 'C3-4140', v_desde + 1, 5000.37, 0);
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 3)::text,
              'monto', '2000.37', 'medio', 'cheque', 'referencia', 'c3-114',
              'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400140, 'monto', '2000.37'))));
    insert into trabajos_externos (id, proyecto_id, descripcion, fecha, tipo, horas, costo, externo_id, creado) overriding system value
    values (-3400141, v_obra, 'c3-pruebas: ayudante 114', v_desde + 2, 'horas', 5, 100.00, -3900001,
            ((v_desde + 2) + time '12:00') at time zone 'America/New_York');
    v_r1 := fn_puentes_correr();
    select format('sin_cambios=%s pasados=%s',
      (select string_agg(t || ':' || to_char(coalesce((v_r1->'sin_cambios_por_tabla'->>t)::int, 0)
                                             - coalesce((v_r0->'sin_cambios_por_tabla'->>t)::int, 0), 'FMS0'), ',' order by o)
         from unnest(array['facturas', 'cobros', 'trabajos_externos']) with ordinality as x(t, o)),
      to_char((v_r1->>'pasados')::int - (v_r0->>'pasados')::int, 'FMS0'))
      into v_sin;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_sin := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  -- Con algo en la bandeja (como si su puente hubiera fallado), sí pasa:
  -- estaba en «error» y el barrido lo deja contabilizado.
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400140, v_obra, 'C3-4140', v_desde + 1, 5000.37, 0);
    perform fn_puente_marcar_error('facturas', '-3400140', 'XX000', 'c3-pruebas: error fingido');
    select d.estado into v_e0 from puente_documentos d where d.tabla = 'facturas' and d.documento_id = '-3400140';
    v_r2 := fn_puentes_correr();
    select case when v_e0 = 'error' and (v_r2->>'pasados')::int >= 1 then 'pasa' else format('antes %s, pasados %s', v_e0, v_r2->>'pasados') end
           || ':' || coalesce((select d.estado || coalesce('/' || d.codigo, '') from puente_documentos d
                                where d.tabla = 'facturas' and d.documento_id = '-3400140'), '-')
      into v_err;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_err := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  select format('%s con_error=%s recibo_doc=%s documentos=%s', v_sin, v_err,
    (select case when p.proconfig is null then 'sin_set' else array_to_string(p.proconfig, ',') end
       from pg_proc p where p.oid = 'public.fn_puente_recibo_doc(public.recibos)'::regprocedure),
    (select v.ok from fn_puentes_verificar() v where v.control = 'documentos'))
    into v_obt;
  insert into _pruebas values (114, 'reintentar puente no vuelve a planear facturas, cobros ni externos sin cambios', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 115. El cobro de una factura de ANTES DEL CORTE que no cabe: sin apertura
--      en el libro, «regístralo cuando esté cargada»; con la apertura YA en
--      el libro, no se le pide esperarla: dice su asiento, que no la trae
--      abierta, y las salidas (si QuickBooks ya la tenía cobrada en
--      Undeposited Funds, ese depósito no se registra; si estaba abierta,
--      se corrige la apertura). Antes decía «regístralo cuando esté
--      cargada» también con la apertura posteada. (La apertura de prueba es
--      un asiento de apertura mínimo, con la apertura abierta y sin otra;
--      si no, «omitida».)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_ap    periodos;
  v_num   text;
  v_obt   text;
  v_esp   text := 'sin_apertura=MX008:cuando_este_cargada con_apertura=MX008:su_asiento:undeposited:corregir_apertura';
  v_cobro jsonb;
  v_x     text;
begin
  select * into v_ap from periodos p where p.tipo = 'apertura' order by p.desde limit 1;
  if v_dueno is null or v_obra is null or v_ap.periodo is null or v_ap.estado <> 'abierto'
     or exists (select 1 from asientos a where a.tipo = 'apertura'
                   and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')) then
    insert into _pruebas values (115, 'el cobro de una factura de antes del corte, con la apertura ya en el libro', v_esp,
                                 'omitida: falta dueño u obra, o la apertura ya tiene su asiento (o está cerrada)', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400150, v_obra, 'C3-4150', fn_puente_corte() - 5, 1500.37, 0);
    v_cobro := jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba',
                 'fecha', greatest(fn_puente_corte() + 1, current_setting('mx3.desde')::date)::text,
                 'monto', '1500.37', 'medio', 'zelle', 'referencia', 'c3-115',
                 'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400150, 'monto', '1500.37')));
    begin
      perform fn_cobro_registrar(v_cobro);
      v_x := 'entró';
    exception when others then
      v_x := sqlstate || ':' || case when sqlerrm like '%regístralo cuando esté cargada%' then 'cuando_este_cargada' else sqlerrm end;
    end;
    v_obt := 'sin_apertura=' || v_x;
    v_num := fn_postear(jsonb_build_object('tipo', 'apertura', 'fecha', v_ap.desde::text,
               'descripcion', 'c3-pruebas: apertura mínima',
               'lineas', jsonb_build_array(jsonb_build_object('cuenta', fn_puente_cuenta_de('banco'), 'monto', '1.00'),
                                           jsonb_build_object('cuenta', '3900', 'monto', '-1.00'))))->>'numero';
    begin
      perform fn_cobro_registrar(v_cobro);
      v_x := 'entró';
    exception when others then
      v_x := sqlstate || ':' ||
             case when sqlerrm like '%apertura (asiento ' || v_num || ') no la trae abierta%'
                       and sqlerrm like '%Undeposited Funds%' and sqlerrm like '%se corrige la apertura%'
                       and sqlerrm not like '%cuando esté cargada%'
                  then 'su_asiento:undeposited:corregir_apertura' else sqlerrm end;
    end;
    v_obt := v_obt || ' con_apertura=' || v_x;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (115, 'el cobro de una factura de antes del corte, con la apertura ya en el libro', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 116. Un depósito DE VERDAD parecido en el mes no pone en rojo las
--      pruebas: con un cheque real de 3,000.00 sin referencia el mismo día
--      que el cobro de la prueba 102, el de la prueba entra (lleva
--      «duplicado_confirmado»: es un dato de prueba, y la subtransacción lo
--      deshace); sin decirlo, el detector de depósito doble lo sigue
--      parando (MX008, la prueba 95). Antes, con un depósito así en el
--      mes, la 102 salía en rojo en producción. (El «de verdad» de esta
--      prueba también es un dato de prueba y entra diciéndolo: un cheque
--      real igual a él, ya en el libro, no la tumba a ella.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'real=entró prueba=entró sin_confirmar=MX008';
  v_x     text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (116, 'un depósito de verdad parecido no pone en rojo los cobros de prueba', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400160, v_obra, 'C3-4160', v_desde + 1, 8000.00, 0);
    -- El de verdad (como lo registraría Edgar): anticipo de la obra. (Lo
    -- simula la prueba: entra diciéndolo, por si ya hay uno igual.)
    perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: simula uno de verdad',
              'fecha', (v_desde + 12)::text, 'monto', '3000.00', 'medio', 'cheque',
              'proyecto_id', v_obra, 'aplicaciones', jsonb_build_array(jsonb_build_object('proyecto_id', v_obra, 'monto', '3000.00'))));
    v_obt := 'real=entró';
    -- El de la prueba 102, tal cual.
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba', 'fecha', (v_desde + 12)::text,
                'monto', '3000.00', 'medio', 'cheque',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400160, 'monto', '3000.00'))));
      v_x := 'entró';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' prueba=' || v_x;
    begin
      perform fn_cobro_registrar(jsonb_build_object('fecha', (v_desde + 12)::text, 'monto', '3000.00', 'medio', 'cheque',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400160, 'monto', '3000.00'))));
      v_x := 'entró';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' sin_confirmar=' || v_x;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (116, 'un depósito de verdad parecido no pone en rojo los cobros de prueba', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 117. Una factura con MÁS POR COBRAR QUE SU MONTO que su puente no puso
--      (ronda 4 de c4): la trae así la apertura (una factura de antes del
--      corte, 1,000 en la app, con 1,500 en la apertura contra su partida) y
--      su puente no la pasó (contabilizado_en nulo). El cobro para (MX008) y
--      dice que la trae así la apertura y qué corregir (la apertura o el
--      monto), no que «está dos veces»; y lo mismo dicen el control partidas
--      de fn_puentes_verificar y la casilla de facturas_cobro. (La apertura de
--      prueba es un asiento de apertura mínimo, con la apertura abierta y sin
--      otra; si no, «omitida».)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_ap    periodos;
  v_obt   text;
  v_esp   text := 'cobro=MX008:la_trae_la_apertura partidas=la_trae_la_apertura casilla=la_trae_la_apertura';
  v_x     text;
  v_det   text;
begin
  select * into v_ap from periodos p where p.tipo = 'apertura' order by p.desde limit 1;
  if v_dueno is null or v_obra is null or v_ap.periodo is null or v_ap.estado <> 'abierto'
     or exists (select 1 from asientos a where a.tipo = 'apertura'
                   and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')) then
    insert into _pruebas values (117, 'una factura con más por cobrar que su monto que solo trae la apertura no «está dos veces»', v_esp,
                                 'omitida: falta dueño u obra, o la apertura ya tiene su asiento (o está cerrada)', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400170, v_obra, 'C3-4170', fn_puente_corte() - 5, 1000.00, 0);
    perform fn_postear(jsonb_build_object('tipo', 'apertura', 'fecha', v_ap.desde::text,
              'descripcion', 'c3-pruebas: apertura mínima con la factura de más',
              'lineas', jsonb_build_array(jsonb_build_object('cuenta', fn_puente_cuenta_de('cxc'), 'monto', '1500.00',
                                                             'proyecto_id', v_obra, 'partida_tabla', 'facturas',
                                                             'partida_id', '-3400170'),
                                          jsonb_build_object('cuenta', '3900', 'monto', '-1500.00'))));
    begin
      perform fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba',
                'fecha', greatest(fn_puente_corte() + 1, current_setting('mx3.desde')::date)::text,
                'monto', '100.00', 'medio', 'zelle', 'referencia', 'c3-117',
                'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400170, 'monto', '100.00'))));
      v_x := 'entró';
    exception when others then
      v_x := sqlstate || ':' || case when sqlerrm like '%su puente no la puso en el libro: la trae así la apertura%'
                                          and sqlerrm not like '%está dos veces%'
                                     then 'la_trae_la_apertura' else left(sqlerrm, 200) end;
    end;
    v_obt := 'cobro=' || v_x;
    select p.detalle::text into v_det from fn_puentes_verificar() p where p.control = 'partidas';
    v_obt := v_obt || ' partidas=' || case when v_det like '%#C3-4170%la trae así la apertura%' then 'la_trae_la_apertura'
                                          when v_det like '%#C3-4170%está dos veces%' then 'dos_veces' else left(coalesce(v_det, '-'), 120) end;
    select fc.aviso into v_det from facturas_cobro fc where fc.id = -3400170;
    v_obt := v_obt || ' casilla=' || case when v_det like '%la trae así la%apertura%' then 'la_trae_la_apertura'
                                          else left(coalesce(v_det, '-'), 120) end;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (117, 'una factura con más por cobrar que su monto que solo trae la apertura no «está dos veces»', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 119. EL COBRO SUELTA SU MOVIMIENTO SOLO CON LA MARCA DE c6: un cobro
--      casado con su movimiento del banco (movimiento_id) no lo cambia a
--      mano (MX003), ni con la marca a OTRO movimiento; con la marca que
--      pone fn_banco_descasar («cobros_descasar:<id del cobro>») lo suelta
--      (a nulo), y después se casa otra vez (de nulo a un valor, como
--      siempre). Y la marca de versión de c3 es la que pide c6. (Va antes
--      de la 118, que tiene que ser la última.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_obt   text;
  v_esp   text := 'marca=t sin_marca=MX003 a_otro=MX003 con_marca=suelto de_nuevo=casado';
  v_cobro uuid;
  v_x     text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (119, 'un cobro suelta su movimiento del banco solo con la marca de c6', v_esp,
                                 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
    values (-3400190, v_obra, 'C3-4190', v_desde + 1, 2000.00, 0);
    v_cobro := (fn_cobro_registrar(jsonb_build_object('duplicado_confirmado', 'c3-pruebas: dato de prueba',
                  'fecha', (v_desde + 5)::text, 'monto', '1234.56', 'medio', 'cheque', 'movimiento_id', 'c3-pruebas-mov-119',
                  'aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -3400190, 'monto', '1234.56'))))->>'cobro')::uuid;
    v_obt := 'marca=' || coalesce((select (substring(p.prosrc from '([0-9]{10})')::bigint >= 2026092601)::text
                                     from pg_proc p where p.oid = to_regprocedure('public.fn_puente_version()')), 'false');
    v_obt := replace(replace(v_obt, 'true', 't'), 'false', 'f');
    begin
      update cobros set movimiento_id = null where id = v_cobro;
      v_x := 'entró';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' sin_marca=' || v_x;
    begin
      perform set_config('mx_puente.escribe', 'cobros_descasar:' || v_cobro, true);
      update cobros set movimiento_id = 'c3-pruebas-otro' where id = v_cobro;
      v_x := 'entró';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' a_otro=' || v_x;
    perform set_config('mx_puente.escribe', 'cobros_descasar:' || v_cobro, true);
    update cobros set movimiento_id = null where id = v_cobro;
    perform set_config('mx_puente.escribe', '', true);
    v_obt := v_obt || ' con_marca=' || (select case when c.movimiento_id is null then 'suelto' else c.movimiento_id end
                                          from cobros c where c.id = v_cobro);
    update cobros set movimiento_id = 'c3-pruebas-mov-119b' where id = v_cobro;
    v_obt := v_obt || ' de_nuevo=' || (select case when c.movimiento_id = 'c3-pruebas-mov-119b' then 'casado' else coalesce(c.movimiento_id, '-') end
                                         from cobros c where c.id = v_cobro);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (119, 'un cobro suelta su movimiento del banco solo con la marca de c6', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 120. EL MES DEL DEVENGO SE PUEDE POSTEAR (la ronda 3 de c6): el que eligió
--      la preparación para la 28, 57, 67, 74, 77, 99 y de la 121 a la 125
--      no pasa del tope de
--      fecha de c2 (su último día, el del devengo), o no hay ninguno y lo
--      dicen. Antes, con la nómina semanal (el mes en curso
--      con su primer journal y el anterior abierto), elegía el mes de
--      después, pasado el tope: las seis salían en rojo con MX002.
do $$
declare
  v_mes  text := nullif(current_setting('mx3.mes_dev', true), '');
  v_tope date := nullif(current_setting('mx3.tope', true), '')::date;
  v_obt  text;
  v_esp  text := 'se_puede=t';
begin
  if nullif(current_setting('mx3.mes', true), '') is null then
    insert into _pruebas values (120, 'el mes del devengo de las pruebas se puede postear (no pasa del tope de c2)', v_esp,
                                 'omitida: falta mes abierto', null);
    return;
  end if;
  if v_mes is null then
    insert into _pruebas values (120, 'el mes del devengo de las pruebas se puede postear (no pasa del tope de c2)', v_esp,
                                 pg_temp.c3_sin_mes_devengo('no hay mes del devengo'), null);
    return;
  end if;
  select case when p.hasta <= v_tope then 'se_puede=t' else format('se_puede=f (%s pasa del %s)', p.hasta, v_tope) end
    into v_obt from periodos p where p.periodo = v_mes;
  insert into _pruebas values (120, 'el mes del devengo de las pruebas se puede postear (no pasa del tope de c2)', v_esp,
                               coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- =====================================================================
-- LA FASE 11b (13-nov-2026): EL DEVENGO DE UN MES CON NÓMINA
-- De la 121 a la 126. La nómina es DE PRUEBA (ver «LA NÓMINA DE PRUEBA»,
-- arriba): su journal entra por la puerta de los puentes con el origen de
-- una corrida, y la marca sin dinero de c15 la pone la prueba dentro de su
-- subtransacción. Valen con c15 pegada y sin ella. (Van antes de la 118,
-- que tiene que ser la última.)
-- =====================================================================

-- 121. EL CORTE DE LA NÓMINA, HORA POR HORA. Un mes con el journal de una
--      nómina que pagó UNA de dos horas aprobadas: el devengo lleva solo la
--      que nadie pagó (antes: MX008, el mes entero sin devengo). Lo corre el
--      dueño desde la app SIN el código del teléfono. Dice lo que dejó
--      fuera (en lo que devuelve, en «fuera», en el documento y en la
--      procedencia del asiento, con el journal que la pagó); volver a
--      devengar no hace nada; el control devengo no lo nombra y el de mano
--      de obra tampoco (ni al devengo ni al journal). En el libro, el 5000
--      de su obra y CO: el journal (250.00) y el devengo de la otra hora
--      (4 h × 30 = 120.00) en el mes, y su reverso del día 1 en el
--      siguiente.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_k      uuid := '00000000-0000-4000-a000-00000c300121';
  v_j      text;
  v_r1     jsonb;
  v_r2     jsonb;
  v_as     uuid;
  v_p0     jsonb;
  v_p1     jsonb;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'el corte de la nómina, hora por hora: el devengo de un mes con nómina lleva solo lo que ninguna nómina pagó';
begin
  v_esp := format('devengo=%s linea=120.00 pagadas=+1/+8/su_journal la_pagada=fuera la_otra=dentro fuera=t documento=t corte=dicho '
                  'repetir=sin_cambios control=t mano_obra=t mes=370.00 siguiente=-120.00',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (121, v_nom, v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    v_p0 := coalesce(fn_puente_devengo_plan(v_mes)->'corte', '{}'::jsonb);
    perform pg_temp.c3_hora(-3511211, v_desde + 11, 8.0, 'C3-N21');
    perform pg_temp.c3_hora(-3511212, v_desde + 19, 4.0, 'C3-N21');
    -- La nómina de prueba: su journal, dentro del mes, y la marca: pagó la primera hora.
    v_j := pg_temp.c3_nomina(v_k, v_desde + 13, v_obra, 'C3-N21', 250.00);
    perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511211, 'corrida_id', v_k, 'dia_pago', v_desde + 13)));
    -- El dueño, desde la app, SIN el código del teléfono.
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    v_r2 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    v_p1 := coalesce(fn_puente_devengo_plan(v_mes)->'corte', '{}'::jsonb);
    select format('devengo=%s linea=%s pagadas=%s la_pagada=%s la_otra=%s fuera=%s documento=%s corte=%s repetir=%s control=%s mano_obra=%s '
                  'mes=%s siguiente=%s',
                  v_r1->>'accion',
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = v_as and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-N21'), '-'),
                  format('+%s/+%s/%s',
                         coalesce((v_p1->>'reportes')::int, 0) - coalesce((v_p0->>'reportes')::int, 0),
                         trim_scale(coalesce((v_p1->>'horas')::numeric, 0) - coalesce((v_p0->>'horas')::numeric, 0)),
                         case when coalesce(v_r1->'pagadas'->'journals', '[]'::jsonb) ? v_j then 'su_journal' else 'sin_su_journal' end),
                  case when coalesce(v_p1->'ids', '[]'::jsonb) @> '[-3511211]'::jsonb then 'fuera' else 'DENTRO' end,
                  case when coalesce(v_p1->'ids', '[]'::jsonb) @> '[-3511212]'::jsonb then 'FUERA' else 'dentro' end,
                  case when coalesce((v_r1->'fuera'->>'pagadas')::int, 0) >= 1
                            and (v_r1->'pagadas'->>'reportes') is not distinct from (v_r1->'fuera'->>'pagadas') then 't' else 'f' end,
                  case when a.procedencia->'documento'->'pagadas' is not distinct from v_r1->'pagadas'
                            and not (a.procedencia->'documento'->'horas') @> '[{"horas_id": -3511211}]'::jsonb
                            and (a.procedencia->'documento'->'horas') @> '[{"horas_id": -3511212}]'::jsonb then 't' else 'f' end,
                  case when a.procedencia->>'corte_nomina' like '%que la nómina ya había pagado%' || v_j || '%'
                            and a.descripcion like '%que la nómina ya había pagado (%' || v_j || '%' then 'dicho' else 'no_dicho' end,
                  v_r2->>'accion',
                  pg_temp.c3_ctl_devengo(v_mes),
                  (select case when c.ok or not (coalesce(c.detalle->'asientos', '[]'::jsonb) ?| array[a.numero, v_j]) then 't' else 'f' end
                     from fn_puentes_verificar() c where c.control = 'mano_de_obra'),
                  pg_temp.c3_mo(v_mes, v_obra, 'C3-N21'), pg_temp.c3_mo(v_sig, v_obra, 'C3-N21'))
      into v_obt
      from asientos a
     where a.id = v_as;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (121, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 122. TRABAJADA EN EL MES Y PAGADA EN EL SIGUIENTE: se devenga en su mes, se
--      deshace sola el día 1 y la nómina del mes siguiente la paga UNA vez.
--      La hora se devenga (8 h × 30 = 240.00) antes de que llegue la nómina;
--      cuando llega —su journal fechado en el mes siguiente, 250.00—, el
--      devengo del mes NO cambia (el control no lo nombra y volver a
--      devengar no hace nada: lo que cuenta es la fecha del journal, no que
--      la hora «ya esté pagada» hoy). En el libro, su obra y CO: 240.00 en
--      el mes; en el siguiente, −240.00 del reverso y 250.00 del journal;
--      entre los dos meses, los 250.00 de la nómina, una vez. (Es el cierre
--      de año: diciembre devengado no se mueve con la nómina de enero.)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_tope   date := nullif(current_setting('mx3.tope', true), '')::date;
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_k      uuid := '00000000-0000-4000-a000-00000c300122';
  v_sigd   date;
  v_j      text;
  v_r1     jsonb;
  v_r2     jsonb;
  v_as     uuid;
  v_c      text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'trabajada en el mes y pagada en el siguiente: se devenga en su mes, se deshace el día 1 y la nómina la paga una vez';
begin
  v_esp := format('devengo=%s linea=240.00 llega_la_nomina: control=t devengar=sin_cambios el_mismo_asiento=t mes=240.00 siguiente=10.00 '
                  'los_dos=250.00',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (122, v_nom, v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    select p.desde into v_sigd from periodos p where p.periodo = v_sig;
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    perform pg_temp.c3_hora(-3511221, v_desde + 11, 8.0, 'C3-N22');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    -- Llega la nómina del mes siguiente, en su día (si ese día pasa del tope
    -- de fecha de c2, con el reloj fingido: como si ya fuera ese día).
    if v_sigd > v_tope then
      perform pg_temp.c3_fingir_hoy(v_sigd);
    end if;
    v_j := pg_temp.c3_nomina(v_k, v_sigd, v_obra, 'C3-N22', 250.00);
    perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511221, 'corrida_id', v_k, 'dia_pago', v_sigd)));
    v_c := pg_temp.c3_ctl_devengo(v_mes);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r2 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_obt := format('devengo=%s linea=%s llega_la_nomina: control=%s devengar=%s el_mismo_asiento=%s mes=%s siguiente=%s los_dos=%s',
                    v_r1->>'accion',
                    coalesce((select l.monto::text from asiento_lineas l
                               where l.asiento_id = v_as and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-N22'), '-'),
                    v_c, v_r2->>'accion',
                    case when pg_temp.c3_vivo('horas_devengo', v_mes) = v_as then 't' else 'f' end,
                    pg_temp.c3_mo(v_mes, v_obra, 'C3-N22'), pg_temp.c3_mo(v_sig, v_obra, 'C3-N22'),
                    pg_temp.c3_mo(v_mes, v_obra, 'C3-N22') + pg_temp.c3_mo(v_sig, v_obra, 'C3-N22'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (122, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 123. LA NÓMINA LLEGA DESPUÉS DEL DEVENGO, EN EL MISMO MES. El devengo llevaba
--      dos horas (360.00); la nómina del mes paga una: el control devengo lo
--      dice (cuenta 8 h que la nómina ya pagó: están dos veces) y
--      fn_horas_devengar lo PONE AL DÍA (reverso y devengo nuevo, solo con
--      la otra: 120.00), no lo deshace entero. Si después la nómina paga
--      también la otra, el control lo vuelve a decir y devengar la saca: sin
--      más horas en el mes, el devengo se deshace, y devengar otra vez dice
--      que no queda nada sin pagar (MX008); con más horas de verdad en el
--      mes, sigue con ellas. En el libro, su obra y CO: solo el journal
--      (250.00); en el mes siguiente, nada.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_k      uuid := '00000000-0000-4000-a000-00000c300123';
  v_otras  boolean;
  v_j      text;
  v_r1     jsonb;
  v_l1     text;
  v_c1     text;
  v_r2     jsonb;
  v_l2     text;
  v_c2     text;
  v_c3     text;
  v_r3     jsonb;
  v_l3     text;
  v_r4     text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'la nómina llega después del devengo, en el mismo mes: el control lo dice y devengar lo pone al día (solo lo que sigue sin pagar)';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (123, v_nom, '-',
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  -- (¿el mes trae, de verdad, otras horas que devengar? Entonces el devengo
  -- no se deshace al final: sigue con ellas.)
  v_otras := coalesce(fn_puente_devengo_plan(v_mes)->>'accion' = 'postear', false);
  v_esp := format('devengo=%s/360.00 llega_la_nomina=f/pagadas:8h al_dia=sustituido/120.00 control=t paga_la_otra=f/pagadas:4h '
                  'al_dia=%s/- otra_vez=%s mes=250.00 siguiente=0.00',
                  pg_temp.c3_dev_accion(v_mes),
                  case when v_otras then 'sustituido' else 'reversado' end,
                  case when v_otras then 'sin_cambios' else 'MX008/nada_sin_pagar' end);
  begin
    set local lock_timeout = '500ms';
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    perform pg_temp.c3_hora(-3511231, v_desde + 11, 8.0, 'C3-N23');
    perform pg_temp.c3_hora(-3511232, v_desde + 19, 4.0, 'C3-N23');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    select l.monto::text into v_l1 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-N23';
    -- Llega la nómina del mes: paga la primera hora.
    v_j := pg_temp.c3_nomina(v_k, v_desde + 13, v_obra, 'C3-N23', 250.00);
    perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511231, 'corrida_id', v_k, 'dia_pago', v_desde + 13)));
    v_c1 := pg_temp.c3_ctl_devengo(v_mes);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r2 := fn_horas_devengar(v_mes);
    execute 'reset role';
    select l.monto::text into v_l2 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-N23';
    v_c2 := pg_temp.c3_ctl_devengo(v_mes);
    -- Y después paga también la otra.
    perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511232, 'corrida_id', v_k, 'dia_pago', v_desde + 13)));
    v_c3 := pg_temp.c3_ctl_devengo(v_mes);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r3 := fn_horas_devengar(v_mes);
    begin
      v_r4 := fn_horas_devengar(v_mes)->>'accion';
    exception when others then
      v_r4 := sqlstate || case when sqlerrm like '%no queda nada trabajado y sin pagar%' then '/nada_sin_pagar' else '' end;
    end;
    execute 'reset role';
    select l.monto::text into v_l3 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-N23';
    v_obt := format('devengo=%s/%s llega_la_nomina=%s al_dia=%s/%s control=%s paga_la_otra=%s al_dia=%s/%s otra_vez=%s mes=%s siguiente=%s',
                    v_r1->>'accion', coalesce(v_l1, '-'), v_c1, v_r2->>'accion', coalesce(v_l2, '-'), v_c2, v_c3,
                    v_r3->>'accion', coalesce(v_l3, '-'), v_r4,
                    pg_temp.c3_mo(v_mes, v_obra, 'C3-N23'), pg_temp.c3_mo(v_sig, v_obra, 'C3-N23'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (123, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 124. EL CIERRE CON NÓMINA Y DEVENGO EN EL MISMO MES. Con el devengo
--      desfasado (la nómina pagó una de sus horas después de devengarlo) el
--      mes NO se cierra (MX008, y dice cómo ponerlo al día); puesto al día
--      (solo lo que sigue sin pagar), el mes SE CIERRA con los dos dentro:
--      su nómina y su devengo. Y un mes que quedó cerrado con el doble
--      dentro (antes de esta guarda: se simula apagándola un instante) sale
--      en rojo en el control devengo, con las horas que la nómina ya había
--      pagado, hasta que un asiento lo corrige y lo nombra en su motivo.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_k      uuid := '00000000-0000-4000-a000-00000c300124';
  v_dev    jsonb;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_obt    text;
  v_esp    text := 'cerrar_desfasado=MX008/dice_como al_dia=sustituido cerrar=cerrado cerrado_con_el_doble=f/en_el_cerrado:8h corregido=t';
  v_nom    text := 'un mes con nómina se cierra con su devengo al día (solo lo que nadie pagó); desfasado, no; y el cerrado con el doble dentro sigue en rojo';
begin
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (124, v_nom, v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  begin
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;   -- antes que el de la cadena (ver la cabecera)
    set local lock_timeout = '500ms';
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    perform pg_temp.c3_hora(-3511241, v_desde + 11, 8.0, 'C3-N24');
    perform pg_temp.c3_hora(-3511242, v_desde + 19, 4.0, 'C3-N24');
    -- a) Desfasado no se cierra; al día, sí (con su nómina dentro).
    begin
      v_dev := fn_horas_devengar(v_mes);
      perform pg_temp.c3_nomina(v_k, v_desde + 13, v_obra, 'C3-N24', 250.00);
      perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511241, 'corrida_id', v_k, 'dia_pago', v_desde + 13)));
      begin
        perform pg_temp.c3_cerrar_hasta(v_mes);
        v_a := 'cerrado';
        raise exception using errcode = 'MXT01';
      exception
        when sqlstate 'MXT01' then null;
        when sqlstate '55P03' then raise;
        when others then v_a := sqlstate || case when sqlerrm like '%desfasado%' and sqlerrm like '%fn_horas_devengar(%' then '/dice_como' else '' end;
      end;
      v_b := fn_horas_devengar(v_mes)->>'accion';
      perform pg_temp.c3_cerrar_hasta(v_mes);
      select p.estado into v_c from periodos p where p.periodo = v_mes;
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
    end;
    -- b) Un mes que ya quedó cerrado con el doble dentro (la guarda, apagada).
    v_dev := fn_horas_devengar(v_mes);
    perform pg_temp.c3_nomina(v_k, v_desde + 13, v_obra, 'C3-N24', 250.00);
    perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511241, 'corrida_id', v_k, 'dia_pago', v_desde + 13)));
    set local lock_timeout = '2s';
    alter table public.periodos disable trigger trg_puente_periodos_devengo;
    perform pg_temp.c3_cerrar_hasta(v_mes);
    alter table public.periodos enable trigger trg_puente_periodos_devengo;
    v_d := pg_temp.c3_ctl_devengo(v_mes);
    -- El ajuste, en el mes abierto, que lo nombra.
    perform fn_postear(jsonb_build_object(
      'fecha', to_char((select p.desde from periodos p where p.periodo = v_sig), 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: lo deja dicho (se deshace)',
      'motivo', 'c3: corrige el devengo ' || (v_dev->>'asiento') || ', que contó horas que la nómina ya había pagado',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', current_setting('mx3.vehiculo'), 'monto', '1.00'),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-1.00'))));
    v_e := pg_temp.c3_ctl_devengo(v_mes);
    v_obt := format('cerrar_desfasado=%s al_dia=%s cerrar=%s cerrado_con_el_doble=%s corregido=%s', v_a, v_b, v_c, v_d, v_e);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := 'omitida: periodos o la marca de la nómina en uso (lock_timeout)';
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (124, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 125. SI LA NÓMINA NO DICE QUÉ HORAS PAGÓ, NO SE SUPONE NADA. El journal de
--      una corrida en el mes y la marca de c15 que NO ESTÁ (un c15 de antes
--      del 13-nov) o que NO CONTESTA: el mes queda como antes de la Fase
--      11b. El devengo que ya estaba convive con el journal (control en
--      rojo) y devengar lo deshace; devengar otra vez se niega (MX008) y
--      dice qué hacer: volver a pegar c15-nomina.sql. Antes de esta guarda
--      habría devengado todas las horas, también las que ese journal pagó.
--      Y con la marca puesta, la hora que pagó queda fuera.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_k      uuid := '00000000-0000-4000-a000-00000c300125';
  v_r0     jsonb;
  v_c1     text;
  v_r1     jsonb;
  v_x1     text;
  v_x2     text;
  v_p      jsonb;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'si la nómina no dice qué horas pagó (su marca no está o no contesta), el mes queda como antes: sin devengo, y dice qué hacer';
begin
  v_esp := format('antes=%s sin_la_marca=f/convive deshacer=reversado otra_vez=MX008/pegar_c15 marca_que_no_contesta=MX008/no_contesto '
                  'con_la_marca=fuera',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (125, v_nom, v_esp,
                                 pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    perform pg_temp.c3_hora(-3511251, v_desde + 11, 8.0, 'C3-N25');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r0 := fn_horas_devengar(v_mes);
    execute 'reset role';
    -- El journal de una corrida, en el mes; y la marca, que no está.
    perform pg_temp.c3_nomina(v_k, v_desde + 13, v_obra, 'C3-N25', 250.00);
    perform pg_temp.c3_marca(null, 'quitar');
    v_c1 := pg_temp.c3_ctl_devengo(v_mes);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    begin
      perform fn_horas_devengar(v_mes);
      v_x1 := 'entró';
    exception when others then
      v_x1 := sqlstate || case when sqlerrm like '%journal de nómina%' and sqlerrm like '%todavía no lo dice%'
                                    and sqlerrm like '%Vuelve a pegar c15-nomina.sql%' then '/pegar_c15' else '' end;
    end;
    execute 'reset role';
    -- La marca está, y no contesta.
    perform pg_temp.c3_marca(null, 'falla');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    begin
      perform fn_horas_devengar(v_mes);
      v_x2 := 'entró';
    exception when others then
      v_x2 := sqlstate || case when sqlerrm like '%journal de nómina%' and sqlerrm like '%no pudo contestarlo%' then '/no_contesto' else '' end;
    end;
    execute 'reset role';
    -- Y con la marca puesta: la hora que pagó queda fuera del devengo.
    perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511251, 'corrida_id', v_k, 'dia_pago', v_desde + 13)));
    v_p := fn_puente_devengo_plan(v_mes);
    v_obt := format('antes=%s sin_la_marca=%s deshacer=%s otra_vez=%s marca_que_no_contesta=%s con_la_marca=%s',
                    v_r0->>'accion', v_c1, v_r1->>'accion', v_x1, v_x2,
                    case when coalesce(v_p->'corte'->'ids', '[]'::jsonb) @> '[-3511251]'::jsonb
                              and v_p->>'codigo' is distinct from 'nomina_en_el_mes'
                              and not coalesce(v_p->'documento'->'horas', '[]'::jsonb) @> '[{"horas_id": -3511251}]'::jsonb
                         then 'fuera' else 'DENTRO (' || coalesce(v_p->>'codigo', v_p->>'accion') || ')' end);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (125, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 126. LAS PROTECCIONES DEL CORTE. La marca de versión de c3 es la de la Fase
--      11b (2026111301 o más); el corte (fn_puente_devengo_corte) y el plan
--      del devengo son internos (nadie de la API los ejecuta) y el corte no
--      corre con permisos de más; lee la marca sin dinero de la nómina solo
--      si está (to_regprocedure: c15 se pega después y es opcional); y NI EL
--      CORTE NI EL PLAN LEEN LO QUE LA NÓMINA GUARDA CON EL CÓDIGO DEL
--      TELÉFONO (fn_nomina_cola, fn_nomina_horas_pagadas,
--      fn_nomina_pagado_hasta: sin el código contestan «nada», y el devengo
--      daría por sin pagar lo ya pagado). Solo lee el catálogo.
do $$
declare
  v_obt text;
  v_esp text := 'marca=t corte=interno plan=interno sin_permisos_de_mas=t lee_la_marca_si_esta=t no_lee_lo_del_codigo=t';
begin
  select format('marca=%s corte=%s plan=%s sin_permisos_de_mas=%s lee_la_marca_si_esta=%s no_lee_lo_del_codigo=%s',
                coalesce((select case when substring(p.prosrc from '([0-9]{10})')::bigint >= 2026111301 then 't' else 'f' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_version()')), 'f'),
                coalesce((select case when not has_function_privilege('anon', p.oid, 'execute')
                                           and not has_function_privilege('authenticated', p.oid, 'execute')
                                           and not has_function_privilege('service_role', p.oid, 'execute') then 'interno' else 'ABIERTO' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_devengo_corte(bigint[],date)')), 'no_esta'),
                coalesce((select case when not has_function_privilege('anon', p.oid, 'execute')
                                           and not has_function_privilege('authenticated', p.oid, 'execute')
                                           and not has_function_privilege('service_role', p.oid, 'execute') then 'interno' else 'ABIERTO' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_devengo_plan(text)')), 'no_esta'),
                coalesce((select case when not p.prosecdef then 't' else 'f' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_devengo_corte(bigint[],date)')), '-'),
                coalesce((select case when p.prosrc like '%to_regprocedure(''public.fn_nomina_horas_con_pago()'')%' then 't' else 'f' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_devengo_corte(bigint[],date)')), '-'),
                coalesce((select case when bool_and(p.prosrc !~ 'fn_nomina_(cola|horas_pagadas|pagado_hasta)') then 't' else 'f' end
                            from pg_proc p
                           where p.oid in (to_regprocedure('public.fn_puente_devengo_corte(bigint[],date)'),
                                           to_regprocedure('public.fn_puente_devengo_plan(text)'),
                                           to_regprocedure('public.fn_horas_devengar(text)'))
                          having count(*) = 3), '-'))
    into v_obt;
  insert into _pruebas values (126, 'las protecciones del corte de la nómina: la marca de versión de c3, el corte y el plan internos, y nada de lo que la nómina guarda con el código del teléfono',
                               v_esp, coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- =====================================================================
-- LA FASE 11c (14-nov-2026): EL DEVENGO Y LOS JORNALES
-- De la 127 a la 136. El jornal es DE PRUEBA y entra por sus puertas de
-- verdad (ver «EL JORNAL DE PRUEBA», arriba): un Zelle como lo trae Plaid,
-- la persona de prueba dada de alta y «Así es», en nombre del dueño. Hace
-- falta c6 y c10: sin ellos, de la 127 a la 133 y la 136 salen «omitida» y
-- lo dicen.
-- Cada una mide SUS líneas (su CO) y vale aunque el mes traiga su devengo
-- de verdad. (Van antes de la 118, que tiene que ser la última.)
-- =====================================================================

-- 127. EL CORTE DE LOS JORNALES, HORA POR HORA. Dos horas aprobadas en el
--      mes (8 h y 4 h, a 30) y un Zelle de ese mes repartido por la primera:
--      el devengo lleva solo la que nadie pagó (4 h × 30 = 120.00; antes,
--      las dos: 360.00, la primera dos veces en el mes). Lo corre el dueño
--      desde la app SIN el código del teléfono. Dice lo que dejó fuera (en
--      lo que devuelve, en «fuera», en el documento, en la descripción y en
--      la procedencia del asiento, con el asiento del jornal); volver a
--      devengar no hace nada; el control devengo no lo nombra y el cuadre 50
--      de c10 tampoco. En el libro, su obra y CO: el devengo de la otra hora
--      (120.00) y el pago real (217.31) en el mes, y el reverso del devengo
--      el día 1 del siguiente.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_j      jsonb;
  v_jn     text;
  v_r1     jsonb;
  v_r2     jsonb;
  v_as     uuid;
  v_p0     jsonb;
  v_p1     jsonb;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'el corte de los jornales, hora por hora: el devengo de un mes no lleva las horas que un jornal pagó dentro del mes';
begin
  v_esp := format('devengo=%s linea=120.00 pagadas_jornal=+1/+8/su_asiento la_pagada=fuera la_otra=dentro fuera=t documento=t corte=dicho '
                  'repetir=sin_cambios control=t cuadre_50=t mes=120.00 siguiente=-120.00 pago=217.31',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (127, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (127, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    perform pg_temp.c3_jpersona();
    v_p0 := coalesce(fn_puente_devengo_plan(v_mes)->'corte'->'jornales', '{}'::jsonb);
    perform pg_temp.c3_jhora(-3511271, v_desde + 11, 8.0, 'C3-J27');
    perform pg_temp.c3_jhora(-3511272, v_desde + 19, 4.0, 'C3-J27');
    -- El Zelle del mes, repartido por la primera hora.
    v_j := pg_temp.c3_jornal(127, v_desde + 13, 217.31, v_desde + 11, v_desde + 11);
    v_jn := v_j->'asiento'->>'numero';
    -- El dueño, desde la app, SIN el código del teléfono.
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    v_r2 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    v_p1 := coalesce(fn_puente_devengo_plan(v_mes)->'corte'->'jornales', '{}'::jsonb);
    select format('devengo=%s linea=%s pagadas_jornal=%s la_pagada=%s la_otra=%s fuera=%s documento=%s corte=%s repetir=%s control=%s '
                  'cuadre_50=%s mes=%s siguiente=%s pago=%s',
                  v_r1->>'accion',
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = v_as and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J27'), '-'),
                  format('+%s/+%s/%s',
                         coalesce((v_p1->>'reportes')::int, 0) - coalesce((v_p0->>'reportes')::int, 0),
                         trim_scale(coalesce((v_p1->>'horas')::numeric, 0) - coalesce((v_p0->>'horas')::numeric, 0)),
                         case when coalesce(v_r1->'pagadas_jornal'->'asientos', '[]'::jsonb) ? v_jn then 'su_asiento' else 'sin_su_asiento' end),
                  case when coalesce(v_p1->'ids', '[]'::jsonb) @> '[-3511271]'::jsonb then 'fuera' else 'DENTRO' end,
                  case when coalesce(v_p1->'ids', '[]'::jsonb) @> '[-3511272]'::jsonb then 'FUERA' else 'dentro' end,
                  case when coalesce((v_r1->'fuera'->>'pagadas_jornal')::int, 0) >= 1
                            and (v_r1->'pagadas_jornal'->>'reportes') is not distinct from (v_r1->'fuera'->>'pagadas_jornal') then 't' else 'f' end,
                  case when a.procedencia->'documento'->'pagadas_jornal' is not distinct from v_r1->'pagadas_jornal'
                            and v_r1->'pagadas_jornal' is not null
                            and not (a.procedencia->'documento'->'horas') @> '[{"horas_id": -3511271}]'::jsonb
                            and (a.procedencia->'documento'->'horas') @> '[{"horas_id": -3511272}]'::jsonb then 't' else 'f' end,
                  case when a.procedencia->>'corte_jornal' like '%que un jornal%ya había pagado%' || v_jn || '%'
                            and a.descripcion like '%que un jornal ya había pagado (%' || v_jn || '%' then 'dicho' else 'no_dicho' end,
                  v_r2->>'accion',
                  pg_temp.c3_ctl_devengo(v_mes), pg_temp.c3_c50(v_mes),
                  pg_temp.c3_mo(v_mes, v_obra, 'C3-J27'), pg_temp.c3_mo(v_sig, v_obra, 'C3-J27'), pg_temp.c3_pago(v_mes, v_obra, 'C3-J27'))
      into v_obt
      from asientos a
     where a.id = v_as;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (127, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 128. LA FECHA DEL PAGO MANDA. El mes devengado con dos horas (360.00). Un
--      Zelle fechado en el mes SIGUIENTE paga la primera: el devengo del mes
--      NO se mueve (trabajada en el mes y pagada después: el mes lleva su
--      costo a estándar, se deshace sola el día 1 y el pago entra una vez; el
--      control no lo nombra y devengar no hace nada). Otro Zelle, fechado EN
--      EL MES, paga la segunda: al confirmar, el devengo se pone al día solo
--      y la deja fuera (queda la primera: 240.00; antes seguía en 360.00, y
--      el cuadre 50 de c10 en rojo). En el libro, su obra y CO: en el mes,
--      240.00 de devengo y 173.19 del pago del mes; en el siguiente, −240.00
--      del reverso y 217.31 del otro pago.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_tope   date := nullif(current_setting('mx3.tope', true), '')::date;
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_sigd   date;
  v_r1     jsonb;
  v_l1     text;
  v_as     uuid;
  v_c1     text;
  v_r2     jsonb;
  v_m1     text;
  v_l2     text;
  v_c2     text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'la fecha del pago manda: el jornal del mes siguiente no mueve el devengo; el del mes saca su hora, y el devengo se pone al día solo';
begin
  v_esp := format('devengo=%s/360.00 el_del_mes_siguiente: control=t devengar=sin_cambios el_mismo_asiento=t el_del_mes: linea=240.00 '
                  'control=t cuadre_50=t mes=240.00/173.19 siguiente=-240.00/217.31',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (128, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (128, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    select p.desde into v_sigd from periodos p where p.periodo = v_sig;
    perform pg_temp.c3_jpersona();
    perform pg_temp.c3_jhora(-3511281, v_desde + 11, 8.0, 'C3-J28');
    perform pg_temp.c3_jhora(-3511282, v_desde + 19, 4.0, 'C3-J28');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    select l.monto::text into v_l1 from asiento_lineas l
     where l.asiento_id = v_as and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J28';
    -- El Zelle del mes siguiente (si ese día pasa del tope de fecha de c2, con
    -- el reloj fingido: como si ya fuera ese día) paga la primera hora.
    if v_sigd + 2 > v_tope then
      perform pg_temp.c3_fingir_hoy(v_sigd + 2);
    end if;
    perform pg_temp.c3_jornal(1281, v_sigd + 2, 217.31, v_desde + 11, v_desde + 11);
    perform pg_temp.c3_confirmar();
    v_c1 := pg_temp.c3_ctl_devengo(v_mes);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r2 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_m1 := case when pg_temp.c3_vivo('horas_devengo', v_mes) = v_as then 't' else 'f' end;
    -- El Zelle del mes paga la segunda: al confirmar, el devengo se pone al día solo.
    perform pg_temp.c3_jornal(1282, v_desde + 20, 173.19, v_desde + 19, v_desde + 19);
    perform pg_temp.c3_confirmar();
    select l.monto::text into v_l2 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J28';
    v_c2 := pg_temp.c3_ctl_devengo(v_mes);
    v_obt := format('devengo=%s/%s el_del_mes_siguiente: control=%s devengar=%s el_mismo_asiento=%s el_del_mes: linea=%s control=%s '
                    'cuadre_50=%s mes=%s/%s siguiente=%s/%s',
                    v_r1->>'accion', coalesce(v_l1, '-'), v_c1, v_r2->>'accion', v_m1, coalesce(v_l2, '-'), v_c2, pg_temp.c3_c50(v_mes),
                    pg_temp.c3_mo(v_mes, v_obra, 'C3-J28'), pg_temp.c3_pago(v_mes, v_obra, 'C3-J28'),
                    pg_temp.c3_mo(v_sig, v_obra, 'C3-J28'), pg_temp.c3_pago(v_sig, v_obra, 'C3-J28'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (128, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 129. EL DEVENGO SE PONE AL DÍA SOLO, A LA IDA Y A LA VUELTA. Sin devengo en
--      el mes, repartir un jornal NO devenga nada (el devengo es opcional y
--      lo pide Edgar). Devengado después, lleva solo la hora que el jornal no
--      pagó (120.00). «Deshacer» el reparto: al confirmar, el devengo vuelve
--      a llevar las dos (360.00), sin que nadie lo pida; repartido otra vez,
--      otra vez solo la otra (120.00); y des-casado el pago en la Bandeja
--      (c6 reversa su asiento y no sabe del jornal), las dos (360.00). En
--      ningún momento el control devengo nombra el mes, ni el cuadre 50 de
--      c10; y devengar a mano al final no hace nada: ya estaba al día.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_antes  uuid;
  v_dorm   boolean;
  v_j      jsonb;
  v_sin    text;
  v_r1     jsonb;
  v_l1     text;
  v_l2     text;
  v_c2     text;
  v_l3     text;
  v_c3     text;
  v_l4     text;
  v_c4     text;
  v_r5     jsonb;
  v_50     text := 't';
  v_obt    text;
  v_esp    text;
  v_nom    text := 'el devengo se pone al día solo al repartir, deshacer o des-casar un jornal (y sin devengo, repartir no devenga nada)';
begin
  v_antes := case when v_mes is not null then pg_temp.c3_vivo('horas_devengo', v_mes) end;
  -- (si el mes de las pruebas trae un devengo de verdad que se quedó sin
  -- horas y se deshizo, el primer jornal lo vuelve a poner: es lo que toca,
  -- y se espera eso)
  v_dorm := pg_temp.c3_dev_dormido(v_mes);
  v_esp := format('sin_devengo=%s devengo=%s/120.00 deshecho=360.00/t repartido_otra_vez=120.00/t des_casado=360.00/t devengar=sin_cambios '
                  'cuadre_50=t',
                  case when v_antes is not null then 'ya_habia' when v_dorm then 'vuelve' else 'no_devenga' end,
                  case when v_antes is not null or v_dorm then 'sin_cambios' else pg_temp.c3_dev_accion(v_mes) end);
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (129, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (129, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    perform pg_temp.c3_jpersona();
    perform pg_temp.c3_jhora(-3511291, v_desde + 11, 8.0, 'C3-J29');
    perform pg_temp.c3_jhora(-3511292, v_desde + 19, 4.0, 'C3-J29');
    -- El Zelle del mes paga la primera, y se confirma: sin devengo, no devenga nada.
    v_j := pg_temp.c3_jornal(1291, v_desde + 13, 217.31, v_desde + 11, v_desde + 11);
    perform pg_temp.c3_confirmar();
    v_sin := case when v_antes is not null then 'ya_habia'
                  when pg_temp.c3_vivo('horas_devengo', v_mes) is null then 'no_devenga'
                  when v_dorm then 'vuelve' else 'DEVENGÓ' end;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    select l.monto::text into v_l1 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J29';
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    -- «Deshacer» el reparto: al confirmar, el devengo vuelve a llevar las dos.
    perform pg_temp.c3_jornal_deshacer((v_j->>'reparto_id')::uuid);
    perform pg_temp.c3_confirmar();
    select l.monto::text into v_l2 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J29';
    v_c2 := pg_temp.c3_ctl_devengo(v_mes);
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    -- Repartido otra vez (otro Zelle del mes, por la misma hora).
    v_j := pg_temp.c3_jornal(1292, v_desde + 14, 217.31, v_desde + 11, v_desde + 11);
    perform pg_temp.c3_confirmar();
    select l.monto::text into v_l3 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J29';
    v_c3 := pg_temp.c3_ctl_devengo(v_mes);
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    -- Y des-casado en la Bandeja (el reparto se queda «aplicado», sin su asiento vivo).
    perform pg_temp.c3_jornal_descasar((v_j->>'movimiento')::uuid);
    perform pg_temp.c3_confirmar();
    select l.monto::text into v_l4 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J29';
    v_c4 := pg_temp.c3_ctl_devengo(v_mes);
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r5 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_obt := format('sin_devengo=%s devengo=%s/%s deshecho=%s/%s repartido_otra_vez=%s/%s des_casado=%s/%s devengar=%s cuadre_50=%s',
                    v_sin, v_r1->>'accion', coalesce(v_l1, '-'), coalesce(v_l2, '-'), v_c2, coalesce(v_l3, '-'), v_c3,
                    coalesce(v_l4, '-'), v_c4, v_r5->>'accion', v_50);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (129, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 130. EL «ASÍ ES» APRUEBA HORAS DE UN MES YA DEVENGADO. El mes devengado
--      con su hora aprobada (240.00). Un Zelle fechado en el mes SIGUIENTE
--      se reparte por otra hora del mes, que estaba SIN aprobar: el «Así es»
--      la aprueba, y es trabajada en el mes y pagada después: al confirmar,
--      el devengo la lleva también (240.00 + 6 h × 30 = 420.00; antes el
--      devengo se quedaba en 240.00, «de ayer», y el control en rojo). Otro
--      Zelle, fechado EN EL MES, se reparte por otra hora sin aprobar: la
--      aprueba y la paga dentro del mes: el devengo NO cambia (el mismo
--      asiento). El control devengo y el cuadre 50, en verde las dos veces.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_tope   date := nullif(current_setting('mx3.tope', true), '')::date;
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_sigd   date;
  v_r1     jsonb;
  v_l1     text;
  v_l2     text;
  v_c2     text;
  v_as     uuid;
  v_l3     text;
  v_m3     text;
  v_c3     text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'el «Así es» aprueba horas de un mes ya devengado: pagadas después del fin de mes, el devengo las lleva; pagadas en el mes, no';
begin
  v_esp := format('devengo=%s/240.00 aprobada_y_pagada_despues=420.00/t aprobada_y_pagada_en_el_mes=420.00/el_mismo_asiento/t cuadre_50=t',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (130, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (130, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    select p.desde into v_sigd from periodos p where p.periodo = v_sig;
    perform pg_temp.c3_jpersona();
    perform pg_temp.c3_jhora(-3511301, v_desde + 11, 8.0, 'C3-J30');
    perform pg_temp.c3_jhora(-3511302, v_desde + 12, 6.0, 'C3-J30', false);
    perform pg_temp.c3_jhora(-3511303, v_desde + 18, 2.0, 'C3-J30', false);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    select l.monto::text into v_l1 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J30';
    -- El Zelle del mes siguiente, por la hora sin aprobar del día 12: la aprueba y la paga después.
    if v_sigd + 2 > v_tope then
      perform pg_temp.c3_fingir_hoy(v_sigd + 2);
    end if;
    perform pg_temp.c3_jornal(1301, v_sigd + 2, 181.07, v_desde + 12, v_desde + 12);
    perform pg_temp.c3_confirmar();
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    select l.monto::text into v_l2 from asiento_lineas l
     where l.asiento_id = v_as and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J30';
    v_c2 := pg_temp.c3_ctl_devengo(v_mes);
    -- El Zelle del mes, por la hora sin aprobar del día 18: la aprueba y la paga dentro del mes.
    perform pg_temp.c3_jornal(1302, v_desde + 20, 61.03, v_desde + 18, v_desde + 18);
    perform pg_temp.c3_confirmar();
    select l.monto::text into v_l3 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J30';
    v_m3 := case when pg_temp.c3_vivo('horas_devengo', v_mes) = v_as then 'el_mismo_asiento' else 'OTRO_ASIENTO' end;
    v_c3 := pg_temp.c3_ctl_devengo(v_mes);
    v_obt := format('devengo=%s/%s aprobada_y_pagada_despues=%s/%s aprobada_y_pagada_en_el_mes=%s/%s/%s cuadre_50=%s',
                    v_r1->>'accion', coalesce(v_l1, '-'), coalesce(v_l2, '-'), v_c2, coalesce(v_l3, '-'), v_m3, v_c3, pg_temp.c3_c50(v_mes));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (130, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 131. SI EL DEVENGO NO SE PUDO PONER AL DÍA, SE DICE; Y UN MES CERRADO NO SE
--      TOCA. El mes devengado con dos horas (360.00) y un Zelle del mes que
--      paga una SIN que el devengo se ponga al día (aquí, sin confirmar: como
--      si el libro lo hubiera rechazado): el control devengo lo dice (cuenta
--      8 h que un jornal ya pagó, con su asiento: antes no lo veía), el mes
--      NO se cierra así (MX008, y dice cómo) y fn_horas_devengar lo pone al
--      día (120.00); entonces SE CIERRA. Con el mes cerrado, otro Zelle cuyo
--      movimiento es de ese mes entra el primer día del mes abierto: el
--      devengo del mes cerrado es el mismo asiento, y el control no lo nombra.
--      Y un mes que quedó cerrado con el doble dentro (antes de esta guarda:
--      se simula dejándola sin efecto dentro de la prueba) sale en rojo en el
--      control devengo, con las horas que el jornal ya había pagado, hasta
--      que un asiento lo corrige y lo nombra en su motivo. (Cierra meses:
--      toma periodos en exclusiva, con el tope de medio segundo puesto ANTES
--      de pedir nada; si alguien lo tiene, «omitida». No apaga ningún
--      trigger.)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_dev    jsonb;
  v_j      jsonb;
  v_as     uuid;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_f      text;
  v_g      text;
  v_obt    text;
  v_esp    text := 'sin_poner_al_dia=f/jornal:8h/su_asiento cerrar=MX008/dice_como al_dia=sustituido/t cerrar=cerrado '
                   'pago_de_un_mes_cerrado=entra_en_el_abierto/el_mismo_devengo/t cerrado_con_el_doble=f/en_el_cerrado:8h corregido=t';
  v_nom    text := 'si el devengo no se pudo poner al día, el control lo dice y el mes no se cierra; al día, se cierra; un mes cerrado no se toca; y el cerrado con el doble dentro sigue en rojo';
begin
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (131, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (131, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    -- (el tope de medio segundo, ANTES de pedir nada: los cajones de los
    -- recibos y periodos tampoco se esperan más que eso; si alguien los
    -- tiene, la prueba sale «omitida» en vez de hacer esperar a la app)
    set local lock_timeout = '500ms';
    perform pg_temp.c3_candados_recibos();
    lock table public.periodos in exclusive mode;   -- antes que el de la cadena (ver la cabecera)
    perform pg_temp.c3_jpersona();
    perform pg_temp.c3_jhora(-3511311, v_desde + 11, 8.0, 'C3-J31');
    perform pg_temp.c3_jhora(-3511312, v_desde + 19, 4.0, 'C3-J31');
    -- a) Sin poner al día no se cierra; al día, sí; y cerrado, no se toca.
    begin
      v_dev := fn_horas_devengar(v_mes);
      v_j := pg_temp.c3_jornal(1311, v_desde + 13, 217.31, v_desde + 11, v_desde + 11);
      v_a := pg_temp.c3_ctl_devengo(v_mes)
             || case when exists (select 1 from fn_puentes_verificar() c
                                   cross join lateral jsonb_array_elements_text(coalesce(c.detalle->'fallan', '[]'::jsonb)) f(v)
                                   where c.control = 'devengo'
                                     and f.v like 'el devengo de ' || v_mes || ' (%que un jornal ya pagó dentro del mes (%'
                                                  || (v_j->'asiento'->>'numero') || '%')
                     then '/su_asiento' else '/sin_su_asiento' end;
      begin
        perform pg_temp.c3_cerrar_hasta(v_mes);
        v_b := 'cerrado';
        raise exception using errcode = 'MXT01';
      exception
        when sqlstate 'MXT01' then null;
        when sqlstate '55P03' then raise;
        when others then v_b := sqlstate || case when sqlerrm like '%desfasado%' and sqlerrm like '%fn_horas_devengar(%' then '/dice_como' else '' end;
      end;
      v_c := fn_horas_devengar(v_mes)->>'accion';
      v_c := v_c || '/' || pg_temp.c3_ctl_devengo(v_mes);
      v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
      perform pg_temp.c3_cerrar_hasta(v_mes);
      select p.estado into v_d from periodos p where p.periodo = v_mes;
      -- El pago de un mes YA CERRADO: su movimiento es de ese mes, y paga la otra hora.
      v_j := pg_temp.c3_jornal(1312, v_desde + 20, 173.19, v_desde + 19, v_desde + 19);
      perform pg_temp.c3_confirmar();
      v_e := format('%s/%s/%s',
                    case when (v_j->'asiento'->>'fecha_contable')::date > (select p.hasta from periodos p where p.periodo = v_mes)
                         then 'entra_en_el_abierto' else 'ENTRA_EN_EL_CERRADO' end,
                    case when pg_temp.c3_vivo('horas_devengo', v_mes) = v_as then 'el_mismo_devengo' else 'OTRO_DEVENGO' end,
                    pg_temp.c3_ctl_devengo(v_mes));
      raise exception using errcode = 'MXT01';
    exception
      when sqlstate 'MXT01' then null;
    end;
    -- b) Un mes que ya quedó cerrado con el doble dentro (como antes de la
    -- guarda del cierre). La guarda se deja SIN EFECTO dentro de la prueba
    -- cambiando su función por una que deja pasar («create or replace»: no
    -- le pide ningún candado a periodos, nadie más la ve cambiada y se
    -- deshace con la prueba). Antes se apagaba su trigger con «alter table»,
    -- que sí pide la tabla.
    v_dev := fn_horas_devengar(v_mes);
    v_j := pg_temp.c3_jornal(1313, v_desde + 13, 217.31, v_desde + 11, v_desde + 11);
    execute 'create or replace function public.fn_puente_periodos_devengo() returns trigger language plpgsql '
         || 'set search_path = public, pg_temp as $b$ begin return new; end $b$';
    perform pg_temp.c3_cerrar_hasta(v_mes);
    v_f := pg_temp.c3_ctl_devengo(v_mes);
    -- El ajuste, en el mes abierto, que lo nombra.
    perform fn_postear(jsonb_build_object(
      'fecha', to_char((select p.desde from periodos p where p.periodo = v_sig), 'YYYY-MM-DD'),
      'descripcion', 'c3-pruebas: lo deja dicho (se deshace)',
      'motivo', 'c3: corrige el devengo ' || (v_dev->>'asiento') || ', que contó horas que un jornal ya había pagado',
      'lineas', jsonb_build_array(jsonb_build_object('cuenta', current_setting('mx3.vehiculo'), 'monto', '1.00'),
                                  jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-1.00'))));
    v_g := pg_temp.c3_ctl_devengo(v_mes);
    v_obt := format('sin_poner_al_dia=%s cerrar=%s al_dia=%s cerrar=%s pago_de_un_mes_cerrado=%s cerrado_con_el_doble=%s corregido=%s',
                    v_a, v_b, v_c, v_d, v_e, v_f, v_g);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := 'omitida: periodos en uso (lock_timeout)';
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (131, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 132. NÓMINA Y JORNAL EN EL MISMO MES. Cuatro horas aprobadas (8, 4, 2 y 6
--      h, a 30). La nómina del mes paga la primera (su marca lo dice) y un
--      Zelle del mes se reparte por las dos primeras (c10 deja entrar la que
--      ya pagó la nómina, y lo avisa): el devengo lleva solo las dos que
--      nadie pagó (2 h y 6 h: 240.00; antes llevaba también la del jornal:
--      360.00). La que pagaron los dos sale UNA vez, con la nómina (fuera:
--      una por la nómina y una por el jornal), y el asiento nombra el journal
--      y el asiento del jornal. En el libro, el 5000 de su obra y CO en el
--      mes: el journal (250.00) y el devengo (240.00); y el pago real del
--      jornal (173.19).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_k      uuid := '00000000-0000-4000-a000-00000c300132';
  v_jn     text;
  v_j      jsonb;
  v_r1     jsonb;
  v_as     uuid;
  v_p0     jsonb;
  v_p1     jsonb;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'nómina y jornal en el mismo mes: el devengo lleva solo lo que ninguno de los dos pagó, y la hora que pagaron los dos sale una vez';
begin
  v_esp := format('devengo=%s linea=240.00 nomina=+1/+8 jornal=+1/+4 la_de_los_dos=con_la_nomina dicho=t control=t mes=490.00 pago=173.19',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (132, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (132, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    perform pg_temp.c3_jpersona();
    v_p0 := coalesce(fn_puente_devengo_plan(v_mes)->'corte', '{}'::jsonb);
    perform pg_temp.c3_jhora(-3511321, v_desde + 11, 8.0, 'C3-J32');
    perform pg_temp.c3_jhora(-3511322, v_desde + 12, 4.0, 'C3-J32');
    perform pg_temp.c3_jhora(-3511323, v_desde + 18, 2.0, 'C3-J32');
    perform pg_temp.c3_jhora(-3511324, v_desde + 19, 6.0, 'C3-J32');
    -- La nómina de prueba del mes paga la primera (su journal, y su marca).
    v_jn := pg_temp.c3_nomina(v_k, v_desde + 13, v_obra, 'C3-J32', 250.00);
    perform pg_temp.c3_marca(jsonb_build_array(jsonb_build_object('horas_id', -3511321, 'corrida_id', v_k, 'dia_pago', v_desde + 13)));
    -- El Zelle del mes, repartido por las dos primeras.
    v_j := pg_temp.c3_jornal(132, v_desde + 14, 173.19, v_desde + 11, v_desde + 12);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    v_p1 := coalesce(fn_puente_devengo_plan(v_mes)->'corte', '{}'::jsonb);
    select format('devengo=%s linea=%s nomina=+%s/+%s jornal=+%s/+%s la_de_los_dos=%s dicho=%s control=%s mes=%s pago=%s',
                  v_r1->>'accion',
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = v_as and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J32'), '-'),
                  coalesce((v_p1->>'reportes')::int, 0) - coalesce((v_p0->>'reportes')::int, 0),
                  trim_scale(coalesce((v_p1->>'horas')::numeric, 0) - coalesce((v_p0->>'horas')::numeric, 0)),
                  coalesce((v_p1->'jornales'->>'reportes')::int, 0) - coalesce((v_p0->'jornales'->>'reportes')::int, 0),
                  trim_scale(coalesce((v_p1->'jornales'->>'horas')::numeric, 0) - coalesce((v_p0->'jornales'->>'horas')::numeric, 0)),
                  case when coalesce(v_p1->'ids', '[]'::jsonb) @> '[-3511321]'::jsonb
                            and not coalesce(v_p1->'jornales'->'ids', '[]'::jsonb) @> '[-3511321]'::jsonb
                            and coalesce(v_p1->'jornales'->'ids', '[]'::jsonb) @> '[-3511322]'::jsonb
                            and (v_r1->'fuera'->>'pagadas')::int = (v_p1->>'reportes')::int
                            and (v_r1->'fuera'->>'pagadas_jornal')::int = (v_p1->'jornales'->>'reportes')::int
                       then 'con_la_nomina' else 'MAL' end,
                  case when a.descripcion like '%que la nómina ya había pagado (%' || v_jn || '%) y % h que un jornal ya había pagado (%'
                                               || (v_j->'asiento'->>'numero') || '%'
                            and a.procedencia->>'corte_nomina' like '%que la nómina ya había pagado%' || v_jn || '%'
                            and a.procedencia->>'corte_jornal' like '%que un jornal%' || (v_j->'asiento'->>'numero') || '%'
                            and a.procedencia->'documento'->'pagadas'->'journals' ? v_jn
                            and a.procedencia->'documento'->'pagadas_jornal'->'asientos' ? (v_j->'asiento'->>'numero') then 't' else 'f' end,
                  pg_temp.c3_ctl_devengo(v_mes),
                  pg_temp.c3_mo(v_mes, v_obra, 'C3-J32'), pg_temp.c3_pago(v_mes, v_obra, 'C3-J32'))
      into v_obt
      from asientos a
     where a.id = v_as;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (132, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 133. SI LOS REPARTOS DE LOS JORNALES NO SE DEJAN LEER, NO SE SUPONE NADA.
--      Con c10 pegado y sus repartos sin poder leerse (otra forma de sus
--      tablas —un c10 que c3 no conoce—, un permiso), c3 no sabe qué horas
--      pagó ya un jornal: el plan lo dice (jornales_sin_leer), devengar se
--      NIEGA (MX008, y manda a pegar c10 y c3) en vez de devengar a ciegas;
--      con un devengo ya puesto, ese devengo SE QUEDA como estaba (retenido:
--      ni se rehace ni se deshace) y el control devengo lo dice. En cuanto
--      se dejan leer, todo como siempre.
--      SIN TOCAR LAS TABLAS DE c10 (el arreglo de la Fase 11c, 14-nov-2026:
--      antes la prueba le cambiaba un instante el nombre a una columna de
--      jornal_reparto_horas, y eso pide la tabla EN EXCLUSIVA: quien abriera
--      Costo por obra en ese momento esperaba a que acabara). Ahora se mira
--      en dos pasos, y ninguno pide un candado sobre una tabla:
--        0) EL CORTE DE VERDAD, con una lectura que de verdad no puede hacer
--           entera: el dueño por la API (sus permisos por fila; se le deja
--           ejecutarlo un instante, dentro de la prueba). No da media
--           respuesta: jornales = error, con su porqué, y ninguna hora
--           pagada por un jornal.
--        1) LO QUE HACE c3 CON ESA RESPUESTA: el corte, dentro de la prueba,
--           se envuelve en uno DE PRUEBA (pg_temp.c3_corte_de_prueba) que
--           contesta lo que el de verdad y, cuando la prueba lo pide, lo
--           que el de verdad contesta de los jornales si su lectura falla.
--           El plan, fn_horas_devengar y el control son los de verdad.
--      (Con la columna cambiada de verdad, y el cierre:
--      pruebas/conta/c3-jornal.sh, su escena 12.)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_antes  uuid;
  v_k      jsonb;
  v_0      text;
  v_p      jsonb;
  v_a      text;
  v_b      text;
  v_l      text;
  v_as     uuid;
  v_c      text;
  v_d      text;
  v_e      text;
  v_f      text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'si los repartos de los jornales no se dejan leer, no se supone nada: no se devenga a ciegas, el devengo que había se queda y el control lo dice';
begin
  v_antes := case when v_mes is not null then pg_temp.c3_vivo('horas_devengo', v_mes) end;
  v_esp := format('corte_sin_leerlos_enteros=error/sin_media_respuesta | sin_leer: plan=jornales_sin_leer/error devengar=%s | leidos: '
                  'linea=240.00 | sin_leer_con_devengo: control=f/sin_leer devengar=retenido el_mismo_asiento=t | leidos_otra_vez: control=t',
                  case when v_antes is null then 'MX008/dice_que_pegar' else 'retenido' end);
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (133, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (133, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    perform pg_temp.c3_jpersona();
    perform pg_temp.c3_jhora(-3511331, v_desde + 11, 8.0, 'C3-J33');
    -- 0) El corte de verdad, en una sesión que no lee los repartos enteros.
    execute 'grant execute on function public.fn_puente_devengo_corte(bigint[], date) to authenticated';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    begin
      v_k := public.fn_puente_devengo_corte(array[-3511331]::bigint[], v_desde + 27);
      v_0 := case when v_k->>'jornales' = 'error' and v_k->>'jornales_error' like '42501:%permisos por fila%'
                       and v_k->'pagadas_jornal' = '[]'::jsonb
                  then 'error/sin_media_respuesta'
                  else coalesce(v_k->>'jornales', '-') || '/' || left(coalesce(v_k->>'jornales_error', (v_k->'pagadas_jornal')::text, '-'), 80) end;
    exception when others then
      v_0 := sqlstate || ' ' || left(sqlerrm, 80);
    end;
    execute 'reset role';
    execute 'revoke execute on function public.fn_puente_devengo_corte(bigint[], date) from authenticated';
    -- 1) Los repartos, sin poder leerse (el corte de prueba).
    perform pg_temp.c3_corte_de_prueba();
    perform set_config('mx3.jornales_sin_leer', 'si', true);
    v_p := fn_puente_devengo_plan(v_mes);
    v_a := coalesce(v_p->>'codigo', v_p->>'accion', '-') || '/' || coalesce(v_p->'corte'->'jornales'->>'lectura', '-');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    begin
      v_b := fn_horas_devengar(v_mes)->>'accion';
    exception when others then
      v_b := sqlstate || case when sqlerrm like '%No se pudo leer qué horas%' and sqlerrm like '%c10-costo-obra.sql%' then '/dice_que_pegar' else '' end;
    end;
    execute 'reset role';
    -- Se dejan leer: se devenga.
    perform set_config('mx3.jornales_sin_leer', 'no', true);
    perform fn_horas_devengar(v_mes);
    v_as := pg_temp.c3_vivo('horas_devengo', v_mes);
    select l.monto::text into v_l from asiento_lineas l
     where l.asiento_id = v_as and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J33';
    -- Y otra vez sin poder leerse, con el devengo puesto.
    perform set_config('mx3.jornales_sin_leer', 'si', true);
    v_c := pg_temp.c3_ctl_devengo(v_mes);
    v_d := fn_horas_devengar(v_mes)->>'accion';
    v_e := case when pg_temp.c3_vivo('horas_devengo', v_mes) = v_as then 't' else 'f' end;
    perform set_config('mx3.jornales_sin_leer', 'no', true);
    v_f := pg_temp.c3_ctl_devengo(v_mes);
    v_obt := format('corte_sin_leerlos_enteros=%s | sin_leer: plan=%s devengar=%s | leidos: linea=%s | sin_leer_con_devengo: control=%s '
                    'devengar=%s el_mismo_asiento=%s | leidos_otra_vez: control=%s', v_0, v_a, v_b, coalesce(v_l, '-'), v_c, v_d, v_e, v_f);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (133, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 134. LAS PROTECCIONES DEL CORTE DE LOS JORNALES. La marca de versión de c3
--      es la de la Fase 11c (2026111401 o más); el trigger que pone el
--      devengo al día está sobre asientos, es de restricción y DIFERIDO
--      (corre al confirmar), está encendido y lleva su condición (no se
--      encola por cualquier asiento); su función NO corre con permisos de
--      más y nadie de la API la ejecuta; el corte sigue interno y sin
--      permisos de más; los dos leen lo de c10 solo si está (to_regclass:
--      c10 se pega después y es opcional) y NO LEEN NI UN IMPORTE (ni el
--      monto de un reparto ni la tarifa de nadie: solo qué reporte de horas
--      cubre y cuál es su asiento; desde C-F7, 9-dic-2026, del pago
--      clasificado a mano mira además el SIGNO —que el movimiento del banco
--      es una salida y que su línea es un cargo—, nunca la cifra); y el plan
--      dice si los leyó como toca (sin c10: no_esta; con c10: ok). Solo lee
--      el catálogo y un plan.
do $$
declare
  v_obt text;
  v_esp text := 'marca=t trigger=diferido/activo/con_condicion funcion=sin_permisos_de_mas/interna corte=interno/sin_permisos_de_mas '
                'lee_c10_si_esta=t sin_importes=t jornales=como_toca';
  v_p   text := (select p.periodo from periodos p where p.tipo = 'mes' order by p.desde limit 1);
  v_lec text;
begin
  begin
    v_lec := fn_puente_devengo_plan(v_p)->'corte'->'jornales'->>'lectura';
  exception when others then
    v_lec := sqlstate;
  end;
  select format('marca=%s trigger=%s funcion=%s corte=%s lee_c10_si_esta=%s sin_importes=%s jornales=%s',
                coalesce((select case when substring(p.prosrc from '([0-9]{10})')::bigint >= 2026111401 then 't' else 'f' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_version()')), 'f'),
                coalesce((select case when t.tgconstraint <> 0 and t.tgdeferrable and t.tginitdeferred then 'diferido' else 'NO_DIFERIDO' end
                                 || '/' || case when t.tgenabled in ('O', 'A') then 'activo' else 'APAGADO' end
                                 || '/' || case when t.tgqual is not null then 'con_condicion' else 'SIN_CONDICION' end
                            from pg_trigger t
                           where t.tgrelid = 'public.asientos'::regclass and t.tgname = 'trg_puente_asientos_jornal'
                             and not t.tgisinternal
                             and t.tgfoid = to_regprocedure('public.fn_puente_asientos_jornal()')), 'no_esta'),
                coalesce((select case when not p.prosecdef then 'sin_permisos_de_mas' else 'SECURITY_DEFINER' end
                                 || '/' || case when not has_function_privilege('anon', p.oid, 'execute')
                                                     and not has_function_privilege('authenticated', p.oid, 'execute')
                                                     and not has_function_privilege('service_role', p.oid, 'execute') then 'interna' else 'ABIERTA' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_asientos_jornal()')), 'no_esta'),
                coalesce((select case when not has_function_privilege('anon', p.oid, 'execute')
                                           and not has_function_privilege('authenticated', p.oid, 'execute')
                                           and not has_function_privilege('service_role', p.oid, 'execute') then 'interno' else 'ABIERTO' end
                                 || '/' || case when not p.prosecdef then 'sin_permisos_de_mas' else 'SECURITY_DEFINER' end
                            from pg_proc p where p.oid = to_regprocedure('public.fn_puente_devengo_corte(bigint[],date)')), 'no_esta'),
                coalesce((select case when bool_and(p.prosrc like '%to_regclass(''public.jornal_repartos'')%'
                                                    and p.prosrc like '%to_regclass(''public.jornal_reparto_horas'')%') then 't' else 'f' end
                            from pg_proc p
                           where p.oid in (to_regprocedure('public.fn_puente_devengo_corte(bigint[],date)'),
                                           to_regprocedure('public.fn_puente_asientos_jornal()'))
                          having count(*) = 2), '-'),
                -- (9-dic-2026, C-F7: del pago clasificado a mano el corte mira solo el SIGNO —que el movimiento del banco es una
                -- salida, «m.monto < 0», y que la línea de su asiento es un cargo, «l.monto > 0»—, nunca la cifra: esas dos
                -- comparaciones, escritas exactamente así, se apartan antes de mirar; cualquier otro uso de un importe sigue en rojo)
                coalesce((select case when bool_and(regexp_replace(p.prosrc, '\m(m\.monto < 0|l\.monto > 0)(?![0-9.])', '', 'g')
                                                    !~* '\m(monto|tarifa_sale|tarifa_equipo|tarifa|costo_hora)\M') then 't' else 'f' end
                            from pg_proc p
                           where p.oid in (to_regprocedure('public.fn_puente_devengo_corte(bigint[],date)'),
                                           to_regprocedure('public.fn_puente_asientos_jornal()'))
                          having count(*) = 2), '-'),
                case when v_lec is not distinct from (case when to_regclass('public.jornal_repartos') is not null
                                                              and to_regclass('public.jornal_reparto_horas') is not null
                                                         then 'ok' else 'no_esta' end)
                     then 'como_toca' else coalesce(v_lec, 'no_lo_dice') end)
    into v_obt;
  insert into _pruebas values (134, 'las protecciones del corte de los jornales: la marca de versión de c3, el trigger diferido sobre asientos y su función sin permisos de más, y nada de importes',
                               v_esp, coalesce(v_obt, '-'), coalesce(v_obt = v_esp, false));
end $$;

-- 135. DEVENGAR TOMA SU TURNO EN LA CADENA ANTES DE MIRAR LAS HORAS. Con una
--      nómina o un jornal confirmando en el mismo instante, el devengo no
--      puede entrar con las horas que vio antes de que confirmaran: pide el
--      candado de la cadena del libro (el de c2, el que toma todo posteo)
--      ANTES de leer qué horas siguen sin pagar, no al postear. Una sola
--      sesión no puede hacer esperar a otra; aquí se mira eso mismo por
--      dentro: la marca de la nómina, DE PRUEBA, apunta si la sesión ya
--      tiene ese candado en el momento en que el devengo la lee (antes del
--      primer posteo de la prueba). Y la función del trigger de los jornales,
--      que corre al confirmar con la cadena ya puesta, no espera un candado
--      más de medio segundo (lock_timeout en su configuración). Con dos
--      sesiones de verdad: las escenas 10 y 11 de
--      pruebas/conta/c3-concurrencia.sh (la nómina) y la 11 de
--      pruebas/conta/c3-jornal.sh (el jornal).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_r      jsonb;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'devengar toma su turno en la cadena del libro antes de mirar las horas, y el trigger de los jornales no espera un candado más de medio segundo';
begin
  v_esp := format('cadena_al_mirar=true devengo=%s linea=240.00 espera_del_trigger=500ms',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_equipo is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (135, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, alguien del equipo, obra o mes abierto'), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    insert into costos_equipo (usuario_id, costo_hora) values (v_equipo, 30.00)
    on conflict (usuario_id) do update set costo_hora = 30.00;
    perform pg_temp.c3_hora(-3511351, v_desde + 11, 8.0, 'C3-J35');
    perform pg_temp.c3_marca('[]'::jsonb, 'mira');
    perform set_config('mx3.cadena_al_mirar', 'no_la_leyo', true);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r := fn_horas_devengar(v_mes);
    execute 'reset role';
    v_obt := format('cadena_al_mirar=%s devengo=%s linea=%s espera_del_trigger=%s',
                    coalesce(nullif(current_setting('mx3.cadena_al_mirar', true), ''), 'no_la_leyo'), v_r->>'accion',
                    coalesce((select l.monto::text from asiento_lineas l
                               where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                                 and l.proyecto_id = v_obra and l.co = 'C3-J35'), '-'),
                    coalesce((select coalesce((select substring(c from '^lock_timeout=(.*)$') from unnest(p.proconfig) c
                                                where c like 'lock_timeout=%'), 'SIN_TOPE')
                                from pg_proc p where p.oid = to_regprocedure('public.fn_puente_asientos_jornal()')), 'no_esta'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (135, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 136. EL DEVENGO QUE SE QUEDA SIN HORAS, Y VUELVE (la revisión de la Fase
--      11c). El mes devengado con UNA hora, la única que tiene por devengar
--      (240.00). Un Zelle del mes la paga: al confirmar, el devengo no se
--      rehace: SE DESHACE (no queda nada trabajado y sin pagar; su papel
--      queda «no_aplica: sin_horas»). «Deshacer» ese reparto: la hora vuelve
--      a estar aprobada y sin pagar, y EL DEVENGO VUELVE SOLO (240.00, como
--      sustituto del que se deshizo; el control no lo nombra). Repartido
--      otra vez, se deshace otra vez; des-casado en la Bandeja, vuelve; y
--      devengar a mano al final no hace nada: ya estaba. (Con el c3 de la
--      primera vuelta de esta fase el devengo NO volvía: el mes se quedaba
--      sin él, con una hora aprobada y sin pagar, y nada lo decía, porque el
--      control solo compara devengos vivos.) Hace falta que el mes de las
--      pruebas no tenga otras horas por devengar (de verdad): con ellas el
--      devengo nunca se queda sin horas, y la prueba sale «omitida» y lo
--      dice (lo mira el banco: pruebas/conta/c3-jornal.sh, su escena 13).
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_sig    text := nullif(current_setting('mx3.sig_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_j      jsonb;
  v_r1     jsonb;
  v_l1     text;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_r5     jsonb;
  v_50     text := 't';
  v_obt    text;
  v_esp    text;
  v_nom    text := 'el devengo que se queda sin horas (un jornal del mes pagó todo lo que llevaba) se deshace, y vuelve solo si ese jornal se deshace o se des-casa';
begin
  v_esp := format('devengo=%s/240.00 lo_paga_todo=se_deshace/no_aplica:sin_horas deshecho=vuelve/240.00/sustituye/t '
                  'repartido_otra_vez=se_deshace des_casado=vuelve/240.00/t devengar=sin_cambios cuadre_50=t',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_sig is null then
    insert into _pruebas values (136, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra, o el mes abierto y el siguiente'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (136, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  if pg_temp.c3_vivo('horas_devengo', v_mes) is not null
     or coalesce((fn_puente_devengo_plan(v_mes)->>'total')::numeric, 0) <> 0 then
    insert into _pruebas values (136, v_nom, v_esp,
      format('omitida: %s ya tiene horas de verdad por devengar (o su devengo): con ellas el devengo de la prueba no se queda sin '
             'horas, que es lo que aquí se mira (lo corre el banco: pruebas/conta/c3-jornal.sh)', v_mes), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    perform pg_temp.c3_jpersona();
    perform pg_temp.c3_jhora(-3511361, v_desde + 11, 8.0, 'C3-J36');
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    v_r1 := fn_horas_devengar(v_mes);
    execute 'reset role';
    select l.monto::text into v_l1 from asiento_lineas l
     where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J36';
    -- El Zelle del mes paga la única hora: al confirmar, el devengo se deshace.
    v_j := pg_temp.c3_jornal(1361, v_desde + 13, 217.31, v_desde + 11, v_desde + 11);
    perform pg_temp.c3_confirmar();
    v_a := case when pg_temp.c3_vivo('horas_devengo', v_mes) is null then 'se_deshace' else 'SIGUE' end || '/'
           || coalesce((select d.estado || ':' || coalesce(d.codigo, '-') from puente_documentos d
                         where d.tabla = 'horas_devengo' and d.documento_id = v_mes), 'sin_papel');
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    -- «Deshacer» el reparto: la hora vuelve a estar sin pagar, y el devengo vuelve solo.
    perform pg_temp.c3_jornal_deshacer((v_j->>'reparto_id')::uuid);
    perform pg_temp.c3_confirmar();
    select format('vuelve/%s/%s/%s', coalesce(l.monto::text, '-'), case when a.sustituye_a is not null then 'sustituye' else 'SIN_SUSTITUIR' end,
                  pg_temp.c3_ctl_devengo(v_mes))
      into v_b
      from asientos a
      left join asiento_lineas l on l.asiento_id = a.id and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J36'
     where a.id = pg_temp.c3_vivo('horas_devengo', v_mes);
    v_b := coalesce(v_b, 'NO_VUELVE');
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    -- Repartido otra vez (otro Zelle del mes, por la misma hora): se deshace otra vez.
    v_j := pg_temp.c3_jornal(1362, v_desde + 14, 217.31, v_desde + 11, v_desde + 11);
    perform pg_temp.c3_confirmar();
    v_c := case when pg_temp.c3_vivo('horas_devengo', v_mes) is null then 'se_deshace' else 'SIGUE' end;
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    -- Y des-casado en la Bandeja: vuelve.
    perform pg_temp.c3_jornal_descasar((v_j->>'movimiento')::uuid);
    perform pg_temp.c3_confirmar();
    select format('vuelve/%s/%s', coalesce(l.monto::text, '-'), pg_temp.c3_ctl_devengo(v_mes))
      into v_d
      from asientos a
      left join asiento_lineas l on l.asiento_id = a.id and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-J36'
     where a.id = pg_temp.c3_vivo('horas_devengo', v_mes);
    v_d := coalesce(v_d, 'NO_VUELVE');
    if pg_temp.c3_c50(v_mes) <> 't' then v_50 := 'f'; end if;
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    begin
      v_r5 := fn_horas_devengar(v_mes);
    exception when others then
      v_r5 := jsonb_build_object('accion', sqlstate);
    end;
    execute 'reset role';
    v_obt := format('devengo=%s/%s lo_paga_todo=%s deshecho=%s repartido_otra_vez=%s des_casado=%s devengar=%s cuadre_50=%s',
                    v_r1->>'accion', coalesce(v_l1, '-'), v_a, v_b, v_c, v_d, v_r5->>'accion', v_50);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (136, v_nom, v_esp, coalesce(v_obt, 'no devengó'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- =====================================================================
-- LA SEGUNDA VUELTA DE LA FASE 11c (14-nov-2026): EL DEVENGO QUE EL PUENTE
-- DESHIZO Y QUE VUELVE A TENER QUÉ DEVENGAR. De la 137 a la 139 (ver la
-- cabecera). Con el c3 de antes (marca 2026111401) las tres FALLAN: el
-- control no lo decía y el mes se cerraba. Cada una va en TRAMOS CORTOS,
-- cada tramo su subtransacción (ver «LOS TRAMOS CORTOS», arriba): ninguno
-- tiene el libro tomado más de lo que tardan dos lecturas del control o
-- dos cierres. (Van antes de la 118, que tiene que ser la última.)
-- =====================================================================

-- 137. LAS HORAS APROBADAS DESPUÉS. (a) El mes devengado con una hora (8 h ×
--      30 = 240.00). Una nómina (de prueba) paga dentro del mes TODO lo que
--      el devengo llevaba: al ponerlo al día (lo que hace c15 al postear), SE
--      DESHACE (su papel: «no_aplica: sin_horas»). Después se aprueba OTRO
--      reporte de ese mes (4 h × 30 = 120.00), que nadie paga: el control
--      devengo lo dice (el devengo se deshizo y hoy el mes tiene 4 h
--      aprobadas y sin pagar, 120.00 a estándar, y ningún devengo); select
--      fn_horas_devengar(mes); lo vuelve a poner (sustituido, 120.00) y el
--      control queda en verde. (b) En ese estado, la fila del cierre que lo
--      cuenta («puentes: devengo»: 130 + su lugar entre los controles de los
--      puentes en rojo, la 131 si es el único) detiene; sin c9, se dice. (c)
--      Y el mes NO SE CIERRA (MX008, y dice cómo); devengado otra vez, se
--      cierra. LO QUE NO SALTA: (d) el devengo deshecho que sigue SIN nada
--      que devengar (el control no lo nombra y el mes se cierra); (e) el mes
--      que NUNCA se devengó, con horas aprobadas y sin pagar (tampoco: un
--      mes que Edgar no devengó no se devenga solo, y se cierra); y (f) el
--      devengo RETIRADO A MANO (su reverso puesto por dentro, en el SQL
--      Editor), con horas aprobadas y sin pagar (tampoco: fue a propósito).
--      (Con el c3 de antes: aprobada_despues=t, cierre=t y cerrar=cerrado.)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_k      uuid := '00000000-0000-4000-a000-00000c300137';
  v_c9     boolean := to_regprocedure('public.fn_cierre_revisar(text)') is not null;
  v_nunca  text;
  v_dn     date;
  v_r1     jsonb;
  v_l1     text;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text := 'sin_c9';
  v_e      text;
  v_f      text;
  v_g      text;
  v_h      text := 'no_hay_mes';
  v_i      text;
  v_j      text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'el devengo que se deshizo por quedarse sin horas y vuelve a tenerlas (se aprueban después): el control lo dice, el cierre lo cuenta y el mes no se cierra hasta devengarlo otra vez; el que sigue sin horas, el mes que nunca se devengó y el devengo retirado a mano no saltan';
begin
  -- (el primer mes abierto, desde el del devengo, que NUNCA se devengó: hoy, el mismo)
  if v_desde is not null then
    select p.periodo, p.desde into v_nunca, v_dn
      from periodos p
     where p.tipo = 'mes' and p.estado = 'abierto' and p.desde >= v_desde
       and not exists (select 1 from asientos a where a.origen_tabla = 'horas_devengo' and a.origen_id = p.periodo)
     order by p.desde limit 1;
  end if;
  v_esp := format('devengo=%s/240.00 lo_paga_todo=reversado/no_aplica:sin_horas aprobada_despues=f/deshecho:4h:120.00 '
                  'devengar=sustituido/120.00/t | cierre=%s | cerrar=MX008/dice_como devengado=cerrado | sin_nada_que_devengar=t/cerrado '
                  '| nunca_devengado=%s | retirado_a_mano=contabilizado:-/t/cerrado | ya_cerrado=cerrado/t',
                  pg_temp.c3_dev_accion(v_mes), case when v_c9 then 'detiene/en_su_fila' else 'sin_c9' end,
                  case when v_nunca is not null then 't/cerrado' else 'no_hay_mes' end);
  if v_dueno is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (137, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra o mes abierto'), null);
    return;
  end if;
  begin
    -- a) Lo dice, y devengar lo resuelve.
    begin
      perform pg_temp.c3_dv_abrir();
      perform pg_temp.c3_jhora(-3511371, v_desde + 11, 8.0, 'C3-D37');
      v_r1 := pg_temp.c3_devengar_dueno(v_mes);
      select l.monto::text into v_l1 from asiento_lineas l
       where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-D37';
      -- La nómina (de prueba) paga dentro del mes todo lo que el devengo llevaba: al ponerlo al día, se deshace.
      -- (Cada cosa en su sentencia: lo que se lee después ve lo que dejó la anterior.)
      perform pg_temp.c3_paga_todo(v_mes, v_k, v_desde + 13, 'C3-D37');
      v_a := fn_horas_devengar(v_mes)->>'accion';
      v_a := v_a || '/' || pg_temp.c3_dev_papel(v_mes);
      -- Se aprueba DESPUÉS otro reporte de ese mes, que nadie paga.
      perform pg_temp.c3_jhora(-3511372, v_desde + 19, 4.0, 'C3-D37');
      v_b := pg_temp.c3_ctl_devengo(v_mes);
      -- Lo que lo resuelve: devengar otra vez (el dueño, sin el código del teléfono).
      v_c := pg_temp.c3_devengar_dueno(v_mes)->>'accion';
      v_c := v_c || '/' || coalesce((select l.monto::text from asiento_lineas l
                                      where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                                        and l.proyecto_id = v_obra and l.co = 'C3-D37'), '-')
                 || '/' || pg_temp.c3_ctl_devengo(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    -- b) La fila del cierre que lo cuenta (c9, si está).
    if v_c9 then
      begin
        perform pg_temp.c3_dv_abrir();
        perform pg_temp.c3_dv_deshecho(v_mes, v_desde, v_k, 'C3-D37', -3511371);
        perform pg_temp.c3_jhora(-3511372, v_desde + 19, 4.0, 'C3-D37');
        v_d := pg_temp.c3_cierre_devengo(v_mes);
        raise exception using errcode = 'MXT00';
      exception
        when sqlstate 'MXT00' then null;
      end;
    end if;
    -- c) El mes no se cierra así; devengado otra vez, sí.
    begin
      perform pg_temp.c3_dv_abrir(true);
      perform pg_temp.c3_dv_deshecho(v_mes, v_desde, v_k, 'C3-D37', -3511371);
      perform pg_temp.c3_jhora(-3511372, v_desde + 19, 4.0, 'C3-D37');
      v_e := pg_temp.c3_cerrar_prueba(v_mes);
      perform fn_horas_devengar(v_mes);
      v_f := pg_temp.c3_cerrar_prueba(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    -- d) Deshecho y SIN nada nuevo que devengar: no salta, y se cierra.
    begin
      perform pg_temp.c3_dv_abrir(true);
      perform pg_temp.c3_dv_deshecho(v_mes, v_desde, v_k, 'C3-D37', -3511371);
      v_g := pg_temp.c3_ctl_devengo(v_mes) || '/' || pg_temp.c3_cerrar_prueba(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    -- e) El mes que NUNCA se devengó, con horas aprobadas y sin pagar: no salta, y se cierra.
    if v_nunca is not null then
      begin
        perform pg_temp.c3_dv_abrir(true);
        -- (si ese mes no es el del devengo, para llegar a él hay que cerrar antes el del devengo, que sí se devengó de
        -- verdad: se pone al día aquí, por si lo pide —no es lo que se mira—, y se deshace con lo demás)
        if v_nunca <> v_mes then
          begin
            perform fn_horas_devengar(v_mes);
          exception
            when sqlstate '55P03' then raise;
            when others then null;
          end;
        end if;
        perform pg_temp.c3_jhora(-3511373, v_dn + 11, 6.0, 'C3-D37');
        v_h := pg_temp.c3_ctl_devengo(v_nunca) || '/' || pg_temp.c3_cerrar_prueba(v_nunca);
        raise exception using errcode = 'MXT00';
      exception
        when sqlstate 'MXT00' then null;
      end;
    end if;
    -- f) El devengo retirado A MANO (su reverso puesto por dentro, como en el SQL Editor), y otra hora aprobada después:
    -- tampoco salta (su papel no dice que lo deshizo el puente), y se cierra.
    begin
      perform pg_temp.c3_dv_abrir(true);
      perform pg_temp.c3_jhora(-3511374, v_desde + 11, 8.0, 'C3-D37');
      perform fn_horas_devengar(v_mes);
      perform fn_reversar_interno(pg_temp.c3_vivo('horas_devengo', v_mes), 'c3-pruebas: el devengo se retira a mano (se deshace)',
                                  'reverso', jsonb_build_object('funcion', 'c3-pruebas'));
      perform pg_temp.c3_jhora(-3511375, v_desde + 19, 4.0, 'C3-D37');
      v_i := case when pg_temp.c3_vivo('horas_devengo', v_mes) is null then pg_temp.c3_dev_papel(v_mes) else 'SIGUE_VIVO' end
             || '/' || pg_temp.c3_ctl_devengo(v_mes) || '/' || pg_temp.c3_cerrar_prueba(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    -- g) El mes YA CERRADO con su devengo deshecho, al que se le aprueba una hora después: tampoco salta (cerrado ya no se
    -- devenga: un rojo ahí no tendría arreglo, y el control de los puentes detiene el cierre de cualquier mes).
    begin
      perform pg_temp.c3_dv_abrir(true);
      perform pg_temp.c3_dv_deshecho(v_mes, v_desde, v_k, 'C3-D37', -3511371);
      perform pg_temp.c3_cerrar_hasta(v_mes);
      perform pg_temp.c3_jhora(-3511376, v_desde + 19, 4.0, 'C3-D37');
      v_j := (select p.estado from periodos p where p.periodo = v_mes) || '/' || pg_temp.c3_ctl_devengo(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    v_obt := format('devengo=%s/%s lo_paga_todo=%s aprobada_despues=%s devengar=%s | cierre=%s | cerrar=%s devengado=%s '
                    '| sin_nada_que_devengar=%s | nunca_devengado=%s | retirado_a_mano=%s | ya_cerrado=%s',
                    v_r1->>'accion', coalesce(v_l1, '-'), v_a, v_b, v_c, v_d, v_e, v_f, v_g, v_h, v_i, v_j);
  exception
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (137, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 138. LA NÓMINA ANULADA, CON LA NÓMINA DE VERDAD (c15). (a) El mes devengado
--      con una hora de la persona de prueba (8 h × 30 = 240.00). Su nómina de
--      Gusto, de prueba pero por las puertas de verdad de c15 —el dueño con
--      el código del teléfono: importar su archivo (una persona, el período
--      de sus horas, día de pago dentro del mes), enlazarla y confirmarla, la
--      propuesta y postear lo visto—, paga esa hora dentro del mes: c15 pone
--      el devengo al día al postear y, como no queda nada sin pagar, LO
--      DESHACE (y lo dice). Esa nómina se ANULA y no se vuelve a subir: sus
--      horas vuelven a estar aprobadas y sin pagar, y c15 no vuelve a poner
--      el devengo (solo mira el vivo; no dice nada). Ahora lo dice el control
--      devengo (8 h, 240.00 a estándar); select fn_horas_devengar(mes); lo
--      vuelve a poner (sustituido, 240.00) y el control queda en verde. (b)
--      Y con la nómina anulada el mes NO SE CIERRA (MX008, y dice cómo);
--      devengado otra vez, se cierra. (Con el c3 de antes: anulada=…/t y
--      cerrar=cerrado.) Sin c15, «omitida»: sin la nómina de la app no hay
--      nómina que anular. Si c15 no deja montar la nómina de prueba en esta
--      base, también, con lo que dijo; y si el mes tiene otras horas de
--      verdad por devengar (o su devengo), como la 136.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_hasta  date;
  v_n      jsonb;
  v_r      jsonb;
  v_r1     jsonb;
  v_l1     text;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'la nómina de verdad (c15) que pagó todo lo que el devengo llevaba se anula y no se vuelve a subir: el control lo dice y el mes no se cierra hasta devengarlo otra vez';
begin
  v_esp := format('devengo=%s/240.00 nomina_posteada=lo_deshace/lo_dice/no_aplica:sin_horas anulada=no_lo_vuelve_a_poner/f/deshecho:8h:240.00 '
                  'devengar=sustituido/240.00/t | cerrar=MX008/dice_como devengado=cerrado',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (138, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra o mes abierto'), null);
    return;
  end if;
  if to_regprocedure('public.fn_nomina_importar(jsonb,jsonb)') is null or to_regprocedure('public.fn_nomina_persona(jsonb)') is null
     or to_regprocedure('public.fn_nomina_propuesta(uuid)') is null or to_regprocedure('public.fn_nomina_postear(uuid,text)') is null
     or to_regprocedure('public.fn_nomina_anular(uuid,text)') is null or to_regprocedure('public.fn_nomina_clave(text)') is null
     or to_regclass('public.nomina_personas') is null then
    insert into _pruebas values (138, v_nom, v_esp,
      'omitida: la nómina (c15-nomina.sql) no está en esta base: sin ella no hay una nómina de verdad que postear y anular (lo de c3 '
      || 'lo miran la 137 y la 139, con una nómina de prueba)', null);
    return;
  end if;
  if to_regprocedure('public.fn_nomina_horas_con_pago()') is null then
    insert into _pruebas values (138, v_nom, v_esp,
      'omitida: la nómina de esta base (c15-nomina.sql) es de antes del 13-nov: todavía no dice qué horas pagó cada nómina, y con un '
      || 'journal suyo en el mes c3 no devenga (pega el c15 de hoy; lo de c3 lo miran la 137 y la 139, con una nómina de prueba)', null);
    return;
  end if;
  if pg_temp.c3_vivo('horas_devengo', v_mes) is not null
     or coalesce((fn_puente_devengo_plan(v_mes)->>'total')::numeric, 0) <> 0 then
    insert into _pruebas values (138, v_nom, v_esp,
      format('omitida: %s ya tiene horas de verdad por devengar (o su devengo): con ellas la nómina de prueba no deja el devengo sin '
             'horas, que es lo que aquí se mira (lo corre el banco, y la 137 con una nómina de prueba)', v_mes), null);
    return;
  end if;
  select p.hasta into v_hasta from periodos p where p.periodo = v_mes;
  begin
    -- a) c15 lo deshace al postear y no lo vuelve a poner al anular: el control lo dice, y devengar lo resuelve.
    begin
      perform pg_temp.c3_dv_abrir();
      -- (hoy, el último día del mes de las pruebas: el día de pago de la nómina de prueba ya pasó, sea el día que sea de verdad)
      perform pg_temp.c3_fingir_hoy(v_hasta);
      perform pg_temp.c3_jhora(-3511381, v_desde + 1, 8.0, 'C3-D38');
      v_r1 := pg_temp.c3_devengar_dueno(v_mes);
      select l.monto::text into v_l1 from asiento_lineas l
       where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo and l.proyecto_id = v_obra and l.co = 'C3-D38';
      v_n := pg_temp.c3_nomina_real(v_desde);
      v_a := case when pg_temp.c3_vivo('horas_devengo', v_mes) is null then 'lo_deshace' else 'NO_LO_DESHACE' end
             || case when v_n->'postear'->>'devengo' like '%se deshizo aquí mismo%' then '/lo_dice' else '/no_lo_dice' end
             || '/' || pg_temp.c3_dev_papel(v_mes);
      -- Se ANULA (y no se vuelve a subir): c15 no vuelve a poner el devengo.
      v_r := pg_temp.c3_nomina_real_anular((v_n->>'corrida')::uuid);
      v_b := case when not coalesce((v_r->>'anulada')::boolean, false) then 'NO_SE_ANULO'
                  when pg_temp.c3_vivo('horas_devengo', v_mes) is null and v_r->>'devengo' is null then 'no_lo_vuelve_a_poner'
                  else 'LO_VUELVE_A_PONER' end
             || '/' || pg_temp.c3_ctl_devengo(v_mes);
      -- Lo que lo resuelve: devengar otra vez (el dueño, sin el código del teléfono).
      v_c := pg_temp.c3_devengar_dueno(v_mes)->>'accion';
      v_c := v_c || '/' || coalesce((select l.monto::text from asiento_lineas l
                                      where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                                        and l.proyecto_id = v_obra and l.co = 'C3-D38'), '-')
                 || '/' || pg_temp.c3_ctl_devengo(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    -- b) Con la nómina anulada el mes no se cierra; devengado otra vez, sí.
    begin
      perform pg_temp.c3_dv_abrir(true);
      perform pg_temp.c3_fingir_hoy(v_hasta);
      perform pg_temp.c3_jhora(-3511381, v_desde + 1, 8.0, 'C3-D38');
      perform fn_horas_devengar(v_mes);
      v_n := pg_temp.c3_nomina_real(v_desde);
      perform pg_temp.c3_nomina_real_anular((v_n->>'corrida')::uuid);
      v_d := pg_temp.c3_cerrar_prueba(v_mes);
      perform fn_horas_devengar(v_mes);
      v_e := pg_temp.c3_cerrar_prueba(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    v_obt := format('devengo=%s/%s nomina_posteada=%s anulada=%s devengar=%s | cerrar=%s devengado=%s',
                    v_r1->>'accion', coalesce(v_l1, '-'), v_a, v_b, v_c, v_d, v_e);
  exception
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate 'MXT23' then v_obt := 'omitida: la nómina (c15) no dejó montar su nómina de prueba en esta base (' || sqlerrm || ')';
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (138, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 139. LOS OTROS DOS CAMINOS, Y LA MARCA. EL JOURNAL QUE NO DECÍA QUÉ PAGÓ:
--      (a) el mes devengado con una hora (240.00) y un journal de nómina del
--      proveedor anterior en el mes (no dice qué horas pagó): devengar lo
--      DESHACE (su papel: «no_aplica: nomina_en_el_mes»; lo mira la 74) y,
--      mientras ese journal siga, el control no lo nombra (un mes así no se
--      devenga). Ese journal SE REVERSA (se des-casa en la Bandeja): la hora
--      vuelve a ser devengable, y antes nadie lo decía; ahora el control lo
--      dice (se deshizo porque convivía con un journal…, 8 h, 240.00). (b) Y
--      el mes NO SE CIERRA (MX008, y dice cómo); devengar lo vuelve a poner
--      (sustituido, 240.00).
--      LOS REPARTOS DE LOS JORNALES QUE NO SE DEJAN LEER, CON EL DEVENGO
--      DESHECHO (por falta de horas: una nómina de prueba lo pagó todo; el
--      corte de prueba de la 133): (c) sin horas nuevas, nada que decir; con
--      una hora aprobada después, NO SE SUPONE NADA: el control dice que no
--      se puede comprobar (y qué pegar); (d) y el mes NO SE CIERRA (MX008, y
--      dice qué pegar); en cuanto se dejan leer, el control dice lo de
--      siempre (devengar otra vez: 4 h, 120.00).
--      Y LA MARCA de versión de c3 es la de esta vuelta (2026111402 o más).
--      (Con el c3 de antes: reversado=t, con_una_hora=t, leidos=t, los dos
--      cierres «cerrado» y marca=f.) Vale con c10 y sin él, con c15 y sin
--      ella.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_k      uuid := '00000000-0000-4000-a000-00000c300139';
  v_k2     uuid := '00000000-0000-4000-a000-00000c30013a';
  v_k3     uuid := '00000000-0000-4000-a000-00000c30013b';
  v_n      int;
  v_j      uuid;
  v_r1     jsonb;
  v_a      text;
  v_b      text;
  v_c      text;
  v_d      text;
  v_e      text;
  v_f      text;
  v_g      text;
  v_h      text;
  v_i      text;
  v_obt    text;
  v_esp    text;
  v_nom    text := 'el devengo deshecho por un journal que no decía qué pagó vuelve a ser rojo cuando ese journal se reversa; con el devengo deshecho y los repartos de los jornales sin poder leerse no se supone nada; y la marca de versión de c3';
begin
  v_esp := format('journal: devengo=%s deshacer=reversado/no_aplica:nomina_en_el_mes/t reversado=f/deshecho:8h:240.00/journal '
                  '| cerrar=MX008/dice_como/journal devengar=sustituido/240.00 | sin_leer: deshecho=reversado/no_aplica:sin_horas '
                  'sin_horas_nuevas=t con_una_hora=f/deshecho/sin_leer | cerrar=MX008/dice_que_pegar leidos=f/deshecho:4h:120.00 | marca=t',
                  pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (139, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra o mes abierto'), null);
    return;
  end if;
  begin
    -- Cuatro tramos; cada uno monta lo suyo. (En todos: si el mes trae horas de verdad por devengar, una nómina de
    -- prueba las da antes por pagadas, y lo que sigue mide solo lo suyo.)
    for v_n in 1 .. 4 loop
      begin
        perform pg_temp.c3_dv_abrir(v_n in (2, 4));
        if coalesce((fn_puente_devengo_plan(v_mes)->>'total')::numeric, 0) <> 0 then
          perform pg_temp.c3_paga_todo(v_mes, v_k2, v_desde + 12, 'C3-D39');
        end if;
        if v_n in (1, 2) then
          -- El journal que no decía qué pagó (el del proveedor anterior, registrado a mano, como lo deja fn_banco_nomina
          -- de c6): el devengo que convive con él se deshace; y después ese journal se reversa.
          perform pg_temp.c3_jhora(-3511391, v_desde + 11, 8.0, 'C3-D39');
          if v_n = 1 then
            v_r1 := pg_temp.c3_devengar_dueno(v_mes);
          else
            perform fn_horas_devengar(v_mes);
          end if;
          v_j := (fn_postear_interno(jsonb_build_object(
                    'camino', 'puente', 'fecha', to_char(v_desde + 14, 'YYYY-MM-DD'), 'origen_tabla', 'nomina_proveedor',
                    'origen_id', 'c3-pruebas-139', 'descripcion', 'c3-pruebas: nómina de la semana (journal del proveedor, se deshace)',
                    'lineas', jsonb_build_array(jsonb_build_object('cuenta', v_mo, 'monto', '240.00', 'proyecto_id', v_obra, 'co', 'C3-D39'),
                                                jsonb_build_object('cuenta', current_setting('mx3.banco'), 'monto', '-240.00'))))->>'id')::uuid;
          v_i := fn_horas_devengar(v_mes)->>'accion';
          if v_n = 1 then
            -- a) Mientras el journal siga, el control no lo nombra; reversado (como al des-casarlo en la Bandeja), sí.
            v_a := v_i || '/' || pg_temp.c3_dev_papel(v_mes) || '/' || pg_temp.c3_ctl_devengo(v_mes);
            perform fn_reversar_interno(v_j, 'c3-pruebas: el journal del proveedor estaba mal (se deshace)', 'reverso',
                                        jsonb_build_object('funcion', 'c3-pruebas'));
            v_b := pg_temp.c3_ctl_devengo(v_mes);
          else
            -- b) Con el journal reversado el mes no se cierra; devengar lo vuelve a poner.
            perform fn_reversar_interno(v_j, 'c3-pruebas: el journal del proveedor estaba mal (se deshace)', 'reverso',
                                        jsonb_build_object('funcion', 'c3-pruebas'));
            v_c := pg_temp.c3_cerrar_prueba(v_mes);
            v_d := pg_temp.c3_devengar_dueno(v_mes)->>'accion';
            v_d := v_d || '/' || coalesce((select l.monto::text from asiento_lineas l
                                            where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                                              and l.proyecto_id = v_obra and l.co = 'C3-D39'), '-');
          end if;
        else
          -- Los repartos de los jornales, sin poder leerse (el corte de prueba), con el devengo deshecho por falta de horas.
          v_i := pg_temp.c3_dv_deshecho(v_mes, v_desde, v_k, 'C3-D39', -3511392);
          perform pg_temp.c3_corte_de_prueba();
          perform set_config('mx3.jornales_sin_leer', 'si', true);
          -- (Si el mes trae horas de verdad que pagó un JORNAL de verdad —un Zelle repartido dentro del mes—, con los
          -- repartos sin poder leerse c3 ya no sabe que están pagadas y las cuenta entre «las aprobadas que ninguna
          -- nómina pagó»: la nómina de prueba las da también por pagadas, y lo que sigue mide solo las horas de la prueba.)
          if jsonb_array_length(coalesce(fn_puente_devengo_plan(v_mes)->'documento'->'horas', '[]'::jsonb)) > 0 then
            perform pg_temp.c3_paga_todo(v_mes, v_k3, v_desde + 12, 'C3-D39');
          end if;
          if v_n = 3 then
            -- c) Sin horas nuevas, nada que decir; con una hora aprobada después, no se puede comprobar.
            v_e := v_i;
            v_f := pg_temp.c3_ctl_devengo(v_mes);
            perform pg_temp.c3_jhora(-3511393, v_desde + 19, 4.0, 'C3-D39');
            v_g := pg_temp.c3_ctl_devengo(v_mes);
          else
            -- d) Así el mes no se cierra; en cuanto se dejan leer, el control dice lo de siempre.
            perform pg_temp.c3_jhora(-3511393, v_desde + 19, 4.0, 'C3-D39');
            v_h := pg_temp.c3_cerrar_prueba(v_mes);
            perform set_config('mx3.jornales_sin_leer', 'no', true);
            v_h := v_h || ' leidos=' || pg_temp.c3_ctl_devengo(v_mes);
          end if;
          perform set_config('mx3.jornales_sin_leer', 'no', true);
        end if;
        raise exception using errcode = 'MXT00';
      exception
        when sqlstate 'MXT00' then null;
      end;
    end loop;
    v_obt := format('journal: devengo=%s deshacer=%s reversado=%s | cerrar=%s devengar=%s | sin_leer: deshecho=%s sin_horas_nuevas=%s '
                    'con_una_hora=%s | cerrar=%s | marca=%s',
                    v_r1->>'accion', v_a, v_b, v_c, v_d, v_e, v_f, v_g, v_h,
                    coalesce((select case when substring(p.prosrc from '([0-9]{10})')::bigint >= 2026111402 then 't' else 'f' end
                                from pg_proc p where p.oid = to_regprocedure('public.fn_puente_version()')), 'f'));
  exception
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (139, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 140. LA FACTURA A UN CONTRATISTA QUE NO DICE SU RETENCIÓN, SIN RETENCIÓN
--      PACTADA (3-dic-2026, C-F26). Entra al libro sin esperar, en su fecha,
--      con retención 0: todo por cobrar en 1110 (ninguna línea a 1120); su
--      asiento lo dice (reglas.retencion = «sin retención pactada: 0» y su
--      nota); el papel no cambia (su retención sigue nula); y los controles
--      documentos y partidas no la nombran. (Con el c3 de antes esperaba en la
--      bandeja: puente=pendiente/retencion.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'una factura a un contratista sin retención dicha ni pactada entra al libro con 0, en su fecha, y su asiento lo dice';
  v_f     jsonb;
  v_a     asientos;
  v_obt   text;
  v_esp   text := '-';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (140, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  if exists (select 1 from estimados e where e.proyecto_id = v_obra and coalesce(e.retencion_pct, 0) > 0) then
    insert into _pruebas values (140, v_nom, v_esp, 'omitida: todas las obras con tipo tienen retención pactada en su estimado', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_esp := format('puente=contabilizado/- fecha=%s lineas=%s:4321.00:%s:-:-:facturas/-3401400 | %s:-4321.00:%s:-:-:- '
                    'reglas=sin retención pactada: 0 nota=t papel=- controles=t',
                    v_desde + 2, fn_puente_cuenta_de('cxc'), v_obra, v_f->>'ingreso', v_obra);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista, qb_id) overriding system value
    values (-3401400, v_obra, 'C3-1400', v_desde + 2, 4321.00, true, 'c3-pruebas-1400');
    select * into v_a from asientos where id = pg_temp.c3_vivo('facturas', '-3401400');
    select format('puente=%s fecha=%s lineas=%s reglas=%s nota=%s papel=%s controles=%s',
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401400'), '-'),
                  coalesce(v_a.fecha_contable::text, '-'), pg_temp.c3_lineas(v_a.id),
                  coalesce(v_a.procedencia->'reglas'->>'retencion', '-'),
                  coalesce((v_a.procedencia->'notas')::text
                             like '%Sin retención pactada: 0. La factura no dice cuánto retiene el cliente (es a un contratista) y%', false),
                  coalesce((select f.retencion::text from facturas f where f.id = -3401400), '-'),
                  not exists (select 1 from fn_puentes_verificar() v
                               where v.control in ('documentos', 'partidas')
                                 and (v.detalle::text like '%C3-14%' or v.detalle::text like '%-34014%')))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (140, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 141. CON LA RETENCIÓN PACTADA, ESPERA COMO ANTES (C-F26). La obra lleva un
--      estimado de prueba con el 10 % (la app guarda la fracción: 0.10). Una
--      factura sin retención dicha, a un contratista o no, espera en la
--      bandeja (pendiente/retencion) y no entra al libro; su mensaje dice el
--      % y lo que serían en esta factura (el 10 % de 10000.00 = 1000.00; de
--      2500.00, 250.00), con la escala de la app (el c3 de antes decía
--      «0.1 %» y la centésima parte), y cómo decirla.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'con la retención pactada en el estimado de la obra, la factura sin retención dicha espera como antes, y el mensaje dice el % y el monto';
  v_m1    text := 'La factura #C3-1411 es a un contratista (GC) y no dice cuánto retiene el cliente (el estimado -3401410 pacta el 10 %: en '
                  'esta factura serían 1000.00). Dilo antes de que entre al libro (en el SQL Editor: update facturas set retencion = '
                  '<monto> where id = -3401411;), con 0 si esta factura no lleva retención.';
  v_m2    text := 'La factura #C3-1412 es de una obra con retención pactada y no dice cuánto retiene el cliente (el estimado -3401410 pacta '
                  'el 10 %: en esta factura serían 250.00). Dilo antes de que entre al libro (en el SQL Editor: update facturas set '
                  'retencion = <monto> where id = -3401412;), con 0 si esta factura no lleva retención.';
  v_obt   text;
  v_esp   text := 'contratista=pendiente/retencion asientos=0/0 mensaje=el_de_hoy | cliente=pendiente/retencion asientos=0/0 mensaje=el_de_hoy';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (141, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  if exists (select 1 from estimados e where e.proyecto_id = v_obra and coalesce(e.retencion_pct, 0) > 0) then
    insert into _pruebas values (141, v_nom, v_esp, 'omitida: todas las obras con tipo tienen retención pactada en su estimado', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into estimados (id, nombre, proyecto_id, retencion_pct, estado, escenario) overriding system value
    values (-3401410, 'c3-pruebas: estimado con retención', v_obra, 0.10, 'convertido', null);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista) overriding system value
    values (-3401411, v_obra, 'C3-1411', v_desde + 2, 10000.00, true),
           (-3401412, v_obra, 'C3-1412', v_desde + 2, 2500.00, false);
    select format('contratista=%s asientos=%s mensaje=%s | cliente=%s asientos=%s mensaje=%s',
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401411'), '-'),
                  pg_temp.c3_cuantos('facturas', '-3401411'),
                  coalesce((select case when d.motivo = v_m1 then 'el_de_hoy' else d.motivo end from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401411'), '-'),
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401412'), '-'),
                  pg_temp.c3_cuantos('facturas', '-3401412'),
                  coalesce((select case when d.motivo = v_m2 then 'el_de_hoy' else d.motivo end from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401412'), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (141, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 142. CON LA RETENCIÓN DICHA, COMO ANTES (C-F26). Aunque su obra la tenga
--      pactada (un estimado de prueba con el 10 %), la que dice el papel
--      manda: 500.00 de 5000.00 a un contratista → 1110 4500.00 y 1120
--      500.00; un 0 dicho → todo a 1110. Ninguna lleva «sin retención
--      pactada» (la dijo el papel).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'con la retención dicha en la factura, como antes: la del papel manda (también un 0), aunque la obra la tenga pactada';
  v_f     jsonb;
  v_obt   text;
  v_esp   text := '-';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (142, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_esp := format('dicha=contabilizado/- %s:4500.00:%s:-:-:facturas/-3401421 | %s:500.00:%s:-:-:facturas/-3401421 | %s:-5000.00:%s:-:-:- '
                    'reglas=- | cero=contabilizado/- %s:800.00:%s:-:-:facturas/-3401422 | %s:-800.00:%s:-:-:- reglas=-',
                    fn_puente_cuenta_de('cxc'), v_obra, fn_puente_cuenta_de('retencion_cxc'), v_obra, v_f->>'ingreso', v_obra,
                    fn_puente_cuenta_de('cxc'), v_obra, v_f->>'ingreso', v_obra);
    insert into estimados (id, nombre, proyecto_id, retencion_pct, estado, escenario) overriding system value
    values (-3401420, 'c3-pruebas: estimado con retención', v_obra, 0.10, 'convertido', null);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista, retencion) overriding system value
    values (-3401421, v_obra, 'C3-1421', v_desde + 3, 5000.00, true, 500.00),
           (-3401422, v_obra, 'C3-1422', v_desde + 3, 800.00, true, 0);
    select format('dicha=%s %s reglas=%s | cero=%s %s reglas=%s',
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401421'), '-'),
                  pg_temp.c3_lineas(pg_temp.c3_vivo('facturas', '-3401421')),
                  coalesce((select a.procedencia->'reglas'->>'retencion' from asientos a
                             where a.id = pg_temp.c3_vivo('facturas', '-3401421')), '-'),
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401422'), '-'),
                  pg_temp.c3_lineas(pg_temp.c3_vivo('facturas', '-3401422')),
                  coalesce((select a.procedencia->'reglas'->>'retencion' from asientos a
                             where a.id = pg_temp.c3_vivo('facturas', '-3401422')), '-'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (142, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 143. LA QUE NO ES A UN CONTRATISTA, COMO ANTES (C-F26): sin retención
--      dicha ni pactada entra con 0, todo a 1110 (con a_contratista en false
--      y en nulo), y ahora su asiento también lo dice («sin retención
--      pactada: 0», y su nota, sin «es a un contratista»). Con pacto espera
--      (la 141).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'una factura que no es a un contratista, sin retención dicha ni pactada, entra con 0 como antes, y su asiento lo dice';
  v_f     jsonb;
  v_obt   text;
  v_esp   text := '-';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (143, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  if exists (select 1 from estimados e where e.proyecto_id = v_obra and coalesce(e.retencion_pct, 0) > 0) then
    insert into _pruebas values (143, v_nom, v_esp, 'omitida: todas las obras con tipo tienen retención pactada en su estimado', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_esp := format('falso=contabilizado/- %s:1500.00:%s:-:-:facturas/-3401430 | %s:-1500.00:%s:-:-:- reglas=sin retención pactada: 0 '
                    'nota=t | nulo=contabilizado/- %s:700.00:%s:-:-:facturas/-3401431 | %s:-700.00:%s:-:-:- reglas=sin retención '
                    'pactada: 0 nota=t',
                    fn_puente_cuenta_de('cxc'), v_obra, v_f->>'ingreso', v_obra, fn_puente_cuenta_de('cxc'), v_obra, v_f->>'ingreso', v_obra);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista) overriding system value
    values (-3401430, v_obra, 'C3-1430', v_desde + 3, 1500.00, false),
           (-3401431, v_obra, 'C3-1431', v_desde + 3, 700.00, null);
    select format('falso=%s %s reglas=%s nota=%s | nulo=%s %s reglas=%s nota=%s',
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401430'), '-'),
                  pg_temp.c3_lineas(pg_temp.c3_vivo('facturas', '-3401430')),
                  coalesce((select a.procedencia->'reglas'->>'retencion' from asientos a
                             where a.id = pg_temp.c3_vivo('facturas', '-3401430')), '-'),
                  coalesce((select (a.procedencia->'notas')::text
                                     like '%Sin retención pactada: 0. La factura no dice cuánto retiene el cliente y ningún estimado%'
                              from asientos a where a.id = pg_temp.c3_vivo('facturas', '-3401430')), false),
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401431'), '-'),
                  pg_temp.c3_lineas(pg_temp.c3_vivo('facturas', '-3401431')),
                  coalesce((select a.procedencia->'reglas'->>'retencion' from asientos a
                             where a.id = pg_temp.c3_vivo('facturas', '-3401431')), '-'),
                  coalesce((select (a.procedencia->'notas')::text
                                     like '%Sin retención pactada: 0. La factura no dice cuánto retiene el cliente y ningún estimado%'
                              from asientos a where a.id = pg_temp.c3_vivo('facturas', '-3401431')), false))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (143, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 144. EL REINTENTO (C-F26). Una factura a un contratista que YA ESPERABA su
--      retención como la dejó el c3 de antes (pendiente/retencion, con su
--      mensaje de entonces; su obra sin pacto) entra al libro cuando su
--      puente vuelve a pasar —lo que hace fn_puentes_correr («reintentar»)
--      con cada papel que no está al día—, en su fecha, con retención 0. Y
--      lo demás no se mueve: la que ya estaba en el libro con la retención
--      nula (sin_cambios, el mismo asiento, ningún reverso), la de antes del
--      corte (fuera del libro) y la que espera porque su obra tiene la
--      retención pactada (sigue esperando). Y la marca de versión de c3 es
--      la de este cambio (2026120301 o más). (Con el c3 de antes, la que
--      esperaba sigue esperando y la marca es f.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'el reintento: la factura a un contratista que ya esperaba su retención entra al libro con 0, en su fecha, y no se mueve nada más';
  v_f     jsonb;
  v_antes text;
  v_l     uuid;
  v_rw    jsonb;
  v_rl    jsonb;
  v_ra    jsonb;
  v_rp    jsonb;
  v_a     asientos;
  v_obt   text;
  v_esp   text := '-';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (144, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  if exists (select 1 from estimados e where e.proyecto_id = v_obra and coalesce(e.retencion_pct, 0) > 0) then
    insert into _pruebas values (144, v_nom, v_esp, 'omitida: todas las obras con tipo tienen retención pactada en su estimado', null);
    return;
  end if;
  begin
    v_f := pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_esp := format('antes=pendiente/retencion | la_que_esperaba=posteado contabilizado/- fecha=%s lineas=%s:3150.00:%s:-:-:facturas/-3401441 | '
                    '%s:-3150.00:%s:-:-:- disparo=correr reglas=sin retención pactada: 0 | la_del_libro=sin_cambios mismo_asiento=t '
                    'asientos=1/0 | antes_del_corte=no_aplica/antes_del_corte asientos=0/0 | con_pacto=pendiente/retencion asientos=0/0 | '
                    'controles=t marca=t',
                    v_desde + 4, fn_puente_cuenta_de('cxc'), v_obra, v_f->>'ingreso', v_obra);
    -- La que esperaba, como la dejó el c3 de antes: pendiente/retencion con su mensaje de entonces (aquí, con un pacto de
    -- prueba que se quita después: así su papel queda esperando y el plan de hoy, sin pacto, la contabiliza).
    insert into estimados (id, nombre, proyecto_id, retencion_pct, estado, escenario) overriding system value
    values (-3401440, 'c3-pruebas: estimado con retención', v_obra, 0.10, 'convertido', null);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista, qb_id) overriding system value
    values (-3401441, v_obra, 'C3-1441', v_desde + 4, 3150.00, true, 'c3-pruebas-1441');
    perform fn_puente_marcar('facturas', '-3401441', 'pendiente', 'retencion',
      'La factura #C3-1441 es a un contratista (GC) y no dice cuánto retiene el cliente. Dilo antes de que entre al libro (en el SQL '
      'Editor: update facturas set retencion = <monto> where id = -3401441;), con 0 si esta factura no lleva retención.',
      null, fn_puente_factura_plan(-3401441)->>'firma');
    delete from estimados where id = -3401440;
    select d.estado || '/' || d.codigo into v_antes from puente_documentos d where d.tabla = 'facturas' and d.documento_id = '-3401441';
    -- La que ya estaba en el libro con la retención nula, y la de antes del corte.
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista, qb_id) overriding system value
    values (-3401442, v_obra, 'C3-1442', v_desde + 1, 990.00, true, 'c3-pruebas-1442'),
           (-3401443, v_obra, 'C3-1443', fn_puente_corte() - 3, 640.00, true, 'c3-pruebas-1443');
    v_l := pg_temp.c3_vivo('facturas', '-3401442');
    -- El reintento: el puente de cada una, como lo pasa fn_puentes_correr.
    v_rw := fn_puente_factura(-3401441, 'correr');
    v_rl := fn_puente_factura(-3401442, 'correr');
    v_ra := fn_puente_factura(-3401443, 'correr');
    -- La que espera porque su obra tiene la retención pactada: el reintento no la suelta.
    insert into estimados (id, nombre, proyecto_id, retencion_pct, estado, escenario) overriding system value
    values (-3401444, 'c3-pruebas: estimado con retención', v_obra, 0.10, 'convertido', null);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista, qb_id) overriding system value
    values (-3401445, v_obra, 'C3-1445', v_desde + 4, 2000.00, true, 'c3-pruebas-1445');
    v_rp := fn_puente_factura(-3401445, 'correr');
    select * into v_a from asientos where id = pg_temp.c3_vivo('facturas', '-3401441');
    select format('antes=%s | la_que_esperaba=%s %s fecha=%s lineas=%s disparo=%s reglas=%s | la_del_libro=%s mismo_asiento=%s asientos=%s '
                  '| antes_del_corte=%s/%s asientos=%s | con_pacto=%s/%s asientos=%s | controles=%s marca=%s',
                  coalesce(v_antes, '-'), v_rw->>'accion',
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401441'), '-'),
                  coalesce(v_a.fecha_contable::text, '-'), pg_temp.c3_lineas(v_a.id),
                  coalesce(v_a.procedencia->>'disparo', '-'), coalesce(v_a.procedencia->'reglas'->>'retencion', '-'),
                  v_rl->>'accion', coalesce(pg_temp.c3_vivo('facturas', '-3401442') = v_l, false),
                  pg_temp.c3_cuantos('facturas', '-3401442'),
                  v_ra->>'accion', v_ra->>'codigo', pg_temp.c3_cuantos('facturas', '-3401443'),
                  v_rp->>'accion', v_rp->>'codigo', pg_temp.c3_cuantos('facturas', '-3401445'),
                  not exists (select 1 from fn_puentes_verificar() v
                               where v.control in ('documentos', 'partidas')
                                 and (v.detalle::text like '%C3-14%' or v.detalle::text like '%-34014%')),
                  coalesce((select case when substring(p.prosrc from '([0-9]{10})')::bigint >= 2026120301 then 't' else 'f' end
                              from pg_proc p where p.oid = to_regprocedure('public.fn_puente_version()')), 'f'))
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (144, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 145. CON TRES ESTIMADOS CON PACTOS DISTINTOS, EL MENSAJE CITA EL CONVERTIDO
--      (C-F26, las revisiones del 3-dic): el mismo que elige c11
--      (fn_emision_retencion_de), ni el más nuevo ni el más viejo. La obra
--      lleva tres estimados de prueba: uno convertido con el 12 %, otro más
--      viejo en borrador con el 8 % y otro más nuevo en borrador con el 5 %.
--      La factura a un contratista sin retención dicha espera, y su mensaje
--      dice el estimado convertido, su 12 % y lo que serían en esta factura
--      (1200.00 de 10000.00). (El c3 de antes de la revisión ordenaba por un
--      estado «ganado» que no existe y citaba el más nuevo, el del 5 %; un
--      plan que ordenara solo por el id, de menor a mayor, citaría el más
--      viejo, el del 8 %.) Si c11 está en la base (emision_obras y
--      fn_emision_retencion_de) y la obra de las pruebas no tiene su
--      retención fijada en Facturar (ninguna fila en emision_obras), el
--      estimado que cita el mensaje es también el que elige
--      fn_emision_retencion_de; sin c11, o con la obra fijada, no se compara
--      (c3 no mira emision_obras) y la prueba no lo pide.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'con tres estimados con pactos distintos, el mensaje de la factura que espera cita el convertido, como c11';
  v_m     text := 'La factura #C3-1452 es a un contratista (GC) y no dice cuánto retiene el cliente (el estimado -3401451 pacta el 12 %: en '
                  'esta factura serían 1200.00). Dilo antes de que entre al libro (en el SQL Editor: update facturas set retencion = '
                  '<monto> where id = -3401452;), con 0 si esta factura no lleva retención.';
  v_obt   text;
  v_c11   boolean;
  v_r11   jsonb;
  v_esp   text := 'puente=pendiente/retencion asientos=0/0 mensaje=el_de_hoy';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (145, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  if exists (select 1 from estimados e where e.proyecto_id = v_obra and coalesce(e.retencion_pct, 0) > 0) then
    insert into _pruebas values (145, v_nom, v_esp, 'omitida: todas las obras con tipo tienen retención pactada en su estimado', null);
    return;
  end if;
  -- (Con c11 en la base y la obra sin su retención fijada en Facturar, el
  -- estimado citado se compara también con el que elige c11.)
  v_c11 := to_regclass('public.emision_obras') is not null and to_regprocedure('public.fn_emision_retencion_de(text)') is not null;
  if v_c11 then
    execute 'select not exists (select 1 from public.emision_obras o where o.proyecto_id = $1)' into v_c11 using v_obra;
  end if;
  if v_c11 then
    v_esp := v_esp || ' c11=el_mismo';
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    insert into estimados (id, nombre, proyecto_id, retencion_pct, estado, escenario) overriding system value
    values (-3401453, 'c3-pruebas: estimado viejo en borrador con retención', v_obra, 0.08, 'borrador', null),
           (-3401451, 'c3-pruebas: estimado convertido con retención', v_obra, 0.12, 'convertido', null),
           (-3401450, 'c3-pruebas: estimado en borrador con retención', v_obra, 0.05, 'borrador', null);
    insert into facturas (id, proyecto_id, num, fecha, monto, a_contratista) overriding system value
    values (-3401452, v_obra, 'C3-1452', v_desde + 2, 10000.00, true);
    if v_c11 then
      execute 'select public.fn_emision_retencion_de($1)' into v_r11 using v_obra;
    end if;
    select format('puente=%s asientos=%s mensaje=%s%s',
                  coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401452'), '-'),
                  pg_temp.c3_cuantos('facturas', '-3401452'),
                  coalesce((select case when d.motivo = v_m then 'el_de_hoy' else d.motivo end from puente_documentos d
                             where d.tabla = 'facturas' and d.documento_id = '-3401452'), '-'),
                  case when v_c11
                       then ' c11=' || coalesce((select case when v_r11->>'estimado_id' = substring(d.motivo from 'el estimado (-?[0-9]+) pacta')
                                                             then 'el_mismo'
                                                             else coalesce(v_r11->>'estimado_id', v_r11->>'origen', '-') || '/'
                                                                  || coalesce(substring(d.motivo from 'el estimado (-?[0-9]+) pacta'), '-') end
                                                   from puente_documentos d
                                                  where d.tabla = 'facturas' and d.documento_id = '-3401452'), '-')
                       else '' end)
      into v_obt;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  insert into _pruebas values (145, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- =====================================================================
-- C-F7 (9-dic-2026): EL PAGO CLASIFICADO A MANO A QUIEN COBRA POR HORAS. La
-- 146 y la 147 (ver la cabecera). Con el c3 de antes (marca 2026120301) las
-- dos FALLAN: el devengo entraba con esas horas (el costo, dos veces en el
-- mes), el control no decía nada con el devengo vivo y, con el devengo
-- deshecho, mandaba a devengarlas. (Van antes de la 118, que tiene que ser
-- la última.)
-- =====================================================================

-- 146. EL DEVENGO FRENA Y LO EXPLICA. Dos horas aprobadas de la persona de
--      prueba (8 h el día 12 y 4 h el día 26, a 30) y su Zelle del día 14
--      (217.31) CLASIFICADO A MANO en la Bandeja (a 5200 con la obra, sin
--      repartirlo por horas). (a) fn_horas_devengar NO devenga: dice el pago
--      (de quién, de qué día, su asiento, cuántas horas suyas caen en su
--      semana o en la anterior: 8) y las dos salidas, en llano; ni un
--      asiento. Antes devengaba las dos (360.00) con el pago ya en el mes:
--      la primera, dos veces. (b) LA SALIDA «NO ES DE LA CUADRILLA»: se
--      des-casa, Edgar lo dice en su tarjeta y lo clasifica otra vez; ahora
--      el devengo entra con las dos (360.00). (c) LA SALIDA «ASÍ ES»: se
--      des-casa, se quita lo dicho y se acepta con «Así es» por la primera
--      hora: el devengo se pone al día solo y lleva solo la que nadie pagó
--      (120.00); en el mes, 120.00 de devengo y 217.31 de pago real.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_m      uuid;
  v_r      jsonb;
  v_x      text;
  v_t      text;
  v_fr     text;
  v_a      text;
  v_b      text;
  v_c      text;
  v_obt    text;
  v_esp    text;
  v_nom    text := '(C-F7) el pago a quien cobra por horas clasificado a mano en la Bandeja: el devengo del mes frena y lo explica en vez de contar ese costo dos veces; con «No es de la cuadrilla» devenga esas horas, y con «Así es» las aparta';
begin
  -- (si el mes ya trae un devengo de verdad vivo, no es un MX008: el devengo se queda como estaba —retenido— y lo dice igual)
  v_fr := case when v_mes is not null and pg_temp.c3_vivo('horas_devengo', v_mes) is not null then 'retenido' else 'MX008' end;
  v_esp := format('devengar=%s/lo_explica/sin_devengar | no_es_de_la_cuadrilla=%s/360.00 | asi_es=120.00/t/mes=120.00+217.31',
                  v_fr, pg_temp.c3_dev_accion(v_mes));
  if v_dueno is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (146, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra o mes abierto'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (146, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    set local lock_timeout = '500ms';
    perform pg_temp.c3_jpersona();
    perform pg_temp.c3_jhora(-3511461, v_desde + 11, 8.0, 'C3-J46');
    perform pg_temp.c3_jhora(-3511462, v_desde + 25, 4.0, 'C3-J46');
    v_m := pg_temp.c3_zelle(146, v_desde + 13, 217.31);
    perform pg_temp.c3_a_mano(v_m);
    -- a) Devengar frena, y lo explica.
    begin
      v_r := pg_temp.c3_devengar_dueno(v_mes);
      v_x := v_r->>'accion';
      v_t := v_r->>'motivo';
    exception
      when sqlstate 'MX008' then
        execute 'reset role';
        v_x := 'MX008';
        v_t := sqlerrm;
    end;
    v_a := format('%s/%s/%s', v_x,
                  case when v_t like 'El mes ' || v_mes || ' no se devenga todavía. Hay 1 pago(s) clasificado(s) a mano en la Bandeja a quien '
                                     || 'cobra por horas, sin repartir por sus horas: Zzjorn C3 PRUEBA, el ' || to_char(v_desde + 13, 'DD/MM/YYYY')
                                     || ' (asiento %; 8 h suyas). Son 8 h aprobadas de la semana de ese pago o de la anterior%pondría su '
                                     || 'costo dos veces en el mes.%Des-casa ese pago%«Así es»%«No es de la cuadrilla»%Después: select '
                                     || 'fn_horas_devengar(''' || v_mes || ''');'
                       then 'lo_explica' else 'NO_LO_EXPLICA: ' || left(coalesce(v_t, '-'), 200) end,
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                               and l.proyecto_id = v_obra and l.co = 'C3-J46'), 'sin_devengar'));
    -- b) «No es de la cuadrilla»: des-casado, dicho en su tarjeta y clasificado otra vez. Ahora devenga las dos horas.
    perform pg_temp.c3_jornal_descasar(v_m);
    perform pg_temp.c3_dice(v_m, 'no_cuadrilla');
    perform pg_temp.c3_a_mano(v_m);
    v_r := pg_temp.c3_devengar_dueno(v_mes);
    v_b := format('%s/%s', v_r->>'accion',
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                               and l.proyecto_id = v_obra and l.co = 'C3-J46'), '-'));
    -- c) «Así es»: des-casado, sin lo dicho, y aceptado por la primera hora. El devengo se pone al día solo.
    perform pg_temp.c3_jornal_descasar(v_m);
    perform pg_temp.c3_dice(v_m, 'quitar');
    perform pg_temp.c3_asi_es(v_m, v_desde + 11, v_desde + 11);
    perform pg_temp.c3_confirmar();
    v_c := format('%s/%s/mes=%s+%s',
                  coalesce((select l.monto::text from asiento_lineas l
                             where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                               and l.proyecto_id = v_obra and l.co = 'C3-J46'), '-'),
                  pg_temp.c3_ctl_devengo(v_mes), pg_temp.c3_mo(v_mes, v_obra, 'C3-J46'), pg_temp.c3_pago(v_mes, v_obra, 'C3-J46'));
    v_obt := format('devengar=%s | no_es_de_la_cuadrilla=%s | asi_es=%s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  execute 'reset role';
  insert into _pruebas values (146, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 147. CON EL MES YA DEVENGADO, Y CON EL DEVENGO DESHECHO: EL CONTROL Y EL
--      CIERRE. (a) El mes devengado con una hora (8 h × 30 = 240.00);
--      DESPUÉS Edgar clasifica a mano el Zelle de esa persona, de esa semana:
--      el control devengo lo dice en rojo (puede estar dos veces: 8 h) y el
--      mes no se cierra (MX008, con las dos salidas); aceptado con «Así es»,
--      el devengo se pone al día solo (esa hora sale), el control queda en
--      verde y el mes se cierra. Antes: control en verde y mes cerrado con
--      el costo dos veces. (b) La fila del cierre que lo cuenta (c9, si
--      está): detiene. (c) El devengo que el puente DESHIZO (una nómina pagó
--      todo lo que llevaba) y que vuelve a tener una hora aprobada (4 h),
--      con el Zelle de esa semana clasificado a mano: el control ya NO manda
--      a devengar (antes: «select fn_horas_devengar…», y devengar dejaba ese
--      costo dos veces): dice el pago y las dos salidas; devengar frena; el
--      mes no se cierra; con «No es de la cuadrilla» vuelve a pedir que se
--      devengue (4 h, 120.00), como siempre.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde_dev', true), '')::date;
  v_mes    text := nullif(current_setting('mx3.mes_dev', true), '');
  v_mo     text := fn_puente_cuenta_de('mano_obra');
  v_k      uuid := '00000000-0000-4000-a000-00000c300147';
  v_c9     boolean := to_regprocedure('public.fn_cierre_revisar(text)') is not null;
  v_m      uuid;
  v_x      text;
  v_a      text;
  v_b      text;
  v_d      text := 'sin_c9';
  v_e      text;
  v_f      text;
  v_g      text;
  v_obt    text;
  v_esp    text;
  v_nom    text := '(C-F7) el pago clasificado a mano con el mes ya devengado, y con el devengo deshecho: el control devengo lo dice (ya no manda a devengar), el cierre lo cuenta y el mes no se cierra hasta que Edgar diga qué fue; con «Así es» o «No es de la cuadrilla» sigue como siempre';
begin
  v_esp := format('devengado=f/a_mano:8h/MX008/a_mano asi_es=sin_linea/t/cerrado | cierre=%s | deshecho=f/deshecho/a_mano:4h/MX008/a_mano/deshecho '
                  'devengar=MX008/lo_explica no_es_de_la_cuadrilla=f/deshecho:4h:120.00',
                  case when v_c9 then 'detiene/en_su_fila' else 'sin_c9' end);
  if v_dueno is null or v_obra is null or v_desde is null or v_mes is null then
    insert into _pruebas values (147, v_nom, v_esp, pg_temp.c3_sin_mes_devengo('falta dueño, obra o mes abierto'), null);
    return;
  end if;
  if pg_temp.c3_jornal_falta() is not null then
    insert into _pruebas values (147, v_nom, v_esp, pg_temp.c3_jornal_falta(), null);
    return;
  end if;
  begin
    -- a) El mes devengado; después, el Zelle clasificado a mano. Y la salida «Así es».
    begin
      perform pg_temp.c3_dv_abrir(true);
      perform pg_temp.c3_jhora(-3511471, v_desde + 11, 8.0, 'C3-J47');
      perform pg_temp.c3_devengar_dueno(v_mes);
      v_m := pg_temp.c3_zelle(147, v_desde + 13, 217.31);
      perform pg_temp.c3_a_mano(v_m);
      v_a := pg_temp.c3_ctl_devengo(v_mes) || '/' || pg_temp.c3_cerrar_prueba(v_mes);
      perform pg_temp.c3_jornal_descasar(v_m);
      perform pg_temp.c3_asi_es(v_m, v_desde + 11, v_desde + 11);
      perform pg_temp.c3_confirmar();
      v_b := coalesce((select l.monto::text from asiento_lineas l
                        where l.asiento_id = pg_temp.c3_vivo('horas_devengo', v_mes) and l.cuenta = v_mo
                          and l.proyecto_id = v_obra and l.co = 'C3-J47'), 'sin_linea')
             || '/' || pg_temp.c3_ctl_devengo(v_mes) || '/' || pg_temp.c3_cerrar_prueba(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    -- b) La fila del cierre que lo cuenta (c9, si está).
    if v_c9 then
      begin
        perform pg_temp.c3_dv_abrir();
        perform pg_temp.c3_jhora(-3511471, v_desde + 11, 8.0, 'C3-J47');
        perform pg_temp.c3_devengar_dueno(v_mes);
        v_m := pg_temp.c3_zelle(147, v_desde + 13, 217.31);
        perform pg_temp.c3_a_mano(v_m);
        v_d := pg_temp.c3_cierre_devengo(v_mes);
        raise exception using errcode = 'MXT00';
      exception
        when sqlstate 'MXT00' then null;
      end;
    end if;
    -- c) El devengo deshecho por el puente, una hora aprobada después y el Zelle de esa semana clasificado a mano.
    begin
      perform pg_temp.c3_dv_abrir(true);
      perform pg_temp.c3_dv_deshecho(v_mes, v_desde, v_k, 'C3-J47', -3511471);
      perform pg_temp.c3_jhora(-3511472, v_desde + 19, 4.0, 'C3-J47');
      v_m := pg_temp.c3_zelle(1472, v_desde + 20, 110.00);
      perform pg_temp.c3_a_mano(v_m);
      v_e := pg_temp.c3_ctl_devengo(v_mes) || '/' || pg_temp.c3_cerrar_prueba(v_mes);
      begin
        v_x := pg_temp.c3_devengar_dueno(v_mes)->>'accion';
        v_f := 'DEVENGA:' || v_x;
      exception
        when sqlstate 'MX008' then
          execute 'reset role';
          v_f := 'MX008/' || case when sqlerrm like 'El mes ' || v_mes || ' no se devenga todavía.%clasificado(s) a mano en la Bandeja%'
                                                    || 'Zzjorn C3 PRUEBA, el ' || to_char(v_desde + 20, 'DD/MM/YYYY') || ' (asiento %; 4 h suyas). '
                                                    || 'Son 4 h aprobadas%«Así es»%«No es de la cuadrilla»%'
                                  then 'lo_explica' else 'NO_LO_EXPLICA: ' || left(sqlerrm, 200) end;
      end;
      perform pg_temp.c3_jornal_descasar(v_m);
      perform pg_temp.c3_dice(v_m, 'no_cuadrilla');
      perform pg_temp.c3_a_mano(v_m);
      v_g := pg_temp.c3_ctl_devengo(v_mes);
      raise exception using errcode = 'MXT00';
    exception
      when sqlstate 'MXT00' then null;
    end;
    v_obt := format('devengado=%s asi_es=%s | cierre=%s | deshecho=%s devengar=%s no_es_de_la_cuadrilla=%s', v_a, v_b, v_d, v_e, v_f, v_g);
  exception
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate 'MXT22' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 90);
  end;
  execute 'reset role';
  insert into _pruebas values (147, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- (20-dic-2026, C-F43) El asiento del BANCO que enlaza un gasto de
-- Operaciones sin foto, como lo deja la puerta de c6 (fn_banco_clasificar
-- con {"recibo": N}): camino puente, origen movimientos_banco, la línea del
-- banco y la del gasto con su obra y su CO, y en su procedencia
-- recibos_sin_foto con el papel como es hoy. Aquí se postea por la puerta
-- interna del libro (c6 puede no estar pegado). Devuelve el asiento.
create or replace function pg_temp.c3_enlazar(p_recibo bigint) returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r   recibos;
  v_r jsonb;
begin
  select * into r from recibos where id = p_recibo;
  v_r := fn_postear_interno(jsonb_build_object(
    'camino', 'puente', 'fecha', coalesce(r.fecha, current_setting('mx3.desde')::date + 4)::text,
    'descripcion', 'c3-pruebas: el cargo del banco, con su gasto de Operaciones sin foto',
    'origen_tabla', 'movimientos_banco', 'origen_id', gen_random_uuid()::text,
    'lineas', jsonb_build_array(
      jsonb_build_object('cuenta', '2100-9998', 'monto', (-round(r.total, 2))::text, 'memo', 'c3-pruebas'),
      jsonb_strip_nulls(jsonb_build_object('cuenta', current_setting('mx3.material'), 'monto', round(r.total, 2)::text,
                                           'proyecto_id', r.proyecto_id, 'co', nullif(btrim(r.co), ''), 'memo', 'c3-pruebas'))),
    'procedencia', jsonb_build_object('funcion', 'fn_banco_clasificar', 'recibos_sin_foto', jsonb_build_array(jsonb_build_object(
      'recibo', p_recibo, 'orden', 2, 'monto', round(r.total, 2)::text,
      'documento', jsonb_strip_nulls(jsonb_build_object('total', round(r.total, 2)::text, 'fecha', r.fecha, 'proyecto_id', r.proyecto_id,
                                                        'co', nullif(btrim(r.co), ''), 'categoria', lower(btrim(r.categoria)))))))));
  return (v_r->>'id')::uuid;
end $$;
revoke execute on function pg_temp.c3_enlazar(bigint) from public, anon, authenticated, service_role;

-- Cómo tiene el puente un recibo: «estado/código».
create or replace function pg_temp.c3_pd(p_recibo bigint) returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce((select d.estado || '/' || coalesce(d.codigo, '-') from puente_documentos d
                    where d.tabla = 'recibos' and d.documento_id = p_recibo::text), '(sin fila)')
$$;
revoke execute on function pg_temp.c3_pd(bigint) from public, anon, authenticated, service_role;

-- 148. (20-dic-2026, C-F43) EL GASTO DE OPERACIONES SIN FOTO QUE ENTRÓ AL
--      LIBRO POR EL CARGO DE SU BANCO. Un recibo 'sin_foto' espera
--      (pendiente/sin_foto, como siempre). Llega el asiento del banco que lo
--      enlaza (procedencia.recibos_sin_foto, como lo deja la puerta de c6):
--      el puente lo ve (fn_puente_recibo_en_banco), su plan es no_aplica /
--      en_banco, sale de la bandeja, NO tiene asiento propio y el control
--      documentos no lo nombra. (Con el c3 de antes seguía pendiente/sin_foto
--      y la función no existía.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'el gasto sin foto que entró por el cargo de su banco no entra otra vez por su puente (no_aplica/en_banco), sin asiento propio';
  v_esp   text := 'antes=pendiente/sin_foto enlazado=no_aplica/en_banco plan=no_aplica:en_banco propio=0 motivo=t lo_ve=1 documentos=t marca=t';
  v_obt   text;
  v_a     uuid;
  v_ant   text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (148, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3414801, 'estado', 'sin_foto', 'total', '123.45', 'ruta', null, 'co', 'CO-9'));
    v_ant := pg_temp.c3_pd(-3414801);
    v_a := pg_temp.c3_enlazar(-3414801);
    perform fn_puente_recibo(-3414801, 'banco');
    select format('antes=%s enlazado=%s plan=%s:%s propio=%s motivo=%s lo_ve=%s documentos=%s marca=%s', v_ant, pg_temp.c3_pd(-3414801),
                  p.plan->>'accion', p.plan->>'codigo',
                  (select count(*) from asientos a where a.origen_tabla = 'recibos' and a.origen_id = '-3414801'),
                  coalesce((select d.motivo like 'Ya está en el libro por el cargo de su banco: asiento ' || (select a.numero from asientos a where a.id = v_a)
                                                || ' (2100-9998, del %, por 123.45), con la obra %. La foto, si llega, queda como su comprobante; no entra otra vez.'
                              from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3414801'), false),
                  jsonb_array_length(fn_puente_recibo_en_banco(-3414801)),
                  not exists (select 1 from fn_puentes_verificar() v where v.control = 'documentos' and v.detalle::text like '%-3414801%'),
                  fn_puente_version() >= 2026122001)
      into v_obt
      from (select fn_puente_recibo_plan(-3414801) as plan) p;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := sqlstate || ' ' || left(sqlerrm, 120);
  end;
  insert into _pruebas values (148, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 149. (C-F43) LA FOTO QUE LLEGA DESPUÉS, Y TODO LO QUE PODRÍA CONTARLO DOS
--      VECES. Enlazado como en la 148: llega su foto (📷: ruta y 'leido') y
--      sigue en_banco, sin un asiento nuevo; ✎ (lo deja 'leido' con lo
--      mismo), igual; si cambia su total, su CO o su categoría, espera
--      (pendiente/en_banco_cambio) y no postea nada; anulado, no_aplica /
--      anulado (como siempre) y des-anulado vuelve a en_banco; no se borra
--      (MX003); «rehacer» no lo fuerza (sigue en_banco, sin asiento); y uno que ya tenía su
--      asiento propio y además queda enlazado (dos veces en el libro) pierde
--      el suyo en cuanto su puente lo mira: su reverso (2/1).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'enlazado al cargo de su banco: la foto, el ✎, un cambio, anular, borrar, rehacer y el doble forzado nunca dejan el gasto dos veces';
  v_esp   text := 'foto=no_aplica/en_banco:0 lapiz=no_aplica/en_banco:0 total=pendiente/en_banco_cambio:0 co=pendiente/en_banco_cambio:0 '
                  'categoria=pendiente/en_banco_cambio:0 igual=no_aplica/en_banco:0 anulado=no_aplica/anulado vuelve=no_aplica/en_banco:0 '
                  'borrar=MX003 rehacer=no_aplica/en_banco:0 doble=contabilizado/-→no_aplica/en_banco:2/1';
  v_obt   text := '';
  v_n     bigint;
  v_x     text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (149, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3414901, 'estado', 'sin_foto', 'total', '210.40', 'ruta', null, 'co', 'CO-9'));
    perform pg_temp.c3_enlazar(-3414901);
    perform fn_puente_recibo(-3414901, 'banco');
    select count(*) into v_n from asientos;
    update recibos set ruta = 'recibos/c3-pruebas/4901.jpg', estado = 'leido' where id = -3414901;
    v_obt := format('foto=%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    update recibos set notas = 'c3-pruebas: con el lápiz', estado = 'leido' where id = -3414901;
    v_obt := v_obt || format(' lapiz=%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    update recibos set total = 215.40 where id = -3414901;
    v_obt := v_obt || format(' total=%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    update recibos set total = 210.40, co = 'CO-1' where id = -3414901;
    v_obt := v_obt || format(' co=%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    update recibos set co = 'CO-9', categoria = 'combustible' where id = -3414901;
    v_obt := v_obt || format(' categoria=%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    update recibos set categoria = 'material' where id = -3414901;
    v_obt := v_obt || format(' igual=%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    perform fn_recibo_anular(-3414901, 'c3-pruebas: anulado después de enlazado');
    v_obt := v_obt || ' anulado=' || pg_temp.c3_pd(-3414901);
    perform fn_recibo_desanular(-3414901, 'c3-pruebas: no era');
    v_obt := v_obt || format(' vuelve=%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    begin
      delete from recibos where id = -3414901;
      v_x := 'SE BORRÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' borrar=' || v_x;
    begin
      perform fn_puentes_rehacer('recibos', '-3414901', 'c3-pruebas: a ver si lo fuerza');
      v_x := format('%s:%s', pg_temp.c3_pd(-3414901), (select count(*) from asientos) - v_n);
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' rehacer=' || v_x;
    -- el doble forzado: uno con su foto y su asiento, y además un asiento del banco que lo enlaza
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3414902, 'total', '77.10'));
    v_x := pg_temp.c3_pd(-3414902);
    perform pg_temp.c3_enlazar(-3414902);
    perform fn_puente_recibo(-3414902, 'correr');
    v_obt := v_obt || format(' doble=%s→%s:%s', v_x, pg_temp.c3_pd(-3414902), pg_temp.c3_cuantos('recibos', '-3414902'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := v_obt || ' ' || sqlstate || ' ' || left(sqlerrm, 120);
  end;
  insert into _pruebas values (149, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 150. (C-F43) DESHECHO EL REGISTRO DEL CARGO, EL GASTO VUELVE A LO SUYO. El
--      asiento del banco que lo enlazaba se reversa: sin foto, el recibo
--      vuelve a esperar (pendiente/sin_foto); y cuando llega su foto entra
--      por su puente, una vez (1/0), como cualquier recibo. Y un recibo SIN
--      enlazar sigue con la firma de siempre (la de su papel).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'reversado el asiento del banco que lo enlazaba, el gasto sin foto vuelve a esperar y con su foto entra por su puente, una vez';
  v_esp   text := 'enlazado=no_aplica/en_banco reversado=pendiente/sin_foto lo_ve=f con_foto=contabilizado/-:1/0 firma_sin_enlazar=t';
  v_obt   text;
  v_a     uuid;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (150, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415001, 'estado', 'sin_foto', 'total', '64.20', 'ruta', null));
    v_a := pg_temp.c3_enlazar(-3415001);
    perform fn_puente_recibo(-3415001, 'banco');
    v_obt := 'enlazado=' || pg_temp.c3_pd(-3415001);
    perform fn_reversar_interno(v_a, 'c3-pruebas: se deshace el registro del cargo', 'reverso', '{}'::jsonb);
    perform fn_puente_recibo(-3415001, 'banco');
    v_obt := v_obt || format(' reversado=%s lo_ve=%s', pg_temp.c3_pd(-3415001),
                             case when fn_puente_recibo_en_banco(-3415001) is null then 'f' else 't' end);
    update recibos set ruta = 'recibos/c3-pruebas/5001.jpg', estado = 'leido' where id = -3415001;
    v_obt := v_obt || format(' con_foto=%s:%s', pg_temp.c3_pd(-3415001), pg_temp.c3_cuantos('recibos', '-3415001'));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415002, 'estado', 'sin_foto', 'total', '12.00', 'ruta', null));
    v_obt := v_obt || ' firma_sin_enlazar=' || (fn_puente_recibo_plan(-3415002)->>'firma' = fn_puente_recibo_firma(-3415002))::text;
    v_obt := replace(v_obt, 'firma_sin_enlazar=true', 'firma_sin_enlazar=t');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 120);
  end;
  insert into _pruebas values (150, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- ---------------------------------------------------------------------
-- (23-dic-2026, C-F44) EL GASTO DE OPERACIONES SIN FOTO CUYO CARGO YA
-- ESTABA REGISTRADO: se une a ese registro por la tabla puente_en_banco,
-- sin mover el libro. De la 151 a la 155. Sus ayudantes:
--   · c3_cargo_libro(total, fecha, lineas): el asiento de un cargo del banco
--     que YA estaba registrado (origen movimientos_banco, la línea de la
--     tarjeta de prueba y las que se le pasen), SIN nombrar ningún recibo en
--     su procedencia. Por la puerta interna del libro (c6 puede no estar).
--   · c3_fila(recibo, asiento, origen): la fila de puente_en_banco que une
--     ese gasto a ese asiento, con su sello, como la deja
--     fn_puente_en_banco_unir (aquí a mano, con la marca: c6 puede no estar).
--   · c3_cargo(n, fecha, monto, linea): un cargo de verdad en el banco (c6),
--     importado y registrado a mano por el dueño ANTES de anotarse el gasto.
--     Lo que c6 no deje, MXT21 (la prueba sale «omitida»).
-- ---------------------------------------------------------------------
create or replace function pg_temp.c3_cargo_libro(p_total numeric, p_fecha date, p_lineas jsonb) returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_r jsonb;
begin
  v_r := fn_postear_interno(jsonb_build_object(
    'camino', 'puente', 'fecha', p_fecha::text,
    'descripcion', 'c3-pruebas: un cargo del banco que ya estaba registrado',
    'origen_tabla', 'movimientos_banco', 'origen_id', gen_random_uuid()::text,
    'lineas', jsonb_build_array(jsonb_build_object('cuenta', '2100-9998', 'monto', (-round(p_total, 2))::text, 'memo', 'c3-pruebas'))
              || p_lineas,
    'procedencia', jsonb_build_object('funcion', 'fn_banco_clasificar')));
  return (v_r->>'id')::uuid;
end $$;
revoke execute on function pg_temp.c3_cargo_libro(numeric, date, jsonb) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_fila(p_recibo bigint, p_asiento uuid, p_origen text default 'toque') returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_j  jsonb;
  v_id uuid := gen_random_uuid();
begin
  select jsonb_build_object(
           'id', v_id, 'recibo_id', p_recibo, 'movimiento_id', a.origen_id, 'asiento_id', a.id, 'orden', 2,
           'monto', round(r.total, 2), 'origen', p_origen, 'creado_el', clock_timestamp(),
           'documento', jsonb_strip_nulls(jsonb_build_object('total', round(r.total, 2)::text, 'fecha', r.fecha, 'proyecto_id', r.proyecto_id,
                                                             'co', nullif(btrim(r.co), ''), 'categoria', lower(btrim(r.categoria)))))
    into v_j
    from recibos r, asientos a
   where r.id = p_recibo and a.id = p_asiento;
  perform set_config('mx_puente.escribe', 'puente_en_banco', true);
  execute 'insert into public.puente_en_banco
           select (jsonb_populate_record(null::public.puente_en_banco, $1 || jsonb_build_object(''sello'',
                     public.fn_puentes_en_banco_sello(jsonb_populate_record(null::public.puente_en_banco, $1))))).*'
    using v_j;
  perform set_config('mx_puente.escribe', '', true);
  return v_id;
end $$;
revoke execute on function pg_temp.c3_fila(bigint, uuid, text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_cargo(p_n int, p_fecha date, p_monto numeric, p_linea jsonb) returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_dueno uuid := current_setting('mx3.dueno')::uuid;
  v_ext   text := 'c3-pruebas-u' || p_n;
  v_mov   uuid;
begin
  begin
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform fn_banco_importar_filas(jsonb_build_object(
      'origen', 'plaid', 'cuenta', current_setting('mx3.banco'), 'nombre', 'Plaid · c3-pruebas · ' || v_ext,
      'filas', jsonb_build_array(jsonb_build_object(
                 'id', v_ext, 'fecha', p_fecha::text, 'plaid_monto', p_monto::text,
                 'descripcion', 'POS PURCHASE ZZ FERRETERIA C3 ' || (9100 + p_n), 'tipo', 'DEBIT', 'pendiente', false))));
    select m.id into v_mov from movimientos_banco m where m.id_externo = v_ext order by m.importado_el desc limit 1;
    execute 'set local role authenticated';
    perform fn_banco_clasificar(v_mov, jsonb_build_array(p_linea),
                                'c3-pruebas: registrado a mano antes de anotarse el gasto (se deshace)');
    execute 'reset role';
  exception
    when sqlstate '55P03' then raise;
    when others then
      raise exception using errcode = 'MXT21',
        message = format('c6 no dejó montar el cargo de prueba en esta base (%s: %s)', sqlstate, left(sqlerrm, 220));
  end;
  return v_mov;
end $$;
revoke execute on function pg_temp.c3_cargo(int, date, numeric, jsonb) from public, anon, authenticated, service_role;

-- 151. (C-F44) LA TABLA DE LAS UNIONES. Solo el dueño la lee (RLS), la API
--      no la escribe (authenticated y service_role solo leen; anon, ni eso),
--      y su guarda no deja escribirla sin la marca de la transacción, ni
--      cambiarle otra cosa que soltarla —una vez—, ni borrarla, ni
--      truncarla. El «no» del dueño no se repite. (Con el c3 de antes la
--      tabla no existía.)
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom    text := 'puente_en_banco: solo el dueño la lee, la API no la escribe, y ni con la marca se le cambia otra cosa que soltarla; no se borra ni se trunca';
  v_esp    text := 'permisos=anon:- authenticated:SELECT service_role:SELECT rls=t policy=puente_en_banco_dueno:r dueno=1 api_insert=42501 '
                   'api_update=42501 equipo=0 sin_marca=MX003 otra_columna=MX003 soltar=t dos_veces=f/MX003 delete=MX003 truncate=MX003 '
                   'disparadores=2 no_repite=t control=t';
  v_obt    text := '';
  v_id     uuid;
  v_id2    uuid;
  v_x      text;
  v_n      int;
  v_mov    uuid := '00000000-0000-4000-a000-0000c3151001';
begin
  if v_dueno is null or v_obra is null or v_desde is null or v_equipo is null then
    insert into _pruebas values (151, v_nom, v_esp, 'omitida: falta dueño, alguien del equipo, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415101, 'estado', 'sin_foto', 'total', '45.10', 'ruta', null));
    v_id  := fn_puente_en_banco_no(-3415101, v_mov, 'c3-pruebas: son dos compras', v_dueno);
    v_id2 := fn_puente_en_banco_no(-3415101, v_mov, 'c3-pruebas: otra vez lo mismo', v_dueno);
    select string_agg(r || ':' || coalesce((select string_agg(p, '+' order by p)
                                              from unnest(array['DELETE', 'INSERT', 'REFERENCES', 'SELECT', 'TRIGGER', 'TRUNCATE', 'UPDATE']) p
                                             where has_table_privilege(r, 'public.puente_en_banco', p)), '-'), ' ' order by r)
      into v_x
      from unnest(array['anon', 'authenticated', 'service_role']) r;
    v_obt := 'permisos=' || v_x;
    select format(' rls=%s policy=%s', (select case when c.relrowsecurity then 't' else 'f' end from pg_class c
                                         where c.oid = 'public.puente_en_banco'::regclass),
                  coalesce((select string_agg(p.polname || ':' || p.polcmd::text, ',' order by p.polname) from pg_policy p
                             where p.polrelid = 'public.puente_en_banco'::regclass), '-'))
      into v_x;
    v_obt := v_obt || v_x;
    -- el dueño, por la API, la lee y no la escribe; alguien del equipo no ve nada
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    select count(*) into v_n from puente_en_banco where recibo_id = -3415101;
    v_obt := v_obt || ' dueno=' || v_n;
    begin
      insert into puente_en_banco (recibo_id, movimiento_id, monto, origen, documento, sello)
      values (-3415101, gen_random_uuid(), 1, 'no', '{}'::jsonb, 'x');
      v_x := 'ENTRÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' api_insert=' || v_x;
    begin
      update puente_en_banco set suelto_el = now(), suelto_causa = 'dueno' where id = v_id;
      v_x := 'ENTRÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' api_update=' || v_x;
    execute 'reset role';
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    select count(*) into v_n from puente_en_banco where recibo_id = -3415101;
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    v_obt := v_obt || ' equipo=' || v_n;
    -- la guarda, desde el SQL Editor
    begin
      insert into puente_en_banco (recibo_id, movimiento_id, monto, origen, documento, sello)
      values (-3415101, gen_random_uuid(), 1, 'no', '{}'::jsonb, 'x');
      v_x := 'ENTRÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' sin_marca=' || v_x;
    begin
      perform set_config('mx_puente.escribe', 'puente_en_banco', true);
      update puente_en_banco set motivo = 'c3-pruebas: otro porqué' where id = v_id;
      v_x := 'ENTRÓ';
    exception when others then v_x := sqlstate;
    end;
    perform set_config('mx_puente.escribe', '', true);
    v_obt := v_obt || ' otra_columna=' || v_x;
    v_obt := v_obt || ' soltar=' || case when fn_puente_en_banco_soltar(v_id, 'dueno', v_dueno) then 't' else 'f' end;
    v_x := case when fn_puente_en_banco_soltar(v_id, 'dueno', v_dueno) then 't' else 'f' end;
    begin
      perform set_config('mx_puente.escribe', 'puente_en_banco', true);
      update puente_en_banco set suelto_el = now() where id = v_id;
      v_x := v_x || '/ENTRÓ';
    exception when others then v_x := v_x || '/' || sqlstate;
    end;
    v_obt := v_obt || ' dos_veces=' || v_x;
    begin
      perform set_config('mx_puente.escribe', 'puente_en_banco', true);
      delete from puente_en_banco where id = v_id;
      v_x := 'ENTRÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' delete=' || v_x;
    begin
      perform set_config('mx_puente.escribe', 'puente_en_banco', true);
      truncate public.puente_en_banco;
      v_x := 'ENTRÓ';
    exception when others then v_x := sqlstate;
    end;
    perform set_config('mx_puente.escribe', '', true);
    v_obt := v_obt || ' truncate=' || v_x;
    v_obt := v_obt || format(' disparadores=%s no_repite=%s control=%s',
                             (select count(*) from pg_trigger t where t.tgrelid = 'public.puente_en_banco'::regclass
                                 and t.tgname like 'trg\_puente\_en\_banco\_%' and t.tgenabled = 'O' and not t.tgisinternal),
                             case when v_id2 = v_id then 't' else 'f' end,
                             (select case when bool_and(v.ok) and count(*) = 2 then 't' else 'f' end from fn_puentes_verificar() v
                               where v.control in ('enlaces', 'triggers')));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 120);
  end;
  execute 'reset role';
  insert into _pruebas values (151, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 152. (C-F44) UNIR. Un cargo de verdad del banco, registrado a mano por el
--      dueño; después se anota su gasto en Operaciones, sin foto
--      (pendiente/sin_foto). fn_puente_en_banco_unir los une: el gasto pasa a
--      no_aplica/en_banco SIN un asiento más (ni reverso), con su fila
--      sellada; unirlo otra vez dice «ya» y no repite; llega su foto y no
--      entra otra vez; no se borra (MX003). Y lo que no se une: el mismo
--      gasto a otro cargo, otro gasto al mismo cargo, uno que no dice lo
--      mismo y uno que ya tiene su asiento propio (MX008 los cuatro).
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'unido a su cargo ya registrado, el gasto sin foto es no_aplica/en_banco sin un asiento más; no se repite, su foto no lo mete otra vez y no se borra';
  v_esp   text := 'antes=pendiente/sin_foto unido=no_aplica/en_banco ya=f fila=solo:2:87.31:t otra_vez=t filas=1 asientos=+0 '
                  'foto=no_aplica/en_banco:0 borrar=MX003 motivo=t lo_ve=1:solo de_asiento=1 otro_cargo=MX008 otro_gasto=MX008 '
                  'distinto=MX008 propio=MX008 control=t';
  v_obt   text := '';
  v_m     uuid;
  v_m2    uuid;
  v_r     jsonb;
  v_n     bigint;
  v_x     text;
  v_lin   jsonb;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (152, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_lin := jsonb_build_object('cuenta', current_setting('mx3.material'), 'proyecto_id', v_obra);
    v_m  := pg_temp.c3_cargo(152, v_desde + 6, 87.31, v_lin);
    v_m2 := pg_temp.c3_cargo(1522, v_desde + 7, 87.31, v_lin);
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415201, 'estado', 'sin_foto', 'total', '87.31', 'ruta', null,
                                                 'fecha', (v_desde + 5)::text, 'metodo_pago', 'zelle', 'ultimos4', null));
    v_obt := 'antes=' || pg_temp.c3_pd(-3415201);
    select count(*) into v_n from asientos;
    v_r := fn_puente_en_banco_unir(-3415201, v_m, 'solo', null, null);
    v_obt := v_obt || format(' unido=%s ya=%s fila=%s', pg_temp.c3_pd(-3415201), case when (v_r->>'ya')::boolean then 't' else 'f' end,
                             (select format('%s:%s:%s:%s', u.origen, u.orden, u.monto,
                                            case when u.sello = fn_puentes_en_banco_sello(u)
                                                  and u.asiento_id = (select m.asiento_id from movimientos_banco m where m.id = v_m)
                                                 then 't' else 'f' end)
                                from puente_en_banco u where u.id = (v_r->>'union')::uuid));
    v_r := fn_puente_en_banco_unir(-3415201, v_m, 'toque', null, v_dueno);
    v_obt := v_obt || format(' otra_vez=%s filas=%s asientos=+%s', case when (v_r->>'ya')::boolean then 't' else 'f' end,
                             (select count(*) from puente_en_banco u where u.recibo_id = -3415201),
                             (select count(*) from asientos) - v_n);
    update recibos set ruta = 'recibos/c3-pruebas/5201.jpg', estado = 'leido' where id = -3415201;
    v_obt := v_obt || format(' foto=%s:%s', pg_temp.c3_pd(-3415201),
                             (select count(*) from asientos a where a.origen_tabla = 'recibos' and a.origen_id = '-3415201'));
    begin
      delete from recibos where id = -3415201;
      v_x := 'SE BORRÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' borrar=' || v_x;
    v_obt := v_obt || format(' motivo=%s lo_ve=%s:%s de_asiento=%s',
      coalesce((select case when d.motivo like 'Ya está en el libro por el cargo de su banco: asiento % (%, del %, por 87.31), con la obra %. '
                                                'La foto, si llega, queda como su comprobante; no entra otra vez.'
                                 and d.motivo not like '%OJO%' then 't' else 'f' end
                  from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3415201'), 'f'),
      jsonb_array_length(fn_puente_recibo_en_banco(-3415201)), fn_puente_recibo_en_banco(-3415201)->0->>'origen',
      (select cardinality(fn_puente_en_banco_de_asiento(m.asiento_id)) from movimientos_banco m where m.id = v_m));
    -- lo que no se une
    begin
      perform fn_puente_en_banco_unir(-3415201, v_m2, 'toque', null, v_dueno);
      v_x := 'SE UNIÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' otro_cargo=' || v_x;
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415202, 'estado', 'sin_foto', 'total', '87.31', 'ruta', null,
                                                 'fecha', (v_desde + 5)::text, 'metodo_pago', 'zelle', 'ultimos4', null));
    begin
      perform fn_puente_en_banco_unir(-3415202, v_m, 'toque', null, v_dueno);
      v_x := 'SE UNIÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' otro_gasto=' || v_x;
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415203, 'estado', 'sin_foto', 'total', '88.31', 'ruta', null,
                                                 'fecha', (v_desde + 5)::text, 'metodo_pago', 'zelle', 'ultimos4', null));
    begin
      perform fn_puente_en_banco_unir(-3415203, v_m2, 'toque', null, v_dueno);
      v_x := 'SE UNIÓ';
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' distinto=' || v_x;
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415204, 'total', '87.31', 'fecha', (v_desde + 5)::text));
    begin
      perform fn_puente_en_banco_unir(-3415204, v_m2, 'toque', null, v_dueno);
      v_x := case when pg_temp.c3_pd(-3415204) = 'contabilizado/-' then 'SE UNIÓ' else 'el recibo con foto no entró: ' || pg_temp.c3_pd(-3415204) end;
    exception when others then v_x := case when pg_temp.c3_pd(-3415204) = 'contabilizado/-' then sqlstate
                                            else 'el recibo con foto no entró: ' || pg_temp.c3_pd(-3415204) end;
    end;
    v_obt := v_obt || ' propio=' || v_x;
    v_obt := v_obt || ' control=' || (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'enlaces');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 120);
  end;
  execute 'reset role';
  insert into _pruebas values (152, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 153. (C-F44) UNIDO POR LA TABLA, Y DESPUÉS CAMBIA. El gasto unido a un
--      cargo ya registrado (la fila de puente_en_banco, sin nada en la
--      procedencia del asiento) se porta como el del caso de C-F43: si
--      cambia su total, su CO, su categoría o su obra, espera
--      (pendiente/en_banco_cambio) y no postea nada; como estaba, vuelve a
--      en_banco; anulado, no_aplica/anulado, y des-anulado vuelve; «rehacer»
--      no lo fuerza.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'unido por la tabla: un cambio de total, CO, categoría u obra lo deja en espera (en_banco_cambio) sin postear; anular, des-anular y rehacer, como el de C-F43';
  v_esp   text := 'unido=no_aplica/en_banco total=pendiente/en_banco_cambio:0 co=pendiente/en_banco_cambio:0 '
                  'categoria=pendiente/en_banco_cambio:0 obra=pendiente/en_banco_cambio:0 igual=no_aplica/en_banco:0 '
                  'anulado=no_aplica/anulado vuelve=no_aplica/en_banco:0 rehacer=no_aplica/en_banco:0 control=t';
  v_obt   text := '';
  v_a     uuid;
  v_n     bigint;
  v_x     text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (153, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_a := pg_temp.c3_cargo_libro(132.40, v_desde + 4, jsonb_build_array(jsonb_build_object(
             'cuenta', current_setting('mx3.material'), 'monto', '132.40', 'proyecto_id', v_obra, 'co', 'CO-9', 'memo', 'c3-pruebas')));
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415301, 'estado', 'sin_foto', 'total', '132.40', 'ruta', null, 'co', 'CO-9'));
    perform pg_temp.c3_fila(-3415301, v_a, 'solo');
    perform fn_puente_recibo(-3415301, 'banco');
    v_obt := 'unido=' || pg_temp.c3_pd(-3415301);
    select count(*) into v_n from asientos;
    update recibos set total = 137.40 where id = -3415301;
    v_obt := v_obt || format(' total=%s:%s', pg_temp.c3_pd(-3415301), (select count(*) from asientos) - v_n);
    update recibos set total = 132.40, co = 'CO-1' where id = -3415301;
    v_obt := v_obt || format(' co=%s:%s', pg_temp.c3_pd(-3415301), (select count(*) from asientos) - v_n);
    update recibos set co = 'CO-9', categoria = 'combustible' where id = -3415301;
    v_obt := v_obt || format(' categoria=%s:%s', pg_temp.c3_pd(-3415301), (select count(*) from asientos) - v_n);
    update recibos set categoria = 'material', proyecto_id = null where id = -3415301;
    v_obt := v_obt || format(' obra=%s:%s', pg_temp.c3_pd(-3415301), (select count(*) from asientos) - v_n);
    update recibos set proyecto_id = v_obra where id = -3415301;
    v_obt := v_obt || format(' igual=%s:%s', pg_temp.c3_pd(-3415301), (select count(*) from asientos) - v_n);
    perform fn_recibo_anular(-3415301, 'c3-pruebas: anulado después de unido');
    v_obt := v_obt || ' anulado=' || pg_temp.c3_pd(-3415301);
    perform fn_recibo_desanular(-3415301, 'c3-pruebas: no era');
    v_obt := v_obt || format(' vuelve=%s:%s', pg_temp.c3_pd(-3415301), (select count(*) from asientos) - v_n);
    begin
      perform fn_puentes_rehacer('recibos', '-3415301', 'c3-pruebas: a ver si lo fuerza');
      v_x := format('%s:%s', pg_temp.c3_pd(-3415301), (select count(*) from asientos) - v_n);
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' rehacer=' || v_x;
    v_obt := v_obt || ' control=' || (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'enlaces');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 120);
  end;
  insert into _pruebas values (153, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 154. (C-F44) EL ENLACE MUERE CON SU ASIENTO, Y EL MISMO ASIENTO NO CUENTA
--      DOS VECES. a) Reversado el asiento del cargo SIN soltar la fila, el
--      gasto vuelve a esperar al replanear (pendiente/sin_foto), la función
--      ya no lo ve, y con su foto entra por su puente una vez (1/0): la fila
--      sin soltar de un asiento muerto no vale nada. b) Un asiento que ya
--      nombra al recibo en su procedencia (C-F43) y además tiene fila en la
--      tabla cuenta UNA vez (sin el «OJO: lo enlazan dos asientos»). c) Dos
--      asientos distintos, uno por cada fuente: son dos, el plan lo avisa y
--      el control «enlaces» se pone en rojo.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := 'el enlace por la tabla vale solo con su asiento vivo; el mismo asiento por las dos fuentes cuenta una vez, y dos asientos distintos se avisan';
  v_esp   text := 'unido=no_aplica/en_banco reversado=pendiente/sin_foto lo_ve=f fila_sin_soltar=t con_foto=contabilizado/-:1/0 '
                  'doble_fuente=1:no_aplica/en_banco:ojo=f control=t dos_asientos=2:ojo=t control=f';
  v_obt   text := '';
  v_a     uuid;
  v_a2    uuid;
  v_lin   jsonb;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (154, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_lin := jsonb_build_array(jsonb_build_object('cuenta', current_setting('mx3.material'), 'monto', '64.20', 'proyecto_id', v_obra,
                                                  'memo', 'c3-pruebas'));
    -- a)
    v_a := pg_temp.c3_cargo_libro(64.20, v_desde + 4, v_lin);
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415401, 'estado', 'sin_foto', 'total', '64.20', 'ruta', null));
    perform pg_temp.c3_fila(-3415401, v_a, 'solo');
    perform fn_puente_recibo(-3415401, 'banco');
    v_obt := 'unido=' || pg_temp.c3_pd(-3415401);
    perform fn_reversar_interno(v_a, 'c3-pruebas: se deshace el registro del cargo', 'reverso', '{}'::jsonb);
    perform fn_puente_recibo(-3415401, 'banco');
    v_obt := v_obt || format(' reversado=%s lo_ve=%s fila_sin_soltar=%s', pg_temp.c3_pd(-3415401),
                             case when fn_puente_recibo_en_banco(-3415401) is null then 'f' else 't' end,
                             (select case when count(*) = 1 and bool_and(u.suelto_el is null) then 't' else 'f' end
                                from puente_en_banco u where u.recibo_id = -3415401));
    update recibos set ruta = 'recibos/c3-pruebas/5401.jpg', estado = 'leido' where id = -3415401;
    v_obt := v_obt || format(' con_foto=%s:%s', pg_temp.c3_pd(-3415401), pg_temp.c3_cuantos('recibos', '-3415401'));
    -- b)
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415402, 'estado', 'sin_foto', 'total', '64.20', 'ruta', null));
    v_a := pg_temp.c3_enlazar(-3415402);
    perform pg_temp.c3_fila(-3415402, v_a, 'toque');
    perform fn_puente_recibo(-3415402, 'banco');
    v_obt := v_obt || format(' doble_fuente=%s:%s:ojo=%s control=%s', jsonb_array_length(fn_puente_recibo_en_banco(-3415402)),
                             pg_temp.c3_pd(-3415402),
                             (select case when d.motivo like '%OJO%' then 't' else 'f' end from puente_documentos d
                               where d.tabla = 'recibos' and d.documento_id = '-3415402'),
                             (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'enlaces'));
    -- c)
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415403, 'estado', 'sin_foto', 'total', '64.20', 'ruta', null));
    v_a  := pg_temp.c3_enlazar(-3415403);
    v_a2 := pg_temp.c3_cargo_libro(64.20, v_desde + 4, v_lin);
    perform pg_temp.c3_fila(-3415403, v_a2, 'toque');
    perform fn_puente_recibo(-3415403, 'banco');
    v_obt := v_obt || format(' dos_asientos=%s:ojo=%s control=%s', jsonb_array_length(fn_puente_recibo_en_banco(-3415403)),
                             (select case when d.motivo like '%OJO%' then 't' else 'f' end from puente_documentos d
                               where d.tabla = 'recibos' and d.documento_id = '-3415403'),
                             (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'enlaces'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 120);
  end;
  insert into _pruebas values (154, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 155. (C-F44) «DICE LO MISMO», Y LO QUE VE EL CONTROL. fn_puentes_en_banco_igual:
--      igual con la misma cuenta, obra y CO; «obra» si el gasto dice otra;
--      «co» si la línea no lleva su CO; «cuenta» si la línea fue a otra
--      cuenta (o la categoría del gasto no tiene cuenta); «partido» si el
--      asiento tiene más de dos líneas o es de otro monto; y en una cuenta
--      que NO lleva obra, la línea sin obra ni CO es lo mismo aunque el
--      gasto los traiga. El dueño la puede leer por la API; las que
--      escriben, nadie. Y fn_puentes_verificar ve una fila tocada por fuera
--      (su sello ya no coincide) y un disparador de la tabla apagado.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '«dice lo mismo» distingue obra, CO, cuenta y partido, y da por igual la cuenta que no lleva obra; el control ve un sello roto y un disparador apagado';
  v_esp   text := 'igual=t:[] otra_obra=f:[obra] sin_co=f:[co] otra_cuenta=f:[cuenta] partido=f:[partido] otro_monto=f:[partido] '
                  'no_lleva_obra=t:[] sin_cuenta=f:[cuenta] api=t internas=0 sello_roto=f sano=t disparador=f otra_vez=t';
  v_obt   text := '';
  v_a     uuid;
  v_b     uuid;
  v_otra  text;
  v_id    uuid;
  v_x     text;
  v_mat   text := current_setting('mx3.material', true);
  v_veh   text := current_setting('mx3.vehiculo', true);
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (155, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  select c.codigo into v_otra from cuentas c
   where c.tipo = 'costo' and c.regla_obra = 'obligatoria' and c.regla_cost_code <> 'prohibida' and c.activa and c.imputable
     and c.codigo <> v_mat
   order by c.codigo limit 1;
  if v_otra is null then
    insert into _pruebas values (155, v_nom, v_esp, 'omitida: no hay otra cuenta de costo con obra', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415501, 'estado', 'sin_foto', 'total', '50.00', 'ruta', null, 'co', 'CO-9'));
    v_a := pg_temp.c3_cargo_libro(50, v_desde + 4, jsonb_build_array(jsonb_build_object(
             'cuenta', v_mat, 'monto', '50.00', 'proyecto_id', v_obra, 'co', 'CO-9', 'memo', 'c3-pruebas')));
    select format('igual=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415501, v_a) as j) q;
    v_obt := v_x;
    update recibos set proyecto_id = null where id = -3415501;
    select format(' otra_obra=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415501, v_a) as j) q;
    v_obt := v_obt || v_x;
    update recibos set proyecto_id = v_obra where id = -3415501;
    v_b := pg_temp.c3_cargo_libro(50, v_desde + 4, jsonb_build_array(jsonb_build_object(
             'cuenta', v_mat, 'monto', '50.00', 'proyecto_id', v_obra, 'memo', 'c3-pruebas')));
    select format(' sin_co=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415501, v_b) as j) q;
    v_obt := v_obt || v_x;
    v_b := pg_temp.c3_cargo_libro(50, v_desde + 4, jsonb_build_array(jsonb_build_object(
             'cuenta', v_otra, 'monto', '50.00', 'proyecto_id', v_obra, 'co', 'CO-9', 'memo', 'c3-pruebas')));
    select format(' otra_cuenta=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415501, v_b) as j) q;
    v_obt := v_obt || v_x;
    v_b := pg_temp.c3_cargo_libro(50, v_desde + 4, jsonb_build_array(
             jsonb_build_object('cuenta', v_mat, 'monto', '30.00', 'proyecto_id', v_obra, 'co', 'CO-9', 'memo', 'c3-pruebas'),
             jsonb_build_object('cuenta', v_mat, 'monto', '20.00', 'proyecto_id', v_obra, 'co', 'CO-9', 'memo', 'c3-pruebas')));
    select format(' partido=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415501, v_b) as j) q;
    v_obt := v_obt || v_x;
    update recibos set total = 51.00 where id = -3415501;
    select format(' otro_monto=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415501, v_a) as j) q;
    v_obt := v_obt || v_x;
    update recibos set total = 50.00 where id = -3415501;
    -- la cuenta que no lleva obra: el gasto trae obra y CO, la línea no, y es lo mismo
    perform pg_temp.c3_recibo(jsonb_build_object('id', -3415502, 'estado', 'sin_foto', 'total', '40.00', 'ruta', null, 'co', 'CO-9',
                                                 'categoria', 'combustible'));
    v_b := pg_temp.c3_cargo_libro(40, v_desde + 4, jsonb_build_array(jsonb_build_object('cuenta', v_veh, 'monto', '40.00',
                                                                                       'memo', 'c3-pruebas')));
    select format(' no_lleva_obra=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415502, v_b) as j) q;
    v_obt := v_obt || v_x;
    -- la categoría sin cuenta
    update recibos set categoria = null where id = -3415501;
    select format(' sin_cuenta=%s:%s', case when (j->>'igual')::boolean then 't' else 'f' end, replace((j->'difs')::text, '"', ''))
      into v_x from (select fn_puentes_en_banco_igual(-3415501, v_a) as j) q;
    v_obt := v_obt || v_x;
    update recibos set categoria = 'material' where id = -3415501;
    -- el dueño la lee por la API; las que escriben no las ejecuta ningún rol de la API
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    v_x := case when (fn_puentes_en_banco_igual(-3415501, v_a)->>'igual')::boolean then 't' else 'f' end;
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    v_obt := v_obt || format(' api=%s internas=%s', v_x,
      (select count(*) from unnest(array['anon', 'authenticated', 'service_role']) r,
                            unnest(array['fn_puente_en_banco_unir(bigint,uuid,text,text,uuid)', 'fn_puente_en_banco_soltar(uuid,text,uuid)',
                                         'fn_puente_en_banco_no(bigint,uuid,text,uuid)', 'fn_puente_en_banco_de_asiento(uuid)',
                                         'fn_puente_en_banco_documento(bigint)', 'fn_puente_en_banco_guarda()',
                                         'fn_puente_recibo_en_banco(bigint)']) f
        where has_function_privilege(r, 'public.' || f, 'execute'))
      + (select count(*) from unnest(array['anon', 'service_role']) r,
                              unnest(array['fn_puentes_en_banco_igual(bigint,uuid)', 'fn_puentes_en_banco_sello(puente_en_banco)']) f
          where has_function_privilege(r, 'public.' || f, 'execute')));
    -- el control: un sello roto y un disparador apagado
    v_id := pg_temp.c3_fila(-3415501, v_a, 'toque');
    alter table public.puente_en_banco disable trigger trg_puente_en_banco_guarda;
    update puente_en_banco set monto = 49.00 where id = v_id;
    v_obt := v_obt || ' sello_roto=' || (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'enlaces');
    update puente_en_banco set monto = 50.00 where id = v_id;
    v_obt := v_obt || ' sano=' || (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'enlaces');
    v_obt := v_obt || ' disparador=' || (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'triggers');
    alter table public.puente_en_banco enable trigger trg_puente_en_banco_guarda;
    v_obt := v_obt || ' otra_vez=' || (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'triggers');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 120);
  end;
  execute 'reset role';
  insert into _pruebas values (155, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- ---------------------------------------------------------------------
-- (24-dic-2026, C-F47) EL CARGO QUE ES LA SUMA DE VARIOS GASTOS. De la 156
-- a la 165. La regla de las sumas (fn_bandeja_suma) es de la Bandeja (c17,
-- que se pega después de c3), y el cargo es de c6: sin una de las dos capas
-- salen «omitida» y lo dicen (c3_suma_falta). Con las dos puestas y sin lo
-- nuevo, FALLAN: es el rojo de antes. Sus ayudantes:
--   · c3_suma_falta(): por qué no se puede (nulo = se puede).
--   · c3_gasto(id, total, num): un gasto anotado en Operaciones sin foto,
--     pagado por el banco de las pruebas (zelle), del día desde + 5.
--   · c3_foto_de(id): llega su foto, y la lectura (como el lector).
-- ---------------------------------------------------------------------
create or replace function pg_temp.c3_suma_falta() returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select case when to_regprocedure('public.fn_banco_version()') is null then 'omitida: el banco (c6) no está pegado en esta base'
              when to_regprocedure('public.fn_bandeja_version()') is null
              then 'omitida: la Bandeja (c17) no está pegada en esta base (la regla de las sumas es suya)' end
$$;
revoke execute on function pg_temp.c3_suma_falta() from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_gasto(p_id bigint, p_total numeric, p_num text default null) returns bigint
language sql
set search_path = public, pg_temp
as $$
  select pg_temp.c3_recibo(jsonb_strip_nulls(jsonb_build_object('id', p_id, 'total', p_total::text, 'num_recibo', p_num))
                           || jsonb_build_object('estado', 'sin_foto', 'ruta', null, 'metodo_pago', 'zelle', 'ultimos4', null,
                                                 'fecha', (current_setting('mx3.desde')::date + 5)::text))
$$;
revoke execute on function pg_temp.c3_gasto(bigint, numeric, text) from public, anon, authenticated, service_role;

create or replace function pg_temp.c3_foto_de(p_id bigint) returns text
language plpgsql
set search_path = public, pg_temp
as $$
begin
  update recibos set ruta = 'recibos/c3-pruebas/foto' || p_id || '.jpg', estado = 'leido' where id = p_id;
  return pg_temp.c3_pd(p_id);
end $$;
revoke execute on function pg_temp.c3_foto_de(bigint) from public, anon, authenticated, service_role;

-- 156. (C-F47) LA FOTO DE UNA PARTE DE UN CARGO YA REGISTRADO A MANO. El
--      dueño registró a mano un cargo; después anotó en Operaciones los dos
--      gastos que lo suman, sin foto. Llega la foto de uno: NO entra al
--      libro (ese dinero ya está, por el cargo): espera (pendiente/en_suma)
--      y su porqué nombra el otro gasto, el día y el monto del cargo, su
--      asiento y qué contestar; «rehacer» no lo fuerza. La del otro, igual.
--      Con el «no» del dueño (son otras compras) entran los dos. (Con el c3
--      de antes entraba al llegar la foto: el mismo dinero, dos veces.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) la foto de una parte de un cargo ya registrado a mano no entra: espera (en_suma) y dice por qué; con el «no» del dueño, entra';
  v_esp   text := 'antes=pendiente/sin_foto,pendiente/sin_foto foto_a=pendiente/en_suma motivo=t rehacer=pendiente/en_suma foto_b=pendiente/en_suma '
                  'asientos=+0 bandeja=2 con_el_no=contabilizado/-,contabilizado/- asientos=+2 control=t';
  v_obt   text := coalesce(pg_temp.c3_suma_falta(), '');
  v_m     uuid;
  v_n     bigint;
  v_x     text;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    v_obt := 'omitida: falta dueño, obra o mes abierto';
  end if;
  if v_obt = '' then
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_m := pg_temp.c3_cargo(156, v_desde + 6, 1560.36, jsonb_build_object('cuenta', current_setting('mx3.material'), 'proyecto_id', v_obra));
    perform pg_temp.c3_gasto(-3415601, 1000.11);
    perform pg_temp.c3_gasto(-3415602, 560.25);
    v_obt := format('antes=%s,%s', pg_temp.c3_pd(-3415601), pg_temp.c3_pd(-3415602));
    select count(*) into v_n from asientos;
    v_obt := v_obt || ' foto_a=' || pg_temp.c3_foto_de(-3415601);
    v_obt := v_obt || ' motivo=' || coalesce((select case when d.motivo like 'Con el gasto -3415602 (560.25) suma el cargo del '
                                                                             || to_char(v_desde + 6, 'YYYY-MM-DD') || ' por 1560.36 que ya registraste a mano ('
                                                                             || (select a.numero from asientos a join movimientos_banco m on m.asiento_id = a.id where m.id = v_m)
                                                                             || '): si entra ahora, ese dinero queda dos veces. Contéstalo arriba en la Bandeja.%'
                                                          then 't' else 'f' end
                                                from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3415601'), 'f');
    begin
      perform fn_puentes_rehacer('recibos', '-3415601', 'c3-pruebas: a ver si lo fuerza');
      v_x := pg_temp.c3_pd(-3415601);
    exception when others then v_x := sqlstate;
    end;
    v_obt := v_obt || ' rehacer=' || v_x;
    v_obt := v_obt || ' foto_b=' || pg_temp.c3_foto_de(-3415602);
    v_obt := v_obt || ' asientos=+' || ((select count(*) from asientos) - v_n);
    v_obt := v_obt || ' bandeja=' || (select count(*) from puentes_bandeja b
                                       where b.tabla = 'recibos' and b.documento_id in ('-3415601', '-3415602') and b.codigo = 'en_suma');
    -- «No, son otras compras» (lo que escribe la puerta del banco): los dos entran
    perform fn_puente_en_banco_no(-3415601, v_m, 'c3-pruebas: son otras compras', v_dueno);
    perform fn_puente_en_banco_no(-3415602, v_m, 'c3-pruebas: son otras compras', v_dueno);
    perform fn_puente_recibo(-3415601, 'banco');
    perform fn_puente_recibo(-3415602, 'banco');
    v_obt := v_obt || format(' con_el_no=%s,%s asientos=+%s', pg_temp.c3_pd(-3415601), pg_temp.c3_pd(-3415602), (select count(*) from asientos) - v_n);
    v_obt := v_obt || ' control=' || (select case when bool_and(v.ok) then 't' else 'f' end from fn_puentes_verificar() v
                                       where v.control in ('enlaces', 'documentos'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  end if;
  execute 'reset role';
  insert into _pruebas values (156, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 157. (C-F47) LA FACTURA ENTERA Y SUS PARTES. La misma factura anotada
--      entera y también repartida (de 3 a 21 recibos vivos del mismo
--      proveedor y el mismo número, y uno es la suma exacta de los demás): o
--      entra la entera, o entran sus partes. En los tres órdenes: la entera
--      entró por su recibo y después llegan las fotos de las partes; las
--      partes entraron por el cargo de su banco (enlazadas) y llega la
--      entera; las partes entraron por sus recibos y llega la entera. El que
--      llega con el otro lado dentro espera (pendiente/duplicado) y dice de
--      quién; fn_puentes_confirmar lo suelta con el dato «partes:<la
--      entera>:<cuáles son y sus totales>», y vale para todos sus papeles. fn_puentes_factura_partes
--      dice qué lado está dentro; con 2 recibos, con 22, o si la suma no es
--      exacta, no hay factura partida.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) la factura entera y sus partes: entra un lado u otro, en los tres órdenes; se confirma una vez y vale para todos; 2, 22 o la suma no exacta, no';
  v_esp   text := 'entera_primero=contabilizado/-,pendiente/duplicado,pendiente/duplicado dice=t lados=t/f:2 partes=:3 asientos=+1 '
                  'confirmar=posteado:partes:-3415701:-3415703=200.20,-3415702=371.10,-3415701=571.30 la_otra=contabilizado/- ya_no_es=0 '
                  'partes_por_su_cargo=no_aplica/en_banco,no_aplica/en_banco,pendiente/duplicado lados=f/t:2 '
                  'partes_primero=contabilizado/-,contabilizado/-,pendiente/duplicado dice=t lados=f/t:2 dos=0 veintiuno=20 veintidos=0 no_exacta=0';
  v_obt   text := '';
  v_n     bigint;
  v_r     jsonb;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (157, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- 1. la entera, con su foto, entró por su puente; después llegan las fotos de sus dos partes
    select count(*) into v_n from asientos;
    perform pg_temp.c3_gasto(-3415701, 571.30, 'F-157001');
    perform pg_temp.c3_gasto(-3415702, 371.10, 'F-157001');
    perform pg_temp.c3_gasto(-3415703, 200.20, 'F-157001');
    v_obt := format('entera_primero=%s,%s,%s', pg_temp.c3_foto_de(-3415701), pg_temp.c3_foto_de(-3415702), pg_temp.c3_foto_de(-3415703));
    v_obt := v_obt || ' dice=' || coalesce((select case when d.motivo like 'Parece el mismo gasto que el recibo -3415701: la factura #F-157001 de C3 PRUEBAS SUPPLY '
                                                                           'está entera en el recibo -3415701 y repartida en los recibos %, que suman lo mismo%'
                                                         and d.motivo like '%-3415702%' and d.motivo like '%-3415703%' then 't' else 'f' end
                                              from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3415702'), 'f');
    v_obt := v_obt || ' lados=' || (select coalesce(string_agg(distinct left(f.entero_dentro::text, 1) || '/' || left(f.parte_dentro::text, 1), ','), '-')
                                           || ':' || count(*) from fn_puentes_factura_partes(-3415702) f where f.entero = -3415701);
    -- (quién no es parte de quién: la misma respuesta preguntando por cualquiera de los tres)
    v_obt := v_obt || ' partes=:' || (select count(distinct x.q) from (values (-3415701), (-3415702), (-3415703)) x(q)
                                       where (select array_agg(f.parte order by f.parte) from fn_puentes_factura_partes(x.q) f) = array[-3415703, -3415702]::bigint[]);
    v_obt := v_obt || ' asientos=+' || ((select count(*) from asientos) - v_n);
    -- el dueño confirma que NO es la misma compra (una vez, en una de las partes): vale para la otra
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    v_r := fn_puentes_confirmar('recibos', -3415702, 'duplicado', 'c3-pruebas: son compras distintas');
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    perform fn_puente_recibo(-3415703, 'banco');
    v_obt := v_obt || format(' confirmar=%s:%s la_otra=%s ya_no_es=%s', v_r->>'estado', v_r->>'dato', pg_temp.c3_pd(-3415703),
                             (select count(*) from fn_puentes_factura_partes(-3415702)));
    -- 2. las partes entraron sin foto por el cargo de su banco (enlazadas); llega la entera con su foto
    perform pg_temp.c3_gasto(-3415711, 361.10, 'F-157002');
    perform pg_temp.c3_gasto(-3415712, 140.20, 'F-157002');
    perform pg_temp.c3_enlazar(-3415711);
    perform pg_temp.c3_enlazar(-3415712);
    perform fn_puente_recibo(-3415711, 'banco');
    perform fn_puente_recibo(-3415712, 'banco');
    perform pg_temp.c3_gasto(-3415713, 501.30, 'F-157002');
    v_obt := v_obt || format(' partes_por_su_cargo=%s,%s,%s', pg_temp.c3_pd(-3415711), pg_temp.c3_pd(-3415712), pg_temp.c3_foto_de(-3415713));
    v_obt := v_obt || ' lados=' || (select coalesce(string_agg(distinct left(f.entero_dentro::text, 1) || '/' || left(f.parte_dentro::text, 1), ','), '-')
                                           || ':' || count(*) from fn_puentes_factura_partes(-3415713) f where f.entero = -3415713);
    -- 3. las tres fotos: las partes primero, por su puente; y la entera
    perform pg_temp.c3_gasto(-3415721, 333.10, 'F-157003');
    perform pg_temp.c3_gasto(-3415722, 122.20, 'F-157003');
    perform pg_temp.c3_gasto(-3415723, 455.30, 'F-157003');
    v_obt := v_obt || format(' partes_primero=%s,%s,%s', pg_temp.c3_foto_de(-3415721), pg_temp.c3_foto_de(-3415722), pg_temp.c3_foto_de(-3415723));
    v_obt := v_obt || ' dice=' || coalesce((select case when d.motivo like 'Parece el mismo gasto que el recibo -34157%: la factura #F-157003 de C3 PRUEBAS SUPPLY '
                                                                           'está entera en el recibo -3415723 y repartida en los recibos %' then 't' else 'f' end
                                              from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-3415723'), 'f');
    v_obt := v_obt || ' lados=' || (select coalesce(string_agg(distinct left(f.entero_dentro::text, 1) || '/' || left(f.parte_dentro::text, 1), ','), '-')
                                           || ':' || count(*) from fn_puentes_factura_partes() f where f.entero = -3415723);
    -- lo que NO es una factura partida: dos recibos; una entera con 21 partes (22 recibos; con 20 partes sí); y una suma que no da
    perform pg_temp.c3_gasto(-3415731, 88.10, 'F-157004');
    perform pg_temp.c3_gasto(-3415732, 88.10, 'F-157004');
    v_obt := v_obt || ' dos=' || (select count(*) from fn_puentes_factura_partes(-3415731));
    perform pg_temp.c3_gasto(-3415740 - g, 10 + g, 'F-157005') from generate_series(1, 20) g;
    perform pg_temp.c3_gasto(-3415740, 410, 'F-157005');
    v_obt := v_obt || ' veintiuno=' || (select count(*) from fn_puentes_factura_partes(-3415740) f where f.entero = -3415740);
    perform pg_temp.c3_gasto(-3415761, 31, 'F-157005');
    update recibos set total = 441 where id = -3415740;
    v_obt := v_obt || ' veintidos=' || (select count(*) from fn_puentes_factura_partes(-3415740));
    perform pg_temp.c3_gasto(-3415771, 100, 'F-157006');
    perform pg_temp.c3_gasto(-3415772, 50, 'F-157006');
    perform pg_temp.c3_gasto(-3415773, 150.01, 'F-157006');
    v_obt := v_obt || ' no_exacta=' || (select count(*) from fn_puentes_factura_partes(-3415773));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  execute 'reset role';
  insert into _pruebas values (157, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 158. (C-F47) LOS QUE ESPERAN POR UNA SUMA SE MIRAN OTRA VEZ
--      (fn_puente_recibos_suma_mirar: la llama el banco al casar, al
--      contestar y al deshacer). Tres cargos a mano, cada uno con sus dos
--      gastos y la foto de uno, que espera (en_suma). Se corrige el total
--      del otro gasto en dos de ellos: ya no suman. Al mirarlos: el que ya
--      no suma entra; el que todavía suma sigue esperando; y si uno falla
--      al mirarlo (aquí, la regla revienta con ese recibo), queda dicho en
--      su bandeja y los demás entran igual. Nadie la ejecuta desde la API.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) los que esperan por una suma se miran otra vez: entra el que ya no suma, sigue el que suma, y uno que falla no tumba a los demás; nadie la ejecuta desde la API';
  v_esp   text := 'esperan=pendiente/en_suma,pendiente/en_suma,pendiente/en_suma sin_mirar=pendiente/en_suma mirados=2 '
                  'el_que_falla=error/XX000:t el_que_suma=pendiente/en_suma el_que_ya_no=contabilizado/- otra_vez=contabilizado/- api=0';
  v_obt   text := coalesce(pg_temp.c3_suma_falta(), '');
  v_lin   jsonb;
  v_n     int;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    v_obt := 'omitida: falta dueño, obra o mes abierto';
  end if;
  if v_obt = '' then
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    v_lin := jsonb_build_object('cuenta', current_setting('mx3.material'), 'proyecto_id', v_obra);
    perform pg_temp.c3_cargo(1581, v_desde + 6, 1581.31, v_lin);
    perform pg_temp.c3_cargo(1582, v_desde + 6, 1682.42, v_lin);
    perform pg_temp.c3_cargo(1583, v_desde + 6, 1783.53, v_lin);
    perform pg_temp.c3_gasto(-3415811, 1000.11, 'F-158001');
    perform pg_temp.c3_gasto(-3415812, 581.20, 'F-158001');
    perform pg_temp.c3_gasto(-3415821, 1100.12, 'F-158002');
    perform pg_temp.c3_gasto(-3415822, 582.30, 'F-158002');
    perform pg_temp.c3_gasto(-3415831, 1200.13, 'F-158003');
    perform pg_temp.c3_gasto(-3415832, 583.40, 'F-158003');
    v_obt := format('esperan=%s,%s,%s', pg_temp.c3_foto_de(-3415811), pg_temp.c3_foto_de(-3415821), pg_temp.c3_foto_de(-3415831));
    -- se corrigen los otros gastos del primero y del tercero: ya no suman sus cargos
    update recibos set total = 591.20 where id = -3415812;
    update recibos set total = 593.40 where id = -3415832;
    v_obt := v_obt || ' sin_mirar=' || pg_temp.c3_pd(-3415831);
    -- (el primero falla al mirarlo: la regla, dentro de la prueba, revienta con ese recibo)
    execute 'alter function public.fn_bandeja_suma(uuid[], bigint, boolean) rename to fn_bandeja_suma_c3';
    execute $f$
      create function public.fn_bandeja_suma(p_movimientos uuid[] default null, p_recibo bigint default null, p_registrados boolean default null)
      returns table(movimiento uuid, registrado uuid, partes jsonb, clase text, entera boolean, lejos boolean, otro boolean, entero bigint)
      language plpgsql stable set search_path = public, pg_temp
      as $b$
      begin
        if p_recibo = -3415811 then
          raise exception using errcode = 'XX000', message = 'c3-pruebas: a propósito';
        end if;
        return query select s.* from public.fn_bandeja_suma_c3(p_movimientos, p_recibo, p_registrados) s;
      end $b$ $f$;
    v_n := fn_puente_recibos_suma_mirar();
    v_obt := v_obt || format(' mirados=%s el_que_falla=%s:%s el_que_suma=%s el_que_ya_no=%s', v_n, pg_temp.c3_pd(-3415811),
                             coalesce((select case when d.motivo like '%c3-pruebas: a propósito%' then 't' else 'f' end from puente_documentos d
                                        where d.tabla = 'recibos' and d.documento_id = '-3415811'), 'f'),
                             pg_temp.c3_pd(-3415821), pg_temp.c3_pd(-3415831));
    -- (con la regla sana, el que falló entra la próxima vez que se le mire)
    execute 'drop function public.fn_bandeja_suma(uuid[], bigint, boolean)';
    execute 'alter function public.fn_bandeja_suma_c3(uuid[], bigint, boolean) rename to fn_bandeja_suma';
    perform fn_puente_recibo(-3415811, 'banco');
    v_obt := v_obt || ' otra_vez=' || pg_temp.c3_pd(-3415811);
    v_obt := v_obt || ' api=' || (select count(*) from unnest(array['anon', 'authenticated', 'service_role']) r
                                   where has_function_privilege(r, 'public.fn_puente_recibos_suma_mirar()', 'execute'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  end if;
  execute 'reset role';
  insert into _pruebas values (158, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 159. (C-F47) LA FOTO QUE SUBE UN EMPLEADO Y LEE EL SERVIDOR. El freno es
--      el mismo sea quien sea quien la suba: alguien del equipo sube la foto
--      (nace por_leer, con su permiso y no el del dueño: no ve el banco ni
--      la contabilidad) y el servidor la lee (service_role, como cerebro):
--      con el otro gasto suma un cargo ya registrado a mano, y espera
--      (en_suma), sin error y sin que nadie necesite permisos nuevos.
do $$
declare
  v_dueno  uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_equipo uuid := nullif(current_setting('mx3.equipo', true), '')::uuid;
  v_obra   text := nullif(current_setting('mx3.obra', true), '');
  v_desde  date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom    text := '(C-F47) la foto que sube un empleado y lee el servidor (service_role) tiene el mismo freno: suma un cargo ya registrado a mano, y espera';
  v_esp    text := 'subida=espera/por_leer leida=pendiente/en_suma asientos=+0';
  v_obt    text := coalesce(pg_temp.c3_suma_falta(), '');
  v_n      bigint;
begin
  if v_dueno is null or v_obra is null or v_desde is null or v_equipo is null then
    v_obt := 'omitida: falta dueño, alguien del equipo, obra o mes abierto';
  end if;
  if v_obt = '' then
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_cargo(159, v_desde + 6, 1590.37, jsonb_build_object('cuenta', current_setting('mx3.material'), 'proyecto_id', v_obra));
    perform pg_temp.c3_gasto(-3415902, 590.26, 'F-159001');
    select count(*) into v_n from asientos;
    perform set_config('request.jwt.claims', json_build_object('sub', v_equipo, 'role', 'authenticated', 'aal', 'aal1')::text, true);
    execute 'set local role authenticated';
    insert into recibos (id, proyecto_id, ruta, autor_id, creado) overriding system value
    values (-3415901, v_obra, 'recibos/c3-pruebas/5901.jpg', v_equipo, (v_desde + 5 + time '12:00') at time zone 'America/New_York');
    execute 'reset role';
    v_obt := 'subida=' || pg_temp.c3_pd(-3415901);
    perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
    execute 'set local role service_role';
    update recibos
       set total = 1000.11, proveedor = 'C3 PRUEBAS SUPPLY', estado = 'leido', fecha = v_desde + 5, categoria = 'material', metodo_pago = 'zelle',
           num_recibo = 'F-159001'
     where id = -3415901;
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    v_obt := v_obt || format(' leida=%s asientos=+%s', pg_temp.c3_pd(-3415901), (select count(*) from asientos) - v_n);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  end if;
  execute 'reset role';
  insert into _pruebas values (159, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 160. (C-F47) SIN LA REGLA, COMO SIEMPRE. c3 se pega ANTES que la Bandeja
--      (c17), donde vive la regla de las sumas: entre un pegado y otro, o en
--      una base sin c17, los recibos tienen que seguir entrando como siempre
--      y mirar a los que esperan no puede fallar. Con la regla puesta el
--      recibo espera; se borra la regla (dentro de la prueba, que se
--      deshace) y el mismo recibo entra.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) sin la regla de las sumas (c17 se pega después) c3 funciona como siempre: el recibo entra, y mirar a los que esperan no falla';
  v_esp   text := 'con_la_regla=pendiente/en_suma regla=t borrada=t mirados=1 entra=contabilizado/- otro=contabilizado/- asientos=+2 mirados=0';
  v_obt   text := coalesce(pg_temp.c3_suma_falta(), '');
  v_n     bigint;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    v_obt := 'omitida: falta dueño, obra o mes abierto';
  end if;
  if v_obt = '' then
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_cargo(160, v_desde + 6, 1600.38, jsonb_build_object('cuenta', current_setting('mx3.material'), 'proyecto_id', v_obra));
    perform pg_temp.c3_gasto(-3416001, 1000.11);
    perform pg_temp.c3_gasto(-3416002, 600.27);
    select count(*) into v_n from asientos;
    v_obt := 'con_la_regla=' || pg_temp.c3_foto_de(-3416001)
             || ' regla=' || case when to_regprocedure('public.fn_bandeja_suma(uuid[],bigint,boolean)') is null then 'f' else 't' end;
    execute 'drop function if exists public.fn_bandeja_suma(uuid[], bigint, boolean)';
    v_obt := v_obt || ' borrada=' || case when to_regprocedure('public.fn_bandeja_suma(uuid[],bigint,boolean)') is null then 't' else 'f' end;
    v_obt := v_obt || ' mirados=' || fn_puente_recibos_suma_mirar();
    v_obt := v_obt || format(' entra=%s otro=%s', pg_temp.c3_pd(-3416001), pg_temp.c3_foto_de(-3416002));
    v_obt := v_obt || format(' asientos=+%s mirados=%s', (select count(*) from asientos) - v_n, fn_puente_recibos_suma_mirar());
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  end if;
  execute 'reset role';
  insert into _pruebas values (160, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 161. (C-F47) LOS «NO» DE UN MISMO TOQUE SON UNA RESPUESTA. «No, son otras
--      compras» de una suma escribe un «no» por gasto en la misma
--      transacción y con el mismo porqué: llevan LA MISMA HORA, y así salen
--      en un solo renglón y se quitan juntos. Los de otro toque (otro
--      porqué, otro cargo, o de una transacción de antes) llevan la suya, y
--      uno ya soltado no presta su hora. (Con el c3 de antes cada uno
--      llevaba la suya.)
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) los «no» de un mismo toque (misma transacción, cargo y porqué) llevan la misma hora; los de otro toque, no';
  v_esp   text := 'un_toque=3/1 otro_porque=t otro_cargo=t de_antes=2/2 el_soltado_no_presta=t sellos=t control=t';
  v_obt   text := '';
  v_1     uuid;
  v_2     uuid;
  v_m     uuid := '00000000-0000-4000-a000-0000c3161001';
  v_m2    uuid := '00000000-0000-4000-a000-0000c3161002';
  v_m3    uuid := '00000000-0000-4000-a000-0000c3161003';
  v_m4    uuid := '00000000-0000-4000-a000-0000c3161004';
  f       puente_en_banco;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (161, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_gasto(-3416100 - g, 61 + g) from generate_series(1, 4) g;
    -- un toque: los tres gastos de la suma, el mismo porqué
    perform fn_puente_en_banco_no(-3416100 - g, v_m, 'c3-pruebas: son otras compras', v_dueno) from generate_series(1, 3) g;
    select format('un_toque=%s/%s', count(*), count(distinct u.creado_el)) into v_obt from puente_en_banco u where u.movimiento_id = v_m;
    -- otro porqué, u otro cargo: otra respuesta
    v_1 := fn_puente_en_banco_no(-3416104, v_m, 'c3-pruebas: otro porqué', v_dueno);
    v_obt := v_obt || ' otro_porque=' || (select case when u.creado_el > (select max(o.creado_el) from puente_en_banco o where o.movimiento_id = v_m and o.id <> v_1)
                                                      then 't' else 'f' end from puente_en_banco u where u.id = v_1);
    v_1 := fn_puente_en_banco_no(-3416101, v_m2, 'c3-pruebas: son otras compras', v_dueno);
    v_obt := v_obt || ' otro_cargo=' || (select case when u.creado_el > (select max(o.creado_el) from puente_en_banco o where o.movimiento_id = v_m)
                                                     then 't' else 'f' end from puente_en_banco u where u.id = v_1);
    -- uno de una transacción de antes (la fila que quedó de otro toque, con su sello): el de ahora lleva su hora
    f.id := gen_random_uuid(); f.recibo_id := -3416101; f.movimiento_id := v_m3; f.monto := 62; f.origen := 'no'; f.documento := '{}'::jsonb;
    f.motivo := 'c3-pruebas: son otras compras'; f.creado_por := v_dueno; f.creado_el := now() - interval '1 minute';
    f.sello := fn_puentes_en_banco_sello(f);
    perform set_config('mx_puente.escribe', 'puente_en_banco', true);
    insert into puente_en_banco select f.*;
    perform set_config('mx_puente.escribe', '', true);
    perform fn_puente_en_banco_no(-3416102, v_m3, 'c3-pruebas: son otras compras', v_dueno);
    select v_obt || format(' de_antes=%s/%s', count(*), count(distinct u.creado_el)) into v_obt from puente_en_banco u where u.movimiento_id = v_m3;
    -- y uno que ya se quitó no presta su hora
    v_1 := fn_puente_en_banco_no(-3416101, v_m4, 'c3-pruebas: son otras compras', v_dueno);
    perform fn_puente_en_banco_soltar(v_1, 'dueno', v_dueno);
    v_2 := fn_puente_en_banco_no(-3416102, v_m4, 'c3-pruebas: son otras compras', v_dueno);
    v_obt := v_obt || ' el_soltado_no_presta=' || (select case when a.creado_el < b.creado_el then 't' else 'f' end
                                                     from puente_en_banco a, puente_en_banco b where a.id = v_1 and b.id = v_2);
    v_obt := v_obt || ' sellos=' || (select case when bool_and(u.sello = fn_puentes_en_banco_sello(u)) then 't' else 'f' end
                                       from puente_en_banco u where u.movimiento_id in (v_m, v_m2, v_m3, v_m4));
    v_obt := v_obt || ' control=' || (select case when v.ok then 't' else 'f' end from fn_puentes_verificar() v where v.control = 'enlaces');
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  execute 'reset role';
  insert into _pruebas values (161, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 162. (C-F47, revisión) EL REPETIDO ENTRA CUANDO EL OTRO SE ANULA. El rojo
--      de la factura entera y por partes, y el de dos recibos iguales, piden
--      anular el lado que sobra: el que esperaba (duplicado) tiene que
--      entrar al libro en ese momento, y antes se quedaba esperando para
--      siempre sin que nada lo dijera. En los dos órdenes: se anula la
--      entera y entran sus partes; se anulan las partes y entra la entera
--      (con una sola anulada, no: la otra sigue dentro). Dos recibos con el
--      mismo número: al anular el que entró, o al corregirle el número,
--      entra el otro. Si solo se le corrige el TOTAL al que entró, el otro
--      sigue esperando (puede ser la misma compra). Y la función que los
--      mira no la ejecuta nadie desde la API.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) el recibo que esperaba como repetido entra cuando el otro se anula o cambia de número: la factura entera y sus partes, en los dos órdenes, y dos recibos iguales';
  v_esp   text := 'entera_dentro=contabilizado/-,pendiente/duplicado,pendiente/duplicado se_anula_la_entera=contabilizado/-,contabilizado/- '
                  'partes_dentro=contabilizado/-,contabilizado/-,pendiente/duplicado se_anula_una=pendiente/duplicado se_anulan_las_dos=contabilizado/- '
                  'dos_iguales=contabilizado/-,pendiente/duplicado se_anula_el_que_entro=contabilizado/- '
                  'otros_dos=contabilizado/-,pendiente/duplicado se_corrige_su_numero=contabilizado/- solo_su_total=pendiente/duplicado api=0';
  v_obt   text := '';
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (162, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- la entera dentro, y sus partes esperando
    perform pg_temp.c3_gasto(-3416201, 571.30, 'F-162001');
    perform pg_temp.c3_gasto(-3416202, 371.10, 'F-162001');
    perform pg_temp.c3_gasto(-3416203, 200.20, 'F-162001');
    v_obt := format('entera_dentro=%s,%s,%s', pg_temp.c3_foto_de(-3416201), pg_temp.c3_foto_de(-3416202), pg_temp.c3_foto_de(-3416203));
    update recibos set estado = 'anulado' where id = -3416201;
    v_obt := v_obt || format(' se_anula_la_entera=%s,%s', pg_temp.c3_pd(-3416202), pg_temp.c3_pd(-3416203));
    -- las partes dentro, y la entera esperando
    perform pg_temp.c3_gasto(-3416211, 333.10, 'F-162002');
    perform pg_temp.c3_gasto(-3416212, 122.20, 'F-162002');
    perform pg_temp.c3_gasto(-3416213, 455.30, 'F-162002');
    v_obt := v_obt || format(' partes_dentro=%s,%s,%s', pg_temp.c3_foto_de(-3416211), pg_temp.c3_foto_de(-3416212), pg_temp.c3_foto_de(-3416213));
    update recibos set estado = 'anulado' where id = -3416212;
    v_obt := v_obt || ' se_anula_una=' || pg_temp.c3_pd(-3416213);
    update recibos set estado = 'anulado' where id = -3416211;
    v_obt := v_obt || ' se_anulan_las_dos=' || pg_temp.c3_pd(-3416213);
    -- dos recibos con el mismo número y el mismo total
    perform pg_temp.c3_gasto(-3416221, 88.10, 'F-162003');
    perform pg_temp.c3_gasto(-3416222, 88.10, 'F-162003');
    v_obt := v_obt || format(' dos_iguales=%s,%s', pg_temp.c3_foto_de(-3416222), pg_temp.c3_foto_de(-3416221));
    update recibos set estado = 'anulado' where id = -3416222;
    v_obt := v_obt || ' se_anula_el_que_entro=' || pg_temp.c3_pd(-3416221);
    -- el que entró tenía mal el número; o mal el total
    perform pg_temp.c3_gasto(-3416231, 89.10, 'F-162004');
    perform pg_temp.c3_gasto(-3416232, 89.10, 'F-162004');
    v_obt := v_obt || format(' otros_dos=%s,%s', pg_temp.c3_foto_de(-3416232), pg_temp.c3_foto_de(-3416231));
    update recibos set num_recibo = 'F-162994' where id = -3416232;
    v_obt := v_obt || ' se_corrige_su_numero=' || pg_temp.c3_pd(-3416231);
    perform pg_temp.c3_gasto(-3416241, 90.10, 'F-162005');
    perform pg_temp.c3_gasto(-3416242, 90.10, 'F-162005');
    perform pg_temp.c3_foto_de(-3416242);
    perform pg_temp.c3_foto_de(-3416241);
    update recibos set total = 91.10 where id = -3416242;
    v_obt := v_obt || ' solo_su_total=' || pg_temp.c3_pd(-3416241);
    v_obt := v_obt || ' api=' || (select count(*) from unnest(array['anon', 'authenticated', 'service_role']) r
                                   where has_function_privilege(r, 'public.fn_puente_recibos_repetidos_mirar(text, text)', 'execute'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  execute 'reset role';
  insert into _pruebas values (162, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 163. (C-F47, revisión) AL SOLTARLOS, LA SUMA LOS VE JUNTOS. El cargo ya
--      está registrado a mano por el total, la entera entró por su foto y
--      sus dos partes esperan (duplicado). Al anular la entera, ninguna de
--      las dos entra sola: las dos pasan a esperar por la suma (en_suma), y
--      el dinero no queda dos veces. Si se planearan de una en una, la
--      primera entraba sin ver a su hermana.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) al anular la factura entera con su cargo ya registrado a mano, sus partes no entran encima: las dos esperan por la suma';
  v_esp   text := 'entera_dentro=contabilizado/-,pendiente/duplicado,pendiente/duplicado se_anula_la_entera=pendiente/en_suma,pendiente/en_suma asientos_de_las_partes=0';
  v_obt   text := coalesce(pg_temp.c3_suma_falta(), '');
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    v_obt := 'omitida: falta dueño, obra o mes abierto';
  end if;
  if v_obt = '' then
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_cargo(163, v_desde + 6, 1631.45, jsonb_build_object('cuenta', current_setting('mx3.material'), 'proyecto_id', v_obra));
    perform pg_temp.c3_gasto(-3416301, 1631.45, 'F-163001');
    perform pg_temp.c3_gasto(-3416302, 1000.11, 'F-163001');
    perform pg_temp.c3_gasto(-3416303, 631.34, 'F-163001');
    v_obt := format('entera_dentro=%s,%s,%s', pg_temp.c3_foto_de(-3416301), pg_temp.c3_foto_de(-3416302), pg_temp.c3_foto_de(-3416303));
    update recibos set estado = 'anulado' where id = -3416301;
    v_obt := v_obt || format(' se_anula_la_entera=%s,%s asientos_de_las_partes=%s', pg_temp.c3_pd(-3416302), pg_temp.c3_pd(-3416303),
                             (select count(*) from asientos a where a.origen_tabla = 'recibos' and a.origen_id in ('-3416302', '-3416303')));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate 'MXT21' then v_obt := 'omitida: ' || sqlerrm;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  end if;
  execute 'reset role';
  insert into _pruebas values (163, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 164. (C-F47, cierre) SON GASTOS DISTINTOS. Una compra de verdad en tres
--      recibos con el mismo número, y uno es justo la suma de los otros dos:
--      tiene la forma de una factura entera y sus partes, y el tercero
--      espera. Antes solo se podía soltar desde el que esperaba. Con
--      fn_puentes_confirmar y el código «partes» vale desde cualquiera de
--      los tres (la entera, que ya entró, incluida) y entra el que esperaba;
--      sin fotos también, para que la Bandeja pueda proponerlos juntos: al
--      llegar las fotos, entran los tres. Queda escrito igual que siempre
--      (duplicado, «partes:<la entera>:<cada uno=su total>»). Otra vez, o donde no hay tal
--      factura, dice que no (MX008); un trabajo externo no tiene «partes»
--      (22023); y desde la app solo el dueño.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) tres recibos con el mismo número que son compras distintas: se dice desde cualquiera de ellos (partes), entra el que esperaba, y no se vuelve a preguntar';
  v_esp   text := 'los_tres=contabilizado/-,contabilizado/-,pendiente/duplicado desde_la_entera=sin_cambios:partes:-3416401:-3416403=200.20,-3416402=371.10,-3416401=571.30 el_que_esperaba=contabilizado/- ya_no_es=0 escrito=duplicado/partes:-3416401:-3416403=200.20,-3416402=371.10,-3416401=571.30/f '
                  'otra_vez=MX008 sin_fotos=pendiente/sin_foto,pendiente/sin_foto,pendiente/sin_foto dicho=pendiente:partes:-3416411:-3416413=180.20,-3416412=301.10,-3416411=481.30 llegan_las_fotos=contabilizado/-,contabilizado/-,contabilizado/- '
                  'no_hay_tal=MX008 externo=22023 empleado=42501';
  v_obt   text := '';
  v_r     jsonb;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (164, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    perform pg_temp.c3_gasto(-3416401, 571.30, 'F-164001');
    perform pg_temp.c3_gasto(-3416402, 371.10, 'F-164001');
    perform pg_temp.c3_gasto(-3416403, 200.20, 'F-164001');
    -- (entran la entera y una parte: la otra, anotada después, espera)
    update recibos set num_recibo = 'F-164001 X' where id = -3416403;
    v_obt := format('los_tres=%s,%s', pg_temp.c3_foto_de(-3416401), pg_temp.c3_foto_de(-3416402));
    update recibos set num_recibo = 'F-164001' where id = -3416403;
    v_obt := v_obt || ',' || pg_temp.c3_foto_de(-3416403);
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    execute 'set local role authenticated';
    v_r := fn_puentes_confirmar('recibos', -3416401, 'partes', 'c3-pruebas: son compras distintas');
    execute 'reset role';
    v_obt := v_obt || format(' desde_la_entera=%s:%s el_que_esperaba=%s ya_no_es=%s escrito=%s', v_r->>'estado', v_r->>'dato', pg_temp.c3_pd(-3416403),
                             (select count(*) from fn_puentes_factura_partes(-3416402)),
                             (select string_agg(v.codigo || '/' || v.dato || '/' || left((v.motivo is null)::text, 1), ',') from puente_revisados v where v.tabla = 'recibos' and v.documento_id = '-3416401'));
    begin
      execute 'set local role authenticated';
      v_r := fn_puentes_confirmar('recibos', -3416402, 'partes', 'c3-pruebas: otra vez');
      v_obt := v_obt || ' otra_vez=PASÓ';
    exception when others then v_obt := v_obt || ' otra_vez=' || sqlstate;
    end;
    execute 'reset role';
    -- sin fotos: se dice antes de que entre ninguno
    perform pg_temp.c3_gasto(-3416411, 481.30, 'F-164002');
    perform pg_temp.c3_gasto(-3416412, 301.10, 'F-164002');
    perform pg_temp.c3_gasto(-3416413, 180.20, 'F-164002');
    v_obt := v_obt || format(' sin_fotos=%s,%s,%s', pg_temp.c3_pd(-3416411), pg_temp.c3_pd(-3416412), pg_temp.c3_pd(-3416413));
    execute 'set local role authenticated';
    v_r := fn_puentes_confirmar('recibos', -3416413, 'partes', 'c3-pruebas: son compras distintas');
    execute 'reset role';
    v_obt := v_obt || format(' dicho=%s:%s', v_r->>'estado', v_r->>'dato');
    v_obt := v_obt || format(' llegan_las_fotos=%s,%s,%s', pg_temp.c3_foto_de(-3416411), pg_temp.c3_foto_de(-3416412), pg_temp.c3_foto_de(-3416413));
    -- lo que dice que no
    perform pg_temp.c3_gasto(-3416421, 77.10, 'F-164003');
    begin
      execute 'set local role authenticated';
      v_r := fn_puentes_confirmar('recibos', -3416421, 'partes', 'c3-pruebas: no hay tal factura');
      v_obt := v_obt || ' no_hay_tal=PASÓ';
    exception when others then v_obt := v_obt || ' no_hay_tal=' || sqlstate;
    end;
    execute 'reset role';
    begin
      execute 'set local role authenticated';
      v_r := fn_puentes_confirmar('trabajos_externos', -3416421, 'partes', 'c3-pruebas: no es de recibos');
      v_obt := v_obt || ' externo=PASÓ';
    exception when others then v_obt := v_obt || ' externo=' || sqlstate;
    end;
    execute 'reset role';
    begin
      perform set_config('request.jwt.claims', json_build_object('sub', gen_random_uuid(), 'role', 'authenticated', 'aal', 'aal2')::text, true);
      execute 'set local role authenticated';
      v_r := fn_puentes_confirmar('recibos', -3416421, 'partes', 'c3-pruebas: quien no es el dueño');
      v_obt := v_obt || ' empleado=PASÓ';
    exception when others then v_obt := v_obt || ' empleado=' || sqlstate;
    end;
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  execute 'reset role';
  insert into _pruebas values (164, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 165. (C-F47, cierre) «SON DISTINTOS» VALE PARA ESOS GASTOS, CON ESOS
--      TOTALES. La respuesta se guardaba solo con cuál era la entera: si
--      después se anulaban sus partes y llegaban otras (B3), se corregían
--      los totales (B4) o la entera pasaba a otra factura (B2), nadie volvía
--      a preguntar y las dos caras entraban al libro, sin una palabra. Ahora
--      dice cuáles eran, con su total. Se vuelve a preguntar si cambia uno,
--      si llega otro que entra en la cuenta o si se anula uno; y no, si llega
--      uno que no tiene que ver (y si después se anula, tampoco), ni si todo
--      vuelve a ser como cuando se contestó.
do $$
declare
  v_dueno uuid := nullif(current_setting('mx3.dueno', true), '')::uuid;
  v_obra  text := nullif(current_setting('mx3.obra', true), '');
  v_desde date := nullif(current_setting('mx3.desde', true), '')::date;
  v_nom   text := '(C-F47) «son gastos distintos» vale para ESOS gastos con ESOS totales: con otras partes, otros totales, otro número o uno anulado se vuelve a preguntar; con los mismos, no';
  v_esp   text := 'otras_partes: contestado=0 llega_otro=0 ese_otro_anulado=0 sin_sus_partes=0 llegan_otras=2:pendiente/duplicado,pendiente/duplicado se_contesta=0:contabilizado/-,contabilizado/- '
                  'otros_totales: contestado=0 corregida=0 corregidas=2 como_antes=0 una_anulada=1 vuelve=0 '
                  'otro_numero: contestado=0 en_otra_factura=2:pendiente/duplicado,pendiente/duplicado respuestas=4';
  v_obt   text := '';
  -- (cuántas partes tiene hoy la factura de ese recibo: 0, no hay nada que preguntar)
  v_n     int;
  v_r     jsonb;
  i       int;
begin
  if v_dueno is null or v_obra is null or v_desde is null then
    insert into _pruebas values (165, v_nom, v_esp, 'omitida: falta dueño, obra o mes abierto', null);
    return;
  end if;
  begin
    perform pg_temp.c3_montar();
    perform pg_temp.c3_inmediato();
    -- tres facturas iguales: la entera y sus dos partes, con su foto, y la respuesta del dueño: «son distintos»
    for i in 1..3 loop
      perform pg_temp.c3_gasto(-3416500 - 10 * i - 1, 571.30 + i, 'F-16500' || i);
      perform pg_temp.c3_gasto(-3416500 - 10 * i - 2, 371.10 + i, 'F-16500' || i);
      perform pg_temp.c3_gasto(-3416500 - 10 * i - 3, 200.20, 'F-16500' || i);
      perform pg_temp.c3_foto_de(-3416500 - 10 * i - x) from generate_series(1, 3) x;
      perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
      execute 'set local role authenticated';
      v_r := fn_puentes_confirmar('recibos', -3416500 - 10 * i - 1, 'partes', 'c3-pruebas: son compras distintas');
      execute 'reset role';
      perform set_config('request.jwt.claims', '', true);
    end loop;
    -- 1. otras partes: llega uno que no tiene que ver, y se anula; se anulan las dos y llegan otras dos que también suman la entera
    v_obt := 'otras_partes: contestado=' || (select count(*) from fn_puentes_factura_partes(-3416511));
    perform pg_temp.c3_gasto(-3416514, 55.10, 'F-165001');
    v_obt := v_obt || ' llega_otro=' || (select count(*) from fn_puentes_factura_partes(-3416511));
    perform fn_recibo_anular(-3416514, 'c3-pruebas: no era');
    v_obt := v_obt || ' ese_otro_anulado=' || (select count(*) from fn_puentes_factura_partes(-3416511));
    perform fn_recibo_anular(-3416512, 'c3-pruebas: no era');
    perform fn_recibo_anular(-3416513, 'c3-pruebas: no era');
    v_obt := v_obt || ' sin_sus_partes=' || (select count(*) from fn_puentes_factura_partes(-3416511));
    perform pg_temp.c3_gasto(-3416515, 300.10, 'F-165001');
    perform pg_temp.c3_gasto(-3416516, 272.20, 'F-165001');
    v_r := to_jsonb(array[pg_temp.c3_foto_de(-3416515), pg_temp.c3_foto_de(-3416516)]);
    v_obt := v_obt || format(' llegan_otras=%s:%s,%s', (select count(*) from fn_puentes_factura_partes(-3416511)), v_r->>0, v_r->>1);
    begin
      perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
      execute 'set local role authenticated';
      v_r := fn_puentes_confirmar('recibos', -3416511, 'partes', 'c3-pruebas: también son compras distintas');
    exception when sqlstate 'MX008' then null;
    end;
    execute 'reset role';
    perform set_config('request.jwt.claims', '', true);
    v_obt := v_obt || format(' se_contesta=%s:%s,%s', (select count(*) from fn_puentes_factura_partes(-3416511)), pg_temp.c3_pd(-3416515), pg_temp.c3_pd(-3416516));
    -- 2. otros totales: se corrige la entera (ya no suma) y una parte (vuelve a sumar); y todo como estaba. Y se anula una, y vuelve
    v_obt := v_obt || ' otros_totales: contestado=' || (select count(*) from fn_puentes_factura_partes(-3416521));
    update recibos set total = 673.30 where id = -3416521;
    v_obt := v_obt || ' corregida=' || (select count(*) from fn_puentes_factura_partes(-3416521));
    update recibos set total = 473.10 where id = -3416522;
    v_obt := v_obt || ' corregidas=' || (select count(*) from fn_puentes_factura_partes(-3416521));
    update recibos set total = 573.30 where id = -3416521;
    update recibos set total = 373.10 where id = -3416522;
    v_obt := v_obt || ' como_antes=' || (select count(*) from fn_puentes_factura_partes(-3416521));
    perform fn_recibo_anular(-3416523, 'c3-pruebas: no era');
    v_obt := v_obt || ' una_anulada=' || (select count(*) from fn_puentes_factura_partes(-3416521));
    perform fn_recibo_desanular(-3416523, 'c3-pruebas: sí era');
    v_obt := v_obt || ' vuelve=' || (select count(*) from fn_puentes_factura_partes(-3416521));
    -- 3. otro número: la entera pasa a otra factura, y ahí llegan otras dos que la suman
    v_obt := v_obt || ' otro_numero: contestado=' || (select count(*) from fn_puentes_factura_partes(-3416531));
    update recibos set num_recibo = 'F-165009' where id = -3416531;
    perform pg_temp.c3_gasto(-3416534, 304.10, 'F-165009');
    perform pg_temp.c3_gasto(-3416535, 270.20, 'F-165009');
    v_r := to_jsonb(array[pg_temp.c3_foto_de(-3416534), pg_temp.c3_foto_de(-3416535)]);
    v_obt := v_obt || format(' en_otra_factura=%s:%s,%s', (select count(*) from fn_puentes_factura_partes(-3416531)), v_r->>0, v_r->>1);
    select count(*) into v_n from puente_revisados v where v.tabla = 'recibos' and v.codigo = 'duplicado' and v.dato like 'partes:-34165%';
    v_obt := v_obt || ' respuestas=' || v_n;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when sqlstate '55P03' then v_obt := pg_temp.c3_sin_candado();
    when others then v_obt := coalesce(v_obt, '') || ' ' || sqlstate || ' ' || left(sqlerrm, 160);
  end;
  execute 'reset role';
  insert into _pruebas values (165, v_nom, v_esp, coalesce(v_obt, '-'),
                               case when v_obt like 'omitida:%' then null else coalesce(v_obt = v_esp, false) end);
end $$;

-- 118. NO DEJA RASTRO: todo lo de arriba se deshizo. El libro, los papeles,
--      las reglas, los historiales, los contadores, las secuencias de la
--      app, las huellas y la marca sin dinero de la nómina (si c15 está)
--      están como al empezar. Va la última.
do $$
declare
  v_antes text := current_setting('mx3.foto', true);
  v_ahora text;
begin
  v_ahora := pg_temp.c3_foto();
  insert into _pruebas values (118, 'no deja rastro: todo como al empezar', v_antes, v_ahora, v_ahora = v_antes);
end $$;

-- =====================================================================
-- EL RESULTADO TAMBIÉN QUEDA EN UNA TABLA DE VERDAD (26-sep-2026). El SQL
-- Editor de Supabase deja de esperar a los pocos minutos y enseña un error
-- de red, pero la corrida sigue en el servidor hasta el final (en
-- producción, una instancia chica, c4-pruebas tardó 5 min 47 s; en el
-- banco, 40 s). Por eso la tabla temporal _pruebas se copia aquí a
-- pruebas.c3_resultado, fuera de la API: PostgREST no expone el esquema
-- pruebas, y ni anon, ni authenticated ni service_role pueden usarlo. Si
-- el editor se cansó, la corrida entera se lee después con
--   select * from pruebas.c3_resultado order by n;
-- Guarda solo la última corrida, con su hora. No es parte del libro (la
-- foto de «no deja rastro» no la mira) y se borra, cuando ya no haga
-- falta, con «drop schema pruebas cascade».
-- =====================================================================
create schema if not exists pruebas;
revoke all on schema pruebas from public, anon, authenticated, service_role;
create unlogged table if not exists pruebas.c3_resultado
  (n int, prueba text, esperado text, obtenido text, ok boolean, corrida timestamptz not null default now());
revoke all on pruebas.c3_resultado from public, anon, authenticated, service_role;
truncate pruebas.c3_resultado;
insert into pruebas.c3_resultado (n, prueba, esperado, obtenido, ok)
select n, prueba, esperado, obtenido, ok from _pruebas;

select * from _pruebas order by n;
