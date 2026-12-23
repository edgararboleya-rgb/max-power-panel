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
  # Esto se dice aparte: la línea que lo cuenta trae nombres de archivos y no se enseña.
  ! grep -aqi 'no space left' "$1" || echo "    | se lleno el disco del equipo" >&2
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

# cabe BYTES [ARCHIVOS]: antes de bajar algo, ¿hay sitio en este equipo?
cabe() {
  local libre; libre="$(df --output=avail -B1 "$TRABAJO" | tail -n 1)"
  [ $(( $1 + ${2:-0} * 4096 + 100000000 )) -lt "$libre" ] \
    || falla "no cabe en el disco de este equipo: hay que bajar $(( $1 / 1048576 )) MB y quedan libres $(( libre / 1048576 )) MB"
}
# nota CARPETA NOMBRE: la ruta de una nota del respaldo. Es la menos honda: un
# archivo de la app se puede llamar igual, pero siempre está más adentro.
nota() { find "$1" -name "$2" -type f -printf '%d %p\n' | sort -n | sed -n '1s/^[0-9]* //p'; }

# --- restic (las copias cifradas) ---------------------------------------
# candados: los que estorban a este trabajo. Al que limpia (EXCLUSIVO=si) le
# estorban todos; a los demás, solo los exclusivos.
candados() {
  local c
  { restic list locks --no-lock 2>/dev/null || true; } | while IFS= read -r c; do
    if [ "${EXCLUSIVO:-no}" = si ] || restic cat lock "$c" --no-lock 2>/dev/null | jq -e '.exclusive == true' >/dev/null
    then printf '%s\n' "$c"; fi
  done | LC_ALL=C sort
}
# Un trabajo que muere de golpe deja su candado puesto y restic lo respeta
# para siempre. "unlock" quita solo los de más de 30 minutos. Para los más
# nuevos: un restic vivo cambia su candado por otro cada 5 minutos, así que
# el que sigue igual a los 11 es de un muerto y se quita.
soltar_candados() {
  local antes ahora fin
  restic unlock >"$REGISTRO/soltar.txt" 2>&1 || true
  antes="$(candados)"; [ -n "$antes" ] || return 0
  paso "otro trabajo dejo puesto un candado; se espera para ver si sigue vivo"
  fin=$((SECONDS + ${CANDADO_ESPERA:-660}))
  while [ "$SECONDS" -lt "$fin" ]; do
    sleep "${CANDADO_PAUSA:-20}"
    ahora="$(candados)"
    [ -n "$ahora" ] || return 0
    # Uno nuevo es de alguien vivo: restic esperará su turno (--retry-lock).
    [ -z "$(LC_ALL=C comm -13 <(printf '%s\n' "$antes") <(printf '%s\n' "$ahora"))" ] || return 0
  done
  restic unlock --remove-all >>"$REGISTRO/soltar.txt" 2>&1 || true
  paso "el candado era de un trabajo que murio: quitado"
}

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
  # Solo mirar si existe y si la contraseña abre: para eso no hace falta candado.
  restic cat config --no-lock >"$REGISTRO/abrir.txt" 2>&1 || rc=$?
  if [ "$rc" -eq 0 ]; then
    [ "${SOLO_MIRAR:-no}" = si ] || soltar_candados
    return 0
  fi
  if [ "$rc" -eq 10 ] && [ "${CREAR_ALMACEN:-no}" = si ]; then
    callado crear restic init
    paso "almacen de copias creado (solo pasa la primera vez)"
    return 0
  fi
  mostrar_error "$REGISTRO/abrir.txt"
  case "$rc" in
    10) falla "no hay almacen de copias en el bucket. Si es la primera vez, corre 'Respaldo de la base' marcando 'primera vez'. Si no lo es, alguien lo borro: abre RESTAURAR.md, parte E." ;;
    12) falla "la contraseña de restic (RESTIC_CLAVE) no es la de este almacen. Si nadie la cambio, alguien pudo esconder el archivo de llaves del almacen: RESTAURAR.md, parte E." ;;
    *)  falla "no se pudo abrir el almacen de copias (codigo $rc). Corre este trabajo otra vez; si se repite, RESTAURAR.md, parte E." ;;
  esac
}
# ultima ETIQUETA: "id fecha" de la copia más nueva de ese tipo (vacío si no hay).
# Si no se puede leer, lo dice y devuelve 1 (quien llama decide: "|| exit 1").
ultima() {
  local todas
  todas="$(restic snapshots --no-lock --host respaldo --tag "$1" --json 2>"$REGISTRO/ultima.txt")" \
    || { echo "FALLA: no se pudo leer la lista de copias" >&2; return 1; }
  jq -r 'sort_by(.time) | last | if . == null then "" else .id + " " + .time end' <<<"$todas"
}
# bajar_copia ID CARPETA: la baja entera y comprueba lo escrito.
bajar_copia() {
  local t; t="$(restic snapshots --no-lock --json "$1" 2>"$REGISTRO/tamano.txt" \
    | jq -r '.[0].summary | "\(.total_bytes_processed // 0) \(.total_files_processed // 0)"')" || return 1
  cabe "${t% *}" "${t#* }"
  callado bajar-copia restic restore "$1" --target "$2" --verify --retry-lock 15m
}
guardar() { # guardar ETIQUETA CARPETA [opciones de restic] -> deja su número en COPIA
  local t="$1" c="$2"; shift 2
  callado "guardar-$t" restic backup --host respaldo --tag "$t" --group-by host,tags \
    --retry-lock 15m ${RESTIC_HORA:+--time "$RESTIC_HORA"} "$@" "$c" || return 1
  COPIA="$(sed -n 's/^snapshot \([0-9a-f]*\) saved$/\1/p' "$REGISTRO/guardar-$t.txt")"
  [ -n "$COPIA" ] || { echo "FALLA: restic no dice el numero de la copia que acaba de guardar" >&2; return 1; }
  paso "copia '$t' guardada y cifrada: $COPIA"
  grep -aE '^(Files|Dirs|Added to the repository):?' "$REGISTRO/guardar-$t.txt" | sed 's/^/    /' || true
}

# --- ¿alguien escondió copias? ------------------------------------------
# Quien robe SOLO la llave de Backblaze no puede fabricar ni cambiar copias (van
# firmadas con la contraseña de restic), pero sí elegir cuáles quedan a la vista:
# puede esconderlas, volver a poner las de antes, y tapar algo con basura. Por eso
# nada de lo que se ve se da por bueno solo: cada copia y cada lista dicen algo de
# las de antes, y tiene que cuadrar.
#
# Los horarios de los trabajos 1 y 2: una copia cada 6 y cada 24 horas.
#   MAXIMO: lo más vieja que puede ser la copia anterior sin que sea raro. Es lo que
#     pasa si se pierde UNA corrida (12 y 48 horas) más el retraso que ya se le
#     perdona a GitHub en healthchecks.io (3 y 5 horas).
#   PERDON: cuántas pueden faltar en una semana: en la base, un día entero y dos
#     corridas sueltas; en los archivos, dos días.
#   DIAS_LISTA: lo más vieja que puede ser la última lista: dos domingos y pico.
declare -A CADA=([base]=6 [archivos]=24) MAXIMO=([base]=15 [archivos]=53) PERDON=([base]=6 [archivos]=2)
DIAS_LISTA=16
# La marca es una exclusión que no coincide con nada: queda escrita y firmada en la copia.
A_CIEGAS=/copia-hecha-a-ciegas
# revisar_copias AHORA(en segundos) [NUMERO de una que tiene que estar]: deja en LISTA la
# fecha de la última lista de la limpieza (vacío si no hay), en FALTAN cuántas copias
# desaparecieron, y en AVISO lo que esté mal (vacío si nada).
# Solo la limpieza quita copias, y antes de quitar nada guarda la lista de las que
# van a quedar. Así que en un almacén sano:
#   1. todo lo que dice la última lista sigue ahí;
#   2. cada copia hecha después apunta a la anterior ("parent"), que sigue ahí. Si
#      no hay ninguna lista, nunca se limpió: vale para todas;
#   3. una copia hecha a ciegas (--force, ver guardar_y_mirar) no apunta a ninguna. No
#      puede responder por las de antes, así que la anterior tiene que estar cerca. Si
#      no, bastaría provocar un rojo suelto para cortar la cadena y esconder una semana.
#      Y si no se ve ninguna antes, tampoco vale: lleva la marca A_CIEGAS, así que no
#      es la primera de todas;
#   4. la última lista no es vieja: si no, bastaría esconder las nuevas.
# Si no se puede leer, deja la explicación en PORQUE y devuelve 1.
revisar_copias() {
  local id='' t="$TRABAJO" hueco
  AVISO=''; FALTAN=0; LISTA=''; PORQUE="no se pudo leer la lista de copias"
  restic snapshots --no-lock --host respaldo --json >"$t/copias.json" 2>"$REGISTRO/copias.txt" || return 1
  read -r id LISTA < <(jq -r '[.[] | select(.tags == ["limpieza"])] | max_by(.time) | if . == null then "" else .id + " " + .time end' "$t/copias.json") || true
  printf '%s\n' "${2:-}" | sed '/^$/d' > "$t/deben.txt"
  hueco="$(jq -r --arg marca "$A_CIEGAS" --arg l "${LISTA:0:19}" --argjson m "{\"base\":${MAXIMO[base]},\"archivos\":${MAXIMO[archivos]}}" '
    def s: .time[0:19] + "Z" | fromdate;
    [.[] | select($m[.tags[0] // ""])] | group_by(.tags[0])[] | sort_by(.time) | range(length) as $i
    | (if $i > 0 then .[$i - 1] else null end) as $a | .[$i] | select(.time[0:19] > $l and .parent == null)
    | select(if $a then s - ($a | s) > $m[.tags[0]] * 3600 else (.excludes // [] | index($marca)) end)
    | "no hay copias de \(.tags[0]) \(if $a then "entre el \($a.time[0:16]) y el" else "antes del" end) \(.time[0:16]) UTC (si en ese rato el trabajo no corrio o salio en rojo, es solo eso)"' "$t/copias.json")" || return 1
  if [ -n "$id" ]; then
    PORQUE="no se pudo leer la lista de copias de la ultima limpieza"
    restic dump --no-lock "$id" "$(restic ls --no-lock --json "$id" 2>/dev/null | jq -r 'select(.name=="lista.txt") | .path')" \
      >> "$t/deben.txt" 2>"$REGISTRO/lista.txt" || return 1
  fi
  jq -r --arg l "${LISTA:0:19}" '.[] | select(.time[0:19] > $l) | .parent // empty' "$t/copias.json" >> "$t/deben.txt"
  FALTAN="$(LC_ALL=C comm -23 <(LC_ALL=C sort -u "$t/deben.txt") <(jq -r '.[].id' "$t/copias.json" | LC_ALL=C sort) | wc -l)"
  local desde=$(( $1 - DIAS_LISTA * 86400 ))
  if [ "$FALTAN" -gt 0 ]; then AVISO="faltan $FALTAN copias que nadie debia borrar"
  elif [ -n "$hueco" ]; then AVISO="${hueco%%$'\n'*}"
  elif [ -n "$LISTA" ]; then
    [ "$(date -d "$LISTA" +%s)" -ge "$desde" ] || AVISO="la lista de la ultima limpieza es vieja, del ${LISTA:0:10} (si desde entonces la limpieza no corrio o salio en rojo, es solo eso)"
  elif jq -e --argjson d "$desde" 'any(.[]; .time[0:19] + "Z" | fromdate < $d)' "$t/copias.json" >/dev/null; then
    AVISO="no esta la lista que deja cada limpieza"
  fi
}
# horas_de_mas ETIQUETA FECHA AHORA(en segundos): escribe la edad en horas solo si
# pasa del máximo.
horas_de_mas() {
  local s=$(( $3 - $(date -d "$2" +%s) ))
  [ "$s" -le $(( ${MAXIMO[$1]} * 3600 )) ] || echo $(( s / 3600 ))
}
# pocas_copias AHORA(en segundos): después de revisar_copias y con LISTA. Cuenta, semana por
# semana, TODO lo que va desde la última lista (lo de antes ya se revisó) y, si en alguna
# faltan más de las perdonadas, lo escribe. Contar solo los 7 últimos días no basta: con la
# última lista escondida, la semana anterior quedaría sin contar para siempre.
pocas_copias() {
  local t l hay tocan cual="en la ultima semana" hasta=$1 desde
  l="$(date -d "$LISTA" +%s)"
  while [ "$hasta" -gt "$l" ]; do
    desde=$(( hasta - 7 * 86400 )); [ "$desde" -ge "$l" ] || desde="$l"
    for t in base archivos; do
      hay="$(jq --arg t "$t" --argjson d "$desde" --argjson a "$hasta" \
        '[.[] | select(.tags[0] == $t) | .time[0:19] + "Z" | fromdate | select(. >= $d and . <= $a)] | length' "$TRABAJO/copias.json")"
      tocan=$(( (hasta - desde) / 3600 / ${CADA[$t]} ))
      [ "$hay" -ge $(( tocan - ${PERDON[$t]} )) ] || { echo "$cual solo hay $hay copias de '$t' y tocaban $tocan (si esos dias el trabajo no corrio o salio en rojo, es solo eso)"; return 0; }
    done
    hasta="$desde"; cual="en la semana que termina el $(date -u -d "@$desde" +%F)"
  done
}
# la_de_hoy: la frase que dice si la copia recién hecha sirve. Solo se usa
# cuando algo va mal, y entonces no basta con haberla subido: si taparon los bultos,
# restic la da por guardada y no se puede abrir. Se baja entera y se compara.
la_de_hoy() {
  if (bajar_copia "$COPIA" "$TRABAJO/vuelta") >/dev/null 2>&1; then
    echo "La de hoy si quedo guardada: se bajo otra vez y esta entera."
  else
    echo "OJO: la de hoy se subio, pero al bajarla no esta entera o no cupo en el disco: no cuentes con ella."
  fi
  rm -rf "$TRABAJO/vuelta"
}
# guardar_y_mirar ETIQUETA CARPETA: guarda la copia y DESPUÉS mira que nadie haya
# escondido otras. Pase lo que pase con las viejas, primero se intenta guardar la de hoy.
# Si a la vez algo no se puede leer y algo falta, manda la ALERTA: quien robe la llave puede
# meter basura para que el aviso parezca un rojo suelto.
guardar_y_mirar() {
  local antes='' mal='' aviso='' h otra="Corre este trabajo otra vez; si se repite, RESTAURAR.md, parte E."
  if ! antes="$(ultima "$1" 2>/dev/null)"; then mal="no se pudo leer la lista de copias"
  elif [ "${PRIMERA_VEZ:-no}" = si ]; then :
  elif [ -z "$antes" ]; then aviso="no habia ninguna copia anterior de '$1' (si esta es la primera de todas, solo te falto marcar la casilla)"
  else
    h="$(horas_de_mas "$1" "${antes#* }" "$(date +%s)")"
    [ -z "$h" ] || aviso="la copia anterior de '$1' es de hace $h horas y toca una cada ${CADA[$1]} (si en ese rato el trabajo no corrio o salio en rojo, es solo eso)"
  fi
  if [ -n "$mal" ] || ! guardar "$1" "$2"; then
    ! grep -qs 'already locked' "$REGISTRO/guardar-$1.txt" || falla "${aviso:+ALERTA: $aviso. Ademas, }otro trabajo esta usando las copias. $otra"
    # --force: restic no mira las copias anteriores (sube igual solo lo nuevo).
    paso "se guarda la copia de hoy sin apoyarse en las anteriores"
    local marca=(--exclude "$A_CIEGAS"); [ "${PRIMERA_VEZ:-no}" != si ] || marca=()
    guardar "$1" "$2" --force "${marca[@]}" || falla "${aviso:+ALERTA: $aviso. Ademas, }no se pudo guardar la copia de hoy. $otra"
    mal="${mal:-no se pudo leer la copia anterior}"
  fi
  rm -rf "$2"
  # La que se vio al empezar tiene que seguir ahí al terminar.
  revisar_copias "$(date +%s)" "${antes%% *}" || mal="${mal:-$PORQUE}"
  aviso="$AVISO${AVISO:+${aviso:+; ademas, }}$aviso"
  [ -z "$aviso" ] || falla "ALERTA: $aviso. $(la_de_hoy) Ver RESTAURAR.md, parte E, aunque la siguiente corrida salga verde."
  [ -z "$mal" ] || falla "$mal. $(la_de_hoy) $otra"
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
