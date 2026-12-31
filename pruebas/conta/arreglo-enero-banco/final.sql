-- ---------------------------------------------------------------------
-- 4 · LAS DOS MARCAS, lo último que se pone: la base solo dice que tiene
--     este arreglo cuando todo lo de arriba entró. (La de los puentes no
--     cambia: este arreglo no los toca.)
-- ---------------------------------------------------------------------
@@MARCAS@@
-- ---------------------------------------------------------------------
-- 5 · LAS HUELLAS del banco y del libro se sellan otra vez (solo si
--     cambiaron: la segunda vez no hace nada).
-- ---------------------------------------------------------------------
  v_paso := 'el sello de las huellas del banco y del libro'; v_quien := 'la app abierta en algún aparato';
declare
  v_sello boolean := false;
begin
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    v_sello := true;
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql y c17-bandeja.sql (arreglo del 2-ene-2027)');
    v_sello := true;
  end if;
  perform set_config('mx_e59.sello', case when v_sello then 'si' else 'no' end, true);
end;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final';
declare
  v_filas text[] := '{}';
  v_per   text;
  v_tot   bigint;                  -- (los pendientes que esperan con «otro total»)
  v_ids   uuid[];                  -- (de ellos, los que no pueden ser de tarjeta: un Zelle, un ACH o un cheque de una cuenta del banco)
  v_cand  int;
  v_vis   int := 0;                -- (cuántos de esos dio tiempo a mirar otra vez)
  v_dej   int := 0;                -- (y cuántos dejan de esperar con «otro total»)
  v_no    text;                    -- (si no se pudieron contar, por qué)
  v_id    uuid;
  v_t0    timestamptz;
  v_unid  int;
  v_sig   int;
  v_rojo  text;
begin
  if public.fn_puente_version() is distinct from 2026122401 or public.fn_banco_version() is distinct from 2027010201
     or public.fn_bandeja_version() is distinct from 2027010201 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja este arreglo. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía este arreglo (el banco y la Bandeja del 2 de enero): no se cambió nada'
                             else 'ok: PUESTO: el banco y la Bandeja ya son los del 2 de enero, los dos a la vez' end;
  -- las funciones son las de las capas de hoy, letra por letra, con sus permisos y su configuración
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_esperado[i][1] as f, c_esperado[i][3] as h, c_esperado[i][5] as acl, c_esperado[i][6] as cfg, i as n from generate_subscripts(c_esperado, 1) i) e
    left join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> e.h
      or (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
         || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
         || (has_function_privilege('service_role', p.oid, 'execute')::int)::text <> e.acl
      or p.provolatile::text || coalesce('|' || array_to_string(p.proconfig, '|'), '') <> e.cfg;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarlo, alguna función no es la de las capas de hoy, o no tiene sus permisos o su configuración. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarlo, el comentario de alguna función no es el de las capas de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  if v_secdef is distinct from (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef)
     or exists (select 1 from pg_proc p
                 where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                   and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'))) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarlo hay más funciones con permisos de dueño de la base que antes, o alguna de la Bandeja para quien no tiene sesión, y este arreglo no trae ninguna. Avisa.';
  end if;
  -- (lo que la capa de la Bandeja mira al pegarse entera: lo que tiene debajo, y que todo lo suyo lleva su nombre)
  v_x := public.fn_bandeja_precondiciones();
  if v_x is not null then
    raise exception using errcode = 'MX000', message = c_no || format('la Bandeja de hoy no da por bueno lo que tiene debajo. Avisa (lo que dice: %s).', left(v_x, 600));
  end if;
  -- (la regla nueva, dos veces escrita: la del banco y su copia de la Bandeja tienen que ser la misma, letra por letra)
  if (select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_banco_no_tarjeta(text,text,text,text)'))
     is distinct from (select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_no_tarjeta(text,text,text,text)')) then
    raise exception using errcode = 'MX000', message = c_no || 'la regla nueva no quedó igual en el banco y en la Bandeja. Avisa (para quien lo revise: fn_banco_no_tarjeta y fn_bandeja_no_tarjeta).';
  end if;
  v_filas := v_filas || format('ok: las %s funciones de este arreglo son las de las capas de hoy, con sus permisos y su configuración: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión', array_length(c_esperado, 1));
  -- las huellas, selladas; las protecciones, en verde
  if exists (select 1 from public.fn_banco_huellas() h full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5)
     or exists (select 1
                  from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla', 'candado')) h
                  full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla', 'candado')) a
                         on a.tipo = h.tipo and a.objeto = h.objeto
                 where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000', message = c_no || 'las huellas del banco o del libro no quedaron selladas. Avisa.';
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo las protecciones del banco no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  select bool_and(c.ok) filter (where c.control = 'triggers'), max(c.detalle::text) filter (where c.control = 'triggers'),
         coalesce(max((select coalesce(regexp_replace(string_agg(f.t, '; ' order by f.t), '\s+', ' ', 'g'), 'no dice qué')
                         from jsonb_array_elements_text(c.detalle->'fallan') f(t))) filter (where c.control = 'permisos' and c.ok is distinct from true), '')
    into v_ok, v_det, v_per
    from public.fn_verificar_cadena() c;
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo las protecciones del libro no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (los permisos del libro, como estaban: si ya no estaban en verde, se dice; no es de este arreglo)
  if v_per is distinct from v_permisos then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo los permisos del libro no quedan como estaban. Avisa (para quien lo revise, el control «permisos»: antes, «%s»; ahora, «%s»).',
                               left(v_permisos, 600), left(v_per, 600));
  end if;
  v_filas := v_filas || (case when current_setting('mx_e59.sello', true) = 'si'
                              then 'ok: las huellas del banco y del libro, selladas otra vez; las protecciones del banco y las del libro, en verde'
                              else 'ok: las huellas del banco y del libro ya estaban selladas con esto; las protecciones del banco y las del libro, en verde' end
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo este arreglo). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- los controles de los puentes y los cuadres de la Bandeja: ninguno que estuviera en verde pasa a rojo (alguno puede pasar a verde:
  -- lo que este arreglo deja de señalar)
  select coalesce(string_agg(k.control, ', ' order by k.control) filter (where not (k.control = any (v_puentes))), ''),
         coalesce(string_agg(k.control, ', ' order by k.control), '')
    into v_rojo, v_x
    from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_rojo <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo algún control de los puentes deja de estar en verde. Avisa (para quien lo revise: %s).', left(v_rojo, 600));
  end if;
  select coalesce(string_agg(k.orden::text, ', ' order by k.orden) filter (where not (k.orden = any (v_cuadres))), ''),
         coalesce(string_agg(k.orden::text, ', ' order by k.orden), '')
    into v_rojo, v_y
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_rojo <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo algún cuadre de la Bandeja pasa a rojo. Avisa (para quien lo revise: el cuadre %s; antes, en rojo: «%s»).',
                               left(v_rojo, 300), array_to_string(v_cuadres, ', '));
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja: ninguno pasa a rojo (%s)',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- HOY, CONTADO CON LA REGLA NUEVA Y SIN REGISTRAR NADA: los pendientes que esperan con «otro total» y, de ellos, los que no pueden
  -- ser de tarjeta se miran otra vez con el motor de hoy DENTRO DE UN BLOQUE QUE SE DESHACE (el error MXE59 de abajo lo deshace
  -- siempre): solo queda la cuenta. Como mucho tres segundos; lo que no dé tiempo a mirar se dice.
  select count(*) into v_tot from public.movimientos_banco m where m.estado = 'pendiente' and m.estado_motivo = 'otro_total';
  select array_agg(m.id order by m.fecha, m.id) into v_ids
    from public.movimientos_banco m
   where m.estado = 'pendiente' and m.estado_motivo = 'otro_total'
     and public.fn_banco_no_tarjeta(public.fn_banco_tipo_cuenta(m.cuenta), m.tipo_banco, m.cheque, m.desc_norm);
  v_cand := coalesce(cardinality(v_ids), 0);
  if v_cand > 0 then
    v_paso := 'contar los movimientos que dejan de esperar con «otro total»'; v_quien := 'la app abierta en algún aparato estaba casando el banco';
    v_t0 := clock_timestamp();
    begin
      foreach v_id in array v_ids loop
        exit when clock_timestamp() - v_t0 > interval '3 seconds';
        perform public.fn_banco_casar_interno(null, null, v_id, true);
        v_vis := v_vis + 1;
      end loop;
      select count(*) into v_dej
        from public.movimientos_banco m
       where m.id = any (v_ids[1:v_vis]) and not (m.estado = 'pendiente' and m.estado_motivo is not distinct from 'otro_total');
      raise exception using errcode = 'MXE59', message = 'se deshace: era solo para contar';
    exception
      when sqlstate 'MXE59' then null;
      when lock_not_available or deadlock_detected then raise;
      when others then
        v_no := format('error %s: %s', sqlstate, left(sqlerrm, 300)); v_dej := 0;
    end;
    v_paso := 'la comprobación del final'; v_quien := 'la app abierta en algún aparato';
  end if;
  -- y los ya registrados que el banco señalaba con «llegó su recibo»: los que dejan de señalarse (ya estaban unidos a su gasto)
  select count(*) filter (where not (x.id = any (coalesce((select array_agg(distinct t.movimiento_id) from public.fn_banco_tickets_llegados(null, null, false) t), '{}')))),
         (select count(distinct t.movimiento_id) from public.fn_banco_tickets_llegados(null, null, false) t)
    into v_unid, v_sig
    from unnest(v_lleg) x(id);
  -- nada de lo guardado cambió (tampoco por la cuenta de arriba, que se deshizo)
  execute c_foto into v_x;
  if v_x is distinct from v_foto then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (alguien usó la app, o corrió una tarea de la base). Espera un minuto y vuelve a pegarlo, con la app cerrada.';
  end if;
  v_filas := v_filas || text 'ok: este archivo no registró, unió ni deshizo nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  v_filas := v_filas || (case
    when v_tot = 0 then 'ok: HOY ningún movimiento del banco espera frenado con «otro total»: por esto no hay nada que mirar otra vez'
    else format('ok: HOY %s frenado%s con «otro total» (un recibo que se le parece)', case v_tot when 1 then '1 movimiento del banco espera' else v_tot || ' movimientos del banco esperan' end,
                case v_tot when 1 then '' else 's' end)
         || case when v_cand = 0 then '; ninguno es un Zelle, un ACH o un cheque de una cuenta del banco: en eso no cambia nada'
                 when v_no is not null then format('; %s un Zelle, un ACH o un cheque de una cuenta del banco, pero aquí no se pudo contar cuántos dejan de esperar: lo dirá «Casar otra vez». Avisa (para quien lo revise: %s)',
                                                   case v_cand when 1 then '1 es' else v_cand || ' son' end, v_no)
                 else format('; %s un Zelle, un ACH o un cheque de una cuenta del banco, y de %s %s por eso en cuanto toques «Casar otra vez»',
                             case v_cand when 1 then '1 es' else v_cand || ' son' end,
                             case when v_cand = 1 then 'él' when v_vis < v_cand then format('los %s que dio tiempo a mirar aquí', v_vis) else 'ellos' end,
                             case v_dej when 0 then 'ninguno deja de esperar' when 1 then '1 DEJA DE ESPERAR' else v_dej || ' DEJAN DE ESPERAR' end)
                      || case when v_vis - v_dej > 0 then format(' (%s: su recibo no se pagó con tarjeta, o el banco nombra a ese comercio)',
                                                                 case v_vis - v_dej when 1 then '1 sigue frenado' else (v_vis - v_dej) || ' siguen frenados' end) else '' end end end);
  v_filas := v_filas || (case
    when v_unid = 0 then 'ok: HOY ningún movimiento ya registrado y unido a su gasto está señalado con «llegó su recibo» por otro recibo del mismo comercio: en eso no cambia nada'
    else format('ok: HOY %s de señalarse con «llegó su recibo» por otro recibo del mismo comercio (se ve al tocar «Casar otra vez»)',
                case v_unid when 1 then '1 movimiento ya registrado y unido a su gasto deja' else v_unid || ' movimientos ya registrados y unidos a su gasto dejan' end) end
    || case v_sig when 0 then '' when 1 then '; 1 sigue señalado, como antes' else format('; %s siguen señalados, como antes', v_sig) end);
  v_filas := v_filas || text 'ok: FALTA, en esta misma sentada (si no lo hiciste ya después de pegar esto): en la app, en la Bandeja del banco, tocar «Casar otra vez», arriba, para que los movimientos que esperaban frenados se miren otra vez con la regla nueva. No hace falta actualizar la app';
  perform set_config('mx_e59.filas', array_to_string(v_filas, chr(10)), true);
end;

-- ---------------------------------------------------------------------
-- LO QUE FALLE EN EL BLOQUE SE DICE EN LLANO, y no queda nada hecho (el
-- bloque entero es una sola orden: o entra todo, o nada).
-- ---------------------------------------------------------------------
exception
  -- (la app usando la base, o la base lenta)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base estaba ocupada (' || v_quien || '). Cierra la app, espera un minuto y vuelve a pegarlo.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y vuelve a pegarlo, mejor con la app cerrada; si vuelve a salir, avisa.';
  when others or assert_failure then
    -- (lo que este bloque ya dijo en llano pasa tal cual)
    if sqlstate = 'MX000' and left(sqlerrm, length(c_no)) = c_no then
      raise;
    end if;
    -- (dos pegados a la vez cambiando lo mismo: la base no espera, corta al segundo)
    if sqlstate = 'XX000' and sqlerrm like 'tuple concurrently %' then
      raise exception using errcode = 'MX000',
        message = c_no || 'la base estaba ocupada (algo más la estaba cambiando en ese mismo momento: otro pegado a la vez). Espera un minuto y vuelve a pegarlo; si vuelve a salir, avisa.';
    end if;
    raise exception using errcode = 'MX000',
      message = c_no || format('falló algo que este arreglo no esperaba. No lo pegues otra vez: avisa (para quien lo revise: en el paso «%s», error %s: %s).',
                               v_paso, sqlstate, left(sqlerrm, 600));
end $mx_e59_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_e59.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
