#!/usr/bin/env bash
# =====================================================================
# cargar-en-postgres.sh CARPETA — monta una copia de la base en un
# Postgres 17 CUALQUIERA y vacío (no Supabase) y compara tabla por tabla.
# Lo usa el ensayo semanal. La conexión (superusuario) va en PGHOST,
# PGPORT, PGUSER, PGPASSWORD y PGDATABASE.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
: "${TRABAJO:?se llama desde probar-restauracion.sh}" "${REGISTRO:?}"
cd "$1"
callado huellas sha256sum -c --quiet SHA256SUMS || falla "los archivos de la copia no son los que se guardaron"
[ "$(sql -Atc "select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public'")" = 0 ] \
  || falla "la base de ensayo no esta vacia"

# Lo que en Supabase ya viene puesto: roles, extensiones y la publicación.
{ while IFS= read -r r; do
    q="${r//\'/\'\'}"
    printf "select format('create role %%I', '%s') where to_regrole(quote_ident('%s')) is null \\gexec\n" "$q" "$q"
  done < roles-todos.txt
  while IFS=$'\t' read -r e s; do
    printf "select format('create schema if not exists %%I', '%s') where '%s' !~ '^pg_' \\gexec\n" "$s" "$s"
    printf "select format('create extension if not exists %%I with schema %%I cascade', '%s', '%s') where exists (select 1 from pg_available_extensions where name = '%s') \\gexec\n" "$e" "$s" "$e"
  done < extensiones.tsv
  echo "select 'create publication supabase_realtime' where not exists (select 1 from pg_publication where pubname = 'supabase_realtime') \\gexec"
} > "$TRABAJO/preparar.sql"
callado preparar sql -f "$TRABAJO/preparar.sql" || falla "no se pudo preparar la base de ensayo"

grep -v '^CREATE ROLE ' roles.sql > "$TRABAJO/roles.sql"   # ya creados arriba
grep -v '^CREATE EXTENSION ' esquema.sql > "$TRABAJO/esquema.sql"
callado cargar sql --single-transaction -f "$TRABAJO/roles.sql" -f gestionado.sql -f sustitutos.sql \
  -f "$TRABAJO/esquema.sql" -f personalizado.sql -f datos.sql \
  || falla "la copia NO se pudo restaurar"
callado vistas sql -f "$RAIZ/sql/llenar-vistas.sql" || falla "no se pudieron rellenar las vistas materializadas"
exec "$RAIZ/scripts/comparar.sh" "$1"
