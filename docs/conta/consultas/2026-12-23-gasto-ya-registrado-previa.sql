-- =====================================================================
-- Consulta previa (23-dic-2026) · LOS GASTOS QUE ANOTASTE EN OPERACIONES
-- SIN FOTO CUYO CARGO DEL BANCO YA ESTABA REGISTRADO A MANO: cuáles se
-- reconocerían solos y cuáles saldrían con su aviso, mirado ANTES de pegar
-- el arreglo del 23-dic (docs/conta/arreglos/
-- 2026-12-23-bandeja-gastos-y-depositos-1de2.sql y -2de2.sql).
--
-- SOLO LEE: no cambia nada y se puede correr las veces que haga falta, en
-- producción o en una copia. Se pega entera en el SQL Editor y se le da
-- Run. Es UNA sola sentencia (un select): no crea nada y no llama a nada
-- que escriba (solo a las tres marcas y a fn_fecha_miami, que solo leen y
-- ya están en la base de antes), y corre igual dentro de una transacción de
-- solo lectura.
--
-- CON QUÉ ROL. Con el del SQL Editor corre. Con otro puede no correr:
-- ninguna de las funciones que llama se puede ejecutar con cualquier rol,
-- y entonces da «permission denied for function fn_puente_version» y no
-- enseña nada (nunca ceros que engañen). Antes de correrla con una
-- herramienta de solo lectura, prueba con ella:
--   select public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version(),
--          public.fn_fecha_miami(now())
-- Si da «permission denied», la pega el dueño en el SQL Editor y pasa lo
-- que salga. Y con un rol que no vea todas las filas saldría de menos: la
-- fila «0 resumen» tiene que contar los gastos sin foto que se esperan.
--
-- PARA QUÉ. Hasta hoy, si registrabas a mano el cargo de una compra y
-- después alguien anotaba ese gasto en Operaciones sin foto, nada los
-- unía: el gasto esperaba su foto para siempre y, al subirla, entraba otra
-- vez al libro. Con el arreglo, la Bandeja reconoce que es la misma compra
-- y los une SIN TOCAR EL LIBRO (ni un asiento más): sola, si el gasto y el
-- registro dicen lo mismo, con su aviso, si algo difiere. Esta consulta
-- dice, con la base de ANTES, cuáles serían.
--
-- QUÉ ENSEÑA: una fila «0 resumen» con la cuenta, y una fila por cada PAR
-- (un gasto y un cargo ya registrado por su mismo monto, con la fecha del
-- gasto en los días de ese cargo y de la tarjeta o la cuenta que el gasto
-- dice): el gasto (su recibo, su fecha, su total, su proveedor, su obra, su
-- CO y su cuenta), el cargo (sus dos fechas: la del banco y la de la
-- compra, si el banco la trae, lo que dice el banco, su cuenta y el número
-- de su asiento), lo que difiere entre los dos, y el `veredicto`:
--   · se_reconoce_solo: dicen lo mismo, un solo cargo y un solo gasto, el
--     mes abierto y la cuenta sin conciliar: se unen solos en la primera
--     pasada de la Bandeja después de pegar el arreglo (o en las
--     siguientes, si son muchos).
--   · dos_cargos / dos_gastos: hay más de un cargo o más de un gasto.
--   · partido / otra_cuenta / otra_obra / otro_co: el registro está
--     repartido, o fue a otra cuenta, a otra obra o con otro CO.
--   · fecha_despues: el gasto está fechado después del cargo.
--   · mes_cerrado / conciliada: dicen lo mismo, pero el mes de ese registro
--     está cerrado o su cuenta conciliada: se une con un toque.
--   · apagado: se reconocería solo, pero «entra solo» está apagado.
--   · cargo_pendiente: ese gasto cuadra además con un cargo que sigue
--     pendiente: no se une ni sale en ningún aviso. Lo suyo es la tarjeta
--     de ese cargo, y la fila dice cómo está: si ya pregunta cuál es su
--     compra, si antes hay que contestar en ella si el cargo es el mismo
--     movimiento que otro que ya está (se le parece), o si el banco
--     explica ese cargo de otra forma y su tarjeta no pregunta por el
--     gasto.
-- Todos menos el primero y el último salen arriba de la Bandeja con su
-- aviso, que dice qué cambia y qué se puede hacer. La última columna
-- («para_revisar») lleva el recibo y el movimiento como los guarda la base.
--
-- ES LA MISMA REGLA que trae el arreglo (la de c17-bandeja.sql de hoy, con
-- la comparación que hace c3 entre el gasto y el registro, y lo que la
-- puerta del banco vuelve a mirar al unir: un solo cargo y un solo gasto),
-- escrita aquí sin nada nuevo. En el banco de pruebas, con datos inventados
-- (trece juegos de datos, 171 gastos, 25 uniones, y aparte quinientas a la
-- vez), lo que anunció como «se reconoce solo» fue exactamente lo que la
-- tarea de la base unió en su primera pasada después de pegar el arreglo,
-- par por par y sin un asiento más. Los avisos fueron los mismos que dice
-- la Bandeja ya pegada, y en las pasadas siguientes no se unió ninguno más.
--
-- LO QUE NO PUEDE VER: la puerta del banco al unir (lo comprueba todo otra
-- vez con el cargo y el gasto tomados: si algo cambió, no une y sale su
-- aviso), lo que llegue entre esta consulta y la pasada (otro gasto u otro
-- cargo por ese monto), el reloj de la rutina (con muchos, una pasada puede
-- no unirlos todos, y siguen en la siguiente) y la casilla propia de la
-- regla, que no existe antes del arreglo: nace ENCENDIDA, y así se cuenta
-- aquí (con el arreglo ya pegado, la consulta la lee como esté. Lo que no
-- puede leer entonces son los «son dos compras» que hayas contestado, que
-- el arreglo guarda en su tabla nueva: ahí lo que vale es la Bandeja).
-- =====================================================================
with marcas as (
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
       select mb.id, mb.cuenta, mb.fecha, mb.fecha_transaccion, mb.monto, mb.desc_norm, mb.descripcion, mb.propuesta, k.tipo,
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
       select m2.id, m2.cuenta, m2.fecha, m2.fecha_transaccion, m2.monto, m2.descripcion, m2.asiento_id, a2.numero, a2.fecha_contable, k2.tipo,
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
              c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.monto, c.descripcion, c.asiento_id, c.numero, c.fecha_contable,
              c.cuenta as mov_cuenta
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
     eb_dif as materialized (
       select m.*,
              (not m.partido and m.l_cuenta is distinct from m.cuenta) as d_cuenta,
              (not m.partido and m.l_obra is distinct from m.g_obra) as d_obra,
              (not m.partido and m.l_co is distinct from m.g_co) as d_co
         from eb_marc m),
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
                   when c0.fecha > c0.mov_fecha then 'fecha_despues'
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
     filas as (
       select 0 as orden, null::date as f, null::bigint as rec, null::date as mf, null::uuid as mov, '0 resumen' as que, null::text as veredicto,
              null::bigint as recibo_del_gasto, null::date as fecha_del_gasto, null::numeric as total, null::text as proveedor, null::text as obra,
              null::text as co, null::text as cuenta_del_gasto, null::date as fecha_del_cargo, null::date as fecha_de_la_compra,
              null::text as dice_el_banco, null::text as cuenta_del_cargo, null::text as asiento_del_registro, null::text as lo_que_difiere,
              format('Con el arreglo pegado y con los datos de este momento, de %s de Operaciones sin foto cuyo cargo ya estaba registrado a mano: '
                     'SE RECONOCEN SOLOS %s por %s (se unen en la primera pasada de la Bandeja, o en las siguientes si son muchos, sin tocar el libro), SALEN CON SU AVISO %s (arriba de '
                     'la Bandeja, cada uno dice qué cambia) y %s además con un cargo que sigue pendiente (no se %s ni %s en los avisos: lo suyo es la '
                     'tarjeta de ese cargo, y su fila dice cómo está). Lo de «entra solo» está %s. Se miran los cargos registrados desde el %s. '
                     'Marcas de la base: puentes %s, banco %s, Bandeja %s%s.',
                     case (select count(*) from eb) when 1 then '1 gasto' else (select count(*) from eb) || ' gastos' end,
                     (select count(*) from eb where veredicto = 'se_reconoce_solo'),
                     '$' || to_char(coalesce((select sum(x.total) from eb_dif x join eb e on e.id = x.id
                                               where x.rn = 1 and e.veredicto = 'se_reconoce_solo'), 0), 'FM999,999,990.00'),
                     (select count(*) from eb where veredicto not in ('se_reconoce_solo', 'cargo_pendiente')),
                     case (select count(*) from eb where veredicto = 'cargo_pendiente') when 1 then '1 cuadra'
                          else (select count(*) from eb where veredicto = 'cargo_pendiente') || ' cuadran' end,
                     case (select count(*) from eb where veredicto = 'cargo_pendiente') when 1 then 'une' else 'unen' end,
                     case (select count(*) from eb where veredicto = 'cargo_pendiente') when 1 then 'sale' else 'salen' end,
                     case when (select solo from cfg) then 'encendido'
                          when not (select general from cfg) then 'APAGADO: ninguno se reconocería solo'
                          else 'APAGADO para los gastos sin foto: ninguno se reconocería solo' end,
                     to_char((select d from corte), 'YYYY-MM-DD'), m.c3, m.c6, m.c17,
                     case when m.c3 = 2026120901 and m.c6 = 2026121801 and m.c17 = 2026121803 then ' (las de antes del arreglo: bien)'
                          when m.c3 = 2026122301 and m.c6 = 2026122301 and m.c17 = 2026122301
                          then ' (OJO: el arreglo YA está pegado, y lo que vale ahora es lo que dice la Bandeja)'
                          when m.c3 = 2026122301 and m.c6 = 2026122301 and m.c17 = 2026121803
                          then ' (OJO: está pegada la primera parte del arreglo y falta la segunda: pégala)'
                          else ' (OJO: no son las de antes del arreglo —2026120901, 2026121801 y 2026121803—: el arreglo no entraría así)' end) as que_pasa,
              null::text as para_revisar
         from marcas m
       union all
       select case e.veredicto when 'se_reconoce_solo' then 1 when 'cargo_pendiente' then 3 else 2 end, x.fecha, x.id, x.mov_fecha, x.mov,
              case e.veredicto when 'se_reconoce_solo' then '1 se reconoce solo' when 'cargo_pendiente' then '3 cuadra además con un cargo pendiente'
                               else '2 sale con su aviso' end,
              e.veredicto, x.id, x.fecha, x.total, x.proveedor, x.obra, x.co, x.cuenta || ' ' || x.cuenta_nombre, x.mov_fecha, x.mov_ftx, x.descripcion,
              x.mov_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = x.mov_cuenta), ''), x.numero::text,
              nullif(concat_ws(' · ',
                case when x.partido then 'el registro está repartido entre varias obras o cuentas (o no es por el total del gasto)' end,
                case when x.d_cuenta then format('el gasto es de «%s» y el registro fue a «%s»', x.cuenta || ' ' || x.cuenta_nombre,
                                                 coalesce(x.l_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = x.l_cuenta), ''), '(ninguna)')) end,
                case when x.d_obra then format('el gasto dice la obra %s y el registro %s', coalesce(x.obra, '(ninguna)'),
                                               coalesce('dice ' || coalesce((select pr.nombre from public.proyectos pr where pr.id = x.l_obra), x.l_obra), 'no tiene obra')) end,
                case when x.d_co then format('el gasto %s y el registro %s', coalesce('dice el CO «' || x.g_co || '»', 'no tiene CO'),
                                             coalesce('dice el CO «' || x.l_co || '»', 'no tiene CO')) end,
                case when x.fecha > x.mov_fecha then 'el gasto está fechado después del cargo' end,
                case when not x.mes_abierto then 'el mes de ese registro ya está cerrado' end,
                case when x.conciliada then 'la cuenta está conciliada hasta después de ese cargo' end,
                case when x.n_cargos > 1 then format('ese gasto cuadra con %s cargos ya registrados', x.n_cargos) end,
                case when x.n_gastos > 1 then format('ese cargo cuadra con %s gastos sin foto', x.n_gastos) end), ''),
              case e.veredicto
                when 'se_reconoce_solo' then 'dicen lo mismo' || case when x.regla_obra = 'prohibida' then ' (la cuenta de ese gasto no lleva obra: el registro va sin obra ni CO, y eso es lo mismo)' else '' end
                                             || ': la Bandeja los une sola en su primera pasada (si son muchos, en una de las siguientes), sin tocar el libro, y el gasto deja de esperar su foto (si después la subes, queda como comprobante)'
                when 'cargo_pendiente'
                then case when e.p_pregunta then 'ese gasto cuadra además con un cargo que sigue PENDIENTE en la Bandeja: se pregunta en la tarjeta de ese cargo cuál es su compra, no aquí'
                          when e.p_duda then 'ese gasto cuadra además con un cargo que sigue PENDIENTE en la Bandeja y que se parece a otro movimiento que ya está: primero hay que '
                                             'contestar en la tarjeta de ese cargo si es el mismo movimiento o es otro. Hasta entonces este gasto no se une ni se pregunta'
                          else 'ese gasto cuadra además con un cargo que sigue PENDIENTE en la Bandeja, y el banco explica ese cargo de otra forma: su tarjeta no '
                               'pregunta por este gasto, y mientras ese cargo siga pendiente el gasto no se une ni sale en ningún aviso' end
                when 'dos_cargos' then 'cuadra con más de un cargo ya registrado: su aviso pregunta cuál es'
                when 'dos_gastos' then 'hay otro gasto sin foto por ese monto que cuadra con el mismo cargo: su aviso pregunta si es este'
                when 'partido' then 'el gasto y el registro no dicen lo mismo: su aviso lo dice y ofrece corregir el registro con lo del gasto, o decir que son dos compras'
                when 'otra_cuenta' then 'el gasto y el registro no dicen lo mismo: su aviso lo dice y ofrece corregir el registro con lo del gasto, o decir que son dos compras'
                when 'otra_obra' then 'el gasto y el registro no dicen lo mismo: su aviso lo dice y deja elegir cuál vale (corregir el registro o cambiar el gasto), o decir que son dos compras'
                when 'otro_co' then 'el gasto y el registro no dicen lo mismo: su aviso lo dice y deja elegir cuál vale (corregir el registro o cambiar el gasto), o decir que son dos compras'
                when 'fecha_despues' then 'dicen lo mismo, pero el gasto tiene fecha posterior al cargo: su aviso pregunta si es este («Sí, es este» los une sin tocar el libro)'
                when 'mes_cerrado' then 'dicen lo mismo, pero el mes de ese registro ya está cerrado: no se une solo, y su aviso lo ofrece con un toque (unirlo no mueve el libro)'
                when 'conciliada' then 'dicen lo mismo, pero esa cuenta ya está conciliada: no se une solo, y su aviso lo ofrece con un toque (unirlo no mueve el libro)'
                when 'apagado' then case when (select general from cfg) then 'se reconocería solo, pero lo de «entra solo» está apagado para los gastos sin foto: sale su aviso, con «Sí, es este»'
                                         else 'se reconocería solo, pero lo de «entra solo» está apagado: sale su aviso, con «Sí, es este»' end
                else 'se pregunta' end,
              format('recibo %s · movimiento %s · %s%s', x.id, x.mov, e.veredicto,
                     case when e.veredicto = 'cargo_pendiente'
                          then case when e.p_pregunta then ' · se pregunta' when e.p_duda then ' · falta decir si es el mismo' else ' · el banco lo explica de otra forma' end
                          else '' end)
         from eb_dif x
         join eb e on e.id = x.id)
select x.que, x.veredicto, x.recibo_del_gasto, x.fecha_del_gasto, x.total, x.proveedor, x.obra, x.co, x.cuenta_del_gasto, x.fecha_del_cargo,
       x.fecha_de_la_compra, x.dice_el_banco, x.cuenta_del_cargo, x.asiento_del_registro, x.lo_que_difiere, x.que_pasa, x.para_revisar
  from filas x
 order by x.orden, x.f, x.rec, x.mf, x.mov;
