
-- ---------------------------------------------------------------------
-- 3 · LA MARCA de la Bandeja, lo último que se pone: la base solo dice que
--     tiene esta parte cuando todo lo de arriba entró.
-- ---------------------------------------------------------------------
@@MARCAS@@
-- ---------------------------------------------------------------------
-- 4 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final'; v_quien := 'la app abierta en algún aparato';
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_l23b.ya', true) = 'si';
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
  v_cfg   record;
  v_sf    jsonb;
  v_eb    jsonb;
  v_ns    int;
  v_nt    int;
  v_enc   boolean;
begin
  if public.fn_puente_version() is distinct from 2026122301 or public.fn_banco_version() is distinct from 2026122301
     or public.fn_bandeja_version() is distinct from 2026122301 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja esta parte. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la segunda parte (la Bandeja de hoy): no se cambió nada'
                             else 'ok: SEGUNDA PARTE PUESTA: la Bandeja ya es la de hoy. Con la primera, el arreglo está entero: los puentes, el banco y la Bandeja son los de hoy' end;
  -- las funciones son las de la capa de hoy, letra por letra, y con sus permisos
  select coalesce(string_agg(split_part(e.par, '=', 1), ', ' order by e.n), ''), count(*), (select count(*) from unnest(string_to_array(current_setting('mx_l23b.hoy'), ';')))
    into v_x, v_n, v_t
    from unnest(string_to_array(current_setting('mx_l23b.hoy'), ';')) with ordinality as e(par, n)
    left join pg_proc p on p.oid = to_regprocedure('public.' || split_part(e.par, '=', 1))
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> split_part(e.par, '=', 2)
      or (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
         || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
         || (has_function_privilege('service_role', p.oid, 'execute')::int)::text <> split_part(e.par, '=', 3);
  if v_n > 0 then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, alguna función no es la de la capa de hoy o no tiene sus permisos. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, el comentario de alguna función no es el de la capa de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  if current_setting('mx_l23b.secdef') is distinct from (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef)
     or exists (select 1 from pg_proc p
                 where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                   and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'))) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarla hay más funciones con permisos de dueño de la base que antes, o alguna de la Bandeja para quien no tiene sesión, y este arreglo no trae ninguna. Avisa.';
  end if;
  if to_regprocedure('public.fn_bandeja_sin_foto_rec(uuid)') is not null then
    raise exception using errcode = 'MX000', message = c_no || 'quedó una función de una versión intermedia de la Bandeja. Avisa.';
  end if;
  -- (lo que la capa mira al pegarse entera: lo que tiene debajo, y que todo lo suyo lleva su nombre)
  v_x := public.fn_bandeja_precondiciones();
  if v_x is not null then
    raise exception using errcode = 'MX000', message = c_no || format('la Bandeja de hoy no da por bueno lo que tiene debajo. Avisa (lo que dice: %s).', left(v_x, 600));
  end if;
  v_filas := v_filas || format('ok: las %s funciones de la Bandeja de esta parte son las de la capa de hoy, con sus permisos: ninguna con permisos de dueño de la base, y ninguna para quien no tiene sesión', v_t);
  -- el interruptor de la regla (nace encendido)
  if not exists (select 1 from information_schema.columns k
                  where k.table_schema = 'public' and k.table_name = 'bandeja_config' and k.column_name = 'solo_sin_foto'
                    and k.data_type = 'boolean' and k.is_nullable = 'NO' and k.column_default = 'true') then
    raise exception using errcode = 'MX000', message = c_no || 'el interruptor nuevo de la Bandeja no quedó como lo deja su capa. Avisa.';
  end if;
  select g.solo, g.solo_sin_foto into v_cfg from public.bandeja_config g where g.id = 1;
  if not found then
    raise exception using errcode = 'MX000', message = c_no || 'la Bandeja no tiene su fila de configuración. Avisa (para quien lo revise: se pega la c17-bandeja.sql de hoy, entera).';
  end if;
  v_enc := coalesce(v_cfg.solo, false) and coalesce(v_cfg.solo_sin_foto, false);
  v_filas := v_filas || format('ok: el interruptor nuevo (que el caso sin dudas de un gasto sin foto entre solo, y que el gasto cuyo cargo ya estaba registrado se reconozca solo) está %s, y lo de «entra solo» de la Bandeja, %s',
                               case when v_cfg.solo_sin_foto then 'encendido, como nace' else 'apagado' end, case when v_cfg.solo then 'encendido' else 'APAGADO: hasta que lo enciendas nada entra ni se reconoce solo, todo espera tu toque' end);
  -- las huellas del banco y del libro siguen selladas (esta parte no las toca); las protecciones, en verde
  if exists (select 1 from public.fn_banco_huellas() h full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5)
     or exists (select 1
                  from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
                  full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                         on a.tipo = h.tipo and a.objeto = h.objeto
                 where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000', message = c_no || 'las huellas del banco o del libro no siguen selladas. Avisa.';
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
  if v_per is distinct from current_setting('mx_l23b.permisos') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los permisos del libro no quedan como estaban. Avisa (para quien lo revise, el control «permisos»: antes, «%s»; ahora, «%s»).',
                               left(current_setting('mx_l23b.permisos'), 600), left(v_per, 600));
  end if;
  v_filas := v_filas || ('ok: las huellas del banco y del libro siguen selladas (esta parte no las toca); sus protecciones, en verde'
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo esta parte). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- la tabla del enlace y el índice del libro siguen como los dejó la primera parte (esta no los toca)
  select (
@@FORMA@@) into v_x;
  if v_x is distinct from '@@FORMA_MD5@@' then
    raise exception using errcode = 'MX000',
      message = c_no || 'la tabla nueva de la primera parte (donde queda escrito qué gasto va unido a qué cargo) o el índice del libro cambiaron mientras se pegaba. Avisa.';
  end if;
  -- los controles de los puentes y los cuadres de la Bandeja, como antes; y los dos cuadres nuevos, en verde
  select coalesce(string_agg(k.control, ',' order by k.control), '') into v_x from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_x is distinct from current_setting('mx_l23b.puentes') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los controles de los puentes no quedan como estaban. Avisa (para quien lo revise: antes, sin verde: «%s»; ahora: «%s»).',
                               current_setting('mx_l23b.puentes'), v_x);
  end if;
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_y
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok and k.orden not in (25, 26);
  select count(*) filter (where k.ok), string_agg(left(k.detalle, 200), ' · ') filter (where not k.ok) into v_n, v_det
    from public.fn_bandeja_control() k where k.orden in (25, 26);
  if v_y is distinct from (select coalesce(string_agg(o, ',' order by o::int), '')
                             from unnest(string_to_array(nullif(current_setting('mx_l23b.cuadres'), ''), ',')) o where o not in ('25', '26'))
     or v_n is distinct from 2 then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los cuadres de la Bandeja no quedan como estaban, o alguno de los dos nuevos no está en verde. Avisa (para quien lo revise: antes, en rojo: «%s»; ahora: «%s»; los nuevos: %s).',
                               current_setting('mx_l23b.cuadres'), v_y, coalesce(v_det, 'en verde ' || coalesce(v_n, 0) || ' de 2'));
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja, como antes (%s); y los dos cuadres nuevos, en verde: ningún gasto de Operaciones está dos veces en el libro, y los gastos unidos a un cargo siguen diciendo lo mismo que su registro',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- nada de lo guardado cambió
  execute current_setting('mx_l23b.foto_sql') into v_x;
  if v_x is distinct from current_setting('mx_l23b.foto')
     or current_setting('mx_l23b.enlaces') is distinct from (select count(*)::text from public.puente_en_banco) then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, un recibo o un registro). Pégalo otra vez.';
  end if;
  v_filas := v_filas || text 'ok: esta parte no registró ni unió nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  -- el depósito que es tuyo: la opción a la vista y la frase
  if not exists (select 1 from public.fn_bandeja_cat() c
                  where c.grupo = 'mio' and c.grupo_nombre = 'Es mío' and c.lado = 'ingreso' and c.accion = 'personal' and c.extra->>'tipo' = 'mio')
     or public.fn_bandeja_frase_mia('es mio no de la empresa') is distinct from 'si'
     or public.fn_bandeja_frase_mia('es de un cliente mio') is not distinct from 'si' then
    raise exception using errcode = 'MX000', message = c_no || 'la opción «Es mío, no de la empresa» de un depósito no quedó como la deja su capa. Avisa.';
  end if;
  v_filas := v_filas || text 'ok: en la tarjeta de un depósito ya está la opción «Es mío, no de la empresa», y la Bandeja entiende esa frase cuando se la escribes (y no la confunde con «es de un cliente mío»)';
  -- HOY, contado por la Bandeja nueva (lo mismo que enseñan las dos consultas previas), sin registrar ni unir nada
  v_sf := public.fn_bandeja_sin_foto(null);
  select count(*) filter (where coalesce((t.e->>'unico')::boolean, false) and v_enc
                            and not exists (select 1 from public.bandeja_hechos h where h.movimiento_id = (t.e->>'movimiento')::uuid and h.deshecho_el is not null)
                            and not exists (select 1 from public.banco_casados bc where bc.movimiento_id = (t.e->>'movimiento')::uuid and bc.deshecho_el is not null)),
         count(*)
    into v_ns, v_nt
    from jsonb_array_elements(v_sf) t(e);
  v_filas := v_filas || case
    when v_nt = 0 then 'ok: HOY ningún cargo pendiente del banco cuadra con un gasto de Operaciones sin foto: de eso todavía no hay nada que entre'
    else format('ok: HOY %s del banco %s con un gasto de Operaciones sin foto, y %s ya el caso sin dudas (entra solo en la próxima pasada de la Bandeja, sea cual sea su monto: el tope de «entra solo» no cuenta para estos). Los demás esperan en su tarjeta, que dice por qué; alguno puede entrar solo más adelante, cuando deje de estorbarlo otro gasto por su mismo monto (la consulta previa los dice uno a uno). Esta parte no registró ninguno',
                case v_nt when 1 then '1 cargo pendiente' else v_nt || ' cargos pendientes' end, case v_nt when 1 then 'cuadra' else 'cuadran' end,
                case v_ns when 0 then 'ninguno es' when 1 then '1 es' else v_ns || ' son' end) end;
  v_eb := public.fn_bandeja_en_banco('{}'::jsonb);
  v_filas := v_filas || case
    when jsonb_array_length(v_eb->'unir') = 0 and jsonb_array_length(v_eb->'avisos') = 0
    then 'ok: HOY ningún gasto de Operaciones sin foto tiene su cargo ya registrado para unirlo ni para avisarlo (el que cuadra además con un cargo pendiente se pregunta en la tarjeta de ese cargo)'
    else format('ok: HOY, de los gastos de Operaciones sin foto cuyo cargo ya estaba registrado, %s (en la próxima pasada de la Bandeja, sin tocar el libro) y %s con su aviso, que dice por qué. Esta parte no unió ninguno',
                case jsonb_array_length(v_eb->'unir') when 0 then 'ninguno se reconoce solo' when 1 then '1 se reconoce solo'
                     else jsonb_array_length(v_eb->'unir') || ' se reconocen solos' end,
                case jsonb_array_length(v_eb->'avisos') when 0 then 'ninguno sale' when 1 then '1 sale' else jsonb_array_length(v_eb->'avisos') || ' salen' end) end;
  v_filas := v_filas || text 'ok: FALTA, en esta misma sentada: en la app de hoy (que ya tiene que estar publicada), tocar «Casar otra vez», arriba en la Bandeja; y después, pegar el archivo privado de los dos depósitos';
  perform set_config('mx_l23b.filas', array_to_string(v_filas, chr(10)), true);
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
end $mx_l23b$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l23b.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
