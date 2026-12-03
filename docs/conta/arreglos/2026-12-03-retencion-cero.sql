-- =====================================================================
-- Arreglo C-F26 (3-dic-2026): LA FACTURA A UN CONTRATISTA QUE NO DICE SU
-- RETENCIÓN. Para la base de Supabase, con los puentes (c3-puentes.sql) de
-- la marca 2026111402 pegados. Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo dos veces no cambia nada.
--
-- POR QUÉ. Una factura a un contratista (a_contratista) que llegaba sin
-- decir su retención (retencion nula) no entraba al libro: esperaba en la
-- bandeja de los puentes («… no dice cuánto retiene el cliente …») hasta
-- que alguien escribía la retención a mano (update facturas set retencion
-- = …). Edgar no retiene: su último pago se cobra con la inspección final,
-- y eso es un hito, no una retención. Cada factura así había que
-- arreglarla a mano.
--
-- QUÉ HACE: lo mismo que deja la c3-puentes.sql de hoy (marca 2026120301),
-- sin volver a pegarla entera, y mete al libro lo que ya esperaba.
--   1. fn_puente_factura_plan: la factura que no dice su retención espera
--      solo si su obra la tiene pactada en su estimado; si no, entra con 0
--      (todo por cobrar en 1110), también la de un contratista, y su asiento
--      lo dice («sin retención pactada: 0»). Con pacto espera como antes, y
--      su mensaje dice el % y el monto.
--   2. La marca de los puentes sube a 2026120301 (fn_puente_version), y el
--      comentario de facturas.retencion dice la regla nueva.
--   3. Las huellas del libro se sellan otra vez (cambian las de esas dos
--      funciones; las demás quedan igual). Pegado otra vez, ya no hace
--      falta y no se toca nada.
--   4. Cada factura que esperaba su retención (en la bandeja de los puentes
--      con el código 'retencion') pasa otra vez por su puente, como con
--      «reintentar»: la que ya no tiene que esperar entra al libro en su
--      fecha (si su mes ya estuviera cerrado, el primer día del mes
--      abierto, como todo papel tardío); la que tiene retención pactada
--      sigue esperando, y lo dice; y la que el libro no acepta por su fecha
--      (MX002: pasa del tope de fechas, o su mes no está abierto) se queda
--      en la bandeja con lo que dijo el libro, como la deja «reintentar», y
--      lo dice.
--   No toca ninguna tabla, vista ni permiso, ni ninguna factura (su
--   retención sigue nula: el asiento dice que fue 0 porque no había pacto),
--   ni nada de lo que ya está en el libro, ni las facturas de antes del
--   arranque.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: los puentes de
-- la marca 2026111402 (o ya de la 2026120301, si se pega otra vez), las
-- huellas del libro como las dejó su último pegado y las protecciones del
-- libro y de los puentes en verde. Si no, para con MX000, no toca nada y
-- dice por qué. AL FINAL comprueba en la base lo que arregla y enseña filas
-- que empiezan por «ok:»; si algo no sale como se espera, para con MX000 y
-- no queda nada hecho.
--
-- DESPUÉS: nada, salvo lo que diga la fila de una factura que sigue en la
-- bandeja, si sale alguna, y la última fila, que nombra las facturas que
-- quedan en la bandeja de los puentes (en error o esperando), también las
-- que quedaron en error en un pegado anterior. Las facturas a contratistas
-- que lleguen sin retención entran solas.
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee). Y la foto de cómo está: al final
--     se comprueba que, fuera de lo que esperaba su retención, nada cambió.
-- ---------------------------------------------------------------------
do $$
declare
  v_ver bigint;
  v_hue text;
  v_lib jsonb;
  v_pue jsonb;
begin
  if to_regprocedure('public.fn_puente_version()') is null or to_regprocedure('public.fn_puente_factura_plan(bigint)') is null
     or to_regprocedure('public.fn_puente_factura(bigint,text,boolean,text)') is null
     or to_regprocedure('public.fn_puentes_verificar()') is null or to_regprocedure('public.fn_verificar_cadena()') is null
     or to_regprocedure('public.fn_libro_huellas()') is null or to_regprocedure('public.fn_libro_huellas_calcular()') is null
     or to_regprocedure('public.fn_libro_huellas_sellar(text)') is null or to_regclass('public.puente_documentos') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F26 NO se aplicó, no se tocó nada: esta base no tiene los puentes (c3-puentes.sql) pegados.';
  end if;
  v_ver := public.fn_puente_version();
  if v_ver is distinct from 2026111402 and v_ver is distinct from 2026120301 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: es para los puentes de la marca 2026111402, y esta base tiene '
                       'los de la %s. %s', v_ver,
                       case when v_ver > 2026120301 then 'Esos puentes ya traen este arreglo: no hace falta pegarlo.'
                            else 'Pega la c3-puentes.sql de hoy, entera.' end);
  end if;
  -- (las huellas del libro, como las selló su último pegado: vigilan también
  -- las funciones y los triggers de los puentes; este arreglo las vuelve a
  -- sellar, y encima de algo cambiado lo daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: lo del libro o de los puentes cambió desde su último pegado '
                       '(%s). Este arreglo vuelve a sellar sus huellas y, encima de algo cambiado, lo daría por bueno. Mira qué es '
                       '(select * from fn_verificar_cadena();) y avisa antes de pegar nada.', left(v_hue, 600));
  end if;
  select jsonb_object_agg(c.control, jsonb_build_object('ok', c.ok, 'detalle', c.detalle)) into v_lib from public.fn_verificar_cadena() c;
  if (v_lib->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: las protecciones del libro no están en verde (control triggers '
                       'de fn_verificar_cadena), y eso va antes. Lo que dicen: %s. Avisa antes de pegar nada.',
                       coalesce(left(v_lib->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  select jsonb_object_agg(p.control, jsonb_build_object('ok', p.ok, 'detalle', p.detalle)) into v_pue from public.fn_puentes_verificar() p;
  if (v_pue->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: las protecciones de los puentes no están en verde (control '
                       'triggers de fn_puentes_verificar), y eso va antes (pega la c3-puentes.sql de hoy, entera). Lo que dicen: %s',
                       coalesce(left(v_pue->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  -- La foto: las facturas (el papel entero), las que ya están en el libro con
  -- su asiento vivo, cuántos asientos hay, el estado en el puente de los
  -- demás papeles y lo que ya decían los controles documentos y partidas.
  perform set_config('mx_cf26.antes', jsonb_build_object(
    'facturas', (select md5(coalesce(string_agg(format('%s|%s|%s|%s|%s|%s|%s|%s|%s', f.id, f.num, f.fecha, f.monto, f.proyecto_id,
                                                       f.retencion, f.a_contratista, f.estado, f.hito_id), ',' order by f.id), ''))
                   from public.facturas f),
    'en_libro', (select coalesce(jsonb_object_agg(f.id::text, f.contabilizado_en), '{}'::jsonb)
                   from public.facturas f where f.contabilizado_en is not null),
    'asientos', (select count(*) from public.asientos),
    'puente', (select md5(coalesce(string_agg(format('%s|%s|%s|%s|%s|%s', d.tabla, d.documento_id, d.estado, d.codigo, d.asiento_id,
                                                     d.firma), ',' order by d.tabla, d.documento_id), ''))
                 from public.puente_documentos d
                where not (d.tabla = 'facturas' and d.estado = 'pendiente' and d.codigo = 'retencion')),
    'documentos', coalesce(v_pue->'documentos'->'detalle'->'fallan', '[]'::jsonb),
    'partidas', coalesce(v_pue->'partidas'->'detalle'->'fallan', '[]'::jsonb)
  )::text, true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA FUNCIÓN: la de la c3-puentes.sql de hoy, tal cual.
-- ---------------------------------------------------------------------
-- La factura emitida. Dr 1110 (lo que el cliente paga ahora) y 1120 (su
-- retención), las dos con la factura como partida abierta y por obra; Cr el
-- ingreso del tipo de su obra (mapeo), por el total facturado.
-- La retención la dice la factura (retencion). Si no la dice y su obra la
-- tiene pactada en su estimado, no se adivina: espera en la bandeja a que
-- Edgar la diga (0 si esta no lleva). Así nunca entra entera a 1110 sin
-- que nadie lo vea. Si no la dice y no hay pacto, entra con 0, también la
-- de un contratista (C-F26, 3-dic-2026: Edgar no retiene), y su asiento lo
-- dice («sin retención pactada: 0»).
-- Una factura que la APERTURA ya trae (su partida facturas/<id> en 1110 o
-- 1120, abierta al 30-sep en la balanza de QuickBooks) no entra otra vez:
-- su cuenta por cobrar y su ingreso (en 3900) ya están en el libro. Pasa
-- en la frontera del corte (QuickBooks la fechó el 30-sep y la app el
-- 1-oct), y con una que esperaba una regla cuando se cargó la apertura.
-- Queda fuera (no_aplica), con el porqué; si la apertura llega después de
-- que su puente la contabilizó, su firma cambia y la siguiente pasada
-- reversa el asiento del puente (queda el de la apertura).
create or replace function public.fn_puente_factura_plan(p_id bigint)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  f        facturas;
  v_doc    jsonb;
  v_firma  text;
  v_monto  numeric;
  v_ret    numeric;
  v_pct    numeric;
  v_est    bigint;
  v_obra   proyectos;
  v_mt     mapeo_tipo_proyecto;
  v_ing    text;
  v_cxc    text := fn_puente_cuenta_de('cxc');
  v_cret   text := fn_puente_cuenta_de('retencion_cxc');
  v_mal    text;
  v_memo   text;
  v_aper   jsonb;
  v_lineas jsonb := '[]'::jsonb;
  v_notas  jsonb := '[]'::jsonb;
begin
  select * into f from facturas where id = p_id;
  if not found then
    return fn_puente_plan_no('no_aplica', 'no_existe', 'La factura ya no existe.', null, null);
  end if;
  v_aper := fn_puente_en_apertura('facturas', f.id::text);
  -- El estado no entra en la firma: anular una factura contabilizada no
  -- reversa su asiento (lo compensa su nota de crédito, que es otro papel).
  -- La apertura sí, cuando la nombra (ver arriba).
  v_doc := jsonb_build_object('num', f.num, 'monto', trim_scale(f.monto)::text, 'fecha', f.fecha, 'proyecto_id', f.proyecto_id,
                              'retencion', trim_scale(f.retencion)::text)
           || case when v_aper is not null then jsonb_build_object('en_apertura', true) else '{}'::jsonb end;
  v_firma := md5(v_doc::text);
  if f.estado = 'borrador' then
    return fn_puente_plan_no('espera', 'borrador', 'Factura en borrador: se contabiliza al emitirse.', v_firma, v_doc);
  end if;
  -- Anulada: no se contabiliza, le falte lo que le falte (una anulada sin
  -- fecha no se queda en la bandeja pidiendo fecha). Si ya estaba en el
  -- libro, su asiento se queda: lo compensa su nota de crédito.
  if f.estado = 'anulada' then
    return fn_puente_plan_no('no_aplica', 'anulada',
      coalesce('Factura anulada con la nota de crédito ' || (select n.numero from notas_credito n where n.anula_a = f.id)
               || ': su asiento se queda y la nota lo compensa.',
               'Factura anulada antes de entrar al libro: no se contabiliza.'), v_firma, v_doc);
  end if;
  -- Ya está en el libro por la apertura (ver arriba): no entra otra vez.
  if v_aper is not null then
    return fn_puente_plan_no('no_aplica', 'en_apertura',
      format('La factura #%s ya está en la apertura (%s) con %s por cobrar en su partida: su saldo al 30-sep vino de la balanza '
             'de QuickBooks, y su ingreso es de antes del corte (dentro de 3900). No entra otra vez por su puente.%s Si de verdad '
             'es de después del corte y la apertura la trae de más, se corrige la apertura con un ajuste (tipo ajuste_cpa, '
             'afecta_periodo = ''%s'') contra su partida facturas/%s (Dr 3900 / Cr la cuenta por cobrar, con su obra), y '
             'entonces entra.', f.num, v_aper->>'asientos', (v_aper->>'saldo')::numeric,
             case when f.fecha >= fn_puente_corte()
                  then format(' En la app está fechada el %s, después del corte: QuickBooks la tiene antes.', f.fecha)
                  else '' end,
             v_aper->>'apertura', f.id), v_firma, v_doc);
  end if;
  if f.fecha is null then
    return fn_puente_plan_no('pendiente', 'sin_fecha', format('La factura #%s no tiene fecha.', f.num), v_firma, v_doc);
  end if;
  if f.fecha < fn_puente_corte() then
    return fn_puente_plan_no('no_aplica', 'antes_del_corte',
      format('Factura del %s, antes del corte (%s): si sigue abierta, su saldo llega con la apertura (por factura).',
             f.fecha, fn_puente_corte()), v_firma, v_doc);
  end if;
  if f.monto is null then
    return fn_puente_plan_no('pendiente', 'sin_monto', format('La factura #%s no tiene monto.', f.num), v_firma, v_doc);
  end if;
  v_monto := round(f.monto, 2);
  if v_monto = 0 then
    return fn_puente_plan_no('no_aplica', 'monto_cero', 'Factura en 0: no suma nada.', v_firma, v_doc);
  end if;
  if v_monto <> f.monto then
    v_notas := v_notas || to_jsonb(format('El monto del papel (%s) trae más de dos decimales: entra redondeado a centavos (%s).',
                                          f.monto, v_monto));
  end if;
  v_ret := coalesce(f.retencion, 0);
  if v_ret < 0 or (v_monto > 0 and v_ret > v_monto) or (v_monto < 0 and v_ret <> 0) then
    return fn_puente_plan_no('pendiente', 'retencion',
      format('La retención (%s) no cabe en la factura #%s (%s).', v_ret, f.num, v_monto), v_firma, v_doc);
  end if;
  if f.proyecto_id is null then
    return fn_puente_plan_no('pendiente', 'sin_obra', format('La factura #%s no dice de qué obra es.', f.num), v_firma, v_doc);
  end if;
  select * into v_obra from proyectos where id = f.proyecto_id;
  if not found then
    return fn_puente_plan_no('pendiente', 'obra', format('La obra %s de la factura no existe.', f.proyecto_id), v_firma, v_doc);
  end if;
  if fn_puente_normalizar(v_obra.tipo) is null then
    return fn_puente_plan_no('pendiente', 'tipo_proyecto',
      format('La obra «%s» no tiene tipo (residencial, comercial o servicio): sin tipo no se sabe a qué ingreso va la factura #%s.',
             coalesce(nullif(btrim(v_obra.nombre), ''), v_obra.id), f.num), v_firma, v_doc);
  end if;
  select * into v_mt from mapeo_tipo_proyecto where tipo = fn_puente_normalizar(v_obra.tipo);
  if not found then
    return fn_puente_plan_no('pendiente', 'tipo_proyecto',
      format('El tipo de obra «%s» no tiene cuenta de ingreso: dásela con select fn_mapeo_tipo_proyecto(%L, cuenta);.',
             v_obra.tipo, fn_puente_normalizar(v_obra.tipo)), v_firma, v_doc);
  end if;
  if v_mt.confirmado_el is null then
    return fn_puente_plan_no('pendiente', 'tipo_proyecto_borrador',
      format('La regla del tipo de obra «%s» (→ %s) está en borrador: confírmala con select '
             'fn_mapeo_confirmar(''tipo_proyecto'', %L);.', v_mt.tipo, v_mt.cuenta, v_mt.tipo), v_firma, v_doc);
  end if;
  v_ing := v_mt.cuenta;
  -- La retención que la factura no dice (C-F26, 3-dic-2026): espera solo si
  -- su obra la tiene PACTADA (un estimado de la obra con retencion_pct, que
  -- la app guarda como fracción: 0.10 = el 10 %). Sin pacto entra con 0,
  -- también la de un contratista, y el asiento lo dice (reglas.retencion y
  -- una nota). La firma no cambia: es la del papel, con su retención nula.
  -- El estimado que cita el mensaje sale con el mismo orden que el de c11
  -- (fn_emision_retencion_de): primero uno con el estado nulo, si lo hay
  -- (desc pone los nulos delante), después el convertido más nuevo y, si
  -- no hay ninguno convertido, el más nuevo. emision_obras (la retención
  -- que Edgar fija por obra en Facturar, y que c11 mira antes) no se mira
  -- aquí: el pacto es solo el de un estimado de la obra.
  if f.retencion is null then
    select e.id, e.retencion_pct into v_est, v_pct
      from estimados e
     where e.proyecto_id = f.proyecto_id and coalesce(e.retencion_pct, 0) > 0
     order by (e.estado = 'convertido') desc, e.id desc
     limit 1;
    if v_pct is not null then
      return fn_puente_plan_no('pendiente', 'retencion',
        format('La factura #%s %s y no dice cuánto retiene el cliente (el estimado %s pacta el %s %%: en esta factura serían %s). '
               'Dilo antes de que entre al libro (en el SQL Editor: update facturas set retencion = <monto> where id = %s;), con 0 '
               'si esta factura no lleva retención.', f.num,
               case when coalesce(f.a_contratista, false) then 'es a un contratista (GC)' else 'es de una obra con retención pactada' end,
               v_est, trim_scale(round(v_pct * 100, 2)), round(v_monto * v_pct, 2), f.id), v_firma, v_doc);
    end if;
    v_notas := v_notas || to_jsonb(format('Sin retención pactada: 0. La factura no dice cuánto retiene el cliente%s y ningún estimado '
                                          'de su obra pacta una retención: entra con retención 0, todo por cobrar en %s.',
                                          case when coalesce(f.a_contratista, false) then ' (es a un contratista)' else '' end, v_cxc));
  end if;
  v_mal := coalesce(fn_puente_cuenta_mal(v_ing), fn_puente_cuenta_mal(v_cxc),
                    case when v_ret > 0 then fn_puente_cuenta_mal(v_cret) end);
  if v_mal is not null then
    return fn_puente_plan_no('pendiente', 'cuenta', format('Las cuentas de la factura: %s.', v_mal), v_firma, v_doc);
  end if;
  v_memo := concat_ws(' · ', 'Factura #' || f.num, v_obra.nombre);
  if v_monto - v_ret <> 0 then
    v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
      'cuenta', v_cxc, 'monto', (v_monto - v_ret)::text, 'proyecto_id', f.proyecto_id,
      'partida_tabla', 'facturas', 'partida_id', f.id::text, 'memo', v_memo));
  end if;
  if v_ret > 0 then
    v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
      'cuenta', v_cret, 'monto', v_ret::text, 'proyecto_id', f.proyecto_id,
      'partida_tabla', 'facturas', 'partida_id', f.id::text, 'memo', v_memo || ' · retención'));
  end if;
  v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
    'cuenta', v_ing, 'monto', (-v_monto)::text, 'proyecto_id', f.proyecto_id, 'memo', v_memo));
  return jsonb_build_object(
    'accion', 'postear', 'firma', v_firma, 'documento', v_doc, 'fecha_documento', f.fecha,
    'asiento', jsonb_build_object(
      'descripcion', concat_ws(' · ', 'Factura #' || f.num, v_obra.nombre),
      'lineas', v_lineas,
      'origen_tabla', 'facturas', 'origen_id', f.id::text,
      'procedencia', jsonb_build_object(
        'funcion', 'fn_puente_factura',
        'reglas', jsonb_build_object('tipo_proyecto', to_jsonb(v_mt), 'cxc', v_cxc, 'retencion_cxc', v_cret)
                  || case when f.retencion is null then jsonb_build_object('retencion', 'sin retención pactada: 0')
                          else '{}'::jsonb end,
        'papel', jsonb_strip_nulls(jsonb_build_object('qb_id', f.qb_id, 'hito_id', f.hito_id, 'a_contratista', f.a_contratista,
                                                      'estado', f.estado)),
        'notas', v_notas)));
end $$;
revoke execute on function public.fn_puente_factura_plan(bigint) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- 3 · LA MARCA y el comentario de facturas.retencion: los de la
--     c3-puentes.sql de hoy, tal cual.
-- ---------------------------------------------------------------------
-- La MARCA de esta versión (ver la cabecera, ronda 4 de c4): AAAAMMDDNN.
-- Sube cuando una fase necesita un c3 más nuevo; c4 la lee de su texto.
-- (2026111301, la Fase 11b: el devengo de un mes con nómina devenga solo lo
-- que ninguna nómina pagó. La nómina, c15, puede mirarla para saber qué
-- decir de lo trabajado y sin pagar de un mes.)
-- (2026111401, la Fase 11c: el devengo tampoco lleva las horas que un jornal
-- —el pago por Zelle repartido por horas, c10— pagó dentro del mes, y se
-- pone al día solo al repartir, deshacer o des-casar un jornal. c10 puede
-- mirarla para saber qué decir antes de repartir un pago en un mes
-- devengado.)
-- (2026111402, la segunda vuelta del 14-nov: el control devengo y la guarda
-- del cierre dicen también el mes abierto cuyo devengo deshizo el puente y
-- que hoy vuelve a tener horas aprobadas y sin pagar. Quien pide «al menos
-- 2026111401» sigue servido.)
-- (2026120301, C-F26 del 3-dic: la factura que no dice su retención entra
-- con 0 cuando su obra no la tiene pactada, también la de un contratista.
-- Quien pide «al menos 2026111402» sigue servido.)
create or replace function public.fn_puente_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026120301::bigint $$;
revoke execute on function public.fn_puente_version() from public, anon, authenticated, service_role;

comment on column public.facturas.retencion        is 'La parte de esta factura que el cliente retiene y paga al final (va a 1120). monto sigue siendo el total. 0 = sin retención; nula = no se dijo: si su obra tiene retención pactada en su estimado, la factura espera en la bandeja; si no, entra con 0 (también a un contratista) y su asiento lo dice. c3.';

-- ---------------------------------------------------------------------
-- 4 · EL SELLO de las huellas del libro, como al final de c3-puentes.sql
--     (las funciones de los puentes se vigilan desde ellas). Solo si algo
--     cambió: pegado otra vez, todo está ya como queda, y no se vuelve a
--     sellar (ni la hora del sello cambia).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c3-puentes.sql (arreglo C-F26 del 3-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5 · LO QUE YA ESPERABA SU RETENCIÓN pasa otra vez por su puente, como
--     con «reintentar» (fn_puentes_correr hace lo mismo con cada papel que
--     no está al día): entra al libro en su fecha, o sigue esperando y se
--     dice por qué. Cada factura, en su propia subtransacción: si el libro
--     no la acepta por su fecha (MX002: más allá del tope, un mes que no
--     está abierto…), no entra y se queda en la bandeja con lo que dijo el
--     libro, como la deja fn_puentes_correr, y las demás siguen. Cualquier
--     otro rechazo para con MX000 (dice qué factura) y no queda nada hecho.
-- ---------------------------------------------------------------------
do $$
declare
  r       record;
  v_res   jsonb;
  v_lista jsonb := '[]'::jsonb;
begin
  for r in select f.id, f.num
             from public.puente_documentos d
             join public.facturas f on f.id::text = d.documento_id
            where d.tabla = 'facturas' and d.estado = 'pendiente' and d.codigo = 'retencion'
            order by f.fecha, f.id
  loop
    begin
      v_res := public.fn_puente_factura(r.id, 'correr');
    exception
      when lock_not_available then
        raise exception using errcode = 'MX000',
          message = 'El arreglo C-F26 NO se aplicó, no se tocó nada: la app estaba usando el libro en ese momento (un candado no llegó '
                    'en medio segundo). Vuelve a pegarlo en un rato.';
      when sqlstate 'MX002' then
        -- (lo que se intentó ya se deshizo con la subtransacción)
        perform public.fn_puente_marcar_error('facturas', r.id::text, sqlstate, sqlerrm);
        v_res := jsonb_build_object('accion', 'error', 'codigo', sqlstate, 'motivo', sqlerrm);
      when others then
        raise exception using errcode = 'MX000',
          message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: la factura #%s (id %s) no pudo entrar al libro: %s (%s). '
                           'Avisa antes de pegar nada.', r.num, r.id, sqlerrm, sqlstate);
    end;
    v_lista := v_lista || jsonb_build_array(jsonb_build_object('id', r.id, 'resultado', v_res));
  end loop;
  perform set_config('mx_cf26.esperaban', v_lista::text, true);
end $$;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  c_mes    constant text[] := array['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  v_filas  text[] := '{}';
  v_antes  jsonb := nullif(current_setting('mx_cf26.antes', true), '')::jsonb;
  v_lista  jsonb := coalesce(nullif(current_setting('mx_cf26.esperaban', true), '')::jsonb, '[]'::jsonb);
  v_ids    text[];
  v_entran jsonb := '{}'::jsonb;
  v_lib    jsonb;
  v_pue    jsonb;
  v_hue    text;
  v_x      jsonb;
  v_raro   text;
  f        public.facturas;
  d        public.puente_documentos;
  v_asi    public.asientos;
  v_cxc    text := public.fn_puente_cuenta_de('cxc');
  v_cret   text := public.fn_puente_cuenta_de('retencion_cxc');
  v_s1     numeric;
  v_s2     numeric;
  v_s3     numeric;
  v_ing    text;
  v_fecha  date;
  v_n      bigint;
  v_negat  text[] := '{}';
  v_error  text;
  v_nerr   int;
  v_pend   text;
  v_npend  int;
  v_otros  int;
begin
  v_ids := array(select e.value->>'id' from jsonb_array_elements(v_lista) e);
  if v_antes is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F26 NO se aplicó, no se tocó nada: no salió la foto del principio. Pega el archivo entero y ejecútalo de '
                'una vez (Run).';
  end if;
  if public.fn_puente_version() is distinct from 2026120301 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: la marca de los puentes quedó en %s, y es 2026120301.',
                       public.fn_puente_version());
  end if;
  if not exists (select 1 from pg_proc p
                  where p.oid = to_regprocedure('public.fn_puente_factura_plan(bigint)')
                    and position('sin retención pactada: 0' in p.prosrc) > 0) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F26 NO se aplicó, no se tocó nada: el plan de las facturas no quedó como el de hoy.';
  end if;
  v_filas := v_filas || 'ok: la marca de los puentes es 2026120301'::text;
  v_filas := v_filas || ('ok: desde ahora, una factura que no dice su retención entra al libro con 0 si su obra no la tiene pactada en '
                         'su estimado, también la de un contratista, y su asiento lo dice («sin retención pactada: 0»); con retención '
                         'pactada, espera en la bandeja y dice el % y el monto')::text;
  -- Lo que esperaba su retención: entró (como tenía que entrar: lo de
  -- cobrar y el ingreso se miran por su cuenta y su partida, no por el
  -- signo, que en una factura en negativo es al revés), o sigue en la
  -- bandeja y por qué (lo dice su puente).
  for v_x in select e.value from jsonb_array_elements(v_lista) e loop
    select * into f from public.facturas x where x.id = (v_x->>'id')::bigint;
    select * into d from public.puente_documentos x where x.tabla = 'facturas' and x.documento_id = f.id::text;
    if f.contabilizado_en is not null then
      select * into v_asi from public.asientos x where x.id = f.contabilizado_en;
      -- (La cuenta de ingreso, por la regla de hoy de su obra, con el mismo
      -- criterio que el plan: el tipo de la obra normalizado, su regla en
      -- mapeo_tipo_proyecto, confirmada. La procedencia del asiento tiene
      -- que decir esa misma.)
      v_ing := null;
      select m.cuenta into v_ing
        from public.proyectos p
        join public.mapeo_tipo_proyecto m on m.tipo = public.fn_puente_normalizar(p.tipo)
       where p.id = f.proyecto_id and m.confirmado_el is not null;
      select coalesce(sum(l.monto) filter (where l.cuenta = v_cxc and l.partida_tabla = 'facturas' and l.partida_id = f.id::text), 0),
             coalesce(sum(l.monto) filter (where l.cuenta = v_cret), 0),
             coalesce(sum(l.monto) filter (where l.partida_tabla is null and l.cuenta = v_ing), 0)
        into v_s1, v_s2, v_s3
        from public.asiento_lineas l where l.asiento_id = v_asi.id;
      v_fecha := (public.fn_puente_fecha(f.fecha)->>'fecha')::date;
      if d.estado is distinct from 'contabilizado' or d.asiento_id is distinct from v_asi.id or f.retencion is not null
         or v_ing is null or v_ing is distinct from v_asi.procedencia->'reglas'->'tipo_proyecto'->>'cuenta'
         or v_s1 <> round(f.monto, 2) or v_s2 <> 0 or v_s3 <> -round(f.monto, 2)
         or v_asi.fecha_contable is distinct from v_fecha
         or v_asi.procedencia->'reglas'->>'retencion' is distinct from 'sin retención pactada: 0' then
        raise exception using errcode = 'MX000',
          message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: la factura #%s no entró como tenía que entrar (asiento %s del '
                           '%s: por cobrar %s de %s, retención %s, ingreso %s en %s, la cuenta de la regla de hoy de su obra; su asiento '
                           'dice %s). Avisa antes de pegar nada.',
                           f.num, v_asi.numero, v_asi.fecha_contable, v_s1, round(f.monto, 2), v_s2, v_s3,
                           coalesce(v_ing, '(ninguna: su obra no tiene una regla confirmada)'),
                           coalesce(v_asi.procedencia->'reglas'->'tipo_proyecto'->>'cuenta', '-'));
      end if;
      v_entran := v_entran || jsonb_build_object(f.id::text, v_asi.id);
      -- (Una factura en negativo deja su partida de 1110 en negativo, y el
      -- control partidas de los puentes la nombra, como a toda factura en
      -- negativo que entra al libro: eso, y solo eso, no es «algo nuevo».)
      if round(f.monto, 2) < 0 then
        v_negat := v_negat || format('la factura #%s tiene %s en %s: en negativo (se cobró de más, o su ingreso se reversó)', f.num,
                                     v_s1, v_cxc);
      end if;
      v_filas := v_filas || format('ok: la factura #%s entró al libro (asiento %s del %s): %s por cobrar, con retención 0 porque su obra '
                                   'no la tiene pactada%s%s', f.num, v_asi.numero,
                                   format('%s-%s-%s', extract(day from v_asi.fecha_contable)::int,
                                          c_mes[extract(month from v_asi.fecha_contable)::int], extract(year from v_asi.fecha_contable)::int),
                                   to_char(round(f.monto, 2), 'FM999,999,990.00'),
                                   case when v_asi.fecha_contable <> f.fecha
                                        then format(' (la factura es del %s-%s-%s, y ese mes ya está cerrado: entra el primer día del mes '
                                                    'abierto)', extract(day from f.fecha)::int, c_mes[extract(month from f.fecha)::int],
                                                    extract(year from f.fecha)::int)
                                        else '' end,
                                   case when round(f.monto, 2) < 0
                                        then '. Es en negativo: el control partidas de los puentes la nombra, como a toda factura en '
                                             'negativo en el libro'
                                        else '' end);
    elsif d.estado = 'pendiente' and d.codigo = 'retencion' then
      v_filas := v_filas || format('ok: la factura #%s sigue esperando su retención: %s', f.num, d.motivo);
    else
      v_filas := v_filas || format('ok: la factura #%s sigue en la bandeja: %s%s', f.num,
                                   coalesce(d.motivo, d.estado || '/' || d.codigo, '-'),
                                   case when d.estado = 'error'
                                        then ' (cuando se arregle, entra con «reintentar»: select fn_puentes_correr();)' else '' end);
    end if;
  end loop;
  if jsonb_array_length(v_lista) = 0 then
    v_filas := v_filas || 'ok: no había ninguna factura esperando su retención'::text;
  end if;
  -- Nada más cambió: las facturas (el papel), las que ya estaban en el libro
  -- con su asiento vivo, cuántos asientos hay (solo los de las que entraron),
  -- los demás papeles en el puente, y lo que dicen los controles documentos
  -- y partidas de los puentes.
  select count(*) into v_n from public.asientos;
  if (select md5(coalesce(string_agg(format('%s|%s|%s|%s|%s|%s|%s|%s|%s', x.id, x.num, x.fecha, x.monto, x.proyecto_id, x.retencion,
                                            x.a_contratista, x.estado, x.hito_id), ',' order by x.id), ''))
        from public.facturas x) is distinct from v_antes->>'facturas' then
    v_raro := 'las facturas';
  elsif (select coalesce(jsonb_object_agg(x.id::text, x.contabilizado_en), '{}'::jsonb)
           from public.facturas x where x.contabilizado_en is not null) is distinct from (v_antes->'en_libro') || v_entran then
    v_raro := 'las facturas que ya estaban en el libro';
  elsif v_n is distinct from (v_antes->>'asientos')::bigint + (select count(*) from jsonb_object_keys(v_entran)) then
    v_raro := format('los asientos (%s antes, %s ahora)', v_antes->>'asientos', v_n);
  elsif (select md5(coalesce(string_agg(format('%s|%s|%s|%s|%s|%s', x.tabla, x.documento_id, x.estado, x.codigo, x.asiento_id, x.firma),
                                        ',' order by x.tabla, x.documento_id), ''))
           from public.puente_documentos x
          where not (x.tabla = 'facturas' and x.documento_id = any (v_ids)))
        is distinct from v_antes->>'puente' then
    v_raro := 'los demás papeles en el puente';
  end if;
  if v_raro is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: mientras se pegaba cambió algo más que las facturas que esperaban '
                       'su retención (%s). Si alguien estaba usando la app, vuelve a pegarlo en un rato; si sale otra vez, avisa.', v_raro);
  end if;
  select jsonb_object_agg(p.control, jsonb_build_object('ok', p.ok, 'detalle', p.detalle)) into v_pue from public.fn_puentes_verificar() p;
  -- (Contando las veces: cada aviso puede salir ahora tantas veces como
  -- antes, más, en partidas, las que añaden las facturas en negativo que
  -- entraron. El aviso no dice la obra, y el número de una factura solo es
  -- único en su obra: así, el aviso nuevo de otra factura con el mismo
  -- número no queda tapado por el de la que entró.)
  select string_agg(format('%s%s', a.valor, case when a.sobra > 1 then format(' (%s veces más que antes)', a.sobra) else '' end),
                    ' · ' order by a.control, a.valor)
    into v_raro
    from (select h.control, h.valor,
                 h.n - coalesce(b.n, 0) - case when h.control = 'partidas' then coalesce(g.n, 0) else 0 end as sobra
            from (select c.control, x.value as valor, count(*) as n
                    from unnest(array['documentos', 'partidas']) c(control)
                    cross join lateral jsonb_array_elements_text(coalesce(v_pue->c.control->'detalle'->'fallan', '[]'::jsonb)) x
                   group by 1, 2) h
            left join (select c.control, y.value as valor, count(*) as n
                         from unnest(array['documentos', 'partidas']) c(control)
                         cross join lateral jsonb_array_elements_text(coalesce(v_antes->c.control, '[]'::jsonb)) y
                        group by 1, 2) b on b.control = h.control and b.valor = h.valor
            left join (select z.valor, count(*) as n from unnest(v_negat) z(valor) group by 1) g on g.valor = h.valor) a
   where a.sobra > 0;
  if v_raro is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: los controles documentos y partidas de los puentes dicen algo '
                       'nuevo: %s', left(v_raro, 600));
  end if;
  v_filas := v_filas || format('ok: nada más cambió: las facturas siguen como estaban (su retención también); las que ya estaban en el '
                               'libro (%s) siguen con su mismo asiento; y ningún otro papel ni asiento se movió',
                               (select count(*) from jsonb_object_keys(v_antes->'en_libro')));
  -- Las demás a contratistas sin retención, dichas por su nombre: las que ya
  -- estaban en el libro y las de antes del arranque no se tocaron.
  select format('ok: las demás facturas a contratistas sin retención no se tocaron: en el libro desde antes, %s (con su mismo asiento); '
                'de antes del arranque, %s (fuera del libro)%s',
                count(*) filter (where x.contabilizado_en is not null and not (v_entran ? x.id::text)),
                count(*) filter (where x.contabilizado_en is null and x.fecha < public.fn_puente_corte()),
                case when count(*) filter (where x.contabilizado_en is null and coalesce(x.fecha >= public.fn_puente_corte(), true)
                                             and x.estado <> 'anulada'
                                             and not (x.id::text = any (v_ids))) > 0
                     then format('; en la bandeja (en error o esperando) por otra cosa, %s (cuando se resuelva, entran solas o con «reintentar»: '
                                 'select fn_puentes_correr();)',
                                 count(*) filter (where x.contabilizado_en is null and coalesce(x.fecha >= public.fn_puente_corte(), true)
                                                    and x.estado <> 'anulada'
                                                    and not (x.id::text = any (v_ids))))
                     else '' end)
    into v_raro
    from public.facturas x
   where coalesce(x.a_contratista, false) and x.retencion is null;
  v_filas := v_filas || v_raro;
  -- Las huellas, selladas con lo de hoy, y las protecciones en verde.
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select jsonb_object_agg(c.control, jsonb_build_object('ok', c.ok, 'detalle', c.detalle)) into v_lib from public.fn_verificar_cadena() c;
  if (v_lib->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_lib->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  if (v_pue->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F26 NO se aplicó, no se tocó nada: las protecciones de los puentes no quedaron en verde. Lo que '
                       'dicen: %s', coalesce(left(v_pue->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  -- Lo que queda en la bandeja de los puentes, dicho por su número: las
  -- facturas en error (las que el libro no aceptó por su fecha, MX002, en
  -- este pegado o en uno anterior; y cualquier otra), las que esperan (su
  -- retención pactada, o cualquier otra cosa) y cuántos papeles que no son
  -- facturas están en error (no los toca este arreglo).
  select string_agg(format('#%s (%s)', x.num, coalesce(x.codigo, '-')), ', ' order by x.fecha, x.id) filter (where x.estado = 'error'),
         count(*) filter (where x.estado = 'error'),
         string_agg(format('#%s (%s)', x.num, coalesce(x.codigo, '-')), ', ' order by x.fecha, x.id) filter (where x.estado = 'pendiente'),
         count(*) filter (where x.estado = 'pendiente')
    into v_error, v_nerr, v_pend, v_npend
    from (select fx.num, fx.fecha, fx.id, dx.estado, dx.codigo
            from public.puente_documentos dx
            join public.facturas fx on fx.id::text = dx.documento_id
           where dx.tabla = 'facturas' and dx.estado in ('error', 'pendiente')) x;
  select count(*) into v_otros from public.puente_documentos x where x.estado = 'error' and x.tabla <> 'facturas';
  v_filas := v_filas || format('ok: las huellas del libro, selladas con lo de hoy (%s), y las protecciones del libro y de los puentes en verde '
                               '(el control triggers de fn_verificar_cadena y el de fn_puentes_verificar)%s',
                               (select count(*) from public.fn_libro_huellas()),
                               case when (v_pue->'bandeja'->>'ok')::boolean is not distinct from true then ''
                                    when v_error is not null
                                    then format('. El control bandeja de los puentes sale en rojo: enseña en error %s%s hasta que %s al '
                                                'libro con «reintentar» (select fn_puentes_correr();), cuando se arregle lo que dice su motivo',
                                                case when v_nerr > 1 then 'las facturas ' else 'la factura ' end || left(v_error, 400),
                                                case when v_otros = 1 then ' (y 1 papel más que no es una factura, de antes)'
                                                     when v_otros > 1 then format(' (y %s papeles más que no son facturas, de antes)', v_otros)
                                                     else '' end,
                                                case when v_nerr > 1 then 'entren' else 'entre' end)
                                    when v_otros = 1 then '. El control bandeja de los puentes sale en rojo por 1 papel en error que no es una factura, de antes: '
                                                         'este arreglo no lo toca'
                                    else format('. El control bandeja de los puentes sale en rojo por %s papeles en error que no son facturas, '
                                                'de antes: este arreglo no los toca', v_otros) end);
  v_filas := v_filas || case when v_error is null and v_npend = 0
                             then 'ok: listo. No hay que hacer nada más: las facturas a contratistas que lleguen sin retención entran solas'
                             else format('ok: listo. El arreglo no pide nada más, pero quedan facturas en la bandeja de los puentes: %s. Lo '
                                         'que le falta a cada una lo dice la bandeja (select documento_id, estado, codigo, motivo from '
                                         'puente_documentos where tabla = ''facturas'' and estado in (''error'', ''pendiente'');). Las '
                                         'facturas a contratistas que lleguen sin retención entran solas',
                                         concat_ws('; ',
                                           case when v_error is not null
                                                then format('en error, %s: %s al libro hasta que se arregle lo que dice su motivo (con '
                                                            'MX002, su fecha: pasa del tope de fechas del libro o su mes no está abierto) y '
                                                            'se reintente (select fn_puentes_correr();)', left(v_error, 400),
                                                            case when v_nerr > 1 then 'no entran' else 'no entra' end) end,
                                           case when v_npend > 0
                                                then format('esperando, %s: %s', v_npend, left(v_pend, 400)) end))
                        end;
  perform set_config('mx_cf26.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf26.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
