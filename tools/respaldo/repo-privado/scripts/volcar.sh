#!/usr/bin/env bash
# =====================================================================
# volcar.sh — saca la base a archivos .sql, todos de la MISMA foto.
# Lo llama sql/respaldo.sql desde dentro de su transacción, con el número
# de la foto en FOTO. No se corre a mano.
#
# Los tres primeros tienen la forma que Supabase documenta para restaurar
# en un proyecto nuevo (roles.sql, esquema.sql, datos.sql) y siguen lo que
# hace "supabase db dump". Los demás son ayudas:
#   gestionado.sql     tablas de auth/storage, para ensayar en un Postgres
#                      cualquiera (en Supabase ya vienen puestas)
#   personalizado.sql  las reglas (policies) y triggers sobre auth/storage
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
: "${FOTO:?}" "${SALIDA:?}"
cd "$SALIDA"
# pg_dump pone al principio una marca de seguridad al azar (\restrict). Aquí
# es siempre la misma, sacada de la contraseña: nadie de fuera la adivina y
# el archivo no cambia de una copia a otra si los datos no cambiaron.
MARCA="$(printf 'marca:%s' "$RESTIC_CLAVE" | sha256sum | cut -c1-40)"
COMUN=(--snapshot="$FOTO" --lock-wait-timeout=60000 --quote-all-identifiers)

fuera=(); for t in $TABLAS_FUERA; do fuera+=(--exclude-table="$t"); done

pg_dump "${COMUN[@]}" --restrict-key="$MARCA" --schema-only --exclude-schema="$ESQ_ESTRUCTURA" \
| sed -E \
  -e 's/^CREATE SCHEMA "/CREATE SCHEMA IF NOT EXISTS "/' \
  -e 's/^CREATE PUBLICATION "supabase_realtime/-- &/' \
  -e 's/^ALTER PUBLICATION "supabase_realtime(_[^"]*)?" OWNER/-- &/' \
  -e 's/^(CREATE|ALTER) EVENT TRIGGER /-- &/' \
  -e 's/^         WHEN TAG IN /-- &/' \
  -e 's/^   EXECUTE FUNCTION /-- &/' \
  -e 's/^ALTER .+ OWNER TO "supabase_admin";/-- &/' \
  -e 's/^ALTER DEFAULT PRIVILEGES FOR ROLE "supabase_admin"/-- &/' \
  -e 's/^COMMENT ON EXTENSION /-- &/' \
> esquema.sql

{ echo 'SET session_replication_role = replica;'
  pg_dump "${COMUN[@]}" --restrict-key="$MARCA" --data-only --exclude-schema="$ESQ_DATOS" "${fuera[@]}"
  echo 'RESET ALL;'; } > datos.sql

# Sin contraseñas: Supabase no deja leerlas y no harían falta.
{ pg_dumpall --restrict-key="$MARCA" --roles-only --no-role-passwords --no-comments --quote-all-identifiers \
  | sed -E \
    -e "s/^(CREATE|ALTER) ROLE \"($ROLES_RESERVADOS)\"/-- &/" \
    -e 's/ (NOSUPERUSER|NOREPLICATION)//g' \
    -e "s/^GRANT .* TO \"($ROLES_RESERVADOS)\"/-- &/" \
    -e 's/^GRANT .* GRANTED BY "supabase_admin"/-- &/'
  echo 'RESET ALL;'; } > roles.sql

pg_dump "${COMUN[@]}" --format=custom --schema-only --no-owner --no-privileges \
  --schema='auth|storage|supabase_functions' -f gestionado.tmp
pg_restore -l gestionado.tmp > lista.tmp
es='^[0-9]+; [0-9]+ [0-9]+ (POLICY|TRIGGER) '
grep -vE "$es" lista.tmp > lista-g.tmp || true
grep -E "$es" lista.tmp > lista-p.tmp || true
pg_restore --restrict-key="$MARCA" --no-owner --no-privileges -L lista-g.tmp -f gestionado.sql gestionado.tmp
if [ -s lista-p.tmp ]; then
  pg_restore --restrict-key="$MARCA" --no-owner --no-privileges -L lista-p.tmp -f personalizado.sql gestionado.tmp
else : > personalizado.sql; fi
rm -f ./*.tmp

# Qué tablas entraron de verdad en datos.sql (se saltan los renglones de
# datos: un texto guardado podría parecerse a un "COPY").
awk '
  dentro { if ($0 == "\\.") dentro = 0; next }
  /^COPY ".*FROM stdin;$/ {
    dentro = 1; s = substr($0, 6)
    if (match(s, /^"([^"]|"")+"\."([^"]|"")+"/)) print substr(s, 1, RLENGTH)
  }' datos.sql | LC_ALL=C sort > tablas.txt
[ -s tablas.txt ] || falla "el volcado no trae ninguna tabla"

# La cuenta de cada tabla: filas y una huella de su contenido. Se corre en
# la base de origen (misma foto) y en la restaurada: tienen que dar igual.
{ cat "$RAIZ/sql/conteos-cabeza.sql"
  while IFS= read -r t; do
    q="${t//\'/\'\'}"
    printf "select 'tabla', '%s', count(*)::text, coalesce(sum(hashtextextended(_fila_::text, 0)), 0)::text from only %s as _fila_;\n" "$q" "$t"
  done < tablas.txt; } > conteos.sql
