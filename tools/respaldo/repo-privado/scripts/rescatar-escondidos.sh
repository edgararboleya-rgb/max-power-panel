#!/usr/bin/env bash
# =====================================================================
# rescatar-escondidos.sh FECHA CARPETA
# rescatar-escondidos.sh NUMERO CARPETA — para cuando alguien "borró" las
# copias con la llave robada. La llave no borra de verdad: solo esconde, y
# lo escondido sigue en Backblaze 400 días. Esto baja el almacén entero tal
# como estaba en FECHA (ejemplo 2027-01-31T12:00:00Z) a una carpeta nueva,
# dice qué trae y comprueba que no le falte nada: una hora de DESPUÉS del
# sabotaje da un almacén que se abre bien y está casi vacío.
# Con el NUMERO de una copia (1a2b3c4d), la hora la busca aquí: la del momento
# en que esa copia se subió. Sirve aunque la escondieran o la taparan enseguida.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
[ $# -eq 2 ] || falla "uso: rescatar-escondidos.sh 2027-01-31T12:00:00Z CARPETA"
hora="$1"; num=''
if [[ "$1" =~ ^[0-9a-f]{8,64}$ ]]; then num="$1"; ahora=0
else ahora="$(date -d "$1" +%s 2>/dev/null)" || falla "no entiendo la hora '$1'. Va asi, en hora UTC: 2027-01-31T12:00:00Z"
fi
[ ! -e "$2" ] || falla "ya existe la carpeta $2. Borrala primero: rm -rf $2"
exige B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE
SIN_AVISO=si; AVISO_URL=''; empezar "Rescate del almacen como estaba el $1"
direccion; bucket
if [ -n "$num" ]; then
  # Todas las veces que se subió ese archivo, también las escondidas. La buena es la que
  # restic subió: su nombre es la huella (sha256) de lo que lleva dentro. Así no engaña
  # quien la tapó con basura enseguida, ni aunque fuera en el mismo segundo. Una que no se
  # pueda bajar no para el rescate: puede ser un archivo puesto a propósito. Se prueba con las demás.
  debajo 'snapshots/**' || { mostrar_error "$REGISTRO/debajo.txt"; falla "no se pudo mirar que hay debajo en el bucket. Corre esto otra vez"; }
  jq -r --arg n "snapshots/$num" 'map(select(.n | startswith($n))) | sort_by(.hora)[] | [.hora, .n, .ruta] | @tsv' "$TRABAJO/debajo.json" > "$TRABAJO/veces.txt"
  [ -s "$TRABAJO/veces.txt" ] || falla "en el bucket no esta la copia $num, ni debajo. Mira el numero; si esta bien, pide ayuda"
  buena=''; sin_bajar=0
  while IFS=$'\t' read -r hora n ruta; do
    rm -f "$TRABAJO/esa"
    version "$ruta" "$TRABAJO/esa" || { sin_bajar=$((sin_bajar + 1)); continue; }
    if [ "$(huella "$TRABAJO/esa")" = "${n#snapshots/}" ]; then buena="${n#snapshots/}"; break; fi
  done < "$TRABAJO/veces.txt"
  if [ -z "$buena" ]; then
    [ "$sin_bajar" -eq 0 ] || { mostrar_error "$REGISTRO/version.txt"; falla "no se pudo bajar la copia $num. Corre esto otra vez; si se repite, pide ayuda"; }
    falla "la copia $num esta debajo en el bucket, pero ninguna de sus versiones es la que subio el respaldo. Pide ayuda"
  fi
  ahora=$(( $(date -d "$hora" +%s) + 1 )); hora="$(date -u -d "@$ahora" +%FT%TZ)"
  paso "la copia $num se subio a las $hora"
fi
# Quien tenga la llave puede subir archivos con cualquier nombre, y uno solo que no se deje
# bajar pararía el rescate entero. Por eso no se baja "todo lo del bucket", sino lo que es del
# almacén: primero lo que tiene nombre de restic (sin "locks", los candados de trabajos de
# entonces: con ellos restic se quedaría esperando)...
otra="Borra la carpeta (rm -rf $2) y corre esto otra vez; si se repite, pide ayuda. Ver RESTAURAR.md, parte E."
callado bajar como_estaba "$hora" "$2" --include '/config' --include '/{index,snapshots}/{{[0-9a-f]{64}}}' || falla "no se pudo bajar la lista de copias. $otra"
# Las llaves, aparte: restic las prueba por orden de nombre y se queda con la primera que abre, así
# que las que ponga otro detrás de la buena no se notan en ningún trabajo. Aquí se prueban igual,
# una por una, y se queda solo la que abre; que alguna no se deje bajar no para el rescate.
como_estaba "$hora" "$TRABAJO/llaves" --include '/keys/{{[0-9a-f]{64}}}' >"$REGISTRO/bajar-llaves.txt" 2>&1 || true
mkdir -p "$2/keys" "$2/locks" "$2/snapshots" "$2/index" "$2/data" "$TRABAJO/indices"
# La copia pedida va SIEMPRE por la versión buena: a esa hora podía estar ya escondida o tapada.
[ -z "$num" ] || cp -f "$TRABAJO/esa" "$2/snapshots/$buena"
export RESTIC_REPOSITORY="$2" RESTIC_PASSWORD="$RESTIC_CLAVE" RESTIC_CACHE_DIR="$TRABAJO/cache"
malo="Borra la carpeta (rm -rf $2) y prueba con la hora de una limpieza ANTERIOR. Ver RESTAURAR.md, parte E."
[ -z "$num" ] || malo="Pide ayuda: la copia sigue debajo en el bucket."
abre=no
for l in "$TRABAJO/llaves/keys/"*; do
  [ -f "$l" ] && [ "$(huella "$l")" = "${l##*/}" ] || continue
  cp "$l" "$2/keys/"
  if restic cat config --no-lock >"$REGISTRO/abrir.txt" 2>&1; then abre=si; break; fi
  rm -f "$2/keys/${l##*/}"
done
[ "$abre" = si ] || falla "lo rescatado no se abre con esa RESTIC_CLAVE. Mira que este bien escrita. Si lo esta: $malo"
# ...y luego los bultos que nombran sus índices, que van cifrados y firmados: esos nombres no los pone nadie de fuera.
indice() { restic cat index "$1" --no-lock > "$TRABAJO/indices/$1"; }
export -f indice
callado indices xargs -r -n 1 -P 4 bash -c 'indice "$1"' _ < <(find "$2/index" -type f -printf '%f\n') || falla "lo rescatado no esta entero. $malo"
find "$TRABAJO/indices" -type f -exec cat {} + | jq -r '.packs[]?.id | "data/" + .[0:2] + "/" + .' | LC_ALL=C sort -u > "$TRABAJO/bultos.txt"
callado bajar-bultos como_estaba "$hora" "$2" --files-from-raw "$TRABAJO/bultos.txt" || falla "no se pudieron bajar los bultos de las copias. $otra"
callado leer-todo restic check --read-data --no-lock || falla "lo rescatado no esta entero. $malo"
revisar_copias "$ahora" || falla "$PORQUE. $malo"
for t in base archivos; do
  jq -r --arg t "$t" --argjson ahora "$ahora" '[.[] | select(.tags[0] == $t)] | sort_by(.time) | "trae \(length) copias de \($t)"
    + if length == 0 then "" else ": de \(.[0].time[0:10]) (numero \(.[0].short_id)) a \(.[-1].time[0:16]) UTC, \(($ahora - (.[-1].time[0:19] + "Z" | fromdate)) / 3600 | floor) h antes de la hora del rescate" end' "$TRABAJO/copias.json"
done
if [ -n "$num" ]; then
  jq -e --arg n "$num" 'any(.[]; .id | startswith($n))' "$TRABAJO/copias.json" >/dev/null || falla "la copia $num no viene. $malo"
  paso "la copia $num viene entera en $2"
  exit 0
fi
mal=''
if [ -z "$LISTA" ]; then mal="no viene la lista que deja cada limpieza (si todavia no habia corrido ninguna, es normal: lo bajado sirve)"
elif [ -n "$AVISO" ]; then mal="$AVISO"
else
  echo "trae la lista de la limpieza del ${LISTA:0:10} y no falta ninguna de ella"
  for t in base archivos; do
    u="$(jq -r --arg t "$t" '[.[] | select(.tags[0] == $t) | .time] | max // ""' "$TRABAJO/copias.json")"
    h="$([ -z "$u" ] || horas_de_mas "$t" "$u" "$ahora")"
    if [ -z "$u" ]; then mal="no viene ninguna copia de $t"
    elif [ -n "$h" ]; then mal="la copia mas nueva de $t es de $h horas antes de la hora que pusiste"; fi
  done
fi
[ -z "$mal" ] || falla "lo rescatado esta INCOMPLETO: $mal. $malo"
paso "almacen rescatado, entero y completo en $2"
