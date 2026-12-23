-- Devuelve a cada archivo lo que decía su ficha. NO se tocan "version" ni el
-- resto de "metadata": son del archivo recién subido y Supabase lo encuentra
-- por ahí.
do $$
declare v_poner text; v_igual text;
begin
  select string_agg(format('%1$I = f.%1$I', attname), ', '), string_agg(format('o.%1$I is not distinct from f.%1$I', attname), ' and ')
    into v_poner, v_igual
    from pg_attribute where attrelid = 'storage.objects'::regclass and not attisdropped and attgenerated = ''
     and attname in ('owner', 'owner_id', 'user_metadata', 'created_at', 'updated_at', 'last_accessed_at');
  -- Si un archivo tuviera varias fichas (versiones), manda la última.
  execute format('create temp table una as select distinct on (bucket_id, name) * from ficha order by bucket_id, name%s',
    case when exists (select 1 from pg_attribute where attrelid = 'storage.objects'::regclass and attname = 'updated_at') then ', updated_at desc nulls last' else '' end);
  execute format('update storage.objects o set %s, metadata = case when o.metadata is null or f.metadata is null then coalesce(o.metadata, f.metadata)
                    else o.metadata || (select coalesce(jsonb_object_agg(key, value), ''{}'') from jsonb_each(f.metadata) where key in (''mimetype'', ''cacheControl'')) end
                    from una f where f.bucket_id = o.bucket_id and f.name = o.name', v_poner);
  execute format('create temp table bien as select count(*) as n from storage.objects o join una f using (bucket_id, name) where %s
                    and o.metadata ->> ''mimetype'' is not distinct from f.metadata ->> ''mimetype''', v_igual);
  if (select n from bien) <> (select count(*) from una) then raise exception 'fichas'; end if;
end $$;
select n from pg_temp.bien;
