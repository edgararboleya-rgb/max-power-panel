-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final'; v_quien := 'la app abierta en algún aparato';
declare
  v_filas text[] := '{}';
  v_n     bigint;
  v_rojo  bigint;
  v_ambar bigint;
begin
  -- las funciones son las de la capa de hoy, letra por letra, con sus permisos y su configuración
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_esperado[i][1] as f, c_esperado[i][3] as h, c_esperado[i][4] as acl, c_esperado[i][5] as cfg, i as n from generate_subscripts(c_esperado, 1) i) e
    left join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> e.h
      or (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
         || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
         || (has_function_privilege('service_role', p.oid, 'execute')::int)::text <> e.acl
      or p.provolatile::text || coalesce('|' || array_to_string(p.proconfig, '|'), '') <> e.cfg;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarlo, alguna función no es la de la facturación de hoy, o no tiene sus permisos o su configuración. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarlo, el comentario de alguna función no es el de la facturación de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  -- (ninguna función de más, y ninguna más con permisos de dueño de la base)
  if v_fn is distinct from (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace)
     or v_secdef is distinct from (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarlo no hay las mismas funciones que antes, o hay más con permisos de dueño de la base, y este arreglo no trae ninguna nueva. Espera un minuto y vuelve a pegarlo (pudo ser otro pegado a la vez); si vuelve a salir, avisa.';
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía este arreglo (al preparar la factura de un hito, la app ya mira las facturas de esa obra hechas fuera de la app y «Cobrado»): no se cambió nada'
                             else 'ok: PUESTO: desde ahora, al preparar la factura de un hito, la app mira antes las facturas de esa obra hechas fuera de la app (en QuickBooks) y «Cobrado», y avisa si ese hito puede estar ya facturado o cobrado' end;
  v_filas := v_filas || format('ok: las %s funciones de este arreglo son las de la facturación de hoy, con sus permisos, su configuración y su comentario: ninguna función nueva, ninguna con permisos de dueño de la base y ninguna para quien no tiene sesión. Este archivo no registró, emitió ni cambió ninguna factura, borrador, hito ni «Cobrado»',
                               array_length(c_esperado, 1));
  -- las demás funciones de la facturación: no se tocan; se dice si alguna no es la de su archivo
  select count(*), string_agg(e.f || case when p.oid is null then ' (no está)' else '' end, ', ' order by e.n)
    into v_n, v_x
    from (select c_resto[i][1] as f, c_resto[i][2] as h, i as n from generate_subscripts(c_resto, 1) i) e
    left join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> e.h;
  v_filas := v_filas || case when v_n = 0 then format('ok: lo demás de la facturación (sus otras %s funciones) está como lo deja su archivo', array_length(c_resto, 1))
                             else format('ok: lo demás de la facturación no lo tocó este arreglo. OJO: ya ANTES de pegar, %s de sus otras %s funciones no %s su archivo (no lo hizo este arreglo, y lo de arriba quedó puesto). Avisa (para quien lo revise: %s)',
                                         v_n, array_length(c_resto, 1), case when v_n = 1 then 'estaba como la deja' else 'estaban como las deja' end, left(v_x, 600)) end;
  -- el control de la facturación dice lo mismo que antes de pegar
  select count(*) || ' controles: ' || coalesce('ya antes de pegar no estaba en verde ' || string_agg(format('el %s (%s)', k.orden, case when k.nivel = 'cuadre' then 'en rojo' else 'un aviso' end), ', ' order by k.orden) filter (where not k.ok), 'todos en verde')
    into v_x from public.fn_emision_control() k;
  if v_x is distinct from v_control then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo el control de la facturación no dice lo mismo que antes de pegar. Espera un minuto y vuelve a pegarlo, con la app cerrada; si vuelve a salir, avisa (para quien lo revise: antes, «%s»; después, «%s»).', left(v_control, 400), left(v_x, 400));
  end if;
  v_filas := v_filas || format('ok: el control de la facturación dice lo mismo que antes de pegar (%s%s)', v_x,
                               case when v_x like '%no estaba en verde%' then ': no lo hizo este arreglo; se ve arriba en Contabilidad → Facturas' else '' end);
  -- la revisión nueva, probada con los borradores de hito que hay (solo lee): si fallara con lo guardado, no entra nada
  v_paso := 'la revisión nueva, probada con los borradores que hay';
  select count(*), count(*) filter (where r.rojo), count(*) filter (where r.ambar and not r.rojo)
    into v_n, v_rojo, v_ambar
    from (select exists (select 1 from jsonb_array_elements(a.av) y where y->>'codigo' = 'quiza_ya_facturado') as rojo,
                 exists (select 1 from jsonb_array_elements(a.av) y
                          where y->>'codigo' in ('factura_sin_hito', 'factura_cobra_de_mas', 'cobrado_corto', 'cobrado_sin_factura')) as ambar
            from public.emision_documentos d
           cross join lateral (select public.fn_emision_revisar(d.id) as av) a
           where d.estado = 'borrador' and d.forma = 'hito') r;
  v_filas := v_filas || case
    when v_n = 0 then text 'ok: HOY no hay ningún borrador de la factura de un hito. Cuando prepares una, si en su obra hay una factura hecha fuera de la app (en QuickBooks) por el mismo monto y sin unir a ningún hito, el borrador lo dirá en rojo, con cuál es y qué hacer'
    else format('ok: HOY hay %s de la factura de un hito: %s',
                case when v_n = 1 then '1 borrador' else v_n || ' borradores' end,
                case when v_rojo = 0 and v_ambar = 0 then case when v_n = 1 then 'no sale con ninguno de los avisos nuevos' else 'ninguno sale con los avisos nuevos' end
                     else concat_ws('; y ',
                            case when v_rojo > 0 then format('%s con el aviso en ROJO (en su obra hay una factura hecha fuera de la app por su mismo monto: ábrelo en Contabilidad → Facturas y haz lo que dice antes de emitir)',
                                                             case when v_rojo = 1 then '1 sale' else v_rojo || ' salen' end) end,
                            case when v_ambar > 0 then format('%s con un aviso en amarillo de los nuevos (dice qué mirar, y deja emitir)',
                                                              case when v_ambar = 1 then '1 sale' else v_ambar || ' salen' end) end) end) end;
  v_filas := v_filas || text 'ok: FALTA, si no lo miraste antes de pegar esto: que la app de cada teléfono y computadora donde se factura ya sea la nueva (se cierra y se abre otra vez). Si un borrador sale con ese aviso en rojo y al emitir no aparece la casilla «Ya miré en QuickBooks: no es este hito», es que ese aparato tiene la app de antes: ciérrala y ábrela otra vez. Mientras tanto ese hito no se puede emitir ahí; lo demás sigue igual';
  perform set_config('mx_l31.filas', array_to_string(v_filas, chr(10)), true);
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
end $mx_l31_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l31.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
