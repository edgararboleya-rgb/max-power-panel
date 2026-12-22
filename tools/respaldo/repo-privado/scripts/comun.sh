# shellcheck shell=bash
# =====================================================================
# comun.sh — lo que comparten todos los scripts. Se carga con "source".
#
# Regla de la casa: al registro (log) nunca sale un secreto ni un dato.
#   - nada de "set -x";
#   - las claves viajan por variables de entorno, nunca como argumento;
#   - lo que dicen los programas se guarda en un archivo aparte y, si algo
#     falla, solo se enseñan unas líneas ya limpias (mostrar_error).
# =====================================================================
set -euo pipefail
umask 077
export LC_ALL=C.UTF-8

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export RAIZ

# Esquemas que Supabase administra. Son las mismas listas que usa su propia
# herramienta ("supabase db dump", archivo supabase-managed.ts, dic-2026).
ESQ_ESTRUCTURA='information_schema|pg_*|_analytics|_realtime|_supavisor|auth|etl|extensions|pgbouncer|realtime|storage|supabase_functions|supabase_migrations|cron|dbdev|graphql|graphql_public|net|pgmq|pgsodium|pgsodium_masks|pgtle|repack|tiger|tiger_data|timescaledb_*|_timescaledb_*|topology|vault'
# En los datos sí van auth, storage y supabase_functions. A diferencia de la
# herramienta de Supabase, aquí se dejan fuera "cron" (nadie salvo Supabase
# puede escribir en cron.job, y la restauración entera fallaría; los
# trabajos van aparte, en cron.sql) y "net" (es una cola de llamadas: al
# restaurarla se volverían a mandar).
ESQ_DATOS='information_schema|pg_*|_analytics|_realtime|_supavisor|etl|extensions|pgbouncer|realtime|supabase_migrations|cron|graphql|graphql_public|net|pgsodium|pgsodium_masks|pgtle|repack|tiger|tiger_data|timescaledb_*|_timescaledb_*|topology|vault'
TABLAS_FUERA='auth.schema_migrations storage.migrations supabase_functions.migrations storage.buckets_vectors storage.vector_indexes'
ROLES_RESERVADOS='anon|authenticated|authenticator|cli_login_.*|dashboard_user|pgbouncer|postgres|service_role|supabase_.*|pgsodium_keyholder|pgsodium_keyiduser|pgsodium_keymaker|pgtle_admin|respaldo'
[ -z "${ROLES_OMITIR:-}" ] || ROLES_RESERVADOS="$ROLES_RESERVADOS|$ROLES_OMITIR"
export ESQ_ESTRUCTURA ESQ_DATOS TABLAS_FUERA ROLES_RESERVADOS

SECRETOS=(BD_SERVIDOR BD_USUARIO BD_CLAVE S3_PUNTO S3_REGION S3_LLAVE_ID S3_LLAVE_SECRETA
  B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE AVISO_URL
  DESTINO_SERVIDOR DESTINO_USUARIO DESTINO_CLAVE DESTINO_S3_PUNTO DESTINO_S3_REGION
  DESTINO_S3_LLAVE_ID DESTINO_S3_LLAVE_SECRETA)

# Al pegar en el iPad se cuelan espacios o un salto de línea al final.
for _v in "${SECRETOS[@]}"; do
  if [ -n "${!_v:-}" ]; then
    _t="${!_v}"
    _t="${_t#"${_t%%[![:space:]]*}"}"; _t="${_t%"${_t##*[![:space:]]}"}"
    printf -v "$_v" '%s' "$_t"
    export "${_v?}"
  fi
done
unset _v _t

paso()  { printf '%s  %s\n' "$(date -u +%H:%M:%S)" "$*"; }
falla() { printf 'FALLA: %s\n' "$*" >&2; exit 1; }

# exige NOMBRE...: esos secretos tienen que estar puestos.
exige() {
  local v faltan=()
  for v in "$@"; do [ -n "${!v:-}" ] || faltan+=("$v"); done
  [ "${#faltan[@]}" -eq 0 ] || falla "faltan estos secretos en el repositorio: ${faltan[*]}"
}

# limpiar_texto: quita del texto de entrada los secretos y lo que va entre comillas.
limpiar_texto() {
  local linea v
  while IFS= read -r linea || [ -n "$linea" ]; do
    for v in "${SECRETOS[@]}"; do
      [ -z "${!v:-}" ] || linea="${linea//"${!v}"/[oculto]}"
    done
    printf '%s\n' "$linea"
  done | sed -E -e 's/"[^"]*"/"..."/g' -e "s/'[^']*'/'...'/g" \
    -e 's#[a-z0-9]+://[^ ]+#[direccion]#g' -e 's/[^ ]+@[^ ]+/[correo]/g' | cut -c1-200
}

# mostrar_error ARCHIVO: pocas líneas, sin las que traen datos.
mostrar_error() {
  [ -s "$1" ] || return 0
  # Las líneas "ERROR : carpeta/archivo: ..." de rclone traen nombres de archivos.
  { grep -aviE 'detail:|detalle:|context:|hint:|statement:|query was|^line |^copy |ERROR : |^[[:space:]]' "$1" || true; } \
    | tail -n 8 | limpiar_texto | sed 's/^/    | /' >&2
}

# callado NOMBRE programa...: lo corre sin que diga nada; si falla, lo cuenta limpio.
callado() {
  local nombre="$1" rc=0; shift
  "$@" >"$REGISTRO/$nombre.txt" 2>&1 || rc=$?
  if [ "$rc" -ne 0 ]; then
    printf 'FALLA en "%s" (codigo %s)\n' "$nombre" "$rc" >&2
    mostrar_error "$REGISTRO/$nombre.txt"
  fi
  return "$rc"
}

# avisar "" | /start | /fail : toca la dirección de healthchecks.io del trabajo.
avisar() {
  [ -n "${AVISO_URL:-}" ] || return 0
  printf 'url = "%s%s"\n' "${AVISO_URL%/}" "$1" \
    | curl -fsS -m 10 --retry 3 -o /dev/null --config - 2>/dev/null \
    || echo "(no se pudo avisar a healthchecks.io; si se repite, el correo de atraso llega solo)"
}

al_salir() {
  local rc=$?
  trap - EXIT
  rm -rf "$TRABAJO"
  if [ "$rc" -eq 0 ]; then avisar ""; paso "TERMINO BIEN"
  else avisar /fail; printf 'TERMINO CON FALLA (codigo %s)\n' "$rc" >&2; fi
  exit "$rc"
}

# empezar "nombre": carpeta de trabajo, aviso de comienzo y aviso al salir.
empezar() {
  TRABAJO="$(mktemp -d "${RUNNER_TEMP:-/tmp}/respaldo.XXXXXX")"
  REGISTRO="$TRABAJO/registro"; mkdir -p "$REGISTRO"
  export TRABAJO REGISTRO
  trap al_salir EXIT
  trap 'exit 143' TERM INT
  # Ninguna falla sin explicación: al menos, en qué línea fue.
  set -E; trap 'printf "FALLA inesperada en %s, linea %s\n" "$(basename "${BASH_SOURCE[0]}")" "$LINENO" >&2' ERR
  [ "${SIN_AVISO:-no}" = si ] || exige AVISO_URL
  avisar /start
  paso "$1"
}

# --- Postgres -----------------------------------------------------------
# La conexión va por el "session pooler" (puerto 5432), que es IPv4, y se
# comprueba el certificado con la raíz de Supabase que está en ca/.
usar_bd() { # usar_bd BD|DESTINO
  local s="$1_SERVIDOR" u="$1_USUARIO" c="$1_CLAVE"
  exige "$s" "$u" "$c"
  export PGHOST="${!s}" PGUSER="${!u}" PGPASSWORD="${!c}"
  export PGPORT="${BD_PUERTO:-5432}" PGDATABASE="${BD_NOMBRE:-postgres}"
  export PGSSLMODE="${BD_SSLMODE:-verify-full}" PGSSLROOTCERT="$RAIZ/ca/supabase-raiz.crt"
  export PGCONNECT_TIMEOUT=30 PGAPPNAME=respaldo
}
# VERBOSITY=sqlstate: si algo falla dice el código, no el dato que lo causó.
sql() { psql -X -q -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -v SHOW_CONTEXT=never "$@"; }

# --- restic (las copias cifradas) ---------------------------------------
usar_restic() {
  exige RESTIC_CLAVE
  if [ -z "${RESTIC_REPOSITORY:-}" ]; then
    exige B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA
    local punto="${B2_PUNTO#https://}"; punto="${punto%/}"
    export RESTIC_REPOSITORY="s3:https://$punto/$B2_BUCKET"
    local region="${punto#s3.}"
    export AWS_DEFAULT_REGION="${B2_REGION:-${region%%.*}}"
  fi
  export AWS_ACCESS_KEY_ID="${B2_LLAVE_ID:-}" AWS_SECRET_ACCESS_KEY="${B2_LLAVE_SECRETA:-}"
  export RESTIC_PASSWORD="$RESTIC_CLAVE" RESTIC_CACHE_DIR="$TRABAJO/cache" RESTIC_PROGRESS_FPS=0
  local rc=0
  restic cat config --retry-lock 15m >"$REGISTRO/abrir.txt" 2>&1 || rc=$?
  [ "$rc" -ne 0 ] || return 0
  if [ "$rc" -eq 10 ] && [ "${CREAR_ALMACEN:-no}" = si ]; then
    callado crear restic init
    paso "almacen de copias creado (solo pasa la primera vez)"
    return 0
  fi
  mostrar_error "$REGISTRO/abrir.txt"
  case "$rc" in
    10) falla "no hay almacen de copias en el bucket. Si es la primera vez, corre 'Respaldo de la base' marcando 'primera vez'. Si no lo es, alguien lo borro: abre RESTAURAR.md, 'Si alguien borro las copias'." ;;
    12) falla "la contraseña de restic (RESTIC_CLAVE) no es la de este almacen." ;;
    *)  falla "no se pudo abrir el almacen de copias (codigo $rc)." ;;
  esac
}
# ultima ETIQUETA: "id fecha" de la copia más nueva de ese tipo (vacío si no hay).
ultima() {
  restic snapshots --host respaldo --tag "$1" --json 2>"$REGISTRO/ultima.txt" \
    | jq -r 'sort_by(.time) | last | if . == null then "" else .id + " " + .time end'
}
guardar() { # guardar ETIQUETA CARPETA
  callado "guardar-$1" restic backup --host respaldo --tag "$1" --group-by host,tags \
    --retry-lock 15m ${RESTIC_HORA:+--time "$RESTIC_HORA"} "$2"
  local info; info="$(ultima "$1")"
  [ -n "$info" ] || falla "restic no enseña la copia que acaba de guardar"
  paso "copia '$1' guardada y cifrada: ${info:0:8}"
  grep -aE '^(Files|Dirs|Added to the repository):?' "$REGISTRO/guardar-$1.txt" | sed 's/^/    /' || true
}

# --- rclone (los archivos de Storage) -----------------------------------
# remoto NOMBRE PREFIJO: arma un "remoto" de rclone solo con variables.
remoto() {
  local n="$1" p="$2_PUNTO" r="$2_REGION" i="$2_LLAVE_ID" s="$2_LLAVE_SECRETA"
  exige "$p" "$r" "$i" "$s"
  local -A o=([TYPE]=s3 [PROVIDER]=Other [ENDPOINT]="${!p}" [REGION]="${!r}" [ACCESS_KEY_ID]="${!i}"
    [SECRET_ACCESS_KEY]="${!s}" [FORCE_PATH_STYLE]=true [LIST_VERSION]=2 [NO_CHECK_BUCKET]=true)
  local k
  for k in "${!o[@]}"; do export "RCLONE_CONFIG_${n}_$k=${o[$k]}"; done
  export RCLONE_CONFIG=/dev/null RCLONE_USE_SERVER_MODTIME=true RCLONE_STATS=0
}
# listar REMOTO: una línea ["ruta",tamaño] por archivo, en orden.
listar() {
  rclone lsjson -R --files-only --no-mimetype --no-modtime "$1" 2>"$REGISTRO/listar.txt" \
    | jq -c '.[] | [.Path, .Size]' 2>/dev/null | LC_ALL=C sort
}
totales() { jq -s -r '"\(length) \(map(.[1]) | add // 0)"' "$1"; }
