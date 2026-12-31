do $mx_e63_todo$
declare
  c_no    constant text := 'El arreglo del 2-ene («las propuestas de la IA que ya no hacen falta») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato, o una tarea de la base';
  v_paso  text := 'lo que se mira antes de tocar nada';
  -- LA TAREA DEL CONTADOR (fn_contador_programado): la huella de su cuerpo en producción (la capa del 5-dic) y la de hoy; cómo quedan
  -- sus permisos (cuatro letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el
  -- servicio); su configuración; y la huella del texto de su comentario
  c_fn_antes constant text := '@@FN_ANTES@@';
  c_fn_hoy   constant text := '@@FN_HOY@@';
  c_fn_acl   constant text := '@@FN_ACL@@';
  c_fn_cfg   constant text := '@@FN_CFG@@';
  c_fn_com   constant text := '@@FN_COM@@';
  -- EL CONTROL DEL CONTADOR (v_contador_control): la huella de su definición, tal como la escribe la base, en producción (leída el
  -- 31-dic-2026) y la de hoy; y la del texto de su comentario
  c_vi_antes constant text := '@@VI_ANTES@@';
  c_vi_hoy   constant text := '@@VI_HOY@@';
  c_vi_com   constant text := '@@VI_COM@@';
  -- cómo está la tarea: la huella de su cuerpo, sus permisos, su configuración, la huella de su comentario, y sus permisos escritos y su dueño
  c_q_fn  constant text := $mx_q$
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')),
           (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
             || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
             || (has_function_privilege('service_role', p.oid, 'execute')::int)::text,
           p.provolatile::text || coalesce('|' || array_to_string(p.proconfig, '|'), ''),
           md5(regexp_replace(btrim(coalesce(obj_description(p.oid, 'pg_proc'), '')), '\s+', ' ', 'g')),
           concat_ws(' | ', coalesce(p.proacl::text, 'sin permisos escritos'), pg_get_userbyid(p.proowner))
      from pg_proc p where p.oid = to_regprocedure('public.fn_contador_programado()') $mx_q$;
  -- cómo está una vista: la huella de su definición, sus opciones, quién la lee (sin sesión, con sesión), la huella de su comentario, y
  -- sus permisos escritos y su dueño
  c_q_vi  constant text := $mx_q$
    select md5(pg_get_viewdef(c.oid, true)), coalesce(c.reloptions::text, ''),
           (has_table_privilege('anon', c.oid, 'select')::int)::text || (has_table_privilege('authenticated', c.oid, 'select')::int)::text,
           md5(regexp_replace(btrim(coalesce(obj_description(c.oid, 'pg_class'), '')), '\s+', ' ', 'g')),
           concat_ws(' | ', coalesce(c.relacl::text, 'sin permisos escritos'), pg_get_userbyid(c.relowner))
      from pg_class c where c.oid = to_regclass($1) and c.relkind = 'v' $mx_q$;
  -- lo guardado, que este archivo no toca (para comprobar al final que sigue igual)
  c_foto  constant text := $mx_q$
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', p.id, p.estado, p.nota, p.asiento_id, p.aprobado_por, p.aprobado_el, p.motivo_edgar)), '' order by p.id)), '')
         from public.contador_propuestas p),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id)), '' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
      (select count(*) from public.asiento_lineas),
      (select count(*) || ':' || count(*) filter (where r.activa) from public.contador_reglas r),
      (select count(*) from public.contador_lotes),
      (select md5(to_jsonb(g)::text) from public.contador_config g where g.id = 1))) $mx_q$;
  -- las demás comprobaciones del contador (todas menos la 64, que es la que cambia)
  c_resto constant text := $mx_q$
    select md5(coalesce(string_agg(md5(concat_ws('~', c.orden, c.control, c.nivel, c.ok, c.filas, c.esperadas, c.detalle)), '' order by c.orden), ''))
      from public.v_contador_control c where c.orden <> 64 $mx_q$;
  v_fn_ya  boolean;                -- (la tarea ya es la de hoy)
  v_vi_ya  boolean;                -- (el control ya es el de hoy)
  v_fmeta  text;                   -- (los permisos escritos y el dueño de la tarea, antes)
  v_vmeta  text;                   -- (los del control, antes)
  v_est    text;                   -- (el estado del contador, antes: su huella, sus opciones, quién lo lee, su comentario, sus permisos y su dueño)
  v_foto   text;
  v_resto  text;
  v_secdef bigint;
  v_64     bigint;                 -- (cuántas contaba la comprobación 64 antes)
  v_filas  text[] := '{}';
begin
  perform set_config('lock_timeout', '5s', true);
  -- (el editor deja encendido el compilador de consultas de la base; en consultas cortas como estas tarda más él que la consulta)
  perform set_config('jit', 'off', true);
-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
declare
  v_h   text;
  v_acl text;
  v_cfg text;
  v_com text;
  v_opt text;
  v_falta text;
begin
  if not pg_try_advisory_xact_lock(820270102, hashtext('propuestas-que-ya-no-hacen-falta')) then
    raise exception using errcode = 'MX000',
      message = c_no || 'este mismo archivo se está pegando ahora en otra pestaña o en otro aparato. Espera un minuto y vuelve a pegarlo: si el otro entró, este dirá «ya tenía».';
  end if;
  select string_agg(x.que, ', ' order by x.n) into v_falta
    from (values (1, 'fn_contador_programado()', to_regprocedure('public.fn_contador_programado()') is null),
                 (2, 'fn_contador_exigir()', to_regprocedure('public.fn_contador_exigir()') is null),
                 (3, 'fn_contador_cfg()', to_regprocedure('public.fn_contador_cfg()') is null),
                 (4, 'fn_contador_candidatos()', to_regprocedure('public.fn_contador_candidatos()') is null),
                 (5, 'fn_contador_tope()', to_regprocedure('public.fn_contador_tope()') is null),
                 (6, 'fn_fecha_miami(timestamptz)', to_regprocedure('public.fn_fecha_miami(timestamp with time zone)') is null),
                 (7, 'v_contador_control', to_regclass('public.v_contador_control') is null),
                 (8, 'v_contador_estado', to_regclass('public.v_contador_estado') is null),
                 (9, 'contador_propuestas', to_regclass('public.contador_propuestas') is null),
                 (10, 'contador_config', to_regclass('public.contador_config') is null),
                 (11, 'movimientos_banco', to_regclass('public.movimientos_banco') is null),
                 (12, 'asientos', to_regclass('public.asientos') is null)) x(n, que, falta)
   where x.falta;
  if v_falta is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('esta base no tiene pegado el contador (la IA que propone). ¿Es la base de la app? Avisa (para quien lo revise: falta %s; es c8-contador.sql).', v_falta);
  end if;
  -- LA TAREA: la de producción del 5-dic o, ya puesta, la de hoy; y con los permisos y la configuración que le deja el contador
  execute c_q_fn into v_h, v_acl, v_cfg, v_com, v_fmeta;
  if v_h is null or v_h not in (c_fn_antes, c_fn_hoy) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la tarea del contador de esta base no es la que este arreglo espera: alguien la cambió, y este archivo la pisaría. Avisa (para quien lo revise: fn_contador_programado(), la huella de su cuerpo es %s; se espera %s —la del 5-dic— o %s —la de hoy—).',
                               coalesce(v_h, 'ninguna'), c_fn_antes, c_fn_hoy);
  end if;
  if v_acl <> c_fn_acl or v_cfg <> c_fn_cfg then
    raise exception using errcode = 'MX000',
      message = c_no || format('la tarea del contador de esta base no tiene los permisos o la configuración que le deja el contador: alguien los cambió. Avisa (para quien lo revise: fn_contador_programado(), permisos «%s» y se espera «%s»; configuración «%s» y se espera «%s»).',
                               v_acl, c_fn_acl, v_cfg, c_fn_cfg);
  end if;
  v_fn_ya := v_h = c_fn_hoy;
  -- EL CONTROL: el de producción o, ya puesto, el de hoy; con su opción (cada uno lee con sus propios permisos) y leído solo con sesión
  execute c_q_vi into v_h, v_opt, v_acl, v_com, v_vmeta using 'public.v_contador_control';
  if v_h is null or v_h not in (c_vi_antes, c_vi_hoy) then
    raise exception using errcode = 'MX000',
      message = c_no || format('el control del contador de esta base no es el que este arreglo espera: alguien lo cambió (o cambió algo de lo que lee), y este archivo lo pisaría. Avisa (para quien lo revise: v_contador_control, la huella de su definición es %s; se espera %s —la de producción— o %s —la de hoy—).',
                               coalesce(v_h, 'ninguna: no es una vista'), c_vi_antes, c_vi_hoy);
  end if;
  if v_opt <> '{security_invoker=true}' or v_acl <> '01' then
    raise exception using errcode = 'MX000',
      message = c_no || format('el control del contador de esta base no tiene las opciones o los permisos que le deja el contador: alguien los cambió. Avisa (para quien lo revise: v_contador_control, opciones «%s» y se espera «{security_invoker=true}»; la lee quien no tiene sesión / quien la tiene: «%s» y se espera «01»).',
                               v_opt, v_acl);
  end if;
  v_vi_ya := v_h = c_vi_hoy;
  -- el estado del contador lee de ese control: cómo está, para comprobar al final que sigue igual
  execute c_q_vi into v_h, v_opt, v_acl, v_com, v_est using 'public.v_contador_estado';
  if v_h is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'el estado del contador de esta base no es una vista, y debería serlo. Avisa (para quien lo revise: v_contador_estado).';
  end if;
  v_est := concat_ws(' | ', v_h, v_opt, v_acl, v_com, v_est);
  v_secdef := (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef);
  execute c_foto into v_foto;
  execute c_resto into v_resto;
  select c.filas into v_64 from public.v_contador_control c where c.orden = 64;
  if v_64 is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'el control del contador de esta base no trae la comprobación de las obras de las propuestas pendientes. Avisa (para quien lo revise: v_contador_control, falta la fila 64).';
  end if;
end;

-- ---------------------------------------------------------------------
-- 2 · LA TAREA DEL CONTADOR, la de la c8-contador.sql de hoy, tal cual, con
--     sus permisos y su comentario (si no es ya la de hoy).
-- ---------------------------------------------------------------------
  if not v_fn_ya then
    v_paso := 'la tarea del contador (fn_contador_programado)';
@@P_FN@@
  end if;

-- ---------------------------------------------------------------------
-- 3 · EL CONTROL DEL CONTADOR, el de la c8-contador.sql de hoy, tal cual
--     (allí se quita y se vuelve a crear; aquí se rehace en su sitio, porque
--     el estado del contador lee de él), con su comentario (si no es ya el
--     de hoy). Sus permisos y su dueño no cambian.
-- ---------------------------------------------------------------------
  if not v_vi_ya then
    v_paso := 'el control del contador (v_contador_control)';
@@P_VISTA@@
  end if;

-- ---------------------------------------------------------------------
-- 4 · AL FINAL, en la misma orden: quedó lo de hoy, con lo suyo como estaba,
--     y nada más cambió. Si algo no sale, no queda nada hecho.
-- ---------------------------------------------------------------------
declare
  v_h   text;
  v_acl text;
  v_cfg text;
  v_com text;
  v_opt text;
  v_meta text;
  v_x   text;
  v_n   bigint;
  v_n1  bigint;
  v_n2  bigint;
  v_tareas int;
  v_rut boolean;
  v_sin text;
  v_ojo text;
begin
  v_paso := 'la comprobación del final';
  execute c_q_fn into v_h, v_acl, v_cfg, v_com, v_meta;
  if v_h is distinct from c_fn_hoy or v_acl is distinct from c_fn_acl or v_cfg is distinct from c_fn_cfg or v_com is distinct from c_fn_com
     or v_meta is distinct from v_fmeta then
    raise exception using errcode = 'MX000',
      message = c_no || format('la tarea del contador no quedó como la de hoy. Avisa (para quien lo revise: fn_contador_programado(): cuerpo %s, permisos «%s», configuración «%s», comentario %s; permisos escritos y dueño, antes «%s» y después «%s»).',
                               case when v_h is distinct from c_fn_hoy then 'OTRO (' || coalesce(v_h, 'ninguno') || ')' else 'bien' end, v_acl, v_cfg,
                               case when v_com is distinct from c_fn_com then 'OTRO' else 'bien' end, v_fmeta, v_meta);
  end if;
  execute c_q_vi into v_h, v_opt, v_acl, v_com, v_meta using 'public.v_contador_control';
  if v_h is distinct from c_vi_hoy or v_opt is distinct from '{security_invoker=true}' or v_acl is distinct from '01' or v_com is distinct from c_vi_com
     or v_meta is distinct from v_vmeta then
    raise exception using errcode = 'MX000',
      message = c_no || format('el control del contador no quedó como el de hoy. Avisa (para quien lo revise: v_contador_control: definición %s, opciones «%s», quién la lee «%s», comentario %s; permisos escritos y dueño, antes «%s» y después «%s»).',
                               case when v_h is distinct from c_vi_hoy then 'OTRA (' || coalesce(v_h, 'ninguna') || '; se esperaba ' || c_vi_hoy || ')' else 'bien' end, v_opt, v_acl,
                               case when v_com is distinct from c_vi_com then 'OTRO' else 'bien' end, v_vmeta, v_meta);
  end if;
  -- el estado del contador sigue en pie, igual que estaba, y se deja leer
  execute c_q_vi into v_h, v_opt, v_acl, v_com, v_meta using 'public.v_contador_estado';
  v_x := concat_ws(' | ', v_h, v_opt, v_acl, v_com, v_meta);
  select count(*) into v_n from public.v_contador_estado;
  if v_x is distinct from v_est or v_n <> 1 then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo el estado del contador no queda como estaba. Avisa (para quien lo revise: v_contador_estado, antes «%s», ahora «%s»; filas %s).', v_est, v_x, v_n);
  end if;
  if v_secdef is distinct from (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef) then
    raise exception using errcode = 'MX000',
      message = c_no || 'cambió cuántas funciones corren con permisos de dueño de la base, y este arreglo no pone ninguna. Avisa.';
  end if;
  -- nada de lo guardado cambió
  execute c_foto into v_x;
  if v_x is distinct from v_foto then
    raise exception using errcode = 'MX000',
      message = c_no || 'algo de lo guardado cambió mientras se pegaba (alguien usó la app, o corrió una tarea de la base). Espera un minuto y vuelve a pegarlo.';
  end if;
  -- las demás comprobaciones del contador dicen lo mismo que antes
  execute c_resto into v_x;
  if v_x is distinct from v_resto then
    raise exception using errcode = 'MX000',
      message = c_no || 'con lo de este arreglo las demás comprobaciones del contador no dicen lo mismo que antes de pegarlo. No lo pegues otra vez: avisa (para quien lo revise: las filas de v_contador_control distintas de la 64 cambiaron).';
  end if;
  -- la 64, antes y después: solo puede contar lo mismo o menos (deja de contar las de los cargos que ya no esperan)
  select c.filas into v_n from public.v_contador_control c where c.orden = 64;
  if v_n is null or v_n > v_64 then
    raise exception using errcode = 'MX000',
      message = c_no || format('la comprobación de las obras de las propuestas pendientes cuenta más que antes, y solo podía contar lo mismo o menos. No lo pegues otra vez: avisa (para quien lo revise: la fila 64 de v_contador_control, antes %s, ahora %s).', v_64, coalesce(v_n::text, 'no está'));
  end if;

  -- LAS FILAS
  v_filas := v_filas || (case when v_fn_ya
    then 'ok: ya tenía: la tarea del contador ya cierra sola las propuestas de la IA que ya no hacen falta. No se tocó'
    else 'ok: desde ahora, cuando un cargo del banco con una propuesta de la IA esperando se resuelve por otro lado (se registra con su gasto en la Bandeja, se contesta a mano o queda ignorado), esa propuesta se cierra sola, con una nota que dice por qué. Lo hace la tarea del contador, dos veces al día, también si está apagada. No se borra nada y nada entra ni sale del libro por esto' end);
  v_filas := v_filas || ((case when v_vi_ya
      then 'ok: ya tenía: el control de la IA «toda obra propuesta pendiente es una obra activa» ya miraba solo los cargos que todavía esperan en la Bandeja. No se tocó'
      else 'ok: el control de la IA «toda obra propuesta pendiente es una obra activa» mira desde ahora solo los cargos que todavía esperan en la Bandeja: los que tienen una tarjeta donde resolverlo' end)
    || case when v_n > 0 then format('. Hoy %s en rojo por %s de %s que sí %s: se resuelve en su tarjeta de la Bandeja, con «No es eso» o con «Así es» eligiendo otra obra',
                                     case when v_vi_ya then 'está' else 'sigue' end,
                                     case v_n when 1 then '1 propuesta' else v_n || ' propuestas' end, case v_n when 1 then 'un cargo' else 'cargos' end,
                                     case v_n when 1 then 'espera' else 'esperan' end)
            when v_64 > 0 then format('. Estaba en rojo por %s de %s que ya no %s; ahora está en verde',
                                      case v_64 when 1 then '1 propuesta' else v_64 || ' propuestas' end, case v_64 when 1 then 'un cargo' else 'cargos' end,
                                      case v_64 when 1 then 'esperaba' else 'esperaban' end)
            else '. Hoy está en verde' end);
  v_filas := v_filas || text 'ok: comprobado al final: la tarea y el control son los de hoy, con sus permisos, su dueño y su comentario en su sitio (la app sigue sin poder llamar a la tarea); el estado del contador sigue igual; y las demás comprobaciones del contador dicen lo mismo que antes de pegar';
  v_filas := v_filas || text 'ok: este archivo no cerró ni cambió ninguna propuesta, y no registró nada: las propuestas, las reglas, los movimientos del banco y los asientos están como estaban';

  -- HOY: cuántas propuestas ya no hacen falta (contadas como las cuenta la tarea), y si la tarea está en condiciones de cerrarlas
  select count(*) filter (where p.estado = 'pendiente'), count(*) filter (where p.estado <> 'pendiente') into v_n1, v_n2
    from public.contador_propuestas p
    join public.movimientos_banco m on m.id = p.movimiento_id
   where m.estado <> 'pendiente'
     and (p.estado = 'pendiente'
          or (p.estado in ('aprobada', 'editada')
              and (p.asiento_id is null
                   or exists (select 1 from public.asientos r where r.reversa_a = p.asiento_id and r.camino in ('reverso', 'reverso_automatico')))));
  -- (¿están programadas sus dos pasadas del día?)
  begin
    if to_regclass('cron.job') is null then
      v_tareas := -1;
    else
      execute $mx_q$ select count(*) from cron.job j
                      where j.jobname in ('mxp-contador-manana', 'mxp-contador-tarde') and j.active and j.command ~ 'fn_contador_programado' $mx_q$
         into v_tareas;
    end if;
  exception when insufficient_privilege or undefined_table or undefined_column then
    v_tareas := -2;
  end;
  -- (encendida y sin lo que necesita para llamar a la IA, se para antes de terminar los días en que hay cargos esperando: no cierra nada)
  select g.rutina_activa,
         concat_ws(', ', case when nullif(btrim(coalesce(g.funcion_url, '')), '') is null then 'la dirección de la función a la que llama' end,
                         case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'net' and p.proname = 'http_post')
                              then 'la extensión con la que llama (pg_net)' end)
    into v_rut, v_sin
    from public.contador_config g where g.id = 1;
  begin
    if to_regclass('vault.decrypted_secrets') is null then
      v_sin := concat_ws(', ', nullif(v_sin, ''), 'su secreto');
    else
      execute $mx_q$ select not exists (select 1 from vault.decrypted_secrets s where s.name = 'contador_rutina_secreto' and s.decrypted_secret is not null) $mx_q$ into v_x;
      if v_x::boolean then
        v_sin := concat_ws(', ', nullif(v_sin, ''), 'su secreto');
      end if;
    end if;
  exception when insufficient_privilege then
    null;
  end;
  v_ojo := case
    when v_tareas = -1 then 'esta base no tiene tareas programadas, así que aquí las propuestas que ya no hacen falta no se cierran solas. ¿Es la base de la app? Avisa'
    when v_tareas = -2 then 'no pude mirar si la tarea del contador está programada. Avisa (para quien lo revise: no se pudo leer cron.job)'
    when v_tareas < 2 then format('la tarea del contador no está programada como se espera (de sus dos pasadas del día encontré %s), y mientras siga así las propuestas que ya no hacen falta NO se cierran solas. Avisa (para quien lo revise: mxp-contador-manana y mxp-contador-tarde, activas, en cron.job; pegar c8-contador.sql entera las vuelve a programar)', v_tareas)
    when coalesce(v_rut, false) and nullif(v_sin, '') is not null
      then format('la tarea del contador está encendida pero le falta %s. Así se para antes de terminar los días en que hay cargos esperando a la IA, y esos días NO cierra nada. Avisa', v_sin)
    end;
  v_filas := v_filas || ('ok: HOY '
    || case when v_n1 + v_n2 = 0 then 'no hay ninguna propuesta de la IA que ya no haga falta'
            else format('hay %s que ya no %s (%s)',
                        case v_n1 + v_n2 when 1 then '1 propuesta de la IA' else (v_n1 + v_n2) || ' propuestas de la IA' end,
                        case v_n1 + v_n2 when 1 then 'hace falta' else 'hacen falta' end,
                        concat_ws('; ', case v_n1 when 0 then null when 1 then '1 de un cargo que ya se registró por otro camino o quedó ignorado'
                                                     else v_n1 || ' de cargos que ya se registraron por otro camino o quedaron ignorados' end,
                                        case v_n2 when 0 then null when 1 then '1 que se aprobó y cuyo registro se deshizo después'
                                                     else v_n2 || ' que se aprobaron y cuyo registro se deshizo después' end)) end
    || case when v_ojo is not null then '. OJO: ' || v_ojo
            when v_n1 + v_n2 = 0 then ': no hay nada que cerrar. Cuando aparezca alguna, la tarea del contador la cierra sola en su pasada siguiente'
            else format('. Pegar esto no %s cierra: %s cierra sola la tarea del contador en su próxima pasada (a las 6:25 de la mañana y a las 4 de la tarde, hora de Miami; en verano, una hora más tarde). No tienes que hacer nada',
                        case v_n1 + v_n2 when 1 then 'la' else 'las' end, case v_n1 + v_n2 when 1 then 'la' else 'las' end) end);
  perform set_config('mx_e63.filas', array_to_string(v_filas, chr(10)), true);
end;

-- ---------------------------------------------------------------------
-- LO QUE FALLE EN EL BLOQUE SE DICE EN LLANO, y no queda nada hecho (el
-- bloque entero es una sola orden: o entra todo, o nada).
-- ---------------------------------------------------------------------
exception
  -- (la app usando la base, o la base lenta)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base estaba ocupada (' || v_quien || '). Espera un minuto y vuelve a pegarlo.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y vuelve a pegarlo; si vuelve a salir, avisa.';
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
end $mx_e63_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_e63.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
