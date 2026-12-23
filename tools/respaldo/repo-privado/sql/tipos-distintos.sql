-- Archivos que al subir quedaron con otro tipo (por ejemplo, una foto que el
-- navegador bajaría en vez de enseñar). Usa la tabla "ficha" de la copia.
select distinct f.metadata ->> 'mimetype', f.bucket_id || '/' || f.name
  from storage.objects o join pg_temp.ficha f on f.bucket_id = o.bucket_id and f.name = o.name
 where f.metadata ->> 'mimetype' ~ '^[A-Za-z0-9.+-]+/[A-Za-z0-9.+-]+(; ?[A-Za-z0-9=.+-]+)?$'
   and f.name !~ '[[:cntrl:]]'
   and o.metadata ->> 'mimetype' is distinct from f.metadata ->> 'mimetype'
 order by 1, 2;
