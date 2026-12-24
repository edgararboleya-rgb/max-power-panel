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
#
# Y da igual cuánta basura haya: cada archivo se comprueba mientras llega, y al disco va solo
# lo que es del almacén. Se trabaja en CARPETA.trabajo, al lado de CARPETA, que se borra al
# terminar: si el disco se queda chico, basta pedir la carpeta en otro.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
[ $# -le 2 ] || falla "la carpeta lleva espacios en el nombre y va entre comillas. Asi: scripts/rescatar-escondidos.sh $1 $(printf %q "${*:2}")"
[ $# -eq 2 ] || falla "uso: scripts/rescatar-escondidos.sh 2027-01-31T12:00:00Z CARPETA"
num=''; hora=''
if [[ "$1" =~ ^[0-9a-f]{8,64}$ ]]; then num="$1"
else hora="$(date -u -d "$1" +%FT%TZ 2>/dev/null)" || falla "no entiendo la hora '$1'. Va asi, en hora UTC: 2027-01-31T12:00:00Z"
fi
D="$(realpath -m "$2")"; al_lado="$(dirname "$D")"; quitar="rm -rf $(printf %q "$D")"   # el nombre de un disco externo puede llevar espacios
[ ! -e "$D" ] || falla "ya existe la carpeta $D. Borrala primero: $quitar"
[ -d "$al_lado" ] && [ -w "$al_lado" ] || falla "no se puede escribir en $al_lado. Pon otra carpeta"
exige B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE
# Todo se hace al lado de la carpeta pedida: así ocupa un solo disco, el que se elija al pedirla.
TRABAJO_EN="$D.trabajo"; rm -rf "$TRABAJO_EN"
# shellcheck disable=SC2034  # la usa comun.sh si no cabe
OTRA_ORDEN="scripts/rescatar-escondidos.sh $(printf '%q DISCO/%q' "$1" "$(basename "$D")")"
SIN_AVISO=si; AVISO_URL=''; empezar "Rescate del almacen: $1"
direccion; bucket
export RESTIC_REPOSITORY="$D" RESTIC_PASSWORD="$RESTIC_CLAVE" NO_VINIERON="$TRABAJO/no-vinieron.txt"
# Sin las notas que restic guarda aparte (cache): gastan sitio, y con el disco lleno se queda parado sin decir nada.
restic() { command restic "$@" --no-cache; }
otra="Borra la carpeta ($quitar) y corre esto otra vez; si se repite, pide ayuda. Ver RESTAURAR.md, parte E."
malo="Borra la carpeta ($quitar) y prueba con la hora de una limpieza ANTERIOR. Ver RESTAURAR.md, parte E."
[ -z "$num" ] || malo="Pide ayuda: la copia sigue debajo en el bucket."
: > "$REGISTRO/bajar.txt"; : > "$NO_VINIERON"; echo - > "$TRABAJO/pedidos-ya.txt"
# no_vino: ¿quedó algo sin poderse bajar? (Puede ser internet, o un archivo puesto a propósito.)
no_vino() { [ -s "$NO_VINIERON" ] || return 1; mostrar_error "$REGISTRO/bajar.txt"; }
# mira ORDEN...: versiones.py; si no puede mirar el bucket, aquí se acaba.
mira() { versiones "$@" || { mostrar_error "$REGISTRO/bajar.txt"; falla "no se pudo mirar que hay debajo en el bucket. $otra"; }; }
# almacen CARPETA LLAVE CONFIG: un almacén vacío con esa llave y ese "config".
almacen() { mkdir -p "$1"/{keys,locks,snapshots,index,data}; cp "$2" "$1/keys/"; cp "$3" "$1/config"; }

# abrir_indices < NOMBRES: los descifra y deja en donde.txt en qué bulto está cada pedazo ("pedazo bulto") y en
# pesos.txt lo que pesa cada bulto ("bulto bytes"): sus pedazos, más lo que ocupa su lista de pedazos.
abrir_indices() {
  mira abre "$M" "$TRABAJO/abiertos"
  find "$TRABAJO/abiertos" -type f -exec cat {} + > "$TRABAJO/indices.json"
  jq -r '.packs[]? | .id as $b | .blobs[] | "\(.id) \($b)"' "$TRABAJO/indices.json" | LC_ALL=C sort -u > "$TRABAJO/donde.txt"
  jq -r '.packs[]? | "\(.id) \([36, (.blobs[] | .length + if .uncompressed_length then 41 else 37 end)] | add)"' "$TRABAJO/indices.json" | LC_ALL=C sort -u > "$TRABAJO/pesos.txt"
}
# mas_indices: los que no estaban a la vista a esa hora, de cien en cien, desde el más cercano.
mas_indices() {
  if [ ! -e "$TRABAJO/escondidos.txt" ]; then
    paso "falta algo: se busca en los indices que estaban escondidos (puede tardar unos minutos)"
    mira firmados index/ "$M" "$M/index" "$hora" todas "$TRABAJO/indices.txt" "$TRABAJO/mas.txt"
    awk -v h="${hora%Z}.000Z" '{ print ($2 <= h ? "a" : "b"), $2, $1 }' "$TRABAJO/mas.txt" > "$TRABAJO/orden.txt"
    { grep '^a' "$TRABAJO/orden.txt" | LC_ALL=C sort -r || true; grep '^b' "$TRABAJO/orden.txt" | LC_ALL=C sort || true; } | sed 's#.* index/##' > "$TRABAJO/escondidos.txt"
  fi
  [ -s "$TRABAJO/escondidos.txt" ] || return 1
  sed -n 1,100p "$TRABAJO/escondidos.txt" > "$TRABAJO/estos.txt"; sed -i 1,100d "$TRABAJO/escondidos.txt"
  abrir_indices < "$TRABAJO/estos.txt"
}
# bultos < BULTOS: los que hacen falta, con lo que pesan, como los pide versiones.py; y cuánto suman.
bultos() { LC_ALL=C sort -u | LC_ALL=C join - "$TRABAJO/pesos.txt" | sed 's#^\(..\)#data/\1/\1#'; }
suman() { awk '{ s += $2 } END { printf "%d\n", s }' "$1"; }
# caben BYTES: ¿cabe eso en el disco, y algo más para trabajar?
caben() { [ $(( $1 + 20000000 )) -lt "$(libre "$D")" ]; }
# completar: que a las copias que hay en D no les falte ningún pedazo. Mientras "check" diga que
# falta algo, busca en los índices en qué bulto está, lo trae y rehace el índice de D (así tampoco
# estorba un índice viejo que nombre bultos que ya no existen). Si no falta nada, no toca nada.
completar() {
  local rehecho=no pesa
  while ! restic check --no-lock >"$REGISTRO/falta.txt" 2>&1; do
    [ "$(libre "$TRABAJO")" -gt 3000000 ] || disco_lleno   # sin sitio ni para apuntar lo que falta, esto no acabaría nunca
    grep -aoE '[0-9a-f]{64}' "$REGISTRO/falta.txt" | LC_ALL=C sort -u | LC_ALL=C join - "$TRABAJO/donde.txt" \
      | awk 'NR == FNR {ya[$1]; next} !($2 in ya) && !hay[$1]++ {print $2}' "$TRABAJO/pedidos-ya.txt" - | LC_ALL=C sort -u > "$TRABAJO/bultos.txt" || true
    if [ -s "$TRABAJO/bultos.txt" ]; then
      bultos < "$TRABAJO/bultos.txt" > "$TRABAJO/pide.txt"; pesa="$(suman "$TRABAJO/pide.txt")"
      if caben "$pesa"; then
        [ "$TODOS" = si ] || paso "hay que bajar $(mb "$pesa") MB; en el disco hay $(( $(libre "$D") / 1048576 )) MB libres"
        cat "$TRABAJO/bultos.txt" >> "$TRABAJO/pedidos-ya.txt"
        mira trae "$D" < "$TRABAJO/pide.txt"
      elif [ "$TODOS" = si ]; then
        # Lo que se veía a esa hora llenó el disco, y no todo hace falta: puede haber bultos viejos vueltos a subir.
        paso "no cabe todo lo que se veia en el bucket: se empieza otra vez, y se bajan solo los que usan las copias"
        TODOS=no; rm -rf "$D/data"; mkdir "$D/data"; echo - > "$TRABAJO/pedidos-ya.txt"
      else sin_sitio "$(( pesa + $(du -s -B1 "$D" | cut -f1) ))" "no cabe en el disco de este equipo: hacen falta $(mb $((pesa + 20000000))) MB libres y quedan $(( $(libre "$D") / 1048576 )) MB"; fi
    elif [ "$rehecho" = si ]; then mas_indices || return 1; continue; fi
    restic repair index >"$REGISTRO/rehacer.txt" 2>&1 || return 1
    rehecho=si
  done
}

# 1. ¿Se ve lo que hay debajo? Todo lo demás se apoya en eso.
paso "mirando el bucket, tambien lo que esta debajo"
rc=0; probar_debajo || rc=$?
case "$rc" in
  0) ;;
  3) paso "OJO: el bucket no enseña nada escondido con esta llave. Si abajo sale INCOMPLETO, es por eso: RESTAURAR.md, parte E" ;;
  *) mostrar_error "$REGISTRO/bajar.txt"; falla "no se pudo mirar que hay debajo en el bucket. $otra" ;;
esac

# 2. Lo que abre el almacén: la llave y el "config". Desde los que se subieron primero, que son los
# de verdad; así no estorban las llaves que haya puesto otro. Cada intento, en su carpeta.
mira abren "$TRABAJO/abren"
M="$TRABAJO/abrir"; t=$SECONDS; abre=no
while read -r l; do
  while read -r f; do
    [ $(( SECONDS - t )) -lt 20 ] || { t=$SECONDS; paso "probando las llaves que hay en el bucket"; }
    rm -rf "$M"; almacen "$M" "$TRABAJO/abren/$l" "$TRABAJO/abren/$f"; rc=0
    restic -r "$M" cat config --no-lock >"$REGISTRO/abrir.txt" 2>&1 || rc=$?
    [ "$rc" -ne 0 ] || { abre=si; break 2; }
    # Si lo malo es el "config", con el siguiente. Si no, es que esa llave no es de esta contraseña.
    grep -qi config "$REGISTRO/abrir.txt" || break
  done < "$TRABAJO/abren/configs.txt"
done < "$TRABAJO/abren/llaves.txt"
if [ "$abre" = no ]; then
  ! no_vino || falla "no se pudo bajar la lista de copias. $otra"
  falla "lo rescatado no se abre con esa RESTIC_CLAVE. Mira que este bien escrita. Si lo esta, pide ayuda. Ver RESTAURAR.md, parte E."
fi
# D: lo rescatado. M: un almacén de trabajo, para abrir los índices. COPIAS: otro, para las copias.
COPIAS="$TRABAJO/copias"
almacen "$D" "$M/keys/"* "$M/config"; almacen "$COPIAS" "$M/keys/"* "$M/config"; : > "$NO_VINIERON"

# 3. Las copias. Con NUMERO, solo esa, y la hora es la del momento en que se subió.
if [ -n "$num" ]; then
  mira firmados "snapshots/$num" "$M" "$COPIAS/snapshots" '' una '' "$TRABAJO/copias.txt"
  [ "$(cat "$TRABAJO/copias.txt.nombres")" -gt 0 ] || falla "en el bucket no esta la copia $num, ni debajo. Mira el numero; si esta bien, pide ayuda"
  read -r buena subida _ < "$TRABAJO/copias.txt" || buena=''
  if [ -z "$buena" ] || ! restic -r "$COPIAS" cat snapshot "${buena#snapshots/}" --no-lock >/dev/null 2>&1; then
    ! no_vino || falla "no se pudo bajar la copia $num. Corre esto otra vez; si se repite, pide ayuda"
    falla "la copia $num esta debajo en el bucket, pero ninguna de sus versiones es la que subio el respaldo. Pide ayuda"
  fi
  hora="$(date -u -d "${subida:0:19}Z + 1 second" +%FT%TZ)"
  paso "la copia $num se subio a las $hora"
else mira firmados snapshots/ "$M" "$COPIAS/snapshots" "$hora" todas '' "$TRABAJO/copias.txt"; fi
ahora="$(date -d "$hora" +%s)"

# 4. Los índices que se veían a esa hora y, si es el almacén entero, los bultos que nombran.
mira firmados index/ "$M" "$M/index" "$hora" vistas '' "$TRABAJO/indices.txt"
sed 's#^index/\([0-9a-f]*\) .*#\1#' "$TRABAJO/indices.txt" > "$TRABAJO/estos.txt"; abrir_indices < "$TRABAJO/estos.txt"
TODOS=no
if [ -n "$num" ]; then cp "$COPIAS/$buena" "$D/snapshots/"
else
  find "$TRABAJO/abiertos" -type f -printf '%f\n' | while IFS= read -r i; do cp "$M/index/$i" "$D/index/"; done
  cut -d' ' -f1 "$TRABAJO/pesos.txt" | bultos > "$TRABAJO/pide.txt"; mira vistos "$hora" "$TRABAJO/a-la-vista.txt" < "$TRABAJO/pide.txt"
  sed 's#.*/##' "$TRABAJO/a-la-vista.txt" | bultos > "$TRABAJO/todos.txt"
  pesan="$(suman "$TRABAJO/todos.txt")"
  paso "hay que bajar $(mb "$pesan") MB, y hacen falta otros 200 para trabajar; en el disco hay $(( $(libre "$D") / 1048576 )) MB libres"
  if [ $((pesan + 200 * 1048576)) -lt "$(libre "$D")" ]; then TODOS=si; mira trae "$D" < "$TRABAJO/todos.txt"
  else paso "todos los bultos ($(mb "$pesan") MB) no caben en este disco: se bajan solo los que usan las copias"; fi

  # 5. Qué copias tocan. (Un índice o un candado de verdad, subido con el nombre de una copia, también va firmado,
  # pero no lleva nada dentro: no es una copia.) restic se para con la primera que no se abre, y la nombra: se aparta y sigue.
  # ("restic check" las diría todas de una vez, pero se cae si entre ellas hay una sin nada dentro.)
  leer_firmadas() { restic -r "$COPIAS" snapshots --no-lock --host respaldo --json 2>"$REGISTRO/firmadas.txt" | jq -c 'map(select(.tree))' > "$TRABAJO/firmadas.json"; }
  t=$SECONDS
  until leer_firmadas; do
    i="$(grep -oE 'failed to load snapshot [0-9a-f]{8,64}' "$REGISTRO/firmadas.txt" | head -n 1 || true)"; i="${i##* }"
    if [ -z "$i" ] || ! rm "$COPIAS/snapshots/$i"* 2>/dev/null; then mostrar_error "$REGISTRO/firmadas.txt"; falla "no se pudo leer la lista de copias. $malo"; fi
    [ $((SECONDS - t)) -lt 20 ] || { t=$SECONDS; paso "mirando las copias: se apartan las que no se abren"; }
  done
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
  # Y la que cada una de esas más nuevas dice que era la anterior, si no lo es ya: quien esconda las dos mientras corre la
  # limpieza deja una más nueva que la lista cuya anterior no está en ella.
  jq -r --rawfile nombra "$TRABAJO/nombra.txt" 'def seg: .time[0:19] + "Z" | fromdate;
    (reduce ($nombra | split("\n"))[] as $x ({}; .[$x] = true)) as $en | (reduce .[] as $x ({}; .[$x.id] = true)) as $hay
    | (("base", "archivos") as $t | [.[] | select((.tags // [])[0] == $t)] | (map(select($en[.id]) | seg) | max) as $u | .[] | select($en[.id] or $u == null or seg > $u)
        | .id, (select($en[.id] | not) | .parent // empty | select($hay[.]))),
      ([.[] | select(.tags == ["limpieza"])] | sort_by(.time) | .[-8:][].id)' "$TRABAJO/firmadas.json" | LC_ALL=C sort -u > "$TRABAJO/tocan.txt"
  while IFS= read -r i; do cp "$COPIAS/snapshots/$i" "$D/snapshots/"; done < "$TRABAJO/tocan.txt"
  sed -n 's#^snapshots/\([0-9a-f]*\) .* 1$#\1#p' "$TRABAJO/copias.txt" | LC_ALL=C sort > "$TRABAJO/se-veian.txt"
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
paso "todo bajado: se lee entero, byte a byte, para comprobarlo (puede tardar unos minutos)"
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
# Lo que no se dejó bajar y podía ser una copia. De una de la lista ya se habría visto que falta; de una más nueva, no.
n="$(grep '^snapshots/' "$NO_VINIERON" | sort -u | wc -l || true)"
if [ "$n" -gt 0 ]; then
  mostrar_error "$REGISTRO/bajar.txt"
  falla "lo rescatado esta entero, pero $n archivos no se dejaron bajar y pueden ser copias de las mas nuevas (numeros: $(sed -n 's#^snapshots/\(.\{8\}\).*#\1#p' "$NO_VINIERON" | sort -u | sed -n 1,5p | paste -sd' ')). Borra la carpeta ($quitar) y repite con la misma hora; si sale igual tres veces, sirve asi. Ver RESTAURAR.md, parte E."
fi
paso "almacen rescatado, entero y completo en $D"
