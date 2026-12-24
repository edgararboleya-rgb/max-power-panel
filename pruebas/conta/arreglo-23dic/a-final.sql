
-- ---------------------------------------------------------------------
-- 4 · LAS MARCAS de los puentes y del banco, lo último que se pone: la
--     base solo dice que tiene esta parte cuando todo lo de arriba entró.
-- ---------------------------------------------------------------------
@@MARCAS@@
-- ---------------------------------------------------------------------
-- 5 · LAS HUELLAS del banco y del libro se sellan otra vez (solo si
--     cambiaron: la segunda vez no hace nada).
-- ---------------------------------------------------------------------
  v_paso := 'el sello de las huellas del banco y del libro'; v_quien := 'la app abierta en algún aparato';
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    perform set_config('mx_l23a.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c3-puentes.sql y c6-banco.sql (arreglo del 23-dic-2026, primera parte)');
    perform set_config('mx_l23a.sello', 'si', true);
  end if;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final';
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_l23a.ya', true) = 'si';
  v_c17   bigint := current_setting('mx_l23a.c17', true)::bigint;
  v_x     text;
  v_y     text;
  v_ok    boolean;
  v_det   text;
  v_n     int;
  v_t     int;
  v_per   text;
  -- los comentarios que esta parte pone: la función y la huella del texto de su comentario
  c_com   constant text[][] := array[
@@COMENTARIOS@@];
begin
  if public.fn_puente_version() is distinct from 2026122301 or public.fn_banco_version() is distinct from 2026122301
     or public.fn_bandeja_version() is distinct from v_c17 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja esta parte. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la primera parte (los puentes y el banco de hoy): no se cambió nada'
                             else 'ok: PRIMERA PARTE PUESTA: los puentes y el banco ya son los de hoy' end;
  -- las funciones son las de las capas de hoy, letra por letra, y con sus permisos
  select coalesce(string_agg(split_part(e.par, '=', 1), ', ' order by e.n), ''), count(*), (select count(*) from unnest(string_to_array(current_setting('mx_l23a.hoy'), ';')))
    into v_x, v_n, v_t
    from unnest(string_to_array(current_setting('mx_l23a.hoy'), ';')) with ordinality as e(par, n)
    left join pg_proc p on p.oid = to_regprocedure('public.' || split_part(e.par, '=', 1))
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> split_part(e.par, '=', 2)
      or (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
         || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
         || (has_function_privilege('service_role', p.oid, 'execute')::int)::text <> split_part(e.par, '=', 3);
  if v_n > 0 then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, alguna función no es la de las capas de hoy o no tiene sus permisos. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, el comentario de alguna función no es el de las capas de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  if current_setting('mx_l23a.secdef') is distinct from (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarla hay más funciones con permisos de dueño de la base que antes, y este arreglo no trae ninguna. Avisa.';
  end if;
  v_filas := v_filas || format('ok: las %s funciones de los puentes y del banco de esta parte son las de las capas de hoy, con sus permisos: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión', v_t);
  -- la tabla del enlace y el índice del libro, como los deja su capa
  select (
@@FORMA@@) into v_x;
  if v_x is distinct from '@@FORMA_MD5@@' then
    raise exception using errcode = 'MX000',
      message = c_no || 'la tabla nueva (donde queda escrito qué gasto va unido a qué cargo) o el índice del libro no quedaron como los deja su capa. Avisa.';
  end if;
  select count(*) into v_n from public.puente_en_banco;
  if not v_ya and v_n <> 0 then
    raise exception using errcode = 'MX000', message = c_no || 'la tabla nueva no quedó vacía. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la tabla nueva donde queda escrito qué gasto va unido a qué cargo ya registrado está puesta%s: solo la lee el dueño, y nadie de la app la escribe ni la borra a mano; y el índice del libro que encuentra esos enlaces, puesto',
                               case when v_n = 0 then ', vacía' else format(' (hoy tiene %s filas, de lo que la Bandeja ya unió)', v_n) end);
  -- las huellas, selladas; las protecciones, en verde
  if exists (select 1 from public.fn_banco_huellas() h full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5)
     or exists (select 1
                  from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
                  full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                         on a.tipo = h.tipo and a.objeto = h.objeto
                 where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000', message = c_no || 'las huellas del banco o del libro no quedaron selladas. Avisa.';
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte las protecciones del banco no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  select bool_and(c.ok) filter (where c.control = 'triggers'), max(c.detalle::text) filter (where c.control = 'triggers'),
         coalesce(max((select coalesce(regexp_replace(string_agg(f.t, '; ' order by f.t), '\s+', ' ', 'g'), 'no dice qué')
                         from jsonb_array_elements_text(c.detalle->'fallan') f(t))) filter (where c.control = 'permisos' and c.ok is distinct from true), '')
    into v_ok, v_det, v_per
    from public.fn_verificar_cadena() c;
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte las protecciones del libro no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (los permisos del libro, como estaban: si ya no estaban en verde, se dice; no es de este arreglo)
  if v_per is distinct from current_setting('mx_l23a.permisos') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los permisos del libro no quedan como estaban. Avisa (para quien lo revise, el control «permisos»: antes, «%s»; ahora, «%s»).',
                               left(current_setting('mx_l23a.permisos'), 600), left(v_per, 600));
  end if;
  v_filas := v_filas || (case when coalesce(current_setting('mx_l23a.sello', true), '') = 'si'
                              then 'ok: las huellas del banco y del libro, selladas otra vez; sus protecciones, en verde'
                              else 'ok: las huellas del banco y del libro ya estaban selladas con esto; sus protecciones, en verde' end
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo esta parte). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- los controles de los puentes y los cuadres de la Bandeja (que en esta parte sigue siendo la de antes), como estaban
  select coalesce(string_agg(k.control, ',' order by k.control), '') into v_x from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_x is distinct from current_setting('mx_l23a.puentes') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los controles de los puentes no quedan como estaban. Avisa (para quien lo revise: antes, sin verde: «%s»; ahora: «%s»).',
                               current_setting('mx_l23a.puentes'), v_x);
  end if;
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_y from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_y is distinct from current_setting('mx_l23a.cuadres') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los cuadres de la Bandeja no quedan como estaban. Avisa (para quien lo revise: antes, en rojo: «%s»; ahora: «%s»).',
                               current_setting('mx_l23a.cuadres'), v_y);
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja, como antes (%s)',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- nada de lo guardado cambió
  execute current_setting('mx_l23a.foto_sql') into v_x;
  if v_x is distinct from current_setting('mx_l23a.foto') then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, un recibo o un registro). Pégalo otra vez.';
  end if;
  v_filas := v_filas || text 'ok: esta parte no registró ni unió nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  v_filas := v_filas || case when v_c17 = 2026122301
                             then 'ok: la segunda parte (la Bandeja de hoy) ya estaba pegada también: no falta nada de este arreglo'
                             else 'ok: FALTA LA SEGUNDA PARTE: pega ahora 2026-12-23-bandeja-gastos-y-depositos-2de2.sql. Hasta entonces la app funciona como antes de pegar nada (la Bandeja sigue siendo la de antes)' end;
  perform set_config('mx_l23a.filas', array_to_string(v_filas, chr(10)), true);
end;

-- ---------------------------------------------------------------------
-- LO QUE FALLE EN EL BLOQUE SE DICE EN LLANO, y no queda nada hecho (el
-- bloque entero es una sola orden: o entra todo, o nada).
-- ---------------------------------------------------------------------
exception
  -- (la app usando la base, o la base lenta)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base estaba ocupada (' || v_quien || '). Cierra la app, espera un minuto y pégalo otra vez.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada; si vuelve a salir, avisa.';
  when others or assert_failure then
    -- (lo que este bloque ya dijo en llano pasa tal cual)
    if sqlstate = 'MX000' and left(sqlerrm, length(c_no)) = c_no then
      raise;
    end if;
    -- (dos pegados a la vez cambiando lo mismo: la base no espera, corta al segundo)
    if sqlstate = 'XX000' and sqlerrm like 'tuple concurrently %' then
      raise exception using errcode = 'MX000',
        message = c_no || 'la base estaba ocupada (algo más la estaba cambiando en ese mismo momento: otro pegado a la vez). Espera un minuto y pégalo otra vez; si vuelve a salir, avisa.';
    end if;
    raise exception using errcode = 'MX000',
      message = c_no || format('falló algo que este arreglo no esperaba. No lo pegues otra vez: avisa (para quien lo revise: en el paso «%s», error %s: %s).',
                               v_paso, sqlstate, left(sqlerrm, 600));
end $mx_l23a$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l23a.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
