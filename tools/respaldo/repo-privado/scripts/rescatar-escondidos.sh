#!/usr/bin/env bash
# =====================================================================
# rescatar-escondidos.sh HORA CARPETA
# rescatar-escondidos.sh NUMERO CARPETA — para cuando alguien "borró" las
# copias con la llave robada. La llave no borra de verdad: solo esconde, y
# lo escondido sigue en Backblaze 400 días. Con HORA (2027-01-31T12:00:00Z)
# arma en una carpeta nueva el almacén de entonces, dice qué trae y comprueba
# que no le falte nada. Con el NUMERO de una copia (1a2b3c4d) trae solo esa.
#
# No se fía de lo que se veía en el bucket a esa hora: quien tenga la llave
# puede haber escondido, tapado, vuelto a subir o añadido lo que quiera, también
# justo en ese segundo. Se apoya en lo que él no puede falsificar:
#   - en un almacén de restic el nombre de cada archivo es la huella (sha256) de
#     lo que lleva dentro: de cada nombre se trae la versión que cuadra, esté a la
#     vista, escondida o tapada;
#   - las copias, las listas de la limpieza y los índices van firmados con la
#     contraseña: qué copias tocan lo dice la última lista (las que nombra y las
#     más nuevas que ella), y qué bultos hacen falta, los índices.
# Lo que sobra se queda fuera. Las copias subidas después de HORA no cuentan.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
[ $# -eq 2 ] || falla "uso: rescatar-escondidos.sh 2027-01-31T12:00:00Z CARPETA"
num=''; ahora=''
if [[ "$1" =~ ^[0-9a-f]{8,64}$ ]]; then num="$1"
else ahora="$(date -d "$1" +%s 2>/dev/null)" || falla "no entiendo la hora '$1'. Va asi, en hora UTC: 2027-01-31T12:00:00Z"
fi
[ ! -e "$2" ] || falla "ya existe la carpeta $2. Borrala primero: rm -rf $2"
exige B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE
SIN_AVISO=si; AVISO_URL=''; empezar "Rescate del almacen: $1"
direccion; bucket
D="$2"
export RESTIC_REPOSITORY="$D" RESTIC_PASSWORD="$RESTIC_CLAVE" RESTIC_CACHE_DIR="$TRABAJO/cache"
otra="Borra la carpeta (rm -rf $D) y corre esto otra vez; si se repite, pide ayuda. Ver RESTAURAR.md, parte E."
malo="Borra la carpeta (rm -rf $D) y prueba con la hora de una limpieza ANTERIOR. Ver RESTAURAR.md, parte E."
[ -z "$num" ] || malo="Pide ayuda: la copia sigue debajo en el bucket."
: > "$REGISTRO/bajar.txt"; : > "$TRABAJO/no-vinieron.txt"; : > "$TRABAJO/donde.txt"; : > "$TRABAJO/leidos.txt"; echo - > "$TRABAJO/pedidos-ya.txt"
# no_vino: ¿quedó algo sin poderse bajar? (Puede ser internet, o un archivo puesto a propósito.)
no_vino() { [ -s "$TRABAJO/no-vinieron.txt" ] || return 1; mostrar_error "$REGISTRO/bajar.txt"; }
# almacen CARPETA LLAVE CONFIG: un almacén vacío con esa llave y ese "config".
almacen() { mkdir -p "$1"/{keys,locks,snapshots,index,data}; cp "$2" "$1/keys/"; cp "$3" "$1/config"; }

# traer CARPETA < NOMBRES: deja ahí cada uno de esos archivos. Va probando sus versiones desde la
# primera que se subió, que es la de restic, hasta dar con la que cuadra con su nombre.
traer() {
  local d="$1" v=0 n ruta b p="$TRABAJO/pedidos.txt"
  mkdir -p "$d"; LC_ALL=C sort -u > "$p"; : > "$TRABAJO/no-bajo.txt"
  while [ -s "$p" ] && [ "$v" -lt 100 ]; do
    jq -r --rawfile p "$p" --argjson v "$v" '(reduce ($p | split("\n"))[] as $x ({}; .[$x] = true)) as $p
      | map(select($p[.n])) | group_by(.n)[] | sort_by(.hora)[$v] // empty | .ruta' "$TRABAJO/catalogo.json" > "$TRABAJO/rutas.txt"
    [ -s "$TRABAJO/rutas.txt" ] || break
    b="$d/bajando"; versiones "$b" < "$TRABAJO/rutas.txt" || true
    while IFS= read -r ruta; do
      n="${ruta%/*}"
      if [ ! -f "$b/$ruta" ]; then echo "$n" >> "$TRABAJO/no-bajo.txt"
      elif [ "$(huella "$b/$ruta")" = "${n##*/}" ]; then mkdir -p "$d/${n%/*}"; mv -f "$b/$ruta" "$d/$n"; fi
    done < "$TRABAJO/rutas.txt"
    rm -rf "$d/bajando"
    while IFS= read -r n; do [ -f "$d/$n" ] || echo "$n"; done < "$p" > "$p.faltan"; mv "$p.faltan" "$p"
    v=$((v + 1))
  done
  LC_ALL=C sort -u "$TRABAJO/no-bajo.txt" | LC_ALL=C comm -12 - "$p" >> "$TRABAJO/no-vinieron.txt"
}
# leer_indices < NOMBRES: los trae y los abre. Uno que no se abra no es de este almacén: no cuenta.
# Deja en donde.txt en qué bultos está cada pedazo ("pedazo bulto").
abrir_indice() {
  if restic -r "$M" cat index "$1" --no-lock > "$TRABAJO/abriendo/$1" 2>/dev/null; then mv "$TRABAJO/abriendo/$1" "$TRABAJO/abiertos/"; fi
}
leer_indices() {
  local i
  cat > "$TRABAJO/estos.txt"; cat "$TRABAJO/estos.txt" >> "$TRABAJO/leidos.txt"
  traer "$M" < "$TRABAJO/estos.txt"
  while IFS= read -r i; do [ ! -f "$M/$i" ] || printf '%s\n' "${i#index/}"; done < "$TRABAJO/estos.txt" | xargs -r -n 1 -P 4 bash -c 'abrir_indice "$1"' _
  find "$TRABAJO/abiertos" -type f -exec cat {} + | jq -r '.packs[]? | .id as $b | .blobs[] | "\(.id) \($b)"' | LC_ALL=C sort -u > "$TRABAJO/donde.txt"
}
export -f abrir_indice
# mas_indices: los que no estaban a la vista a esa hora, de cien en cien, desde el más cercano.
mas_indices() {
  jq -r --rawfile ya "$TRABAJO/leidos.txt" --arg h "$hora" '(reduce ($ya | split("\n"))[] as $x ({}; .[$x] = true)) as $ya
    | [.[] | select((.n | startswith("index/")) and ($ya[.n] | not))] | group_by(.n) | map(min_by(.hora))
    | (map(select(.hora <= $h)) | sort_by(.hora) | reverse) + (map(select(.hora > $h)) | sort_by(.hora)) | .[:100][].n' "$TRABAJO/catalogo.json" > "$TRABAJO/mas.txt"
  [ -s "$TRABAJO/mas.txt" ] || return 1
  paso "falta algo: se busca en los indices que estaban escondidos (puede tardar unos minutos)"
  leer_indices < "$TRABAJO/mas.txt"
}
# completar: que a las copias que hay en D no les falte ningún pedazo. Mientras "check" diga que
# falta algo, busca en los índices en qué bulto está, lo trae y rehace el índice de D (así tampoco
# estorba un índice viejo que nombre bultos que ya no existen). Si no falta nada, no toca nada.
completar() {
  local rehecho=no
  while ! restic check --no-lock >"$REGISTRO/falta.txt" 2>&1; do
    grep -aoE '[0-9a-f]{64}' "$REGISTRO/falta.txt" | LC_ALL=C sort -u | LC_ALL=C join - "$TRABAJO/donde.txt" \
      | awk 'NR == FNR {ya[$1]; next} !($2 in ya) && !hay[$1]++ {print $2}' "$TRABAJO/pedidos-ya.txt" - | LC_ALL=C sort -u > "$TRABAJO/bultos.txt" || true
    if [ -s "$TRABAJO/bultos.txt" ]; then
      cat "$TRABAJO/bultos.txt" >> "$TRABAJO/pedidos-ya.txt"
      sed 's#^\(..\)#data/\1/\1#' "$TRABAJO/bultos.txt" | traer "$D"
    elif [ "$rehecho" = si ]; then mas_indices || return 1; continue; fi
    restic repair index >"$REGISTRO/rehacer.txt" 2>&1 || return 1
    rehecho=si
  done
}

# 1. Todo lo que hay en el bucket con nombre de restic, y todas las veces que se subió.
paso "mirando el bucket, tambien lo que esta debajo"
bultos=(data/{{0..9},{a..f}}{{0..9},{a..f}}/)   # las 256 carpetas de restic, una por una: las que ponga otro ni se miran
debajo config keys/ snapshots/ index/ locks/ prueba-de-borrado.txt "${bultos[@]}" \
  || { mostrar_error "$REGISTRO/debajo.txt"; falla "no se pudo mirar que hay debajo en el bucket. $otra"; }
probar_debajo >/dev/null || paso "OJO: el bucket no enseña nada escondido con esta llave. Si abajo sale INCOMPLETO, es por eso: RESTAURAR.md, parte E"
# Con hora, las copias y las listas subidas después no cuentan. Lo demás da igual cuándo: su nombre
# dice si es bueno. Los tamaños: restic no hace llaves, copias ni índices tan grandes.
jq -c --argjson t "${ahora:-4102444800}" 'map(select(
    if .n == "config" or (.n | startswith("keys/")) then .bytes < 100000
    elif .n | startswith("snapshots/") then .bytes < 1000000 and (.hora[0:19] + "Z" | fromdate) <= $t
    elif .n | startswith("index/") then .bytes < 100000000
    else (.n | startswith("data/")) end))' "$TRABAJO/debajo.json" > "$TRABAJO/catalogo.json"

# 2. Lo que abre el almacén: la llave y el "config". Desde los que se subieron primero, que son los
# de verdad; así no estorban las llaves que haya puesto otro. Cada intento, en su carpeta.
jq -r '[.[] | select(.n | startswith("keys/"))] | group_by(.n) | map(min_by(.hora)) | sort_by(.hora)[:200][].n' "$TRABAJO/catalogo.json" > "$TRABAJO/llaves.txt"
traer "$TRABAJO/sueltas" < "$TRABAJO/llaves.txt"
jq -r '[.[] | select(.n == "config")] | sort_by(.hora)[:200][].ruta' "$TRABAJO/catalogo.json" > "$TRABAJO/configs.txt"
versiones "$TRABAJO/configs" < "$TRABAJO/configs.txt" || echo config >> "$TRABAJO/no-vinieron.txt"
M=''; i=0
while IFS= read -r l; do
  [ -f "$TRABAJO/sueltas/$l" ] || continue
  while IFS= read -r c; do
    [ -f "$TRABAJO/configs/$c" ] || continue
    i=$((i + 1)); almacen "$TRABAJO/abrir/$i" "$TRABAJO/sueltas/$l" "$TRABAJO/configs/$c"; rc=0
    restic -r "$TRABAJO/abrir/$i" cat config --no-lock >"$REGISTRO/abrir.txt" 2>&1 || rc=$?
    case "$rc" in 0) M="$TRABAJO/abrir/$i"; break 2 ;; 12) break ;; esac   # 12: esa llave no es de esta contraseña
  done < "$TRABAJO/configs.txt"
done < "$TRABAJO/llaves.txt"
if [ -z "$M" ]; then
  ! no_vino || falla "no se pudo bajar la lista de copias. $otra"
  falla "lo rescatado no se abre con esa RESTIC_CLAVE. Mira que este bien escrita. Si lo esta, pide ayuda. Ver RESTAURAR.md, parte E."
fi
# D: lo rescatado. M: un almacén de trabajo, para abrir los índices. COPIAS: otro, para las copias.
export M; COPIAS="$TRABAJO/copias"
almacen "$D" "$M/keys/"* "$M/config"; almacen "$COPIAS" "$M/keys/"* "$M/config"
mkdir -p "$TRABAJO"/{abriendo,abiertos,ajenas}; : > "$TRABAJO/no-vinieron.txt"

# 3. Las copias. Con NUMERO, solo esa, y la hora es la del momento en que se subió.
if [ -n "$num" ]; then
  jq -r --arg n "snapshots/$num" '.[] | select(.n | startswith($n)) | .n' "$TRABAJO/catalogo.json" | sort -u > "$TRABAJO/esa.txt"
  [ -s "$TRABAJO/esa.txt" ] || falla "en el bucket no esta la copia $num, ni debajo. Mira el numero; si esta bien, pide ayuda"
  traer "$COPIAS" < "$TRABAJO/esa.txt"; buena=''
  while IFS= read -r n; do
    if [ -f "$COPIAS/$n" ] && restic -r "$COPIAS" cat snapshot "${n#snapshots/}" --no-lock >/dev/null 2>&1; then buena="$n"; fi
  done < "$TRABAJO/esa.txt"
  if [ -z "$buena" ]; then
    ! no_vino || falla "no se pudo bajar la copia $num. Corre esto otra vez; si se repite, pide ayuda"
    falla "la copia $num esta debajo en el bucket, pero ninguna de sus versiones es la que subio el respaldo. Pide ayuda"
  fi
  ahora=$(( $(jq -r --arg n "$buena" '[.[] | select(.n == $n) | .hora[0:19] + "Z" | fromdate] | min' "$TRABAJO/catalogo.json") + 1 ))
else
  jq -r '.[] | select(.n | startswith("snapshots/")) | .n' "$TRABAJO/catalogo.json" | traer "$COPIAS"
fi
hora="$(date -u -d "@$ahora" +%FT%TZ)"
[ -z "$num" ] || paso "la copia $num se subio a las $hora"
a_la_vista "$hora" > "$TRABAJO/a-la-vista.txt"
LC_ALL=C sort -u -o "$TRABAJO/a-la-vista.txt" "$TRABAJO/a-la-vista.txt"

# 4. Los índices que se veían a esa hora y, si es el almacén entero, los bultos que nombran.
leer_indices < <(grep -aE '^index/[0-9a-f]{64}$' "$TRABAJO/a-la-vista.txt" || true)
if [ -n "$num" ]; then cp "$COPIAS/$buena" "$D/snapshots/"
else
  find "$TRABAJO/abiertos" -type f -printf '%f\n' | while IFS= read -r i; do cp "$M/index/$i" "$D/index/"; done
  cut -d' ' -f2 "$TRABAJO/donde.txt" | sort -u | sed 's#^\(..\)#data/\1/\1#' | LC_ALL=C comm -12 - "$TRABAJO/a-la-vista.txt" > "$TRABAJO/todos.txt"
  pesan="$(jq --rawfile p "$TRABAJO/todos.txt" '(reduce ($p | split("\n"))[] as $x ({}; .[$x] = true)) as $p | [.[] | select($p[.n])] | group_by(.n) | map(min_by(.hora).bytes) | add // 0' "$TRABAJO/catalogo.json")"
  if [ $((pesan + 500000000)) -lt "$(df --output=avail -B1 "$D" | tail -n 1)" ]; then traer "$D" < "$TRABAJO/todos.txt"
  else paso "todos los bultos ($((pesan / 1048576)) MB) no caben en este disco: se bajan solo los que usan las copias"; fi

  # 5. Qué copias tocan. Una que no se abre no es del respaldo: se aparta.
  restic -r "$COPIAS" snapshots --no-lock --json >/dev/null 2>&1 || {
    { restic -r "$COPIAS" check --no-lock 2>&1 || true; } | sed -nE 's/^.*snapshot error ([0-9a-f]{64}):.*/\1/p' | LC_ALL=C sort -u > "$TRABAJO/no-son.txt"
    while IFS= read -r i; do mv "$COPIAS/snapshots/$i" "$TRABAJO/ajenas/"; done < "$TRABAJO/no-son.txt"; }
  restic -r "$COPIAS" snapshots --no-lock --host respaldo --json > "$TRABAJO/firmadas.json" 2>"$REGISTRO/firmadas.txt" || { mostrar_error "$REGISTRO/firmadas.txt"; falla "no se pudo leer la lista de copias. $malo"; }
  # Las copias que nombra la última lista de la limpieza, y las más nuevas que ellas. Y las 8 últimas listas, las que deja la limpieza.
  l="$(jq -r '[.[] | select(.tags == ["limpieza"])] | max_by(.time) | .id // empty' "$TRABAJO/firmadas.json")"
  : > "$TRABAJO/nombra.txt"
  if [ -n "$l" ]; then
    cp "$COPIAS/snapshots/$l" "$D/snapshots/"
    if ! completar || ! restic dump --no-lock "$l" "$(restic ls --no-lock --json "$l" 2>/dev/null | jq -r 'select(.name == "lista.txt") | .path')" > "$TRABAJO/nombra.txt" 2>"$REGISTRO/lista.txt"; then
      ! no_vino || falla "no se pudieron bajar los bultos de las copias. $otra"
      mostrar_error "$REGISTRO/falta.txt"; falla "no se pudo leer la lista de copias de la ultima limpieza. $malo"
    fi
  fi
  jq -r --rawfile nombra "$TRABAJO/nombra.txt" 'def seg: .time[0:19] + "Z" | fromdate;
    (reduce ($nombra | split("\n"))[] as $x ({}; .[$x] = true)) as $en
    | (("base", "archivos") as $t | [.[] | select((.tags // [])[0] == $t)] | (map(select($en[.id]) | seg) | max) as $u | .[] | select($en[.id] or $u == null or seg > $u) | .id),
      ([.[] | select(.tags == ["limpieza"])] | sort_by(.time) | .[-8:][].id)' "$TRABAJO/firmadas.json" | LC_ALL=C sort -u > "$TRABAJO/tocan.txt"
  while IFS= read -r i; do cp "$COPIAS/snapshots/$i" "$D/snapshots/"; done < "$TRABAJO/tocan.txt"
  sed -n 's#^snapshots/##p' "$TRABAJO/a-la-vista.txt" > "$TRABAJO/se-veian.txt"
  n="$(LC_ALL=C comm -23 "$TRABAJO/tocan.txt" "$TRABAJO/se-veian.txt" | wc -l)"
  [ "$n" -eq 0 ] || paso "$n copias o listas no estaban a la vista a esa hora: se sacaron de debajo"
  jq -r '.[].id' "$TRABAJO/firmadas.json" | LC_ALL=C sort | LC_ALL=C comm -12 - "$TRABAJO/se-veian.txt" | LC_ALL=C comm -23 - "$TRABAJO/tocan.txt" > "$TRABAJO/fuera.txt"
  n="$(wc -l < "$TRABAJO/fuera.txt")"
  if [ "$n" -gt 0 ]; then
    paso "se dejaron fuera $n copias que se veian a esa hora y no estan en la lista de la limpieza: viejas que ella ya quito y alguien volvio a subir, o que estaban escondidas cuando corrio"
    jq -r --rawfile fuera "$TRABAJO/fuera.txt" '(reduce ($fuera | split("\n"))[] as $x ({}; .[$x] = true)) as $f
      | [.[] | select($f[.id])] | sort_by(.time) | .[-10:][] | "    \(.tags[0]) del \(.time[0:16]) UTC (numero \(.short_id))"' "$TRABAJO/firmadas.json"
  fi
fi

# 6. Que estén enteras: primero que no falte ningún pedazo, y luego se lee todo, byte a byte.
completar || { ! no_vino || falla "no se pudieron bajar los bultos de las copias. $otra"; mostrar_error "$REGISTRO/falta.txt"; falla "lo rescatado no esta entero. $malo"; }
callado leer-todo restic check --read-data --no-lock || falla "lo rescatado no esta entero. $malo"
revisar_copias "$ahora" || falla "$PORQUE. $malo"
if [ -n "$num" ]; then
  jq -e --arg n "$num" 'any(.[]; .id | startswith($n))' "$TRABAJO/copias.json" >/dev/null || falla "la copia $num no viene. $malo"
  paso "la copia $num viene entera en $D"
  exit 0
fi
for t in base archivos; do
  jq -r --arg t "$t" --argjson ahora "$ahora" '[.[] | select(.tags[0] == $t)] | sort_by(.time) | "trae \(length) copias de \($t)"
    + if length == 0 then "" else ": de \(.[0].time[0:10]) (numero \(.[0].short_id)) a \(.[-1].time[0:16]) UTC, \(($ahora - (.[-1].time[0:19] + "Z" | fromdate)) / 3600 | floor) h antes de la hora del rescate" end' "$TRABAJO/copias.json"
done
mal=''
if [ -z "$LISTA" ]; then mal="no viene la lista que deja cada limpieza (si todavia no habia corrido ninguna, es normal: lo bajado sirve)"
elif [ -n "$NO_CASILLA" ]; then mal="$NO_CASILLA"
else
  echo "trae la lista de la limpieza del ${LISTA:0:10} y no falta ninguna de ella"
  [ -z "$ACEPTA" ] || echo "ademas: $ACEPTA"
  for t in base archivos; do
    u="$(jq -r --arg t "$t" '[.[] | select(.tags[0] == $t) | .time] | max // ""' "$TRABAJO/copias.json")"
    h="$([ -z "$u" ] || horas_de_mas "$t" "$u" "$ahora")"
    if [ -z "$u" ]; then mal="no viene ninguna copia de $t"
    elif [ -n "$h" ]; then mal="la copia mas nueva de $t es de $h horas antes de la hora que pusiste"; fi
  done
fi
if [ -n "$mal" ]; then
  ! no_vino || mal="$mal; ademas, algun archivo no se dejo bajar: si fue internet, basta repetir con la misma hora"
  falla "lo rescatado esta INCOMPLETO: $mal. $malo"
fi
paso "almacen rescatado, entero y completo en $D"
