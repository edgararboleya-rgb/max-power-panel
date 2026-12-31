#!/usr/bin/env bash
# =====================================================================
# ensayo.sh — C-P5: EL ENSAYO DE RECUPERACIÓN, EN COPIA Y CON DATOS INVENTADOS.
#
#   PG_BIN=<carpeta con psql, pg_dump, pg_dumpall y pg_restore 17> ./ensayo.sh
#   ./ensayo.sh --limpiar      (borra lo que dejó un ensayo a medias)
#
# Qué demuestra, de punta a punta y sin tocar nada de fuera:
#   1. Monta una base inventada (cp5_origen) con TODAS las capas de hoy y un
#      libro con sustancia (libro.sql).
#   2. La vuelca COMO LA VUELCA EL RESPALDO: con los guiones de
#      tools/respaldo/repo-privado, sin cambiarles una letra.
#   3. La carga en un Postgres VACÍO, en otro servidor (otro puerto y otra
#      carpeta, que este guion arranca y apaga), con el guion del respaldo.
#   4. Corre docs/conta/consultas/huella-del-libro.sql en las dos y exige que
#      salgan IDÉNTICAS fila a fila.
#   5. Comprueba que la copia FUNCIONA: la cadena verifica, los estados dan lo
#      mismo, se postea un asiento nuevo y los candados siguen puestos.
#   6. MUTACIONES: una a una, sobre copias de la restaurada, hace a escondidas
#      una treintena de cambios (un centavo, una línea borrada, un mes
#      reabierto, una guarda vaciada, un permiso de más…) y exige que la
#      huella CAMBIE y que diga dónde. Y con tres cambios que no cambian nada
#      (VACUUM FULL y reindexar; otra zona horaria y otro formato de fechas;
#      volcar y restaurar otra vez) exige que NO cambie.
#   7. Mide cuánto tarda la huella con un libro de varios miles de asientos.
#
# Sale con la tabla de resultados y con código 0 si todo salió bien; 1 si
# algo falla; 2 si no se pudo montar; 3 si falta una herramienta.
#
# Variables (todas opcionales salvo PG_BIN):
#   PG_BIN        carpeta con psql, pg_dump, pg_dumpall y pg_restore de la
#                 versión 17 (la del respaldo; con otra, el respaldo se niega)
#   PGPORT        puerto del banco de pruebas (5433)
#   CP5_SERVIDOR  carpeta con initdb, pg_ctl y postgres 17 (/opt/pg17/bin)
#   CP5_PUERTO    puerto del segundo servidor, el de la copia (5477)
#   CP5_DATOS     su carpeta, del usuario postgres (/var/lib/postgresql/cp5-restaurar)
#   CP5_TMP       dónde van los archivos de trabajo (una carpeta temporal)
#   GRANDE        asientos del libro grande para medir la huella (4000; 0 = no medir)
#   CONSERVAR=1   no borra nada al terminar (para mirar); después, --limpiar
#   BANCO_SU      como en ../correr.sh: el psql de superusuario del banco
#
# Solo crea bases y roles que empiezan por «cp5_». No toca ninguna otra base
# ni para ningún servidor que no haya arrancado él. Todo es inventado.
# =====================================================================
set -uo pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONTA="$(cd "$AQUI/.." && pwd)"
REPO="$(cd "$AQUI/../../.." && pwd)"
DOCS="$REPO/docs/conta"
RESP="$REPO/tools/respaldo/repo-privado"
HUELLA="$DOCS/consultas/huella-del-libro.sql"

PUERTO_BANCO="${PGPORT:-5433}"
PUERTO_COPIA="${CP5_PUERTO:-5477}"
SERVIDOR="${CP5_SERVIDOR:-/opt/pg17/bin}"
DATOS="${CP5_DATOS:-/var/lib/postgresql/cp5-restaurar}"
GRANDE="${GRANDE:-4000}"
ORIGEN=cp5_origen
COPIA=cp5_copia
# Los roles de este ensayo. El banco es compartido: los de otras sesiones no cuentan.
MIOS='anon|authenticated|service_role|editor_sql|postgres|cp5_lector'
export LC_ALL=C.UTF-8
unset PGHOST PGPORT PGUSER PGDATABASE PGPASSWORD PGOPTIONS PGSERVICE 2>/dev/null || true

if [ -n "${BANCO_SU:-}" ]; then read -r -a PSQL_SU <<< "$BANCO_SU"
elif [ "$(id -u)" = "0" ]; then PSQL_SU=(runuser -u postgres -- psql)
else PSQL_SU=(psql -U postgres); fi
como_postgres() { if [ "$(id -u)" = "0" ]; then runuser -u postgres -- "$@"; else "$@"; fi; }

# --- conexiones -------------------------------------------------------
# El superusuario del banco entra por el socket (como ../correr.sh).
su_banco() { "${PSQL_SU[@]}" -X -q -v ON_ERROR_STOP=1 -p "$PUERTO_BANCO" "$@"; }
# El superusuario del segundo servidor, por TCP con la clave de este ensayo.
su_copia() { PGPASSWORD="$CLAVE_SU" "$PG_BIN/psql" -X -q -v ON_ERROR_STOP=1 -h 127.0.0.1 -p "$PUERTO_COPIA" -U postgres "$@"; }
# El usuario que hace de SQL Editor: ed PUERTO BASE [opciones de psql]
ed() { local p="$1" b="$2"; shift 2; PGPASSWORD=editor_sql "$PG_BIN/psql" -X -q -h 127.0.0.1 -p "$p" -U editor_sql -d "$b" "$@"; }

# --- resultados -------------------------------------------------------
declare -a R_ESTADO=() R_NOMBRE=() R_DETALLE=()
FALLAS=0
anota() { R_ESTADO+=("$1"); R_NOMBRE+=("$2"); R_DETALLE+=("${3:-}"); printf '   %-5s %s%s\n' "$1" "$2" "${3:+ — $3}"; }
bien()  { anota ok "$@"; }
mal()   { anota FALLA "$@"; FALLAS=$((FALLAS + 1)); }
dato()  { anota dato "$@"; }
exige() { if [ "$2" = "$3" ]; then bien "$1" "$3"; else mal "$1" "esperaba «$2» y salió «$3»"; fi; }   # exige NOMBRE ESPERADO SALIÓ
casa()  { if grep -qE -- "$2" <<< "$3"; then bien "$1" "$3"; else mal "$1" "salió «$3»"; fi; }           # casa NOMBRE EXPRESIÓN SALIÓ
no_se_pudo() { echo "NO SE PUDO: $*" >&2; exit 2; }
ahora() { date +%s.%N; }
dura()  { awk -v a="$1" -v b="$(ahora)" 'BEGIN { printf "%.1f s", b - a }'; }
corto() { paste -sd';' | sed 's/;/ · /g' | cut -c1-"${1:-400}"; }

# --- la huella --------------------------------------------------------
# huella PUERTO BASE SALIDA [superusuario]: la consulta tal cual, conectado como
# el usuario del SQL Editor y dentro de una transacción de SOLO LECTURA.
huella() {
  if [ "${4:-editor_sql}" = editor_sql ]; then
    PGOPTIONS="-c default_transaction_read_only=on ${HUELLA_OPCIONES:-}" ed "$1" "$2" -At -F '|' -v ON_ERROR_STOP=1 -f "$HUELLA" > "$3" 2> "$3.err" < /dev/null
  else
    PGOPTIONS="-c default_transaction_read_only=on" su_copia -d "$2" -At -F '|' -f "$HUELLA" > "$3" 2> "$3.err" < /dev/null
  fi
}
# distintas A B: «parte|objeto» de cada fila que no es igual en las dos (o que falta en una).
distintas() {
  awk -F'|' 'NR == FNR { a[$1 FS $2] = $0; next }
             { k = $1 FS $2; if (!(k in a)) print k " (solo en la segunda)"; else if (a[k] != $0) print k; delete a[k] }
             END { for (k in a) print k " (solo en la primera)" }' "$1" "$2" | sort
}
# solo_mio < HUELLA: sin las filas de roles de otras sesiones del banco (y, si las hay, sin el resumen que las lleva dentro).
HAY_AJENOS=0
solo_mio() {
  awk -F'|' -v mios="^rol ($MIOS)\$" -v ajenos="$HAY_AJENOS" '
    $1 == "5 se pone a mano" && $2 ~ /^rol / && $2 !~ mios { next }
    ajenos == 1 && $1 == "9 RESUMEN" && $2 == "LO QUE SE PONE A MANO" { next }
    { print }'
}
contra_origen() { solo_mio < "$1" > "$1.mio"; distintas "$W/h-origen.txt" "$1.mio"; }   # contra_origen HUELLA_DE_UNA_COPIA
fila() { grep -F -- "$2|" "$1" | head -n 1 | cut -d'|' -f3; }                            # fila ARCHIVO «parte|objeto» -> su dato
val()  { fila "$1" "$2" | tr ' ' '\n' | sed -n "s/^$3=//p" | head -n 1; }                 # val ARCHIVO «parte|objeto» clave -> su número

# --- volcar y cargar: los guiones del respaldo, tal cual ---------------
# El usuario de solo lectura del respaldo: sql/rol-respaldo.sql con otro nombre
# (el servidor del banco es compartido y el nombre «respaldo» viene fijo).
crear_lector() { sed 's/respaldo/cp5_lector/g' "$RESP/sql/rol-respaldo.sql" | "$@" -At -f - 2> "$W/lector.err" | tail -n 1; }
# Los roles que no son de la app no viajan (el servidor es compartido).
omitir() { "$@" -Atc "select coalesce(string_agg(rolname, '|'), 'nadie') from pg_roles where rolname !~ '^pg_' and rolname not in ('anon', 'authenticated', 'service_role', 'postgres')"; }
# volcar PUERTO BASE CARPETA CLAVE ROLES_QUE_NO_VIAJAN: lo mismo que hace
# scripts/respaldar-base.sh entre «tomando la foto» y «volcado: N tablas»,
# sin restic ni Backblaze.
volcar() {
  ( export PATH="$PG_BIN:$PATH" ROLES_OMITIR="$5"
    # shellcheck disable=SC1091
    source "$RESP/scripts/comun.sh"
    MARCA="$(printf 'cp5-ensayo' | sha256sum | cut -c1-40)"; export MARCA
    export SALIDA="$3"; rm -rf "$SALIDA"; mkdir -p "$SALIDA"
    export PGHOST=127.0.0.1 PGPORT="$1" PGUSER=cp5_lector PGPASSWORD="$4" PGDATABASE="$2" PGSSLMODE=disable PGCONNECT_TIMEOUT=30 PGAPPNAME=respaldo
    cd "$SALIDA"
    sql -v esq_estructura="$ESQ_ESTRUCTURA" -v esq_datos="$ESQ_DATOS" -v tablas_fuera="$TABLAS_FUERA" -f "$RAIZ/sql/respaldo.sql"
    LC_ALL=C comm -23 <(LC_ALL=C sort faltan.txt | sed '/^$/d') tablas.txt > ../fuera.txt
    [ ! -s ../fuera.txt ] || falla "$(wc -l < ../fuera.txt) tabla(s) de la base no entraron en el volcado"
    rm -f faltan.txt
    tablas="$(wc -l < tablas.txt)"
    [ "$(grep -c '^tabla' conteos.tsv)" -eq "$tablas" ] || falla "faltan cuentas de filas"
    filas="$(awk -F'\t' '$1=="tabla"{s+=$3} END{print s+0}' conteos.tsv)"
    [ "$filas" -gt 0 ] || falla "la base salio vacia"
    sha256sum -- * > SHA256SUMS
    paso "volcado: $tablas tablas, $filas filas, $(du -sm . | cut -f1) MB"
  ) < /dev/null
}
# nueva_base NOMBRE: vacía y preparada como un proyecto nuevo de Supabase.
nueva_base() {
  su_copia -d postgres -c "create database $1 template template0 encoding 'UTF8' locale_provider icu icu_locale 'es-MX' locale 'C.UTF-8'" 2> /dev/null \
    || su_copia -d postgres -c "create database $1 template template0 encoding 'UTF8'" || return 1
  su_copia -d "$1" -f "$AQUI/proyecto-nuevo.sql" -f "$CONTA/../seguridad/00-vault-shim.sql" -f "$AQUI/cron-de-mentira.sql"
}
# cargar CARPETA BASE: scripts/cargar-en-postgres.sh tal cual (termina en comparar.sh).
cargar() {
  ( export PATH="$PG_BIN:$PATH" PGHOST=127.0.0.1 PGPORT="$PUERTO_COPIA" PGUSER=postgres PGPASSWORD="$CLAVE_SU" PGDATABASE="$2" PGSSLMODE=disable
    export TRABAJO="$W/trabajo-$2" REGISTRO="$W/trabajo-$2/registro"; rm -rf "$TRABAJO"; mkdir -p "$REGISTRO"
    env -u BD_CLAVE "$RESP/scripts/cargar-en-postgres.sh" "$1" ) < /dev/null
}
# clonar NOMBRE: una copia de la restaurada para estropearla sin tocar la buena.
clonar() {
  su_copia -d postgres -c "drop database if exists $1 with (force)" -c "create database $1 template $COPIA owner editor_sql" \
    -c "alter database $1 set search_path = \"\$user\", public, extensions" > /dev/null 2>&1
}

# --- limpieza ---------------------------------------------------------
servidor_parar() {
  [ -f "$DATOS/.cp5-ensayo" ] || return 0
  if [ -f "$DATOS/pg/postmaster.pid" ]; then
    como_postgres "$SERVIDOR/pg_ctl" -D "$DATOS/pg" -m immediate -w stop > /dev/null 2>&1 || true
  fi
  rm -rf "$DATOS"
}
limpiar() {
  servidor_parar
  su_banco -d postgres -c "drop database if exists $ORIGEN with (force)" > /dev/null 2>&1 || true
  su_banco -d postgres -c "drop role if exists cp5_lector" > /dev/null 2>&1 || true
  [ -z "${W:-}" ] || [ -n "${CP5_TMP:-}" ] || rm -rf "$W"
}
if [ "${1:-}" = "--limpiar" ]; then limpiar; echo "Limpio: sin base $ORIGEN, sin rol cp5_lector y sin el servidor de $DATOS."; exit 0; fi
[ $# -eq 0 ] || { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 64; }

# --- lo que hace falta ------------------------------------------------
falta=""
for p in psql pg_dump pg_dumpall pg_restore; do
  [ -n "${PG_BIN:-}" ] && [ -x "$PG_BIN/$p" ] || falta="$falta $p"
done
if [ -n "$falta" ]; then
  cat >&2 <<EOF
FALTA: en PG_BIN («${PG_BIN:-sin poner}») no están:$falta
El respaldo exige las herramientas de Postgres 17 (con otra versión se niega). Pon en PG_BIN la carpeta
que las tenga, por ejemplo la del paquete postgresql-client-17, y corre otra vez:
    PG_BIN=/usr/lib/postgresql/17/bin $0
EOF
  exit 3
fi
v="$("$PG_BIN/pg_dump" --version | grep -oE '[0-9]+' | head -n 1)"
[ "$v" -ge 17 ] || { echo "FALTA: el pg_dump de PG_BIN es de la versión $v y el respaldo exige la 17." >&2; exit 3; }
for p in initdb pg_ctl postgres; do
  [ -x "$SERVIDOR/$p" ] || { echo "FALTA: $SERVIDOR/$p (el Postgres 17 del segundo servidor; ver ../pg17.sh, o pon CP5_SERVIDOR)." >&2; exit 3; }
done
su_banco -d postgres -Atc "select 1" > /dev/null 2>&1 || { echo "FALTA: el banco de pruebas no contesta en el puerto $PUERTO_BANCO (../pg17.sh lo arranca)." >&2; exit 3; }
[ -e "$DATOS" ] && { echo "Ya existe $DATOS (¿un ensayo a medias?). Corre primero: $0 --limpiar" >&2; exit 2; }
if (exec 3<>"/dev/tcp/127.0.0.1/$PUERTO_COPIA") 2>/dev/null; then echo "El puerto $PUERTO_COPIA está ocupado: pon otro en CP5_PUERTO." >&2; exit 2; fi

if [ -n "${CP5_TMP:-}" ]; then W="$CP5_TMP/ensayo"; rm -rf "$W"; mkdir -p "$W"; else W="$(mktemp -d)"; fi
if [ "${CONSERVAR:-0}" = "1" ]; then
  trap 'echo "(CONSERVAR=1: quedan la base '"$ORIGEN"', el rol cp5_lector, el servidor del puerto '"$PUERTO_COPIA"' y '"$W"'. Para borrarlo todo: '"$0"' --limpiar)"' EXIT
else
  trap limpiar EXIT
fi
T0="$(ahora)"

# =====================================================================
echo "== 1. La base de origen: todas las capas de hoy y un libro inventado"
# =====================================================================
t="$(ahora)"
( cd "$CONTA" && PGPORT="$PUERTO_BANCO" BANCO_SU="${BANCO_SU:-}" ./correr.sh "$ORIGEN" 03-storage-simulacro.sql \
    "$DOCS/c1-plan-de-cuentas.sql" "$DOCS/c2-libro.sql" "$DOCS/c3-puentes.sql" 06-produccion-facturas.sql \
    "$DOCS/c4-estados.sql" "$DOCS/c6-banco.sql" 05-puentes-correr.sql ) > "$W/montar.log" 2>&1 < /dev/null \
  || { tail -n 8 "$W/montar.log" >&2; no_se_pudo "montar las capas c1 a c6 (ver $W/montar.log)"; }
# Lo que en Supabase es de fábrica o se enciende en el panel: Vault, pg_net y pg_cron.
for f in "$CONTA/../seguridad/00-vault-shim.sql" "$AQUI/cron-de-mentira.sql"; do
  su_banco -d "$ORIGEN" -f "$f" >> "$W/montar.log" 2>&1 || no_se_pudo "cargar $(basename "$f")"
done
for c in c7-plaid s1-mfa p1-stripe c8-contador c9-cierre c10-costo-obra c11-emision c12-wip c13-cedula c14-subs c15-nomina c16-tablero c17-bandeja c18-fiscal; do
  ed "$PUERTO_BANCO" "$ORIGEN" -1 -v ON_ERROR_STOP=1 -o /dev/null -f "$DOCS/$c.sql" >> "$W/montar.log" 2>&1 < /dev/null \
    || { tail -n 8 "$W/montar.log" >&2; no_se_pudo "pegar $c.sql"; }
done
# Una base con historia: columnas que se añadieron y se quitaron (dejan hueco
# en la numeración interna de las columnas; en la copia restaurada no lo hay).
ed "$PUERTO_BANCO" "$ORIGEN" -v ON_ERROR_STOP=1 >> "$W/montar.log" 2>&1 <<'SQL' || no_se_pudo "poner y quitar las columnas de prueba"
alter table public.asiento_lineas add column cp5_quitada int;
alter table public.asiento_lineas drop column cp5_quitada;
alter table public.movimientos_banco add column cp5_quitada text;
alter table public.movimientos_banco drop column cp5_quitada;
SQL
ed "$PUERTO_BANCO" "$ORIGEN" -v ON_ERROR_STOP=1 -f "$AQUI/libro.sql" > "$W/libro.log" 2>&1 < /dev/null \
  || { tail -n 8 "$W/libro.log" >&2; no_se_pudo "sembrar el libro (ver $W/libro.log)"; }
# Como en producción, la base tiene su usuario de solo lectura para el respaldo.
CLAVE_LECTOR="$(crear_lector su_banco -d "$ORIGEN")"
[ -n "$CLAVE_LECTOR" ] || { cat "$W/lector.err" >&2; no_se_pudo "crear el usuario de solo lectura cp5_lector en el banco"; }
LIBRO="$(grep '^LIBRO ' "$W/libro.log" | tail -n 1)"
PIEZAS="$(ed "$PUERTO_BANCO" "$ORIGEN" -Atc "select format('tablas=%s vistas=%s funciones=%s triggers=%s policies=%s tareas_programadas=%s columnas_quitadas=%s',
  (select count(*) from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r'),
  (select count(*) from pg_class where relnamespace = 'public'::regnamespace and relkind = 'v'),
  (select count(*) from pg_proc where pronamespace = 'public'::regnamespace),
  (select count(*) from pg_trigger t join pg_class c on c.oid = t.tgrelid where c.relnamespace = 'public'::regnamespace and not t.tgisinternal),
  (select count(*) from pg_policy p join pg_class c on c.oid = p.polrelid where c.relnamespace = 'public'::regnamespace),
  (select count(*) from cron.job),
  (select count(*) from pg_attribute a join pg_class c on c.oid = a.attrelid where c.relnamespace = 'public'::regnamespace and a.attisdropped))")"
dato "origen montado ($(dura "$t"))" "$PIEZAS"
casa "el libro inventado tiene sustancia (tres períodos cerrados, dos conciliaciones, un reverso, una factura anulada, un cargo sin casar)" \
  '^LIBRO asientos=1[0-9]{2} lineas=[0-9]{3} cerrados=3 cierres=3 conciliaciones_confirmadas=2 banco_casados=[0-9]{3} banco_pendientes=1 reversos=1 facturas_emitidas=2 facturas_anuladas=1$' "$LIBRO"
exige "en el origen la cadena verifica (la función de la app)" "10 de 10" \
  "$(ed "$PUERTO_BANCO" "$ORIGEN" -Atc "select count(*) filter (where ok) || ' de ' || count(*) from fn_verificar_cadena()")"

# =====================================================================
echo "== 2. La huella es de solo lectura y una sola sentencia"
# =====================================================================
sin_comentarios="$(sed -E 's/--.*$//' "$HUELLA")"
exige "huella: una sola sentencia" "1" "$(printf '%s' "$sin_comentarios" | grep -o ';' | wc -l | tr -d ' ')"
exige "huella: no crea, cambia ni borra (ni una palabra de escribir)" "0" \
  "$(printf '%s' "$sin_comentarios" | grep -ciE '\<(insert|update|delete|create|alter|drop|truncate|grant|revoke|copy|call|do|nextval|setval|lock)\>' | tr -d ' ')"
exige "huella: no llama a ninguna función de la app" "0" \
  "$(printf '%s' "$sin_comentarios" | grep -oE "\<(public\.)?(fn|trg)_[a-z0-9_]+ *\(" | wc -l | tr -d ' ')"
t="$(ahora)"
huella "$PUERTO_BANCO" "$ORIGEN" "$W/h-origen-entera.txt" || { head -n 5 "$W/h-origen-entera.txt.err" >&2; no_se_pudo "correr la huella en el origen"; }
t_origen="$(dura "$t")"
AJENOS="$(grep -E '^5 se pone a mano\|rol ' "$W/h-origen-entera.txt" | cut -d'|' -f2 | grep -vxE "rol ($MIOS)" | corto)"
if [ -n "$AJENOS" ]; then
  HAY_AJENOS=1
  dato "el banco es compartido: hay roles de otras sesiones, que no son de este ensayo y no se comparan" "$AJENOS"
fi
solo_mio < "$W/h-origen-entera.txt" > "$W/h-origen.txt"
dato "huella del origen ($t_origen, en transacción de solo lectura, como el SQL Editor)" \
  "$(wc -l < "$W/h-origen-entera.txt" | tr -d ' ') filas; TOTAL $(grep -F '9 RESUMEN|HUELLA TOTAL|' "$W/h-origen.txt" | cut -d'|' -f4 | cut -c1-16)…"
# Fuera de la parte 6 (que solo informa), cada dato es «clave=valor» con números,
# marcas o palabras fijas, y cada huella son 64 letras hexadecimales.
exige "huella: solo conteos y huellas (filas con otro formato; filas con un nombre o un monto del libro inventado)" "0; 0" \
  "$(grep -vE '^6 ' "$W/h-origen.txt" | awk -F'|' '$3 !~ /^([a-z_]+=[A-Za-z0-9_.,~-]+( |$))+$/ || $4 !~ /^([0-9a-f]{64}|-)$/' | wc -l | tr -d ' '); $(cut -d'|' -f3,4 "$W/h-origen.txt" | grep -cE '[0-9]\.[0-9]{2}([^0-9]|$)|ZZ|cp5|Inventad|invalid|Brien|ñand' | tr -d ' ')"

# =====================================================================
echo "== 3. Volcar como vuelca el respaldo (guiones de tools/respaldo, sin tocar)"
# =====================================================================
t="$(ahora)"
OMITIR="$(omitir su_banco -d postgres)"
if volcar "$PUERTO_BANCO" "$ORIGEN" "$W/copia" "$CLAVE_LECTOR" "$OMITIR" > "$W/volcar.log" 2>&1; then
  bien "volcado con sql/respaldo.sql y scripts/volcar.sh ($(dura "$t"))" "$(grep -o 'volcado: .*' "$W/volcar.log" | tail -n 1)"
else
  tail -n 8 "$W/volcar.log" >&2; no_se_pudo "volcar el origen (ver $W/volcar.log)"
fi
dato "lo que la copia lleva aparte, para poner a mano" \
  "cron.sql: $(grep -c '^select cron.schedule' "$W/copia/cron.sql") tareas · vault-nombres.txt: $(grep -c . "$W/copia/vault-nombres.txt") nombres · ajustes de roles que viajan comentados en roles.sql: $(grep -c '^-- ALTER ROLE .* SET ' "$W/copia/roles.sql")"

# =====================================================================
echo "== 4. Un Postgres vacío, en otro servidor, y cargar la copia con el guion del respaldo"
# =====================================================================
t="$(ahora)"
install -d -o postgres -g postgres -m 700 "$DATOS" 2>/dev/null || { mkdir -p "$DATOS" && chmod 700 "$DATOS"; }
touch "$DATOS/.cp5-ensayo"
como_postgres "$SERVIDOR/initdb" -D "$DATOS/pg" --auth-local=peer --auth-host=scram-sha-256 -E UTF8 --locale=C.UTF-8 -U postgres > "$W/initdb.log" 2>&1 \
  || { tail -n 5 "$W/initdb.log" >&2; no_se_pudo "crear el segundo servidor en $DATOS"; }
# A propósito con OTRA zona horaria y OTRO formato de fechas que el banco: la
# huella tiene que dar lo mismo igual.
como_postgres tee -a "$DATOS/pg/postgresql.conf" > /dev/null <<EOF
port = $PUERTO_COPIA
listen_addresses = '127.0.0.1'
unix_socket_directories = '$DATOS'
max_connections = 30
shared_buffers = 128MB
fsync = off
synchronous_commit = off
full_page_writes = off
max_wal_size = 512MB
timezone = 'America/New_York'
datestyle = 'sql, dmy'
intervalstyle = 'sql_standard'
EOF
como_postgres "$SERVIDOR/pg_ctl" -D "$DATOS/pg" -l "$DATOS/servidor.log" -w start > "$W/arranque.log" 2>&1 \
  || { tail -n 5 "$DATOS/servidor.log" >&2; no_se_pudo "arrancar el segundo servidor"; }
CLAVE_SU="$(head -c 18 /dev/urandom | od -An -tx1 | tr -d ' \n')"
como_postgres psql -X -q -v ON_ERROR_STOP=1 -h "$DATOS" -p "$PUERTO_COPIA" -d postgres > /dev/null <<EOF || no_se_pudo "poner la clave del segundo servidor"
alter role postgres password '$CLAVE_SU';
EOF
nueva_base "$COPIA" > "$W/nueva.log" 2>&1 || { tail -n 5 "$W/nueva.log" >&2; no_se_pudo "preparar la base vacía"; }
dato "segundo servidor listo ($(dura "$t"))" \
  "$(su_copia -d "$COPIA" -Atc "select 'Postgres ' || current_setting('server_version') || ', puerto ' || current_setting('port') || ', zona ' || current_setting('TimeZone') || ', fechas ' || current_setting('DateStyle') || ', orden de texto ' || (select coalesce(datlocale, datcollate) from pg_database where datname = current_database())")"
t="$(ahora)"
if cargar "$W/copia" "$COPIA" > "$W/cargar.log" 2>&1 && grep -q 'base restaurada IGUAL' "$W/cargar.log"; then
  bien "cargada con scripts/cargar-en-postgres.sh; su comparación (comparar.sh) dice ($(dura "$t"))" "$(grep -o 'base restaurada IGUAL.*' "$W/cargar.log")"
else
  tail -n 12 "$W/cargar.log" >&2; mal "cargar la copia con scripts/cargar-en-postgres.sh" "$(tail -n 1 "$W/cargar.log")"
  no_se_pudo "cargar la copia (ver $W/cargar.log)"
fi
# Recién cargada en un Postgres cualquiera, sin los permisos que Supabase tiene de fábrica sobre auth, storage y extensions, nada se deja usar.
dato "NO VOLVIÓ SOLO: los permisos de fábrica de auth, storage y extensions (en un proyecto de Supabase ya están; en un Postgres cualquiera, no)" \
  "antes de ponerlos, select es_dueno() contesta: $(ed "$PUERTO_COPIA" "$COPIA" -Atc "select es_dueno()" 2>&1 | head -n 1)"
su_copia -d "$COPIA" -f "$AQUI/de-fabrica.sql" > "$W/fabrica.log" 2>&1 || no_se_pudo "poner los permisos de fábrica (de-fabrica.sql)"

# =====================================================================
echo "== 5. La huella, en el origen y en la copia recién restaurada"
# =====================================================================
huella "$PUERTO_COPIA" "$COPIA" "$W/h-recien.txt" || { head -n 5 "$W/h-recien.txt.err" >&2; no_se_pudo "correr la huella en la copia"; }
d="$(contra_origen "$W/h-recien.txt")"
exige "HUELLA TOTAL idéntica (origen y copia recién restaurada)" \
  "$(grep -F '9 RESUMEN|HUELLA TOTAL|' "$W/h-origen.txt")" "$(grep -F '9 RESUMEN|HUELLA TOTAL|' "$W/h-recien.txt")"
exige "HUELLA DE LOS MESES CERRADOS idéntica" \
  "$(grep -F '9 RESUMEN|HUELLA DE LOS MESES CERRADOS|' "$W/h-origen.txt")" "$(grep -F '9 RESUMEN|HUELLA DE LOS MESES CERRADOS|' "$W/h-recien.txt")"
exige "partes 1 a 4 idénticas fila a fila ($(grep -cE '^[1-4] ' "$W/h-origen.txt") filas: libro, cadena, tablas y estructura)" "" "$(grep -E '^[1-4] ' <<< "$d" | corto)"
# Lo que NO volvió solo: la parte 5 dice exactamente qué.
NO_VOLVIO="$(grep -E '^5 ' <<< "$d" | cut -d'|' -f2)"
while IFS= read -r o; do
  [ -n "$o" ] || continue
  o2="${o% (solo en la *}"
  dato "NO VOLVIÓ SOLO: $o2" "origen: $(fila "$W/h-origen.txt" "5 se pone a mano|$o2") · copia: $(fila "$W/h-recien.txt" "5 se pone a mano|$o2" | sed 's/^$/(no está)/')"
done <<< "$NO_VOLVIO"
exige "lo que no volvió solo es justo lo que se sabía (parte 5)" \
  "rol authenticated · rol cp5_lector · secretos del Vault (solo los nombres) · tareas programadas (cron)" "$(corto <<< "$NO_VOLVIO")"
# Y lo que dice la app recién restaurada, antes de tocar nada.
ed "$PUERTO_BANCO" "$ORIGEN" -f "$AQUI/estados.sql" > "$W/e-origen.txt" 2> "$W/e-origen.err" < /dev/null || no_se_pudo "leer los estados del origen"
ed "$PUERTO_COPIA" "$COPIA" -f "$AQUI/estados.sql" > "$W/e-recien.txt" 2> "$W/e-recien.err" < /dev/null || no_se_pudo "leer los estados de la copia"
exige "recién restaurada, los estados financieros ya dicen lo mismo que en el origen ($(grep -c '^estado' "$W/e-origen.txt") estados)" "" \
  "$(diff <(grep '^estado' "$W/e-origen.txt") <(grep '^estado' "$W/e-recien.txt") | grep '^[<>]' | corto 400)"
# Las marcas que guardan c2, c4 y c6 quedan viejas con cualquier restauración:
# sus tres controles salen en rojo hasta que se vuelven a sellar.
rojos="$(comm -13 <(grep '^rojo' "$W/e-origen.txt" | sort) <(grep '^rojo' "$W/e-recien.txt" | sort) | cut -c6- | corto 600)"
exige "recién restaurada, los controles de la app que pasan a rojo son justo los de las marcas guardadas (c2, c4 y c6)" \
  "fn_banco_control|cuadre: protecciones del banco · fn_estados_control|cuadre: protecciones de c4 · fn_verificar_cadena|triggers" "$rojos"
dato "NO VOLVIÓ SOLO: las marcas guardadas del libro (c2), de los estados (c4) y del banco (c6)" \
  "recién restaurada salen en rojo: $rojos — y es lo esperado: se resellan DESPUÉS de ver que la huella es la misma"

# =====================================================================
echo "== 6. Lo que se pone a mano después de restaurar, y la huella otra vez"
# =====================================================================
# 6.1 las tareas programadas: el archivo cron.sql de la copia, pegado como en el SQL Editor
ed "$PUERTO_COPIA" "$COPIA" -v ON_ERROR_STOP=1 -o /dev/null -f "$W/copia/cron.sql" > "$W/mano.log" 2>&1 < /dev/null || mal "pegar cron.sql de la copia" "$(tail -n 1 "$W/mano.log")"
# 6.2 los secretos del Vault: la copia solo trae los nombres; el valor se pone nuevo
while IFS= read -r n; do
  [ -n "$n" ] || continue
  ed "$PUERTO_COPIA" "$COPIA" -v ON_ERROR_STOP=1 -v nombre="$n" -o /dev/null >> "$W/mano.log" 2>&1 <<'SQL' || mal "poner el secreto $n" "$(tail -n 1 "$W/mano.log")"
select vault.create_secret(replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''), :'nombre');
SQL
done < "$W/copia/vault-nombres.txt"
# 6.3 el ajuste del rol de la app que c4 pone al pegarse (en roles.sql viaja comentado)
ed "$PUERTO_COPIA" "$COPIA" -v ON_ERROR_STOP=1 -c "alter role authenticated set jit = off" >> "$W/mano.log" 2>&1 || mal "alter role authenticated set jit = off" "$(tail -n 1 "$W/mano.log")"
# 6.4 el usuario de solo lectura del respaldo, para que la base nueva se siga copiando
CLAVE_LECTOR2="$(crear_lector su_copia -d "$COPIA")"
[ -n "$CLAVE_LECTOR2" ] || mal "crear el usuario del respaldo en la base nueva (sql/rol-respaldo.sql)" "$(tail -n 1 "$W/lector.err")"
# 6.5 las marcas guardadas: se vuelven a sellar DESPUÉS de ver que la huella es la misma
sello="$(ed "$PUERTO_COPIA" "$COPIA" -Atc "select 'libro ' || fn_libro_huellas_sellar('restauracion') || ', estados ' || fn_estados_huellas_sellar() || ', banco ' || fn_banco_huellas_sellar()" 2>&1)"
casa "a mano: cron.sql, los secretos, el ajuste de authenticated, el usuario del respaldo, y resellar las marcas (fn_libro_huellas_sellar, fn_estados_huellas_sellar, fn_banco_huellas_sellar)" \
  '^libro [0-9]+, estados [0-9]+, banco [0-9]+$' "$sello"
huella "$PUERTO_COPIA" "$COPIA" "$W/h-copia.txt" || no_se_pudo "correr la huella en la copia"
d="$(contra_origen "$W/h-copia.txt")"
exige "con lo de a mano puesto, partes 1 a 5 y el resumen IDÉNTICOS fila a fila ($(grep -cvE '^6 ' "$W/h-origen.txt") filas)" "" "$(grep -vE '^6 ' <<< "$d" | corto)"
dato "parte 6 (solo informa), filas distintas entre el origen y la copia" "$(grep -E '^6 ' <<< "$d" | cut -d'|' -f2 | corto 600)"
exige "restaurada y resellada, la cadena verifica con la función de la app" "10 de 10" \
  "$(ed "$PUERTO_COPIA" "$COPIA" -Atc "select count(*) filter (where ok) || ' de ' || count(*) from fn_verificar_cadena()" 2>&1)"
ed "$PUERTO_COPIA" "$COPIA" -f "$AQUI/estados.sql" > "$W/e-copia.txt" 2> "$W/e-copia.err" < /dev/null || no_se_pudo "leer los estados de la copia"
exige "los estados financieros y los controles de cada capa dicen lo mismo, línea a línea ($(grep -c '^estado' "$W/e-origen.txt") estados, $(grep -c '^control' "$W/e-origen.txt") controles)" "" \
  "$(diff <(grep -v '^$' "$W/e-origen.txt") <(grep -v '^$' "$W/e-copia.txt") | grep '^[<>]' | corto 500)"
exige "en la copia, el sello del mayor de cada mes cerrado, recalculado, es el guardado" "3 de 3" \
  "$(grep -c '^estado sello del mayor .*igual al guardado' "$W/e-copia.txt") de $(grep -c '^estado sello del mayor' "$W/e-copia.txt")"
# La misma huella mirada de otra manera: no depende de quién la corre.
huella "$PUERTO_COPIA" "$COPIA" "$W/h-super.txt" superusuario
exige "la huella da lo mismo corrida por el superusuario (partes 1 a 5)" "" "$(distintas "$W/h-copia.txt" "$W/h-super.txt" | grep -vE '^6 ' | corto)"

# Los números de la copia buena, para decir en cada prueba cuánto tiene que salir.
B="$W/h-copia.txt"
n_asi="$(val "$B" '2 cadena|enlaces' asientos)";            n_lin="$(val "$B" '3 tablas|public.asiento_lineas' filas)"
n_pos="$(val "$B" '2 cadena|último sello' posicion)";       n_cer="$(val "$B" '9 RESUMEN|HUELLA DE LOS MESES CERRADOS' periodos_cerrados)"
d_asi="$(val "$B" '1 libro por período|2026-12' asientos)"; d_lin="$(val "$B" '1 libro por período|2026-12' lineas)"
n_usu="$(val "$B" '3 tablas|auth.users (solo id y correo)' filas)"
f_n="$(val "$B" '4 estructura|funciones' n)";               f_sd="$(val "$B" '4 estructura|funciones' security_definer)"
t_n="$(val "$B" '4 estructura|triggers' n)";                v_n="$(val "$B" '4 estructura|vistas' n)"
r_t="$(val "$B" '4 estructura|seguridad por fila (RLS)' tablas)"
p_n="$(val "$B" '4 estructura|policies' n)";                ps_n="$(val "$B" '4 estructura|policies de Storage' n)"
a_n="$(val "$B" '4 estructura|permisos de anon' permisos)"
i_n="$(val "$B" '4 estructura|indices' n)";                 i_u="$(val "$B" '4 estructura|indices' unicos)"
c_n="$(val "$B" '5 se pone a mano|tareas programadas (cron)' filas)"
s_n="$(val "$B" '5 se pone a mano|secretos del Vault (solo los nombres)' filas)"
for x in "$n_asi" "$n_lin" "$n_pos" "$n_cer" "$d_asi" "$d_lin" "$n_usu" "$f_n" "$f_sd" "$t_n" "$v_n" "$r_t" "$p_n" "$ps_n" "$a_n" "$i_n" "$i_u" "$c_n" "$s_n"; do
  [[ "$x" =~ ^[0-9]+$ ]] || no_se_pudo "leer los números de la huella de la copia"
done

# =====================================================================
echo "== 7. La copia restaurada FUNCIONA y los candados siguen puestos"
# =====================================================================
clonar cp5_uso || no_se_pudo "copiar la restaurada"
ed "$PUERTO_COPIA" cp5_uso -f "$AQUI/funciona.sql" > "$W/funciona.txt" 2>&1 < /dev/null
# prueba NOMBRE: lo que salió debajo de «== NOMBRE», en una línea.
prueba() { awk -v n="== $1" '$0 == n { d = 1; next } /^== / { d = 0 } d && NF' "$W/funciona.txt" | grep -vE '^(CONTEXT|DETAIL|HINT|LINE|QUERY|STATEMENT| )' | paste -sd' ' | sed -E 's/psql:[^ ]+:[0-9]+: //g' | cut -c1-220; }
# espera NOMBRE EXPRESIÓN: lo que salió tiene que casar con la expresión.
espera() { casa "$1" "$2" "$(prueba "$1")"; }
espera "el dueño entra y ve su libro" "^es_dueno=true asientos=$n_asi lineas=$n_lin\$"
espera "el dueño postea un asiento nuevo por la puerta normal" '^numero=2026-[0-9]{6}$'
espera "el asiento nuevo sigue la numeración y la cadena" '^asientos=1 de más; posición 1 después de la última; enlaza=true$'
espera "el dueño clasifica el cargo del banco que estaba pendiente" '^movimiento=casado con_asiento=true$'
espera "una numeración automática (identidad) no repite número" '^hito nuevo con id positivo y libre$'
espera "la revisión del cierre de diciembre corre" '^controles=[1-9][0-9]*$'
espera "CANDADO el dueño no puede cambiar un asiento posteado" '^ERROR: '
espera "CANDADO el SQL Editor no puede cambiar un asiento posteado" '^ERROR: .*no se edita'
espera "CANDADO el SQL Editor no puede cambiar un centavo de una línea" '^ERROR: .*no se edita'
espera "CANDADO el SQL Editor no puede borrar una línea" '^ERROR: .*no se edita ni se borra'
espera "CANDADO el SQL Editor no puede vaciar el libro" '^ERROR: '
espera "CANDADO el dueño no puede postear en un mes cerrado" '^ERROR: .*2026-10.*cerrado'
espera "CANDADO el SQL Editor no puede meter un asiento directo en un mes cerrado" '^ERROR: .*cerrado'
espera "CANDADO un mes cerrado no se reabre a mano" '^ERROR: '
espera "CANDADO quien no ha entrado (anon) no lee el libro" '^(ERROR: .*permission denied|anon ve 0 asientos$)'
espera "CANDADO quien no ha entrado (anon) no puede postear" '^ERROR: '
espera "CANDADO alguien del equipo (no dueño) no ve ningún asiento" '^el equipo ve 0 asientos y 0 líneas$'
espera "CANDADO alguien del equipo (no dueño) no puede postear" '^ERROR: '
espera "después de todo, la cadena verifica con la función de la app" '^contadores=true cuadre=true cuentas=true enlace=true hash=true numeracion=true periodos=true permisos=true reversos=true triggers=true$'
# Y la huella de la copia ya usada dice dónde se trabajó: diciembre sí, los meses cerrados no.
huella "$PUERTO_COPIA" cp5_uso "$W/h-uso.txt"
d="$(distintas "$W/h-copia.txt" "$W/h-uso.txt" | grep -vE '^6 ')"
if grep -qxF '1 libro por período|2026-12' <<< "$d" && grep -qxF '9 RESUMEN|HUELLA TOTAL' <<< "$d" \
   && ! grep -qE '^1 libro por período\|2026-(09|10|11)|HUELLA DE LOS MESES CERRADOS' <<< "$d"; then
  bien "después de trabajar en diciembre, cambia la huella de diciembre y la TOTAL, y NO la de los meses cerrados" "$(grep -vE '^9 ' <<< "$d" | corto 300)"
else
  mal "después de trabajar en diciembre, cambia la huella de diciembre y la TOTAL, y NO la de los meses cerrados" "cambió: $(corto 300 <<< "$d")"
fi
su_copia -d postgres -c "drop database if exists cp5_uso with (force)" > /dev/null 2>&1

# =====================================================================
echo "== 8. MUTACIONES: cada cambio a escondidas tiene que cambiar la huella y decir dónde"
# =====================================================================
N_MUT=0
# muta NOMBRE «fila;fila» «RESUMEN…» [«lo que debe decir»] [«sql para deshacer en el servidor»]  <<SQL
#   Aplica el SQL (como superusuario, saltándose los candados) a una copia
#   nueva de la restaurada y compara su huella con la de la restaurada.
#   · cada «parte|objeto» de la lista tiene que salir distinta;
#   · del resumen cambian JUSTO las que se dicen (TOTAL, CERRADOS, MANO) y no las otras;
#   · si se dice, alguna fila tiene que casar con la expresión (el número nuevo).
muta() {
  local nombre="$1" debe="$2" resumen="$3" dice="${4:-}" deshacer="${5:-}" f d falta="" x cambia quiere rc
  N_MUT=$((N_MUT + 1)); f="$W/mut-$N_MUT"
  cat > "$f.sql"
  clonar cp5_mut || { mal "MUTACIÓN $nombre" "no se pudo copiar la restaurada"; return; }
  if ! su_copia -d cp5_mut -f "$f.sql" > "$f.log" 2>&1; then
    mal "MUTACIÓN $nombre" "no se pudo aplicar: $(grep -m1 ERROR "$f.log" | cut -c1-160)"; return
  fi
  huella "$PUERTO_COPIA" cp5_mut "$f.txt"; rc=$?
  [ -z "$deshacer" ] || su_copia -d postgres -c "$deshacer" > /dev/null 2>&1
  [ "$rc" -eq 0 ] || { mal "MUTACIÓN $nombre" "la huella no corrió: $(head -n 1 "$f.txt.err" | cut -c1-160)"; return; }
  d="$(distintas "$W/h-copia.txt" "$f.txt" | grep -vE '^6 ')"
  while IFS= read -r x; do
    [ -z "$x" ] || grep -qxF -- "$x" <<< "$d" || falta="$falta no cambió «$x»;"
  done <<< "${debe//;/$'\n'}"
  for x in "LO QUE SE PONE A MANO=MANO" "HUELLA DE LOS MESES CERRADOS=CERRADOS" "HUELLA TOTAL=TOTAL"; do
    cambia="$(grep -cxF -- "9 RESUMEN|${x%%=*}" <<< "$d")"
    case " $resumen " in *" ${x##*=} "*) quiere=1 ;; *) quiere=0 ;; esac
    [ "$cambia" = "$quiere" ] || { if [ "$quiere" = 1 ]; then falta="$falta no cambió «${x%%=*}»;"; else falta="$falta cambió «${x%%=*}» y no debía;"; fi; }
  done
  [ -z "$dice" ] || grep -qE -- "$dice" "$f.txt" || falta="$falta no dice «$dice»;"
  if [ -z "$falta" ]; then
    bien "MUTACIÓN $nombre" "cambia: $(grep -vE '^9 ' <<< "$d" | corto 330) · resumen: $(grep -E '^9 ' <<< "$d" | cut -d'|' -f2 | corto)${dice:+ · dice: $(grep -m1 -E -- "$dice" "$f.txt" | cut -d'|' -f2,3)}"
  else
    mal "MUTACIÓN $nombre" "$falta cambió: $(corto 300 <<< "$d")"
  fi
}

# --- el libro ---
muta "un centavo de más en una línea de octubre (mes cerrado)" \
     "1 libro por período|2026-10;2 cadena|enlaces;3 tablas|public.asiento_lineas" "TOTAL CERRADOS" 'enlaces\|.* descuadrados=1\|' <<'SQL'
set session_replication_role = replica;
update public.asiento_lineas l set monto = l.monto + 0.01
 where (l.asiento_id, l.orden) = (select x.asiento_id, x.orden from public.asiento_lineas x join public.asientos a on a.id = x.asiento_id
                                   where a.periodo = '2026-10' order by a.cadena_pos, x.orden limit 1);
SQL
muta "un centavo pasado de una línea a otra en octubre (el asiento sigue cuadrando)" \
     "1 libro por período|2026-10;3 tablas|public.asiento_lineas" "TOTAL CERRADOS" 'enlaces\|.* descuadrados=0\|' <<'SQL'
set session_replication_role = replica;
with a as (select id from public.asientos where periodo = '2026-10' order by cadena_pos limit 1)
update public.asiento_lineas l set monto = l.monto + case l.orden when 1 then 0.01 else -0.01 end from a where l.asiento_id = a.id and l.orden in (1, 2);
SQL
muta "una línea borrada en diciembre (mes abierto)" \
     "1 libro por período|2026-12;2 cadena|enlaces;3 tablas|public.asiento_lineas" "TOTAL" "2026-12\\|estado=abierto asientos=$d_asi lineas=$((d_lin - 1)) " <<'SQL'
set session_replication_role = replica;
delete from public.asiento_lineas l
 where l.orden = 2 and l.asiento_id = (select id from public.asientos where periodo = '2026-12' order by cadena_pos limit 1);
SQL
muta "un asiento de noviembre con otra fecha" \
     "1 libro por período|2026-11;3 tablas|public.asientos" "TOTAL CERRADOS" <<'SQL'
set session_replication_role = replica;
update public.asientos set fecha_contable = fecha_contable + 1
 where id = (select id from public.asientos where periodo = '2026-11' and fecha_contable < date '2026-11-28' order by cadena_pos limit 1);
SQL
muta "un sello de la cadena cambiado" \
     "1 libro por período|2026-12;2 cadena|enlaces;3 tablas|public.asientos" "TOTAL" 'enlaces\|.* enlaces_rotos=1 ' <<'SQL'
set session_replication_role = replica;
update public.asientos set hash = repeat('a', 64) where cadena_pos = (select max(cadena_pos) - 5 from public.asientos);
SQL
muta "el último asiento borrado entero (la cadena queda sin roturas)" \
     "1 libro por período|2026-12;2 cadena|último sello;2 cadena|enlaces;3 tablas|public.asientos;3 tablas|public.asiento_lineas" "TOTAL" "último sello\\|posicion=$((n_pos - 1))\\|" <<'SQL'
set session_replication_role = replica;
delete from public.emision_documentos where asiento_id = (select id from public.asientos order by cadena_pos desc limit 1);
delete from public.asiento_lineas where asiento_id = (select id from public.asientos order by cadena_pos desc limit 1);
delete from public.asientos where cadena_pos = (select max(cadena_pos) from public.asientos);
SQL
muta "noviembre (cerrado) reabierto a mano" \
     "1 libro por período|2026-11;1 libro por período|2026-11 · sello del mayor guardado al cerrar;3 tablas|public.periodos" "TOTAL CERRADOS" \
     "HUELLA DE LOS MESES CERRADOS\\|periodos_cerrados=$((n_cer - 1))\\|" <<'SQL'
set session_replication_role = replica;
update public.periodos set estado = 'abierto', cerrado_el = null, cerrado_por = null, cerrado_rol = null, cerrado_conexion = null, cadena_al_cerrar = null
 where periodo = '2026-11';
SQL
muta "el acta del cierre de octubre cambiada (el sello del mayor guardado)" \
     "1 libro por período|2026-10;1 libro por período|2026-10 · sello del mayor guardado al cerrar;3 tablas|public.cierres" "TOTAL CERRADOS" <<'SQL'
set session_replication_role = replica;
update public.cierres set hash_mayor = repeat('b', 64) where periodo = '2026-10';
SQL
# --- las demás tablas ---
muta "una conciliación confirmada cambiada" \
     "3 tablas|public.conciliaciones" "TOTAL" <<'SQL'
set session_replication_role = replica;
update public.conciliaciones set saldo_banco = coalesce(saldo_banco, 0) + 0.01 where estado = 'confirmada' and fecha_corte = date '2026-10-31';
SQL
muta "un movimiento del banco ya casado, con otro monto" \
     "3 tablas|public.movimientos_banco" "TOTAL" <<'SQL'
set session_replication_role = replica;
update public.movimientos_banco set monto = monto - 1.00 where id = (select id from public.movimientos_banco where estado = 'casado' order by fecha, id limit 1);
SQL
muta "el contador de la numeración de asientos atrasado" \
     "3 tablas|public.contadores" "TOTAL" <<'SQL'
set session_replication_role = replica;
update public.contadores set ultimo = ultimo - 1 where serie = (select serie from public.contadores order by serie limit 1);
SQL
muta "alguien del equipo pasado a dueño" \
     "3 tablas|public.perfiles" "TOTAL" <<'SQL'
set session_replication_role = replica;
update public.perfiles set rol = 'dueno' where id = '00000000-0000-4000-a000-000000000002';
SQL
muta "un usuario de más para entrar a la app" \
     "3 tablas|auth.users (solo id y correo)" "TOTAL" "auth.users \\(solo id y correo\\)\\|filas=$((n_usu + 1))\\|" <<'SQL'
insert into auth.users (id, email) values ('00000000-0000-4000-a000-0000000000ff', 'zz-de-mas@cp5.invalid');
SQL
# --- los candados ---
muta "el cuerpo de una función cambiado (la guarda «el libro no se edita», vaciada)" \
     "4 estructura|funciones" "TOTAL" "funciones\\|n=$f_n security_definer=$f_sd\\|" <<'SQL'
do $$
begin
  execute regexp_replace(pg_get_functiondef('public.fn_libro_inmutable()'::regprocedure), '\mbegin\M', 'begin return coalesce(new, old);', 'i');
end $$;
SQL
muta "una función pasada a SECURITY DEFINER (correr con los permisos de su dueño)" \
     "4 estructura|funciones" "TOTAL" "funciones\\|n=$f_n security_definer=$((f_sd + 1))\\|" <<'SQL'
alter function public.fn_estado(text) security definer;
SQL
muta "las marcas guardadas del libro pasadas a SECURITY DEFINER (su cuerpo no entra en la huella; su cabecera sí)" \
     "4 estructura|funciones" "TOTAL" "funciones\\|n=$f_n security_definer=$((f_sd + 1))\\|" <<'SQL'
alter function public.fn_libro_huellas() security definer;
SQL
muta "un trigger quitado (el que impide cambiar un asiento)" \
     "4 estructura|triggers" "TOTAL" "triggers\\|n=$((t_n - 1)) apagados=0\\|" <<'SQL'
drop trigger trg_asientos_inmutable on public.asientos;
SQL
muta "un trigger deshabilitado (el que impide cambiar una línea)" \
     "4 estructura|triggers" "TOTAL" "triggers\\|n=$t_n apagados=1\\|" <<'SQL'
alter table public.asiento_lineas disable trigger trg_asiento_lineas_inmutable;
SQL
muta "la seguridad por fila (RLS) apagada en la tabla de asientos" \
     "4 estructura|seguridad por fila (RLS)" "TOTAL" "RLS\\)\\|tablas=$r_t con_rls=$((r_t - 1)) " <<'SQL'
alter table public.asientos disable row level security;
SQL
muta "una policy cambiada (los asientos, a la vista de cualquiera que entre)" \
     "4 estructura|policies" "TOTAL" "policies\\|n=$p_n\\|" <<'SQL'
alter policy asientos_dueno on public.asientos using (true);
SQL
muta "una policy de Storage quitada" \
     "4 estructura|policies de Storage" "TOTAL" "policies de Storage\\|n=$((ps_n - 1))\\|" <<'SQL'
drop policy "dueno borra" on storage.objects;
SQL
muta "un permiso de más a anon (leer los asientos sin entrar)" \
     "4 estructura|permisos de anon" "TOTAL" "permisos de anon\\|permisos=$((a_n + 1))\\|" <<'SQL'
grant select on public.asientos to anon;
SQL
muta "una vista que deja de respetar los permisos de quien mira" \
     "4 estructura|vistas" "TOTAL" "vistas\\|n=$v_n\\|" <<'SQL'
alter view public.v_libro reset (security_invoker);
SQL
muta "una vista reescrita por dentro (mismas columnas)" \
     "4 estructura|vistas" "TOTAL" "vistas\\|n=$v_n\\|" <<'SQL'
do $$
begin
  execute format('create or replace view public.v_cierres as select * from (%s) q where false',
                 regexp_replace(pg_get_viewdef('public.v_cierres'::regclass), ';\s*$', ''));
end $$;
SQL
muta "una restricción única quitada (dos asientos con el mismo número)" \
     "4 estructura|restricciones;4 estructura|indices" "TOTAL" "indices\\|n=$((i_n - 1)) unicos=$((i_u - 1)) " <<'SQL'
alter table public.asientos drop constraint asientos_numero_unico;
SQL
muta "el valor por defecto de una columna cambiado" \
     "4 estructura|columnas" "TOTAL" <<'SQL'
alter table public.asientos alter column tipo set default 'apertura';
SQL
# --- lo que se pone a mano (no entra en la HUELLA TOTAL: tiene su propia línea del resumen) ---
muta "una tarea programada quitada (la ronda de cada mañana)" \
     "5 se pone a mano|tareas programadas (cron)" "MANO" "cron\\)\\|filas=$((c_n - 1))\\|" <<'SQL'
delete from cron.job where jobname = 'mxp-ronda-contable';
SQL
muta "una tarea programada cambiada (lo que corre)" \
     "5 se pone a mano|tareas programadas (cron)" "MANO" "cron\\)\\|filas=$c_n\\|" <<'SQL'
update cron.job set command = 'select 1' where jobname = 'mxp-plaid-sync';
SQL
muta "una tarea programada apagada" \
     "5 se pone a mano|tareas programadas (cron)" "MANO" "cron\\)\\|filas=$c_n\\|" <<'SQL'
update cron.job set active = false where jobname = 'mxp-stripe-barrer';
SQL
muta "las tareas programadas quitadas de raíz (la huella no falla: lo dice)" \
     "5 se pone a mano|tareas programadas (cron)" "MANO" 'cron\)\|no existe en esta base\|' <<'SQL'
drop schema cron cascade;
SQL
muta "un secreto del Vault quitado" \
     "5 se pone a mano|secretos del Vault (solo los nombres)" "MANO" "nombres\\)\\|filas=$((s_n - 1))\\|" <<'SQL'
delete from vault.secrets where name = 'plaid_rutina_secreto';
SQL
muta "un ajuste de un rol quitado" \
     "5 se pone a mano|rol authenticated" "MANO" 'rol authenticated\|.* ajustes=search_path\|' "alter role authenticated set jit = off" <<'SQL'
alter role authenticated reset jit;
SQL
muta "un usuario nuevo de la base que entra y salta la seguridad por fila" \
     "5 se pone a mano|rol cp5_intruso (solo en la segunda)" "MANO" 'rol cp5_intruso\|entra=si salta_rls=si ' "drop role cp5_intruso" <<'SQL'
create role cp5_intruso login bypassrls;
SQL
# (En el banco no hay rol authenticator, el de la API: aquí se crea en el segundo servidor solo para ver su fila.)
muta "la puerta del código del teléfono (el ajuste del rol authenticator que s1-mfa.sql pone): la huella la enseña" \
     "5 se pone a mano|rol authenticator (solo en la segunda)" "MANO" 'rol authenticator\|entra=si salta_rls=no grupos=0 ajustes=pgrst.db_pre_request\|' "drop role authenticator" <<'SQL'
create role authenticator login noinherit;
alter role authenticator set pgrst.db_pre_request = 'public.fn_mfa_exigir';
SQL
muta "anon metido en el grupo de service_role (hereda sus permisos sin que cambie ninguno)" \
     "5 se pone a mano|rol anon" "MANO" 'rol anon\|entra=no salta_rls=no grupos=1 ' "revoke service_role from anon" <<'SQL'
grant service_role to anon;
SQL

# =====================================================================
echo "== 9. Cambios NEUTROS: la huella NO debe cambiar"
# =====================================================================
clonar cp5_mut || no_se_pudo "copiar la restaurada"
if su_copia -d cp5_mut -c "vacuum full" -c "reindex database cp5_mut" -c "analyze" > "$W/neutra.log" 2>&1 && huella "$PUERTO_COPIA" cp5_mut "$W/h-neutra.txt"; then
  exige "NEUTRA VACUUM FULL, reindexar y ANALYZE: ni una fila distinta (partes 1 a 5 y resumen)" "" "$(distintas "$W/h-copia.txt" "$W/h-neutra.txt" | grep -vE '^6 ' | corto)"
  # (la que sí se entera es la app, a propósito: cada tabla del libro cambió de archivo en disco)
  dato "después del VACUUM FULL, fn_verificar_cadena() pide resellar las marcas, como después de restaurar" \
    "$(ed "$PUERTO_COPIA" cp5_mut -Atc "select count(*) filter (where ok) || ' de ' || count(*) || ' en verde; en rojo: ' || coalesce(string_agg(control, ', ') filter (where not ok), 'ninguno') from fn_verificar_cadena()" 2>&1)"
else
  mal "NEUTRA VACUUM FULL, reindexar y ANALYZE" "$(tail -n 1 "$W/neutra.log")"
fi
su_copia -d postgres -c "drop database if exists cp5_mut with (force)" > /dev/null 2>&1
if HUELLA_OPCIONES="-c timezone=Asia/Tokyo -c datestyle=German,DMY -c intervalstyle=iso_8601 -c search_path=pg_temp -c extra_float_digits=-5 -c bytea_output=escape -c quote_all_identifiers=on" \
     huella "$PUERTO_COPIA" "$COPIA" "$W/h-tokio.txt"; then
  exige "NEUTRA otra sesión (zona de Tokio, fechas a la alemana, otro camino de búsqueda): ni una fila distinta" "" "$(distintas "$W/h-copia.txt" "$W/h-tokio.txt" | grep -vE '^6 ' | corto)"
else
  mal "NEUTRA otra sesión (zona de Tokio, fechas a la alemana, otro camino de búsqueda)" "$(head -n 1 "$W/h-tokio.txt.err")"
fi
# Volcar la RESTAURADA y restaurarla otra vez, con los mismos guiones.
t="$(ahora)"
OMITIR2="$(omitir su_copia -d postgres)"
if volcar "$PUERTO_COPIA" "$COPIA" "$W/copia2" "$CLAVE_LECTOR2" "$OMITIR2" > "$W/volcar2.log" 2>&1 \
   && nueva_base cp5_copia2 > "$W/nueva2.log" 2>&1 \
   && cargar "$W/copia2" cp5_copia2 > "$W/cargar2.log" 2>&1 && grep -q 'base restaurada IGUAL' "$W/cargar2.log" \
   && su_copia -d cp5_copia2 -f "$AQUI/de-fabrica.sql" > /dev/null 2>&1 \
   && huella "$PUERTO_COPIA" cp5_copia2 "$W/h-copia2.txt"; then
  exige "NEUTRA volcar la restaurada y restaurarla otra vez ($(dura "$t")): partes 1 a 4 y las dos huellas idénticas a las del ORIGEN" "" \
    "$(contra_origen "$W/h-copia2.txt" | grep -E '^([1-4] |9 RESUMEN\|HUELLA)' | corto)"
else
  mal "NEUTRA volcar la restaurada y restaurarla otra vez" "$(tail -q -n 2 "$W/volcar2.log" "$W/nueva2.log" "$W/cargar2.log" 2>/dev/null | grep -v '^$' | tail -n 1 | cut -c1-200)"
fi
su_copia -d postgres -c "drop database if exists cp5_copia2 with (force)" > /dev/null 2>&1

# =====================================================================
if [ "$GRANDE" -gt 0 ]; then
echo "== 10. Cuánto tarda la huella con un libro grande ($GRANDE asientos más)"
# =====================================================================
  clonar cp5_grande || no_se_pudo "copiar la restaurada"
  t="$(ahora)"
  ed "$PUERTO_COPIA" cp5_grande -v ON_ERROR_STOP=1 -v n="$GRANDE" -o /dev/null > "$W/grande.log" 2>&1 <<'SQL' || mal "sembrar el libro grande" "$(tail -n 1 "$W/grande.log")"
begin;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-a000-000000000001","role":"authenticated","aal":"aal2"}', true);
set local role authenticated;
select count(fn_postear(jsonb_build_object('fecha', to_char(date '2026-12-01' + (g % 31), 'YYYY-MM-DD'), 'descripcion', 'ZZ volumen ' || g,
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6500', 'monto', (5 + (g % 900) * 0.37)::numeric(14,2)::text, 'memo', 'ZZ memo ' || g),
                                     jsonb_build_object('cuenta', '6130', 'monto', '3.21'),
                                     jsonb_build_object('cuenta', '1010', 'monto', (-(5 + (g % 900) * 0.37) - 3.21)::numeric(14,2)::text)))))
  from generate_series(1, :n) g;
commit;
SQL
  siembra="$(dura "$t")"
  peor=0
  for i in 1 2 3; do
    t="$(ahora)"; huella "$PUERTO_COPIA" cp5_grande "$W/h-grande.txt" || mal "la huella con el libro grande" "$(head -n 1 "$W/h-grande.txt.err")"
    s="$(awk -v a="$t" -v b="$(ahora)" 'BEGIN { printf "%.2f", b - a }')"
    peor="$(awk -v a="$peor" -v b="$s" 'BEGIN { print (b > a) ? b : a }')"
  done
  cad="$(fila "$W/h-grande.txt" "2 cadena|enlaces")"
  if [ "$(val "$W/h-grande.txt" '2 cadena|enlaces' asientos)" = "$((n_asi + GRANDE))" ] && awk -v p="$peor" 'BEGIN { exit !(p < 10) }'; then
    bien "la huella con el libro grande tarda segundos (la más lenta de tres corridas)" "$peor s · $cad · sembrarlo llevó $siembra"
  else
    mal "la huella con el libro grande tarda segundos (la más lenta de tres corridas)" "$peor s · $cad"
  fi
  su_copia -d postgres -c "drop database if exists cp5_grande with (force)" > /dev/null 2>&1
fi

# =====================================================================
echo
echo "== RESULTADOS"
# =====================================================================
{ printf 'resultado\tqué\tdetalle\n'
  for i in "${!R_ESTADO[@]}"; do printf '%s\t%s\t%s\n' "${R_ESTADO[$i]}" "${R_NOMBRE[$i]}" "${R_DETALLE[$i]}"; done
} > "$W/resultados.tsv"
for i in "${!R_ESTADO[@]}"; do
  printf '%-6s| %s\n' "${R_ESTADO[$i]}" "${R_NOMBRE[$i]}"
  [ -z "${R_DETALLE[$i]}" ] || printf '%s\n' "${R_DETALLE[$i]}" | fold -s -w 160 | sed 's/^/      |     /'
done
n_ok=0; n_dato=0
for e in "${R_ESTADO[@]}"; do case "$e" in ok) n_ok=$((n_ok + 1)) ;; dato) n_dato=$((n_dato + 1)) ;; esac; done
echo
echo "ENSAYO comprobaciones=$((n_ok + FALLAS)) ok=$n_ok fallan=$FALLAS mutaciones=$N_MUT datos=$n_dato tiempo=$(dura "$T0")"
[ -z "${CP5_TMP:-}" ] || echo "(archivos de trabajo en $W)"
[ "$FALLAS" -eq 0 ] || exit 1
exit 0
