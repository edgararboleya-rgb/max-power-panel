-- pg_dump trae las vistas materializadas vacías. En orden de creación, para que
-- la que lee de otra la encuentre llena.
select format('refresh materialized view %s', c.oid::regclass)
  from pg_class c where c.relkind = 'm' and not c.relispopulated order by c.oid \gexec
