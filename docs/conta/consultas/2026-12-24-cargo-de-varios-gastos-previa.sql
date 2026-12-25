-- =====================================================================
-- Consulta previa (24-dic-2026) · LOS CARGOS DEL BANCO QUE SON LA SUMA DE
-- VARIOS GASTOS (C-F47), Y OTRAS TRES COSAS QUE CAMBIAN CON EL MISMO
-- ARREGLO (C-F48, C-F49 y C-F50), mirado ANTES de pegarlo
-- (docs/conta/arreglos/2026-12-24-cargo-de-varios-gastos.sql).
--
-- SOLO LEE: no cambia nada y se puede correr las veces que haga falta, en
-- producción o en una copia. Se pega entera en el SQL Editor y se le da
-- Run. Es UNA sola sentencia (un select): no crea nada y no llama a nada
-- que escriba (solo a las tres marcas y a fn_fecha_miami,
-- fn_bandeja_contraparte, fn_bandeja_nombra_palabras y
-- fn_bandeja_nombra_cuadra, que solo leen, como las que ellas llaman, y ya
-- están en la base de antes), y corre igual dentro de una transacción de
-- solo lectura.
--
-- CUÁNDO. Con los arreglos del 23-dic ya pegados y antes de pegar este. SI
-- CONTESTA «relation "puente_en_banco" does not exist» (o que no existe una
-- función «fn_bandeja_nombra_…»), es que esos arreglos no están puestos: no
-- ha cambiado nada; se pegan primero, y después esta. Toca
-- antes «Casar otra vez» en la Bandeja. Y solo vale si nadie usa la app
-- entre leerla y pegar: si alguien anota un gasto, sube una foto o contesta
-- una tarjeta, se corre otra vez.
--
-- CON QUÉ ROL. Con el del SQL Editor corre. Con otro puede dar «permission
-- denied for function …» y no enseñar nada (nunca ceros que
-- engañen). Antes de correrla con una herramienta de solo lectura, prueba
-- con ella:
--   select public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version(), public.fn_fecha_miami(now()),
--          public.fn_bandeja_contraparte('CITY OF PRUEBA', null, -1, null, null), public.fn_bandeja_nombra_palabras('X', true),
--          public.fn_bandeja_nombra_cuadra(array['X'], array['X'], false)
-- Si da «permission denied», la pega el dueño y pasa lo que salga. Y con un
-- rol que no vea todas las filas saldría de menos: la fila «0 gastos sin
-- foto» tiene que contar los que se esperan.
--
-- SI TARDA. Con pocos gastos sin foto contesta en un segundo. Con más de
-- mil, y además muchos cargos ya registrados a mano, puede tardar minutos
-- (depende de cómo la base decida buscar) y el editor cortarla con
-- «canceling statement»: no pasa nada, solo lee. No insistas: las filas 6 y
-- 7 del archivo que se pega cuentan lo mismo que las «1», «2» y «6» de aquí,
-- por la regla nueva, y se ven al pegarlo. Lo único que se queda sin mirar
-- antes es la fila «3 resumen» (el 20 %): avisa y se mira aparte.
--
-- PARA QUÉ. Hasta hoy, un cargo del banco que pagó varios gastos a la vez (la
-- misma factura repartida en dos obras, por ejemplo) no se reconocía: si lo
-- registrabas a mano y después llegaban las fotos de esos gastos, el dinero
-- quedaba DOS VECES en el libro. Con el arreglo, la Bandeja lo propone o lo
-- pregunta. Esta consulta dice qué saldría con lo que hay hoy, y si ya hay
-- dinero dos veces.
--
-- QUÉ MIRAR EN CADA FILA (la columna `que` empieza por su número; `monto` es
-- el dinero y `detalle` lo cuenta). Cada gasto sale como «número de recibo ·
-- monto · obra (CO) · cuenta», con «con foto» si la tiene.
--   · «0 marcas»: tiene que decir «son las que espera el arreglo». Si dice
--     «NO SON…: para y avisa», no pegues nada y avisa.
--   · «0 gastos sin foto»: cuántos gastos esperan su foto y a cuántos les
--     falta algo. Los que no dicen su obra o su categoría no se reconocen
--     como parte de un cargo; los que no dicen su proveedor, casi nunca. Si
--     son muchos, complétalos en Operaciones. No detiene nada.
--   · «1 resumen» y «1 pendiente…»: los cargos SIN registrar que son una
--     suma. No hay que hacer nada: después de pegar, su tarjeta de la
--     Bandeja lo propone con un toque («lo propondría»), pregunta si son esos
--     porque algo no está claro («preguntaría si son esos», y la fila dice
--     qué), o pregunta cuáles son («preguntaría cuál»: el mismo cargo sale
--     en varias filas, una por cada manera de sumarlo). Mira solo si alguno
--     te extraña.
--   · «2 resumen» y «2 registrado…»: LO MÁS IMPORTANTE. Los cargos que ya
--     registraste a mano y que son la suma de gastos anotados. El monto del
--     resumen es el dinero que HOY está dos veces en el libro; los que dicen
--     «DOS VECES hoy» son esos. Los que dicen «lo preguntaría» están bien
--     hoy, pero se pondrían dos veces al subir las fotos. No lo arregles a
--     mano: después de pegar, salen arriba en la Bandeja y se contestan ese
--     mismo día, con un toque.
--   · «3 resumen» y «3 habría preguntado»: los recibos que el banco casó
--     solo. Con el arreglo se pregunta la primera vez que el nombre del
--     recibo y el que escribe el banco no se parecen, y se recuerda. Mira
--     dos cosas: que cada pareja de nombres de la lista sea de verdad el
--     mismo comercio (si no lo es, ese recibo está en el cargo de otra
--     tienda: avisa), y el tanto por ciento del resumen: SI PASA DEL 20 %,
--     no se pega todavía; se avisa y se decide.
--   · «4 dicho que no y casado»: dijiste que ese gasto y ese cargo eran dos
--     compras, y el banco los casó después igual. El arreglo no lo corrige
--     solo: hay que deshacer ese casado. Si no sale ninguna, no hay.
--   · «5 «es otra compra» a varios»: un toque tuyo descartó dos o más recibos
--     de una vez, y puede que la tarjeta te enseñara solo uno. Mira si
--     alguno de los de la lista sí era el de ese cargo. El arreglo no lo
--     corrige solo.
--   · «6 factura entera y por partes»: varios gastos con el mismo número de
--     factura, y uno suma justo lo que los demás juntos: parece la misma,
--     anotada entera y además repartida. Si es una sola compra, anula en
--     Operaciones el lado que no vale. Si dice «DE MÁS EN EL LIBRO», ya
--     entraron los dos lados y el monto es lo que sobra. Si de verdad son
--     compras distintas, no anules nada: después de pegar, la Bandeja lo
--     pregunta arriba (en rojo si ya entraron los dos lados: control 28), con
--     su botón, «Son 3 gastos distintos».
-- Las filas «resumen» salen siempre, aunque estén en 0. Las demás, solo si
-- hay algo.
-- =====================================================================
with recursive
  cor as (select coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01') as corte),
  -- 1. LOS CARGOS: pendientes, o registrados a mano sin ningún gasto enlazado; cada uno con su ventana (sus días, su cuenta, y los gastos
  --    de los que el dueño ya dijo que no lo suman —varios «no» de una vez—: dijo_no; dijo_uno, además, los que descartó uno a uno). Dos
  --    cargos con la misma ventana miran los mismos gastos: se cuentan una vez
  car as materialized (
    select c.*, dense_rank() over (order by c.cuenta, c.desde, c.fecha, c.dijo_no) as w
      from (select m.id, m.cuenta, m.fecha, -m.monto as total, k.tipo, case when m.estado = 'casado' then m.asiento_id end as reg,
                   case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end as desde,
                   coalesce((select array_agg(n.recibo_id order by n.recibo_id) from puente_en_banco n
                              where n.movimiento_id = m.id and n.origen = 'no' and n.suelto_el is null
                                and exists (select 1 from puente_en_banco o where o.movimiento_id = n.movimiento_id and o.origen = 'no' and o.suelto_el is null
                                                                              and o.creado_el = n.creado_el and o.motivo is not distinct from n.motivo and o.recibo_id <> n.recibo_id)), '{}') as dijo_no,
                   coalesce((select array_agg(n.recibo_id) from puente_en_banco n
                              where n.movimiento_id = m.id and n.origen = 'no' and n.suelto_el is null), '{}') as dijo_uno
              from movimientos_banco m
              join cuentas k on k.codigo = m.cuenta
             where m.monto < 0 and m.fecha >= (select z.corte from cor z)
               and case when m.estado = 'pendiente' then not (m.posible_duplicado_de is not null and m.duplicado is null)
                        when m.estado = 'casado' and m.casado_clase = 'clasificado' then exists (select 1 from asientos a where a.id = m.asiento_id and not (a.procedencia ? 'recibos_sin_foto')
                                            and a.camino not in ('reverso', 'reverso_automatico')
                                            and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso'))
                             and not exists (select 1 from puente_en_banco u where u.asiento_id = m.asiento_id and u.suelto_el is null and u.origen <> 'no')
                        else false end) c),
  ven as materialized (select c.w, c.cuenta, c.tipo, c.desde, c.fecha as hasta, c.dijo_no, min(c.total) as menor, max(c.total) as mayor from car c group by 1, 2, 3, 4, 5, 6),
  -- 2. LOS GASTOS DE ESOS DÍAS: con obra y cuenta, de tarjeta o de banco
  g0 as materialized (
    select r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
           p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, nullif(btrim(r.proveedor), '') as proveedor,
           coalesce('id:' || pa.proveedor_id::text, nullif(regexp_replace(lower(coalesce(r.proveedor, '')), '[^a-z0-9]', '', 'g'), '')) as pk,
           nullif(ltrim(upper(regexp_replace(coalesce(r.num_recibo, ''), '[^0-9A-Za-z]', '', 'g')), '0'), '') as num, nullif(btrim(r.ruta), '') as ruta,
           lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
           nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') as u4, r.estado <> 'sin_foto' as foto, r.contabilizado_en,
           left(nullif(btrim(regexp_replace(coalesce(r.notas, ''), '[[:space:]]+', ' ', 'g')), ''), 40) as nota
      from recibos r
      join proyectos p on p.id = btrim(r.proyecto_id)
      join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
      join cuentas kc on kc.codigo = mc.cuenta
      left join proveedores_alias pa on pa.alias = lower(btrim(regexp_replace(coalesce(r.proveedor, ''), '[[:space:]]+', ' ', 'g')))
     where r.estado in ('sin_foto', 'leido', 'conciliado') and r.total is not null and round(r.total, 2) > 0
       and coalesce(r.fecha, fn_fecha_miami(r.creado)) >= (select z.corte from cor z) - 45
       and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
       and kc.activa and kc.imputable
       and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))
       and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')),
  -- LO QUE LOS JUNTA: la misma foto; y del mismo proveedor, la misma factura o el mismo día
  k0 as materialized (
    select y.* from (
      select z.*, count(*) over (partition by z.gk) as n
        from (select 1 as cl, 'p|' || g.ruta as gk, g.id from g0 g where g.ruta is not null
              union all
              select 2, 'f|' || g.pk || '|' || g.num, g.id from g0 g where g.pk is not null and length(g.num) >= 3
              union all
              select 3, 'd|' || g.pk || '|' || g.fecha, g.id from g0 g where g.pk is not null) z) y
     where y.n >= 2),
  fp as materialized (
  -- (de 3 a 21 recibos del mismo proveedor y el mismo número, y uno es la suma exacta de todos los demás. «dentro»: ya está en el
  -- libro por su recibo, o enlazado a su cargo. Si el dueño confirmó que NO es la misma compra —partes:<el entero>—, no son nada)
  with b as (
    select r.id, round(r.total, 2) as total, r.contabilizado_en, r.estado <> 'anulado' as viva,
           ltrim(upper(regexp_replace(r.num_recibo, '[^0-9A-Za-z]', '', 'g')), '0') as num,
           coalesce('id:' || pa.proveedor_id::text, nullif(regexp_replace(lower(coalesce(r.proveedor, '')), '[^a-z0-9]', '', 'g'), '')) as pk
      from recibos r
      left join proveedores_alias pa on pa.alias = lower(btrim(regexp_replace(coalesce(r.proveedor, ''), '[[:space:]]+', ' ', 'g')))
     where r.estado in ('sin_foto', 'leido', 'conciliado', 'anulado') and r.num_recibo is not null and round(r.total, 2) > 0),
  h as (
    select b.*, count(*) over w as n, max(b.total) filter (where b.viva) over w as mayor
      from b where length(b.num) >= 3 and b.pk is not null
    window w as (partition by b.pk, b.num)),
  -- (falta: la entera menos las partes vivas; ha de ser cero o lo anulado: todo, todo sin repetidos, o uno)
  g as (
    select h.*, 2 * h.mayor - sum(h.total) filter (where h.viva) over w as falta,
           array_agg(h.total) filter (where not h.viva and h.total < h.mayor) over w as anul
      from h window w as (partition by h.pk, h.num)),
  -- (los que lo son: pocos. Solo de ellos se mira si ya están dentro)
  s as (
    select g.id, g.pk, g.num, g.total = g.mayor as es,
           g.contabilizado_en is not null
           or exists (select 1 from asientos a
                       where a.procedencia ? 'recibos_sin_foto'
                         and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', g.id))
                         and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso'))
           or exists (select 1 from puente_en_banco u join asientos a on a.id = u.asiento_id
                       where u.recibo_id = g.id and u.suelto_el is null and u.origen <> 'no'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')) as dentro
      from g where g.viva and g.n between 3 and 21
                   and (g.falta = 0 or g.falta = any (g.anul) or g.falta in (select sum(t) from unnest(g.anul) t union all select sum(distinct t) from unnest(g.anul) t)))
  select e.id as entero, p.id as parte, e.dentro as entero_dentro, p.dentro as parte_dentro
    from s e
    join s p on p.pk = e.pk and p.num = e.num and not p.es
   where e.es
     and not exists (select 1 from puente_revisados pr
                      where pr.tabla = 'recibos' and pr.codigo = 'duplicado' and pr.dato = 'partes:' || e.id)),
  -- 3. LOS QUE ESTÁN SUELTOS (se mira ANTES de contar cuántos son): ni enlazados, ni casados, ni descartados por c3, ni una parte de una
  --    factura que ya entró entera (o al revés). Con las cuentas en que caben: la de su tarjeta, y la de su línea si ya está en el libro
  lib as materialized (
    select g.*,
           case when g.dice_u4 then array(select t.cuenta from tarjetas t where t.ultimos4 = g.u4 and t.activa) end as ctas,
           case when g.metodo = 'credito' then 'pasivo' when g.metodo in ('debito', 'zelle') then 'activo' end as tp,
           (select coalesce(array_agg(l.cuenta) filter (where l.monto = -g.total), '{}') from asientos a join asiento_lineas l on l.asiento_id = a.id
             where a.id = g.contabilizado_en and a.camino not in ('reverso', 'reverso_automatico')
               and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso') having count(*) > 0) as en
      from g0 g
     where g.id in (select k.id from k0 k)
       -- (cada pregunta, por su indice y para ese gasto: en un «case» no se convierte en un cruce con toda la tabla)
       and case when exists (select 1 from asientos a
                              where a.procedencia ? 'recibos_sin_foto'
                                and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', g.id))
                                and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                                and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')) then false
                when exists (select 1 from puente_en_banco u join asientos a on a.id = u.asiento_id
                              where u.recibo_id = g.id and u.suelto_el is null and u.origen <> 'no'
                                and a.camino not in ('reverso', 'reverso_automatico')
                                and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')) then false
                when exists (select 1 from asientos a
                              where a.origen_tabla = 'recibos' and a.origen_id = g.id::text
                                and exists (select 1 from banco_casado_lineas bl where bl.asiento_id = a.id and bl.vigente)) then false
                when exists (select 1 from puente_documentos d
                              where d.tabla = 'recibos' and d.documento_id = g.id::text
                                and (d.estado = 'no_aplica' or d.codigo in ('duplicado', 'en_apertura', 'en_banco_cambio', 'fecha_antes_del_corte'))) then false
                when exists (select 1 from fp where fp.parte = g.id and fp.entero_dentro or fp.entero = g.id and fp.parte_dentro) then false
                else true end),
  -- 4. LOS QUE CABEN EN CADA VENTANA, por lo que los junta: sus días (con la misma foto o la misma factura, hasta 38 más atrás: la
  --    ferretería que cobra al despachar), su tarjeta o su forma de pago, y sin un «no» del dueño. De 2 a 20, y que lleguen al cargo
  gru as materialized (
    select v.w, k.gk, k.cl, array_agg(g.id order by g.id) as todos, sum(g.total) as suma, v.menor, v.mayor
      from ven v
      cross join lateral generate_series(v.desde - 38, v.hasta + 3, interval '1 day') d(dia)
      join lib g on g.fecha = d.dia::date
      join k0 k on k.id = g.id
     where (k.cl <= 2 or g.fecha >= v.desde)
       and (g.en is null or v.cuenta = any (g.en))
       and case when g.ctas is not null then v.cuenta = any (g.ctas) when g.tp is not null then v.tipo = g.tp else true end
       and g.id <> all (v.dijo_no)
     group by v.w, k.gk, k.cl, v.menor, v.mayor
    having count(*) between 2 and 20 and sum(g.total) >= v.menor),
  jue as materialized (
    select row_number() over () as j, x.todos, x.menor, x.mayor from (select u.todos, min(u.menor) as menor, max(u.mayor) as mayor from gru u group by u.todos) x),
  jn as materialized (
    select j.j, j.mayor, cardinality(j.todos) as nn, t.n as rn, g.id, g.total
      from jue j cross join lateral unnest(j.todos) with ordinality t(id, n) join lib g on g.id = t.id),
  -- 5. LAS SUMAS: con hasta 8 gastos, cada combinación de 2 o más (247 como mucho); con más, solo todos juntos
  sub (j, nn, mayor, ult, ids, suma) as (
    select x.j, x.nn, x.mayor, x.rn, array[x.id], x.total from jn x where x.nn <= 8 and x.total < x.mayor
    union all
    select s.j, s.nn, s.mayor, x.rn, s.ids || x.id, s.suma + x.total from sub s join jn x on x.j = s.j and x.rn > s.ult and s.suma + x.total <= s.mayor),
  comb as materialized (
    select s.j, s.ids, s.suma from sub s where cardinality(s.ids) >= 2
    union all
    select x.j, array_agg(x.id order by x.id), sum(x.total) from jn x where x.nn > 8 group by x.j),
  -- 6. CADA CARGO CON SU SUMA (la misma combinación por dos caminos —la factura y el día— es una sola: con la clase más fuerte)
  bien as materialized (
    select c.id, b.ids, min(u.cl) as cl,
           -- (¿son todos los que caben? Sin contar el otro lado de una factura entera y sus partes)
           bool_or(cardinality(b.ids) + (select count(*) from unnest(u.todos) t(id)
                                          where t.id <> all (b.ids)
                                            and exists (select 1 from fp where fp.entero = t.id and fp.parte = any (b.ids) or fp.parte = t.id and fp.entero = any (b.ids)))
                   = cardinality(u.todos)) as ent
      from car c
      join gru u on u.w = c.w
      join jue j on j.todos = u.todos
      join comb b on b.j = j.j and b.suma = c.total
     where not exists (select 1 from fp where fp.entero = any (b.ids) and fp.parte = any (b.ids))
     group by c.id, b.ids),
  fin as materialized (
    select c.*, b.ids, b.cl, b.ent,
           -- (y si esos gastos son las partes de una factura que también está anotada entera: cuál es la entera)
           (select e.entero from (select f.entero, array_agg(f.parte order by f.parte) as ps from fp f group by f.entero) e where e.ps = b.ids limit 1) as entero
      from bien b join car c on c.id = b.id),
  sumas (mov, reg, partes, clase, entera, lejos, otro, entero) as (
  select c.id, c.reg,
         (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('recibo', g.id, 'fecha', g.fecha, 'total', g.total, 'proyecto_id', g.proyecto_id,
                                                                'obra', g.obra, 'co', g.co, 'cuenta', g.cuenta, 'proveedor', g.proveedor,
                                                                'num', g.num, 'nota', g.nota, 'foto', case when g.foto then true end,
                                                                'libro', case when g.en is not null then true end)) order by g.id)
            from lib g where g.id = any (c.ids)),
         (array['foto', 'factura', 'dia'])[c.cl], c.ent,
         exists (select 1 from lib g where g.id = any (c.ids) and g.fecha < c.desde),
         -- (OTRO CARGO de ese mismo monto, a 10 días o menos y en CUALQUIER cuenta en que esos gastos quepan, pendiente o registrado a
         -- mano sin ellos: pueden ser de aquel)
         exists (select 1 from movimientos_banco o join cuentas ko on ko.codigo = o.cuenta
                  where o.id <> c.id and o.monto = -c.total and o.fecha between c.fecha - 10 and c.fecha + 10
                    and (o.estado = 'pendiente'
                         or o.estado = 'casado' and o.casado_clase = 'clasificado'
                            and exists (select 1 from asientos a where a.id = o.asiento_id and not (a.procedencia ? 'recibos_sin_foto'))
                            and not exists (select 1 from puente_en_banco u where u.asiento_id = o.asiento_id and u.suelto_el is null and u.origen <> 'no'))
                    and not exists (select 1 from lib g
                                     where g.id = any (c.ids)
                                       and (not (g.fecha between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3 else o.fecha - 7 end)
                                                                 - case when c.cl <= 2 then 38 else 0 end and o.fecha + 3)
                                            or not (g.en is null or o.cuenta = any (g.en))
                                            or not case when g.ctas is not null then o.cuenta = any (g.ctas) when g.tp is not null then ko.tipo = g.tp else true end
                                            or exists (select 1 from puente_en_banco n join puente_en_banco n2 on n2.movimiento_id = n.movimiento_id and n2.origen = 'no'
                                                                                             and n2.suelto_el is null and n2.creado_el = n.creado_el and n2.motivo is not distinct from n.motivo
                                                                                             and n2.recibo_id <> n.recibo_id
                                                        where n.recibo_id = g.id and n.movimiento_id = o.id and n.origen = 'no' and n.suelto_el is null)))),
         c.entero
    from fin c
   where -- (y el gasto EXACTO manda, aunque le falte la obra: con uno solo de ese monto, suelto, que quepa, la pregunta es la de siempre.
         -- Salvo que sea la factura entera de esas mismas partes: entonces la pregunta es «la entera o sus partes»)
         not exists (
           select 1 from recibos r
            where round(r.total, 2) = c.total and coalesce(r.fecha, fn_fecha_miami(r.creado)) between c.desde and c.fecha + 3
              and r.id is distinct from c.entero and r.id <> all (c.dijo_uno)
              and r.estado in ('sin_foto', 'leido', 'conciliado') and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
              and case when nullif(btrim(r.ultimos4), '') is not null
                       then exists (select 1 from tarjetas t where t.ultimos4 = right(regexp_replace(r.ultimos4, '[^0-9]', '', 'g'), 4) and t.activa and t.cuenta = c.cuenta)
                       when lower(btrim(coalesce(r.metodo_pago, ''))) = 'credito' then c.tipo = 'pasivo'
                       when lower(btrim(coalesce(r.metodo_pago, ''))) in ('debito', 'zelle') then c.tipo = 'activo'
                       else true end
              and not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = r.id::text
                                                                        -- (ni la factura entera que espera porque ya está por partes)
                                                                        and (d.estado = 'no_aplica' or d.codigo = 'duplicado'))
              and not exists (select 1 from asientos a join banco_casado_lineas bl on bl.asiento_id = a.id and bl.vigente
                               where a.origen_tabla = 'recibos' and a.origen_id = r.id::text))
     -- (y si CADA gasto tiene su propio cargo pendiente por su monto, no es una suma: es cada uno con el suyo)
     and exists (select 1 from lib g
                  where g.id = any (c.ids)
                    and not exists (select 1 from movimientos_banco o join cuentas ko on ko.codigo = o.cuenta
                                     where o.estado = 'pendiente' and o.monto = -g.total and o.id <> c.id
                                       and (g.en is null or o.cuenta = any (g.en))
                                       and case when g.ctas is not null then o.cuenta = any (g.ctas) when g.tp is not null then ko.tipo = g.tp else true end
                                       and g.fecha between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3
                                                                 else o.fecha - 7 end) and o.fecha + 3))
   order by c.fecha, c.id, c.ids),
  -- ¿NOMBRA EL BANCO A ESA TIENDA? (la misma regla que la de los recibos, abajo)
  nom as materialized (
    select z.mov, z.proveedor,
           coalesce(coalesce(fn_bandeja_nombra_cuadra(z.pp, z.bb, false), false)
             or coalesce(z.c >= 2 and length(z.x) >= 8 and left(z.y, length(z.x)) = z.x
                         or (z.n >= 10 and left(z.x, 10) = left(z.y, 10) or z.n between 4 and 9 and left(z.x, z.n) = left(z.y, z.n))
                            and fn_bandeja_nombra_cuadra(z.pp, z.pp, false), false), false) as nombra
      from (select w.*, least(length(w.x), length(w.y)) as n
              from (select n1.*, (select string_agg(ltrim(t.w, '='), '' order by t.n) from unnest(n1.pp) with ordinality t(w, n) where t.w !~ '^[~+]') as x,
                           (select count(*) from unnest(n1.pp) t(w) where t.w !~ '^[~+]' and length(ltrim(t.w, '=')) >= 2) as c,
                           (select string_agg(ltrim(t.w, '='), '' order by t.n) from unnest(n1.bb) with ordinality t(w, n) where t.w !~ '^[~+]') as y
                      from (select d.mov, d.proveedor, fn_bandeja_nombra_palabras(regexp_replace(d.proveedor, '[[:space:]]*#[[:space:]]*[0-9]+[[:space:]]*$', ''), true) as pp,
                                   fn_bandeja_nombra_palabras(case when c.k->>'clase' = 'zelle_a' and c.k ? 'clave' then c.k->>'nombre' else m.desc_norm end, false) as bb
                              from (select distinct s.mov, s.partes->0->>'proveedor' as proveedor from sumas s) d
                              join movimientos_banco m on m.id = d.mov
                              cross join lateral (select fn_bandeja_contraparte(m.desc_norm, null, -1, null, null) as k) c) n1) w) z),
  s1 as (
    select s.*, n.nombra, bool_or(n.nombra) over (partition by s.mov) as alguna
      from sumas s join nom n on n.mov = s.mov and n.proveedor is not distinct from s.partes->0->>'proveedor'),
  s2 as (
    select s.mov, s.reg, m.fecha, -m.monto as monto, m.descripcion, count(*) over (partition by s.mov) as maneras,
           s.nombra and s.entera and not s.lejos and not s.otro and s.entero is null as claro,
           case s.clase when 'foto' then 'misma foto' when 'factura' then 'misma factura' else 'mismo día' end
           || case when s.entera then '' else ', no son todos los del grupo' end || case when s.lejos then ', con alguno de días antes' else '' end
           || case when s.otro then ', hay otro cargo del mismo monto' else '' end || case when s.nombra then '' else ', el banco no nombra esa tienda' end || coalesce(', y la misma factura está además entera (recibo ' || s.entero || ')', '') as por,
           (select string_agg(format('%s · %s · %s%s · %s%s', x->>'recibo', to_char((x->>'total')::numeric, 'FM999,990.00'), x->>'obra',
                                     coalesce(' (' || (x->>'co') || ')', ''), x->>'cuenta', case when x ? 'foto' then ' · con foto' else '' end), ' + ')
              from jsonb_array_elements(s.partes) x) as son,
           (select sum((x->>'total')::numeric) from jsonb_array_elements(s.partes) x
             where exists (select 1 from asientos a where a.origen_tabla = 'recibos' and a.origen_id = x->>'recibo' and a.camino not in ('reverso', 'reverso_automatico')
                              and not exists (select 1 from asientos y where y.reversa_a = a.id and y.camino = 'reverso'))) as dentro,
           exists (select 1 from periodos pe where m.fecha between pe.desde and pe.hasta and pe.estado = 'cerrado') as cerrado
      -- (de varias tiendas, si el banco nombra a una, las maneras de las otras no se ofrecen)
      from s1 s join movimientos_banco m on m.id = s.mov
     where s.reg is not null or s.nombra or not s.alguna),
  r1 as (
    select distinct m.id as mov, m.fecha, -m.monto as monto, m.descripcion, r.proveedor, k.automatico,
           regexp_replace(lower(coalesce(r.proveedor, '')), '[^a-z0-9]', '', 'g') || '|' || coalesce(c.k->>'clave', m.desc_norm) as pareja,
           fn_bandeja_nombra_palabras(regexp_replace(r.proveedor, '[[:space:]]*#[[:space:]]*[0-9]+[[:space:]]*$', ''), true) as pp,
           fn_bandeja_nombra_palabras(case when c.k->>'clase' = 'zelle_a' and c.k ? 'clave' then c.k->>'nombre' else m.desc_norm end, false) as bb
      from banco_casados k
      join movimientos_banco m on m.id = k.movimiento_id
      join banco_casado_lineas l on l.casado_id = k.id and l.vigente
      join asientos a on a.id = l.asiento_id and a.origen_tabla = 'recibos'
      join recibos r on r.id::text = a.origen_id
      cross join lateral (select fn_bandeja_contraparte(m.desc_norm, null, -1, null, null) as k) c
     where k.deshecho_el is null and k.clase = 'recibo' and k.automatico
       and (select count(*) from banco_casado_lineas l2 where l2.casado_id = k.id and l2.vigente) = 1),
  r2 as (
    select z.*, coalesce(fn_bandeja_nombra_cuadra(z.pp, z.bb, false), false)
             or coalesce(z.c >= 2 and length(z.x) >= 8 and left(z.y, length(z.x)) = z.x
                         or (z.n >= 10 and left(z.x, 10) = left(z.y, 10) or z.n between 4 and 9 and left(z.x, z.n) = left(z.y, z.n))
                            and fn_bandeja_nombra_cuadra(z.pp, z.pp, false), false) as nombra
      from (select w.*, least(length(w.x), length(w.y)) as n
              from (select r1.*, (select string_agg(ltrim(t.w, '='), '' order by t.n) from unnest(r1.pp) with ordinality t(w, n) where t.w !~ '^[~+]') as x,
                           (select count(*) from unnest(r1.pp) t(w) where t.w !~ '^[~+]' and length(ltrim(t.w, '=')) >= 2) as c,
                           (select string_agg(ltrim(t.w, '='), '' order by t.n) from unnest(r1.bb) with ordinality t(w, n) where t.w !~ '^[~+]') as y from r1) w) z),
  -- la misma factura entera y por partes: 3 o más recibos vivos del mismo proveedor y número, y el mayor es la suma de los demás
  f1 as (select z.id, round(z.total, 2) as total, z.num_recibo, z.proveedor,
                exists (select 1 from asientos a where a.origen_tabla = 'recibos' and a.origen_id = z.id::text and a.camino not in ('reverso', 'reverso_automatico')
                           and not exists (select 1 from asientos y where y.reversa_a = a.id and y.camino = 'reverso')) as libro,
                coalesce('id:' || pa.proveedor_id::text, nullif(regexp_replace(lower(coalesce(z.proveedor, '')), '[^a-z0-9]', '', 'g'), '')) || '#' ||
                nullif(ltrim(upper(regexp_replace(coalesce(z.num_recibo, ''), '[^0-9A-Za-z]', '', 'g')), '0'), '') as g
           from recibos z left join proveedores_alias pa on pa.alias = lower(btrim(regexp_replace(coalesce(z.proveedor, ''), '[[:space:]]+', ' ', 'g')))
          where z.estado in ('sin_foto', 'leido', 'conciliado') and round(z.total, 2) > 0
            and coalesce(z.fecha, fn_fecha_miami(z.creado)) >= (select k.corte from cor k) - 45),
  f2 as (select x.g, min(x.proveedor) as prov, min(x.num_recibo) as num, max(x.total) as mayor,
                count(*) filter (where x.libro) as n_libro, sum(x.total) filter (where x.libro) as en_libro,
                string_agg(x.id || ' · ' || to_char(x.total, 'FM999,990.00') || case when x.libro then ' (en el libro)' else ' (espera)' end, ' + ' order by x.total desc, x.id) as todos
           from f1 x where x.g is not null group by x.g having count(*) between 3 and 21 and sum(x.total) = 2 * max(x.total))
select o.orden, o.que, o.fecha, o.monto, o.detalle from (
  select 0 as orden, '0 marcas' as que, null::date as fecha, null::numeric as monto,
         format('c3 %s · c6 %s · c17 %s%s', fn_puente_version(), fn_banco_version(), fn_bandeja_version(),
                case when (fn_puente_version(), fn_banco_version(), fn_bandeja_version()) = (2026122301, 2026122301, 2026122301) then ' · son las que espera el arreglo'
                     else ' · NO SON las que espera el arreglo (2026122301): para y avisa' end) as detalle
  union all
  select 0, '0 gastos sin foto', null, sum(round(r.total, 2)),
         format('%s esperan su foto; %s traen número de factura; %s sin proveedor (solo suman si comparten la foto); %s con la obra o la categoría sin poner (esos no cuentan para una suma hasta que se completen)', count(*),
                count(*) filter (where length(coalesce(nullif(ltrim(regexp_replace(coalesce(r.num_recibo, ''), '[^0-9A-Za-z]', '', 'g'), '0'), ''), '')) >= 3),
                count(*) filter (where nullif(btrim(coalesce(r.proveedor, '')), '') is null),
                count(*) filter (where nullif(btrim(coalesce(r.categoria, '')), '') is null or not exists (select 1 from proyectos p where p.id = btrim(r.proyecto_id))))
    from recibos r where r.estado = 'sin_foto' and coalesce(r.fecha, fn_fecha_miami(r.creado)) >= (select z.corte from cor z) - 15
  union all
  select 1, '1 resumen', null, coalesce(sum(t.monto), 0), format('%s cargos pendientes son la suma de varios gastos', count(*)) from (select distinct mov, monto from s2 where reg is null) t
  union all
  select 1, case when maneras > 1 then '1 pendiente: preguntaría cuál' when claro then '1 pendiente: lo propondría' else '1 pendiente: preguntaría si son esos' end, fecha, monto,
         descripcion || ' = ' || son || ' · ' || por || case when dentro is not null then ' · ' || dentro || ' ya está en el libro por su recibo y se queda como está (el cargo se casa con esa línea; solo entra lo que falta)' else '' end
         || case when cerrado then ' · mes cerrado: entraría con la fecha del primer día abierto' else '' end from s2 where reg is null
  union all
  select 2, '2 resumen', null, coalesce(sum(t.dentro), 0), format('%s cargos ya registrados a mano son una suma; en %s hay dinero DOS VECES hoy (el monto de esta fila)', count(*), count(t.dentro))
    from (select mov, max(dentro) as dentro from s2 where reg is not null group by mov) t
  union all
  select 2, case when dentro is not null then '2 registrado: DOS VECES hoy' else '2 registrado: lo preguntaría' end, fecha, monto,
         descripcion || ' = ' || son || ' · ' || por || coalesce(' · dos veces: ' || dentro, '') || case when cerrado then ' · mes cerrado' else '' end from s2 where reg is not null
  union all
  select 3, '3 resumen', null, coalesce(sum(monto) filter (where not nombra), 0),
         format('%s recibos casados solos; con la regla nueva se habrían preguntado %s (%s %%); y como cada pareja de nombres se pregunta una sola vez, son %s preguntas', count(*), count(*) filter (where not nombra),
                coalesce(round(100.0 * count(*) filter (where not nombra) / nullif(count(*), 0), 1), 0), count(distinct pareja) filter (where not nombra)) from r2
  union all
  select 3, '3 habría preguntado', fecha, monto, format('el recibo dice «%s» y el banco escribe «%s»', coalesce(proveedor, '(sin proveedor)'), descripcion) from r2 where not nombra
  union all
  select 4, '4 dicho que no y casado', m.fecha, -m.monto, format('%s · gasto %s: el dueño dijo que eran dos compras y están casados', m.descripcion, n.recibo_id)
    from puente_en_banco n join movimientos_banco m on m.id = n.movimiento_id
    join banco_casado_lineas l on l.vigente join banco_casados k on k.id = l.casado_id and k.deshecho_el is null and k.movimiento_id = m.id
    join asientos a on a.id = l.asiento_id and a.origen_tabla = 'recibos' and a.origen_id = n.recibo_id::text
   where n.origen = 'no' and n.suelto_el is null
  union all
  select 5, '5 «es otra compra» a varios', m.fecha, -m.monto,
         format('%s · se descartaron %s recibos de una vez: %s. ¿Los viste todos al contestar?', m.descripcion, count(*),
                string_agg(format('%s de %s (%s)', r.id, coalesce(r.proveedor, '(sin proveedor)'), coalesce(r.fecha, fn_fecha_miami(r.creado))), ' · ' order by r.id))
    from movimientos_banco m
    cross join lateral jsonb_array_elements_text(case when jsonb_typeof(m.propuesta->'descartados') = 'array' then m.propuesta->'descartados' else '[]' end) q(v)
    join asientos a on a.id::text = split_part(q.v, ':', 1) and a.origen_tabla = 'recibos'
    join recibos r on r.id::text = a.origen_id
   where m.estado = 'casado' and round(r.total, 2) = -m.monto
   group by m.id, m.descripcion, m.fecha, m.monto having count(*) >= 2
  union all
  select 6, case when coalesce(en_libro, 0) > mayor then '6 factura entera y por partes: DE MÁS EN EL LIBRO' else '6 factura entera y por partes' end, null,
         case when coalesce(en_libro, 0) > mayor then en_libro - mayor else mayor end, format('%s #%s: %s', prov, num, todos) from f2
  ) o
 order by o.orden, (o.que like '%resumen') desc, (o.que like '0 marcas') desc, o.fecha nulls first, o.monto;
