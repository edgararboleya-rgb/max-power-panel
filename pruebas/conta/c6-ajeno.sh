#!/usr/bin/env bash
# =====================================================================
# c6-ajeno.sh — la búsqueda de «lo ajeno» del control del banco
# (fn_banco_control, «protecciones del banco») por el CAMINO CORTO del
# 20-dic-2026 (C-F41 lote 3) dice LO MISMO que la de antes, escena por
# escena. Pone al lado, con otro nombre (zz_control_viejo), la
# fn_banco_control del árbol de antes (git) y compara todas las filas de
# las dos, letra por letra, con el catálogo cambiado de 100 y pico maneras
# (c6-ajeno.py). No hay que correrla en producción: es del banco de pruebas.
#
#   ./c6-ajeno.sh <plantilla> [nombre_bd]   (por defecto c6_ajeno)
#   ANTES=<commit> ./c6-ajeno.sh …          (de dónde sale la de antes; por
#                                            defecto 678bef1, el árbol de
#                                            antes del 20-dic)
#
# <plantilla>: una base con la c6-banco.sql de hoy pegada (o con el arreglo
# docs/conta/arreglos/2026-12-20-control-rapido.sql). Se copia, se prueba
# en la copia y la copia se borra (con CONSERVAR=1 se queda).
# Salida: 0 todas IGUALES · 1 alguna DISTINTA o con error · 2 no se pudo
# montar.
# =====================================================================
set -uo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$DIR/../.." && pwd)"
PL="${1:?falta la plantilla (una base con la c6 de hoy)}"
BD="${2:-c6_ajeno}"
ANTES="${ANTES:-678bef1}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
if [ -n "${BANCO_SU:-}" ]; then read -r -a PSQL_SU <<< "$BANCO_SU"
elif [ "$(id -u)" = "0" ]; then PSQL_SU=(runuser -u postgres -- psql)
else PSQL_SU=(psql -U postgres); fi
su_psql() { env -u PGHOST "${PSQL_SU[@]}" -X -q -p "${PGPORT:-5432}" "$@"; }
ed() { PGPASSWORD=editor_sql psql -X -q -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -v ON_ERROR_STOP=1 "$@"; }

su_psql -v ON_ERROR_STOP=1 -d postgres -c "drop database if exists \"$BD\" with (force)" \
        -c "create database \"$BD\" template \"$PL\" owner editor_sql" || { echo "FALLÓ la copia de $PL" >&2; exit 2; }
borrar() { [ "${CONSERVAR:-0}" = "1" ] || su_psql -d postgres -c "drop database if exists \"$BD\" with (force)" >/dev/null 2>&1; }
# la de antes, del árbol de antes, con otro nombre y los mismos permisos
git -C "$REPO" show "$ANTES:docs/conta/c6-banco.sql" > "$TMP/c6-antes.sql" || { echo "no está $ANTES en git" >&2; borrar; exit 2; }
python3 - "$TMP/c6-antes.sql" > "$TMP/viejo.sql" <<'PY' || { echo "no se pudo sacar la función de antes" >&2; exit 2; }
import io, re, sys
s = io.open(sys.argv[1], encoding='utf-8').read()
m = re.search(r'^create or replace function public\.fn_banco_control\(', s, re.M)
j = s.index('\nend $$;\n', m.start()) + len('\nend $$;\n')
sys.stdout.write(s[m.start():j].replace('public.fn_banco_control(', 'public.zz_control_viejo(', 1))
PY
ed -d "$BD" -f "$TMP/viejo.sql" \
   -c "revoke execute on function public.zz_control_viejo(text, text[]) from public, anon, authenticated, service_role" \
   -c "grant execute on function public.zz_control_viejo(text, text[]) to authenticated" || { echo "FALLÓ poner la de antes" >&2; borrar; exit 2; }
if [ "$(su_psql -At -d "$BD" -c "select md5(a.prosrc) = md5(b.prosrc) from pg_proc a, pg_proc b where a.proname = 'fn_banco_control' and b.proname = 'zz_control_viejo'")" != "f" ]; then
  echo "la plantilla no tiene el control de hoy (es el mismo que el de $ANTES): no hay nada que comparar" >&2; borrar; exit 2
fi
python3 "$DIR/c6-ajeno.py" > "$TMP/escenas.sql"
su_psql -d "$BD" < "$TMP/escenas.sql" > "$TMP/salida.txt" 2>&1
grep -E ' \| (IGUALES|DISTINTAS) \| ' "$TMP/salida.txt"
ig=$(grep -c ' | IGUALES | ' "$TMP/salida.txt"); di=$(grep -c ' | DISTINTAS | ' "$TMP/salida.txt"); er=$(grep -c 'ERROR' "$TMP/salida.txt")
esc=$(grep -c '^begin;$' "$TMP/escenas.sql")
borrar
echo "AJENO c6: $esc escenas · iguales $ig · distintas $di · errores $er"
[ "$er" -gt 0 ] && grep -m5 'ERROR' "$TMP/salida.txt"
[ "$di" -eq 0 ] && [ "$er" -eq 0 ] && [ "$ig" -eq "$esc" ]
