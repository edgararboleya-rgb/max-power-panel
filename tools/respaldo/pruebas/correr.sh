#!/usr/bin/env bash
# =====================================================================
# correr.sh — prueba de punta a punta, toda local, con datos inventados.
#   PG_BIN=<carpeta con pg_dump y psql 17>  HERR=<carpeta con restic,
#   rclone, minio y mc>  ./correr.sh
# Usa el Postgres 17 del banco (puerto 5433) y crea solo bases y roles que
# empiezan con "resp_", que borra al terminar. MinIO hace de Storage de
# Supabase y de Backblaze (con versiones y cerrojo de verdad).
# =====================================================================
set -u   # sin pipefail: aquí se busca texto en programas que deben fallar
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$AQUI/../repo-privado"; S="$REPO/scripts"
: "${PG_BIN:?}" "${HERR:?}"
export PATH="$PG_BIN:$HERR:$PATH" LC_ALL=C.UTF-8
unset HTTP_PROXY http_proxy; export NO_PROXY=127.0.0.1 no_proxy=127.0.0.1
W="$(mktemp -d "${PRUEBA_TMP:-/tmp}/resp-prueba.XXXXXX")"
mkdir -p "$W/reg" "$W/tmp"; export RUNNER_TEMP="$W/tmp"
P=${PUERTO:-19310}; PM=$P; PB=$((P + 1)); PA=$((P + 2))
bien=0; mal=0; procesos=()
si()  { if [ "$1" -eq 0 ]; then bien=$((bien + 1)); echo "  bien  $2"; else mal=$((mal + 1)); echo "  MAL   $2"; fi; }
su_sql() { runuser -u postgres -- psql -X -q -v ON_ERROR_STOP=1 -h /var/run/postgresql -p 5433 "$@"; }
limpiar() {
  for p in "${procesos[@]}"; do kill "$p" 2>/dev/null; done
  for b in resp_origen resp_ensayo resp_destino; do su_sql -c "drop database if exists $b" ; done
  su_sql -c "do \$\$ begin if to_regrole('resp_admin') is not null then revoke set on parameter session_replication_role from resp_admin; end if; end \$\$"
  for r in resp_lector resp_sinbypass resp_vendedor resp_vendedor_x resp_ensayador resp_admin; do su_sql -c "drop role if exists $r"; done
  [ "${GUARDAR:-no}" = si ] || rm -rf "$W"
} 2>/dev/null
trap limpiar EXIT
corre() { # corre NOMBRE programa... -> deja RC y el registro
  local n="$1"; shift; "$@" >"$W/reg/$n.log" 2>&1; RC=$?; }
avisos() { sed -n "s#^/$1##p" "$W/avisos.txt" | paste -sd, ; }

# --- secretos inventados, todos con la misma marca para buscarlos después ---
X=SECRETOFALSO
export BD_SERVIDOR=127.0.0.1 BD_PUERTO=5433 BD_NOMBRE=resp_origen BD_SSLMODE=disable BD_USUARIO=resp_lector
export S3_PUNTO="http://127.0.0.1:$PM" S3_REGION=us-east-1 S3_LLAVE_ID="origen$X" S3_LLAVE_SECRETA="s3clave$X"
export B2_PUNTO="http://127.0.0.1:$PM" B2_REGION=us-east-1 B2_BUCKET=copias B2_LLAVE_ID="b2id$X" B2_LLAVE_SECRETA="b2clave$X"
export RESTIC_CLAVE="restic$X" ROLES_OMITIR='editor_sql|resp_(admin|ensayador|lector|sinbypass)' B2_API="http://127.0.0.1:$PB"
export RESTIC_REPOSITORY="s3:$B2_PUNTO/$B2_BUCKET"
avi() { export AVISO_URL="http://127.0.0.1:$PA/$1$X"; }

echo "== montaje"
limpiar_previo() { GUARDAR=si limpiar; }; limpiar_previo; procesos=()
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
} >"$W/mc.log" 2>&1; si $? "MinIO con versiones y cerrojo COMPLIANCE de 30 dias"
mkdir -p "$W/fuente/planos/obra ñ [1]/a" "$W/fuente/recibos"
for i in $(seq 1 60); do head -c $((RANDOM * 9 + 1)) /dev/urandom > "$W/fuente/planos/obra ñ [1]/a/plano \$$i*.pdf"; done
for i in $(seq 1 40); do head -c $((RANDOM + 1)) /dev/urandom > "$W/fuente/recibos/r'$i\".jpg"; done
: > "$W/fuente/recibos/.emptyFolderPlaceholder"
mc cp -r "$W/fuente/" m/ >"$W/mc2.log" 2>&1; si $? "101 archivos inventados, con nombres raros"

su_sql >"$W/roles.log" 2>&1 <<SQL
create role resp_admin login createrole createdb bypassrls password 'admin$X';
grant pg_read_all_data to resp_admin with admin option;
grant set on parameter session_replication_role to resp_admin;
create role resp_vendedor; alter role resp_vendedor set statement_timeout = '9s';
create role resp_ensayador login superuser password 'ensayo$X';
create database resp_origen; create database resp_ensayo template template0; create database resp_destino template template0;
SQL
si $? "roles: el dueño NO es superusuario, como el 'postgres' de Supabase"
cat "$AQUI/gestionado-supabase.sql" "$AQUI/origen.sql" | su_sql -d resp_origen >"$W/origen.log" 2>&1; si $? "base inventada"

echo "== usuario de solo lectura"
sed 's/respaldo/resp_lector/g; s/resp_lector\.clave/respaldo.clave/g' "$REPO/sql/rol-respaldo.sql" > "$W/rol.sql"
adm() { PGPASSWORD="admin$X" psql -X -q -At -h 127.0.0.1 -p 5433 -U resp_admin "$@"; }
BD_CLAVE="$(adm -d resp_origen -f "$W/rol.sql" 2>"$W/rol.log")"; export BD_CLAVE
[ ${#BD_CLAVE} -eq 64 ]; si $? "lo crea un usuario que no es superusuario; la clave sale una vez (64 letras)"
lee() { PGPASSWORD="$BD_CLAVE" psql -X -q -At -h 127.0.0.1 -p 5433 -U resp_lector -d resp_origen "$@" 2>&1; }
[ "$(lee -c 'select count(*) from gastos')" = 120000 ]; si $? "lee todas las filas de una tabla con RLS forzado"
[ "$(lee -c 'select count(*) from auth.users')" = 25 ]; si $? "lee auth.users"
lee -c "set default_transaction_read_only = off" -c "insert into vacia values (1)" | grep -q 'permission denied'; si $? "no puede escribir ni quitando el modo de solo lectura"
lee -c "set default_transaction_read_only = off" -c "update storage.buckets set name = 'x'" | grep -q 'permission denied'; si $? "no puede cambiar storage"
lee -c "set default_transaction_read_only = off" -c "create table public.t (i int)" | grep -q 'permission denied'; si $? "no puede crear tablas"
lee -c "select escribe_a_escondidas()" | grep -q 'read-only'; si $? "una funcion que escribe, abierta a todos: el modo de solo lectura la frena"
lee -c "set default_transaction_read_only = off" -c "begin; select escribe_a_escondidas(); rollback" | grep -qx 1; si $? "LIMITE conocido: quitando ese modo, una funcion SECURITY DEFINER abierta a PUBLIC si escribiria"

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
( while :; do su_sql -d resp_origen -c "alter table gastos disable trigger no_correr; insert into gastos (obra, nota, monto) select 1, 'v', 1 from generate_series(1, 50); insert into notas select max(id) + 1, 'viva' from notas; alter table gastos enable trigger no_correr" >/dev/null 2>&1; done ) & vivo=$!
corre base-viva "$S/respaldar-base.sh"; si $RC "copia mientras la app escribe sin parar"
kill $vivo; wait $vivo 2>/dev/null
ensayo() { env PGHOST=127.0.0.1 PGPORT=5433 PGUSER=resp_ensayador PGPASSWORD="ensayo$X" PGDATABASE=resp_ensayo "$@"; }
vaciar() { su_sql -c "drop database if exists resp_ensayo" -c "create database resp_ensayo template template0"; }

echo "== respaldo de los archivos"
avi archivos; corre archivos-1 "$S/respaldar-archivos.sh"; si $RC "primera copia de Storage"
grep -q '101 archivos' "$W/reg/archivos-1.log"; si $? "cuenta los 101"
p1=$(peso); corre archivos-2 "$S/respaldar-archivos.sh"; si $RC "segunda copia"; p2=$(peso)
echo "        la segunda subio $(((p2 - p1) / 1024)) KB"; [ $((p2 - p1)) -lt 60000 ]; si $? "la segunda no sube casi nada"
avi arch-mal; S3_LLAVE_SECRETA="otra$X" corre archivos-mal "$S/respaldar-archivos.sh"
[ $RC -ne 0 ] && [ "$(avisos "arch-mal$X")" = "/start,/fail" ]; si $? "con la llave de Storage mala: falla y avisa"

echo "== ensayo semanal de restauracion"
avi prueba; corre prueba-1 ensayo "$S/probar-restauracion.sh"; si $RC "restaura la copia tomada con la app escribiendo y todo cuadra"
[ "$(avisos "prueba$X")" = "/start," ]; si $? "aviso /start y bien"
grep -q 'muestra: 40 iguales' "$W/reg/prueba-1.log"; si $? "40 archivos iguales byte a byte a Storage"
[ "$(su_sql -At -d resp_ensayo -c "select nextval('folio')")" = 102 ]; si $? "la secuencia sigue donde iba"
[ "$(su_sql -At -d resp_ensayo -c "select count(*) from pg_policy")" = 3 ]; si $? "las 3 reglas volvieron, tambien la de storage"
[ "$(su_sql -At -d resp_ensayo -c "select count(*) from vault.secrets")" = 0 ]; si $? "los valores del Vault no viajan"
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
# El ensayo entero, con una tabla estropeada dentro del propio almacén.
(cd "$W/est-fila" && RESTIC_PASSWORD="$RESTIC_CLAVE" AWS_ACCESS_KEY_ID="$B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="$B2_LLAVE_SECRETA" restic backup --host respaldo --tag base "$(dirname "$(find "$W/est-fila" -name SHA256SUMS)")" >/dev/null 2>&1)
vaciar; avi prueba-mal; corre prueba-mal ensayo "$S/probar-restauracion.sh"
[ $RC -ne 0 ] && [ "$(avisos "prueba-mal$X")" = "/start,/fail" ]; si $? "ensayo semanal con una fila de menos: falla y avisa"
avi base; corre base-3 "$S/respaldar-base.sh"; si $RC "la siguiente copia vuelve a ser buena"
# Un archivo que cambia en Storage sin que cambie su fecha no se puede fingir; sí uno posterior.
head -c 5000 /dev/urandom > "$W/nuevo"; sleep 1; mc cp "$W/nuevo" "m/recibos/r'1\".jpg" >/dev/null 2>&1
vaciar; avi prueba-3; MUESTRA=1000 corre prueba-3 ensayo "$S/probar-restauracion.sh"; si $RC "un archivo cambiado despues de la copia no da falsa alarma"
grep -q '100 iguales byte a byte a Storage, 1 ' "$W/reg/prueba-3.log"; si $? "100 iguales y 1 aparte"

echo "== si el usuario no pudiera ver todo"
su_sql -c "create role resp_sinbypass login password 'sinby$X'; grant pg_read_all_data to resp_sinbypass"
avi sinby; BD_USUARIO=resp_sinbypass BD_CLAVE="sinby$X" corre base-sinby "$S/respaldar-base.sh"; [ $RC -ne 0 ] && grep -qi 'row-level security' "$W/reg/base-sinby.log"; si $? "sin permiso para saltar RLS: falla, no guarda una copia a medias"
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

echo "== limpieza"
# MinIO hace de almacén y el simulador de B2 contesta por la llave: se cruzan aquí.
LK=(env "B2_BUCKET=$(v B2_BUCKET)" "B2_LLAVE_ID=$(v B2_LLAVE_ID)" "B2_LLAVE_SECRETA=$(v B2_LLAVE_SECRETA)")
cp -r "$REPO" "$W/repo"; mv "$W/repo/scripts/revisar-llave-b2.sh" "$W/repo/scripts/revisar-de-verdad.sh"
printf '#!/usr/bin/env bash\nexec %q %q %q %q "$(dirname "$0")/revisar-de-verdad.sh"\n' "${LK[@]}" > "$W/repo/scripts/revisar-llave-b2.sh"; chmod +x "$W/repo/scripts/"*.sh
L="$W/repo/scripts/limpiar.sh"
avi limpieza; corre limpieza-1 "$L"; si $RC "limpieza con la llave que no puede borrar, sobre bucket con cerrojo"
[ "$(avisos "limpieza$X")" = "/start," ]; si $? "aviso /start y bien"
corre limpieza-2 "$L"; si $RC "segunda limpieza: la lista de la anterior cuadra"
corre ver "$S/ver-copias.sh"; si $RC "lista de copias"; grep -c ' UTC$' "$W/reg/ver.log" | sed 's/^/        copias: /'

for t in base archivos; do
  printf '%s\n' "$B2_PUNTO" "$B2_BUCKET" "$B2_LLAVE_ID" "$B2_LLAVE_SECRETA" " $RESTIC_CLAVE " > "$W/pegar.txt"
  BAJAR_EN="$W/bajada" corre "bajar-$t" env -u B2_PUNTO -u B2_BUCKET -u B2_LLAVE_ID -u B2_LLAVE_SECRETA -u RESTIC_CLAVE "$S/bajar-copia.sh" "$t" < "$W/pegar.txt"; si $RC "bajar a mano la copia '$t', pegando las llaves"
done
[ "$(grep -c 'cron.schedule' "$W/bajada-base/cron.sql")" = 2 ] && [ "$(find "$W/bajada-archivos/buckets" -type f | wc -l)" = 101 ]; si $? "y dentro esta todo"

echo "== llave robada"
sleep 2; ANTES="$(date -u +%Y-%m-%dT%H:%M:%SZ)"; sleep 2
ladron() { MC_CONFIG_DIR="$W/mcl" mc "$@"; }
ladron alias set l "http://127.0.0.1:$PM" "$B2_LLAVE_ID" "$B2_LLAVE_SECRETA" >/dev/null 2>&1
ladron rm -r --force --versions l/copias >"$W/ladron.log" 2>&1
[ "$(mc ls -r --versions --json m/copias | grep -c '"type":"file"')" -gt 0 ]; si $? "borrar versiones: no puede"
ladron rm -r --force l/copias >>"$W/ladron.log" 2>&1
[ -z "$(mc ls -r m/copias)" ]; si $? "el ladron esconde todo: a simple vista el bucket queda vacio"
avi robo; corre robo-base "$S/respaldar-base.sh"; [ $RC -ne 0 ] && [ "$(avisos "robo$X")" = "/start,/fail" ]; si $? "el siguiente respaldo lo nota y avisa (no empieza de cero callado)"
corre rescate "$S/rescatar-escondidos.sh" "$ANTES" "$W/rescatado"; si $RC "se rescata el almacen entero como estaba antes"
export RESTIC_REPOSITORY="$W/rescatado"
vaciar; avi prueba-r; corre prueba-rescatada ensayo "$S/probar-restauracion.sh"; si $RC "y de lo rescatado se restaura todo, igual"

echo "== alguien borra copias viejas con la contraseña"
id="$(RESTIC_PASSWORD="$RESTIC_CLAVE" restic snapshots --tag base --json | jq -r '.[0].id')"
RESTIC_PASSWORD="$RESTIC_CLAVE" restic forget "$id" >/dev/null 2>&1
avi borrada; corre limpieza-borrada "$L"; [ $RC -ne 0 ] && grep -q 'ALERTA: faltan 1 copias' "$W/reg/limpieza-borrada.log"; si $? "la limpieza semanal lo descubre y no limpia nada"

PRIMERA_LIMPIEZA=si corre limpieza-aceptada "$L"; [ $RC -eq 0 ] && corre limpieza-despues "$L"; si $RC "si el dueño lo acepta a mano, limpia y rehace la lista"
mc mb m/nuevo >/dev/null 2>&1; RCLONE_S3_PROVIDER=Other RCLONE_S3_ENDPOINT="http://127.0.0.1:$PM" RCLONE_S3_ACCESS_KEY_ID=raiz RCLONE_S3_SECRET_ACCESS_KEY=raizraiz RCLONE_S3_NO_CHECK_BUCKET=true corre resubir rclone copy "$W/rescatado" :s3:nuevo
[ $RC -eq 0 ] && RESTIC_PASSWORD="$RESTIC_CLAVE" AWS_ACCESS_KEY_ID=raiz AWS_SECRET_ACCESS_KEY=raizraiz restic -r "s3:http://127.0.0.1:$PM/nuevo" check >"$W/resubido.log" 2>&1; si $? "lo rescatado se sube a un almacen nuevo y abre bien"

echo "== restauracion entera en un proyecto nuevo"
export DESTINO_SERVIDOR=127.0.0.1 DESTINO_USUARIO=resp_admin DESTINO_CLAVE="admin$X"
export DESTINO_S3_PUNTO="http://127.0.0.1:$PM" DESTINO_S3_REGION=us-east-1 DESTINO_S3_LLAVE_ID="destino$X" DESTINO_S3_LLAVE_SECRETA="destinoclave$X"
corre todo-sin "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'RESTAURAR' "$W/reg/todo-sin.log"; si $? "sin confirmar: no hace nada"
export CONFIRMO=RESTAURAR
DESTINO_USUARIO=postgres.abc BD_USUARIO=respaldo.abc corre todo-mismo "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'MISMO proyecto' "$W/reg/todo-mismo.log"; si $? "mismo proyecto: se niega"
corre todo-mismo-s3 "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'archivos de destino son del MISMO' "$W/reg/todo-mismo-s3.log"; si $? "mismo Storage: se niega"
# Otro MinIO para el proyecto nuevo.
PD=$((P + 3)); MINIO_ROOT_USER="destino$X" MINIO_ROOT_PASSWORD="destinoclave$X" minio server "$W/minio2" --address "127.0.0.1:$PD" --quiet >"$W/minio2.log" 2>&1 & procesos+=($!)
sleep 3; mc alias set d "http://127.0.0.1:$PD" "destino$X" "destinoclave$X" >/dev/null 2>&1; mc mb d/planos d/recibos d/vacio >/dev/null 2>&1
export DESTINO_S3_PUNTO="http://localhost:$PD"
su_sql -d resp_destino < "$AQUI/gestionado-supabase.sql" >/dev/null
su_sql -d resp_destino >"$W/destino.log" 2>&1 <<SQL
create schema extensions; create schema cron; create table cron.job (jobname text, active boolean); create publication supabase_realtime;
alter publication supabase_realtime owner to resp_admin;
grant usage, create on schema public to resp_admin; grant create on database resp_destino to resp_admin; alter schema public owner to resp_admin;
grant usage on schema auth, storage, cron, extensions to resp_admin; grant all on all tables in schema auth, storage to resp_admin; grant select on cron.job to resp_admin with grant option;
create extension pgcrypto with schema extensions;
alter table storage.objects owner to resp_admin;
alter role resp_vendedor rename to resp_vendedor_x;
SQL
BD_NOMBRE=resp_destino corre todo "$S/restaurar-supabase.sh"; si $RC "base y archivos, con un usuario que no es superusuario"
grep -q 'cadena: bien' "$W/reg/todo.log"; si $? "fn_verificar_cadena() dice bien"
grep -q 'cron.sql): 2' "$W/reg/todo.log"; si $? "los trabajos programados NO se encienden solos: los deja anotados"
[ "$(su_sql -At -c "select rolconfig from pg_roles where rolname = 'resp_vendedor'")" = '{statement_timeout=9s}' ]; si $? "el rol propio volvio con su ajuste"
BD_NOMBRE=resp_destino corre todo-2 "$S/restaurar-supabase.sh"; [ $RC -ne 0 ] && grep -q 'ya tiene tablas' "$W/reg/todo-2.log"; si $? "sobre un proyecto con tablas: se niega"
su_sql -d resp_destino -c "drop owned by resp_vendedor"; su_sql -c "drop role resp_vendedor"; su_sql -c "alter role resp_vendedor_x rename to resp_vendedor"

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
corre ret-guarda "$L"; [ $RC -ne 0 ] && grep -q '15 dias' "$W/reg/ret-guarda.log"; si $? "copias viejas y sin lista anterior: no limpia sin permiso"
PRIMERA_LIMPIEZA=si corre ret "$L"; si $RC "limpieza"
hay > "$W/quedan.txt"; python3 "$AQUI/retencion.py" < "$W/todas.txt" > "$W/deben.txt"
echo "        quedan $(wc -l < "$W/quedan.txt"), deben quedar $(wc -l < "$W/deben.txt")"
[ -s "$W/deben.txt" ] && diff "$W/deben.txt" "$W/quedan.txt"; si $? "quedan EXACTAMENTE las prometidas"

fi
echo "== secretos y datos en los registros"
cp "$W/reg/crear-bucket.log" "$W/crear-bucket.guardado"; rm "$W/reg/crear-bucket.log"   # ese enseña la llave a propósito, en la pantalla del dueño
! grep -rlE "$X|$BD_CLAVE" "$W/reg"; si $? "ningun secreto en $(find "$W/reg" -type f | wc -l) registros"
! grep -rliE 'ñand|ejemplo\.invalid|persona[0-9]|VALOR-DEL-VAULT|plano |\.jpg' "$W/reg"; si $? "ningun dato ni nombre de archivo en los registros"
[ -z "$(ls -A "$W/tmp")" ]; si $? "no queda ninguna carpeta de trabajo sin borrar"
echo; echo "RESULTADO: $bien bien, $mal mal"; [ "$mal" -eq 0 ]
