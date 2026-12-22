-- =====================================================================
-- respaldo.sql — una sola transacción de solo lectura que toma la "foto",
-- saca el volcado con ella y cuenta las filas dentro de la misma foto.
-- Así la cuenta y el volcado coinciden exactos aunque la app esté en uso.
-- =====================================================================
set statement_timeout = 0;
set idle_in_transaction_session_timeout = 0;
begin transaction isolation level repeatable read, read only;
-- Si a este usuario una regla le escondiera filas, que falle en vez de callar.
set local row_security = off;
select pg_export_snapshot() as foto \gset
\setenv FOTO :foto
\! bash "$RAIZ/scripts/volcar.sh"
\if :SHELL_ERROR
  \warn 'psql: error: fallo el volcado'
  do $$ begin raise exception 'volcado'; end $$;
\endif

\pset format unaligned
\pset tuples_only on
\pset fieldsep '\t'

-- Tablas de la base que NO entraron en el volcado: tiene que salir vacío.
\o faltan.txt
select format('"%s"."%s"', replace(n.nspname, '"', '""'), replace(c.relname, '"', '""'))
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
 where c.relkind = 'r'
   and n.nspname !~ ('^(' || replace(:'esq_datos', '*', '.*') || ')$')
   and n.nspname || '.' || c.relname <> all (string_to_array(:'tablas_fuera', ' '))
   and not exists (select 1 from pg_depend d where d.classid = 'pg_class'::regclass
                    and d.objid = c.oid and d.deptype = 'e')
 order by 1;

\o extensiones.tsv
select e.extname, n.nspname from pg_extension e join pg_namespace n on n.oid = e.extnamespace order by 1;

\o roles-todos.txt
select rolname from pg_roles where rolname !~ '^pg_' order by 1;

-- Tablas de extensiones que un Postgres cualquiera no tiene (cron, net,
-- vault): solo el cascarón vacío, para que las vistas que las nombran se
-- puedan crear en el ensayo semanal.
\o sustitutos.sql
select format('create schema if not exists %I;', nspname) from pg_namespace where nspname in ('cron', 'net', 'vault');
select format('create table if not exists %I.%I (%s);', n.nspname, c.relname,
         string_agg(format('%I %s', a.attname,
           case when tn.nspname = 'pg_catalog' then format_type(a.atttypid, a.atttypmod) else 'text' end), ', ' order by a.attnum))
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  join pg_attribute a on a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped
  join pg_type t on t.oid = a.atttypid join pg_namespace tn on tn.oid = t.typnamespace
 where n.nspname in ('cron', 'net', 'vault') and c.relkind in ('r', 'v')
 group by n.nspname, c.relname;

-- Los trabajos programados, listos para volver a crearlos a mano.
\o cron.sql
select '-- Trabajos programados. NO se cargan solos: en un proyecto de prueba llamarian a las funciones de verdad.';
select to_regclass('cron.job') is not null as hay_cron, to_regclass('vault.secrets') is not null as hay_vault \gset
\if :hay_cron
  select format('%sselect cron.schedule(%s%L, %L);', case when active then '' else '-- (apagado) ' end,
                case when jobname is null then '' else format('%L, ', jobname) end, schedule, command)
    from cron.job order by jobid;
\endif

-- Del Vault solo los NOMBRES: los valores hay que volver a ponerlos.
\o vault-nombres.txt
\if :hay_vault
  select coalesce(name, '(sin nombre) ' || id::text) from vault.secrets order by 1;
\endif

\o conteos.tsv
\i conteos.sql
\o
commit;
