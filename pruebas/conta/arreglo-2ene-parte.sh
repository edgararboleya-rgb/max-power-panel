#!/usr/bin/env bash
# =====================================================================
# arreglo-2ene-parte.sh — prueba en el banco el arreglo del 2-ene-2027
# (docs/conta/arreglos/2027-01-02-parte-empresa-parte-tuya.sql).
#
#   PGPORT=5433 ./arreglo-2ene-parte.sh <base de antes> <base de hoy> <prefijo>
#
# <base de antes>: las capas del commit 6a01f5c y s1-mfa-403.sql (como
#   producción); <base de hoy>: las mismas con la c17-bandeja.sql de hoy
#   pegada entera. No se tocan: se copian como <prefijo>_…, y las copias se
#   borran al acabar, menos <prefijo>_pegada.
# Una línea «ok»/«MAL» por cosa; sale 1 si alguna está mal.
# =====================================================================
set -uo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
A="$AQUI/../../docs/conta/arreglos/2027-01-02-parte-empresa-parte-tuya.sql"
ANTES="$1"; HOY="$2"; P="$3"
export PGHOST=127.0.0.1 PGPORT="${PGPORT:-5432}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
MAL=0
su_() { env -u PGHOST runuser -u postgres -- psql -X -q -h /var/run/postgresql -v ON_ERROR_STOP=1 "$@"; }
ed_() { PGPASSWORD=editor_sql psql -X -q -U editor_sql "$@"; }
cd /
copia() { su_ -d postgres -c "drop database if exists \"$2\" with (force)" -c "create database \"$2\" template \"$1\"" -c "grant create on database \"$2\" to editor_sql" 2>/dev/null; }
# para leer las filas (todo en una transacción); pega_f, como el SQL Editor: un solo mensaje con todo
pega() { ed_ -d "$1" -At -v ON_ERROR_STOP=1 -1 -f "$2" > "$T/sale" 2>&1; }
pega_f() { PGPASSWORD=editor_sql python3 -I "$AQUI/editor-cortado.py" "$@" > "$T/sale" 2>&1; }
di() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "MAL  $1: sale «$(echo "$2" | head -c 700)» y se esperaba «$3»"; MAL=1; fi; }
# el catálogo de la Bandeja (y de todo lo demás): función a función, con su cuerpo, sus permisos, su configuración y su comentario
catalogo() { su_ -d "$1" -At -c "
  select 'f', p.oid::regprocedure::text, md5(pg_get_functiondef(p.oid)), coalesce((select string_agg(x::text, ',' order by x::text) from unnest(p.proacl) x), '-'), md5(coalesce(obj_description(p.oid, 'pg_proc'), ''))
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind <> 'a' order by 2;
  select 'c', conrelid::regclass::text, conname, pg_get_constraintdef(oid) from pg_constraint where connamespace = 'public'::regnamespace order by 2, 3;
  select 't', tgrelid::regclass::text, pg_get_triggerdef(oid) from pg_trigger where not tgisinternal order by 2, 3"; }
guardado() { su_ -d "$1" -At -c "select md5(coalesce(string_agg(b::text, '|' order by b.clave), '')) || ' ' || count(*) from bandeja_memoria b" \
  -c "select (select count(*) from asientos), (select count(*) from movimientos_banco), (select count(*) from bandeja_hechos), (select count(*) from bandeja_dimelo)"; }

copia "$ANTES" "${P}_antes"
su_ -d "${P}_antes" -f "$AQUI/arreglo-2ene-parte/siembra.sql" >/dev/null || { echo "MAL  la siembra"; exit 1; }
catalogo "${P}_antes" > "$T/cat_antes"; guardado "${P}_antes" > "$T/dat_antes"; catalogo "$HOY" > "$T/cat_hoy"
igual_antes() { catalogo "$1" > "$T/c"; guardado "$1" > "$T/d"; if cmp -s "$T/c" "$T/cat_antes" && cmp -s "$T/d" "$T/dat_antes"; then echo "como estaba"; else echo "CAMBIÓ"; fi; }

# 1. una vez, y otra
copia "${P}_antes" "${P}_pegada"
pega_f "${P}_pegada" "$A"
di "pegado como el editor: sin error" "$(grep -c '^ERROR' "$T/sale")" 0
di "la marca" "$(su_ -d "${P}_pegada" -At -c 'select fn_bandeja_version()')" 2027010201
catalogo "${P}_pegada" > "$T/c"
di "función por función, permisos, comentarios, listas y disparadores: lo mismo que la capa de hoy entera" "$(diff "$T/c" "$T/cat_hoy" | head -5)" ""
di "lo guardado, igual" "$(guardado "${P}_pegada")" "$(cat "$T/dat_antes")"
pega "${P}_pegada" "$A"
di "otra vez: 7 filas ok y «ya tenía»" "$(grep -c '^ok:' "$T/sale") $(grep -vc '^ok:' "$T/sale") $(grep -c 'ya tenía este arreglo' "$T/sale")" "7 0 1"
catalogo "${P}_pegada" > "$T/c"; di "y no cambia nada" "$(diff "$T/c" "$T/cat_hoy" | head -5)" ""
copia "${P}_antes" "${P}_x"
pega "${P}_x" "$A"
di "la primera vez: 7 filas ok" "$(grep -c '^ok:' "$T/sale") $(grep -vc '^ok:' "$T/sale") $(grep -c 'PUESTO' "$T/sale")" "7 0 1"
sed 's/^/       /' "$T/sale"

# 2. el texto cortado por veinte sitios (y justo antes de la consulta del final): nada a medias
copia "${P}_antes" "${P}_x"
N=$(wc -c < "$A"); DAN=0; NADA=0; SIN=0
for i in $(seq 1 19) ; do
  head -c $((N * i / 20)) "$A" | iconv -c -f utf-8 -t utf-8 > "$T/corto.sql"
  pega_f "${P}_x" "$T/corto.sql"
  grep -q '^ERROR' "$T/sale" && DAN=$((DAN+1))
  [ "$(igual_antes "${P}_x")" = "como estaba" ] && NADA=$((NADA+1))
done
di "cortado por 19 sitios: nada puesto" "$NADA" 19
echo "       (de los 19, $DAN dieron error; los otros, si los hay, cortan en los comentarios del principio)"
head -c $((N - 40)) "$A" > "$T/corto.sql"; pega_f "${P}_x" "$T/corto.sql"
di "cortado en la consulta del final: error y nada puesto" "$(grep -c '^ERROR' "$T/sale") $(igual_antes "${P}_x")" "1 como estaba"

# 3. la pantalla que deja de esperar a media corrida
S0=$(date +%s%N); copia "${P}_antes" "${P}_y"; pega "${P}_y" "$A"; S1=$(date +%s%N)
echo "       (entero tarda $(( (S1 - S0) / 1000000 )) ms con la copia)"
for s in 0.2 0.6; do
  copia "${P}_antes" "${P}_x"
  pega_f "${P}_x" "$A" "$s"; PID=$(grep '^PID' "$T/sale" | cut -d' ' -f2)
  for _ in $(seq 1 120); do [ "$(su_ -d postgres -At -c "select count(*) from pg_stat_activity where pid = ${PID:-0}")" = 0 ] && break; sleep 0.5; done
  V=$(su_ -d "${P}_x" -At -c 'select fn_bandeja_version()')
  if [ "$V" = 2027010201 ]; then catalogo "${P}_x" > "$T/c"; R=$(cmp -s "$T/c" "$T/cat_hoy" && echo entero || echo "A MEDIAS"); else R=$([ "$(igual_antes "${P}_x")" = "como estaba" ] && echo nada || echo "A MEDIAS"); fi
  case "$R" in nada|entero) echo "ok   conexión cortada a los $s s ($(grep -c '^CORTE' "$T/sale") corte): $R";; *) echo "MAL  conexión cortada a los $s s: $R"; MAL=1;; esac
  pega "${P}_x" "$A"; catalogo "${P}_x" > "$T/c"
  di "  y pegado otra vez, queda entero" "$(grep -c '^ok:' "$T/sale") $(diff "$T/c" "$T/cat_hoy" | head -3)" "7 "
done

# 4. donde no toca: se niega y no toca nada
niega() {  # qué, el sql que la cambia, lo que tiene que decir
  copia "${P}_antes" "${P}_x"; su_ -d "${P}_x" -c "$2" >/dev/null || { echo "MAL  $1: no pude prepararla"; MAL=1; return; }
  catalogo "${P}_x" > "$T/c1"; guardado "${P}_x" > "$T/d1"
  pega "${P}_x" "$A"
  catalogo "${P}_x" > "$T/c2"; guardado "${P}_x" > "$T/d2"
  di "$1" "$(grep -c "NO se aplicó, no se tocó nada: .*$3" "$T/sale") $(cmp -s "$T/c1" "$T/c2" && cmp -s "$T/d1" "$T/d2" && echo igual)" "1 igual"
}
marca() { echo "create or replace function public.$1() returns bigint language sql immutable set search_path = public, pg_temp as \$\$ select $2::bigint \$\$"; }
niega "la Bandeja del 23-dic (falta el del 24-dic)" "$(marca fn_bandeja_version 2026122301); $(marca fn_banco_version 2026122301); $(marca fn_puente_version 2026122301)" "FALTA EL ARREGLO DEL 24-DIC"
niega "una Bandeja posterior" "$(marca fn_bandeja_version 2027020101)" "La de la Bandeja es posterior"
niega "otro banco" "$(marca fn_banco_version 2027010101)" "la del banco es posterior"
niega "una función cambiada a mano" "do \$x\$ declare t text; begin t := pg_get_functiondef('public.fn_bandeja_puerta(uuid,text,jsonb,text)'::regprocedure); execute replace(t, 'begin', 'begin /* a mano */'); end \$x\$" "alguien cambió a mano alguna función.*fn_bandeja_puerta"
niega "la lista de lo que se recuerda, cambiada" "alter table bandeja_memoria drop constraint bandeja_memoria_accion" "la lista de lo que la Bandeja puede recordar no está"
niega "la marca puesta sin las funciones" "$(marca fn_bandeja_version 2027010201)" ""
niega "es_dueno() cambiada" "do \$x\$ declare t text; begin t := pg_get_functiondef('public.es_dueno()'::regprocedure); execute regexp_replace(t, '(AS \\\$function\\\$)', E'\\\\1\\n-- a mano\\n'); end \$x\$" "quién es el dueño"
# la base ocupada: otra sesión con la tabla de lo recordado
copia "${P}_antes" "${P}_x"
( su_ -d "${P}_x" -c "begin; lock table bandeja_memoria in share mode; select pg_sleep(12); rollback" >/dev/null 2>&1 ) & sleep 1
pega "${P}_x" "$A"; wait
di "la base ocupada: lo dice y no toca nada" "$(grep -c 'NO se aplicó, no se tocó nada: la base estaba ocupada' "$T/sale") $(igual_antes "${P}_x")" "1 como estaba"

for b in antes x y; do su_ -d postgres -c "drop database if exists \"${P}_$b\" with (force)" 2>/dev/null; done
exit $MAL
