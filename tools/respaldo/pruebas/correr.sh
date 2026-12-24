#!/usr/bin/env bash
# =====================================================================
# correr.sh — prueba de punta a punta, toda local, con datos inventados.
#   PG_BIN=<carpeta con pg_dump y psql 17>  HERR=<carpeta con restic,
#   rclone, minio y mc>  ./correr.sh
# Usa el Postgres 17 del banco (puerto 5433) y crea solo bases y roles que
# empiezan con "resp_" (o lo que diga PREFIJO), que borra al terminar. MinIO hace de Storage de
# Supabase y de Backblaze (con versiones y cerrojo de verdad).
# Al final corre ataques.sh (sin Postgres, con las fechas simuladas).
# =====================================================================
set -u   # sin pipefail: aquí se busca texto en programas que deben fallar
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$AQUI/../repo-privado"; S="$REPO/scripts"
: "${PG_BIN:?}" "${HERR:?}"
export PATH="$PG_BIN:$HERR:$PATH" LC_ALL=C.UTF-8
unset HTTP_PROXY http_proxy; export NO_PROXY=127.0.0.1 no_proxy=127.0.0.1
W="$(mktemp -d "${PRUEBA_TMP:-/tmp}/resp-prueba.XXXXXX")"
mkdir -p "$W/reg" "$W/tmp"; export RUNNER_TEMP="$W/tmp"
PRE="${PREFIJO:-resp_}"   # para correr dos a la vez
P=${PUERTO:-19310}; PM=$P; PB=$((P + 1)); PA=$((P + 2))
bien=0; mal=0; procesos=()
si()  { if [ "$1" -eq 0 ]; then bien=$((bien + 1)); echo "  bien  $2"; else mal=$((mal + 1)); echo "  MAL   $2"; fi; }
su_sql() { runuser -u postgres -- psql -X -q -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 "$@"; }
limpiar() {
  for p in "${procesos[@]}"; do kill "$p" 2>/dev/null; done
  for b in ${PRE}origen ${PRE}ensayo ${PRE}destino; do su_sql -c "drop database if exists $b" ; done
  su_sql -c "do \$\$ begin if to_regrole('${PRE}admin') is not null then revoke set on parameter session_replication_role from ${PRE}admin; end if; end \$\$"
  for r in ${PRE}lector ${PRE}sinbypass ${PRE}vendedor ${PRE}vendedor_x ${PRE}ensayador ${PRE}admin; do su_sql -c "drop role if exists $r"; done
  [ "${GUARDAR:-no}" = si ] || rm -rf "$W"
} 2>/dev/null
trap limpiar EXIT
corre() { # corre NOMBRE programa... -> deja RC y el registro
  local n="$1"; shift; "$@" >"$W/reg/$n.log" 2>&1; RC=$?; }
con_sql() { sed "s/resp_/$PRE/g" "$AQUI/$1"; }
avisos() { sed -n "s#^/$1##p" "$W/avisos.txt" | paste -sd, ; }

# --- secretos inventados, todos con la misma marca para buscarlos después ---
X=SECRETOFALSO
export BD_SERVIDOR=127.0.0.1 BD_PUERTO=5433 BD_NOMBRE=${PRE}origen BD_SSLMODE=disable BD_USUARIO=${PRE}lector
export S3_PUNTO="http://127.0.0.1:$PM" S3_REGION=us-east-1 S3_LLAVE_ID="origen$X" S3_LLAVE_SECRETA="s3clave$X"
export B2_PUNTO="http://127.0.0.1:$PM" B2_REGION=us-east-1 B2_BUCKET=copias B2_LLAVE_ID="b2id$X" B2_LLAVE_SECRETA="b2clave$X"
export RESTIC_CLAVE="restic$X" ROLES_OMITIR="editor_sql|${PRE}(admin|ensayador|lector|sinbypass)" B2_API="http://127.0.0.1:$PB"
export RESTIC_REPOSITORY="s3:$B2_PUNTO/$B2_BUCKET"
avi() { export AVISO_URL="http://127.0.0.1:$PA/$1$X"; }

echo "== montaje"
limpiar_previo() { GUARDAR=si limpiar; }; limpiar_previo; procesos=()
# El servidor es compartido: los roles que ya estaban son de otras pruebas y no cuentan.
otros="$(su_sql -Atc "select string_agg(regexp_replace(rolname, '([^A-Za-z0-9_])', '[\\1]', 'g'), '|') from pg_roles where rolname !~ '^pg_'")"
export ROLES_OMITIR="$ROLES_OMITIR|$otros"
MINIO_ROOT_USER=raiz MINIO_ROOT_PASSWORD=raizraiz minio server "$W/minio" --address "127.0.0.1:$PM" --quiet >"$W/minio.log" 2>&1 & procesos+=($!)
python3 "$AQUI/b2-falso.py" "$PB" "$W/maestra.txt" 2>"$W/b2.log" & procesos+=($!)
: > "$W/avisos.txt"; python3 "$AQUI/avisos-falso.py" "$PA" "$W/avisos.txt" & procesos+=($!)
sleep 4
export MC_CONFIG_DIR="$W/mc"
{ mc alias set m "http://127.0.0.1:$PM" raiz raizraiz
  mc mb m/planos m/recibos m/vacio
  mc mb --with-lock m/copias && mc retention set --default COMPLIANCE 30d m/copias
  for u in "$S3_LLAVE_ID $S3_LLAVE_SECRETA" "$B2_LLAVE_ID $B2_LLAVE_SECRETA" "destino$X destinoclave$X"; do mc admin user add m "${u% *}" "${u#* }"; done
  # La llave de B2 sin "deleteFiles": puede esconder (borrar por nombre), no borrar una versión.
  echo '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["s3:ListBucket","s3:ListBucketVersions","s3:GetBucketLocation","s3:GetObject","s3:GetObjectVersion","s3:PutObject","s3:DeleteObject"],"Resource":["arn:aws:s3:::copias","arn:aws:s3:::copias/*"]}]}' > "$W/b2.json"
  echo '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["s3:*"],"Resource":["arn:aws:s3:::planos*","arn:aws:s3:::recibos*","arn:aws:s3:::vacio*"]}]}' > "$W/s3.json"
  mc admin policy create m b2 "$W/b2.json"; mc admin policy create m s3 "$W/s3.json"
  mc admin policy attach m b2 --user "$B2_LLAVE_ID"; mc admin policy attach m s3 --user "$S3_LLAVE_ID"
  # Como lo deja crear-bucket-b2.sh: un archivo de prueba, subido y escondido con la llave del respaldo.
  mc alias set b "http://127.0.0.1:$PM" "$B2_LLAVE_ID" "$B2_LLAVE_SECRETA"; printf prueba | mc pipe b/copias/prueba-de-borrado.txt && mc rm b/copias/prueba-de-borrado.txt
} >"$W/mc.log" 2>&1; si $? "MinIO con versiones y cerrojo COMPLIANCE de 30 dias"
mkdir -p "$W/fuente/planos/obra ñ [1]/a" "$W/fuente/recibos"
for i in $(seq 1 60); do head -c $((RANDOM * 9 + 1)) /dev/urandom > "$W/fuente/planos/obra ñ [1]/a/plano \$$i*.pdf"; done
for i in $(seq 1 40); do head -c $((RANDOM + 1)) /dev/urandom > "$W/fuente/recibos/r'$i\".jpg"; done
: > "$W/fuente/recibos/.emptyFolderPlaceholder"
mkdir "$W/fuente/recibos/raros"   # se llaman como las notas del respaldo, y uno lleva tabulador
for n in SHA256SUMS resumen.json huellas.z $'con\ttab.txt'; do echo "no soy tu nota" > "$W/fuente/recibos/raros/$n"; done
mc cp -r "$W/fuente/" m/ >"$W/mc2.log" 2>&1; si $? "105 archivos inventados, con nombres raros"

su_sql >"$W/roles.log" 2>&1 <<SQL
create role ${PRE}admin login createrole createdb bypassrls password 'admin$X';
grant pg_read_all_data to ${PRE}admin with admin option;
grant set on parameter session_replication_role to ${PRE}admin;
create role ${PRE}vendedor; alter role ${PRE}vendedor set statement_timeout = '9s';
create role ${PRE}ensayador login superuser password 'ensayo$X';
create database ${PRE}origen; create database ${PRE}ensayo template template0; create database ${PRE}destino template template0;
SQL
si $? "roles: el dueño NO es superusuario, como el 'postgres' de Supabase"
{ con_sql gestionado-supabase.sql; con_sql origen.sql; } | su_sql -d "${PRE}origen" >"$W/origen.log" 2>&1; si $? "base inventada"

echo "== usuario de solo lectura"
sed "s/respaldo/${PRE}lector/g; s/${PRE}lector\.clave/respaldo.clave/g" "$REPO/sql/rol-respaldo.sql" > "$W/rol.sql"
adm() { PGPASSWORD="admin$X" psql -X -q -At -h 127.0.0.1 -p 5433 -U "${PRE}admin" "$@"; }
BD_CLAVE="$(adm -d "${PRE}origen" -f "$W/rol.sql" 2>"$W/rol.log")"; export BD_CLAVE
[ ${#BD_CLAVE} -eq 64 ]; si $? "lo crea un usuario que no es superusuario; la clave sale una vez (64 letras)"
lee() { PGPASSWORD="$BD_CLAVE" psql -X -q -At -h 127.0.0.1 -p 5433 -U "${PRE}lector" -d "${PRE}origen" "$@" 2>&1; }
[ "$(lee -c 'select count(*) from gastos')" = 120000 ]; si $? "lee todas las filas de una tabla con RLS forzado"
[ "$(lee -c 'select count(*) from auth.users')" = 25 ]; si $? "lee auth.users"
lee -c "set default_transaction_read_only = off" -c "insert into vacia values (1)" | grep -q 'permission denied'; si $? "no puede escribir ni quitando el modo de solo lectura"
lee -c "set default_transaction_read_only = off" -c "update storage.buckets set name = 'x'" | grep -q 'permission denied'; si $? "no puede cambiar storage"
lee -c "set default_transaction_read_only = off" -c "create table public.t (i int)" | grep -q 'permission denied'; si $? "no puede crear tablas"
lee -c "select escribe_a_escondidas()" | grep -q 'read-only'; si $? "una funcion que escribe, abierta a todos: el modo de solo lectura la frena"
lee -c "set default_transaction_read_only = off" -c "begin; select escribe_a_escondidas(); rollback" | grep -qx 1; si $? "LIMITE conocido: quitando ese modo, una funcion SECURITY DEFINER abierta a PUBLIC si escribiria"

( PGPASSWORD="$BD_CLAVE" psql -X -q -At -h 127.0.0.1 -p 5433 -U "${PRE}lector" -d "${PRE}origen" -c "select pg_sleep(20)" >"$W/vieja.txt" 2>&1; echo "salio $?" >> "$W/vieja.txt" ) & vieja=$!
sleep 1; CLAVE_VIEJA="$BD_CLAVE"; BD_CLAVE="$(adm -d "${PRE}origen" -f "$W/rol.sql" 2>>"$W/rol.log")"; sleep 1
grep -q 'salio 2' "$W/vieja.txt" && [ "$BD_CLAVE" != "$CLAVE_VIEJA" ] && [ ${#BD_CLAVE} -eq 64 ] && [ "$(lee -c 'select count(*) from notas')" = 3 ]; si $? "clave robada: al correr el SQL otra vez se corta al que estaba dentro y sale clave nueva"
wait "$vieja" 2>/dev/null
[ "$(su_sql -At -c "select count(*) from pg_auth_members where roleid = '${PRE}lector'::regrole and (inherit_option or set_option)")" = 0 ]; si $? "y el que lo corre no se queda con permisos de mas"

echo "== respaldo de la base"
avi base; corre base-sin-almacen "$S/respaldar-base.sh"
[ $RC -ne 0 ] && grep -q 'no hay almacen' "$W/reg/base-sin-almacen.log"; si $? "sin almacen: falla y no crea uno nuevo callado"
[ "$(avisos "base$X")" = "/start,/fail" ]; si $? "aviso /start y /fail"
: > "$W/avisos.txt"
CREAR_ALMACEN=si corre base-1 "$S/respaldar-base.sh"; si $RC "primera copia"
[ "$(avisos "base$X")" = "/start," ]; si $? "aviso /start y bien"
peso() { mc du --json m/copias | tail -1 | grep -o '"size":[0-9]*' | cut -d: -f2; }
p1=$(peso); corre base-2 "$S/respaldar-base.sh"; si $RC "segunda copia"; p2=$(peso)
echo "        subido: la primera $((p1 / 1024)) KB, la segunda $(((p2 - p1) / 1024)) KB"
[ "$p1" -gt 1000000 ] && [ "$p2" -gt "$p1" ] && [ $(((p2 - p1) * 20)) -lt "$p1" ]; si $? "la segunda sube menos del 5 %"
( while :; do su_sql -d "${PRE}origen" -c "alter table gastos disable trigger no_correr; insert into gastos (obra, nota, monto) select 1, 'v', 1 from generate_series(1, 50); insert into notas select max(id) + 1, 'viva' from notas; alter table gastos enable trigger no_correr" >/dev/null 2>&1; done ) & vivo=$!
corre base-viva "$S/respaldar-base.sh"; si $RC "copia mientras la app escribe sin parar"
kill $vivo; wait $vivo 2>/dev/null
ensayo() { env PGHOST=127.0.0.1 PGPORT=5433 PGUSER="${PRE}ensayador" PGPASSWORD="ensayo$X" PGDATABASE="${PRE}ensayo" "$@"; }
vaciar() { su_sql -c "drop database if exists ${PRE}ensayo" -c "create database ${PRE}ensayo template template0"; }

echo "== respaldo de los archivos"
avi archivos; PRIMERA_VEZ=si corre archivos-1 "$S/respaldar-archivos.sh"; si $RC "primera copia de Storage, marcando 'primera vez'"
grep -q '105 archivos' "$W/reg/archivos-1.log"; si $? "cuenta los 105"
p1=$(peso); corre archivos-2 "$S/respaldar-archivos.sh"; si $RC "segunda copia"; p2=$(peso)
echo "        la segunda subio $(((p2 - p1) / 1024)) KB"; [ $((p2 - p1)) -lt 60000 ]; si $? "la segunda no sube casi nada"
avi arch-mal; S3_LLAVE_SECRETA="otra$X" corre archivos-mal "$S/respaldar-archivos.sh"
[ $RC -ne 0 ] && [ "$(avisos "arch-mal$X")" = "/start,/fail" ]; si $? "con la llave de Storage mala: falla y avisa"

echo "== ensayo semanal de restauracion"
avi prueba; corre prueba-1 ensayo "$S/probar-restauracion.sh"; si $RC "restaura la copia tomada con la app escribiendo y todo cuadra"
[ "$(avisos "prueba$X")" = "/start," ]; si $? "aviso /start y bien"
grep -q 'muestra: 40 iguales' "$W/reg/prueba-1.log"; si $? "40 archivos iguales byte a byte a Storage"
[ "$(su_sql -At -d "${PRE}ensayo" -c "select nextval('folio')")" = 102 ]; si $? "la secuencia sigue donde iba"
[ "$(su_sql -At -d "${PRE}ensayo" -c "select n from mv")" = 3000 ]; si $? "la vista materializada vuelve llena"
[ "$(su_sql -At -d "${PRE}ensayo" -c "select count(*) from pg_policy")" = 3 ]; si $? "las 3 reglas volvieron, tambien la de storage"
[ "$(su_sql -At -d "${PRE}ensayo" -c "select count(*) from vault.secrets")" = 0 ]; si $? "los valores del Vault no viajan"
# Copias estropeadas: se saca una copia, se cambia, y tiene que fallar.
estropear() { # NOMBRE  orden-sed  archivo
  local d="$W/est-$1"; rm -rf "$d"; mkdir -p "$d"
  RESTIC_PASSWORD="$RESTIC_CLAVE" AWS_ACCESS_KEY_ID="$B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="$B2_LLAVE_SECRETA" restic restore latest --tag base --target "$d" >/dev/null 2>&1
  local c; c="$(dirname "$(find "$d" -name SHA256SUMS)")"
  sed -i "$2" "$c/$3"; [ "${4:-}" = sinfirmar ] || (cd "$c" && rm SHA256SUMS && sha256sum -- * > SHA256SUMS)
  vaciar; mkdir -p "$W/t/$1/registro"
  corre "estropeada-$1" ensayo env TRABAJO="$W/t/$1" REGISTRO="$W/t/$1/registro" "$S/cargar-en-postgres.sh" "$c"
}
estropear buena 's/^NADA//' datos.sql; si $RC "control: la copia sin tocar pasa"
estropear fila '/^2999\t/d' datos.sql; [ $RC -ne 0 ] && grep -q 'obras' "$W/reg/estropeada-fila.log"; si $? "falta UNA fila: falla y dice la tabla"
estropear monto 's/\t1200.00$/\t1200.01/' datos.sql; [ $RC -ne 0 ] && grep -q 'cambio el contenido' "$W/reg/estropeada-monto.log"; si $? "un monto cambiado con las mismas filas: falla"
estropear regla '/^CREATE POLICY .*obras/d' esquema.sql; [ $RC -ne 0 ] && grep -q 'policies' "$W/reg/estropeada-regla.log"; si $? "falta una regla de seguridad: falla"
estropear firma '/^2999\t/d' datos.sql sinfirmar; [ $RC -ne 0 ] && grep -q 'no son los que se guardaron' "$W/reg/estropeada-firma.log"; si $? "archivo cambiado sin rehacer huellas: falla"
estropear numeros '/setval/d' datos.sql; [ $RC -ne 0 ] && grep -q 'numeracion public.folio' "$W/reg/estropeada-numeros.log"; si $? "las numeraciones vuelven a empezar: falla"
estropear permisos '/^\(GRANT\|REVOKE\)/d' esquema.sql; [ $RC -ne 0 ] && grep -q 'permisos public.obras' "$W/reg/estropeada-permisos.log"; si $? "faltan los permisos: falla"
estropear abierta '$a GRANT SELECT ON "public"."solo_dueno" TO "anon";' esquema.sql; [ $RC -ne 0 ] && grep -q 'permisos public.solo_dueno: en la copia nadie, restaurado anon=SELECT' "$W/reg/estropeada-abierta.log"; si $? "una tabla cerrada que vuelve abierta: falla y dice a quien"
estropear funcion 's/select secreto from public.solo_dueno/select 1::text/' esquema.sql; [ $RC -ne 0 ] && grep -q 'funcion public.secreta' "$W/reg/estropeada-funcion.log"; si $? "una funcion cambiada por dentro: falla"
# El ensayo entero, con una tabla estropeada dentro del propio almacén.
(cd "$W/est-fila" && RESTIC_PASSWORD="$RESTIC_CLAVE" AWS_ACCESS_KEY_ID="$B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="$B2_LLAVE_SECRETA" restic backup --host respaldo --tag base "$(dirname "$(find "$W/est-fila" -name SHA256SUMS)")" >/dev/null 2>&1)
vaciar; avi prueba-mal; corre prueba-mal ensayo "$S/probar-restauracion.sh"
[ $RC -ne 0 ] && [ "$(avisos "prueba-mal$X")" = "/start,/fail" ]; si $? "ensayo semanal con una fila de menos: falla y avisa"
avi base; corre base-3 "$S/respaldar-base.sh"; si $RC "la siguiente copia vuelve a ser buena"
# Un archivo que cambia en Storage sin que cambie su fecha no se puede fingir; sí uno posterior.
head -c 5000 /dev/urandom > "$W/nuevo"; sleep 1; mc cp "$W/nuevo" "m/recibos/r'1\".jpg" >/dev/null 2>&1
vaciar; avi prueba-3; MUESTRA=1000 corre prueba-3 ensayo "$S/probar-restauracion.sh"; si $RC "un archivo cambiado despues de la copia no da falsa alarma"
grep -q '103 iguales byte a byte a Storage, 1 ' "$W/reg/prueba-3.log"; si $? "103 iguales y 1 aparte"
grep -q ' 1 archivo(s) con caracteres invisibles' "$W/reg/prueba-3.log"; si $? "el del tabulador se cuenta como lo que es, no como cambiado"

mkdir "$W/chico" && mount -t tmpfs -o size=90m tmpfs "$W/chico"
avi disco; RUNNER_TEMP="$W/chico" corre archivos-disco "$S/respaldar-archivos.sh"; umount "$W/chico"
[ $RC -ne 0 ] && grep -q 'no cabe en el disco.*quedan libres' "$W/reg/archivos-disco.log" && [ "$(avisos "disco$X")" = "/start,/fail" ]; si $? "si no caben en el disco, lo dice antes de bajar nada"
printf 'ERROR : carpeta/secreta.pdf: write: no space left on device\n' > "$W/lleno.txt"
corre lleno bash -c "source '$S/comun.sh'; mostrar_error '$W/lleno.txt'"; grep -q 'se lleno el disco' "$W/reg/lleno.log" && ! grep -q secreta "$W/reg/lleno.log"; si $? "y si se llena a media bajada, tambien, sin enseñar nombres"

echo "== un trabajo que muere de golpe deja su candado"
mkdir "$W/falso"; REAL="$(command -v restic)"
almacen() { RESTIC_PASSWORD="$RESTIC_CLAVE" AWS_ACCESS_KEY_ID="$B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="$B2_LLAVE_SECRETA" "$@"; }
cuantos() { almacen restic list locks --no-lock 2>/dev/null | wc -l; }
morir() { # un "restic check" en OTRO equipo, muy lento; deja su numero en LENTO
  (exec env RESTIC_PASSWORD="$RESTIC_CLAVE" AWS_ACCESS_KEY_ID="$B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="$B2_LLAVE_SECRETA" \
    unshare --uts bash -c 'hostname otro-equipo; exec "$@"' x "$REAL" check --read-data --limit-download 20) >/dev/null 2>&1 & LENTO=$!
  for _ in $(seq 40); do [ "$(cuantos)" -eq 0 ] || break; sleep 0.5; done; }
morir; kill -9 "$LENTO"; wait "$LENTO" 2>/dev/null
almacen restic unlock >/dev/null 2>&1; [ "$(cuantos)" = 1 ]; si $? "queda un candado que 'restic unlock' no quita (es de otro equipo y reciente)"
export CANDADO_ESPERA=5 CANDADO_PAUSA=1
avi cand; corre candado-base "$S/respaldar-base.sh"; [ $RC -eq 0 ] && grep -q 'murio: quitado' "$W/reg/candado-base.log" && [ "$(cuantos)" = 0 ]; si $? "el respaldo siguiente lo nota, lo quita solo y termina bien"
# El otro termina cuando este ya lo vio y lo espera (se mira su registro: en un equipo cargado, un tiempo fijo no vale).
morir; : > "$W/reg/candado-vivo.log"; ( for _ in $(seq 900); do ! grep -qs 'dejo puesto' "$W/reg/candado-vivo.log" || break; sleep 0.2; done; sleep 1; kill "$LENTO" ) &
CANDADO_ESPERA=60 corre candado-vivo "$S/respaldar-base.sh"; [ $RC -eq 0 ] && grep -q 'dejo puesto' "$W/reg/candado-vivo.log" && ! grep -q 'quitado' "$W/reg/candado-vivo.log"; si $? "si el otro estaba vivo y termina, se le espera y no se le quita nada"
wait "$LENTO" 2>/dev/null
# Un restic vivo cambia su candado por otro cada 5 minutos. Se imita la lista.
cat > "$W/falso/restic" <<FIN
#!/usr/bin/env bash
if [ "\$1 \$2" = "list locks" ]; then echo x >> "$W/veces"; [ "\$(wc -l < "$W/veces")" -gt 2 ] && echo bbbb || echo aaaa; exit; fi
if [ "\$1 \$2" = "cat lock" ]; then echo '{"exclusive":true}'; exit; fi
[ "\$1 \$2" != "unlock --remove-all" ] || echo QUITO-TODO >> "$W/veces"
exec "$REAL" "\$@"
FIN
chmod +x "$W/falso/restic"
PATH="$W/falso:$PATH" corre candado-renovado "$S/respaldar-base.sh"; [ $RC -eq 0 ] && ! grep -q QUITO "$W/veces"; si $? "un candado que se renueva es de alguien vivo: no se quita"
unset CANDADO_ESPERA CANDADO_PAUSA

echo "== si el usuario no pudiera ver todo"
su_sql -c "create role ${PRE}sinbypass login password 'sinby$X'; grant pg_read_all_data to ${PRE}sinbypass"
avi sinby; BD_USUARIO=${PRE}sinbypass BD_CLAVE="sinby$X" corre base-sinby "$S/respaldar-base.sh"; [ $RC -ne 0 ] && grep -qi 'row-level security' "$W/reg/base-sinby.log"; si $? "sin permiso para saltar RLS: falla, no guarda una copia a medias"
avi clave; BD_CLAVE="mala$X" corre base-clave "$S/respaldar-base.sh"; [ $RC -ne 0 ] && [ "$(avisos "clave$X")" = "/start,/fail" ]; si $? "clave de la base mala: falla y avisa"
avi rest; RESTIC_CLAVE="mala$X" corre base-restic "$S/respaldar-base.sh"; [ $RC -ne 0 ] && grep -q 'RESTIC_CLAVE' "$W/reg/base-restic.log"; si $? "contraseña de restic mala: falla y lo dice"
B2_BUCKET='' corre base-falta env -u RESTIC_REPOSITORY "$S/respaldar-base.sh"; [ $RC -ne 0 ] && grep -q 'faltan estos secretos.*B2_BUCKET' "$W/reg/base-falta.log"; si $? "falta un secreto: lo nombra"

echo "== el bucket y la llave de Backblaze (simulador oficial de b2sdk)"
corre crear-bucket bash -c "'$S/crear-bucket-b2.sh' < '$W/maestra.txt'"; si $RC "crea bucket y llave, y comprueba que no puede borrar"
grep -q 'ni la llave del respaldo ni la maestra' "$W/reg/crear-bucket.log"; si $? "ni la maestra borra lo recien subido"
v() { sed -n "s/^  $1 *//p" "$W/reg/crear-bucket.log"; }
avi llave; B2_BUCKET="$(v B2_BUCKET)" B2_LLAVE_ID="$(v B2_LLAVE_ID)" B2_LLAVE_SECRETA="$(v B2_LLAVE_SECRETA)" corre llave-buena "$S/revisar-llave-b2.sh"; si $RC "la llave nueva pasa la revision semanal"
B2_BUCKET="$(v B2_BUCKET)" B2_LLAVE_ID="$(sed -n 1p "$W/maestra.txt")" B2_LLAVE_SECRETA="$(sed -n 2p "$W/maestra.txt")" corre llave-mala "$S/revisar-llave-b2.sh"
[ $RC -ne 0 ] && grep -q 'deleteFiles' "$W/reg/llave-mala.log"; si $? "una llave que puede borrar: la revision falla"

sed -n 's/.*regla de \([0-9]*\) dias.*/\1/p' "$W/reg/crear-bucket.log" | grep -qx 400; si $? "lo escondido se guarda 400 dias"
regla() { # cambia la regla del bucket en el simulador
  curl -s -H "Authorization: x" -d "{\"dias\": $1}" "$B2_API/b2_cambiar_regla" >/dev/null; }
rev() { B2_BUCKET="$(v B2_BUCKET)" B2_LLAVE_ID="$(v B2_LLAVE_ID)" B2_LLAVE_SECRETA="$(v B2_LLAVE_SECRETA)" corre "$1" "$S/revisar-llave-b2.sh"; }
regla 45; rev regla-corta; [ $RC -ne 0 ] && grep -q '400 dias' "$W/reg/regla-corta.log" && grep -q 'no guarda lo escondido 400 dias' "$AQUI/../RESTAURAR.md"; si $? "si alguien acorta la regla del bucket, la revision semanal falla"
regla 400; rev regla-bien; si $RC "y con la regla en su sitio, pasa"

echo "== limpieza"
# MinIO hace de almacén y el simulador de B2 contesta por la llave: se cruzan aquí.
LK=(env "B2_BUCKET=$(v B2_BUCKET)" "B2_LLAVE_ID=$(v B2_LLAVE_ID)" "B2_LLAVE_SECRETA=$(v B2_LLAVE_SECRETA)")
cp -r "$REPO" "$W/repo"; mv "$W/repo/scripts/revisar-llave-b2.sh" "$W/repo/scripts/revisar-de-verdad.sh"
printf '#!/usr/bin/env bash\nexec %q %q %q %q "$(dirname "$0")/revisar-de-verdad.sh"\n' "${LK[@]}" > "$W/repo/scripts/revisar-llave-b2.sh"; chmod +x "$W/repo/scripts/"*.sh
L="$W/repo/scripts/limpiar.sh"
avi limpieza; corre limpieza-0 "$L"; [ $RC -ne 0 ] && grep -q 'ALERTA: no esta la lista que deja cada limpieza\. No se limpio nada\. .*PASOS-EDGAR.md, parte 8' "$W/reg/limpieza-0.log" && [ "$(avisos "limpieza$X")" = "/start,/fail" ]; si $? "sin lista anterior y sin marcar 'primera vez': ALERTA y aviso /fail, aunque el almacen sea nuevo (y dice donde sigue el estreno)"
: > "$W/avisos.txt"; PRIMERA_LIMPIEZA=si corre limpieza-1 "$L"; [ $RC -eq 0 ] && grep -q 'se acepto SOLO esto: que esta es la primera limpieza (se miro que en el bucket no hay ninguna copia ni lista escondida' "$W/reg/limpieza-1.log" && grep -qE 'La copia mas vieja que se ve: base [0-9-]{10} \([0-9a-f]{8}\), archivos [0-9-]{10} ' "$W/reg/limpieza-1.log"; si $? "primera limpieza, con la casilla marcada: la llave que no puede borrar, sobre bucket con cerrojo; dice que acepto y cual es la mas vieja"
[ "$(avisos "limpieza$X")" = "/start," ]; si $? "aviso /start y bien"
corre limpieza-2 "$L"; si $RC "segunda limpieza: la lista de la anterior cuadra"
corre base-tras-limpieza "$S/respaldar-base.sh"; si $RC "sin falsa alarma: respaldo de la base justo despues de la limpieza"
corre archivos-tras-limpieza "$S/respaldar-archivos.sh"; si $RC "sin falsa alarma: tampoco el de los archivos"
corre limpieza-3 "$L"; si $RC "sin falsa alarma: ni otra limpieza detras"
corre ver "$S/ver-copias.sh"; primera() { grep "  $1  " "$W/reg/ver.log" | sed -n '1s/^\(.\{8\}\)  [a-z]*  \(.\{10\}\).*/\2 (\1)/p'; }
grep -qxF "La mas vieja: base $(primera base), archivos $(primera archivos)" "$W/reg/ver.log" && [ $RC -eq 0 ]; si $? "lista de copias, y al final la fecha y el numero de la mas vieja"; grep -c ' UTC$' "$W/reg/ver.log" | sed 's/^/        copias: /'

for t in base archivos; do
  printf '%s\n' "$B2_PUNTO" "$B2_BUCKET" "$B2_LLAVE_ID" "$B2_LLAVE_SECRETA" " $RESTIC_CLAVE " > "$W/pegar.txt"
  BAJAR_EN="$W/bajada" corre "bajar-$t" env -u B2_PUNTO -u B2_BUCKET -u B2_LLAVE_ID -u B2_LLAVE_SECRETA -u RESTIC_CLAVE "$S/bajar-copia.sh" "$t" < "$W/pegar.txt"; si $RC "bajar a mano la copia '$t', pegando las llaves"
done
[ "$(grep -vc '^--' "$W/bajada-base/cron.sql")" = 1 ] && [ "$(grep -c 'select [23];' "$W/bajada-base/cron.sql")" = 2 ]; si $? "un trabajo apagado de varias lineas queda comentado entero"
! grep -rq "$(printf 'marca:%s' "$RESTIC_CLAVE" | sha256sum | cut -c1-40)" "$W/bajada-base" && grep -q '^.restrict [0-9a-f]\{40\}$' "$W/bajada-base/datos.sql"; si $? "la marca de los volcados no sale de la contraseña de restic"
printf '%s\n' "$B2_PUNTO" "$B2_BUCKET" "$B2_LLAVE_ID" "$B2_LLAVE_SECRETA" "$RESTIC_CLAVE" > "$W/pegar.txt"
sinllaves() { env -u B2_PUNTO -u B2_BUCKET -u B2_LLAVE_ID -u B2_LLAVE_SECRETA -u RESTIC_CLAVE "$S/bajar-copia.sh" "$@"; }
corre papel sinllaves clave < "$W/pegar.txt"; [ $RC -eq 0 ] && grep -q 'SI abre las copias' "$W/reg/papel.log"; si $? "probar la contraseña del papel: abre"
grep -qF 'lo escondido SI se ve y SI se puede traer de vuelta (probado con el archivo de prueba escondido)' "$W/reg/papel.log" && grep -qF 'lo escondido SI se ve y SI se puede traer de vuelta' "$AQUI/../PASOS-EDGAR.md"; si $? "y de paso, que lo escondido se ve y se puede traer: la linea que pide PASOS-EDGAR.md, parte 8"
python3 "$AQUI/s3-de-paso.py" $((P + 9)) "$PM" calla >/dev/null 2>&1 & procesos+=($!); sleep 1
RESTIC_REPOSITORY="s3:http://127.0.0.1:$((P + 9))/copias" corre papel-mudo sinllaves clave < "$W/pegar.txt"; [ $RC -ne 0 ] && grep -q 'SI abre las copias' "$W/reg/papel-mudo.log" && grep -q 'NO SIGAS: Backblaze no enseña lo escondido' "$W/reg/papel-mudo.log" && grep -q 'NO SIGAS' "$AQUI/../PASOS-EDGAR.md" && grep -q 'Backblaze no enseña lo escondido' "$AQUI/../RESTAURAR.md"; si $? "si el bucket callara lo escondido: NO SIGAS, el primer dia, y las guias dicen que hacer"
sed -i '$s/..$//' "$W/pegar.txt"; corre papel-mal sinllaves clave < "$W/pegar.txt"; [ $RC -ne 0 ] && grep -q 'no es la de este almacen' "$W/reg/papel-mal.log"; si $? "si al papel le faltan dos letras, se descubre"
[ "$(grep -c 'cron.schedule' "$W/bajada-base/cron.sql")" = 2 ] && [ "$(find "$W/bajada-archivos/buckets" -type f | wc -l)" = 105 ]; si $? "y dentro esta todo"

echo "== llave robada"
sleep 2; ANTES="$(date -u +%Y-%m-%dT%H:%M:%SZ)"; sleep 2
ladron() { MC_CONFIG_DIR="$W/mcl" mc "$@"; }
ladron alias set l "http://127.0.0.1:$PM" "$B2_LLAVE_ID" "$B2_LLAVE_SECRETA" >/dev/null 2>&1
# Primero tapa los bultos con basura del mismo nombre. Los avisos tienen que estar en la guia.
ladron ls -r --json l/copias/data | jq -r .key > "$W/bultos.txt"
while IFS= read -r k; do head -c 3000 /dev/urandom | ladron pipe "l/copias/data/$k" >/dev/null 2>&1; done < "$W/bultos.txt"
G="$AQUI/../RESTAURAR.md"
avi tapa; corre tapado-base "$S/respaldar-base.sh"; [ $RC -ne 0 ] && grep -q 'FALLA en "guardar-base" (codigo' "$W/reg/tapado-base.log" && grep -q 'FALLA en "guardar-' "$G"; si $? "copias tapadas con basura: el respaldo falla y la guia lo explica"
vaciar; corre tapado-prueba ensayo "$S/probar-restauracion.sh"; [ $RC -ne 0 ] && grep -qE 'no se pudo bajar la copia|no se pudo leer la copia' "$W/reg/tapado-prueba.log" && grep -q 'no se pudo bajar la copia' "$G" && grep -q 'no se pudo leer la copia' "$G"; si $? "tambien la prueba semanal"
corre tapado-limpieza "$L"; [ $RC -ne 0 ] && grep -q 'no se pudo leer la lista de copias' "$W/reg/tapado-limpieza.log" && grep -q 'no se pudo leer la lista de copias' "$G"; si $? "y la limpieza, que no borra nada"
ladron rm -r --force --versions l/copias >"$W/ladron.log" 2>&1
[ "$(mc ls -r --versions --json m/copias | grep -c '"type":"file"')" -gt 0 ]; si $? "borrar versiones: no puede"
ladron rm -r --force l/copias >>"$W/ladron.log" 2>&1
[ -z "$(mc ls -r m/copias)" ]; si $? "el ladron esconde todo: a simple vista el bucket queda vacio"
avi robo; corre robo-base "$S/respaldar-base.sh"; [ $RC -ne 0 ] && [ "$(avisos "robo$X")" = "/start,/fail" ]; si $? "el siguiente respaldo lo nota y avisa (no empieza de cero callado)"
corre rescate "$S/rescatar-escondidos.sh" "$ANTES" "$W/rescatado"; si $RC "se rescata el almacen entero como estaba antes"
export RESTIC_REPOSITORY="$W/rescatado"
vaciar; avi prueba-r; corre prueba-rescatada ensayo "$S/probar-restauracion.sh"; si $RC "y de lo rescatado se restaura todo, igual"
# Y si por la hora no saliera (RESTAURAR.md, «Si por la hora no sale»): la última de cada tipo por su número, y las dos juntas.
mkdir "$W/juntas"; a=0; for t in base archivos; do i="$(RESTIC_PASSWORD="$RESTIC_CLAVE" restic snapshots --no-lock --tag "$t" --json | jq -r 'max_by(.time).id[0:8]')"
  corre "una-$t" "$S/rescatar-escondidos.sh" "$i" "$W/una-$t"; [ $RC -eq 0 ] || a=1; cp -r "$W/una-$t/." "$W/juntas"; done
vaciar; avi prueba-j; RESTIC_REPOSITORY="$W/juntas" corre prueba-juntas ensayo "$S/probar-restauracion.sh"; [ "$a$RC" = 00 ] && grep -qF '### Si por la hora no sale' "$G"; si $? "y de la ultima copia de cada tipo, sacadas por su numero y juntadas en un almacen, tambien"

echo "== alguien borra copias viejas con la contraseña"
id="$(RESTIC_PASSWORD="$RESTIC_CLAVE" restic snapshots --tag base --json | jq -r '.[0].id')"
RESTIC_PASSWORD="$RESTIC_CLAVE" restic forget "$id" >/dev/null 2>&1
avi borrada; corre limpieza-borrada "$L"; [ $RC -ne 0 ] && grep -q 'ALERTA: faltan al menos 1 copias' "$W/reg/limpieza-borrada.log"; si $? "la limpieza semanal lo descubre y no limpia nada"

PRIMERA_LIMPIEZA=si corre limpieza-casilla "$L"; [ $RC -ne 0 ] && grep -q 'ALERTA: faltan al menos 1 copias.*la casilla no sirve' "$W/reg/limpieza-casilla.log"; si $? "y la casilla no sirve para darla por perdida"
ACEPTAR_FALTAN=si PRIMERA_LIMPIEZA=si corre limpieza-aceptada "$L"; [ $RC -eq 0 ] && corre limpieza-despues "$L"; si $RC "si de verdad la borro el dueño, quien le ayuda lo acepta a mano: limpia y rehace la lista"
mc mb m/nuevo >/dev/null 2>&1; RCLONE_S3_PROVIDER=Other RCLONE_S3_ENDPOINT="http://127.0.0.1:$PM" RCLONE_S3_ACCESS_KEY_ID=raiz RCLONE_S3_SECRET_ACCESS_KEY=raizraiz RCLONE_S3_NO_CHECK_BUCKET=true corre resubir rclone copy "$W/rescatado" :s3:nuevo
[ $RC -eq 0 ] && RESTIC_PASSWORD="$RESTIC_CLAVE" AWS_ACCESS_KEY_ID=raiz AWS_SECRET_ACCESS_KEY=raizraiz restic -r "s3:http://127.0.0.1:$PM/nuevo" check >"$W/resubido.log" 2>&1; si $? "lo rescatado se sube a un almacen nuevo y abre bien"

echo "== se roba SOLO la llave de Backblaze: esconder copias sin tener la contraseña"
# Esconder un objeto de snapshots/ es, para restic, que ya no este: aqui se borra de una carpeta.
export RESTIC_REPOSITORY="$W/llave/sano"; mkdir -p "$W/llave" "$W/poco2"; echo x > "$W/poco2/x"
rs() { RESTIC_PASSWORD="$RESTIC_CLAVE" restic "$@"; }
avi ll
CREAR_ALMACEN=si corre ll-base-1 timeout -s KILL 1.5 "$S/respaldar-base.sh"; rs init >/dev/null 2>&1; rm -rf "$W/tmp/"respaldo.*
[ $RC -ne 0 ] && [ "$(rs snapshots --json | jq length)" = 0 ]; si $? "la primera corrida se corta de golpe: hay almacen y ninguna copia"
rs unlock --remove-all >/dev/null 2>&1; CREAR_ALMACEN=si corre ll-base-2 "$S/respaldar-base.sh"; si $RC "sin falsa alarma: se repite marcando 'primera vez'"
corre ll-arch-0 "$S/respaldar-archivos.sh"; [ $RC -ne 0 ] && grep -q "ALERTA: no habia ninguna copia anterior de 'archivos'" "$W/reg/ll-arch-0.log" && [ "$(rs snapshots --tag archivos --json | jq length)" = 1 ]; si $? "primera de los archivos sin marcar: ALERTA, pero la copia queda guardada"
corre ll-arch-1 "$S/respaldar-archivos.sh"; [ $RC -ne 0 ] && grep -q "ALERTA: no hay copias de archivos antes del" "$W/reg/ll-arch-1.log"; si $? "y la siguiente tambien avisa: no sale una sola vez"
PRIMERA_VEZ=si corre ll-arch-2 "$S/respaldar-archivos.sh"; a=$RC; corre ll-arch-3 "$S/respaldar-archivos.sh"; [ "$a$RC" = 00 ]; si $? "otra vez con su casilla, como dice la guia, y desde ahi sale bien"
timeout -s KILL 2 "$S/respaldar-base.sh" >/dev/null 2>&1; rm -rf "$W/tmp/"respaldo.*; rs unlock --remove-all >/dev/null 2>&1
corre ll-base-3 "$S/respaldar-base.sh"; si $RC "sin falsa alarma: despues de una corrida cortada a medias"
# Un almacen con 60 dias de historia, como lo dejarian los trabajos.
rm -rf "$W/llave/sano"; rs init >/dev/null 2>&1
for d in $(seq 60 -1 2); do for t in base archivos; do rs backup -q --host respaldo --tag $t --group-by host,tags --time "$(date -u -d "$d days ago" '+%F %T')" "$W/poco2" >/dev/null 2>&1; done; done
for d in 42 36 30 24 18 12 6; do rs backup -q --host respaldo --tag base --group-by host,tags --time "$(date -u -d "$d hours ago" '+%F %T')" "$W/poco2" >/dev/null 2>&1; done
rs backup -q --host respaldo --tag archivos --group-by host,tags --time "$(date -u -d '24 hours ago' '+%F %T')" "$W/poco2" >/dev/null 2>&1
corre ll-pausa "$S/respaldar-base.sh"; [ $RC -ne 0 ] && grep -q 'ALERTA: no esta la lista' "$W/reg/ll-pausa.log" && grep -q 'La de hoy si quedo guardada' "$W/reg/ll-pausa.log"; si $? "60 dias de copias y ninguna limpieza: lo dice tambien el respaldo (a partir de 16 dias), y la copia se guarda"
PRIMERA_LIMPIEZA=si corre ll-limpia-0 "$L"; [ $RC -ne 0 ] && grep -q 'ALERTA: no esta la lista.*no hay copias de base antes del.*la casilla no sirve' "$W/reg/ll-limpia-0.log" && [ "$(rs snapshots --tag limpieza --json | jq length)" = 0 ]; si $? "y la casilla sola no da por buena una historia que no demuestra donde empieza"
ACEPTAR_FALTAN=si PRIMERA_LIMPIEZA=si corre ll-limpia-1 "$L"; corre ll-base-4 "$S/respaldar-base.sh"; corre ll-arch-4 "$S/respaldar-archivos.sh"; corre ll-limpia-2 "$L"; si $RC "almacen sano, con su limpieza (este se fabrico a mano, y a mano se acepta)"
corre ll-ver "$S/ver-copias.sh"; d="$(date -u -d '60 days ago' +%F)"; grep -qE "^La mas vieja: base $d \([0-9a-f]{8}\), archivos $d \(" "$W/reg/ll-ver.log"; si $? "la fecha del papel: tras limpiar, la mas vieja sigue siendo la del primer dia"
corre ll-base-5 "$S/respaldar-base.sh"; corre ll-base-6 "$S/respaldar-base.sh"; si $RC "y dos copias mas despues de la lista"
rs snapshots --json | jq -r '.[] | "\(.id) \(.tags[0]) \(.time[0:19])"' | sort -k3 > "$W/llave.txt"
hace() { date -u -d "$1" +%Y-%m-%dT%H:%M:%S; }
esconde() { # NOMBRE  condicion de awk sobre "id tipo fecha"
  rm -rf "$W/llave/$1"; cp -r "$W/llave/sano" "$W/llave/$1"; export RESTIC_REPOSITORY="$W/llave/$1"
  awk -v c15="$(hace '15 days ago')" -v l="$(awk '$2=="limpieza"{f=$3} END{print f}' "$W/llave.txt")" -v u="$(tail -n 1 "$W/llave.txt" | cut -d' ' -f1)" "$2 {print \$1}" "$W/llave.txt" \
    | while read -r i; do rm "$W/llave/$1/snapshots/$i" 2>/dev/null || rm "$W/llave/$1/snapshots/${i:0:2}/$i"; done; }
alerta() { [ "$RC" -ne 0 ] && grep -q "$2" "$W/reg/$1.log" && [ "$(avisos "$1$X")" = "/start,/fail" ]; }
esconde nada 0; avi c0; corre c0 "$L"; si $RC "control: sin esconder nada, la limpieza sale bien"
esconde viejas-listas '$2 == "limpieza" || $3 < c15'; cp -r "$W/llave/viejas-listas" "$W/llave/vl2"
avi c1; corre c1 "$L"; alerta c1 'ALERTA: .*faltan al menos [0-9]* copias.* No se limpio nada' && ! grep -q 'PASOS-EDGAR' "$W/reg/c1.log"; si $? "esconde las copias viejas Y las listas: la limpieza avisa (y no lo toma por el estreno)"
export RESTIC_REPOSITORY="$W/llave/vl2"; avi c2; corre c2 "$S/respaldar-base.sh"; alerta c2 'ALERTA: faltan al menos [0-9]* copias'; si $? "y antes del domingo ya aviso el respaldo de la base"
n="$(rs snapshots --tag base --json | jq length)"; avi c3; corre c3 "$S/respaldar-archivos.sh"; alerta c3 'ALERTA: faltan'; si $? "y el de los archivos"
avi c4; corre c4 "$S/respaldar-base.sh"; alerta c4 'ALERTA: faltan' && [ "$(rs snapshots --tag base --json | jq length)" = $((n + 1)) ]; si $? "sigue avisando en cada corrida, y cada copia se guarda igual"
avi c5; ACEPTAR_FALTAN=si PRIMERA_LIMPIEZA=si corre c5 "$L"; [ $RC -eq 0 ] && corre c5b "$S/respaldar-base.sh"; si $RC "si se acepta a mano, dejan de avisar"
esconde todas-base '$2 == "limpieza" || $2 == "base"'; avi c6; corre c6 "$S/respaldar-base.sh"; alerta c6 "ALERTA: "; si $? "esconde todas las de la base y las listas: el respaldo avisa"
esconde semana '$2 == "base" && $3 > l && $1 != u'; avi c7; corre c7 "$S/respaldar-base.sh"; alerta c7 'ALERTA: faltan al menos 1 copias'; si $? "esconde una copia de esta semana, que no esta en ninguna lista: avisa"
# Deja a la vista una lista vieja y solo lo que ella nombra.
esconde lista-vieja '$2 == "limpieza" || $3 < c15'; mkdir "$W/vieja"; rs snapshots --json | jq -r '.[] | select(.tags[0] != "limpieza") | .id' | LC_ALL=C sort > "$W/vieja/lista.txt"
rs backup -q --host respaldo --tag limpieza --time "$(date -u -d '20 days ago' '+%F %T')" "$W/vieja" >/dev/null 2>&1
avi c8; corre c8 "$L"; alerta c8 'ALERTA: '; si $? "deja a la vista solo una lista antigua y lo que ella nombra: la limpieza avisa"
esconde solo-lista-vieja '$2 == "limpieza"'; rs snapshots --json | jq -r '.[].id' | LC_ALL=C sort > "$W/vieja/lista.txt"
rs backup -q --host respaldo --tag limpieza --time "$(date -u -d '20 days ago' '+%F %T')" "$W/vieja" >/dev/null 2>&1
avi c9; corre c9 "$L"; alerta c9 'ALERTA: la lista de la ultima limpieza es vieja'; si $? "no falta nada, pero la lista tiene 20 dias: tambien avisa"
avi c10; corre c10 "$S/respaldar-base.sh"; alerta c10 'ALERTA: la lista de la ultima limpieza es vieja'; si $? "y el respaldo tambien: si no, bastaria devolver las listas atras"
grep -q 'no esta la lista' "$G" && grep -q 'la lista de la ultima limpieza es vieja' "$G" && grep -q 'no habia ninguna copia anterior' "$G"; si $? "la guia explica las alertas nuevas"

echo "== restauracion entera en un proyecto nuevo"
export DESTINO_SERVIDOR=127.0.0.1 DESTINO_USUARIO=${PRE}admin DESTINO_CLAVE="admin$X"
export DESTINO_S3_PUNTO="http://127.0.0.1:$PM" DESTINO_S3_REGION=us-east-1 DESTINO_S3_LLAVE_ID="destino$X" DESTINO_S3_LLAVE_SECRETA="destinoclave$X"
corre todo-sin "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'RESTAURAR' "$W/reg/todo-sin.log"; si $? "sin confirmar: no hace nada"
export CONFIRMO=RESTAURAR
DESTINO_USUARIO=postgres.abc BD_USUARIO=respaldo.abc corre todo-mismo "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'MISMO proyecto' "$W/reg/todo-mismo.log"; si $? "mismo proyecto: se niega"
corre todo-mismo-s3 "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'archivos de destino son del MISMO' "$W/reg/todo-mismo-s3.log"; si $? "mismo Storage: se niega"
# Otro MinIO para el proyecto nuevo.
PD=$((P + 3)); MINIO_ROOT_USER="destino$X" MINIO_ROOT_PASSWORD="destinoclave$X" minio server "$W/minio2" --address "127.0.0.1:$PD" --quiet >"$W/minio2.log" 2>&1 & procesos+=($!)
sleep 3; mc alias set d "http://127.0.0.1:$PD" "destino$X" "destinoclave$X" >/dev/null 2>&1; mc mb d/planos d/recibos d/vacio >/dev/null 2>&1
export DESTINO_S3_PUNTO="http://localhost:$PD"
con_sql gestionado-supabase.sql | su_sql -d "${PRE}destino" >/dev/null
su_sql -d "${PRE}destino" >"$W/destino.log" 2>&1 <<SQL
-- Lo que Supabase deja puesto si se marca "Grant API access to new tables automatically".
alter default privileges for role ${PRE}admin in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges for role ${PRE}admin in schema public grant all on functions to anon, authenticated, service_role;
alter default privileges for role ${PRE}admin in schema public grant all on sequences to anon, authenticated, service_role;
-- Y si se marca "Enable RLS on new tables automatically".
create function public.rls_auto_enable() returns event_trigger language plpgsql as 'begin end';
create event trigger ensure_rls on ddl_command_end when tag in ('CREATE TABLE') execute function rls_auto_enable();
create schema extensions; create schema cron; create table cron.job (jobname text, active boolean); create publication supabase_realtime;
alter publication supabase_realtime owner to ${PRE}admin;
grant usage, create on schema public to ${PRE}admin; grant create on database ${PRE}destino to ${PRE}admin; alter schema public owner to ${PRE}admin;
grant usage on schema auth, storage, cron, extensions to ${PRE}admin; grant all on all tables in schema auth, storage to ${PRE}admin; grant select on cron.job to ${PRE}admin with grant option;
create extension pgcrypto with schema extensions;
alter table storage.objects owner to ${PRE}admin;
alter role ${PRE}vendedor rename to ${PRE}vendedor_x;
SQL
# Al subir por S3, Supabase reescribe la ficha del archivo. MinIO no tiene fichas: se imita.
cat > "$W/falso/rclone" <<FIN
#!/usr/bin/env bash
"$(command -v rclone)" "\$@" || exit
[ "\$1 \$3" = "copy DESTINO:" ] || exit 0
tipo=application/octet-stream; lista=''
while [ \$# -gt 0 ]; do case "\$1" in --header-upload) tipo="\${2#*: }" ;; --files-from-raw) lista="\$(cat "\$2")" ;; esac; shift; done
psql -X -q -v ON_ERROR_STOP=1 -v t="\$tipo" -v l="\$lista" <<'SQL'
update storage.objects set owner = null, owner_id = null, user_metadata = null, version = 'nueva', created_at = now(), updated_at = now(),
  metadata = jsonb_build_object('mimetype', :'t', 'size', 77) where :'l' = '' or bucket_id || '/' || name = any (string_to_array(:'l', E'\\n'));
SQL
FIN
chmod +x "$W/falso/rclone"; mv "$W/falso/restic" "$W/falso/restic.no"
en_destino() { BD_NOMBRE=${PRE}destino PATH="$W/falso:$PATH" corre "$1" "${@:2}" "$S/restaurar-supabase.sh"; }
en_destino todo-rls env; [ $RC -ne 0 ] && grep -q 'Enable RLS on new tables automatically' "$W/reg/todo-rls.log"; si $? "proyecto creado con la casilla de RLS automatico: lo dice y no toca nada"
su_sql -d "${PRE}destino" -c "drop event trigger ensure_rls; drop function rls_auto_enable()"
en_destino todo-antes env SOLO_ARCHIVOS=si; [ $RC -ne 0 ] && grep -q 'no tiene la base todavia' "$W/reg/todo-antes.log"; si $? "'solo los archivos' sin base: se niega"
en_destino todo-corte env DESTINO_S3_LLAVE_SECRETA="mala$X"; [ $RC -ne 0 ] && grep -q "corre otra vez marcando 'Solo los archivos'" "$W/reg/todo-corte.log"; si $? "la base entra y los archivos no: dice como seguir"
en_destino todo env SOLO_ARCHIVOS=si; si $RC "y siguiendo solo con los archivos termina, con un usuario que no es superusuario"
grep -q 'base restaurada IGUAL' "$W/reg/todo-corte.log"; si $? "la base quedo igual"
cerrado() { su_sql -At -d "${PRE}destino" -c "select bool_or(has_table_privilege(r, 'solo_dueno', 'select, insert, update, delete') or has_function_privilege(r, 'secreta()', 'execute') or has_sequence_privilege(r, 'folio', 'usage')) from unnest(array['anon', 'authenticated', 'service_role']) r"; }
[ "$(cerrado)" = f ]; si $? "lo que estaba cerrado sigue cerrado, aunque el proyecto nuevo abra todo solo"
[ "$(su_sql -At -d "${PRE}destino" -c "select has_table_privilege('anon', 'obras', 'select'), has_table_privilege('anon', 'obras', 'insert'), has_column_privilege('authenticated', 'obras', 'nombre', 'update')")" = 't|f|t' ]; si $? "y lo que estaba abierto, abierto igual"
fichas="select bucket_id, name, owner, owner_id, user_metadata, created_at, updated_at, metadata ->> 'mimetype' from storage.objects order by 1, 2"
[ "$(su_sql -At -d "${PRE}destino" -c "$fichas" | md5sum)" = "$(su_sql -At -d "${PRE}origen" -c "$fichas" | md5sum)" ]; si $? "cada archivo vuelve con su dueño, sus fechas y su tipo"
[ "$(su_sql -At -d "${PRE}destino" -c "select count(*) from storage.objects where version = 'nueva' and metadata ->> 'size' = '77'")" = 100 ]; si $? "sin tocar lo que es del archivo nuevo (version y tamaño)"
mc stat --json "d/recibos/r'7\".jpg" | grep -q 'image/x-rara'; si $? "y el tipo raro tambien quedo en el archivo guardado"
grep -q 'cadena: bien' "$W/reg/todo.log"; si $? "fn_verificar_cadena() dice bien"
grep -q 'cron.sql): 2' "$W/reg/todo.log"; si $? "los trabajos programados NO se encienden solos: los deja anotados"
[ "$(su_sql -At -c "select rolconfig from pg_roles where rolname = '${PRE}vendedor'")" = '{statement_timeout=9s}' ]; si $? "el rol propio volvio con su ajuste"
BD_NOMBRE=${PRE}destino corre todo-2 "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'ya tiene tablas' "$W/reg/todo-2.log"; si $? "sobre un proyecto con tablas: se niega"
su_sql -d "${PRE}destino" -c "drop owned by ${PRE}vendedor"; su_sql -c "drop role ${PRE}vendedor"; su_sql -c "alter role ${PRE}vendedor_x rename to ${PRE}vendedor"

if [ "${SIN_RETENCION:-no}" = no ]; then
echo "== cuanto se guarda (13 meses de copias inventadas)"
export RESTIC_REPOSITORY="$W/ret" RESTIC_PASSWORD="$RESTIC_CLAVE"; restic init >/dev/null 2>&1; mkdir "$W/poco"; echo x > "$W/poco/x"
python3 - > "$W/fechas.txt" <<'PY'
from datetime import datetime, timedelta
u = datetime(2026, 12, 13, 6, 23)
print("\n".join((u - timedelta(hours=6 * i)).strftime("%Y-%m-%d %H:%M:%S") for i in range(4 * 45)))
b = datetime(2026, 10, 29, 18, 23)
print("\n".join((b - timedelta(days=i)).strftime("%Y-%m-%d %H:%M:%S") for i in range(1, 356)))
PY
TZ=UTC xargs -P 8 -d '\n' -I{} restic backup -q --host respaldo --tag base --time {} "$W/poco" < "$W/fechas.txt" >/dev/null 2>"$W/ret.log"
hay() { restic snapshots --tag base --json | jq -r '.[].time[0:19]' | sort; }
hay > "$W/todas.txt"; echo "        copias antes: $(wc -l < "$W/todas.txt")"
corre ret-guarda "$L"; [ $RC -ne 0 ] && grep -qE 'ALERTA: no (esta la lista|hay copias)' "$W/reg/ret-guarda.log" && hay | cmp -s - "$W/todas.txt"; si $? "copias viejas y sin lista anterior: no limpia sin permiso"
cat > "$W/falso/restic" <<FIN
#!/usr/bin/env bash
[ "\$1" != check ] || { echo 'Fatal: connection reset'; exit 1; }
exec "$REAL" "\$@"
FIN
chmod +x "$W/falso/restic"
# Aqui "hoy" es el domingo 13-dic-2026, el de la ultima copia inventada.
cp "$AQUI/fecha-falsa.sh" "$W/falso/date"; chmod +x "$W/falso/date"
el13() { AHORA_FALSO="$(/usr/bin/date -u -d "2026-12-13 $1" +%s)" RESTIC_HORA="2026-12-13 $1" TZ=UTC PATH="$W/falso:$PATH" corre "${@:2}"; }
ACEPTAR_FALTAN=si PRIMERA_LIMPIEZA=si el13 09:17:00 ret-corte "$L"; [ $RC -ne 0 ] && [ "$(hay | wc -l)" -lt 200 ]; si $? "la limpieza se corta despues de borrar: sale en rojo"
rm "$W/falso/restic"; el13 09:47:00 ret "$L"; si $RC "la siguiente NO se acusa a si misma: termina bien, sin marcar nada"
hay > "$W/quedan.txt"; python3 "$AQUI/retencion.py" < "$W/todas.txt" > "$W/deben.txt"
echo "        quedan $(wc -l < "$W/quedan.txt"), deben quedar $(wc -l < "$W/deben.txt")"
[ -s "$W/deben.txt" ] && diff "$W/deben.txt" "$W/quedan.txt"; si $? "quedan EXACTAMENTE las prometidas"
[ "$(head -c 10 "$W/quedan.txt")" = 2025-12-31 ]; si $? "la fecha del papel: pasado el año, la mas vieja es de hace 11 o 12 meses"

fi
echo "== secretos y datos en los registros"
cp "$W/reg/crear-bucket.log" "$W/crear-bucket.guardado"; rm "$W/reg/crear-bucket.log"   # ese enseña la llave a propósito, en la pantalla del dueño
! grep -rlE "$X|$BD_CLAVE" "$W/reg"; si $? "ningun secreto en $(find "$W/reg" -type f | wc -l) registros"
! grep -rliE 'ñand|ejemplo\.invalid|persona[0-9]|VALOR-DEL-VAULT|plano |\.jpg' "$W/reg"; si $? "ningun dato ni nombre de archivo en los registros"
[ -z "$(ls -A "$W/tmp")" ]; si $? "no queda ninguna carpeta de trabajo sin borrar"
if [ "${SIN_ATAQUES:-no}" = no ]; then
echo "== esconder copias, el rescate y 80 dias de vida normal (ataques.sh, con las fechas simuladas)"
PUERTO_ATAQUES=$((P + 4)) "$AQUI/ataques.sh" > "$W/ataques.txt"; cat "$W/ataques.txt"   # usa del P + 4 al P + 8
bien=$((bien + $(grep -c '^  bien ' "$W/ataques.txt"))); mal=$((mal + $(grep -c '^  MAL ' "$W/ataques.txt")))
grep -q '^ATAQUES: [0-9]* bien, 0 mal$' "$W/ataques.txt"; si $? "ataques.sh llego hasta el final"
fi
echo; echo "RESULTADO: $bien bien, $mal mal"; [ "$mal" -eq 0 ]
