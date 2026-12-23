#!/usr/bin/env bash
# =====================================================================
# rescatar-escondidos.sh FECHA CARPETA — para cuando alguien "borró" las
# copias con la llave robada. La llave no borra de verdad: solo esconde, y
# lo escondido sigue en Backblaze 400 días. Esto baja el almacén entero tal
# como estaba en FECHA (ejemplo 2027-01-31T12:00:00Z) a una carpeta.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
[ $# -eq 2 ] || falla "uso: rescatar-escondidos.sh 2027-01-31T12:00:00Z CARPETA"
exige B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE
SIN_AVISO=si; AVISO_URL=''; empezar "Rescate del almacen como estaba el $1"
B2_REGION="${B2_REGION:-$(sed -E 's#^(https?://)?s3\.([^.]+)\..*#\2#' <<<"$B2_PUNTO")}"
[[ "$B2_PUNTO" == http* ]] || B2_PUNTO="https://$B2_PUNTO"
remoto B2 B2
export RCLONE_CONFIG_B2_VERSION_AT="$1"
# "locks" son los candados de trabajos de entonces: con ellos restic se quedaría esperando.
callado bajar rclone copy "B2:$B2_BUCKET" "$2" --exclude 'locks/**' --transfers 16 --log-level ERROR || falla "no se pudo bajar"
mkdir -p "$2/locks"
callado abrir env RESTIC_PASSWORD="$RESTIC_CLAVE" RESTIC_CACHE_DIR="$TRABAJO/cache" restic -r "$2" check --no-lock \
  || falla "lo rescatado no esta entero en esa fecha; prueba con una fecha algo anterior"
paso "almacen rescatado y entero en $2"
