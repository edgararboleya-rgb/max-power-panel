#!/usr/bin/env bash
# =====================================================================
# c6-partes.sh — c6-banco.sql en sus PARTES (c6-banco-parte1.sql,
# -parte2.sql y -parte3.sql, que genera partir-c6.py; eran dos hasta el
# 14-dic-2026, C-F21) deja la base IGUAL que el archivo entero: lo prueba con
# la foto del catálogo. Y el partidor corta donde debe y con margen.
#
#   ./c6-partes.sh [prefijo]          (por defecto c6_partes)
#   PLANTILLA=<bd> ./c6-partes.sh …   (empezar de una base que ya tiene el
#                                       banco: la de producción simulada,
#                                       con una versión anterior y datos)
#
# Hace, cada pegado en su transacción como el SQL Editor (editor_sql):
#   1. EL PARTIDOR. Las partes son las de c6-banco.sql de hoy
#      (partir-c6.py --comprobar: ni falta ni sobra ninguna) y cada una mide
#      menos de 650.000 bytes. Lo de c6-banco.sql que lleva cada una (entre
#      su «-- >>>>> …» y su «-- <<<<< …»; la última, hasta el final), uno
#      detrás de otro, es c6-banco.sql ENTERO menos su cabecera, que es solo
#      comentarios (comprobado aquí, sin el código del partidor). EL MARGEN
#      (C-F21): con 100 KB más de comentario al empezar la sección 4, y con
#      100 KB más en la 2 y otros 100 KB en la 11, el partidor sigue cortando
#      por debajo del tope (con el de antes, de dos partes, 1 KB más en las
#      secciones 0 a 4 ya no cabía). Y con un c6 de mentira: no corta entre
#      una función y un revoke suyo de más abajo ni después de un drop, y no
#      parte un archivo que deja una tabla temporal para la sentencia
#      siguiente.
#   2. Base A: c1, c2, c3, c4 (o la PLANTILLA) + c6-banco.sql ENTERO.
#      Base B: lo mismo + las partes, en orden. Cada parte menos la última
#      enseña «c6 · parte K de N» en true; la última, el resumen corto de
#      siempre (7 filas en true). La foto del catálogo de las dos es la
#      misma: cada función (el md5 de su definición entera, con su SECURITY
#      DEFINER, su search_path, sus permisos y su comentario), cada vista (su
#      definición, sus opciones y permisos), cada tabla (columnas,
#      restricciones, RLS, permisos), índices, policies, triggers,
#      comentarios, las huellas del banco y las de c2 (sin la hora del
#      sello), y los descriptores sembrados.
#   3. Base C (lo de antes de pegar): cada parte K > 1 SOLA para con MX000 y
#      no toca nada (la foto de C, igual). Después, en C, la 1 y la 3 sin la
#      2: la 3 para con MX000 (dice que antes va la 2) y no toca nada. Con la
#      1 y el comentario de siempre en la marca (como dejaba la parte 1 del
#      partidor de antes, que no dejaba dicho nada), la 2 y la 3 paran con
#      MX000 (el banco no está entero: sus huellas no son las selladas). Con
#      lo que dejó la 1 devuelto, la 2 y la 3, la foto de C es la de A.
#   4. Cada parte dos veces seguidas en B (1, 1, 2, 2, 3, 3): la foto sigue
#      siendo la de A.
#   5. Encima del archivo entero (A), como producción hoy: la última parte
#      sola entra (el banco ya está entero) y la foto no cambia; la 2 sola
#      también entra, y deja dicho que falta la 3; con la 3, la foto vuelve a
#      ser la de A.
#   6. c6-pruebas.sql en B: nada en rojo.
# Salida: 0 todo bien · 1 algo falla · 2 no se pudo cargar. Borra sus
# bases al terminar (con CONSERVAR=1 las deja).
# =====================================================================
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOCS="$DIR/../../docs/conta"
PRE="${1:-c6_partes}"
A="${PRE}_a"; B="${PRE}_b"; C="${PRE}_c"
TMP="$(mktemp -d)"
chmod 755 "$TMP"
borrar() { for x in "$A" "$B" "$C"; do "$DIR/correr.sh" --borrar "$x" >/dev/null 2>&1; done; }
if [ "${CONSERVAR:-0}" = "1" ]; then
  trap 'echo "(Las bases $A, $B y $C quedan creadas: ./correr.sh --borrar …)"; rm -rf "$TMP"' EXIT
else
  trap 'borrar; rm -rf "$TMP"' EXIT
fi

if [ -n "${BANCO_SU:-}" ]; then read -r -a PSQL_SU <<< "$BANCO_SU"
elif [ "$(id -u)" = "0" ]; then PSQL_SU=(runuser -u postgres -- psql)
else PSQL_SU=(psql -U postgres); fi
su_psql() { env -u PGHOST "${PSQL_SU[@]}" -X -q -v ON_ERROR_STOP=1 -p "${PGPORT:-5432}" "$@"; }
ed() { PGPASSWORD=editor_sql psql -X -q -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -v ON_ERROR_STOP=1 "$@"; }

malos=0
revisa() {  # revisa <descripción> <esperado> <obtenido>
  if [ "$2" = "$3" ]; then echo "ok   $1 ($3)"; else echo "FALLA: $1: esperaba «$2», salió «$3»"; malos=1; fi
}

# Las partes de hoy, en orden (las que haya en docs/conta; --comprobar dice si
# son las que tocan, ni una más ni una menos).
mapfile -t PARTES < <(ls "$DOCS"/c6-banco-parte*.sql 2>/dev/null | sed -n 's/.*c6-banco-parte\([0-9]\+\)\.sql$/\1/p' | sort -n)
N=${#PARTES[@]}
parte() { echo "$DOCS/c6-banco-parte$1.sql"; }

# La foto del catálogo: una fila por objeto, con el md5 de lo que lo define.
cat > "$TMP/foto.sql" <<'SQL'
\pset tuples_only on
\pset format unaligned
with f as (
  -- funciones: su definición entera (cuerpo, SECURITY DEFINER, SET), sus
  -- permisos y su comentario (el de las huellas, sin la hora del sello)
  select 'funcion' as tipo, p.oid::regprocedure::text as objeto,
         md5(concat_ws('|', pg_get_functiondef(p.oid), array_to_string(p.proacl, ','),
                       regexp_replace(coalesce(obj_description(p.oid, 'pg_proc'), ''), '[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}',
                                      '<sello>', 'g'))) as md5
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p')
     -- (las de las huellas selladas, que llevan oid —distintos en cada
     -- base—: abajo, fila por fila)
     and p.oid not in (to_regprocedure('public.fn_banco_huellas()'), to_regprocedure('public.fn_estados_huellas()'),
                       to_regprocedure('public.fn_libro_huellas()'))
  union all
  select 'relacion', c.relname,
         md5(concat_ws('|', c.relkind, c.relrowsecurity, c.relforcerowsecurity, array_to_string(c.relacl, ','),
                       array_to_string(c.reloptions, ','), case when c.relkind = 'v' then pg_get_viewdef(c.oid) end,
                       coalesce(obj_description(c.oid, 'pg_class'), ''),
                       (select string_agg(concat_ws(':', a.attnum, a.attname, format_type(a.atttypid, a.atttypmod), a.attnotnull,
                                                    pg_get_expr(d.adbin, d.adrelid), array_to_string(a.attacl, ','),
                                                    col_description(c.oid, a.attnum)), ';' order by a.attnum)
                          from pg_attribute a left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
                         where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped),
                       (select string_agg(con.conname || '=' || pg_get_constraintdef(con.oid), ';' order by con.conname)
                          from pg_constraint con where con.conrelid = c.oid)))
    from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'm', 'S')
  union all
  select 'indice', i.indexname, md5(i.indexdef) from pg_indexes i where i.schemaname = 'public'
  union all
  select 'policy', pl.tablename || '.' || pl.policyname,
         md5(concat_ws('|', pl.permissive, array_to_string(pl.roles, ','), pl.cmd, pl.qual, pl.with_check))
    from pg_policies pl where pl.schemaname = 'public'
  union all
  select 'trigger', t.tgrelid::regclass::text || '.' || t.tgname, md5(pg_get_triggerdef(t.oid) || '|' || t.tgenabled::text)
    from pg_trigger t join pg_class c on c.oid = t.tgrelid
   where c.relnamespace = 'public'::regnamespace and not t.tgisinternal
)
select tipo || ' ' || objeto || ' ' || md5 from f order by 1;
-- (las huellas selladas de c2, c4 y el banco, fila por fila, sin las de las
-- tablas de c2 ni las de las vistas —llevan oid, distintos en cada base: las
-- tablas y las vistas se comparan arriba por su definición—; y los
-- descriptores sembrados, si ya hay banco. Con el banco a medias —la parte 1
-- pegada en una base sin banco— todavía no hay huellas del banco selladas)
select to_regclass('public.banco_descriptores') is not null as hay_banco,
       to_regprocedure('public.fn_banco_huellas()') is not null as hay_huellas \gset
\if :hay_banco
select 'descriptor ' || d.clave || ' ' || md5(concat_ws('|', d.patron, d.cuenta)) from public.banco_descriptores d order by 1;
\endif
\if :hay_huellas
select 'huella_banco ' || h.tipo || ':' || h.objeto || ' ' || h.md5 from public.fn_banco_huellas() h where h.tipo <> 'vista' order by 1;
\endif
select 'huella_c2 ' || h.tipo || ':' || h.objeto || ' ' || h.md5 from public.fn_libro_huellas() h where h.tipo <> 'tabla' order by 1;
select to_regprocedure('public.fn_estados_huellas()') is not null as hay_c4 \gset
\if :hay_c4
select 'huella_c4 ' || h.tipo || ':' || h.objeto || ' ' || h.md5 from public.fn_estados_huellas() h where h.tipo <> 'vista' order by 1;
\endif
SQL

# Lo que hay antes de c6 (o la plantilla).
base() {  # base <bd>
  if [ -n "${PLANTILLA:-}" ]; then
    su_psql -d postgres -c "drop database if exists \"$1\" with (force)" -c "create database \"$1\" template \"$PLANTILLA\" owner editor_sql" \
      >/dev/null || return 2
    su_psql -d postgres -c "alter database \"$1\" set search_path = \"\$user\", public, extensions" >/dev/null || return 2
  else
    "$DIR/correr.sh" "$1" "$DIR/03-storage-simulacro.sql" "$DOCS/c1-plan-de-cuentas.sql" "$DOCS/c2-libro.sql" "$DOCS/c3-puentes.sql" \
      "$DOCS/c4-estados.sql" > "$TMP/base_$1.log" 2>&1 \
      || { echo "   (la causa, el final de lo que dijo correr.sh:)" >&2; tail -n 8 "$TMP/base_$1.log" >&2; return 2; }
  fi
}
SEG=0
pegar() {  # pegar <bd> <archivo> → su salida en $TMP/pegar.log; rc de psql (y SEG, lo que tardó)
  local t0 rc; t0=$(date +%s.%N)
  ed -1 -d "$1" -f "$2" > "$TMP/pegar.log" 2>&1; rc=$?
  SEG=$(LC_ALL=C printf '%.1f' "$(echo "$(date +%s.%N) - $t0" | bc)"); return $rc
}
foto() {  # la foto de <bd>; si la consulta falla, lo dice (una foto rota no se compara)
  if ! ed -d "$1" -f "$TMP/foto.sql" > "$TMP/foto1.txt" 2>&1; then
    echo "FALLA: la foto de $1 no se pudo sacar: $(head -3 "$TMP/foto1.txt")" >&2; malos=1
  fi
  cat "$TMP/foto1.txt"
}
difieren() { diff "$1" "$2" | grep -c '^[<>]'; }
comentario_marca() { ed -d "$1" -Atc "select coalesce(obj_description(to_regprocedure('public.fn_banco_version()'), 'pg_proc'), '(ninguno)')"; }
# Pega las partes de la lista en <bd>, una por una; para en la primera que no entra.
pegar_partes() {  # pegar_partes <bd> <etiqueta> <k>…
  local bd="$1" et="$2" k; shift 2
  for k in "$@"; do
    pegar "$bd" "$(parte "$k")"; local rc=$?
    revisa "$et: la parte $k entra (${SEG} s)" "0" "$rc"
    [ "$rc" = "0" ] || { grep -m 3 'ERROR' "$TMP/pegar.log"; return 1; }
    if [ "$k" -lt "$N" ]; then
      revisa "$et: la parte $k dice que ahora va la $((k + 1))" "1" "$(grep -cE "c6 · parte $k de $N +\| t +\|" "$TMP/pegar.log")"
    else
      revisa "$et: la parte $k termina con el resumen corto: 7 filas en true y ninguna en false" "7|0" \
        "$(grep -cE '^ *(c6|banco) · .*\| t +\|' "$TMP/pegar.log")|$(grep -cE '^ *(c6|banco) · .*\| f +\|' "$TMP/pegar.log")"
    fi
  done
}

echo "== 1. El partidor: las partes, su tamaño, lo que llevan y el margen"
revisa "hay más de una parte (son $N)" "si" "$([ "$N" -ge 2 ] && echo si || echo no)"
python3 -B "$DIR/partir-c6.py" --comprobar; revisa "las $N partes son las de c6-banco.sql de hoy (ni falta ni sobra ninguna)" "0" "$?"
for k in "${PARTES[@]}"; do
  t=$(wc -c < "$(parte "$k")")
  revisa "la parte $k mide menos de 650.000 bytes ($t)" "si" "$([ "$t" -lt 650000 ] && echo si || echo no)"
done
# (aparte del partidor: los trozos, uno detrás de otro, son c6-banco.sql sin
# su cabecera, y esa cabecera es solo comentarios)
cat > "$TMP/trozos.py" <<'PY'
import sys
docs, n = sys.argv[1], int(sys.argv[2])
s = open(docs + '/c6-banco.sql', encoding='utf-8').read()
todo = []
for k in range(1, n + 1):
    t = open(f'{docs}/c6-banco-parte{k}.sql', encoding='utf-8').read()
    d = f'-- >>>>> desde aquí, c6-banco.sql tal cual (parte {k} de {n}) >>>>>\n'
    h = f'-- <<<<< hasta aquí, c6-banco.sql tal cual (parte {k} de {n}) <<<<<\n'
    if t.count(d) != 1:
        print(f'la parte {k} no tiene una sola línea «desde aquí»'); sys.exit(0)
    cuerpo = t.split(d, 1)[1]
    if k < n:
        if cuerpo.count(h) != 1:
            print(f'la parte {k} no tiene una sola línea «hasta aquí»'); sys.exit(0)
        cuerpo = cuerpo.split(h, 1)[0]
    todo.append(cuerpo)
todo = ''.join(todo)
if not s.endswith(todo):
    print('los trozos no son el final de c6-banco.sql'); sys.exit(0)
cab = s[:len(s) - len(todo)]
malas = [l for l in cab.split('\n') if l.strip() and not l.lstrip().startswith('--')]
print('si' if not malas else 'la cabecera que no va en las partes tiene algo que no es comentario: ' + malas[0][:80])
PY
revisa "los trozos de las $N partes, uno detrás de otro, son c6-banco.sql menos su cabecera de comentarios" "si" \
  "$(python3 -I "$TMP/trozos.py" "$DOCS" "$N")"
# EL MARGEN: c6-banco.sql con 100 KB más de comentario (al empezar la sección
# 4; y en la 2 y en la 11), partido en una carpeta aparte
cat > "$TMP/relleno.py" <<'PY'
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
for sec in sys.argv[3].split(','):
    m = re.search(r'(?m)^-- =+\n-- %s · ' % sec, s)
    linea = '-- (relleno de prueba de C-F21: un cambio grande en esta sección) ' + '.' * 30 + '\n'
    s = s[:m.start()] + linea * (102400 // len(linea.encode('utf-8')) + 1) + s[m.start():]
open(sys.argv[2], 'w', encoding='utf-8').write(s)
PY
for caso in "4" "2,11"; do
  d="$TMP/margen_${caso/,/_}"; mkdir -p "$d"
  python3 -I "$TMP/relleno.py" "$DOCS/c6-banco.sql" "$d/c6-banco.sql" "$caso"
  python3 -B "$DIR/partir-c6.py" --fuente "$d/c6-banco.sql" --destino "$d" > "$d/salida.txt" 2>&1; rc=$?
  mayor=$(for f in "$d"/c6-banco-parte*.sql; do wc -c < "$f"; done | sort -n | tail -n 1)
  revisa "el margen: con 100 KB más en la sección ${caso/,/ y otros 100 KB en la } el partidor corta por debajo del tope (la más grande, ${mayor:-?} bytes)" \
    "0|si" "$rc|$([ -n "$mayor" ] && [ "$mayor" -lt 650000 ] && echo si || echo no)"
  [ "$rc" = "0" ] || cat "$d/salida.txt"
done
# Dos c6 de mentira, hechos para que el corte más parejo caiga donde no se
# puede: (1) entre una función grande y su revoke, que va después de otra
# función chica; (2) entre un drop y el create que le sigue, delante de la
# función más grande. El partidor no corta ahí.
d="$TMP/mentira"; mkdir -p "$d/1" "$d/2"
cat > "$TMP/mentira.py" <<'PY'
import sys
r = lambda n: ''.join(f'  -- relleno {i:05d} ' + '.' * 60 + '\n' for i in range(n))
fn = lambda nombre, n: (f'create or replace function public.{nombre}() returns int language plpgsql as $$\nbegin\n{r(n)}'
                        f'  return 1;\nend $$;\n')
rv = lambda nombre: f'revoke execute on function public.{nombre}() from public, anon, authenticated;\n\n'
cab = ('-- La cabecera, solo comentarios.\n'
       "-- (Lo primero.)\nset local lock_timeout = '500ms';\n\n"
       '-- =====================================================================\n-- 0 · LA MARCA\n'
       '-- =====================================================================\n'
       'create or replace function public.fn_banco_version()\nreturns bigint language sql immutable as $$ select 2099010101::bigint $$;\n'
       'revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;\n\n')
pie = "comment on function public.fn_banco_version() is 'c6: la marca de mentira.';\nselect 1;\n"
if sys.argv[2] == '1':
    cuerpo = (fn('fn_zz_a', 800) + fn('fn_zz_b', 60) + rv('fn_zz_a') + rv('fn_zz_b')
              + fn('fn_zz_c', 400) + rv('fn_zz_c') + fn('fn_zz_d', 400) + rv('fn_zz_d'))
else:
    cuerpo = (fn('fn_zz_a', 400) + rv('fn_zz_a') + 'drop function if exists public.fn_zz_c(int);\n' + fn('fn_zz_c', 800)
              + rv('fn_zz_c') + fn('fn_zz_d', 400) + rv('fn_zz_d'))
open(sys.argv[1], 'w', encoding='utf-8').write(cab + cuerpo + pie)
PY
juntos() {  # juntos <carpeta> <patrón1> <patrón2>: ¿están en la misma parte?
  local f; for f in "$1"/c6-banco-parte*.sql; do
    if grep -q "$2" "$f"; then grep -q "$3" "$f" && echo si || echo "no ($(basename "$f"))"; return; fi
  done; echo "no está"
}
for m in 1 2; do
  python3 -I "$TMP/mentira.py" "$d/$m/c6-banco.sql" "$m"
  python3 -B "$DIR/partir-c6.py" --fuente "$d/$m/c6-banco.sql" --destino "$d/$m" > "$d/$m/salida.txt" 2>&1
  revisa "con el c6 de mentira $m, el partidor lo parte en $N" "0|$N" "$?|$(ls "$d/$m"/c6-banco-parte*.sql 2>/dev/null | wc -l)"
done
revisa "…y no corta entre una función y un revoke suyo de más abajo (fn_zz_a, con fn_zz_b en medio)" "si|si" \
  "$(juntos "$d/1" 'function public.fn_zz_a() returns' 'on function public.fn_zz_a() from')|$(juntos "$d/1" 'function public.fn_zz_b() returns' 'on function public.fn_zz_b() from')"
revisa "…ni después de un drop (va con el create que le sigue)" "si" \
  "$(juntos "$d/2" 'drop function if exists public.fn_zz_c' 'function public.fn_zz_c() returns')"
printf '%s\n' "create temp table _zz_queda (x int);" "insert into _zz_queda values (1);" >> "$d/2/c6-banco.sql"
python3 -B "$DIR/partir-c6.py" --fuente "$d/2/c6-banco.sql" --destino "$d/otra" > "$d/salida2.txt" 2>&1; rc=$?
revisa "…y no parte un archivo que deja una tabla temporal para la sentencia siguiente (lo dice y no escribe nada)" "1|1|0" \
  "$rc|$(grep -c 'deja una tabla temporal' "$d/salida2.txt")|$(ls "$d/otra" 2>/dev/null | wc -l)"

echo "== 2. A: c6-banco.sql entero; B: las $N partes, en orden"
base "$A" || { echo "FALLÓ la base $A" >&2; exit 2; }
base "$B" || { echo "FALLÓ la base $B" >&2; exit 2; }
base "$C" || { echo "FALLÓ la base $C" >&2; exit 2; }
foto "$C" > "$TMP/foto_c0.txt"
pegar "$A" "$DOCS/c6-banco.sql"; revisa "A: el archivo entero entra (${SEG} s)" "0" "$?"
pegar_partes "$B" "B" "${PARTES[@]}"
foto "$A" > "$TMP/foto_a.txt"; foto "$B" > "$TMP/foto_b.txt"
n=$(wc -l < "$TMP/foto_a.txt"); nf=$(grep -c '^funcion ' "$TMP/foto_a.txt")
revisa "la foto tiene sus objetos (más de 1.000: funciones, tablas, vistas, índices, policies, triggers, huellas)" "si" \
  "$([ "$n" -gt 1000 ] && echo si || echo "no ($n)")"
revisa "las $nf funciones de public: el md5 de cada una (definición, permisos, comentario), el mismo en B que en A" "0" \
  "$(difieren <(grep '^funcion ' "$TMP/foto_a.txt") <(grep '^funcion ' "$TMP/foto_b.txt"))"
revisa "la foto del catálogo de B es la de A ($n objetos)" "0" "$(difieren "$TMP/foto_a.txt" "$TMP/foto_b.txt")"
diff "$TMP/foto_a.txt" "$TMP/foto_b.txt" | head -10

echo "== 3. Una parte sin las de antes"
for k in "${PARTES[@]:1}"; do
  pegar "$C" "$(parte "$k")"; rc=$?
  revisa "C: la parte $k sola no entra" "3" "$rc"
  revisa "C: dice MX000 y que antes van las partes de esta versión" "1" \
    "$(grep -c "parte $k de $N) NO se aplicó, no se tocó nada: antes van las partes de esta misma versión" "$TMP/pegar.log")"
done
foto "$C" > "$TMP/foto_c1.txt"
revisa "C: la foto, igual que antes" "0" "$(difieren "$TMP/foto_c0.txt" "$TMP/foto_c1.txt")"
if [ "$N" -ge 3 ]; then
  pegar_partes "$C" "C" 1
  foto "$C" > "$TMP/foto_c2.txt"
  revisa "C: después de la 1, la base dice que está a medias (la 1 de $N)" "1" \
    "$(comentario_marca "$C" | grep -c "^c6-banco.sql A MEDIAS: pegada la parte 1 de $N ")"
  pegar "$C" "$(parte 3)"; rc=$?
  revisa "C: la 3 sin la 2 no entra" "3" "$rc"
  revisa "C: dice MX000 y que antes va la 2 (la última pegada es la 1)" "1" \
    "$(grep -c "parte 3 de $N) NO se aplicó, no se tocó nada: antes va la parte 2 de esta misma versión .*la última pegada es la 1" "$TMP/pegar.log")"
  foto "$C" > "$TMP/foto_c3.txt"
  revisa "C: la foto, igual que después de la 1" "0" "$(difieren "$TMP/foto_c2.txt" "$TMP/foto_c3.txt")"
  # (la parte 1 del partidor de antes no dejaba dicho nada: el comentario de
  # siempre en la marca nueva, con el banco a medias. Las huellas lo delatan)
  aviso1="$(comentario_marca "$C")"
  ed -d "$C" -c "comment on function public.fn_banco_version() is 'c6: la marca de esta versión del banco (AAAAMMDDNN).'" >/dev/null
  foto "$C" > "$TMP/foto_c5.txt"
  for k in "${PARTES[@]:1}"; do
    pegar "$C" "$(parte "$k")"; rc=$?
    revisa "C: con la 1 y el comentario de siempre (como la parte 1 de antes), la parte $k no entra" "3" "$rc"
    revisa "C: dice MX000 y que el banco no está entero" "1" \
      "$(grep -c "parte $k de $N) NO se aplicó, no se tocó nada: antes va la parte 1 de esta misma versión .*el banco no está entero" "$TMP/pegar.log")"
  done
  foto "$C" > "$TMP/foto_c6.txt"
  revisa "C: la foto, igual" "0" "$(difieren "$TMP/foto_c5.txt" "$TMP/foto_c6.txt")"
  # (de ahí, volver a pegar la 1 puede no bastar: si con el banco a medias las
  # huellas del libro ya no son las selladas, la 1 para —su precondición de
  # siempre, que pide volver a pegar c2, c3 y c4 antes—. Aquí se le devuelve
  # a mano lo que dejó la 1 y se sigue)
  ed -d "$C" -v aviso="$aviso1" >/dev/null <<< "comment on function public.fn_banco_version() is :'aviso';"
  pegar_partes "$C" "C" "${PARTES[@]:1}"
  foto "$C" > "$TMP/foto_c4.txt"
  revisa "C: con la 2 y las siguientes, la foto es la de A" "0" "$(difieren "$TMP/foto_a.txt" "$TMP/foto_c4.txt")"
fi

echo "== 4. Cada parte dos veces seguidas en B"
for k in "${PARTES[@]}"; do pegar_partes "$B" "B (otra vez)" "$k" "$k"; done
foto "$B" > "$TMP/foto_b2.txt"
revisa "la foto de B sigue siendo la de A" "0" "$(difieren "$TMP/foto_a.txt" "$TMP/foto_b2.txt")"

echo "== 5. Encima del archivo entero (A)"
pegar_partes "$A" "A" "$N"
foto "$A" > "$TMP/foto_a2.txt"
revisa "A: con la última parte sola, la foto no cambia" "0" "$(difieren "$TMP/foto_a.txt" "$TMP/foto_a2.txt")"
if [ "$N" -ge 3 ]; then
  pegar_partes "$A" "A" 2
  revisa "A: después de la 2 sola, la base dice que falta la 3" "1" \
    "$(comentario_marca "$A" | grep -c "^c6-banco.sql A MEDIAS: pegada la parte 2 de $N ")"
  pegar_partes "$A" "A" "${PARTES[@]:2}"
  foto "$A" > "$TMP/foto_a3.txt"
  revisa "A: con la 3, la foto vuelve a ser la de antes" "0" "$(difieren "$TMP/foto_a.txt" "$TMP/foto_a3.txt")"
fi

echo "== 6. c6-pruebas.sql en B"
cat > "$TMP/resumen.sql" <<'SQL'
\o
\pset tuples_only on
\pset format unaligned
select format('PRUEBAS total=%s ok=%s fallan=%s omitidas=%s', count(*), count(*) filter (where ok), count(*) filter (where not ok),
              count(*) filter (where ok is null)) from _pruebas;
SQL
ed -1 -d "$B" -c '\o /dev/null' -f "$DOCS/c6-pruebas.sql" -f "$TMP/resumen.sql" > "$TMP/pruebas.out" 2>&1; rc=$?
echo "     $(grep '^PRUEBAS' "$TMP/pruebas.out")"
revisa "c6-pruebas corrió entero" "0" "$rc"
revisa "c6-pruebas: nada en rojo" "0" "$(grep -o 'fallan=[0-9]*' "$TMP/pruebas.out" | cut -d= -f2)"

if [ "$malos" = "0" ]; then echo "PARTES c6 ok"; exit 0; else echo "PARTES c6 FALLA"; exit 1; fi
