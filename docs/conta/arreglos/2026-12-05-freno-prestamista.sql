-- =====================================================================
-- Arreglo C-F3 (5-dic-2026): EL FRENO DEL PRESTAMISTA, TAMBIÉN EN EL BOTÓN
-- DE ANTES («Según la IA · ✓ Así es»). Para la base de Supabase, con la
-- Bandeja nueva (c17-bandeja.sql) de la marca 2026112204 pegada y la IA de
-- antes (c8-contador.sql). Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo dos veces no cambia nada.
--
-- POR QUÉ. Lo que el banco dice que va a un prestamista es la cuota de un
-- préstamo (o el pago de la línea de crédito): una parte baja la deuda y
-- otra son intereses. La Bandeja nueva lo sabe y frena si se contesta como
-- un gasto, como algo personal o como un pago por trabajo: solo entra así
-- si lo lees y escribes por qué. Pero ese freno estaba en la Bandeja nueva
-- y no en el botón de antes de la IA: la pantalla simplemente no pintaba
-- ese botón. Si un día la Bandeja nueva no cargaba (la app lo avisa y
-- vuelve a las tarjetas de antes), el botón «Según la IA · ✓ Así es»
-- volvía a salir, y con un toque la cuota entraba ENTERA como un gasto: la
-- deuda no bajaba en los libros, el gasto quedaba inflado, y la IA se lo
-- aprendía para las cuotas siguientes. Lo mismo con «Según yo».
--
-- QUÉ HACE: lo mismo que dejan la c8-contador.sql y la c17-bandeja.sql de
-- hoy, sin volver a pegarlas enteras.
--   1. La puerta de la IA de antes (fn_contador_clasificar, por donde pasan
--      «Así es» y «Según yo») le pregunta a la Bandeja nueva antes de tocar
--      nada. Si el movimiento es de un prestamista y ninguna parte baja una
--      deuda, NO entra: contesta en llano que es la cuota de un préstamo (o
--      el pago de la línea, o dinero de un prestamista) y que se contesta
--      en su tarjeta de la Bandeja. Nada se registra, la propuesta de la IA
--      sigue esperando y la IA no aprende nada de ese cargo.
--   2. La función que contesta (fn_bandeja_freno_c8) usa el MISMO criterio
--      de «es un prestamista» que la Bandeja nueva. No está en la API.
--   3. El control de la Bandeja gana un cuadre (el 45): mira que esa puerta
--      traiga el candado, por si alguien pega encima una c8 anterior.
--   4. La marca de la Bandeja sube a 2026120501 (fn_bandeja_version).
--   No toca ninguna tabla, vista ni permiso de lo que había, ni nada de lo
--   guardado: los movimientos, los asientos, las propuestas de la IA y lo
--   que la IA y la Bandeja recuerdan quedan como estaban. Lo demás se
--   contesta igual que antes: un comercio cualquiera entra por «Así es»
--   como siempre. No hay que volver a desplegar la función «contador».
--
-- CÓMO SE LEVANTA ESE FRENO: igual que hasta hoy, en la tarjeta de la
-- Bandeja nueva. Ahí eliges qué es, la app te enseña el aviso y, si de
-- verdad es otra cosa, escribes por qué después de leerlo. Por el botón de
-- antes no se levanta.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: la Bandeja de
-- la marca 2026112204 (o ya de la 2026120501, si se pega otra vez), y la
-- puerta de la IA y el control de la Bandeja tal como los dejaron sus
-- archivos (los de antes o los de hoy). Si no, para con MX000, no toca
-- nada y dice por qué. AL FINAL comprueba en la base lo que arregla (con
-- los movimientos de un prestamista que hoy esperan en la Bandeja, sin
-- registrar nada) y enseña filas que empiezan por «ok:»; si algo no sale
-- como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: nada. Las cuotas y los pagos que esperan en la Bandeja se
-- contestan en su tarjeta, como hasta hoy.
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver bigint;
  v_h8  text;
  v_hc  text;
  v_x   text;
  v_f   text := '';
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_prestamista(text)') is null
     or to_regprocedure('public.fn_bandeja_control()') is null or to_regprocedure('public.fn_bandeja_usd(numeric)') is null
     or to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)') is null or to_regclass('public.bandeja_config') is null
     or to_regclass('public.bandeja_hechos') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F3 NO se aplicó, no se tocó nada: esta base no tiene la Bandeja nueva (c17-bandeja.sql) pegada.';
  end if;
  foreach v_x in array array['fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)', 'fn_contador_aprobar(uuid,uuid,text,boolean)',
                             'fn_contador_exigir()', 'fn_contador_dueno_fijar(uuid)', 'fn_contador_lineas_validar(jsonb,numeric)',
                             'fn_contador_suplantar()', 'fn_contador_soltar(jsonb)', 'fn_contador_regla_aprender(uuid,jsonb,uuid)',
                             'fn_contador_sin_datos_norm(text,text,text)', 'fn_banco_clasificar(uuid,jsonb,text)',
                             'fn_fecha_miami(timestamptz)', 'fn_desde_editor()', 'es_dueno()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' or to_regclass('public.contador_propuestas') is null or to_regclass('public.contador_config') is null
     or to_regclass('public.movimientos_banco') is null or to_regclass('public.cuentas') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: esta base no tiene la IA de antes (c8-contador.sql) pegada como '
                       'se espera%s.', case when v_f <> '' then ' (falta ' || v_f || ')' else '' end);
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F3 NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026112204 and v_ver is distinct from 2026120501 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: es para la Bandeja de la marca 2026112204, y esta base tiene la '
                       'de la %s. %s', v_ver,
                       case when v_ver > 2026120501 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            else 'Pega antes la c17-bandeja.sql de hoy, entera (y la c8-contador.sql de hoy), en vez de este arreglo.' end);
  end if;
  -- (las huellas de lo que este arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h8
    from pg_proc p where p.oid = to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)');
  if v_h8 is distinct from '19b650ec488178e4dd5a761c29c920c3' and v_h8 is distinct from '50d816e39a55b3e00d29116388e17d1e' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: la puerta de la IA de antes (fn_contador_clasificar) no es la de '
                       'c8-contador.sql del 31-oct ni la de hoy (su huella es %s): alguien la cambió, y este arreglo la pisaría. '
                       'Avisa antes de seguir; si el cambio es bueno, se pega la c8-contador.sql de hoy, entera.', v_h8);
  end if;
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_hc
    from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_control()');
  if v_hc is distinct from 'afdf8419fd49410c02038065694ee8ba' and v_hc is distinct from '738dfeb781d17cd337373f68387dbfc5' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: el control de la Bandeja (fn_bandeja_control) no es el de la '
                       'marca 2026112204 ni el de hoy (su huella es %s): alguien lo cambió, y este arreglo lo pisaría. Avisa antes de '
                       'seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_hc);
  end if;
  if (v_ver = 2026120501) is distinct from (v_hc = '738dfeb781d17cd337373f68387dbfc5')
     or (v_ver = 2026120501) is distinct from (to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: la Bandeja dice que es de la marca %s, pero su control o su freno '
                       'del prestamista no son los de esa marca. Pega la c17-bandeja.sql de hoy, entera.', v_ver);
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: los permisos de la Bandeja no están como los deja su archivo '
                       '(%s). Eso va antes: pega la c17-bandeja.sql de hoy, entera.', left(v_x, 400));
  end if;
  -- la foto de lo guardado, para comprobar al final que nada cambió
  perform set_config('mx_cf3.foto', (
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(m.id::text || m.estado || coalesce(m.asiento_id::text, '') || coalesce(m.casado_clase, ''), ',' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(max(a.creado_el)::text, '') from public.asientos a),
      (select count(*) || ':' || coalesce(md5(string_agg(q.id::text || q.estado || coalesce(q.asiento_id::text, ''), ',' order by q.id)), '')
         from public.contador_propuestas q),
      (select count(*) || ':' || coalesce(md5(string_agg(r.id::text || r.activa::text || r.patron || r.lineas::text, ',' order by r.id)), '')
         from public.contador_reglas r),
      (select count(*) || ':' || coalesce(md5(string_agg(h.id::text || coalesce(h.deshecho_el::text, ''), ',' order by h.id)), '')
         from public.bandeja_hechos h),
      (select count(*) || ':' || coalesce(md5(string_agg(b.clave || b.activa::text || b.solo::text || b.accion || b.datos::text, ',' order by b.clave)), '')
         from public.bandeja_memoria b),
      (select md5(g::text) from public.bandeja_config g where g.id = 1),
      (select md5((to_jsonb(c) - 'actualizado')::text) from public.contador_config c where c.id = 1)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA PUERTA DE LA IA DE ANTES: fn_contador_clasificar, la de la
--     c8-contador.sql de hoy (su sección 7), tal cual. Lo único que cambia
--     es que antes de tocar nada pregunta a fn_bandeja_freno_c8 (si existe).
-- ---------------------------------------------------------------------
create or replace function public.fn_contador_clasificar(p_movimiento uuid, p_dueno uuid, p_lineas jsonb, p_motivo text,
                                                         p_recordar boolean default true, p_propuesta uuid default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  pr       contador_propuestas;
  v_val    jsonb;
  v_lineas jsonb;
  v_pl     jsonb;
  v_pide   boolean;
  v_coinc  boolean;
  v_estado text;
  v_motivo text;
  v_edgar  text := nullif(btrim(coalesce(p_motivo, '')), '');
  v_s      jsonb;
  v_res    jsonb;
  v_pid    uuid;
  v_regla  jsonb;
  v_i      int;
  v_freno  text;
begin
  perform fn_contador_exigir();
  perform fn_contador_dueno_fijar(p_dueno);
  -- (el candado del casado primero: el orden de c6; después el del
  -- movimiento en el contador)
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  perform pg_advisory_xact_lock(820261031, hashtext('contador:' || coalesce(p_movimiento::text, '')));
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  v_val := fn_contador_lineas_validar(p_lineas, m.monto);
  if v_val ? 'error' then
    -- (la pista —«elige la obra», cuando la obra ya no está activa— va como
    -- hint: la pantalla la enseña en ámbar junto al selector; un hint nulo no
    -- se puede dar, por eso las dos formas)
    if v_val ? 'pista' then
      raise exception using errcode = coalesce(v_val->>'codigo', '22023'), message = v_val->>'error', hint = v_val->>'pista';
    end if;
    raise exception using errcode = coalesce(v_val->>'codigo', '22023'), message = v_val->>'error';
  end if;
  v_lineas := v_val->'lineas';
  if (v_val->>'pide_obra')::boolean then
    raise exception using errcode = 'MX008', hint = 'elige la obra',
      message = format('Elige la obra: %s pide obra y la línea no la trae.',
                       (select string_agg(k.codigo || ' (' || k.nombre || ')', ', ')
                          from jsonb_array_elements(v_lineas) x join cuentas k on k.codigo = x->>'cuenta'
                         where k.regla_obra = 'obligatoria' and nullif(x->>'proyecto_id', '') is null));
  end if;
  -- (5-dic, C-F3) EL CANDADO DEL PRESTAMISTA: lo que la Bandeja nueva (c17)
  -- frena en su puerta, aquí también, y antes de tocar la propuesta
  if to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null then
    execute 'select public.fn_bandeja_freno_c8($1, $2)' into v_freno using m.id, v_lineas;
    if v_freno is not null then
      raise exception using errcode = 'MX008', message = v_freno;
    end if;
  end if;
  -- la propuesta pendiente (la que se dice, o la del movimiento)
  if p_propuesta is not null then
    select * into pr from contador_propuestas where id = p_propuesta for update;
    if not found then
      raise exception using errcode = '22023', message = 'No existe esa propuesta.';
    end if;
    if pr.movimiento_id <> m.id then
      raise exception using errcode = '22023', message = 'Esa propuesta es de otro movimiento.';
    end if;
    if pr.estado <> 'pendiente' then
      raise exception using errcode = 'MX008', message = format('Esa propuesta ya está %s: no se aprueba dos veces.', pr.estado);
    end if;
  else
    select * into pr from contador_propuestas where movimiento_id = m.id and estado = 'pendiente' for update;
  end if;
  if pr.id is not null then
    v_pl := pr.propuesta->'lineas';
    v_pide := coalesce((pr.propuesta->'flags'->>'pide_obra')::boolean, false);
    v_coinc := jsonb_array_length(v_pl) = jsonb_array_length(v_lineas);
    if v_coinc then
      for v_i in 0 .. jsonb_array_length(v_lineas) - 1 loop
        if (v_pl->v_i->>'cuenta') is distinct from (v_lineas->v_i->>'cuenta')
           or not (coalesce(v_pl->v_i->>'proyecto_id', '') = coalesce(v_lineas->v_i->>'proyecto_id', '')
                   or (nullif(v_pl->v_i->>'proyecto_id', '') is null and v_pide))
           or (v_pl->v_i ? 'monto' and v_lineas->v_i ? 'monto'
               and (v_pl->v_i->>'monto')::numeric <> (v_lineas->v_i->>'monto')::numeric) then
          v_coinc := false;
          exit;
        end if;
      end loop;
    end if;
    v_estado := case when v_coinc then 'aprobada' else 'editada' end;
    v_motivo := format('Propuesta de la IA #%s %s por Edgar: %s', pr.id, v_estado, pr.propuesta->>'motivo')
                || coalesce(' · Edgar: ' || v_edgar, '');
  else
    v_estado := 'aprobada';
    v_motivo := coalesce(v_edgar, 'Clasificado por Edgar desde la bandeja (fase 7)');
  end if;
  -- c6, en nombre del dueño (sus errores pasan tal cual; la transacción se
  -- deshace entera, con la suplantación)
  v_s := fn_contador_suplantar();
  v_res := fn_banco_clasificar(m.id, v_lineas, left(v_motivo, 900));
  perform fn_contador_soltar(v_s);
  select * into m from movimientos_banco where id = m.id;
  if m.asiento_id is null or m.estado <> 'casado' then
    raise exception using errcode = 'MX008',
      message = format('c6 clasificó el movimiento pero no quedó con su asiento (está %s): no se guarda la propuesta.', m.estado);
  end if;
  -- lo aprobado antes para este movimiento cuyo asiento ya no vive
  update contador_propuestas p
     set estado = 'caducada', nota = format('%s: su asiento se reversó y el movimiento se volvió a clasificar', fn_fecha_miami(now()))
   where p.movimiento_id = m.id and p.estado in ('aprobada', 'editada') and p.id is distinct from pr.id
     and (p.asiento_id is null
          or exists (select 1 from asientos r where r.reversa_a = p.asiento_id and r.camino in ('reverso', 'reverso_automatico')));
  if pr.id is not null then
    update contador_propuestas
       set estado = v_estado, aprobado_por = p_dueno, aprobado_el = now(), lineas_finales = v_lineas, motivo_edgar = v_edgar,
           asiento_id = m.asiento_id
     where id = pr.id;
    v_pid := pr.id;
  else
    insert into contador_propuestas (movimiento_id, fuente, propuesta, estado, aprobado_por, aprobado_el, lineas_finales, motivo_edgar,
                               asiento_id, entrada)
    values (m.id, 'edgar', jsonb_build_object('lineas', v_lineas, 'motivo', v_motivo, 'confianza', 1, 'flags', '{}'::jsonb), 'aprobada',
            p_dueno, now(), v_lineas, v_edgar, m.asiento_id, jsonb_build_object('desc_norm', fn_contador_sin_datos_norm(m.desc_norm, m.descripcion, m.memo)))
    returning id into v_pid;
  end if;
  if coalesce(p_recordar, true) then
    v_regla := fn_contador_regla_aprender(m.id, v_lineas, p_dueno);
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'movimiento', m.id, 'asiento_id', m.asiento_id, 'asiento', (select a.numero from asientos a where a.id = m.asiento_id),
    'propuesta', v_pid, 'estado', v_estado, 'fuente', coalesce(pr.fuente, 'edgar'), 'lineas', v_lineas, 'motivo', v_motivo,
    'regla', v_regla, 'c6', v_res));
end $$;
revoke execute on function public.fn_contador_clasificar(uuid, uuid, jsonb, text, boolean, uuid) from public, anon, authenticated, service_role;
comment on function public.fn_contador_clasificar(uuid, uuid, jsonb, text, boolean, uuid) is 'c8: EL ÚNICO CAMINO AL LIBRO: fn_banco_clasificar (c6) en nombre del dueño con las líneas de Edgar; la propuesta pendiente queda aprobada o editada (o se inserta una de Edgar), y si se pide, se aprende la regla del comercio. (C-F3) Antes pregunta a la Bandeja nueva, si está (fn_bandeja_freno_c8): lo de un prestamista no entra por aquí como un gasto, algo personal o un pago por trabajo (MX008).';

-- ---------------------------------------------------------------------
-- 3 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la marca
--     (su sección 0), el freno que contesta a c8 (la 7) y el control con el
--     cuadre 45 (la 15).
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026120501::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

create or replace function public.fn_bandeja_freno_c8(p_movimiento uuid, p_lineas jsonb) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m   movimientos_banco;
  pr  jsonb;
  c_d constant text := ' No se registró nada. Se contesta en la tarjeta nueva de ese movimiento, en la Bandeja: ahí, si de verdad es otra '
                       'cosa, lo eliges en la lista y te pregunto por qué. Si ahora no te sale así, vuelve a abrir la Bandeja en un rato.';
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' or m.monto = 0 then
    return null;
  end if;
  pr := fn_bandeja_prestamista(m.desc_norm);
  if pr is null then
    return null;
  end if;
  -- ¿alguna línea baja (o sube) una deuda? Entonces no es «entero como un gasto»
  -- (lo que no es una lista no tiene líneas: frena)
  if exists (select 1
               from jsonb_array_elements(case when jsonb_typeof(p_lineas) = 'array' then p_lineas else '[]'::jsonb end) x
               join cuentas k on k.codigo = btrim(x->>'cuenta')
              where k.tipo = 'pasivo') then
    return null;
  end if;
  if m.monto < 0 and pr->>'por' = 'linea' then
    return format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda no es un '
                  'gasto, y sus intereses se dicen en su tarjeta—, y por aquí entraría entero como un gasto, como algo tuyo o como un '
                  'pago por trabajo.', pr->>'prestamista') || c_d;
  elsif m.monto < 0 then
    return format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                  'son intereses—, y por aquí entraría entera como un gasto, como algo tuyo o como un pago por trabajo.',
                  pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) || c_d;
  elsif pr->>'por' = 'linea' then
    return format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, y por aquí entraría como otra cosa.',
                  pr->>'prestamista') || c_d;
  end if;
  return format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, y por aquí entraría como otra cosa.',
                pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) || c_d;
end $$;
revoke execute on function public.fn_bandeja_freno_c8(uuid, jsonb) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_freno_c8(uuid, jsonb) is 'c17: (C-F3) lo que la puerta de la IA de antes (c8: fn_contador_clasificar) pregunta antes de registrar: si el movimiento pendiente es de un prestamista (fn_bandeja_prestamista) y ninguna de las líneas va a una cuenta de deuda, el texto del freno, en llano (c8 lo lanza como MX008 y no registra); si no, nulo. Por esa puerta no se levanta: se contesta en la tarjeta de la Bandeja, que pide el porqué después de leerlo. No es de la API; solo lee.';

create or replace function public.fn_bandeja_control()
returns table (orden int, control text, nivel text, ok boolean, filas bigint, esperadas bigint, detalle text)
language sql stable
set search_path = public, pg_temp
as $$
  with ve as (select current_user not in ('authenticated', 'anon', 'service_role') or coalesce(es_dueno(), false) as si),
       cfg as (select * from bandeja_config where id = 1),
       vivo as (select h.*, mb.estado as mov_estado, mb.asiento_id as mov_asiento, mb.descripcion, mb.fecha, mb.desc_norm
                  from bandeja_hechos h left join movimientos_banco mb on mb.id = h.movimiento_id
                 where h.deshecho_el is null)
  select z.orden, z.control, z.nivel, z.ok, z.filas, z.esperadas, z.detalle
    from ve
    cross join lateral (
      select 10 as orden, 'bandeja: la configuración (una fila)'::text as control, 'cuadre'::text as nivel,
             (select count(*) from cfg) = 1 as ok, (select count(*) from cfg) as filas, 1::bigint as esperadas,
             case when (select count(*) from cfg) <> 1 then 'falta la fila de bandeja_config: vuelve a pegar c17-bandeja.sql' end as detalle
      union all
      -- 20: lo que entró solo es SOLO lo permitido: un cargo de un comercio, de algo personal o de un gasto que NO lleva obra,
      --     y que no va a un prestamista (el tope de entonces no se sabe: se mira el máximo que la tabla deja poner)
      select 20, 'bandeja: nada entró solo fuera de lo permitido', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → deshazlo en la Bandeja (Registrado solo → Deshacer) y avisa' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.solo
                 and (v.monto >= 0 or v.accion not in ('gasto', 'personal') or coalesce(v.memoria_clave, '') not like 'C:%'
                      or abs(v.monto) > 5000 or v.datos ? 'proyecto_id'
                      or (v.accion = 'gasto'
                          and (select k.regla_obra from cuentas k where k.codigo = v.datos->>'cuenta') = 'obligatoria')
                      -- (cuarta vuelta) ni lo que el banco dice que va a un prestamista: la cuota de un préstamo
                      or fn_bandeja_prestamista(v.desc_norm) is not null)) t
      union all
      -- 30: una propuesta del «Dímelo» aprobada tiene su registro
      select 30, 'bandeja: cada propuesta aprobada del «Dímelo» tiene su registro', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) aprobada(s) sin su registro en bandeja_hechos', t.n) end
        from (select count(*) as n from bandeja_dimelo q
               where q.estado = 'aprobada' and not exists (select 1 from bandeja_hechos h where h.id = q.hecho_id)) t
      union all
      -- 40: permisos: ninguna función de la capa es SECURITY DEFINER, las tablas con RLS, y anon no ejecuta nada
      select 40, 'bandeja: permisos (sin SECURITY DEFINER, RLS, nada para anon)', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → vuelve a pegar c17-bandeja.sql' end
        from (select count(*) as n, left(string_agg(x.que, '; '), 1200) as d
                from (select 'SECURITY DEFINER: ' || p.proname as que
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%' and p.prosecdef
                      union all
                      select 'anon ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                         and has_function_privilege('anon', p.oid, 'execute')
                      union all
                      select 'la API ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace
                         and p.proname in ('fn_bandeja_dimelo_contexto', 'fn_bandeja_dimelo_guardar', 'fn_bandeja_solo_programado',
                                           'fn_bandeja_precondiciones', 'fn_bandeja_guarda', 'fn_bandeja_sin_datos', 'fn_bandeja_sin_datos_jsonb',
                                           'fn_bandeja_freno_c8')
                         and (has_function_privilege('authenticated', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute'))
                      union all
                      select 'sin RLS: ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos') and not k.relrowsecurity
                      union all
                      select 'anon lee ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos')
                         and (has_table_privilege('anon', k.oid, 'select') or has_table_privilege('service_role', k.oid, 'select'))) x) t
      union all
      -- 45 (C-F3): la puerta de la IA de antes (c8: fn_contador_clasificar) trae el candado del prestamista: pregunta a
      --     fn_bandeja_freno_c8 antes de registrar. Si alguien vuelve a pegar una c8-contador.sql anterior al 5-dic, el candado
      --     se va sin avisar (la pantalla seguiría sin pintar el botón solo mientras la Bandeja nueva cargue): aquí se ve
      select 45, 'bandeja: el freno del prestamista está también en la puerta de la IA de antes', 'cuadre', t.ok, case when t.ok then 0 else 1 end, 0,
             case when not t.ok then 'fn_contador_clasificar (c8) no pregunta a fn_bandeja_freno_c8: la cuota de un préstamo puede entrar '
                                     'entera como un gasto por «Según la IA · ✓ Así es» → pega la c8-contador.sql de hoy (o el arreglo '
                                     'docs/conta/arreglos/2026-12-05-freno-prestamista.sql)' end
        from (select coalesce((select p.prosrc ~ 'fn_bandeja_freno_c8\(\$1, \$2\)'
                                 from pg_proc p
                                where p.oid = to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)')), false)
                     and to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null as ok) t
      union all
      -- 50: una regla «que entre solo» es de un comercio, y de algo personal o de un gasto que no lleva obra (lo impide la
      --     tabla, salvo la regla de la cuenta, que puede cambiar después; aquí se ve)
      select 50, 'bandeja: las reglas «que entre solo» son de comercios y no llevan obra', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → apágala en la Bandeja (Lo que recuerdo)' end
        from (select count(*) as n, left(string_agg(bm.clave, '; '), 600) as d
                from bandeja_memoria bm
               where bm.solo and not (bm.clase = 'comercio' and bm.accion in ('gasto', 'personal') and not (bm.datos ? 'obra')
                                      and (bm.accion = 'personal'
                                           or (select k.regla_obra from cuentas k where k.codigo = bm.datos->>'cuenta') is distinct from 'obligatoria'))) t
      union all
      -- 60 (aviso): lo registrado que alguien des-casó por otro lado (sigue marcado como hecho)
      select 60, 'bandeja: lo registrado sigue como se dejó', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → se des-casó fuera de la Bandeja: vuelve a contestarlo allí' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.mov_estado is null or v.mov_estado = 'pendiente' or v.mov_asiento is distinct from v.asiento_id) t
      union all
      -- 65 (aviso): lo registrado cuyo recibo llegó después y espera a Edgar (el gasto está dos veces hasta que diga; c6 lo
      --     tiene en rojo en su control: aquí se dice dónde se contesta)
      select 65, 'bandeja: ningún recibo esperando por lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → abre la Bandeja: salen arriba con «Es su recibo» / «Es otra compra»' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', mb.fecha, mb.monto, coalesce(mb.descripcion, '')), '; '), 1200) as d
                from movimientos_banco mb
               where mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket') t
      union all
      -- 70 (aviso): dinero de un préstamo registrado sin que el préstamo esté dado de alta
      select 70, 'bandeja: los préstamos recibidos están dados de alta', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → da de alta el préstamo con su contrato (fn_prestamo_guardar, en el SQL Editor): sin eso sus cuotas no se reparten entre capital e intereses' end
        from (select count(*) as n, left(string_agg(format('%s %s de %s', v.fecha, v.monto, coalesce(v.datos->>'prestamista', '?')), '; '), 800) as d
                from vivo v
               where v.accion = 'prestamo' and not (v.datos ? 'prestamo_id') and not (v.datos ? 'linea')
                 and not exists (select 1 from prestamos p
                                  where position(upper(btrim(p.prestamista)) in upper(coalesce(v.datos->>'prestamista', '¿'))) > 0
                                     or position(upper(btrim(coalesce(v.datos->>'prestamista', '¿'))) in upper(p.prestamista)) > 0)) t
      union all
      -- 80 (aviso): la tarea que registra sola falló la última vez
      select 80, 'bandeja: la tarea que registra sola', 'aviso', (select (c.solo_ultimo->>'error') is null from cfg c), 0, 0,
             (select 'la última corrida falló: ' || (c.solo_ultimo->>'error') from cfg c where c.solo_ultimo ? 'error')
      union all
      -- 90 (aviso): lo de la IA (c8) que sigue pendiente en un movimiento que la Bandeja ya registró (la pantalla lo cierra
      --     al abrirse, y la tarea lo suyo; si queda, el cierre del mes lo cuenta como «esperando tu toque»)
      select 90, 'bandeja: ninguna propuesta de la IA abierta en lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) de la IA siguen pendientes en movimientos que ya se registraron desde la Bandeja → abre la Bandeja con el código del teléfono: se cierran solas', t.n) end
        from (select count(*) as n from contador_propuestas q
               where q.estado = 'pendiente'
                 and exists (select 1 from vivo v where v.movimiento_id = q.movimiento_id and v.mov_estado is distinct from 'pendiente'
                                                    and v.mov_estado is not null)) t
    ) z
   where ve.si
$$;
revoke execute on function public.fn_bandeja_control() from public, anon, service_role;
grant  execute on function public.fn_bandeja_control() to authenticated;
comment on function public.fn_bandeja_control() is 'c17: el control de la Bandeja nueva: la configuración, que nada entró solo fuera de lo permitido (nunca algo de obra), que cada propuesta aprobada tiene su registro, los permisos, que la puerta de la IA de antes trae el freno del prestamista (45, C-F3) y las reglas «que entre solo» (cuadres), y lo registrado que se des-casó por fuera, los recibos que llegaron después y esperan, los préstamos sin dar de alta, la tarea y lo de la IA que quedó abierto en lo ya registrado (avisos).';

-- ---------------------------------------------------------------------
-- 4 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_x     text;
  v_err   text;
  v_entro boolean := false;
  v_gasto text;
  v_dueno uuid;
  v_nc    int;
  v_nd    int;
  v_no    int;
  v_mal   int;
  m       record;
  c_ini   constant text := '^El banco dice que este dinero (va a|lo deposita|viene de) ';
  c_fin   constant text := ' No se registró nada. Se contesta en la tarjeta nueva de ese movimiento, en la Bandeja: ahí, si de verdad es '
                           'otra cosa, lo eliges en la lista y te pregunto por qué. Si ahora no te sale así, vuelve a abrir la Bandeja en un rato.';
begin
  if public.fn_bandeja_version() is distinct from 2026120501 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026120501.',
                       public.fn_bandeja_version());
  end if;
  v_filas := v_filas || 'ok: la marca de la Bandeja es 2026120501'::text;
  -- el candado está en la puerta, y lo que contesta no es de la API ni SECURITY DEFINER
  if not exists (select 1 from public.fn_bandeja_control() k where k.orden = 45 and k.nivel = 'cuadre' and k.ok)
     or (select position('fn_bandeja_freno_c8($1, $2)' in p.prosrc) = 0 or position('fn_bandeja_freno_c8($1, $2)' in p.prosrc) > position('fn_contador_suplantar()' in p.prosrc)
           from pg_proc p where p.oid = to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)')) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F3 NO se aplicó, no se tocó nada: la puerta de la IA de antes no quedó con el candado (el cuadre 45 de la '
                'Bandeja no está en verde).';
  end if;
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.oid in (to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)'),
                   to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)'))
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')
          or has_function_privilege('service_role', p.oid, 'execute') or has_function_privilege('public', p.oid, 'execute'));
  if v_x is not null or to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is null
     or has_function_privilege('anon', 'public.fn_bandeja_control()', 'execute')
     or has_function_privilege('service_role', 'public.fn_bandeja_control()', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_bandeja_control()', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_bandeja_version()', 'execute')
     or has_function_privilege('anon', 'public.fn_bandeja_version()', 'execute') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).',
                       coalesce(v_x, 'fn_bandeja_freno_c8, fn_bandeja_control o fn_bandeja_version'));
  end if;
  v_filas := v_filas || 'ok: el botón de antes de la IA («Según la IA · ✓ Así es» y «Según yo») ya le pregunta a la Bandeja antes de registrar: el freno del prestamista está puesto en la base, y lo que contesta no está en la API'::text;
  -- CON LO QUE HOY ESPERA EN LA BANDEJA (solo lee): lo que el banco dice de un prestamista frena como un gasto y como algo personal,
  -- no frena si una parte baja la deuda, y lo demás no frena
  select k.codigo into v_gasto
    from public.cuentas k
   where k.tipo in ('gasto', 'otro_gasto') and k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true)
     and k.regla_obra is distinct from 'obligatoria' and coalesce(to_jsonb(k)->>'saldo_normal', 'debe') <> 'haber'
     and exists (select 1 from public.v_contador_cuentas v where v.codigo = k.codigo)
   order by (k.codigo = '7100') desc, (k.tipo = 'otro_gasto') desc, k.codigo
   limit 1;
  if v_gasto is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F3 NO se aplicó, no se tocó nada: no hay en el plan una cuenta de gasto con la que comprobarlo.';
  end if;
  select count(*) filter (where t.pr and t.monto < 0), count(*) filter (where t.pr and t.monto > 0), count(*) filter (where not t.pr),
         count(*) filter (where (t.pr and (t.g is null or t.g !~ c_ini or right(t.g, length(c_fin)) <> c_fin or t.p is null or t.d is not null))
                             or (not t.pr and (t.g is not null or t.p is not null)))
    into v_nc, v_nd, v_no, v_mal
    from (select mb.monto, public.fn_bandeja_prestamista(mb.desc_norm) is not null as pr,
                 public.fn_bandeja_freno_c8(mb.id, jsonb_build_array(jsonb_build_object('cuenta', v_gasto))) as g,
                 public.fn_bandeja_freno_c8(mb.id, '[{"cuenta": "3200"}]'::jsonb) as p,
                 public.fn_bandeja_freno_c8(mb.id, (select jsonb_build_array(jsonb_build_object('cuenta', min(k.codigo), 'monto', '1.00'),
                                                                             jsonb_build_object('cuenta', v_gasto))
                                                      from public.cuentas k where k.tipo = 'pasivo' and k.imputable)) as d
            from public.movimientos_banco mb where mb.estado = 'pendiente' and mb.monto <> 0) t;
  if v_mal > 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: en %s de los movimientos que esperan, el freno no contestó lo que '
                       'tenía que contestar.', v_mal);
  end if;
  v_filas := v_filas || case when v_nc + v_nd = 0
    then format('ok: hoy no espera en la Bandeja ningún movimiento que el banco diga de un prestamista (de %s que esperan): cuando llegue uno, por el botón de antes no entrará como un gasto', v_no)
    else format('ok: hoy esperan en la Bandeja %s que el banco dice de un prestamista (%s; %s): por el botón de antes ya no entran como un gasto ni como algo tuyo; se contestan en su tarjeta. %s',
                case when v_nc + v_nd = 1 then '1 movimiento' else (v_nc + v_nd) || ' movimientos' end,
                case when v_nc = 1 then '1 que sale: una cuota o un pago' else v_nc || ' que salen: cuotas o pagos' end,
                case when v_nd = 1 then '1 que entra' else v_nd || ' que entran' end,
                case when v_no = 0 then 'No espera nada más' when v_no = 1 then 'El otro que espera no cambia'
                     else 'Los otros ' || v_no || ' que esperan no cambian' end) end;
  -- Y POR LA PUERTA DE VERDAD, con uno de ellos (el cargo más reciente), sin registrar nada: tiene que contestar MX008 con el texto.
  -- (Si entrara, se deshace aquí mismo y el arreglo para.)
  select mb.id, mb.fecha, mb.monto into m
    from public.movimientos_banco mb
   where mb.estado = 'pendiente' and mb.monto < 0 and public.fn_bandeja_prestamista(mb.desc_norm) is not null
   order by mb.fecha desc, mb.id limit 1;
  select c.dueno into v_dueno from public.contador_config c where c.id = 1;
  if m.id is not null and v_dueno is not null then
    begin
      perform public.fn_contador_clasificar(m.id, v_dueno, jsonb_build_array(jsonb_build_object('cuenta', v_gasto)), null, false, null);
      v_entro := true;
      raise exception using errcode = 'MXT03';
    exception
      when sqlstate 'MXT03' then null;
      when others then v_err := sqlstate || ': ' || sqlerrm;
    end;
    if v_entro or v_err is null or v_err !~ ('^MX008: ' || substr(c_ini, 2)) or right(v_err, length(c_fin)) <> c_fin then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: probado con un cargo de un prestamista que espera en la Bandeja, '
                         'la puerta de la IA de antes %s%s', coalesce('contestó otra cosa: ' || rtrim(left(v_err, 500), '.'), 'lo habría registrado'),
                         case when v_err like '55P03%' then '. La base estaba ocupada en ese momento: pega el arreglo otra vez en un minuto.'
                              else '.' end);
    end if;
    v_filas := v_filas || format('ok: probado con uno de ellos (el cargo de %s del %s), sin registrar nada. El botón de antes contesta: «%s»',
                                 public.fn_bandeja_usd(abs(m.monto)), to_char(m.fecha, 'DD/MM/YYYY'), substr(v_err, 8));
  end if;
  -- nada de lo guardado cambió
  if current_setting('mx_cf3.foto', true) is distinct from (
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(mb.id::text || mb.estado || coalesce(mb.asiento_id::text, '') || coalesce(mb.casado_clase, ''), ',' order by mb.id)), '')
         from public.movimientos_banco mb),
      (select count(*) || ':' || coalesce(max(a.creado_el)::text, '') from public.asientos a),
      (select count(*) || ':' || coalesce(md5(string_agg(q.id::text || q.estado || coalesce(q.asiento_id::text, ''), ',' order by q.id)), '')
         from public.contador_propuestas q),
      (select count(*) || ':' || coalesce(md5(string_agg(r.id::text || r.activa::text || r.patron || r.lineas::text, ',' order by r.id)), '')
         from public.contador_reglas r),
      (select count(*) || ':' || coalesce(md5(string_agg(h.id::text || coalesce(h.deshecho_el::text, ''), ',' order by h.id)), '')
         from public.bandeja_hechos h),
      (select count(*) || ':' || coalesce(md5(string_agg(b.clave || b.activa::text || b.solo::text || b.accion || b.datos::text, ',' order by b.clave)), '')
         from public.bandeja_memoria b),
      (select md5(g::text) from public.bandeja_config g where g.id = 1),
      (select md5((to_jsonb(c) - 'actualizado')::text) from public.contador_config c where c.id = 1)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F3 NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, '
                'una propuesta). Pégalo otra vez con la pantalla de Contabilidad cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los movimientos del banco, los asientos, las propuestas de la IA y lo que la IA y la Bandeja recuerdan siguen como estaban'::text;
  -- los cuadres de la Bandeja (el 40, permisos, y el 45, el candado, ya se miraron arriba; si otro está en rojo es de antes y se dice)
  select string_agg(k.control || coalesce(': ' || k.detalle, ''), ' · ' order by k.orden) into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if exists (select 1 from public.fn_bandeja_control() k where k.orden in (40, 45) and not k.ok) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F3 NO se aplicó, no se tocó nada: los permisos o el candado de la Bandeja no quedaron en verde: %s',
                       left(v_x, 600));
  end if;
  v_filas := v_filas || case when v_x is null
    then format('ok: los cuadres de la Bandeja, en verde (%s, con el nuevo: «el freno del prestamista está también en la puerta de la IA de antes»)',
                (select count(*) from public.fn_bandeja_control() k where k.nivel = 'cuadre'))
    else 'ok: el cuadre nuevo de la Bandeja («el freno del prestamista está también en la puerta de la IA de antes») y el de sus permisos, en verde. OJO, no es de este arreglo y ya estaba así: '
         || left(replace(v_x, chr(10), ' '), 500) end;
  v_filas := v_filas || 'ok: listo. No hay que hacer nada más: ni desplegar la función «contador» ni tocar «Casar otra vez». Lo de un prestamista se contesta en su tarjeta de la Bandeja, como hasta hoy'::text;
  perform set_config('mx_cf3.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf3.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
