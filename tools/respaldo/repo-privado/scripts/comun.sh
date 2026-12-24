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

# --- mirar debajo, en el bucket -----------------------------------------
# Quien robe la llave de Backblaze puede esconder y tapar, pero no borrar lo que queda debajo.
# También puede subir archivos con el nombre, la fecha y las etiquetas que quiera. Por eso lo de aquí
# solo se fía de lo que pone Backblaze: el número de cada cosa que se sube, y la hora en que se subió.
# Lo que se baja se comprueba siempre con lo que lleva dentro (huella). Lo lee versiones.py.

# direccion: la del almacén, con los cuatro valores de Backblaze.
direccion() {
  exige B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA
  local punto="${B2_PUNTO%/}" region
  [[ "$punto" == http* ]] || punto="https://$punto"
  export RESTIC_REPOSITORY="s3:$punto/$B2_BUCKET"
  region="${punto#*://}"; region="${region#s3.}"
  export AWS_DEFAULT_REGION="${B2_REGION:-${region%%.*}}"
}
# bucket: la dirección del bucket del almacén (RESTIC_REPOSITORY), para versiones.py.
bucket() {
  local r="${RESTIC_REPOSITORY:-}"
  [ "${r#s3:}" != "$r" ] || return 1
  r="${r#s3:}"
  export COPIAS_PUNTO COPIAS_BUCKET COPIAS_REGION="${AWS_DEFAULT_REGION:-us-east-1}" COPIAS_LLAVE_ID="${B2_LLAVE_ID:-}" COPIAS_LLAVE_SECRETA="${B2_LLAVE_SECRETA:-}"
  COPIAS_PUNTO="$(sed -E 's#^(https?://[^/]+)/.*#\1#' <<<"$r")"
  COPIAS_BUCKET="${r#"$COPIAS_PUNTO"/}"
}
# versiones CARPETA < RUTAS: baja cada una ("nombre/número"), esté a la vista o debajo. Una que no se
# deje bajar no para a las demás; devuelve 1 si alguna no vino.
versiones() { python3 -I "$RAIZ/scripts/versiones.py" trae "$1" 2>>"$REGISTRO/bajar.txt"; }
huella() { sha256sum < "$1" | cut -c1-64; }

# debajo PREFIJO...: todas las veces que se subió cada archivo de esas carpetas del bucket, en
# $TRABAJO/debajo.json: n, su nombre; hora en que se subió; bytes; ruta para traerlo; debajo, si no
# está a la vista; y del que se ve con ese nombre, tapa, lo que pesa, y vista, su ruta. Solo los
# nombres que pone restic (en cada carpeta, 64 letras y números; y "config") y el del archivo de
# prueba de crear-bucket-b2.sh. Devuelve 1 si no se puede mirar.
debajo() {
  python3 -I "$RAIZ/scripts/versiones.py" lista "$@" >"$TRABAJO/todo.json" 2>"$REGISTRO/debajo.txt" || return 1
  jq -c 'group_by(.n) | map(max_by([.hora, .ultima]) as $v | .[] | select(.borra | not)
      | {n, hora, bytes, ruta: "\(.n)/\(.id)", debajo: (.id != $v.id)} + if $v.borra then {tapa: null, vista: null} else {tapa: $v.bytes, vista: "\($v.n)/\($v.id)"} end)' \
    "$TRABAJO/todo.json" >"$TRABAJO/debajo.json" 2>>"$REGISTRO/debajo.txt"
}
# a_la_vista HORA (después de "debajo"): los nombres que se veían a esa hora.
a_la_vista() {
  jq -r --arg h "${1:0:19}.000Z" 'map(select(.hora <= $h)) | group_by(.n)[] | max_by([.hora, .ultima]) | select(.borra | not) | .n' "$TRABAJO/todo.json"
}

# probar_debajo (después de "debajo"): ¿es verdad que el bucket enseña lo que hay debajo, y que se
# puede traer? Todo lo que se decide mirando debajo, y el rescate, se apoya en eso; si la lista
# callara, "no hay nada escondido" saldría siempre. En estos almacenes siempre hay algo: el
# archivo de prueba que crear-bucket-b2.sh sube y esconde al crear el bucket y, desde la primera
# copia, los candados que restic quita al terminar. Trae uno como lo trae el rescate y comprueba lo
# que lleva dentro (el nombre de un candado es la huella de su contenido). Prueba con los más nuevos y también con los más viejos: quien ensucie el
# bucket con archivos parecidos no puede ponerlos antes que los que ya estaban.
# Dice con qué lo probó. Devuelve 1 si no encuentra ninguno que se vea y se pueda traer.
probar_debajo() {
  local n ruta d="$TRABAJO/probar" que
  jq -r '[.[] | select(.debajo)] | sort_by(.hora)
    | ([.[] | select(.n == "prueba-de-borrado.txt")] | .[:3] + .[3:][-3:]) + ([.[] | select(.n | startswith("locks/"))] | .[:10] + .[10:][-10:])
    | .[] | [.n, .ruta] | @tsv' "$TRABAJO/debajo.json" > "$TRABAJO/probar.txt"
  cut -f2 "$TRABAJO/probar.txt" | versiones "$d" || true
  while IFS=$'\t' read -r n ruta; do
    [ -f "$d/$ruta" ] || continue
    case "$n" in
      locks/*) que="un candado que restic ya quito"; [ "$(huella "$d/$ruta")" = "${n#locks/}" ] || continue ;;
      *)       que="el archivo de prueba escondido"; [ "$(head -c 20 "$d/$ruta")" = prueba ] || continue ;;
    esac
    echo "$que"; return 0
  done < "$TRABAJO/probar.txt"
  return 1
}

# escondido: cuántos archivos de copias, de listas, de llaves o el "config" del almacén tienen
# en el bucket algo debajo: una versión escondida o tapada por otra. En un almacén recién
# estrenado, ninguno: restic solo esconde copias cuando la limpieza quita las que cumplieron
# su tiempo. Por eso esta cuenta dice si de verdad es "la primera vez", cosa que mirando
# solo lo que está a la vista no se puede saber (todo escondido se ve igual que nada).
# Con DESDE (en segundos) cuenta solo lo que se subió después de esa hora: lo que quita la
# limpieza es siempre más viejo que su lista, así que algo escondido de después de la última
# lista no lo escondió ella.
# Lo que decide el trabajo lo decide sobre la lista de copias que leyó (vistas.txt), y esto se mira
# unos segundos después: quien las esconda para esa lectura y las enseñe para esta no puede pasar.
# Por eso cuenta también una copia que está a la vista ahora y no estaba en esa lista.
# No cuenta una cosa: lo mismo subido dos veces (a restic se le corta internet y lo repite), si esa
# copia estaba en la lista y el archivo bueno está a la vista. Se bajan los dos y se comparan.
# Si no se puede mirar, o el bucket no enseña ni lo que tiene que haber debajo, deja escrito por
# qué en $TRABAJO/sin-mirar.txt y devuelve 1. (Una carpeta no guarda lo escondido: es solo para
# las pruebas, que lo apuntan en CARPETA.escondido con la hora de cada copia.)
escondido() {
  local desde="${1:-0}" n ruta vista d="$TRABAJO/pares" filtro
  if [[ "${RESTIC_REPOSITORY:-}" == /* ]]; then
    find "$RESTIC_REPOSITORY.escondido" -type f -newermt "@$desde" 2>/dev/null | wc -l
    return 0
  fi
  echo "no contesta" > "$TRABAJO/sin-mirar.txt"
  bucket || return 1
  debajo config keys/ snapshots/ locks/ prueba-de-borrado.txt || return 1
  probar_debajo >/dev/null || { echo "Backblaze no enseña lo que esta escondido debajo, o no deja traerlo" > "$TRABAJO/sin-mirar.txt"; return 1; }
  [ -e "$TRABAJO/vistas.txt" ] || : > "$TRABAJO/vistas.txt"
  filtro='(reduce ($vistas | split("\n"))[] as $x ({}; .[$x] = true)) as $leidas
    | map(select((.n | test("^(config$|keys/|snapshots/)")) and ((.hora[0:19] + "Z" | try fromdate catch 4102444800) > $d)))
    | map(.leida = ($leidas[.n] or (.n | startswith("keys/"))) | select(.debajo or (.leida | not)))'
  # Con muchas repetidas no se mira una por una: cuentan todas.
  jq -r --argjson d "$desde" --rawfile vistas "$TRABAJO/vistas.txt" "$filtro"' | map(select(.debajo and .leida and .tapa == .bytes))
    | if length > 40 then empty else .[] end | [.n, .ruta, .vista] | @tsv' "$TRABAJO/debajo.json" > "$TRABAJO/pares.txt" || return 1
  rm -rf "$d"; cut -f2,3 "$TRABAJO/pares.txt" | tr '\t' '\n' | versiones "$d" || true
  while IFS=$'\t' read -r n ruta vista; do
    if cmp -s "$d/$vista" "$d/$ruta" && { [ "$n" = config ] || [ "$(huella "$d/$vista")" = "${n#*/}" ]; }; then echo "$ruta"; fi
  done < "$TRABAJO/pares.txt" > "$TRABAJO/iguales.txt"
  jq --argjson d "$desde" --rawfile vistas "$TRABAJO/vistas.txt" --rawfile iguales "$TRABAJO/iguales.txt" \
    "$filtro"' | (reduce ($iguales | split("\n"))[] as $x ({}; .[$x] = true)) as $igual | map(select($igual[.ruta] | not) | .n) | unique | length' "$TRABAJO/debajo.json"
}

usar_restic() {
  exige RESTIC_CLAVE
  [ -n "${RESTIC_REPOSITORY:-}" ] || direccion
  export AWS_ACCESS_KEY_ID="${B2_LLAVE_ID:-}" AWS_SECRET_ACCESS_KEY="${B2_LLAVE_SECRETA:-}"
  export RESTIC_PASSWORD="$RESTIC_CLAVE" RESTIC_CACHE_DIR="$TRABAJO/cache" RESTIC_PROGRESS_FPS=0
  local rc=0
  # Solo mirar si existe y si la contraseña abre: para eso no hace falta candado.
  restic cat config --no-lock >"$REGISTRO/abrir.txt" 2>&1 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo config > "$TRABAJO/vistas.txt"
    [ "${SOLO_MIRAR:-no}" = si ] || soltar_candados
    return 0
  fi
  if [ "$rc" -eq 10 ] && [ "${CREAR_ALMACEN:-no}" = si ]; then
    # La casilla crea el almacén solo en un bucket donde nunca hubo otro. Si el de siempre está
    # escondido, crear uno nuevo encima daría por perdida toda la historia sin decir nada.
    # De paso se prueba aquí, el primer día y antes de guardar nada, que el bucket enseña lo que
    # hay debajo y deja traerlo (probar_debajo): sin eso no habría rescate posible.
    local n; n="$(escondido)" || falla "no se pudo mirar si en el bucket hay algo escondido ($(cat "$TRABAJO/sin-mirar.txt")), y sin eso no se crea un almacen nuevo. Corre este trabajo otra vez, igual que ahora; si se repite, NO SIGAS: RESTAURAR.md, parte G."
    [ "$n" -eq 0 ] || falla "no hay almacen de copias a la vista en el bucket, pero debajo hay uno escondido ($n archivos suyos): no es la primera vez y no se crea otro. RESTAURAR.md, parte E."
    callado crear restic init
    echo config > "$TRABAJO/vistas.txt"
    paso "almacen de copias creado (solo pasa la primera vez; antes se miro que en el bucket no hubiera otro escondido, y que lo escondido se ve y se puede traer de vuelta)"
    return 0
  fi
  mostrar_error "$REGISTRO/abrir.txt"
  case "$rc" in
    10) falla "no hay almacen de copias en el bucket. RESTAURAR.md, parte E. (Si estas poniendo el respaldo en marcha hoy: PASOS-EDGAR.md, parte 8.)" ;;
    12) falla "la contraseña de restic (RESTIC_CLAVE) no es la de este almacen. Si nadie la cambio, alguien pudo esconder el archivo de llaves del almacen: RESTAURAR.md, parte E." ;;
    *)  falla "no se pudo abrir el almacen de copias (codigo $rc). Corre este trabajo otra vez; si se repite, RESTAURAR.md, parte E." ;;
  esac
}
# leer_copias ARCHIVO: todas las copias y listas que se ven, de una sola lectura, en ese archivo. Deja
# en vistas.txt cuáles son: sobre esas decide el trabajo, y "escondido" lo compara con el bucket.
leer_copias() {
  restic snapshots --no-lock --host respaldo --json >"$1" 2>"$REGISTRO/copias.txt" || return 1
  jq -r '"config", (.[] | "snapshots/" + .id)' "$1" > "$TRABAJO/vistas.txt"
}
# ultima ETIQUETA: "id fecha" de la copia más nueva de ese tipo (vacío si no hay). Deja
# además todas las de ese tipo en $TRABAJO/de-ETIQUETA.json.
# Si no se puede leer, lo dice y devuelve 1 (quien llama decide: "|| exit 1").
ultima() {
  leer_copias "$TRABAJO/todas.json" || { echo "FALLA: no se pudo leer la lista de copias" >&2; return 1; }
  jq --arg t "$1" 'map(select(.tags // [] | index($t)))' "$TRABAJO/todas.json" > "$TRABAJO/de-$1.json"
  jq -r 'sort_by(.time) | last | if . == null then "" else .id + " " + .time end' "$TRABAJO/de-$1.json"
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
# Quien robe SOLO la llave de Backblaze puede, en cualquier momento (también a mitad de un
# trabajo), esconder cualquier archivo del almacén, volver a subir uno de antes y tapar
# algo con basura. No puede fabricar ni cambiar copias ni listas (van firmadas con la
# contraseña de restic), ni borrar de verdad, ni tocar GitHub, los avisos o el reloj.
#
# Lo que nunca puede romper callado, sea cual sea la lista que deje a la vista:
#   entre una copia y la siguiente, y entre la última y ahora, no hay más de MAXIMO horas
#   (o ya salió una ALERTA por ese hueco), y en cada semana no faltan más de PERDON.
# Se sostiene así:
#   1. todo lo que nombra la última lista de la limpieza tiene que verse. Lo que ella dio
#      por bueno ya pasó por aquí: antes de escribirla, la limpieza hace esta revisión;
#   2. desde la copia más nueva que nombra esa lista (no desde la hora de la lista: si no,
#      bastaría esconder las más nuevas mientras corre la limpieza) se miran TODAS las que
#      hay, una tras otra: la distancia, cuántas son, y que se vea la que cada una dice que
#      era la anterior ("parent"). Si no hay lista, desde la primera de todas, y esa tiene
#      que demostrar que lo es: o lleva la marca PRIMERA, o una posterior dice con su número
#      que ella es la primera (PRIMERA-es-NUMERO). Esas marcas solo las pone la casilla
#      "primera vez", y solo si en el bucket no hay nada escondido ni tapado (escondido);
#   3. una copia de antes de la lista, más nueva que las que nombra, estaba escondida
#      cuando corrió la limpieza;
#   4. la última lista no es vieja (DIAS_LISTA).
# El perdón de un hueco de verdad (GitHub no corrió) no se guarda suelto: va escrito y
# firmado DENTRO de la copia que lo encontró, y solo vale para ese hueco (AVISADO más el
# número de la copia de antes). Esa copia solo lo lleva si su trabajo sacó la ALERTA.
# Cuál es la anterior lo dice el guion, por su número: restic, si se le deja, la busca un
# instante después, y quien las esconda todas justo ahí haría pasar la copia por la primera.
#
# Las casillas. Quien robe la llave puede preparar el almacén justo antes de que el dueño
# marque una. Por eso una casilla solo acepta lo que deja un percance de verdad y el dueño
# puede ver por sí mismo, y nunca algo que acorte la historia a la vista:
#   - "primera vez" (trabajos 1 y 2) y "primera limpieza" sin lista: solo si no hay nada
#     escondido ni tapado en el bucket;
#   - la casilla de la limpieza, además: un hueco entre dos copias que siguen a la vista y
#     que ya sacó su ALERTA (lleva la marca AVISADO), copias que volvieron a verse después
#     de un rescate, y que la lista sea vieja. Y solo si nada de lo subido desde la última
#     lista está escondido ni tapado: un hueco de verdad es que el trabajo no corrió y no
#     hay copias debajo; uno fabricado escondiéndolas las deja ahí, con su hora.
# Que falten copias, que no haya nada antes de una fecha, un hueco sin su marca o que no
# esté la lista en un almacén que no es nuevo, no lo acepta ninguna casilla (limpiar.sh).
# Y ningún aviso le sugiere al dueño marcar una: dice qué se vio y dónde sigue la guía.
#
# Los horarios de los trabajos 1 y 2: una copia cada 6 y cada 24 horas.
#   MAXIMO: lo que pasa si se pierde UNA corrida (12 y 48 horas) más el retraso que ya se le
#     perdona a GitHub en healthchecks.io (3 y 5 horas).
#   PERDON: cuántas pueden faltar en una semana: en la base, un día entero y dos
#     corridas sueltas; en los archivos, dos días.
#   DIAS_LISTA: lo más vieja que puede ser la última lista: dos domingos y pico.
declare -A CADA=([base]=6 [archivos]=24) MAXIMO=([base]=15 [archivos]=53) PERDON=([base]=6 [archivos]=2)
DIAS_LISTA=16
# Las marcas son exclusiones que no coinciden con nada: quedan escritas y firmadas en la copia.
AVISADO=/hueco-avisado-desde- PRIMERA=/primera-de-todas
# revisar_copias AHORA(en segundos) [NUMERO... de las que tienen que estar]: deja en LISTA
# la fecha de la última lista de la limpieza (vacío si no hay), en FALTAN cuántas copias
# desaparecieron (al menos), y en AVISO lo que esté mal (vacío si nada). Para la casilla de
# la limpieza deja además: en NO_CASILLA, lo que de ese aviso ninguna casilla puede aceptar;
# en ACEPTA, dicho en claro, lo que sí; en MAS_VIEJAS, la copia más vieja que se ve de
# cada tipo; y en DESDE, la hora de la copia más vieja de las que se miran una tras otra (la
# más nueva que nombra la lista): nada subido después puede estar escondido. Mira los dos tipos, base y archivos, y siempre una sola lectura de la lista de
# copias (copias.json). Si no se puede leer, deja la explicación en PORQUE y devuelve 1.
revisar_copias() {
  local id='' t="$TRABAJO" ahora="$1"; shift
  AVISO=''; FALTAN=0; LISTA=''; NO_CASILLA=''; ACEPTA=''; MAS_VIEJAS=''; DESDE=0; PORQUE="no se pudo leer la lista de copias"
  leer_copias "$t/copias.json" || return 1
  read -r id LISTA < <(jq -r '[.[] | select(.tags == ["limpieza"])] | max_by(.time) | if . == null then "" else .id + " " + .time end' "$t/copias.json") || true
  : > "$t/nombra.txt"
  if [ -n "$id" ]; then
    PORQUE="no se pudo leer la lista de copias de la ultima limpieza"
    restic dump --no-lock "$id" "$(restic ls --no-lock --json "$id" 2>/dev/null | jq -r 'select(.name=="lista.txt") | .path')" \
      > "$t/nombra.txt" 2>"$REGISTRO/lista.txt" || return 1
  fi
  jq -r --rawfile nombra "$t/nombra.txt" --arg deben "$*" --arg l "${LISTA:0:19}" --argjson ahora "$ahora" \
    --arg primera "$PRIMERA" --arg avisado "$AVISADO" --argjson dias "$DIAS_LISTA" \
    --argjson plan "{\"base\":[${CADA[base]},${MAXIMO[base]},${PERDON[base]}],\"archivos\":[${CADA[archivos]},${MAXIMO[archivos]},${PERDON[archivos]}]}" '
    def seg: .[0:19] + "Z" | fromdate;
    def juego: map({(.): true}) | add // {};
    def marcas: .excludes // [];
    def hueco: "entre el \(.a.time[0:16]) y el \(.c.time[0:16]) UTC (\((.c.s - .a.s) / 3600 | floor) horas)";
    (map(.id) | juego) as $hay
    | ($nombra | split("\n") | map(select(. != ""))) as $lista | ($lista | juego) as $en
    | map(select($plan[.tags[0] // ""]) | . + {s: (.time | seg)}) as $todas
    # Por tipo: u, la más nueva de las que nombra la lista; nuevas, todas las de después.
    | [("base", "archivos") as $t | [$todas[] | select(.tags[0] == $t)] | sort_by(.s) as $c
        | (map(select($en[.id])) | last) as $u
        | map(select($u == null or .s > $u.s)) as $n
        | {t: $t, nuevas: $n, cadena: ([$u // empty] + $n)} | select(.cadena != [])] as $g
    | ([($lista[], ($g[].nuevas[].parent // empty)) | select($hay[.] | not)] | unique
        + [$deben | split(" ")[] | select(. as $x | any($hay | keys[]; startswith($x)) | not)] | unique | length) as $faltan
    | ([$g[].nuevas[] | select($l != "" and .time[0:19] < $l)] | sort_by(.s)) as $tarde
    # La más vieja de la cadena, si no la nombra la lista, tiene que demostrar que es la primera.
    | [$g[] | .t as $t | .cadena as $c | $c[0]
        | select(($en[.id] | not) and .parent == null and (marcas | index($primera) | not)
            and (any($c[] | marcas[]; . == $primera + "-es-" + $c[0].id) | not))
        | "no hay copias de \($t) antes del \(.time[0:16]) UTC"] as $antes
    # Los huecos de más de MAXIMO horas; "ok" si la copia que lo cierra lleva la marca de que ya avisó.
    | [$g[] | .t as $t | .cadena as $c | range(1; $c | length) as $i | $c[$i - 1] as $a | $c[$i]
        | select(.s - $a.s > $plan[$t][1] * 3600)
        | {t: $t, a: $a, c: ., ok: (marcas | index($avisado + $a.id) != null)}] as $largos
    # Semana por semana hacia atrás, hasta u, que ya se contó en la limpieza que la nombró. Y
    # también desde u hacia delante: esas semanas no se mueven con la hora, y así un aviso no
    # calla solo porque pasen los días. (En estas, la última copia pudo llegar con retraso.)
    # "ok": las que faltan caben en huecos ya avisados (las corridas que no hubo dentro de cada uno).
    | [$g[] | .t as $t | $plan[$t] as [$cada, $max, $perdon] | .cadena[0].s as $ini | .nuevas as $n
        | (($ahora - $ini) / 604800) as $sem
        | ((range(0; $sem | ceil) | [., $ahora - . * 604800, 0]),
           (range(0; $sem | floor) | [$sem - ., $ini + (. + 1) * 604800, ($max - 2 * $cada) * 3600])) as [$k, $h, $tarda]
        | ([$h - 604800, $ini] | max) as $d
        | ($n | map(select(.s > $d and .s <= $h + $tarda)) | length) as $son | (($h - $d) / 3600 / $cada | floor) as $tocan
        | select($son < $tocan - $perdon)
        | [$largos[] | select(.ok and .t == $t) | . as $x
            | {x: $x, n: ([range(1; ($x.c.s - $x.a.s) / 3600 / $cada | round) | $x.a.s + . * $cada * 3600 | select(. > $d and . <= $h)] | length)}
            | select(.n > 0)] as $exp
        | {k: $k, exp: [$exp[].x], ok: ($son + ($exp | map(.n) | add // 0) >= $tocan - $perdon),
           m: "\(if $k == 0 then "en la ultima semana" else "en la semana que termina el \($h | todate[0:10])" end) solo hay \($son) copias de \u0027\($t)\u0027 y tocaban \($tocan)"}]
      as $pocas
    | ($ahora - $dias * 86400) as $viejo
    | [$pocas[] | select(.ok | not)] as $sueltas
    | ([$pocas[] | select(.ok) | .exp[]] | unique_by(.c.id) | sort_by(.c.s)) as $aceptados
    # Cada cosa que está mal: m, cómo se dice; no, si ninguna casilla la puede aceptar; si, cómo se dice al aceptarla.
    | (if $faltan > 0 then [{m: "faltan al menos \($faltan) copias que nadie debia borrar", no: true}]
       else [
        (if $l == "" and any($todas[]; .s < $viejo) then {m: "no esta la lista que deja cada limpieza"} else empty end),
        (if $tarde != [] then {m: "volvieron a verse \($tarde | length) copias que estaban escondidas cuando corrio la ultima limpieza",
            si: "\($tarde | length) copias que volvieron a verse (del \($tarde[0].time[0:16]) al \($tarde[-1].time[0:16]) UTC)"} else empty end),
        (if $antes != [] then {m: ($antes | join("; ademas, ")), no: true} else empty end),
        ([$largos[] | select(.ok | not)] | if . != [] then {m: ("no hay copias de \(.[0].t) \(.[0] | hueco)" + if .[1] then ", y no es el unico hueco (hay \(length - 1) mas)" else "" end), no: true} else empty end),
        (if $sueltas != [] then {m: (($sueltas | min_by(.k) | .m) + ", sin que lo explique un hueco ya avisado"), no: true}
         elif $pocas != [] then {m: (($pocas | min_by(.k) | .m) + " (hueco ya avisado: \($aceptados | map("\(.t) \(hueco)") | join("; ")))"),
            si: ($aceptados | map("un hueco sin copias de \(.t) \(hueco)") | join("; "))} else empty end),
        (if $l != "" and ($l | seg) < $viejo then {m: "la lista de la ultima limpieza es vieja, del \($l[0:10])",
            si: "que la ultima limpieza que salio bien fue la del \($l[0:10])"} else empty end)] end) as $mal
    | $faltan,
      ($mal | map(.m) | join("; ademas, ")),
      ($mal | map(select(.no) | .m) | join("; ")),
      ($mal | map(.si // empty) | join("; ")),
      ([("base", "archivos") as $t | [$todas[] | select(.tags[0] == $t)] | min_by(.s)
          | if . == null then "\($t) ninguna" else "\($t) \(.time[0:10]) (\(.id[0:8]))" end] | join(", ")),
      ([$g[].cadena[0].s] | min // 0)
    ' "$t/copias.json" > "$t/revision.txt" || return 1
  # shellcheck disable=SC2034  # FALTAN, NO_CASILLA, ACEPTA, MAS_VIEJAS y DESDE los usa limpiar.sh
  { read -r FALTAN; read -r AVISO; read -r NO_CASILLA; read -r ACEPTA; read -r MAS_VIEJAS; read -r DESDE; } < "$t/revision.txt" || true
}
# horas_de_mas ETIQUETA FECHA AHORA(en segundos): escribe la edad en horas solo si
# pasa del máximo.
horas_de_mas() {
  local s=$(( $3 - $(date -d "$2" +%s) ))
  [ "$s" -le $(( ${MAXIMO[$1]} * 3600 )) ] || echo $(( s / 3600 ))
}
# ultima_vieja AHORA(en segundos): después de revisar_copias. Entre la última copia de cada
# tipo y ahora tampoco puede haber un hueco. (Que no haya ninguna lo mira cada respaldo.)
ultima_vieja() {
  local t u h
  for t in base archivos; do
    u="$(jq -r --arg t "$t" '[.[] | select(.tags[0] == $t) | .time] | max // ""' "$TRABAJO/copias.json")"
    [ -n "$u" ] || continue
    h="$(horas_de_mas "$t" "$u" "$1")"
    [ -z "$h" ] || { echo "la copia mas nueva de '$t' es del ${u:0:16} UTC, de hace $h horas"; return 0; }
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
# La casilla "primera vez" (PRIMERA_VEZ=si) solo cuenta si en el bucket no hay nada escondido
# ni tapado. Entonces, y solo entonces, la copia lleva firmado cuál es la primera de todas:
# ella misma, o la más vieja que se ve (si la primera corrida salió en rojo y esta la repite).
# Una copia que sube a ciegas, sin poder leer las anteriores, nunca lleva esa marca.
guardar_y_mirar() {
  local antes='' mal='' aviso='' h n='' ahora primera=no marca=() anterior=() otra="Corre este trabajo otra vez; si se repite, RESTAURAR.md, parte E."
  # La misma hora para medir el hueco y para fechar la copia: así las dos cuentas no difieren.
  ahora="$(date +%s)"
  local RESTIC_HORA="${RESTIC_HORA:-$(date -d "@$ahora" '+%F %T')}"
  if ! antes="$(ultima "$1" 2>/dev/null)"; then mal="no se pudo leer la lista de copias"; fi
  # Se mira DESPUÉS de leer la lista: lo que alguien esconda entre medias ya cuenta aquí.
  if [ "${PRIMERA_VEZ:-no}" = si ]; then
    if [ -n "$mal" ]; then paso "la casilla 'primera vez' no cuenta esta vez: no se pudo leer la lista de copias"
    elif ! n="$(escondido)"; then paso "la casilla 'primera vez' no cuenta esta vez: no se pudo mirar si en el bucket hay copias escondidas ($(cat "$TRABAJO/sin-mirar.txt"))"
    elif [ "$n" -gt 0 ]; then paso "la casilla 'primera vez' no cuenta: debajo, en el bucket, hay $n copias o listas escondidas o tapadas, asi que esta no es la primera vez"
    else primera=si; fi
  fi
  if [ -n "$mal" ]; then :
  elif [ -z "$antes" ]; then
    if [ "$primera" = si ]; then
      marca=(--exclude "$PRIMERA")
      paso "con la casilla 'primera vez' se acepto SOLO esto: que esta es la primera copia de '$1' (se miro que en el bucket no hay ninguna escondida ni tapada)"
    else aviso="no habia ninguna copia anterior de '$1'"; fi
  else
    anterior=(--parent "${antes%% *}")
    h="$(horas_de_mas "$1" "${antes#* }" "$ahora")"
    if [ -n "$h" ]; then
      aviso="no hay copias de $1 entre el $(cut -c1-16 <<<"${antes#* }") y el $(date -u -d "@$ahora" +%FT%H:%M) UTC ($h horas; toca una cada ${CADA[$1]})"
      marca=(--exclude "$AVISADO${antes%% *}")
    fi
    if [ "$primera" = si ]; then
      read -r n h < <(jq -r 'min_by(.time) | "\(.id) \(.time[0:10])"' "$TRABAJO/de-$1.json")
      marca+=(--exclude "$PRIMERA-es-$n")
      paso "con la casilla 'primera vez' se acepto SOLO esto: que la primera copia de '$1' es la del $h (${n:0:8}) (se miro que en el bucket no hay ninguna escondida ni tapada)"
    fi
  fi
  # Se dice ya, por si el trabajo se corta antes del final.
  [ -z "$aviso" ] || paso "ALERTA: $aviso"
  if [ -n "$mal" ] || ! guardar "$1" "$2" "${anterior[@]}" "${marca[@]}"; then
    ! grep -qs 'already locked' "$REGISTRO/guardar-$1.txt" || falla "${aviso:+ALERTA: $aviso. Ademas, }otro trabajo esta usando las copias. $otra"
    # --force: restic no mira las copias anteriores (sube igual solo lo nuevo).
    paso "se guarda la copia de hoy sin apoyarse en las anteriores"
    guardar "$1" "$2" --force "${marca[@]}" || falla "${aviso:+ALERTA: $aviso. Ademas, }no se pudo guardar la copia de hoy. $otra"
    mal="${mal:-no se pudo leer la copia anterior}"
  fi
  rm -rf "$2"
  # La que se vio al empezar y la de hoy tienen que verse al terminar.
  revisar_copias "$(date +%s)" ${antes:+"${antes%% *}"} "$COPIA" || mal="${mal:-$PORQUE}"
  # El estreno con un corte de internet: la copia subió a ciegas, sin marca, y lo único que se
  # ve mal es que antes no hay ninguna. Si en el bucket no hay nada escondido ni tapado, eso es
  # verdad y no es una alerta: queda en rojo suelto, y al repetir el trabajo la casilla firma.
  if [ "${PRIMERA_VEZ:-no}" = si ] && [ "$mal" = "no se pudo leer la lista de copias" ] && [ -z "$aviso" ] \
    && [[ "$AVISO" =~ ^no\ hay\ copias\ de\ $1\ antes\ del\ [0-9T:-]+\ UTC$ ]] && n="$(escondido)" && [ "$n" -eq 0 ]; then
    paso "antes de esa copia no hay ninguna de '$1', y se miro que en el bucket no hay nada escondido ni tapado: es el estreno"
    AVISO=''
  fi
  [ -z "$AVISO" ] || paso "ALERTA: $AVISO"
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
