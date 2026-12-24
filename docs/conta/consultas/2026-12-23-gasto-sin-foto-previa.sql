-- =====================================================================
-- Consulta previa (23-dic-2026) · LOS CARGOS PENDIENTES DEL BANCO QUE
-- CUADRAN CON UN GASTO QUE ANOTASTE EN OPERACIONES SIN FOTO: cuáles
-- entrarían solos y cuáles no (y por qué), mirado ANTES de pegar
-- el arreglo del 23-dic (docs/conta/arreglos/
-- 2026-12-23-bandeja-gastos-y-depositos-1de2.sql y -2de2.sql).
--
-- SOLO LEE: no cambia nada y se puede correr las veces que haga falta, en
-- producción o en una copia. Se pega entera en el SQL Editor y se le da
-- Run. Es UNA sola sentencia (un select): no crea nada y no llama a nada
-- que escriba (solo a las tres marcas y a fn_fecha_miami,
-- fn_bandeja_contraparte y fn_bandeja_prestamista, que solo leen y ya
-- están en la base de antes), y corre igual dentro de una transacción de
-- solo lectura.
--
-- ANTES DE CORRERLA, toca «Casar otra vez» en la Bandeja. Los cargos que el
-- banco no ha mirado todavía no salen aquí, y ese botón los mira: alguno
-- puede entrar solo después. La fila «0 resumen» dice cuántos hay sin
-- mirar, o que ya están todos.
--
-- Y SOLO VALE SI NADIE USA LA APP ENTRE LEERLA Y PEGAR. La lista dice lo que
-- pasaría con los datos del momento en que se corre: justo después de
-- «Casar otra vez». Si antes de pegar las dos partes del arreglo alguien
-- anota, cambia o anula un gasto, contesta una tarjeta o registra un cargo,
-- o entran movimientos nuevos del banco, ya no vale: se toca «Casar otra
-- vez» y se corre de nuevo.
--
-- CON QUÉ ROL. Con el del SQL Editor corre. Con otro puede no correr:
-- las funciones que llama no se pueden ejecutar con cualquier rol, y
-- entonces da «permission denied for function fn_puente_version» y no
-- enseña nada (nunca ceros que engañen). Antes de correrla con una
-- herramienta de solo lectura, prueba con ella:
--   select public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version(), public.fn_fecha_miami(now()),
--          public.fn_bandeja_contraparte('X', null, -1, null, null), public.fn_bandeja_prestamista('X')
-- Si da «permission denied», la pega el dueño en el SQL Editor y pasa lo
-- que salga. Y con un rol que no vea todas las filas saldría de menos: la
-- fila «0 resumen» tiene que contar los gastos sin foto que se esperan.
--
-- PARA QUÉ. Con el arreglo, el cargo pendiente que cuadra EXACTO con un
-- gasto de Operaciones sin foto entra al libro con la obra, el CO y la
-- cuenta de ese gasto. Entra SOLO únicamente el caso sin dudas: el banco
-- escribe el nombre del comercio que dice el gasto, es una compra, y no
-- hay nada más que preguntar. Si el banco escribió el nombre cortado, casi
-- siempre se pregunta. Lo demás espera en su tarjeta. Entra en la
-- pasada de la Bandeja (al abrirla, o con la tarea de la base, que pasa
-- sola dos veces al día). Esta consulta dice, con la base de ANTES (los
-- puentes de la marca 2026120901, el banco de la 2026121801 y la Bandeja
-- de la 2026121803), qué cargos serían esos, para verlos antes de decidir.
--
-- NO SON LOS ÚNICOS QUE PUEDEN ENTRAR SOLOS. En la misma pasada siguen
-- entrando, como hoy, los cargos de una regla de comercio «que entre solo»
-- y los pagos a la cuadrilla. Esta consulta no los trae ni los cuenta.
--
-- QUÉ ENSEÑA, en una sola tabla:
--   · «0 resumen»: una fila con la cuenta (cuántos entran solos EN TOTAL y
--     por cuánto, cuántos de ellos en la primera pasada y cuántos en las
--     siguientes, y cuántos no entran solos), los cargos que el banco no
--     ha mirado, los gastos sin foto que esperan, las categorías cuya regla
--     está sin confirmar y las marcas de la base.
--   · «1 entra solo»: una fila por cargo que la Bandeja registraría sola,
--     con la primera pasada en que puede entrar (con muchos cargos, algunos
--     entran en una posterior): la fecha y el monto del cargo, lo que
--     dice el banco, su cuenta, y el gasto con el que entra (su número de
--     recibo, su fecha, su obra, su CO y la cuenta del libro a la que va).
--     Si esa cuenta no lleva obra (la gasolina, una herramienta), entra sin
--     obra ni CO, y la fila lo dice en vez de nombrarlos.
--   · «2 no entra solo: se contesta en su tarjeta»: una fila por cargo que
--     cuadra con un gasto (o con varios) pero NO entra solo, con su porqué:
--       - hay más de un gasto por ese monto, u otro recibo o gasto por ese
--         monto que sigue esperando,
--       - ese gasto cuadra con dos cargos, o también con otro que ya
--         registraste a mano,
--       - hay otro recibo que puede ser de esa tienda esperando su cargo,
--         con otro total,
--       - el gasto tiene fecha de después del cargo, o de después del día
--         en que el banco dice que se compró,
--       - el banco dice que no es una compra (un Zelle, un cheque, un cargo
--         del banco, un retiro, el pago de un préstamo...),
--       - no se puede asegurar que el comercio que escribe el banco sea el
--         que dice el gasto (es otro nombre, viene cortado, o lleva algo
--         más), o el gasto no dice en qué comercio fue. Los últimos cuatro
--         números de la tarjeta no bastan: dicen con qué se pagó, no dónde,
--       - la regla de su categoría está sin confirmar, el gasto dice que se
--         pagó por Zelle, o el banco lo ve también como otra cosa,
--       - el cargo es de un mes que ya está cerrado (su registro llevaría
--         otra fecha, la del primer día abierto, y la fila dice cuál) o cae
--         en una conciliación ya confirmada,
--       - el cargo se parecía a otro y dijiste que no era el mismo, ya
--         deshiciste su registro una vez, o lo de «entra solo» está apagado.
--     Cada uno se contesta en su tarjeta de la Bandeja, que dice qué
--     propone o qué pregunta. Con algunos, la tarjeta pide además que
--     escribas por qué (otro recibo que espera por ese monto, lo que el
--     banco ve también como otra cosa, la cuota de un préstamo): su fila lo
--     dice.
--   · «2 no entra solo: antes, «Casar otra vez»»: hay algo en el libro por
--     ese mismo monto que espera su cargo (casi siempre, un recibo con su
--     foto). Su tarjeta no lo registra: primero se toca «Casar otra vez»,
--     y si es de este cargo queda casado con lo que ya estaba, sin entrar
--     dos veces.
-- La última columna («para_revisar») lleva el movimiento y los recibos como
-- los guarda la base, lo que dice la regla nada más pegar y la pasada en
-- que entra (o lo que queda diciendo), para cotejarlo después.
--
-- LAS PASADAS. Unos cargos dejan a otros como el caso único: el que hoy
-- «tiene otro recibo por ese monto esperando» entra solo cuando ese otro
-- recibo deja de esperar. Eso pasa sin que nadie toque nada en dos casos, y
-- la consulta los sigue uno a uno: en la PRIMERA pasada, antes de mirar los
-- pendientes, la Bandeja une a su cargo los gastos sin foto cuyo cargo ya
-- estaba registrado (los «se reconoce solo» de la otra consulta,
-- 2026-12-23-gasto-ya-registrado-previa.sql), y en cada pasada dejan de
-- esperar los gastos de los cargos que entraron en la anterior. Cada uno
-- que entra sale en «Registrado solo», con su «Deshacer».
--
-- ES LA MISMA REGLA que trae el arreglo (la de c17-bandeja.sql, con lo que
-- se apretó el 24-dic: el nombre del comercio, que sea una compra, su día,
-- y los otros recibos que mira la puerta del banco), escrita aquí sin nada
-- nuevo, y con lo que la rutina mira antes de registrar (que no lo hayas
-- deshecho antes, y lo de «entra solo» encendido). La comparación de
-- nombres va entera dentro de la consulta, porque la base de antes no la
-- tiene: por eso es larga. En el banco de pruebas, con datos inventados
-- (52 juegos de datos y 2,005 cargos que cuadraban con un gasto), y
-- tocando «Casar otra vez» antes de la consulta, como se dice arriba, lo
-- que anunció fue exactamente lo que la tarea de la base registró después
-- de pegar el arreglo (sin tocar nada más, y también volviendo a tocar
-- «Casar otra vez» después de pegarlo): cargo por cargo y pasada a pasada,
-- con la cuenta, la obra y el CO que dice cada fila, y el porqué de los
-- demás fue el que la Bandeja daba después para cada uno.
--
-- LO QUE NO PUEDE VER (por eso es lo que pasaría con los datos de ESTE
-- momento):
--   · LOS CARGOS QUE EL BANCO NO HA MIRADO: ya dicho arriba. Casi siempre
--     no hay ninguno (los que llegan por Plaid se miran al llegar).
--   · LA PUERTA DEL BANCO al registrar: cada cargo entra por la puerta de
--     siempre, que mira otra vez la regla con sus candados y puede frenar
--     por algo que solo se sabe al escribir en el libro. Si frena alguno,
--     se queda en su tarjeta. O lo casa con un asiento por ese monto que
--     ya estaba en el libro, escrito después de la última vez que el banco
--     miró ese cargo: entonces no se registra otra vez, el cargo queda
--     casado con ese asiento y el gasto sigue esperando.
--   · LO QUE LLEGUE DESPUÉS: otro gasto u otro cargo por el mismo monto que
--     entre (por Plaid o por Operaciones) entre esta consulta y la pasada
--     de la Bandeja cambia el caso (dos gastos, dos cargos: se pregunta).
--   · lo demás que la rutina hace en cada pasada: unir los cargos con los
--     recibos que ya entraron con su foto, las reglas de comercio «que
--     entre solo» que ya tenías y los pagos a la cuadrilla.
--   · EL RELOJ de la rutina: con muchos cargos, una pasada no los registra
--     todos (la tarea de la base tiene 20 segundos y la pantalla 3, y esta
--     llama otra vez): entran en las siguientes. Por eso lo que aquí sale
--     en una pasada puede repartirse en varias, o en varias aperturas de
--     la Bandeja. Lo que entra es lo mismo (en el banco de pruebas, con
--     1,000 cargos anunciados, entraron esos 1,000 y ninguno más).
--   · la casilla propia de esta regla no existe antes del arreglo: nace
--     ENCENDIDA, y así se cuenta aquí. Con el arreglo ya pegado, la
--     consulta la lee como esté. Lo que no puede leer entonces es lo que
--     el arreglo guarda en su tabla nueva (los «son dos compras» que hayas
--     contestado): con el arreglo pegado, lo que vale es la Bandeja.
--   Las propuestas del banco guardadas en cada movimiento se leen como
--   están, igual que las lee la regla.
-- =====================================================================
with recursive marcas as (
       select public.fn_puente_version() as c3, public.fn_banco_version() as c6, public.fn_bandeja_version() as c17),
     -- lo de «entra solo» (general) y su casilla de los gastos sin foto, que nace con el arreglo, ENCENDIDA: antes de pegarlo no existe y se
     -- cuenta encendida, y con el arreglo ya pegado se lee como esté. solo: las dos encendidas, que es lo que mira la rutina
     cfg as (
       select coalesce(b.general, false) and coalesce(b.casilla, true) as solo, coalesce(b.general, false) as general,
              coalesce(b.casilla, true) as casilla
         from (select 1) uno
         left join (select coalesce(g.solo, false) as general,
                           case when to_jsonb(g) ? 'solo_sin_foto' then coalesce((to_jsonb(g)->>'solo_sin_foto')::boolean, false)
                                else true end as casilla
                      from public.bandeja_config g where g.id = 1) b on true),
     -- desde qué día se miran los cargos ya registrados: el día siguiente a la apertura del libro
     corte as (
       select coalesce((select max(pe.hasta) + 1 from public.periodos pe where pe.tipo = 'apertura'), date '2026-10-01') as d),
     -- (los recibos que ya tiene enlazados un asiento vivo del banco: con las marcas de antes no hay ninguno, el enlace nace con el
     -- arreglo. Es la misma condición de la regla, leída del libro una sola vez)
     enlazados as materialized (
       select distinct e.value->'recibo' as recibo
         from public.asientos a
        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as e(value)
        where a.procedencia ? 'recibos_sin_foto' and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
          and not exists (select 1 from public.asientos z where z.reversa_a = a.id and z.camino = 'reverso')),
     -- LOS GASTOS de Operaciones sin foto que esperan (los mismos para las dos reglas): con su obra dada de alta y la cuenta de su
     -- categoría, tarj: la cuenta de la tarjeta que dicen, si dicen una dada de alta y activa
     gastos as materialized (
       select r.id, round(r.total, 2) as total, coalesce(r.fecha, public.fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
              p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, kc.nombre as cuenta_nombre, kc.regla_obra, mc.categoria,
              mc.confirmado_el is not null as confirmada, nullif(btrim(r.proveedor), '') as proveedor,
              lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
              (select t.cuenta from public.tarjetas t
                where t.ultimos4 = nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') and t.activa) as tarj
         from public.recibos r
         join public.puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
         join public.proyectos p on p.id = btrim(r.proyecto_id)
         join public.mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
         join public.cuentas kc on kc.codigo = mc.cuenta
        where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
          and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
          and kc.activa and kc.imputable
          and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))
          and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
          and not exists (select 1 from public.asientos a
                           where a.origen_tabla = 'recibos' and a.origen_id = r.id::text and a.camino not in ('reverso', 'reverso_automatico')
                             and not exists (select 1 from public.asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
          and not exists (select 1 from enlazados e where e.recibo = to_jsonb(r.id))),
     -- LOS CARGOS PENDIENTES de esos montos (desde: el primer día de su ventana, elegible: los que la regla puede registrar, sin_decir:
     -- se parece a otro movimiento y falta contestar si es el mismo)
     pend as materialized (
       select mb.id, mb.cuenta, mb.fecha, mb.fecha_transaccion, mb.monto, mb.desc_norm, mb.descripcion, mb.memo, mb.tipo_banco, mb.cheque,
              mb.propuesta, k.tipo,
              case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end as desde,
              (not (mb.posible_duplicado_de is not null and mb.duplicado is null)
               and coalesce(mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket'), false)) as elegible,
              (mb.posible_duplicado_de is not null) as fue_dup,
              (mb.posible_duplicado_de is not null and mb.duplicado is null) as sin_decir
         from public.movimientos_banco mb
         join public.cuentas k on k.codigo = mb.cuenta
        where mb.estado = 'pendiente' and mb.monto < 0
          and mb.monto in (select -g.total from gastos g)),
     -- LOS CARGOS YA REGISTRADOS a mano de esos montos, sin enlace (con las marcas de antes, ninguno lo lleva), para_unir: los que
     -- mira la regla del gasto ya registrado (desde el corte, y con su asiento vivo)
     reg as materialized (
       select m2.id, m2.cuenta, m2.fecha, m2.fecha_transaccion, m2.monto, m2.desc_norm, m2.descripcion, m2.memo, m2.tipo_banco, m2.cheque, m2.asiento_id,
              a2.numero, a2.fecha_contable, k2.tipo,
              case when m2.fecha_transaccion is not null then least(m2.fecha_transaccion, m2.fecha) - 3 else m2.fecha - 7 end as desde,
              (m2.monto < 0 and m2.fecha >= (select d from corte) and a2.camino not in ('reverso', 'reverso_automatico')
               and not exists (select 1 from public.asientos z where z.reversa_a = a2.id and z.camino = 'reverso')) as para_unir
         from public.movimientos_banco m2
         join public.cuentas k2 on k2.codigo = m2.cuenta
         join public.asientos a2 on a2.id = m2.asiento_id
        where m2.estado = 'casado' and m2.casado_clase = 'clasificado'
          and not (a2.procedencia ? 'recibos_sin_foto')
          and m2.monto in (select -g.total from gastos g)),
     -- ========== LA REGLA DEL GASTO CUYO CARGO YA ESTABA REGISTRADO (como fn_bandeja_en_banco, de c17-bandeja.sql de hoy) ==========
     -- los pares: el mismo monto al centavo, la fecha del gasto en la ventana del cargo y la tarjeta o la cuenta que dice
     eb_pares as materialized (
       select g.id, g.total, g.fecha, g.proyecto_id, g.obra, g.co, g.cuenta, g.cuenta_nombre, g.regla_obra, g.proveedor, g.metodo, g.dice_u4, g.tarj,
              c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.monto, c.desc_norm, c.descripcion, c.memo, c.tipo_banco, c.cheque,
              c.asiento_id, c.numero, c.fecha_contable, c.cuenta as mov_cuenta
         from gastos g
         join reg c
           on c.para_unir and -g.total = c.monto
          and g.fecha between c.desde and c.fecha + 3
          and case when g.dice_u4 then coalesce(g.tarj = c.cuenta, false)
                   when g.metodo = 'credito' then c.tipo = 'pasivo'
                   when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                   else true end),
     -- de cada par: cuántos cargos tiene ese gasto y cuántos gastos ese cargo, si el registro dice lo mismo que el gasto (como
     -- fn_puentes_en_banco_igual, de c3: un asiento de dos renglones por el total, a la cuenta de su categoría, con su obra y su
     -- CO —la obra y el CO solo cuentan si esa cuenta lleva obra—), si el mes del registro sigue abierto, y si la cuenta está
     -- conciliada hasta después del cargo
     eb_marc as materialized (
       select q.*, count(*) over (partition by q.id) as n_cargos, count(*) over (partition by q.mov) as n_gastos,
              row_number() over (partition by q.id order by q.mov_fecha, q.mov) as rn,
              (l.n_lin <> 2 or l2.monto is distinct from q.total or l.l1 is distinct from -q.total) as partido,
              l2.cuenta as l_cuenta, nullif(btrim(l2.proyecto_id), '') as l_obra, nullif(btrim(l2.co), '') as l_co,
              case when q.regla_obra <> 'prohibida' then nullif(q.proyecto_id, '') end as g_obra,
              case when q.regla_obra <> 'prohibida' then q.co end as g_co,
              exists (select 1 from public.periodos pe
                       where pe.tipo = 'mes' and pe.estado = 'abierto' and q.fecha_contable between pe.desde and pe.hasta) as mes_abierto,
              exists (select 1 from public.conciliaciones cc
                       where cc.cuenta = q.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= q.mov_fecha) as conciliada
         from eb_pares q
        cross join lateral (select count(*) as n_lin, min(x.monto) filter (where x.orden = 1) as l1
                              from public.asiento_lineas x where x.asiento_id = q.asiento_id) l
         left join public.asiento_lineas l2 on l2.asiento_id = q.asiento_id and l2.orden = 2),
     -- ========== LA REGLA DEL CARGO PENDIENTE QUE CUADRA CON UN GASTO SIN FOTO (como fn_bandeja_sin_foto_lote, de c17-bandeja.sql de hoy) ==========
     -- los que cuadran: el mismo monto al centavo, la fecha del gasto en la ventana del cargo y la tarjeta o la cuenta que dice
     pares as materialized (
       select c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.desde as mov_desde, c.monto, c.descripcion, c.desc_norm,
              c.memo, c.tipo_banco, c.cheque, c.cuenta as mov_cuenta, c.propuesta, c.elegible, c.fue_dup, g.*
         from pend c
         join gastos g
           on -g.total = c.monto
          and g.fecha between c.desde and c.fecha + 3
          and case when g.dice_u4 then coalesce(g.tarj = c.cuenta, false)
                   when g.metodo = 'credito' then c.tipo = 'pasivo'
                   when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                   else true end),
     -- (cuántos gastos tiene ese cargo y cuántos cargos ese gasto, contados entre todos. suyos: los de los cargos que la regla puede
     -- registrar)
     marc as (
       select p.*, count(*) over (partition by p.mov) as n_gastos, count(*) over (partition by p.id) as n_cargos
         from pares p),
     suyos as materialized (select q.* from marc q where q.elegible),
     -- los nombres y los cargos que hay que leer, para las dos reglas
     quienes as materialized (
       select s.proveedor, s.desc_norm from suyos s union select e.proveedor, e.desc_norm from eb_pares e),
     cuyos as (
       select s.mov, s.desc_norm, s.memo, s.monto, s.tipo_banco, s.cheque, s.mov_fecha, s.mov_ftx, s.descripcion from suyos s
       union all
       select e.mov, e.desc_norm, e.memo, e.monto, e.tipo_banco, e.cheque, e.mov_fecha, e.mov_ftx, e.descripcion from eb_pares e),
     -- ========== ¿EL BANCO NOMBRA AL COMERCIO DEL GASTO? (como fn_bandeja_nombra, de c17-bandeja.sql de hoy) ==========
     -- EL MISMO NOMBRE, ENTERO: el proveedor tal como se anotó y el nombre que escribe el banco, sin las palabras de relleno y
     -- pegados. Al texto del banco se le quita solo lo que se RECONOCE: delante, la forma de pago, detrás, números, referencias,
     -- una ciudad conocida y su estado. Una palabra que no se reconoce es del nombre, y ya no es el mismo. Y el nombre tiene que
     -- llevar una palabra propia (tres letras o más, que no sea de las que llevan muchos comercios) o ser una cadena conocida.
     -- Cada texto distinto se lee UNA vez (los pasos llevan «offset 0» para que no se calculen de nuevo en cada uso)
     --
     -- las listas, copiadas de su capa
     listas as materialized (
       select
              -- las de relleno, que no son del nombre de nadie, y las de unión: un nombre que acaba en una está a medias
              array['THE', 'OF', 'AND', 'Y', 'E', 'INC', 'LLC', 'CORP', 'LTD', 'CO', 'COMPANY', 'COM', 'WWW', 'NET', 'ORG', 'HTTP', 'HTTPS'] as relleno,
              array['THE', 'OF', 'AND', 'Y', 'E'] as unen,
              -- lo que el banco pone delante: la forma de pago, las letras del procesador y la cartera del teléfono
              array['POS', 'DEBIT', 'PURCHASE', 'CHECKCARD', 'DBT', 'CRD', 'VISA', 'MASTERCARD', 'RECURRING', 'PREAUTHORIZED', 'AUTHORIZED', 'PIN',
                    'SQ', 'TST', 'SP', 'PY', 'PP', 'DD', 'BT', 'APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'] as delante,
              array['SQ', 'TST', 'SP', 'PY', 'PP', 'DD', 'BT'] as proc,
              array['APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'] as cartera,
              -- lo que escribe de una compra en Amazon, y los estados
              array['AMAZON', 'AMZN', 'NAMZN', 'MKTP', 'MKTPL', 'MKTPLACE', 'MARKETPLACE', 'US', 'COM', 'BILL', 'RETAIL', 'RETA', 'NPAYMENTS',
                    'SEATTLE', 'WA'] as amazon,
              '|AL|AK|AZ|AR|CA|CO|CT|DE|FL|GA|HI|ID|IL|IN|IA|KS|KY|LA|ME|MD|MA|MI|MN|MS|MO|MT|NE|NV|NH|NJ|NM|NY|NC|ND|OH|OK|OR|PA|RI|SC|SD|TN|TX|UT'
              '|VT|VA|WA|WV|WI|WY|DC|PR|' as estados,
              -- las cadenas: «|como se escribe entero, pegado=la marca|»
              '|HOMEDEPOT=HOMEDEPOT|LOWES=LOWES|LOWESHOMECENTERS=LOWES|LOWESHOMECENTER=LOWES|LOWESHOMEIMPROVEMENT=LOWES|ACEHARDWARE=ACEHARDWARE'
              '|HARBORFREIGHT=HARBORFREIGHT|HARBORFREIGHTTOOLS=HARBORFREIGHT|NORTHERNTOOL=NORTHERNTOOL|NORTHERNTOOLEQUIP=NORTHERNTOOL'
              '|NORTHERNTOOLEQUIPMENT=NORTHERNTOOL|CITYELECTRIC=CITYELECTRIC|CITYELECTRICSUPPLY=CITYELECTRIC|GRAYBAR=GRAYBAR'
              '|GRAYBARELECTRIC=GRAYBAR|FERGUSON=FERGUSON|FERGUSONENT=FERGUSON|FERGUSONENTERPRISES=FERGUSON|GRAINGER=GRAINGER|WWGRAINGER=GRAINGER'
              '|WESCO=WESCO|WESCODIST=WESCO|WESCODISTRIBUTION=WESCO|REXEL=REXEL|REXELUSA=REXEL|HDSUPPLY=HDSUPPLY|ULINE=ULINE'
              '|ULINESHIPSUPPLIES=ULINE|SUNBELT=SUNBELT|SUNBELTRENTALS=SUNBELT|UNITEDRENTALS=UNITEDRENTALS|SHERWINWILLIAMS=SHERWINWILLIAMS'
              '|WALMART=WALMART|WALMARTSUPERCENTER=WALMART|WMSUPERCENTER=WALMART|SAMSCLUB=SAMSCLUB|COSTCO=COSTCO|COSTCOWHSE=COSTCO'
              '|COSTCOWHOLESALE=COSTCO|TARGET=TARGET|TARGETT=TARGET|PUBLIX=PUBLIX|PUBLIXSUPERMAR=PUBLIX|PUBLIXSUPERMARKET=PUBLIX'
              '|PUBLIXSUPERMARKETS=PUBLIX|WINNDIXIE=WINNDIXIE|DOLLARGENERAL=DOLLARGENERAL|DOLLARTREE=DOLLARTREE|FAMILYDOLLAR=FAMILYDOLLAR'
              '|OFFICEDEPOT=OFFICEDEPOT|STAPLES=STAPLES|WALGREEN=WALGREENS|WALGREENS=WALGREENS|CVS=CVS|CVSPHARMACY=CVS|WAWA=WAWA|RACETRAC=RACETRAC'
              '|RACETRACPETROLEUM=RACETRAC|CIRCLEK=CIRCLEK|7ELEVEN=7ELEVEN|SEVENELEVEN=7ELEVEN|SHELL=SHELL|SHELLOIL=SHELL|SHELLSERVICE=SHELL'
              '|SHELLSERVICESTATION=SHELL|SHELLGAS=SHELL|SHELLGASSTATION=SHELL|CHEVRON=CHEVRON|EXXON=EXXON|EXXONMOBIL=EXXON|MOBIL=MOBIL'
              '|SUNOCO=SUNOCO|MARATHON=MARATHON|MARATHONPETRO=MARATHON|MARATHONPETROLEUM=MARATHON|SPEEDWAY=SPEEDWAY|MURPHY=MURPHY|MURPHYUSA=MURPHY'
              '|MURPHYEXPRESS=MURPHY|CITGO=CITGO|VALERO=VALERO|BP=BP|MCDONALDS=MCDONALDS|BURGERKING=BURGERKING|WENDYS=WENDYS|CHICKFILA=CHICKFILA'
              '|SUBWAY=SUBWAY|STARBUCKS=STARBUCKS|DUNKIN=DUNKIN|DUNKINDONUTS=DUNKIN|TACOBELL=TACOBELL|CHIPOTLE=CHIPOTLE|POLLOTROPICAL=POLLOTROPICAL'
              '|AUTOZONE=AUTOZONE|OREILLY=OREILLY|OREILLYAUTOPARTS=OREILLY|ADVANCEAUTO=ADVANCEAUTO|ADVANCEAUTOPARTS=ADVANCEAUTO|NAPAAUTOPARTS=NAPA'
              '|NAPA=NAPA|AMAZON=AMAZON|AMAZONMARKETPLACE=AMAZON|AMAZONMKTPL=AMAZON|AMAZONMKTPLACE=AMAZON|WORLDELECTRIC=WORLDELECTRIC'
              '|WORLDELECTRICSUPPLY=WORLDELECTRIC|84LUMBER=84LUMBER|FASTENAL=FASTENAL|BESTBUY=BESTBUY|PEPBOYS=PEPBOYS|' as cadena,
              -- las ciudades de Florida, las que son también un apellido o una palabra de negocio (solo detrás de un número), las de otros
              -- estados con el suyo, y cómo abrevia el banco las palabras de una ciudad
              '|ALACHUA|ALFORD|ALLENTOWN|ALTAMONTE SPRINGS|ALTHA|ALTOONA|ALVA|ANNA MARIA|APALACHICOLA|APOLLO BEACH|APOPKA|ARCADIA|ARCHER|ASTATULA'
              '|ATLANTIC BEACH|ATLANTIS|AUBURNDALE|AVENTURA|AVON PARK|AZALEA PARK|BABSON PARK|BAL HARBOUR|BALDWIN|BARTOW|BAY HARBOR ISLANDS'
              '|BAYONET POINT|BAYSHORE GARDENS|BEACON SQUARE|BELLE GLADE|BELLE ISLE|BELLEAIR|BELLEAIR BEACH|BELLEAIR BLUFFS|BELLEAIR SHORE'
              '|BELLEVIEW|BELLVIEW|BEVERLY BEACH|BEVERLY HILLS|BIG PINE KEY|BISCAYNE PARK|BITHLO|BLOOMINGDALE|BLOUNTSTOWN|BOCA RATON|BOKEELIA'
              '|BONIFAY|BONITA|BONITA SPRINGS|BOWLING GREEN|BOYNTON BEACH|BRADENTON|BRADENTON BEACH|BRANDON|BRANFORD|BRINY BREEZES|BRONSON|BROOKER'
              '|BROOKSVILLE|BUCKHEAD RIDGE|BUENAVENTURA LAKES|BUNNELL|BUSHNELL|CALLAHAN|CALLAWAY|CAMPBELLTON|CANTONMENT|CAPE CANAVERAL|CAPE CORAL'
              '|CAPTIVA|CARRABELLE|CARROLLWOOD|CARYVILLE|CASSELBERRY|CEDAR KEY|CENTER HILL|CHAMPIONS GATE|CHAMPIONSGATE|CHATTAHOOCHEE|CHIEFLAND'
              '|CHIPLEY|CHOKOLOSKEE|CHULUOTA|CINCO BAYOU|CITRA|CITRUS PARK|CITRUS SPRINGS|CLARCONA|CLEARWATER|CLERMONT|CLEWISTON|CLOUD LAKE|COCOA'
              '|COCOA BEACH|COCONUT CREEK|COOPER CITY|CORAL GABLES|CORAL SPRINGS|COTTONDALE|CRAWFORDVILLE|CRESCENT CITY|CRESTVIEW|CROSS CITY'
              '|CRYSTAL BEACH|CRYSTAL RIVER|CUTLER BAY|DADE CITY|DANIA BEACH|DAVENPORT|DAVIE|DAYTONA BEACH|DAYTONA BEACH SHORES|DE LEON SPRINGS'
              '|DEBARY|DEERFIELD BEACH|DEFUNIAK SPRINGS|DELAND|DELEON SPRINGS|DELRAY BEACH|DELTONA|DESTIN|DOCTORS PHILLIPS|DORAL|DUNEDIN|DUNNELLON'
              '|EAGLE LAKE|EATONVILLE|EBRO|EDGEWATER|EGYPT LAKE|EL PORTAL|ELFERS|ELLENTON|ENGLEWOOD|ENSLEY|ESTERO|EUSTIS|EVERGLADES CITY'
              '|FANNING SPRINGS|FELLSMERE|FERN PARK|FERNANDINA BEACH|FERRY PASS|FISHER ISLAND|FLAGLER BEACH|FLEMING ISLAND|FLORIDA CITY'
              '|FORT LAUDERDALE|FORT MCCOY|FORT MEADE|FORT MYERS|FORT MYERS BEACH|FORT PIERCE|FORT WALTON BEACH|FORT WHITE|FOUNTAINEBLEAU|FREEPORT'
              '|FROSTPROOF|FRUIT COVE|FRUITLAND PARK|FRUITVILLE|GAINESVILLE|GIBSONTON|GLEN RIDGE|GLEN SAINT MARY|GOLDEN BEACH|GOLDENROD|GOTHA'
              '|GRACEVILLE|GRAND RIDGE|GREATER CARROLLWOOD|GREEN COVE SPRINGS|GREENACRES|GREENSBORO|GREENVILLE|GRETNA|GROVELAND|GULF BREEZE'
              '|GULF STREAM|GULFPORT|HAINES CITY|HALLANDALE|HALLANDALE BEACH|HASTINGS|HAVERHILL|HERNANDO|HERNANDO BEACH|HIALEAH|HIALEAH GARDENS'
              '|HIGH SPRINGS|HIGHLAND BEACH|HIGHLAND PARK|HILLCREST HEIGHTS|HILLIARD|HILLSBORO BEACH|HOBE SOUND|HOLDEN HEIGHTS|HOLLY HILL|HOLLYWOOD'
              '|HOLMES BEACH|HOMESTEAD|HOMOSASSA|HOMOSASSA SPRINGS|HORSESHOE BEACH|HOWEY IN THE HILLS|HUNTERS CREEK|HYPOLUXO|IMMOKALEE|INDIALANTIC'
              '|INDIAN CREEK|INDIAN HARBOUR BEACH|INDIAN RIVER SHORES|INDIAN ROCKS BEACH|INDIAN SHORES|INDIANTOWN|INGLIS|INTERCESSION CITY'
              '|INTERLACHEN|INVERNESS|ISLAMORADA|IVES ESTATES|JACKSONVILLE|JACKSONVILLE BEACH|JACOB CITY|JENSEN BEACH|JUNO BEACH|JUPITER'
              '|JUPITER INLET COLONY|JUPITER ISLAND|KATHLEEN|KENDALL|KENNETH CITY|KEY BISCAYNE|KEY COLONY BEACH|KEY LARGO|KEY WEST|KEYSTONE HEIGHTS'
              '|KISSIMMEE|LA CROSSE|LABELLE|LACOOCHEE|LADY LAKE|LAKE ALFRED|LAKE BUENA VISTA|LAKE BUTLER|LAKE CITY|LAKE CLARKE SHORES|LAKE HAMILTON'
              '|LAKE HELEN|LAKE MAGDALENE|LAKE MARY|LAKE PANASOFFKEE|LAKE PARK|LAKE PLACID|LAKE WALES|LAKE WORTH|LAKE WORTH BEACH|LAKELAND'
              '|LAKEWOOD RANCH|LANARK VILLAGE|LAND O LAKES|LANTANA|LARGO|LAUDERDALE BY THE SEA|LAUDERDALE LAKES|LAUDERHILL|LAUREL HILL|LAWTEY'
              '|LAZY LAKE|LECANTO|LEESBURG|LEHIGH ACRES|LELY|LIGHTHOUSE POINT|LITHIA|LIVE OAK|LONGBOAT KEY|LONGWOOD|LORIDA|LOUGHMAN|LOXAHATCHEE'
              '|LOXAHATCHEE GROVES|LUTZ|LYNN HAVEN|MACCLENNY|MADEIRA BEACH|MAITLAND|MALABAR|MANALAPAN|MANGONIA PARK|MARCO ISLAND|MARGATE|MARIANNA'
              '|MARINELAND|MARY ESTHER|MASCOTTE|MCINTOSH|MEDLEY|MELBOURNE|MELBOURNE BEACH|MELBOURNE VILLAGE|MEXICO BEACH|MIAMI|MIAMI BEACH'
              '|MIAMI GARDENS|MIAMI LAKES|MIAMI SHORES|MIAMI SPRINGS|MICANOPY|MIDDLEBURG|MILTON|MIMS|MINNEOLA|MIRAMAR|MIRAMAR BEACH|MOLINO'
              '|MONTICELLO|MONTVERDE|MOORE HAVEN|MOUNT DORA|MOUNT PLYMOUTH|MURDOCK|NALCREST|NAPLES|NARCOOSSEE|NAVARRE|NEPTUNE BEACH|NEW PORT RICHEY'
              '|NEW SMYRNA BEACH|NEWBERRY|NICEVILLE|NOBLETON|NOCATEE|NOKOMIS|NORTH BAY VILLAGE|NORTH FORT MYERS|NORTH LAUDERDALE|NORTH MIAMI'
              '|NORTH MIAMI BEACH|NORTH PALM BEACH|NORTH PORT|NORTH REDINGTON BEACH|OAK HILL|OAKLAND|OAKLAND PARK|OAKLEAF PLANTATION|OCALA'
              '|OCEAN BREEZE|OCEAN RIDGE|OCHOPEE|OCKLAWAHA|OCOEE|ODESSA|OKAHUMPKA|OKEECHOBEE|OLDSMAR|OLUSTEE|ONECO|OPA LOCKA|ORANGE CITY'
              '|ORANGE PARK|ORANGE SPRINGS|ORLANDO|ORMOND BEACH|ORMOND BY THE SEA|OSTEEN|OTTER CREEK|OVIEDO|PAHOKEE|PAISLEY|PALATKA|PALM BAY'
              '|PALM BEACH|PALM BEACH GARDENS|PALM BEACH SHORES|PALM CITY|PALM COAST|PALM HARBOR|PALM RIVER|PALM SHORES|PALM SPRINGS|PALMETTO'
              '|PALMETTO BAY|PANACEA|PANAMA CITY|PANAMA CITY BEACH|PARKLAND|PARRISH|PATRICK AFB|PAXTON|PEMBROKE PARK|PEMBROKE PINES|PENNEY FARMS'
              '|PENSACOLA|PERRY|PINE HILLS|PINE ISLAND|PINECREST|PINELAND|PINELLAS PARK|PINETTA|PLACIDA|PLANT CITY|PLANTATION|PLANTATION KEY'
              '|POINCIANA|POLK CITY|POMONA PARK|POMPANO BEACH|PONCE DE LEON|PONCE INLET|PONTE VEDRA|PONTE VEDRA BEACH|PORT CHARLOTTE|PORT ORANGE'
              '|PORT RICHEY|PORT SAINT JOE|PORT SAINT LUCIE|PORT SALERNO|POTTSBURG|PUNTA GORDA|PUTNAM HALL|QUINCY|RAIFORD|REDDICK|REDINGTON BEACH'
              '|REDINGTON SHORES|RIDGE MANOR|RIVERVIEW|RIVIERA BEACH|ROCKLEDGE|ROSEMARY BEACH|ROTONDA WEST|ROYAL PALM|ROYAL PALM BEACH|RUSKIN'
              '|SAFETY HARBOR|SAINT AUGUSTINE|SAINT AUGUSTINE BEACH|SAINT CLOUD|SAINT JAMES CITY|SAINT JOHNS|SAINT LEO|SAINT LUCIE VILLAGE'
              '|SAINT MARKS|SAINT PETE|SAINT PETE BEACH|SAINT PETERSBURG|SAN ANTONIO|SAN MATEO|SANFORD|SANIBEL|SANTA ROSA BEACH|SARASOTA'
              '|SARASOTA SPRINGS|SATELLITE BEACH|SATSUMA|SEA RANCH LAKES|SEBASTIAN|SEBRING|SEFFNER|SEMINOLE|SEWALLS POINT|SHADY HILLS|SHALIMAR'
              '|SILVER SPRINGS|SILVER SPRINGS SHORES|SNEADS|SOPCHOPPY|SORRENTO|SOUTH BAY|SOUTH DAYTONA|SOUTH MIAMI|SOUTH PALM BEACH|SOUTH PASADENA'
              '|SOUTHWEST RANCHES|SPARR|SPRING HILL|STARKE|STUART|SUGARLOAF KEY|SUMMERFIELD|SUMMERLAND KEY|SUMTERVILLE|SUN CITY|SUN CITY CENTER'
              '|SUNNY ISLES|SUNNY ISLES BEACH|SUNRISE|SUNSET BEACH|SWEETWATER|SWITZERLAND|TALLAHASSEE|TAMARAC|TAMIAMI|TAMPA|TARPON SPRINGS|TAVARES'
              '|TAVERNIER|TELOGIA|TEMPLE TERRACE|TEQUESTA|TERRA CEIA|THE VILLAGES|THONOTOSASSA|TIERRA VERDE|TITUSVILLE|TOWN N COUNTRY'
              '|TREASURE ISLAND|TRENTON|TRILBY|UMATILLA|UNIVERSITY PARK|VALPARAISO|VALRICO|VAMO|VENICE|VERO BEACH|VIRGINIA GARDENS|WABASSO'
              '|WAKULLA SPRINGS|WALNUT HILL|WARRINGTON|WATERSOUND|WAUCHULA|WAUSAU|WEEKI WACHEE|WEIRSDALE|WEKIWA SPRINGS|WELAKA|WELLINGTON'
              '|WESLEY CHAPEL|WEST MELBOURNE|WEST MIAMI|WEST PALM BEACH|WEST PARK|WESTCHASE|WESTCHESTER|WESTLAKE|WESTON|WESTVILLE|WESTWOOD LAKES'
              '|WEWAHITCHKA|WHITE SPRINGS|WILDWOOD|WILLISTON|WILTON MANORS|WIMAUMA|WINDERMERE|WINTER BEACH|WINTER GARDEN|WINTER HAVEN|WINTER PARK'
              '|WINTER SPRINGS|WORTHINGTON SPRINGS|YALAHA|YANKEETOWN|YBOR CITY|YULEE|ZELLWOOD|ZEPHYRHILLS|ZOLFO SPRINGS|' as fl,
              '|BALM|BRENT|BRISTOL|CELEBRATION|CENTURY|COLEMAN|CONWAY|CORTEZ|DOVER|DUNDEE|EASTPOINT|EDGEWOOD|ESTO|FOREST CITY|GENEVA|GOLDEN GATE'
              '|GOLF|GRANT|GREENWOOD|HAMPTON|HAVANA|HAWTHORNE|HOLIDAY|HOLT|HUDSON|JASPER|JAY|JENNINGS|KEYSTONE|LAKESIDE|LAYTON|LEE|MADISON|MALONE'
              '|MANGO|MARATHON|MAYO|MIDWAY|MULBERRY|NOMA|OLD TOWN|ONA|ORCHID|OSPREY|OXFORD|PACE|PARKER|PIERSON|PLYMOUTH|PRINCETON|REUNION|RIO'
              '|SEVILLE|SPRINGFIELD|SURFSIDE|SYDNEY|TAFT|TANGERINE|TRINITY|VENUS|VERNON|WALDO|WEBSTER|WHITE CITY|' as fl_num,
              '|AL AUBURN|AL BIRMINGHAM|AL DAPHNE|AL DOTHAN|AL FOLEY|AL GULF SHORES|AL HUNTSVILLE|AL MOBILE|AL MONTGOMERY|AL ORANGE BEACH'
              '|AL TUSCALOOSA|AR BENTONVILLE|AR LITTLE ROCK|AZ PHOENIX|AZ TEMPE|CA LOS ANGELES|CA MOUNTAIN VIEW|CA SACRAMENTO|CA SAN DIEGO'
              '|CA SAN FRANCISCO|CA SAN JOSE|CO DENVER|DC WASHINGTON|GA ALBANY|GA ALPHARETTA|GA ATHENS|GA ATLANTA|GA AUGUSTA|GA BRUNSWICK'
              '|GA COLUMBUS|GA DECATUR|GA DULUTH|GA KENNESAW|GA KINGSLAND|GA LAWRENCEVILLE|GA MACON|GA MARIETTA|GA NORCROSS|GA ROSWELL'
              '|GA SAINT MARYS|GA SANDY SPRINGS|GA SAVANNAH|GA SMYRNA|GA THOMASVILLE|GA TIFTON|GA VALDOSTA|GA WAYCROSS|IL CHICAGO|IL LAKE FOREST'
              '|IN INDIANAPOLIS|KY LOUISVILLE|LA BATON ROUGE|LA LAFAYETTE|LA NEW ORLEANS|LA SHREVEPORT|MA BOSTON|MD BALTIMORE|MI DETROIT'
              '|MN MINNEAPOLIS|MO KANSAS CITY|MO SAINT LOUIS|MS BILOXI|MS GULFPORT|MS JACKSON|NC ASHEVILLE|NC CARY|NC CHARLOTTE|NC DURHAM'
              '|NC FAYETTEVILLE|NC GREENSBORO|NC MOORESVILLE|NC RALEIGH|NC WILKESBORO|NC WILMINGTON|NC WINSTON SALEM|NJ NEWARK|NV LAS VEGAS'
              '|NY BROOKLYN|NY NEW YORK|OH CINCINNATI|OH CLEVELAND|OH COLUMBUS|OR PORTLAND|PA PHILADELPHIA|PA PITTSBURGH|SC CHARLESTON|SC COLUMBIA'
              '|SC FORT MILL|SC GREENVILLE|SC HILTON HEAD|SC MYRTLE BEACH|SC NORTH CHARLESTON|SC ROCK HILL|SC SPARTANBURG|TN CHATTANOOGA'
              '|TN FRANKLIN|TN GOODLETTSVILLE|TN KNOXVILLE|TN MEMPHIS|TN NASHVILLE|TX AUSTIN|TX DALLAS|TX EL PASO|TX FORT WORTH|TX HOUSTON'
              '|TX IRVING|TX PLANO|TX SAN ANTONIO|UT SALT LAKE CITY|VA NORFOLK|VA RESTON|VA RICHMOND|VA VIRGINIA BEACH|WA BELLEVUE|WA ISSAQUAH'
              '|WA SEATTLE|WA TACOMA|WI MILWAUKEE|WI PLEASANT PRAIRIE|' as otras,
              '|ST=SAINT|FT=FORT|PT=PORT|N=NORTH|S=SOUTH|E=EAST|W=WEST|MT=MOUNT|BCH=BEACH|SPGS=SPRINGS|HTS=HEIGHTS|GDNS=GARDENS|PK=PARK|' as abrev,
              -- las que llevan muchos comercios: no son el nombre de ninguno
              array['SUPPLY', 'SUPPLIES', 'STORE', 'STORES', 'SHOP', 'SHOPS', 'MARKET', 'MART', 'DEPOT', 'HOME', 'CENTER', 'CENTRE', 'WAREHOUSE',
                    'OUTLET', 'WHOLESALE', 'DISCOUNT', 'DOLLAR', 'CLUB', 'PLAZA', 'MALL', 'EXPRESS', 'STATION', 'SUPER', 'SUPERMARKET', 'GROCERY',
                    'GROCERIES', 'PHARMACY', 'OFFICE', 'ONLINE', 'SERVICE', 'SERVICES', 'GROUP', 'SALES', 'TRADING', 'DISTRIBUTORS', 'DISTRIBUTION',
                    'ENTERPRISES', 'SOLUTIONS', 'PRODUCTS', 'INDUSTRIAL', 'INDUSTRIES', 'CONSTRUCTION', 'CONTRACTOR', 'CONTRACTORS', 'BUILDER',
                    'BUILDERS', 'BUILDING', 'IMPROVEMENT', 'EQUIPMENT', 'RENTAL', 'RENTALS', 'RENT', 'LEASING', 'REPAIR', 'INSTALLATION', 'DELIVERY',
                    'SHIPPING', 'STORAGE', 'TIENDA', 'TIENDAS', 'MERCADO', 'SUPERMERCADO', 'FERRETERIA', 'ALMACEN', 'BODEGA', 'DEPOSITO', 'CASA',
                    'CENTRO', 'FARMACIA', 'OFICINA', 'TALLER', 'DISTRIBUIDORA', 'COMERCIAL', 'SERVICIO', 'SERVICIOS', 'CONSTRUCCION', 'ALQUILER',
                    'RENTA', 'EQUIPO', 'EQUIPOS', 'ENVIO', 'FLETE', 'MATERIAL', 'MATERIALS', 'MATERIALES', 'HARDWARE', 'LUMBER', 'WOOD', 'PLUMBING',
                    'ELECTRIC', 'ELECTRICAL', 'ELECTRICA', 'ELECTRICO', 'ELECTRICOS', 'ELECTRICIDAD', 'ELECTRONICS', 'LIGHTING', 'LIGHTS', 'LAMPS',
                    'PAINT', 'PAINTS', 'PAINTING', 'TOOL', 'TOOLS', 'PARTS', 'TILE', 'TILES', 'FLOOR', 'FLOORS', 'FLOORING', 'CARPET', 'STONE',
                    'MARBLE', 'GRANITE', 'CABINET', 'CABINETS', 'KITCHEN', 'KITCHENS', 'BATH', 'DOOR', 'DOORS', 'WINDOW', 'WINDOWS', 'GLASS', 'ROOF',
                    'ROOFING', 'CONCRETE', 'CEMENT', 'BLOCK', 'SAND', 'STEEL', 'METAL', 'METALS', 'IRON', 'FENCE', 'POOL', 'POOLS', 'LAWN', 'GARDEN',
                    'NURSERY', 'LANDSCAPE', 'LANDSCAPING', 'APPLIANCE', 'APPLIANCES', 'FURNITURE', 'DRYWALL', 'INSULATION', 'CABLE', 'CABLES',
                    'FASTENERS', 'SCREWS', 'AIR', 'COOLING', 'HEATING', 'WASTE', 'DUMPSTER', 'CLEANING', 'PERMIT', 'PERMITS', 'PINTURA', 'PINTURAS',
                    'MADERA', 'MADERAS', 'PLOMERIA', 'HERRAMIENTA', 'HERRAMIENTAS', 'AZULEJO', 'AZULEJOS', 'LOSA', 'LOSAS', 'PISO', 'PISOS',
                    'CEMENTO', 'CONCRETO', 'ARENA', 'BLOQUES', 'PUERTAS', 'VENTANAS', 'COCINA', 'COCINAS', 'BANO', 'BANOS', 'LUCES', 'LAMPARAS',
                    'TORNILLOS', 'SUMINISTROS', 'LIMPIEZA', 'BASURA', 'PERMISO', 'PERMISOS', 'PIEZAS', 'REPUESTOS', 'AUTO', 'CAR', 'TRUCK', 'TRUCKS',
                    'TIRE', 'TIRES', 'WASH', 'PARKING', 'TOLL', 'TOLLS', 'TOWING', 'GAS', 'GASOLINE', 'FUEL', 'FUELS', 'DIESEL', 'OIL', 'PETROLEUM',
                    'FOOD', 'FOODS', 'RESTAURANT', 'CAFE', 'COFFEE', 'BAKERY', 'DELI', 'BAR', 'PIZZA', 'GRILL', 'BURGER', 'BURGERS', 'TACO', 'TACOS',
                    'CHICKEN', 'LUNCH', 'DINNER', 'BREAKFAST', 'LIQUOR', 'WATER', 'ICE', 'HOTEL', 'MOTEL', 'INN', 'LAUNDRY', 'INSURANCE', 'PHONE',
                    'WIRELESS', 'INTERNET', 'PRINTING', 'GASOLINA', 'GASOLINERA', 'COMBUSTIBLE', 'ACEITE', 'LLANTAS', 'GOMAS', 'LAVADO', 'PEAJE',
                    'PEAJES', 'PARQUEO', 'ESTACIONAMIENTO', 'CAMION', 'COMIDA', 'COMIDAS', 'ALMUERZO', 'DESAYUNO', 'CENA', 'RESTAURANTE', 'CAFETERIA',
                    'PANADERIA', 'CARNICERIA', 'AGUA', 'HIELO', 'SEGURO', 'TELEFONO', 'PAYMENT', 'PURCHASE', 'CARD', 'DEBIT', 'CREDIT', 'COMPRA',
                    'COMPRAS', 'GASTO', 'GASTOS', 'PAGO', 'PAGOS', 'TARJETA', 'MAS', 'USA', 'AMERICA', 'AMERICAN', 'NATIONAL', 'INTERNATIONAL',
                    'GLOBAL', 'GENERAL', 'FLORIDA', 'CITY', 'COUNTY', 'SIN', 'DECIR', 'NOMBRE', 'PROVEEDOR', 'VARIOS', 'OTRO', 'OTROS', 'PARA', 'CON',
                    'DEL', 'LOS', 'LAS', 'POR', 'UNA', 'FOTO', 'RECIBO'] as comun),
     -- EL PROVEEDOR (np): entero: el nombre pegado (de una cadena, su marca), propio: si lleva una palabra propia
     np as materialized (
       select x.proveedor, coalesce(m.marca, a.junto) as entero,
              (m.marca is not null
               or exists (select 1 from unnest(a.w) u(w)
                           where length(u.w) >= 3 and translate(u.w, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = '' and u.w <> all (l.comun))) as propio
         from (select distinct proveedor from quienes where proveedor is not null) x
        cross join listas l
        cross join lateral (
               select array_agg(u.w order by u.i) as w, coalesce(string_agg(u.w, '' order by u.i), '') as junto
                 from unnest(string_to_array(regexp_replace(btrim(regexp_replace(upper(translate(x.proveedor, 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')),
                                                                                 '[^A-Z0-9]+', ' ', 'g')),
                                                            '\m([A-Z]{3,}) S\M', '\1S', 'g'), ' ')) with ordinality as u(w, i)
                where u.w <> '' and u.w <> all (l.relleno)) a
        cross join lateral (select nullif(split_part(split_part(l.cadena, '|' || a.junto || '=', 2), '|', 1), '') as marca offset 0) m),
     -- EL BANCO, 1 (b1): su texto sin los signos y, de cada palabra (w), dónde acaba (f). «LOWE S» es LOWES
     b1 as materialized (
       select x.desc_norm, x.v0, j.w, j.f, cardinality(j.w) as n
         from (select t.desc_norm,
                      translate(replace(upper(translate(btrim(translate(t.desc_norm, '?+|=~#*', '       ')), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')) || ' ',
                                        ' ' || chr(38) || ' ', ' + '), chr(38), ' ') as v0
                 from (select distinct desc_norm from quienes) t offset 0) x
        cross join lateral (
               select array_agg(z.w order by z.i) as w, array_agg(z.f order by z.i) as f
                 from (select min(c.i) as i, string_agg(c.w, '' order by c.i) as w, max(c.f) as f
                         from (select g.i, g.w, g.f, first_value(g.w) over (partition by g.g order by g.i) as cab,
                                      first_value(g.i) over (partition by g.g order by g.i) as cab_i, g.g
                                 from (select u.i, case when u.w = '+' then 'AND' else u.w end as w, u.f,
                                              count(*) filter (where u.w <> 'S') over (order by u.i) as g
                                         from (select s.w, s.i, (sum(length(s.w) + 1) over (order by s.i))::int - 1 as f
                                                 from unnest(string_to_array(x.v0, ' ')) with ordinality as s(w, i)) u
                                        where u.w <> '') g) c
                        group by case when c.w = 'S' and c.g > 0 and length(c.cab) >= 3 and translate(c.cab, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = ''
                                      then c.cab_i else c.i end) z) j
        where j.w is not null),
     -- 2 (b2): lo de DELANTE, palabra a palabra, solo lo que se conoce. s: dónde empieza el nombre, menos: los signos que el banco
     -- escribió delante y aquí ya no están, otro: va delante la forma de pago de otro banco, pre: ya salió una de esas palabras
     b2 as (
       select b.desc_norm, b.w, b.n, 1 as s, 0 as menos, false as otro, false as pre from b1 b
       union all
       select b.desc_norm, b.w, b.n, b.s + case p.paso when 'pc' then 2 when 'fecha' then 2 when 'fecha y año' then 3 else 1 end,
              b.menos + case when p.paso = 'pc' then 2 when p.paso = 'delante' and b.w[b.s] = any (l.proc) then 1 else 0 end,
              b.otro or (p.paso = 'delante' and not (b.w[b.s] = any (l.proc) or b.w[b.s] = any (l.cartera))),
              b.pre or p.paso in ('delante', 'pc')
         from b2 b
        cross join listas l
        cross join lateral (select b.w[b.s] as x, b.w[b.s + 1] as sig, case when b.s > 1 then b.w[b.s - 1] end as ant,
                                   translate(b.w[b.s], '0123456789', '') = '' as num, translate(b.w[b.s + 1], '0123456789', '') = '' as sig_num offset 0) v
        cross join lateral (
               select case when v.x = any (l.delante) then 'delante'
                           when v.x = 'THE' then 'una'
                           when (v.x = 'CARD' and (v.ant in ('DEBIT', 'VISA') or v.sig = 'PURCHASE')) or (v.x = 'ON' and v.ant = 'AUTHORIZED')
                                or (v.x = 'PAYMENT' and v.ant = 'RECURRING') or (v.x = 'WITH' and v.sig = 'PIN') then 'una'
                           when v.x = 'PC' and length(v.sig) >= 3 and v.sig_num and b.s + 1 < b.n then 'pc'
                           when v.num and (b.pre or v.sig = any (l.delante)) and length(v.x) >= 4 then 'una'
                           when v.num and b.pre and length(v.x) <= 2 and length(v.sig) <= 2 and v.sig_num and b.s + 1 < b.n
                           then case when b.s + 2 < b.n and b.w[b.s + 2] between '23' and '39' and length(b.w[b.s + 2]) = 2
                                          and translate(b.w[b.s + 2], '0123456789', '') = '' then 'fecha y año' else 'fecha' end
                           when left(v.x, 1) = 'X' and ltrim(v.x, 'X') <> '' and translate(ltrim(v.x, 'X'), '0123456789', '') = '' then 'una' end as paso
               offset 0) p
        where b.s < b.n and p.paso is not null),
     -- 3 (b3): lo de DETRÁS, desde el final. q: el estado (detrás de él, solo números, referencias y los cuatro últimos de la tarjeta).
     -- c: la primera palabra de su ciudad, la más larga que se conozca justo delante (a la primera le puede venir un número pegado)
     b3 as materialized (
       select b.*, a.v0, a.f, qq.q, ci.c
         from (select distinct on (x.desc_norm) x.* from b2 x order by x.desc_norm, x.s desc) b
         join b1 a on a.desc_norm = b.desc_norm
        cross join listas l
        cross join lateral (select coalesce(max(i), 0) as q from generate_series(b.s + 1, b.n) i where position('|' || b.w[i] || '|' in l.estados) > 0) q0
        cross join lateral (
               select case when exists (
                             select 1 from generate_series(q0.q + 1, b.n) i cross join lateral (select b.w[i] as x) v
                              where not (translate(v.x, '0123456789', '') = '' or (v.x in ('US', 'USA') and i = b.n)
                                         or (v.x = 'CARD' and i < b.n and translate(b.w[i + 1], '0123456789', '') = '')
                                         or ltrim(v.x, 'X') = '' or (left(v.x, 1) = 'X' and translate(ltrim(v.x, 'X'), '0123456789', '') = '')
                                         or (length(v.x) >= 5 and translate(left(v.x, 1), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = ''
                                             and translate(substr(v.x, 4), '0123456789', '') = '' and translate(v.x, '0123456789', '') <> v.x)))
                           then 0 else q0.q end as q offset 0) qq
         left join lateral (
               select qq.q - j as c
                 from generate_series(1, least(4, qq.q - b.s - 1)) j
                -- (z: con las abreviaturas del banco escritas enteras, y: como las escribe)
                cross join lateral (
                       select string_agg(coalesce(nullif(split_part(split_part(l.abrev, '|' || v.x || '=', 2), '|', 1), ''), v.x), ' ' order by v.i) as z,
                              string_agg(v.x, ' ' order by v.i) as y
                         from (select i, case when i = qq.q - j then ltrim(b.w[i], '0123456789') else b.w[i] end as x
                                 from generate_series(qq.q - j, qq.q - 1) i) v) p
                where ltrim(b.w[qq.q - j], '0123456789') <> '' and translate(p.z, '0123456789', '') = p.z
                  and case when b.w[qq.q] = 'FL'
                           then position('|' || p.z || '|' in l.fl) > 0
                                or ((translate(left(b.w[qq.q - j], 1), '0123456789', '') = '' or translate(b.w[qq.q - j - 1], '0123456789', '') = '')
                                    and position('|' || p.z || '|' in l.fl_num) > 0)
                                or (length(p.y) = 13 and position('|' || p.z in l.fl) > 0)   -- (la que el banco cortó a trece letras)
                           else position('|' || b.w[qq.q] || ' ' || p.z || '|' in l.otras) > 0
                                or (length(p.y) = 13 and position('|' || b.w[qq.q] || ' ' || p.z in l.otras) > 0) end
                order by j desc
                limit 1) ci on true),
     -- 4 (b4): e: dónde acaba el nombre. Sin un estado que se reconozca (est nulo), lo de detrás es del nombre: de ahí solo se quitan
     -- los números. tras: lo de detrás que se reconoció, por su orden. num: detrás del nombre va un número. ult: su última palabra
     b4 as materialized (
       select b.*, e2.e, u.ult,
              case when u.pegado <> '' then array[u.pegado] else '{}'::text[] end || b.w[e2.e + 1:e1.e]
              || case when b.c is not null
                      then case when d.dig <> '' then array[d.dig] else '{}'::text[] end
                           || array[ltrim(b.w[b.c], '0123456789') || array_to_string(b.w[b.c + 1:b.q - 1], '')] else '{}'::text[] end
              || case when e1.est is not null then array[e1.est] else '{}'::text[] end as tras,
              (d.dig <> '' or e2.e < e1.e or u.pegado <> '') as num
         from b3 b
        cross join lateral (select coalesce(left(b.w[b.c], length(b.w[b.c]) - length(ltrim(b.w[b.c], '0123456789'))), '') as dig offset 0) d
        cross join lateral (
               select case when b.c is not null or (b.q > b.s and (b.w[b.q] = 'FL' or translate(b.w[b.q - 1], '0123456789', '') = '')) then b.w[b.q] end as est
               offset 0) e0
        cross join lateral (select e0.est, case when b.c is not null then b.c - 1 when e0.est is not null then b.q - 1 else b.n end as e offset 0) e1
        -- (los números entre el nombre y la ciudad: el de la tienda, el teléfono, la referencia, la fecha)
        cross join lateral (
               select coalesce(max(i), b.s) as e
                 from generate_series(b.s + 1, e1.e) i cross join lateral (select b.w[i] as x) v
                where not (translate(v.x, '0123456789', '') = ''
                           or (length(v.x) >= 3 and translate(left(v.x, 1), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = ''
                               and translate(substr(v.x, 2), '0123456789', '') = '' and i - 1 > b.s and translate(b.w[i - 1], '0123456789', '') = '')
                           or (length(v.x) - length(ltrim(v.x, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')) between 1 and 3 and length(v.x) >= 8
                               and translate(ltrim(v.x, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'), '0123456789', '') = ''))) e2
        -- (y el que va pegado a la última palabra, de tres cifras o más: «ZZMART0042»)
        cross join lateral (
               select case when r.si then r.x else b.w[e2.e] end as ult, case when r.si then substr(b.w[e2.e], length(r.x) + 1) else '' end as pegado
                 from (select v.x, length(b.w[e2.e]) - length(v.x) >= 3 and length(v.x) >= 3
                                   and translate(v.x, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = '' as si
                         from (select rtrim(b.w[e2.e], '0123456789') as x offset 0) v offset 0) r offset 0) u),
     -- 5 (nb): EL NOMBRE, entero, y si se sabe cómo acaba. entero: las formas en que puede ser igual al proveedor (el nombre solo, o con
     -- lo de detrás que se reconoció, por su orden y con o sin su número). propio: si lleva una palabra propia o es una cadena
     nb as materialized (
       select b.desc_norm, x.propio,
              (select array_agg(distinct y.n)
                 from generate_series(0, cardinality(x.tras)) k
                cross join lateral (
                       select x.base || coalesce(string_agg(t.w, '' order by t.i), '') as con, x.base || coalesce(string_agg(rtrim(t.w, '0123456789'), '' order by t.i), '') as sin
                         from unnest(x.tras[1:k]) with ordinality as t(w, i)) z
                cross join lateral (values (z.con), (z.sin)) y(n)) as entero
         from b4 b
        cross join listas l
        -- AMAZON se lee aparte: detrás de su nombre, solo lo que el banco escribe de una compra suya
        cross join lateral (
               select b.w[b.s] in ('AMAZON', 'AMZN') as es,
                      not exists (select 1 from generate_series(b.s + 1, b.n) i cross join lateral (select b.w[i] as x) v
                                   where not (v.x = any (l.amazon) or translate(v.x, '0123456789', '') = ''
                                              or (length(v.x) >= 7 and translate(v.x, '0123456789', '') <> v.x))) as bien offset 0) az
        cross join lateral (
               select array_agg(v.x order by v.i) as r
                 from (select i, case when i = b.e then b.ult else b.w[i] end as x from generate_series(b.s, b.e) i) v
                where v.x <> all (l.relleno)) r
        -- ¿una CADENA? Entera, con «STORE» o su número pegado de una letra detrás, o «de» la ciudad que sigue. No, si acaba en una unión
        cross join lateral (
               select case when b.ult = any (l.unen) and not (b.ult = 'OF' and b.c is not null) then null
                           else coalesce(nullif(split_part(split_part(l.cadena, '|' || array_to_string(r.r, '') || '=', 2), '|', 1), ''),
                                         case when cardinality(r.r) > 1
                                                   and (r.r[cardinality(r.r)] = 'STORE'
                                                        or (length(r.r[cardinality(r.r)]) >= 4
                                                            and translate(left(r.r[cardinality(r.r)], 1), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = ''
                                                            and translate(substr(r.r[cardinality(r.r)], 2), '0123456789', '') = ''))
                                              then nullif(split_part(split_part(l.cadena, '|' || array_to_string(r.r[1:cardinality(r.r) - 1], '') || '=', 2), '|', 1), '') end)
                      end as marca offset 0) m
        -- EL CORTE DEL BANCO: escribe el nombre en veinte letras justas y le pega la ciudad («… THE HOME DEPO» + «OCALA FL»). Donde cayó, lo
        -- de la izquierda (iz) tiene que ser, exacto, el nombre de una cadena al que le faltan como mucho dos letras (o la cadena y «OF»
        -- con el comienzo de esa ciudad), y lo de la derecha (de) una ciudad conocida con su estado. Y sin un procesador de tarjetas
        -- delante (menos cuenta sus signos): una cadena no cobra con el de otro. Todo lo demás que venga cortado se pregunta
         left join lateral (
               select k.marca, z.de
                 from generate_series(19, 20) j
                cross join lateral (
                       select coalesce(string_agg(case when v.f <= j then case when v.x = 'OF' then '>' when v.x = any (l.relleno) then '' else v.x end
                                                       when v.k < j then left(v.x, j - v.k) end, '' order by v.i), '') as iz,
                              coalesce(string_agg(coalesce(nullif(split_part(split_part(l.abrev, '|' || v.d || '=', 2), '|', 1), ''), v.d), ' ' order by v.i), '') as de
                         from (select p.i, p.x, p.f, p.f - length(p.x) as k,
                                      case when p.f <= j then null when p.f - length(p.x) >= j then p.x else substr(p.x, j - (p.f - length(p.x)) + 1) end as d
                                 from (select i, b.f[i] as f, case when i = b.e then b.ult when i = b.c then ltrim(b.w[i], '0123456789') else b.w[i] end as x
                                         from generate_series(b.s, b.q - 1) i) p) v offset 0) z
                cross join lateral (
                       select case when position('>' in z.iz) > 0
                                   then (select nullif(split_part(split_part(l.cadena, '|' || split_part(z.iz, '>', 1) || '=', 2), '|', 1), '')
                                           from (select coalesce(nullif(split_part(split_part(l.abrev, '|' || split_part(z.iz, '>', 2) || '=', 2), '|', 1), ''),
                                                                 split_part(z.iz, '>', 2)) as x) o
                                          where split_part(z.iz, '>', 3) = '' and left(replace(z.de, ' ', ''), length(o.x)) = o.x)
                                   when length(z.iz) >= 8 and position('|' || z.iz in l.cadena) > 0
                                        and substr(b.v0, j, 1) <> ' ' and substr(b.v0, j + 1, 1) <> ' '
                                   then (select split_part(t.n, '=', 2) from unnest(string_to_array(l.cadena, '|')) as t(n)
                                          where left(split_part(t.n, '=', 1), length(z.iz)) = z.iz and length(split_part(t.n, '=', 1)) - length(z.iz) <= 2
                                          order by length(split_part(t.n, '=', 1)) limit 1) end as marca offset 0) k
                where b.q > b.s and b.menos = 0 and j < length(b.v0) and j > b.f[b.s] - length(case when b.s = b.e then b.ult else b.w[b.s] end) and j < b.f[b.q]
                  and z.de <> '' and translate(z.de, '0123456789', '') = z.de
                  and case when b.w[b.q] = 'FL' then position('|' || z.de || '|' in l.fl) > 0 or position('|' || z.de || '|' in l.fl_num) > 0
                           else position('|' || b.w[b.q] || ' ' || z.de || '|' in l.otras) > 0 end
                  and k.marca is not null
                order by j desc
                limit 1) co on m.marca is null
        -- ¿SE SABE CÓMO ACABA? No, si acaba en una unión, o justo donde el banco corta y detrás no va un número. Entonces no casa con nada
        cross join lateral (
               select (select case when i = b.e then b.ult else b.w[i] end from (
                         select coalesce(max(i), b.s) as i from generate_series(b.s + 1, b.e) i
                          cross join lateral (select case when i = b.e then b.ult else b.w[i] end as x) v
                          where not (v.x = any (l.relleno) and v.x <> all (l.unen))) i) = any (l.unen)
                      or (not b.num and ((not b.otro and b.f[b.e] between 19 - least(b.menos, 3) and 20)
                                         or (b.e = b.n and b.f[b.e] >= 19 - least(b.menos, 3)))) as mas offset 0) a
        cross join lateral (
               select case when az.es then 'AMAZON' else coalesce(m.marca, co.marca, array_to_string(r.r, '')) end as base,
                      case when az.es then '{}'::text[] when m.marca is null and co.marca is not null then array[co.de, b.w[b.q]] else b.tras end as tras,
                      (az.es or m.marca is not null or co.marca is not null
                       or exists (select 1 from unnest(r.r) u(w)
                                   where length(u.w) >= 3 and translate(u.w, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = '' and u.w <> all (l.comun))) as propio
               offset 0) x
        where case when az.es then az.bien else cardinality(r.r) > 0 and (m.marca is not null or co.marca is not null or not a.mas) end),
     -- FIN DE LOS NOMBRES
     -- ========== ¿ES UNA COMPRA, Y DE QUÉ DÍA? (como fn_bandeja_no_compra y fn_bandeja_dia_compra, de c17-bandeja.sql de hoy) ==========
     -- no_compra: qué es ese cargo si NO es una compra, por lo que escribe el banco y el tipo que manda (nulo: es una compra). compra: el
     -- día de la compra, si el banco lo da: el que manda aparte, o el «MM/DD» que escribe, si cae en los diez días de antes
     del as materialized (
       select x.mov, coalesce(n.que, (select case when c.c->>'emisor' = 'interes' then 'intereses'
                                                  when c.c->>'emisor' is not null or c.c ? 'comision' then 'un cargo del banco'
                                                  when c.c->>'clase' = 'cheque' and not a.com then 'un cheque'
                                                  when c.c->>'clase' = 'cajero' then 'un retiro de efectivo'
                                                  when c.c->>'clase' in ('zelle_a', 'zelle_de') then 'un envío de dinero'
                                                  when c.c->>'clase' = 'transferencia' then 'una transferencia o el pago de una tarjeta'
                                                  when c.c->>'clase' = 'nomina' then 'un pago de nómina' end
                                        from (select public.fn_bandeja_contraparte(x.desc_norm, x.memo, x.monto, x.tipo_banco, x.cheque) as c offset 0) c)) as no_compra,
              case when x.mov_ftx is not null then x.mov_ftx
                   when d.d <= extract(day from (make_date(d.a, d.m, 1) + interval '1 month' - interval '1 day'))
                   then case when make_date(d.a, d.m, d.d) between x.mov_fecha - 10 and x.mov_fecha then make_date(d.a, d.m, d.d) end end as compra
         from (select distinct o.mov, o.desc_norm, o.memo, o.monto, o.tipo_banco, o.cheque, o.mov_fecha, o.mov_ftx, o.descripcion from cuyos o) x
        cross join lateral (
               select v.t, v.tip, v.t ~ ' (POS|PURCHASE|CHECKCARD|CHECK CARD|DEBIT CARD) ' as com
                 from (select ' ' || btrim(regexp_replace(upper(concat_ws(' ', x.desc_norm, x.memo)), '[^[:alnum:]]+', ' ', 'g')) || ' ' as t,
                              upper(btrim(coalesce(x.tipo_banco, ''))) as tip offset 0) v offset 0) a
        cross join lateral (
               select case
                 when a.t ~ ' ZELLE ' then 'un Zelle'
                 when a.t ~ ' VENMO ' then 'un pago por Venmo'
                 when a.t ~ ' (CASH APP|CASHAPP) ' then 'un pago por Cash App'
                 when a.t ~ ' (APPLE CASH|WESTERN UNION|MONEYGRAM|REMITLY|XOOM) ' then 'un envío de dinero'
                 when a.tip = 'CHECK' or ltrim(coalesce(x.cheque, ''), '0 ') ~ '^[0-9]+$'
                      or a.t ~ '(^ (CHECK|CHK|CHEQUE) ([0-9]| ?$|NO |NUMBER |PAID )| (CASHIERS|CASHIER S|CERTIFIED|OFFICIAL) CHECK )' then 'un cheque'
                 when a.tip in ('FEE', 'SRVCHG')
                      or a.t ~ ' (LATE|ANNUAL|MEMBERSHIP|PLAN|TRANSACTION|SERVICE|MONTHLY|MAINTENANCE|OVERDRAFT|WIRE|TRANSFER|ADVANCE|ITEM|NSF|ATM|PAYMENT|INTEREST) (FEE|FEES|CHARGE|CHARGES|CHARGED) '
                      or a.t ~ ' (NSF|OVERDRAFT|FINANCE CHARGE) '
                 then case when a.t ~ ' (INTEREST|FINANCE) (CHARGE|CHARGES|CHARGED) ' then 'intereses' else 'un cargo del banco' end
                 when a.t ~ ' (WIRE (TRANSFER|OUT|TRF|TRSF|XFER|PAYMENT|TYPE|DEBIT|REF)|(DOMESTIC|INTERNATIONAL|INTL|OUTGOING|OUTBOUND|ONLINE|BOOK) WIRE|FEDWIRE|FEDNOW|RTP|REAL TIME (PAYMENT|PMT|TRANSFER)) '
                 then 'una transferencia'
                 when a.t ~ ' (IRS|USATAXPYMT|USATAX|EFTPS|TAXPYMT|TREAS|US TREASURY|(DEPT|DEPARTMENT) (OF )?REVENUE|DEPT REV|TAX (PAYMENT|PYMT|PMT|DEPOSIT|COLLECTOR)|(SALES|STATE|PAYROLL|PROPERTY|FRANCHISE|FEDERAL|INCOME|FL|FLA) TAX) '
                 then 'un pago de impuestos'
                 when a.t ~ ' (CASH ADVANCE|CASH ADV|QUASI CASH) ' then 'un adelanto de efectivo'
                 when a.t ~ ' (BALANCE TRANSFER|BAL TRANSFER|BAL TRF) ' then 'un saldo pasado de otra tarjeta'
                 when a.tip in ('ATM', 'CASH') or (not a.com and a.t ~ ' (ATM|WITHDRAWAL|WITHDRAW|WITHDRWL|WTHDRWL|WDRL|RETIRO) ') then 'un retiro de efectivo'
                 when a.tip = 'INT' then 'intereses'
                 when a.t ~ ' (INSTALLMENT|INSTALLMENTS|INSTALMENT|AFFIRM|KLARNA|AFTERPAY|SEZZLE|QUADPAY|SPLITIT|SUNBIT|WISETACK|PAY OVER TIME|PLAN IT|MY CHASE PLAN|PLAN PAYMENT|PLAN PMT|PAY IN 4) '
                 then 'una cuota de un plan de pagos'
                 when a.t ~ ' (LOAN|MORTGAGE|LINE OF CREDIT) (PAYMENT|PMT|PYMT) ' or public.fn_bandeja_prestamista(x.desc_norm) is not null then 'el pago de un préstamo'
                 when a.tip = 'XFER' then 'una transferencia' end as que offset 0) n
        cross join lateral (
               select v.r[1]::int as m, v.r[2]::int as d,
                      extract(year from x.mov_fecha)::int
                      - case when (v.r[1]::int, v.r[2]::int) > (extract(month from x.mov_fecha)::int, extract(day from x.mov_fecha)::int) then 1 else 0 end as a
                 from (select regexp_match(concat_ws(' ', x.memo, x.descripcion),
                                           '(?:^|[^0-9/])(0?[1-9]|1[0-2])/(0?[1-9]|[12][0-9]|3[01])(?:/(?:20)?[0-9]{2})?(?:[^0-9/]|$)') as r offset 0) v offset 0) d),
     -- de cada par, además, lo que difiere, si el banco nombra al proveedor de ese gasto, si es una compra y de qué día
     eb_dif as materialized (
       select m.*,
              (not m.partido and m.l_cuenta is distinct from m.cuenta) as d_cuenta,
              (not m.partido and m.l_obra is distinct from m.g_obra) as d_obra,
              (not m.partido and m.l_co is distinct from m.g_co) as d_co,
              coalesce(n1.propio and n2.propio and n1.entero = any (n2.entero), false) as nombra, d.no_compra, d.compra,
              (m.fecha > m.mov_fecha or coalesce(m.fecha > d.compra + 1, false)) as d_fecha
         from eb_marc m
         left join np n1 on n1.proveedor = m.proveedor
         left join nb n2 on n2.desc_norm = m.desc_norm
         left join del d on d.mov = m.mov),
     -- un gasto, un veredicto (el de su primer cargo, por fecha). El que cuadra además con un cargo PENDIENTE no se une ni se avisa
     -- aquí: lo suyo es la tarjeta de ese cargo (p_pregunta: alguno de esos cargos lo puede preguntar en su tarjeta, p_duda: alguno
     -- se parece a otro movimiento y falta contestar si es el mismo)
     eb as materialized (
       select c0.id, pp.pregunta as p_pregunta, pp.duda as p_duda,
              case when pp.n > 0 then 'cargo_pendiente'
                   when c0.n_cargos > 1 then 'dos_cargos'
                   when c0.n_gastos > 1 then 'dos_gastos'
                   when c0.partido then 'partido'
                   when c0.d_cuenta then 'otra_cuenta'
                   when c0.d_obra then 'otra_obra'
                   when c0.d_co then 'otro_co'
                   when c0.d_fecha then 'fecha_despues'
                   when c0.no_compra is not null then 'no_es_compra'
                   when not c0.nombra then 'sin_respaldo'
                   when not c0.mes_abierto then 'mes_cerrado'
                   when c0.conciliada then 'conciliada'
                   when not (select solo from cfg) then 'apagado'
                   else 'se_reconoce_solo' end as veredicto
         from eb_dif c0
        cross join lateral (select count(*) as n, coalesce(bool_or(y.elegible), false) as pregunta,
                                   coalesce(bool_or(y.sin_decir), false) as duda
                              from pend y
                             where y.monto = -c0.total and c0.fecha between y.desde and y.fecha + 3
                               and case when c0.dice_u4 then coalesce(c0.tarj = y.cuenta, false)
                                        when c0.metodo = 'credito' then y.tipo = 'pasivo'
                                        when c0.metodo in ('debito', 'zelle') then y.tipo = 'activo'
                                        else true end) pp
        where c0.rn = 1),
     -- los gastos que la primera pasada une a su cargo ya registrado (la regla de arriba): dejan de esperar antes de mirar los pendientes
     u as (
       select coalesce(array_agg(e.id), '{}'::bigint[]) as ids from eb e where e.veredicto = 'se_reconoce_solo'),
     -- LOS OTROS RECIBOS de esos montos que esperan un dato en la lista de los puentes (con foto o sin ella), tcta: la cuenta de la
     -- tarjeta que dice, si dice una dada de alta
     esperan as materialized (
       select r2.id, -round(r2.total, 2) as monto, coalesce(r2.fecha, public.fn_fecha_miami(r2.creado)) as fecha,
              (select t.cuenta from public.tarjetas t where t.ultimos4 = btrim(r2.ultimos4)) as tcta
         from (select distinct case when d2.documento_id ~ '^-?[0-9]{1,18}$' then d2.documento_id::bigint end as recibo
                 from public.puente_documentos d2
                where d2.tabla = 'recibos' and d2.estado in ('pendiente', 'espera', 'error')) d2
         join public.recibos r2 on r2.id = d2.recibo
        where r2.contabilizado_en is null and r2.estado is distinct from 'anulado'
          and r2.total is not null and -round(r2.total, 2) in (select c.monto from pend c)
          and coalesce(r2.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')),
     -- LO QUE YA ESTÁ EN EL LIBRO Y ESPERA SU CARGO, de las cuentas de esos cargos: lo que la puerta del banco mira antes de registrar
     -- nada. en_libro: una línea por el MISMO monto (no deja registrarlo: antes se casa). tienda: los recibos de esa misma tienda, o
     -- que se le parecen, con OTRO total (los pregunta)
     libres as materialized (
       select a.id as asiento_id, l.orden, l.cuenta, l.monto, a.numero,
              case when a.origen_tabla = 'recibos' and a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end as recibo,
              coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                            then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc
         from public.asiento_lineas l
         join public.asientos a on a.id = l.asiento_id
        where l.cuenta = any (array(select distinct s.mov_cuenta from suyos s)) and l.monto < 0
          and a.fecha_contable >= greatest((select min(least(s.mov_fecha, coalesce(s.mov_ftx, s.mov_fecha))) from suyos s) - 60, (select d from corte))
          and (a.origen_tabla = 'recibos' or l.monto = any (array(select distinct s.monto from suyos s)))
          and a.camino not in ('reverso', 'reverso_automatico') and a.tipo <> 'apertura' and not a.reversible
          and not exists (select 1 from public.asientos z where z.reversa_a = a.id and z.camino in ('reverso', 'reverso_automatico'))
          and not exists (select 1 from public.banco_casado_lineas cl where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)),
     puerta as materialized (
       select x.mov, eb1.recibo is not null as libro_recibo, eb1.fdoc as libro_fecha, eb1.obra as libro_obra, ti.n as tienda_n, ti.cuales as tienda
         from (select distinct on (s.mov) s.mov, s.mov_cuenta, s.monto, s.mov_fecha, s.mov_desde, s.desc_norm, s.propuesta from suyos s order by s.mov) x
         left join lateral (
               select b.recibo, b.fdoc, (select p5.nombre from public.recibos r5 join public.proyectos p5 on p5.id = btrim(r5.proyecto_id)
                                          where r5.id = b.recibo) as obra
                 from libres b
                where b.cuenta = x.mov_cuenta and b.monto = x.monto and b.fdoc between x.mov_desde and x.mov_fecha + 3
                order by (b.recibo is null), b.fdoc, b.numero
                limit 1) eb1 on true
        cross join lateral (
               select count(*) as n,
                      string_agg(case when z.i <= 3 then format('%s$%s del %s', coalesce('«' || left(z.proveedor, 40) || '», ', ''),
                                                                to_char(-z.monto, 'FM999,999,990.00'), to_char(z.fdoc, 'YYYY-MM-DD')) end, ', y ' order by z.i) as cuales
                 from (select b.monto, b.fdoc, nullif(btrim(rb.proveedor), '') as proveedor, row_number() over (order by b.fdoc, b.numero) as i
                         from libres b
                         join public.recibos rb on rb.id = b.recibo
                        where b.cuenta = x.mov_cuenta and b.monto <> x.monto and b.fdoc between x.mov_desde and x.mov_fecha + 3
                          -- (¿la misma tienda?, para la puerta del banco: el total se le parece, o una palabra de cuatro letras o más del
                          -- proveedor está en lo que escribe el banco, como fn_bandeja_misma_tienda)
                          and (abs(b.monto - x.monto) <= 0.12 * greatest(abs(b.monto), abs(x.monto))
                               or exists (select 1 from unnest(string_to_array(btrim(regexp_replace(upper(coalesce(rb.proveedor, '')), '[^[:alnum:]#' || chr(38) || ']+', ' ', 'g')), ' ')) as t(w)
                                           where length(t.w) >= 4 and t.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')
                                             and position(' ' || t.w || ' ' in ' ' || coalesce(x.desc_norm, '') || ' ') > 0))
                          -- (no, el que ya dijiste que no era de este cargo)
                          and not (coalesce(x.propuesta->'descartados', '[]'::jsonb) ? (b.asiento_id::text || ':' || b.orden))
                          -- (ni el que es de OTRO cargo que ya espera, por su mismo monto)
                          and not exists (select 1 from public.movimientos_banco o
                                           where o.cuenta = x.mov_cuenta and o.monto = b.monto and o.estado = 'pendiente' and o.id <> x.mov
                                             and (b.fdoc between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3
                                                                       else o.fecha - 7 end) and o.fecha + 3
                                                  or (o.cheque ~ '^[0-9]+$' and ltrim(o.cheque, '0') <> '' and b.fdoc between o.fecha - 60 and o.fecha + 3)))) z) ti),
     mira as materialized (
       select q.*,
              -- los que lo ESTORBAN: otro recibo de ese monto que espera, de los días de este cargo, que no es de una tarjeta de OTRA
              -- cuenta ni uno de sus propios gastos
              array(select e.id from esperan e
                     where e.monto = q.monto and e.fecha between q.mov_desde and q.mov_fecha + 3
                       and not coalesce(e.tcta <> q.mov_cuenta, false)
                       and not exists (select 1 from pares p3 where p3.mov = q.mov and p3.id = e.id)
                     order by e.id) as estorban,
              -- otro cargo de ese gasto YA REGISTRADO a mano y sin unir (el mismo monto, el gasto en su ventana, de la cuenta que dice)
              exists (select 1 from reg y
                       where y.monto = q.monto and q.fecha between y.desde and y.fecha + 3
                         and case when q.dice_u4 then coalesce(q.tarj = y.cuenta, false)
                                  when q.metodo = 'credito' then y.tipo = 'pasivo'
                                  when q.metodo in ('debito', 'zelle') then y.tipo = 'activo'
                                  else true end) as ya,
              jsonb_array_length(case when jsonb_typeof(q.propuesta->'opciones') = 'array' then q.propuesta->'opciones' else '[]'::jsonb end) > 0 as otras,
              coalesce(n1.propio and n2.propio and n1.entero = any (n2.entero), false) as nombra, d.no_compra, d.compra,
              pu.libro_recibo, pu.libro_fecha, pu.libro_obra, pu.tienda_n, pu.tienda,
              -- el mes del cargo ya está cerrado (o la apertura del libro, si el cargo cae en ella), y abre: el primer día del primer mes
              -- abierto posterior, que es la fecha que llevaría su registro
              exists (select 1 from public.periodos pe
                       where pe.tipo <> 'anio' and pe.estado is distinct from 'abierto' and q.mov_fecha between pe.desde and pe.hasta) as cerrado,
              (select min(pa.desde) from public.periodos pa
                where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > q.mov_fecha) as abre,
              exists (select 1 from public.conciliaciones cc
                       where cc.cuenta = q.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= q.mov_fecha) as conciliada
         from suyos q
         left join np n1 on n1.proveedor = q.proveedor
         left join nb n2 on n2.desc_norm = q.desc_norm
         left join del d on d.mov = q.mov
         left join puerta pu on pu.mov = q.mov),
     -- el porqué de cada par, en el orden de la regla: recibo_en_libro y dos_gastos, otro_recibo (lo único que cambia de una pasada a
     -- otra: se mira abajo, con los que ya se fueron) y los demás
     fin as materialized (
       select f.*,
              case when f.libro_fecha is not null then 'recibo_en_libro' when f.n_gastos > 1 then 'dos_gastos' end as por_antes,
              case when f.n_cargos > 1 then 'dos_cargos'
                   when f.ya then 'ya_registrado'
                   when f.tienda_n > 0 then 'otro_recibo_tienda'
                   when f.fecha > f.mov_fecha or f.fecha > f.compra + 1 then 'fecha_despues'
                   when f.no_compra is not null then 'no_es_compra'
                   when not f.nombra then 'sin_respaldo'
                   when not f.confirmada then 'regla_borrador'
                   when f.metodo = 'zelle' then 'zelle'
                   when f.otras then 'otras_opciones'
                   when f.cerrado then 'mes_cerrado'
                   when f.conciliada then 'conciliada'
                   when f.fue_dup then 'fue_duplicado' end as por_despues
         from mira f),
     -- un cargo, una fila. Y lo que la rutina mira antes de registrar: que no se haya deshecho antes
     por_cargo as materialized (
       select f.mov, f.mov_fecha, f.monto, f.descripcion, f.mov_cuenta, count(*) as gastos,
              (array_agg(f.id order by f.fecha, f.id))[1] as recibo1,
              (array_agg(f.por_antes order by f.fecha, f.id))[1] as por_antes,
              min(f.estorban) as estorban,   -- (la de su único gasto: con más de uno ya es «dos gastos»)
              (array_agg(f.por_despues order by f.fecha, f.id))[1] as por_despues,
              -- (lo que hace falta para decirlo como la tarjeta: lo de su primer gasto, y lo del cargo)
              (array_agg(f.fecha order by f.fecha, f.id))[1] as fecha1, (array_agg(f.proveedor order by f.fecha, f.id))[1] as proveedor1,
              (array_agg(f.nombra order by f.fecha, f.id))[1] as nombra, min(f.no_compra) as no_compra, min(f.compra) as compra,
              min(f.desc_norm) as desc_norm,
              bool_or(f.libro_recibo) as libro_recibo, min(f.libro_fecha) as libro_fecha, min(f.libro_obra) as libro_obra,
              min(f.tienda_n) as tienda_n, min(f.tienda) as tienda,
              string_agg(f.id::text, ', ' order by f.fecha, f.id) as recibos,
              string_agg(to_char(f.fecha, 'YYYY-MM-DD'), ', ' order by f.fecha, f.id) as fechas,
              -- (la obra y el CO, solo si la cuenta de ese gasto lleva obra: si no, el registro va sin ellos)
              string_agg(case when f.regla_obra = 'prohibida' then '(sin obra: su cuenta no la lleva)' else f.obra end, ' / '
                         order by f.fecha, f.id) as obras,
              string_agg(case when f.regla_obra = 'prohibida' then '-' else coalesce(f.co, '-') end, ' / ' order by f.fecha, f.id) as cos,
              bool_or(f.regla_obra <> 'prohibida' and f.co is not null) as con_co,
              (array_agg(f.regla_obra = 'prohibida' order by f.fecha, f.id))[1] as sin_obra, min(f.abre) as abre, bool_or(f.cerrado) as cerrado,
              string_agg(f.cuenta || ' ' || f.cuenta_nombre, ' / ' order by f.fecha, f.id) as cuentas,
              (exists (select 1 from public.bandeja_hechos h where h.movimiento_id = f.mov and h.deshecho_el is not null)
               or exists (select 1 from public.banco_casados bc where bc.movimiento_id = f.mov and bc.deshecho_el is not null)) as deshecho
         from fin f
        group by f.mov, f.mov_fecha, f.monto, f.descripcion, f.mov_cuenta),
     -- LAS PASADAS de la rutina, una tras otra. Los que pueden entrar solos (un solo gasto, sin ningún otro porqué, sin deshacer y con
     -- «entra solo» encendido) entran en la pasada en que ya no los estorba nadie: en la primera se van los gastos que se unen a su
     -- cargo ya registrado, en cada una, los gastos de los cargos que entraron en la anterior
     cand as (
       select c.mov, c.recibo1 as recibo, c.estorban
         from por_cargo c
        where c.gastos = 1 and c.por_antes is null and c.por_despues is null and not c.deshecho and (select solo from cfg)),
     pasadas as (
       select 0 as n, (select u.ids from u) as idos, '{}'::bigint[] as nuevos
       union all
       select p.n + 1, p.idos || x.nuevos, x.nuevos
         from pasadas p
        cross join lateral (select array_agg(c.recibo order by c.recibo) as nuevos
                              from cand c
                             where not (c.recibo = any (p.idos)) and c.estorban <@ p.idos) x
        where x.nuevos is not null and p.n < 500),
     clas as (
       select c.*,
              (select min(p.n) from pasadas p where c.recibo1 = any (p.nuevos)
                  and exists (select 1 from cand k where k.mov = c.mov)) as pasada,
              -- lo que dice la regla nada más pegar (antes de ninguna pasada), y lo que queda diciendo cuando ya no entra nada más
              case when c.gastos = 1 and c.por_antes is null and cardinality(c.estorban) = 0 and c.por_despues is null
                   then case when c.deshecho then 'deshecho' when not (select solo from cfg) then 'apagado' else 'unico' end
                   else coalesce(c.por_antes, case when cardinality(c.estorban) > 0 then 'otro_recibo' end, c.por_despues) end as al_pegar,
              -- los dos nombres, cuando no se puede asegurar que sean el mismo (la misma frase que la tarjeta): lo que dice el gasto y lo
              -- que escribe el banco
              case when c.proveedor1 is null then format('el gasto no dice en qué comercio fue, y el banco escribe «%s»', btrim(coalesce(c.descripcion, '')))
                   else format('el gasto dice «%s» y el banco escribe «%s», y no puedo asegurar que sea el mismo comercio',
                               left(c.proveedor1, 60), btrim(coalesce(c.descripcion, ''))) end as nombres,
              -- el botón que lleva su tarjeta: el de siempre, o el de un cargo cuyo registro ya se deshizo
              case when c.deshecho then '«Es ese gasto»' else '«Así es»' end as boton,
              -- cómo entra: con la obra, el CO y la cuenta de su gasto, o solo con la cuenta si esa cuenta no lleva obra
              case when c.sin_obra then 'entra a la cuenta de ese gasto, sin obra ni CO (esa cuenta no lleva obra), y queda enlazado a él'
                   else 'entra con la obra, el CO y la cuenta de ese gasto, y queda enlazado a él' end as como,
              case when c.gastos = 1 and c.por_antes is null and c.estorban <@ (select p.idos from pasadas p order by p.n desc limit 1)
                        and c.por_despues is null
                   then case when c.deshecho then 'deshecho' when not (select solo from cfg) then 'apagado' else 'unico' end
                   else coalesce(c.por_antes,
                                 case when not (c.estorban <@ (select p.idos from pasadas p order by p.n desc limit 1)) then 'otro_recibo' end,
                                 c.por_despues) end as al_final
         from por_cargo c),
     -- los gastos sin foto que esperan, por categoría: con la regla confirmada o no
     cats as (
       select g.cat, g.n, mc.categoria is not null as con_regla, mc.confirmado_el is not null as confirmada
         from (select lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g'))) as cat, count(*) as n
                 from public.recibos r
                 join public.puente_documentos d
                   on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
                where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
                group by 1) g
         left join public.mapeo_categoria_recibo mc on mc.categoria = g.cat),
     filas as (
       select 0 as orden, null::int as pas, null::date as f, null::uuid as mov, '0 resumen' as que, null::date as fecha_del_cargo, null::numeric as monto,
              null::text as dice_el_banco, null::text as cuenta_del_cargo, null::text as recibo_del_gasto, null::text as fecha_del_gasto,
              null::text as obra, null::text as co, null::text as cuenta_del_gasto,
              format('Con el arreglo pegado y con los datos de este momento, de %s del banco que %s exacto con un gasto de Operaciones sin foto: '
                     'ENTRAN SOLOS, EN TOTAL, %s por %s (%s por %s en la primera pasada de la Bandeja%s)%s, y NO ENTRAN SOLOS %s por %s (su tarjeta de la Bandeja y la fila de cada uno dicen por qué: se contestan de un toque o con una respuesta%s). '
                     'NO SON LOS ÚNICOS que pueden entrar solos: aparte de estos, siguen entrando como hoy los de una regla de comercio «que entre solo» y '
                     'los pagos a la cuadrilla, y esta consulta no los cuenta. %s'
                     'La tarea de la base pasa sola dos veces al día, y al abrir la Bandeja entran por tandas de pocos segundos. Si son muchos, los '
                     'que no alcancen a entrar en una pasada entran en las siguientes: puede hacer falta más de una para que entren todos. '
                     'Gastos sin foto que esperan: %s.%s%s Lo de «entra solo» está %s. '
                     'Marcas de la base: puentes %s, banco %s, Bandeja %s%s.',
                     case (select count(*) from clas) when 1 then '1 cargo pendiente' else (select count(*) from clas) || ' cargos pendientes' end,
                     case (select count(*) from clas) when 1 then 'cuadra' else 'cuadran' end,
                     (select count(*) from clas where pasada is not null),
                     '$' || to_char(coalesce((select sum(-monto) from clas where pasada is not null), 0), 'FM999,999,990.00'),
                     (select count(*) from clas where pasada = 1), '$' || to_char(coalesce((select sum(-monto) from clas where pasada = 1), 0), 'FM999,999,990.00'),
                     case when exists (select 1 from clas where pasada > 1)
                          then format(' y %s por %s en las pasadas siguientes', (select count(*) from clas where pasada > 1),
                                      '$' || to_char((select sum(-monto) from clas where pasada > 1), 'FM999,999,990.00')) else '' end,
                     case when (select count(*) from clas where pasada = 1) <> (select count(*) from clas where al_pegar = 'unico')
                          then format(' (ese total no es el número que da el arreglo en su última tabla: nada más pegar, la Bandeja cuenta %s como el caso '
                                      'sin dudas, y los demás de la primera pasada entran porque antes se une a su cargo ya registrado el gasto que los estorba)',
                                      (select count(*) from clas where al_pegar = 'unico')) else '' end,
                     (select count(*) from clas where pasada is null),
                     '$' || to_char(coalesce((select sum(-monto) from clas where pasada is null), 0), 'FM999,999,990.00'),
                     case (select count(*) from clas where al_final = 'recibo_en_libro')
                          when 0 then '' when 1 then ', menos 1, que antes necesita que toques «Casar otra vez»'
                          else format(', menos %s, que antes necesitan que toques «Casar otra vez»', (select count(*) from clas where al_final = 'recibo_en_libro')) end,
                     case (select count(*) from public.movimientos_banco mb where mb.estado = 'pendiente' and mb.monto < 0 and mb.propuesta is null)
                          when 0 then 'Todos los cargos pendientes están ya mirados por el banco. '
                          else format('OJO: el banco no ha mirado todavía %s de los cargos pendientes, y esos NO SALEN AQUÍ: «Casar otra vez» los mira, y alguno '
                                      'puede entrar solo después. Antes de fiarte de esta cuenta, toca «Casar otra vez» en la Bandeja y corre la consulta otra vez. ',
                                      (select count(*) from public.movimientos_banco mb where mb.estado = 'pendiente' and mb.monto < 0 and mb.propuesta is null)) end,
                     coalesce((select sum(n) from cats), 0),
                     coalesce((select ' Con la regla de su categoría SIN CONFIRMAR (sus cargos no entran solos): ' || string_agg(format('%s (%s)', cat, n), ', ' order by n desc, cat) || '.'
                                 from cats where con_regla and not confirmada), ''),
                     coalesce((select ' Sin regla para su categoría (no se proponen): ' || string_agg(format('%s (%s)', case when cat = '' then 'sin categoría' else cat end, n), ', ' order by n desc, cat) || '.'
                                 from cats where not con_regla), ''),
                     case when (select solo from cfg) then 'encendido'
                          when not (select general from cfg) then 'APAGADO: ninguno entraría solo'
                          else 'APAGADO para los gastos sin foto: ninguno entraría solo' end,
                     m.c3, m.c6, m.c17,
                     case when m.c3 = 2026120901 and m.c6 = 2026121801 and m.c17 = 2026121803 then ' (las de antes del arreglo: bien)'
                          when m.c3 = 2026122301 and m.c6 = 2026122301 and m.c17 = 2026122301
                          then ' (OJO: el arreglo YA está pegado, y lo que vale ahora es lo que dice la Bandeja)'
                          when m.c3 = 2026122301 and m.c6 = 2026122301 and m.c17 = 2026121803
                          then ' (OJO: está pegada la primera parte del arreglo y falta la segunda: pégala)'
                          else ' (OJO: no son las de antes del arreglo —2026120901, 2026121801 y 2026121803—: el arreglo no entraría así)' end) as por_que,
              null::text as para_revisar
         from marcas m
       union all
       select 1, c.pasada, c.mov_fecha, c.mov, '1 entra solo', c.mov_fecha, -c.monto, c.descripcion,
              c.mov_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = c.mov_cuenta), ''),
              c.recibos, c.fechas, c.obras, case when c.con_co then c.cos end, c.cuentas,
              -- (con muchos cargos, el tiempo de una pasada no alcanza para todos, y los que faltan entran en las siguientes: se dice)
              case when c.pasada = 1 then 'en la primera pasada de la Bandeja (si son muchos, en una de las siguientes): '
                   else format('en la pasada %s de la Bandeja, o en una posterior si son muchos (pasa sola dos veces al día, y cada vez que la abres): ',
                               c.pasada) end
              || case when cardinality(c.estorban) = 0 then ''
                      when c.pasada = 1 and cardinality(c.estorban) = 1
                      then 'hoy lo estorba otro gasto por ese monto, que antes queda unido a su cargo ya registrado, y entonces este '
                      when c.pasada = 1
                      then format('hoy lo estorban otros %s gastos por ese monto, que antes quedan unidos a sus cargos ya registrados, y entonces este ',
                                  cardinality(c.estorban))
                      when cardinality(c.estorban) = 1
                      then 'hoy lo estorba otro gasto por ese monto, que entra antes con su propio cargo, y entonces este '
                      else format('hoy lo estorban otros %s gastos por ese monto, que dejan de esperar antes (cada uno entra con su propio cargo, o queda '
                                  'unido al suyo, ya registrado), y entonces este ', cardinality(c.estorban)) end || c.como,
              format('movimiento %s · recibos %s · al pegar: %s · pasada %s', c.mov, c.recibos, c.al_pegar, c.pasada)
         from clas c where c.pasada is not null
       union all
       select 2, null, c.mov_fecha, c.mov,
              case when c.al_final = 'recibo_en_libro' then '2 no entra solo: antes, «Casar otra vez»' else '2 no entra solo: se contesta en su tarjeta' end, c.mov_fecha, -c.monto, c.descripcion,
              c.mov_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = c.mov_cuenta), ''),
              c.recibos, c.fechas, c.obras, case when c.con_co then c.cos end, c.cuentas,
              case c.al_final
                when 'deshecho' then 'ya deshiciste su registro una vez, y lo deshecho no entra solo otra vez'
                when 'apagado' then case when (select general from cfg) then 'entraría solo, pero lo de «entra solo» está apagado para los gastos sin foto'
                                         else 'entraría solo, pero lo de «entra solo» está apagado' end
                when 'recibo_en_libro'
                then case when c.libro_recibo then 'hay un recibo con su foto por este mismo monto (del ' || to_char(c.libro_fecha, 'YYYY-MM-DD') || coalesce(', ' || c.libro_obra, '')
                                                   || ') que ya está en el libro y espera su cargo: puede ser este'
                          else 'ya hay algo en el libro por este mismo monto (del ' || to_char(c.libro_fecha, 'YYYY-MM-DD') || ') que espera su cargo del banco: puede ser este' end
                     || '. Su tarjeta no lo registra: antes hay que tocar «Casar otra vez», arriba de la Bandeja. Si es de este cargo, queda casado. Si puede ser de varios, la tarjeta pregunta de cuál'
                when 'dos_gastos' then 'hay más de un gasto por ese monto, y la tarjeta pregunta cuál es'
                when 'otro_recibo' then 'hay además otro recibo o gasto por ese monto que sigue esperando: la tarjeta no lo registra de un toque, pide el porqué'
                when 'dos_cargos' then 'ese gasto cuadra con dos cargos del banco, y la tarjeta pregunta si es este'
                when 'ya_registrado' then 'ese gasto cuadra también con otro cargo que ya registraste a mano: la tarjeta pregunta cuál de los dos es su compra'
                when 'otro_recibo_tienda'
                then case when c.tienda_n = 1 then 'hay otro recibo que puede ser de esa tienda' else format('hay %s recibos que pueden ser de esa tienda', c.tienda_n) end
                     || ' esperando su cargo, con otro total (' || c.tienda || case when c.tienda_n > 3 then ', y más' else '' end
                     || '): si este cargo es de ese recibo, se corrige su total en la app, y si es este gasto, se toca ' || c.boton
                when 'fecha_despues' then case when c.fecha1 > c.compra then format('el gasto tiene fecha del %s y el banco dice que la compra fue el %s', c.fecha1, c.compra)
                                               else format('el gasto tiene fecha del %s y el cargo es del %s, de antes', c.fecha1, c.mov_fecha) end
                when 'no_es_compra' then format('el banco dice que esto es %s, no una compra: si así se pagó ese gasto, ', c.no_compra)
                                         || case when public.fn_bandeja_prestamista(c.desc_norm) is not null then 'la tarjeta pide el porqué' else 'se toca ' || c.boton end
                when 'sin_respaldo' then c.nombres || ': si es la misma compra, se toca ' || c.boton
                when 'regla_borrador' then 'la regla de su categoría está sin confirmar'
                when 'zelle' then 'es un Zelle'
                when 'otras_opciones' then 'el banco también lo ve como otra cosa (el pago a un proveedor, en «Más opciones» de su tarjeta): si es este gasto, la tarjeta pide el porqué'
                when 'mes_cerrado' then 'el cargo es de un mes que ya está cerrado: su registro llevaría otra fecha'
                                        || coalesce(', la del ' || to_char(c.abre, 'YYYY-MM-DD') || ' (el primer día abierto)', '') || ', y por eso se pregunta'
                when 'conciliada' then 'el cargo cae dentro de una conciliación ya confirmada'
                when 'fue_duplicado' then 'este cargo se parecía a otro y dijiste que no era el mismo: por eso se pregunta'
                else 'se pregunta' end
              -- (y lo demás que la tarjeta también dice, o que hay que saber antes de contestarla)
              || coalesce(' (además, ' || nullif(concat_ws(', y ',
                   case when c.gastos = 1 and not c.nombra and c.al_final not in ('sin_respaldo', 'recibo_en_libro') then c.nombres end,
                   case when c.gastos = 1 and c.no_compra is not null and c.al_final in ('dos_cargos', 'ya_registrado')
                        then format('el banco dice que es %s, no una compra', c.no_compra) end,
                   case when c.al_final not in ('no_es_compra', 'recibo_en_libro', 'otro_recibo', 'otras_opciones') and public.fn_bandeja_prestamista(c.desc_norm) is not null
                        then 'como el banco nombra a un prestamista, la tarjeta pide el porqué' end,
                   case when c.cerrado and c.al_final not in ('mes_cerrado', 'recibo_en_libro')
                        then 'el cargo es de un mes que ya está cerrado: su registro llevaría otra fecha' || coalesce(', la del ' || to_char(c.abre, 'YYYY-MM-DD'), '') end), '') || ')', ''),
              format('movimiento %s · recibos %s · al pegar: %s · queda: %s', c.mov, c.recibos, c.al_pegar, c.al_final)
         from clas c where c.pasada is null)
select x.que, x.fecha_del_cargo, x.monto, x.dice_el_banco, x.cuenta_del_cargo, x.recibo_del_gasto, x.fecha_del_gasto, x.obra, x.co,
       x.cuenta_del_gasto, x.por_que, x.para_revisar
  from filas x
 order by x.orden, x.pas, x.f, x.mov, x.recibo_del_gasto;
