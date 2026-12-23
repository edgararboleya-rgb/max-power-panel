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
-- fn_bandeja_comercio y fn_bandeja_prestamista, que solo leen y ya están
-- en la base de antes), y corre igual dentro de una transacción de solo
-- lectura.
--
-- CON QUÉ ROL. Con el del SQL Editor corre. Con otro puede no correr:
-- ninguna de las funciones que llama se puede ejecutar con cualquier rol,
-- y entonces da «permission denied for function fn_puente_version» y no
-- enseña nada (nunca ceros que engañen). Antes de correrla con una
-- herramienta de solo lectura, prueba con ella:
--   select public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version(),
--          public.fn_fecha_miami(now()), public.fn_bandeja_comercio('X'), public.fn_bandeja_prestamista('X')
-- Si da «permission denied», la pega el dueño en el SQL Editor y pasa lo
-- que salga. Y con un rol que no vea todas las filas saldría de menos: la
-- fila «0 resumen» tiene que contar los gastos sin foto que se esperan.
--
-- PARA QUÉ. Con el arreglo, el cargo pendiente que cuadra EXACTO con un
-- gasto de Operaciones sin foto entra al libro con la obra, el CO y la
-- cuenta de ese gasto, y el caso sin dudas entra SOLO, en la pasada de la
-- Bandeja (al abrirla, o con la tarea de la base, que pasa sola dos veces
-- al día). Esta consulta dice, con la base de ANTES (los puentes de la marca
-- 2026120901, el banco de la 2026121801 y la Bandeja de la 2026121803),
-- qué cargos serían esos, para verlos antes de decidir.
--
-- QUÉ ENSEÑA, en una sola tabla:
--   · «0 resumen»: una fila con la cuenta (cuántos entran solos EN TOTAL y
--     por cuánto, cuántos de ellos en la primera pasada y cuántos en las
--     siguientes, y cuántos esperan), los gastos sin foto que esperan, las
--     categorías cuya regla está sin confirmar y las marcas de la base.
--   · «1 entra solo»: una fila por cargo que la Bandeja registraría sola,
--     con la primera pasada en que puede entrar (con muchos cargos, algunos
--     entran en una posterior): la fecha y el monto del cargo, lo que
--     dice el banco, su cuenta, y el gasto con el que entra (su número de
--     recibo, su fecha, su obra, su CO y la cuenta del libro a la que va).
--     Si esa cuenta no lleva obra (la gasolina, una herramienta), entra sin
--     obra ni CO, y la fila lo dice en vez de nombrarlos.
--   · «2 no entra solo: se contesta en su tarjeta»: una fila por cargo que
--     cuadra con un gasto (o con varios) pero NO entra solo, con su porqué:
--     hay más de un gasto por ese monto, hay otro recibo o gasto por ese
--     monto que sigue esperando, ese gasto cuadra con dos cargos, ese gasto
--     cuadra también con otro cargo que ya registraste a mano, el gasto
--     está fechado después del cargo, ni la tarjeta ni el nombre del
--     comercio lo confirman, la regla de su categoría está sin confirmar,
--     es un Zelle, el banco lo ve también como otra cosa, el cargo es de un
--     mes que ya está cerrado (su registro llevaría otra fecha, la del
--     primer día abierto, y la fila dice cuál), cae en una conciliación ya
--     confirmada, el cargo se parecía a otro y dijiste que no era el mismo,
--     ya deshiciste su registro una vez, o lo de «entra solo» está apagado.
--     Cada uno se contesta en su tarjeta de la Bandeja, que dice qué
--     propone o qué pregunta.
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
-- ES LA MISMA REGLA que trae el arreglo (la de c17-bandeja.sql de hoy, con
-- la comparación de nombres ya apretada y el porqué del mes cerrado),
-- escrita aquí sin nada nuevo, y con lo que la rutina mira antes de
-- registrar (que no lo hayas deshecho antes, y lo de «entra solo»
-- encendido). En el banco de pruebas, con datos inventados (trece juegos de
-- datos, 362 cargos con su gasto, corriendo la tarea nada más pegar y
-- también tocando antes «Casar otra vez»), lo que anunció fue exactamente
-- lo que la tarea de la base registró después de pegar el arreglo, cargo
-- por cargo y pasada a pasada, con la cuenta, la obra y el CO que dice
-- cada fila.
--
-- LO QUE NO PUEDE VER (por eso es lo que pasaría con los datos de ESTE
-- momento):
--   · LA PUERTA DEL BANCO al registrar: cada cargo entra por la puerta de
--     siempre, que mira otra vez la regla con sus candados y puede frenar
--     por algo que solo se sabe al escribir en el libro. Si frena alguno,
--     se queda en su tarjeta.
--   · LO QUE LLEGUE DESPUÉS: otro gasto u otro cargo por el mismo monto que
--     entre (por Plaid o por Operaciones) entre esta consulta y la pasada
--     de la Bandeja cambia el caso (dos gastos, dos cargos: se pregunta).
--   · lo demás que la rutina hace en cada pasada: unir los cargos con los
--     recibos que ya entraron con su foto, y las reglas de comercio «que
--     entre solo» que ya tenías.
--   · EL RELOJ de la rutina: con muchos cargos, una pasada no los registra
--     todos (la tarea de la base tiene 20 segundos y la pantalla 3, y esta
--     llama otra vez): entran en las siguientes. Por eso lo que aquí sale
--     en una pasada puede repartirse en varias, o en varias aperturas de
--     la Bandeja. Lo que entra es lo mismo: probado con mil cargos a la
--     vez, que entraron los mil, repartidos en muchas pasadas.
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
     -- ========== LA REGLA DEL CARGO PENDIENTE QUE CUADRA CON UN GASTO SIN FOTO (como fn_bandeja_sin_foto, de c17-bandeja.sql de hoy) ==========
     -- las listas de la comparación de los nombres, copiadas de su capa: las palabras de relleno (no cuentan), las que llevan muchos
     -- comercios (no son el nombre de ninguno), las cadenas cuyo nombre entero son palabras de esas, la cadena con su apellido de
     -- siempre («|el nombre entero, pegado=la marca|»), la cadena que el banco escribe de otra forma, la cartera del teléfono, las
     -- palabras del banco que también empiezan nombres, los estados y cómo empieza o acaba la ciudad de dos o tres palabras
     listas as (
       select array['THE', 'OF', 'AND', 'Y', 'E', 'INC', 'LLC', 'CORP', 'LTD', 'CO', 'COMPANY', 'COM', 'WWW', 'NET', 'ORG', 'HTTP', 'HTTPS',
                    'AUTOPAY', 'PAYMENT', 'PAYMENTS', 'PMT', 'PMTS', 'PYMT', 'EPAY', 'EPAYMENT', 'BILLPAY', 'PPD', 'CCD', 'ACH', 'ID'] as paro,
              array['SUPPLY', 'SUPPLIES', 'STORE', 'STORES', 'SHOP', 'SHOPS', 'MARKET', 'MART', 'DEPOT', 'HOME', 'CENTER', 'CENTRE',
                    'WAREHOUSE', 'OUTLET', 'WHOLESALE', 'DISCOUNT', 'DOLLAR', 'CLUB', 'PLAZA', 'MALL', 'EXPRESS', 'STATION', 'SUPER',
                    'SUPERMARKET', 'GROCERY', 'GROCERIES', 'PHARMACY', 'OFFICE', 'ONLINE', 'SERVICE', 'SERVICES', 'GROUP', 'SALES',
                    'TRADING', 'DISTRIBUTORS', 'DISTRIBUTION', 'ENTERPRISES', 'SOLUTIONS', 'PRODUCTS', 'INDUSTRIAL', 'INDUSTRIES',
                    'CONSTRUCTION', 'CONTRACTOR', 'CONTRACTORS', 'BUILDER', 'BUILDERS', 'BUILDING', 'IMPROVEMENT', 'EQUIPMENT', 'RENTAL',
                    'RENTALS', 'RENT', 'LEASING', 'REPAIR', 'INSTALLATION', 'DELIVERY', 'SHIPPING', 'STORAGE', 'TIENDA', 'TIENDAS',
                    'MERCADO', 'SUPERMERCADO', 'FERRETERIA', 'ALMACEN', 'BODEGA', 'DEPOSITO', 'CASA', 'CENTRO', 'FARMACIA', 'OFICINA',
                    'TALLER', 'DISTRIBUIDORA', 'COMERCIAL', 'SERVICIO', 'SERVICIOS', 'CONSTRUCCION', 'ALQUILER', 'RENTA', 'EQUIPO',
                    'EQUIPOS', 'ENVIO', 'FLETE', 'MATERIAL', 'MATERIALS', 'MATERIALES', 'HARDWARE', 'LUMBER', 'WOOD', 'PLUMBING',
                    'ELECTRIC', 'ELECTRICAL', 'ELECTRICA', 'ELECTRICO', 'ELECTRICOS', 'ELECTRICIDAD', 'ELECTRONICS', 'LIGHTING', 'LIGHTS',
                    'LAMPS', 'PAINT', 'PAINTS', 'PAINTING', 'TOOL', 'TOOLS', 'PARTS', 'TILE', 'TILES', 'FLOOR', 'FLOORS', 'FLOORING',
                    'CARPET', 'STONE', 'MARBLE', 'GRANITE', 'CABINET', 'CABINETS', 'KITCHEN', 'KITCHENS', 'BATH', 'DOOR', 'DOORS',
                    'WINDOW', 'WINDOWS', 'GLASS', 'ROOF', 'ROOFING', 'CONCRETE', 'CEMENT', 'BLOCK', 'SAND', 'STEEL', 'METAL', 'METALS',
                    'IRON', 'FENCE', 'POOL', 'POOLS', 'LAWN', 'GARDEN', 'NURSERY', 'LANDSCAPE', 'LANDSCAPING', 'APPLIANCE', 'APPLIANCES',
                    'FURNITURE', 'DRYWALL', 'INSULATION', 'CABLE', 'CABLES', 'FASTENERS', 'SCREWS', 'AIR', 'COOLING', 'HEATING', 'WASTE',
                    'DUMPSTER', 'CLEANING', 'PERMIT', 'PERMITS', 'PINTURA', 'PINTURAS', 'MADERA', 'MADERAS', 'PLOMERIA', 'HERRAMIENTA',
                    'HERRAMIENTAS', 'AZULEJO', 'AZULEJOS', 'LOSA', 'LOSAS', 'PISO', 'PISOS', 'CEMENTO', 'CONCRETO', 'ARENA', 'BLOQUES',
                    'PUERTAS', 'VENTANAS', 'COCINA', 'COCINAS', 'BANO', 'BANOS', 'LUCES', 'LAMPARAS', 'TORNILLOS', 'SUMINISTROS',
                    'LIMPIEZA', 'BASURA', 'PERMISO', 'PERMISOS', 'PIEZAS', 'REPUESTOS', 'AUTO', 'CAR', 'TRUCK', 'TRUCKS', 'TIRE', 'TIRES',
                    'WASH', 'PARKING', 'TOLL', 'TOLLS', 'TOWING', 'GAS', 'GASOLINE', 'FUEL', 'FUELS', 'DIESEL', 'OIL', 'PETROLEUM',
                    'FOOD', 'FOODS', 'RESTAURANT', 'CAFE', 'COFFEE', 'BAKERY', 'DELI', 'BAR', 'PIZZA', 'GRILL', 'BURGER', 'BURGERS',
                    'TACO', 'TACOS', 'CHICKEN', 'LUNCH', 'DINNER', 'BREAKFAST', 'LIQUOR', 'WATER', 'ICE', 'HOTEL', 'MOTEL', 'INN',
                    'LAUNDRY', 'INSURANCE', 'PHONE', 'WIRELESS', 'INTERNET', 'PRINTING', 'GASOLINA', 'GASOLINERA', 'COMBUSTIBLE',
                    'ACEITE', 'LLANTAS', 'GOMAS', 'LAVADO', 'PEAJE', 'PEAJES', 'PARQUEO', 'ESTACIONAMIENTO', 'CAMION', 'COMIDA',
                    'COMIDAS', 'ALMUERZO', 'DESAYUNO', 'CENA', 'RESTAURANTE', 'CAFETERIA', 'PANADERIA', 'CARNICERIA', 'AGUA', 'HIELO',
                    'SEGURO', 'TELEFONO', 'PAYMENT', 'PURCHASE', 'CARD', 'DEBIT', 'CREDIT', 'COMPRA', 'COMPRAS', 'GASTO', 'GASTOS',
                    'PAGO', 'PAGOS', 'TARJETA', 'MAS', 'USA', 'AMERICA', 'AMERICAN', 'NATIONAL', 'INTERNATIONAL', 'GLOBAL', 'GENERAL',
                    'FLORIDA', 'CITY', 'COUNTY', 'SIN', 'DECIR', 'NOMBRE', 'PROVEEDOR', 'VARIOS', 'OTRO', 'OTROS', 'PARA', 'CON', 'DEL',
                    'LOS', 'LAS', 'POR', 'UNA', 'FOTO', 'RECIBO'] as comun,
              array['HOME DEPOT', 'CITY ELECTRIC'] as marca,
              '|SHELLOIL=SHELL|MURPHYUSA=MURPHY|MURPHYEXPRESS=MURPHY|MARATHONPETRO=MARATHON|MARATHONPETROLEUM=MARATHON|'
              'SUNBELTRENTALS=SUNBELT|HARBORFREIGHTTOOLS=HARBOR FREIGHT|NORTHERNTOOLEQUIP=NORTHERN TOOL|'
              'NORTHERNTOOLEQUIPMENT=NORTHERN TOOL|ADVANCEAUTOPARTS=ADVANCE AUTO|OREILLYAUTOPARTS=OREILLY|'
              'CITYELECTRICSUPPLY=CITY ELECTRIC|GRAYBARELECTRIC=GRAYBAR|FERGUSONENT=FERGUSON|FERGUSONENTERPRISES=FERGUSON|'
              'WESCODIST=WESCO|WESCODISTRIBUTION=WESCO|WWGRAINGER=GRAINGER|ULINESHIPSUPPLIES=ULINE|COSTCOWHSE=COSTCO|'
              'COSTCOWHOLESALE=COSTCO|COSTCOGAS=COSTCO|CVSPHARMACY=CVS|PUBLIXSUPERMAR=PUBLIX|PUBLIXSUPERMARKET=PUBLIX|'
              'PUBLIXSUPERMARKETS=PUBLIX|STARBUCKSSTORE=STARBUCKS|DUNKINDONUTS=DUNKIN|WALMARTSUPERCENTER=WALMART|'
              'EXXONMOBIL=EXXON|AMAZONMKTPL=AMAZON|AMAZONMKTPLACE=AMAZON|AMAZONMARKETPLACE=AMAZON|AMAZONPRIME=AMAZON|' as cola,
              array['WAL MART=WALMART', 'WM SUPERCENTER=WALMART', 'SAMSCLUB=SAMS CLUB', 'O REILLY=OREILLY', 'WALGREEN=WALGREENS'] as alias,
              array['APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'] as cartera,
              array['ON', 'BILL', 'DIRECT', 'WEB', 'ONLINE', 'INTERNET', 'ELECTRONIC', 'CARD', 'CREDIT'] as antes,
              array['AK', 'AZ', 'AR', 'CA', 'CT', 'FL', 'GA', 'IL', 'IA', 'KS', 'KY', 'MD', 'MA', 'MI', 'MN', 'MS', 'MO', 'MT', 'NE', 'NV',
                    'NH', 'NJ', 'NM', 'NY', 'NC', 'ND', 'RI', 'SC', 'SD', 'TN', 'TX', 'UT', 'VT', 'VA', 'WA', 'WV', 'WI', 'WY', 'DC',
                    'PR'] as estados,
              array['SAN', 'SAINT', 'ST', 'SANTA', 'FORT', 'FT', 'NEW', 'PORT', 'LAS', 'LOS', 'BOCA', 'CAPE', 'PUNTA', 'WINTER', 'CORAL',
                    'PALM', 'LAKE', 'WEST', 'NORTH', 'SOUTH', 'EAST'] as ciudad,
              array['BEACH', 'CITY', 'SPRINGS', 'PARK', 'GARDENS', 'LAKES', 'HEIGHTS', 'HILLS', 'HARBOR', 'SHORES'] as ciudad_f),
     -- los gastos que la primera pasada une a su cargo ya registrado (la regla de arriba): dejan de esperar antes de mirar los pendientes
     u as (
       select coalesce(array_agg(e.id), '{}'::bigint[]) as ids from eb e where e.veredicto = 'se_reconoce_solo'),
     -- los que cuadran: el mismo monto al centavo, la fecha del gasto en la ventana del cargo y la tarjeta o la cuenta que dice
     pares as materialized (
       select c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.desde as mov_desde, c.monto, c.descripcion, c.desc_norm,
              c.cuenta as mov_cuenta, c.propuesta, c.elegible, c.fue_dup, g.*,
              (g.dice_u4 and coalesce(g.tarj = c.cuenta, false)) as por_tarjeta,
              nb.nombra
         from pend c
         join gastos g
           on -g.total = c.monto
          and g.fecha between c.desde and c.fecha + 3
          and case when g.dice_u4 then coalesce(g.tarj = c.cuenta, false)
                   when g.metodo = 'credito' then c.tipo = 'pasivo'
                   when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                   else true end
        cross join listas l
        -- ¿EL BANCO NOMBRA A SU COMERCIO? (como fn_bandeja_nombra). EL MISMO NOMBRE, ENTERO: el proveedor tal como se anotó (pp) y el
        -- nombre que escribe el banco (pb), sin las palabras de relleno y pegados, tienen que ser iguales, y el nombre tiene que
        -- llevar una palabra propia (o ser la cadena que se llama con palabras comunes, entera).
        --   pb: el nombre que saca la Bandeja de lo que escribe el banco (com) MÁS lo que le sigue en el texto hasta el primer
        --   número (x), sin el estado ni su ciudad (quedan k palabras), y la cadena con su apellido de siempre, por su marca. Acaba
        --   en «+» (no casa con nada) si no se sabe cómo acaba el nombre: no está tal cual en el texto y tiene tres palabras, o
        --   justo delante hay una palabra del banco que también empieza nombres, o el banco lo cortó en la letra veinte (la cartera
        --   del teléfono o las letras del procesador delante) y el corte cae en lo que parecía la ciudad. Las palabras de la ciudad van
        --   con «?» delante: si alguna es de las que llevan los comercios, no era la ciudad, y no cuenta
        -- (cada paso lleva «offset 0»: así se calcula una sola vez por par, y no se copia entero dentro de los pasos que lo usan)
        cross join lateral (
          select case when cardinality(q.pp) = 0 or cardinality(q.pb) = 0 then false
                      else not exists (select 1 from unnest(q.pb) as t(w) where left(t.w, 1) = '?' and substr(t.w, 2) = any (l.comun))
                           and array_to_string(q.pp, '') = coalesce((select string_agg(t.w, '' order by t.i)
                                                                      from unnest(q.pb) with ordinality as t(w, i)
                                                                     where left(t.w, 1) <> '?'), '')
                           and (exists (select 1 from unnest(q.pp) as t(w)
                                         where length(t.w) >= 3 and translate(t.w, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = ''
                                           and t.w <> all (l.comun))
                                or array_to_string(q.pp, ' ') = any (l.marca)) end as nombra
            from (select case when a12.pc > 0 then string_to_array(split_part(substr(l.cola, a12.pc + length(a11.pj) + 2), '|', 1), ' ')
                              else a3.pp0 end as pp,
                         case when b1.com = '' then '{}'::text[]
                              when a5.pos = 0 and b1.com like '% % %' then a3.p0 || '+'::text
                              when a5.pos > 0 and (a6.ant[cardinality(a6.ant)] = any (l.antes) or a10.corte) then a3.p0 || '+'::text
                              else case when a12.bc > 0
                                        then string_to_array(split_part(substr(l.cola, a12.bc + length(a11.bj) + 2), '|', 1), ' ')
                                        else a10.p1 end || a10.marcas end as pb
                    -- el proveedor sin acentos ni signos, el nombre que saca la Bandeja y el texto del banco, como ella lo lee
                    from (select btrim(regexp_replace(upper(translate(coalesce(g.proveedor, ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')),
                                                      '[^A-Z0-9]+', ' ', 'g')) as prov0,
                                 coalesce(public.fn_bandeja_comercio(translate(c.desc_norm, '?+|=', '    ')), '') as com,
                                 upper(btrim(coalesce(translate(c.desc_norm, '?+|=', '    '), ''))) as t0 offset 0) b1
                   cross join lateral (
                          select case when position(' S ' in b1.prov0 || ' ') > 0
                                      then regexp_replace(b1.prov0, '\m([A-Z]{3,}) S\M', '\1S', 'g') else b1.prov0 end as prov,
                                 btrim(translate(case when position('ORIG CO NAME ' in b1.t0) > 0
                                                      then coalesce((regexp_match(b1.t0, 'ORIG CO NAME (.+?)(?: ORIG ID| CO ENTRY| SEC | DESC | IND ID| IND NAME| TRN |$)'))[1], b1.t0)
                                                      else b1.t0 end, '#*&', '   ')) as v0 offset 0) a1
                   cross join lateral (
                          select array_remove(string_to_array(case when position(' S ' in a1.v0 || ' ') > 0
                                                                   then regexp_replace(a1.v0, '\m([A-Z]{3,}) S\M', '\1S', 'g')
                                                                   else a1.v0 end, ' '), '') as w offset 0) a2
                   -- tt: el texto del banco, palabra a palabra. pp0 y p0: las palabras del proveedor y las del nombre, sin las de relleno
                   cross join lateral (
                          select ' ' || array_to_string(a2.w, ' ') || ' ' as tt,
                                 case when a1.prov = '' then '{}'::text[]
                                      else coalesce((select array_agg(u.w order by u.i)
                                                       from unnest(string_to_array(a1.prov, ' ')) with ordinality as u(w, i)
                                                      where u.w <> all (l.paro)), '{}'::text[]) end as pp0,
                                 case when b1.com = '' then '{}'::text[]
                                      else coalesce((select array_agg(u.w order by u.i)
                                                       from unnest(string_to_array(b1.com, ' ')) with ordinality as u(w, i)
                                                      where u.w <> all (l.paro)), '{}'::text[]) end as p0 offset 0) a3
                   -- dónde está el nombre en el texto (pos, y su largo): tal cual, o como la cadena que el banco escribe de otra forma
                   cross join lateral (
                          select position(' ' || b1.com || ' ' in a3.tt) as pos0,
                                 (select split_part(f.x, '=', 1) from unnest(l.alias) with ordinality as f(x, i)
                                   where split_part(f.x, '=', 2) = b1.com and position(' ' || split_part(f.x, '=', 1) || ' ' in a3.tt) > 0
                                   order by f.i limit 1) as forma offset 0) a4
                   cross join lateral (
                          select case when a4.pos0 > 0 then a4.pos0 when a4.forma is not null then position(' ' || a4.forma || ' ' in a3.tt)
                                      else 0 end as pos,
                                 case when a4.pos0 = 0 and a4.forma is not null then length(a4.forma) else length(b1.com) end as len offset 0) a5
                   -- ant: lo que hay delante del nombre, sin «THE». resto: lo que le sigue
                   cross join lateral (
                          select array_remove(string_to_array(btrim(left(a3.tt, a5.pos)), ' '), 'THE') as ant,
                                 case when a5.pos > 0 then string_to_array(btrim(substr(a3.tt, a5.pos + a5.len + 2)), ' ')
                                      else '{}'::text[] end as resto offset 0) a6
                   -- x: lo que sigue al nombre hasta el primer número, sin las de relleno
                   cross join lateral (
                          select coalesce((select array_agg(r.w order by r.i) from unnest(a6.resto) with ordinality as r(w, i)
                                            where r.i < coalesce((select min(r2.i) from unnest(a6.resto) with ordinality as r2(w, i)
                                                                   where translate(r2.w, '0123456789', '') <> r2.w), 2147483647)
                                              and r.w <> all (l.paro)), '{}'::text[]) as x offset 0) a7
                   cross join lateral (
                          select cardinality(a7.x) as n,
                                 (cardinality(a7.x) >= 1 and a7.x[cardinality(a7.x)] = any (l.estados)) as est offset 0) a8
                   -- k: cuántas de esas palabras son del nombre (todas, menos el estado y su ciudad: una palabra, o dos o tres si
                   -- empieza o acaba como las que lo son, y una de esas sola no es una ciudad). d: cuánto puede correrse el corte del banco
                   cross join lateral (
                          select case when not a8.est then a8.n
                                      when a8.n = 2 and (a7.x[1] = any (l.ciudad) or a7.x[1] = any (l.ciudad_f)) then 1
                                      when a8.n >= 3 and (a7.x[a8.n - 2] = any (l.ciudad) or a7.x[a8.n - 1] = any (l.ciudad_f))
                                        then case when a8.n >= 4 and a7.x[a8.n - 3] = any (l.ciudad) then a8.n - 4 else a8.n - 3 end
                                      else greatest(a8.n - 2, 0) end as k,
                                 case when a8.est
                                      then case when a2.w[1] = any (l.cartera) then cardinality(a6.ant) - 1
                                                when length(a2.w[1]) <= 2 and length(a2.w[2]) >= 3
                                                     and translate(a2.w[2], '0123456789', '') = '' then 2 end end as d offset 0) a9
                   cross join lateral (
                          select (a8.est and a9.d is not null
                                  and exists (select 1 from generate_series(20 - least(a9.d, 3), 20) j
                                               where j < length(a1.v0)
                                                 and position(substr(a1.v0, j, 1) in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ') > 0
                                                 and position(substr(a1.v0, j + 1, 1) in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ') > 0
                                                 and (reverse(split_part(reverse(left(a1.v0, j)), ' ', 1))
                                                      || split_part(substr(a1.v0, j + 1), ' ', 1)) = any (a7.x[a9.k + 1:a8.n - 1]))) as corte,
                                 coalesce((select array_agg('?' || a7.x[j] order by j) from generate_series(a9.k + 1, a8.n - 1) j
                                            where a8.est and a7.x[j] <> all (l.ciudad) and a7.x[j] <> all (l.ciudad_f)), '{}'::text[]) as marcas,
                                 a3.p0 || a7.x[1:a9.k] as p1 offset 0) a10
                   -- la cadena con su apellido de siempre: el nombre entero, pegado, en la lista
                   cross join lateral (select array_to_string(a3.pp0, '') as pj, array_to_string(a10.p1, '') as bj offset 0) a11
                   cross join lateral (
                          select position('|' || a11.pj || '=' in l.cola) as pc, position('|' || a11.bj || '=' in l.cola) as bc offset 0) a12
                  offset 0) q) nb),
     marc as (
       select p.*, count(*) over (partition by p.mov) as n_gastos, count(*) over (partition by p.id) as n_cargos
         from pares p),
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
              (jsonb_array_length(case when jsonb_typeof(q.propuesta->'opciones') = 'array' then q.propuesta->'opciones' else '[]'::jsonb end) > 0
               or public.fn_bandeja_prestamista(q.desc_norm) is not null) as otras,
              -- el mes del cargo ya está cerrado (o la apertura del libro, si el cargo cae en ella), y abre: el primer día del primer mes
              -- abierto posterior, que es la fecha que llevaría su registro
              exists (select 1 from public.periodos pe
                       where pe.tipo <> 'anio' and pe.estado is distinct from 'abierto' and q.mov_fecha between pe.desde and pe.hasta) as cerrado,
              (select min(pa.desde) from public.periodos pa
                where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > q.mov_fecha) as abre,
              exists (select 1 from public.conciliaciones cc
                       where cc.cuenta = q.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= q.mov_fecha) as conciliada
         from marc q
        where q.elegible),
     -- el porqué de cada par, en el orden de la regla: dos_gastos, otro_recibo (lo único que cambia de una pasada a otra: se mira
     -- abajo, con los que ya se fueron) y los demás
     fin as materialized (
       select f.*,
              case when f.n_gastos > 1 then 'dos_gastos' end as por_antes,
              case when f.n_cargos > 1 then 'dos_cargos'
                   when f.ya then 'ya_registrado'
                   when f.fecha > f.mov_fecha then 'fecha_despues'
                   when not (f.por_tarjeta or f.nombra) then 'sin_respaldo'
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
                     'ENTRAN SOLOS, EN TOTAL, %s por %s (%s por %s en la primera pasada de la Bandeja%s)%s, y NO ENTRAN SOLOS %s por %s (se contestan en su tarjeta de la Bandeja, y la fila de cada uno dice por qué). '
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
       select 2, null, c.mov_fecha, c.mov, '2 no entra solo: se contesta en su tarjeta', c.mov_fecha, -c.monto, c.descripcion,
              c.mov_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = c.mov_cuenta), ''),
              c.recibos, c.fechas, c.obras, case when c.con_co then c.cos end, c.cuentas,
              case c.al_final
                when 'deshecho' then 'ya deshiciste su registro una vez, y lo deshecho no entra solo otra vez'
                when 'apagado' then case when (select general from cfg) then 'entraría solo, pero lo de «entra solo» está apagado para los gastos sin foto'
                                         else 'entraría solo, pero lo de «entra solo» está apagado' end
                when 'dos_gastos' then 'hay más de un gasto por ese monto, y la tarjeta pregunta cuál es'
                when 'otro_recibo' then 'hay además otro recibo o gasto por ese monto que sigue esperando: la tarjeta no lo registra de un toque, pide el porqué'
                when 'dos_cargos' then 'ese gasto cuadra con dos cargos del banco, y la tarjeta pregunta si es este'
                when 'ya_registrado' then 'ese gasto cuadra también con otro cargo que ya registraste a mano: la tarjeta pregunta cuál de los dos es su compra'
                when 'fecha_despues' then 'el gasto está fechado después del cargo'
                when 'sin_respaldo' then 'ni la tarjeta ni el nombre del comercio lo confirman (solo el monto y la fecha)'
                when 'regla_borrador' then 'la regla de su categoría está sin confirmar'
                when 'zelle' then 'es un Zelle'
                when 'otras_opciones' then 'el banco también lo ve como otra cosa (el pago a un proveedor o a un prestamista)'
                when 'mes_cerrado' then 'el cargo es de un mes que ya está cerrado: su registro llevaría otra fecha'
                                        || coalesce(', la del ' || to_char(c.abre, 'YYYY-MM-DD') || ' (el primer día abierto)', '') || ', y por eso se pregunta'
                when 'conciliada' then 'el cargo cae dentro de una conciliación ya confirmada'
                when 'fue_duplicado' then 'este cargo se parecía a otro y dijiste que no era el mismo: por eso se pregunta'
                else 'se pregunta' end
              || case when c.cerrado and c.al_final is distinct from 'mes_cerrado'
                      then ' (además, el cargo es de un mes que ya está cerrado: su registro llevaría otra fecha'
                           || coalesce(', la del ' || to_char(c.abre, 'YYYY-MM-DD'), '') || ')'
                      else '' end,
              format('movimiento %s · recibos %s · al pegar: %s · queda: %s', c.mov, c.recibos, c.al_pegar, c.al_final)
         from clas c where c.pasada is null)
select x.que, x.fecha_del_cargo, x.monto, x.dice_el_banco, x.cuenta_del_cargo, x.recibo_del_gasto, x.fecha_del_gasto, x.obra, x.co,
       x.cuenta_del_gasto, x.por_que, x.para_revisar
  from filas x
 order by x.orden, x.pas, x.f, x.mov, x.recibo_del_gasto;
