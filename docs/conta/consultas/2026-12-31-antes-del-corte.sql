-- =====================================================================
-- Consulta previa (31-dic-2026) · ¿SE PUEDE DEJAR QUE LA APP EMPIECE A
-- FACTURAR EL 1 DE ENERO? Acompaña a docs/conta/decision-1-enero.md.
--
-- PARA QUÉ. Mira de una vez lo que la hoja de decisión pide comprobar en la
-- base: los ajustes, si ya salió un PDF, si queda viva la factura del
-- ensayo, los hitos que quizá ya se cobraron dentro de QuickBooks, las obras
-- donde «Cobrado» no cuadra (no llega a sus facturas cobradas, o pasa de
-- todas juntas: los dos casos de la señal de la ficha; y también si la obra
-- no tiene ninguna factura y le quedan hitos por facturar, que la ficha no
-- lo avisa), y las obras donde la retención se descontaría dos veces (o
-- ninguna).
--
-- SOLO LEE: es UNA sola sentencia (un select). No crea, no cambia y no borra
-- nada, no llama a ninguna función de la app y corre igual dentro de una
-- transacción de solo lectura. Se puede correr las veces que haga falta.
--
-- CUÁNDO. El 31 de diciembre, con el ensayo hecho y su factura anulada.
-- También sirve antes, para ir arreglando fichas, y en enero antes de
-- facturar una obra por primera vez. Se pega entera en el SQL Editor y se le
-- da Run.
--
-- CON QUÉ ROL. Con el del SQL Editor. A propósito lee las TABLAS y no las
-- vistas de facturación (v_emision_estado, v_emision_obras,
-- v_emision_control): esas vistas miran quién tiene abierta la app y, desde
-- fuera de ella, a ciertos roles les salen VACÍAS y sin decir por qué, que
-- parece «todo bien» y no lo es. Las tablas también tienen su candado (solo
-- las ve el dueño): por eso la fila 1 cuenta las obras, los hitos y las
-- facturas que ve este usuario. Si no ve nada, sale esa fila sola con PARA; y
-- si cuenta menos de las que hay en la app, lo demás no vale. Con otros roles
-- da «permission denied for table …» y no enseña nada.
--
-- CÓMO SE LEE la columna «dice»:
--   PARA   con eso no se deja el corte en el 1 de enero hasta arreglarlo (o
--          no se factura esa obra).
--   MIRA   hay que mirarlo en la ficha o en QuickBooks; puede estar bien.
--   BIEN   comprobado.
--   DATO   para cotejar con QuickBooks.
--
-- LO QUE NO PUEDE VER: si el correo llega, si Stripe crea el enlace y si a
-- una obra le falta una factura que solo está en QuickBooks (para eso son
-- las filas DATO de la parte 6). Lo primero lo dice el ensayo.
--
-- LO QUE SALE es de obras de verdad: no se copia en este repositorio.
-- =====================================================================
with
hoy as (select (now() at time zone 'America/New_York')::date as hoy),
cfg as (select * from public.emision_config where id = 1),
-- las facturas vivas; de_la_app = la emitió la app (las demás son de la época de QuickBooks)
fac as (
  select f.id, f.proyecto_id, f.num, f.fecha, round(f.monto, 2) as monto, coalesce(f.pagada, false) as pagada, f.hito_id,
         coalesce(f.retencion, 0) as retencion,
         exists (select 1 from public.emision_documentos d where d.factura_id = f.id) as de_la_app
    from public.facturas f where f.estado <> 'anulada'),
-- un hito que la app dejaría facturar: pendiente, con monto y sin factura viva suya
hi as (
  select h.id, h.proyecto_id, btrim(h.titulo) as titulo, coalesce(round(h.monto, 2), 0) as monto,
         btrim(h.titulo) ~* '\m(retainage|retenci[oó]n|retenid[oa]|holdback)' as es_ret,
         coalesce(h.estado, 'pendiente') = 'pendiente' and coalesce(round(h.monto, 2), 0) > 0
           and not exists (select 1 from fac f where f.hito_id = h.id)
           and not exists (select 1 from public.emision_documentos d join fac f on f.id = d.factura_id
                            where d.hito_id = h.id and d.estado = 'emitida' and d.anulado_el is null) as facturable
    from public.hitos h),
-- la retención con la que saldría la próxima factura: la puesta en la obra o, si no hay, la de su estimado (que se guarda en fracción)
ob as (
  select p.id, p.id || ' · ' || left(p.nombre, 30) as obra, round(fp.contrato, 2) as contrato, round(coalesce(fp.cobrado, 0), 2) as cobrado,
         fp.cobrado is not null as con_dinero,
         eo.retencion_pct is not null as ret_de_obra,
         coalesce(eo.retencion_pct,
                  (select round(e.retencion_pct * 100, 2) from public.estimados e
                    where e.proyecto_id = p.id and coalesce(e.retencion_pct, 0) > 0
                    order by (e.estado = 'convertido') desc, e.id desc limit 1), 0) as ret_pct,
         (select count(*) from hi where hi.proyecto_id = p.id and hi.facturable) as n_fact,
         (select coalesce(sum(hi.monto), 0) from hi where hi.proyecto_id = p.id and hi.facturable) as m_fact,
         (select count(*) from hi where hi.proyecto_id = p.id and hi.es_ret) as n_ret,
         (select coalesce(sum(hi.monto), 0) from hi where hi.proyecto_id = p.id and not hi.es_ret) as sin_ret,
         (select count(*) from fac f where f.proyecto_id = p.id) as n_fac,
         (select coalesce(sum(f.monto), 0) from fac f where f.proyecto_id = p.id) as m_fac,
         (select count(*) from fac f where f.proyecto_id = p.id and f.hito_id is null and not f.de_la_app) as n_sin_hito,
         (select coalesce(sum(f.monto), 0) from fac f where f.proyecto_id = p.id and f.pagada and f.num <> '1110') as m_pagadas,
         (select coalesce(sum(f.monto), 0) from fac f where f.proyecto_id = p.id and f.num <> '1110') as m_todas,
         (select count(*) from fac f where f.proyecto_id = p.id and f.retencion > 0) as n_con_ret,
         (select coalesce(sum(l.monto), 0) from fac f
            join public.asiento_lineas l on l.partida_tabla = 'facturas' and l.partida_id = f.id::text
           where f.proyecto_id = p.id and l.cuenta = (select c.cuenta from public.puente_cuentas c where c.rol = 'retencion_cxc')) as retenido
    from public.proyectos p
    left join public.finanzas_proyecto fp on fp.proyecto_id = p.id
    left join public.emision_obras eo on eo.proyecto_id = p.id),
filas (parte, n, dice, obra, que, detalle) as (
  -- 1 · ¿se ve todo?
  select 1, 1, case when c.o = 0 or c.f = 0 or c.h = 0 then 'PARA' else 'BIEN' end, '(general)', 'Lo que ve este usuario',
         format('%s obras, %s hitos y %s facturas vivas.%s', c.o, c.h, c.f,
                case when c.o = 0 or c.f = 0 or c.h = 0 then ' Falta alguno: este usuario no ve los datos. Córrela en el SQL Editor.'
                     else ' Si son menos de las que hay en la app, lo de abajo no vale.' end)
    from (select (select count(*) from public.proyectos) as o, (select count(*) from public.hitos) as h, (select count(*) from fac) as f) c
  -- 2 · los ajustes y el corte
  union all
  select 2, 1, 'PARA', '(general)', 'Los ajustes de facturación', 'No se ve la fila de los ajustes: o falta la capa de facturación, o este usuario no la ve.'
   where not exists (select 1 from cfg)
  union all
  select 2, 2, case when cfg.corte = date '2027-01-01' then 'BIEN' else 'MIRA' end, '(general)', 'El corte',
         format('La app factura desde el %s. Hoy en Miami es %s: la factura sale por %s.%s', cfg.corte, hoy.hoy,
                case when hoy.hoy >= cfg.corte then 'la app' else 'QuickBooks' end,
                case when cfg.corte < date '2027-01-01' then ' Es el corte del ensayo: devuélvelo al 1 de enero de 2027.'
                     when cfg.corte > date '2027-01-01' then ' Está puesto para después del 1 de enero.' else '' end)
    from cfg, hoy
  union all
  select 2, 3, case when x.falta = '' then 'BIEN' else 'PARA' end, '(general)', 'Los ajustes de facturación',
         case when x.falta = '' then 'Están el nombre de la empresa y el «How to pay».' else 'Falta ' || x.falta || ' (Facturas → Ajustes): sin eso no se emite ninguna factura.' end
    from (select concat_ws(' y ', case when coalesce(btrim(cfg.empresa ->> 'nombre'), '') = '' then 'el nombre de la empresa' end,
                                  case when coalesce(btrim(cfg.como_pagar), '') = '' then 'el «How to pay»' end) as falta from cfg) x
  -- 3 · el ensayo
  union all
  select 3, 1, case when x.n > 0 then 'BIEN' else 'PARA' end, '(general)', 'El PDF del ensayo',
         case when x.n > 0 then format('Se hicieron %s PDF desde la app, el último el %s.', x.n, x.ultimo)
              else 'Todavía no salió ningún PDF de la app: el ensayo no está hecho. Es lo único que no tiene rodeo.' end
    from (select count(*) as n, (max(creado_el) at time zone 'America/New_York')::date as ultimo from public.emision_pdfs) x
  union all
  select 3, 2, 'PARA', '(general)', 'Factura de la app viva con fecha de antes del 1 de enero: ' || d.numero,
         'Si es la del ensayo, anúlala con su nota de crédito.'
    from public.emision_documentos d where d.estado = 'emitida' and d.anulado_el is null and d.fecha < date '2027-01-01'
  union all
  select 3, 3, 'BIEN', '(general)', 'La factura del ensayo', 'No queda ninguna factura de la app viva con fecha de antes del 1 de enero.'
   where not exists (select 1 from public.emision_documentos d where d.estado = 'emitida' and d.anulado_el is null and d.fecha < date '2027-01-01')
  -- 4 · lo que quizá ya se cobró dentro de QuickBooks
  union all
  select 4, 1, 'PARA', ob.obra, 'Hito que quizá YA se facturó en QuickBooks',
         format('Hito #%s «%s» de %s, pendiente; y la factura %s (%s) es de %s y no tiene hito. La app lo dejaría facturar otra vez.',
                hi.id, left(hi.titulo, 44), to_char(hi.monto, 'FM999,999,990.00'), f.num, coalesce(f.fecha::text, 'sin fecha'), to_char(f.monto, 'FM999,999,990.00'))
    from hi join ob on ob.id = hi.proyecto_id
    join fac f on f.proyecto_id = hi.proyecto_id and f.hito_id is null and not f.de_la_app and abs(f.monto - hi.monto) <= 1
   where hi.facturable
  union all
  select 4, 2, 'MIRA', ob.obra, 'Hitos pendientes en una obra con facturas sin hito',
         format('%s hito(s) por facturar (%s) y %s factura(s) de QuickBooks sin hito. Una puede llevar dentro uno de esos hitos: mírala antes de facturarlos.',
                ob.n_fact, to_char(ob.m_fact, 'FM999,999,990.00'), ob.n_sin_hito)
    from ob where ob.n_fact > 0 and ob.n_sin_hito > 0
  union all
  select 4, 3, case when ob.n_fact > 0 then 'PARA' else 'MIRA' end, ob.obra, '«Cobrado» no llega a lo que suman sus facturas cobradas',
         format('«Cobrado» dice %s y sus facturas cobradas suman %s: faltan %s.%s', to_char(ob.cobrado, 'FM999,999,990.00'),
                to_char(ob.m_pagadas, 'FM999,999,990.00'), to_char(ob.m_pagadas - ob.cobrado, 'FM999,999,990.00'),
                case when ob.n_fact > 0 then ' Y tiene hitos por facturar: comprueba que ninguno se cobró ya dentro de otra factura.' else '' end)
    from ob where ob.con_dinero and ob.m_pagadas - ob.cobrado > 0.02
  union all
  select 4, 4, 'MIRA', ob.obra, '«Cobrado» pasa de lo que suman todas sus facturas',
         format('«Cobrado» dice %s y todas sus facturas juntas suman %s: sobran %s sin ninguna factura detrás.%s', to_char(ob.cobrado, 'FM999,999,990.00'),
                to_char(ob.m_todas, 'FM999,999,990.00'), to_char(ob.cobrado - ob.m_todas, 'FM999,999,990.00'),
                case when ob.n_fact > 0 then ' Y tiene hitos por facturar: si ese dinero no es de un hito marcado «Ya cobré sin factura», puede faltar en la ficha una factura que solo está en QuickBooks. Compárala con QuickBooks antes de facturarlos.' else '' end)
    from ob where (ob.n_fac > 0 or ob.n_fact > 0) and ob.cobrado - ob.m_todas > 0.02
  -- 5 · la retención
  union all
  select 5, 1, 'PARA', ob.obra, 'La retención se descontaría DOS VECES',
         format('Saldría con %s %% (%s) y %s. Pon 0 en Facturas → la obra → Retención → «Cambiar», y déjalo en 0.', trim_scale(ob.ret_pct),
                case when ob.ret_de_obra then 'puesta en la obra' else 'la de su estimado' end,
                case when ob.n_ret > 0 then 'ya tiene su hito de retención aparte' else 'sus hitos ya vienen rebajados' end)
    from ob where ob.ret_pct > 0 and ob.n_fact > 0
     and (ob.n_ret > 0 or (ob.contrato > 0 and abs(ob.sin_ret - round(ob.contrato * (1 - ob.ret_pct / 100), 2)) <= 1))
  union all
  select 5, 2, 'MIRA', ob.obra, 'Antes se le retenía, y la próxima factura saldría sin retención',
         format('%s factura(s) con retención; retenido por cobrar: %s; retención de la obra en la app: 0. Si le siguen reteniendo y sus hitos están enteros, pon su porcentaje.',
                ob.n_con_ret, to_char(ob.retenido, 'FM999,999,990.00'))
    from ob where ob.ret_pct = 0 and ob.n_ret = 0 and (ob.n_con_ret > 0 or ob.retenido <> 0)
  -- 6 · para cotejar con QuickBooks
  union all
  select 6, 1, 'DATO', ob.obra, 'Lo facturado según la app',
         format('%s factura(s) por %s · contrato: %s · %s hito(s) por facturar (%s). Tiene que ser lo mismo que diga QuickBooks de ese cliente y esa obra.',
                ob.n_fac, to_char(ob.m_fac, 'FM999,999,990.00'), coalesce(to_char(ob.contrato, 'FM999,999,990.00'), 'sin poner'),
                ob.n_fact, to_char(ob.m_fact, 'FM999,999,990.00'))
    from ob where ob.n_fac > 0 or ob.n_fact > 0
  union all
  select 6, 2, 'DATO', coalesce(ob.obra, f.proyecto_id, '(sin obra)'), 'Factura de QuickBooks sin cobrar: ' || f.num,
         format('Del %s, por %s. Tiene que salir abierta también en QuickBooks.', coalesce(f.fecha::text, 'sin fecha'), to_char(f.monto, 'FM999,999,990.00'))
    from fac f left join ob on ob.id = f.proyecto_id where not f.de_la_app and not f.pagada),
-- lo que se miró y salió limpio también se dice: una parte vacía no se queda callada
limpias (parte, n, dice, obra, que, detalle) as (
  select x.parte, 9, 'BIEN', '(general)', x.que, 'No salió ninguna obra.'
    from (values (4, 'Hitos ya cobrados en QuickBooks'), (5, 'La retención')) x(parte, que)
   where not exists (select 1 from filas f where f.parte = x.parte))
select row_number() over (order by z.parte, case z.dice when 'PARA' then 1 when 'MIRA' then 2 else 3 end, z.obra, z.n, z.que, z.detalle) as fila,
       z.dice, z.obra, z.que, z.detalle
  from (select * from filas union all select * from limpias) z
 -- (si este usuario no ve los datos, solo sale la fila que lo dice: ningún «BIEN» que engañe)
 where z.parte = 1 or not exists (select 1 from filas f where f.parte = 1 and f.dice = 'PARA')
 order by 1;
