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
B2_REGION="${B2_REGION:-$(sed -E 's#^(https?://)?s3\.([^.]+)\..*#\2#' <<<"$B2_PUNTO")}"
[[ "$B2_PUNTO" == http* ]] || B2_PUNTO="https://$B2_PUNTO"
remoto B2 B2
if [ -n "$num" ]; then
  # Todas las veces que se subió ese archivo, también las escondidas. La buena es la que
  # restic subió: su nombre es la huella (sha256) de lo que lleva dentro. Así no engaña
  # quien la tapó con basura enseguida, ni aunque fuera en el mismo segundo.
  RCLONE_CONFIG_B2_VERSIONS=true rclone lsjson --files-only --no-mimetype "B2:$B2_BUCKET/snapshots" >"$TRABAJO/veces.json" 2>"$REGISTRO/veces.txt" \
    || { mostrar_error "$REGISTRO/veces.txt"; falla "no se pudo mirar que hay debajo en el bucket. Corre esto otra vez"; }
  jq -r --arg n "$num" '[.[] | select(.Path | startswith($n))] | sort_by(.ModTime)[] | "\(.ModTime) \(.Path)"' "$TRABAJO/veces.json" > "$TRABAJO/veces.txt"
  [ -s "$TRABAJO/veces.txt" ] || falla "en el bucket no esta la copia $num, ni debajo. Mira el numero; si esta bien, pide ayuda"
  buena=''
  while read -r hora archivo; do
    RCLONE_CONFIG_B2_VERSIONS=true rclone copyto "B2:$B2_BUCKET/snapshots/$archivo" "$TRABAJO/esa" --log-level ERROR 2>"$REGISTRO/esa.txt" \
      || { mostrar_error "$REGISTRO/esa.txt"; falla "no se pudo bajar la copia $num. Corre esto otra vez"; }
    if [ "$(sha256sum < "$TRABAJO/esa" | cut -c1-64)" = "${archivo:0:64}" ]; then buena="$archivo"; break; fi
  done < "$TRABAJO/veces.txt"
  [ -n "$buena" ] || falla "la copia $num esta debajo en el bucket, pero ninguna de sus versiones es la que subio el respaldo. Pide ayuda"
  ahora=$(( $(date -d "$hora" +%s) + 1 )); hora="$(date -u -d "@$ahora" +%FT%TZ)"
  paso "la copia $num se subio a las $hora"
fi
export RCLONE_CONFIG_B2_VERSION_AT="$hora"
# "locks" son los candados de trabajos de entonces: con ellos restic se quedaría esperando.
callado bajar rclone copy "B2:$B2_BUCKET" "$2" --exclude 'locks/**' --transfers 16 --log-level ERROR || falla "no se pudo bajar"
mkdir -p "$2/locks" "$2/snapshots"
# La copia pedida va SIEMPRE por la versión buena: a esa hora podía estar ya escondida o tapada.
[ -z "$num" ] || cp -f "$TRABAJO/esa" "$2/snapshots/${buena:0:64}"
export RESTIC_REPOSITORY="$2" RESTIC_PASSWORD="$RESTIC_CLAVE" RESTIC_CACHE_DIR="$TRABAJO/cache"
otra="Borra la carpeta (rm -rf $2) y prueba con la hora de una limpieza ANTERIOR. Ver RESTAURAR.md, parte E."
[ -z "$num" ] || otra="Pide ayuda: la copia sigue debajo en el bucket."
callado abrir restic check --read-data --no-lock || falla "lo rescatado no esta entero. $otra"
revisar_copias "$ahora" || falla "$PORQUE. $otra"
for t in base archivos; do
  jq -r --arg t "$t" --argjson ahora "$ahora" '[.[] | select(.tags[0] == $t)] | sort_by(.time) | "trae \(length) copias de \($t)"
    + if length == 0 then "" else ": de \(.[0].time[0:10]) (numero \(.[0].short_id)) a \(.[-1].time[0:16]) UTC, \(($ahora - (.[-1].time[0:19] + "Z" | fromdate)) / 3600 | floor) h antes de la hora del rescate" end' "$TRABAJO/copias.json"
done
if [ -n "$num" ]; then
  jq -e --arg n "$num" 'any(.[]; .id | startswith($n))' "$TRABAJO/copias.json" >/dev/null || falla "la copia $num no viene. $otra"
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
[ -z "$mal" ] || falla "lo rescatado esta INCOMPLETO: $mal. $otra"
paso "almacen rescatado, entero y completo en $2"
