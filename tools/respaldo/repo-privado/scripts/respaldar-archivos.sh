#!/usr/bin/env bash
# respaldar-archivos.sh — copia de todos los buckets de Storage (cada día).
# Se bajan todos al equipo de GitHub y restic sube solo lo nuevo.
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
empezar "Respaldo de los archivos"
usar_restic
remoto ORIGEN S3

DIR="$TRABAJO/archivos"
mkdir -p "$DIR/buckets"
listar ORIGEN: > "$TRABAJO/antes.txt" || { mostrar_error "$REGISTRO/listar.txt"; falla "no se pudo hacer la lista de archivos"; }
read -r n b < <(totales "$TRABAJO/antes.txt")
[ "$n" -gt 0 ] || falla "Storage dice que no hay ningun archivo: no se guarda como copia buena"
paso "en Storage hay $n archivos, $((b / 1048576)) MB; bajando"
cabe "$b" "$n"

callado bajar rclone copy ORIGEN: "$DIR/buckets" --transfers 8 --checkers 16 --log-level ERROR \
  || falla "no se bajaron todos los archivos ($(grep -ac 'ERROR :' "$REGISTRO/bajar.txt" || true) avisos)"

# La gente sigue trabajando mientras se copia. Lo que estaba antes Y después,
# con el mismo tamaño, tiene que estar en la copia; no hay excusa.
listar ORIGEN: > "$TRABAJO/despues.txt" || falla "no se pudo repetir la lista de archivos"
listar "$DIR/buckets" > "$TRABAJO/copia.txt" || falla "no se pudo leer la copia"
ausentes="$(LC_ALL=C comm -12 "$TRABAJO/antes.txt" "$TRABAJO/despues.txt" | LC_ALL=C comm -23 - "$TRABAJO/copia.txt" | wc -l)"
[ "$ausentes" -eq 0 ] || falla "$ausentes archivo(s) estan en Storage y no en la copia"

read -r n b < <(totales "$TRABAJO/copia.txt")
jq -n --argjson n "$n" --argjson b "$b" '{archivos: $n, bytes: $b}' > "$DIR/resumen.json"
(cd "$DIR/buckets" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum -z -b) > "$DIR/huellas.z"
paso "copia completa: $n archivos, $((b / 1048576)) MB"

guardar_y_mirar archivos "$DIR"
