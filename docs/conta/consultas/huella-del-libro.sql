-- =====================================================================
-- LA HUELLA DEL LIBRO (C-P5, 31-dic-2026)
-- «¿Esta base es la misma que aquella?», contestado con una tabla corta que
-- se puede copiar a cualquier sitio.
--
-- PARA QUÉ. El día que se restaure una copia de la base (el ensayo de cada
-- mes de tools/respaldo/RESTAURAR.md, o el día malo), esto dice si el libro
-- que volvió es EL MISMO que había: los mismos asientos con las mismas
-- líneas, la misma cadena de sellos, los mismos meses cerrados, y los mismos
-- candados (funciones, triggers, reglas de seguridad y permisos). También
-- sirve para guardar, cada vez que se cierra un mes, «cómo era» ese mes: un
-- mes cerrado tiene que dar la misma huella para siempre.
--
-- SOLO LEE. Es UNA sola sentencia (un select). No crea, no cambia y no borra
-- nada; no llama a ninguna función de la app (solo a las del propio
-- Postgres) y corre igual dentro de una transacción de solo lectura. Se
-- puede correr las veces que haga falta, con la app en uso. Tarda uno o dos
-- segundos con unos miles de asientos.
--
-- LO QUE SALE NO TIENE NI NOMBRES DE NADIE NI MONTOS: solo cuántos hay de
-- cada cosa, huellas (letras y números sin significado, que cambian enteras
-- si cambia un centavo o una letra de lo que resumen) y cómo se llaman las
-- piezas de la base (los períodos, las tablas, los roles y sus ajustes). Se
-- puede pegar en un correo, en una nota o en un chat sin enseñar nada de la
-- empresa.
--
-- CÓMO SE USA
--   1. Se pega entera en el SQL Editor de la base de siempre y se le da Run.
--      Se guarda el resultado (Export → CSV, o copiar las DOS ÚLTIMAS FILAS).
--   2. Se hace lo mismo en la base restaurada, ANTES de tocarle nada (antes
--      de resellar marcas y de pegar ninguna capa).
--   3. Se comparan las dos últimas filas:
--        · HUELLA DE LOS MESES CERRADOS — los meses ya cerrados, con su cierre.
--        · HUELLA TOTAL — todo: el libro entero, las demás tablas y los
--          candados.
--      Si las dos coinciden letra por letra, la copia es el mismo libro.
--      Si no coinciden, las filas de arriba dicen DÓNDE: se comparan una a
--      una y la que cambia nombra el mes, la tabla o la pieza que no es igual.
--   · Si la base de siempre siguió trabajando después de la copia, la HUELLA
--     TOTAL ya no puede coincidir (hay asientos nuevos): entonces vale la de
--     LOS MESES CERRADOS, y las filas de cada mes cerrado, que no cambian
--     nunca.
--   · La fila de antes, «LO QUE SE PONE A MANO», recién restaurada sale
--     distinta: resume lo que no viaja con la copia (parte 5). Cuando se
--     termina de poner (docs/conta/OPERACION.md §3.1), también coincide.
--   · Si la base de siempre ya no existe, se compara con la última huella
--     que se guardó: por eso conviene guardarla cada vez que se cierra un mes.
--   · Si al final NO ves las filas «HUELLA…», el editor cortó el resultado:
--     abajo, donde dice cuántas filas enseña, elige «No limit» y Run otra vez.
--
-- CON QUÉ ROL. Con el del SQL Editor, que ve todas las filas. La fila
-- «quién mira» lo dice; si pone «ve_todas_las_filas=NO», lo que sale no vale
-- (y con un usuario que no puede leer el libro, da «permission denied»).
--
-- QUÉ TRAE (la primera columna dice la parte)
--   1 libro por período   Una fila por cada período: cuántos asientos y
--                         líneas, la suma del debe (convertida en marca, no
--                         en cifra) y la huella del contenido ENTERO de sus
--                         asientos y sus líneas, de su fila de períodos y de
--                         su acta de cierre. Si está cerrado, otra fila con
--                         el sello del mayor que se guardó al cerrar (el
--                         mismo que sale en el export y en el correo).
--   2 cadena              La última posición y el último sello, y si cada
--                         asiento apunta al anterior, sin huecos, y cuadra
--                         (calculado aquí, sin fn_verificar_cadena).
--   3 tablas              TODAS las tablas de la app (esquema public), cada
--                         una con sus filas y la huella de su contenido: el
--                         plan de cuentas y su historial, períodos, cierres,
--                         contadores, el banco (archivos, movimientos,
--                         casados, reglas aprendidas), conciliaciones,
--                         facturas, cobros, lo emitido y su numeración, los
--                         puentes y sus mapeos, préstamos, prepagados,
--                         activos, nómina, subcontratistas, obra en curso,
--                         estados y fiscal, la Bandeja, y los papeles y obras
--                         a los que apuntan los asientos. Y de fuera de
--                         public, lo justo: quién puede entrar (auth.users:
--                         id y correo), quién tiene el código del teléfono
--                         (auth.mfa_factors) y la LISTA de archivos de
--                         Storage (carpeta y nombre; no el archivo).
--   4 estructura          Los candados: funciones (cuántas, cuántas corren
--                         con permisos de su dueño, y la huella de su texto
--                         completo), triggers (y cuántos apagados), reglas de
--                         seguridad por fila y sus policies (también las de
--                         Storage), permisos de cada rol, vistas, columnas,
--                         restricciones, índices (y cuántos únicos) y
--                         numeraciones.
--   5 se pone a mano      Lo que NO viaja con la copia y hay que volver a
--                         poner: las tareas programadas, los nombres de los
--                         secretos del Vault, los ajustes de la base, las
--                         extensiones y los ROLES, uno por fila: si puede
--                         entrar, si salta la seguridad por fila, a cuántos
--                         grupos pertenece y qué ajustes tiene (de los
--                         ajustes se ve el nombre; el valor va en la
--                         huella). Aquí sale, por ejemplo, si falta la
--                         puerta del código del teléfono (el ajuste
--                         «pgrst.db_pre_request» del rol authenticator) o
--                         si hay un usuario de más que lo ve todo.
--                         NO entra en la HUELLA TOTAL: recién restaurada,
--                         esta parte sale distinta; cuando se termina de
--                         poner a mano, tiene que salir igual. (Los roles
--                         los crea Supabase con cada proyecto: si en uno
--                         nuevo cambia la fila de «postgres» sin que nadie
--                         la haya tocado, puede venir de fábrica.)
--   6 solo informa        Quién mira y cuándo, la versión de Postgres, las
--                         marcas que guardan el libro, los estados y el
--                         banco (cambian al resellarlas después de
--                         restaurar: es normal), por dónde van las
--                         numeraciones y los triggers de fábrica de Storage.
--                         No entra en ninguna huella.
--   9 RESUMEN             LO QUE SE PONE A MANO (la parte 5 en una línea),
--                         HUELLA DE LOS MESES CERRADOS y HUELLA TOTAL
--                         (las partes 1 a 4).
--
-- LO QUE NO PUEDE VER: si los archivos de Storage están (solo ve la lista),
-- los valores de los secretos, las funciones de borde (Edge Functions) ni
-- los ajustes del panel de Supabase. Ver docs/conta/OPERACION.md §3.1.
--
-- DOS AVISOS
--   · Si una capa nueva añade una columna a una tabla, la huella de esa
--     tabla cambia (y, si es del libro, la de todos los meses a la vez):
--     después de pegar una capa se guarda la huella otra vez.
--   · Lee las tablas con una función de Postgres que arma la consulta de
--     cada una (query_to_xml). Si alguna vez contestara «unsupported XML
--     feature», no es un problema del libro: avísanos.
--
-- Probada con pruebas/conta/restaurar/ensayo.sh (una base inventada se
-- vuelca como la vuelca el respaldo, se restaura en un Postgres vacío y la
-- huella sale idéntica; más de treinta cambios hechos a escondidas, uno a
-- uno, la cambian y dicen dónde). Todavía NO se ha corrido en la base de
-- verdad: la primera vez, si diera un error, no es del libro (solo lee).
-- =====================================================================
with
-- El mismo formato en cualquier base y en cualquier sesión (zona horaria,
-- fechas, intervalos…). Vale solo para esta sentencia: al acabar se deshace.
fijo as materialized (
  select set_config('search_path', '', true)
      || set_config('TimeZone', 'UTC', true)
      || set_config('DateStyle', 'ISO, MDY', true)
      || set_config('IntervalStyle', 'postgres', true)
      || set_config('extra_float_digits', '1', true)
      || set_config('bytea_output', 'hex', true)
      || set_config('quote_all_identifiers', 'off', true)
      || set_config('standard_conforming_strings', 'on', true) as v
),
-- ---------------------------------------------------------------------
-- 1 y 2 · EL LIBRO: cada asiento con todas sus columnas y todas sus líneas.
-- ---------------------------------------------------------------------
asi as materialized (
  select a.periodo, a.cadena_pos, a.hash, a.hash_anterior,
         md5(to_jsonb(a)::text) as fila, l.n as n_lineas, l.debe, l.suma, l.filas as lineas
    from fijo
   cross join public.asientos a
   cross join lateral (
         select count(*) as n,
                coalesce(sum(x.monto) filter (where x.monto > 0), 0) as debe,
                coalesce(sum(x.monto), 0) as suma,
                coalesce(string_agg(md5(to_jsonb(x)::text), '' order by x.orden), '') as filas
           from public.asiento_lineas x
          where x.asiento_id = a.id and fijo.v is not null) l
   where fijo.v is not null
),
genesis as (select coalesce((select a.hash from asi a order by a.cadena_pos limit 1), '') as h),
per as (
  select p.periodo, p.estado, c.hash_mayor,
         count(a.cadena_pos) as asientos, coalesce(sum(a.n_lineas), 0) as lineas, coalesce(sum(a.debe), 0) as debe,
         encode(sha256(convert_to(
              max(md5(to_jsonb(p)::text)) || '|'
           || coalesce(max(md5((to_jsonb(c) - array['export_ruta', 'export_archivos', 'export_historial', 'exportado_el', 'exportado_por'])::text)), '-') || '|'
           || coalesce(string_agg(a.fila || a.lineas, '' order by a.cadena_pos), ''), 'UTF8')), 'hex') as huella
    from fijo
   cross join public.periodos p
    left join public.cierres c on c.periodo = p.periodo
    left join asi a on a.periodo = p.periodo
   where fijo.v is not null
   group by p.periodo, p.estado, c.hash_mayor
),
cad as (
  select count(*) as n, coalesce(max(x.cadena_pos), 0) as ultima,
         count(*) filter (where x.roto) as rotos, count(*) filter (where x.hueco) as huecos,
         count(*) filter (where x.suma <> 0 or x.n_lineas < 2) as descuadrados,
         coalesce((array_agg(x.hash order by x.cadena_pos desc))[1], '-') as ultimo_sello,
         encode(sha256(convert_to(coalesce(string_agg(x.hash_anterior || x.hash, '' order by x.cadena_pos), ''), 'UTF8')), 'hex') as huella
    from (select a.cadena_pos, a.hash, a.hash_anterior, a.suma, a.n_lineas,
                 a.hash_anterior is distinct from coalesce(lag(a.hash) over (order by a.cadena_pos), repeat('0', 64)) as roto,
                 a.cadena_pos <> row_number() over (order by a.cadena_pos) as hueco
            from asi a) x
),
-- ---------------------------------------------------------------------
-- 3 y 5 · Lo que se lee tabla por tabla. Cada consulta da un texto por fila;
-- se cuentan y se resumen ordenados (el orden en disco no importa).
-- ---------------------------------------------------------------------
pedir as (
  -- todas las tablas de public, enteras
  select 3 as g, c.relname::text as k, '3 tablas'::text as parte, 'public.' || c.relname as objeto,
         'public'::text as esq, c.relname::text as tab, null::text[] as cols,
         format('select md5(to_jsonb(t)::text) as f from only %I.%I t', 'public', c.relname) as q
    from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
     and not exists (select 1 from pg_catalog.pg_depend d
                      where d.classid = 'pg_catalog.pg_class'::regclass and d.objid = c.oid and d.deptype = 'e')
  union all select 3, '~1', '3 tablas', 'auth.users (solo id y correo)', 'auth', 'users', array['id', 'email'],
         'select md5(concat_ws(''|'', t.id::text, t.email::text)) as f from auth.users t'
  union all select 3, '~2', '3 tablas', 'auth.mfa_factors (quién tiene el código del teléfono)', 'auth', 'mfa_factors', array['user_id', 'factor_type', 'status'],
         'select md5(concat_ws(''|'', t.user_id::text, t.factor_type::text, t.status::text)) as f from auth.mfa_factors t'
  union all select 3, '~3', '3 tablas', 'storage.buckets (las carpetas de archivos)', 'storage', 'buckets', array['id', 'public'],
         'select md5(concat_ws(''|'', t.id::text, t.public::text)) as f from storage.buckets t'
  union all select 3, '~4', '3 tablas', 'storage.objects (solo la lista: carpeta y nombre)', 'storage', 'objects', array['bucket_id', 'name'],
         'select md5(concat_ws(''|'', t.bucket_id::text, t.name::text)) as f from storage.objects t'
  union all select 5, '10', '5 se pone a mano', 'tareas programadas (cron)', 'cron', 'job', array['jobname', 'schedule', 'command', 'active'],
         'select md5(concat_ws(''|'', coalesce(t.jobname::text, ''(sin nombre)''), t.schedule::text, t.command::text, t.active::text)) as f from cron.job t'
  union all select 5, '20', '5 se pone a mano', 'secretos del Vault (solo los nombres)', 'vault', 'secrets', array['name'],
         'select md5(coalesce(t.name::text, ''(sin nombre)'')) as f from vault.secrets t'
),
leer as (
  select p.g, p.k, p.parte, p.objeto, c.oid is not null as existe,
         case when c.oid is null then null
              when not pg_catalog.has_schema_privilege(n.oid, 'usage') then null
              when p.cols is null and not pg_catalog.has_table_privilege(c.oid, 'select') then null
              when p.cols is not null
                   and exists (select 1 from unnest(p.cols) u(col)
                                where not exists (select 1 from pg_catalog.pg_attribute a
                                                   where a.attrelid = c.oid and a.attname = u.col and not a.attisdropped
                                                     and pg_catalog.has_column_privilege(c.oid, a.attnum, 'select'))) then null
              else pg_catalog.query_to_xml(
                     'select count(*) as n, encode(sha256(convert_to(coalesce(string_agg(s.f, '''' order by s.f collate "C"), ''''), ''UTF8'')), ''hex'') as h from ('
                     || p.q || ') s' || left(fijo.v, 0), false, true, '')
         end as x
    from fijo
   cross join pedir p
    left join pg_catalog.pg_namespace n on n.nspname = p.esq
    left join pg_catalog.pg_class c on c.relnamespace = n.oid and c.relname = p.tab and c.relkind in ('r', 'p', 'v', 'm', 'f')
   where fijo.v is not null
),
-- ---------------------------------------------------------------------
-- 4 · LA ESTRUCTURA. Todo por nombre (nunca por número interno) y con el
-- texto que el propio Postgres da de cada pieza.
-- ---------------------------------------------------------------------
propias as (   -- tablas, vistas y numeraciones de public que no son de una extensión
  select c.oid, c.relname::text as relname, c.relkind::text as relkind, c.relowner, c.relacl,
         c.relrowsecurity, c.relforcerowsecurity, c.reloptions
    from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and not exists (select 1 from pg_catalog.pg_depend d
                      where d.classid = 'pg_catalog.pg_class'::regclass and d.objid = c.oid and d.deptype = 'e')
),
fun as materialized (   -- funciones de public que no son de una extensión
  select p.oid, p.proname::text as proname, p.pronargs, p.prosecdef, p.proowner, p.proacl,
         p.proname || '(' || pg_catalog.pg_get_function_identity_arguments(p.oid) || ')' as nombre,
         case when p.prokind::text = 'a'
              then (select concat_ws(' ', 'agregado', g.aggtransfn::text, pg_catalog.format_type(g.aggtranstype, null), g.aggfinalfn::text, g.agginitval)
                      from pg_catalog.pg_aggregate g where g.aggfnoid = p.oid)
              else pg_catalog.pg_get_functiondef(p.oid) end as texto
    from fijo
   cross join pg_catalog.pg_proc p
   where fijo.v is not null and p.pronamespace = 'public'::regnamespace
     and not exists (select 1 from pg_catalog.pg_depend d
                      where d.classid = 'pg_catalog.pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')
),
acl as (   -- cada permiso suelto: a quién, sobre qué y cuál
  select 'relacion'::text as clase, c.relname as objeto, a.grantee, a.privilege_type, a.is_grantable
    from propias c,
         lateral aclexplode(coalesce(c.relacl, acldefault(case when c.relkind = 'S' then 's'::"char" else 'r'::"char" end, c.relowner))) a
  union all
  select 'columna', c.relname || '.' || t.attname, a.grantee, a.privilege_type, a.is_grantable
    from propias c
    join pg_catalog.pg_attribute t on t.attrelid = c.oid and t.attnum > 0 and not t.attisdropped and t.attacl is not null,
         lateral aclexplode(t.attacl) a
  union all
  select 'funcion', f.nombre, a.grantee, a.privilege_type, a.is_grantable
    from fun f, lateral aclexplode(coalesce(f.proacl, acldefault('f'::"char", f.proowner))) a
  union all
  select 'esquema', 'public', a.grantee, a.privilege_type, a.is_grantable
    from pg_catalog.pg_namespace n, lateral aclexplode(coalesce(n.nspacl, acldefault('n'::"char", n.nspowner))) a
   where n.nspname = 'public'
  union all
  select 'por defecto', pg_catalog.pg_get_userbyid(d.defaclrole) || ' ' || d.defaclobjtype::text, a.grantee, a.privilege_type, a.is_grantable
    from pg_catalog.pg_default_acl d, lateral aclexplode(d.defaclacl) a
   where d.defaclnamespace = 'public'::regnamespace
),
est as (
  select 4 as g, '10' as k, 'funciones'::text as objeto,
         format('n=%s security_definer=%s', count(*), count(*) filter (where f.prosecdef)) as dato,
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '') as todo
    from fun f,
         lateral (select md5(concat_ws('|', f.nombre, pg_catalog.pg_get_userbyid(f.proowner),
                    -- Las marcas que guardan c2, c4 y c6 (fn_libro_huellas, fn_estados_huellas, fn_banco_huellas) se
                    -- reescriben al resellar después de restaurar: de ellas entra la cabecera (nombre, lo que
                    -- devuelven, con qué permisos corren) y no el cuerpo, que va aparte en la parte 6.
                    case when f.proname ~ '^fn_[a-z0-9]+_huellas$' and f.pronargs = 0
                         then left(f.texto, position(E'\nAS $' in f.texto)) || '(marcas guardadas: parte 6)'
                         else f.texto end)) as m) m
  union all
  select 4, '20', 'triggers',
         format('n=%s apagados=%s', count(*), count(*) filter (where t.tgenabled::text in ('D', 'R'))),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join pg_catalog.pg_trigger t
    join propias c on c.oid = t.tgrelid,
         lateral (select md5(concat_ws('|', c.relname, t.tgname, t.tgenabled::text, pg_catalog.pg_get_triggerdef(t.oid, true))) as m) m
   where fijo.v is not null and not t.tgisinternal
  union all
  select 4, '25', 'reglas de reescritura (no vistas)', format('n=%s', count(*)),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join pg_catalog.pg_rewrite r
    join propias c on c.oid = r.ev_class,
         lateral (select md5(concat_ws('|', c.relname, r.rulename, r.ev_enabled::text, pg_catalog.pg_get_ruledef(r.oid, true))) as m) m
   where fijo.v is not null and r.rulename <> '_RETURN'
  union all
  select 4, '30', 'seguridad por fila (RLS)',
         format('tablas=%s con_rls=%s forzada=%s', count(*), count(*) filter (where c.relrowsecurity), count(*) filter (where c.relforcerowsecurity)),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from propias c,
         lateral (select md5(concat_ws('|', c.relname, c.relrowsecurity::text, c.relforcerowsecurity::text, pg_catalog.pg_get_userbyid(c.relowner))) as m) m
   where c.relkind in ('r', 'p')
  union all
  select 4, case when n.nspname = 'public' then '40' else '45' end,
         case when n.nspname = 'public' then 'policies' else 'policies de Storage' end,
         format('n=%s', count(pl.oid)),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join pg_catalog.pg_namespace n
    left join pg_catalog.pg_class c on c.relnamespace = n.oid
    left join pg_catalog.pg_policy pl on pl.polrelid = c.oid
    left join lateral (select md5(concat_ws('|', c.relname, pl.polname, pl.polcmd::text, pl.polpermissive::text,
                         (select string_agg(q.rol, ',' order by q.rol collate "C")
                            from (select case when r = 0 then 'PUBLIC' else pg_catalog.pg_get_userbyid(r)::text end as rol from unnest(pl.polroles) r) q),
                         coalesce(pg_catalog.pg_get_expr(pl.polqual, pl.polrelid, true), '-'),
                         coalesce(pg_catalog.pg_get_expr(pl.polwithcheck, pl.polrelid, true), '-'))) as m
                        where pl.oid is not null and fijo.v is not null) m on true
   where fijo.v is not null and n.nspname in ('public', 'storage')
   group by n.nspname
  union all
  select 4, '50 ' || q.rol, 'permisos de ' || q.rol, format('permisos=%s', count(*)),
         coalesce(string_agg(q.m, '' order by q.m collate "C"), '')
    from (select case when a.grantee = 0 then 'PUBLIC (cualquiera)' else pg_catalog.pg_get_userbyid(a.grantee)::text end as rol,
                 md5(concat_ws('|', a.clase, a.objeto, a.privilege_type, a.is_grantable::text)) as m
            from acl a) q
   group by q.rol
  union all
  select 4, '60', 'vistas', format('n=%s', count(*)),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join propias c,
         lateral (select md5(concat_ws('|', c.relname, c.relkind, pg_catalog.pg_get_userbyid(c.relowner),
                    coalesce(array_to_string(c.reloptions, ','), '-'),
                    -- sin los alias « AS x»: Postgres los añade o los quita al volcar y cargar, y no cambian lo que la vista hace
                    regexp_replace(pg_catalog.pg_get_viewdef(c.oid, true), ' AS ("[^"]+"|[a-z_0-9]+)', '', 'g'),
                    (select string_agg(a.attname || ':' || pg_catalog.format_type(a.atttypid, a.atttypmod), ',' order by a.attnum)
                       from pg_catalog.pg_attribute a where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped))) as m) m
   where fijo.v is not null and c.relkind in ('v', 'm')
  union all
  select 4, '70', 'columnas', format('tablas=%s columnas=%s', count(distinct c.oid), count(*)),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join propias c
    join pg_catalog.pg_attribute a on a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped
    left join pg_catalog.pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum,
         lateral (select md5(concat_ws('|', c.relname, a.attname, pg_catalog.format_type(a.atttypid, a.atttypmod),
                    a.attnotnull::text, a.attidentity::text, a.attgenerated::text,
                    coalesce(pg_catalog.pg_get_expr(d.adbin, d.adrelid, true), '-'),
                    coalesce((select l.collname::text from pg_catalog.pg_collation l where l.oid = a.attcollation and l.collname <> 'default'), '-'))) as m) m
   where fijo.v is not null and c.relkind in ('r', 'p', 'f')
  union all
  select 4, '80', 'restricciones',
         format('n=%s llaves_y_unicas=%s', count(*), count(*) filter (where o.contype::text in ('p', 'u', 'x'))),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join pg_catalog.pg_constraint o
    join propias c on c.oid = o.conrelid,
         lateral (select md5(concat_ws('|', c.relname, o.conname, o.contype::text, o.convalidated::text, o.condeferrable::text, o.condeferred::text,
                    pg_catalog.pg_get_constraintdef(o.oid, true))) as m) m
   where fijo.v is not null
  union all
  select 4, '85', 'indices',
         format('n=%s unicos=%s no_validos=%s', count(*), count(*) filter (where i.indisunique), count(*) filter (where not i.indisvalid or not i.indisready)),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join pg_catalog.pg_index i
    join propias c on c.oid = i.indrelid,
         lateral (select md5(concat_ws('|', c.relname, i.indisunique::text, i.indisprimary::text, i.indisvalid::text, i.indisready::text,
                    pg_catalog.pg_get_indexdef(i.indexrelid, 0, true))) as m) m
   where fijo.v is not null
  union all
  select 4, '90', 'numeraciones (su forma)', format('n=%s', count(*)),
         coalesce(string_agg(m.m, '' order by m.m collate "C"), '')
    from fijo
   cross join pg_catalog.pg_sequence s
    join propias c on c.oid = s.seqrelid,
         lateral (select md5(concat_ws('|', c.relname, pg_catalog.format_type(s.seqtypid, null), s.seqstart::text, s.seqincrement::text,
                    s.seqmin::text, s.seqmax::text, s.seqcycle::text)) as m) m
   where fijo.v is not null
),
-- ---------------------------------------------------------------------
-- 5 · Lo que no viaja con la copia (además de cron y Vault, que van arriba).
-- ---------------------------------------------------------------------
mano as (
  select 5 as g, '30' as k, 'ajustes de la base'::text as objeto, format('n=%s', count(*)) as dato,
         coalesce(string_agg(md5(u.ajuste), '' order by md5(u.ajuste) collate "C"), '') as todo
    from pg_catalog.pg_db_role_setting s, lateral unnest(s.setconfig) u(ajuste)
   where s.setrole = 0
     and s.setdatabase = (select d.oid from pg_catalog.pg_database d where d.datname = current_database())
  union all
  -- Un rol por fila: si puede entrar, si salta la seguridad por fila, a
  -- cuántos grupos pertenece y qué ajustes tiene (se ven los nombres de los
  -- ajustes; sus valores van dentro de la huella). No salen los roles
  -- internos de Postgres ni los que Supabase usa por dentro.
  select 5, '35 ' || r.rolname, 'rol ' || r.rolname,
         format('entra=%s salta_rls=%s grupos=%s ajustes=%s',
                case when r.rolcanlogin then 'si' else 'no' end,
                case when r.rolsuper or r.rolbypassrls then 'si' else 'no' end,
                (select count(distinct m.roleid) from pg_catalog.pg_auth_members m where m.member = r.oid),
                coalesce((select string_agg(z.n, ',' order by z.n collate "C")
                            from (select distinct split_part(u.ajuste, '=', 1) as n
                                    from pg_catalog.pg_db_role_setting s, lateral unnest(s.setconfig) u(ajuste)
                                   where s.setrole = r.oid
                                     and s.setdatabase in (0, (select d.oid from pg_catalog.pg_database d where d.datname = current_database()))) z), '-')),
         concat_ws('|', r.rolsuper, r.rolinherit, r.rolcreaterole, r.rolcreatedb, r.rolcanlogin, r.rolreplication, r.rolbypassrls, r.rolconnlimit,
                   (select string_agg(z.t, ',' order by z.t collate "C")
                      from (select distinct pg_catalog.pg_get_userbyid(m.roleid)::text || ':' || (to_jsonb(m) - 'oid' - 'roleid' - 'member' - 'grantor')::text as t
                              from pg_catalog.pg_auth_members m where m.member = r.oid) z),
                   (select string_agg(z.t, ',' order by z.t collate "C")
                      from (select case when s.setdatabase = 0 then 'en todas las bases' else 'en esta base' end || ':' || u.ajuste as t
                              from pg_catalog.pg_db_role_setting s, lateral unnest(s.setconfig) u(ajuste)
                             where s.setrole = r.oid
                               and s.setdatabase in (0, (select d.oid from pg_catalog.pg_database d where d.datname = current_database()))) z))
    from pg_catalog.pg_roles r
   where r.rolname !~ '^(pg_|supabase_|pgsodium_|pgtle_|cli_login_)' and r.rolname not in ('pgbouncer', 'dashboard_user')
  union all
  select 5, '40', 'extensiones', format('n=%s', count(*)),
         coalesce(string_agg(md5(e.extname || '|' || n.nspname), '' order by md5(e.extname || '|' || n.nspname) collate "C"), '')
    from pg_catalog.pg_extension e join pg_catalog.pg_namespace n on n.oid = e.extnamespace
),
-- ---------------------------------------------------------------------
-- Todas las filas juntas. g = la parte; k = el orden dentro de la parte.
-- ---------------------------------------------------------------------
filas as (
  select 1 as g, p.periodo || '' as k, '1 libro por período'::text as parte, p.periodo as objeto,
         format('estado=%s asientos=%s lineas=%s debe=~%s', p.estado, p.asientos, p.lineas,
                left(encode(sha256(convert_to(p.periodo || '|' || p.debe::text || '|' || (select g.h from genesis g), 'UTF8')), 'hex'), 12)) as dato,
         p.huella, p.estado = 'cerrado' as cerrado
    from per p
  union all
  select 1, p.periodo || ' cierre', '1 libro por período', p.periodo || ' · sello del mayor guardado al cerrar',
         'estado=' || p.estado, p.hash_mayor, p.estado = 'cerrado'
    from per p where p.hash_mayor is not null
  union all
  select 2, '1', '2 cadena', 'último sello', format('posicion=%s', c.ultima), c.ultimo_sello, false from cad c
  union all
  select 2, '2', '2 cadena', 'enlaces',
         format('asientos=%s enlaces_rotos=%s huecos=%s descuadrados=%s', c.n, c.rotos, c.huecos, c.descuadrados), c.huella, false
    from cad c
  union all
  select l.g, l.k, l.parte, l.objeto,
         case when l.x is not null then 'filas=' || (xpath('/row/n/text()', l.x))[1]::text
              when l.existe then 'NO SE PUEDE LEER (falta permiso)' else 'no existe en esta base' end,
         case when l.x is not null then (xpath('/row/h/text()', l.x))[1]::text else '-' end, false
    from leer l
  union all
  select e.g, e.k, '4 estructura', e.objeto, e.dato, encode(sha256(convert_to(e.todo, 'UTF8')), 'hex'), false from est e
  union all
  select m.g, m.k, '5 se pone a mano', m.objeto, m.dato, encode(sha256(convert_to(m.todo, 'UTF8')), 'hex'), false from mano m
  union all
  select 6, '10', '6 solo informa', 'quién mira',
         format('rol=%s ve_todas_las_filas=%s', current_user,
                case when (select r.rolsuper or r.rolbypassrls from pg_catalog.pg_roles r where r.rolname = current_user) then 'si' else 'NO' end),
         '-', false
  union all
  select 6, '20', '6 solo informa', 'cuándo (hora UTC)', to_char(now() at time zone 'UTC', 'YYYY-MM-DD HH24:MI'), '-', false
  union all
  select 6, '30', '6 solo informa', 'versión de Postgres', current_setting('server_version'), '-', false
  union all
  select 6, '40 ' || f.proname, '6 solo informa', 'marcas guardadas en ' || f.proname || ' (cambian al resellar)', 'n=1',
         md5(f.texto), false
    from fun f where f.proname ~ '^fn_[a-z0-9]+_huellas$' and f.pronargs = 0
  union all
  select 6, '50', '6 solo informa', 'numeraciones (por dónde van)', format('n=%s', count(*)),
         encode(sha256(convert_to(coalesce(string_agg(s.sequencename || '=' || coalesce(s.last_value::text, '-'), ',' order by s.sequencename collate "C"), ''), 'UTF8')), 'hex'), false
    from pg_catalog.pg_sequences s where s.schemaname = 'public'
  union all
  select 6, '60', '6 solo informa', 'triggers de Storage', format('n=%s', count(*)),
         encode(sha256(convert_to(coalesce(string_agg(m.m, '' order by m.m collate "C"), ''), 'UTF8')), 'hex'), false
    from fijo
   cross join pg_catalog.pg_trigger t
    join pg_catalog.pg_class c on c.oid = t.tgrelid
    join pg_catalog.pg_namespace n on n.oid = c.relnamespace and n.nspname = 'storage',
         lateral (select md5(concat_ws('|', c.relname, t.tgname, t.tgenabled::text, pg_catalog.pg_get_triggerdef(t.oid, true))) as m) m
   where fijo.v is not null and not t.tgisinternal
)
select r.parte, r.objeto, r.dato, r.huella
  from (
    select f.g, f.k, f.parte, f.objeto, f.dato, f.huella from filas f
    union all
    select 9, '1', '9 RESUMEN', 'LO QUE SE PONE A MANO', format('filas=%s', count(*)),
           encode(sha256(convert_to(coalesce(string_agg(f.objeto || '|' || f.dato || '|' || f.huella, E'\n' order by f.k collate "C", f.objeto collate "C"), ''), 'UTF8')), 'hex')
      from filas f where f.g = 5
    union all
    select 9, '2', '9 RESUMEN', 'HUELLA DE LOS MESES CERRADOS', format('periodos_cerrados=%s', count(*) filter (where f.k not like '% cierre')),
           encode(sha256(convert_to(coalesce(string_agg(f.objeto || '|' || f.dato || '|' || f.huella, E'\n' order by f.k collate "C"), ''), 'UTF8')), 'hex')
      from filas f where f.g = 1 and f.cerrado
    union all
    select 9, '3', '9 RESUMEN', 'HUELLA TOTAL', format('filas=%s', count(*)),
           encode(sha256(convert_to(coalesce(string_agg(f.parte || '|' || f.objeto || '|' || f.dato || '|' || f.huella, E'\n' order by f.g, f.k collate "C", f.objeto collate "C"), ''), 'UTF8')), 'hex')
      from filas f where f.g between 1 and 4
  ) r
 order by r.g, r.k collate "C", r.objeto collate "C"
 -- (el límite, muy por encima de lo que sale, es para que el editor no ponga el suyo de 100 filas)
 limit 100000;
