-- =====================================================================
-- Consulta previa (25-dic-2026) · ¿QUÉ IMPEDIRÍA O AFEARÍA LA PRÓXIMA
-- FACTURA DE CADA OBRA ABIERTA?
--
-- PARA QUÉ. Hace, obra por obra, las mismas preguntas que hará la app al
-- facturar (a quién, qué correo, qué ingreso, qué retención, qué hitos y en
-- qué idioma), para arreglar las fichas en diciembre y no el 2 de enero con
-- un cliente esperando.
--
-- SOLO LEE: es UNA sola sentencia (un select). No crea, no cambia y no borra
-- nada. Llama a diez funciones de la app, y todas solo leen
-- (fn_emision_ve, fn_emision_destinatario, fn_emision_retencion_de,
-- fn_emision_factura_de_hito, fn_emision_parece_espanol,
-- fn_emision_precondiciones, fn_emision_control, fn_emision_revisar,
-- fn_emision_numero, fn_emision_cuenta; más fn_fecha_miami). Corre igual
-- dentro de una transacción de solo lectura.
--
-- CUÁNDO. Ahora, y otra vez después de pegar el archivo 29 (llena los
-- ajustes: se van las filas FRENA de los ajustes). En enero, antes de la
-- primera factura de una obra. El 31 de diciembre va además la otra:
-- 2026-12-31-antes-del-corte.sql. Se pega entera en el SQL Editor y se le da
-- Run.
--
-- CON QUÉ ROL. Con el del SQL Editor. Las funciones y vistas de facturación
-- miran quién pregunta: a quien no es el dueño le contestan VACÍO, sin
-- error, y saldría «falta el nombre» o «retención 0» sin ser verdad. Por eso
-- la consulta lo comprueba primero: si este usuario no puede ver las
-- facturas, sale UNA sola fila que dice PARA y nada más. Con otros roles da
-- «permission denied for function …» y tampoco enseña nada. Los hitos, las
-- facturas, los contratos y lo retenido se leen de las tablas.
--
-- NO ENSEÑA correos, teléfonos ni direcciones: solo «tiene» o «falta». Pero
-- sí nombres de obras y montos: lo que sale no se copia en este repositorio.
--
-- CÓMO SE LEE la columna «nivel»:
--   FRENA       con eso la app NO deja emitir esa factura (o ese hito) hasta
--               arreglarlo.
--   SALE MAL    la factura sale, pero mal ante el cliente (o mal en el
--               libro), y nada lo frena.
--   PIDE MIRAR  la pantalla lo avisa en el borrador: hay que cambiar algo o
--               confirmar una casilla antes de emitir.
--   AL MANDAR   se emite, pero al mandarla por correo habrá que escribir algo
--               a mano.
--   DATO        para saber; no estorba.
-- =====================================================================
with
hoy as (select public.fn_fecha_miami(now()) as hoy),
cfg as (select * from public.emision_config where id = 1),
k as (select '^(por confirmar|por definir|por decidir|tbd|tbc|tba|pendiente|pending|to be (confirmed|determined|decided|announced)|n/a|na|none|unknown|-+|\?+|\[[^]]*\]|<[^>]*>|_{3,}|\.{3,}|x{3,})$'::text as hueco,
            '^[^@[:space:],;<>"]+@[^@[:space:],;<>"]+\.[^@[:space:],;<>"]+$'::text as correo,
            -- palabras de un título o condición en español (las que escribe la propia app al crear los hitos, y parecidas)
            '[áéíóúñ¿¡]|\m(retenido|retenida|contratante|cierre|libera|pago|pagos|obra|trabajo|terminar|completar|firmar|entrega|avance|anticipo|adelanto|saldo|restante|contra|firma|inicio|mitad|al|del|lo|la|el|los|las|una?)\M'::text as es),
-- las facturas que NO salieron de la app (las de la época de QuickBooks o de la ficha)
fac as (
  select f.id, f.proyecto_id, f.num, f.fecha, round(f.monto, 2) as monto, coalesce(f.pagada, false) as pagada, f.hito_id, f.estado,
         f.contabilizado_en is not null as en_libro,
         exists (select 1 from public.emision_documentos d where d.factura_id = f.id) as de_la_app
    from public.facturas f),
base as (
  select p.id, left(p.nombre, 30) as corto, p.nombre, p.estado, p.tipo, p.cliente, p.direccion, p.contratista_id, p.contratista_modo,
         round(fp.contrato, 2) as contrato,
         (select count(*) from public.hitos h where h.proyecto_id = p.id) as n_hitos,
         (select count(*) from public.hitos h where h.proyecto_id = p.id and coalesce(h.estado, 'pendiente') = 'pendiente') as n_pend,
         (select count(*) from fac f where f.proyecto_id = p.id and f.estado = 'emitida' and not f.pagada) as n_abiertas,
         (select coalesce(sum(l.monto), 0) from fac f join public.asiento_lineas l on l.partida_tabla = 'facturas' and l.partida_id = f.id::text
           where f.proyecto_id = p.id and l.cuenta = (select public.fn_emision_cuenta('retencion_cxc'))) as retenido,
         (select count(*) from public.emision_documentos d where d.proyecto_id = p.id and d.estado = 'borrador') as n_borr,
         nullif(lower(btrim(regexp_replace(coalesce(p.tipo, ''), '[[:space:]]+', ' ', 'g'))), '') as tipo_n
    from public.proyectos p
    left join public.finanzas_proyecto fp on fp.proyecto_id = p.id),
-- LAS OBRAS QUE PODRÍAN FACTURARSE EN ENERO: las aprobadas, en ejecución o en pausa; y cualquier otra (menos las no
-- aprobadas) que tenga hitos pendientes, facturas sin cobrar, algo retenido o un borrador guardado.
ob as (
  select b.*, b.id || ' · ' || b.corto as obra,
         d.j -> 'cliente' as cl, coalesce((d.j ->> 'a_contratista')::boolean, false) as a_gc,
         (r.j ->> 'pct')::numeric as ret_pct, r.j ->> 'origen' as ret_origen,
         (select o.retencion_pct is not null from public.emision_obras o where o.proyecto_id = b.id) as ret_en_obra,
         m.tipo is not null as regla, m.confirmado_el is not null as regla_ok, m.cuenta as cta_ingreso
    from base b
    cross join lateral (select public.fn_emision_destinatario(b.id) as j) d
    cross join lateral (select public.fn_emision_retencion_de(b.id) as j) r
    left join public.mapeo_tipo_proyecto m on m.tipo = b.tipo_n
   where b.estado in ('aprobado', 'ejecucion', 'pausa')
      or (b.estado <> 'no_aprobado' and (b.n_pend > 0 or b.n_abiertas > 0 or b.retenido <> 0 or b.n_borr > 0))),
hi as (
  select h.id, h.proyecto_id, ob.obra, btrim(h.titulo) as titulo, nullif(btrim(h.condicion), '') as condicion, round(h.monto, 2) as monto,
         coalesce(h.estado, 'pendiente') as estado, coalesce(h.orden, 0) as orden, coalesce(h.es_deposito, false) as es_deposito,
         fv.num as viva, fv.documento_id is not null as viva_de_la_app,
         (select count(*) from fac f where f.hito_id = h.id and f.estado = 'anulada') as anuladas,
         public.fn_emision_parece_espanol(h.titulo) as t_esp, public.fn_emision_parece_espanol(h.condicion) as c_esp,
         btrim(h.titulo) ~* '\m(retainage|retenci[oó]n|retenid[oa]|holdback)' as es_ret,
         '#' || h.id || ' «' || left(btrim(h.titulo), 44) || '» ' || coalesce(to_char(round(h.monto, 2), 'FM999,999,990.00'), 'sin monto') as nombre,
         ob.ret_pct, ob.a_gc
    from public.hitos h
    join ob on ob.id = h.proyecto_id
    left join lateral (select x.num, x.documento_id from public.fn_emision_factura_de_hito(h.id) x order by x.factura_id limit 1) fv on true),
-- un hito «facturable» = pendiente, sin factura viva y con monto (el botón Facturar de la pantalla)
hp as (select * from hi where estado = 'pendiente' and viva is null),
sumas as (
  select proyecto_id, coalesce(sum(monto), 0) as todos, coalesce(sum(monto) filter (where not es_ret), 0) as sin_ret,
         count(*) filter (where es_ret) as n_ret,
         count(*) filter (where estado = 'pendiente' and viva is null and coalesce(monto, 0) > 0) as facturables
    from hi group by 1),
filas (n, obra, nivel, que, detalle) as (

  -- ============================== LO GENERAL ==============================
  select 1, '(general)', 'DATO', 'Hoy y el corte',
         format('Hoy en Miami es %s. La app factura desde el %s%s. Hoy el botón de factura va por %s.', hoy.hoy, cfg.corte,
                case when cfg.corte <> date '2027-01-01' then ' (OJO: no es el 1-ene-2027)' else '' end,
                case when hoy.hoy < cfg.corte then 'QuickBooks' else 'la app' end)
    from hoy, cfg
  union all
  select 2, '(general)', 'FRENA', 'La capa de facturación', 'Falta la fila de ajustes de facturación (emision_config).'
   where not exists (select 1 from cfg)
  union all
  select 2, '(general)', 'FRENA', 'La capa de facturación', public.fn_emision_precondiciones()
   where public.fn_emision_precondiciones() is not null
  union all
  select 3, '(general)', 'FRENA', 'Ajustes: falta el nombre de la empresa', 'Sin él ningún borrador se emite (lo pone el archivo 29, o Facturas → Ajustes).'
    from cfg where coalesce(btrim(cfg.empresa ->> 'nombre'), '') = ''
  union all
  select 3, '(general)', 'FRENA', 'Ajustes: falta el «How to pay»', 'Sin él ningún borrador se emite (lo pone el archivo 29, o Facturas → Ajustes).'
    from cfg where coalesce(btrim(cfg.como_pagar), '') = ''
  union all
  select 4, '(general)', 'PIDE MIRAR', 'Ajustes: un texto parece español',
         'El detector marca ' || concat_ws(' y ', case when public.fn_emision_parece_espanol(cfg.como_pagar) then 'el «How to pay»' end,
                                           case when public.fn_emision_parece_espanol(cfg.terminos_texto) then 'los términos' end)
         || ': TODAS las facturas pedirían la casilla «está bien así» antes de emitir.'
    from cfg where public.fn_emision_parece_espanol(cfg.como_pagar) or public.fn_emision_parece_espanol(cfg.terminos_texto)
  union all
  select 5, '(general)', 'AL MANDAR', 'Ajustes: falta el correo de la empresa',
         'Es quien manda el correo de la factura (si tampoco está el secreto FACTURAS_REMITENTE, el correo no sale).'
    from cfg where coalesce(btrim(cfg.empresa ->> 'correo'), '') = ''
  union all
  select 5, '(general)', 'AL MANDAR', 'Ajustes: el correo de la empresa no parece un correo', 'Revísalo en Facturas → Ajustes.'
    from cfg, k where coalesce(btrim(cfg.empresa ->> 'correo'), '') <> '' and btrim(cfg.empresa ->> 'correo') !~ k.correo
  union all
  select 6, '(general)', 'SALE MAL', 'Ajustes: el membrete está incompleto',
         'Falta: ' || concat_ws(', ', case when coalesce(btrim(cfg.empresa ->> 'direccion'), '') = '' then 'la dirección' end,
                                case when coalesce(btrim(cfg.empresa ->> 'telefono'), '') = '' then 'el teléfono' end,
                                case when coalesce(btrim(cfg.empresa ->> 'licencia'), '') = '' then 'la licencia' end) || '.'
    from cfg where coalesce(btrim(cfg.empresa ->> 'nombre'), '') <> ''
     and (coalesce(btrim(cfg.empresa ->> 'direccion'), '') = '' or coalesce(btrim(cfg.empresa ->> 'telefono'), '') = ''
          or coalesce(btrim(cfg.empresa ->> 'licencia'), '') = '')
  union all
  select 7, '(general)', 'DATO', 'Ajustes: lo demás',
         format('Numeración %s · vence a los %s día(s)%s · texto de términos: %s · aviso de «sin PDF / sin mandar» a los %s día(s) · pago por cuenta de banco: %s · tarjeta: %s.',
                cfg.serie_formato, cfg.terminos_dias, case when cfg.terminos_dias = 0 then ' («Due on receipt»: vence el mismo día)' else '' end,
                case when coalesce(btrim(cfg.terminos_texto), '') = '' then 'falta' else 'tiene' end, cfg.pdf_dias,
                case when cfg.ach then 'sí' else 'no' end, case when cfg.tarjeta_pct is null then 'apagada' else cfg.tarjeta_pct || ' %' end)
    from cfg
  union all
  -- La regla de ingreso de cada tipo de obra (c3): sin regla CONFIRMADA y sin su cuenta viva, la factura no entra al libro
  select 8, '(general)', 'FRENA', 'Tipo de obra «' || t.tipo || '»: ' ||
         case when m.tipo is null then 'no tiene cuenta de ingreso' when m.confirmado_el is null then 'su regla de ingreso está sin confirmar'
              when c.codigo is null then 'su cuenta de ingreso no existe' when not c.activa then 'su cuenta de ingreso está apagada'
              else 'su cuenta de ingreso no admite movimientos' end,
         format('Lo usan %s obra(s) de esta lista. No hay pantalla para arreglarlo: avísanos.', t.n)
    from (select tipo_n as tipo, count(*) as n from ob where tipo_n is not null group by 1
          union select x, 0 from unnest(array['residencial', 'comercial', 'servicio']) x
           where not exists (select 1 from ob where tipo_n = x)) t
    left join public.mapeo_tipo_proyecto m on m.tipo = t.tipo
    left join public.cuentas c on c.codigo = m.cuenta
   where m.tipo is null or m.confirmado_el is null or c.codigo is null or not c.activa or not c.imputable
  union all
  select 9, '(general)', 'FRENA', 'Cuenta de «' || pc.rol || '» (' || coalesce(pc.cuenta, 'sin cuenta') || ')',
         case when c.codigo is null then 'No existe en el plan de cuentas.' when not c.activa then 'Está apagada.' else 'No admite movimientos.' end
    from (select x as rol, (select p.cuenta from public.puente_cuentas p where p.rol = x) as cuenta from unnest(array['cxc', 'retencion_cxc']) x) pc
    left join public.cuentas c on c.codigo = pc.cuenta
   where c.codigo is null or not c.activa or not c.imputable
  union all
  -- Los meses del libro: el de la primera factura tiene que existir y estar abierto
  select 10, '(general)', case when p.periodo is null or p.estado <> 'abierto' then 'FRENA' else 'DATO' end, 'El mes del libro de la primera factura (' || to_char(greatest(hoy.hoy, cfg.corte), 'YYYY-MM') || ')',
         case when p.periodo is null then 'No existe ese mes en el libro: la factura no podría asentarse.'
              when p.estado <> 'abierto' then 'Está ' || p.estado || ': el asiento se iría al primer mes abierto de después.'
              else 'Existe y está abierto. Meses cerrados desde octubre de 2026: ' ||
                   coalesce((select string_agg(q.periodo, ', ' order by q.desde) from public.periodos q where q.tipo = 'mes' and q.estado <> 'abierto' and q.desde >= date '2026-10-01'), 'ninguno') || '.' end
    from hoy cross join cfg
    left join public.periodos p on p.tipo = 'mes' and greatest(hoy.hoy, cfg.corte) between p.desde and p.hasta
  union all
  -- La numeración: qué número llevará la primera de cada año
  select 11, '(general)', case when coalesce((select c.ultimo from public.contadores c where c.serie = 'facturas-' || a.anio), 0) > 0 and a.anio = 2027 and hoy.hoy < date '2027-01-01' then 'PIDE MIRAR' else 'DATO' end,
         'La numeración de ' || a.anio,
         format('Ya usados: %s. La siguiente será %s.%s', coalesce((select c.ultimo from public.contadores c where c.serie = 'facturas-' || a.anio), 0),
                public.fn_emision_numero(cfg.serie_formato, a.anio, coalesce((select c.ultimo from public.contadores c where c.serie = 'facturas-' || a.anio), 0)::int + 1),
                case when a.anio = 2027 and coalesce((select c.ultimo from public.contadores c where c.serie = 'facturas-' || a.anio), 0) > 0 and hoy.hoy < date '2027-01-01'
                     then ' OJO: ya hay números de 2027 gastados antes de empezar.' else '' end)
    from hoy cross join cfg cross join (values (2026), (2027)) a(anio)
  union all
  select 12, '(general)', 'DATO', 'Lo que ya hay en la app de facturas',
         format('Documentos: %s borrador(es), %s emitida(s) viva(s), %s anulada(s). Números gastados en la serie: %s.',
                (select count(*) from public.emision_documentos d where d.estado = 'borrador'),
                (select count(*) from public.emision_documentos d where d.estado = 'emitida' and d.anulado_el is null),
                (select count(*) from public.emision_documentos d where d.anulado_el is not null),
                (select count(*) from public.emision_serie))
  union all
  select 13, '(general)', 'PIDE MIRAR', 'Factura de la app viva con fecha anterior al 1-ene-2027: ' || d.numero,
         'Si es del ensayo, anúlala con su nota de crédito: mientras esté viva, el corte no se puede devolver al 1-ene-2027.'
    from public.emision_documentos d where d.estado = 'emitida' and d.anulado_el is null and d.fecha < date '2027-01-01'
  union all
  select 14, '(general)', case when c.nivel = 'cuadre' then 'FRENA' else 'PIDE MIRAR' end, 'Control en rojo: ' || c.cuadre, left(c.detalle, 300)
    from public.fn_emision_control() c where not c.ok
  union all
  select 15, '(general)', 'PIDE MIRAR', 'Borrador guardado de ' || d.proyecto_id || ' (' || d.forma || ')',
         'Lo que hoy lo frenaría (sin contar el corte): ' ||
         coalesce((select string_agg(x ->> 'codigo', ', ') from jsonb_array_elements(public.fn_emision_revisar(d.id)) x
                    where (x ->> 'frena')::boolean and x ->> 'codigo' <> 'antes_del_corte'), 'nada') || '.'
    from public.emision_documentos d where d.estado = 'borrador'
  union all
  select 16, '(general)', 'PIDE MIRAR', 'Factura con fecha desde el corte que NO salió de la app: ' || f.num,
         format('Obra %s, fecha %s. Desde el corte todas tienen que salir de la app (control 72).', f.proyecto_id, f.fecha)
    from fac f, cfg where f.fecha >= cfg.corte and not f.de_la_app and f.estado <> 'anulada'
  union all
  select 17, '(general)', 'DATO', 'Obras en esta lista',
         format('%s de %s obras: %s. Con hitos listos para facturar: %s.', (select count(*) from ob), (select count(*) from base),
                coalesce((select string_agg(e.estado || ' ' || e.n, ', ' order by e.estado) from (select estado, count(*) as n from ob group by 1) e), 'ninguna'),
                (select count(*) from sumas where facturables > 0))

  -- ============================== CADA OBRA ==============================
  union all
  select 100, ob.obra, 'DATO', 'Resumen',
         format('Estado: %s · tipo: %s · se le factura %s · contrato: %s · hitos: %s (%s listos para facturar) · facturas vivas: %s (%s sin cobrar) · retención: %s %% (%s) · retenido por cobrar: %s · borradores: %s.',
                ob.estado, coalesce(ob.tipo, 'sin tipo'), case when ob.a_gc then 'AL CONTRATISTA' else 'al cliente' end,
                coalesce(to_char(ob.contrato, 'FM999,999,990.00'), 'FALTA'), ob.n_hitos, coalesce(s.facturables, 0),
                (select count(*) from fac f where f.proyecto_id = ob.id and f.estado = 'emitida'), ob.n_abiertas,
                trim_scale(ob.ret_pct), case ob.ret_origen when 'obra' then 'puesta en la obra' when 'estimado' then 'la de su estimado' else 'ninguna' end,
                to_char(ob.retenido, 'FM999,999,990.00'), ob.n_borr)
    from ob left join sumas s on s.proyecto_id = ob.id
  union all
  -- A quién se le factura (fn_emision_destinatario): sin nombre, el borrador frena (falta_cliente)
  select 110, ob.obra, 'FRENA', 'Falta a quién se le factura (el nombre)',
         case when ob.a_gc and ob.contratista_id is null then 'La obra es «por contrato con contratista» pero no tiene contratista enlazado, y el cliente de la ficha '
              when ob.a_gc then 'El contratista enlazado no tiene nombre útil, y la ficha ' else 'El cliente de la ficha ' end ||
         case when coalesce(btrim(ob.cliente), '') = '' then 'está vacío.' when btrim(ob.cliente) ~* k.hueco then 'dice «' || btrim(ob.cliente) || '», que no es un nombre.' else 'no sirve.' end ||
         ' Se pone en la ficha de la obra, o a mano en el borrador (Cambiar).'
    from ob, k where coalesce(ob.cl ->> 'nombre', '') = ''
  union all
  select 111, ob.obra, 'SALE MAL', 'Obra por contrato con contratista, sin contratista enlazado',
         'La factura saldría a nombre del cliente de la ficha (con el aviso de «a contratista»): enlaza el contratista en la ficha.'
    from ob where ob.a_gc and not exists (select 1 from public.contratistas c where c.id = ob.contratista_id) and coalesce(ob.cl ->> 'nombre', '') <> ''
  union all
  select 112, ob.obra, 'AL MANDAR', case when coalesce(ob.cl ->> 'correo', '') = '' then 'Falta el correo de quien recibe la factura' else 'El correo de quien recibe la factura no parece un correo' end,
         case when ob.a_gc then 'Es el correo del contratista (se pone en su ficha de contratista).' else 'Es el correo del cliente (ficha de la obra → «Corregir el email del cliente»).' end ||
         ' No frena emitir: al mandar habrá que escribirlo en «Para»' || case when coalesce(ob.cl ->> 'correo', '') = '' then ', y la factura sale sin correo en «Bill to».' else '.' end
    from ob, k
   where coalesce(ob.cl ->> 'correo', '') = ''
      or exists (select 1 from regexp_split_to_table(ob.cl ->> 'correo', '[,;]') x where btrim(x) <> '' and lower(btrim(x)) !~ k.correo)
  union all
  select 113, ob.obra, 'SALE MAL', 'La factura saldría sin dirección en «Bill to»',
         case when ob.a_gc then 'A un contratista nunca la trae (su ficha no guarda dirección): se escribe a mano en cada borrador (Cambiar).'
              when coalesce(btrim(ob.direccion), '') ~* k.hueco then 'La dirección de la obra dice «' || btrim(ob.direccion) || '»: no es una dirección y no se imprime.'
              else 'La obra no tiene dirección.' end
    from ob, k where coalesce(ob.cl ->> 'direccion', '') = ''
  union all
  -- El ingreso de su tipo de obra (frena: sin_ingreso / ingreso_sin_confirmar)
  select 120, ob.obra, 'FRENA', 'Su tipo de obra no tiene regla de ingreso confirmada',
         'Tipo «' || coalesce(ob.tipo, 'sin tipo') || '»: ' || case when not ob.regla then 'no tiene cuenta de ingreso.' else 'la regla existe pero está sin confirmar.' end || ' (mira la fila general)'
    from ob where not ob.regla or not ob.regla_ok
  union all
  -- LA RETENCIÓN
  select 130, ob.obra, 'SALE MAL', 'La retención se descontaría DOS VECES',
         format('La obra trae %s %% de retención (%s) y sus hitos ya vienen rebajados: %s. Cada factura de hito pediría un %s %% menos de lo pactado, y nada lo avisa. '
                || 'Antes de facturar, pon la retención de la obra en 0 (Facturas → la obra → Retención → «Cambiar») y déjala así: el hito de retención se factura al final, cuando la liberen.',
                trim_scale(ob.ret_pct), case ob.ret_origen when 'obra' then 'puesta en la obra' else 'la de su estimado' end,
                concat_ws('; ', case when s.n_ret > 0 then 'tiene ' || s.n_ret || ' hito(s) de retención («Retainage…») con su propio botón Facturar' end,
                          case when ob.contrato is not null and abs(s.sin_ret - round(ob.contrato * (1 - ob.ret_pct / 100), 2)) <= 1
                               then format('los demás hitos suman %s = el contrato (%s) menos la retención', to_char(s.sin_ret, 'FM999,999,990.00'), to_char(ob.contrato, 'FM999,999,990.00')) end),
                trim_scale(ob.ret_pct))
    from ob join sumas s on s.proyecto_id = ob.id
   where ob.ret_pct > 0 and s.facturables > 0
     and (s.n_ret > 0 or (ob.contrato is not null and abs(s.sin_ret - round(ob.contrato * (1 - ob.ret_pct / 100), 2)) <= 1))
  union all
  select 131, ob.obra, 'SALE MAL', 'Hito de retención con retención 0: se facturaría como un hito cualquiera',
         'La obra tiene un hito «Retainage…» y hoy su retención es 0: está bien si los hitos ya vienen rebajados (el hito de retención se factura al final, cuando la liberen). Solo míralo.'
    from ob join sumas s on s.proyecto_id = ob.id where ob.ret_pct = 0 and s.n_ret > 0 and s.facturables > 0
  union all
  select 132, ob.obra, 'PIDE MIRAR', 'Es a un contratista y va sin retención',
         'La pantalla lo avisa en cada borrador. Solo si él retiene un porcentaje Y los hitos están enteros (sin rebajar), ponlo en la obra (Facturas → la obra → Retención → «Cambiar»).'
    from ob left join sumas s on s.proyecto_id = ob.id where ob.a_gc and ob.ret_pct = 0 and coalesce(s.n_ret, 0) = 0
  union all
  select 133, ob.obra, 'PIDE MIRAR', 'Cliente directo con retención',
         format('No es a un contratista y sus facturas descontarían %s %% (%s). Si no hay retención, ponla en 0 en la obra.', trim_scale(ob.ret_pct),
                case ob.ret_origen when 'obra' then 'puesta en la obra' else 'la de su estimado' end)
    from ob where not ob.a_gc and ob.ret_pct > 0
  union all
  -- EL CONTRATO Y LOS HITOS
  select 140, ob.obra, case when coalesce(s.facturables, 0) = 0 then 'PIDE MIRAR' else 'DATO' end, 'Sin contrato en la ficha',
         'Sin el monto del contrato no se puede facturar «por porcentaje»' || case when coalesce(s.facturables, 0) = 0 then ', y no tiene hitos listos: solo quedaría T&M (línea por línea).' else ' (por hitos sí).' end
    from ob left join sumas s on s.proyecto_id = ob.id where ob.contrato is null or ob.contrato <= 0
  union all
  select 141, ob.obra, 'PIDE MIRAR', 'Los hitos no suman el contrato',
         format('Hitos: %s · contrato: %s · diferencia: %s. Si falta una orden de cambio o sobra un hito, la pantalla avisará «pasa del contrato».',
                to_char(s.todos, 'FM999,999,990.00'), to_char(ob.contrato, 'FM999,999,990.00'), to_char(s.todos - ob.contrato, 'FM999,999,990.00'))
    from ob join sumas s on s.proyecto_id = ob.id where ob.contrato > 0 and abs(s.todos - ob.contrato) > 1
  union all
  select 142, ob.obra, 'DATO', 'Sin hitos listos para facturar',
         case when ob.n_hitos = 0 then 'No tiene hitos: se facturará por porcentaje o T&M.' else 'Todos sus hitos están facturados o cobrados: lo que falte iría por porcentaje o T&M.' end
    from ob left join sumas s on s.proyecto_id = ob.id where coalesce(s.facturables, 0) = 0 and ob.estado in ('aprobado', 'ejecucion', 'pausa')
  union all
  select 150, hp.obra, 'FRENA', 'Hito sin monto', 'Hito ' || hp.nombre || ': en cero o vacío, no se puede facturar (la pantalla ni ofrece el botón).'
    from hp where coalesce(hp.monto, 0) <= 0
  union all
  select 151, hp.obra, 'PIDE MIRAR', 'Hito con texto en español (lo marca el detector)',
         'Hito ' || hp.nombre || ': ' || concat_ws(' y ', case when hp.t_esp then 'el título' end, case when hp.c_esp then 'la condición («' || left(hp.condicion, 50) || '»)' end) ||
         '. Salen en la factura: el borrador frenará hasta escribirlos en inglés (Cambiar) o marcar «está bien así».'
    from hp where (hp.t_esp or hp.c_esp) and coalesce(hp.monto, 0) > 0
  union all
  select 152, hp.obra, 'SALE MAL', 'Hito con texto en español que el detector NO marca',
         'Hito ' || hp.nombre || ': ' || concat_ws(' y ', case when not hp.t_esp and hp.titulo ~* k.es then 'el título' end,
                                                  case when not hp.c_esp and hp.condicion ~* k.es then 'la condición («' || left(hp.condicion, 60) || '»)' end) ||
         ' parece(n) español y saldría(n) así en la factura, sin aviso: escríbelo en inglés en el borrador (Cambiar).'
    from hp, k where coalesce(hp.monto, 0) > 0 and ((not hp.t_esp and hp.titulo ~* k.es) or (not hp.c_esp and hp.condicion ~* k.es))
  union all
  select 153, hp.obra, 'SALE MAL', 'Hito cuyo texto no es un dato', 'Hito ' || hp.nombre || ': el título o la condición dice «Por confirmar», «TBD» o parecido, y saldría así en la factura.'
    from hp, k where coalesce(hp.monto, 0) > 0 and (hp.titulo ~* k.hueco or coalesce(hp.condicion, '') ~* k.hueco or hp.titulo = '')
  union all
  select 154, hp.obra, 'PIDE MIRAR', 'El depósito llevaría retención',
         format('Hito %s: es el depósito y se le descontaría el %s %%. Si del depósito no se retiene, pon en 0 la retención de ese borrador.', hp.nombre, trim_scale(hp.ret_pct))
    from hp where hp.es_deposito and hp.ret_pct > 0 and coalesce(hp.monto, 0) > 0
  union all
  select 155, hi.obra, 'FRENA', 'Hito marcado como facturado y sin factura viva',
         'Hito ' || hi.nombre || ': la ficha lo tiene como facturado' || case when hi.anuladas > 0 then ' y su factura está anulada' else ' y no hay ninguna factura suya' end ||
         '. Si falta facturarlo, la app no deja hasta devolverlo a «pendiente», y la ficha no tiene botón para eso: avísanos.'
    from hi where hi.estado = 'facturado' and hi.viva is null
  union all
  select 156, hi.obra, 'DATO', 'Hito ya facturado, sin cobrar',
         'Hito ' || hi.nombre || ': factura ' || hi.viva || case when hi.viva_de_la_app then ' (de la app)' else ' (de antes de la app)' end || '. No se factura otra vez; se cobra como hasta ahora.'
    from hi where hi.viva is not null and hi.estado <> 'cobrado'
  union all
  -- LAS FACTURAS DE LA ÉPOCA DE QUICKBOOKS QUE SIGUEN ABIERTAS
  select 160, ob.obra, 'DATO', 'Facturas de antes de la app sin cobrar',
         format('%s factura(s) por %s, la más vieja del %s%s. Siguen su camino de siempre (no se vuelven a hacer en la app).', q.n, to_char(q.total, 'FM999,999,990.00'), q.vieja,
                case when q.fuera > 0 then format(' · %s no están en el libro', q.fuera) else '' end)
    from ob join lateral (select count(*) as n, sum(f.monto) as total, min(f.fecha) as vieja, count(*) filter (where not f.en_libro) as fuera
                            from fac f where f.proyecto_id = ob.id and f.estado = 'emitida' and not f.pagada and not f.de_la_app) q on q.n > 0
  union all
  select 161, ob.obra, 'PIDE MIRAR', 'Lo facturado ya llega al contrato (o lo pasa)',
         format('Facturas vivas: %s · contrato: %s. Otra factura haría saltar el aviso «pasa del contrato».', to_char(q.total, 'FM999,999,990.00'), to_char(ob.contrato, 'FM999,999,990.00'))
    from ob join lateral (select coalesce(sum(f.monto), 0) as total from fac f where f.proyecto_id = ob.id and f.estado = 'emitida') q on true
   where ob.contrato > 0 and q.total >= ob.contrato
  union all
  -- EL NOMBRE DE LA OBRA (sale en la factura y en el correo)
  select 170, ob.obra, 'PIDE MIRAR', 'El nombre de la obra parece español',
         'Sale en la factura (Project) y en la primera frase del correo. La pantalla lo avisa y deja seguir: es un nombre propio.'
    from ob where public.fn_emision_parece_espanol(ob.nombre)
               or ob.nombre ~ '\m(Taller|Casa|Tienda|Edificio|Restaurante|Escuela|Iglesia|Bodega|Colegio|Finca|Cocina|Comedor) [[:alpha:]]'
  union all
  select 171, ob.obra, 'DATO', 'Obra terminada con algo por facturar o cobrar', 'Está «completado»: se puede facturar igual; la pantalla lo avisa.'
    from ob where ob.estado = 'completado'
)
select row_number() over (order by z.grupo, z.obra, z.primero, z.peso, z.n, z.que, z.detalle) as fila, z.obra, z.nivel, z.que, z.detalle
  from (select 0 as grupo, '(general)' as obra, 0 as primero, 0 as peso, 0 as n, 'DATO' as nivel, 'La cuenta de esta lista' as que,
               format('FRENA: %s · SALE MAL: %s · PIDE MIRAR: %s · AL MANDAR: %s (los DATO no se cuentan). Primero lo general; después cada obra, con lo más grave arriba.',
                      count(*) filter (where f.nivel = 'FRENA'), count(*) filter (where f.nivel = 'SALE MAL'),
                      count(*) filter (where f.nivel = 'PIDE MIRAR'), count(*) filter (where f.nivel = 'AL MANDAR')) as detalle
          from filas f
         having public.fn_emision_ve()
        union all
        select 0, '(general)', 0, 0, 0, 'PARA', 'Este usuario no puede ver las facturas',
               'Para él todo saldría vacío o a cero, sin ser verdad: no se enseña nada. Córrela en el SQL Editor.'
         where not public.fn_emision_ve()
        union all
        select case when f.obra = '(general)' then 0 else 1 end, f.obra, case when f.n = 100 then 0 else 1 end,
               case when f.obra = '(general)' then 0 else case f.nivel when 'FRENA' then 1 when 'SALE MAL' then 2 when 'PIDE MIRAR' then 3 when 'AL MANDAR' then 4 else 5 end end,
               f.n, f.nivel, f.que, f.detalle
          from filas f
         where public.fn_emision_ve()) z
 order by 1;
