-- ---------------------------------------------------------------------
-- 5 · EL AVISO DE LOS RECIBOS, que ahora mira también los que se borran (el
--     que esperaba como repetido de uno borrado se mira otra vez). Un
--     disparador así no se puede cambiar en su sitio: se quita y se pone, y
--     para eso pide la tabla de recibos, que queda parada hasta que acaba el
--     bloque (las marcas, el sello y las comprobaciones: de la mitad a dos
--     tercios de lo que tarda). Va casi al final por eso. Si la app la está
--     usando, espera cinco segundos como mucho, lo dice en llano y no se
--     toca nada. Si ya es el de hoy, ni la pide.
-- ---------------------------------------------------------------------
  v_paso := 'el aviso de los recibos'; v_quien := 'la app abierta en algún aparato estaba usando los recibos';
  if not v_ya then
    @@TRG_QUITA@@
    @@TRG_PONE@@
  end if;

-- ---------------------------------------------------------------------
-- 6 · LAS TRES MARCAS, lo último que se pone: la base solo dice que tiene
--     este arreglo cuando todo lo de arriba entró.
-- ---------------------------------------------------------------------
@@MARCAS@@
-- ---------------------------------------------------------------------
-- 7 · LAS HUELLAS del banco y del libro se sellan otra vez (solo si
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
    perform public.fn_libro_huellas_sellar('c3-puentes.sql, c6-banco.sql y c17-bandeja.sql (arreglo del 24-dic-2026)');
    v_sello := true;
  end if;
  perform set_config('mx_l24.sello', case when v_sello then 'si' else 'no' end, true);
end;

-- ---------------------------------------------------------------------
-- 8 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final';
declare
  v_filas text[] := '{}';
  v_n     bigint;
  v_t     bigint;
  v_per   text;
  v_pen   bigint;
  v_reg   bigint;
  v_dob   bigint;
  v_mas   numeric;
begin
  if public.fn_puente_version() is distinct from 2026122401 or public.fn_banco_version() is distinct from 2026122401
     or public.fn_bandeja_version() is distinct from 2026122401 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja este arreglo. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía este arreglo (los puentes, el banco y la Bandeja de hoy): no se cambió nada'
                             else 'ok: PUESTO: los puentes, el banco y la Bandeja ya son los de hoy, los tres a la vez' end;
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
  v_filas := v_filas || format('ok: las %s funciones de este arreglo son las de las capas de hoy, con sus permisos y su configuración: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión', array_length(c_esperado, 1));
  -- el disparador de los recibos; las huellas, selladas; las protecciones, en verde
  if not exists (select 1 from pg_trigger t
                  where t.tgrelid = 'public.recibos'::regclass and t.tgname = 'trg_puente_recibos_despues'
                    and t.tgfoid = to_regprocedure('public.fn_puente_recibos_despues()') and t.tgtype = 29
                    and t.tgdeferrable and t.tginitdeferred and t.tgenabled = 'O') then
    raise exception using errcode = 'MX000', message = c_no || 'el aviso de la tabla de recibos no quedó como lo deja su capa. Avisa (para quien lo revise: trg_puente_recibos_despues).';
  end if;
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
  v_filas := v_filas || (case when current_setting('mx_l24.sello', true) = 'si'
                              then 'ok: las huellas del banco y del libro, selladas otra vez; sus protecciones, en verde'
                              else 'ok: las huellas del banco y del libro ya estaban selladas con esto; sus protecciones, en verde' end
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo este arreglo). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- los controles de los puentes y los cuadres de la Bandeja que ya había, como antes (los dos nuevos, el 27 y el 28, se dicen abajo)
  select coalesce(string_agg(k.control, ', ' order by k.control), '') into v_x from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_x is distinct from v_puentes then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo los controles de los puentes no quedan como estaban. Avisa (para quien lo revise: antes, sin verde: «%s»; ahora: «%s»).', v_puentes, v_x);
  end if;
  select coalesce(string_agg(k.orden::text, ', ' order by k.orden) filter (where not k.ok and k.orden not in (27, 28)), ''), count(*) filter (where k.orden in (27, 28)),
         count(*) filter (where k.orden = 27 and not k.ok)
    into v_y, v_n, v_t
    from public.fn_bandeja_control() k where k.nivel = 'cuadre';
  if v_y is distinct from v_cuadres or v_n <> 2 then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo los cuadres de la Bandeja no quedan como estaban. Avisa (para quien lo revise: antes, en rojo: «%s»; ahora: «%s»; de los dos nuevos salen %s).', v_cuadres, v_y, v_n);
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja que ya había, como antes (%s)',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- nada de lo guardado cambió
  execute c_foto into v_x;
  if v_x is distinct from v_foto then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (alguien usó la app, o corrió una tarea de la base). Espera un minuto y vuelve a pegarlo, con la app cerrada.';
  end if;
  v_filas := v_filas || text 'ok: este archivo no registró, unió ni deshizo nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  -- HOY, contado por la regla nueva, sin registrar nada (los cuadres 27 y 28 en rojo son esto, y no detienen el pegado)
  select count(*) filter (where not z.reg), count(*) filter (where z.reg), count(*) filter (where z.reg and z.dentro > 0), coalesce(sum(z.dentro) filter (where z.reg), 0)
    into v_pen, v_reg, v_dob, v_mas
    from (select s.movimiento, bool_or(s.registrado is not null) as reg,
                 max((select coalesce(sum((y->>'total')::numeric), 0) from jsonb_array_elements(s.partes) y where y ? 'libro')) as dentro
            from public.fn_bandeja_suma(null, null, null) s group by s.movimiento) z;
  if (v_dob > 0) is distinct from (v_t > 0) then
    raise exception using errcode = 'MX000', message = c_no || 'la regla nueva y el cuadre 27 de la Bandeja no cuentan lo mismo. Avisa.';
  end if;
  v_filas := v_filas || (case when v_pen + v_reg = 0 then 'ok: HOY ningún cargo del banco es la suma de varios gastos de Operaciones: por esto no hay nada que contestar'
    else 'ok: HOY ' || case v_pen when 0 then 'ningún cargo pendiente del banco es la suma de varios gastos de Operaciones'
                                  when 1 then 'hay 1 cargo pendiente del banco que es la suma de varios gastos de Operaciones: lo dice su tarjeta, y no entra solo'
                                  else format('hay %s cargos pendientes del banco que son la suma de varios gastos de Operaciones: lo dice su tarjeta, y ninguno entra solo', v_pen) end
         || case v_reg when 0 then '; y de los que ya registraste a mano, ninguno'
                       when 1 then '; y 1 que ya registraste a mano puede serlo: sale arriba en la Bandeja, con sus botones'
                       else format('; y %s que ya registraste a mano pueden serlo: salen arriba en la Bandeja, con sus botones', v_reg) end
         || case when v_dob > 0 then format('. OJO: %s tiene su dinero HOY DOS VECES en el libro, %s de más: contéstalo hoy mismo', case when v_reg = 1 then 'ese' when v_dob = 1 then '1 de esos'
                                            else v_dob || ' de esos, cada uno,' end, public.fn_bandeja_usd(v_mas))
                 when v_reg > 0 then '. Hoy no hay dinero dos veces por esto' else '' end end);
  -- (las que ya entraron por los dos lados van con su nombre, como en la pantalla de la Bandeja: el cuadre 28)
  select count(*), count(*) filter (where f.dos), string_agg(f.txt, '; ' order by f.n) filter (where f.dos and f.n <= 3)
    into v_n, v_t, v_x
    from (select g.dos, row_number() over (partition by g.dos order by r.total desc, r.id) as n,
                 format('la %s de «%s», de %s', btrim(left(regexp_replace(coalesce(r.num_recibo, ''), '\s+', ' ', 'g'), 30)),
                        btrim(left(regexp_replace(coalesce(r.proveedor, ''), '\s+', ' ', 'g'), 40)), public.fn_bandeja_usd(r.total)) as txt
            from (select f.entero, bool_or(f.entero_dentro) and bool_or(f.parte_dentro) as dos from public.fn_puentes_factura_partes(null) f group by f.entero) g
            join public.recibos r on r.id = g.entero) f;
  v_filas := v_filas || (case v_n when 0 then 'ok: HOY ninguna factura de Operaciones está anotada entera y además por partes'
                                  when 1 then 'ok: HOY hay 1 factura de Operaciones anotada entera y además por partes: si es la misma compra, desde ahora no entran los dos lados; y si son compras distintas, se dice en la Bandeja, con su botón'
                                  else format('ok: HOY hay %s facturas de Operaciones anotadas enteras y además por partes: si son la misma compra, desde ahora no entran los dos lados; y si son compras distintas, se dice en la Bandeja, con su botón', v_n) end
         || case when v_t > 0 then format('. OJO: %s ya entró por los dos lados y, si es una sola compra, ese dinero está HOY DOS VECES en el libro: %s%s. También sale arriba en la Bandeja, en rojo, con lo que hay que hacer: anular en Operaciones el lado que no vale o, si son gastos distintos, decirlo con su botón',
                                          case when v_n = 1 then 'esa' when v_t = 1 then '1 de esas' else v_t || ' de esas, cada una,' end,
                                          v_x, case when v_t > 3 then format('; y %s más', v_t - 3) else '' end) else '' end);
  v_filas := v_filas || text 'ok: FALTA, en esta misma sentada (si no lo hiciste ya después de pegar esto): en la app, que ya tiene que decir «Versión 330», tocar «Casar otra vez», arriba en la Bandeja, y contestar lo que salga arriba';
  perform set_config('mx_l24.filas', array_to_string(v_filas, chr(10)), true);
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
end $mx_l24_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l24.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
