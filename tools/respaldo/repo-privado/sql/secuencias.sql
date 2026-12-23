-- El próximo número de cada numeración (secuencia) propia: nombre, número, paso.
\pset format unaligned
\pset tuples_only on
\pset fieldsep '\t'
select format('select %L, (last_value::numeric + case when is_called then %s else 0 end)::text, %s from %I.%I;',
              format('%I.%I', n.nspname, c.relname), s.seqincrement, s.seqincrement, n.nspname, c.relname)
  from pg_sequence s join pg_class c on c.oid = s.seqrelid join pg_namespace n on n.oid = c.relnamespace
 where n.nspname !~ ('^(' || replace(:'esq_estructura', '*', '.*') || ')$') and not s.seqcycle
   and not exists (select 1 from pg_depend d where d.classid = 'pg_class'::regclass and d.objid = c.oid and d.deptype = 'e')
 order by 1 \gexec
