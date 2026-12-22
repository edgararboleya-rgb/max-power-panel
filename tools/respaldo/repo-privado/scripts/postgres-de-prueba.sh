#!/usr/bin/env bash
# postgres-de-prueba.sh — deja listo, en el equipo de GitHub, un Postgres 17
# vacío que solo escucha adentro y desaparece al terminar.
set -euo pipefail
sudo pg_ctlcluster 17 main start 2>/dev/null || true
puerto="$(pg_lsclusters -h | awk '$1 == 17 && $2 == "main" { print $3 }')"
clave="$(openssl rand -hex 24)"
echo "::add-mask::$clave"
# Por la entrada estándar: la clave no queda como argumento de un programa.
sudo -u postgres /usr/lib/postgresql/17/bin/psql -X -q -v ON_ERROR_STOP=1 -p "$puerto" >/dev/null <<SQL
alter role postgres password '$clave';
create database ensayo template template0 encoding 'UTF8';
SQL
{ echo "PGHOST=127.0.0.1"; echo "PGPORT=$puerto"; echo "PGUSER=postgres"
  echo "PGPASSWORD=$clave"; echo "PGDATABASE=ensayo"; } >> "$GITHUB_ENV"
echo "Postgres de prueba listo"
