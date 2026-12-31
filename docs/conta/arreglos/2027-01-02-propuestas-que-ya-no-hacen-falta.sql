-- =====================================================================
-- Arreglo del 2-ene-2027 (C-F63): LAS PROPUESTAS DE LA IA QUE YA NO HACEN
-- FALTA SE CIERRAN SOLAS. Para la base de Supabase, con el contador
-- (c8-contador.sql) pegado tal como quedó el 5-dic-2026. Se pega ENTERO en
-- el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos veces no cambia
-- nada: la segunda dice «ya tenía». No depende de ningún otro arreglo.
--
-- POR QUÉ. Cuando un cargo del banco tenía una propuesta de la IA esperando
-- y el cargo se resolvía por otro lado (la Bandeja lo registraba con su
-- gasto, se contestaba a mano, quedaba ignorado), la propuesta se quedaba
-- «pendiente» para siempre. No hacía daño hasta el día en que su obra se
-- terminaba: entonces el control de la IA la contaba («toda obra propuesta
-- pendiente es una obra activa») y el cierre del mes se detenía por algo que
-- no tenía ninguna tarjeta donde resolverse.
--
-- QUÉ HACE: lo mismo que deja la c8-contador.sql de hoy, sin volver a
-- pegarla entera. Dos cosas, y nada más:
--   1. La tarea del contador (la que propone sola a las 6:25 de la mañana y
--      a las 4 de la tarde, hora de Miami) lo primero que hace desde ahora es
--      cerrar esas propuestas: quedan «caducadas» con una nota que dice por
--      qué («este cargo ya quedó registrado por otro camino; la propuesta ya
--      no hace falta», o «este cargo quedó como ignorado en Banco…»). Cierra
--      también la que se aprobó, se deshizo después en Banco y cuyo cargo ya
--      no espera. No toca la de un cargo que sigue esperando en la Bandeja,
--      ni lo aprobado que sigue en el libro, ni lo que se rechazó. No borra
--      nada y no toca ningún asiento. Lo hace también con la tarea apagada.
--   2. Ese control mira solo los cargos que todavía esperan en la Bandeja:
--      los que tienen una tarjeta donde resolverlo.
-- ESTE ARCHIVO NO CIERRA NINGUNA PROPUESTA AL PEGARSE: las que haya hoy las
-- cierra la tarea en su pasada siguiente (la última fila dice cuántas son).
-- No toca ninguna tabla ni ningún dato, ni los permisos, ni ninguna otra
-- función o vista. El contador no tiene número de versión: este archivo
-- reconoce lo que hay por su huella.
--
-- ANTES DE TOCAR NADA mira la huella de la tarea (fn_contador_programado) y
-- la del control (v_contador_control): cada una tiene que ser la de
-- producción del 5-dic o, ya puesta, la de hoy. Si alguna es otra, se para
-- con un error que empieza por «… NO se aplicó, no se tocó nada» y dice qué
-- hacer (alguien la cambió, y este archivo la pisaría). AL FINAL, en la
-- misma orden, comprueba que las dos quedaron como las de hoy, con sus
-- opciones, sus permisos, su dueño y su comentario como estaban; que el
-- estado del contador (v_contador_estado, que lee de ese control) sigue en
-- pie y sin cambiar; que las demás comprobaciones del contador dicen lo
-- mismo que antes; y que ningún dato cambió. Si algo no sale, se para y no
-- queda nada hecho. Si todo va bien, enseña filas que empiezan por «ok:».
--
-- SI DICE «la base estaba ocupada»: rehacer el control pide un momento esa
-- vista; si la app la estaba leyendo, el pegado espera como mucho cinco
-- segundos y se para, sin tocar nada. Se vuelve a pegar en un minuto.
--
-- SI SALE UN ERROR EN INGLÉS QUE EMPIEZA POR «canceling statement»: tampoco
-- se aplicó nada (la base cortó el pegado fuera del bloque, donde no se
-- puede decir en español). Espera un minuto y pégalo otra vez; si vuelve a
-- salir, avisa.
--
-- CUÁNDO NO PEGAR: de 5:55 a 6:50 de la mañana, ni de 3:45 a 4:05 de la
-- tarde, hora de Miami (a esas horas la base trabaja sola). Si una de esas
-- tareas arranca mientras se pega, puede negarse con «algo de lo guardado
-- cambió mientras se pegaba»: no se aplicó nada, y se pega otra vez.
--
-- Este archivo no se edita a mano: lo hace
-- pruebas/conta/arreglo-enero-contador.py con la c8-contador.sql de hoy.
-- =====================================================================
do $mx_e63_todo$
declare
  c_no    constant text := 'El arreglo del 2-ene («las propuestas de la IA que ya no hacen falta») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato, o una tarea de la base';
  v_paso  text := 'lo que se mira antes de tocar nada';
  -- LA TAREA DEL CONTADOR (fn_contador_programado): la huella de su cuerpo en producción (la capa del 5-dic) y la de hoy; cómo quedan
  -- sus permisos (cuatro letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el
  -- servicio); su configuración; y la huella del texto de su comentario
  c_fn_antes constant text := '02056c13e2b6fd38a28512c1f5081bd3';
  c_fn_hoy   constant text := '800fd1db55c8811e67cca565e51d23d2';
  c_fn_acl   constant text := '0000';
  c_fn_cfg   constant text := 'v|search_path=public, pg_temp';
  c_fn_com   constant text := 'ff6121366f360f5a72b0b938dff35ac1';
  -- EL CONTROL DEL CONTADOR (v_contador_control): la huella de su definición, tal como la escribe la base, en producción (leída el
  -- 31-dic-2026) y la de hoy; y la del texto de su comentario
  c_vi_antes constant text := '8f1a3dafb2e3643d337c5a7e11be61f6';
  c_vi_hoy   constant text := '4ec9178df74f7ed1bd4daabe10fa9898';
  c_vi_com   constant text := 'ed156a19c4e315dd1b550f1fec454bff';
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
    execute $mx_e63$
create or replace function public.fn_contador_programado() returns bigint
language plpgsql
set search_path = public, pg_temp
as $$
declare
  cfg   contador_config;
  v_t   jsonb;
  v_sec text;
  v_id  bigint;
begin
  perform fn_contador_exigir();
  cfg := fn_contador_cfg();
  -- (C-F63) las propuestas de un cargo que ya no espera, cerradas con su nota
  with ya as materialized (
    select p.id, p.estado as era,
           case when p.estado = 'pendiente' then '' else 'lo que se registró con esta propuesta se deshizo después, y ' end
           || case when m.estado = 'ignorado' then 'este cargo quedó como ignorado en Banco (no se registra)'
                   else 'este cargo ya quedó registrado por otro camino' end as que
      from contador_propuestas p
      join movimientos_banco m on m.id = p.movimiento_id
     where m.estado <> 'pendiente'
       and (p.estado = 'pendiente'
            or (p.estado in ('aprobada', 'editada')
                and (p.asiento_id is null
                     or exists (select 1 from asientos r where r.reversa_a = p.asiento_id and r.camino in ('reverso', 'reverso_automatico')))))
       for update of p skip locked)
  update contador_propuestas p
     set estado = 'caducada',
         nota = left(format('%s: %s; la propuesta ya no hace falta', fn_fecha_miami(now()), ya.que)
                     || coalesce(' (su nota de antes: ' || nullif(btrim(p.nota), '') || ')', ''), 2000)
    from ya
   where p.id = ya.id and p.estado = ya.era;
  if not cfg.rutina_activa then return null; end if;
  if not exists (select 1 from fn_contador_candidatos()) then return null; end if;
  v_t := fn_contador_tope();
  if (v_t->>'bloqueado')::boolean then return null; end if;
  if nullif(btrim(coalesce(cfg.funcion_url, '')), '') is null then
    raise exception using errcode = 'MX009',
      message = 'La rutina no sabe a dónde llamar: contador_config.funcion_url está vacío. Pon la URL de la función de borde «contador» '
                '(https://<proyecto>.supabase.co/functions/v1/contador): update contador_config set funcion_url = ''…'' where id = 1;';
  end if;
  select s.decrypted_secret into v_sec from vault.decrypted_secrets s where s.name = 'contador_rutina_secreto';
  if v_sec is null then
    raise exception using errcode = 'MX009', message = 'Falta el secreto contador_rutina_secreto en Vault: vuelve a pegar c8-contador.sql.';
  end if;
  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'net' and p.proname = 'http_post') then
    raise exception using errcode = 'MX009',
      message = 'Esta base no tiene pg_net (net.http_post): la rutina no puede llamar a la función de borde. En Supabase: Database → '
                'Extensions → pg_net (y pg_cron); en el banco de pruebas es lo esperado.';
  end if;
  execute 'select net.http_post(url := $1, body := $2, headers := $3, timeout_milliseconds := $4)'
     into v_id
    using cfg.funcion_url, jsonb_build_object('accion', 'proponer_todo', 'origen', 'rutina'),
          jsonb_build_object('Content-Type', 'application/json', 'x-mxp-rutina', v_sec), 150000;
  return v_id;
end $$;
$mx_e63$;
    execute $mx_e63$
revoke execute on function public.fn_contador_programado() from public, anon, authenticated, service_role;
$mx_e63$;
    execute $mx_e63$
comment on function public.fn_contador_programado() is 'c8: (7c) la rutina que dispara pg_cron: si hay candidatos y el contador no está apagado ni bloqueado, pg_net POST a la función de borde (proponer_todo, cabecera x-mxp-rutina = el secreto de Vault) y devuelve el id; si no, nulo sin llamar; sin funcion_url, secreto o pg_net, MX009. (C-F63) Antes de todo eso, y también apagada, deja caducada con su nota la propuesta de un cargo que ya no espera en la Bandeja (la pendiente, y la aprobada o editada cuyo asiento se reversó), sin esperar a nadie (skip locked); la de un cargo que sigue esperando no se toca; un MX009 deshace también ese cierre.';
$mx_e63$;
  end if;

-- ---------------------------------------------------------------------
-- 3 · EL CONTROL DEL CONTADOR, el de la c8-contador.sql de hoy, tal cual
--     (allí se quita y se vuelve a crear; aquí se rehace en su sitio, porque
--     el estado del contador lee de él), con su comentario (si no es ya el
--     de hoy). Sus permisos y su dueño no cambian.
-- ---------------------------------------------------------------------
  if not v_vi_ya then
    v_paso := 'el control del contador (v_contador_control)';
    execute $mx_e63$
create or replace view public.v_contador_control with (security_invoker = true) as
with cfg as (select * from public.contador_config where id = 1),
     hoy as (select (now() at time zone 'America/New_York')::date as d,
                    to_char((now() at time zone 'America/New_York')::date, 'YYYY-MM') as mes),
     aj as (select coalesce((select case when a.valor ~ '^[0-9]{1,9}$' then a.valor::int end
                               from public.asistente_ajustes a where a.clave = 'tope_mes_centavos'), 10000) as tope_global),
     gasto as (select coalesce(sum(x.centavos), 0)::bigint as total,
                      coalesce(sum(x.centavos) filter (where x.accion like 'contador\_%'), 0)::bigint as contador
                 from public.asistente_costo_mes x cross join hoy
                where x.mes = hoy.mes),
     -- lo que espera sin propuesta (la misma regla que fn_contador_candidatos, escrita sobre las tablas)
     cand as (select count(*) as n, min(m.fecha) as desde
                from public.movimientos_banco m
               where m.estado = 'pendiente'
                 and not (m.posible_duplicado_de is not null and m.duplicado is null)
                 and m.propuesta->>'motivo' in ('sin_ticket', 'dudosa')
                 and not exists (select 1 from public.contador_propuestas p where p.movimiento_id = m.id and p.estado = 'pendiente')),
     vivo as (select a.id from public.asientos a
               where not exists (select 1 from public.asientos r where r.reversa_a = a.id and r.camino in ('reverso', 'reverso_automatico'))),
     -- las ráfagas que se quedaron abiertas más de cinco minutos: la función se cortó sin cerrarlas (fn_contador_lote_abrir las da
     -- por perdidas al abrir la siguiente)
     abierta as (select count(*) as n, min(l.creado_el) as desde
                   from public.contador_lotes l
                  where l.cerrado_el is null and l.creado_el < now() - interval '5 minutes')
select z.orden, z.control, z.nivel, z.ok, z.filas, z.esperadas, z.detalle
  from cfg
 cross join hoy
 cross join aj
 cross join gasto
 cross join cand
 cross join abierta
 cross join lateral (
   select 10 as orden, 'vista: v_contador_bandeja'::text as control, 'cuadre'::text as nivel, true as ok,
          (select count(*) from public.v_contador_bandeja) as filas, (select count(*) from public.v_contador_bandeja) as esperadas,
          null::text as detalle
   union all
   select 11, 'vista: v_contador_reglas', 'cuadre', true, (select count(*) from public.v_contador_reglas),
          (select count(*) from public.v_contador_reglas), null
   union all
   select 12, 'ia: hay cuentas que proponer', 'cuadre', t.n > 0, t.n, 1,
          case when t.n = 0 then 'v_contador_cuentas no trae ninguna cuenta: ¿está c1-plan-de-cuentas.sql pegado?' end
     from (select count(*) as n from public.v_contador_cuentas) t
   union all
   -- 60: lo aprobado está en el libro (su asiento de c6 existe y nadie lo reversó)
   select 60, 'ia: cada propuesta aprobada o editada tiene su asiento vivo', 'cuadre', t.n = 0, t.n, 0,
          case when t.n > 0 then t.d || ' → ciérrala con fn_contador_caducar (con su motivo) o vuelve a clasificar el movimiento' end
     from (select count(*) as n,
                  left(string_agg(format('#%s (%s %s «%s»): %s', p.id, m.fecha, m.monto, coalesce(m.descripcion, ''),
                                         case when p.asiento_id is null then 'sin asiento'
                                              when a.id is null then 'su asiento no existe'
                                              else 'su asiento ' || a.numero || ' está reversado' end), '; '), 1500) as d
             from public.contador_propuestas p
             join public.movimientos_banco m on m.id = p.movimiento_id
             left join public.asientos a on a.id = p.asiento_id
            where p.estado in ('aprobada', 'editada') and (a.id is null or a.id not in (select v.id from vivo v))) t
   union all
   -- 61: ningún asiento VIVO dice «Propuesta de la IA #…» sin que esa propuesta exista, aprobada y con ese asiento (uno
   --     reversado ya no cuenta: su propuesta queda caducada, y eso lo vigila el 60)
   select 61, 'ia: ningún asiento con «Propuesta de la IA #» en su motivo sin su propuesta aprobada', 'cuadre', t.n = 0, t.n, 0, t.d
     from (select count(*) as n, left(string_agg(a.numero || ' (' || left(a.descripcion, 90) || ')', '; '), 1500) as d
             from public.asientos a
            where a.camino not in ('reverso', 'reverso_automatico')
              and a.id in (select v.id from vivo v)
              and (a.descripcion ~ 'Propuesta de la IA #[0-9a-f-]{36}' or coalesce(a.procedencia->>'motivo_edgar', '') ~ 'Propuesta de la IA #[0-9a-f-]{36}')
              and not exists (select 1 from public.contador_propuestas p
                               where p.asiento_id = a.id and p.estado in ('aprobada', 'editada')
                                 and p.id::text = substring(coalesce(a.procedencia->>'motivo_edgar', a.descripcion)
                                                            from 'Propuesta de la IA #([0-9a-f-]{36})'))) t
   union all
   -- 62: cada línea de cada regla activa va a una cuenta que hoy se puede proponer
   select 62, 'ia: las reglas activas van a cuentas activas e imputables', 'cuadre', t.n = 0, t.n, 0,
          case when t.n > 0 then t.d || ' → da de baja la regla (fn_contador_regla_baja) y dicta otra' end
     from (select count(*) as n, left(string_agg(r.nombre || ' → ' || (x.l->>'cuenta'), '; '), 1500) as d
             from public.contador_reglas r
            cross join lateral jsonb_array_elements(r.lineas) x(l)
            where r.activa and not exists (select 1 from public.v_contador_cuentas v where v.codigo = x.l->>'cuenta')) t
   union all
   -- 63: las protecciones de la fase 7 (como el cuadre 34 de p1)
   select 63, 'ia: protecciones de la fase 7', 'cuadre', t.n = 0, t.n, 0, t.d
     from (select count(*) as n, left(string_agg(y.que, '; '), 1500) as d
             from (select p.oid::regprocedure::text || ' es SECURITY DEFINER' as que
                     from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_contador\_%' and p.prosecdef
                   union all
                   select p.oid::regprocedure::text || ' la puede ejecutar ' || r.r
                     from pg_proc p cross join (values ('anon'), ('authenticated'), ('service_role')) r(r)
                    where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_contador\_%'
                      and has_function_privilege(r.r, p.oid, 'execute')
                   union all
                   select c.relname || ' sin RLS'
                     from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
                      and c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas') and not c.relrowsecurity
                   union all
                   select c.relname || ' no tiene una sola policy «' || c.relname || '_dueno»'
                     from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
                      and c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas')
                      and ((select count(*) from pg_policy pl where pl.polrelid = c.oid) <> 1
                           or not exists (select 1 from pg_policy pl where pl.polrelid = c.oid and pl.polname = c.relname || '_dueno'
                                             and pl.polcmd = 'r' and pl.polpermissive))
                   union all
                   select format('%s puede %s en %s', r.r, q.q, c.relname)
                     from pg_class c
                    cross join (values ('anon'), ('authenticated'), ('service_role')) r(r)
                    cross join (values ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) q(q)
                    where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
                      and c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas')
                      and has_table_privilege(r.r, c.oid, q.q)
                   union all
                   select format('%s puede leer %s', r.r, c.relname)
                     from pg_class c cross join (values ('anon'), ('service_role')) r(r)
                    where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v')
                      and (c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas') or c.relname like 'v\_contador\_%')
                      and has_table_privilege(r.r, c.oid, 'SELECT')
                   union all
                   select c.relname || ' sin security_invoker'
                     from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'v' and c.relname like 'v\_contador\_%'
                      and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o
                                         where o.option_name = 'security_invoker'), false)
                   union all
                   select 'un trigger en ' || c.relname || ': ' || t.tgname
                     from pg_trigger t join pg_class c on c.oid = t.tgrelid
                    where not t.tgisinternal and c.relnamespace = 'public'::regnamespace
                      and c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas')) y) t
   union all
   -- 64 (7b): toda obra de una propuesta pendiente es una obra activa: la obra propuesta (propuesta.obra) y la que trae cada
   --     línea (la que la IA puso por la descripción, la candidata copiada, la de una regla con su obra). La que se completó
   --     o se canceló después de proponerla NO entra al libro por un toque: la base la frena (fn_contador_aprobar y
   --     fn_contador_clasificar, MX008 «ya no está activa») y Edgar la rechaza o elige otra. La pantalla no apaga la
   --     franja de la IA por este cuadre, a propósito: la propia propuesta lo resuelve con su selector.
   --     (C-F63) Solo las de un cargo que TODAVÍA ESPERA (m.estado = 'pendiente'): lo que este cuadre manda hacer —rechazarla, o
   --     aprobarla con otra obra— solo existe en la tarjeta de un cargo que espera. La propuesta pendiente de un cargo que ya se
   --     registró por otro camino o se ignoró no puede entrar al libro (el banco no registra dos veces), no es un descuadre y la
   --     cierra sola la rutina (fn_contador_programado); si el cargo vuelve a esperar con ella pendiente, vuelve a contarse.
   select 64, 'ia: toda obra propuesta pendiente es una obra activa', 'cuadre', t.n = 0, t.n, 0,
          case when t.n > 0 then t.d || ' → recházala (fn_contador_rechazar) o apruébala eligiendo otra obra en el selector' end
     from (select count(*) as n,
                  left(string_agg(format('#%s (%s %s «%s»): %s «%s» %s', p.id, m.fecha, m.monto, coalesce(m.descripcion, ''), ob.de,
                                         coalesce(pr.nombre, ob.pid),
                                         case when pr.id is null then 'no existe' else 'está ' || pr.estado end), '; '), 1500) as d
             from public.contador_propuestas p
             join public.movimientos_banco m on m.id = p.movimiento_id
             -- (cada obra de la propuesta una vez: si está en propuesta.obra y en una línea, se nombra como «la obra propuesta»)
             cross join lateral (select distinct on (y.pid) y.pid, y.de
                                   from (select p.propuesta->'obra'->>'proyecto_id' as pid, 'la obra propuesta'::text as de, 0 as orden
                                          where jsonb_typeof(p.propuesta->'obra') = 'object'
                                         union all
                                         select l->>'proyecto_id', 'la obra de la línea ' || coalesce(l->>'cuenta', '?'), 1
                                           from jsonb_array_elements(case when jsonb_typeof(p.propuesta->'lineas') = 'array'
                                                                          then p.propuesta->'lineas' else '[]'::jsonb end) l) y
                                  where nullif(y.pid, '') is not null
                                  order by y.pid, y.orden) ob
             left join public.proyectos pr on pr.id = ob.pid
            where p.estado = 'pendiente' and m.estado = 'pendiente'
              and (pr.id is null or pr.estado not in ('aprobado', 'ejecucion', 'pausa'))) t
   union all
   -- 70: el gasto del mes, bajo los dos topes
   select 70, 'ia: el gasto del mes bajo el tope', 'alarma',
          not (gasto.total >= aj.tope_global or gasto.contador >= cfg.tope_mes_centavos), null, null,
          format('%s: la IA lleva $%s en total (el tope de la app es $%s) y el contador $%s (su tope, $%s)', hoy.mes,
                 to_char(gasto.total / 100.0, 'FM999,999,990.00'), to_char(aj.tope_global / 100.0, 'FM999,999,990.00'),
                 to_char(gasto.contador / 100.0, 'FM999,999,990.00'), to_char(cfg.tope_mes_centavos / 100.0, 'FM999,999,990.00'))
   union all
   select 71, 'ia: ninguna propuesta pendiente de más de 7 días', 'alarma', t.n = 0, t.n, 0, t.d
     from (select count(*) as n,
                  left(string_agg(format('%s %s «%s» (desde el %s)', m.fecha, m.monto, coalesce(m.descripcion, ''),
                                         (p.creado_el at time zone 'America/New_York')::date), '; '), 1500) as d
             from public.contador_propuestas p
             join public.movimientos_banco m on m.id = p.movimiento_id
            where p.estado = 'pendiente' and p.creado_el < now() - interval '7 days') t
   union all
   -- 72: la última ráfaga cerró sin error, y ninguna lleva más de cinco minutos abierta (esa es una función que se cortó: su gasto
   --     no está anotado)
   select 72, 'ia: la última ráfaga sin error', 'alarma',
          (cfg.ultimo_error is null or (cfg.ultima_rafaga_el is not null and cfg.ultima_rafaga_el > cfg.ultimo_error_el)) and abierta.n = 0,
          null, null,
          case when abierta.n > 0
               then format('%s ráfaga(s) abierta(s) desde las %s (hora de Miami) sin cerrar: la función se cortó antes de terminar y su gasto no '
                           'está anotado; la base la da por perdida al abrir la siguiente (al abrir la Bandeja o con «Proponer ahora»)',
                           abierta.n, to_char(abierta.desde at time zone 'America/New_York', 'DD/MM/YYYY HH24:MI'))
               when cfg.ultimo_error is not null
               then format('el %s: %s', to_char(cfg.ultimo_error_el at time zone 'America/New_York', 'DD/MM/YYYY HH24:MI'), cfg.ultimo_error)
               when cfg.ultima_rafaga_el is null then 'ninguna ráfaga ha corrido todavía'
               else 'la última fue el ' || to_char(cfg.ultima_rafaga_el at time zone 'America/New_York', 'DD/MM/YYYY HH24:MI') || ' (hora de Miami)' end
   union all
   -- 73: hay cargos esperando desde hace más de dos días y ninguna ráfaga ha corrido nunca
   select 73, 'ia: la llave y la función', 'alarma',
          not (cfg.activa and cfg.ultima_rafaga_el is null and cand.n > 0 and cand.desde < hoy.d - 2), null, null,
          case when cfg.activa and cfg.ultima_rafaga_el is null and cand.n > 0 and cand.desde < hoy.d - 2
               then format('ninguna ráfaga ha corrido nunca y hay %s cargo(s) sin propuesta desde el %s: ¿está ANTHROPIC_API_KEY en los '
                           'secretos de Edge Functions y la función «contador» desplegada? Abre la Bandeja (propone sola) o toca «Proponer ahora»',
                           cand.n, cand.desde)
               when not cfg.activa then 'el contador está apagado (contador_config.activa = false)'
               else format('%s cargo(s) esperan propuesta', cand.n) end
   union all
   -- 74 (7c): la rutina que propone sola (pg_cron → la función de borde) corre y termina bien: en rojo si está activa y su
   --     última corrida terminó con error, o lleva más de 36 horas sin correr (o nunca corrió desde que se instaló) con
   --     cargos esperando. Apagada (rutina_activa = false), no se vigila: la Bandeja propone sola al abrirla.
   select 74, 'ia: la rutina', 'alarma',
          not (cfg.rutina_activa
               and (cfg.rutina_ultimo_error is not null
                    or (coalesce(cfg.rutina_ultima_el, cfg.rutina_desde) < now() - interval '36 hours' and cand.n > 0))),
          null, null,
          case when not cfg.rutina_activa
               then 'la rutina está apagada (contador_config.rutina_activa = false): la Bandeja sigue proponiendo sola al abrirla, y «Proponer ahora» sigue'
               when cfg.rutina_ultimo_error is not null
               then format('la rutina de las %s (hora de Miami) terminó con error: %s',
                           to_char(cfg.rutina_ultima_el at time zone 'America/New_York', 'DD/MM/YYYY HH24:MI'), cfg.rutina_ultimo_error)
               when cfg.rutina_ultima_el is null and cfg.rutina_desde < now() - interval '36 hours' and cand.n > 0
               then format('la rutina no ha corrido nunca desde que se instaló (el %s) y hay %s cargo(s) esperando: ¿está CONTADOR_RUTINA_SECRETO '
                           'en los secretos de Edge Functions, pg_cron y pg_net habilitados, y las tareas mxp-contador-manana y mxp-contador-tarde '
                           'programadas (select * from cron.job)?',
                           to_char(cfg.rutina_desde at time zone 'America/New_York', 'DD/MM/YYYY HH24:MI'), cand.n)
               when cfg.rutina_ultima_el < now() - interval '36 hours' and cand.n > 0
               then format('la rutina no corre desde el %s (hora de Miami, hace más de 36 horas) y hay %s cargo(s) esperando: mira cron.job_run_details '
                           'y los logs de la función «contador»',
                           to_char(cfg.rutina_ultima_el at time zone 'America/New_York', 'DD/MM/YYYY HH24:MI'), cand.n)
               when cfg.rutina_ultima_el is null
               then format('la rutina no ha corrido todavía (corre a las %s de la mañana, tras el banco, y a las %s de la tarde, hora de Miami)',
                           to_char((current_date + time '11:25') at time zone 'UTC' at time zone 'America/New_York', 'FMHH24:MI'), to_char((current_date + time '21:00') at time zone 'UTC' at time zone 'America/New_York', 'FMHH12'))
               else 'la última corrió el ' || to_char(cfg.rutina_ultima_el at time zone 'America/New_York', 'DD/MM/YYYY HH24:MI') || ' (hora de Miami) sin error' end
 ) z;
$mx_e63$;
    execute $mx_e63$
comment on view public.v_contador_control is 'c8: el control del contador: cuadres (si uno sale en rojo, la pantalla no pinta la franja de la IA; salvo el 64 —que toda obra de una propuesta pendiente de un cargo que todavía espera, la propuesta o la de la línea, siga activa—, que la propia propuesta resuelve con su selector y la base frena al aprobar) y alarmas (el gasto, lo pendiente de más de 7 días, la última ráfaga, la llave y la función, y —7c— la rutina).';
$mx_e63$;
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
