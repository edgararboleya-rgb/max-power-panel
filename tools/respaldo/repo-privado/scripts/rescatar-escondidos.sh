#!/usr/bin/env bash
# =====================================================================
# rescatar-escondidos.sh FECHA CARPETA — para cuando alguien "borró" las
# copias con la llave robada. La llave no borra de verdad: solo esconde, y
# lo escondido sigue en Backblaze 400 días. Esto baja el almacén entero tal
# como estaba en FECHA (ejemplo 2027-01-31T12:00:00Z) a una carpeta nueva,
# dice qué trae y comprueba que no le falte nada: una hora de DESPUÉS del
# sabotaje da un almacén que se abre bien y está casi vacío.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
[ $# -eq 2 ] || falla "uso: rescatar-escondidos.sh 2027-01-31T12:00:00Z CARPETA"
ahora="$(date -d "$1" +%s 2>/dev/null)" || falla "no entiendo la hora '$1'. Va asi, en hora UTC: 2027-01-31T12:00:00Z"
[ ! -e "$2" ] || falla "ya existe la carpeta $2. Borrala primero: rm -rf $2"
exige B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE
SIN_AVISO=si; AVISO_URL=''; empezar "Rescate del almacen como estaba el $1"
B2_REGION="${B2_REGION:-$(sed -E 's#^(https?://)?s3\.([^.]+)\..*#\2#' <<<"$B2_PUNTO")}"
[[ "$B2_PUNTO" == http* ]] || B2_PUNTO="https://$B2_PUNTO"
remoto B2 B2
export RCLONE_CONFIG_B2_VERSION_AT="$1"
# "locks" son los candados de trabajos de entonces: con ellos restic se quedaría esperando.
callado bajar rclone copy "B2:$B2_BUCKET" "$2" --exclude 'locks/**' --transfers 16 --log-level ERROR || falla "no se pudo bajar"
mkdir -p "$2/locks"
export RESTIC_REPOSITORY="$2" RESTIC_PASSWORD="$RESTIC_CLAVE" RESTIC_CACHE_DIR="$TRABAJO/cache"
otra="Borra la carpeta (rm -rf $2) y prueba con la hora de una limpieza ANTERIOR. Ver RESTAURAR.md, parte E."
callado abrir restic check --read-data --no-lock || falla "lo rescatado no esta entero. $otra"
faltan_copias || falla "$PORQUE. $otra"
for t in base archivos; do
  jq -r --arg t "$t" '[.[] | select(.tags[0] == $t)] | sort_by(.time) | "trae \(length) copias de \($t)"
    + if length == 0 then "" else ": de \(.[0].time[0:10]) (numero \(.[0].short_id)) a \(.[-1].time[0:16]) UTC" end' "$TRABAJO/copias.json"
done
mal=''
if [ -z "$LISTA" ]; then mal="no viene la lista que deja cada limpieza (si todavia no habia corrido ninguna, es normal: lo bajado sirve)"
elif [ "$FALTAN" -gt 0 ]; then mal="faltan $FALTAN copias que deberian estar"
else
  echo "trae la lista de la limpieza del ${LISTA:0:10} y no falta ninguna de ella"
  for t in base archivos; do
    u="$(jq -r --arg t "$t" '[.[] | select(.tags[0] == $t) | .time] | max // ""' "$TRABAJO/copias.json")"
    h="$([ -z "$u" ] || horas_de_mas "$t" "$u" "$ahora")"
    if [ -z "$u" ]; then mal="no viene ninguna copia de $t"
    elif [ -n "$h" ]; then mal="la copia mas nueva de $t es de $h horas antes de la hora que pusiste"; fi
  done
  [ -n "$mal" ] || mal="$(pocas_copias "$ahora")"
fi
[ -z "$mal" ] || falla "lo rescatado esta INCOMPLETO: $mal. $otra"
paso "almacen rescatado, entero y completo en $2"
