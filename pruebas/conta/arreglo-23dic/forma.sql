    select md5(concat_ws(' # ',
      (select string_agg(a.attname || ' ' || format_type(a.atttypid, a.atttypmod) || ' ' || a.attnotnull::text || ' ' || (d.adbin is not null)::text, ', ' order by a.attnum)
         from pg_attribute a
         left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
        where a.attrelid = 'public.puente_en_banco'::regclass and a.attnum > 0 and not a.attisdropped),
      (select string_agg(co.conname || ' ' || co.contype::text || ' ' || co.convalidated::text || ' '
                         || coalesce((select fc.relname::text from pg_class fc where fc.oid = co.confrelid), '-'), ', ' order by co.conname)
         from pg_constraint co where co.conrelid = 'public.puente_en_banco'::regclass),
      (select string_agg(ic.relname || ' ' || i.indisunique::text || ' ' || i.indisvalid::text || ' ' || i.indnkeyatts::text || ' ' || (i.indpred is not null)::text || ' '
                         || (select string_agg(att.attname, ',' order by k.n)
                               from unnest(i.indkey::int2[]) with ordinality k(attnum, n)
                               join pg_attribute att on att.attrelid = i.indrelid and att.attnum = k.attnum), ', ' order by ic.relname)
         from pg_index i
         join pg_class ic on ic.oid = i.indexrelid
        where i.indrelid = 'public.puente_en_banco'::regclass),
      (select string_agg(t.tgname || ' ' || t.tgtype::text || ' ' || t.tgenabled::text || ' ' || (select p.proname::text from pg_proc p where p.oid = t.tgfoid), ', '
                         order by t.tgname)
         from pg_trigger t where t.tgrelid = 'public.puente_en_banco'::regclass and not t.tgisinternal),
      (select string_agg(po.polname || ' ' || po.polcmd::text || ' ' || po.polpermissive::text || ' '
                         || array_to_string(array(select r.rolname::text from pg_roles r where r.oid = any (po.polroles) order by 1), ',') || ' '
                         || (position('es_dueno()' in pg_get_expr(po.polqual, po.polrelid)) > 0)::text || ' ' || (po.polwithcheck is null)::text, ', '
                         order by po.polname)
         from pg_policy po where po.polrelid = 'public.puente_en_banco'::regclass),
      (select c.relrowsecurity::text || ' ' || c.relforcerowsecurity::text || ' ' || c.relkind::text
         from pg_class c where c.oid = 'public.puente_en_banco'::regclass),
      (select string_agg(r.rol || ':' || p.priv || '=' || has_table_privilege(r.rol, 'public.puente_en_banco', p.priv)::text, ',' order by r.rol, p.priv)
         from unnest(array['anon', 'authenticated', 'service_role']) r(rol)
        cross join unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER']) p(priv)),
      md5(coalesce(obj_description('public.puente_en_banco'::regclass, 'pg_class'), '')),
      (select string_agg(ic.relname || ' ' || i.indisvalid::text || ' ' || am.amname || ' ' || i.indnkeyatts::text || ' '
                         || (select o.opcname::text from pg_opclass o where o.oid = i.indclass[0]) || ' '
                         || (position('recibos_sin_foto' in coalesce(pg_get_expr(i.indexprs, i.indrelid), '')) > 0)::text || ' '
                         || (position('recibos_sin_foto' in coalesce(pg_get_expr(i.indpred, i.indrelid), '')) > 0)::text, ', ')
         from pg_index i
         join pg_class ic on ic.oid = i.indexrelid
         join pg_am am on am.oid = ic.relam
        where i.indrelid = 'public.asientos'::regclass and ic.relname = 'asientos_recibos_sin_foto_idx')))
