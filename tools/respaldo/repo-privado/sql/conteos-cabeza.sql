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
