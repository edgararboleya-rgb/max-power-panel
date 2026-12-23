-- =====================================================================
-- Consulta C-F43 (20-dic-2026): QUÉ CARGOS DEL BANCO ENTRARÍAN SOLOS CON
-- EL GASTO QUE ANOTASTE EN OPERACIONES SIN FOTO, mirado ANTES de pegar el
-- arreglo docs/conta/arreglos/2026-12-20-gasto-sin-foto.sql. SOLO LEE: no
-- cambia nada, se puede correr las veces que haga falta, en producción o
-- en una copia. Se pega entera en el SQL Editor y se le da Run. Es UNA
-- sola sentencia (un select): no crea nada, no llama a ninguna función que
-- escriba (solo fn_fecha_miami, fn_bandeja_prestamista, fn_bandeja_comercio
-- y las tres marcas, que solo leen) y corre igual dentro de una transacción
-- de solo lectura.
-- (En el banco de pruebas, con un año de banco —unos 11,900 movimientos y
-- 4,300 recibos, 320 de ellos gastos sin foto con su cargo—, tarda 0,3 s.)
--
-- PARA QUÉ. El arreglo trae una regla nueva: el cargo pendiente que cuadra
-- EXACTO con un gasto de Operaciones sin foto entra al libro con la obra,
-- el CO y la cuenta de ese gasto; y el caso sin dudas entra SOLO, en la
-- primera pasada de la Bandeja después de pegarlo (al abrirla, o con la
-- tarea de la base). Esta consulta dice, con la base de ANTES (los puentes
-- de la marca 2026120901, el banco de la 2026121801 y la Bandeja de la
-- 2026121803), qué cargos serían esos, para verlos antes de decidir.
--
-- QUÉ ENSEÑA, en una sola tabla:
--   · «0 resumen»: una fila con la cuenta (cuántos entrarían solos y
--     cuántos esperarían tu «Así es»), cuántos gastos sin foto esperan, las
--     categorías cuya regla está sin confirmar y las marcas de la base;
--   · «1 entraría solo»: una fila por cargo que la regla registraría sola:
--     la fecha y el monto del cargo, lo que dice el banco, su cuenta, y el
--     gasto de Operaciones con el que entraría (su número de recibo, su
--     fecha, su obra, su CO y la cuenta del libro a la que va);
--   · «2 esperaría tu Así es»: una fila por cargo que cuadra con un gasto
--     (o con varios) pero NO entraría solo, con su porqué: hay más de un
--     gasto por ese monto, ese gasto cuadra con dos cargos, hay otro recibo
--     por ese monto esperando un dato, ese gasto cuadra también con otro
--     cargo que ya registraste a mano, el gasto está fechado después del
--     cargo, ni la tarjeta ni el nombre del comercio lo confirman, la regla
--     de su categoría está sin confirmar, es un Zelle, el banco lo ve
--     también como otra cosa, cae en una conciliación ya confirmada, el
--     cargo se parecía a otro y dijiste que no era el mismo, ya deshiciste
--     su registro una vez, o lo de «entra solo» está apagado;
--   · «3 aviso»: un cargo YA registrado a mano, sin su gasto, que cuadra
--     exacto con un gasto sin foto que sigue esperando (para mirarlo: si es
--     la misma compra, se deshace ese registro y se le da «Así es» a su
--     tarjeta); dice «OJO» si ese mismo gasto cuadra además con un cargo
--     pendiente de los de arriba (que por eso no entra solo).
-- La última columna («para_revisar») lleva el movimiento y los recibos
-- como los guarda la base, para cotejarlos después con las filas «entra
-- solo» / «espera tu Así es» que enseña el arreglo al pegarlo.
--
-- ES LA MISMA REGLA que trae el arreglo (fn_bandeja_sin_foto, de
-- c17-bandeja.sql), escrita aquí sin funciones nuevas, y con lo que la
-- rutina mira antes de registrar (que no lo hayas deshecho antes, y lo de
-- «entra solo» encendido). En el banco de pruebas da, fila por fila, lo
-- mismo que esa función después de pegar el arreglo.
--
-- LO QUE NO PUEDE VER (por eso «entraría solo» es lo que registraría la
-- PRIMERA pasada, con los datos de este momento: pueden ser menos; y en las
-- pasadas siguientes pueden entrar solos ALGUNOS MÁS, de los que aquí salen
-- como «esperaría tu Así es» —mira «LO QUE ENTRA DESPUÉS», abajo—):
--   · LA PUERTA DEL BANCO al registrar. Cada cargo entra por la puerta de
--     siempre (fn_bandeja_hacer → fn_banco_clasificar), que mira otra vez
--     la regla con sus candados y puede frenar por algo que solo se sabe al
--     escribir en el libro. Si frena alguno, se queda en su tarjeta;
--   · LO QUE LLEGUE DESPUÉS: otro gasto u otro cargo por el mismo monto que
--     entre (por Plaid o por Operaciones) entre esta consulta y la pasada
--     de la Bandeja cambia el caso (dos gastos, dos cargos: se pregunta);
--   · LA PASADA DE LOS RECIBOS que la rutina hace antes (fn_bandeja_recibos:
--     une los cargos con los recibos que ya entraron con su foto);
--   · EL RELOJ de la rutina: con muchos cargos, una pasada no los registra
--     todos (la tarea de la base tiene 20 segundos; la pantalla, 3, y llama
--     otra vez): entran en las siguientes;
--   · el interruptor propio de esta regla (solo_sin_foto) no existe antes
--     del arreglo: nace ENCENDIDO, y así se cuenta aquí.
--   Las propuestas del banco guardadas en cada movimiento se leen como
--   están, igual que las lee la regla (el arreglo no las rehace; «Casar
--   otra vez» sí, y entonces puede cambiar algún caso).
--
-- LO QUE ENTRA DESPUÉS (23-dic-2026, revisión): al registrar unos cargos, la
-- rutina puede dejar a otros como el caso único. El que aquí sale como
-- «espera: hay además otro recibo por ese monto esperando un dato» entra
-- solo en una pasada posterior si ese otro recibo queda unido a su propio
-- cargo (por la rutina, o porque le llega el dato que le faltaba); y el de
-- «ese gasto cuadra con dos cargos», si el otro cargo queda registrado con
-- otro recibo. No hace falta que nadie toque nada. Cada uno que entre así
-- sale en «Registrado solo», con su «Deshacer», igual que los de la primera
-- pasada. Los demás «espera» (dos gastos, el gasto fechado después, sin
-- respaldo del nombre ni de la tarjeta, la regla sin confirmar, un Zelle,
-- lo que el banco ve como otra cosa, una conciliación confirmada, el que
-- fue un posible duplicado, el que ya tiene otro cargo registrado a mano,
-- lo deshecho) no entran solos mientras no cambie el dato que lo dice.
--
-- LO QUE NO SE LE QUITÓ A LA REGLA: nada. Todas sus condiciones se pueden
-- mirar con la base de antes (ningún asiento lleva todavía el enlace
-- `recibos_sin_foto`, y eso también se mira). En el banco de pruebas, con
-- datos inventados (los casos que entran solos y uno por cada porqué), lo
-- que esta consulta anunció como «entraría solo» fue exactamente lo que la
-- tarea de la base registró en su PRIMERA pasada después de pegar el
-- arreglo (y, fila por fila, lo mismo que dice la regla ya pegada).
-- =====================================================================
with marcas as (
       select public.fn_puente_version() as c3, public.fn_banco_version() as c6, public.fn_bandeja_version() as c17),
     cfg as (
       select coalesce((select g.solo from public.bandeja_config g where g.id = 1), false) as solo),
     -- (23-dic, revisión) las palabras que no dicen qué comercio es: las de relleno (no cuentan) y las que llevan muchos comercios
     -- (una sola no basta). Las mismas listas de fn_bandeja_nombra
     listas as (
       select array['THE','INC','LLC','CORP','AND','COMPANY','SIN','DECIR','NOMBRE','PROVEEDOR','VARIOS','OTRO',
                    'OTROS','PARA','CON','DEL','LOS','LAS','POR','UNA','FOTO','RECIBO','COM','WWW'] as paro,
              array['SUPPLY','SUPPLIES','STORE','STORES','SHOP','MARKET','MART','DEPOT','HOME','CITY','COUNTY',
                    'ELECTRIC','ELECTRICAL','ELECTRICA','ELECTRICO','LIGHTING','HARDWARE','LUMBER','PLUMBING','PAINT','PAINTS','TOOL','TOOLS','AUTO','PARTS',
                    'GAS','OIL','FOOD','FOODS','RESTAURANT','CAFE','PIZZA','GRILL','SERVICE','SERVICES','CENTER','GROUP','BUILDING','MATERIALS','MATERIALES',
                    'FERRETERIA','TIENDA','PINTURAS','MADERAS','PLOMERIA','RESTAURANTE','MERCADO','SUPER','ONLINE','PAYMENT','PURCHASE','CARD','DEBIT','CREDIT',
                    'USA','AMERICA','AMERICAN','NATIONAL','FLORIDA','WHOLESALE','INDUSTRIAL','CONSTRUCTION','EQUIPMENT','RENTAL','RENTALS','IMPROVEMENT',
                    'WAREHOUSE','OUTLET','EXPRESS','STATION'] as comun),
     -- LA REGLA, como en fn_bandeja_sin_foto (c17-bandeja.sql de hoy): los cargos pendientes…
     cargos as materialized (
       select mb.id, mb.cuenta, mb.fecha, mb.fecha_transaccion, mb.monto, mb.desc_norm, mb.descripcion, mb.propuesta, k.tipo,
              (not (mb.posible_duplicado_de is not null and mb.duplicado is null)
               and coalesce(mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket'), false)) as elegible,
              (mb.posible_duplicado_de is not null) as fue_dup
         from public.movimientos_banco mb
         join public.cuentas k on k.codigo = mb.cuenta
        where mb.estado = 'pendiente' and mb.monto < 0),
     -- (los recibos que ya tiene enlazados un asiento vivo del banco: con las marcas de antes no hay ninguno, el enlace nace con el
     -- arreglo. Es la misma condición de la regla, leída del libro una sola vez)
     enlazados as materialized (
       select distinct e.value->'recibo' as recibo
         from public.asientos a
        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as e(value)
        where a.procedencia ? 'recibos_sin_foto' and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
          and not exists (select 1 from public.asientos z where z.reversa_a = a.id and z.camino = 'reverso')),
     -- … los gastos de Operaciones sin foto que esperan, con su obra y la cuenta de su categoría…
     gastos as materialized (
       select r.id, round(r.total, 2) as total, coalesce(r.fecha, public.fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
              p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, kc.nombre as cuenta_nombre, mc.categoria,
              mc.confirmado_el is not null as confirmada, nullif(btrim(r.proveedor), '') as proveedor,
              lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
              nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') as u4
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
     -- … y los que cuadran: el mismo monto al centavo, la fecha del gasto en la ventana del cargo y la tarjeta o la cuenta que dice
     pares as materialized (
       select c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.monto, c.descripcion, c.desc_norm, c.cuenta as mov_cuenta,
              c.propuesta, c.elegible, c.fue_dup, g.*,
              (g.dice_u4 and exists (select 1 from public.tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)) as por_tarjeta,
              nb.nombra
         from cargos c
         join gastos g
           on -g.total = c.monto
          and g.fecha between (case when c.fecha_transaccion is not null then least(c.fecha_transaccion, c.fecha) - 3 else c.fecha - 7 end)
                          and c.fecha + 3
          and case when g.dice_u4 then exists (select 1 from public.tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)
                   when g.metodo = 'credito' then c.tipo = 'pasivo'
                   when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                   else true end
        cross join listas l
        -- (23-dic, revisión) ¿EL BANCO NOMBRA A SU COMERCIO? Como fn_bandeja_nombra: se comparan los NOMBRES (el del proveedor del
        -- gasto y el del comercio que saca la Bandeja de lo que escribe el banco: sin la ciudad, el estado ni las palabras del
        -- banco), palabra a palabra: el mismo nombre; o dos palabras seguidas iguales que no sean las dos de las que llevan muchos
        -- comercios; o, si uno de los dos nombres es de una sola palabra, esa palabra, si no es de esas
        cross join lateral (
          select case when least(cardinality(n.p), cardinality(n.b)) = 0 then false
                      when least(cardinality(n.p), cardinality(n.b)) >= 2 and n.p = n.b then true
                      else exists (select 1 from generate_subscripts(n.p, 1) i cross join generate_subscripts(n.b, 1) j
                                    where n.p[i] = n.b[j]
                                      and case when least(cardinality(n.p), cardinality(n.b)) = 1 then n.p[i] <> all (l.comun)
                                               else coalesce(n.p[i + 1] = n.b[j + 1], false)
                                                    and not (n.p[i] = any (l.comun) and n.p[i + 1] = any (l.comun)) end) end as nombra
            from (select (select coalesce(array_agg(w.w order by w.n), '{}')
                            from regexp_split_to_table(coalesce(public.fn_bandeja_comercio(v.prov), v.prov), ' ') with ordinality as w(w, n)
                           where length(w.w) >= 3 and w.w ~ '^[A-Z]+$' and w.w <> all (l.paro)) as p,
                         (select coalesce(array_agg(w.w order by w.n), '{}')
                            from regexp_split_to_table(coalesce(public.fn_bandeja_comercio(c.desc_norm), ''), ' ') with ordinality as w(w, n)
                           where length(w.w) >= 3 and w.w ~ '^[A-Z]+$' and w.w <> all (l.paro)) as b
                    from (select btrim(regexp_replace(upper(translate(coalesce(g.proveedor, ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')),
                                                      '[^A-Z0-9]+', ' ', 'g')) as prov) v) n) nb),
     marc as (
       select p.*, count(*) over (partition by p.mov) as n_gastos, count(*) over (partition by p.id) as n_cargos
         from pares p),
     -- (los recibos que esperan algo en los puentes, juntados una vez: para «hay además otro recibo por ese monto esperando un dato»)
     esperan as materialized (
       select r2.id, -round(r2.total, 2) as monto, coalesce(r2.fecha, public.fn_fecha_miami(r2.creado)) as fecha, nullif(btrim(r2.ultimos4), '') as u4
         from public.puente_documentos d2
         join public.recibos r2 on r2.id = (case when d2.documento_id ~ '^-?[0-9]{1,18}$' then d2.documento_id::bigint end)
        where d2.tabla = 'recibos' and d2.estado in ('pendiente', 'espera', 'error')
          and r2.contabilizado_en is null and r2.estado is distinct from 'anulado' and r2.total is not null
          and coalesce(r2.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')),
     mira as materialized (
       select q.*,
              exists (select 1
                        from esperan o
                       where o.monto = q.monto
                         and o.fecha between (case when q.mov_ftx is not null then least(q.mov_ftx, q.mov_fecha) - 3 else q.mov_fecha - 7 end)
                                         and q.mov_fecha + 3
                         and not (o.u4 is not null
                                  and exists (select 1 from public.tarjetas t where t.ultimos4 = o.u4 and t.cuenta <> q.mov_cuenta)
                                  and not exists (select 1 from public.tarjetas t where t.ultimos4 = o.u4 and t.cuenta = q.mov_cuenta))
                         and not exists (select 1 from pares p3 where p3.mov = q.mov and p3.id = o.id)) as otro_recibo,
              (jsonb_array_length(case when jsonb_typeof(q.propuesta->'opciones') = 'array' then q.propuesta->'opciones' else '[]'::jsonb end) > 0
               or public.fn_bandeja_prestamista(q.desc_norm) is not null) as otras,
              exists (select 1 from public.conciliaciones cc
                       where cc.cuenta = q.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= q.mov_fecha) as conciliada,
              -- (23-dic, revisión) otro cargo de ese gasto YA REGISTRADO a mano y sin unir (el mismo monto, el gasto dentro de su
              -- ventana, de la cuenta que el gasto dice): puede ser la compra de verdad, y este no entra solo. Su día
              (select min(m2.fecha)
                 from public.movimientos_banco m2
                 join public.cuentas k2 on k2.codigo = m2.cuenta
                 join public.asientos a2 on a2.id = m2.asiento_id
                where m2.monto = q.monto and m2.estado = 'casado' and m2.casado_clase = 'clasificado'
                  and not (a2.procedencia ? 'recibos_sin_foto')
                  and q.fecha between (case when m2.fecha_transaccion is not null then least(m2.fecha_transaccion, m2.fecha) - 3 else m2.fecha - 7 end)
                                  and m2.fecha + 3
                  and case when q.dice_u4 then exists (select 1 from public.tarjetas t where t.ultimos4 = q.u4 and t.activa and t.cuenta = m2.cuenta)
                           when q.metodo = 'credito' then k2.tipo = 'pasivo'
                           when q.metodo in ('debito', 'zelle') then k2.tipo = 'activo'
                           else true end) as ya_fecha
         from marc q
        where q.elegible),
     fin as (
       select f.*,
              case when f.n_gastos > 1 then 'dos_gastos'
                   when f.otro_recibo then 'otro_recibo'
                   when f.n_cargos > 1 then 'dos_cargos'
                   when f.ya_fecha is not null then 'ya_registrado'
                   when f.fecha > f.mov_fecha then 'fecha_despues'
                   when not (f.por_tarjeta or f.nombra) then 'sin_respaldo'
                   when not f.confirmada then 'regla_borrador'
                   when f.metodo = 'zelle' then 'zelle'
                   when f.otras then 'otras_opciones'
                   when f.conciliada then 'conciliada'
                   when f.fue_dup then 'fue_duplicado' end as por
         from mira f),
     -- un cargo, una fila. Y lo que la rutina mira antes de registrar (fn_bandeja_solo): que no se haya deshecho antes
     por_cargo as (
       select f.mov, f.mov_fecha, f.monto, f.descripcion, f.mov_cuenta,
              bool_and(f.por is null) as unico, (array_agg(f.por order by f.fecha, f.id))[1] as por, count(*) as gastos,
              string_agg(f.id::text, ', ' order by f.fecha, f.id) as recibos,
              string_agg(to_char(f.fecha, 'YYYY-MM-DD'), ', ' order by f.fecha, f.id) as fechas,
              string_agg(f.obra, ' / ' order by f.fecha, f.id) as obras,
              string_agg(coalesce(f.co, '-'), ' / ' order by f.fecha, f.id) as cos,
              bool_or(f.co is not null) as con_co,
              string_agg(f.cuenta || ' ' || f.cuenta_nombre, ' / ' order by f.fecha, f.id) as cuentas,
              (exists (select 1 from public.bandeja_hechos h where h.movimiento_id = f.mov and h.deshecho_el is not null)
               or exists (select 1 from public.banco_casados bc where bc.movimiento_id = f.mov and bc.deshecho_el is not null)) as deshecho
         from fin f
        group by f.mov, f.mov_fecha, f.monto, f.descripcion, f.mov_cuenta),
     clas as (
       select c.*, (c.unico and not c.deshecho and (select solo from cfg)) as entra,
              case when c.unico and c.deshecho then 'deshecho' when c.unico and not (select solo from cfg) then 'apagado' when c.unico then 'unico' else c.por end as clave
         from por_cargo c),
     -- los cargos YA registrados a mano, sin su gasto, que cuadran exacto con un gasto sin foto que sigue esperando
     ya as (
       select m.id as mov, m.fecha as mov_fecha, m.monto, m.descripcion, m.cuenta as mov_cuenta, r.id as recibo, p.nombre as obra,
              coalesce(r.fecha, public.fn_fecha_miami(r.creado)) as fecha, nullif(btrim(r.co), '') as co,
              exists (select 1 from fin f where f.id = r.id) as tambien
         from public.recibos r
         join public.puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
         join public.proyectos p on p.id = btrim(r.proyecto_id)
         join public.movimientos_banco m on m.monto = -round(r.total, 2) and m.estado = 'casado' and m.casado_clase = 'clasificado'
         join public.cuentas k on k.codigo = m.cuenta
         join public.asientos a on a.id = m.asiento_id
        where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
          and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
          and not (a.procedencia ? 'recibos_sin_foto')
          and coalesce(r.fecha, public.fn_fecha_miami(r.creado))
              between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end) and m.fecha + 3
          and case when nullif(btrim(r.ultimos4), '') is not null
                   then exists (select 1 from public.tarjetas t
                                 where t.ultimos4 = nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '')
                                   and t.activa and t.cuenta = m.cuenta)
                   when lower(btrim(coalesce(r.metodo_pago, ''))) = 'credito' then k.tipo = 'pasivo'
                   when lower(btrim(coalesce(r.metodo_pago, ''))) in ('debito', 'zelle') then k.tipo = 'activo'
                   else true end),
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
       select 0 as orden, null::date as f, null::uuid as mov, '0 resumen' as que, null::date as fecha_del_cargo, null::numeric as monto,
              null::text as dice_el_banco, null::text as cuenta_del_cargo, null::text as recibo_del_gasto, null::text as fecha_del_gasto,
              null::text as obra, null::text as co, null::text as cuenta_del_gasto,
              format('Con el arreglo pegado, de %s del banco que %s exacto con un gasto de Operaciones sin foto, ENTRARÍAN SOLOS %s (por %s) y ESPERARÍAN TU «ASÍ ES» %s. '
                     'Gastos sin foto que esperan: %s.%s%s Lo de «entra solo» está %s. Marcas de la base: puentes %s, banco %s, Bandeja %s%s.',
                     case (select count(*) from clas) when 1 then '1 cargo pendiente' else (select count(*) from clas) || ' cargos pendientes' end,
                     case (select count(*) from clas) when 1 then 'cuadra' else 'cuadran' end,
                     (select count(*) from clas where entra), '$' || to_char(coalesce((select sum(-monto) from clas where entra), 0), 'FM999,999,990.00'),
                     (select count(*) from clas where not entra),
                     coalesce((select sum(n) from cats), 0),
                     coalesce((select ' Con la regla de su categoría SIN CONFIRMAR (sus cargos no entran solos): ' || string_agg(format('%s (%s)', cat, n), ', ' order by n desc, cat) || '.'
                                 from cats where con_regla and not confirmada), ''),
                     coalesce((select ' Sin regla para su categoría (no se proponen): ' || string_agg(format('%s (%s)', case when cat = '' then 'sin categoría' else cat end, n), ', ' order by n desc, cat) || '.'
                                 from cats where not con_regla), ''),
                     case when (select solo from cfg) then 'encendido' else 'APAGADO: ninguno entraría solo' end,
                     m.c3, m.c6, m.c17,
                     case when m.c3 = 2026120901 and m.c6 = 2026121801 and m.c17 = 2026121803 then ' (las de antes del arreglo: bien)'
                          when m.c3 = 2026122001 and m.c6 = 2026122001 and m.c17 = 2026122001
                          then ' (OJO: el arreglo YA está pegado, y lo que vale ahora es lo que dice la Bandeja)'
                          else ' (OJO: no son las de antes del arreglo —2026120901, 2026121801 y 2026121803—: el arreglo no entraría así)' end) as por_que,
              null::text as para_revisar
         from marcas m
       union all
       select 1, c.mov_fecha, c.mov, '1 entraría solo', c.mov_fecha, -c.monto, c.descripcion,
              c.mov_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = c.mov_cuenta), ''),
              c.recibos, c.fechas, c.obras, case when c.con_co then c.cos end, c.cuentas,
              'entra con la obra, el CO y la cuenta de ese gasto, y queda enlazado a él',
              format('movimiento %s · recibos %s · %s', c.mov, c.recibos, c.clave)
         from clas c where c.entra
       union all
       select 2, c.mov_fecha, c.mov, '2 esperaría tu «Así es»', c.mov_fecha, -c.monto, c.descripcion,
              c.mov_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = c.mov_cuenta), ''),
              c.recibos, c.fechas, c.obras, case when c.con_co then c.cos end, c.cuentas,
              case c.clave
                when 'deshecho' then 'ya deshiciste su registro una vez, y lo deshecho no entra solo otra vez'
                when 'apagado' then 'entraría solo, pero lo de «entra solo» está apagado'
                when 'dos_gastos' then 'hay más de un gasto por ese monto, y la tarjeta pregunta cuál es'
                when 'otro_recibo' then 'hay además otro recibo por ese monto esperando un dato'
                when 'dos_cargos' then 'ese gasto cuadra con dos cargos del banco, y la tarjeta pregunta si es este'
                when 'ya_registrado' then 'ese gasto cuadra también con otro cargo que ya registraste a mano sin unirlo (el aviso de abajo), y la tarjeta pregunta si es este'
                when 'fecha_despues' then 'el gasto está fechado después del cargo'
                when 'sin_respaldo' then 'ni la tarjeta ni el nombre del comercio lo confirman (solo el monto y la fecha)'
                when 'regla_borrador' then 'la regla de su categoría está sin confirmar'
                when 'zelle' then 'es un Zelle'
                when 'otras_opciones' then 'el banco también lo ve como otra cosa (el pago a un proveedor o a un prestamista)'
                when 'conciliada' then 'el cargo cae dentro de una conciliación ya confirmada'
                when 'fue_duplicado' then 'este cargo se parecía a otro y dijiste que no era el mismo: se confirma de un toque'
                else 'se pregunta' end,
              format('movimiento %s · recibos %s · %s', c.mov, c.recibos, c.clave)
         from clas c where not c.entra
       union all
       select 3, y.mov_fecha, y.mov, '3 aviso: ya registrado sin su gasto', y.mov_fecha, -y.monto, y.descripcion,
              y.mov_cuenta || coalesce(' ' || (select k.nombre from public.cuentas k where k.codigo = y.mov_cuenta), ''),
              y.recibo::text, to_char(y.fecha, 'YYYY-MM-DD'), y.obra, y.co, null,
              'este cargo YA está registrado sin su gasto, y ese gasto sigue esperando. Si es la misma compra, deshaz ese registro en la Bandeja y dale «Así es» a su tarjeta'
                || case when y.tambien then '. OJO: ese mismo gasto cuadra además con un cargo pendiente de los de arriba (que por eso no entra solo: espera tu «Así es»): mira cuál de los dos cargos es su compra' else '' end,
              format('movimiento %s · recibos %s · ya_registrado', y.mov, y.recibo)
         from ya y)
select x.que, x.fecha_del_cargo, x.monto, x.dice_el_banco, x.cuenta_del_cargo, x.recibo_del_gasto, x.fecha_del_gasto, x.obra, x.co,
       x.cuenta_del_gasto, x.por_que, x.para_revisar
  from filas x
 order by x.orden, x.f, x.mov, x.recibo_del_gasto;
