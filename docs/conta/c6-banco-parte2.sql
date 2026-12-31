-- =====================================================================
-- C6 · EL BANCO — c6-banco.sql, PARTE 2 DE 3 (marca 2027010201).
-- GENERADA por pruebas/conta/partir-c6.py desde docs/conta/c6-banco.sql:
-- no se edita a mano. Es lo mismo que el archivo entero, en 3 pegados,
-- para cuando el SQL Editor de Supabase no deja pegarlo de una vez. La
-- historia y el porqué de cada cosa están en c6-banco.sql.
--   1. Pega c6-banco-parte1.sql y ejecuta (dice «ahora la parte 2»).
--   2. Pega c6-banco-parte2.sql y ejecuta (dice «ahora la parte 3»).
--   3. Pega c6-banco-parte3.sql y ejecuta: termina con el resumen corto de
--      siempre, todo en true.
-- Una parte sin las de antes de esta misma marca para con MX000 y no toca
-- nada. Cada una se puede pegar otra vez. Hasta pegar la 3 el banco queda
-- a medias (sus huellas sin sellar: el control lo dice en rojo): no uses la
-- app del banco hasta entonces.
-- Lo de c6-banco.sql va tal cual entre las líneas «-- >>>>> …» y «-- <<<<< …»
-- (en la última parte, desde la «-- >>>>> …» hasta el final).
-- =====================================================================
set local lock_timeout = '500ms';

-- LA GUARDA de la parte 2 de 3: antes tiene que estar pegada, de ESTA
-- versión (su fn_banco_version() dice 2027010201), la parte 1. Lo dice el
-- comentario de esa función: la última parte pegada; o el de siempre, si el
-- archivo entero (o todas sus partes) ya se pegó, y entonces las huellas
-- selladas del banco son las de ahora (si no lo son, algo se pegó a medias
-- después: una parte 1 de un partidor de antes, que no dejaba dicho nada).
-- Si no, para aquí y no toca nada (MX000).
do $$
declare
  v_ver    bigint;
  v_com    text;
  v_paso   int;
  v_entero boolean := false;
begin
  if to_regprocedure('public.fn_banco_version()') is not null then
    execute 'select public.fn_banco_version()' into v_ver;
    v_com := obj_description(to_regprocedure('public.fn_banco_version()'), 'pg_proc');
  end if;
  if v_ver is distinct from 2027010201 then
    raise exception using
      errcode = 'MX000',
      message = format('c6-banco (parte 2 de 3) NO se aplicó, no se tocó nada: antes van las partes de esta misma versión '
                       '(marca 2027010201), en orden, y la base tiene %s. Pega c6-banco-parte1.sql y las siguientes; o el '
                       'archivo entero, c6-banco.sql.',
                       case when v_ver is null then 'el banco sin pegar' else 'el banco de la marca ' || v_ver end);
  end if;
  if v_com = 'c6: la marca de esta versión del banco (AAAAMMDDNN).' then
    if to_regprocedure('public.fn_banco_huellas()') is not null
       and to_regprocedure('public.fn_banco_huellas_calcular()') is not null then
      execute 'select not exists (select 1 from public.fn_banco_huellas() h
                                    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
                                   where a.md5 is distinct from h.md5)'
        into v_entero;
    end if;
    v_paso := case when v_entero then 3 end;
  else
    v_paso := (regexp_match(v_com, '^c6-banco\.sql A MEDIAS: pegada la parte ([0-9]+) de 3 \(marca 2027010201\)\. '))[1]::int;
  end if;
  if v_paso is null or v_paso < 1 then
    raise exception using
      errcode = 'MX000',
      message = format('c6-banco (parte 2 de 3) NO se aplicó, no se tocó nada: antes va la parte %s de esta misma versión '
                       '(marca 2027010201); %s. Pega las partes en orden, desde esa; o el archivo entero, c6-banco.sql.',
                       coalesce(v_paso + 1, 1),
                       case when v_paso is not null then 'la última pegada es la ' || v_paso
                            when v_com = 'c6: la marca de esta versión del banco (AAAAMMDDNN).' then 'el banco no está entero (sus huellas no son las que se sellaron)'
                            else 'la base no dice qué partes se pegaron' end);
  end if;
end $$;

-- >>>>> desde aquí, c6-banco.sql tal cual (parte 2 de 3) >>>>>

-- LA PROPUESTA de un movimiento que no casó solo (lo que ve la bandeja): el
-- motivo (un código), el texto en llano, y las opciones: cada una con la
-- función que la resuelve y sus argumentos (conta.js pinta un botón por
-- opción). p_cands: lo del libro que casaría por monto y fecha, pero no
-- solo (varios, o que otro movimiento también quiere, o un cheque viejo
-- que no dice su número); p_obra: la obra con visita el día de la compra
-- (fn_banco_obra_de: {proyecto_id, dia} o {proyecto_id, desde, hasta}, o
-- {varias}: las de esos días, y no se adivina); p_ctx: el contexto de
-- arriba (sin él, lo lee); p_otros: los tickets con otro total que más
-- se le parecen, hasta tres (la regla de fn_banco_otro_total; los calcula
-- el motor, una vez por llamada).
-- (Las versiones anteriores, sin p_ctx, sin p_otros o con la obra como
-- texto, se quitan: con las dos, una llamada sería ambigua.)
drop function if exists public.fn_banco_proponer(public.movimientos_banco, jsonb, text);
drop function if exists public.fn_banco_proponer(public.movimientos_banco, jsonb, text, jsonb);
drop function if exists public.fn_banco_proponer_base(public.movimientos_banco, jsonb, text, jsonb);
create or replace function public.fn_banco_proponer_base(m public.movimientos_banco, p_cands jsonb, p_obra jsonb,
                                                         p_ctx jsonb default null, p_otros jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  k        jsonb := coalesce(p_ctx, fn_banco_contexto());
  -- NAME y MEMO (las propuestas); NAME solo (transferencias y pagos de
  -- tarjeta: el MEMO lo escribe quien manda el dinero).
  v_txt    text := case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end;
  v_dn     text := m.desc_norm;
  v_tipo   text;
  v_cxp    text := k->>'cxp';
  v_obra   jsonb;
  v_dup    movimientos_banco;
  v_lista  jsonb;
  v_n      int;
  v_pid    text;
  v_p      prestamos;
  v_cta    text;
  v_x      numeric := abs(m.monto);
  v_pagos  jsonb;
  v_es_tr  boolean;
  v_es_pt  boolean;
  v_es_pr  boolean;
  v_es_fee boolean;
  v_abono  boolean := false;
  v_bloq   text;
  v_part   jsonb;
  v_reemb  jsonb;
  v_nombra text;
  v_exacta boolean;
  v_devol  jsonb;
  v_contra jsonb;
  v_dest   jsonb;
  v_tr     jsonb;
  v_ya_tr  jsonb;
  v_varias text;
  v_proc   boolean := false;
  v_cuota  jsonb;
  v_post   boolean;
  v_extra  numeric;
  v_chico  boolean;
  v_o_cap  jsonb;
  v_o_rec  jsonb;
  v_o_st   jsonb;
  v_senal  boolean;
  v_sin_nombre boolean := false;
  v_cobros jsonb;
  v_grupos jsonb;
  v_fact   jsonb;
  v_hay_cobros boolean;
  v_otro_cobro jsonb;
  v_cxcb   text := fn_puente_cuenta_de('cxc');
  v_otra   text;
  v_otra_cta text;
  v_personal boolean := false;
  v_pers   jsonb;
  v_bdj    jsonb;
  v_ol     jsonb;
  v_desconocida boolean := false;
  v_quien  text;
  v_pm     text := '';
  v_t2900  boolean := false;
  v_es_tj  boolean := false;
  v_alta   text;
  v_clasif jsonb;
  v_clasif_txt text;
  v_clasif_recl text[];
  v_nombrado boolean := false;
  v_deuda  jsonb;
  v_deuda_cta text;
  v_prov_nombrado boolean := false;
  v_contr  text;
  v_contr_l text;
  v_mio    jsonb;
  v_mio_txt text;
  v_mot    text;
  v_txt_fin text;
  v_dice_nom boolean := false;
  v_nom_dep  boolean := false;
  v_qb     text;
begin
  v_tipo := coalesce(k->'tipos'->>m.cuenta, fn_banco_tipo_cuenta(m.cuenta));
  -- (14-dic-2026, C-F36) ¿De QuickBooks (Intuit)? El pago en línea (un
  -- depósito), su comisión o la suscripción del programa (fn_banco_intuit).
  v_qb := fn_banco_intuit(v_txt);
  -- (Ronda 4c) EL CRITERIO, una vez y antes de todo: ¿quién es el otro lado
  -- (fn_banco_otro_lado)? Solo en lo que puede ser dinero entre cuentas: una
  -- transferencia (XFER o su descriptor, en NAME), el pago de una tarjeta
  -- visto en el banco (el emisor o los 4 últimos de una tarjeta de la
  -- empresa) o el pago recibido en la tarjeta. Lo demás es un tercero. Los
  -- descriptores, en la descripción del banco (NAME): el MEMO lo escribe
  -- quien manda el dinero.
  -- (14-dic-2026, C-F36: el pago en línea de QuickBooks, aunque llegue como
  -- XFER o diga «TRANSFER», es un tercero que paga por un cliente: nunca
  -- dinero entre cuentas propias, ni «alguien que el banco nombra»)
  v_es_tr := not (v_tipo = 'banco' and m.monto > 0 and v_qb is not distinct from 'pago')
             and (coalesce(m.tipo_banco, '') = 'XFER' or coalesce(v_dn ~* (k->'pat'->>'transferencia'), false));
  v_es_pt := v_tipo = 'banco' and m.monto < 0
             and (coalesce(v_dn ~* (k->'pat'->>'pago_tarjeta'), false)
                  or exists (select 1 from jsonb_array_elements(k->'propias') x
                              cross join jsonb_array_elements_text(coalesce(x->'u4', '[]'::jsonb)) as u(u4)
                              where x->>'tipo' = 'tarjeta' and v_dn ~ ('(^| )' || u.u4 || '( |$)')));
  v_es_pr := v_tipo = 'tarjeta' and m.monto > 0 and coalesce(v_dn ~* (k->'pat'->>'pago_recibido'), false);
  v_ol := case when v_es_tr or v_es_pt or v_es_pr then fn_banco_otro_lado(m) else '{"clase": "tercero"}'::jsonb end;
  -- (la obra con visita el DÍA DE LA COMPRA, no el del banco: la débito de
  -- Chase no trae DTUSER y postea de 1 a 3 días después; antes la compra
  -- del martes en el Taller Ruiz salía con la obra de la visita del jueves)
  if p_obra ? 'proyecto_id' then
    select jsonb_build_object('proyecto_id', p.id, 'nombre', p.nombre,
                              'por', case when p_obra ? 'dia'
                                          then format('la obra con visita el día de la compra, %s (eventos)', p_obra->>'dia')
                                          else format('la única obra con visita del %s al %s (eventos): el banco no dice el día de '
                                                      'la compra', p_obra->>'desde', p_obra->>'hasta') end)
      into v_obra from proyectos p where p.id = p_obra->>'proyecto_id';
  elsif p_obra ? 'varias' then
    select format(' Con visita esos días: %s. El banco no dice en cuál fue la compra: elige la obra.',
                  string_agg(format('%s el %s', coalesce(pj.nombre, x->>'proyecto_id'), x->>'dia'), ', ' order by x->>'dia', pj.nombre))
      into v_varias
      from jsonb_array_elements(p_obra->'varias') x left join proyectos pj on pj.id = x->>'proyecto_id';
  end if;

  -- 0. ¿El mismo que otro que ya entró por el otro camino?
  -- (Ronda 4d) Si el que ya entró está CASADO y lo que dice este del otro
  -- lado contradice su casado (Plaid trajo «Online Transfer to CHK», sin
  -- número, y se confirmó «A 1030»; el QFX dice «TO CHK ...7781», la cuenta
  -- personal de Edgar dada de alta), se dice, «Es el mismo» pide su motivo y
  -- va primero des-casar aquel. Antes «Es el mismo (no entra)» lo descartaba
  -- sin decir nada y el pase quedaba en 1030, en tránsito para siempre.
  if m.posible_duplicado_de is not null and m.duplicado is null then
    select * into v_dup from movimientos_banco where id = m.posible_duplicado_de;
    if v_dup.estado in ('casado', 'en_transito') and v_dup.asiento_id is not null then
      v_contr := fn_banco_criterio(v_dup.monto, fn_banco_otro_lado(m),
                                   fn_banco_libro_lado(v_dup.asiento_id, v_dup.cuenta, v_dup.casado_clase))->>'contradice';
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'posible_duplicado', 'regla', 'importación',
      'texto', format('¿Es el mismo movimiento que el del %s por %s «%s» (entró por %s)? El mismo dinero no entra dos veces: '
                      'dilo y sigue.', v_dup.fecha, v_dup.monto, coalesce(v_dup.descripcion, ''), v_dup.origen)
               -- (format con un argumento nulo da '' y no nulo: el «Ojo», solo
               -- si de verdad se contradicen)
               || case when v_contr is not null
                       then format(' Ojo: si es el mismo, aquel está mal casado: %s. Des-cásalo antes (con su motivo) y di después '
                                   'que este es el mismo: aquel se propondrá por lo que es.', v_contr)
                       else '' end,
      'duplicado_de', v_dup.id,
      'opciones', case when v_contr is not null
                       then jsonb_build_array(
                              jsonb_build_object('texto', format('Des-casar el del %s por %s («%s»): está casado con algo que este '
                                                                 'contradice (con su motivo)', v_dup.fecha, v_dup.monto,
                                                                 coalesce(v_dup.descripcion, '')),
                                                 'llamar', 'fn_banco_descasar', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                 'args', jsonb_build_object('p_movimiento', v_dup.id)),
                              jsonb_build_object('texto', 'Es el mismo (no entra), y aquel queda como está (con su motivo)',
                                                 'llamar', 'fn_banco_duplicado', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                 'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', true)))
                       else jsonb_build_array(
                              jsonb_build_object('texto', 'Es el mismo (no entra)', 'llamar', 'fn_banco_duplicado',
                                                 'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', true))) end
                  || jsonb_build_array(
                       jsonb_build_object('texto', 'Es otro movimiento', 'llamar', 'fn_banco_duplicado',
                                          'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', false))),
      'contradice', v_contr));
  end if;

  -- (Ronda 4d) EL COBRO QUE LA APP REGISTRÓ CON ESTE DEPÓSITO (c3,
  -- fn_cobro_registrar con "movimiento_id") y que no casó solo: EL CRITERIO
  -- lo frenó (el banco dice que el dinero viene de una cuenta de la empresa
  -- o de la personal de Edgar). Su asiento ya tiene este dinero: o es su
  -- cobro (se casa con él, con su motivo), o no lo es (se anula, con su
  -- motivo, y el depósito se propone por lo que es: el pase, el préstamo de
  -- Edgar). Nada más mientras tanto: lo metería dos veces. Antes casaba solo
  -- («R2 el cobro dice este movimiento») y la factura quedaba cobrada con
  -- el dinero de Chase.
  v_mio_txt := fn_banco_cobro_reclama(m.id);
  if v_mio_txt is not null then
    select jsonb_agg(x.o order by x.f, x.id) into v_mio
      from (select c.fecha as f, c.id, o.o
              from cobros c
              cross join lateral (select fn_banco_criterio_libro(m, c.contabilizado_en, 'cobro')->>'contradice' as pm) k
              cross join lateral (
                select jsonb_strip_nulls(jsonb_build_object(
                         'texto', format('Es el cobro del %s por %s%s que la app registró con este depósito%s', c.fecha, c.monto,
                                         coalesce(' (ref ' || c.referencia || ')', ''),
                                         case when k.pm is not null then ' (con su motivo)' else '' end),
                         'llamar', 'fn_banco_casar_con', 'pide_motivo', case when k.pm is not null then true end,
                         'pide', case when k.pm is not null then jsonb_build_array('p_motivo') end,
                         'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('cobro', c.id)))) as o
                 -- (solo si su línea da el depósito: si no, casarlo fallaría)
                 where (select coalesce(sum(l.monto), 0) from asiento_lineas l
                         where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta) = m.monto
                union all
                select jsonb_build_object(
                         'texto', format('No es su cobro: anula el cobro del %s por %s (con su motivo), y este depósito se propone por '
                                         'lo que es', c.fecha, c.monto),
                         'llamar', 'fn_cobro_anular', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                         'args', jsonb_build_object('p_cobro', c.id))) o
             where c.movimiento_id = m.id::text and c.estado = 'vigente') x;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'cobro_que_lo_nombra', 'regla', 'R2', 'otro_lado', v_ol,
      'texto', format('La app registró %s con este depósito, y no casó solo: %s. Si de verdad es ese cobro, cásalo con él (con su '
                      'motivo escrito). Si no (es un pase de una cuenta tuya, o tu dinero), anula ese cobro (con su motivo) y este '
                      'depósito se propone por lo que es. Mientras ese cobro siga vigente, su asiento ya tiene este dinero: otra cosa '
                      'lo metería dos veces.', v_mio_txt,
                      coalesce((select fn_banco_criterio_libro(m, c.contabilizado_en, 'cobro')->>'contradice'
                                  from cobros c where c.movimiento_id = m.id::text and c.estado = 'vigente'
                                 order by c.fecha, c.id limit 1), 'su línea en el libro no da este depósito')),
      'opciones', v_mio));
  end if;
  -- 1. Lo del libro que casaría, pero no solo: se elige. (El otro lado de
  -- una transferencia que ya está en el libro, en su ventana, también sale
  -- aquí: se casa con ESE asiento, nunca otra transferencia.)
  v_n := coalesce(jsonb_array_length(p_cands), 0);
  -- (Ronda 4c) Un depósito que nombra una cuenta de la empresa por su número
  -- (EL CRITERIO) no es el cobro de un cliente: si lo que casaría con él son
  -- cobros (y no la línea de una transferencia), no se propone aquí; abajo
  -- (11) va primero la transferencia, y el cobro con su motivo. (Ronda 4d:
  -- y uno de la cuenta personal de Edgar dada de alta: primero su préstamo
  -- o su aportación, y el cobro con su motivo.)
  if v_n > 0 and m.monto > 0 and v_ol->>'clase' in ('propia', 'personal')
     and not exists (select 1 from jsonb_array_elements(p_cands) c
                      where coalesce((c->>'tr')::boolean, false) or c->>'origen_tabla' is distinct from 'cobros') then
    v_n := 0;
  end if;
  -- (Ronda 5) Lo que casaría son solo CUOTAS de un préstamo registradas
  -- antes que el banco (una semanal: varias por el mismo monto): no es
  -- «elige cuál» por fecha, es R8 «la cuota ya registrada» (8, abajo), con
  -- la de su fecha primero. Antes salía R1 con la más vieja primero. (Lo
  -- que Edgar des-casó sigue aquí, con su «lo des-casaste».)
  if v_n > 0 and v_tipo = 'banco' and m.monto < 0
     and not exists (select 1 from jsonb_array_elements(p_cands) c
                      where coalesce((c->>'tr')::boolean, false) or c->>'origen_tabla' is distinct from 'prestamo_cuotas'
                         or c->>'descasado' is not null)
     and exists (select 1 from prestamo_cuotas q join prestamos p on p.id = q.prestamo_id
                  where q.anulada_el is null and q.movimiento_id is null and q.monto = -m.monto and p.cuenta_banco = m.cuenta
                    and q.fecha between m.fecha - 60 and m.fecha + 3) then
    v_n := 0;
  end if;
  if v_n > 0 then
    v_es_tr := not exists (select 1 from jsonb_array_elements(p_cands) c where not coalesce((c->>'tr')::boolean, false));
    -- (Ronda 4c) Lo que pide su motivo: la línea de una transferencia cuyo
    -- movimiento contradice a este (EL CRITERIO, fn_banco_lados_linea: el
    -- pase a la cuenta personal de Edgar no es el otro lado del depósito de
    -- la reserva), y un cobro, si el banco dice que el dinero viene de una
    -- cuenta propia. Antes esos casaban solos, o su botón entraba sin motivo.
    select jsonb_agg(case when x.pm is not null
                          then fn_banco_opcion_motivo(x.o) || jsonb_build_object('texto', (x.o->>'texto') || ' (con su motivo)')
                          else x.o end order by x.n),
           string_agg(distinct x.pm, '; ') filter (where x.tr),
           string_agg(distinct x.pm, '; ') filter (where not x.tr)
      into v_lista, v_contr, v_contr_l
      from (select c.n, coalesce((c.c->>'tr')::boolean, false) as tr,
                   jsonb_build_object('texto', case when coalesce((c.c->>'tr')::boolean, false)
                                                    then 'Es el otro lado de la ' || coalesce(c.c->>'papel', c.c->>'numero')
                                                    else 'Confirmar cruce con ' || coalesce(c.c->>'papel', c.c->>'numero') end,
                                      'llamar', 'fn_banco_casar_con',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('lineas', c.c->'lineas'))) as o,
                   case when coalesce((c.c->>'tr')::boolean, false)
                        then fn_banco_lados_linea(m, (c.c->>'asiento_id')::uuid)->>'contradice'
                        -- (ronda 4d: lo demás —un asiento escrito a mano, un cobro,
                        -- una cuota—, con EL CRITERIO contra lo que dice ese asiento;
                        -- un ticket o una devolución no se miran)
                        when c.c->>'origen_tabla' in ('recibos', 'cobros_devoluciones') then null
                        else fn_banco_criterio_libro(m, (c.c->>'asiento_id')::uuid,
                                                     case when c.c->>'origen_tabla' = 'cobros' then 'cobro' end)->>'contradice' end as pm
              from jsonb_array_elements(p_cands) with ordinality as c(c, n)) x;
    -- (y, si se contradicen, des-casar el movimiento que puso esa
    -- transferencia, con su motivo: su asiento se reversa y cada uno se
    -- clasifica por lo que es. Clasificar este no se puede mientras esa
    -- línea lo espere: fn_banco_clasificar lo frena y dice esto mismo.)
    if v_contr is not null then
      select v_lista || coalesce(jsonb_agg(jsonb_build_object(
               'texto', format('Des-casar %s de %s del %s por %s («%s»): no es el otro lado de este (con su motivo)',
                               case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta, x.fecha, x.monto,
                               coalesce(x.descripcion, '')),
               'llamar', 'fn_banco_descasar', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
               'args', jsonb_build_object('p_movimiento', x.id)) order by x.fecha, x.id), '[]'::jsonb)
        into v_lista
        from movimientos_banco x
       where x.estado in ('casado', 'en_transito') and x.id <> m.id
         and x.id in (select (case when a.origen_id ~ '^[0-9a-fA-F-]{36}$' then a.origen_id::uuid end)
                        from asientos a
                       where a.origen_tabla = 'movimientos_banco'
                         and a.id in (select (c->>'asiento_id')::uuid from jsonb_array_elements(p_cands) c
                                       where coalesce((c->>'tr')::boolean, false)));
    end if;
    -- (el otro lado de una transferencia cuyo asiento, al casarlo, se
    -- movería dentro de una conciliación confirmada: se dice cuál reabrir)
    select string_agg(distinct x.b, '; ') into v_bloq
      from (select fn_banco_transferencia_bloqueo(m.id, (c->>'asiento_id')::uuid) as b
              from jsonb_array_elements(p_cands) c where coalesce((c->>'tr')::boolean, false)) x
     where x.b is not null;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', case when v_es_tr then 'transferencia_otro_lado' else 'varios_candidatos' end,
      'regla', case when v_es_tr then 'R3' else 'R1' end,
      'texto', case when v_es_tr
                    then 'Es el otro lado de una transferencia que ya está en el libro: cásalo con ella. Otra transferencia '
                         'pondría el mismo dinero dos veces.'
                         || case when v_n > 1 then ' Hay más de una por ese monto: elige la de su fecha.' else '' end
                         || coalesce(' Pero no se casa todavía: ' || v_bloq || '.', '')
                    -- (lo que Edgar des-casó no vuelve a casar solo: se dice, y
                    -- no que «otro movimiento también podría» si no lo hay)
                    when v_n = 1 and p_cands->0->>'descasado' is not null
                    then format('Lo des-casaste de esto (%s): no vuelve a casar solo. Si sí era esto, confirma el cruce. %s',
                                p_cands->0->>'descasado',
                                case when p_cands->0->>'origen_tabla' = 'cobros'
                                     then 'Si el cobro era de otra factura, anúlalo (fn_cobro_anular, con su motivo) y registra '
                                          'el bueno con este depósito (fn_banco_cobrar): cambiarlo de factura es eso.'
                                     else 'Si es otra cosa, di de qué es.' end)
                    when v_n = 1 and coalesce((p_cands->0->>'debil')::boolean, false)
                    then 'Puede ser esto del libro (el mismo monto; un cheque tarda en cobrarse): si lo es, confirma el cruce. '
                         'Clasificarlo lo metería dos veces.'
                    when v_n = 1 and coalesce((p_cands->0->>'otros')::int, 0) > 0
                    then 'Casa con esto del libro (mismo monto, fecha cercana), pero otro movimiento también podría: '
                         'confirma el cruce.'
                    when v_n = 1 then 'Casa con esto del libro (mismo monto, fecha cercana): confirma el cruce.'
                    else format('Casa con %s cosas del libro por el mismo monto y fecha cercana: elige cuál.', v_n) end
               || coalesce(' Ojo: ' || v_contr || ': júntalos solo con su motivo escrito. Si no es el mismo dinero, des-casa el '
                           'otro (con su motivo: su transferencia se reversa) y cada uno se clasifica por lo que es.', '')
               -- (ronda 4d: lo que ya estaba en el libro —un asiento escrito a
               -- mano, un cobro, una cuota— y EL CRITERIO dice otra cosa)
               || coalesce(' Ojo: ' || v_contr_l || '. Si de verdad es esto, confírmalo con su motivo escrito. Si no, ese asiento no es '
                           'este dinero: si se escribió mal, revérsalo (fn_reversar, con su motivo; un cobro, fn_cobro_anular) y este '
                           'movimiento se propone por lo que es.', ''),
      'candidatos', p_cands,
      'otro_lado', case when v_contr is not null or v_contr_l is not null then v_ol end,
      'opciones', v_lista
                  || case when v_n = 1 and p_cands->0->>'descasado' is not null and p_cands->0->>'origen_tabla' = 'cobros'
                          then jsonb_build_array(jsonb_build_object(
                                 'texto', 'El cobro era de otra factura: anúlalo (con su motivo) y registra el bueno con este depósito',
                                 'llamar', 'fn_cobro_anular', 'pide_motivo', true,
                                 'args', jsonb_build_object('p_cobro', p_cands->0->>'origen_id')))
                          else '[]'::jsonb end));
  end if;

  -- 2. La nómina: no se clasifica a mano. (13-nov-2026, Fase 11b: decía
  -- «espera el journal (f11) y casa solo». El journal de Gusto, c15, no
  -- lleva línea del banco: su cargo se casa desde la página de la nómina.)
  -- (Fase 11c: como PALABRA ENTERA, igual que el depósito: «AUGUSTO» no es Gusto)
  if m.monto < 0 and fn_banco_dice_nomina(m.desc_norm, m.memo) then
    return jsonb_build_object(
      'motivo', 'nomina', 'regla', 'R6',
      'texto', 'Débito de nómina (Gusto): se casa desde Contabilidad → Nómina → Cargos de Gusto, con lo que su nómina dejó por '
               'pagar (el neto, los impuestos, las deducciones); la cuota mensual de Gusto también se resuelve ahí. Si su nómina '
               'todavía no está, sube antes su «Payroll journal» en Contabilidad → Nómina. No se clasifica a mano: la mano de '
               'obra entra solo por su nómina. Si es la nómina del proveedor anterior (antes de Gusto), registra su journal '
               'desde el SQL Editor: fn_banco_nomina(movimiento, las líneas de su journal).');
  end if;

  -- 3. Un depósito devuelto (cheque rebotado) o revertido: la devolución de
  -- su cobro (la factura vuelve a quedar por cobrar). ANTES que el cargo del
  -- banco: «DEPOSITED ITEM RETURNED NSF» dice NSF y no es una comisión; antes
  -- salía como «Cargo del banco · 6130», su único botón dejaba la factura
  -- cobrada y 9,000 de gasto. Su comisión («RETURNED ITEM FEE», un FEE o
  -- una palabra FEE o CHARGE) sí es un cargo del banco: va abajo.
  v_es_fee := coalesce(m.tipo_banco, '') in ('FEE', 'SRVCHG') or v_txt ~ '(^| )(FEE|CHARGE)( |$)';
  if v_tipo = 'banco' and m.monto < 0 and not v_es_fee and coalesce(v_txt ~* (k->'pat'->>'cheque_devuelto'), false) then
    select jsonb_agg(jsonb_build_object('texto', format('Devolver el cobro del %s por %s%s', c.fecha, c.monto,
                                                        coalesce(' (ref ' || c.referencia || ')', '')),
                                        'llamar', 'fn_banco_devolver',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_cobro', c.id,
                                                                   'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
                     order by c.fecha desc)
      into v_lista
      from (select c.* from cobros c
             where c.estado = 'vigente' and c.cuenta = m.cuenta and c.monto = -m.monto and c.fecha between m.fecha - 90 and m.fecha
               and not exists (select 1 from cobros_devoluciones d where d.cobro_id = c.id)
             order by c.fecha desc limit 5) c;
    -- (el cheque de un depósito de VARIOS: su cobro los junta —el depósito de
    -- dos cheques entró como un cobro de 13,000.00— y rebota uno; su
    -- factura, o su aplicación, suma lo devuelto. Antes no salía nada y el
    -- texto mandaba a fn_banco_devolver, que pedía el cobro entero)
    select jsonb_agg(jsonb_build_object(
             'texto', format('Rebotó el cheque de la factura #%s (%s) del depósito del %s por %s: se devuelve ese cobro y lo que no '
                             'rebotó (%s) se registra otra vez en esta fecha', c.num, -m.monto, c.fecha, c.monto, c.monto + m.monto),
             'llamar', 'fn_banco_devolver',
             'args', jsonb_build_object('p_movimiento', m.id, 'p_cobro', c.app,
                                        'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
             order by c.fecha desc, c.num)
      into v_part
      from (select c.id, c.fecha, c.monto, g.app, fa.num
              from cobros c
              join lateral (select x.factura_id as f, min(x.id::text) as app, sum(x.monto) as s
                              from aplicaciones_cobro x where x.cobro_id = c.id group by x.factura_id) g on g.s = -m.monto
              join facturas fa on fa.id = g.f
             where c.estado = 'vigente' and c.cuenta = m.cuenta and c.monto > -m.monto and c.fecha between m.fecha - 90 and m.fecha
               and not exists (select 1 from cobros_devoluciones d where d.cobro_id = c.id)
               and not exists (select 1 from aplicaciones_cobro x where x.cobro_id = c.id and (x.factura_id is null or x.desde_anticipo))
             order by c.fecha desc limit 5) c;
    -- (Ronda 4: los dos cheques de la MISMA factura: el cobro tiene una sola
    -- aplicación, más grande que lo que rebotó; rebotó una parte de ella)
    select coalesce(v_part, '[]'::jsonb) || coalesce(jsonb_agg(jsonb_build_object(
             'texto', format('Rebotó %s del depósito del %s (el cobro de %s a la factura #%s): se devuelve ese cobro y quedan %s '
                             'cobrados de ella, registrados otra vez en esta fecha', -m.monto, c.fecha, c.monto, c.num,
                             c.monto + m.monto),
             'llamar', 'fn_banco_devolver',
             'args', jsonb_build_object('p_movimiento', m.id, 'p_cobro', c.app,
                                        'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
             order by c.fecha desc, c.num), '[]'::jsonb)
      into v_part
      from (select c.id, c.fecha, c.monto, x.id as app, fa.num
              from cobros c
              join aplicaciones_cobro x on x.cobro_id = c.id
              join facturas fa on fa.id = x.factura_id
             where c.estado = 'vigente' and c.cuenta = m.cuenta and c.monto > -m.monto and c.fecha between m.fecha - 90 and m.fecha
               and x.monto > -m.monto and x.descuento = 0 and not x.desde_anticipo
               and (select count(*) from aplicaciones_cobro y where y.cobro_id = c.id) = 1
               and not exists (select 1 from cobros_devoluciones d where d.cobro_id = c.id)
             order by c.fecha desc limit 5) c;
    v_part := nullif(v_part, '[]'::jsonb);
    -- (Ronda 4: sin cobro en la app, el cheque de una factura de QuickBooks
    -- —de antes del corte, cobrada allí: el depósito del 30-sep en tránsito
    -- que rebota en octubre—: vuelve a quedar por cobrar contra su partida.
    -- Primero la que nombra una partida de la apertura; después, la del
    -- mismo monto.)
    if v_lista is null and v_part is null then
      select jsonb_agg(jsonb_build_object(
               'texto', format('Rebotó el cheque de la factura #%s (%s, de QuickBooks: cobrada antes del corte): vuelve a quedar '
                               'por cobrar %s', f.num, f.proyecto_id, -m.monto),
               'llamar', 'fn_banco_clasificar',
               'args', jsonb_build_object('p_movimiento', m.id,
                                          'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cxcb, 'factura_id', f.id)),
                                          'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
               order by f.nombrada desc, f.fecha desc, f.id)
        into v_part
        from (select f.id, f.num, f.proyecto_id, f.fecha,
                     exists (select 1 from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                              where c.cuenta = m.cuenta and c.tipo = 'apertura' and pa.lado = 'libro'
                                and pa.descripcion ~ ('#' || f.num || '([^0-9]|$)')) as nombrada
                from facturas f
               where f.fecha < fn_puente_corte() and f.estado is distinct from 'anulada' and f.monto >= -m.monto
                 and coalesce((select sum(l.monto) from asiento_lineas l
                                where l.partida_tabla = 'facturas' and l.partida_id = f.id::text
                                  and l.cuenta in (v_cxcb, fn_puente_cuenta_de('retencion_cxc'))), 0) - m.monto <= round(f.monto, 2)
                 and (f.monto = -m.monto
                      or exists (select 1 from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                                  where c.cuenta = m.cuenta and c.tipo = 'apertura' and pa.lado = 'libro'
                                    and pa.descripcion ~ ('#' || f.num || '([^0-9]|$)')))
               order by 5 desc, f.fecha desc, f.id
               limit 5) f;
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'devolucion', 'regla', 'R9',
      'texto', case when v_lista is null and v_part is not null and v_part->0->>'llamar' = 'fn_banco_clasificar'
                    then 'Un depósito devuelto o revertido, sin un cobro en la app por ese monto: ¿el cheque de una factura de '
                         'QuickBooks (cobrada antes del corte)? Vuelve a quedar por cobrar contra su partida (la cuenta por cobrar '
                         'de esa factura, con su motivo). No es un gasto del banco ni baja el ingreso.'
                    when v_lista is null and v_part is null
                    then 'Un depósito devuelto o revertido, y no encuentro un cobro vigente por ese monto en los últimos 90 días: '
                         '¿de cuál es? (fn_banco_devolver con su cobro; si el depósito era de varios cheques y su cobro los junta, '
                         'con la aplicación del que rebotó; si es de una factura de QuickBooks, fn_banco_clasificar con '
                         '{"cuenta": "' || v_cxcb || '", "factura_id": …} y su motivo). No es un gasto del banco.'
                    when v_lista is null
                    then 'Un depósito devuelto: el cheque de un depósito de varios, y su cobro los junta. Se devuelve el cobro en '
                         'esta fecha y lo que no rebotó se registra otra vez el mismo día (lo que no rebotó sigue cobrado; lo del '
                         'cheque que rebotó vuelve a quedar por cobrar, aunque sea de la misma factura). No es un gasto del banco.'
                    else 'Un depósito devuelto o revertido: se devuelve su cobro en esta fecha (la factura vuelve a quedar por '
                         'cobrar). No es un gasto del banco.' end,
      'opciones', case when v_lista is not null or v_part is not null
                       then coalesce(v_lista, '[]'::jsonb) || coalesce(v_part, '[]'::jsonb) end));
  end if;

  -- 3b. (14-dic-2026, C-F36) LA COMISIÓN DE QUICKBOOKS PAYMENTS: el cargo
  -- «TRAN FEE» de Intuit («ORIG CO NAME:INTUIT … CO ENTRY DESCR:TRAN FEE
  -- …») es lo que QuickBooks se queda por los pagos en línea de los
  -- clientes: el pago llega ENTERO en su depósito y la comisión, aparte, en
  -- este cargo (a menudo el mismo día). Una regla FIJA DE PROPUESTA, como
  -- la de los intereses de la tarjeta: una sola opción, a la cuenta de los
  -- cargos del banco (la del descriptor «cargo_banco»: 6130, «Cargos
  -- bancarios y comisiones de tarjeta»), sin obra; NUNCA entra sola (la
  -- regla fija que postea, R7, pide el tipo FEE o SRVCHG del banco y su
  -- descriptor, y esto es un ACH). Su motivo sigue siendo el de un cargo
  -- «sin ticket»: la Bandeja nueva ya lo junta con los demás de su
  -- comercio («Intuit · comisiones de tarjeta»), lo que Edgar le enseñó
  -- vale igual, y se acepta con su toque; aquí solo se le añade su opción y
  -- su texto. Antes salía «sin ticket», sin ningún botón. Va antes que el
  -- cargo del banco por su descriptor (4): si Edgar ajustó ese patrón y
  -- también lo nombra, esto dice qué es (va a la misma cuenta).
  if m.monto < 0 and v_qb is not distinct from 'comision' then
    v_cta := coalesce(k->'dest'->>'cargo_banco', '6130');
    return jsonb_build_object(
      'motivo', 'sin_ticket', 'regla', 'R10', 'pago_qb', jsonb_build_object('clase', 'comision'),
      'texto', format('Comisión de QuickBooks Payments: lo que QuickBooks se queda por los pagos en línea de tus clientes (cada pago '
                      'llega entero en su depósito, y la comisión, aparte, en este cargo). Va a %s (%s), sin obra. No entra solo: '
                      'confírmalo.', v_cta, coalesce((select c.nombre from cuentas c where c.codigo = v_cta), 'sin nombre')),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Comisión de QuickBooks Payments · ' || v_cta,
                                     'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object(
                                                                  'cuenta', v_cta,
                                                                  'memo', left('Comisión de QuickBooks Payments · '
                                                                               || coalesce(m.descripcion, ''), 200)))))));
  end if;

  -- 4. Un cargo del banco o de la tarjeta que la regla fija no tomó (el tipo
  -- del banco no lo confirma): se propone.
  if m.monto < 0 and coalesce(v_txt ~* (k->'pat'->>'cargo_banco'), false) then
    v_cta := k->'dest'->>'cargo_banco';
    return jsonb_build_object(
      'motivo', 'cargo_banco', 'regla', 'R7',
      'texto', format('Parece un cargo del banco o de la tarjeta (%s), pero el tipo del banco (%s) no lo confirma: confírmalo.',
                      v_cta, coalesce(m.tipo_banco, 'sin tipo')),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Cargo del banco · ' || v_cta, 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cta))))));
  end if;

  -- 5. Intereses: los que paga el banco (4910) y los que cobra la tarjeta (7100).
  if v_tipo = 'banco' and m.monto > 0 and (m.tipo_banco = 'INT' or coalesce(v_txt ~* (k->'pat'->>'interes'), false)) then
    v_cta := k->'dest'->>'interes';
    return jsonb_build_object(
      'motivo', 'interes', 'regla', 'R7',
      'texto', format('Parecen intereses del banco (%s), pero el tipo y la descripción no lo dicen los dos: confírmalo.', v_cta),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Intereses · ' || v_cta, 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cta))))));
  end if;
  if v_tipo = 'tarjeta' and m.monto < 0 and (m.tipo_banco = 'INT' or coalesce(v_txt ~* (k->'pat'->>'interes_tarjeta'), false)) then
    v_cta := k->'dest'->>'interes_tarjeta';
    return jsonb_build_object(
      'motivo', 'interes_tarjeta', 'regla', 'R10',
      'texto', format('Intereses de la tarjeta: %s.', v_cta),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Intereses · ' || v_cta, 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cta))))));
  end if;

  -- 6. Retiro de cajero: pregunta, nunca automático. (Ronda 4b: «para mí»
  -- es una distribución, patrimonio del accionista: pide su motivo escrito,
  -- como todo lo que va del banco al patrimonio sin una cuenta personal
  -- dada de alta que lo diga. Antes entraba a 3200 con solo pulsarlo.)
  if v_tipo = 'banco' and m.monto < 0 and (m.tipo_banco = 'ATM' or coalesce(v_txt ~* (k->'pat'->>'cajero'), false)) then
    return jsonb_build_object(
      'motivo', 'cajero', 'regla', 'R5',
      'texto', '¿Caja chica o para ti? Un retiro de cajero no es gasto: entra a la caja chica (1050) y cada compra en efectivo sale '
               'de ahí con su ticket; o es para Edgar (3200, distribución: con su motivo escrito).',
      'opciones', jsonb_build_array(
        jsonb_build_object('texto', 'Caja chica · ' || (k->>'caja'), 'llamar', 'fn_banco_clasificar',
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', k->>'caja')))),
        jsonb_build_object('texto', 'Para mí · 3200 (con su motivo)', 'llamar', 'fn_banco_clasificar',
                           'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', '3200'))))));
  end if;

  -- 7. Un Zelle de Edgar: aporte o préstamo del accionista, nunca ingreso.
  -- (Ronda 4b: con su motivo escrito: un Zelle no trae el número de una
  -- cuenta personal dada de alta.)
  if v_tipo = 'banco' and m.monto > 0 and coalesce(v_txt ~* (k->'pat'->>'zelle_edgar'), false) then
    return jsonb_build_object(
      'motivo', 'aporte_edgar', 'regla', 'R2',
      'texto', 'Dinero de Edgar a la empresa: una aportación (3100) o un préstamo del accionista (2900), con su motivo escrito. '
               'Nunca ingreso.',
      'opciones', jsonb_build_array(
        jsonb_build_object('texto', 'Préstamo del accionista · 2900 (con su motivo)', 'llamar', 'fn_banco_clasificar',
                           'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', '2900')))),
        jsonb_build_object('texto', 'Aportación · 3100 (con su motivo)', 'llamar', 'fn_banco_clasificar',
                           'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', '3100'))))));
  end if;

  -- 8. La cuota de un préstamo. Primero, la cuota que YA está registrada
  -- sin su movimiento (con el statement del prestamista, antes que el
  -- banco) por ese monto: casar con ella, nunca registrar otra. Después, por
  -- su descriptor, la cuota nueva con su partición.
  if v_tipo = 'banco' and m.monto < 0 then
    select jsonb_agg(jsonb_build_object('texto', format('Es la cuota de %s del %s (ya registrada, %s): casar con ella', p.prestamista,
                                                        q.fecha, a.numero),
                                        'llamar', 'fn_banco_casar_con',
                                        'args', jsonb_build_object('p_movimiento', m.id,
                                                                   'p_con', jsonb_build_object('asiento', q.asiento_id)))
                     -- (ronda 5b: la de su fecha primero, con el coste del casado
                     -- solo: un día de retraso del banco cuesta 1, uno de adelanto 3)
                     order by (case when q.fecha <= m.fecha then m.fecha - q.fecha else 3 * (q.fecha - m.fecha) end), q.fecha)
      into v_cuota
      from prestamo_cuotas q
      join prestamos p on p.id = q.prestamo_id
      join asientos a on a.id = q.asiento_id
     where q.anulada_el is null and q.movimiento_id is null and q.monto = -m.monto and p.cuenta_banco = m.cuenta
       and q.fecha between m.fecha - 60 and m.fecha + 3
       and exists (select 1 from asiento_lineas l
                    where l.asiento_id = q.asiento_id and l.cuenta = m.cuenta
                      and not exists (select 1 from banco_casado_lineas cl
                                       where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
    select count(*), min(x->>'id') into v_n, v_pid
      from jsonb_array_elements(k->'prestamos') x
     where x->>'cuenta_banco' = m.cuenta
       and (((x->>'descriptor') is not null and v_txt ~* (x->>'descriptor'))
            -- (ronda 4c: o el banco nombra el número de su cuenta, dado de
            -- alta como de la empresa: EL CRITERIO, una deuda propia)
            or (v_ol->>'tipo' = 'deuda' and v_ol->>'cuenta' in (x->>'cuenta', x->>'cuenta_largo')));
    if v_cuota is not null then
      return jsonb_build_object(
        'motivo', 'cuota_prestamo', 'regla', 'R8',
        'texto', 'La cuota de este préstamo ya está registrada (con el statement del prestamista) y espera su cargo del banco: '
                 'cásalo con ella. Registrar otra la pondría dos veces (capital e interés).'
                 || case when jsonb_array_length(v_cuota) > 1
                         then ' Hay varias por ese monto esperando su cargo: la de su fecha va primero.' else '' end,
        'opciones', v_cuota);
    end if;
    -- (Ronda 4) LA CUOTA YA REGISTRADA POR OTRO MONTO (a 10 días o menos): el
    -- banco cobró la cuota redondeada (1,050.00 por 1,029.33) o con un
    -- recargo. Es ESA cuota: se casa con ella y la diferencia va a capital
    -- (lo pagado de más) o a interés (un recargo), según su statement; la
    -- registrada se anula y se registra otra vez con el cargo. Antes la
    -- bandeja no la nombraba y sus botones registraban OTRA cuota: el
    -- capital bajaba dos veces y la primera quedaba «en circulación» para
    -- siempre.
    select jsonb_agg(x.o order by x.d, x.fecha, x.n), bool_or(x.post) into v_cuota, v_post
      from (select abs(q.fecha - m.fecha) as d, q.fecha, n.n,
                   exists (select 1 from prestamo_cuotas q2
                            where q2.prestamo_id = q.prestamo_id and q2.anulada_el is null and q2.fecha > q.fecha) as post,
                   jsonb_build_object(
                     'texto', format('Es la cuota de %s del %s (registrada por %s; el banco cobró %s): %s', p.prestamista, q.fecha,
                                     q.monto, -m.monto,
                                     case n.n when 1 then format('la diferencia (%s) a capital', -m.monto - q.monto)
                                              else format('la diferencia (%s) a interés (un recargo, según el statement)',
                                                          -m.monto - q.monto) end),
                     'llamar', 'fn_banco_casar_con',
                     'args', jsonb_build_object('p_movimiento', m.id,
                                                'p_con', jsonb_build_object('cuota', q.id,
                                                                            'diferencia', case n.n when 1 then 'capital' else 'interes' end))) as o
              from prestamo_cuotas q
              join prestamos p on p.id = q.prestamo_id
              cross join (values (1), (2)) as n(n)
             where q.anulada_el is null and q.movimiento_id is null and q.monto <> -m.monto and p.cuenta_banco = m.cuenta
               and q.fecha between m.fecha - 10 and m.fecha + 10
               -- (ronda 5b: de cada préstamo, solo su cuota más cercana en
               -- fecha: en una semanal, ±10 días son también la cuota anterior
               -- y la siguiente, y el botón de la vecina la anulaba y la
               -- registraba otra vez con la fecha del cargo)
               and not exists (select 1 from prestamo_cuotas q2
                                where q2.prestamo_id = q.prestamo_id and q2.anulada_el is null and q2.movimiento_id is null
                                  and q2.monto <> -m.monto and q2.fecha between m.fecha - 10 and m.fecha + 10
                                  and (case when q2.fecha <= m.fecha then m.fecha - q2.fecha else 3 * (q2.fecha - m.fecha) end)
                                      < (case when q.fecha <= m.fecha then m.fecha - q.fecha else 3 * (q.fecha - m.fecha) end))
               and q.capital + (-m.monto - q.monto) * (case n.n when 1 then 1 else 0 end) >= 0
               and q.interes + (-m.monto - q.monto) * (case n.n when 2 then 1 else 0 end) >= 0
               -- (ronda 5: a capital solo sin cuotas posteriores —su saldo las
               -- movería—; a interés, siempre)
               and (n.n = 2 or not exists (select 1 from prestamo_cuotas q2
                                            where q2.prestamo_id = q.prestamo_id and q2.anulada_el is null and q2.fecha > q.fecha))
               and exists (select 1 from asiento_lineas l
                            where l.asiento_id = q.asiento_id and l.cuenta = m.cuenta
                              and not exists (select 1 from banco_casado_lineas cl
                                               where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente))) x;
    if v_cuota is not null then
      return jsonb_build_object(
        'motivo', 'cuota_prestamo', 'regla', 'R8',
        'texto', 'La cuota de este préstamo ya está registrada, por otro monto, y espera su cargo del banco: es ella (la cuota '
                 'redondeada, o con un recargo). Cásalo con ella: la diferencia va a capital o a interés, según el statement '
                 'del prestamista. Registrar otra la pondría dos veces.'
                 || case when coalesce(v_post, false)
                         then ' Con una cuota posterior ya registrada, la diferencia solo puede ir a interés (a capital movería el '
                              'saldo de las que siguen): si va a capital, anula antes la posterior desde el SQL Editor '
                              '(fn_prestamo_cuota_anular, con su motivo; de la última hacia atrás), pulsa, y vuelve a registrarla.'
                         else '' end,
        'opciones', v_cuota);
    end if;
    if v_n = 1 then
      select p.* into v_p from prestamos p where p.id = v_pid::uuid;
      v_part := fn_prestamo_particion(v_p.id, m.fecha, -m.monto);
      -- Un pago que la fórmula no sabe repartir (a días de la cuota
      -- anterior: un abono aparte; o menos que la cuota) pide el statement.
      -- El abono solo a capital, al final y solo a días de la cuota.
      if coalesce((v_part->>'pide_statement')::boolean, false) then
        return jsonb_build_object(
          'motivo', 'cuota_prestamo', 'regla', 'R8',
          'texto', format('Un pago a %s que la fórmula no sabe repartir (%s). Regístralo con el capital y el interés del statement '
                          'del prestamista (fn_prestamo_cuota con p_capital y p_interes)%s.', v_p.prestamista, v_part->>'aviso',
                          case when v_part->>'aviso' like 'a % días de la cuota%'
                               then '; un abono solo a capital (un «principal only») va entero a capital' else '' end),
          'particion', v_part,
          'opciones', jsonb_build_array(
            jsonb_build_object('texto', format('Con el capital y el interés del statement de %s', v_p.prestamista),
                               'llamar', 'fn_prestamo_cuota', 'pide', jsonb_build_array('p_capital', 'p_interes'),
                               'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id)))
            || case when v_part->>'aviso' like 'a % días de la cuota%'
                    then jsonb_build_array(
                           jsonb_build_object('texto', format('Abono solo a capital de %s (todo a capital, sin interés)', v_p.prestamista),
                                              'llamar', 'fn_prestamo_cuota',
                                              'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id,
                                                                         'p_capital', (-m.monto)::text, 'p_interes', '0.00')))
                    else '[]'::jsonb end);
      end if;
      -- (Ronda 4) La cuota del mes con un extra a capital en el mismo cargo:
      -- la fórmula (el interés del mes; el resto, con el extra, a capital).
      if v_part ? 'extra' then
        -- (Ronda 5) Un extra CHICO (menos del 10 % de la cuota: 36.68 sobre
        -- 733.56, 25.00 sobre 300.00) es casi siempre un recargo por pagar
        -- tarde, no un abono a capital: va primero como recargo (a interés,
        -- un gasto) y los dos botones piden su motivo; a capital sin motivo,
        -- solo un extra grande (y el recargo, tercero). Antes 25.00 de más
        -- bajaban el capital con un botón sin motivo y ningún cuadre lo veía.
        v_extra := (v_part->>'extra')::numeric;
        v_chico := v_extra < round(v_p.cuota * 0.10, 2);
        v_o_cap := jsonb_build_object('texto', format('Cuota de %s más %s a capital (un abono extra)', v_p.prestamista, v_part->>'extra'),
                                      'llamar', 'fn_prestamo_cuota',
                                      'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id));
        v_o_st  := jsonb_build_object('texto', format('Con el capital y el interés del statement de %s', v_p.prestamista),
                                      'llamar', 'fn_prestamo_cuota', 'pide', jsonb_build_array('p_capital', 'p_interes'),
                                      'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id));
        v_o_rec := case when v_p.cuota - (v_part->>'interes')::numeric >= 0
                        then jsonb_build_object('texto', format('Cuota de %s con un recargo de %s (a interés, un gasto; con su motivo)',
                                                                v_p.prestamista, v_part->>'extra'),
                                                'llamar', 'fn_prestamo_cuota', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id,
                                                                           'p_capital', (v_p.cuota - (v_part->>'interes')::numeric)::text,
                                                                           'p_interes', ((v_part->>'interes')::numeric + v_extra)::text)) end;
        v_chico := v_chico and v_o_rec is not null;
        return jsonb_build_object(
          'motivo', 'cuota_prestamo', 'regla', 'R8',
          'texto', format('Cuota del préstamo de %s con %s de más (%s): %s. Si tienes el statement del prestamista, manda él.',
                          v_p.prestamista, v_part->>'extra', v_part->>'aviso',
                          case when v_chico
                               then 'tan poco es casi siempre un recargo por pagar tarde (a interés, un gasto), no un abono a capital: '
                                    'di cuál es, con su motivo'
                               else format('la fórmula pone el interés %s y lo demás a capital',
                                           fn_prestamo_periodo(v_p.cuotas_al_anio, 'del')) end),
          'particion', v_part,
          'opciones', case when v_chico then jsonb_build_array(v_o_rec, fn_banco_opcion_motivo(v_o_cap), v_o_st)
                           else jsonb_build_array(v_o_cap, v_o_st)
                                || case when v_o_rec is not null then jsonb_build_array(v_o_rec) else '[]'::jsonb end end);
      end if;
      return jsonb_build_object(
        'motivo', 'cuota_prestamo', 'regla', 'R8',
        'texto', format('Cuota del préstamo de %s: la partición que da la fórmula está abajo; si tienes el statement del '
                        'prestamista, manda él (capital e interés).', v_p.prestamista),
        'particion', v_part,
        'opciones', jsonb_build_array(jsonb_build_object('texto', 'Cuota de ' || v_p.prestamista, 'llamar', 'fn_prestamo_cuota',
                                       'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id))));
    end if;
  end if;

  -- 9. Dinero entre cuentas propias (el pago de una tarjeta, el pase a la
  -- reserva). En su DIRECCIÓN: de un banco a otro banco o a una tarjeta;
  -- una tarjeta que manda dinero a un banco (un adelanto de efectivo) no se
  -- supone nunca. Los descriptores, en la descripción del banco (NAME), y
  -- con su señal: en el banco, el nombre del emisor de la tarjeta
  -- (pago_tarjeta) o los 4 últimos de una tarjeta de la empresa; en la
  -- tarjeta, que el abono dice que es un pago (pago_recibido). Antes todo
  -- abono en una tarjeta era «dinero entre cuentas propias» y la bandeja
  -- solo ofrecía transferencias: la devolución de Home Depot, confirmada
  -- «desde 1010», dejaba el costo sin bajar y a Chase con un cargo en
  -- circulación que el banco no iba a traer nunca. Un abono sin esa señal
  -- es la devolución de una compra (12, abajo). (Ronda 4c: la señal y EL
  -- CRITERIO se leen arriba, una vez.)
  -- (Ronda 4) LA OTRA CUENTA que nombra la transferencia («TO CHK ...7781»),
  -- en NAME (si el banco lo cortó —«...778»—, en la nota que trae entera).
  -- (Ronda 4b) Y QUÉ ES ESE NÚMERO (fn_banco_otro_lado; también la tarjeta
  -- que nombra el pago de una tarjeta): de una cuenta de la empresa (su
  -- estado de cuenta, su tarjeta, su nombre en QuickBooks); una cuenta
  -- personal de Edgar que él dio de alta (fn_banco_cuenta_personal, o su
  -- tarjeta personal dada de alta en 2900); o un número que no se conoce.
  -- Solo la personal dada de alta se propone como patrimonio del
  -- accionista sin motivo. Un número que no se conoce NO es personal por
  -- defecto —la reserva recién abierta antes de su primer estado de
  -- cuenta, una tarjeta nueva, la línea de crédito, un préstamo, una cuenta
  -- de ahorro en otro banco—: «cuenta_desconocida», cada opción pide su
  -- motivo y el texto dice cómo darlo de alta (como de la empresa o como
  -- personal). Antes todo número que no era de la empresa se daba por la
  -- cuenta personal de Edgar: el primer pase a la reserva salía
  -- «distribución · 3200» sin motivo (5,000.00 a 3200, y nada lo decía
  -- cuando llegaba el estado de cuenta de la reserva), y el depósito desde
  -- la personal por el mismo monto que una factura abierta dejaba el
  -- control en rojo (cuadre 52) con solo pulsar su botón.
  -- (Ronda 4c) Y CON EL CRITERIO ENTERO: la transferencia SIN número que
  -- nombra a alguien («TO EDGAR M PERSONAL», «FROM EDGAR M MARTINEZ») no se
  -- supone entre cuentas propias: «otro_lado_nombrado» en un retiro, y en
  -- un depósito sus cuentas propias y el patrimonio, todo con su motivo; la
  -- DEUDA PROPIA dada de alta por su número (la línea de crédito, un
  -- préstamo) es su pago o su desembolso, contra su cuenta y sin motivo
  -- («deuda_propia»); y un retiro que así nombra a un proveedor es su pago
  -- (10, abajo).
  -- (lo personal, lo desconocido y lo nombrado, en un banco)
  v_otra := case when v_tipo = 'banco' then v_ol->>'ultimos4' end;
  v_otra_cta := case when v_tipo = 'banco' and v_ol->>'clase' = 'propia' then v_ol->>'cuenta' end;
  v_personal := v_tipo = 'banco' and coalesce(v_ol->>'clase' = 'personal', false);
  v_desconocida := v_tipo = 'banco' and coalesce(v_ol->>'clase' = 'desconocida', false);
  v_nombrado := v_tipo = 'banco' and v_ol->>'clase' = 'tercero' and coalesce((v_ol->>'transferencia')::boolean, false);
  v_deuda_cta := case when v_tipo = 'banco' and v_ol->>'clase' = 'propia' and v_ol->>'tipo' = 'deuda' then v_ol->>'cuenta' end;
  v_prov_nombrado := v_nombrado and m.monto < 0
                     and exists (select 1 from jsonb_array_elements(k->'proveedores') p
                                  where jsonb_typeof(p->'pats') = 'array'
                                    and exists (select 1 from jsonb_array_elements_text(p->'pats') t(pat)
                                                 where position(t.pat in ' ' || v_txt || ' ') > 0));
  if v_personal or v_desconocida or v_nombrado then
    v_pm := case when v_desconocida or v_nombrado then ' (con su motivo)' else '' end;
    -- (¿el número es de una tarjeta, no de una cuenta? el pago de una tarjeta)
    v_es_tj := v_otra is not null and coalesce(fn_banco_otra_cuenta(v_dn), fn_banco_otra_cuenta(fn_banco_norm(m.memo))) is null;
    -- (la tarjeta personal de Edgar dada de alta en 2900, para sus tickets:
    -- pagarla baja lo que la empresa le debe)
    v_t2900 := v_personal and exists (select 1 from tarjetas t join cuentas c on c.codigo = t.cuenta
                                       where t.ultimos4 = v_otra and t.activa and c.tipo = 'pasivo'
                                         and c.etiqueta_fiscal = 'accionista');
    v_quien := case when v_personal then format('su cuenta ····%s, %s', v_otra, v_ol->>'nombre')
                    when v_nombrado then format('«%s», que el banco nombra sin número de cuenta', v_ol->>'nombra')
                    else format('¿su cuenta personal? ····%s, sin dar de alta', v_otra) end;
    -- (cómo dar de alta el número: lo que dice el texto de la desconocida)
    if v_desconocida then
      v_alta := format('Si es de la empresa (la reserva recién abierta, una cuenta nueva, una tarjeta nueva, la línea de crédito, un '
                       'préstamo, una cuenta de ahorro en otro banco), da de alta su número: %s; y vuelve a «Casar»: se propone como '
                       'lo que es (dinero entre cuentas propias; de la línea de crédito o de un préstamo, su pago o su desembolso), '
                       'sin motivo. Si es tu cuenta personal, dala de alta desde el SQL Editor (select fn_banco_cuenta_personal(''%s'', '
                       '''el nombre de la cuenta'');) y se propone como lo que es (préstamo, aportación o distribución), sin motivo. '
                       'Mientras tanto, cada opción pide su motivo escrito: nada va al patrimonio del accionista ni a otra cuenta '
                       'propia sin decir por qué.',
                       case when v_es_tj
                            then format('si es una tarjeta de la empresa, dala de alta en su cuenta (select fn_tarjeta_alta(''%s'', '
                                        '''2100-…'', ''el titular'');) o sube su estado de cuenta', v_otra)
                            else format('sube su estado de cuenta (su número queda), o confírmalo antes con un lote vacío a su cuenta '
                                        'del plan desde el SQL Editor (select fn_banco_importar_filas(''{"origen": "mano", "cuenta": '
                                        '"1030", "ultimos4": "%s", "confirmo_cuenta": true, "nombre": "su número ····%s", "filas": '
                                        '[]}''); con la cuenta que sea: 1030 es la reserva, 2510 la línea de crédito, 2520 o 2530 un '
                                        'préstamo de vehículo)', v_otra, v_otra) end,
                       v_otra);
    end if;
    v_pers := (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                         'texto', x.texto || v_pm, 'llamar', 'fn_banco_clasificar',
                         'pide_motivo', case when v_desconocida or v_nombrado then true end,
                         'pide', case when v_desconocida or v_nombrado then jsonb_build_array('p_motivo') end,
                         'args', jsonb_build_object('p_movimiento', m.id, 'p_lineas',
                                   jsonb_build_array(jsonb_build_object('cuenta', x.cuenta,
                                     'memo', left(case when v_otra is not null
                                                       then case when m.monto < 0 then 'A la cuenta ····' else 'Desde la cuenta ····' end
                                                            || v_otra
                                                       else case when m.monto < 0 then 'A «' else 'Desde «' end
                                                            || (v_ol->>'nombra') || '»' end
                                                  || ' · ' || coalesce(m.descripcion, ''), 200))))))
                       order by x.n)
                 from (values (case when v_t2900 then 3 else 1 end, '3200',
                               format('Para Edgar (%s): distribución · 3200', v_quien), m.monto < 0),
                              (2, '1130', 'Préstamo al accionista · 1130 (se lo devuelve)', m.monto < 0),
                              (case when v_t2900 then 1 else 3 end, '2900',
                               case when v_t2900
                                    then format('Pago de su tarjeta personal ····%s (sus tickets de la empresa van a 2900): baja lo '
                                                'que la empresa le debe · 2900', v_otra)
                                    else 'La empresa le devuelve lo que le prestó · 2900' end, m.monto < 0),
                              (1, '2900', format('De Edgar (%s): préstamo del accionista · 2900', v_quien), m.monto > 0),
                              (2, '3100', 'Aportación · 3100', m.monto > 0),
                              (3, '1130', 'Devuelve lo que la empresa le prestó · 1130', m.monto > 0)) as x(n, cuenta, texto, va)
                where x.va);
  end if;
  -- (Ronda 4c) LA DEUDA PROPIA (EL CRITERIO: la línea de crédito o un
  -- préstamo, dados de alta por su número con un lote vacío): un retiro es
  -- su pago y un depósito su desembolso, contra su cuenta, sin motivo (la
  -- cuota de un préstamo registrado ya salió arriba, en 8). No es un gasto,
  -- ni un ingreso, ni dinero entre cuentas propias con estado de cuenta.
  if v_deuda_cta is not null then
    v_deuda := jsonb_build_array(jsonb_build_object(
                 'texto', format('%s %s (····%s) · %s', case when m.monto < 0 then 'Pago a' else 'Desembolso de' end,
                                 coalesce((select c.nombre from cuentas c where c.codigo = v_deuda_cta), v_deuda_cta), v_otra,
                                 v_deuda_cta),
                 'llamar', 'fn_banco_clasificar',
                 'args', jsonb_build_object('p_movimiento', m.id, 'p_lineas', jsonb_build_array(jsonb_build_object(
                           'cuenta', v_deuda_cta,
                           'memo', left(case when m.monto < 0 then 'A ' else 'De ' end || v_deuda_cta || ' ····' || v_otra || ' · '
                                        || coalesce(m.descripcion, ''), 200))))));
  end if;
  if (v_es_tr or v_es_pt or v_es_pr) and not v_prov_nombrado then
    -- (El otro lado de una transferencia que YA está en el libro, en su
    -- ventana, es un candidato: sale arriba, en 1.)
    -- a. el otro lado que YA está en el libro FUERA de esa ventana (la
    -- transferencia que puso el otro estado de cuenta, a 10 días o menos,
    -- en cualquier dirección: la Amex abona el viernes y Chase cobra el
    -- martes): se ofrece casar con ella, y otra transferencia solo con su
    -- motivo. Antes la bandeja decía «el otro lado todavía no llegó» y su
    -- único botón posteaba otra: el mismo pago dos veces. (Ronda 4c: si el
    -- movimiento que la posteó contradice a este —EL CRITERIO—, con su
    -- motivo.)
    select jsonb_agg(case when x.c is not null
                          then fn_banco_opcion_motivo(x.o) || jsonb_build_object('texto', (x.o->>'texto') || ' (con su motivo)')
                          else x.o end order by x.d, x.numero)
      into v_ya_tr
      from (select abs(l.fdoc - m.fecha) as d, l.numero,
                   jsonb_build_object(
                     'texto', format('Es el otro lado de la transferencia %s del %s (ya está en el libro)', l.numero, l.fdoc),
                     'llamar', 'fn_banco_casar_con',
                     'args', jsonb_build_object('p_movimiento', m.id,
                                                'p_con', jsonb_build_object('lineas', jsonb_build_array(
                                                  jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden))))) as o,
                   fn_banco_lados_linea(m, l.asiento_id)->>'contradice' as c
              from fn_banco_lineas_libres(array[m.cuenta], m.fecha - 12) l
             where l.tr and l.monto = m.monto and l.fdoc between m.fecha - 10 and m.fecha + 10) x;
    -- b. el otro lado todavía pendiente, en otra cuenta propia
    select jsonb_agg(x.o order by x.d, x.fecha)
      into v_contra
      from (select abs(x.fecha - m.fecha) as d, x.fecha,
                   jsonb_strip_nulls(jsonb_build_object(
                                      'texto', format('Es la transferencia con %s del %s por %s (%s)', x.cuenta, x.fecha, x.monto,
                                                      coalesce(x.descripcion, ''))
                                               || case when x.dudoso then ' (con su motivo)' else '' end,
                                      'llamar', 'fn_banco_casar_con',
                                      -- (ronda 4b: si uno de los dos lados nombra una cuenta
                                      -- personal de Edgar dada de alta, u otra cuenta de la
                                      -- empresa, juntarlos pide su motivo: fn_banco_casar_con.
                                      -- Ronda 4c: con EL CRITERIO de los dos —fn_banco_lados—:
                                      -- también un número que no se conoce, o alguien que el
                                      -- banco nombra sin número)
                                      'pide_motivo', case when x.dudoso then true end,
                                      'pide', case when x.dudoso then jsonb_build_array('p_motivo') end,
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('movimiento', x.id)),
                                      -- (si su fecha dejaría partida una conciliación: qué reabrir antes)
                                      'bloqueo', fn_banco_tr_fecha(m.fecha, m.cuenta, x.fecha, x.cuenta, m.monto)->>'bloqueo')) as o
              from (select x.*,
                           fn_banco_lados(v_ol, m.cuenta, xo.ol, x.cuenta)->>'contradice' is not null as dudoso
                      from movimientos_banco x
                      cross join lateral (select fn_banco_otro_lado(x) as ol) xo
                     where x.estado = 'pendiente' and x.monto = -m.monto and x.fecha between m.fecha - 10 and m.fecha + 10
                       and x.cuenta <> m.cuenta) x
             where x.estado = 'pendiente' and x.monto = -m.monto and x.fecha between m.fecha - 10 and m.fecha + 10
               and x.cuenta = any (array(select jsonb_object_keys(k->'tipos'))) and x.cuenta <> m.cuenta
               and (x.posible_duplicado_de is null or x.duplicado = 'no_es_el_mismo')
               -- (ronda 4d: no el que la app registró como un cobro: abajo, d)
               and not exists (select 1 from cobros c where c.movimiento_id = x.id::text and c.estado = 'vigente')
               -- (ronda 4d: en su DIRECCIÓN, como R3: el lado que entra, del día
               -- en que sale a 10 días después; en una tarjeta, desde 7 días
               -- antes. Antes, ±10 días: a un depósito de la reserva del 3-nov
               -- se le ofrecía «la transferencia con 1010 del 9-nov», un retiro
               -- posterior)
               and case when m.monto < 0
                        then x.fecha between m.fecha - (case when k->'tipos'->>x.cuenta = 'tarjeta' then 7 else 0 end) and m.fecha + 10
                        else x.fecha between m.fecha - 10 and m.fecha + (case when v_tipo = 'tarjeta' then 7 else 0 end) end
               -- (ronda 4: si nombra la otra cuenta y su número es de otra)
               and (v_otra_cta is null or x.cuenta = v_otra_cta)
               -- (el otro lado, con su señal: el abono de la tarjeta que dice
               -- pago; el cargo del banco que nombra al emisor o la tarjeta)
               and case when m.monto < 0
                        then v_tipo = 'banco'
                             and case when k->'tipos'->>x.cuenta = 'tarjeta'
                                      then v_es_pt and coalesce(x.desc_norm ~* (k->'pat'->>'pago_recibido'), false)
                                      else v_es_tr end
                        else k->'tipos'->>x.cuenta = 'banco'
                             and case when v_tipo = 'tarjeta'
                                      then v_es_pr
                                           and (coalesce(x.desc_norm ~* (k->'pat'->>'pago_tarjeta'), false)
                                                or exists (select 1 from tarjetas t
                                                            where t.cuenta = m.cuenta and t.ultimos4 ~ '^[0-9]{4}$'
                                                              and x.desc_norm ~ ('(^| )' || t.ultimos4 || '( |$)')))
                                      else v_es_tr or coalesce(x.tipo_banco, '') = 'XFER'
                                           or coalesce(x.desc_norm ~* (k->'pat'->>'transferencia'), false) end end
             order by abs(x.fecha - m.fecha), x.fecha
             limit 5) x;
    -- c. a qué cuenta propia (o de cuál viene): se postea la transferencia
    -- y el otro lado, cuando llegue, casa con ella.
    -- (Ronda 4c: lo que pide el motivo, con la MISMA función que lo frena en
    -- fn_banco_transferencia —fn_banco_transferencia_motivo: su señal, EL
    -- CRITERIO, y lo pendiente de esa cuenta que dice que fue a otro sitio—;
    -- y una tarjeta solo si el retiro dice que es el pago de una tarjeta, o es
    -- la que nombra el banco. Antes «A 2100-2009» salía sin motivo en un pase
    -- «ONLINE TRANSFER TO EDGAR M PERSONAL» y, pulsado tal cual, fallaba.)
    select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                       'texto', format('%s %s (%s)', case when m.monto < 0 then 'A' else 'Desde' end, x->>'codigo', x->>'nombre')
                                || case when dd.dud is not null then ' (con su motivo)' else '' end,
                       'llamar', 'fn_banco_transferencia',
                       -- (ronda 4: la que no es de la cuenta que nombra el banco,
                       -- o un banco que nunca trajo su estado de cuenta: con su
                       -- motivo, que fn_banco_transferencia exige. Ronda 4b:
                       -- con el otro lado ya leído, una vez por cuenta)
                       'pide_motivo', case when dd.dud is not null then true end,
                       'pide', case when dd.dud is not null then jsonb_build_array('p_motivo') end,
                       'args', jsonb_build_object('p_movimiento', m.id, 'p_cuenta', x->>'codigo'),
                       'bloqueo', fn_banco_tr_fecha(m.fecha, m.cuenta,
                                                    (select y.fecha from movimientos_banco y
                                                      where y.cuenta = x->>'codigo' and y.estado = 'pendiente' and y.monto = -m.monto
                                                        and y.fecha between m.fecha - 10 and m.fecha + 10
                                                        and (y.posible_duplicado_de is null or y.duplicado = 'no_es_el_mismo')
                                                      order by abs(y.fecha - m.fecha), y.fecha limit 1),
                                                    x->>'codigo', m.monto)->>'bloqueo'))
                     -- (ronda 4b: primero la cuenta que nombra el banco, si es
                     -- de la empresa: la que no pide motivo; ronda 4c: y las
                     -- que no piden motivo antes que las que sí)
                     order by (x->>'codigo') is distinct from v_otra_cta, dd.dud is not null, x->>'codigo')
      into v_dest
      from jsonb_array_elements(k->'propias') x
      cross join lateral (select fn_banco_transferencia_motivo(m, x->>'codigo', v_ol) as dud) dd
     where x->>'codigo' <> m.cuenta
       and case when v_tipo = 'banco' and m.monto < 0
                then (v_es_pt and x->>'tipo' = 'tarjeta') or (v_es_tr and x->>'tipo' = 'banco') or x->>'codigo' = v_otra_cta
                when v_tipo = 'banco' then (v_es_tr and x->>'tipo' = 'banco') or x->>'codigo' = v_otra_cta
                when m.monto > 0 then v_es_pr and x->>'tipo' = 'banco'
                else v_es_tr and x->>'tipo' = 'banco' end;
    if v_ya_tr is not null then
      return jsonb_build_object(
        'motivo', 'transferencia_otro_lado', 'regla', 'R3',
        'texto', 'Ya está en el libro la transferencia de este dinero (la puso el otro estado de cuenta, unos días antes o después: '
                 'un fin de semana, un festivo): cásalo con ella. Otra transferencia pondría el mismo dinero dos veces; solo con su '
                 'motivo.',
        'opciones', v_ya_tr
                    || coalesce((select jsonb_agg(o || jsonb_build_object('pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                                         'texto', (o->>'texto')
                                                                                  || case when o->>'texto' like '%(con su motivo)' then ''
                                                                                          else ' (otra transferencia, con su motivo)' end))
                                   from jsonb_array_elements(coalesce(v_dest, '[]'::jsonb)) o), '[]'::jsonb));
    end if;
    -- d. (Ronda 4b) SU OTRO LADO YA SE CLASIFICÓ: el movimiento de la otra
    -- cuenta propia por el mismo dinero, que también dice transferencia o
    -- pago (el pase de 1010 que el banco nombra), se casó como CLASIFICADO
    -- —una distribución, un gasto—, no como transferencia. Es el primer
    -- pase a la reserva que se tomó por otra cosa antes de que llegara su
    -- estado de cuenta: se des-casa aquel (con su motivo: su asiento se
    -- reversa) y los dos casan solos. Otra transferencia dejaría a la otra
    -- cuenta con un cargo en circulación que su banco no va a traer nunca:
    -- solo con su motivo. Antes la bandeja ofrecía «Desde 1010» sin motivo y
    -- nada decía que el pase se había tomado por una distribución.
    -- (Ronda 4c: solo si los dos lados no se contradicen —EL CRITERIO,
    -- fn_banco_lados—. El pase a la cuenta personal de Edgar dada de alta no
    -- es el otro lado de la aportación que llegó a la reserva desde «EDGAR M
    -- MARTINEZ» y se clasificó a 3100: es «transferencia_personal», con sus
    -- botones al patrimonio. Antes este paso iba antes que lo personal y no
    -- miraba el otro lado: decía que des-casaras la aportación.)
    -- (Ronda 4d) Y SU OTRO LADO CASADO COMO EL COBRO DE UN CLIENTE: el
    -- depósito de la reserva que la app registró como el cobro de la #1103
    -- (fn_cobro_registrar con su movimiento) es el mismo dinero que este pase
    -- de Chase: se des-casa aquel y se anula su cobro. Antes solo se miraba
    -- lo clasificado: «A 1030» salía sin motivo y 1030 quedaba con el mismo
    -- dinero dos veces.
    -- (y el que todavía está PENDIENTE porque la app lo registró como el
    -- cobro de un cliente y EL CRITERIO no lo casó: se anula ese cobro, y los
    -- dos casan solos)
    select jsonb_agg(case when x.cobro is not null
                          then jsonb_build_object(
                                 'texto', format('Anular el cobro del %s por %s que la app registró con %s de %s del %s («%s»): es el otro '
                                                 'lado de esta transferencia (con su motivo)', x.cfecha, x.cmonto,
                                                 case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta, x.fecha,
                                                 coalesce(x.descripcion, '')),
                                 'llamar', 'fn_cobro_anular', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                 'args', jsonb_build_object('p_cobro', x.cobro))
                          else jsonb_build_object(
                                 'texto', format('Des-casar %s de %s del %s por %s («%s», %s): es el otro lado de esta transferencia%s',
                                                 case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta,
                                                 x.fecha, x.monto, coalesce(x.descripcion, ''),
                                                 case when x.casado_clase = 'cobro' then 'casado como el cobro de un cliente'
                                                      else 'clasificado a ' || x.ctas end,
                                                 case when x.casado_clase = 'cobro' then ' (después anula su cobro: fn_cobro_anular)'
                                                      else '' end),
                                 'llamar', 'fn_banco_descasar', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                 'args', jsonb_build_object('p_movimiento', x.id)) end
                     order by abs(x.fecha - m.fecha), x.fecha),
           string_agg(format('%s de %s del %s por %s («%s») %s%s',
                             case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta, x.fecha, x.monto,
                             coalesce(x.descripcion, ''),
                             case when x.cobro is not null then format('la registró la app como el cobro del %s por %s', x.cfecha, x.cmonto)
                                  when x.casado_clase = 'cobro' then 'se casó como el cobro de un cliente'
                                  else 'se clasificó a ' || x.ctas end,
                             coalesce(' (' || x.numero || ')', '')), '; ' order by abs(x.fecha - m.fecha), x.fecha),
           array_agg(x.cuenta) filter (where x.cobro is not null)
      into v_clasif, v_clasif_txt, v_clasif_recl
      from (select y.* from (
              select x.id, x.cuenta, x.fecha, x.monto, x.descripcion, a.numero, x.casado_clase,
                     (select string_agg(distinct l.cuenta, ', ') from asiento_lineas l
                       where l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta) as ctas,
                     null::uuid as cobro, null::date as cfecha, null::numeric as cmonto, x.tipo_banco, x.desc_norm, x.estado
                from movimientos_banco x
                join asientos a on a.id = x.asiento_id
               where x.estado = 'casado' and x.casado_clase in ('clasificado', 'cobro') and x.monto = -m.monto
                 and x.fecha between m.fecha - 10 and m.fecha + 10 and x.cuenta <> m.cuenta
              union all
              select x.id, x.cuenta, x.fecha, x.monto, x.descripcion, null, null, null, c.id, c.fecha, c.monto, x.tipo_banco,
                     x.desc_norm, x.estado
                from movimientos_banco x
                join cobros c on c.movimiento_id = x.id::text and c.estado = 'vigente'
               where x.estado = 'pendiente' and x.monto = -m.monto
                 and x.fecha between m.fecha - 10 and m.fecha + 10 and x.cuenta <> m.cuenta) y
             where y.cuenta = any (array(select jsonb_object_keys(k->'tipos')))
               and (v_otra_cta is null or y.cuenta = v_otra_cta)
               and (coalesce(y.tipo_banco, '') = 'XFER' or coalesce(y.desc_norm ~* (k->'pat'->>'transferencia'), false)
                    or coalesce(y.desc_norm ~* (k->'pat'->>'pago_tarjeta'), false)
                    or coalesce(y.desc_norm ~* (k->'pat'->>'pago_recibido'), false))
               and fn_banco_lados(v_ol, m.cuenta, fn_banco_otro_lado((select z from movimientos_banco z where z.id = y.id)), y.cuenta)
                   ->>'contradice' is null
             order by abs(y.fecha - m.fecha), y.fecha
             limit 3) x;
    if v_clasif is not null then
      return jsonb_build_object(
        'motivo', 'otro_lado_clasificado', 'regla', 'R3',
        'texto', format('Parece dinero entre cuentas propias, y su otro lado ya se casó como otra cosa: %s. Si es este mismo dinero (el '
                        'pase que se tomó por una distribución o un gasto antes de que llegara este estado de cuenta), des-casa aquel '
                        '(con su motivo: su asiento se reversa) y los dos casan solos como una transferencia. Otra transferencia, o '
                        'clasificar este, dejaría el mismo dinero dos veces o un cargo en circulación que el banco no va a traer '
                        'nunca: solo con su motivo. Si de verdad es otro dinero (el cobro de un cliente), dilo con su motivo.',
                        v_clasif_txt),
        -- (ronda 4d: sin la transferencia a la cuenta cuyo depósito o retiro
        -- reclama un cobro de la app: fn_banco_transferencia la frena hasta
        -- que se anule ese cobro, con o sin motivo; sería un botón que falla
        -- siempre)
        'opciones', v_clasif
                    || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o) || jsonb_build_object(
                                                    'texto', (o->>'texto') || case when o->>'texto' like '%(con su motivo)' then ''
                                                                                   else ' (con su motivo)' end) order by n)
                                   from jsonb_array_elements(coalesce(v_dest, '[]'::jsonb)) with ordinality as x(o, n)
                                  where not coalesce(o->'args'->>'p_cuenta' = any (v_clasif_recl), false)), '[]'::jsonb));
    end if;
    v_tr := case when v_contra is not null or v_dest is not null then coalesce(v_contra, '[]'::jsonb) || coalesce(v_dest, '[]'::jsonb) end;
    -- (Ronda 4c) EL PAGO DE UNA DEUDA PROPIA (la línea de crédito, un
    -- préstamo sin su cuota registrada): a su cuenta, sin motivo; otra
    -- cuenta propia, con su motivo (fn_banco_dudosa: el banco nombra otra).
    if v_deuda is not null and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'deuda_propia', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a ····%s, %s (%s): una deuda de la empresa, dada de alta por su número. Es su pago: a %s, sin motivo (si '
                        'trae intereses o un cargo, sepáralos a su gasto: fn_banco_clasificar con las dos líneas). No es un gasto ni '
                        'dinero entre cuentas propias.', v_otra, v_deuda_cta,
                        coalesce((select c.nombre from cuentas c where c.codigo = v_deuda_cta), 'sin nombre'), v_deuda_cta),
        'opciones', v_deuda || coalesce(v_tr, '[]'::jsonb)));
    end if;
    -- (Ronda 4: el retiro a una cuenta que no es de la empresa: primero lo
    -- que es —una distribución o un préstamo al accionista—, y las cuentas
    -- propias, con su motivo. Ronda 4b: solo si es una cuenta personal de
    -- Edgar dada de alta; el número que no se conoce pregunta, y primero las
    -- cuentas propias: todo con su motivo.)
    if v_personal and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'transferencia_personal', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a una cuenta personal de Edgar (····%s, %s: la diste de alta como tuya): %s, nunca un gasto ni dinero '
                        'entre cuentas propias. Si de verdad es otra cosa, abajo, con su motivo.', v_otra, v_ol->>'nombre',
                        case when v_t2900
                             then 'el pago de su tarjeta personal (sus tickets de la empresa van a 2900, préstamo del accionista: '
                                  'pagarla baja lo que la empresa le debe), una distribución (3200) o un préstamo al accionista (1130)'
                             else 'una distribución (3200), un préstamo al accionista (1130) o lo que la empresa le devuelve de lo '
                                  'que le prestó (2900)' end),
        'opciones', v_pers || coalesce(v_tr, '[]'::jsonb)));
    end if;
    if v_desconocida and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'cuenta_desconocida', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a %s ····%s, que no conozco: no es de ningún estado de cuenta ni tarjeta de la empresa, ni la diste de '
                        'alta como tuya. No se supone personal. %s', case when v_es_tj then 'la tarjeta' else 'la cuenta' end, v_otra,
                        v_alta),
        'opciones', coalesce(v_tr, '[]'::jsonb) || v_pers));
    end if;
    -- (Ronda 4c) LA TRANSFERENCIA SIN NÚMERO QUE NOMBRA A ALGUIEN («ONLINE
    -- TRANSFER TO EDGAR M PERSONAL»): no se supone ni una cuenta propia ni
    -- la personal de Edgar. Todo con su motivo, y el pago a alguien se
    -- clasifica. Antes salía «transferencia_un_lado» con «A 1030» sin motivo
    -- (la reserva nunca lo iba a traer) y las tarjetas sin pide_motivo (su
    -- botón, pulsado tal cual, fallaba).
    if v_nombrado and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'otro_lado_nombrado', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a «%s», que el banco nombra sin número de cuenta: no se supone ni una cuenta propia ni tu cuenta '
                        'personal. Si es tu cuenta personal: una distribución (3200), un préstamo al accionista (1130) o lo que la '
                        'empresa le devuelve de lo que le prestó (2900); si es una cuenta de la empresa, la transferencia a ella: las '
                        'dos, con su motivo escrito. Si es el pago a alguien (un subcontratista, un proveedor), clasifícalo con su '
                        'cuenta y su obra (fn_banco_clasificar).', v_ol->>'nombra'),
        'opciones', coalesce(v_tr, '[]'::jsonb) || coalesce(v_pers, '[]'::jsonb)));
    end if;
    -- (Un depósito en un banco pasa primero por sus cobros y sus facturas,
    -- abajo: la transferencia es una opción más, nunca la única.)
    if v_tr is not null and not (v_tipo = 'banco' and m.monto > 0) then
      return jsonb_build_object(
        'motivo', 'transferencia_un_lado', 'regla', 'R3',
        'texto', case when v_contra is not null
                      then 'Es dinero entre cuentas propias (el pago de una tarjeta, el pase a la reserva) y su otro lado ya llegó: '
                           'cásalos (un asiento, sin gasto).'
                      else 'Parece dinero entre cuentas propias (el pago de una tarjeta, el pase a la reserva) y el otro lado todavía '
                           'no llegó. Confírmalo: se postea la transferencia (sin gasto), y el otro lado casará solo con ella '
                           'cuando llegue.' end
                 -- (Ronda 4: si su fecha dejaría partida la conciliación de una
                 -- de las dos cuentas, no se casa sola ni con el botón: se dice
                 -- antes qué reabrir.)
                 || coalesce(' Pero no se casa todavía: ' || (select o->>'bloqueo' from jsonb_array_elements(v_tr) o
                                                               where o ? 'bloqueo' limit 1) || '.', ''),
        'opciones', v_tr)
        || jsonb_strip_nulls(jsonb_build_object('bloqueo', (select o->>'bloqueo' from jsonb_array_elements(v_tr) o
                                                             where o ? 'bloqueo' limit 1)));
    end if;
  end if;

  -- 10. Un pago a un proveedor: su nombre o un alias en la descripción; o,
  -- SIN NOMBRE (fn_banco_pago_anonimo: un cheque o un ACH que no nombra a
  -- nadie, que no es una domiciliación), un pago cuyo monto cuadra con lo
  -- que se le debe (una partida, las más viejas hasta ahí, o todo); y si no
  -- cuadra, un ABONO a lo que se le debe (a lo más viejo) a cada proveedor
  -- que tiene abierto al menos eso. Antes un cheque sin nombre que abonaba
  -- parte de lo que se le debía a CED salía «sin ticket», sin botones y con
  -- el texto que manda a clasificar: clasificado a la obra, el material
  -- contaba dos veces y la deuda con CED seguía entera. Y lo que NOMBRA a
  -- alguien que no es un proveedor (un Zelle a un ayudante o a Edgar, el
  -- pago en línea a FPL, el seguro domiciliado) no es el abono de nadie: es
  -- un cargo sin ticket, con su camino (13).
  if m.monto < 0 then
    v_senal := fn_banco_cheque_num(m.cheque, m.descripcion) is not null
               or coalesce(m.tipo_banco, '') in ('CHECK', 'XFER', 'DIRECTDEBIT', 'PAYMENT')
               or coalesce(v_txt ~* '(BILL ?PAY|[[:<:]]ACH[[:>:]]|[[:<:]]PAYMENT[[:>:]]|[[:<:]]PMT[[:>:]]|EPAY|[[:<:]]WIRE[[:>:]]|[[:<:]]CHECK[[:>:]]|[[:<:]]CHK[[:>:]])', false);
    select jsonb_agg(x.o order by x.nombre) into v_lista
      from (select p->>'nombre' as nombre,
                   jsonb_build_object('texto', 'Pago a ' || (p->>'nombre'), 'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                      'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'),
                                      'partidas_abiertas', coalesce(p->'items', '[]'::jsonb)) as o
              from jsonb_array_elements(k->'proveedores') p
             where jsonb_typeof(p->'pats') = 'array'
               and exists (select 1 from jsonb_array_elements_text(p->'pats') t(pat)
                            where position(t.pat in ' ' || v_txt || ' ') > 0)) x;
    -- Una COMPRA con tarjeta (en una tarjeta, o con la débito en el banco:
    -- sin nada que diga pago) con el nombre de un proveedor casi siempre es
    -- una compra de mostrador (el ticket que falta), no el pago de su
    -- cuenta: se propone el pago primero solo si el monto cuadra con lo que
    -- se le debe; si no, va como cargo sin ticket, con el pago como otra
    -- opción. (Antes, en el banco, la compra con la débito salía como pago:
    -- bajaba la factura abierta del proveedor y la compra no llegaba nunca
    -- al costo de la obra.)
    if v_lista is not null and (v_tipo = 'tarjeta' or not v_senal)
       and not exists (select 1 from jsonb_array_elements(v_lista) o where fn_banco_cuadra(o->'partidas_abiertas', v_x)) then
      v_pagos := v_lista;
      v_lista := null;
    end if;
    if v_lista is null and v_pagos is null and v_tipo = 'banco' and v_senal
       and fn_banco_pago_anonimo(m.tipo_banco, m.cheque, m.descripcion, v_dn, v_txt) then
      select jsonb_agg(jsonb_build_object('texto', 'Pago a ' || (p->>'nombre'), 'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                          'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'),
                                          'partidas_abiertas', p->'items') order by p->>'nombre')
        into v_lista
        from jsonb_array_elements(k->'proveedores') p
       where fn_banco_cuadra(p->'items', v_x);
      v_sin_nombre := v_lista is not null;
      if v_lista is null then
        select jsonb_agg(jsonb_build_object('texto', format('Abono a %s (se le deben %s: a lo más viejo primero)', p->>'nombre',
                                                            p->>'debe'),
                                            'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                            'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'),
                                            'partidas_abiertas', p->'items') order by (p->>'debe')::numeric desc, p->>'nombre')
          into v_lista
          from jsonb_array_elements(k->'proveedores') p
         where coalesce((p->>'debe')::numeric, 0) >= v_x;
        v_abono := v_lista is not null;
      end if;
    end if;
    if v_lista is not null then
      return jsonb_build_object(
        'motivo', 'pago_proveedor', 'regla', 'R4',
        'texto', case when v_abono
                      then 'Un pago sin nombre (un cheque, un ACH) que no cuadra con ninguna partida: si es un abono a lo que se le '
                           'debe a un proveedor, se aplica a lo más viejo primero (fn_banco_pagar_proveedor); su gasto ya entró '
                           'con sus tickets, y al costo entraría dos veces. Si es otra cosa (la renta, una compra de contado '
                           'sin ticket), di de qué es con su motivo.'
                      when v_sin_nombre
                      then 'Un pago sin nombre (un cheque, un ACH) por lo mismo que se le debe a un proveedor: si es su pago, se '
                           'aplica a sus partidas abiertas de ' || v_cxp || ', las más viejas primero (también lo que traía '
                           'QuickBooks). Su gasto ya entró con sus tickets: nunca va otra vez al costo.'
                      when jsonb_array_length(v_lista) = 1
                      then 'Pago a un proveedor: se aplica a sus partidas abiertas de ' || v_cxp || ' (las más viejas primero, '
                           'también lo que traía QuickBooks, o las que elijas). Su gasto ya entró con sus tickets: nunca va otra '
                           'vez al costo.'
                      else 'Pago a un proveedor: la descripción nombra a más de uno; elige cuál.' end,
        'opciones', v_lista);
    end if;
  end if;

  -- 11. Un depósito: nunca a ingreso. Lo que ya está registrado: un cobro por
  -- ese monto (fuera de la ventana del cruce), o VARIOS cobros que suman el
  -- depósito (los cheques que Edgar anotó uno por factura y depositó
  -- juntos: antes el depósito salía «sin cobro», los mensajes llevaban a un
  -- anticipo y el mismo dinero entraba dos veces); el REEMBOLSO de un
  -- proveedor que nombra (contra lo que tiene a favor: fn_banco_pagar_proveedor);
  -- si no, las facturas abiertas que lo explican: una, con su retención,
  -- SOLO su retención (el cliente la libera después), dos que suman, o una
  -- de la que es una PARTE (un pago parcial: primero las de la obra o el
  -- cliente que nombra la descripción). Antes la retención liberada y el pago
  -- parcial salían «sin una factura abierta que lo explique», sin botones y
  -- con el texto llevando al anticipo: la retención se quedaba en 1120 para
  -- siempre y el cliente con un anticipo que no era.
  if v_tipo = 'banco' and m.monto > 0 then
    -- (las facturas abiertas, si el contexto llegó sin ellas)
    if not (k ? 'facturas') then
      k := k || jsonb_build_object('facturas', fn_banco_contexto_facturas());
    end if;
    -- (¿lo deposita un procesador de tarjeta? QuickBooks Payments, Stripe…)
    v_proc := fn_banco_procesador(v_txt);
    -- (Ronda 4) LA DEVOLUCIÓN DE UNA COMPRA CON LA DÉBITO: el abono de Home
    -- Depot en 1010 (la débito ····9420 es de 1010) que nombra el comercio de
    -- un ticket pagado DESDE esta cuenta en los últimos 120 días: contra la
    -- cuenta y la obra de su ticket, como en la tarjeta (12, abajo), y antes
    -- que las facturas. Antes solo la tarjeta miraba sus tickets: la
    -- devolución salía «pago parcial» de la factura de un cliente, cobrada
    -- con dinero de Home Depot.
    select jsonb_agg(x.o order by x.fecha desc) into v_devol
      from (select distinct on (l2.cuenta, l2.proyecto_id, l2.cost_code) r.fecha,
                   jsonb_build_object('texto', format('Devolución de %s: contra %s%s (como su ticket del %s)', r.proveedor, l2.cuenta,
                                                      coalesce(' de ' || l2.proyecto_id, ''), r.fecha),
                                      'llamar', 'fn_banco_clasificar',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_lineas', jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                                                                   'cuenta', l2.cuenta, 'proyecto_id', l2.proyecto_id,
                                                                   'cost_code', l2.cost_code,
                                                                   'memo', left('Devolución · ' || coalesce(m.descripcion, ''), 200)))))) as o
              from recibos r
              join asiento_lineas l2 on l2.asiento_id = r.contabilizado_en and l2.cuenta <> m.cuenta and l2.monto > 0
              join cuentas c2 on c2.codigo = l2.cuenta and c2.tipo in ('costo', 'gasto')
             where r.contabilizado_en is not null and r.fecha between m.fecha - 120 and m.fecha
               and exists (select 1 from asiento_lineas l1 where l1.asiento_id = r.contabilizado_en and l1.cuenta = m.cuenta)
               and exists (select 1 from regexp_split_to_table(fn_banco_norm(r.proveedor), ' ') as w(w)
                            where length(w.w) >= 4 and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY')
                              and v_dn ~ ('(^| )' || w.w || '( |$)'))
             order by l2.cuenta, l2.proyecto_id, l2.cost_code, r.fecha desc
             limit 3) x;
    -- (el reembolso de un proveedor que la descripción o la nota nombran)
    select jsonb_agg(jsonb_build_object('texto', format('Reembolso de %s: contra lo que tiene a tu favor (%s)', p->>'nombre', p->>'a_favor'),
                                        'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'))
                     order by p->>'nombre') filter (where coalesce((p->>'a_favor')::numeric, 0) >= m.monto),
           string_agg(p->>'nombre', ', ' order by p->>'nombre') filter (where coalesce((p->>'a_favor')::numeric, 0) < m.monto)
      into v_reemb, v_nombra
      from jsonb_array_elements(k->'proveedores') p
     where jsonb_typeof(p->'pats') = 'array'
       and exists (select 1 from jsonb_array_elements_text(p->'pats') t(pat) where position(t.pat in ' ' || v_txt || ' ') > 0);
    select jsonb_agg(jsonb_build_object('texto', format('Es el cobro del %s por %s%s', c.fecha, c.monto,
                                                        coalesce(' (ref ' || c.referencia || ')', '')),
                                        'llamar', 'fn_banco_casar_con',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('cobro', c.id)))
                     order by abs(c.fecha - m.fecha))
      into v_cobros
      from cobros c
     where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta and c.monto = m.monto
       and abs(c.fecha - m.fecha) <= 30 and c.contabilizado_en is not null
       and exists (select 1 from asiento_lineas l
                    where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta
                      and not exists (select 1 from banco_casado_lineas cl
                                       where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
    with c as (
      select l.asiento_id, l.orden, l.monto, l.fdoc, co.referencia, co.fecha, row_number() over (order by l.fdoc, l.asiento_id) as i
        from fn_banco_lineas_libres(array[m.cuenta], m.fecha - 10) l
        join cobros co on l.origen_tabla = 'cobros' and co.id = (case when l.origen_id ~ '^[0-9a-f-]{36}$' then l.origen_id::uuid end)
       where l.monto > 0 and l.monto < m.monto and co.estado = 'vigente' and co.movimiento_id is null
         and l.fdoc between m.fecha - 7 and m.fecha + 3),
    g as (
      select array[a.i, b.i] as ii, jsonb_build_array(jsonb_build_object('asiento_id', a.asiento_id, 'orden', a.orden),
                                                      jsonb_build_object('asiento_id', b.asiento_id, 'orden', b.orden)) as lineas,
             format('del %s por %s%s y del %s por %s%s', a.fecha, a.monto, coalesce(' (ref ' || a.referencia || ')', ''),
                    b.fecha, b.monto, coalesce(' (ref ' || b.referencia || ')', '')) as txt
        from c a join c b on b.i > a.i and b.monto = m.monto - a.monto
      union all
      select array[a.i, b.i, d.i], jsonb_build_array(jsonb_build_object('asiento_id', a.asiento_id, 'orden', a.orden),
                                                     jsonb_build_object('asiento_id', b.asiento_id, 'orden', b.orden),
                                                     jsonb_build_object('asiento_id', d.asiento_id, 'orden', d.orden)),
             format('del %s por %s, del %s por %s y del %s por %s', a.fecha, a.monto, b.fecha, b.monto, d.fecha, d.monto)
        from c a join c b on b.i > a.i join c d on d.i > b.i and d.monto = m.monto - a.monto - b.monto)
    select jsonb_agg(jsonb_build_object('texto', 'Son los cobros ' || g.txt || ', depositados juntos', 'llamar', 'fn_banco_casar_con',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('lineas', g.lineas)))
                     order by cardinality(g.ii), g.ii)
      into v_grupos
      from (select * from g order by cardinality(g.ii), g.ii limit 6) g;
    with f as (
      select (x->>'id')::bigint as id, x->>'num' as num, x->>'proyecto_id' as proyecto_id, (x->>'fecha')::date as fecha,
             (x->>'s1')::numeric as s1, (x->>'s2')::numeric as s2,
             -- ¿la descripción nombra su obra o su cliente? (una palabra de 4
             -- letras o más de su nombre)
             exists (select 1 from jsonb_array_elements_text(coalesce(x->'nom', '[]'::jsonb)) as w(w)
                      where position(' ' || w.w || ' ' in ' ' || v_txt || ' ') > 0) as nombra,
             coalesce((x->>'marcada')::boolean, false) as marcada
        from jsonb_array_elements(k->'facturas') x
       where coalesce((x->>'fecha')::date, m.fecha) <= m.fecha),
    op as (
      select 1 as n, f.fecha as orden, format('Factura #%s (%s)', f.num, f.proyecto_id) as texto,
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s1::text)) as apps
        from f where f.s1 = m.monto
      union all
      select 1, f.fecha, format('Factura #%s (%s) con su retención', f.num, f.proyecto_id),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s1::text),
                               jsonb_build_object('factura_id', f.id, 'monto', f.s2::text, 'es_retencion', true))
        from f where f.s2 > 0 and f.s1 > 0 and f.s1 + f.s2 = m.monto
      union all
      -- (su retención sola: el cliente la libera al terminar la obra)
      select 1, f.fecha, format('Factura #%s (%s): su retención', f.num, f.proyecto_id),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s2::text, 'es_retencion', true))
        from f where f.s2 > 0 and f.s2 = m.monto
      union all
      -- (una factura cobrada con TARJETA: el procesador —QuickBooks
      -- Payments, Stripe, Square— deposita el neto, y lo que falta es su
      -- comisión, hasta un 3.5 % más 0.30: el cobro por el bruto y la
      -- comisión a su cuenta, 6130. Primero si el banco nombra al
      -- procesador. Antes solo salía «parte de la factura», que la dejaba
      -- abierta por la comisión para siempre)
      -- (Ronda 4: si el banco NO nombra a un procesador, lo que falta puede
      -- ser un pago parcial: va después de «parte de la factura» y pide su
      -- motivo, como fn_banco_cobrar. Antes era la primera opción de un Zelle
      -- de 970.70 contra una factura de 1,000.00.)
      select case when v_proc then 1 else 4 end, f.fecha,
             format('Factura #%s (%s) cobrada con tarjeta: el procesador se quedó %s de comisión (→ %s)%s', f.num, f.proyecto_id,
                    f.s1 - m.monto, coalesce(k->'dest'->>'cargo_banco', '6130'),
                    case when v_proc then ''
                         else '. El banco no nombra a ningún procesador de tarjetas: ¿no es un pago parcial? (con su motivo)' end),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s1::text),
                               jsonb_build_object('comision', (f.s1 - m.monto)::text))
        from f where f.s1 > m.monto and f.s1 - m.monto <= round(0.035 * f.s1 + 0.30, 2)
      union all
      -- (una parte de una: un pago parcial; primero las que nombra)
      select case when f.nombra then 3 else 4 end, f.fecha,
             format('Parte de la factura #%s (%s): quedarían %s por cobrar', f.num, f.proyecto_id, f.s1 - m.monto),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', m.monto::text))
        from f where f.s1 > m.monto
      union all
      -- (dos que suman: por igualdad de montos, no probando todos los pares)
      select 2, greatest(a.fecha, b.fecha), format('Facturas #%s y #%s', least(a.num, b.num), greatest(a.num, b.num)),
             jsonb_build_array(jsonb_build_object('factura_id', a.id, 'monto', a.s1::text),
                               jsonb_build_object('factura_id', b.id, 'monto', b.s1::text))
        from f a join f b on b.s1 = m.monto - a.s1 and b.id > a.id
       where a.s1 > 0 and b.s1 > 0
      union all
      -- (Ronda 4) EL LOTE DEL PROCESADOR: QuickBooks Payments, Stripe o
      -- Square depositan JUNTOS los cobros con tarjeta del día, netos de sus
      -- comisiones: dos o tres facturas por su bruto, y lo que falta, su
      -- comisión (hasta un 3.5 % más 0.30 de cada una). Solo si el banco
      -- nombra al procesador, y primero las que la app ya da por cobradas.
      -- Antes solo se probaba UNA factura y el lote salía «sin factura que
      -- lo explique», sin botones y con el texto llevando al anticipo.
      -- (14-dic-2026, C-F36, ronda de arreglo: en el PAGO EN LÍNEA de
      -- QuickBooks —fn_banco_intuit 'pago'— no se prueban: llega entero,
      -- una factura, y su comisión aparte; dos o tres que lo suman justo
      -- las propone fn_banco_pago_qb_proponer. Eran casi todo su tiempo:
      -- unos 550 ms por depósito en el banco de pruebas con 150 facturas
      -- abiertas, varias veces eso en producción, para opciones que iban
      -- al final.)
      select case when a.marcada and b.marcada then 1 else 3 end, greatest(a.fecha, b.fecha),
             format('Facturas #%s y #%s cobradas con tarjeta, depositadas juntas: el procesador se quedó %s de comisión (→ %s)',
                    a.num, b.num, a.s1 + b.s1 - m.monto, coalesce(k->'dest'->>'cargo_banco', '6130')),
             jsonb_build_array(jsonb_build_object('factura_id', a.id, 'monto', a.s1::text),
                               jsonb_build_object('factura_id', b.id, 'monto', b.s1::text),
                               jsonb_build_object('comision', (a.s1 + b.s1 - m.monto)::text))
        from f a join f b on b.id > a.id
       where v_proc and v_qb is distinct from 'pago' and a.s1 > 0 and b.s1 > 0 and a.s1 + b.s1 > m.monto
         and a.s1 + b.s1 - m.monto <= round(0.035 * a.s1 + 0.30, 2) + round(0.035 * b.s1 + 0.30, 2)
      union all
      select case when a.marcada and b.marcada and c.marcada then 1 else 4 end, greatest(a.fecha, b.fecha, c.fecha),
             format('Facturas #%s, #%s y #%s cobradas con tarjeta, depositadas juntas: el procesador se quedó %s de comisión (→ %s)',
                    a.num, b.num, c.num, a.s1 + b.s1 + c.s1 - m.monto, coalesce(k->'dest'->>'cargo_banco', '6130')),
             jsonb_build_array(jsonb_build_object('factura_id', a.id, 'monto', a.s1::text),
                               jsonb_build_object('factura_id', b.id, 'monto', b.s1::text),
                               jsonb_build_object('factura_id', c.id, 'monto', c.s1::text),
                               jsonb_build_object('comision', (a.s1 + b.s1 + c.s1 - m.monto)::text))
        from f a join f b on b.id > a.id join f c on c.id > b.id
       where v_proc and v_qb is distinct from 'pago' and a.s1 > 0 and b.s1 > 0 and c.s1 > 0 and a.s1 + b.s1 + c.s1 > m.monto
         and a.s1 + b.s1 + c.s1 - m.monto
             <= round(0.035 * a.s1 + 0.30, 2) + round(0.035 * b.s1 + 0.30, 2) + round(0.035 * c.s1 + 0.30, 2))
    select jsonb_agg(case when o.p
                          then fn_banco_opcion_motivo(jsonb_build_object('texto', o.texto, 'llamar', 'fn_banco_cobrar',
                                                                         'args', jsonb_build_object('p_movimiento', m.id,
                                                                                                    'p_aplicaciones', o.apps)))
                          else jsonb_build_object('texto', o.texto, 'llamar', 'fn_banco_cobrar',
                                                  'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', o.apps)) end
                     order by o.n, o.orden desc, o.p),
           bool_or(o.n <= 2)
      into v_fact, v_exacta
      -- (p: una comisión sin procesador que la diga, que pide su motivo)
      from (select op.*, (not v_proc and jsonb_path_exists(op.apps, '$[*].comision')) as p
              from op
             order by op.n, op.orden desc, (not v_proc and jsonb_path_exists(op.apps, '$[*].comision'))
             limit 6) o;
    v_hay_cobros := exists (select 1 from cobros c
                             where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta
                               and c.fecha between m.fecha - 30 and m.fecha + 3);
    -- (Ronda 4) UN COBRO YA ANOTADO, libre, de OTRO monto, en la ventana del
    -- depósito (de 30 días antes a 3 después): el cobro con tarjeta anotado
    -- por el bruto y depositado neto (la diferencia cabe en la comisión: 3.5 %
    -- más 0.30), o el cheque anotado por otro monto (se corrige: se anula y
    -- se registra el bueno con este depósito, con su motivo). Van antes que
    -- las facturas, y el texto ya no dice «sin cobro registrado». Antes solo
    -- contaba el cobro del mismo monto: la única opción era la factura de
    -- OTRO cliente, y el cobro anotado quedaba en tránsito para siempre.
    select jsonb_agg(x.o order by x.p, x.d, x.fecha)
      into v_otro_cobro
      from (select 0 as p, abs(c.fecha - m.fecha) as d, c.fecha,
                   jsonb_build_object('texto', format('Es el cobro del %s por %s%s, depositado neto de %s de comisión (→ %s)', c.fecha,
                                                      c.monto, coalesce(' (ref ' || c.referencia || ')', ''), c.monto - m.monto,
                                                      coalesce(k->'dest'->>'cargo_banco', '6130')),
                                      'llamar', 'fn_banco_casar_con',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('cobro', c.id,
                                                                                             'comision', (c.monto - m.monto)::text))) as o
              from cobros c
             where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta and c.contabilizado_en is not null
               and c.fecha between m.fecha - 30 and m.fecha + 3 and c.monto > m.monto
               and c.monto - m.monto <= round(0.035 * c.monto + 0.30, 2)
               and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id = c.id)
               and exists (select 1 from asiento_lineas l
                            where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta
                              and not exists (select 1 from banco_casado_lineas cl
                                               where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente))
               -- (con un cobro o varios que lo suman exacto, no: esos van primero)
               and v_cobros is null and v_grupos is null
            union all
            select 1, abs(c.fecha - m.fecha), c.fecha,
                   jsonb_build_object('texto', format('Es el cobro del %s por %s%s, anotado por otro monto: el banco dice %s. Corrígelo '
                                                      '(se anula y se registra el bueno con este depósito, a lo mismo)', c.fecha,
                                                      c.monto, coalesce(' (ref ' || c.referencia || ')', ''), m.monto),
                                      'llamar', 'fn_banco_casar_con', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('cobro', c.id, 'corrige', true)))
              from cobros c
             where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta and c.contabilizado_en is not null
               and c.fecha between m.fecha - 30 and m.fecha + 3 and c.monto <> m.monto
               and abs(c.monto - m.monto) <= 0.5 * greatest(c.monto, m.monto)
               and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id = c.id)
               and exists (select 1 from asiento_lineas l
                            where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta
                              and not exists (select 1 from banco_casado_lineas cl
                                               where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente))
               and v_cobros is null and v_grupos is null
               and (select count(*) from aplicaciones_cobro x where x.cobro_id = c.id) = 1
               and not exists (select 1 from aplicaciones_cobro x where x.cobro_id = c.id and (x.desde_anticipo or x.descuento <> 0))
             order by 1, 2, 3
             limit 6) x;
    -- (y con uno así libre, registrar OTRO cobro pide su porqué en las
    -- notas: fn_banco_cobrar lo exige)
    if v_otro_cobro is not null then
      select jsonb_agg(case when o->>'llamar' = 'fn_banco_cobrar'
                            then o || jsonb_build_object('pide_motivo', true, 'pide', jsonb_build_array('p_notas'))
                            else o end order by n)
        into v_fact
        from jsonb_array_elements(v_fact) with ordinality as x(o, n);
    end if;
    -- (Ronda 4c) EL CRITERIO EN UN DEPÓSITO. Si el banco dice que viene de
    -- una cuenta de la empresa por su número (la de Chase, ····4392; la línea
    -- de crédito, ····8899), no es el cobro de un cliente: primero la
    -- transferencia (o el desembolso de la deuda), sin motivo; lo demás —un
    -- cobro, una factura, una devolución, un reembolso— con su motivo. Antes
    -- era al revés: el pase de Chase que llegaba primero a la reserva salía
    -- «deposito_parcial», con «Parte de la factura #1103» primero y sin
    -- motivo y «Desde 1010» el último; pulsado el primero, la factura quedaba
    -- cobrada con dinero de Chase, y el pase de Chase, al llegar, en
    -- tránsito.
    if v_ol->>'clase' = 'propia' then
      v_lista := coalesce(v_deuda, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                 || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o)
                                               || jsonb_build_object('texto', (o->>'texto')
                                                                              || case when o->>'texto' like '%(con su motivo)' then ''
                                                                                      else ' (con su motivo)' end) order by n)
                                from jsonb_array_elements(coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb)
                                                          || coalesce(v_otro_cobro, '[]'::jsonb) || coalesce(v_devol, '[]'::jsonb)
                                                          || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb))
                                     with ordinality as x(o, n)), '[]'::jsonb);
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', case when v_deuda is not null then 'deuda_propia' else 'transferencia_un_lado' end, 'regla', 'R3', 'otro_lado', v_ol,
        -- (ronda 4d: si un cobro anotado o una factura abierta lo explican
        -- por su monto —la regla del cuadre 52—, su botón pide el motivo y el
        -- texto lo dice; antes decía «sin motivo» y el botón lo pedía)
        'texto', case when v_deuda is not null
                      then format('Dinero que llega de ····%s, %s (%s): una deuda de la empresa, dada de alta por su número. Es su '
                                  'desembolso: a %s%s. No es el cobro de un cliente ni un ingreso: un cobro o una factura, '
                                  'solo con su motivo.', v_otra, v_deuda_cta,
                                  coalesce((select c.nombre from cuentas c where c.codigo = v_deuda_cta), 'sin nombre'), v_deuda_cta,
                                  case when fn_banco_deposito_explicado(m, k->'facturas') is not null
                                       then ', con su motivo escrito (el mismo monto lo tiene abierto un cliente: ver abajo)'
                                       else ', sin motivo' end)
                      else format('El banco dice que este dinero viene de tu cuenta %s (····%s): es dinero entre cuentas propias (un '
                                  'pase), no el cobro de un cliente. %s Un cobro o una factura, solo con su motivo.',
                                  v_ol->>'cuenta', v_ol->>'ultimos4',
                                  case when v_contra is not null then 'Su otro lado ya llegó: cásalos (un asiento, sin gasto).'
                                       else format('Confírmalo («Desde %s»): se postea la transferencia y su otro lado casará solo '
                                                   'con ella cuando llegue.', v_ol->>'cuenta') end) end
                 || coalesce(' Pero no se casa todavía: ' || (select o->>'bloqueo' from jsonb_array_elements(coalesce(v_tr, '[]'::jsonb)) o
                                                               where o ? 'bloqueo' limit 1) || '.', ''),
        'opciones', nullif(v_lista, '[]'::jsonb)));
    end if;
    v_lista := case when v_cobros is not null or v_grupos is not null or v_otro_cobro is not null or v_devol is not null
                         or v_reemb is not null or v_fact is not null or v_tr is not null or v_pers is not null
                    then case
                           -- (ronda 4c: de un número que no se conoce, como en un
                           -- retiro: primero las cuentas propias y después el
                           -- patrimonio, todo con su motivo; las facturas, detrás.
                           -- Antes iba el patrimonio primero, y la cabecera decía
                           -- otra cosa)
                           when v_desconocida
                           then coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                                || coalesce(v_pers, '[]'::jsonb) || coalesce(v_otro_cobro, '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb)
                           -- (ronda 4c: de alguien que el banco nombra sin número
                           -- —«FROM EDGAR M MARTINEZ»—: lo de siempre, y detrás el
                           -- patrimonio y las cuentas propias, con su motivo)
                           when v_nombrado
                           then coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb) || coalesce(v_otro_cobro, '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb)
                                || coalesce(v_pers, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                           -- (ronda 4d: de la cuenta personal de Edgar dada de alta,
                           -- primero lo suyo —su préstamo, su aportación—, sin motivo;
                           -- el cobro de un cliente, con su motivo: EL CONTROL lo
                           -- pondría en rojo, y fn_banco_cobrar lo pide)
                           when v_personal
                           then coalesce(v_pers, '[]'::jsonb)
                                || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o)
                                                              || jsonb_build_object('texto', (o->>'texto')
                                                                                             || case when o->>'texto' like '%(con su motivo)'
                                                                                                     then '' else ' (con su motivo)' end)
                                                              order by n)
                                               from jsonb_array_elements(coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb)
                                                                         || coalesce(v_otro_cobro, '[]'::jsonb)
                                                                         || coalesce(v_fact, '[]'::jsonb)) with ordinality as x(o, n)),
                                            '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                           else coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb)
                                -- (ronda 4: el dinero que llega de la cuenta personal de
                                -- Edgar, antes que las facturas de los clientes. Ronda 4b:
                                -- de una dada de alta, sin motivo)
                                || coalesce(v_pers, '[]'::jsonb) || coalesce(v_otro_cobro, '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb)
                                || coalesce(v_tr, '[]'::jsonb) end end;
    -- (13-nov-2026, Fase 11b) UNA DEVOLUCIÓN DE GUSTO: el depósito que dice
    -- nómina (el descriptor de R6, aquí como PALABRA ENTERA: «GUSTO», no
    -- «AUGUSTO») y que nada más explica sale con el motivo «nomina» (R6),
    -- como el débito, y sus botones (las facturas abiertas, si las hay) piden
    -- su motivo. Si otra cosa lo explica, sigue como estaba y el texto avisa.
    v_dice_nom := fn_banco_dice_nomina(m.desc_norm, m.memo);
    v_nom_dep := v_dice_nom and not v_personal and v_cobros is null and v_grupos is null and not v_desconocida
                 and v_otro_cobro is null and v_devol is null and v_reemb is null and not (v_fact is not null and v_exacta)
                 and not v_nombrado and v_tr is null;
    if v_nom_dep and v_lista is not null then
      select jsonb_agg(fn_banco_opcion_motivo(o)
                       || jsonb_build_object('texto', (o->>'texto') || case when o->>'texto' like '%(con su motivo)' then ''
                                                                            else ' (con su motivo)' end) order by n)
        into v_lista
        from jsonb_array_elements(v_lista) with ordinality as x(o, n);
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', case when v_nom_dep then 'nomina'
                     when v_personal then 'transferencia_personal'
                     when v_cobros is not null then 'deposito_cobro' when v_grupos is not null then 'deposito_cobros'
                     when v_desconocida then 'cuenta_desconocida'
                     when v_otro_cobro is not null then 'deposito_otro_cobro'
                     when v_devol is not null then 'devolucion_compra'
                     when v_reemb is not null then 'reembolso_proveedor'
                     when v_fact is not null and v_exacta then 'deposito_sin_cobro'
                     when v_fact is not null then 'deposito_parcial'
                     when v_nombrado then 'otro_lado_nombrado'
                     when v_tr is not null then 'transferencia_un_lado'
                     else 'deposito_sin_factura' end,
      'otro_lado', case when v_nombrado then v_ol end,
      'regla', case when v_nom_dep then 'R6'
                    when v_tr is not null and v_cobros is null and v_grupos is null and v_fact is null and v_reemb is null then 'R3'
                    when v_reemb is not null and v_cobros is null and v_grupos is null then 'R4' else 'R2' end,
      'texto', (case when v_nom_dep
                    then 'Depósito que dice nómina (Gusto): parece una devolución de la nómina (una corrección que devuelve). Se '
                         'casa desde Contabilidad → Nómina → Cargos de Gusto, contra lo que su nómina dejó a favor; si esa '
                         'corrección todavía no está, sube antes su «Payroll journal» en Contabilidad → Nómina. No es un ingreso '
                         'ni el cobro de un cliente.'
                         || case when v_lista is not null
                                 then ' Si de verdad es otra cosa (el cobro de un cliente: una parte de una factura, su retención), '
                                      'está abajo, con su motivo.'
                                 else ' Si de verdad es otra cosa (el cobro de un cliente, un aporte de Edgar, un préstamo), '
                                      'regístrala con su motivo escrito.' end
                    when v_cobros is not null
                    then 'Hay un cobro registrado por ese monto, pero con otra fecha: si es este depósito, cásalo.'
                    when v_grupos is not null
                    then 'Estos cobros ya registrados suman el depósito (varios cheques depositados juntos): cásalo con ellos. '
                         'Registrar otro cobro o un anticipo metería el mismo dinero dos veces.'
                    when v_personal
                    then format('Dinero que llega de una cuenta personal de Edgar (····%s, %s: la diste de alta como tuya): un '
                                'préstamo del accionista (2900), una aportación (3100) o lo que devuelve de lo que la empresa le '
                                'prestó (1130); nunca un ingreso. Si de verdad es el cobro de una factura (un cliente que le pagó a '
                                'él), está abajo.', v_otra, v_ol->>'nombre')
                    when v_desconocida
                    then format('Dinero que llega de la cuenta ····%s, que no conozco: no es de ningún estado de cuenta ni tarjeta de '
                                'la empresa, ni la diste de alta como tuya. No se supone personal: puede ser tu cuenta personal, el '
                                'pase desde una cuenta propia que todavía no trajo su estado de cuenta, o el cobro de un cliente (sus '
                                'facturas, abajo). %s', v_otra, v_alta)
                    when v_otro_cobro is not null
                    then 'Hay un cobro ya anotado, sin su depósito, de otro monto: ¿es este depósito? (un cobro con tarjeta '
                         'depositado neto de su comisión, o un cheque anotado por otro monto). Si lo es, cásalo con él. Registrar '
                         'otro cobro o un anticipo metería el mismo dinero dos veces (solo con su porqué en las notas).'
                    when v_devol is not null
                    then '¿La devolución de una compra pagada con la débito? Nombra el comercio de un ticket pagado desde esta '
                         'cuenta: va contra la cuenta y la obra de su gasto, como su ticket (el costo baja una vez). Si es el cobro '
                         'de un cliente, sus facturas están abajo.'
                    when v_reemb is not null
                    then 'Parece el reembolso de un proveedor (lo nombra): va contra lo que tenía a tu favor en ' || v_cxp
                         || ' (una devolución o un pago de más), no al costo otra vez. Si es otra cosa, abajo.'
                    when v_fact is not null and v_exacta
                    then 'Un depósito sin cobro registrado: estas facturas abiertas lo explican. Elige y se registra su cobro con '
                         'este movimiento. Nunca a ingreso.'
                    when v_fact is not null
                    then 'Un depósito sin cobro registrado que no cuadra exacto con ninguna factura abierta: ¿es una parte de '
                         'una (un pago parcial), su retención, una factura cobrada con tarjeta y depositada neta de su comisión'
                         || case when v_proc then ' (o varias: el lote del procesador)' else '' end
                         || ', o un anticipo de su obra (fn_banco_cobrar con la obra)? Elige y se registra su cobro con este '
                         'movimiento. Nunca a ingreso.'
                         || case when v_nombra is not null
                                 then format(' (Nombra a %s, que no tiene nada a tu favor: si es la devolución de una compra sin '
                                             'su ticket, clasifícala contra el costo de su obra con su motivo.)', v_nombra)
                                 else '' end
                    -- (ronda 4c: de alguien que el banco nombra sin número)
                    when v_nombrado
                    then format('Dinero que llega de «%s», que el banco nombra sin número de cuenta: no se supone ni una cuenta propia '
                                'ni tu cuenta personal. Si es tu cuenta personal: un préstamo del accionista (2900), una aportación '
                                '(3100) o lo que devuelve de lo que la empresa le prestó (1130); si es una cuenta de la empresa, la '
                                'transferencia desde ella: las dos, con su motivo escrito. Si es el cobro de un cliente, regístralo '
                                'con su factura (fn_banco_cobrar). Nunca a ingreso.', v_ol->>'nombra')
                    when v_tr is not null
                    then 'Parece dinero que llega de otra cuenta propia (el pase de la reserva, una transferencia): confírmalo. Si '
                         'es el cobro de un cliente, regístralo con su factura (fn_banco_cobrar).'
                    -- (ronda 4: el depósito de un procesador de tarjetas, sin
                    -- facturas que lo expliquen: lo dice antes que el anticipo)
                    when v_proc
                    then 'Un depósito de un procesador de tarjetas (QuickBooks Payments, Stripe, Square…): junta los cobros con '
                         'tarjeta de una o VARIAS facturas, netos de su comisión. Regístralo con sus facturas por el bruto y la '
                         'comisión aparte (fn_banco_cobrar con [{"factura_id": …, "monto": …}, …, {"comision": "…"}]); la '
                         'comisión va a ' || coalesce(k->'dest'->>'cargo_banco', '6130') || '. Un anticipo solo si de verdad no '
                         'hay factura. Nunca a ingreso.'
                    when v_hay_cobros
                    then 'Ningún cobro registrado (ni dos o tres que sumen) ni una factura abierta explica este depósito: ¿de qué es? '
                         'Un cobro (con su factura, o de anticipo de su obra: fn_banco_cobrar), un aporte de Edgar, un préstamo… '
                         'Nunca a ingreso.'
                    else 'Un depósito sin cobro registrado y sin una factura abierta que lo explique: ¿de qué es? Un cobro (con su '
                         'factura, o de anticipo de su obra: fn_banco_cobrar), un aporte de Edgar, un préstamo… Nunca a ingreso.'
                         || case when v_nombra is not null
                                 then format(' (Nombra a %s, que no tiene nada a tu favor: si es la devolución de una compra sin '
                                             'su ticket, clasifícala contra el costo de su obra con su motivo.)', v_nombra)
                                 else '' end end)
               -- (ronda 4c: y si el banco nombra a alguien sin número, se dice)
               || case when v_nombrado and (v_cobros is not null or v_grupos is not null or v_otro_cobro is not null
                                            or v_devol is not null or v_reemb is not null or v_fact is not null)
                       then format(' Ojo: el banco dice que viene de «%s», sin número de cuenta: si es tu cuenta personal o una de la '
                                   'empresa, está abajo, con su motivo.', v_ol->>'nombra')
                       else '' end
               -- (13-nov-2026, Fase 11b: dice nómina y otra cosa lo explica)
               || case when v_dice_nom and not v_nom_dep
                       then ' Ojo: su descripción dice nómina (Gusto). Si es una devolución de Gusto, no es nada de esto: se casa '
                            'desde Contabilidad → Nómina → Cargos de Gusto, contra lo que su nómina dejó a favor.'
                       else '' end,
      'opciones', v_lista));
  end if;

  -- 12. Un abono en la tarjeta que no dice que es un pago: la devolución de
  -- una compra. Se propone clasificarla contra la cuenta y la obra del ticket
  -- de ese comercio con esa misma tarjeta (los de los últimos 120 días), y
  -- el pago a la tarjeta queda como la última opción, con su motivo (un
  -- abono en la tarjeta sin su otro lado y sin la palabra pago no se toma
  -- por una transferencia a ciegas).
  if v_tipo = 'tarjeta' and m.monto > 0 then
    select jsonb_agg(x.o order by x.fecha desc) into v_devol
      from (select distinct on (l2.cuenta, l2.proyecto_id, l2.cost_code) r.fecha,
                   jsonb_build_object('texto', format('Devolución de %s: contra %s%s (como su ticket del %s)', r.proveedor, l2.cuenta,
                                                      coalesce(' de ' || l2.proyecto_id, ''), r.fecha),
                                      'llamar', 'fn_banco_clasificar',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_lineas', jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                                                                   'cuenta', l2.cuenta, 'proyecto_id', l2.proyecto_id,
                                                                   'cost_code', l2.cost_code,
                                                                   'memo', left('Devolución · ' || coalesce(m.descripcion, ''), 200)))))) as o
              from recibos r
              join asiento_lineas l2 on l2.asiento_id = r.contabilizado_en and l2.cuenta <> m.cuenta and l2.monto > 0
              join cuentas c2 on c2.codigo = l2.cuenta and c2.tipo in ('costo', 'gasto')
             where r.contabilizado_en is not null and r.fecha between m.fecha - 120 and m.fecha
               and exists (select 1 from asiento_lineas l1 where l1.asiento_id = r.contabilizado_en and l1.cuenta = m.cuenta)
               and exists (select 1 from regexp_split_to_table(fn_banco_norm(r.proveedor), ' ') as w(w)
                            where length(w.w) >= 4 and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY')
                              and v_dn ~ ('(^| )' || w.w || '( |$)'))
             order by l2.cuenta, l2.proyecto_id, l2.cost_code, r.fecha desc
             limit 3) x;
    select jsonb_agg(jsonb_build_object('texto', format('Fue un pago a la tarjeta desde %s (con su motivo)', x->>'codigo'),
                                        'llamar', 'fn_banco_transferencia', 'pide_motivo', true,
                                        -- (ronda 4c: y dónde va el motivo, como las demás)
                                        'pide', jsonb_build_array('p_motivo'),
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_cuenta', x->>'codigo')) order by x->>'codigo')
      into v_dest
      from jsonb_array_elements(k->'propias') x
     where x->>'tipo' = 'banco';
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'abono_tarjeta', 'regla', 'R10',
      'texto', '¿La devolución de una compra? Un abono en la tarjeta que no dice que es un pago. Si su recibo de devolución está '
               'en la app, casa solo; si no, clasifícala contra la cuenta y la obra de su gasto (el costo baja una vez). Si de '
               'verdad fue un pago a la tarjeta, confírmalo como transferencia con su motivo.',
      'opciones', case when v_devol is not null or v_dest is not null
                       then coalesce(v_devol, '[]'::jsonb) || coalesce(v_dest, '[]'::jsonb) end));
  end if;

  -- 12a. (Ronda 4) SU TICKET YA ESTÁ SUBIDO y espera en la BANDEJA DE LOS
  -- PUENTES (c3): leído, pero sin asiento todavía (sin obra, su regla en
  -- borrador, sin los 4 últimos de la tarjeta, una duda de su fecha…). El
  -- motor los busca (los del monto del cargo, o uno que se le parece, en la
  -- ventana de la compra, de su tarjeta o sin decir de cuál) y los manda en
  -- p_otros con «bandeja». Se resuelve allí —lo que dice el motivo de c3— y
  -- el cargo casa solo con su ticket. Antes el banco no los veía: el cargo
  -- salía «sin ticket… si tienes la foto, súbela» (la foto ya estaba),
  -- clasificarlo no pedía motivo, y en cuanto el ticket entraba al libro el
  -- gasto quedaba dos veces dentro de una conciliación ya confirmada.
  if m.monto < 0 and jsonb_typeof(p_otros) = 'array'
     and exists (select 1 from jsonb_array_elements(p_otros) t where t ? 'bandeja') then
    v_bdj := (select jsonb_agg(t order by o) from jsonb_array_elements(p_otros) with ordinality as x(t, o) where t ? 'bandeja');
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'ticket_en_bandeja', 'regla', 'R1 ticket en la bandeja de los puentes',
      'texto', format('Su ticket ya está subido y espera en la bandeja de los puentes (puentes_bandeja: todavía no está en el '
                      'libro): %s. Resuélvelo allí —lo que dice su motivo— y este cargo casa solo con él. Clasificarlo metería '
                      'el gasto dos veces en cuanto el ticket entre: solo con su motivo, si de verdad es otra compra.',
                      (select string_agg(format('el recibo %s del %s por %s%s (%s: %s)', t->>'recibo', t->>'fecha',
                                                -(t->>'monto')::numeric, coalesce(' de ' || (t->>'proveedor'), ''),
                                                coalesce(t->>'codigo', t->>'estado'), coalesce(t->>'motivo', 'sin motivo escrito')),
                                         '; ' order by o)
                         from jsonb_array_elements(v_bdj) with ordinality as x(t, o)))
               || case when exists (select 1 from jsonb_array_elements(v_bdj) t where (t->>'monto')::numeric <> m.monto)
                       then format(' (El banco dice %s: si el ticket se leyó con otro total, corrígelo también.)', -m.monto)
                       else '' end
               || case when v_obra is not null then format(' Obra propuesta: %s (%s).', v_obra->>'nombre', v_obra->>'por')
                       else coalesce(v_varias, '') end
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'tickets_bandeja', v_bdj, 'obra', v_obra, 'opciones', v_pagos));
  end if;

  -- 12b. Un cargo con un TICKET DE OTRO TOTAL: la línea libre de un recibo
  -- en su cuenta, en la ventana de la compra, que se le parece (el banco
  -- nombra su comercio, o el monto no se separa más de un 12 %: el ticket
  -- leído sin el tax). No casa (el dinero no es el mismo): se corrige el
  -- total del recibo (✎ en la app), su asiento se rehace y el cargo casa
  -- solo con él. Antes salía «sin ticket», se clasificaba y el gasto entraba
  -- dos veces (el cargo de 107.00 y el ticket de 100.00: 207.00 a la obra).
  if m.monto < 0 and jsonb_typeof(p_otros) = 'array' and jsonb_array_length(p_otros) > 0 then
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'otro_total', 'regla', 'R1 otro total',
      'texto', format('Hay un ticket sin su cargo que se le parece, con OTRO total: %s (el banco dice %s). ¿Se leyó sin el tax, o '
                      'mal? Corrige su total en la app (✎): su asiento se rehace y este cargo casa solo con él. Clasificarlo metería '
                      'el gasto dos veces: solo con su motivo, si de verdad es otra compra.',
                      (select string_agg(format('el recibo %s del %s por %s', t->>'recibo', t->>'fecha', -(t->>'monto')::numeric),
                                         '; ' order by o)
                         from jsonb_array_elements(p_otros) with ordinality as x(t, o)), -m.monto)
               || case when v_obra is not null then format(' Obra propuesta: %s (%s).', v_obra->>'nombre', v_obra->>'por')
                       else coalesce(v_varias, '') end
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'tickets', p_otros, 'obra', v_obra, 'opciones', v_pagos));
  end if;

  -- 12c. (14-dic-2026, C-F36) LA SUSCRIPCIÓN DE QUICKBOOKS (el programa de
  -- contabilidad: «INTUIT *QUICKBOOKS 800-446-8848 CA»), en el banco o en
  -- la tarjeta, sin su recibo en el libro: se propone a «Oficina y
  -- software» (6500), sin obra, con un clic; NUNCA entra sola. Sigue siendo
  -- un cargo «sin ticket» (lo que Edgar ya enseñó a la Bandeja de este
  -- comercio vale igual, y si sube el recibo casa solo con él); solo se le
  -- añade su opción. Si la cuenta 6500 no está activa, como antes.
  if m.monto < 0 and v_qb is not distinct from 'suscripcion' and fn_puente_cuenta_mal('6500') is null then
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'sin_ticket', 'regla', 'R10', 'pago_qb', jsonb_build_object('clase', 'suscripcion'),
      'texto', format('Suscripción de QuickBooks (el programa de contabilidad): va a 6500 (%s), sin obra. Si tienes su recibo, '
                      'súbelo: entra por su puente y casa solo. Si no, confírmalo: no entra solo.',
                      coalesce((select c.nombre from cuentas c where c.codigo = '6500'), 'sin nombre'))
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Suscripción de QuickBooks · 6500', 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object(
                                                                  'cuenta', '6500',
                                                                  'memo', left('Suscripción de QuickBooks · '
                                                                               || coalesce(m.descripcion, ''), 200))))))
                  || coalesce(v_pagos, '[]'::jsonb)));
  end if;

  -- 13. Un cargo sin ticket: de qué es (con la obra de la visita de ese día,
  -- si la hay: sin ella, el texto no la nombra). Un Zelle a una persona
  -- dice sus dos caminos (el retiro de Edgar, un subcontratista): antes
  -- salía como «Abono a CED» y el retiro del dueño bajaba la deuda de un
  -- proveedor.
  if m.monto < 0 then
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'sin_ticket', 'regla', 'R10',
      'texto', 'Sin ticket ni asiento que lo explique. Si tienes la foto del recibo, súbela: entra por su puente y casa sola. Si no, '
               'di de qué es (fn_banco_clasificar).'
               || case when v_dn ~ '(^| )ZELLE( |$)'
                       then ' Un Zelle a una persona: si es un retiro de Edgar, va a 3200 (lo que saca el accionista); si es el '
                            'pago a un subcontratista, a 5200 con su obra. La nómina (5000/5010) entra solo por su journal.'
                       else '' end
               || case when v_obra is not null then format(' Obra propuesta: %s (%s).', v_obra->>'nombre', v_obra->>'por')
                       else coalesce(v_varias, '') end
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'obra', v_obra, 'opciones', v_pagos));
  end if;
  return jsonb_build_object('motivo', 'clasificar', 'regla', 'R10',
                            'texto', 'No se reconoce: di de qué es (fn_banco_clasificar) o, si no es de la empresa, ignóralo con su motivo.');
end $$;
revoke execute on function public.fn_banco_proponer_base(public.movimientos_banco, jsonb, jsonb, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- (Ronda 4) UNA OPCIÓN QUE PIDE SU MOTIVO: la marca «pide_motivo» y el
-- nombre del argumento donde va (p_notas en fn_banco_cobrar, p_motivo en
-- las demás que lo tienen; en fn_banco_pagar_proveedor, «p_partidas.motivo»:
-- p_partidas va como {"motivo": "…", "partidas": <las de la opción, o
-- nulo>}). La de una función sin motivo, tal cual.
-- (La usan las opciones de siempre que van detrás de una partida de la
-- apertura y las de un movimiento de los primeros días con la apertura
-- sin conciliar: fn_banco_clasificar las rechaza sin motivo, y antes el
-- botón, pulsado con sus argumentos tal cual, fallaba.)
create or replace function public.fn_banco_opcion_motivo(o jsonb)
returns jsonb
language sql
immutable
set search_path = public, pg_temp
as $$
  select case when o->>'llamar' in ('fn_banco_clasificar', 'fn_banco_cobrar', 'fn_banco_transferencia', 'fn_banco_casar_con',
                                    'fn_prestamo_cuota', 'fn_banco_duplicado', 'fn_banco_pagar_proveedor')
              then o || jsonb_build_object('pide_motivo', true,
                                           'pide', (select coalesce(jsonb_agg(distinct x.v), '[]'::jsonb)
                                                      from (select jsonb_array_elements_text(case when jsonb_typeof(o->'pide') = 'array'
                                                                                                  then o->'pide' else '[]'::jsonb end) as v
                                                            union all
                                                            select case o->>'llamar' when 'fn_banco_cobrar' then 'p_notas'
                                                                                     when 'fn_banco_pagar_proveedor' then 'p_partidas.motivo'
                                                                                     else 'p_motivo' end) x))
              else o end
$$;
revoke execute on function public.fn_banco_opcion_motivo(jsonb) from public, anon, authenticated, service_role;

-- (Ronda 4b) EL PRINCIPIO, en las opciones de la bandeja: ningún botón
-- pulsado tal cual deja el control en rojo, y nada va del banco al
-- patrimonio del accionista sin su motivo escrito. Cada opción de
-- fn_banco_clasificar sin motivo:
--   · con una línea al patrimonio del accionista (fn_banco_es_accionista:
--     1130, 2900, 3000, 3100, 3200, 3900), si el banco no nombra una cuenta
--     personal de Edgar dada de alta: pide su motivo;
--   · en un depósito que HOY explica un cobro anotado o una factura abierta
--     por ese monto (fn_banco_deposito_explicado: la regla del cuadre 52):
--     pide su motivo, salvo la que va entera al patrimonio desde una cuenta
--     personal dada de alta (el cuadre 52 la conoce por su procedencia,
--     «cuenta_personal»).
-- fn_banco_clasificar los frena igual, con su mensaje. Antes «De Edgar…:
-- préstamo del accionista · 2900» por el mismo monto que una factura
-- abierta entraba tal cual y el control salía en rojo; y «Para Edgar…:
-- distribución · 3200», con el número de la reserva recién abierta, entraba
-- en verde.
create or replace function public.fn_banco_opciones_principio(m public.movimientos_banco, p_prop jsonb, p_ctx jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_personal boolean;
  v_expl     text;
  v_ops      jsonb;
  v_n        int;
begin
  if p_prop is null or jsonb_typeof(p_prop->'opciones') is distinct from 'array'
     or not exists (select 1 from jsonb_array_elements(p_prop->'opciones') o
                     where o->>'llamar' = 'fn_banco_clasificar' and not coalesce((o->>'pide_motivo')::boolean, false)
                       and fn_banco_limpio(o->'args'->>'p_motivo') is null) then
    return p_prop;
  end if;
  v_personal := coalesce(fn_banco_otro_lado(m)->>'clase' = 'personal', false);
  v_expl := case when m.monto > 0 then fn_banco_deposito_explicado(m, case when p_ctx ? 'facturas' then p_ctx->'facturas' end) end;
  select jsonb_agg(case when x.marca
                        then fn_banco_opcion_motivo(x.o)
                             || jsonb_build_object('texto', (x.o->>'texto')
                                                            || case when x.o->>'texto' like '%(con su motivo)' then '' else ' (con su motivo)' end)
                        else x.o end order by x.n),
         count(*) filter (where x.marca)
    into v_ops, v_n
    from (select o, n,
                 o->>'llamar' = 'fn_banco_clasificar' and not coalesce((o->>'pide_motivo')::boolean, false)
                 and fn_banco_limpio(o->'args'->>'p_motivo') is null
                 and ((not v_personal and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(o->'args'->'p_lineas') = 'array'
                                                                                          then o->'args'->'p_lineas' else '[]'::jsonb end) l
                                                   where fn_banco_es_accionista(l->>'cuenta')))
                      or (v_expl is not null
                          and not (v_personal
                                   and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(o->'args'->'p_lineas') = 'array'
                                                                                           then o->'args'->'p_lineas' else '[]'::jsonb end) l
                                                    where not fn_banco_es_accionista(l->>'cuenta'))))) as marca
            from jsonb_array_elements(p_prop->'opciones') with ordinality as x(o, n)) x;
  if coalesce(v_n, 0) = 0 then
    return p_prop;
  end if;
  return p_prop || jsonb_build_object('opciones', v_ops)
         || case when v_expl is not null
                 then jsonb_build_object('explicado', v_expl,
                                         'texto', coalesce(p_prop->>'texto' || ' ', '')
                                                  || format('Ojo: lo explica %s. Clasificarlo pide su motivo escrito: sin él, el '
                                                            'dinero del cliente entraría dos veces (el control lo pondría en rojo).',
                                                            v_expl))
                 else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_banco_opciones_principio(public.movimientos_banco, jsonb, jsonb)
  from public, anon, authenticated, service_role;


-- (14-dic-2026, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS, en la propuesta de
-- un depósito del banco (lo primero que se le hace a la de siempre, en
-- fn_banco_proponer). Un depósito de QuickBooks Payments (fn_banco_intuit:
-- «REAL TIME TRANSFER RECD FROM … FROM: Intuit Payments Inc. …») es lo que
-- UN cliente pagó en línea UNA factura de QuickBooks, ENTERO (la comisión
-- llega aparte, en su cargo «TRAN FEE»), de 1 a 3 días después de que
-- QuickBooks la marcó pagada; por eso el banco no nombra al cliente. La
-- app sabe qué facturas marcó pagadas QuickBooks y qué día (la rutina de
-- QuickBooks pone facturas.pagada y cobrada_el): ESA CASILLA NO MUEVE
-- DINERO (c3, punto 10): la factura sigue abierta en el libro hasta que su
-- depósito llega y se registra su cobro. Aquí se junta lo uno con lo otro:
--   · LAS DE QUICKBOOKS: las facturas que la app da por pagadas con su día
--     entre 10 días antes del depósito y 1 después (en Miami), y que
--     todavía deben algo en el libro (el contexto de las facturas: qb_el).
--     Ese día es cobrada_el: el momento en que la app SUPO que estaba
--     pagada (la rutina de QuickBooks lo pone cuando la ve pagada, con la
--     hora de esa vuelta; también una marca a mano o la Bandeja), no el
--     día que QuickBooks dice. La rutina pasa dos veces al día: suele ser
--     el mismo día o el siguiente. El borde de «1 después» cuenta con eso;
--     si la rutina dejara de pasar unos días, la factura caería fuera de
--     la ventana (y la propuesta diría que no encuentra ninguna).
--   · UNA SOLA cuyo saldo es EXACTAMENTE el depósito (lo que debe en su
--     cuenta por cobrar; o eso con su retención; o solo su retención): va
--     PRIMERO, marcada «pago_qb», y la propuesta lo dice con su número y
--     el día en que QuickBooks la marcó pagada.
--   · VARIAS del mismo monto: todas primero (la más cercana de antes del
--     depósito, primero), nombradas: Edgar elige la que diga QuickBooks.
--   · NINGUNA SOLA: dos o tres de ellas que SUMEN el depósito al centavo
--     (lo que deben en su cuenta por cobrar), de las 40 más cercanas.
--   · NI ESO: lo dice, y lo demás queda como estaba.
--   · Lo NETO DE UNA COMISIÓN (una factura, o el lote del procesador,
--     «cobrada con tarjeta: el procesador se quedó …») va al final:
--     QuickBooks manda el pago entero.
--   · LO QUE YA ESTÁ REGISTRADO POR ESTE MONTO va primero y no se toca: un
--     cobro anotado del mismo monto fuera de la ventana del cruce, varios
--     que lo suman justo, el cobro que la app registró con este depósito,
--     o lo que ya está en el libro por lo mismo y casaría
--     (fn_banco_casar_con); entonces lo de QuickBooks va detrás y pide su
--     porqué (registrar otro cobro metería el mismo dinero dos veces). El
--     que casa solo (el cruce exacto con un cobro anotado en su ventana)
--     casa solo como siempre: nunca llega aquí.
--   · UN COBRO ANOTADO DE OTRO MONTO (fn_banco_casar_con con «corrige»: el
--     cheque anotado por otro monto; o con «comision»: el cobro con
--     tarjeta depositado neto) NO es lo ya registrado de este dinero: es
--     de otra factura y otro monto. Lo de QuickBooks va primero (con su
--     nota, que fn_banco_cobrar pide mientras ese cobro siga libre); el
--     «corrígelo», detrás; el «neto de comisión», al final, como lo neto
--     de una factura (un pago de QuickBooks llega entero). (Ronda de
--     arreglo del 14-dic: antes cualquier opción de fn_banco_casar_con
--     contaba como lo ya registrado, el cobro de otra factura iba primero
--     y la tarjeta decía, en falso, que registrar la de QuickBooks
--     metería el mismo dinero dos veces.)
-- NADA SE REGISTRA SOLO por esto: son opciones que Edgar confirma. La
-- opción de QuickBooks es la de siempre (fn_banco_cobrar con sus
-- facturas), sin comisión. Su motivo es el de siempre (si antes no
-- cuadraba nada y ahora una o varias de QuickBooks lo explican justo,
-- «deposito_sin_cobro»), su texto empieza por «Pago en línea de
-- QuickBooks:» y la propuesta lleva «pago_qb»: {clase: 'pago', resultado
-- (unica, varias, suma, sumas, ninguna o cobro), desde, hasta, facturas
-- (las de sus opciones: id, num, proyecto_id, monto, pagada_el)}.
-- Solo en un depósito de un banco con el motivo de un depósito.
create or replace function public.fn_banco_pago_qb_proponer(m public.movimientos_banco, p_prop jsonb, p_ctx jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_txt    text := case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end;
  v_desde  date := m.fecha - 10;
  v_hasta  date := m.fecha + 1;
  v_fact   jsonb;
  v_unas   jsonb;
  v_sumas  jsonb;
  v_mias   jsonb;
  v_ops    jsonb;
  v_ya     boolean;
  v_otro   boolean;
  v_pide   boolean;
  v_res    text;
  v_frase  text;
  v_lista  text;
  v_obra   text;
  v_motivo text := p_prop->>'motivo';
begin
  if p_prop is null or m.monto <= 0
     or coalesce(p_ctx->'tipos'->>m.cuenta, fn_banco_tipo_cuenta(m.cuenta)) is distinct from 'banco'
     or fn_banco_intuit(v_txt) is distinct from 'pago'
     or coalesce(v_motivo, '') not in ('deposito_sin_cobro', 'deposito_parcial', 'deposito_sin_factura', 'deposito_cobro',
                                        'deposito_cobros', 'deposito_otro_cobro', 'varios_candidatos') then
    return p_prop;
  end if;
  v_fact := case when jsonb_typeof(p_ctx->'facturas') = 'array' then p_ctx->'facturas' else fn_banco_contexto_facturas() end;
  -- LAS DE QUICKBOOKS, en su orden: las marcadas antes del depósito (o ese
  -- día) primero, la más cercana primero; después la del día siguiente; y
  -- entre iguales, la que dice que se cobró por QuickBooks, y su número.
  with q as (
    select (x->>'id')::bigint as id, x->>'num' as num, x->>'proyecto_id' as pid,
           coalesce((x->>'s1')::numeric, 0) as s1, coalesce((x->>'s2')::numeric, 0) as s2, (x->>'qb_el')::date as qb,
           row_number() over (order by ((x->>'qb_el')::date > m.fecha), abs((x->>'qb_el')::date - m.fecha),
                                       (coalesce(x->>'metodo', '') !~* '(quickbooks|intuit|qb)'), x->>'num', (x->>'id')::bigint) as o
      from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x
     -- (lo que deben ya viene abierto del contexto, y lo exacto, abajo, pide
     -- un monto igual al depósito: no hace falta mirarlo aquí)
     where x ? 'qb_el' and (x->>'qb_el')::date between v_desde and v_hasta),
  -- (una sola, por lo que debe EXACTO: su cuenta por cobrar; o eso con su
  -- retención; o solo su retención)
  u as (
    select q.o, q.id, q.num, q.pid, q.qb, m.monto as monto,
           case when q.s1 = m.monto
                then jsonb_build_array(jsonb_build_object('factura_id', q.id, 'monto', q.s1::text))
                when q.s1 > 0 and q.s2 > 0 and q.s1 + q.s2 = m.monto
                then jsonb_build_array(jsonb_build_object('factura_id', q.id, 'monto', q.s1::text),
                                       jsonb_build_object('factura_id', q.id, 'monto', q.s2::text, 'es_retencion', true))
                else jsonb_build_array(jsonb_build_object('factura_id', q.id, 'monto', q.s2::text, 'es_retencion', true)) end as apps,
           case when q.s1 = m.monto then ''
                when q.s1 > 0 and q.s2 > 0 and q.s1 + q.s2 = m.monto then ' con su retención'
                else ', su retención' end as que
      from q
     where q.s1 = m.monto or (q.s1 > 0 and q.s2 > 0 and q.s1 + q.s2 = m.monto) or (q.s2 > 0 and q.s2 = m.monto))
  select jsonb_agg(jsonb_build_object('o', u.o, 'id', u.id, 'num', u.num, 'proyecto_id', u.pid, 'qb', u.qb, 'monto', u.monto,
                                      'apps', u.apps, 'que', u.que) order by u.o)
    into v_unas
    from u;
  -- NINGUNA SOLA: dos o tres que suman el depósito al centavo (por lo que
  -- deben en su cuenta por cobrar), entre las 40 más cercanas.
  if v_unas is null then
    with q as (
      select (x->>'id')::bigint as id, x->>'num' as num, x->>'proyecto_id' as pid, (x->>'s1')::numeric as s1,
             (x->>'qb_el')::date as qb
        from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x
       where x ? 'qb_el' and (x->>'qb_el')::date between v_desde and v_hasta
         and coalesce((x->>'s1')::numeric, 0) > 0 and (x->>'s1')::numeric < m.monto
       order by abs((x->>'qb_el')::date - m.fecha), (x->>'id')::bigint
       limit 40),
    c as (
      select jsonb_build_array(to_jsonb(a), to_jsonb(b)) as fs, a.num || ',' || b.num as k
        from q a join q b on (b.num, b.id) > (a.num, a.id) and a.s1 + b.s1 = m.monto
      union all
      select jsonb_build_array(to_jsonb(a), to_jsonb(b), to_jsonb(e)), a.num || ',' || b.num || ',' || e.num
        from q a join q b on (b.num, b.id) > (a.num, a.id) join q e on (e.num, e.id) > (b.num, b.id)
       where a.s1 + b.s1 + e.s1 = m.monto)
    select jsonb_agg(z.j order by z.n, z.k)
      into v_sumas
      from (select jsonb_array_length(c.fs) as n, c.k,
                   jsonb_build_object('facturas', (select jsonb_agg(jsonb_build_object('id', f->'id', 'num', f->'num',
                                                                                        'proyecto_id', f->'pid', 'qb', f->'qb',
                                                                                        'monto', f->'s1') order by i)
                                                     from jsonb_array_elements(c.fs) with ordinality as t(f, i)),
                                      'apps', (select jsonb_agg(jsonb_build_object('factura_id', f->'id', 'monto', f->>'s1') order by i)
                                                 from jsonb_array_elements(c.fs) with ordinality as t(f, i))) as j
              from c
             order by 1, 2
             limit 6) z;
  end if;
  -- LO QUE YA ESTÁ REGISTRADO POR ESTE MONTO (un cobro anotado, los que lo
  -- suman, lo que ya está en el libro): va primero y lo de QuickBooks
  -- detrás, con su porqué. Un cobro anotado de OTRO monto («corrige», o
  -- «comision»: neto de la tarjeta) no lo es (ronda de arreglo). Y si las
  -- opciones de cobrar ya piden su porqué (un cobro anotado de otro monto
  -- libre: fn_banco_cobrar pide la nota), las de QuickBooks también.
  v_ya := exists (select 1 from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones'
                                                           else '[]'::jsonb end) o
                   where o->>'llamar' = 'fn_banco_casar_con'
                     and not coalesce(o->'args'->'p_con' ? 'corrige', false) and not coalesce(o->'args'->'p_con' ? 'comision', false));
  v_otro := exists (select 1 from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones'
                                                             else '[]'::jsonb end) o
                     where o->>'llamar' = 'fn_banco_casar_con'
                       and (coalesce(o->'args'->'p_con' ? 'corrige', false) or coalesce(o->'args'->'p_con' ? 'comision', false)));
  v_pide := v_ya or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array'
                                                                    then p_prop->'opciones' else '[]'::jsonb end) o
                             where o->>'llamar' = 'fn_banco_cobrar' and coalesce((o->>'pide_motivo')::boolean, false));
  -- (las opciones de QuickBooks)
  select jsonb_agg(case when v_pide
                        then fn_banco_opcion_motivo(x.o) || jsonb_build_object('texto', (x.o->>'texto') || ' (con su motivo)')
                        else x.o end order by x.n)
    into v_mias
    from (select u.n,
                 jsonb_build_object('texto', format('Factura #%s (%s)%s: QuickBooks la marcó pagada el %s', u.j->>'num',
                                                    u.j->>'proyecto_id', u.j->>'que', fn_banco_dia((u.j->>'qb')::date)),
                                    'llamar', 'fn_banco_cobrar', 'pago_qb', true,
                                    'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', u.j->'apps')) as o
            from jsonb_array_elements(coalesce(v_unas, '[]'::jsonb)) with ordinality as u(j, n)
          union all
          select 100 + s.n,
                 jsonb_build_object('texto', format('Facturas %s: QuickBooks las marcó pagadas %s, y juntas suman este depósito',
                                                    fn_banco_lista(array(select '#' || (f->>'num')
                                                                           from jsonb_array_elements(s.j->'facturas')
                                                                                with ordinality as t(f, k) order by k)),
                                                    fn_banco_lista(array(select 'el ' || fn_banco_dia((f->>'qb')::date)
                                                                           from jsonb_array_elements(s.j->'facturas')
                                                                                with ordinality as t(f, k) order by k))),
                                    'llamar', 'fn_banco_cobrar', 'pago_qb', true,
                                    'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', s.j->'apps')) as o
            from jsonb_array_elements(coalesce(v_sumas, '[]'::jsonb)) with ordinality as s(j, n)) x;
  v_res := case when v_ya then 'cobro'
                when jsonb_array_length(coalesce(v_unas, '[]'::jsonb)) = 1 then 'unica'
                when jsonb_array_length(coalesce(v_unas, '[]'::jsonb)) > 1 then 'varias'
                when jsonb_array_length(coalesce(v_sumas, '[]'::jsonb)) = 1 then 'suma'
                when jsonb_array_length(coalesce(v_sumas, '[]'::jsonb)) > 1 then 'sumas'
                else 'ninguna' end;
  -- LAS OPCIONES, en su orden: lo ya registrado por este monto; lo de
  -- QuickBooks; lo demás como estaba (el cobro anotado de otro monto que
  -- se corrige, también), sin repetir lo de QuickBooks (la misma factura
  -- por lo mismo); y al final lo neto de una comisión (una factura, un
  -- lote o un cobro anotado).
  with b as (
    select o, n,
           o->>'llamar' = 'fn_banco_casar_con'
             and not coalesce(o->'args'->'p_con' ? 'corrige', false) and not coalesce(o->'args'->'p_con' ? 'comision', false) as ya,
           (o->>'llamar' = 'fn_banco_cobrar' and jsonb_path_exists(coalesce(o->'args'->'p_aplicaciones', '[]'::jsonb), '$[*].comision'))
             or (o->>'llamar' = 'fn_banco_casar_con' and coalesce(o->'args'->'p_con' ? 'comision', false)) as com,
           o->>'llamar' = 'fn_banco_cobrar'
             and exists (select 1 from jsonb_array_elements(coalesce(v_mias, '[]'::jsonb)) mi
                          where (select jsonb_agg(e order by e->>'factura_id', coalesce(e->>'es_retencion', ''), e->>'monto')
                                   from jsonb_array_elements(mi->'args'->'p_aplicaciones') e)
                                = (select jsonb_agg(e - 'es_retencion'
                                                    || case when coalesce((e->>'es_retencion')::boolean, false)
                                                            then jsonb_build_object('es_retencion', true) else '{}'::jsonb end
                                                    order by e->>'factura_id', coalesce(e->>'es_retencion', ''), e->>'monto')
                                     from jsonb_array_elements(coalesce(o->'args'->'p_aplicaciones', '[]'::jsonb)) e)) as repetida
      from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones' else '[]'::jsonb end)
           with ordinality as x(o, n))
  select jsonb_agg(z.o order by z.g, z.n)
    into v_ops
    from (select o, n, 1 as g from b where ya
          union all
          select o, n, 2 from jsonb_array_elements(coalesce(v_mias, '[]'::jsonb)) with ordinality as y(o, n)
          union all
          select o, n, 3 from b where not ya and not com and not repetida
          union all
          select o, n, 4 from b where com and not repetida) z;
  -- LO QUE DICE, en llano: qué es el depósito y qué encontró.
  v_lista := fn_banco_lista(array(select format('#%s (%s, el %s)', u->>'num', coalesce(p.nombre, u->>'proyecto_id'),
                                                fn_banco_dia((u->>'qb')::date))
                                    from jsonb_array_elements(coalesce(v_unas, '[]'::jsonb)) with ordinality as t(u, k)
                                    left join proyectos p on p.id = u->>'proyecto_id'
                                   order by k));
  if jsonb_array_length(coalesce(v_unas, '[]'::jsonb)) = 1 then
    select coalesce(p.nombre, v_unas->0->>'proyecto_id') into v_obra from proyectos p where p.id = v_unas->0->>'proyecto_id';
    v_obra := coalesce(v_obra, v_unas->0->>'proyecto_id');
  end if;
  v_frase := 'Pago en línea de QuickBooks: este depósito lo manda QuickBooks Payments, con lo que un cliente pagó en línea una factura '
             || 'de QuickBooks; por eso el banco no dice quién. Llega entero: la comisión de QuickBooks llega aparte, en otro cargo. '
             || case v_res
                  when 'cobro'
                  then 'Pero ya hay un cobro anotado (o algo en el libro) que lo explica, arriba: si es él, cásalo con él; registrar '
                       || 'otro cobro metería el mismo dinero dos veces.'
                       || case when v_mias is not null
                               then ' Lo que QuickBooks marcó pagado esos días por este monto va detrás, y pide su porqué.'
                               else '' end
                  when 'unica'
                  then format('QuickBooks marcó pagada la factura #%s (%s) el %s, justo por este monto%s: si es ella, elígela y su '
                              'cobro se registra con este depósito. Nada se registra solo.', v_unas->0->>'num', v_obra,
                              fn_banco_dia((v_unas->0->>'qb')::date), v_unas->0->>'que')
                  when 'varias'
                  then format('QuickBooks marcó pagadas %s facturas por este mismo monto entre el %s y el %s: %s. No sé cuál es: '
                              'elige la que diga QuickBooks (su pago dice qué factura cobró). Nada se registra solo.',
                              jsonb_array_length(v_unas), fn_banco_dia(v_desde), fn_banco_dia(v_hasta), v_lista)
                  when 'suma'
                  then format('Ninguna factura que QuickBooks marcó pagada esos días es de este monto, pero las facturas %s, que '
                              'QuickBooks marcó pagadas %s, juntas lo suman justo (QuickBooks a veces junta varios pagos en un '
                              'depósito): si son ellas, elígelas. Nada se registra solo.',
                              fn_banco_lista(array(select '#' || (f->>'num')
                                                     from jsonb_array_elements(v_sumas->0->'facturas') with ordinality as t(f, k)
                                                    order by k)),
                              fn_banco_lista(array(select 'el ' || fn_banco_dia((f->>'qb')::date)
                                                     from jsonb_array_elements(v_sumas->0->'facturas') with ordinality as t(f, k)
                                                    order by k)))
                  when 'sumas'
                  then format('Ninguna factura que QuickBooks marcó pagada esos días es de este monto, pero hay %s combinaciones de '
                              'dos o tres de ellas que juntas lo suman justo: elige la que diga QuickBooks. Nada se registra solo.',
                              jsonb_array_length(v_sumas))
                  else format('No encuentro ninguna factura que QuickBooks marcara pagada del %s al %s por este monto, ni dos o tres '
                              'que lo sumen. Mira en QuickBooks qué factura cobró este pago y elígela abajo; si QuickBooks todavía no '
                              'la marcó pagada, en cuanto la app lo sepa esta propuesta se rehace.',
                              fn_banco_dia(v_desde), fn_banco_dia(v_hasta)) end
             -- (ronda de arreglo: un cobro anotado de OTRO monto, abajo; lo
             -- de QuickBooks no se lo salta, pero pide su nota)
             || case when v_otro and not v_ya
                     then case when v_mias is not null
                               then ' Abajo hay también un cobro anotado sin su depósito, de otro monto. Si de verdad fuera este '
                                    || 'dinero, corrígelo desde ahí; si no, registrar lo de QuickBooks pide una nota que diga por qué '
                                    || '(la app la pide mientras ese cobro siga sin su depósito).'
                               else ' Abajo hay un cobro anotado sin su depósito, de otro monto: si de verdad fuera este dinero, '
                                    || 'corrígelo desde ahí.' end
                     else '' end;
  return p_prop
         || jsonb_build_object(
              'motivo', case when v_mias is not null and not v_ya and v_motivo in ('deposito_parcial', 'deposito_sin_factura')
                             then 'deposito_sin_cobro' else v_motivo end,
              'texto', v_frase,
              'pago_qb', jsonb_build_object(
                           'clase', 'pago', 'resultado', v_res, 'desde', v_desde, 'hasta', v_hasta,
                           'facturas', coalesce((select jsonb_agg(jsonb_build_object('id', f->'id', 'num', f->'num',
                                                                                     'proyecto_id', f->'proyecto_id',
                                                                                     'monto', f->'monto', 'pagada_el', f->'qb')
                                                                  order by k)
                                                   from (select u as f, k from jsonb_array_elements(coalesce(v_unas, '[]'::jsonb))
                                                                                with ordinality as t(u, k)
                                                         union all
                                                         select ff, 100 * s + kk
                                                           from jsonb_array_elements(coalesce(v_sumas, '[]'::jsonb))
                                                                with ordinality as t(sj, s)
                                                          cross join lateral jsonb_array_elements(sj->'facturas')
                                                                with ordinality as t2(ff, kk)) w), '[]'::jsonb)))
         || case when v_ops is not null then jsonb_build_object('opciones', v_ops) else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_banco_pago_qb_proponer(public.movimientos_banco, jsonb, jsonb)
  from public, anon, authenticated, service_role;


-- (14-dic-2026, C-F33) QUIÉN PAGA POR UN CLIENTE, en la propuesta de un
-- depósito del banco (lo último que se le hace, en fn_banco_proponer). Dos
-- cosas, y ninguna registra nada:
--   1. SI LO MANDA UN PAGADOR QUE EDGAR YA DIJO (banco_pagadores, vivo: el
--      depósito trae todas sus palabras, enteras), lo de su cliente POR EL
--      MONTO EXACTO va PRIMERO en su bloque: sus facturas por cobrar
--      (fn_banco_cobrar, sin comisión, que suman justo el depósito) delante
--      de las demás facturas, y sus cobros anotados (fn_banco_casar_con con
--      el cobro, o con las líneas de su asiento: varios candidatos) delante
--      de los demás cobros. «Su cliente»: la obra que se dijo y las demás
--      del mismo cliente (proyectos.cliente, como esté hoy). Lo que no es
--      exacto (una parte de una factura, neto de una comisión, un cobro que
--      se corrige) NO se mueve: un pagador conocido no hace cuadrar lo que
--      no cuadra. Lo demás de la lista queda en su orden. La propuesta lo
--      dice («Me dijiste que … paga por …»), con «pagador» (los pagadores
--      que se aplicaron, y si hubo algo exacto suyo) y la marca «pagador»
--      en cada opción movida. El motivo no cambia. Nada casa ni se
--      registra solo por esto: el casado automático sigue siendo solo el
--      cruce exacto con el libro y las reglas fijas (y el que ya hacía,
--      con un pagador o sin él, lo sigue haciendo igual).
--   2. SI NO, y es un depósito sin cobro que cuadra justo con UNA SOLA
--      factura abierta (una opción exacta, sin comisión: pida o no su
--      motivo, que es de registrar el cobro y no de quién paga), el
--      banco nombra a alguien (fn_banco_pagador_de) y no nombra la obra ni
--      el cliente de esa factura (una palabra de 4 letras o más de su
--      nombre, salvo las de cualquier empresa: HOLDINGS, GROUP…), la
--      propuesta lleva «pagador_ofrece»: ¿este pagador es ese cliente?, con
--      lo que hay que llamar para recordarlo (fn_banco_pagador_alta). Su
--      texto no cambia: la pregunta la hace la pantalla.
-- Solo en un depósito de un banco, con el motivo de un depósito.
create or replace function public.fn_banco_pagador_proponer(m public.movimientos_banco, p_prop jsonb, p_ctx jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_txt   text := case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end;
  v_pags  jsonb;
  v_obras text[];
  v_ops   jsonb;
  v_n     int;
  v_cli   text;
  v_nom   text;
  v_pag   text;
  v_ids   bigint[];
  v_f     record;
  v_fact  jsonb;
  c_comunes constant text[] := array['HOLDINGS', 'GROUP', 'SERVICES', 'SERVICE', 'CONSTRUCTION', 'COMPANY', 'ENTERPRISES',
                                     'PROPERTIES', 'PROPERTY', 'INVESTMENTS', 'MANAGEMENT', 'DEVELOPMENT', 'HOMES', 'HOME', 'ELECTRIC',
                                     'ELECTRICAL', 'SOLUTIONS', 'PARTNERS', 'CAPITAL', 'REALTY', 'TRUST', 'FAMILY', 'CORP',
                                     'CORPORATION', 'INCORPORATED', 'LIMITED', 'BUILDERS', 'CONTRACTORS', 'GENERAL'];
begin
  if p_prop is null or m.monto <= 0
     or coalesce(p_ctx->'tipos'->>m.cuenta, fn_banco_tipo_cuenta(m.cuenta)) is distinct from 'banco'
     or coalesce(p_prop->>'motivo', '') not in ('deposito_sin_cobro', 'deposito_parcial', 'deposito_sin_factura', 'deposito_cobro',
                                                 'deposito_cobros', 'deposito_otro_cobro', 'varios_candidatos', 'otro_lado_nombrado')
     -- (14-dic-2026, C-F36: el pago en línea de QuickBooks lo manda
     -- QuickBooks Payments, no quien paga por un cliente: ni se pregunta ni
     -- se ordena por un pagador; lo suyo lo hace fn_banco_pago_qb_proponer)
     or fn_banco_intuit(v_txt) is not distinct from 'pago' then
    return p_prop;
  end if;
  -- 1. Los pagadores que Edgar ya dijo y que este depósito nombra.
  select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'pagador', a.pagador, 'proyecto_id', a.proyecto_id,
                                               'cliente', coalesce(nullif(btrim(p.cliente), ''), nullif(btrim(a.cliente), ''),
                                                                   p.nombre, a.proyecto_id))
                            order by a.creado_el, a.id), '[]'::jsonb)
    into v_pags
    from banco_pagadores a
    left join proyectos p on p.id = a.proyecto_id
   where a.activa
     and not exists (select 1 from regexp_split_to_table(a.pagador, ' ') w(w)
                      where position(' ' || w.w || ' ' in ' ' || v_txt || ' ') = 0);
  -- (lo que debe cada factura abierta —su cuenta por cobrar, s1, y su
  -- retención, s2—: lo trae el contexto del «Casar»; sin él, se lee. Una
  -- opción de facturas es EXACTA si cobra cada factura por lo que debe
  -- entero, sin comisión: «Parte de la factura» cobra el depósito, no la
  -- factura, y no lo es)
  if jsonb_array_length(v_pags) > 0 or p_prop->>'motivo' = 'deposito_sin_cobro' then
    v_fact := case when jsonb_typeof(p_ctx->'facturas') = 'array' then p_ctx->'facturas' else fn_banco_contexto_facturas() end;
  end if;
  if jsonb_array_length(v_pags) > 0 then
    -- (sus obras: la que se dijo y las de su mismo cliente, como está hoy en Proyectos)
    v_obras := array(select x->>'proyecto_id' from jsonb_array_elements(v_pags) x)
               || coalesce((select array_agg(distinct p.id)
                              from proyectos p
                             where nullif(btrim(p.cliente), '') is not null
                               and lower(btrim(p.cliente)) in (select lower(btrim(p2.cliente)) from proyectos p2
                                                                where p2.id in (select x->>'proyecto_id'
                                                                                  from jsonb_array_elements(v_pags) x))),
                           '{}'::text[]);
    with fa as (
      select (x->>'id')::bigint as id, (x->>'s1')::numeric as s1, (x->>'s2')::numeric as s2
        from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x),
    o as (
      select x.o, x.n,
             case when x.o->>'llamar' = 'fn_banco_cobrar' and jsonb_typeof(x.o->'args'->'p_aplicaciones') = 'array' then 'f'
                  when x.o->>'llamar' = 'fn_banco_casar_con'
                       and (x.o->'args'->'p_con' ? 'cobro' or jsonb_typeof(x.o->'args'->'p_con'->'lineas') = 'array') then 'c' end as k
        from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones'
                                       else '[]'::jsonb end) with ordinality as x(o, n)),
    ob as (
      select o.n, o.k,
             -- (las obras que toca: las de sus facturas —o la de un anticipo—, o las del cobro anotado con que casa)
             (select array_agg(distinct z.pid)
                from (select coalesce((select f.proyecto_id from facturas f
                                        where f.id = case when (e->>'factura_id') ~ '^-?[0-9]{1,18}$' then (e->>'factura_id')::bigint end),
                                      e->>'proyecto_id') as pid
                        from jsonb_array_elements(case when o.k = 'f' then o.o->'args'->'p_aplicaciones' else '[]'::jsonb end) e
                       where e ? 'factura_id' or e ? 'proyecto_id'
                      union all
                      select ap.proyecto_id
                        from aplicaciones_cobro ap
                       where o.k = 'c' and (o.o->'args'->'p_con'->>'cobro') ~ '^[0-9a-fA-F-]{36}$'
                         and ap.cobro_id = (o.o->'args'->'p_con'->>'cobro')::uuid
                      union all
                      select ap.proyecto_id
                        from cobros cb
                        join aplicaciones_cobro ap on ap.cobro_id = cb.id
                       where o.k = 'c' and jsonb_typeof(o.o->'args'->'p_con'->'lineas') = 'array'
                         and cb.contabilizado_en in (select (l->>'asiento_id')::uuid
                                                       from jsonb_array_elements(o.o->'args'->'p_con'->'lineas') l
                                                      where (l->>'asiento_id') ~ '^[0-9a-fA-F-]{36}$')) z
               where z.pid is not null) as obras,
             -- (¿por el monto EXACTO? Sin comisión ni «corrige»; las facturas, cada una por lo que debe entero —su
             -- cuenta por cobrar, o su retención—, sumando justo el depósito)
             case when o.k = 'f'
                  then not jsonb_path_exists(o.o->'args'->'p_aplicaciones', '$[*].comision')
                       and not exists (select 1 from jsonb_array_elements(o.o->'args'->'p_aplicaciones') e
                                        where not exists (select 1 from fa
                                                           where fa.id = case when (e->>'factura_id') ~ '^-?[0-9]{1,18}$'
                                                                              then (e->>'factura_id')::bigint end
                                                             and (e->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$'
                                                             and (e->>'monto')::numeric
                                                                 = case when coalesce((e->>'es_retencion')::boolean, false)
                                                                        then fa.s2 else fa.s1 end))
                       and (select sum((e->>'monto')::numeric) from jsonb_array_elements(o.o->'args'->'p_aplicaciones') e
                             where (e->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$') = m.monto
                  when o.k = 'c' then not (o.o->'args'->'p_con' ? 'comision' or o.o->'args'->'p_con' ? 'corrige')
                  else false end as exacta
        from o),
    z as (
      select o.o, o.n, (ob.obras is not null and ob.exacta and ob.obras <@ v_obras) as al,
             min(o.n) over (partition by o.k) as primero
        from o join ob on ob.n = o.n)
    -- (lo suyo exacto, al lugar del primero de su bloque; lo demás, donde estaba)
    select jsonb_agg(case when z.al then z.o || jsonb_build_object('pagador', true) else z.o end
                     order by case when z.al then z.primero else z.n end, (not z.al), z.n),
           count(*) filter (where z.al)
      into v_ops, v_n
      from z;
    select string_agg(distinct '«' || (x->>'pagador') || '»', ' / '), string_agg(distinct x->>'cliente', ' o ')
      into v_nom, v_cli
      from jsonb_array_elements(v_pags) x;
    return p_prop
           || case when coalesce(v_n, 0) > 0 then jsonb_build_object('opciones', v_ops) else '{}'::jsonb end
           || jsonb_build_object(
                'pagador', jsonb_build_object('alias', v_pags, 'exacta', coalesce(v_n, 0) > 0),
                'texto', coalesce(p_prop->>'texto' || ' ', '')
                         || case when coalesce(v_n, 0) > 0
                                 then format('Me dijiste que %s paga por %s: lo suyo por este monto exacto va primero (si es eso, '
                                             'elígelo; nada se registra solo).', v_nom, v_cli)
                                 else format('Me dijiste que %s paga por %s, pero este depósito no cuadra justo con nada suyo por '
                                             'cobrar: míralo bien antes de elegir.', v_nom, v_cli) end);
  end if;
  -- 2. Si no: ¿este pagador es el cliente de la ÚNICA factura que cuadra justo?
  if p_prop->>'motivo' is distinct from 'deposito_sin_cobro' or jsonb_typeof(p_prop->'opciones') is distinct from 'array' then
    return p_prop;
  end if;
  v_pag := fn_banco_pagador_de(m.desc_norm);
  if v_pag is null then
    return p_prop;
  end if;
  select array_agg(distinct (e->>'factura_id')::bigint) into v_ids
    from jsonb_array_elements(p_prop->'opciones') o
    cross join lateral jsonb_array_elements(case when jsonb_typeof(o->'args'->'p_aplicaciones') = 'array'
                                                 then o->'args'->'p_aplicaciones' else '[]'::jsonb end) e
   where o->>'llamar' = 'fn_banco_cobrar' and (e->>'factura_id') ~ '^-?[0-9]{1,18}$'
     and not jsonb_path_exists(o->'args'->'p_aplicaciones', '$[*].comision')
     and (select count(distinct e2->>'factura_id') from jsonb_array_elements(o->'args'->'p_aplicaciones') e2) = 1
     and (select sum((e2->>'monto')::numeric) from jsonb_array_elements(o->'args'->'p_aplicaciones') e2
           where (e2->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$') = m.monto
     -- (por lo que debe entera: no «una parte de»)
     and not exists (select 1 from jsonb_array_elements(o->'args'->'p_aplicaciones') e2
                      where not exists (select 1 from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x
                                         where (x->>'id') = (e2->>'factura_id')
                                           and (e2->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$'
                                           and (e2->>'monto')::numeric
                                               = case when coalesce((e2->>'es_retencion')::boolean, false)
                                                      then (x->>'s2')::numeric else (x->>'s1')::numeric end));
  if coalesce(cardinality(v_ids), 0) <> 1 then
    return p_prop;
  end if;
  select f.id, f.num, f.proyecto_id, p.nombre, nullif(btrim(p.cliente), '') as cliente into v_f
    from facturas f
    join proyectos p on p.id = f.proyecto_id
   where f.id = v_ids[1];
  if not found
     or exists (select 1 from regexp_split_to_table(fn_banco_norm(concat_ws(' ', v_f.nombre, v_f.cliente)), ' ') w(w)
                 where length(w.w) >= 4 and w.w <> all (c_comunes)
                   and position(' ' || w.w || ' ' in ' ' || v_txt || ' ') > 0) then
    return p_prop;
  end if;
  return p_prop || jsonb_build_object('pagador_ofrece', jsonb_build_object(
    'pagador', v_pag, 'proyecto_id', v_f.proyecto_id, 'obra', v_f.nombre, 'cliente', coalesce(v_f.cliente, v_f.nombre),
    'factura_id', v_f.id, 'factura', v_f.num, 'monto', m.monto,
    'llamar', 'fn_banco_pagador_alta',
    'args', jsonb_build_object('p_movimiento', m.id, 'p_proyecto', v_f.proyecto_id, 'p_pagador', v_pag)));
end $$;
revoke execute on function public.fn_banco_pagador_proponer(public.movimientos_banco, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- LA PROPUESTA, con las partidas de la APERTURA delante: si el movimiento
-- puede ser una partida en tránsito de la conciliación de apertura (lo que
-- QuickBooks tenía al 30-sep y el banco trae ahora: fn_banco_apertura_opciones),
-- sus opciones van primero y el motivo es «partida_apertura» (clasificarlo
-- o cobrarlo lo metería dos veces: ya está en el saldo de la apertura); lo
-- demás que se proponía sigue abajo, por si no lo es. Una PARTE posible (un
-- depósito del 30 que el banco trajo en partes) solo se añade al final. Lo
-- que casaría con el libro, un duplicado por decir y el otro lado de una
-- transferencia, primero.
create or replace function public.fn_banco_proponer(m public.movimientos_banco, p_cands jsonb, p_obra jsonb, p_ctx jsonb default null,
                                                    p_otros jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  -- (14-dic-2026, C-F36: lo primero, EL PAGO EN LÍNEA DE QUICKBOOKS en un
  -- depósito de QuickBooks Payments —la factura que QuickBooks marcó
  -- pagada por ese monto, primero—: fn_banco_pago_qb_proponer; lo demás,
  -- el aviso de la apertura y las capas de abajo, encima de eso)
  v_base jsonb := fn_banco_pago_qb_proponer(m, fn_banco_proponer_base(m, p_cands, p_obra, p_ctx, p_otros), p_ctx);
  -- (ronda 4b: y, al salir, EL PRINCIPIO en sus opciones —el patrimonio del
  -- accionista y el depósito que explica una factura piden su motivo—:
  -- fn_banco_opciones_principio; y, lo último, 14-dic-2026, C-F33: QUIÉN
  -- PAGA POR UN CLIENTE en un depósito —lo suyo exacto primero, o la
  -- pregunta—: fn_banco_pagador_proponer)
  v_ap   jsonb;
  v_av   text;
begin
  -- (Ronda 4: la apertura de esta cuenta sin conciliar todavía y un cheque
  -- o un depósito de los primeros días: puede ser de septiembre. Se dice,
  -- y lo que lo clasifica, lo cobra o lo paga pide su motivo.)
  if v_base->>'motivo' is distinct from 'posible_duplicado' then
    v_av := fn_banco_apertura_aviso(m);
    if v_av is not null then
      v_base := v_base || jsonb_build_object(
        'texto', coalesce(v_base->>'texto' || ' ', '') || 'Ojo: ' || v_av,
        'aviso_apertura', v_av,
        -- (ronda 4: también pagar a un proveedor y la cuota de un préstamo,
        -- que ahora lo frenan igual: fn_banco_apertura_freno)
        'opciones', (select jsonb_agg(case when o->>'llamar' in ('fn_banco_clasificar', 'fn_banco_cobrar', 'fn_banco_transferencia',
                                                                 'fn_banco_pagar_proveedor', 'fn_prestamo_cuota')
                                           then fn_banco_opcion_motivo(o) else o end order by n)
                       from jsonb_array_elements(coalesce(v_base->'opciones', '[]'::jsonb)) with ordinality as x(o, n)));
      v_base := jsonb_strip_nulls(v_base);
    end if;
  end if;
  if v_base->>'motivo' in ('posible_duplicado', 'transferencia_otro_lado', 'varios_candidatos')
     or (p_ctx is not null and not coalesce(p_ctx->'aper_cuentas' ? m.cuenta, false)) then
    return fn_banco_pagador_proponer(m, fn_banco_opciones_principio(m, v_base, p_ctx), p_ctx);
  end if;
  v_ap := fn_banco_apertura_opciones(m);
  if v_ap is null then
    return fn_banco_pagador_proponer(m, fn_banco_opciones_principio(m, v_base, p_ctx), p_ctx);
  end if;
  if coalesce((v_ap->>'fuertes')::int, 0) = 0 then
    return fn_banco_pagador_proponer(m, fn_banco_opciones_principio(m, v_base || jsonb_build_object(
      'texto', coalesce(v_base->>'texto', '')
               || case when v_ap ? 'contradice'
                       -- (ronda 4d: lo que el banco dice que es de una cuenta de la
                       -- empresa o de la personal de Edgar)
                       then format(' O la partida en tránsito de la conciliación de apertura del mismo monto, aunque %s: si de verdad '
                                   'es ella, cásalo con ella con su motivo.', v_ap->>'contradice')
                       else ' O una parte de una partida en tránsito de la conciliación de apertura (el banco la trajo en partes): si '
                            'lo es, cásalo con ella con su motivo.' end,
      'opciones', coalesce(v_base->'opciones', '[]'::jsonb) || (v_ap->'opciones')), p_ctx), p_ctx);
  end if;
  return fn_banco_opciones_principio(m, jsonb_strip_nulls(v_base || jsonb_build_object(
    'motivo', 'partida_apertura', 'regla', 'R0 apertura', 'motivo_si_no', v_base->>'motivo',
    'texto', 'Puede ser una partida en tránsito de la conciliación de apertura (lo que QuickBooks tenía al 30-sep y el banco trae '
             'ahora): ya está en el saldo de la apertura. Si lo es, cásalo con ella; clasificarlo o registrar un cobro lo metería '
             'dos veces.' || coalesce(' Si no lo es: ' || (v_base->>'texto'), ''),
    -- (Ronda 4: las opciones de siempre van detrás, y piden su motivo:
    -- fn_banco_clasificar las rechaza sin él —«puede ser una partida en
    -- tránsito»—. Antes iban sin marcar y, pulsadas tal cual, fallaban.)
    'opciones', (v_ap->'opciones')
                || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o) order by n)
                               from jsonb_array_elements(coalesce(v_base->'opciones', '[]'::jsonb)) with ordinality as x(o, n)),
                            '[]'::jsonb))), p_ctx);
end $$;
revoke execute on function public.fn_banco_proponer(public.movimientos_banco, jsonb, jsonb, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- (24-dic-2026, C-F47, C-F49 y C-F50) TRES INTERNAS de lo que un cargo tiene
-- que ver con los gastos de Operaciones (ver «C-F47 A C-F50» en la
-- cabecera). Las reglas de la suma y del nombre viven en c17, que se pega
-- DESPUÉS de este archivo: aquí se las llama por su nombre y solo si están
-- (como el freno del prestamista, C-F28); sin ellas, el banco hace lo de
-- siempre.
--   fn_banco_suma(movimientos, recibo, registrados)  LA SUMA DE VARIOS
--     GASTOS: los cargos cuyo monto suman, al centavo, dos o más gastos
--     sueltos de la misma compra (fn_bandeja_suma). «registrados»: true los
--     cargos ya registrados, false los pendientes, nulo los dos. Sin c17,
--     ninguna fila.
create or replace function public.fn_banco_suma(p_movimientos uuid[], p_recibo bigint, p_registrados boolean)
returns table (movimiento uuid, registrado uuid, partes jsonb, clase text, entera boolean, lejos boolean, otro boolean, entero bigint)
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  -- (C-F47) la regla es de c17, que se pega después: sin ella no hay sumas, como siempre
  if to_regprocedure('public.fn_bandeja_suma(uuid[],bigint,boolean)') is null then
    return;
  end if;
  return query execute 'select * from public.fn_bandeja_suma($1, $2, $3)' using p_movimientos, p_recibo, p_registrados;
end $$;
revoke execute on function public.fn_banco_suma(uuid[], bigint, boolean) from public, anon, authenticated, service_role;

--   fn_banco_dijo_no(movimiento, tabla, id)  ¿DIJO EL DUEÑO QUE SON DOS
--     COMPRAS ese recibo y ese movimiento? (su «no» vivo en
--     puente_en_banco, de c3). Lo que no es un recibo, nunca.
create or replace function public.fn_banco_dijo_no(p_mov uuid, p_origen_tabla text, p_origen_id text)
returns boolean
language sql
stable
set search_path = public, pg_temp
as $$
  select p_origen_tabla = 'recibos' and p_origen_id ~ '^-?[0-9]{1,18}$'
         and exists (select 1 from puente_en_banco n
                      where n.recibo_id = (case when p_origen_id ~ '^-?[0-9]{1,18}$' then p_origen_id::bigint end)
                        and n.movimiento_id = p_mov and n.origen = 'no' and n.suelto_el is null)
$$;
revoke execute on function public.fn_banco_dijo_no(uuid, text, text) from public, anon, authenticated, service_role;

--   fn_banco_recibo_nombra(tabla, id, descripción)  ¿NOMBRA EL BANCO AL
--     COMERCIO de ese recibo? (fn_bandeja_recibo_nombra). Sin c17, o si no
--     es un recibo, sí: casa como siempre.
create or replace function public.fn_banco_recibo_nombra(p_origen_tabla text, p_origen_id text, p_desc_norm text)
returns boolean
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v boolean;
begin
  -- (solo de un recibo; la regla del nombre es de c17, que se pega despues: sin ella, como siempre)
  if p_origen_tabla is distinct from 'recibos' or to_regprocedure('public.fn_bandeja_recibo_nombra(text,text)') is null then
    return true;
  end if;
  execute 'select public.fn_bandeja_recibo_nombra((select rc.proveedor from recibos rc where rc.id::text = $1), $2)' into v using p_origen_id, p_desc_norm;
  return coalesce(v, false);
end $$;
revoke execute on function public.fn_banco_recibo_nombra(text, text, text) from public, anon, authenticated, service_role;

-- LLEGÓ SU TICKET DESPUÉS: un cargo que Edgar clasificó (no había ticket) y
-- cuyo ticket entró después por c3. El gasto está dos veces en el libro
-- (la clasificación y el ticket) y el ticket queda libre, sin su
-- movimiento: antes nada lo decía y la conciliación lo daba por «cargo en
-- circulación». Cada fila: el movimiento casado por clasificación y la
-- línea libre de un recibo en su cuenta, en la ventana del cruce (la
-- fecha de la compra): por el mismo monto, o con OTRO total si el banco
-- nombra el comercio del ticket (el ticket leído sin el tax: linea_monto,
-- lo que dice el ticket; antes solo el mismo monto, y el cargo de 107.00
-- clasificado con su ticket de 100.00 libre dejaba 207.00 en la obra con
-- el control en verde). Salvo lo que Edgar ya dijo que no es
-- (propuesta.descartados). Lo usan el motor (la propuesta
-- «llego_su_ticket»), la conciliación (la partida «posible_duplicado»,
-- que frena confirmar) y el control (en rojo mientras haya).
-- (Ronda 4) Y el ticket REPARTIDO entre obras (la misma foto —la ruta— en
-- dos o más recibos, como R1) cuyas partes suman el cargo: una fila por
-- parte, con «repartido» (los recibos de la foto, en orden: 110,111) y
-- «obras» (cuántas). Antes cada parte salía como un ticket de OTRO total
-- («¿se leyó sin el tax?»), «Es su ticket» se negaba y el único botón,
-- «No es su ticket», dejaba el gasto dos veces. Si un grupo suma el cargo,
-- sus partes ya no salen como «otro total» de ese cargo. Con p_todos,
-- también lo que Edgar dijo que no era (descartado true): la conciliación
-- lo nombra en su explicación.
-- (24-dic-2026, C-F47) Tampoco salen como «otro total» el recibo que, con
-- otros gastos sueltos, suma justo ese cargo (se pregunta por todos juntos:
-- «corrige su total» sería mal consejo) ni los que ese cargo ya lleva
-- (procedencia.recibos_ya_en_libro). Con p_todos —la conciliación— el
-- primero sí sale: ese dinero está dos veces. La regla de la suma se
-- pregunta UNA vez por llamada, con todos los cargos juntos.
-- (2-ene-2027, C-F59) EL MOVIMIENTO QUE YA TIENE SU GASTO UNIDO (una unión
-- viva en puente_en_banco, de c3: el gasto de Operaciones sin foto que se
-- unió al registro de ese cargo, C-F44) NO es «otro total» de otro recibo
-- del mismo comercio: ya se sabe cuál es su gasto, y el recibo que entra es
-- otra compra. Antes, al entrar UN recibo de un comercio quedaban con
-- «llegó su recibo» todos los movimientos registrados a mano de ese comercio
-- en esos días, también el que ya estaba unido, y el control «ningún ticket
-- después de clasificar» (que lleva la misma regla, y cambia igual) salía en
-- rojo sin que el gasto estuviera dos veces. Tampoco para la conciliación
-- (p_todos). El del MISMO monto sí se sigue diciendo: ese puede ser la foto
-- del gasto unido, anotada otra vez. Vale para cargos y para abonos.
-- (Devuelve más columnas que la versión anterior: se quita antes.)
drop function if exists public.fn_banco_tickets_llegados(text[], uuid);
drop function if exists public.fn_banco_tickets_llegados(text[], uuid, boolean);
create or replace function public.fn_banco_tickets_llegados(p_cuentas text[] default null, p_mov uuid default null,
                                                            p_todos boolean default false)
returns table (movimiento_id uuid, cuenta text, fecha date, monto numeric, asiento_id uuid, orden int, recibo text, numero text,
               fdoc date, linea_monto numeric, repartido text, obras int, descartado boolean)
language plpgsql
stable
set search_path = public, pg_temp
as $f$
begin
  -- (Con EXECUTE: se planea con los filtros que de verdad trae. Con los de
  -- «si viene nulo, todo» el planificador creía que había cinco cargos
  -- clasificados y juntaba cada línea de la cuenta con cada cargo: con un
  -- año de banco, más de 3 s en 17.6 en cada «Casar».)
  return query execute $q$
    with cl as materialized (
      -- (los cargos clasificados del alcance, una vez)
      select m.id, m.cuenta, m.fecha, m.monto, m.fecha_transaccion, m.cheque, m.desc_norm, m.propuesta,
             -- (C-F59: ¿ya tiene su gasto unido? La unión vale mientras viva el asiento del registro)
             exists (select 1 from puente_en_banco u
                      where u.asiento_id = m.asiento_id and u.suelto_el is null and u.origen <> 'no') as unido
        from movimientos_banco m
       where m.estado = 'casado' and m.casado_clase = 'clasificado' and m.fecha >= (select fn_puente_corte())
  $q$
  || case when p_cuentas is not null then ' and m.cuenta = any ($1)' else '' end
  || case when p_mov is not null then ' and m.id = $2' else '' end
  || $q$
    ),
    -- (C-F47) LAS SUMAS de los cargos ya registrados, UNA vez para todos (preguntarla por cada pareja pasaba de los 8 segundos)
    sm as materialized (
      select z.movimiento, y.v->>'recibo' as recibo
        from fn_banco_suma(case when $2 is not null then array[$2] end, null, true) z
        cross join lateral jsonb_array_elements(z.partes) y(v)
       where not $3
      union all
      -- (y los que el cargo ya lleva: los que estaban en el libro cuando se registró con ellos. Si uno se rehízo —se corrigió su obra— no es
      -- «otro total»: la siguiente pasada lo vuelve a casar, o lo dice «un movimiento, un casado». Tampoco para
      -- la conciliación: ese dinero no está en el asiento del cargo, así que no puede estar dos veces)
      select m0.id, q.r
        from movimientos_banco m0
        join asientos a0 on a0.id = m0.asiento_id and a0.procedencia ? 'recibos_ya_en_libro'
        cross join lateral jsonb_array_elements_text(a0.procedencia->'recibos_ya_en_libro') q(r)
       where m0.estado = 'casado' and m0.casado_clase = 'clasificado' and ($2 is null or m0.id = $2)
    ),
    lib as materialized (
      -- (con OTRO total: primero las líneas LIBRES de las cuentas de esos
      -- cargos —pocas: casi todo casa con su movimiento—; después, de ellas,
      -- las de un recibo en los días de esos cargos, buscando su asiento
      -- una por una; y al final, los cargos de su cuenta en esos días. Al
      -- revés, el planificador juntaba cada línea de los recibos con cada
      -- cargo clasificado de dos meses antes de saber si estaba libre: con
      -- un año de banco, más de 8 s en cada «Casar» y en cada conciliación
      -- de una tarjeta)
      select l.asiento_id, l.orden, l.cuenta, l.monto
        from asiento_lineas l
       where exists (select 1 from cl)
         and l.cuenta = any ((select array_agg(distinct cl.cuenta) from cl)::text[])
         and not exists (select 1 from banco_casado_lineas bl where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)
    ),
    lr as materialized (
      select l.asiento_id, l.orden, l.cuenta, l.monto, a.origen_id, a.numero, f.fdoc,
             (select r.proveedor from recibos r
               where r.id = (case when a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end)) as proveedor
        from lib l
        cross join lateral (select a.* from asientos a where a.id = l.asiento_id offset 0) a
        cross join lateral (select coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                                                  then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc) f
       where a.origen_tabla = 'recibos' and a.fecha_contable >= (select fn_puente_corte())
         and f.fdoc between (select min(cl.fecha) - 60 from cl) and (select max(cl.fecha) + 3 from cl)
         and a.camino not in ('reverso', 'reverso_automatico') and not a.reversible
         and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino in ('reverso', 'reverso_automatico'))
    ),
    -- (Ronda 4: las partes de un ticket REPARTIDO —la misma foto en dos o
    -- más recibos, con su línea libre—, y los cargos que suman, en los días
    -- de la compra, como R1)
    lg as materialized (
      select l.asiento_id, l.orden, l.cuenta, l.monto, l.origen_id, l.numero, l.fdoc, btrim(rc.ruta) as ruta, rc.id as rid,
             rc.proyecto_id
        from lr l
        join recibos rc on rc.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
       where nullif(btrim(rc.ruta), '') is not null
    ),
    grp as (
      select g.cuenta, g.ruta, sum(g.monto) as total, min(g.fdoc) as f1, max(g.fdoc) as f2,
             string_agg(g.rid::text, ',' order by g.rid) as refs, count(distinct coalesce(g.proyecto_id, ''))::int as obras
        from lg g
       group by g.cuenta, g.ruta
      having count(*) >= 2
    ),
    gm as (
      select m.id, m.cuenta, m.fecha, m.monto, g.ruta, g.refs, g.obras,
             exists (select 1 from lg x where x.cuenta = g.cuenta and x.ruta = g.ruta
                        and coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (x.asiento_id::text || ':' || x.orden)) as descart
        from cl m
        join grp g on g.cuenta = m.cuenta and g.total = m.monto
                  and g.f1 >= (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3
                                    else m.fecha - 7 end)
                  and g.f2 <= m.fecha + 3
    )
    select m.id, m.cuenta, m.fecha, m.monto, l.asiento_id, l.orden, a.origen_id, a.numero, f.fdoc, l.monto, null::text, null::int,
           coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)
      from cl m
      join asiento_lineas l on l.cuenta = m.cuenta and l.monto = m.monto
      join asientos a on a.id = l.asiento_id
      cross join lateral (select coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                                                then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc) f
     where a.origen_tabla = 'recibos' and a.fecha_contable >= (select fn_puente_corte())
       and a.camino not in ('reverso', 'reverso_automatico') and not a.reversible
       and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino in ('reverso', 'reverso_automatico'))
       and not exists (select 1 from banco_casado_lineas bl where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)
       and fn_banco_ventana(m.fecha, m.fecha_transaccion, m.cheque, f.fdoc, l.monto, false, null, null, null) = 'fuerte'
       and ($3 or not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)))
    union all
    select m.id, m.cuenta, m.fecha, m.monto, l.asiento_id, l.orden, l.origen_id, l.numero, l.fdoc, l.monto, null::text, null::int,
           coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)
      from lr l
      join cl m on m.cuenta = l.cuenta and m.fecha between l.fdoc - 3 and l.fdoc + 60
     where m.monto <> l.monto and sign(m.monto) = sign(l.monto)
       and fn_banco_comercio(l.proveedor, m.desc_norm)
       -- (C-F59: el que ya tiene su gasto unido no es «otro total» de otro recibo de ese comercio)
       and not m.unido
       and fn_banco_ventana(m.fecha, m.fecha_transaccion, m.cheque, l.fdoc, m.monto, false, null, null, null) = 'fuerte'
       and ($3 or not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)))
       -- (si un ticket repartido suma ese cargo, sus partes no son «otro total»)
       and not exists (select 1 from gm g where g.id = m.id and ($3 or not g.descart))
       -- (C-F47: ni el que con otros gastos suma justo ese cargo: se pregunta por todos juntos, y «corrige su total» sería mal consejo.
       -- La conciliación —con $3— sí lo sigue viendo: el dinero está dos veces, y no se confirma así)
       and not exists (select 1 from sm where sm.movimiento = m.id and sm.recibo = l.origen_id)
    union all
    select m.id, m.cuenta, m.fecha, m.monto, x.asiento_id, x.orden, x.origen_id, x.numero, x.fdoc, x.monto, m.refs, m.obras, m.descart
      from gm m
      join lg x on x.cuenta = m.cuenta and x.ruta = m.ruta
     where $3 or not m.descart
  $q$
  using p_cuentas, p_mov, coalesce(p_todos, false);
end $f$;
revoke execute on function public.fn_banco_tickets_llegados(text[], uuid, boolean) from public, anon, authenticated, service_role;

-- CASAR UN LADO de una transferencia con la línea que la espera (la del
-- asiento que puso el otro lado). Un asiento para los dos lados lleva UNA
-- fecha, y una línea del libro no puede ir después de su movimiento: si
-- este lado llega con fecha anterior a la del asiento (y los dos meses
-- abiertos), el asiento se rehace con la fecha más temprana (ver
-- fn_banco_transferencia_rehacer). Lo usan el motor y fn_banco_casar_con.
create or replace function public.fn_banco_casar_transferencia(p_mov uuid, p_asiento uuid, p_orden int, p_regla text, p_auto boolean,
                                                               p_motivo text default null)
returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_f     date;
  v_fa    date;
  v_nuevo uuid := p_asiento;
  v_bloq  text;
begin
  select m.fecha into v_f from movimientos_banco m where m.id = p_mov;
  select a.fecha_contable into v_fa from asientos a where a.id = p_asiento;
  v_bloq := fn_banco_transferencia_bloqueo(p_mov, p_asiento);
  if v_bloq is not null then
    raise exception using errcode = 'MX008', message = format('No se casa todavía: %s.', v_bloq);
  end if;
  if v_f < v_fa
     and exists (select 1 from periodos p where p.tipo <> 'anio' and v_f between p.desde and p.hasta and p.estado = 'abierto')
     and exists (select 1 from periodos p where p.tipo <> 'anio' and v_fa between p.desde and p.hasta and p.estado = 'abierto') then
    v_nuevo := fn_banco_transferencia_rehacer(p_asiento, v_f,
                 format('La otra mitad de la transferencia llegó con fecha %s, antes que la del asiento (%s): se rehace con la fecha '
                        'más temprana, para que ningún corte vea el dinero en el banco sin su línea.', v_f, v_fa));
  end if;
  return fn_banco_casar_lineas(p_mov, 'transferencia',
                               (select c.movimiento_id::text from banco_casados c
                                 where c.asiento_id = v_nuevo and c.deshecho_el is null limit 1),
                               v_nuevo, jsonb_build_array(jsonb_build_object('asiento_id', v_nuevo, 'orden', p_orden)),
                               p_regla, p_auto, false, p_motivo);
end $$;
revoke execute on function public.fn_banco_casar_transferencia(uuid, uuid, int, text, boolean, text)
  from public, anon, authenticated, service_role;

-- EL MOTOR: casa lo que casa solo (R-, R1/R2 mutuos, los tickets
-- repartidos, los cobros que suman un depósito, las partidas de la
-- apertura, las transferencias con sus dos lados, las reglas fijas), en
-- rondas hasta que ya no casa nada nuevo (lo que casa una ronda puede
-- dejar sola a otra línea), y propone lo demás.
--   p_cuenta, p_desde  el alcance (nulos: todo lo pendiente); p_mov, uno.
-- Lo mutuo se mira contra TODO lo pendiente de esas cuentas, no solo contra
-- el alcance: un movimiento de otro mes que también podría casar con esa
-- línea la deja sin casar sola.
-- LA VENTANA de cada línea con cada movimiento es fn_banco_ventana (la
-- fecha de la compra, un cheque que tarda, la dirección de una
-- transferencia): casa solo lo 'fuerte', único y mutuo; lo 'débil' (un
-- cheque sin su número en el libro) cuenta como candidato (frena casar
-- otra cosa sola) y se propone. Con un cheque, si alguna línea dice su
-- número, cuentan solo esas.
-- (24-dic-2026) UN RECIBO CASA SOLO SI EL BANCO NOMBRA A SU COMERCIO, o por
-- su número de cheque (C-F50, fn_banco_recibo_nombra): el del mismo monto,
-- la misma tarjeta y los mismos días puede ser de otra tienda, y entonces se
-- pregunta; el cargo de otra tienda tampoco le quita el sitio al que sí la
-- nombra. Y lo que el dueño dijo que son dos compras no casa ni se propone
-- (C-F49, fn_banco_dijo_no). En la pasada general se vuelven a mirar antes
-- los recibos que esperaban por una suma (C-F47, de c3).
-- EL RELOJ: la API de Supabase corta cada llamada a los 8 s y deshace todo
-- lo que hizo; con una bandeja atrasada de meses, casar todo de una vez se
-- pasaba y no casaba nada nunca más. Por eso el motor mira el reloj: lo
-- automático para a los 4 s y las propuestas nuevas a los 5 s, y devuelve
-- lo que hizo con «completo»: false y «siguiente» (volver a llamar: lo
-- casado queda y la llamada siguiente sigue donde esta quedó). Cada
-- llamada hace al menos un casado o una propuesta: siempre avanza. (Las
-- pruebas bajan el tope con el ajuste mx_banco.tope_ms, para ver que en
-- tramos sale lo mismo que de una vez; solo se puede bajar.)
-- LAS PROPUESTAS se hacen solo donde hace falta: lo nuevo (sin propuesta)
-- siempre; lo demás solo si cambió lo que las propuestas miran (su firma,
-- fn_banco_firma) y mientras quede tiempo (hasta 1,5 s): lo que no
-- alcanza conserva la anterior y se rehace al abrir el movimiento
-- (fn_banco_casar) o en la llamada siguiente. Antes cada llamada rehacía
-- la propuesta de TODO lo pendiente aunque nada hubiera cambiado: con la
-- bandeja atrasada, 2 a 5 s por llamada con el candado del casado tomado.
-- Las cuentas y los descriptores se leen una vez, no fila por fila.
create or replace function public.fn_banco_casar_interno(p_cuenta text, p_desde date, p_mov uuid, p_proponer boolean default true)
returns jsonb
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
declare
  v_inicio  timestamptz := clock_timestamp();
  v_tope_ms int := least(4000, coalesce(case when current_setting('mx_banco.tope_ms', true) ~ '^[0-9]{1,7}$'
                                             then current_setting('mx_banco.tope_ms', true)::int end, 4000));
  v_tope_a  interval := make_interval(secs => v_tope_ms / 1000.0);
  v_tope_p  interval := make_interval(secs => v_tope_ms / 1000.0 + 1);
  v_tope_r  interval := make_interval(secs => v_tope_ms * 0.375 / 1000.0);
  v_hechas  int := 0;
  v_corte   date := fn_puente_corte();
  v_cuentas text[];
  v_cuentas_l text[];
  v_tipos   jsonb;
  v_pat_tr  text;
  v_pat_pt  text;
  v_pat_pr  text;
  v_pat_cd  text;
  v_u4      jsonb;
  v_aper    boolean;
  v_fmontos numeric[];
  v_uno     uuid[] := '{}';
  v_lcand   text[] := '{}';
  v_min     date;
  v_max     date;
  v_ronda   int := 0;
  v_hechos  int;
  v_completo boolean := true;
  v_sin_rehacer int := 0;
  v_sin_propuesta int := 0;
  r         record;
  m         movimientos_banco;
  m2        movimientos_banco;
  v_res     jsonb;
  v_clase   text;
  v_n_papel int := 0;
  v_n_cruce int := 0;
  v_n_grupo int := 0;
  v_n_cobros int := 0;
  v_n_aper  int := 0;
  v_n_trans int := 0;
  v_n_regla int := 0;
  v_n_llego int := 0;
  v_cands   jsonb := '{}'::jsonb;
  v_obras   jsonb := '{}'::jsonb;
  v_ctx     jsonb;
  v_mira    jsonb;
  v_otros   jsonb;
  v_prop    jsonb;
  v_antes   int;
  v_firma   jsonb;
  v_fmov    text;
  v_contras jsonb := '{}'::jsonb;
  v_aper_mov jsonb := '{}'::jsonb;
  v_rec     text;
  v_llego   jsonb := '{}'::jsonb;
  v_rep     text;
  v_rep_op  jsonb;
  v_fuerza  boolean;
  v_trf     jsonb;
  v_conc    text;
  -- (18-dic-2026, C-F33 alta) SOLO PROPONER: con un movimiento y el ajuste
  -- de la transacción mx_banco.solo_proponer en '1', el motor no casa nada
  -- (se salta lo rehecho y las rondas) y rehace la propuesta de ese
  -- movimiento solo si cambió su firma. Solo quita: nunca hace más
  v_solo_p  boolean := p_mov is not null and coalesce(current_setting('mx_banco.solo_proponer', true), '') = '1';
begin
  -- Un casado a la vez en todo el banco (ver arriba, los candados).
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  -- Primero, los casados cuyo papel se rehízo (fn_banco_sanar), y las
  -- partidas de la apertura que la tarjeta trajo antes del corte
  -- (fn_banco_apertura_previas: no esperan a que haya algo pendiente).
  if not v_solo_p then
    perform fn_banco_sanar();
  end if;
  if p_mov is null then
    -- (C-F47) los que esperaban por una suma que ya no es (se corrigió o se anuló otro gasto): entran, y casan en esta misma pasada
    perform fn_puente_recibos_suma_mirar();
    v_n_aper := fn_banco_apertura_previas(p_cuenta);
  end if;
  select count(*) into v_antes
    from movimientos_banco x
   where x.estado = 'pendiente' and x.fecha >= v_corte
     and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta) and (p_desde is null or x.fecha >= p_desde);

  <<motor>>
  begin
    exit motor when v_antes = 0;
    -- Todas las cuentas con algo pendiente (una transferencia mira el otro
    -- estado de cuenta), el tipo de cada cuenta propia, y los descriptores
    -- de las transferencias.
    select array_agg(distinct x.cuenta) into v_cuentas
      from movimientos_banco x where x.estado = 'pendiente' and x.fecha >= v_corte;
    -- (Ronda 4d) Lo pendiente que un papel de c3 ya nombra (el cobro o la
    -- devolución que la app registró con su movimiento): solo R- lo casa,
    -- con su papel, y si EL CRITERIO lo frena, se propone. Ninguna otra
    -- regla lo junta con otra cosa: el asiento de ese papel ya tiene su
    -- dinero en el libro (casarlo con un pase lo pondría dos veces). Se
    -- pregunta en cada regla, movimiento por movimiento, por los índices de
    -- movimiento_id de cobros y devoluciones (sacarlo antes de todo lo
    -- pendiente costaba de 2 a 3 ms en cada «Casar» con un año de banco).
    -- Lo que casa con líneas del libro (R1, R2, los grupos, la apertura y
    -- las propuestas) mira solo las cuentas del alcance: una línea de una
    -- cuenta solo casa con un movimiento de esa misma cuenta, y lo mutuo de
    -- una línea se mira contra lo pendiente de SU cuenta (todo, no solo el
    -- alcance). Sin esto, casar una cuenta (o abrir un movimiento) recorría
    -- en cada ronda las líneas libres y lo pendiente de TODAS las cuentas:
    -- con un año de banco, un segundo por llamada aunque la cuenta tuviera
    -- tres movimientos.
    v_cuentas_l := case when p_mov is not null then array(select x.cuenta from movimientos_banco x where x.id = p_mov)
                        when p_cuenta is not null then array[p_cuenta]
                        else v_cuentas end;
    select coalesce(jsonb_object_agg(c.codigo, fn_banco_tipo_cuenta(c.codigo)), '{}'::jsonb) into v_tipos
      from cuentas c
     -- (solo las que pueden serlo, un banco 10xx o una tarjeta dada de alta,
     -- pasan por la función: «case» decide el orden)
     where case when left(c.codigo, 2) = '10' or exists (select 1 from tarjetas t where t.cuenta = c.codigo)
                then fn_banco_es_propia(c.codigo) else false end;
    select d.patron into v_pat_tr from banco_descriptores d where d.clave = 'transferencia';
    select d.patron into v_pat_pt from banco_descriptores d where d.clave = 'pago_tarjeta';
    select d.patron into v_pat_pr from banco_descriptores d where d.clave = 'pago_recibido';
    select d.patron into v_pat_cd from banco_descriptores d where d.clave = 'cheque_devuelto';
    -- Los 4 últimos de cada tarjeta de la empresa, por su cuenta: el pago de
    -- una tarjeta que el banco describe con ellos («PAYMENT TO CARD ENDING
    -- 2013») también dice a qué tarjeta va.
    select coalesce(jsonb_object_agg(x.cuenta, x.u4), '{}'::jsonb) into v_u4
      from (select t.cuenta, jsonb_agg(distinct t.ultimos4) as u4 from tarjetas t where t.ultimos4 ~ '^[0-9]{4}$' group by t.cuenta) x;
    -- ¿Hay partidas de la apertura todavía sin llegar en estas cuentas? (Casi
    -- siempre no: solo octubre y noviembre de 2026.)
    v_aper := exists (select 1 from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                       where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null
                         and pa.resuelta_por_movimiento is null and c.cuenta = any (v_cuentas_l));

    <<rondas>>
    loop
      -- (18-dic-2026, C-F33 alta: solo proponer no casa nada)
      exit rondas when v_solo_p;
      v_ronda := v_ronda + 1;
      v_hechos := 0;

      -- R- · El papel ya nombra al movimiento (un cobro o una devolución
      -- registrados con su movimiento_id).
      for r in
        select distinct on (mm.id) mm.id as mov, x0.clase, x0.ref, x0.asiento,
               (select jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by l.orden)
                  from asiento_lineas l
                 where l.asiento_id = x0.asiento and l.cuenta = mm.cuenta
                   and not exists (select 1 from banco_casado_lineas cl
                                    where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)) as lineas,
               (select coalesce(sum(l.monto), 0)
                  from asiento_lineas l
                 where l.asiento_id = x0.asiento and l.cuenta = mm.cuenta
                   and not exists (select 1 from banco_casado_lineas cl
                                    where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)) as suma,
               mm.monto
          from (select 1 as o, 'cobro'::text as clase, c.id::text as ref, c.contabilizado_en as asiento, c.movimiento_id as mid
                  from cobros c where c.movimiento_id is not null and c.estado = 'vigente' and c.contabilizado_en is not null
                union all
                select 2, 'devolucion', d.id::text, d.contabilizado_en, d.movimiento_id
                  from cobros_devoluciones d where d.movimiento_id is not null and d.contabilizado_en is not null) x0
          join movimientos_banco mm on mm.id::text = x0.mid
         where mm.estado = 'pendiente' and mm.fecha >= v_corte
           and (p_mov is null or mm.id = p_mov) and (p_cuenta is null or mm.cuenta = p_cuenta) and (p_desde is null or mm.fecha >= p_desde)
           and (mm.posible_duplicado_de is null or mm.duplicado = 'no_es_el_mismo')
         order by mm.id, x0.o
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        -- (Ronda 4d) EL CRITERIO, también aquí: el cobro que la app (c3,
        -- fn_cobro_registrar con su movimiento) dice que es este depósito no
        -- casa solo si el banco dice que viene de una cuenta de la empresa o
        -- de la personal de Edgar (solo un depósito que dice transferencia
        -- puede nombrarlas): se propone, con su motivo. Antes casaba solo
        -- («R2 el cobro dice este movimiento») y el pase de Chase quedaba
        -- como el cobro de la factura #1103.
        if r.clase = 'cobro' then
          select * into m from movimientos_banco where id = r.mov;
          if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false) then
            continue when fn_banco_criterio_libro(m, r.asiento, 'cobro')->>'contradice' is not null;
          end if;
        end if;
        if r.lineas is not null and r.suma = r.monto then
          perform fn_banco_casar_lineas(r.mov, r.clase, r.ref, r.asiento, r.lineas,
                                        case r.clase when 'cobro' then 'R2 el cobro dice este movimiento'
                                                     else 'R9 la devolución dice este movimiento' end, true, false);
          v_n_papel := v_n_papel + 1;
          v_hechos := v_hechos + 1;
        end if;
      end loop;

      -- (El reloj, ANTES de cada regla: una consulta que ya empezó no se
      -- corta, y con la bandeja atrasada cada una cuenta.)
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- R1 / R2 · El cruce exacto y MUTUO con una línea del libro, en su
      -- ventana (fn_banco_ventana, 'fuerte').
      for r in
        with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                   and (p_desde is null or f.fecha >= p_desde)) as al,
                             v_tipos->>f.cuenta as tipo
                        from fn_banco_pool(v_cuentas_l) f),
             lin as (select * from fn_banco_lineas_libres(v_cuentas_l, (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 60
                                                                          from pool x))),
             cand as (select p.id as mov, p.fecha, p.al, l.asiento_id, l.orden, l.origen_tabla, l.origen_id, l.tr, l.fdoc,
                             fn_banco_ventana(p.fecha, p.ftx, p.cheque, l.fdoc, l.monto, l.tr, p.tipo, v_tipos->>l.tr_otra, l.texto) as v,
                             coalesce(p.cheque ~ '^[0-9]+$' and ltrim(p.cheque, '0') <> ''
                                      and coalesce(l.texto, '') ~* ('(^|[^0-9])0*' || ltrim(p.cheque, '0') || '([^0-9]|$)'), false) as num
                        from pool p
                        join lin l on l.cuenta = p.cuenta and l.monto = p.monto and l.fdoc between p.fecha - 60 and p.fecha + 10
                       where not (l.origen_tabla = 'cobros'
                                  and exists (select 1 from cobros c
                                               where c.id = (case when l.origen_tabla = 'cobros' then l.origen_id::uuid end)
                                                 and c.movimiento_id is not null and c.movimiento_id <> p.id::text))
                         and not (l.origen_tabla = 'cobros_devoluciones'
                                  and exists (select 1 from cobros_devoluciones d
                                               where d.id = (case when l.origen_tabla = 'cobros_devoluciones' then l.origen_id::uuid end)
                                                 and d.movimiento_id is not null and d.movimiento_id <> p.id::text))
                         and not (l.origen_tabla = 'prestamo_cuotas'
                                  and exists (select 1 from prestamo_cuotas q
                                               where q.id = (case when l.origen_tabla = 'prestamo_cuotas' then l.origen_id::uuid end)
                                                 and q.movimiento_id is not null and q.movimiento_id <> p.id))
                         -- (C-F49: ni lo que Edgar dijo que son dos compras)
                         and not fn_banco_dijo_no(p.id, l.origen_tabla, l.origen_id)
                         -- (lo que Edgar des-casó no vuelve a casar solo: lo elige él)
                         and not exists (select 1 from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id
                                          where bc.movimiento_id = p.id and bc.deshecho_el is not null
                                            and bl.asiento_id = l.asiento_id and bl.orden = l.orden)),
             -- (Ronda 5) Las CUOTAS DE UN MISMO PRÉSTAMO registradas antes
             -- que el banco (una semanal: varias por el mismo monto a 7
             -- días, y la ventana fuerte de cada cargo, de 7 días antes a 3
             -- después, abarca dos): de cada movimiento, su cuota más
             -- cercana en fecha; de cada cuota, su cargo más cercano. Así el
             -- cargo del 19 casa solo con la cuota del 19. Antes ninguno
             -- casaba (dos candidatas cada uno: nm, nl ≠ 1) y la bandeja
             -- ofrecía primero la del 12.
             -- (Ronda 5b) La cercanía es un COSTE: un día de retraso del
             -- banco cuesta 1 (el prestamista cobra el día que toca y el
             -- banco lo postea después) y un día de adelanto 3 (raro: el
             -- vencimiento en fin de semana); un EMPATE (dos cargos a lo
             -- mismo de una cuota, dos cuotas de un cargo: rank, no
             -- row_number) no casa solo —los dos se quedan y nm o nl ≠ 1—; y
             -- a un período o más de la cuota (5 días en una semanal) no
             -- casa solo: es igual de probable que sea la cuota siguiente,
             -- todavía sin registrar. Antes el empate lo decidía el uuid y
             -- el cargo del día 7 casaba con la cuota del 9 y no con la del 2.
             cvq as (select c.*, q.prestamo_id as prestamo,
                            greatest(3, 25 * 12 / p.cuotas_al_anio) as dias,
                            case when c.fdoc <= c.fecha then (c.fecha - c.fdoc) else 3 * (c.fdoc - c.fecha) end as coste
                       from cand c
                       left join prestamo_cuotas q on c.origen_tabla = 'prestamo_cuotas'
                                                  and q.id = (case when c.origen_id ~ '^[0-9a-fA-F-]{36}$' then c.origen_id::uuid end)
                       left join prestamos p on p.id = q.prestamo_id
                      where c.v is not null),
             cv as (select x.* from (select c.*,
                                            rank() over (partition by c.mov, c.prestamo order by c.coste) as rq_m,
                                            rank() over (partition by c.asiento_id, c.orden order by c.coste) as rq_l
                                       from cvq c) x
                     where x.prestamo is null or (x.rq_m = 1 and x.rq_l = 1 and x.fecha - x.fdoc < x.dias)),
             -- (C-F50) UN RECIBO CASA SOLO SI EL BANCO NOMBRA A SU PROVEEDOR (o empieza igual), o si coincide su numero de cheque: del mismo
             -- monto, la misma tarjeta y los mismos dias hay dos compras en dos tiendas. Y el cargo de otra tienda no le quita el sitio al
             -- que si lo nombra (nl cuenta solo los que lo nombran). Si no, se propone y se pregunta
             cv1 as materialized (select c.*, c.num or fn_banco_recibo_nombra(c.origen_tabla, c.origen_id,
                                                         (select mb.desc_norm from movimientos_banco mb where mb.id = c.mov)) as nom from cv c),
             cc as (select c.*, count(*) over (partition by c.mov) as nm, count(*) filter (where c.num) over (partition by c.mov) as nmn,
                           count(*) filter (where c.nom) over (partition by c.asiento_id, c.orden) as nl,
                           count(*) filter (where c.num) over (partition by c.asiento_id, c.orden) as nln
                      from cv1 c)
        select cc.mov, cc.fecha, cc.asiento_id, cc.orden, cc.origen_tabla, cc.origen_id, cc.tr
          from cc
         where cc.al and cc.v = 'fuerte' and cc.nom
           and case when cc.nmn > 0 then cc.num and cc.nmn = 1 else cc.nm = 1 end
           and case when cc.nln > 0 then cc.num and cc.nln = 1 else cc.nl = 1 end
         order by cc.fecha, cc.mov
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        v_clase := fn_banco_clase_de(r.asiento_id);
        -- (ronda 4d: lo que un cobro o una devolución de c3 ya nombra, solo
        -- con su papel: ver arriba)
        continue when v_clase not in ('cobro', 'devolucion')
                      and (exists (select 1 from cobros c where c.movimiento_id = r.mov::text and c.estado = 'vigente')
                           or exists (select 1 from cobros_devoluciones d where d.movimiento_id = r.mov::text));
        -- (Ronda 4c) EL CRITERIO: la línea de una transferencia ya posteada
        -- casa sola solo si este movimiento y el que la posteó no se
        -- contradicen y los dos lo confirman (fn_banco_lados_linea); y un
        -- depósito que nombra una cuenta de la empresa por su número no casa
        -- solo con un cobro (no es el cobro de un cliente). Los dos se
        -- proponen. Antes, con «Desde 1010» pulsado en la reserva, el pase de
        -- Chase a la cuenta personal de Edgar casaba solo con esa línea, y la
        -- distribución quedaba como un pase 1010 → 1030.
        if v_clase = 'transferencia' then
          select * into m from movimientos_banco where id = r.mov;
          continue when not coalesce((fn_banco_lados_linea(m, r.asiento_id)->>'solas')::boolean, false);
        elsif v_clase = 'cobro' then
          -- (solo un depósito que dice transferencia puede nombrar una cuenta:
          -- los demás no se miran; ronda 4d: con EL CRITERIO contra el libro,
          -- también la cuenta personal de Edgar)
          select * into m from movimientos_banco where id = r.mov;
          if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false) then
            continue when fn_banco_criterio_libro(m, r.asiento_id, 'cobro')->>'contradice' is not null;
          end if;
        elsif v_clase = 'cuota_prestamo' then
          -- (Ronda 5b) La cuota registrada antes que el banco casa sola solo
          -- con el cargo de SU prestamista (el descriptor del préstamo, si lo
          -- tiene) y con EL CRITERIO (como lo demás del libro): un cargo de
          -- otro por el mismo monto en su ventana se propone, no casa. Antes
          -- casaba (un tercero contra una deuda no se contradice).
          select * into m from movimientos_banco where id = r.mov;
          continue when exists (select 1 from prestamo_cuotas qq join prestamos pp on pp.id = qq.prestamo_id
                                 where qq.id = (case when r.origen_id ~ '^[0-9a-fA-F-]{36}$' then r.origen_id::uuid end)
                                   and pp.descriptor is not null
                                   and not (btrim(coalesce(m.desc_norm, '') || ' ' || coalesce(fn_banco_norm(m.memo), '')) ~* pp.descriptor));
          continue when not coalesce((fn_banco_criterio_libro(m, r.asiento_id, v_clase)->>'solas')::boolean, false);
        elsif v_clase not in ('recibo', 'devolucion') then
          -- (Ronda 4d) UN ASIENTO ESCRITO A MANO (fn_postear desde el SQL
          -- Editor), la cuota ya registrada, lo que sea que ya estaba en el
          -- libro: casa solo solo si lo que dice el banco del otro lado y lo
          -- que dice el asiento no se contradicen y el banco lo confirma
          -- (fn_banco_criterio_libro). Lo coherente sigue igual: la cuenta
          -- personal de Edgar contra un asiento a 2900/3100/3200/1130, un
          -- tercero contra su cobro, el prestamista contra su deuda. Antes R1
          -- casaba solo cualquier asiento por el cruce exacto: el pase a mano
          -- 1010 → 1030 con el dinero que el banco decía venir de la cuenta
          -- personal de Edgar, el pago a mano de la Gold con el pago a una
          -- tarjeta ····5555 que nadie conocía, y las aportaciones a mano con
          -- el cheque de un cliente y con el pase desde la reserva.
          select * into m from movimientos_banco where id = r.mov;
          continue when not coalesce((fn_banco_criterio_libro(m, r.asiento_id, v_clase)->>'solas')::boolean, false);
        end if;
        if v_clase = 'transferencia' then
          -- (Si casarlo rehace el asiento dentro de una conciliación
          -- confirmada, no casa solo: se propone, con qué reabrir.)
          continue when fn_banco_transferencia_bloqueo(r.mov, r.asiento_id) is not null;
          perform fn_banco_casar_transferencia(r.mov, r.asiento_id, r.orden, 'R3 la otra mitad de la transferencia (en su ventana)',
                                               true);
        else
          perform fn_banco_casar_lineas(
            r.mov, v_clase,
            case when v_clase in ('recibo', 'cobro', 'devolucion', 'cuota_prestamo') then r.origen_id
                 else (select a.numero from asientos a where a.id = r.asiento_id) end,
            r.asiento_id, jsonb_build_array(jsonb_build_object('asiento_id', r.asiento_id, 'orden', r.orden)),
            case v_clase when 'recibo' then 'R1 tarjeta o débito = recibo (mismo monto, en la ventana de la compra)'
                         when 'cobro' then 'R2 depósito = cobro (mismo monto, fecha cercana)'
                         when 'devolucion' then 'R9 devolución = su línea del banco'
                         when 'cuota_prestamo' then 'R8 la cuota ya registrada'
                         else 'R1 cruce exacto con el libro (mismo monto, en su ventana)' end,
            true, false);
        end if;
        v_n_cruce := v_n_cruce + 1;
        v_hechos := v_hechos + 1;
      end loop;

      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- Lo que todavía tiene algo del libro en su ventana (fuerte o débil):
      -- no casa solo por ninguna otra regla (se propone); y las líneas que
      -- son candidatas de algún movimiento (no entran en un grupo).
      -- (Lo de las cuentas del alcance y, de las otras, solo lo que podría
      -- ser la otra mitad de una transferencia de ellas: el mismo dinero con
      -- el signo contrario, a días; R3 mira los dos lados. Lo de las otras
      -- cuentas se busca en la tabla por su monto, con las mismas columnas
      -- que fn_banco_pool: antes se leía TODO lo pendiente de todas las
      -- cuentas, con su expresión regular fila por fila, en cada ronda.)
      with alc as materialized (select f.*, v_tipos->>f.cuenta as tipo from fn_banco_pool(v_cuentas_l) f),
           pool as (select * from alc
                    union all
                    select mo.id, mo.cuenta, mo.fecha, mo.fecha_transaccion, mo.monto, mo.tipo_banco,
                           coalesce(nullif(ltrim(mo.cheque, '0'), ''),
                                    substring(regexp_replace(mo.desc_norm, '(^| )(TO|FROM) (CHK|CK) ', ' ', 'g') from '(?:^| )(?:CHECK|CHK|CHEQUE|CK)(?: NO)? ?#? ?0*([1-9][0-9]{0,9})(?: |$)')),
                           mo.desc_norm,
                           case when mo.memo is null then mo.desc_norm else btrim(mo.desc_norm || ' ' || fn_banco_norm(mo.memo)) end,
                           v_tipos->>mo.cuenta
                      from movimientos_banco mo
                     where mo.estado = 'pendiente' and mo.fecha >= v_corte and mo.cuenta = any (v_cuentas)
                       and not (mo.cuenta = any (v_cuentas_l))
                       and (mo.posible_duplicado_de is null or mo.duplicado = 'no_es_el_mismo')
                       and exists (select 1 from alc q where q.monto = -mo.monto and mo.fecha between q.fecha - 13 and q.fecha + 13)),
           lin as (select * from fn_banco_lineas_libres((select array_agg(distinct x.cuenta) from pool x),
                                                        (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 60 from pool x))),
           cv as (select p.id, l.asiento_id, l.orden
                    from pool p
                    join lin l on l.cuenta = p.cuenta and l.monto = p.monto and l.fdoc between p.fecha - 60 and p.fecha + 10
                   where fn_banco_ventana(p.fecha, p.ftx, p.cheque, l.fdoc, l.monto, l.tr, p.tipo, v_tipos->>l.tr_otra, l.texto)
                         is not null
                     and not fn_banco_dijo_no(p.id, l.origen_tabla, l.origen_id))
      select coalesce(array_agg(distinct cv.id), '{}'), coalesce(array_agg(distinct cv.asiento_id::text || ':' || cv.orden), '{}')
        into v_uno, v_lcand
        from cv;

      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- R1 · Un ticket repartido entre obras: la misma foto en varios
      -- recibos que suman el cargo (y solo esos, y solo ese cargo).
      for r in
        with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                   and (p_desde is null or f.fecha >= p_desde)) as al
                        from fn_banco_pool(v_cuentas_l) f),
             lin as (select * from fn_banco_lineas_libres(v_cuentas_l, (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 7
                                                                        from pool x))),
             grp as (select l.cuenta, btrim(rc.ruta) as ruta,
                            jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by rc.id) as lineas,
                            string_agg(rc.id::text, ',' order by rc.id) as refs, sum(l.monto) as total,
                            min(l.fdoc) as f1, max(l.fdoc) as f2, (array_agg(l.asiento_id order by rc.id))[1] as a1
                       from lin l
                       join recibos rc on l.origen_tabla = 'recibos'
                                      and rc.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
                      where nullif(btrim(rc.ruta), '') is not null
                      group by l.cuenta, btrim(rc.ruta)
                     having count(*) >= 2),
             gc as (select p.id as mov, p.fecha, p.al, g.* from pool p
                      join grp g on g.cuenta = p.cuenta and g.total = p.monto
                                and g.f1 >= (case when p.ftx is not null then least(p.ftx, p.fecha) - 3 else p.fecha - 7 end)
                                and g.f2 <= p.fecha + 3
                     where not exists (select 1 from unnest(v_uno) as u(id) where u.id = p.id)
                       and not exists (select 1 from unnest(string_to_array(g.refs, ',')) as q(id) where fn_banco_dijo_no(p.id, 'recibos', q.id))
                       -- (C-F50: y el banco nombra al proveedor de alguna de sus partes; es la misma foto)
                       and exists (select 1 from unnest(string_to_array(g.refs, ',')) as q(id) where fn_banco_recibo_nombra('recibos', q.id, p.dn))
                       and not exists (select 1 from banco_casados bc
                                        where bc.movimiento_id = p.id and bc.deshecho_el is not null and bc.clase = 'recibo'
                                          and bc.referencia = g.refs)),
             gcc as (select gc.*, count(*) over (partition by gc.mov) as nm, count(*) over (partition by gc.cuenta, gc.ruta) as ng from gc)
        select * from gcc where nm = 1 and ng = 1 and al order by fecha, mov
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        perform fn_banco_casar_lineas(r.mov, 'recibo', r.refs, r.a1, r.lineas,
                                      'R1 tarjeta o débito = ticket repartido entre obras (la misma foto)', true, false);
        v_n_grupo := v_n_grupo + 1;
        v_hechos := v_hechos + 1;
      end loop;

      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- R2 · Un depósito de VARIOS cobros ya registrados (los cheques que
      -- Edgar anotó uno por factura y depositó juntos): dos o tres cobros
      -- vigentes sin movimiento, de esa cuenta, fechados de 7 días antes a 3
      -- después, que suman el depósito al centavo. Solo si la suma es única
      -- (una sola combinación para ese depósito) y mutua (ninguno de esos
      -- cobros entra en la combinación de otro depósito ni casa solo con
      -- otro movimiento). Antes el depósito salía «sin cobro», los mensajes
      -- llevaban a registrar un anticipo y el mismo dinero entraba dos
      -- veces. (El movimiento queda escrito en el primer cobro: c3 deja uno
      -- por movimiento; los demás casan por sus líneas.)
      for r in
        with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                   and (p_desde is null or f.fecha >= p_desde)) as al
                        from fn_banco_pool(v_cuentas_l) f
                       where f.monto > 0 and v_tipos->>f.cuenta = 'banco'),
             cl as (select l.asiento_id, l.orden, l.cuenta, l.monto, l.fdoc, co.id as cobro,
                           row_number() over (order by l.fdoc, l.asiento_id, l.orden) as i
                      from fn_banco_lineas_libres(v_cuentas_l, (select min(x.fecha) - 7 from pool x)) l
                      join cobros co on co.id = (case when l.origen_id ~ '^[0-9a-fA-F-]{36}$' then l.origen_id::uuid end)
                     where l.origen_tabla = 'cobros' and l.monto > 0 and co.estado = 'vigente' and co.movimiento_id is null
                       and not exists (select 1 from unnest(v_lcand) as u(k) where u.k = l.asiento_id::text || ':' || l.orden)),
             dep as (select p.* from pool p where not exists (select 1 from unnest(v_uno) as u(id) where u.id = p.id)
                       and not exists (select 1 from cobros c where c.movimiento_id = p.id::text and c.estado = 'vigente')
                       and not exists (select 1 from cobros_devoluciones d where d.movimiento_id = p.id::text)
                       and not exists (select 1 from banco_casados bc
                                        where bc.movimiento_id = p.id and bc.deshecho_el is not null and bc.clase = 'cobro')),
             combos as (
               select d.id as mov, d.al, d.fecha, array[a.i, b.i] as ii
                 from dep d
                 join cl a on a.cuenta = d.cuenta and a.monto < d.monto and a.fdoc between d.fecha - 7 and d.fecha + 3
                 join cl b on b.cuenta = d.cuenta and b.i > a.i and b.monto = d.monto - a.monto and b.fdoc between d.fecha - 7 and d.fecha + 3
               union all
               select d.id, d.al, d.fecha, array[a.i, b.i, e.i]
                 from dep d
                 join cl a on a.cuenta = d.cuenta and a.monto < d.monto and a.fdoc between d.fecha - 7 and d.fecha + 3
                 join cl b on b.cuenta = d.cuenta and b.i > a.i and a.monto + b.monto < d.monto and b.fdoc between d.fecha - 7 and d.fecha + 3
                 join cl e on e.cuenta = d.cuenta and e.i > b.i and e.monto = d.monto - a.monto - b.monto
                          and e.fdoc between d.fecha - 7 and d.fecha + 3),
             nd as (select c.mov, count(*) as n from combos c group by c.mov),
             nli as (select x.i, count(distinct c.mov) as n from combos c cross join unnest(c.ii) as x(i) group by x.i)
        select c.mov, c.fecha,
               (select jsonb_agg(jsonb_build_object('asiento_id', cl.asiento_id, 'orden', cl.orden) order by cl.i)
                  from cl where cl.i = any (c.ii)) as lineas,
               (select cl.cobro from cl where cl.i = any (c.ii) order by cl.i limit 1) as primero,
               (select cl.asiento_id from cl where cl.i = any (c.ii) order by cl.i limit 1) as a1
          from combos c
          join nd on nd.mov = c.mov and nd.n = 1
         where c.al and not exists (select 1 from unnest(c.ii) as x(i) join nli on nli.i = x.i where nli.n > 1)
         order by c.fecha, c.mov
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        -- (ronda 4c: un depósito que nombra una cuenta de la empresa por su
        -- número no es el cobro de unos clientes: se propone)
        select * into m from movimientos_banco where id = r.mov;
        if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false) then
          continue when fn_banco_otro_lado(m)->>'clase' = 'propia';
        end if;
        perform fn_banco_casar_lineas(r.mov, 'cobro', r.primero::text, r.a1, r.lineas,
                                      'R2 depósito = varios cobros ya registrados que lo suman (únicos, fecha cercana)', true, false);
        v_n_cobros := v_n_cobros + 1;
        v_hechos := v_hechos + 1;
      end loop;

      -- Las partidas en tránsito de la era QuickBooks (la conciliación de
      -- apertura, confirmada), SOLO en el cruce exacto: el cheque por su
      -- número (CHECKNUM, o el de NAME: «CHECK 1043») y su monto; un depósito
      -- en tránsito (sin número) por su monto, en la primera semana después
      -- del corte (lo que tarda en acreditarse un depósito del 30) y solo si
      -- nada más lo explica: ni un cobro sin movimiento ni una factura
      -- abierta por ese monto. Antes eran 60 días a ciegas: el Zelle de un
      -- cliente del 20-oct se tomaba por el depósito del 30-sep que nunca
      -- llegó, su factura se quedaba abierta y la partida perdida desaparecía
      -- de la conciliación. Lo demás (el cheque sin su número, el depósito
      -- que el banco trae en dos, el que llega tarde, un cargo sin número)
      -- lo propone la bandeja (fn_banco_apertura_opciones) y lo decide Edgar.
      -- Solo si el movimiento no tiene nada del libro en su ventana, y solo
      -- una partida que no tiene todavía nada casado.
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      if v_aper then
        if v_fmontos is null then
          -- Lo que explica un depósito: un cobro sin movimiento o lo que
          -- falta por cobrar de una factura (su cuenta por cobrar, su
          -- retención o las dos).
          select coalesce(array_agg(distinct x.m), '{}') into v_fmontos
            from (select c.monto as m from cobros c where c.estado = 'vigente' and c.movimiento_id is null
                  union all
                  select f.s
                    from (select coalesce(sum(l.monto) filter (where l.cuenta = fn_puente_cuenta_de('cxc')), 0) as s1,
                                 coalesce(sum(l.monto) filter (where l.cuenta = fn_puente_cuenta_de('retencion_cxc')), 0) as s2
                            from asiento_lineas l
                            join facturas fa on fa.id = (case when l.partida_id ~ '^-?[0-9]{1,18}$' then l.partida_id::bigint end)
                           where l.partida_tabla = 'facturas'
                             and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
                             and coalesce(fa.estado, 'emitida') <> 'anulada'
                           group by fa.id) q
                   cross join lateral (values (q.s1), (q.s2), (q.s1 + q.s2)) as f(s)
                   where f.s > 0) x;
        end if;
        for r in
          with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                     and (p_desde is null or f.fecha >= p_desde)) as al
                          from fn_banco_pool(v_cuentas_l) f),
               ap as (select pa.id, c.cuenta, pa.monto, nullif(ltrim(pa.cheque, '0'), '') as cheque
                        from conciliacion_partidas pa
                        join conciliaciones c on c.id = pa.conciliacion_id
                       where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null
                         and pa.clase <> 'error' and pa.resuelta_por_movimiento is null and c.cuenta = any (v_cuentas_l)
                         and not exists (select 1 from banco_casados bc
                                          where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = pa.id::text)),
               apc as (select p.id as mov, p.fecha, p.al, ap.id as partida
                         from pool p
                         join ap on ap.cuenta = p.cuenta and ap.monto = p.monto
                        where not exists (select 1 from unnest(v_uno) as u(id) where u.id = p.id)
                          and not exists (select 1 from cobros c where c.movimiento_id = p.id::text and c.estado = 'vigente')
                          and not exists (select 1 from cobros_devoluciones d where d.movimiento_id = p.id::text)
                          and not exists (select 1 from banco_casados bc
                                           where bc.movimiento_id = p.id and bc.deshecho_el is not null and bc.clase = 'apertura'
                                             and bc.referencia = ap.id::text)
                          and ((p.cheque is not null and ap.cheque is not null and p.cheque = ap.cheque)
                               or (p.cheque is null and ap.cheque is null and p.monto > 0 and p.fecha <= v_corte + 7
                                   and not (p.monto = any (v_fmontos))))),
               apcc as (select apc.*, count(*) over (partition by apc.mov) as nm, count(*) over (partition by apc.partida) as np from apc)
          select * from apcc where nm = 1 and np = 1 and al order by fecha, mov
        loop
          if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
             and clock_timestamp() - v_inicio > v_tope_a then
            v_completo := false;
            exit rondas;
          end if;
          -- (Ronda 4d) EL CRITERIO: la partida en tránsito de QuickBooks (el
          -- cheque de un cliente, el cheque a un proveedor) no es el dinero
          -- que el banco dice que viene de (o va a) una cuenta de la empresa o
          -- la personal de Edgar: no casa sola, se propone con su motivo.
          -- Antes, por su monto en la primera semana, el +3,200.00 «FROM CHK
          -- ...7781» de Edgar casaba solo con el depósito del 30-sep, y el
          -- cheque de verdad, al llegar, salía como un depósito nuevo.
          select * into m from movimientos_banco where id = r.mov;
          if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false)
             or (m.monto < 0 and coalesce(m.desc_norm ~* v_pat_pt, false)) then
            continue when fn_banco_criterio_libro(m, null, 'apertura')->>'contradice' is not null;
          end if;
          perform fn_banco_casar_lineas(r.mov, 'apertura', r.partida::text, null, '[]'::jsonb,
                                        'Apertura: la partida en tránsito del 30-sep (la conciliación de apertura)', true, false);
          v_n_aper := v_n_aper + 1;
          v_hechos := v_hechos + 1;
        end loop;
      end if;

      -- R3 · La transferencia con sus DOS lados pendientes: un asiento con
      -- la fecha del primero, origen el lado que sale, y los dos casados con
      -- él. Solo en su DIRECCIÓN y con el descriptor en la descripción del
      -- banco (NAME, no la nota: el MEMO lo escribe quien manda el dinero):
      -- de un banco a una tarjeta, el pago de la tarjeta, si el lado del
      -- banco nombra al emisor (pago_tarjeta) o los 4 últimos de ESA tarjeta,
      -- Y el lado de la tarjeta dice que es un pago (pago_recibido): un abono
      -- de un comercio en la tarjeta (una devolución) no es el pago. Antes
      -- bastaba AUTOPAY o THANK YOU en el banco y cualquier abono en la
      -- tarjeta: la luz de FPL en AUTOPAY casaba sola con una devolución de
      -- Lowe's como el pago de la Amex, y ni la luz ni la devolución llegaban
      -- nunca a resultados. De un banco a otro, la transferencia (XFER o
      -- transferencia). El lado que entra, del día en que sale a 10 días
      -- después (un ACH a otro banco tarda 3 a 5 días hábiles; en una
      -- tarjeta, desde 3 días antes). Una tarjeta que manda dinero a un banco
      -- (un adelanto de efectivo) no se supone nunca.
      -- EL TIEMPO: lo pendiente se lee de su tabla (con sus estadísticas: con
      -- la función de arriba el planificador creía que eran mil filas, y la
      -- parte filtrada una, y juntaba cada una con todas en un Nested Loop:
      -- 4 s por ronda con un año sin resolver, y la API cortaba cada
      -- «Casar»), solo lo que tiene el monto de algo del alcance (un
      -- movimiento, o una cuenta, no mira todo el banco), y los lados se
      -- juntan por su monto (Hash Join); lo que tiene algo del libro en su
      -- ventana se quita con un anti-join, no mirando un arreglo fila por fila.
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      for r in
        with uno as (select distinct u.id from unnest(v_uno) as u(id)),
             alc as (select distinct abs(mb.monto) as x
                       from movimientos_banco mb
                      where mb.estado = 'pendiente' and mb.fecha >= v_corte and mb.cuenta = any (v_cuentas)
                        and (p_mov is null or mb.id = p_mov) and (p_cuenta is null or mb.cuenta = p_cuenta)
                        and (p_desde is null or mb.fecha >= p_desde)),
             pool as materialized (
               select mb.id, mb.cuenta, mb.fecha, mb.monto, mb.tipo_banco, mb.desc_norm as dn, v_tipos->>mb.cuenta as tipo,
                      ((p_mov is null or mb.id = p_mov) and (p_cuenta is null or mb.cuenta = p_cuenta)
                       and (p_desde is null or mb.fecha >= p_desde)) as al
                 from movimientos_banco mb
                where mb.estado = 'pendiente' and mb.fecha >= v_corte and mb.cuenta = any (v_cuentas)
                  and (mb.posible_duplicado_de is null or mb.duplicado = 'no_es_el_mismo')
                  and abs(mb.monto) in (select alc.x from alc)
                  and not exists (select 1 from uno where uno.id = mb.id)
                  and not exists (select 1 from cobros c where c.movimiento_id = mb.id::text and c.estado = 'vigente')
                  and not exists (select 1 from cobros_devoluciones d where d.movimiento_id = mb.id::text)),
             sale as (select * from pool where pool.monto < 0 and pool.tipo = 'banco'),
             entra as (select * from pool where pool.monto > 0 and pool.tipo in ('banco', 'tarjeta')),
             tp as (select a.id as mov1, b.id as mov2, a.cuenta as c1, b.cuenta as c2, a.monto as monto1, b.monto as monto2,
                           least(a.fecha, b.fecha) as f, a.al as al1, b.al as al2
                      from sale a
                      join entra b on b.monto = -a.monto and b.cuenta <> a.cuenta
                                  and b.fecha between a.fecha - (case when b.tipo = 'tarjeta' then 7 else 0 end) and a.fecha + 10
                     where case when b.tipo = 'tarjeta'
                                then (coalesce(a.dn ~* v_pat_pt, false)
                                      or exists (select 1 from jsonb_array_elements_text(v_u4->b.cuenta) as u(u4)
                                                  where a.dn ~ ('(^| )' || u.u4 || '( |$)')))
                                     and coalesce(b.dn ~* v_pat_pr, false)
                                else coalesce(a.tipo_banco, '') = 'XFER' or coalesce(a.dn ~* v_pat_tr, false) end
                       and not exists (select 1 from banco_casados bc
                                        where bc.deshecho_el is not null and bc.clase = 'transferencia'
                                          and ((bc.movimiento_id = a.id and bc.referencia = b.id::text)
                                               or (bc.movimiento_id = b.id and bc.referencia = a.id::text)))
                       -- (ronda 4: si un lado nombra la otra cuenta —«TO CHK
                       -- ...7781»— y ese número es de OTRA cuenta de la empresa,
                       -- no son la misma transferencia. Ronda 4b: ni si es una
                       -- cuenta personal de Edgar dada de alta; y el pago de una
                       -- tarjeta que nombra OTRA tarjeta, tampoco.)
                       -- (Ronda 4c) EL CRITERIO de los dos lados (fn_banco_lados):
                       -- casan solos solo si ninguno contradice al otro —un
                       -- número que no se conoce, una personal, otra cuenta de la
                       -- empresa, alguien sin número— y los dos lo confirman (si
                       -- uno nombra un número, es el de la otra cuenta). Antes un
                       -- número que no se conocía pasaba: el pase de Chase a
                       -- ····7781 casaba solo con el depósito de la reserva que
                       -- decía venir de ····4392, y el pago de Chase a la tarjeta
                       -- personal ····5555 con el pago recibido en la Gold.
                       and coalesce((fn_banco_lados(fn_banco_otro_lado((select x from movimientos_banco x where x.id = a.id)), a.cuenta,
                                                    fn_banco_otro_lado((select x from movimientos_banco x where x.id = b.id)), b.cuenta)
                                     ->>'solas')::boolean, false)),
             tpc as (select tp.*, count(*) over (partition by tp.mov1) as n1, count(*) over (partition by tp.mov2) as n2 from tp)
        select * from tpc where tpc.n1 = 1 and tpc.n2 = 1 and (tpc.al1 or tpc.al2)
         order by tpc.f, tpc.mov1
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        select * into m from movimientos_banco where id = r.mov1;
        select * into m2 from movimientos_banco where id = r.mov2;
        -- (en esta ronda uno de los dos pudo casar ya con otra cosa)
        continue when m.estado <> 'pendiente' or m2.estado <> 'pendiente';
        -- La fecha del asiento, nunca dentro de una conciliación confirmada
        -- de sus cuentas (fn_banco_tr_fecha): el pago de fin de mes de la
        -- Amex (abonado el 30-oct, cobrado el 2-nov) no se mete en el Chase
        -- al 31-oct ya confirmado. Si ni así cabe, no casa solo: se propone.
        v_trf := fn_banco_tr_fecha(m.fecha, m.cuenta, m2.fecha, m2.cuenta, m.monto);
        continue when v_trf ? 'bloqueo';
        v_res := fn_banco_asiento('movimientos_banco', r.mov1::text, (v_trf->>'fecha')::date,
                   format('Transferencia entre cuentas propias: %s → %s (%s)', r.c1, r.c2, coalesce(m.descripcion, m2.descripcion, '')),
                   jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', r.c1, 'monto', r.monto1::text,
                                                                          'memo', left(m.descripcion, 200))),
                                     jsonb_strip_nulls(jsonb_build_object('cuenta', r.c2, 'monto', r.monto2::text,
                                                                          'memo', left(m2.descripcion, 200)))),
                   fn_banco_proc(m, 'fn_banco_casar', 'R3 transferencia (los dos lados)')
                   || jsonb_strip_nulls(jsonb_build_object('otro_lado', fn_banco_proc(m2, 'fn_banco_casar', 'R3')->'movimiento',
                                                           'fecha_nota', v_trf->>'nota', 'fecha_por', v_trf->'por')));
        perform fn_banco_casar_lineas(r.mov1, 'transferencia', r.mov2::text, (v_res->>'id')::uuid,
                                      jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                      'R3 transferencia (los dos lados, mismo dinero, en su dirección)', true, true);
        perform fn_banco_casar_lineas(r.mov2, 'transferencia', r.mov1::text, (v_res->>'id')::uuid,
                                      jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 2)),
                                      'R3 transferencia (los dos lados, mismo dinero, en su dirección)', true, false);
        v_n_trans := v_n_trans + 1;
        v_hechos := v_hechos + 1;
      end loop;

      -- R7 · Las reglas FIJAS: intereses del banco → 4910; cargos del banco o
      -- de la tarjeta → 6130 (las cuentas, de banco_descriptores). Solo con
      -- el tipo, el signo y el descriptor (en NAME) de acuerdo, y sin nada
      -- del libro en su ventana. Un cheque devuelto no es un cargo del banco
      -- aunque diga NSF («DEPOSITED ITEM RETURNED NSF»): es la devolución de
      -- un cobro (R9), salvo su comisión («RETURNED ITEM FEE»).
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      for r in
        with d as (select d.clave, d.patron, d.cuenta from banco_descriptores d
                    where d.clave in ('interes', 'cargo_banco') and d.cuenta is not null and d.patron is not null
                      and fn_puente_cuenta_mal(d.cuenta) is null
                      -- (ronda 4b: nunca solo al patrimonio del accionista)
                      and not fn_banco_es_accionista(d.cuenta))
        select mb.id, d.cuenta as destino, d.clave
          from movimientos_banco mb
          join d on (d.clave = 'interes' and v_tipos->>mb.cuenta = 'banco' and mb.monto > 0 and mb.tipo_banco = 'INT')
                 or (d.clave = 'cargo_banco' and v_tipos->>mb.cuenta is not null and mb.monto < 0 and mb.tipo_banco in ('FEE', 'SRVCHG'))
         where mb.estado = 'pendiente' and mb.fecha >= v_corte and mb.cuenta = any (v_cuentas)
           and (p_mov is null or mb.id = p_mov) and (p_cuenta is null or mb.cuenta = p_cuenta) and (p_desde is null or mb.fecha >= p_desde)
           and (mb.posible_duplicado_de is null or mb.duplicado = 'no_es_el_mismo')
           and mb.desc_norm ~* d.patron
           and not (d.clave = 'cargo_banco' and v_pat_cd is not null and mb.desc_norm ~* v_pat_cd
                    and mb.desc_norm !~ '(^| )(FEE|CHARGE)( |$)')
           and not exists (select 1 from unnest(v_uno) as u(id) where u.id = mb.id)
           -- (Ronda 4: lo que Edgar des-casó no vuelve a casar solo, como en
           -- las demás reglas: antes R7 lo volvía a casar en el acto —otro
           -- asiento, su reverso y otro igual en cada vuelta— y no había
           -- forma de casarlo con otra cosa ni de ignorarlo)
           and not exists (select 1 from banco_casados bc where bc.movimiento_id = mb.id and bc.deshecho_el is not null)
           -- (y cede ante una partida en tránsito de la apertura que es él:
           -- la comisión del wire del 30-sep que QuickBooks ya tiene sale a
           -- la bandeja para casarla con su partida, no otra vez a 6130)
           and case when v_aper then coalesce((fn_banco_apertura_opciones(mb)->>'fuertes')::int, 0) = 0 else true end
         order by mb.fecha, mb.id
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        select * into m from movimientos_banco where id = r.id;
        v_res := fn_banco_asiento('movimientos_banco', m.id::text, m.fecha,
                   format('%s: %s', case r.clave when 'interes' then 'Intereses del banco' else 'Cargo del banco' end,
                          coalesce(m.descripcion, m.memo, '')),
                   jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                          'memo', left(m.descripcion, 200))),
                                     jsonb_strip_nulls(jsonb_build_object('cuenta', r.destino, 'monto', (-m.monto)::text,
                                                                          'memo', left(m.descripcion, 200)))),
                   fn_banco_proc(m, 'fn_banco_casar', 'R7 regla fija ' || r.clave || ' → ' || r.destino));
        perform fn_banco_casar_lineas(m.id, 'regla', r.destino, (v_res->>'id')::uuid,
                                      jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                      'R7 regla fija: ' || case r.clave when 'interes' then 'intereses del banco → ' else 'cargo del banco → ' end
                                      || r.destino || ' (tipo ' || m.tipo_banco || ' y descriptor)', true, true);
        v_n_regla := v_n_regla + 1;
        v_hechos := v_hechos + 1;
      end loop;

      exit when v_hechos = 0 or v_ronda >= 4;
    end loop;

    -- Lo que queda, a la bandeja con su propuesta (si lo automático terminó:
    -- si no, la llamada siguiente las hace).
    exit motor when not (p_proponer and v_completo);
    with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                               and (p_desde is null or f.fecha >= p_desde)) as al,
                         v_tipos->>f.cuenta as tipo
                    from fn_banco_pool(v_cuentas_l) f),
         lin as (select * from fn_banco_lineas_libres(v_cuentas_l, (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 60
                                                                      from pool x where x.al))),
         cand as (select p.id as mov, l.asiento_id, l.orden, l.numero, l.origen_tabla, l.origen_id, l.fdoc, l.tr,
                         fn_banco_ventana(p.fecha, p.ftx, p.cheque, l.fdoc, l.monto, l.tr, p.tipo, v_tipos->>l.tr_otra, l.texto) as v,
                         coalesce(p.cheque ~ '^[0-9]+$' and ltrim(p.cheque, '0') <> ''
                                  and coalesce(l.texto, '') ~* ('(^|[^0-9])0*' || ltrim(p.cheque, '0') || '([^0-9]|$)'), false) as num
                    from pool p
                    join lin l on l.cuenta = p.cuenta and l.monto = p.monto and l.fdoc between p.fecha - 60 and p.fecha + 10
                   where not (l.origen_tabla = 'cobros'
                              and exists (select 1 from cobros c
                                           where c.id = (case when l.origen_tabla = 'cobros' then l.origen_id::uuid end)
                                             and c.movimiento_id is not null and c.movimiento_id <> p.id::text))
                     and not (l.origen_tabla = 'prestamo_cuotas'
                              and exists (select 1 from prestamo_cuotas q
                                           where q.id = (case when l.origen_tabla = 'prestamo_cuotas' then l.origen_id::uuid end)
                                             and q.movimiento_id is not null and q.movimiento_id <> p.id))
                     and not fn_banco_dijo_no(p.id, l.origen_tabla, l.origen_id)),
         -- (cuántos OTROS movimientos pendientes quieren la misma línea, y si
         -- Edgar ya la des-casó de este movimiento, con su motivo: la bandeja
         -- no dice «otro movimiento también podría» cuando no hay otro, y dice
         -- lo que Edgar deshizo)
         -- (ronda 5: de las cuotas de un mismo préstamo, solo la más cercana
         -- de cada movimiento y el movimiento más cercano de cada cuota,
         -- como en el casado solo de arriba)
         cvq as (select cand.*, p.al, p.fecha, q.prestamo_id as prestamo,
                        greatest(3, 25 * 12 / pr.cuotas_al_anio) as dias,
                        case when cand.fdoc <= p.fecha then (p.fecha - cand.fdoc) else 3 * (cand.fdoc - p.fecha) end as coste
                   from cand join pool p on p.id = cand.mov
                   left join prestamo_cuotas q on cand.origen_tabla = 'prestamo_cuotas'
                                              and q.id = (case when cand.origen_id ~ '^[0-9a-fA-F-]{36}$' then cand.origen_id::uuid end)
                   left join prestamos pr on pr.id = q.prestamo_id
                  where cand.v is not null),
         cv as (select x.mov, x.asiento_id, x.orden, x.numero, x.origen_tabla, x.origen_id, x.fdoc, x.tr, x.v, x.num, x.al,
                       count(*) over (partition by x.asiento_id, x.orden) - 1 as otros
                  from (select c.*,
                               rank() over (partition by c.mov, c.prestamo order by c.coste) as rq_m,
                               rank() over (partition by c.asiento_id, c.orden order by c.coste) as rq_l
                          from cvq c) x
                 where x.prestamo is null or (x.rq_m = 1 and x.rq_l = 1 and x.fecha - x.fdoc < x.dias)),
         -- (los TICKETS CON OTRO TOTAL de cada cargo sin nada que case: la
         -- línea libre de un recibo en su cuenta, en la ventana de la compra,
         -- que se le parece —la regla de fn_banco_otro_total, escrita aquí
         -- para todos de una vez— y que no casa con otro movimiento; las
         -- tres que más se le parecen van a su propuesta y a su firma. Las
         -- palabras del comercio de cada ticket se sacan UNA vez («as
         -- materialized»: sin él, el planificador las volvía a sacar en cada
         -- par ticket-cargo), y cada par se compara con números y con un
         -- cruce de listas. Con la función por par, 1.500 cargos con 300
         -- tickets libres tardaban 12 s en cada «Casar»; sacando las palabras
         -- en cada par, 1,5 s aunque no hubiera nada nuevo.)
         -- (los cargos que buscan su ticket, con el primer día en que pudo
         -- ser la compra; y las líneas libres de los recibos en sus cuentas
         -- y en sus días: las de otros meses no se juntan con nada)
         -- (2-ene-2027, C-F59) Y, de cada cargo, si NO PUEDE SER UNA COMPRA CON
         -- TARJETA (fn_banco_no_tarjeta: un Zelle, un ACH o un cheque de la
         -- cuenta del banco; con la columna del cheque tal cual, no la del
         -- pool, que también trae el número leído del texto), y de cada
         -- línea, si su recibo se pagó CON TARJETA (lo dice su asiento:
         -- procedencia.reglas.tarjeta, la tarjeta con que c3 lo contabilizó).
         -- Entre esos dos el parecido de los montos no cuenta; el del nombre
         -- del comercio, sí.
         pc as materialized
               (select p.id, p.cuenta, p.monto, p.fecha, string_to_array(coalesce(p.dn, ''), ' ') as pal,
                       case when p.ftx is not null then least(p.ftx, p.fecha) - 3 else p.fecha - 7 end as desde,
                       fn_banco_no_tarjeta(p.tipo, p.tipo_banco, (select mb.cheque from movimientos_banco mb where mb.id = p.id), p.dn) as nt
                  from pool p
                 where p.al and p.monto < 0 and p.id not in (select cv.mov from cv)),
         lr as materialized
               (select l.asiento_id, l.orden, l.numero, l.origen_id, l.fdoc, l.monto, l.cuenta,
                       coalesce((select array_agg(w.w) from regexp_split_to_table(fn_banco_norm(rc.proveedor), ' ') as w(w)
                                  where length(w.w) >= 4
                                    and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')),
                                '{}'::text[]) as pal,
                       coalesce(jsonb_typeof(l.procedencia->'reglas'->'tarjeta') = 'object', false) as tj
                  from lin l
                  left join recibos rc on rc.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
                 where exists (select 1 from pc)
                   and l.origen_tabla = 'recibos' and l.monto < 0
                   and l.cuenta = any ((select array_agg(distinct pc.cuenta) from pc)::text[])
                   and l.fdoc between (select min(pc.desde) from pc) and (select max(pc.fecha) + 3 from pc)
                   and (l.asiento_id, l.orden) not in (select cv.asiento_id, cv.orden from cv)),
         otr as (select o.mov, o.asiento_id, o.orden, o.numero, o.origen_id, o.fdoc, o.monto
                   from (select p.id as mov, l.asiento_id, l.orden, l.numero, l.origen_id, l.fdoc, l.monto,
                                row_number() over (partition by p.id order by abs(l.monto - p.monto), l.fdoc, l.numero) as n
                           from pc p
                           join lr l on l.cuenta = p.cuenta and l.monto <> p.monto and l.fdoc between p.desde and p.fecha + 3
                          where ((abs(l.monto - p.monto) <= 0.12 * greatest(abs(l.monto), abs(p.monto)) and not (p.nt and l.tj))
                                 or l.pal && p.pal)
                            and not fn_banco_dijo_no(p.id, 'recibos', l.origen_id)) o
                  where o.n <= 3),
         -- (Ronda 4) LOS TICKETS QUE ESPERAN EN LA BANDEJA DE LOS PUENTES (c3):
         -- subidos y leídos, sin asiento todavía (puente_documentos pendiente,
         -- espera o error: sin obra, su regla en borrador, sin los 4 últimos
         -- de la tarjeta…). Son pocos (la bandeja de c3, por su índice de
         -- estado). Los de cada cargo sin nada que case: en la ventana de la
         -- compra, por su monto, o uno del mismo comercio que se le parece (a
         -- 12 % o menos: el de otro total; no solo el comercio o solo el
         -- monto, como con las líneas de su cuenta, porque esta bandeja es
         -- de todas las cuentas), de su tarjeta o sin los 4 últimos de una
         -- tarjeta de OTRA cuenta, y no pagados en efectivo ni a la cuenta
         -- del proveedor (esos no pasan por el banco). Los tres que más se le
         -- parecen van a su propuesta y a su firma, con «bandeja»: un ticket
         -- que entra o sale de esa bandeja la rehace.
         rb as materialized
               (select rx.id, round(rx.total, 2) as total, coalesce(rx.fecha, fn_fecha_miami(rx.creado)) as f, rx.proveedor,
                       nullif(btrim(rx.ultimos4), '') as u4, pd.estado, pd.codigo, left(pd.motivo, 300) as motivo,
                       coalesce((select array_agg(w.w) from regexp_split_to_table(fn_banco_norm(rx.proveedor), ' ') as w(w)
                                  where length(w.w) >= 4
                                    and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')),
                                '{}'::text[]) as pal
                  from puente_documentos pd
                  join recibos rx on rx.id = (case when pd.documento_id ~ '^-?[0-9]{1,18}$' then pd.documento_id::bigint end)
                 where exists (select 1 from pc)
                   and pd.tabla = 'recibos' and pd.estado in ('pendiente', 'espera', 'error')
                   and rx.contabilizado_en is null and rx.estado is distinct from 'anulado'
                   and rx.total is not null and round(rx.total, 2) > 0
                   and coalesce(rx.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')),
         obd as (select o.mov, o.id, o.total, o.f, o.proveedor, o.estado, o.codigo, o.motivo
                   from (select p.id as mov, b.*,
                                row_number() over (partition by p.id order by abs(-b.total - p.monto), b.f, b.id) as n
                           from pc p
                           join rb b on b.f between p.desde and p.fecha + 3
                          where (-b.total = p.monto
                                 or (abs(-b.total - p.monto) <= 0.12 * greatest(b.total, abs(p.monto)) and b.pal && p.pal))
                            and not (b.u4 is not null
                                     and exists (select 1 from tarjetas t where t.ultimos4 = b.u4 and t.cuenta <> p.cuenta)
                                     and not exists (select 1 from tarjetas t where t.ultimos4 = b.u4 and t.cuenta = p.cuenta))) o
                  where o.n <= 3)
    select (select coalesce(jsonb_object_agg(y.mov, y.c), '{}'::jsonb)
              from (select z.mov, jsonb_agg(z.j order by z.o0, z.o1, z.o2, z.o3) as c
                      from (select o.mov, jsonb_build_object('asiento_id', o.asiento_id, 'orden', o.orden, 'recibo', o.origen_id,
                                                             'numero', o.numero, 'fecha', o.fdoc, 'monto', o.monto) as j,
                                   1 as o0, abs(o.monto - p.monto) as o1, o.fdoc as o2, o.numero as o3
                              from otr o join pool p on p.id = o.mov
                            union all
                            -- (ronda 4: los de la bandeja de los puentes, primero)
                            select b.mov, jsonb_strip_nulls(jsonb_build_object('bandeja', true, 'recibo', b.id::text, 'fecha', b.f,
                                                                               'monto', -b.total, 'proveedor', b.proveedor,
                                                                               'estado', b.estado, 'codigo', b.codigo,
                                                                               'motivo', b.motivo)),
                                   0, abs(-b.total - p.monto), b.f, b.id::text
                              from obd b join pool p on p.id = b.mov) z
                     group by z.mov) y),
           (select coalesce(jsonb_object_agg(x.mov, x.c), '{}'::jsonb)
             from (select cand.mov,
                          jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                            'asiento_id', cand.asiento_id, 'numero', cand.numero, 'fecha', cand.fdoc, 'origen_tabla', cand.origen_tabla,
                            'origen_id', cand.origen_id,
                            'debil', case when cand.v = 'debil' then true end, 'tr', case when cand.tr then true end,
                            'otros', case when cand.otros > 0 then cand.otros end,
                            'descasado', (select bc.deshecho_motivo from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id
                                           where bc.movimiento_id = cand.mov and bc.deshecho_el is not null
                                             and bl.asiento_id = cand.asiento_id and bl.orden = cand.orden
                                           order by bc.deshecho_el desc limit 1),
                            'papel', concat_ws(' ', case when cand.tr then 'transferencia'
                                                         else case cand.origen_tabla when 'recibos' then 'recibo' when 'cobros' then 'cobro'
                                                                                     when 'cobros_devoluciones' then 'devolución'
                                                                                     when 'movimientos_banco' then 'movimiento del banco'
                                                                                     when 'prestamo_cuotas' then 'cuota' else 'asiento' end end,
                                                    coalesce(case when cand.origen_tabla = 'recibos' then cand.origen_id end, cand.numero),
                                                    'del ' || cand.fdoc),
                            'lineas', jsonb_build_array(jsonb_build_object('asiento_id', cand.asiento_id, 'orden', cand.orden))))
                            order by cand.num desc, cand.v, cand.fdoc, cand.numero) as c
                     from cv as cand where cand.al group by cand.mov) x)
      into v_otros, v_cands;
    -- (Las obras con visita cada día, todas: fn_banco_obra_de elige la del
    -- día de la compra, o la única de los días antes del banco. Desde 10
    -- días antes: la fecha de la compra que trae la nota.)
    select min(coalesce(x.fecha_transaccion, x.fecha)) - 10, max(x.fecha) into v_min, v_max
      from movimientos_banco x
     where x.estado = 'pendiente' and x.fecha >= v_corte
       and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta) and (p_desde is null or x.fecha >= p_desde);
    if to_regclass('public.eventos') is not null then
      execute 'select coalesce(jsonb_object_agg(x.f::text, x.p), ''{}''::jsonb)
                 from (select e.fecha as f, jsonb_agg(distinct e.proyecto_id order by e.proyecto_id) as p
                         from public.eventos e
                        where e.fecha between $1 and $2 and e.proyecto_id is not null
                          and coalesce(e.estado, '''') <> ''cancelado''
                        group by e.fecha) x'
        into v_obras using v_min, v_max;
    end if;
    -- (El contexto, solo si algo necesita propuesta: al primero que la pide.
    -- Si todo casó solo, no se lee.)
    v_ctx := null;
    v_firma := fn_banco_firma();
    -- Lo PENDIENTE que cada propuesta mira, por movimiento: el otro lado de
    -- una transferencia (lo pendiente de otra cuenta por el mismo dinero con
    -- el signo contrario, a 10 días), y en las cuentas con partidas de la
    -- apertura, lo pendiente de la cuenta (las sumas). Así importar un mes
    -- nuevo no deja viejas todas las propuestas de antes (ver fn_banco_firma).
    -- (Ronda 4: y en lo que parece dinero entre cuentas propias, las
    -- conciliaciones —las que hay, cuándo se confirmó o reabrió la última—:
    -- su propuesta dice qué reabrir si su fecha dejaría una partida, y
    -- reabrirla la cambia.)
    select count(*) || ':' || coalesce(max(greatest(c.creada_el, c.confirmada_el, c.reabierta_el))::text, '') into v_conc
      from conciliaciones c;
    select coalesce(jsonb_object_agg(x.id, x.h), '{}'::jsonb) into v_contras
      from (select a.id, concat_ws(':', md5(string_agg(b.id::text, ',' order by b.id)),
                                   case when a.tr then v_conc end) as h
              from (select a0.*,
                           (coalesce(a0.tipo_banco, '') = 'XFER' or coalesce(a0.desc_norm ~* v_pat_tr, false)
                            or (v_tipos->>a0.cuenta = 'banco' and a0.monto < 0
                                and (coalesce(a0.desc_norm ~* v_pat_pt, false)
                                     or exists (select 1 from jsonb_each(v_u4) e cross join jsonb_array_elements_text(e.value) as u(u4)
                                                 where a0.desc_norm ~ ('(^| )' || u.u4 || '( |$)'))))
                            or (v_tipos->>a0.cuenta = 'tarjeta' and a0.monto > 0 and coalesce(a0.desc_norm ~* v_pat_pr, false))) as tr
                      from movimientos_banco a0
                     where a0.estado = 'pendiente' and a0.fecha >= v_corte
                       and (p_mov is null or a0.id = p_mov) and (p_cuenta is null or a0.cuenta = p_cuenta)
                       and (p_desde is null or a0.fecha >= p_desde)) a
              left join movimientos_banco b on b.estado = 'pendiente' and b.fecha >= v_corte and b.monto = -a.monto
                                           and b.cuenta <> a.cuenta and b.fecha between a.fecha - 10 and a.fecha + 10
             where b.id is not null or a.tr
             group by a.id, a.tr) x;
    if v_aper then
      select coalesce(jsonb_object_agg(x.cuenta, x.h), '{}'::jsonb) into v_aper_mov
        from (select mm.cuenta, count(*) || ':' || max(mm.importado_el)::text as h
                from movimientos_banco mm
               where mm.estado = 'pendiente' and mm.fecha >= v_corte and mm.cuenta = any (v_cuentas_l)
                 and mm.cuenta in (select c.cuenta from conciliaciones c join conciliacion_partidas pa on pa.conciliacion_id = c.id
                                    where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro'
                                      and pa.asiento_id is null and pa.resuelta_por_movimiento is null)
               group by mm.cuenta) x;
    end if;
    select count(*) || ':' || coalesce(max(rc.id), 0) into v_rec from recibos rc where rc.contabilizado_en is not null;
    for m in select * from movimientos_banco x
              where x.estado = 'pendiente' and x.fecha >= v_corte
                and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                and (p_desde is null or x.fecha >= p_desde)
                -- (18-dic-2026, C-F33 alta: en solo proponer, el pedido tampoco
                -- se rehace si su firma sigue al día)
                and ((p_mov is not null and not v_solo_p) or x.propuesta is null
                     or x.propuesta->>'firma' is distinct from
                        fn_banco_firma_mov(v_firma, v_tipos->>x.cuenta, x.monto, coalesce(x.desc_norm ~* v_pat_cd, false),
                                           v_cands->(x.id::text), fn_banco_obra_de(x, v_obras)::text,
                                           v_contras->>(x.id::text), v_aper_mov->>x.cuenta, v_rec, x.propuesta->'mira',
                                           v_otros->(x.id::text))
                     or ((x.propuesta->>'motivo') = 'posible_duplicado')
                        is distinct from (x.posible_duplicado_de is not null and x.duplicado is null))
              order by (x.propuesta is null) desc, x.fecha desc, x.importado_el desc, x.fila desc loop
      v_fuerza := m.propuesta is null or p_mov is not null;
      if v_hechas > 0 and clock_timestamp() - v_inicio > (case when v_fuerza then v_tope_p else v_tope_r end) then
        v_sin_rehacer := v_sin_rehacer + 1;
        if m.propuesta is null then
          v_sin_propuesta := v_sin_propuesta + 1;
        end if;
        continue;
      end if;
      if v_ctx is null then
        v_ctx := fn_banco_contexto(false);
      end if;
      -- (las facturas abiertas, al primer depósito del banco que las mira:
      -- un «Casar» de la tarjeta no las lee)
      if m.monto > 0 and v_tipos->>m.cuenta = 'banco' and not (v_ctx ? 'facturas') then
        v_ctx := v_ctx || jsonb_build_object('facturas', fn_banco_contexto_facturas());
      end if;
      -- (los proveedores que mira: van en la propuesta, y su firma lleva lo
      -- que se les debe a ellos, no la 2010 entera)
      v_mira := fn_banco_prov_mira(m, v_tipos->>m.cuenta, v_ctx);
      v_fmov := fn_banco_firma_mov(v_firma, v_tipos->>m.cuenta, m.monto, coalesce(m.desc_norm ~* v_pat_cd, false),
                                   v_cands->(m.id::text), fn_banco_obra_de(m, v_obras)::text,
                                   v_contras->>(m.id::text), v_aper_mov->>m.cuenta, v_rec, v_mira, v_otros->(m.id::text));
      v_prop := fn_banco_proponer(m, v_cands->(m.id::text), fn_banco_obra_de(m, v_obras), v_ctx,
                                  v_otros->(m.id::text))
                -- (ronda 4d: la marca de la versión que la hizo: v_banco_bandeja
                -- no enseña los botones de una propuesta de otra versión —los
                -- de antes del último pegado, que ya no valen— hasta «Casar»)
                || jsonb_build_object('version', fn_banco_version())
                || jsonb_build_object('firma', v_fmov,
                                      -- (ronda 4: la parte de su firma que no es del movimiento —lo que
                                      -- se cobra, los proveedores y lo que se les debe, los préstamos, los
                                      -- descriptores—: con ella fn_banco_clasificar sabe, sin rehacerla, si
                                      -- la guardada sigue siendo la de hoy)
                                      'firma_g', fn_banco_firma_mov(v_firma, v_tipos->>m.cuenta, m.monto,
                                                                    coalesce(m.desc_norm ~* v_pat_cd, false),
                                                                    null, null, null, null, null, v_mira, null))
                || case when v_mira is not null then jsonb_build_object('mira', v_mira) else '{}'::jsonb end;
      v_hechas := v_hechas + 1;
      if v_prop is distinct from m.propuesta or (v_prop->>'motivo') is distinct from m.estado_motivo then
        perform fn_banco_marca('movimiento:' || m.id);
        update movimientos_banco set propuesta = v_prop, estado_motivo = v_prop->>'motivo' where id = m.id;
        perform fn_banco_marca(null);
      end if;
    end loop;
  end motor;

  -- LLEGÓ SU TICKET: los cargos clasificados cuyo ticket entró después (ver
  -- fn_banco_tickets_llegados). Se dice en su propuesta (la bandeja los
  -- enseña aunque estén casados): cambiar la clasificación por el ticket, o
  -- decir que es otra compra. Y se quita donde ya no aplica.
  if p_proponer and v_completo then
    select coalesce(jsonb_object_agg(t.movimiento_id, t.c), '{}'::jsonb) into v_llego
      from (select t.movimiento_id,
                   jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                               'asiento_id', t.asiento_id, 'orden', t.orden, 'recibo', t.recibo, 'numero', t.numero, 'fecha', t.fdoc,
                               'otro_total', case when t.linea_monto <> t.monto and t.repartido is null then -t.linea_monto end,
                               -- (ronda 4: la parte de un ticket repartido entre obras)
                               'repartido', t.repartido, 'obras', t.obras,
                               'parte', case when t.repartido is not null then -t.linea_monto end))
                             order by (t.linea_monto <> t.monto and t.repartido is null), t.repartido nulls first, t.fdoc, t.numero) as c
              from fn_banco_tickets_llegados(case when p_cuenta is not null then array[p_cuenta] end, p_mov) t
             where p_desde is null or t.fecha >= p_desde
             group by t.movimiento_id) t;
    -- (Los de la lista, por su id; y los que ya decían «llegó su ticket»,
    -- por su cuenta y su fecha, sin repetir los de la lista. Con un «or»
    -- entre los dos, Postgres leía cada movimiento del banco y su propuesta
    -- en cada «Casar»: con un año de banco, de 3 a 4 ms por llamada; así,
    -- con la cuenta pedida, va por su índice. Los mismos movimientos.
    -- Ronda 4, grupo 4.)
    for m in select * from movimientos_banco x
              where x.id in (select k::uuid from jsonb_object_keys(v_llego) k)
             union all
             select * from movimientos_banco x
              where x.fecha >= v_corte
                and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                and (p_desde is null or x.fecha >= p_desde)
                and x.propuesta->>'motivo' = 'llego_su_ticket'
                and not (x.id in (select k::uuid from jsonb_object_keys(v_llego) k)) loop
      if v_llego ? m.id::text then
        -- (Ronda 4: el ticket REPARTIDO entre obras —la misma foto en varios
        -- recibos— cuyas partes suman el cargo se dice como tal, y su botón
        -- «Es su ticket (repartido)» va primero: cambia la clasificación por
        -- todas sus partes. Antes cada parte salía como un ticket de OTRO
        -- total, «Es su ticket» se negaba y el único botón dejaba el gasto
        -- dos veces.)
        select string_agg(g.txt, '; ' order by g.rep), jsonb_agg(g.op order by g.rep) into v_rep, v_rep_op
          from (select t->>'repartido' as rep,
                       format('repartido entre %s (la misma foto: %s, que suman %s)',
                              case when max((t->>'obras')::int) >= 2 then format('%s obras', max((t->>'obras')::int))
                                   else format('%s partes', count(*)) end,
                              string_agg(format('el recibo %s del %s por %s', t->>'recibo', t->>'fecha', t->>'parte'), ' y '
                                         order by t->>'fecha', (t->>'recibo')),
                              -m.monto) as txt,
                       jsonb_build_object(
                         'texto', format('Es su ticket (repartido entre %s): los recibos %s, la misma foto',
                                         case when max((t->>'obras')::int) >= 2 then format('%s obras', max((t->>'obras')::int))
                                              else format('%s partes', count(*)) end,
                                         replace(t->>'repartido', ',', ', ')),
                         'llamar', 'fn_banco_casar_con',
                         'args', jsonb_build_object('p_movimiento', m.id,
                                                    'p_con', jsonb_build_object('lineas', jsonb_agg(
                                                      jsonb_build_object('asiento_id', t->'asiento_id', 'orden', t->'orden')
                                                      order by t->>'fecha', (t->>'recibo'))))) as op
                  from jsonb_array_elements(v_llego->(m.id::text)) t
                 where t ? 'repartido'
                 group by t->>'repartido') g;
        v_prop := jsonb_build_object(
          'motivo', 'llego_su_ticket', 'regla', 'R1', 'version', fn_banco_version(),
          'texto', case when v_rep is not null
                        then format('Llegó su ticket, %s, DESPUÉS de clasificar este cargo: el gasto está dos veces en el libro (lo '
                                    'que clasificaste y el ticket). Si es su ticket, cámbialo: la clasificación se reversa y el cargo '
                                    'casa con sus partes, cada una en su obra. Si es otra compra del mismo monto, dilo con su motivo.',
                                    v_rep)
                        else 'Llegó el ticket de este cargo DESPUÉS de clasificarlo: el gasto está dos veces en el libro (lo que '
                             'clasificaste y el ticket). Si es su ticket, cámbialo: la clasificación se reversa y el cargo casa con el '
                             'ticket. Si es otra compra del mismo monto, dilo con su motivo.' end
                   -- (el de OTRO total: el banco nombra su comercio; no se cambia
                   -- hasta que su total sea el del banco)
                   -- (solo si hay alguno: antes, sin ninguno, la frase salía
                   -- vacía —«con OTRO total:  (el banco dice …)»— también en
                   -- el ticket del mismo monto)
                   || coalesce((select format(' Del mismo comercio, con OTRO total: %s (el banco dice %s): ¿se leyó sin el tax, o '
                                              'mal? Corrige su total en la app (✎) y aquí saldrá para cambiarlo.',
                                              string_agg(format('el recibo %s del %s por %s', t->>'recibo', t->>'fecha',
                                                                t->>'otro_total'), '; '), -m.monto)
                                  from jsonb_array_elements(v_llego->(m.id::text)) t where t ? 'otro_total'
                                having count(*) > 0), ''),
          'tickets', v_llego->(m.id::text),
          'opciones', coalesce(v_rep_op, '[]'::jsonb)
                      || coalesce((select jsonb_agg(jsonb_build_object(
                                'texto', format('Es su ticket: el recibo %s del %s (%s)', t->>'recibo', t->>'fecha', t->>'numero'),
                                'llamar', 'fn_banco_casar_con',
                                'args', jsonb_build_object('p_movimiento', m.id,
                                                           'p_con', jsonb_build_object('lineas', jsonb_build_array(
                                                             jsonb_build_object('asiento_id', t->'asiento_id', 'orden', t->'orden'))))))
                         from jsonb_array_elements(v_llego->(m.id::text)) t
                        where not (t ? 'otro_total') and not (t ? 'repartido')), '[]'::jsonb)
                      -- (con su motivo: la función lo pide, y el botón lo dice
                      -- como las demás opciones que lo piden —pide_motivo y el
                      -- nombre del argumento—; antes, pulsado con sus argumentos
                      -- tal cual, fallaba)
                      || jsonb_build_array(jsonb_build_object('texto', 'No es su ticket: es otra compra (con su motivo)',
                                                              -- (C-F48) los que esta pregunta enseña: si cambian, la tarjeta se lee otra vez
                                                              'vistos', (select jsonb_agg((t->>'asiento_id') || ':' || (t->>'orden') order by t->>'asiento_id', t->>'orden') from jsonb_array_elements(v_llego->(m.id::text)) t),
                                                              'llamar', 'fn_banco_duplicado', 'pide_motivo', true,
                                                              'pide', jsonb_build_array('p_motivo'),
                                                              'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', false))))
          || case when m.propuesta ? 'descartados' then jsonb_build_object('descartados', m.propuesta->'descartados')
                  else '{}'::jsonb end
          -- (y lo que Edgar dijo de la apertura: ronda 4)
          || jsonb_strip_nulls(jsonb_build_object('apertura_no', m.propuesta->'apertura_no',
                                                  'apertura_no_motivo', m.propuesta->'apertura_no_motivo'));
        v_n_llego := v_n_llego + 1;
      else
        v_prop := nullif(jsonb_strip_nulls(jsonb_build_object('descartados', m.propuesta->'descartados',
                                                              'apertura_no', m.propuesta->'apertura_no',
                                                              'apertura_no_motivo', m.propuesta->'apertura_no_motivo')),
                         '{}'::jsonb);
      end if;
      if v_prop is distinct from m.propuesta then
        perform fn_banco_marca('movimiento:' || m.id);
        update movimientos_banco set propuesta = v_prop where id = m.id;
        perform fn_banco_marca(null);
      end if;
    end loop;
  end if;

  if v_antes = 0 then
    return jsonb_strip_nulls(jsonb_build_object('pendientes_antes', 0, 'casados', v_n_aper, 'pendientes', 0, 'por_motivo', '{}'::jsonb,
                                                'por_regla', case when v_n_aper > 0 then jsonb_build_object('apertura', v_n_aper) end,
                                                'propuestas', 0, 'completo', true,
                                                'llego_su_ticket', case when v_n_llego > 0 then v_n_llego end));
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'pendientes_antes', v_antes,
    'casados', v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + 2 * v_n_trans + v_n_regla,
    'por_regla', jsonb_build_object('papel_con_su_movimiento', v_n_papel, 'cruce_exacto', v_n_cruce, 'ticket_repartido', v_n_grupo,
                                    'cobros_sumados', v_n_cobros, 'apertura', v_n_aper, 'transferencias', v_n_trans,
                                    'reglas_fijas', v_n_regla),
    'pendientes', (select count(*) from movimientos_banco x
                    where x.estado = 'pendiente' and x.fecha >= v_corte
                      and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                      and (p_desde is null or x.fecha >= p_desde)),
    'por_motivo', (select coalesce(jsonb_object_agg(y.motivo, y.n), '{}'::jsonb)
                     from (select coalesce(x.estado_motivo, 'sin_motivo') as motivo, count(*) as n
                             from movimientos_banco x
                            where x.estado = 'pendiente' and x.fecha >= v_corte
                              and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                              and (p_desde is null or x.fecha >= p_desde)
                            group by 1) y),
    'llego_su_ticket', case when v_n_llego > 0 then v_n_llego end,
    'propuestas', v_hechas,
    'completo', v_completo and v_sin_propuesta = 0,
    'propuestas_sin_rehacer', case when v_sin_rehacer > 0 then v_sin_rehacer end,
    'siguiente', case when not v_completo or v_sin_propuesta > 0
                      then 'Se acabó el tiempo de esta llamada (la API corta a los 8 s): lo casado queda. Vuelve a llamar a '
                           'fn_banco_casar_todo para seguir donde quedó.' end,
    'ms', round(extract(epoch from clock_timestamp() - v_inicio) * 1000)));
end $$;
revoke execute on function public.fn_banco_casar_interno(text, date, uuid, boolean) from public, anon, authenticated, service_role;

-- El movimiento como lo ve la app tras una acción (lo que devuelven las
-- funciones de la app).
create or replace function public.fn_banco_resumen(p_mov uuid)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
           'movimiento', m.id, 'cuenta', m.cuenta, 'fecha', m.fecha, 'monto', m.monto, 'descripcion', m.descripcion,
           'estado', m.estado, 'motivo', m.estado_motivo, 'clase', m.casado_clase, 'referencia', m.casado_ref,
           'regla', m.casado_regla, 'automatico', m.casado_auto,
           'asiento', (select a.numero from asientos a where a.id = m.asiento_id), 'asiento_id', m.asiento_id,
           'propuesta', m.propuesta))
    from movimientos_banco m where m.id = p_mov
$$;
revoke execute on function public.fn_banco_resumen(uuid) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- fn_banco_casar(movimiento) — casa UNO (lo que casa solo) o deja su
-- propuesta. Lo que conta.js llama al abrir un movimiento de la bandeja.
--   _rpc('fn_banco_casar', { p_movimiento: '…' })
-- fn_banco_casar_todo(cuenta?, desde?) — todo lo pendiente (de una cuenta,
-- desde una fecha). Lo que conta.js llama después de importar, y el botón
-- «Casar lo seguro». Devuelve cuántos casó y por qué regla, y lo que quedó
-- por motivo (los contadores de la bandeja).
--   _rpc('fn_banco_casar_todo', { p_cuenta: '1010', p_desde: '2026-10-01' })
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_casar(p_movimiento uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_res jsonb;
begin
  perform fn_banco_exigir_dueno();
  if not exists (select 1 from movimientos_banco where id = p_movimiento) then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  v_res := fn_banco_casar_interno(null, null, p_movimiento, true);
  return fn_banco_resumen(p_movimiento) || jsonb_build_object('casar', v_res);
end $$;
revoke execute on function public.fn_banco_casar(uuid) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_casar(uuid) to authenticated;

create or replace function public.fn_banco_casar_todo(p_cuenta text default null, p_desde date default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_c text := fn_banco_cuenta_resolver(p_cuenta);
begin
  perform fn_banco_exigir_dueno();
  -- (La cuenta como la dice Edgar: la del plan o su código corto, '2013',
  -- como la acepta el importador.)
  if p_cuenta is not null and fn_banco_tipo_cuenta(v_c) is null then
    raise exception using errcode = 'MX004', message = format('%s no es una cuenta de banco ni una tarjeta de la empresa.', p_cuenta);
  end if;
  return fn_banco_casar_interno(v_c, p_desde, null, true);
end $$;
revoke execute on function public.fn_banco_casar_todo(text, date) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_casar_todo(text, date) to authenticated;
-- =====================================================================
-- 5 · LO QUE RESUELVE EDGAR (la bandeja del banco): cada función toma el
--     candado del casado y la fila del movimiento, mira que siga
--     pendiente, y deja su casado con su regla («Edgar eligió»), quién y
--     cuándo. Todas SECURITY DEFINER (escriben lo que la API no escribe y
--     postean por la puerta interna de c2), con es_dueno() por dentro, y
--     en el reparto de c2 (c_fn_app_fases) y sus huellas.
-- =====================================================================

-- Toma el movimiento para resolverlo: el candado del casado, su fila, y
-- que se pueda (pendiente, desde el corte, sin un «posible duplicado» por
-- decir).
create or replace function public.fn_banco_tomar(p_movimiento uuid, p_duplicado boolean default false)
returns public.movimientos_banco
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m movimientos_banco;
begin
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  select * into m from movimientos_banco where id = p_movimiento for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  if m.estado <> 'pendiente' then
    raise exception using errcode = 'MX008',
      message = format('El movimiento del %s por %s (%s) ya está %s%s: si estaba mal, primero se des-casa (fn_banco_descasar, con '
                       'su motivo).', m.fecha, m.monto, coalesce(m.descripcion, ''), m.estado,
                       coalesce(' (' || m.casado_regla || ')', coalesce(' (' || m.estado_motivo || ')', '')));
  end if;
  if m.fecha < fn_puente_corte() then
    raise exception using errcode = 'MX002',
      message = format('El movimiento del %s es de antes del corte (%s): está en QuickBooks.', m.fecha, fn_puente_corte());
  end if;
  if not p_duplicado and m.posible_duplicado_de is not null and m.duplicado is null then
    raise exception using errcode = 'MX008',
      message = 'Ese movimiento puede ser el mismo que otro que ya entró (por Plaid o por archivo): primero di si lo es '
                '(fn_banco_duplicado).';
  end if;
  return m;
end $$;
revoke execute on function public.fn_banco_tomar(uuid, boolean) from public, anon, authenticated, service_role;

-- Las líneas libres de un asiento en la cuenta del movimiento.
create or replace function public.fn_banco_lineas_de(p_asiento uuid, p_cuenta text)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by l.orden)
    from asiento_lineas l
   where l.asiento_id = p_asiento and l.cuenta = p_cuenta
     and not exists (select 1 from banco_casado_lineas cl where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)
$$;
revoke execute on function public.fn_banco_lineas_de(uuid, text) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- fn_banco_casar_con(movimiento, con, motivo) — «Confirmar cruce»: Edgar
-- elige con qué casa (lo que la propuesta enseña, o lo que él sabe):
--   {"lineas": [{"asiento_id": "…", "orden": 2}, …]}  esas líneas del libro
--                              (varias: los cobros que suman un depósito)
--   {"lineas": [{"recibo": 101}, {"recibo": 102}]}  (C-F47) sobre un cargo ya
--                              CLASIFICADO: los recibos que lo suman, por su
--                              número; el registro se reversa, los que
--                              esperaban entran por su puente y el cargo casa
--                              con todos. Si uno no puede entrar, nada cambia
--   {"asiento": "…"}           las líneas libres de ese asiento en la cuenta
--   {"recibo": 123}            el asiento vivo de ese recibo
--   {"cobro": "…"}             el de ese cobro (y escribe su movimiento_id)
--   {"partida_apertura": "…"}  una partida en tránsito de la apertura
--   {"movimiento": "…"}        el otro lado de una transferencia (los dos
--                              pendientes): un asiento, los dos casados
-- Las líneas suman el movimiento al centavo y son de su cuenta. No mira la
-- ventana del cruce: lo decide Edgar (queda dicho en la regla). El otro
-- lado de una transferencia ya posteada casa con ESE asiento (si llegó con
-- fecha anterior a la del asiento, el asiento se rehace con ella).
-- LLEGÓ SU TICKET: con un cargo ya CLASIFICADO (fn_banco_clasificar) y su
-- ticket (el recibo, sus líneas o su asiento), cambia la clasificación por
-- el ticket: la reversa (con su motivo) y casa el cargo con el ticket. El
-- gasto queda una vez. Dentro de una conciliación confirmada, solo si la
-- deja diciendo lo mismo (ronda 4: el ticket que llega con el mes ya
-- cerrado); si la cambiaría, se reabre antes.
-- ---------------------------------------------------------------------
-- (El cambio de una clasificación por su ticket, interno: lo llaman
-- fn_banco_casar_con y fn_banco_duplicado.)
create or replace function public.fn_banco_cambiar_por_ticket(p_mov uuid, p_con jsonb, p_motivo text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  v_conc  conciliaciones;
  v_ases  uuid;
  v_lin   jsonb;
  v_rec   text;
  v_mal   text;
  v_res   jsonb;
  v_r     bigint;
  v_uno   jsonb;
  v_todas jsonb := '[]'::jsonb;
begin
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  select * into m from movimientos_banco where id = p_mov for update;
  if not found or m.estado <> 'casado' or m.casado_clase is distinct from 'clasificado' then
    raise exception using errcode = 'MX008', message = 'Solo un cargo ya clasificado cambia su clasificación por su ticket.';
  end if;
  -- (Ronda 4: dentro de una conciliación confirmada ya no se pide reabrirla
  -- de entrada: se mira al final, ver abajo.)
  if p_con ? 'lineas' then
    v_lin := p_con->'lineas';
    if jsonb_typeof(v_lin) is distinct from 'array' or jsonb_array_length(v_lin) = 0 then
      raise exception using errcode = '22023', message = 'lineas es una lista de {asiento_id, orden}.';
    end if;
    -- (C-F47) LOS RECIBOS QUE LO SUMAN, POR SU NÚMERO ({"recibo": N} en vez de la línea): los que esperan porque este registro existe
    -- (en_suma) entran ahora por su puente, en cuanto el registro se reversa. Todo o nada: el que no pueda entrar lo dice
    if v_lin->0 ? 'recibo' then
      if exists (select 1 from jsonb_array_elements(v_lin) y where coalesce(y->>'recibo', '') !~ '^-?[0-9]{1,18}$') then
        raise exception using errcode = '22023', message = 'lineas es una lista de {asiento_id, orden}, o de {recibo}.';
      end if;
      if not exists (select 1 from fn_banco_suma(array[m.id], null, true) z
                      where (select array_agg((y->>'recibo')::bigint order by (y->>'recibo')::bigint) from jsonb_array_elements(z.partes) y)
                            = (select array_agg((y->>'recibo')::bigint order by (y->>'recibo')::bigint) from jsonb_array_elements(v_lin) y)) then
        raise exception using errcode = 'MX008',
          message = 'Esos gastos de Operaciones ya no suman este cargo (cambió alguno, o ya está con otro cargo). Míralo otra vez.';
      end if;
      v_res := fn_banco_descasar_interno(m.id, coalesce(fn_banco_limpio(p_motivo) || ' · ', '')
                 || 'Llegaron los recibos que suman el cargo: la clasificación se reversa y el cargo casa con ellos.');
      -- (el dueño ya dijo de qué cargo son: otro cargo del mismo monto, también registrado a mano, no los para aquí —se paraban uno al
      -- otro, y los dos «Sí» se negaban—. La pregunta de ese otro se queda sin gastos, porque ya tienen el suyo)
      perform set_config('mx_puente.suma_ya', 'si', true);
      for v_r in select (y->>'recibo')::bigint from jsonb_array_elements(v_lin) y order by 1 loop
        perform 1 from recibos where id = v_r for update;
        if (select r.contabilizado_en from recibos r where r.id = v_r) is null then
          perform fn_puente_recibo(v_r, 'banco');
        end if;
        v_uno := fn_banco_lineas_de((select r.contabilizado_en from recibos r where r.id = v_r), m.cuenta);
        if v_uno is null then
          raise exception using errcode = 'MX008',
            message = format('El gasto %s todavía no puede entrar al libro. %s', v_r,
                             coalesce((select d.motivo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = v_r::text), ''));
        end if;
        v_todas := v_todas || v_uno;
      end loop;
      perform set_config('mx_puente.suma_ya', '', true);
      v_lin := v_todas;
    end if;
    v_ases := (v_lin->0->>'asiento_id')::uuid;
  elsif p_con ? 'asiento' then
    v_ases := (p_con->>'asiento')::uuid;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  else
    select r.contabilizado_en into v_ases from recibos r
     where r.id = (case when p_con->>'recibo' ~ '^-?[0-9]{1,18}$' then (p_con->>'recibo')::bigint end);
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  end if;
  select string_agg(format('%s/%s', x.asiento_id, x.orden), ', ') into v_mal
    from jsonb_to_recordset(coalesce(v_lin, '[]'::jsonb)) as x(asiento_id uuid, orden int)
    left join asientos a on a.id = x.asiento_id
   where a.origen_tabla is distinct from 'recibos';
  if v_lin is null or v_mal is not null then
    raise exception using errcode = 'MX008',
      message = 'Una clasificación solo la sustituye su ticket (un recibo de la app ya en el libro, con su línea libre en esta cuenta).';
  end if;
  -- (Ronda 4: el ticket repartido entre obras trae las líneas de varios
  -- recibos —la misma foto—: el casado los nombra todos, como R1: 110,111)
  select string_agg(x.oid, ',' order by x.n, x.oid) into v_rec
    from (select distinct a.origen_id as oid, case when a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end as n
            from jsonb_to_recordset(v_lin) as y(asiento_id uuid, orden int)
            join asientos a on a.id = y.asiento_id) x;
  if v_res is null then
    v_res := fn_banco_descasar_interno(m.id,
               coalesce(fn_banco_limpio(p_motivo) || ' · ', '')
               || format('Llegó su ticket (%s %s): la clasificación se reversa y el cargo casa con el ticket.',
                         case when v_rec like '%,%' then 'repartido entre obras, los recibos' else 'recibo' end, v_rec));
  end if;
  perform fn_banco_casar_lineas(m.id, 'recibo', v_rec, v_ases, v_lin,
                                'R1 llegó su ticket: sustituye la clasificación (Edgar lo confirmó)', false, false, p_motivo);
  -- (Ronda 4) DENTRO DE UNA CONCILIACIÓN CONFIRMADA: hecho el cambio, cada
  -- confirmada de la cuenta que lo tiene (su corte, el día del cargo o
  -- después) tiene que seguir diciendo lo mismo: sus partidas y su saldo en
  -- libros, como la revisión (fn_banco_verificar). Con el mes del corte
  -- cerrado (el ticket que llega en noviembre del cargo del 30-oct), la
  -- clasificación se reversa el 1-nov y el ticket entra el 1-nov: al corte
  -- el cargo casaba con la clasificación (fn_conciliacion_items, el casado
  -- que valía al corte) y octubre no cambia. Antes se pedía reabrirla
  -- siempre, y rehecha salía la clasificación como «cargo en circulación».
  -- Si la cambiaría, no se hace nada (la excepción lo deshace todo) y se
  -- pide reabrirla, como antes.
  for v_conc in select * from conciliaciones cc
                 where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.tipo = 'normal' and cc.fecha_corte >= m.fecha
                 order by cc.fecha_corte loop
    if fn_banco_saldo_libros(v_conc.cuenta, v_conc.fecha_corte) <> v_conc.saldo_libros
       or exists (with hoy as (select i.lado, i.asiento_id, i.orden, i.movimiento_id, i.apertura_partida_id, i.monto
                                 from fn_conciliacion_items(v_conc.cuenta, v_conc.fecha_corte, false) i),
                       antes as (select p.lado, p.asiento_id, p.orden, p.movimiento_id, p.apertura_partida_id, p.monto
                                   from conciliacion_partidas p where p.conciliacion_id = v_conc.id)
                  (select * from hoy except all select * from antes)
                  union all
                  (select * from antes except all select * from hoy)) then
      raise exception using errcode = 'MX008',
        message = format('La conciliación de %s al %s está confirmada con este cargo y el cambio la cambiaría: reábrela antes '
                         '(fn_conciliacion_reabrir, con su motivo), cambia la clasificación por el ticket y vuelve a conciliar.',
                         v_conc.cuenta, v_conc.fecha_corte);
    end if;
  end loop;
  return fn_banco_resumen(p_mov) || jsonb_strip_nulls(jsonb_build_object('reverso', v_res->>'reverso',
                                                                         'deshecho', 'clasificado'));
end $$;
revoke execute on function public.fn_banco_cambiar_por_ticket(uuid, jsonb, text) from public, anon, authenticated, service_role;

-- (23-dic-2026, C-F44) EL GASTO DE OPERACIONES SIN FOTO Y EL CARGO QUE YA
-- ESTABA REGISTRADO: unirlos, separarlos, o dejar dicho que no son la misma
-- compra, SIN tocar el asiento del cargo (ver «C-F44» en la cabecera).
-- Interna: la llama fn_banco_casar_con con {"recibo": N} y UNA de «une»,
-- «separa», «no» o «quita_no». Toma el candado «casar», el movimiento, el
-- recibo y los candados de su puente (el orden de siempre), y lo que se
-- escribe lo escriben las internas de c3 (puente_en_banco), que lo
-- comprueban todo otra vez.
create or replace function public.fn_banco_unir_gasto(p_mov uuid, p_con jsonb, p_motivo text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  a        asientos;
  v_rid    bigint;
  v_op     text;
  v_modo   text;
  v_motivo text := fn_banco_limpio(p_motivo);
  v_quien  uuid := auth.uid();
  v_res    jsonb;
  v_fila   uuid;
  v_no     uuid;
  v_est    text;
  v_cod    text;
  v_antes  uuid;
  v_prop   uuid;
  v_desc   jsonb;
  v_hay    boolean;
  v_n      int := 0;
  v_viva   boolean;
  v_gt     numeric;
  v_gf     date;
  v_gm     text;
  v_gd     boolean;
  v_gu     text;
  v_tipo   text;
  v_corte  date;
  c_ya_no  constant text := 'Ese cargo ya no está registrado como estaba: míralo otra vez.';
begin
  if p_con is null or jsonb_typeof(p_con) <> 'object' or not p_con ? 'recibo'
     or (select count(*) from jsonb_object_keys(p_con) k where k in ('une', 'separa', 'no', 'quita_no')) <> 1 then
    raise exception using errcode = '22023',
      message = 'Di qué gasto de Operaciones (recibo) y UNA cosa: «une», «separa», «no» o «quita_no».';
  end if;
  select k into v_op from jsonb_object_keys(p_con) k where k in ('une', 'separa', 'no', 'quita_no');
  if coalesce(p_con->>'recibo', '') !~ '^-?[0-9]{1,18}$' then
    raise exception using errcode = '22023', message = 'Di qué gasto de Operaciones (recibo): su número.';
  end if;
  v_rid := (p_con->>'recibo')::bigint;
  if v_op = 'une' then
    v_modo := case when p_con->'une' = 'true'::jsonb then 'toque'
                   when jsonb_typeof(p_con->'une') = 'string' then p_con->>'une' end;
    if v_modo is null or v_modo not in ('solo', 'toque') then
      raise exception using errcode = '22023', message = '«une» es "solo" (la rutina) o "toque" (el dueño).';
    end if;
  elsif p_con->v_op is distinct from 'true'::jsonb then
    raise exception using errcode = '22023', message = format('«%s» va con true.', v_op);
  end if;
  if v_op in ('separa', 'no') and coalesce(length(v_motivo), 0) < 3 then
    raise exception using errcode = '22023', message = 'Di por qué no son la misma compra (motivo): queda escrito.';
  end if;
  if fn_puente_version() < 2026122301 or to_regclass('public.puente_en_banco') is null
     or to_regprocedure('public.fn_puente_en_banco_unir(bigint,uuid,text,text,uuid)') is null then
    raise exception using errcode = 'MX008',
      message = 'Unir un gasto de Operaciones a un cargo ya registrado pide los puentes de hoy (c3-puentes.sql, del 23-dic-2026): '
                'pégalo antes.';
  end if;
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  select * into m from movimientos_banco where id = p_mov for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  perform 1 from recibos where id = v_rid for update;
  v_hay := found;
  if not v_hay and v_op in ('une', 'no') then
    raise exception using errcode = 'MX008', message = 'Ese gasto de Operaciones ya no existe.';
  end if;
  if v_hay then
    perform fn_puente_recibo_candados(v_rid);
  end if;

  if v_op = 'une' then
    if m.estado is distinct from 'casado' or m.casado_clase is distinct from 'clasificado' or m.asiento_id is null then
      raise exception using errcode = 'MX008', message = c_ya_no;
    end if;
    if v_modo = 'solo' then
      -- la rutina no une sola en un mes cerrado ni en una cuenta ya conciliada hasta ese día: se le ofrece al dueño, con un toque
      select * into a from asientos x where x.id = m.asiento_id;
      if not exists (select 1 from periodos p
                      where p.tipo = 'mes' and p.estado = 'abierto' and a.fecha_contable between p.desde and p.hasta) then
        raise exception using errcode = 'MX008',
          message = 'El mes de ese cargo ya está cerrado: no se une solo. Unirlo no mueve el libro: se hace con un toque, en la Bandeja.';
      end if;
      if exists (select 1 from conciliaciones cc
                  where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= m.fecha) then
        raise exception using errcode = 'MX008',
          message = 'Ese cargo está en una conciliación confirmada: no se une solo. Unirlo no mueve el libro: se hace con un toque, '
                    'en la Bandeja.';
      end if;
      -- (23-dic, revisión) Y LA REGLA OTRA VEZ, con el cargo y el gasto tomados: UN SOLO PAR POR CADA LADO. La rutina mira la
      -- regla antes de llamar (c17, fn_bandeja_en_banco), pero la puerta aceptaba «solo» sin mirarlo: con dos cargos que
      -- cuadraban con el mismo gasto, unía el gasto al que se le dijera. El par es el de esa regla: el mismo monto, el gasto
      -- dentro de la ventana del cargo y de la cuenta que el gasto dice (su tarjeta, o su forma de pago), y sin un «son dos
      -- compras» entre los dos. Con más de un par, no se une solo: se pregunta en la Bandeja
      select round(r.total, 2), coalesce(r.fecha, fn_fecha_miami(r.creado)), lower(btrim(coalesce(r.metodo_pago, ''))),
             nullif(btrim(r.ultimos4), '') is not null, nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '')
        into v_gt, v_gf, v_gm, v_gd, v_gu
        from recibos r where r.id = v_rid;
      v_tipo := (select k.tipo from cuentas k where k.codigo = m.cuenta);
      v_corte := coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01');
      -- a) OTRO CARGO con el que ese gasto también cuadra: uno pendiente, o uno ya registrado a mano y sin unir
      if exists (select 1
                   from movimientos_banco m2
                   join cuentas k2 on k2.codigo = m2.cuenta
                  where m2.id <> m.id and m2.monto < 0 and m2.monto = -v_gt
                    and (m2.estado = 'pendiente'
                         or (m2.estado = 'casado' and m2.casado_clase = 'clasificado' and m2.fecha >= v_corte
                             and exists (select 1 from asientos a2
                                          where a2.id = m2.asiento_id and a2.camino not in ('reverso', 'reverso_automatico')
                                            and not exists (select 1 from asientos z where z.reversa_a = a2.id and z.camino = 'reverso')
                                            and not (a2.procedencia ? 'recibos_sin_foto')
                                            and not exists (select 1 from puente_en_banco u
                                                              join recibos ru on ru.id = u.recibo_id
                                                             where u.asiento_id = a2.id and u.suelto_el is null and u.origen <> 'no'
                                                               and ru.estado is distinct from 'anulado'))))
                    and v_gf between (case when m2.fecha_transaccion is not null then least(m2.fecha_transaccion, m2.fecha) - 3
                                           else m2.fecha - 7 end)
                                 and m2.fecha + 3
                    and case when v_gd then exists (select 1 from tarjetas t where t.ultimos4 = v_gu and t.activa and t.cuenta = m2.cuenta)
                             when v_gm = 'credito' then k2.tipo = 'pasivo'
                             when v_gm in ('debito', 'zelle') then k2.tipo = 'activo'
                             else true end
                    and not exists (select 1 from puente_en_banco n
                                     where n.origen = 'no' and n.suelto_el is null and n.recibo_id = v_rid and n.movimiento_id = m2.id)) then
        raise exception using errcode = 'MX008',
          message = 'Ese gasto cuadra también con otro cargo del banco: no se une solo. Di cuál es su compra con un toque, en la Bandeja.';
      end if;
      -- b) OTRO GASTO sin foto que espera (con su obra y su cuenta) y que también cuadra con este cargo
      if exists (select 1
                   from recibos r2
                   join puente_documentos d2 on d2.tabla = 'recibos' and d2.documento_id = r2.id::text
                                            and d2.estado = 'pendiente' and d2.codigo = 'sin_foto'
                   join proyectos p2 on p2.id = btrim(r2.proyecto_id)
                   join mapeo_categoria_recibo mc
                     on mc.categoria = lower(btrim(regexp_replace(coalesce(r2.categoria, ''), '[[:space:]]+', ' ', 'g')))
                   join cuentas kc on kc.codigo = mc.cuenta
                  where r2.id <> v_rid and r2.estado = 'sin_foto' and round(r2.total, 2) = -m.monto and r2.contabilizado_en is null
                    and lower(btrim(r2.proyecto_id)) not in ('sin_asignar', 'sin asignar')
                    and kc.activa and kc.imputable
                    and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))
                    and lower(btrim(coalesce(r2.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
                    and coalesce(r2.fecha, fn_fecha_miami(r2.creado))
                          between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
                              and m.fecha + 3
                    and case when nullif(btrim(r2.ultimos4), '') is not null
                               then exists (select 1 from tarjetas t
                                             where t.ultimos4 = nullif(right(regexp_replace(coalesce(r2.ultimos4, ''), '[^0-9]', '', 'g'), 4), '')
                                               and t.activa and t.cuenta = m.cuenta)
                             when lower(btrim(coalesce(r2.metodo_pago, ''))) = 'credito' then v_tipo = 'pasivo'
                             when lower(btrim(coalesce(r2.metodo_pago, ''))) in ('debito', 'zelle') then v_tipo = 'activo'
                             else true end
                    and not exists (select 1 from puente_en_banco n
                                     where n.origen = 'no' and n.suelto_el is null and n.recibo_id = r2.id and n.movimiento_id = m.id)) then
        raise exception using errcode = 'MX008',
          message = 'Ese cargo cuadra también con otro gasto de Operaciones sin foto: no se une solo. Di cuál es con un toque, en la '
                    'Bandeja.';
      end if;
    end if;
    v_res := fn_puente_en_banco_unir(v_rid, m.id, v_modo, v_motivo, v_quien);
    return fn_banco_resumen(m.id)
           || jsonb_build_object('unido', jsonb_build_object('recibo', v_rid, 'asiento', v_res->>'asiento_id', 'numero', v_res->>'numero',
                                                             'ya', coalesce((v_res->>'ya')::boolean, false)));
  end if;

  if v_op = 'separa' then
    -- la unión de ese par (y, si la hubiera, la fila sin soltar de un registro anterior de ese cargo, ya deshecho: no vale
    -- nada, pero se suelta con ella)
    v_antes := (fn_puente_vivo('recibos', v_rid::text)).id;
    -- (23-dic, revisión) LA FILA MUERTA (su asiento ya reversado) se suelta, pero NO CUENTA como una unión que se separa. Antes
    -- contaba: con el cargo deshecho en Banco y registrado otra vez CON ese gasto, «separa» contestaba «separado» y dejaba un
    -- «son dos compras», con el gasto todavía enlazado por el asiento nuevo. Ahora, sin ninguna unión viva, contesta lo de abajo
    for v_fila, v_viva in
        select u.id, coalesce(x.camino not in ('reverso', 'reverso_automatico')
                              and not exists (select 1 from asientos z where z.reversa_a = x.id and z.camino = 'reverso'), false)
          from puente_en_banco u
          left join asientos x on x.id = u.asiento_id
         where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen <> 'no' and u.suelto_el is null
         order by u.creado_el
           for update of u loop
      perform fn_puente_en_banco_soltar(v_fila, 'dueno', v_quien);
      if v_viva then
        v_n := v_n + 1;
      end if;
    end loop;
    if v_n = 0 then
      if exists (select 1 from asientos x
                  where x.id = m.asiento_id and x.procedencia ? 'recibos_sin_foto'
                    and (x.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', v_rid))) then
        raise exception using errcode = 'MX008',
          message = 'Ese cargo entró al libro CON ese gasto (su obra y su CO salieron de él): no se separan. Si no son la misma '
                    'compra, deshaz el registro del cargo y contéstalo otra vez.';
      end if;
      raise exception using errcode = 'MX008', message = 'Ese gasto no está unido a ese cargo: no hay nada que separar.';
    end if;
    if v_hay then
      v_no := fn_puente_en_banco_no(v_rid, m.id, v_motivo, v_quien);
      -- suelto, c3 mira el gasto otra vez AQUÍ MISMO: sin foto vuelve a esperar; con su foto y completo, entra por su puente. Si
      -- c3 no pudiera, queda dicho en su bandeja (error) y lo separado vale igual
      begin
        perform fn_puente_recibo(v_rid, 'banco');
      exception when others then
        perform fn_puente_marcar_error('recibos', v_rid::text, sqlstate, sqlerrm);
      end;
    end if;
    select d.estado, d.codigo into v_est, v_cod from puente_documentos d where d.tabla = 'recibos' and d.documento_id = v_rid::text;
    v_prop := (fn_puente_vivo('recibos', v_rid::text)).id;
    if v_prop is not null and v_prop is distinct from v_antes and m.estado = 'casado' then
      -- entró al libro por su recibo en esta misma transacción: el dueño ya dijo que NO es la compra de este cargo, así que su
      -- línea queda descartada en él (como «no es su ticket», con el motivo) y «Casar» no propone «llegó su recibo»
      select jsonb_agg(l.asiento_id::text || ':' || l.orden order by l.orden) into v_desc
        from asiento_lineas l where l.asiento_id = v_prop and l.cuenta = m.cuenta;
      if v_desc is not null then
        perform fn_banco_marca('movimiento:' || m.id);
        update movimientos_banco
           set propuesta = jsonb_build_object('descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb) || v_desc,
                                              'descartado_motivo', v_motivo)
         where id = m.id;
        perform fn_banco_marca(null);
      end if;
    end if;
    return fn_banco_resumen(m.id)
           || jsonb_build_object('separado', true,
                                 'gasto', jsonb_strip_nulls(jsonb_build_object(
                                            'recibo', v_rid, 'estado', v_est, 'codigo', v_cod,
                                            'entro', v_prop is not null and v_prop is distinct from v_antes)));
  end if;

  if v_op = 'no' then
    if exists (select 1 from puente_en_banco u
                 join asientos x on x.id = u.asiento_id
                where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen <> 'no' and u.suelto_el is null
                  and x.camino not in ('reverso', 'reverso_automatico')
                  and not exists (select 1 from asientos r where r.reversa_a = x.id and r.camino = 'reverso')) then
      raise exception using errcode = 'MX008',
        message = 'Ese gasto está unido a ese cargo: sepáralos (con su motivo), y queda dicho que son dos compras.';
    end if;
    -- (24-dic, revisión) NI SI EL CARGO YA QUEDÓ REGISTRADO CON ESE GASTO (en otra ventana, un momento antes): anotar el «no» dejaba
    -- escritas las dos respuestas, y «son otras compras» encima de un asiento que dice que es la misma
    if m.estado = 'casado'
       and (exists (select 1 from asientos x
                     where x.id = m.asiento_id
                       and ((x.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', v_rid))
                            or exists (select 1 from jsonb_array_elements_text(case when jsonb_typeof(x.procedencia->'recibos_ya_en_libro') = 'array'
                                                                                    then x.procedencia->'recibos_ya_en_libro' else '[]'::jsonb end) t where t = v_rid::text)))
            or exists (select 1 from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id and bl.vigente join asientos x on x.id = bl.asiento_id
                        where bc.movimiento_id = m.id and bc.deshecho_el is null and x.origen_tabla = 'recibos' and x.origen_id = v_rid::text)) then
      raise exception using errcode = 'MX008',
        message = 'Eso ya se contestó: ese cargo quedó registrado con ese gasto. Si no es su compra, deshaz ese registro y contéstalo otra vez.';
    end if;
    -- (C-F47) DE UNA SUMA («suma»: true), los «no» de todos sus gastos son UNA respuesta, con la misma hora: el que ya tenía su «no» suelto
    -- de antes («no es su recibo») se escribe otra vez con ellos. Uno suelto no dice nada de la suma (fn_bandeja_suma)
    if p_con->'suma' = 'true'::jsonb then
      for v_fila in select u.id from puente_en_banco u
                     where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                       and (u.creado_el < now() or u.motivo is distinct from left(btrim(v_motivo), 500)) for update loop
        perform fn_puente_en_banco_soltar(v_fila, 'dueno', v_quien);
      end loop;
    end if;
    v_no := fn_puente_en_banco_no(v_rid, m.id, v_motivo, v_quien);
    -- (C-F47) si esperaba por eso (en_suma), c3 lo mira otra vez AQUÍ MISMO: con su foto y completo, entra como la otra compra que es
    perform fn_puente_recibos_suma_mirar();
    return fn_banco_resumen(m.id) || jsonb_build_object('no', true, 'recibo', v_rid);
  end if;

  -- quita_no
  select u.id into v_no from puente_en_banco u
   where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
   for update;
  if not found then
    raise exception using errcode = 'MX008',
      message = 'No habías dicho que ese gasto y ese cargo son dos compras: no hay nada que quitar.';
  end if;
  perform fn_puente_en_banco_soltar(v_no, 'dueno', v_quien);
  return fn_banco_resumen(m.id) || jsonb_build_object('quita_no', true, 'recibo', v_rid);
end $$;
revoke execute on function public.fn_banco_unir_gasto(uuid, jsonb, text) from public, anon, authenticated, service_role;

create or replace function public.fn_banco_casar_con(p_movimiento uuid, p_con jsonb, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  m2      movimientos_banco;
  v_sobra text;
  v_ases  uuid;
  v_lin   jsonb;
  v_clase text;
  v_ref   text;
  v_res   jsonb;
  v_pa    conciliacion_partidas;
  v_cobro cobros;
  v_resto numeric;
  v_otros jsonb;
  v_suma2 numeric;
  v_x     text;
  v_trf   jsonb;
  v_com   numeric;
  v_fee   text;
  v_q     prestamo_cuotas;
  v_p     prestamos;
  v_bc    banco_casados;
begin
  perform fn_banco_exigir_dueno();
  if p_con is null or jsonb_typeof(p_con) <> 'object' then
    raise exception using errcode = '22023', message = 'Con qué casa, como objeto JSON (lineas, asiento, recibo, cobro, partida_apertura o movimiento).';
  end if;
  select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(p_con) k
   where k not in ('lineas', 'asiento', 'recibo', 'cobro', 'partida_apertura', 'movimiento', 'movimientos', 'comision', 'corrige',
                   'cuota', 'diferencia', 'casado', 'une', 'separa', 'no', 'quita_no', 'suma');
  if v_sobra is not null
     or (select count(*) from jsonb_object_keys(p_con) k
          where k not in ('movimientos', 'comision', 'corrige', 'diferencia', 'une', 'separa', 'no', 'quita_no', 'suma')) <> 1
     -- (23-dic-2026, C-F44) «une», «separa», «no» y «quita_no»: solo con «recibo», y una sola
     or ((p_con ?| array['une', 'separa', 'no', 'quita_no']) and not p_con ? 'recibo')
     or (select count(*) from jsonb_object_keys(p_con) k where k in ('une', 'separa', 'no', 'quita_no')) > 1
     -- (C-F47, revisión) «suma»: ese «no» es de varios gastos a la vez (la respuesta a su suma), no el de uno solo
     or (p_con ? 'suma' and not p_con ? 'no')
     or (p_con ? 'movimientos' and not p_con ? 'partida_apertura')
     or ((p_con ? 'comision' or p_con ? 'corrige') and not p_con ? 'cobro')
     or (p_con ? 'comision' and p_con ? 'corrige')
     or (p_con ? 'diferencia' and not p_con ? 'cuota') then
    raise exception using errcode = '22023',
      message = 'Con qué casa: UNA de lineas, asiento, recibo, cobro, cuota, partida_apertura o movimiento (con partida_apertura, '
                'también movimientos: los otros movimientos que la suman con este; con cobro, su comision —el cobro con tarjeta '
                'depositado neto— o corrige —el cobro anotado por otro monto, con su motivo—; con cuota, su diferencia: '
                'capital o interes). O, en un movimiento ya casado, {"casado": …} con su motivo: por qué ese casado es correcto. '
                'O, con recibo, «une», «separa», «no» o «quita_no»: el gasto de Operaciones sin foto y el cargo que ya estaba '
                'registrado.';
  end if;
  -- (23-dic-2026, C-F44) EL GASTO DE OPERACIONES SIN FOTO Y EL CARGO QUE YA ESTABA REGISTRADO. Con {"recibo": N} y una de «une»,
  -- «separa», «no» o «quita_no» NO es «llegó su recibo» (no se reversa ni se postea nada): unirlos, separarlos o dejar dicho
  -- que no son la misma compra, sin tocar el asiento del cargo. Va ANTES del desvío de abajo.
  if p_con ?| array['une', 'separa', 'no', 'quita_no'] then
    return fn_banco_unir_gasto(p_movimiento, p_con, p_motivo);
  end if;
  -- (Ronda 4d) «ES CORRECTO, POR ESTO»: el motivo de un casado vivo que no lo
  -- tenía, escrito UNA vez (con su rastro en banco_historial). Es lo que pide
  -- EL CONTROL cuando lo que dice el banco del otro lado y lo que dice el
  -- libro se contradicen y de verdad es así (el cliente que le pagó a Edgar y
  -- él lo pasó a la empresa; el pase escrito a mano que el banco nombra de
  -- otra forma). Si no es correcto, se des-casa (fn_banco_descasar, con su
  -- motivo). No cambia ninguna cifra ni el casado: solo dice por qué.
  if p_con ? 'casado' then
    perform pg_advisory_xact_lock(820261001, hashtext('casar'));
    select * into m from movimientos_banco where id = p_movimiento for update;
    select * into v_bc from banco_casados bc
     where bc.id = (case when p_con->>'casado' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'casado')::uuid end)
       and bc.movimiento_id = p_movimiento and bc.deshecho_el is null
     for update;
    if not found then
      raise exception using errcode = 'MX008',
        message = 'Ese no es el casado vivo de este movimiento (su id está en v_banco_movimientos, o en el detalle del control).';
    end if;
    if fn_banco_limpio(p_motivo) is null then
      raise exception using errcode = '22023',
        message = 'Di por qué ese casado es correcto (el motivo): queda escrito con él. Si no lo es, des-cásalo (fn_banco_descasar).';
    end if;
    if fn_banco_limpio(v_bc.motivo) is not null then
      raise exception using errcode = 'MX008', message = format('Ese casado ya tiene su motivo: «%s».', v_bc.motivo);
    end if;
    perform fn_banco_marca('motivo:' || v_bc.id);
    update banco_casados set motivo = fn_banco_limpio(p_motivo) where id = v_bc.id;
    perform fn_banco_marca(null);
    return fn_banco_resumen(p_movimiento) || jsonb_build_object('casado', v_bc.id, 'motivo', fn_banco_limpio(p_motivo));
  end if;
  -- Llegó su ticket: el cargo ya clasificado cambia la clasificación por él.
  select * into m from movimientos_banco where id = p_movimiento;
  if found and m.estado = 'casado' and m.casado_clase = 'clasificado' and (p_con ?| array['lineas', 'asiento', 'recibo']) then
    return fn_banco_cambiar_por_ticket(p_movimiento, p_con, p_motivo);
  end if;
  -- Una partida en tránsito de la apertura que el banco trajo ANTES del
  -- corte (ignorada al entrar: el statement de la tarjeta, o del banco,
  -- cortó antes del 30-sep): casa con su partida, sin tocar el libro (ver
  -- fn_banco_apertura_previas). Antes: «ya está ignorado… primero se
  -- des-casa», y des-casarlo decía «es de antes del corte»: un círculo.
  if found and p_con ? 'partida_apertura' and not p_con ? 'movimientos' and m.estado = 'ignorado'
     and m.fecha < fn_puente_corte() and m.duplicado is null and m.monto <> 0
     and not exists (select 1 from archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null) then
    perform pg_advisory_xact_lock(820261001, hashtext('casar'));
    select * into m from movimientos_banco where id = p_movimiento for update;
    select pa.* into v_pa
      from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
     where pa.id = (case when p_con->>'partida_apertura' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'partida_apertura')::uuid end)
       and c.tipo = 'apertura' and c.estado = 'confirmada' and c.cuenta = m.cuenta
       and pa.lado = 'libro' and pa.asiento_id is null and pa.clase <> 'error'
     for update of pa;
    if not found then
      raise exception using errcode = 'MX008',
        message = 'Esa no es una partida en tránsito de la apertura de esta cuenta (la conciliación de apertura tiene que estar '
                  'confirmada).';
    end if;
    select v_pa.monto - coalesce(sum(mm.monto), 0) into v_resto
      from banco_casados bc join movimientos_banco mm on mm.id = bc.movimiento_id
     where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = v_pa.id::text;
    if v_resto <> m.monto
       or (v_pa.cheque is not null and fn_banco_cheque_num(m.cheque, m.descripcion) is not null
           and fn_banco_cheque_num(m.cheque, m.descripcion) <> nullif(ltrim(v_pa.cheque, '0'), '')) then
      raise exception using errcode = 'MX008',
        message = format('No cuadra con la partida en tránsito de la apertura (%s del %s): faltan %s de ella y el movimiento (del %s, '
                         'antes del corte) es de %s%s.', coalesce(v_pa.descripcion, 'la partida'), v_pa.fecha, v_resto, m.fecha,
                         m.monto, case when v_pa.cheque is not null then format(', y ella es el cheque %s', v_pa.cheque) else '' end);
    end if;
    -- (ronda 4d: EL CRITERIO, como abajo)
    if fn_banco_limpio(p_motivo) is null then
      v_x := fn_banco_criterio_libro(m, null, 'apertura')->>'contradice';
      if v_x is not null then
        raise exception using errcode = 'MX008',
          message = format('No se casa con la partida de la apertura sin su motivo: %s. Si de verdad es ella, dilo en el motivo.', v_x);
      end if;
    end if;
    perform fn_banco_casar_lineas(m.id, 'apertura', v_pa.id::text, null, '[]'::jsonb,
                                  'Apertura: Edgar casó la partida en tránsito del 30-sep con el movimiento que el banco trajo antes '
                                  'del corte (estaba ignorado)', false, false, p_motivo);
    return fn_banco_resumen(p_movimiento);
  end if;
  m := fn_banco_tomar(p_movimiento);
  -- (Ronda 4d) EL COBRO QUE LA APP REGISTRÓ CON ESTE MOVIMIENTO (y que no
  -- casó solo): su asiento ya tiene este dinero. Solo se casa con ESE cobro
  -- (con su motivo, si EL CRITERIO lo pide); con otra cosa lo metería dos
  -- veces: se anula antes (fn_cobro_anular, con su motivo).
  v_x := fn_banco_cobro_reclama(m.id);
  if v_x is not null
     and not (p_con ? 'cobro' and not p_con ? 'corrige'
              and exists (select 1 from cobros c
                           where c.id = (case when p_con->>'cobro' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'cobro')::uuid end)
                             and c.movimiento_id = m.id::text and c.estado = 'vigente')) then
    raise exception using errcode = 'MX008',
      message = format('La app registró %s con este movimiento: su asiento ya tiene este dinero. Si es ese cobro, cásalo con él '
                       '({"cobro": …}); si no, anúlalo antes (fn_cobro_anular, con su motivo) y casa este movimiento con lo que es.',
                       v_x);
  end if;

  -- (Ronda 4) LA CUOTA DEL PRÉSTAMO YA REGISTRADA (con el statement, antes
  -- que el banco) y el cargo por OTRO monto: la cuota redondeada (1,050.00
  -- por 1,029.33) o con un recargo. Es esa cuota: se anula (su asiento se
  -- reversa) y se registra otra vez con este cargo, con la diferencia a
  -- capital (lo pagado de más) o a interés (el recargo), y casada con él.
  -- Por el mismo monto, casa con su asiento sin más.
  if p_con ? 'cuota' then
    select q.* into v_q from prestamo_cuotas q
     where q.id = (case when p_con->>'cuota' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'cuota')::uuid end)
     for update;
    if not found or v_q.anulada_el is not null or v_q.movimiento_id is not null then
      raise exception using errcode = 'MX008', message = 'Esa cuota no existe, está anulada o ya tiene su cargo del banco.';
    end if;
    select p.* into v_p from prestamos p where p.id = v_q.prestamo_id;
    if m.monto >= 0 or v_p.cuenta_banco is distinct from m.cuenta or abs(v_q.fecha - m.fecha) > 10 then
      raise exception using errcode = 'MX008',
        message = format('La cuota de %s del %s se paga desde %s y a 10 días o menos de su fecha: este movimiento (%s %s, %s) no es '
                         'su cargo.', v_p.prestamista, v_q.fecha, v_p.cuenta_banco, m.cuenta, m.fecha, m.monto);
    end if;
    if -m.monto = v_q.monto then
      return fn_banco_casar_con(p_movimiento, jsonb_build_object('asiento', v_q.asiento_id), p_motivo);
    end if;
    v_com := -m.monto - v_q.monto;
    if coalesce(p_con->>'diferencia', '') not in ('capital', 'interes')
       or (p_con->>'diferencia' = 'capital' and v_q.capital + v_com < 0)
       or (p_con->>'diferencia' = 'interes' and v_q.interes + v_com < 0) then
      raise exception using errcode = 'MX008',
        message = format('El banco cobró %s y la cuota está registrada por %s: di a dónde va la diferencia (%s): "diferencia": '
                         '"capital" (lo pagado de más) o "interes" (un recargo), según el statement del prestamista. Si el statement '
                         'reparte otra cosa, des-cásala y regístrala con sus cifras.', -m.monto, v_q.monto, v_com);
    end if;
    -- (Ronda 5) Si la cuota registrada está DENTRO de una conciliación
    -- confirmada de su banco (su línea era un cargo en circulación al
    -- corte), rehacerla la cambiaría: se reabre antes, como con un casado.
    select format('La cuota del %s está dentro de la conciliación de %s al %s, confirmada (su cargo estaba en circulación al corte): '
                  'reábrela antes (fn_conciliacion_reabrir, con su motivo), vuelve a pulsar, y concíliala otra vez.',
                  v_q.fecha, cc.cuenta, cc.fecha_corte)
      into v_x
      from conciliaciones cc
     where cc.cuenta = v_p.cuenta_banco and cc.estado = 'confirmada' and cc.tipo = 'normal' and cc.fecha_corte >= v_q.fecha
     order by cc.fecha_corte limit 1;
    if v_x is not null then
      raise exception using errcode = 'MX008', message = v_x;
    end if;
    perform fn_reversar_interno(v_q.asiento_id,
                                format('El banco cobró %s y no %s: la cuota se registra otra vez con su cargo (la diferencia a %s)',
                                       -m.monto, v_q.monto, p_con->>'diferencia'),
                                'reverso', jsonb_build_object('funcion', 'fn_banco_casar_con', 'cuota', v_q.id, 'movimiento', m.id));
    perform fn_banco_marca('cuota:' || v_q.id);
    update prestamo_cuotas
       set anulada_motivo = format('El banco cobró %s (no %s) el %s: se registra otra vez con su cargo', -m.monto, v_q.monto, m.fecha)
     where id = v_q.id;
    perform fn_banco_marca(null);
    -- (Ronda 5) La que la sustituye entra aunque haya cuotas posteriores si
    -- el capital no cambia (la diferencia a interés: el saldo de las que
    -- siguen no se mueve); fn_prestamo_cuota lo comprueba con esta marca de
    -- la transacción. A capital con cuotas posteriores, no (MX008, y nada
    -- queda a medias): se anula antes la posterior (fn_prestamo_cuota_anular).
    perform set_config('mx_banco.cuota_sustituye', v_q.id::text, true);
    v_res := fn_prestamo_cuota(v_p.id, m.id, null, null,
                               (v_q.capital + case when p_con->>'diferencia' = 'capital' then v_com else 0 end)::text,
                               (v_q.interes + case when p_con->>'diferencia' = 'interes' then v_com else 0 end)::text,
                               coalesce(fn_banco_limpio(p_motivo),
                                        format('La cuota del %s (registrada por %s), con el cargo del banco: la diferencia (%s) a %s',
                                               v_q.fecha, v_q.monto, v_com, p_con->>'diferencia')))
             || jsonb_build_object('anulada', v_q.id);
    perform set_config('mx_banco.cuota_sustituye', '', true);
    return v_res;
  end if;

  if p_con ? 'movimiento' then
    -- La transferencia con sus dos lados.
    select * into m2 from movimientos_banco where id = (p_con->>'movimiento')::uuid for update;
    if not found or m2.estado <> 'pendiente' or m2.cuenta = m.cuenta or m2.monto <> -m.monto
       or not fn_banco_es_propia(m.cuenta) or not fn_banco_es_propia(m2.cuenta) then
      raise exception using errcode = 'MX008',
        message = 'El otro lado de una transferencia es un movimiento pendiente de OTRA cuenta propia por el mismo monto con el '
                  'signo contrario.';
    end if;
    -- (ronda 4d: el otro lado que la app registró como un cobro, tampoco)
    v_x := fn_banco_cobro_reclama(m2.id);
    if v_x is not null then
      raise exception using errcode = 'MX008',
        message = format('La app registró %s con el otro lado (%s del %s): su asiento ya tiene ese dinero. Si no es su cobro, anúlalo '
                         'antes (fn_cobro_anular, con su motivo) y los dos casan solos.', v_x, m2.cuenta, m2.fecha);
    end if;
    if m.monto > 0 then   -- el asiento sale del lado que sale
      v_ases := m.id; m := m2; m2 := (select x from movimientos_banco x where x.id = v_ases);
    end if;
    -- (Ronda 4b) Si el banco dice que el dinero fue a (o vino de) OTRA
    -- cuenta —una cuenta personal de Edgar dada de alta, u otra cuenta de la
    -- empresa que no es esta—, juntarlos como una transferencia pide su
    -- motivo escrito: la de Edgar es patrimonio del accionista, no dinero
    -- entre cuentas propias.
    -- (Ronda 4c) Con EL CRITERIO de los dos lados (fn_banco_lados): también
    -- un número que no se conoce y alguien que el banco nombra sin número.
    -- Antes el número que no se conocía pasaba sin motivo: el pase de Chase
    -- a ····7781 se juntaba a mano con el depósito de la reserva «FROM EDGAR
    -- M MARTINEZ» como un pase 1010 → 1030, y la bandeja lo ofrecía así.
    if fn_banco_limpio(p_motivo) is null then
      v_ref := fn_banco_lados(fn_banco_otro_lado(m), m.cuenta, fn_banco_otro_lado(m2), m2.cuenta)->>'contradice';
      if v_ref is not null then
        raise exception using errcode = 'MX008',
          message = format('No se juntan como una transferencia sin su motivo: %s. Si de verdad son el mismo dinero, dilo en el motivo.',
                           v_ref);
      end if;
    end if;
    -- (su fecha, nunca dentro de una conciliación confirmada de sus
    -- cuentas: fn_banco_tr_fecha)
    v_trf := fn_banco_tr_fecha(m.fecha, m.cuenta, m2.fecha, m2.cuenta, m.monto);
    if v_trf ? 'bloqueo' then
      raise exception using errcode = 'MX008', message = format('No se casa todavía: %s.', v_trf->>'bloqueo');
    end if;
    v_res := fn_banco_asiento('movimientos_banco', m.id::text, (v_trf->>'fecha')::date,
               format('Transferencia entre cuentas propias: %s → %s (%s)', m.cuenta, m2.cuenta, coalesce(m.descripcion, '')),
               jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                      'memo', left(m.descripcion, 200))),
                                 jsonb_strip_nulls(jsonb_build_object('cuenta', m2.cuenta, 'monto', m2.monto::text,
                                                                      'memo', left(m2.descripcion, 200)))),
               fn_banco_proc(m, 'fn_banco_casar_con', 'R3 transferencia (Edgar eligió los dos lados)')
               || jsonb_strip_nulls(jsonb_build_object('otro_lado', fn_banco_proc(m2, 'fn_banco_casar_con', 'R3')->'movimiento',
                                                       'motivo_edgar', fn_banco_limpio(p_motivo), 'fecha_nota', v_trf->>'nota',
                                                       'fecha_por', v_trf->'por')));
    perform fn_banco_casar_lineas(m.id, 'transferencia', m2.id::text, (v_res->>'id')::uuid,
                                  jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                  'R3 transferencia: Edgar eligió los dos lados', false, true, p_motivo);
    perform fn_banco_casar_lineas(m2.id, 'transferencia', m.id::text, (v_res->>'id')::uuid,
                                  jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 2)),
                                  'R3 transferencia: Edgar eligió los dos lados', false, false, p_motivo);
    return fn_banco_resumen(p_movimiento);
  end if;

  if p_con ? 'partida_apertura' then
    -- Una partida en tránsito de la apertura (lo que QuickBooks tenía al
    -- 30-sep): este movimiento por lo que falta de ella; o este y OTROS
    -- pendientes de la cuenta que la suman («movimientos»: el depósito del
    -- 30 que el banco trajo en dos), cada uno con su casado; o, con su
    -- motivo escrito, una parte (el resto llegará en otro). Antes solo el
    -- mismo monto, uno a uno: el depósito partido no tenía cómo casar y la
    -- bandeja llevaba a meterlo otra vez como un aporte.
    select pa.* into v_pa
      from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
     where pa.id = (case when p_con->>'partida_apertura' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'partida_apertura')::uuid end)
       and c.tipo = 'apertura' and c.estado = 'confirmada' and c.cuenta = m.cuenta
       and pa.lado = 'libro' and pa.asiento_id is null and pa.clase <> 'error'
     for update of pa;
    if not found then
      raise exception using errcode = 'MX008',
        message = 'Esa no es una partida en tránsito de la apertura de esta cuenta (la conciliación de apertura tiene que estar '
                  'confirmada).';
    end if;
    select v_pa.monto - coalesce(sum(mm.monto), 0) into v_resto
      from banco_casados bc join movimientos_banco mm on mm.id = bc.movimiento_id
     where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = v_pa.id::text;
    v_otros := '[]'::jsonb;
    if p_con ? 'movimientos' then
      if jsonb_typeof(p_con->'movimientos') is distinct from 'array' or jsonb_array_length(p_con->'movimientos') = 0 then
        raise exception using errcode = '22023', message = 'movimientos es una lista de los otros movimientos (sus id) que suman la partida.';
      end if;
      for v_x in select distinct x.v from jsonb_array_elements_text(p_con->'movimientos') as x(v) where x.v <> m.id::text loop
        m2 := fn_banco_tomar(case when v_x ~ '^[0-9a-fA-F-]{36}$' then v_x::uuid end);
        if m2.cuenta <> m.cuenta or sign(m2.monto) <> sign(m.monto) then
          raise exception using errcode = 'MX008',
            message = format('El movimiento del %s por %s no es de %s o va en el otro sentido: no suma esta partida.', m2.fecha, m2.monto,
                             m.cuenta);
        end if;
        v_otros := v_otros || jsonb_build_array(m2.id);
        v_suma2 := coalesce(v_suma2, 0) + m2.monto;
      end loop;
    end if;
    -- (Ronda 4d) EL CRITERIO: si el banco dice que este dinero viene de (o
    -- va a) una cuenta de la empresa o la personal de Edgar, no es la partida
    -- de QuickBooks (el cheque de un cliente, el cheque a un proveedor): solo
    -- con su motivo. La regla automática de la apertura tampoco lo casa
    -- solo, y la bandeja lo pide.
    if fn_banco_limpio(p_motivo) is null then
      v_x := fn_banco_criterio_libro(m, null, 'apertura')->>'contradice';
      if v_x is not null then
        raise exception using errcode = 'MX008',
          message = format('No se casa con la partida de la apertura sin su motivo: %s. Si de verdad es ella, dilo en el motivo.', v_x);
      end if;
    end if;
    if m.monto + coalesce(v_suma2, 0) = v_resto then
      null;   -- exacto: lo que falta de la partida
    elsif jsonb_array_length(v_otros) = 0 and sign(m.monto) = sign(v_resto) and abs(m.monto) < abs(v_resto)
          and v_pa.cheque is null and fn_banco_limpio(p_motivo) is not null then
      null;   -- una parte, con su motivo
    else
      raise exception using errcode = 'MX008',
        message = format('No cuadra con la partida en tránsito de la apertura (%s del %s): faltan %s de ella y %s %s. Si el banco la '
                         'trajo en partes, casa juntos los movimientos que la suman ({"partida_apertura": "…", "movimientos": '
                         '[los otros]}), o esta parte sola con su motivo escrito.', coalesce(v_pa.descripcion, 'la partida'),
                         v_pa.fecha, v_resto, case when jsonb_array_length(v_otros) > 0 then 'estos movimientos suman' else 'el movimiento es de' end,
                         m.monto + coalesce(v_suma2, 0));
    end if;
    perform fn_banco_casar_lineas(m.id, 'apertura', v_pa.id::text, null, '[]'::jsonb,
                                  case when jsonb_array_length(v_otros) > 0
                                       then 'Apertura: Edgar eligió la partida en tránsito del 30-sep (llegó en varios movimientos)'
                                       when m.monto <> v_resto
                                       then 'Apertura: Edgar eligió la partida en tránsito del 30-sep (una parte, con su motivo)'
                                       else 'Apertura: Edgar eligió la partida en tránsito del 30-sep' end,
                                  false, false, p_motivo);
    for v_x in select x.v from jsonb_array_elements_text(v_otros) as x(v) loop
      perform fn_banco_casar_lineas(v_x::uuid, 'apertura', v_pa.id::text, null, '[]'::jsonb,
                                    'Apertura: Edgar eligió la partida en tránsito del 30-sep (llegó en varios movimientos)',
                                    false, false, p_motivo);
    end loop;
    return fn_banco_resumen(p_movimiento)
           || case when jsonb_array_length(v_otros) > 0 then jsonb_build_object('tambien', v_otros) else '{}'::jsonb end;
  end if;

  if p_con ? 'lineas' then
    v_lin := p_con->'lineas';
    if jsonb_typeof(v_lin) is distinct from 'array' or jsonb_array_length(v_lin) = 0 then
      raise exception using errcode = '22023', message = 'lineas es una lista de {asiento_id, orden}.';
    end if;
    v_ases := (v_lin->0->>'asiento_id')::uuid;
  elsif p_con ? 'asiento' then
    v_ases := (p_con->>'asiento')::uuid;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  elsif p_con ? 'recibo' then
    select r.contabilizado_en into v_ases from recibos r
     where r.id = (case when p_con->>'recibo' ~ '^-?[0-9]{1,18}$' then (p_con->>'recibo')::bigint end);
    if v_ases is null then
      raise exception using errcode = 'MX008', message = format('El recibo %s no está en el libro (míralo en la bandeja de los puentes).',
                                                                p_con->>'recibo');
    end if;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  else
    select c.* into v_cobro from cobros c where c.id = (p_con->>'cobro')::uuid;
    if not found or v_cobro.estado <> 'vigente' or v_cobro.contabilizado_en is null then
      raise exception using errcode = 'MX008', message = 'Ese cobro no existe, está anulado o no está en el libro.';
    end if;
    if v_cobro.movimiento_id is not null and v_cobro.movimiento_id <> m.id::text then
      raise exception using errcode = 'MX008',
        message = format('Ese cobro ya está casado con otro movimiento del banco (%s): el mismo dinero no entra dos veces.',
                         v_cobro.movimiento_id);
    end if;
    -- (Ronda 4c) EL CRITERIO: un depósito que nombra una cuenta de la
    -- empresa por su número no es el cobro de un cliente: solo con su motivo
    -- (y la bandeja lo pide).
    if fn_banco_limpio(p_motivo) is null and not p_con ? 'corrige' then
      perform fn_banco_cobro_propia(m, 'el motivo (p_motivo)');
    end if;
    -- (Ronda 4) EL COBRO ANOTADO POR OTRO MONTO (el cheque anotado por
    -- 2,500.00 que era de 2,050.00): «corrige», con su motivo, lo anula y
    -- registra el bueno con este depósito, a lo mismo que iba (una factura
    -- o el anticipo de una obra). Antes la bandeja ni lo nombraba: ofrecía
    -- la factura de OTRO cliente y el cobro anotado quedaba en tránsito
    -- para siempre.
    if p_con ? 'corrige' then
      if fn_banco_limpio(p_motivo) is null then
        raise exception using errcode = '22023',
          message = 'Corregir un cobro anotado por otro monto dice por qué (motivo): se anula y se registra el bueno con este depósito.';
      end if;
      if v_cobro.movimiento_id is not null then
        raise exception using errcode = 'MX008', message = 'Ese cobro ya está casado con este movimiento: no hay nada que corregir.';
      end if;
      if (select count(*) from aplicaciones_cobro x where x.cobro_id = v_cobro.id) <> 1
         or exists (select 1 from aplicaciones_cobro x where x.cobro_id = v_cobro.id and (x.desde_anticipo or x.descuento <> 0)) then
        raise exception using errcode = 'MX008',
          message = format('Ese cobro (del %s por %s) va a varias facturas, o con descuento: anúlalo (fn_cobro_anular, con su motivo) '
                           'y registra el bueno con este depósito eligiendo a qué va (fn_banco_cobrar).', v_cobro.fecha,
                           v_cobro.monto);
      end if;
      select jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'factura_id', x.factura_id, 'proyecto_id', case when x.factura_id is null then x.proyecto_id end,
               'monto', m.monto::text, 'es_retencion', case when x.es_retencion then true end)))
        into v_otros
        from aplicaciones_cobro x where x.cobro_id = v_cobro.id;
      perform fn_cobro_anular(v_cobro.id, format('Anotado por %s y el banco depositó %s el %s: %s', v_cobro.monto, m.monto, m.fecha,
                                                 fn_banco_limpio(p_motivo)));
      return fn_banco_cobrar(m.id, v_otros, format('Corrige el cobro del %s por %s (anulado): %s', v_cobro.fecha, v_cobro.monto,
                                                   fn_banco_limpio(p_motivo)))
             || jsonb_build_object('anulado', v_cobro.id);
    end if;
    v_ases := v_cobro.contabilizado_en;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
    -- (Ronda 4) EL COBRO CON TARJETA DEPOSITADO NETO DE SU COMISIÓN, ya
    -- anotado por el bruto (o des-casado después de cobrarlo): se casa con
    -- él y la comisión entra como su anexo (Dr la cuenta de los cargos del
    -- banco / Cr el banco), como en fn_banco_cobrar, con su tope (3.5 % más
    -- 0.30 del cobro). Antes «las líneas suman 1000.00 y el movimiento es de
    -- 970.70» y no había vuelta a su cobro.
    if p_con ? 'comision' then
      v_com := fn_puente_monto(p_con->>'comision', 'La comisión');
      if v_lin is null or v_com <= 0 or v_cobro.monto - m.monto <> v_com
         or v_com > round(0.035 * v_cobro.monto + 0.30, 2) then
        raise exception using errcode = 'MX008',
          message = format('La comisión de un cobro con tarjeta es lo que el procesador se quedó: el cobro (%s) menos el depósito (%s), '
                           'y como mucho un 3.5 %% más 0.30 del cobro (%s). Con %s no casa; si el cobro está anotado por otro monto, '
                           'corrígelo ({"cobro": …, "corrige": true}, con su motivo).', v_cobro.monto, m.monto,
                           round(0.035 * v_cobro.monto + 0.30, 2), v_com);
      end if;
      v_fee := coalesce((select d.cuenta from banco_descriptores d where d.clave = 'cargo_banco'), '6130');
      if fn_puente_cuenta_mal(v_fee) is not null then
        raise exception using errcode = 'MX004', message = format('La comisión va a %s: %s.', v_fee, fn_puente_cuenta_mal(v_fee));
      end if;
      v_res := fn_banco_asiento('movimientos_banco', m.id::text, m.fecha,
                 format('Comisión del cobro con tarjeta (%s): %s', v_com, coalesce(m.descripcion, m.memo, '')),
                 jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', (-v_com)::text,
                                                                        'memo', left(m.descripcion, 200))),
                                   jsonb_strip_nulls(jsonb_build_object('cuenta', v_fee, 'monto', v_com::text,
                                                                        'memo', left('Comisión · ' || coalesce(m.descripcion, ''), 200)))),
                 fn_banco_proc(m, 'fn_banco_casar_con', 'R2 comisión del cobro con tarjeta')
                 || jsonb_build_object('anexo', 'comision', 'cobro', v_cobro.id)
                 -- (ronda 4: su porcentaje y su tope, como en fn_banco_cobrar)
                 || jsonb_build_object('comision', v_com, 'bruto', v_cobro.monto, 'tope', round(0.035 * v_cobro.monto + 0.30, 2),
                                       'pct', round(100 * v_com / v_cobro.monto, 2)));
      v_lin := v_lin || fn_banco_lineas_de((v_res->>'id')::uuid, m.cuenta);
      perform fn_banco_casar_lineas(m.id, 'cobro', v_cobro.id::text, v_ases, v_lin,
                                    format('Edgar eligió: el cobro, depositado neto de %s de comisión → %s', v_com, v_fee),
                                    false, false, p_motivo);
      return fn_banco_resumen(p_movimiento) || jsonb_build_object('comision', v_res->>'numero');
    end if;
  end if;
  if v_lin is null then
    raise exception using errcode = 'MX008',
      message = format('Ese asiento no tiene líneas libres en %s (la cuenta del movimiento): no casa.', m.cuenta);
  end if;
  v_clase := coalesce(fn_banco_clase_de(v_ases), 'asiento');
  -- (Ronda 4c) EL CRITERIO: un cobro, con un depósito que nombra una cuenta
  -- de la empresa por su número, pide su motivo (como arriba).
  if v_clase = 'cobro' and fn_banco_limpio(p_motivo) is null then
    perform fn_banco_cobro_propia(m, 'el motivo (p_motivo)');
  end if;
  -- (Ronda 4d) EL CRITERIO CONTRA EL LIBRO, con lo que ya estaba en él: un
  -- asiento escrito a mano, una cuota, un cobro, lo que sea (la línea de
  -- una transferencia del banco, abajo, con los dos movimientos). Si lo que
  -- dice el banco del otro lado y lo que dice el asiento se contradicen
  -- —el pase a mano 1010 → 1030 y el banco que dice que el dinero vino de la
  -- cuenta personal de Edgar; la aportación a mano y el pase desde la
  -- reserva—, «Confirmar cruce» pide su motivo (y la bandeja lo marca).
  if v_clase not in ('transferencia', 'recibo', 'devolucion') and fn_banco_limpio(p_motivo) is null then
    v_x := fn_banco_criterio_libro(m, v_ases, v_clase)->>'contradice';
    if v_x is not null then
      raise exception using errcode = 'MX008',
        message = format('No se casa con %s sin su motivo: %s. Si de verdad es esto, dilo en el motivo; si no, cásalo o clasifícalo '
                         'por lo que es.', (select a.numero from asientos a where a.id = v_ases), v_x);
    end if;
  end if;
  if v_clase = 'transferencia' then
    -- El otro lado de una transferencia ya posteada: con ESE asiento.
    if jsonb_array_length(v_lin) <> 1 then
      raise exception using errcode = 'MX008',
        message = 'El otro lado de una transferencia casa con UNA línea: la de esta cuenta en ese asiento.';
    end if;
    -- (Ronda 4c) EL CRITERIO: si este movimiento y el que posteó la
    -- transferencia se contradicen (fn_banco_lados_linea: uno nombra una
    -- personal, un número que no se conoce, otra cuenta, o a alguien sin
    -- número), se casa solo con su motivo, y la bandeja lo pide.
    if fn_banco_limpio(p_motivo) is null then
      v_ref := fn_banco_lados_linea(m, (v_lin->0->>'asiento_id')::uuid)->>'contradice';
      if v_ref is not null then
        raise exception using errcode = 'MX008',
          message = format('No se casa como el otro lado de esa transferencia sin su motivo: %s. Si de verdad es el mismo dinero, dilo '
                           'en el motivo.', v_ref);
      end if;
    end if;
    perform fn_banco_casar_transferencia(m.id, (v_lin->0->>'asiento_id')::uuid, (v_lin->0->>'orden')::int,
                                         'R3 la otra mitad de la transferencia: Edgar la eligió', false, p_motivo);
    return fn_banco_resumen(p_movimiento);
  end if;
  select case when v_clase in ('recibo', 'cobro', 'devolucion', 'cuota_prestamo') then a.origen_id else a.numero end
    into v_ref from asientos a where a.id = v_ases;
  perform fn_banco_casar_lineas(m.id, v_clase, v_ref, v_ases, v_lin, 'Edgar eligió: ' || v_clase, false, false, p_motivo);
  return fn_banco_resumen(p_movimiento);
end $$;
revoke execute on function public.fn_banco_casar_con(uuid, jsonb, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_casar_con(uuid, jsonb, text) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_cobrar(movimiento, aplicaciones, notas) — un depósito sin cobro:
-- Edgar dice a qué facturas va (las que propuso la bandeja, u otras) y se
-- registra SU cobro con fn_cobro_registrar de c3, con este movimiento
-- (movimiento_id): la fecha, el monto y la cuenta son los del banco. Así
-- el depósito nunca va a ingreso: entra a 1110/1120 por factura, o de
-- anticipo de una obra ({"proyecto_id": …, "monto": …}). Con una sola
-- aplicación sin monto, es el del depósito.
--   _rpc('fn_banco_cobrar', { p_movimiento: '…', p_aplicaciones: [{ factura_id: 12 }] })
-- UN COBRO CON TARJETA, depositado NETO de su comisión (QuickBooks
-- Payments, Stripe, Square): {"comision": "29.30"} en la lista (sola, o
-- dentro de una aplicación). El cobro es por el BRUTO (la factura queda
-- cobrada entera: 1,000.00) y la comisión, un asiento del banco junto a él
-- (Dr 6130, la cuenta de los cargos del banco / Cr el banco), casados los
-- dos con el depósito (970.70). Antes no había cómo: aplicar los 1,000.00
-- fallaba («tienen que sumar lo mismo»), el botón de la bandeja dejaba la
-- factura abierta por 29.30 para siempre, y el descuento la llevaba contra
-- el ingreso (los ingresos ya no cuadraban con el bruto del 1099-K).
--   [{"factura_id": 12, "monto": "1000.00"}, {"comision": "29.30"}]
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_cobrar(p_movimiento uuid, p_aplicaciones jsonb, p_notas text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  v_apps  jsonb := p_aplicaciones;
  v_res   jsonb;
  v_c     cobros;
  v_medio text;
  v_com   numeric := 0;
  v_x     jsonb;
  v_i     int := 0;
  v_fee   text;
  v_anexo jsonb;
  v_lin   jsonb;
  v_libres text;
  v_sapps numeric;
  v_tope  numeric;
  v_proc  boolean := true;
  v_expl  text;
begin
  perform fn_banco_exigir_dueno();
  m := fn_banco_tomar(p_movimiento);
  if not fn_puente_es_banco(m.cuenta) or m.monto <= 0 then
    raise exception using errcode = 'MX008', message = 'Un cobro es un depósito: un movimiento que ENTRA a un banco.';
  end if;
  -- (Ronda 4c) EL CRITERIO: un depósito que nombra una cuenta de la empresa
  -- por su número no es el cobro de un cliente (fn_banco_cobro_propia): solo
  -- con su porqué en las notas.
  if fn_banco_limpio(p_notas) is null then
    perform fn_banco_cobro_propia(m, 'las notas (p_notas)');
  end if;
  -- (13-nov-2026, Fase 11b) UNA DEVOLUCIÓN DE GUSTO (el depósito que la
  -- bandeja propone con el motivo «nomina») no es el cobro de un cliente:
  -- solo con su porqué en las notas, como lo piden sus botones. Sin esto,
  -- pulsados tal cual, la factura de un cliente quedaba cobrada con el
  -- dinero de Gusto.
  if m.estado_motivo = 'nomina' and fn_banco_limpio(p_notas) is null then
    raise exception using errcode = 'MX008',
      message = 'Es un depósito de nómina (una devolución de Gusto): se casa desde Contabilidad → Nómina → Cargos de Gusto, '
                'contra lo que su nómina dejó a favor. Si de verdad es el cobro de un cliente, di por qué en las notas (p_notas).';
  end if;
  if jsonb_typeof(v_apps) is distinct from 'array' or jsonb_array_length(v_apps) = 0 then
    raise exception using errcode = '22023',
      message = 'Di a qué va el depósito: a una o varias facturas ({"factura_id": …}), o de anticipo de una obra ({"proyecto_id": …}).';
  end if;
  -- (Ronda 4: el depósito de los primeros 30 días con la apertura posteada
  -- y su conciliación sin confirmar puede ser el depósito en tránsito del
  -- 30-sep, que QuickBooks ya cobró: solo con su motivo, en las notas. Y,
  -- con la conciliación de apertura confirmada, el que es una de sus
  -- partidas en tránsito, igual: fn_banco_apertura_freno. Antes este
  -- camino no la miraba y el mismo dinero se cobraba dos veces.)
  perform fn_banco_apertura_freno(m, p_notas, 'registrarle un cobro', 'las notas (p_notas)');
  -- La COMISIÓN del procesador de tarjeta (si la hay): sale de la lista, y
  -- el cobro es por el bruto.
  for v_x in select value from jsonb_array_elements(v_apps) loop
    v_i := v_i + 1;
    if jsonb_typeof(v_x) = 'object' and v_x ? 'comision' then
      v_com := v_com + fn_puente_monto(v_x->>'comision', format('Aplicación %s: la comisión', v_i));
    end if;
  end loop;
  if v_com > 0 then
    select coalesce(jsonb_agg(x.v - 'comision' order by x.o), '[]'::jsonb) into v_apps
      from jsonb_array_elements(v_apps) with ordinality as x(v, o)
     where not (jsonb_typeof(x.v) = 'object' and x.v ? 'comision' and (select count(*) from jsonb_object_keys(x.v)) = 1);
    if jsonb_array_length(v_apps) = 0 then
      raise exception using errcode = '22023',
        message = 'Di a qué va el depósito además de su comisión: a una o varias facturas ({"factura_id": …}).';
    end if;
    v_fee := coalesce((select d.cuenta from banco_descriptores d where d.clave = 'cargo_banco'), '6130');
    if fn_puente_cuenta_mal(v_fee) is not null then
      raise exception using errcode = 'MX004', message = format('La comisión va a %s: %s.', v_fee, fn_puente_cuenta_mal(v_fee));
    end if;
  end if;
  if jsonb_array_length(v_apps) = 1 and not (v_apps->0 ? 'monto') then
    v_apps := jsonb_build_array((v_apps->0) || jsonb_build_object('monto', (m.monto + v_com)::text));
  end if;
  -- (Ronda 4) EL TOPE DE LA COMISIÓN: lo que se queda un procesador de
  -- tarjetas es una PARTE del cobro (menos que el depósito: MX005), y como
  -- mucho un 3.5 % más 0.30 de cada factura (lo que miran la propuesta y
  -- fn_banco_casar_con); por encima, solo con su motivo en las notas, y
  -- queda escrito en el asiento de la comisión (su porcentaje y su tope).
  -- Antes no tenía tope: un depósito de 100.00 cobraba entera una factura
  -- de 1,000.00 y mandaba 900.00 a 6130, sin motivo y en verde.
  if v_com > 0 then
    if v_com >= m.monto then
      raise exception using errcode = 'MX005',
        message = format('La comisión (%s) es lo que el procesador de tarjetas se quedó del cobro: tiene que ser menos que el depósito '
                         '(%s). Si el cliente pagó menos, es un pago parcial: di cuánto va a cada factura, sin comisión.', v_com,
                         m.monto);
    end if;
    select sum(round(0.035 * fn_puente_monto(x->>'monto', 'Una aplicación: el monto') + 0.30, 2)) into v_tope
      from jsonb_array_elements(v_apps) x
     where jsonb_typeof(x) = 'object' and x ? 'monto';
    if v_com > coalesce(v_tope, 0) and fn_banco_limpio(p_notas) is null then
      raise exception using errcode = 'MX008',
        message = format('La comisión (%s, el %s %% del cobro de %s) es más de lo que se queda un procesador de tarjetas (como mucho '
                         'un 3.5 %% más 0.30 de cada factura: %s). ¿El cliente pagó menos (un pago parcial)? Entonces di cuánto va a '
                         'cada factura, sin comisión. Si de verdad es la comisión, dilo en las notas (p_notas).', v_com,
                         round(100 * v_com / (m.monto + v_com), 2), m.monto + v_com, coalesce(v_tope, 0));
    end if;
    -- (y si el banco no nombra a ningún procesador —QuickBooks Payments,
    -- Stripe, Square…: fn_banco_procesador—, lo que falta puede ser un pago
    -- parcial: también con su motivo. Un Zelle de 970.70 no trae comisión.)
    v_proc := fn_banco_procesador(case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end);
    if not v_proc and fn_banco_limpio(p_notas) is null then
      raise exception using errcode = 'MX008',
        message = format('El depósito (%s «%s») no nombra a ningún procesador de tarjetas (QuickBooks Payments, Stripe, Square…): lo que '
                         'falta para %s puede ser un pago parcial (el cliente pagó menos), no una comisión. Si es un pago parcial, di '
                         'cuánto va a cada factura, sin comisión. Si de verdad es la comisión, dilo en las notas (p_notas).', m.monto,
                         coalesce(m.descripcion, ''), m.monto + v_com);
    end if;
  end if;
  -- (Ronda 4) Las facturas suman MÁS que el depósito, por lo que cabe en la
  -- comisión de un procesador de tarjetas, y no se dijo la comisión: se
  -- dice cómo (antes, el «tienen que sumar lo mismo» de c3 no lo nombraba,
  -- y repartir el neto dejaba las facturas abiertas por su comisión).
  if v_com = 0 and not exists (select 1 from jsonb_array_elements(v_apps) x where jsonb_typeof(x) <> 'object' or not (x ? 'monto')) then
    select sum(fn_puente_monto(x->>'monto', 'Una aplicación: el monto')),
           sum(round(0.035 * fn_puente_monto(x->>'monto', 'Una aplicación: el monto') + 0.30, 2))
      into v_sapps, v_tope
      from jsonb_array_elements(v_apps) x;
    if v_sapps > m.monto and v_sapps - m.monto <= v_tope then
      raise exception using errcode = 'MX008',
        message = format('Las facturas suman %s y el depósito es de %s: si es un cobro con tarjeta depositado neto (el lote del '
                         'procesador), lo que falta (%s) es su comisión: dilo en la lista ({"comision": "%s"}) y el cobro va por el '
                         'bruto, con la comisión a su cuenta. Si es un pago parcial, di cuánto va a cada factura.', v_sapps, m.monto,
                         v_sapps - m.monto, v_sapps - m.monto);
    end if;
  end if;
  -- (Ronda 4b) UN ANTICIPO DE OBRA cuando unas facturas abiertas explican
  -- el depósito entero: un cobro anotado o una factura por ese monto (la
  -- regla del cuadre 52, fn_banco_deposito_explicado), o, si el banco nombra
  -- a un procesador de tarjetas, el lote de una, dos o tres facturas por su
  -- bruto cuya diferencia cabe en sus comisiones (lo que propone la
  -- bandeja). Solo con su porqué en las notas: las facturas seguirían
  -- abiertas y el cliente, con un saldo a favor que no es. Antes entraba sin
  -- motivo aunque la bandeja propusiera las dos facturas del lote.
  if v_com = 0 and fn_banco_limpio(p_notas) is null
     and not exists (select 1 from jsonb_array_elements(v_apps) x where jsonb_typeof(x) <> 'object' or x ? 'factura_id') then
    v_expl := fn_banco_deposito_explicado(m);
    if v_expl is null
       and fn_banco_procesador(case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end) then
      with f as materialized (
             select (x->>'id')::bigint as id, x->>'num' as num, (x->>'s1')::numeric as s1
               from jsonb_array_elements(fn_banco_contexto_facturas()) x
              where coalesce((x->>'fecha')::date, m.fecha) <= m.fecha and (x->>'s1')::numeric > 0
                and (x->>'s1')::numeric <= m.monto * 1.04 + 1)
      select coalesce(
               (select format('la factura #%s cobrada con tarjeta (%s, neta de su comisión)', a.num, a.s1)
                  from f a
                 where a.s1 > m.monto and a.s1 - m.monto <= round(0.035 * a.s1 + 0.30, 2)
                 order by a.id limit 1),
               (select format('las facturas #%s y #%s cobradas con tarjeta (%s, netas de sus comisiones)', a.num, b.num, a.s1 + b.s1)
                  from f a join f b on b.id > a.id
                 where a.s1 + b.s1 > m.monto
                   and a.s1 + b.s1 - m.monto <= round(0.035 * a.s1 + 0.30, 2) + round(0.035 * b.s1 + 0.30, 2)
                 order by a.id, b.id limit 1),
               (select format('las facturas #%s, #%s y #%s cobradas con tarjeta (%s, netas de sus comisiones)', a.num, b.num, c.num,
                              a.s1 + b.s1 + c.s1)
                  from f a join f b on b.id > a.id join f c on c.id > b.id
                 where a.s1 + b.s1 + c.s1 > m.monto
                   and a.s1 + b.s1 + c.s1 - m.monto
                       <= round(0.035 * a.s1 + 0.30, 2) + round(0.035 * b.s1 + 0.30, 2) + round(0.035 * c.s1 + 0.30, 2)
                 order by a.id, b.id, c.id limit 1))
        into v_expl;
    end if;
    if v_expl is not null then
      -- (el verbo y el pronombre con lo que lo explica: un cobro, una
      -- factura o las facturas de un lote)
      raise exception using errcode = 'MX008',
        message = format('Este depósito lo %s %s: regístralo con %s (lo que propone la bandeja: fn_banco_cobrar con sus '
                         'facturas, o fn_banco_casar_con con su cobro, y la comisión aparte si la hay). Un anticipo de la obra '
                         'dejaría las facturas abiertas y al cliente con un saldo a favor que no es. Si de verdad es un anticipo, '
                         'dilo en las notas (p_notas).',
                         case when v_expl like 'las %' then 'explican' else 'explica' end, v_expl,
                         case when v_expl like 'las %' then 'ellas' when v_expl like 'la %' then 'ella' else 'él' end);
    end if;
  end if;
  -- (Ronda 4) UN COBRO YA ANOTADO, sin su depósito, de OTRO monto (no más
  -- de la mitad de diferencia), en la ventana de este (de 30 días antes a 3
  -- después): puede ser este mismo dinero (el cheque anotado por 2,500.00
  -- que era de 2,050.00; el cobro con tarjeta por el bruto, depositado
  -- neto). Registrar otro lo metería dos veces: se casa con él
  -- (fn_banco_casar_con con «comision» o «corrige»). Solo con lo que lo
  -- explique, en las notas.
  select string_agg(format('el del %s por %s%s', c.fecha, c.monto, coalesce(' (ref ' || c.referencia || ')', '')), '; '
                    order by abs(c.fecha - m.fecha), c.fecha)
    into v_libres
    from cobros c
   where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta and c.contabilizado_en is not null
     and c.monto <> m.monto and abs(c.monto - m.monto) <= 0.5 * greatest(c.monto, m.monto)
     and c.fecha between m.fecha - 30 and m.fecha + 3
     and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id = c.id)
     -- (su línea, libre: un cobro casado junto con otros —R2— no tiene
     -- movimiento escrito, pero ya tiene su depósito)
     and exists (select 1 from asiento_lineas l
                  where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta
                    and not exists (select 1 from banco_casado_lineas cl
                                     where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
  if v_libres is not null and fn_banco_limpio(p_notas) is null then
    raise exception using errcode = 'MX008',
      message = format('Hay cobros anotados sin su depósito, de otro monto: %s. Si este depósito es uno de ellos, cásalo con él '
                       '(fn_banco_casar_con con {"cobro": …}: neto de la comisión de la tarjeta, con "comision"; anotado por otro '
                       'monto, con "corrige": true y su motivo). Registrar otro metería el mismo dinero dos veces. Si de verdad '
                       'es otro, dilo en las notas (p_notas).', v_libres);
  end if;
  v_medio := case when m.cheque is not null or fn_banco_dice('cheque_devuelto', m.desc_norm) then 'cheque'
                  when m.desc_norm ~ 'ZELLE' then 'zelle'
                  when coalesce(m.tipo_banco, '') in ('DIRECTDEP', 'XFER') or m.desc_norm ~ '\mACH\M' then 'ach'
                  else 'deposito' end;
  begin
    v_res := fn_cobro_registrar(jsonb_strip_nulls(jsonb_build_object(
               'fecha', m.fecha::text, 'monto', (m.monto + v_com)::text, 'cuenta', m.cuenta,
               'medio', case when v_com > 0 then 'tarjeta' else v_medio end,
               'referencia', coalesce(m.cheque, m.id_externo), 'movimiento_id', m.id::text,
               'notas', coalesce(fn_banco_limpio(p_notas), 'Del banco: ' || coalesce(m.descripcion, ''))
                        || case when v_com > 0 then format(' (depositado neto de %s de comisión)', v_com) else '' end,
               'aplicaciones', v_apps)));
  exception when sqlstate 'MX008' then
    -- (Ronda 4: con el banco instalado, el cobro que ya está se CASA con
    -- este depósito; el «update cobros set movimiento_id» de c3 no lo
    -- casaba —el movimiento seguía pendiente—.)
    if sqlerrm like '%update cobros set movimiento_id%' then
      raise exception using errcode = 'MX008',
        message = format('%s Cásalo con este depósito: fn_banco_casar_con con {"cobro": "%s"}%s.',
                         split_part(sqlerrm, ' Cásalo con su movimiento', 1),
                         substring(sqlerrm from 'where id = ''([0-9a-f-]{36})'''),
                         case when v_com > 0 then format(' y "comision": "%s"', v_com) else '' end);
    end if;
    raise;
  end;
  select * into v_c from cobros where id = (v_res->>'cobro')::uuid;
  v_lin := fn_banco_lineas_de(v_c.contabilizado_en, m.cuenta);
  if v_com > 0 then
    -- (la comisión: un asiento del banco, «anexo» del cobro; se casa junto
    -- con él y, si el casado se deshace, se reversa con él)
    v_anexo := fn_banco_asiento('movimientos_banco', m.id::text, m.fecha,
                 format('Comisión del cobro con tarjeta (%s): %s', v_com, coalesce(m.descripcion, m.memo, '')),
                 jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', (-v_com)::text,
                                                                        'memo', left(m.descripcion, 200))),
                                   jsonb_strip_nulls(jsonb_build_object('cuenta', v_fee, 'monto', v_com::text,
                                                                        'memo', left('Comisión · ' || coalesce(m.descripcion, ''), 200)))),
                 fn_banco_proc(m, 'fn_banco_cobrar', 'R2 comisión del cobro con tarjeta')
                 || jsonb_build_object('anexo', 'comision', 'cobro', v_c.id)
                 -- (ronda 4: su porcentaje y su tope, y el motivo si pasa del
                 -- tope: el cuadre 52 los mira)
                 || jsonb_strip_nulls(jsonb_build_object('comision', v_com, 'bruto', m.monto + v_com, 'tope', v_tope,
                                                         'pct', round(100 * v_com / (m.monto + v_com), 2), 'procesador', v_proc,
                                                         'motivo_edgar', case when v_com > coalesce(v_tope, 0) or not v_proc
                                                                              then fn_banco_limpio(p_notas) end)));
    v_lin := v_lin || fn_banco_lineas_de((v_anexo->>'id')::uuid, m.cuenta);
  end if;
  perform fn_banco_casar_lineas(m.id, 'cobro', v_c.id::text, v_c.contabilizado_en, v_lin,
                                'R2 depósito = cobro (Edgar eligió a qué facturas va)'
                                || case when v_com > 0 then format(', neto de %s de comisión → %s', v_com, v_fee) else '' end,
                                false, false, p_notas);
  return fn_banco_resumen(p_movimiento) || jsonb_build_object('cobro', v_c.id)
         || case when v_anexo is not null then jsonb_build_object('comision', v_anexo->>'numero') else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_banco_cobrar(uuid, jsonb, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_cobrar(uuid, jsonb, text) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_pagar_proveedor(movimiento, proveedor, partidas) — el pago a un
-- proveedor (a cuenta, 2010): Dr 2010 por lo que se le debe / Cr el banco
-- (o la tarjeta con que se pagó). NUNCA a 5100: el gasto ya entró con sus
-- tickets. p_partidas nulo: lo más viejo primero (FIFO): primero lo que se
-- le debe SIN partida (lo que traía QuickBooks en la apertura, su A/P
-- Aging al 30-sep, menos lo que ya se le pagó sin partida: el statement de
-- septiembre), después sus partidas por fecha. O lo que Edgar elija:
--   [{"partida_tabla": "recibos", "partida_id": "123", "monto": "400.00"},
--    {"apertura": "CED-87001", "monto": "1850.00"}]
-- («apertura»: lo de QuickBooks, con la referencia que se quiera para el
-- memo). Antes el FIFO saltaba lo de QuickBooks: pagaba las facturas de
-- octubre (también la que seguía abierta) y decía «pagaste de más» con lo
-- de septiembre sin tocar. Lo que sobre del pago (más que todo lo que se
-- le debe) queda a favor con el proveedor, en 2010 sin partida y a su
-- nombre, y se dice.
-- Con un movimiento que ENTRA (un depósito, un abono): el REEMBOLSO del
-- proveedor, contra lo que tiene a favor de la empresa en 2010 (una
-- devolución a su cuenta, lo que se le pagó de más), lo más viejo primero:
-- Dr el banco / Cr 2010 a su nombre. Sin nada a favor, no cabe (MX008): es
-- la devolución de una compra que no está en su cuenta, y se clasifica
-- contra el costo de su obra con su motivo.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_pagar_proveedor(p_movimiento uuid, p_proveedor uuid, p_partidas jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  v_prov   proveedores;
  v_cxp    text := fn_puente_cuenta_de('cxp');
  v_motivo text;
  v_sobra  text;
  v_total  numeric;
  v_resto  numeric;
  v_lineas jsonb;
  v_x      numeric;
  v_sinp   numeric;
  v_abierto numeric;
  v_ap     numeric := 0;
  v_avisos jsonb := '[]'::jsonb;
  r        record;
  v_res    jsonb;
begin
  perform fn_banco_exigir_dueno();
  -- (Ronda 4) p_partidas también como objeto, con el MOTIVO que pide un
  -- pago que puede ser una partida en tránsito de la apertura:
  --   {"motivo": "…", "partidas": [ … ]}   ("partidas" nulo o sin poner: FIFO)
  -- (La firma no cambia: c2 la tiene en su reparto.)
  if jsonb_typeof(p_partidas) = 'object' then
    select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(p_partidas) k where k not in ('motivo', 'partidas');
    if v_sobra is not null or (p_partidas ? 'partidas' and jsonb_typeof(p_partidas->'partidas') not in ('array', 'null')) then
      raise exception using errcode = '22023',
        message = format('p_partidas como objeto lleva "motivo" y "partidas" (la lista, o nulo: FIFO)%s.',
                         coalesce('; sobra: ' || v_sobra, ''));
    end if;
    v_motivo := fn_banco_limpio(p_partidas->>'motivo');
    p_partidas := case when jsonb_typeof(p_partidas->'partidas') = 'array' then p_partidas->'partidas' end;
  end if;
  m := fn_banco_tomar(p_movimiento);
  select * into v_prov from proveedores where id = p_proveedor;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese proveedor.';
  end if;
  -- (Ronda 4: el cheque a un proveedor que QuickBooks ya pagó en septiembre
  -- —en circulación al 30-sep— no se paga otra vez contra 2010)
  perform fn_banco_apertura_freno(m, v_motivo,
                                  case when m.monto > 0 then 'aplicarlo como reembolso del proveedor'
                                       else 'aplicarlo a lo que se le debe al proveedor' end,
                                  'el motivo (p_partidas como {"motivo": "…", "partidas": …})');
  if m.monto > 0 then
    -- EL REEMBOLSO de un proveedor (dinero que ENTRA: el cheque de CED por
    -- una devolución, lo que se le pagó de más): va contra lo que tiene A
    -- FAVOR de la empresa en su cuenta por pagar (Dr el banco / Cr 2010 a
    -- su nombre), lo más viejo primero; nunca al costo otra vez (la
    -- devolución ya lo bajó). Antes esta función respondía que un pago es
    -- dinero que sale, y clasificarlo a 2010 mandaba aquí: un círculo sin
    -- salida. Si no tiene nada a favor, es la devolución de una compra que
    -- no está en su cuenta: se clasifica contra el costo de su obra, con su
    -- motivo (fn_banco_clasificar).
    if p_partidas is not null then
      raise exception using errcode = '22023',
        message = 'Un reembolso va contra lo que el proveedor tiene a favor, lo más viejo primero: sin p_partidas.';
    end if;
    v_total := m.monto;
    v_resto := v_total;
    v_lineas := jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                       'memo', left('Reembolso de ' || v_prov.nombre, 200))));
    for r in select l.partida_tabla, l.partida_id, sum(l.monto) as favor, min(a.fecha_contable) as desde
               from asiento_lineas l join asientos a on a.id = l.asiento_id
              where l.cuenta = v_cxp and l.tercero_tipo = 'proveedor' and l.tercero_id = p_proveedor::text
              group by l.partida_tabla, l.partida_id
             having sum(l.monto) > 0
              order by min(a.fecha_contable), l.partida_tabla nulls first, l.partida_id loop
      exit when v_resto <= 0;
      v_x := least(v_resto, r.favor);
      v_lineas := v_lineas || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                    'cuenta', v_cxp, 'monto', (-v_x)::text, 'tercero_tipo', 'proveedor', 'tercero_id', p_proveedor::text,
                    'partida_tabla', r.partida_tabla, 'partida_id', r.partida_id,
                    'memo', format('Reembolso de %s: contra lo que tenía a favor%s', v_prov.nombre,
                                   coalesce(' (' || r.partida_tabla || ' ' || r.partida_id || ')', '')))));
      v_resto := v_resto - v_x;
    end loop;
    if v_resto > 0 then
      raise exception using errcode = 'MX008',
        message = format('%s tiene %s a favor de la empresa en %s y el reembolso es de %s: no cabe. Si es la devolución de una compra '
                         'que no está en su cuenta (sin su nota de crédito), clasifícala contra el costo de su obra con su motivo '
                         '(fn_banco_clasificar); si es un cobro, fn_banco_cobrar.', v_prov.nombre, v_total - v_resto, v_cxp, v_total);
    end if;
    v_res := fn_banco_asiento('movimientos_banco', m.id::text, m.fecha, 'Reembolso de ' || v_prov.nombre, v_lineas,
                              fn_banco_proc(m, 'fn_banco_pagar_proveedor', 'R4 reembolso de un proveedor')
                              || jsonb_strip_nulls(jsonb_build_object('proveedor', jsonb_build_object('id', v_prov.id, 'nombre', v_prov.nombre),
                                                                      'motivo_edgar', v_motivo)));
    perform fn_banco_casar_lineas(m.id, 'pago_proveedor', p_proveedor::text, (v_res->>'id')::uuid,
                                  jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                  'R4 reembolso de un proveedor: contra lo que tenía a favor en ' || v_cxp, false, true, v_motivo);
    return fn_banco_resumen(p_movimiento);
  end if;
  if m.monto = 0 then
    raise exception using errcode = 'MX005', message = 'Un movimiento en cero no paga nada.';
  end if;
  v_total := -m.monto;
  v_resto := v_total;
  v_lineas := jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                     'memo', left('Pago a ' || v_prov.nombre, 200))));
  -- Lo que se le debe sin partida (lo de QuickBooks, neto de lo ya pagado
  -- sin partida) y lo abierto en total.
  select coalesce(-sum(l.monto), 0) into v_sinp
    from asiento_lineas l
   where l.cuenta = v_cxp and l.tercero_tipo = 'proveedor' and l.tercero_id = p_proveedor::text and l.partida_tabla is null;
  select v_sinp + coalesce(sum(q.saldo), 0) into v_abierto
    from (select -sum(l.monto) as saldo
            from asiento_lineas l
           where l.cuenta = v_cxp and l.tercero_tipo = 'proveedor' and l.tercero_id = p_proveedor::text and l.partida_tabla is not null
           group by l.partida_tabla, l.partida_id
          having sum(l.monto) < 0) q;
  if p_partidas is null then
    if v_sinp > 0 then
      v_x := least(v_resto, v_sinp);
      v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
                    'cuenta', v_cxp, 'monto', v_x::text, 'tercero_tipo', 'proveedor', 'tercero_id', p_proveedor::text,
                    'memo', format('Pago de lo que traía QuickBooks (apertura) de %s', v_prov.nombre)));
      v_resto := v_resto - v_x;
      v_ap := v_x;
    end if;
    for r in select l.partida_tabla, l.partida_id, -sum(l.monto) as saldo, min(a.fecha_contable) as desde
               from asiento_lineas l join asientos a on a.id = l.asiento_id
              where l.cuenta = v_cxp and l.tercero_tipo = 'proveedor' and l.tercero_id = p_proveedor::text
                and l.partida_tabla is not null
              group by l.partida_tabla, l.partida_id
             having sum(l.monto) < 0
              order by min(a.fecha_contable), l.partida_tabla, l.partida_id loop
      exit when v_resto <= 0;
      v_x := least(v_resto, r.saldo);
      v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
                    'cuenta', v_cxp, 'monto', v_x::text, 'tercero_tipo', 'proveedor', 'tercero_id', p_proveedor::text,
                    'partida_tabla', r.partida_tabla, 'partida_id', r.partida_id,
                    'memo', format('Pago de %s %s de %s', r.partida_tabla, r.partida_id, v_prov.nombre)));
      v_resto := v_resto - v_x;
    end loop;
  else
    if jsonb_typeof(p_partidas) <> 'array' or jsonb_array_length(p_partidas) = 0 then
      raise exception using errcode = '22023',
        message = 'p_partidas: una lista de {partida_tabla, partida_id, monto} (o {apertura, monto}: lo de QuickBooks), o nulo (FIFO).';
    end if;
    for r in select x.partida_tabla, x.partida_id, x.apertura,
                    fn_puente_monto(x.monto, format('El monto para %s', coalesce(x.partida_tabla || ' ' || x.partida_id,
                                                                                 'lo de QuickBooks'))) as monto,
                    (select -sum(l.monto) from asiento_lineas l
                      where l.cuenta = v_cxp and l.tercero_tipo = 'proveedor' and l.tercero_id = p_proveedor::text
                        and l.partida_tabla = x.partida_tabla and l.partida_id = x.partida_id) as saldo
               from jsonb_to_recordset(p_partidas) as x(partida_tabla text, partida_id text, apertura text, monto text) loop
      if r.partida_tabla is null and r.apertura is not null then
        -- Lo de QuickBooks (sin partida).
        if r.monto > v_sinp - v_ap then
          raise exception using errcode = 'MX008',
            message = format('A lo que traía QuickBooks de %s le quedan %s y se le aplican %s: no cabe.', v_prov.nombre,
                             v_sinp - v_ap, r.monto);
        end if;
        v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
                      'cuenta', v_cxp, 'monto', r.monto::text, 'tercero_tipo', 'proveedor', 'tercero_id', p_proveedor::text,
                      'memo', format('Pago de lo que traía QuickBooks (apertura%s) de %s',
                                     case when r.apertura not in ('true', 't') then ': ' || r.apertura else '' end, v_prov.nombre)));
        v_ap := v_ap + r.monto;
        v_resto := v_resto - r.monto;
        continue;
      end if;
      if coalesce(r.saldo, 0) <= 0 then
        raise exception using errcode = 'MX008',
          message = format('%s %s no es una partida abierta de %s en %s (lo que traía QuickBooks va con {"apertura": …}).',
                           r.partida_tabla, r.partida_id, v_prov.nombre, v_cxp);
      end if;
      if r.monto > r.saldo then
        raise exception using errcode = 'MX008',
          message = format('A %s %s de %s le quedan %s abiertos y se le aplican %s: no cabe.', r.partida_tabla, r.partida_id,
                           v_prov.nombre, r.saldo, r.monto);
      end if;
      v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
                    'cuenta', v_cxp, 'monto', r.monto::text, 'tercero_tipo', 'proveedor', 'tercero_id', p_proveedor::text,
                    'partida_tabla', r.partida_tabla, 'partida_id', r.partida_id,
                    'memo', format('Pago de %s %s de %s', r.partida_tabla, r.partida_id, v_prov.nombre)));
      v_resto := v_resto - r.monto;
    end loop;
    if v_resto < 0 then
      raise exception using errcode = 'MX008',
        message = format('Las partidas elegidas suman más (%s) que el pago (%s).', v_total - v_resto, v_total);
    end if;
  end if;
  if v_ap > 0 then
    v_avisos := v_avisos || to_jsonb(format('%s se aplicaron a lo que traía QuickBooks de %s (la apertura: su A/P Aging al 30-sep).',
                                            v_ap, v_prov.nombre));
  end if;
  if v_resto > 0 then
    v_lineas := v_lineas || jsonb_build_array(jsonb_build_object(
                  'cuenta', v_cxp, 'monto', v_resto::text, 'tercero_tipo', 'proveedor', 'tercero_id', p_proveedor::text,
                  'memo', format('A favor con %s (pagado de más que lo abierto)', v_prov.nombre)));
    v_avisos := v_avisos || to_jsonb(format(
                  'El pago (%s) es más que todo lo que se le debe a %s (%s, lo de QuickBooks incluido)%s: %s quedan a favor con el '
                  'proveedor en %s, a su nombre (sin partida). Si pagaste algo que todavía no está en la app, sube su factura o su '
                  'ticket.', v_total, v_prov.nombre, greatest(v_abierto, 0),
                  case when p_partidas is not null and v_total - v_resto < v_abierto then ' o que lo que elegiste' else '' end,
                  v_resto, v_cxp));
  end if;
  v_res := fn_banco_asiento('movimientos_banco', m.id::text, m.fecha, 'Pago a ' || v_prov.nombre, v_lineas,
                            fn_banco_proc(m, 'fn_banco_pagar_proveedor', 'R4 pago a proveedor')
                            || jsonb_strip_nulls(jsonb_build_object('proveedor', jsonb_build_object('id', v_prov.id, 'nombre', v_prov.nombre),
                                                                    'motivo_edgar', v_motivo)));
  perform fn_banco_casar_lineas(m.id, 'pago_proveedor', p_proveedor::text, (v_res->>'id')::uuid,
                                jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                'R4 pago a proveedor: a lo que se le debe en ' || v_cxp || case when p_partidas is null then ' (FIFO)'
                                                                                           else ' (lo que eligió Edgar)' end,
                                false, true, v_motivo);
  return fn_banco_resumen(p_movimiento)
         || jsonb_strip_nulls(jsonb_build_object('aviso', case when jsonb_array_length(v_avisos) > 0
                                                               then (select string_agg(x, ' ') from jsonb_array_elements_text(v_avisos) x) end,
                                                 'a_quickbooks', case when v_ap > 0 then v_ap end));
end $$;
revoke execute on function public.fn_banco_pagar_proveedor(uuid, uuid, jsonb) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_pagar_proveedor(uuid, uuid, jsonb) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_transferencia(movimiento, cuenta, motivo) — dinero entre
-- cuentas propias cuando solo llegó un lado (el pago de la Amex visto en
-- Chase, el pase a la reserva): UN asiento, sin gasto (Dr 2100-x / Cr
-- 1010; Dr 1030 / Cr 1010), con la fecha del movimiento. El movimiento
-- queda «en tránsito» hasta que llegue el otro lado, que casa solo con
-- ESTE asiento (nunca otro). Si el otro lado ya está pendiente, casa ya.
-- Si el asiento que espera ESTE lado ya está en el libro (el otro lado se
-- confirmó antes, o casó con su pareja), no se postea otro (MX008): se
-- casa con él (fn_banco_casar_con), salvo que Edgar diga en el motivo que
-- de verdad es otra transferencia. Antes, con el otro lado a más de 3
-- días (un ACH a otro banco), la bandeja solo ofrecía otra transferencia
-- y el mismo dinero entraba dos veces. Ese asiento se busca a 10 días o
-- menos SIN mirar la dirección (la del cruce, fn_banco_ventana, es para
-- casar solo; aquí se trata de no postear dos veces): antes se buscaba en
-- la misma ventana del cruce, y el pago de la Amex de un viernes que
-- Chase cobraba el martes no la veía y entraba otra vez, sin motivo.
-- La fecha del asiento, nunca dentro de una conciliación confirmada de
-- sus dos cuentas (fn_banco_tr_fecha): el abono de la Amex del 30-oct
-- confirmado «desde 1010» con el Chase al 31-oct ya confirmado va el
-- 1-nov (Chase lo cobró después), no el 30-oct por detrás de octubre.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_transferencia(p_movimiento uuid, p_cuenta text, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  v_res   jsonb;
  v_otro  text;
  v_otro_as text;
  v_tipo  text;
  v_tipo2 text;
  v_senal boolean;
  v_trf   jsonb;
  v_f2    date;
  v_ol    jsonb;
  v_mot   jsonb;
begin
  perform fn_banco_exigir_dueno();
  -- (la cuenta como la dice Edgar: la del plan o su código corto, '2013')
  p_cuenta := fn_banco_cuenta_resolver(p_cuenta);
  m := fn_banco_tomar(p_movimiento);
  -- (Ronda 4d: el cobro que la app registró con este movimiento ya lo tiene
  -- en el libro: se anula antes, o se casa con él)
  v_otro := fn_banco_cobro_reclama(m.id);
  if v_otro is not null then
    raise exception using errcode = 'MX008',
      message = format('La app registró %s con este movimiento: su asiento ya tiene este dinero. Si no es su cobro (es este pase), '
                       'anúlalo antes (fn_cobro_anular, con su motivo) y confírmalo después; si de verdad es el cobro, cásalo con él '
                       '(fn_banco_casar_con con {"cobro": …}, con su motivo).', v_otro);
  end if;
  -- (Ronda 4: la partida en tránsito de la apertura —el pago de la tarjeta
  -- del 29-sep que Chase cobró el 1-oct— no se postea otra vez)
  perform fn_banco_apertura_freno(m, p_motivo, 'postearlo como transferencia', 'el motivo (p_motivo)');
  if p_cuenta is null or p_cuenta = m.cuenta or not fn_banco_es_propia(p_cuenta) then
    raise exception using errcode = 'MX004',
      message = format('Una transferencia va a OTRA cuenta propia con estado de cuenta (un banco 10xx o una tarjeta de la empresa); '
                       '%s no lo es. La caja chica no es una transferencia: es la respuesta al retiro de cajero (fn_banco_clasificar '
                       'con %s).', coalesce(p_cuenta, 'nula'), fn_banco_caja());
  end if;
  if fn_puente_cuenta_mal(p_cuenta) is not null then
    raise exception using errcode = 'MX004', message = fn_puente_cuenta_mal(p_cuenta);
  end if;
  -- SU SEÑAL, del lado de este movimiento (su descripción del banco, NAME):
  -- un pase entre bancos dice transferencia (o el banco lo da como XFER);
  -- el pago de una tarjeta, visto en el banco, nombra al emisor o los 4
  -- últimos de esa tarjeta; visto en la tarjeta, dice que es un pago. Sin
  -- ella, solo con su motivo escrito: un abono en la tarjeta que no dice
  -- pago es casi siempre la devolución de una compra, y un cargo del banco
  -- que no nombra a nadie, una domiciliación (la luz, el seguro). Antes se
  -- posteaban igual: el costo no bajaba y 1010 quedaba con un cargo «en
  -- circulación» que el banco no iba a traer nunca, y las dos
  -- conciliaciones se confirmaban. (Una tarjeta que manda dinero a un banco,
  -- un adelanto de efectivo, siempre con motivo.)
  -- (Ronda 4) La otra cuenta que nombra el banco no es esta, o esta es un
  -- banco que nunca trajo su estado de cuenta: solo con su motivo. (Ronda
  -- 4b: también si nombra una cuenta personal de Edgar dada de alta, o un
  -- número que no se conoce: se dice cómo darlo de alta.)
  -- (Ronda 4c) Las dos cosas, y lo pendiente de p_cuenta que dice que el
  -- dinero fue a otro sitio, con EL CRITERIO y en UNA función que la bandeja
  -- usa igual para marcar su botón (fn_banco_transferencia_motivo): ningún
  -- «A …» o «Desde …» sin «pide_motivo» se frena aquí.
  v_tipo := fn_banco_tipo_cuenta(m.cuenta);
  v_tipo2 := fn_banco_tipo_cuenta(p_cuenta);
  v_ol := fn_banco_otro_lado(m);
  v_mot := fn_banco_transferencia_motivo(m, p_cuenta, v_ol);
  if v_mot is not null and fn_banco_limpio(p_motivo) is null then
    raise exception using errcode = 'MX008',
      message = case when v_mot->>'que' = 'senal' and v_tipo = 'tarjeta' and m.monto > 0
                     then format('Un abono en la tarjeta que no dice que es un pago («%s») es casi siempre la devolución de una compra: '
                                 'clasifícala contra la cuenta y la obra de su gasto (fn_banco_clasificar), y el costo baja una vez. '
                                 'Como transferencia, %s quedaría con un cargo en circulación que el banco no va a traer nunca. Si de '
                                 'verdad fue un pago a la tarjeta, dilo en el motivo.', coalesce(m.descripcion, ''), p_cuenta)
                     when v_mot->>'que' = 'senal' and v_tipo = 'tarjeta'
                     then 'Una tarjeta que manda dinero a un banco (un adelanto de efectivo) no se supone: si de verdad lo es, dilo en '
                          'el motivo.'
                     when v_mot->>'que' = 'senal'
                     then format('«%s» no dice que sea dinero entre cuentas propias (ni transferencia, ni el emisor o los 4 últimos '
                                 'de la tarjeta): una domiciliación (la luz, el seguro) es un gasto y se clasifica. Si de verdad es '
                                 'una transferencia a %s, dilo en el motivo.', coalesce(m.descripcion, ''), p_cuenta)
                     when v_mot->>'que' = 'contrapartida'
                     then format('No se postea como transferencia con %s sin su motivo: %s. Si este dinero de verdad salió de (o llegó '
                                 'a) %s por otro movimiento que todavía no llega, dilo en el motivo.', p_cuenta, v_mot->>'texto',
                                 p_cuenta)
                     else format('No se postea como transferencia a %s sin su motivo: %s. Si es la cuenta personal de Edgar, es una '
                                 'distribución (3200) o un préstamo (al accionista, 1130; del accionista, 2900), o una aportación '
                                 '(3100): fn_banco_clasificar (dala de alta con fn_banco_cuenta_personal y entra sin motivo). Si es una '
                                 'cuenta de la empresa que todavía no trajo su estado de cuenta (la reserva recién abierta, una tarjeta '
                                 'nueva, la línea de crédito), da de alta su número (un lote vacío con "confirmo_cuenta": true, o '
                                 'fn_tarjeta_alta). Si de verdad es %s, dilo en el motivo.', p_cuenta, v_mot->>'texto', p_cuenta) end;
  end if;
  -- (Ronda 4b) SU OTRO LADO YA SE CLASIFICÓ: en p_cuenta, el movimiento por
  -- el mismo dinero con el signo contrario (a 10 días o menos), que dice
  -- transferencia o pago, se casó como clasificado (una distribución, un
  -- gasto). Otra transferencia dejaría a p_cuenta con una línea que su
  -- banco no va a traer nunca: se des-casa aquel (fn_banco_descasar, con su
  -- motivo) y los dos casan solos. Solo con su motivo.
  -- (Ronda 4d: también casado como el cobro de un cliente —el que la app
  -- registró con su movimiento—: des-cásalo y anula su cobro)
  select string_agg(format('%s del %s por %s («%s», %s, %s)', x.id, x.fecha, x.monto, coalesce(x.descripcion, ''),
                           case when x.casado_clase = 'cobro' then 'casado como el cobro de un cliente: después anula su cobro'
                                else 'clasificado a ' || (select string_agg(distinct l.cuenta, ', ') from asiento_lineas l
                                                           where l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta) end,
                           a.numero), '; '
                    order by abs(x.fecha - m.fecha), x.fecha)
    into v_otro
    from movimientos_banco x
    join asientos a on a.id = x.asiento_id
   where x.cuenta = p_cuenta and x.estado = 'casado' and x.casado_clase in ('clasificado', 'cobro') and x.monto = -m.monto
     and x.fecha between m.fecha - 10 and m.fecha + 10
     and (coalesce(x.tipo_banco, '') = 'XFER' or fn_banco_dice('transferencia', x.desc_norm) or fn_banco_dice('pago_tarjeta', x.desc_norm)
          or fn_banco_dice('pago_recibido', x.desc_norm))
     -- (ronda 4c: solo si los dos lados no se contradicen: EL CRITERIO)
     and fn_banco_lados(v_ol, m.cuenta, fn_banco_otro_lado(x), x.cuenta)->>'contradice' is null;
  if v_otro is not null and fn_banco_limpio(p_motivo) is null then
    raise exception using errcode = 'MX008',
      message = format('En %s, su otro lado ya se casó como otra cosa: el movimiento %s. Si es este mismo dinero, des-casa aquel '
                       '(fn_banco_descasar, con su motivo: su asiento se reversa) y los dos casan solos como una transferencia. Otra '
                       'transferencia dejaría a %s con una línea que su banco no va a traer nunca. Si de verdad es otro dinero, dilo '
                       'en el motivo.', p_cuenta, v_otro, p_cuenta);
  end if;
  -- (Ronda 4d) Y SU OTRO LADO, PENDIENTE, LO REGISTRÓ LA APP COMO EL COBRO
  -- DE UN CLIENTE (c3 con su movimiento; EL CRITERIO no lo dejó casar solo):
  -- se anula ese cobro y los dos casan solos. Antes «A 1030» entraba sin
  -- motivo y 1030 tenía el mismo dinero dos veces (el cobro y el pase).
  v_otro := null;
  select string_agg(format('%s del %s por %s («%s»), que la app registró como el cobro del %s por %s (%s)', x.id, x.fecha, x.monto,
                           coalesce(x.descripcion, ''), c.fecha, c.monto, c.id), '; ' order by abs(x.fecha - m.fecha), x.fecha)
    into v_otro
    from movimientos_banco x
    join cobros c on c.movimiento_id = x.id::text and c.estado = 'vigente'
   where x.cuenta = p_cuenta and x.estado = 'pendiente' and x.monto = -m.monto
     and x.fecha between m.fecha - 10 and m.fecha + 10
     and (coalesce(x.tipo_banco, '') = 'XFER' or fn_banco_dice('transferencia', x.desc_norm) or fn_banco_dice('pago_tarjeta', x.desc_norm)
          or fn_banco_dice('pago_recibido', x.desc_norm))
     and fn_banco_lados(v_ol, m.cuenta, fn_banco_otro_lado(x), x.cuenta)->>'contradice' is null;
  if v_otro is not null and fn_banco_limpio(p_motivo) is null then
    raise exception using errcode = 'MX008',
      message = format('En %s, su otro lado lo registró la app como el cobro de un cliente: el movimiento %s. Si es este mismo dinero, '
                       'anula ese cobro (fn_cobro_anular, con su motivo) y los dos casan solos como una transferencia. Otra '
                       'transferencia dejaría a %s con el mismo dinero dos veces (el cobro y el pase). Si de verdad es otro dinero, '
                       'dilo en el motivo.', p_cuenta, v_otro, p_cuenta);
  end if;
  v_otro := null;
  select string_agg(format('%s del %s', l.numero, l.fdoc), ', ' order by l.fdoc, l.numero), min(l.asiento_id::text)
    into v_otro, v_otro_as
    from fn_banco_lineas_libres(array[m.cuenta], m.fecha - 15) l
   where l.tr and l.monto = m.monto and l.fdoc between m.fecha - 10 and m.fecha + 10;
  if v_otro is not null and fn_banco_limpio(p_motivo) is null then
    raise exception using errcode = 'MX008',
      message = format('Ya está en el libro la transferencia que espera este lado (%s): es su otro lado (el banco la trae unos días '
                       'antes o después: un fin de semana, un festivo). Cásalo con ella (fn_banco_casar_con con {"asiento": "%s"}); '
                       'otra transferencia pondría el mismo dinero dos veces. Si de verdad es otra, dilo en el motivo.', v_otro,
                       v_otro_as);
  end if;
  -- (Ronda 4: si el otro lado YA está pendiente en esa cuenta, su fecha
  -- cuenta: el asiento va con la del primero y no deja partido su estado
  -- de cuenta; antes «A 2100-2009» desde Chase el 2-nov fechaba el pago el
  -- 2-nov y el abono de la Blue del 31-oct quedaba casado después de su
  -- corte.)
  select x.fecha into v_f2
    from movimientos_banco x
   where x.cuenta = p_cuenta and x.estado = 'pendiente' and x.monto = -m.monto and x.fecha between m.fecha - 10 and m.fecha + 10
     and x.fecha >= fn_puente_corte() and (x.posible_duplicado_de is null or x.duplicado = 'no_es_el_mismo')
   order by abs(x.fecha - m.fecha), x.fecha
   limit 1;
  v_trf := fn_banco_tr_fecha(m.fecha, m.cuenta, v_f2, p_cuenta, m.monto);
  if v_trf ? 'bloqueo' then
    raise exception using errcode = 'MX008', message = format('No se postea todavía: %s.', v_trf->>'bloqueo');
  end if;
  v_res := fn_banco_asiento('movimientos_banco', m.id::text, (v_trf->>'fecha')::date,
             format('Transferencia entre cuentas propias: %s → %s (%s)',
                    case when m.monto < 0 then m.cuenta else p_cuenta end, case when m.monto < 0 then p_cuenta else m.cuenta end,
                    coalesce(m.descripcion, '')),
             jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                    'memo', left(m.descripcion, 200))),
                               jsonb_build_object('cuenta', p_cuenta, 'monto', (-m.monto)::text,
                                                  'memo', 'El otro lado: llega en el estado de cuenta de ' || p_cuenta)),
             fn_banco_proc(m, 'fn_banco_transferencia', 'R3 transferencia (un lado; Edgar la confirmó)')
             || jsonb_strip_nulls(jsonb_build_object('motivo_edgar', fn_banco_limpio(p_motivo), 'fecha_nota', v_trf->>'nota',
                                                     'fecha_por', v_trf->'por')));
  perform fn_banco_casar_lineas(m.id, 'transferencia', p_cuenta, (v_res->>'id')::uuid,
                                jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                'R3 transferencia: Edgar la confirmó; el otro lado casa solo con este asiento', false, true, p_motivo);
  -- El otro lado, si ya llegó (sin proponer nada: solo lo que casa solo;
  -- un ACH tarda días).
  perform fn_banco_casar_interno(p_cuenta, m.fecha - 10, null, false);
  return fn_banco_resumen(p_movimiento);
end $$;
revoke execute on function public.fn_banco_transferencia(uuid, text, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_transferencia(uuid, text, text) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_clasificar(movimiento, líneas, motivo) — lo que no casó con
-- nada: Edgar dice de qué es, y se postea (camino puente, origen
-- movimientos_banco) su línea en el banco contra estas:
--   [{"cuenta": "5100", "monto": "60.00", "proyecto_id": "…", "cost_code": "08-ROUGH",
--     "co": "…", "fase": "…", "memo": "…", "tercero_tipo": "…", "tercero_id": "…"}, …]
-- «monto» es la PARTE DEL MOVIMIENTO que va a esa cuenta, en positivo (la
-- base pone el signo: un cargo va al debe, un abono al haber); una sola
-- línea sin monto lleva el movimiento entero; varias suman el movimiento al
-- centavo. Lo que NO se deja (cada uno dice su camino):
--   · lo que casa con algo que ya está en el libro (un ticket, un cobro,
--     el otro lado de una transferencia), en la ventana del cruce (la
--     fecha de la COMPRA, no la del banco: la Amex postea días después):
--     se casa, no se clasifica (entraría dos veces). Lo que PUEDE ser (un
--     cheque del mismo monto emitido hasta 60 días antes, sin su número en
--     el libro) o una cuota del préstamo ya registrada que espera su cargo:
--     solo con su motivo escrito;
--   · un depósito a ingreso (40xx) o a lo que se cobra (1110, 1120): un
--     depósito de un cliente es un cobro (fn_banco_cobrar). A otros
--     ingresos (49xx), tampoco sin su motivo escrito: los intereses del
--     banco van a 4910 cuando el banco dice que lo son (tipo INT o su
--     descriptor), y la venta de un activo (4920) va con su baja (una línea
--     a 15xx). Y si la bandeja propone un cobro o una factura que lo
--     explica, cualquier otra cuenta pide su motivo;
--   · 2010 (fn_banco_pagar_proveedor), otra cuenta propia
--     (fn_banco_transferencia) y la mano de obra (solo el journal de
--     nómina, f11);
--   · la nómina (Gusto) o un pago a un proveedor con partidas abiertas
--     contra un costo o un gasto: solo con su motivo escrito (una cuota de
--     Gusto es un gasto de software; una compra de contado sin ticket en
--     un supply, un costo), porque así es como se cuela dos veces.
-- Un cargo personal en la tarjeta de la empresa no se ignora: va a 3200
-- (f07, regla b: o a 1130 si Edgar lo devuelve).
-- (9-dic, C-F28) EL CANDADO DEL PRESTAMISTA: lo que el banco dice que es de
-- un prestamista no entra por aquí como un gasto, algo personal o un pago
-- por trabajo. Lo decide la Bandeja nueva (c17: fn_bandeja_freno_c8, por su
-- nombre y solo si está), y lo que diga se lanza como MX008, antes de mirar
-- nada más; un motivo escrito no lo levanta. No se pregunta cuando quien
-- llama es la propia Bandeja nueva (fn_bandeja_hacer, en la pila de
-- llamadas: ya lo frenó ella, con su porqué). Ver «C-F28», arriba.
-- (24-dic-2026, C-F47) CON SUS GASTOS DE OPERACIONES: {"recibo": N}, un
-- gasto (C-F43), o de 2 a 20 líneas así, una por gasto, si HOY suman el cargo
-- al centavo (fn_banco_suma): cada una a la cuenta, la obra y el CO de su
-- gasto. El que ya está en el libro por su recibo no se toca: el asiento
-- lleva solo lo que falta y el cargo casa con las dos cosas. Sin esas líneas,
-- el cargo que es una suma pide su motivo. Ver «C-F47 A C-F50», arriba.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_clasificar(p_movimiento uuid, p_lineas jsonb, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  v_l      jsonb;
  v_i      int := 0;
  v_n      int;
  v_sobra  text;
  v_monto  numeric;
  v_suma   numeric := 0;
  v_lineas jsonb;
  v_c      cuentas;
  v_signo  int;
  v_res    jsonb;
  v_cand   text;
  v_motivo text := fn_banco_limpio(p_motivo);
  v_cxc    text := fn_puente_cuenta_de('cxc');
  v_ret    text := fn_puente_cuenta_de('retencion_cxc');
  v_cxp    text := fn_puente_cuenta_de('cxp');
  v_costo  boolean := false;
  v_debil  text;
  v_cuota  text;
  v_tipo   text;
  v_4920   boolean := false;
  v_baja   boolean := false;
  v_intc   text := coalesce((select d.cuenta from banco_descriptores d where d.clave = 'interes'), '4910');
  v_ap     jsonb;
  v_otro   text;
  v_otro_l jsonb;
  v_fac    facturas;
  v_fac_abierto numeric;
  v_bdj    text;
  v_ol     jsonb;
  v_personal boolean := false;
  v_acc    text;
  v_noacc  int;
  v_expl   text;
  v_contr  text;
  v_pila   text;
  v_freno  text;
  v_rid    bigint;
  v_exacto boolean := false;
  v_sfr    recibos;
  v_sfk    cuentas;
  v_sf     jsonb;
  v_sfc    jsonb;
  v_rids   bigint[] := '{}';
  v_nl     jsonb := '[]'::jsonb;
  v_enl    jsonb := '[]'::jsonb;
  v_falt   bigint[] := '{}';
  v_casa   jsonb := '[]'::jsonb;
  v_ya     numeric := 0;
begin
  perform fn_banco_exigir_dueno();
  m := fn_banco_tomar(p_movimiento);
  if jsonb_typeof(p_lineas) is distinct from 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception using errcode = '22023', message = 'Di de qué es: una lista de líneas ({"cuenta": "…", …}).';
  end if;
  -- (20-dic-2026, C-F43) CON SU GASTO DE OPERACIONES SIN FOTO. Una sola línea
  -- {"recibo": N} (y "exacto": true cuando entra solo): este CARGO es la
  -- compra que Edgar anotó en Operaciones sin foto (recibos.estado =
  -- 'sin_foto'), y se registra con la cuenta de su categoría, su obra y su
  -- CO. La cuenta, la obra y el CO son los del gasto: si llegan otros, no
  -- se registra. El recibo queda quieto, con sus candados, ANTES de
  -- escribir nada: el mismo orden que su puente (la fila del recibo, sus
  -- candados, el libro), así la foto que se sube en ese instante espera en
  -- vez de cruzarse. Aquí la línea pasa a ser una línea normal (la cuenta,
  -- la obra, el CO, su nota): todos los frenos de abajo la miran como a
  -- cualquier otra. LA REGLA (que ese gasto cuadra con este cargo, y con
  -- «exacto» que es el único) se mira más abajo, con la propuesta ya al día.
  if exists (select 1 from jsonb_array_elements(p_lineas) x where jsonb_typeof(x) = 'object' and (x ? 'recibo' or x ? 'exacto')) then
    -- (C-F47) UNA línea por gasto: uno solo ({"recibo": N}), o los que SUMAN el cargo (de 2 a 20, y nunca con «exacto»)
    v_n := jsonb_array_length(p_lineas);
    if v_n > 20 or m.monto >= 0
       or exists (select 1 from jsonb_array_elements(p_lineas) y
                   where jsonb_typeof(y) <> 'object' or coalesce(y->>'recibo', '') !~ '^-?[0-9]{1,18}$'
                      or (v_n > 1 and y ? 'exacto')
                      or exists (select 1 from jsonb_object_keys(y) k where k not in ('recibo', 'exacto', 'cuenta', 'proyecto_id', 'co')))
       or (select count(distinct y->>'recibo') from jsonb_array_elements(p_lineas) y) <> v_n then
      raise exception using errcode = '22023',
        message = 'Con sus gastos de Operaciones se registra un CARGO, con una línea por gasto: {"recibo": N} (la cuenta, la obra y el '
                  'CO son los de ese gasto; sin monto, tercero ni factura).';
    end if;
    v_rid := (select min((y->>'recibo')::bigint) from jsonb_array_elements(p_lineas) y);
    v_exacto := coalesce(p_lineas->0->>'exacto', '') = 'true';
    -- (c3 tiene que saber leer el enlace: con el de antes, la foto que llegara después metería ese gasto otra vez; y la regla es
    -- de la Bandeja nueva, c17, que se pega después de esta capa: se la llama por su nombre)
    if fn_puente_version() < 2026122001 or to_regprocedure('public.fn_puente_recibo_en_banco(bigint)') is null
       or to_regprocedure('public.fn_bandeja_sin_foto(uuid)') is null then
      raise exception using errcode = 'MX008',
        message = 'Registrar un cargo con su gasto de Operaciones sin foto pide el c3-puentes.sql y la Bandeja (c17-bandeja.sql) del '
                  '20-dic-2026 o posteriores: pégalos antes (con el c3 de antes, la foto que llegara después metería ese gasto otra vez).';
    end if;
    -- (los gastos, en el orden de su número: los candados siempre en el mismo orden)
    for v_l in select y from jsonb_array_elements(p_lineas) y order by (y->>'recibo')::bigint loop
      v_rids := v_rids || (v_l->>'recibo')::bigint;
      select * into v_sfr from recibos where id = v_rids[cardinality(v_rids)] for update;
      if not found then
        raise exception using errcode = 'MX008', message = format('El gasto %s de Operaciones ya no existe.', v_rids[cardinality(v_rids)]);
      end if;
      perform fn_puente_recibo_candados(v_rids[cardinality(v_rids)]);
      select k.* into v_sfk
        from mapeo_categoria_recibo mc
        join cuentas k on k.codigo = mc.cuenta
       where mc.categoria = fn_puente_normalizar(v_sfr.categoria);
      if v_sfk.codigo is null or fn_puente_cuenta_gasto_mal(v_sfk.codigo) is not null then
        raise exception using errcode = 'MX008',
          message = format('El gasto %s de Operaciones no tiene una cuenta de gasto por su categoría («%s»): corrígela en el gasto.', v_rids[cardinality(v_rids)],
                           coalesce(v_sfr.categoria, 'sin categoría'));
      end if;
      if (v_l ? 'cuenta' and (v_l->>'cuenta') is distinct from v_sfk.codigo)
         or (v_l ? 'proyecto_id' and (v_l->>'proyecto_id') is distinct from nullif(btrim(v_sfr.proyecto_id), ''))
         or (v_l ? 'co' and (v_l->>'co') is distinct from nullif(btrim(v_sfr.co), '')) then
        raise exception using errcode = 'MX008',
          message = format('Con el gasto %s de Operaciones, la cuenta, la obra y el CO son los de ese gasto (%s, %s%s), y llegaron otros: '
                           'vuelve a abrir su tarjeta.', v_rids[cardinality(v_rids)], v_sfk.codigo, coalesce(nullif(btrim(v_sfr.proyecto_id), ''), 'sin obra'),
                           coalesce(', CO ' || nullif(btrim(v_sfr.co), ''), ''));
      end if;
      -- (C-F47) EL QUE YA ESTÁ EN EL LIBRO POR SU RECIBO NO SE TOCA: el cargo casa además con su línea, y aquí entra solo lo que falta.
      -- Reversarlo movería un mes que quizá ya está conciliado (o cerrado)
      if v_n > 1 and v_sfr.contabilizado_en is not null then
        select jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden)) into v_sfc
          from (select x.asiento_id, x.orden from asiento_lineas x
                 where x.asiento_id = v_sfr.contabilizado_en and x.cuenta = m.cuenta and x.monto = -round(v_sfr.total, 2)
                 order by x.orden limit 1) l;
        if v_sfc is null then
          raise exception using errcode = 'MX008',
            message = format('El gasto %s de Operaciones ya está en el libro, y no en la cuenta de este cargo (%s). Míralo en su tarjeta de la '
                             'Bandeja.', v_sfr.id, m.cuenta);
        end if;
        v_casa := v_casa || v_sfc;
        v_ya := v_ya + round(v_sfr.total, 2);
        continue;
      end if;
      v_falt := v_falt || v_sfr.id;
      v_nl := v_nl || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
        'cuenta', v_sfk.codigo, 'monto', case when v_n > 1 then round(v_sfr.total, 2)::text end,
        'proyecto_id', case when v_sfk.regla_obra <> 'prohibida' then nullif(btrim(v_sfr.proyecto_id), '') end,
        'co', case when v_sfk.regla_obra <> 'prohibida' then nullif(btrim(v_sfr.co), '') end,
        'memo', left(concat_ws(' · ', case when v_sfr.estado = 'sin_foto' then 'Gasto de Operaciones sin foto' else 'Gasto de Operaciones' end,
                               'recibo ' || v_sfr.id, nullif(btrim(v_sfr.proveedor), ''),
                               nullif(left(btrim(regexp_replace(coalesce(v_sfr.notas, ''), '\s+', ' ', 'g')), 80), ''),
                               case when v_sfk.regla_obra = 'prohibida' then 'obra ' || nullif(btrim(v_sfr.proyecto_id), '') end), 200))));
      v_enl := v_enl || jsonb_build_array(jsonb_build_object(
        'recibo', v_sfr.id, 'orden', cardinality(v_falt) + 1, 'monto', (case when v_n > 1 then round(v_sfr.total, 2) else abs(m.monto) end)::text,
        'documento', jsonb_strip_nulls(jsonb_build_object(
          'total', round(v_sfr.total, 2)::text, 'fecha', coalesce(v_sfr.fecha, fn_fecha_miami(v_sfr.creado)),
          'proyecto_id', nullif(btrim(v_sfr.proyecto_id), ''), 'co', nullif(btrim(v_sfr.co), ''),
          'categoria', fn_puente_normalizar(v_sfr.categoria), 'proveedor', nullif(btrim(v_sfr.proveedor), ''),
          'ultimos4', fn_puente_ultimos4(v_sfr.ultimos4), 'metodo_pago', fn_puente_normalizar(v_sfr.metodo_pago)))));
    end loop;
    if v_nl = '[]'::jsonb then
      raise exception using errcode = 'MX008',
        message = 'Esos gastos ya están todos en el libro, cada uno por su recibo: este cargo se casa con ellos (fn_banco_casar_con con '
                  '{"lineas": …}), no se registra otra vez.';
    end if;
    p_lineas := v_nl;
  end if;
  -- (9-dic, C-F28) EL CANDADO DEL PRESTAMISTA, antes de mirar nada más: lo
  -- que la Bandeja nueva (c17) frena en su tarjeta, y c8 en su puerta, aquí
  -- también. c17 se pega después de esta capa: se le llama por su nombre y
  -- solo si está. El pase: quien llama es fn_bandeja_hacer, la de public (un
  -- marco suyo en la pila de llamadas, que escribe el servidor: sin esquema
  -- delante y al principio de la línea); ella ya lo frenó, con su porqué
  if to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null then
    get diagnostics v_pila = pg_context;
    if v_pila !~ '(^|\n)PL/pgSQL function fn_bandeja_hacer\([^)\n]*\) line [0-9]+ at ' then
      execute 'select public.fn_bandeja_freno_c8($1, $2)' into v_freno using m.id, p_lineas;
      if v_freno is not null then
        raise exception using errcode = 'MX008', message = v_freno;
      end if;
    end if;
  end if;
  -- (Ronda 4d: el cobro que la app registró con este movimiento ya lo tiene
  -- en el libro: se anula antes, o se casa con él)
  v_otro := fn_banco_cobro_reclama(m.id);
  if v_otro is not null then
    raise exception using errcode = 'MX008',
      message = format('La app registró %s con este movimiento: su asiento ya tiene este dinero, y clasificarlo lo metería dos veces. '
                       'Si no es su cobro, anúlalo antes (fn_cobro_anular, con su motivo); si lo es, cásalo con él (fn_banco_casar_con '
                       'con {"cobro": …}, con su motivo si el banco dice otra cosa).', v_otro);
  end if;
  v_tipo := fn_banco_tipo_cuenta(m.cuenta);
  -- (Ronda 4) LA PROPUESTA DE HOY: los frenos de abajo que leen la
  -- propuesta del movimiento (el cobro o la factura que explica un
  -- depósito, el pago a un proveedor con partidas, el cheque devuelto, la
  -- nómina, la cuota) son los de «sin su motivo escrito». Sin motivo, la
  -- guardada tiene que ser la de hoy: si no está (nunca pasó por «Casar», o
  -- su vuelta se cortó por tiempo) o cambió lo que mira (su firma_g: lo que
  -- se cobra y las facturas, los proveedores y lo que se les debe, los
  -- préstamos, los descriptores; la factura o el proveedor que llegó
  -- después), se rehace aquí, como «Casar» este movimiento
  -- (fn_banco_casar). Antes se confiaba en la guardada, y sin ella el
  -- depósito de una factura abierta entraba al costo de la obra, el pago a
  -- CED otra vez al costo, el cheque devuelto a 6130 y la nómina a 6500, sin
  -- motivo y en verde. Si al mirarlo casa solo, no se clasifica: entraría
  -- dos veces. (Al día no se rehace: rehacerla mira todo lo pendiente de su
  -- cuenta, y con la bandeja de un año eran 0,2 s más en cada clic. Lo que
  -- casaría con él, su ticket de otro total, la cuota y la apertura se
  -- miran abajo de todos modos, en el momento.)
  if v_motivo is null
     and (m.propuesta is null or not (m.propuesta ? 'motivo')
          or (m.propuesta->>'firma_g') is distinct from
             fn_banco_firma_mov(fn_banco_firma(), v_tipo, m.monto,
                                coalesce(m.desc_norm ~* (select d.patron from banco_descriptores d where d.clave = 'cheque_devuelto'),
                                         false),
                                null, null, null, null, null, m.propuesta->'mira', null)) then
    perform fn_banco_casar_interno(null, null, m.id, true);
    select * into m from movimientos_banco where id = m.id;
    if m.estado <> 'pendiente' then
      raise exception using errcode = 'MX008',
        message = format('Este movimiento casa solo (%s): no se clasifica, entraría dos veces. Corre «Casar» (fn_banco_casar_todo) y '
                         'míralo en la bandeja.', coalesce(m.casado_regla, m.estado));
    end if;
    if m.propuesta is null or not (m.propuesta ? 'motivo') then
      raise exception using errcode = 'MX008',
        message = 'Este movimiento todavía no tiene su propuesta (se acabó el tiempo de mirarlo): corre «Casar» (fn_banco_casar_todo) '
                  'y vuelve a clasificarlo.';
    end if;
  end if;
  -- (20-dic-2026, C-F43) LA REGLA DEL GASTO SIN FOTO, EN EL MOMENTO y con el
  -- cargo y el recibo ya tomados (fn_bandeja_sin_foto, de c17: la misma que
  -- usa la Bandeja para recomendarlo): ese gasto tiene que cuadrar con este
  -- cargo (su total al centavo, su tarjeta o su forma de pago, su fecha, su
  -- obra, su categoría, sin asiento y sin enlazar); y con «exacto» —lo que
  -- entra solo— tiene que ser además el único caso. Si no, no se registra.
  if cardinality(v_rids) > 1 then
    if not exists (select 1 from fn_banco_suma(array[m.id], null, false) z
                    where (select array_agg((y->>'recibo')::bigint order by (y->>'recibo')::bigint) from jsonb_array_elements(z.partes) y) = v_rids) then
      raise exception using errcode = 'MX008',
        message = 'Esos gastos de Operaciones ya no suman este cargo (cambió un total, una fecha, una tarjeta o una obra, o alguno ya está '
                  'en otro cargo). Míralo en su tarjeta de la Bandeja.';
    end if;
    -- (y si esa factura está anotada además ENTERA, el gasto entero no frena: el dueño ya dijo que son sus partes)
    v_sf := jsonb_build_object('estrictos', (select jsonb_agg(jsonb_build_object('recibo', y.id))
                                               from (select unnest(v_rids) as id
                                                     union select f.entero from fn_puentes_factura_partes() f where f.parte = any (v_rids)) y));
  elsif v_rid is not null then
    execute 'select public.fn_bandeja_sin_foto($1)' into v_sf using m.id;
    select t.g into v_sfc
      from jsonb_array_elements(case when jsonb_typeof(v_sf->'estrictos') = 'array' then v_sf->'estrictos' else '[]'::jsonb end) as t(g)
     where t.g->>'recibo' = v_rid::text;
    if v_sfc is null or (v_sfc->>'cuenta') is distinct from v_sfk.codigo then
      raise exception using errcode = 'MX008',
        message = format('El gasto %s de Operaciones no cuadra (o ya no cuadra) con este cargo: su total, su tarjeta o su forma de pago, '
                         'su fecha, su obra, o ya está en el libro. Míralo en su tarjeta de la Bandeja.', v_rid);
    end if;
    if v_exacto and not coalesce((v_sf->>'unico')::boolean, false) then
      raise exception using errcode = 'MX008',
        message = format('El gasto %s de Operaciones ya no es el único que cuadra con este cargo (%s): no entra solo. Míralo en su '
                         'tarjeta de la Bandeja.', v_rid, coalesce(v_sf->>'por', 'cambió'));
    end if;
  end if;
  -- Primero casar: lo que ya está en el libro no se clasifica otra vez (en
  -- la ventana del cruce, fn_banco_ventana: la fecha de la compra, un
  -- cheque que tarda, el otro lado de una transferencia).
  select string_agg(x.que, ', ') filter (where x.v = 'fuerte'), string_agg(x.que, ', ') filter (where x.v = 'debil'),
         string_agg(x.c, '; ') filter (where x.v = 'fuerte')
    into v_cand, v_debil, v_contr
    from (select format('%s (%s, del %s)', coalesce(case when l.tr then 'la transferencia ' || l.numero end,
                                                    case when l.origen_tabla = 'recibos' then 'el recibo ' || l.origen_id end,
                                                    case when l.origen_tabla = 'cobros' then 'un cobro' end, 'el asiento ' || l.numero),
                        l.numero, l.fdoc) as que,
                 -- (ronda 4d: el número del cheque como lo lee el motor —el de
                 -- CHECKNUM o el de su descripción—: un cheque nunca es el otro
                 -- lado de una transferencia, fn_banco_ventana)
                 fn_banco_ventana(m.fecha, m.fecha_transaccion, fn_banco_cheque_num(m.cheque, m.descripcion), l.fdoc, l.monto, l.tr,
                                  v_tipo, fn_banco_tipo_cuenta(l.tr_otra), l.texto) as v,
                 -- (ronda 4c: si es la línea de una transferencia, ¿se contradicen
                 -- este y el que la puso? EL CRITERIO)
                 case when l.tr then fn_banco_lados_linea(m, l.asiento_id)->>'contradice' end as c
            from fn_banco_lineas_libres(array[m.cuenta], least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 60) l
           where l.monto = m.monto and not fn_banco_dijo_no(m.id, l.origen_tabla, l.origen_id)) x
   where x.v is not null;
  if v_cand is not null then
    raise exception using errcode = 'MX008',
      message = format('Esto ya está en el libro: casa con %s. Cásalo (fn_banco_casar_con): clasificarlo lo metería dos veces.%s',
                       v_cand,
                       -- (ronda 4c: y si la transferencia que lo espera dice otra cosa;
                       -- ronda 4d: solo entonces —format con un argumento nulo da '' y
                       -- no nulo, y el «Ojo: .» salía siempre—)
                       case when v_contr is not null
                            then format(' Ojo: %s. Si no es este dinero, des-casa el movimiento que puso esa transferencia '
                                        '(fn_banco_descasar, con su motivo: su asiento se reversa) y clasifica cada uno por lo que '
                                        'es; si sí lo es, cásalo con su motivo.', v_contr)
                            else '' end);
  end if;
  if v_debil is not null and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Puede ser esto del libro: %s (el mismo monto; un cheque tarda en cobrarse). Si lo es, cásalo '
                       '(fn_banco_casar_con): clasificarlo lo metería dos veces. Si de verdad es otra cosa, dilo en el motivo.',
                       v_debil);
  end if;
  -- Su TICKET CON OTRO TOTAL (la propuesta «otro_total»: la línea libre de un
  -- recibo en su cuenta, en la ventana de la compra, que se le parece; y
  -- que no casa con otro movimiento pendiente). Clasificarlo metería el
  -- gasto dos veces (el cargo de 107.00 y el ticket leído sin el tax, de
  -- 100.00): se corrige el total del recibo y casa solo. Solo con su motivo
  -- escrito; y entonces ese ticket ya no se le propone (descartados).
  if m.monto < 0 then
    select string_agg(format('el recibo %s del %s por %s', l.origen_id, l.fdoc, -l.monto), ', ' order by l.fdoc, l.numero),
           jsonb_agg(l.asiento_id::text || ':' || l.orden)
      into v_otro, v_otro_l
      from fn_banco_lineas_libres(array[m.cuenta], least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 10) l
      left join recibos r on r.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
     where l.origen_tabla = 'recibos'
       and l.fdoc between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
                      and m.fecha + 3
       and fn_banco_otro_total(m.monto, m.desc_norm, l.monto, r.proveedor)
       -- (2-ene-2027, C-F59: un Zelle, un ACH o un cheque de la cuenta del banco no es el cargo de un recibo pagado con tarjeta
       -- por parecerse los montos; si el banco nombra a su comercio, sí se frena. Lo mismo que el motor, 12b)
       and not (fn_banco_no_tarjeta(v_tipo, m.tipo_banco, m.cheque, m.desc_norm)
                and coalesce(jsonb_typeof(l.procedencia->'reglas'->'tarjeta') = 'object', false)
                and not fn_banco_comercio(r.proveedor, m.desc_norm))
       and (cardinality(v_rids) < 2 or l.origen_id <> all (v_rids::text[]))   -- (C-F47: sus propias partes no son «otro total»)
       and not fn_banco_dijo_no(m.id, l.origen_tabla, l.origen_id)            -- (ni el que el dueño ya dijo que es otra compra)
       and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden))
       and not exists (select 1 from movimientos_banco o
                        where o.cuenta = m.cuenta and o.monto = l.monto and o.estado = 'pendiente' and o.id <> m.id
                          and o.fecha between l.fdoc - 10 and l.fdoc + 70
                          and fn_banco_ventana(o.fecha, o.fecha_transaccion, o.cheque, l.fdoc, l.monto, false, v_tipo, null, l.texto)
                              is not null);
    -- (C-F47) un cargo que es la suma de varios, con partes que ya están en el libro: lo para el freno de la suma, abajo, y no se manda a
    -- corregirle el total a una parte
    if v_otro is not null and v_motivo is null and v_rid is null and exists (select 1 from fn_banco_suma(array[m.id], null, false)) then
      v_otro := null;
    end if;
    if v_otro is not null and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Puede ser su ticket con OTRO total: %s (el banco dice %s). ¿Se leyó sin el tax, o mal? Corrige su total '
                         'en la app (✎) y este cargo casa solo con él: clasificarlo metería el gasto dos veces. Si de verdad es '
                         'otra compra, dilo en el motivo.', v_otro, -m.monto);
    end if;
  end if;
  -- (Ronda 4) SU TICKET YA SUBIDO, que espera en la BANDEJA DE LOS PUENTES
  -- (c3: sin obra, su regla en borrador, sin los 4 últimos…): el de su monto,
  -- o uno del mismo comercio que se le parece (a 12 % o menos), en la
  -- ventana de la compra, de su tarjeta (o sin los 4 últimos de una tarjeta
  -- de otra cuenta), sin asiento todavía. (Solo el monto parecido, o solo el
  -- comercio, no: la bandeja de c3 es de TODAS las cuentas, y un ticket de
  -- 60.00 de Shell no es el cargo de 64.20 de la ferretería.)
  -- Se resuelve allí y el cargo casa solo; clasificarlo metería el gasto dos
  -- veces en cuanto el ticket entre. Solo con su motivo escrito (y si
  -- después entra, «llegó su ticket» lo vuelve a preguntar). Mirado en el
  -- momento, como el de otro total: la propuesta guardada puede ser de
  -- antes de subirlo. Antes se clasificaba sin motivo, con la bandeja
  -- diciendo «súbela».
  if m.monto < 0 and v_motivo is null then
    select string_agg(format('el recibo %s del %s por %s (%s)', r.id, coalesce(r.fecha, fn_fecha_miami(r.creado)), round(r.total, 2),
                             coalesce(d.codigo, d.estado)), '; ' order by coalesce(r.fecha, fn_fecha_miami(r.creado)), r.id)
      into v_bdj
      from puente_documentos d
      join recibos r on r.id = (case when d.documento_id ~ '^-?[0-9]{1,18}$' then d.documento_id::bigint end)
     where d.tabla = 'recibos' and d.estado in ('pendiente', 'espera', 'error')
       and r.contabilizado_en is null and r.estado is distinct from 'anulado'
       and r.total is not null and round(r.total, 2) > 0
       and coalesce(r.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')
       and coalesce(r.fecha, fn_fecha_miami(r.creado))
           between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
               and m.fecha + 3
       and (-round(r.total, 2) = m.monto
            or (abs(-round(r.total, 2) - m.monto) <= 0.12 * greatest(round(r.total, 2), abs(m.monto))
                and fn_banco_comercio(r.proveedor, m.desc_norm)))
       and not (nullif(btrim(r.ultimos4), '') is not null
                and exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta <> m.cuenta)
                and not exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta = m.cuenta))
       -- (20-dic-2026, C-F43) con su gasto de Operaciones sin foto: ni ese gasto, ni los otros gastos sin foto que también
       -- cuadran (se eligió entre ellos; el que no era sigue esperando su cargo), ni un recibo de otro total, ni el que el dueño ya
       -- dijo que no es de este cargo (24-dic). Otro recibo de ESE monto que espera un dato sí frena, como siempre
       and (v_rid is null
            or (-round(r.total, 2) = m.monto
                and not fn_banco_dijo_no(m.id, 'recibos', r.id::text)
                and not coalesce(v_sf->'estrictos' @> jsonb_build_array(jsonb_build_object('recibo', r.id)), false)));
    -- (20-dic-2026, C-F43) Y EL GASTO DE OPERACIONES SIN FOTO DE ESE MONTO CUYA FILA DEL PUENTE ESTÁ ATRASADA. Lo de arriba lee
    -- la lista guardada de c3 (puente_documentos); si la fila de un gasto 'sin_foto' no está, o quedó con otra cosa escrita, ese
    -- gasto no saldría aquí, el cargo entraría a mano sin enlazar y, cuando c3 lo mirase otra vez y llegase su foto, el gasto
    -- estaría dos veces. Sin la línea {"recibo": N} se mira además el recibo mismo: está 'sin_foto', es de este monto al centavo,
    -- en la ventana de la compra y de esta cuenta, y c3 —preguntado AHORA, no lo que tiene guardado— dice que espera su foto
    -- (pendiente / sin_foto: ni anulado, ni de antes del corte, ni enlazado ya a otro cargo). Frena con el mismo aviso
    if v_rid is null then
      select nullif(concat_ws('; ', v_bdj, string_agg(format('el recibo %s del %s por %s (sin_foto)', c.id, c.fdoc, c.total), '; '
                                                        order by c.fdoc, c.id)), '')
        into v_bdj
        from (select r.id, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fdoc, round(r.total, 2) as total
                from recibos r
               where r.estado = 'sin_foto' and r.contabilizado_en is null
                 and r.total is not null and -round(r.total, 2) = m.monto
                 and coalesce(r.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')
                 and coalesce(r.fecha, fn_fecha_miami(r.creado))
                     between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
                         and m.fecha + 3
                 and not (nullif(btrim(r.ultimos4), '') is not null
                          and exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta <> m.cuenta)
                          and not exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta = m.cuenta))
                 and not exists (select 1 from puente_documentos d
                                  where d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado in ('pendiente', 'espera', 'error'))
               offset 0) c
       where (select p.x->>'accion' = 'pendiente' and p.x->>'codigo' = 'sin_foto' from (select fn_puente_recibo_plan(c.id) as x) p);
    end if;
    if v_bdj is not null then
      raise exception using errcode = 'MX008',
        message = format('Su ticket ya está subido y espera en la bandeja de los puentes: %s. Resuélvelo allí (lo que dice su motivo: '
                         'select * from puentes_bandeja;) y este cargo casa solo con él: clasificarlo metería el gasto dos '
                         'veces en cuanto el ticket entre. Si de verdad es otra compra, dilo en el motivo.', v_bdj);
    end if;
  end if;
  -- (C-F47) LA SUMA DE VARIOS GASTOS DE OPERACIONES: registrarlo sin ellos metería el dinero dos veces. Si los hay de varias tiendas, se
  -- nombran los de la que el banco nombra: los mismos que propone su tarjeta
  if m.monto < 0 and v_motivo is null and v_rid is null then
    select string_agg(format('el gasto %s (%s, %s)', y->>'recibo', y->>'total', y->>'obra'), ' y ' order by (y->>'recibo')::bigint) into v_bdj
      from (select z.partes from fn_banco_suma(array[m.id], null, false) with ordinality z(mov, reg, partes, clase, entera, lejos, otro, entero, n)
             order by fn_banco_recibo_nombra('recibos', z.partes->0->>'recibo', m.desc_norm) desc, z.n limit 1) z1
           cross join lateral jsonb_array_elements(z1.partes) y;
    if v_bdj is not null then
      raise exception using errcode = 'MX008',
        message = format('Este cargo es la suma de gastos que anotaste en Operaciones: %s. Regístralo con ellos, en su tarjeta de la Bandeja: '
                         'sin ellos, el dinero quedaría dos veces. Si de verdad es otra compra, dilo en el motivo.', v_bdj);
    end if;
  elsif m.monto < 0 and v_rid is null then
    -- (con motivo se registra; pero la foto de uno de esos gastos que se esté subiendo AHORA espera a que esto acabe, y entonces ve
    -- este registro y para en en_suma. Los candados, en el orden de su número, como con {"recibo": N})
    perform 1 from recibos r
      where r.id in (select (y->>'recibo')::bigint from fn_banco_suma(array[m.id], null, false) z cross join lateral jsonb_array_elements(z.partes) y)
      order by r.id for update;
  end if;
  -- Una cuota del préstamo ya registrada (con el statement del prestamista)
  -- que espera este cargo: se casa con ella.
  select string_agg(format('la cuota de %s del %s (%s)', p.prestamista, q.fecha, a.numero), ', ' order by q.fecha)
    into v_cuota
    from prestamo_cuotas q
    join prestamos p on p.id = q.prestamo_id
    join asientos a on a.id = q.asiento_id
   where m.monto < 0 and q.anulada_el is null and q.movimiento_id is null and p.cuenta_banco = m.cuenta
     and ((q.monto = -m.monto and q.fecha between m.fecha - 60 and m.fecha + 3)
          -- (ronda 4: o por otro monto a 10 días o menos: la cuota redondeada)
          or (q.monto <> -m.monto and q.fecha between m.fecha - 10 and m.fecha + 10
              and m.estado_motivo = 'cuota_prestamo'))
     and exists (select 1 from asiento_lineas l
                  where l.asiento_id = q.asiento_id and l.cuenta = m.cuenta
                    and not exists (select 1 from banco_casado_lineas cl
                                     where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
  if v_cuota is not null and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Ya está registrada %s, que espera su cargo del banco: cásalo con ella (fn_banco_casar_con con su asiento). '
                       'Clasificarlo pondría la cuota dos veces. Si de verdad es otra cosa, dilo en el motivo.', v_cuota);
  end if;
  -- (un depósito cuya propuesta es su COBRO: un cobro registrado, varios que
  -- suman, o una factura que lo explica, entera o una PARTE —el pago parcial
  -- de un cliente—. Antes el parcial se dejaba clasificar sin motivo contra
  -- el costo de la obra: la factura seguía entera por cobrar y el dinero
  -- del cliente entraba dos veces en la utilidad; los intereses que el
  -- banco dice que lo son, no)
  if m.monto > 0 and v_motivo is null
     and not (m.tipo_banco = 'INT' or fn_banco_dice('interes', m.desc_norm))
     and (m.estado_motivo in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro', 'deposito_sin_cobro', 'deposito_parcial')
          or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array'
                                                             then m.propuesta->'opciones' else '[]'::jsonb end) o
                      -- (ronda 4c: la que la bandeja propone sin motivo; la que
                      -- lo pide —el cobro de un depósito que nombra una cuenta
                      -- propia— no lo explica)
                      where not coalesce((o->>'pide_motivo')::boolean, false)
                        and (o->>'llamar' = 'fn_banco_cobrar'
                             or (o->>'llamar' = 'fn_banco_casar_con' and coalesce(o->'args'->'p_con' ? 'cobro', false)))))
     -- (ronda 4: salvo la línea que la propia bandeja propone —la devolución
     -- de una compra con la débito, contra la cuenta y la obra de su ticket—)
     and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array'
                                                             then m.propuesta->'opciones' else '[]'::jsonb end) o
                      where o->>'llamar' = 'fn_banco_clasificar' and jsonb_array_length(p_lineas) = 1
                        and o->'args'->'p_lineas'->0->>'cuenta' = p_lineas->0->>'cuenta'
                        and (o->'args'->'p_lineas'->0->>'proyecto_id') is not distinct from (p_lineas->0->>'proyecto_id')) then
    raise exception using errcode = 'MX008',
      message = 'La bandeja propone un cobro o una factura que explica este depósito (entera o una parte: un pago parcial): '
                'regístralo por ahí (fn_banco_casar_con o fn_banco_cobrar). Si de verdad es otra cosa, dilo en el motivo.';
  end if;
  -- (un depósito DEVUELTO —un cheque que rebotó— no es un gasto: se
  -- devuelve su cobro y la factura vuelve a quedar por cobrar. Antes entraba
  -- sin motivo a 6130, o contra el ingreso, con la factura cobrada)
  if m.estado_motivo = 'devolucion' and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Es un depósito devuelto (un cheque que rebotó): se devuelve su cobro (fn_banco_devolver; si el depósito era de '
                'varios cheques, con la aplicación del que rebotó) y la factura vuelve a quedar por cobrar. No es un gasto. Si de '
                'verdad es otra cosa, dilo en el motivo.';
  end if;
  -- (13-nov-2026, Fase 11b: decía «espera su journal (f11) y casa solo». El
  -- cargo de Gusto —y su cuota— se casan desde la página de la nómina, c15,
  -- que llama aquí CON su motivo. El mensaje del débito sigue empezando «Es
  -- un débito de nómina» y terminando «dilo en el motivo»: c10 lo reconoce
  -- así. La devolución de Gusto —un depósito— dice lo suyo.)
  if m.estado_motivo = 'nomina' and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = case when m.monto > 0
                     then 'Es un depósito de nómina (una devolución de Gusto): se casa desde Contabilidad → Nómina → Cargos de '
                          'Gusto, contra lo que su nómina dejó a favor. Si de verdad es otra cosa, dilo en el motivo.'
                     else 'Es un débito de nómina (Gusto): se casa desde Contabilidad → Nómina → Cargos de Gusto, con lo que su '
                          'nómina dejó por pagar (la cuota mensual de Gusto también se resuelve ahí). Si de verdad es otra cosa, '
                          'dilo en el motivo.' end;
  end if;
  -- Una partida en tránsito de la conciliación de APERTURA que este
  -- movimiento puede ser (fn_banco_apertura_opciones: lo que falta de ella
  -- por el mismo monto, su cheque, o la suma con otros pendientes): ya está
  -- en el saldo de la apertura, y clasificarlo lo mete dos veces (el cheque
  -- 1043 otra vez al costo, que QuickBooks ya gastó en septiembre; el
  -- depósito del 30 otra vez a 1010, como un aporte). Solo con su motivo
  -- escrito. Antes entraba sin decir nada, y la conciliación de octubre se
  -- confirmaba con la partida «en tránsito» y los libros por encima del
  -- banco.
  v_ap := fn_banco_apertura_opciones(m);
  if coalesce((v_ap->>'fuertes')::int, 0) > 0 and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Puede ser una partida en tránsito de la conciliación de apertura (%s): ya está en el saldo de la apertura y '
                       'clasificarlo la metería dos veces. Cásalo con ella (fn_banco_casar_con con {"partida_apertura": …}, lo '
                       'que propone la bandeja). Si de verdad es otra cosa, dilo en el motivo.', v_ap->'opciones'->0->>'texto');
  end if;
  -- (Ronda 4: con la apertura posteada y su conciliación sin confirmar, un
  -- cheque o un depósito de los primeros 30 días puede ser una de sus
  -- partidas: solo con su motivo. Sin la apertura posteada todavía, la
  -- propuesta lo avisa, y si entró dos veces, la conciliación de apertura
  -- lo nombra y frena: fn_banco_apertura_casadas.)
  if v_motivo is null and fn_banco_apertura_estado(m.cuenta) = 'sin_conciliar' and fn_banco_apertura_aviso(m) is not null then
    raise exception using errcode = 'MX008', message = fn_banco_apertura_aviso(m);
  end if;
  v_signo := case when m.monto < 0 then 1 else -1 end;
  v_n := jsonb_array_length(p_lineas);
  v_lineas := jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', (m.monto + v_ya)::text,
                                                                     'memo', left(m.descripcion, 200))));
  for v_l in select value from jsonb_array_elements(p_lineas) loop
    v_i := v_i + 1;
    if jsonb_typeof(v_l) <> 'object' then
      raise exception using errcode = '22023', message = format('Línea %s: va como objeto JSON.', v_i);
    end if;
    select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(v_l) k
     where k not in ('cuenta', 'monto', 'proyecto_id', 'cost_code', 'co', 'fase', 'memo', 'tercero_tipo', 'tercero_id', 'factura_id');
    if v_sobra is not null then
      raise exception using errcode = '22023', message = format('Línea %s: clave desconocida: %s.', v_i, v_sobra);
    end if;
    select * into v_c from cuentas where codigo = v_l->>'cuenta';
    if not found or fn_puente_cuenta_mal(v_c.codigo) is not null then
      raise exception using errcode = 'MX004', message = format('Línea %s: %s.', v_i, coalesce(fn_puente_cuenta_mal(v_l->>'cuenta'),
                                                                                         'falta la cuenta'));
    end if;
    if v_c.codigo = m.cuenta or fn_banco_es_propia(v_c.codigo) then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s es una cuenta propia con estado de cuenta: el dinero entre cuentas propias es una '
                         'transferencia (fn_banco_transferencia), y su otro lado casa solo.', v_i, v_c.codigo);
    end if;
    if v_c.codigo = v_cxp then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un pago a %s se aplica a las partidas del proveedor (fn_banco_pagar_proveedor).', v_i, v_cxp);
    end if;
    if m.monto > 0 and v_c.tipo = 'ingreso' then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un depósito NUNCA va a ingreso (%s). Si es de un cliente, es un cobro de su factura o un '
                         'anticipo de su obra (fn_banco_cobrar); el ingreso lo pone la factura.', v_i, v_c.codigo);
    end if;
    -- (ni un RETIRO contra un ingreso, sin su motivo: lo que baja el ingreso
    -- es una nota de crédito, o la devolución de un cobro)
    if m.monto < 0 and v_c.tipo in ('ingreso', 'otro_ingreso') and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un retiro no va contra un ingreso (%s, %s) sin su motivo escrito. Si es un cheque de un '
                         'cliente que rebotó, se devuelve su cobro (fn_banco_devolver); si le devolviste dinero, es una nota de '
                         'crédito o la devolución de su cobro. Si de verdad es otra cosa, dilo en el motivo.', v_i, v_c.codigo,
                         v_c.nombre);
    end if;
    -- (Ronda 4: «el banco dice que son intereses» con lo mismo que mira la
    -- propuesta —NAME y MEMO—: los de la reserva llegan con NAME «CREDIT» y
    -- MEMO «INTEREST EARNED», la bandeja proponía «Intereses · 4910» y su
    -- botón, pulsado tal cual, se rechazaba)
    if m.monto > 0 and v_c.tipo = 'otro_ingreso'
       and not (v_c.codigo = v_intc
                and (m.tipo_banco = 'INT'
                     or fn_banco_dice('interes', case when m.memo is null then m.desc_norm
                                                      else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end)))
       and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un depósito no va a %s (%s) sin su motivo escrito. Si es de un cliente, es un cobro de su '
                         'factura o un anticipo de su obra (fn_banco_cobrar): el ingreso lo pone la factura. Los intereses del '
                         'banco van a %s cuando el banco dice que lo son; la venta de un activo, con su baja. Si de verdad es '
                         'otro ingreso, dilo en el motivo.', v_i, v_c.codigo, v_c.nombre, v_intc);
    end if;
    v_4920 := v_4920 or (m.monto > 0 and v_c.codigo = '4920');
    v_baja := v_baja or (v_c.codigo like '15%' and v_c.tipo = 'activo');
    -- (Ronda 4) EL CHEQUE DEVUELTO DE UNA FACTURA DE QUICKBOOKS (de antes
    -- del corte: cobrada allí, sin cobro en la app; el depósito del 30-sep
    -- en tránsito que rebota en octubre): vuelve a quedar por cobrar, contra
    -- SU partida (Dr 1110 de esa factura, de su obra / Cr el banco), con su
    -- motivo. Antes 1110 estaba prohibido sin excepción y lo único que
    -- entraba era contra el ingreso: la factura seguía cobrada y el cliente
    -- debía lo que nadie le iba a cobrar.
    if v_c.codigo = v_cxc and v_l ? 'factura_id' then
      select f.* into v_fac from facturas f
       where f.id = (case when v_l->>'factura_id' ~ '^-?[0-9]{1,18}$' then (v_l->>'factura_id')::bigint end);
      if not found or m.monto >= 0 or v_motivo is null
         or not (m.estado_motivo = 'devolucion' or fn_banco_dice('cheque_devuelto', m.desc_norm))
         or v_fac.fecha >= fn_puente_corte() or v_fac.estado = 'anulada' then
        raise exception using errcode = 'MX008',
          message = format('Línea %s: una factura vuelve a quedar por cobrar desde el banco solo por un cheque DEVUELTO (un retiro que '
                           'el banco da por devuelto), de una factura de antes del corte (cobrada en QuickBooks, sin cobro en la '
                           'app), y con su motivo. Las de la app se devuelven con su cobro (fn_banco_devolver).', v_i);
      end if;
      v_fac_abierto := coalesce((select sum(l.monto) from asiento_lineas l
                                  where l.partida_tabla = 'facturas' and l.partida_id = v_fac.id::text
                                    and l.cuenta in (v_cxc, v_ret)), 0);
      v_monto := case when v_n = 1 and coalesce(fn_banco_limpio(v_l->>'monto'), '') = '' then abs(m.monto)
                      else fn_puente_monto(v_l->>'monto', format('Línea %s: el monto', v_i)) end;
      if v_fac_abierto + v_monto > round(v_fac.monto, 2) then
        raise exception using errcode = 'MX008',
          message = format('Línea %s: la factura #%s es de %s y ya tiene %s por cobrar: no vuelve a quedar por cobrar por %s más.',
                           v_i, v_fac.num, v_fac.monto, v_fac_abierto, v_monto);
      end if;
      v_suma := v_suma + v_monto;
      v_lineas := v_lineas || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                    'cuenta', v_c.codigo, 'monto', (v_signo * v_monto)::text, 'proyecto_id', v_fac.proyecto_id,
                    'partida_tabla', 'facturas', 'partida_id', v_fac.id::text,
                    'memo', coalesce(fn_banco_limpio(v_l->>'memo'),
                                     left(format('Cheque devuelto de la factura #%s (era QuickBooks): %s', v_fac.num,
                                                 coalesce(m.descripcion, '')), 200)))));
      continue;
    end if;
    if v_c.codigo in (v_cxc, v_ret) then
      raise exception using errcode = 'MX008',
        message = case when m.monto < 0
                       then format('Línea %s: lo que se cobra (%s) entra por su cobro, no a mano. Un cheque devuelto de una factura '
                                   'de la app se devuelve con su cobro (fn_banco_devolver); el de una factura de antes del corte '
                                   '(cobrada en QuickBooks), con {"cuenta": "%s", "factura_id": …} y su motivo.', v_i, v_c.codigo,
                                   v_cxc)
                       else format('Línea %s: lo que se cobra (%s) entra por su cobro (fn_banco_cobrar), no a mano.', v_i,
                                   v_c.codigo) end;
    end if;
    if fn_puente_es_mano_de_obra(v_c.codigo) then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s es mano de obra, y entra solo por el journal de nómina (f11).', v_i, v_c.codigo);
    end if;
    -- (El sueldo de oficina y el de Edgar como oficial, 6000 y 6005, son
    -- sueldo: solo por su journal, con sus retenciones. Clasificado desde el
    -- banco entraba el neto: la compensación de oficiales (1125-E) corta
    -- en lo retenido y 2220 sin la retención que hay que depositar.)
    if v_c.codigo in ('6000', '6005') then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s (%s) es sueldo: entra solo por el journal de su nómina, con sus retenciones (el de Gusto, '
                         'f11; antes de f11, el del proveedor anterior con fn_banco_nomina, desde el SQL Editor).', v_i, v_c.codigo,
                         v_c.nombre);
    end if;
    v_costo := v_costo or v_c.tipo in ('costo', 'gasto', 'otro_gasto');
    if v_n = 1 and coalesce(fn_banco_limpio(v_l->>'monto'), '') = '' then
      v_monto := abs(m.monto);
    else
      v_monto := fn_puente_monto(v_l->>'monto', format('Línea %s: el monto', v_i));
    end if;
    v_suma := v_suma + v_monto;
    v_lineas := v_lineas || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                  'cuenta', v_c.codigo, 'monto', (v_signo * v_monto)::text,
                  'proyecto_id', fn_banco_limpio(v_l->>'proyecto_id'), 'cost_code', fn_banco_limpio(v_l->>'cost_code'),
                  'co', fn_banco_limpio(v_l->>'co'), 'fase', fn_banco_limpio(v_l->>'fase'),
                  'memo', coalesce(fn_banco_limpio(v_l->>'memo'), left(m.descripcion, 200)),
                  'tercero_tipo', fn_banco_limpio(v_l->>'tercero_tipo'), 'tercero_id', fn_banco_limpio(v_l->>'tercero_id'))));
  end loop;
  if v_suma <> abs(m.monto) - v_ya then
    raise exception using errcode = 'MX001',
      message = format('Las líneas suman %s y el movimiento es de %s: tienen que sumar lo mismo, al centavo.', v_suma, abs(m.monto));
  end if;
  -- (Ronda 4c) EL CRITERIO. Si el banco nombra una cuenta de la empresa por
  -- su número (fn_banco_otro_lado), esto es dinero entre cuentas propias:
  -- con una cuenta que trae estado de cuenta (la de Chase, la reserva, una
  -- tarjeta) es una transferencia —se casa con su otro lado o se confirma
  -- con fn_banco_transferencia— y clasificarlo pide su motivo; con una deuda
  -- dada de alta por su número (la línea de crédito, un préstamo) va a su
  -- cuenta, y lo que no vaya a ella ni a un gasto (sus intereses, un
  -- cargo), también con su motivo. Antes el pase a la reserva por su número
  -- se clasificaba a un gasto sin decir nada, y la reserva lo traía después
  -- sin su otro lado.
  v_ol := fn_banco_otro_lado(m);
  if v_motivo is null and v_ol->>'clase' = 'propia' then
    if v_ol->>'tipo' = 'deuda' then
      -- (Ronda 4d: sus intereses o un cargo, a su gasto, solo en lo que se le
      -- PAGA —un retiro—; lo que llega de ella —un depósito— es su
      -- desembolso, entero a su cuenta. Antes el desembolso de la línea de
      -- crédito se clasificaba a un gasto sin motivo: la deuda no subía y el
      -- gasto sí, L12.)
      if exists (select 1 from jsonb_array_elements(p_lineas) x join cuentas c on c.codigo = x->>'cuenta'
                  where c.codigo <> v_ol->>'cuenta' and (m.monto > 0 or c.tipo not in ('gasto', 'otro_gasto'))) then
        raise exception using errcode = 'MX008',
          message = case when m.monto > 0
                         then format('El banco dice que este dinero viene de ····%s, %s (%s): una deuda de la empresa, dada de alta '
                                     'por su número. Es su desembolso: va entero a %s. Si de verdad es otra cosa, dilo en el motivo.',
                                     v_ol->>'ultimos4', v_ol->>'cuenta',
                                     coalesce((select c.nombre from cuentas c where c.codigo = v_ol->>'cuenta'), 'sin nombre'),
                                     v_ol->>'cuenta')
                         else format('El banco dice que el otro lado es ····%s, %s (%s): una deuda de la empresa, dada de alta por su '
                                     'número. Va a %s (y sus intereses o un cargo, a su gasto). Si de verdad es otra cosa, dilo en el '
                                     'motivo.', v_ol->>'ultimos4', v_ol->>'cuenta',
                                     coalesce((select c.nombre from cuentas c where c.codigo = v_ol->>'cuenta'), 'sin nombre'),
                                     v_ol->>'cuenta') end;
      end if;
    else
      raise exception using errcode = 'MX008',
        message = format('El banco dice que el otro lado es tu cuenta %s (····%s): es dinero entre cuentas propias, una transferencia. '
                         'Cásalo con su otro lado (fn_banco_casar_con) o confírmalo (fn_banco_transferencia): clasificarlo lo dejaría '
                         'como otra cosa, y a %s con un movimiento sin su otro lado. Si de verdad es otra cosa, dilo en el motivo.',
                         v_ol->>'cuenta', v_ol->>'ultimos4', v_ol->>'cuenta');
    end if;
  end if;
  -- (Ronda 4b) EL PRINCIPIO. El dinero del banco que va al PATRIMONIO DEL
  -- ACCIONISTA (1130, 2900, 3000, 3100, 3200, 3900: fn_banco_es_accionista)
  -- va con su motivo escrito, salvo que el banco nombre una cuenta personal
  -- de Edgar dada de alta a propósito (fn_banco_cuenta_personal, o su
  -- tarjeta personal en 2900): en una S-corp cuenta para su base y sus
  -- distribuciones. Un número que no se conoce no es personal por defecto.
  -- Y un depósito que HOY explica un cobro anotado o una factura abierta
  -- por ese monto (la regla del cuadre 52: fn_banco_deposito_explicado) no
  -- se clasifica sin su motivo, salvo que vaya entero al patrimonio desde
  -- esa cuenta personal dada de alta. Antes el botón de la propia bandeja
  -- («De Edgar…: préstamo del accionista · 2900») pasaba sin motivo y el
  -- control salía en rojo; y con el número de la reserva recién abierta,
  -- «distribución · 3200» entraba en verde.
  select string_agg(format('%s (%s)', c.codigo, c.nombre), ', ' order by x.n) filter (where fn_banco_es_accionista(c.codigo)),
         count(*) filter (where not fn_banco_es_accionista(c.codigo))
    into v_acc, v_noacc
    from jsonb_array_elements(p_lineas) with ordinality as x(l, n)
    join cuentas c on c.codigo = x.l->>'cuenta';
  v_personal := coalesce(v_ol->>'clase' = 'personal', false);
  if v_motivo is null and m.monto > 0 and not (v_personal and v_acc is not null and v_noacc = 0) then
    v_expl := fn_banco_deposito_explicado(m);
  end if;
  if v_motivo is null and v_acc is not null and not v_personal then
    raise exception using errcode = 'MX008',
      message = format('%s es del patrimonio del accionista (lo que Edgar pone en la empresa o saca de ella: su préstamo, su '
                       'aportación, su distribución; un cargo personal en la tarjeta de la empresa): desde el banco va solo con su '
                       'motivo escrito, o sin él cuando el banco nombra una cuenta personal tuya dada de alta. %s%sDilo en el '
                       'motivo.', v_acc,
                       case when v_ol->>'clase' = 'desconocida'
                            then format('El banco dice que el otro lado es la cuenta ····%s, que no conozco: si es de la empresa (la '
                                        'reserva recién abierta, una tarjeta nueva, la línea de crédito…), da de alta su número (su '
                                        'estado de cuenta, o un lote vacío con "confirmo_cuenta": true) y es una transferencia '
                                        '(fn_banco_transferencia); si es tu cuenta personal, dala de alta desde el SQL Editor (select '
                                        'fn_banco_cuenta_personal(''%s'', ''el nombre de la cuenta'');) y entra sin motivo. ',
                                        v_ol->>'ultimos4', v_ol->>'ultimos4')
                            else '' end,
                       case when v_expl is not null
                            then format('Además, este depósito lo explica %s: si es su cobro, regístralo con él (fn_banco_casar_con o '
                                        'fn_banco_cobrar). ', v_expl)
                            else '' end);
  end if;
  if v_expl is not null then
    raise exception using errcode = 'MX008',
      message = format('Este depósito lo explica %s: clasificarlo sin motivo metería el dinero del cliente dos veces (el control lo '
                       'pondría en rojo, cuadre 52). Regístralo con su cobro (fn_banco_casar_con con {"cobro": …}, o fn_banco_cobrar '
                       'con su factura). Si de verdad es otra cosa, dilo en el motivo.', v_expl);
  end if;
  if v_4920 and not v_baja then
    raise exception using errcode = 'MX008',
      message = '4920 (la ganancia o pérdida en la venta de un activo) va junto con su baja: una línea a la cuenta del activo (15xx) '
                'o a su depreciación (1590), con el precio contra su valor en libros (f08).';
  end if;
  if m.estado_motivo = 'pago_proveedor' and v_costo and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Parece un pago a un proveedor con partidas abiertas: su gasto ya entró con sus tickets, y a un costo o un gasto '
                'entraría dos veces. Aplícalo a sus partidas (fn_banco_pagar_proveedor); si de verdad es otra compra, dilo en el '
                'motivo.';
  end if;
  if m.estado_motivo = 'reembolso_proveedor' and v_costo and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Parece el reembolso de un proveedor que tenía algo a tu favor (una devolución a su cuenta, un pago de más): va '
                'contra ese saldo (fn_banco_pagar_proveedor con este depósito), y al costo lo bajaría dos veces. Si de verdad es '
                'la devolución de una compra que no está en su cuenta, dilo en el motivo.';
  end if;
  v_res := fn_banco_asiento_edgar('movimientos_banco', m.id::text, m.fecha,
             coalesce(v_motivo, case when cardinality(v_rids) > 1 then format('Con sus gastos de Operaciones (recibos %s)', array_to_string(v_rids, ', '))
                                                                          || case when v_ya > 0 then format('; %s ya estaban en el libro', v_ya) else '' end
                                     when v_rid is not null then format('Con su gasto de Operaciones sin foto (recibo %s)', v_rid)
                                     else 'Clasificado por Edgar' end) || ': ' || coalesce(m.descripcion, m.memo, ''), v_lineas,
             fn_banco_proc(m, 'fn_banco_clasificar', coalesce(m.propuesta->>'regla', 'R10') || ' clasificado por Edgar')
             || jsonb_strip_nulls(jsonb_build_object('motivo_edgar', v_motivo, 'propuesta', m.propuesta->>'motivo',
                                                     -- (ronda 4b: la cuenta personal de Edgar dada de alta que
                                                     -- nombra el banco: el cuadre 52 la conoce)
                                                     'cuenta_personal', case when v_personal then v_ol->>'ultimos4' end,
                                                     'cuenta_personal_nombre', case when v_personal then v_ol->>'nombre' end))
             -- (20-dic-2026, C-F43) EL ENLACE: el gasto de Operaciones sin foto con que entra este cargo, su línea, su monto y
             -- el papel como es hoy. c3 lo lee de aquí (fn_puente_recibo_en_banco) y ese recibo ya no entra por su puente
             || case when v_rid is not null then jsonb_build_object('recibos_sin_foto', v_enl)
                          -- (y con cuáles de los que ya estaban en el libro casa además este cargo)
                          || case when v_ya > 0 then jsonb_build_object('recibos_ya_en_libro', (select jsonb_agg(y) from unnest(v_rids) y where y <> all (v_falt))) else '{}'::jsonb end
                     else '{}'::jsonb end);
  perform fn_banco_casar_lineas(m.id, 'clasificado', (select string_agg(x->>'cuenta', ',') from jsonb_array_elements(p_lineas) x),
                                (v_res->>'id')::uuid,
                                -- (C-F47: y las líneas de los que ya estaban en el libro por su recibo)
                                jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)) || v_casa,
                                coalesce(m.propuesta->>'regla', 'R10') || ' clasificado por Edgar'
                                || coalesce(' (' || (m.propuesta->>'motivo') || ')', ''), false, true, v_motivo);
  -- (el ticket de otro total que Edgar dijo que no es: ya no se le propone,
  -- ni lo marca «llegó su ticket»; queda escrito por qué)
  if v_otro_l is not null then
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set propuesta = jsonb_build_object('descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb) || v_otro_l,
                                          'descartado_motivo', v_motivo)
     where id = m.id;
    perform fn_banco_marca(null);
  end if;
  -- (20-dic-2026, C-F43) c3 mira el recibo otra vez aquí mismo: ya lo ve enlazado (no_aplica / en_banco) y sale de su bandeja. Si
  -- no pudiera, nada de lo de arriba queda
  foreach v_rid in array v_falt loop
    perform fn_puente_recibo(v_rid, 'banco');
  end loop;
  return fn_banco_resumen(p_movimiento);
end $$;
revoke execute on function public.fn_banco_clasificar(uuid, jsonb, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_clasificar(uuid, jsonb, text) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_ignorar(movimiento, motivo) — lo que no es de la empresa, con
-- su motivo. OJO: lo que mueve dinero de la empresa no se ignora: un
-- cargo personal en la tarjeta de la empresa se clasifica a 3200 (f07); un
-- movimiento ignorado que mueve dinero deja la conciliación de su cuenta
-- sin cuadrar (se dice). Sirve para un par que se anula (un cargo y su
-- reverso el mismo día), o para lo que entró por error.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_ignorar(p_movimiento uuid, p_motivo text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m movimientos_banco;
begin
  perform fn_banco_exigir_dueno();
  if coalesce(length(fn_banco_limpio(p_motivo)), 0) < 3 then
    raise exception using errcode = '22023', message = 'Ignorar un movimiento dice por qué (motivo).';
  end if;
  m := fn_banco_tomar(p_movimiento, true);
  perform fn_banco_marca('movimiento:' || m.id);
  update movimientos_banco set estado = 'ignorado', estado_motivo = fn_banco_limpio(p_motivo), propuesta = null where id = m.id;
  perform fn_banco_marca(null);
  return fn_banco_resumen(p_movimiento)
         || case when m.monto <> 0
                 then jsonb_build_object('aviso', format('Este movimiento mueve %s: ignorado, la conciliación de %s no cuadrará si '
                                                         'nada lo compensa. Si es un cargo personal en la tarjeta de la empresa, no '
                                                         'se ignora: se clasifica a 3200 (fn_banco_clasificar).', m.monto, m.cuenta))
                 else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_banco_ignorar(uuid, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_ignorar(uuid, text) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_duplicado(movimiento, es_el_mismo, motivo) — lo que entró
-- marcado «posible duplicado» (otro id, misma cuenta y monto, fecha
-- cercana): si es el mismo, queda ignorado (el dinero ya está en el
-- otro); si no, sigue su camino (se casa o se propone).
-- Y un cargo CLASIFICADO cuyo ticket llegó después (la bandeja lo dice:
-- «llego_su_ticket»): true, es su ticket (la clasificación se cambia por
-- él, como fn_banco_casar_con; con más de un ticket posible, se elige
-- ahí); false, es otra compra del mismo monto, con su motivo escrito (el
-- gasto queda dos veces a sabiendas, y ese ticket ya no se le propone).
-- (24-dic-2026, C-F48) Vale solo para los tickets que la tarjeta enseñó
-- (los de su propuesta guardada): el que llegó después se pregunta. Y queda
-- dicho del par, el cargo y el recibo (C-F49): no casa solo con él aunque el
-- registro se deshaga.
-- (C-F35) «Es el mismo» que uno que se quitó (Plaid lo quitó, o el banco
-- lo borró) no se deja decir: el cargo quedaría fuera (MX008).
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_duplicado(p_movimiento uuid, p_es_el_mismo boolean, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m    movimientos_banco;
  o    movimientos_banco;
  v_o  movimientos_banco;
  v_t  jsonb;
  v_ap text;
  v_cr jsonb;
  v_r  bigint;
  v_n  int;
  v_cada boolean;
begin
  perform fn_banco_exigir_dueno();
  if p_es_el_mismo is null then
    raise exception using errcode = '22023', message = 'Di si es el mismo movimiento (true) o no (false).';
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  -- (Ronda 4) ¿Una partida de la apertura que el banco ya trajo y está
  -- casada con otra cosa (fn_banco_apertura_casadas)? true: se des-casa y
  -- se casa con ella (se dice cómo); false, con su motivo: no lo es, queda
  -- escrito y ya no se le junta (la conciliación deja de frenar por eso).
  if found and m.estado in ('casado', 'en_transito') then
    -- (lo dicho va por la clave de la partida —fecha, monto y cheque—: vale
    -- aunque la conciliación de apertura se vuelva a calcular)
    select jsonb_agg(distinct fn_banco_partida_clave(p.fecha, p.monto, p.cheque)), min(x.texto) into v_t, v_ap
      from conciliaciones c
      cross join lateral fn_banco_apertura_casadas(c.cuenta, c.id) x
      join conciliacion_partidas p on p.id = x.partida
     where c.cuenta = m.cuenta and c.tipo = 'apertura' and x.movimiento = m.id;
    if v_t is not null then
      if p_es_el_mismo then
        raise exception using errcode = 'MX008', message = format('Para casarlo con la partida de la apertura, %s.',
          substring(v_ap from ': si lo es, (.*)\. Si es otro dinero'));
      end if;
      if coalesce(length(fn_banco_limpio(p_motivo)), 0) < 3 then
        raise exception using errcode = '22023',
          message = 'Di por qué no es la partida de la apertura (motivo): queda escrito, y la conciliación deja de juntarlos.';
      end if;
      perform pg_advisory_xact_lock(820261001, hashtext('casar'));
      select * into m from movimientos_banco where id = p_movimiento for update;
      perform fn_banco_marca('movimiento:' || m.id);
      update movimientos_banco
         set propuesta = coalesce(m.propuesta, '{}'::jsonb)
                         || jsonb_build_object('apertura_no', coalesce(m.propuesta->'apertura_no', '[]'::jsonb) || v_t,
                                               'apertura_no_motivo', fn_banco_limpio(p_motivo))
       where id = m.id;
      perform fn_banco_marca(null);
      return fn_banco_resumen(p_movimiento);
    end if;
  end if;
  -- ¿Llegó su ticket? (un cargo ya clasificado)
  if found and m.estado = 'casado' and m.casado_clase = 'clasificado' then
    perform pg_advisory_xact_lock(820261001, hashtext('casar'));
    select jsonb_agg(jsonb_build_object('asiento_id', t.asiento_id, 'orden', t.orden) order by t.fdoc, t.numero) into v_t
      from fn_banco_tickets_llegados(null, m.id) t;
    if v_t is null then
      raise exception using errcode = 'MX008',
        message = 'Ese cargo ya está clasificado y no tiene un ticket que haya llegado después (o ya dijiste que no era el suyo).';
    end if;
    if p_es_el_mismo then
      -- (un ticket de OTRO total no se cambia por la clasificación: el dinero
      -- no es el mismo; primero se corrige su total. Ronda 4: el ticket
      -- REPARTIDO entre obras —la misma foto— cuyas partes suman el cargo es
      -- UN ticket: se cambia con todas sus partes. Antes se negaba por «OTRO
      -- total» y el único camino dejaba el gasto dos veces.)
      select jsonb_agg(c.lineas order by c.f, c.k) into v_t
        from (select coalesce(t.repartido, t.asiento_id::text || ':' || t.orden) as k, min(t.fdoc) as f,
                     jsonb_agg(jsonb_build_object('asiento_id', t.asiento_id, 'orden', t.orden) order by t.fdoc, t.recibo) as lineas
                from fn_banco_tickets_llegados(null, m.id) t
               where t.linea_monto = t.monto or t.repartido is not null
               group by 1) c;
      if v_t is null then
        raise exception using errcode = 'MX008',
          message = format('El ticket que llegó tiene OTRO total que el cargo (%s): ¿se leyó sin el tax, o mal? Corrige primero su '
                           'total en la app (✎); con el total del banco, se cambia por la clasificación. Si es otra compra, dilo '
                           '(false, con su motivo).', -m.monto);
      end if;
      if jsonb_array_length(v_t) > 1 then
        raise exception using errcode = 'MX008',
          message = 'Hay más de un ticket que puede ser el suyo: elige cuál (fn_banco_casar_con con sus líneas).';
      end if;
      return fn_banco_cambiar_por_ticket(m.id, jsonb_build_object('lineas', v_t->0), p_motivo);
    end if;
    if coalesce(length(fn_banco_limpio(p_motivo)), 0) < 3 then
      raise exception using errcode = '22023',
        message = 'Di por qué no es su ticket (motivo): el gasto queda dos veces en el libro, y queda escrito por qué.';
    end if;
    select * into m from movimientos_banco where id = p_movimiento for update;
    -- (C-F48) SOLO LOS QUE SE ENSEÑARON: los de su propuesta guardada, que es lo que la tarjeta pintó. El que llegó después, por el
    -- mismo monto, no se ha enseñado: sigue siendo una pregunta
    if m.propuesta->>'motivo' = 'llego_su_ticket' and jsonb_typeof(m.propuesta->'tickets') = 'array' then
      select jsonb_agg(t.v) into v_t
        from jsonb_array_elements(v_t) t(v)
       where exists (select 1 from jsonb_array_elements(m.propuesta->'tickets') q
                      where q->>'asiento_id' = t.v->>'asiento_id' and q->>'orden' = t.v->>'orden');
      if v_t is null then
        raise exception using errcode = 'MX008',
          message = 'Los recibos que te enseñé ya no son los que esperan: mira la tarjeta otra vez.';
      end if;
    end if;
    -- (24-dic, revisión) Y DE ELLOS, LOS QUE LA PREGUNTA NOMBRA: si uno es del mismo monto (o el repartido entre obras lo suma), «no es su
    -- recibo» habla de ese, y los de OTRO total que venían en la lista siguen siendo una pregunta. Antes el «no» caía también en ellos,
    -- y con él se apagaba la de la suma de esos mismos gastos: el dinero quedaba dos veces sin avisar
    select coalesce(jsonb_agg(t.v) filter (where s.justo), v_t), not coalesce(bool_or(s.justo), false) into v_t, v_cada
      from jsonb_array_elements(v_t) t(v)
      cross join lateral (select exists (select 1 from fn_banco_tickets_llegados(null, m.id) k
                                          where k.asiento_id = (t.v->>'asiento_id')::uuid and k.orden = (t.v->>'orden')::int
                                            and (k.linea_monto = k.monto or k.repartido is not null)) as justo) s;
    -- (C-F49) y queda dicho del PAR (este cargo y ese recibo), no solo de su asiento: si el registro se deshace, no casa solo con él
    -- (varios de otro total son varias respuestas, una por recibo: su motivo lleva cuál, y no cuentan como el «no» de una suma)
    for v_r, v_n in select a.origen_id::bigint, count(*) over () from jsonb_array_elements(v_t) t join asientos a on a.id = (t->>'asiento_id')::uuid
                     where a.origen_tabla = 'recibos' and a.origen_id ~ '^-?[0-9]{1,18}$' group by 1 order by 1 loop
      perform fn_puente_en_banco_no(v_r, m.id, fn_banco_limpio(p_motivo) || case when v_cada and v_n > 1 then format(' (el recibo %s)', v_r) else '' end, auth.uid());
    end loop;
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set propuesta = jsonb_build_object(
                         'descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb)
                                        || (select jsonb_agg((t->>'asiento_id') || ':' || (t->>'orden')) from jsonb_array_elements(v_t) t),
                         'descartado_motivo', fn_banco_limpio(p_motivo))
     where id = m.id;
    perform fn_banco_marca(null);
    -- (C-F48) y se mira otra vez: si queda otro que no se había enseñado, la pregunta sale con él
    perform fn_banco_casar_interno(null, null, m.id, true);
    return fn_banco_resumen(p_movimiento);
  end if;
  m := fn_banco_tomar(p_movimiento, true);
  if m.posible_duplicado_de is null or m.duplicado is not null then
    raise exception using errcode = 'MX008', message = 'Ese movimiento no está marcado como posible duplicado (o ya se dijo).';
  end if;
  select * into o from movimientos_banco where id = m.posible_duplicado_de for update;
  -- (C-F35, tercera ronda) «ES EL MISMO» QUE UNO QUE YA NO CUENTA. Si aquel
  -- del que este quedó marcado se quitó DESPUÉS (Plaid lo quitó, o el banco
  -- lo borró: su marca «quitada:»), decir «es el mismo» dejaría el cargo
  -- fuera de la contabilidad: este quedaría ignorado, y aquel ya lo está
  -- (o lo estará en cuanto se des-case). No se deja: este es el que vale, y
  -- se dice. Si aquel se dijo a su vez «es el mismo» que otro, se mira ese
  -- otro, que es el que lleva el dinero. (La importación ya no marca a
  -- nadie de uno quitado; esto es para lo que se quitó con la pregunta
  -- pendiente.)
  if p_es_el_mismo then
    v_o := o;
    for v_i in 1 .. 10 loop
      exit when v_o.duplicado is distinct from 'es_el_mismo' or v_o.posible_duplicado_de is null;
      select * into v_o from movimientos_banco where id = v_o.posible_duplicado_de;
    end loop;
    -- (C-F35, cuarta ronda) SALVO QUE ESTE SEA LA MISMA TRANSACCIÓN DE
    -- PLAID que aquel: su corrección («modified»: el mismo id de Plaid
    -- escrito en los dos, y este sin id propio en sus ids). Lo que Plaid
    -- quitó es esa transacción entera, así que «es el mismo» es la
    -- respuesta buena (este queda ignorado, como aquel). El freno mandaba
    -- decir que no, y la copia de un cargo que ya no existe se quedaba
    -- viva: el cargo, dos veces. (La importación de hoy ya ignora la copia
    -- al quitar su id; esto es para lo que se quitó con el banco de antes.
    -- Solo Plaid: su id es uno por transacción; el FITID de un banco puede
    -- repetirse en otro movimiento, y ahí el freno sigue.)
    if exists (select 1 from movimientos_banco_ids q where q.movimiento_id = v_o.id and q.id_externo like 'quitada:%')
       and not (m.origen = 'plaid' and v_o.origen = 'plaid' and m.id_externo is not null and m.id_externo = v_o.id_externo
                and not exists (select 1 from movimientos_banco_ids j where j.movimiento_id = m.id)) then
      raise exception using errcode = 'MX008',
        message = format('El otro movimiento (el del %s por %s) ya no cuenta: %s. Si este fuera «el mismo», el cargo se quedaría fuera '
                         'de la contabilidad. Este es el que vale: di que NO es el mismo.', v_o.fecha, v_o.monto,
                         case when v_o.origen = 'plaid' or exists (select 1 from movimientos_banco_ids q
                                                                    where q.movimiento_id = v_o.id and q.origen = 'plaid'
                                                                      and q.id_externo like 'quitada:%')
                              then 'Plaid lo quitó' else 'el banco lo borró' end);
    end if;
  end if;
  perform fn_banco_marca('movimiento:' || m.id);
  if p_es_el_mismo then
    update movimientos_banco
       set estado = 'ignorado', duplicado = 'es_el_mismo', propuesta = null,
           estado_motivo = format('Es el mismo movimiento que el del %s por %s (entró por %s, %s): no entra dos veces.%s', o.fecha,
                                  o.monto, o.origen, o.id, coalesce(' ' || fn_banco_limpio(p_motivo), ''))
     where id = m.id;
    perform fn_banco_marca(null);
    -- (Ronda 4d) LO QUE DICE EL DUPLICADO VALE PARA EL ORIGINAL: EL CRITERIO
    -- lee el número que trae el QFX con el nombre entero de lo que Plaid
    -- trajo cortado («por_duplicado»). Si el original ya está casado y eso
    -- contradice su casado (el pase a ····7781, que es 1030, casado como el
    -- cheque de un proveedor), no se dice «es el mismo» sin su motivo: se
    -- des-casa aquel antes, o el motivo dice por qué su casado es correcto y
    -- queda escrito también en él. Si el original espera en la bandeja, se
    -- vuelve a mirar con lo que ahora se sabe. Antes el número quedaba en el
    -- ignorado y el original seguía casado como si nada (L10).
    if o.estado in ('casado', 'en_transito') and o.casado_id is not null then
      v_cr := fn_banco_criterio_casado(o.casado_id);
      if v_cr->>'contradice' is not null and v_cr->>'motivo' is null then
        if fn_banco_limpio(p_motivo) is null then
          raise exception using errcode = 'MX008',
            message = format('Si es el mismo movimiento, lo que dice de su otro lado vale para el del %s por %s (%s), que está casado '
                             '(%s): %s. Des-casa aquel antes (fn_banco_descasar, con su motivo) y dilo otra vez; o, si su casado es '
                             'correcto, dilo con su motivo (queda escrito también en su casado).', o.fecha, o.monto, o.id,
                             o.casado_clase, v_cr->>'contradice');
        end if;
        perform fn_banco_marca('motivo:' || o.casado_id);
        update banco_casados set motivo = fn_banco_limpio(p_motivo) where id = o.casado_id;
        perform fn_banco_marca(null);
      end if;
    elsif o.estado = 'pendiente' then
      perform fn_banco_casar_interno(null, null, o.id, true);
    end if;
  else
    update movimientos_banco set duplicado = 'no_es_el_mismo', propuesta = null, estado_motivo = null where id = m.id;
    perform fn_banco_marca(null);
    perform fn_banco_casar_interno(null, null, m.id, true);
  end if;
  return fn_banco_resumen(p_movimiento);
end $$;
revoke execute on function public.fn_banco_duplicado(uuid, boolean, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_duplicado(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_devolver(movimiento, cobro, motivo) — un cheque que rebotó o un
-- depósito que el banco revirtió: la devolución de ese cobro con
-- fn_cobro_devolver de c3, en la fecha del banco y con este movimiento (la
-- factura vuelve a quedar por cobrar), y el movimiento casado con ella.
-- UN CHEQUE DE VARIOS: el depósito de dos cheques entró como UN cobro
-- (13,000.00: las facturas #1101 y #1103) y rebota uno (8,000.00). p_cobro
-- es entonces la APLICACIÓN de ese cobro que rebotó (la bandeja la da), o
-- el cobro si solo una aplicación, o solo una factura, suma lo devuelto.
-- En la fecha del banco: se devuelve el cobro entero (c3 devuelve cobros
-- enteros) y lo que NO rebotó se registra otra vez ese mismo día, un cobro
-- nuevo con sus aplicaciones; el movimiento casa con las dos líneas (la
-- devolución y el cobro nuevo: -13,000.00 + 5,000.00 = -8,000.00). El
-- depósito y su mes no se tocan. Antes no había camino: la devolución
-- pedía el cobro entero, clasificar a 1110 no se puede, y lo único que
-- entraba (sin motivo) era a gasto o contra el ingreso, con la factura
-- cobrada.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_devolver(p_movimiento uuid, p_cobro uuid, p_motivo text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  v_c     cobros;
  v_ap    aplicaciones_cobro;
  v_res   jsonb;
  v_d     cobros_devoluciones;
  v_x     numeric;
  v_rebo  uuid[];
  v_n     int;
  v_opc   text;
  v_resto jsonb;
  v_nuevo cobros;
  v_mot   text := fn_banco_limpio(p_motivo);
  v_parte aplicaciones_cobro;
begin
  perform fn_banco_exigir_dueno();
  m := fn_banco_tomar(p_movimiento);
  select * into v_c from cobros where id = p_cobro;
  if not found then
    -- (la aplicación que rebotó, de un cobro de varios cheques)
    select * into v_ap from aplicaciones_cobro where id = p_cobro;
    if found then
      select * into v_c from cobros where id = v_ap.cobro_id;
    end if;
  end if;
  if v_c.id is null then
    raise exception using errcode = '22023', message = 'No existe ese cobro (ni la aplicación de uno).';
  end if;
  v_x := -m.monto;
  if m.monto >= 0 or v_c.cuenta <> m.cuenta or v_c.monto < v_x then
    raise exception using errcode = 'MX008',
      message = format('La devolución sale del banco por lo mismo que entró el cobro (%s en %s), o por un cheque de él: el '
                       'movimiento es %s en %s.', v_c.monto, v_c.cuenta, m.monto, m.cuenta);
  end if;
  if v_c.monto = v_x then
    v_res := fn_cobro_devolver(v_c.id, m.fecha, coalesce(v_mot, 'El banco lo devolvió: ' || coalesce(m.descripcion, '')), m.id::text);
    select * into v_d from cobros_devoluciones where id = (v_res->>'devolucion')::uuid;
    perform fn_banco_casar_lineas(m.id, 'devolucion', v_d.id::text, v_d.contabilizado_en,
                                  fn_banco_lineas_de(v_d.contabilizado_en, m.cuenta),
                                  'R9 cheque devuelto: Edgar confirmó el cobro', false, false, p_motivo);
    return fn_banco_resumen(p_movimiento) || jsonb_build_object('devolucion', v_d.id);
  end if;

  -- UN CHEQUE DE VARIOS: qué aplicaciones rebotaron.
  if exists (select 1 from aplicaciones_cobro x where x.cobro_id = v_c.id and (x.factura_id is null or x.desde_anticipo)) then
    raise exception using errcode = 'MX008',
      message = format('El cobro del %s por %s lleva un anticipo: la parte que rebotó no se separa sola. Devuélvelo entero '
                       '(fn_cobro_devolver) y registra otra vez lo que sí entró (fn_cobro_registrar), y casa este movimiento '
                       'con las dos líneas (fn_banco_casar_con).', v_c.fecha, v_c.monto);
  end if;
  if v_ap.id is not null then
    -- (la aplicación que dijo Edgar; o, si no suma lo devuelto, todas las
    -- de su factura: la factura y su retención en un cheque)
    if v_ap.monto = v_x then
      v_rebo := array[v_ap.id];
    elsif (select sum(x.monto) from aplicaciones_cobro x where x.cobro_id = v_c.id and x.factura_id = v_ap.factura_id) = v_x then
      select array_agg(x.id) into v_rebo from aplicaciones_cobro x where x.cobro_id = v_c.id and x.factura_id = v_ap.factura_id;
    end if;
  else
    -- (sin decir cuál: la única aplicación, o la única factura, que suma lo
    -- devuelto)
    select count(*), min(x.id::text) into v_n, v_opc from aplicaciones_cobro x where x.cobro_id = v_c.id and x.monto = v_x;
    if v_n = 1 then
      v_rebo := array[v_opc::uuid];
    else
      select count(*), min(g.f::text) into v_n, v_opc
        from (select x.factura_id as f from aplicaciones_cobro x where x.cobro_id = v_c.id
               group by x.factura_id having sum(x.monto) = v_x) g;
      if v_n = 1 then
        select array_agg(x.id) into v_rebo from aplicaciones_cobro x where x.cobro_id = v_c.id and x.factura_id = v_opc::bigint;
      end if;
    end if;
  end if;
  -- (Ronda 4) LOS DOS CHEQUES ERAN DE LA MISMA FACTURA (un cliente paga
  -- una grande con dos cheques, depositados juntos: el cobro tiene UNA
  -- aplicación de 7,000.00 y rebota el de 3,000.00): esa aplicación rebotó
  -- en PARTE. Se devuelve el cobro entero y lo que no rebotó (4,000.00, a la
  -- misma factura) se registra otra vez ese día. Antes el mensaje mandaba a
  -- pasar «su aplicación», que era la misma que ya se había pasado: no
  -- había camino, y lo único que entraba (clasificarlo contra el ingreso)
  -- dejaba la factura abonada por un cheque sin fondos.
  if v_rebo is null then
    if v_ap.id is not null and v_ap.monto > v_x and v_ap.descuento = 0 then
      v_parte := v_ap;
    elsif v_ap.id is null and (select count(*) from aplicaciones_cobro x where x.cobro_id = v_c.id) = 1 then
      select x.* into v_parte from aplicaciones_cobro x where x.cobro_id = v_c.id and x.monto > v_x and x.descuento = 0;
    end if;
    if v_parte.id is not null then
      v_rebo := array[v_parte.id];
    end if;
  end if;
  if v_rebo is null then
    select string_agg(format('%s (factura #%s%s, %s)', x.id, f.num, case when x.es_retencion then ', su retención' else '' end,
                             x.monto), '; ' order by f.num, x.es_retencion)
      into v_opc
      from aplicaciones_cobro x join facturas f on f.id = x.factura_id where x.cobro_id = v_c.id;
    raise exception using errcode = 'MX008',
      message = format('El cobro del %s por %s junta varios cheques y ninguno (o más de uno) es de %s: di cuál rebotó pasando '
                       'su aplicación en p_cobro (la de la factura de ese cheque: si era más grande, rebotó una parte y lo demás '
                       'se registra otra vez): %s.', v_c.fecha, v_c.monto, v_x, v_opc);
  end if;
  -- Lo que NO rebotó, tal como se aplicó (su factura, su retención, su
  -- descuento), para registrarlo otra vez el día de la devolución; y de la
  -- aplicación que rebotó en parte, lo que queda de ella.
  select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
           'factura_id', x.factura_id, 'monto', x.monto::text,
           'es_retencion', case when x.es_retencion then true end,
           'descuento', case when x.descuento > 0 then x.descuento::text end)) order by x.creado_el, x.id)
    into v_resto
    from aplicaciones_cobro x where x.cobro_id = v_c.id and not (x.id = any (v_rebo));
  if v_parte.id is not null then
    v_resto := coalesce(v_resto, '[]'::jsonb)
               || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                    'factura_id', v_parte.factura_id, 'monto', (v_parte.monto - v_x)::text,
                    'es_retencion', case when v_parte.es_retencion then true end)));
  end if;
  v_res := fn_cobro_devolver(v_c.id, m.fecha,
             format('%s (rebotó el cheque de %s de un depósito de %s: se devuelve el cobro entero y lo demás se registra otra vez '
                    'el mismo día)', coalesce(v_mot, 'El banco lo devolvió: ' || coalesce(m.descripcion, '')), v_x, v_c.monto),
             m.id::text);
  select * into v_d from cobros_devoluciones where id = (v_res->>'devolucion')::uuid;
  v_res := fn_cobro_registrar(jsonb_strip_nulls(jsonb_build_object(
             'fecha', m.fecha::text, 'monto', (v_c.monto - v_x)::text, 'cuenta', v_c.cuenta, 'medio', v_c.medio,
             'referencia', v_c.referencia, 'duplicado_confirmado', true,
             'notas', format('Lo que no rebotó del cobro del %s por %s (%s): el cheque de %s se devolvió el %s.', v_c.fecha, v_c.monto,
                             v_c.id, v_x, m.fecha),
             'aplicaciones', v_resto)));
  select * into v_nuevo from cobros where id = (v_res->>'cobro')::uuid;
  perform fn_banco_casar_lineas(m.id, 'devolucion', v_d.id::text, v_d.contabilizado_en,
                                fn_banco_lineas_de(v_d.contabilizado_en, m.cuenta)
                                || fn_banco_lineas_de(v_nuevo.contabilizado_en, m.cuenta),
                                format('R9 cheque devuelto de un depósito de varios: la devolución del cobro y lo que no rebotó '
                                       '(%s) registrado otra vez', v_c.monto - v_x), false, false, p_motivo);
  return fn_banco_resumen(p_movimiento) || jsonb_build_object('devolucion', v_d.id, 'cobro_nuevo', v_nuevo.id);
end $$;
revoke execute on function public.fn_banco_devolver(uuid, uuid, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_devolver(uuid, uuid, text) to authenticated;
-- <<<<< hasta aquí, c6-banco.sql tal cual (parte 2 de 3) <<<<<

-- (Fin de la parte 2 de 3.) Lo escribe partir-c6.py: deja dicho en la
-- base que esta parte se pegó (en el comentario de fn_banco_version; la
-- última parte le devuelve el de siempre, como el archivo entero), para que
-- la guarda de la siguiente lo compruebe.
comment on function public.fn_banco_version() is 'c6-banco.sql A MEDIAS: pegada la parte 2 de 3 (marca 2027010201). Falta la parte 3.';
select 'c6 · parte 2 de 3' as control,
       public.fn_banco_version() = 2027010201
         and obj_description(to_regprocedure('public.fn_banco_version()'), 'pg_proc') = 'c6-banco.sql A MEDIAS: pegada la parte 2 de 3 (marca 2027010201). Falta la parte 3.' as ok,
       to_jsonb('Pegada la parte 2 de 3 de c6-banco.sql (marca 2027010201). Ahora pega c6-banco-parte3.sql: hasta pegar '
                'la 3 el banco está a medias y su control lo dice en rojo.'::text) as detalle;
