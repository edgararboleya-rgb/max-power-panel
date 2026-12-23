-- Mismo formato en las dos bases, para que la huella sea comparable.
set timezone = 'UTC';
set datestyle = 'ISO, MDY';
set intervalstyle = 'postgres';
set bytea_output = 'hex';
set extra_float_digits = 1;
set search_path = '';
\pset format unaligned
\pset tuples_only on
\pset fieldsep '\t'
-- Piezas propias (no las de Supabase ni las de las extensiones).
with esq as (
  select oid, nspname from pg_namespace
   where nspname !~ ('^(' || replace(:'esq_estructura', '*', '.*') || ')$')
), propias as (
  select c.oid, c.relkind, c.relrowsecurity from pg_class c join esq on esq.oid = c.relnamespace
   where not exists (select 1 from pg_depend d where d.classid = 'pg_class'::regclass
                      and d.objid = c.oid and d.deptype = 'e')
)
select 'pieza', k, n::text, '' from (
  select 'vistas' as k, count(*) as n from propias where relkind in ('v', 'm')
  union all select 'tablas con RLS', count(*) from propias where relrowsecurity
  union all select 'indices', count(*) from propias where relkind in ('i', 'I')
  union all select 'policies', count(*) from pg_policy p join propias on propias.oid = p.polrelid
  union all select 'triggers', count(*) from pg_trigger t join propias on propias.oid = t.tgrelid where not t.tgisinternal
  union all select 'restricciones', count(*) from pg_constraint c join propias on propias.oid = c.conrelid
  union all select 'funciones', count(*) from pg_proc p join esq on esq.oid = p.pronamespace
   where not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass
                      and d.objid = p.oid and d.deptype = 'e')
) x order by k;

-- Quién puede qué en cada tabla, vista, secuencia, función y esquema propio.
-- No se cuentan el dueño ni los administradores: cambian de una base a otra.
with esq as (
  select oid, nspname, nspacl, nspowner from pg_namespace
   where nspname !~ ('^(' || replace(:'esq_estructura', '*', '.*') || ')$')
), rel as (
  select c.*, e.nspname, format('%I.%I', e.nspname, c.relname) as nombre from pg_class c join esq e on e.oid = c.relnamespace
   where c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and not exists (select 1 from pg_depend d where d.classid = 'pg_class'::regclass and d.objid = c.oid and d.deptype = 'e')
), fun as (
  select p.*, format('%I.%I(%s)', e.nspname, p.proname, pg_get_function_identity_arguments(p.oid)) as nombre
    from pg_proc p join esq e on e.oid = p.pronamespace
   where not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')
), acl as (
  select nombre, relowner as dueno, '' as col, a.* from rel, aclexplode(coalesce(relacl, acldefault(case relkind when 'S' then 's' else 'r' end::"char", relowner))) a
  union all select nombre, relowner, '(' || quote_ident(attname) || ')', a.* from rel join pg_attribute t on t.attrelid = rel.oid and not t.attisdropped, aclexplode(t.attacl) a
  union all select nombre, proowner, '', a.* from fun, aclexplode(coalesce(proacl, acldefault('f', proowner))) a
  union all select 'esquema ' || quote_ident(nspname), nspowner, '', a.* from esq, aclexplode(coalesce(nspacl, acldefault('n', nspowner))) a where nspname <> 'public'
), puede as (
  select nombre, col, case when grantee = 0 then 'todos' else pg_get_userbyid(grantee)::text end as quien,
         string_agg(privilege_type || case when is_grantable then '*' else '' end, ',' order by privilege_type) as que
    from acl where grantee <> dueno
   group by 1, 2, 3
)
select 'permisos', n.nombre, coalesce(string_agg(quien || col || '=' || que, ' ' order by quien, col)
         filter (where quien !~ '^(postgres|dashboard_user|supabase_.*)$'), 'nadie'), ''
  from (select nombre from rel union select nombre from fun union select 'esquema ' || quote_ident(nspname) from esq where nspname <> 'public') n
  left join puede using (nombre) group by n.nombre order by 2;

-- Por dentro: funciones (texto y ajustes), reglas y triggers. Las definiciones de
-- vistas y restricciones no: Postgres las reescribe al cargarlas sin que cambien.
with esq as (
  select oid, nspname from pg_namespace
   where nspname !~ ('^(' || replace(:'esq_estructura', '*', '.*') || ')$')
)
select 'funcion', format('%I.%I(%s)', e.nspname, p.proname, pg_get_function_identity_arguments(p.oid)),
       case when p.prosecdef then 'corre como su dueño' else 'corre como quien llama' end,
       md5(concat_ws('|', p.prosrc, p.proconfig::text, p.provolatile, p.proisstrict, p.proretset, p.proleakproof, l.lanname, pg_get_function_result(p.oid)))
  from pg_proc p join esq e on e.oid = p.pronamespace join pg_language l on l.oid = p.prolang
 where not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')
union all
select 'regla', format('%I.%I.%I', e.nspname, c.relname, p.polname),
       concat_ws(' ', p.polcmd, case when p.polpermissive then 'suma' else 'resta' end,
                 (select string_agg(q, ',' order by q) from (select case when r = 0 then 'todos' else pg_get_userbyid(r)::text end as q from unnest(p.polroles) r) y)), ''
  from pg_policy p join pg_class c on c.oid = p.polrelid join esq e on e.oid = c.relnamespace
union all
select 'trigger', format('%I.%I.%I', e.nspname, c.relname, t.tgname), t.tgenabled::text, t.tgtype::text
  from pg_trigger t join pg_class c on c.oid = t.tgrelid join esq e on e.oid = c.relnamespace where not t.tgisinternal
order by 1, 2;
