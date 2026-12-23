#!/usr/bin/env bash
# =====================================================================
# probar-restauracion.sh — el ensayo de cada semana.
#  1. Baja la última copia de la base y la restaura en un Postgres 17 de
#     usar y tirar; compara todas las tablas con lo que había al respaldar.
#  2. Cuenta los archivos de la última copia de Storage y compara con lo
#     anotado; baja una muestra al azar y la compara byte a byte con lo
#     que hay hoy en Storage.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
empezar "Prueba de restauracion"
usar_restic

copia() { # copia ETIQUETA HORAS_MAXIMAS -> deja ID y FECHA
  local i; i="$(ultima "$1")" || exit 1
  [ -n "$i" ] || falla "no hay ninguna copia de tipo '$1'"
  ID="${i%% *}"; FECHA="${i#* }"
  local horas=$(( ($(date +%s) - $(date -d "$FECHA" +%s)) / 3600 ))
  [ "$horas" -le "$2" ] || falla "la ultima copia '$1' es de hace $horas horas"
  paso "ultima copia '$1': ${ID:0:8}, de hace $horas horas"
}
# ruta NOMBRE: donde quedó esa nota dentro de la copia $ID. La menos honda: un
# archivo de la app se puede llamar igual, pero siempre está más adentro.
ruta() { jq -rs --arg n "$1" '[.[] | select(.name == $n) | .path] | min_by(split("/") | length) // ""' "$TRABAJO/lista.json"; }
ver() { restic ls --no-lock --json "$ID" > "$TRABAJO/lista.json" 2>"$REGISTRO/ver.txt" || falla "no se pudo leer la copia"; }

# --- 1. la base ---
copia base "${MAX_HORAS_BASE:-24}"; ver
R="$TRABAJO/restaurada"
bajar_copia "$ID" "$R" || falla "no se pudo bajar la copia de la base"
env -u BD_CLAVE "$RAIZ/scripts/cargar-en-postgres.sh" "$R$(dirname "$(ruta SHA256SUMS)")"
rm -rf "$R"

# --- 2. los archivos ---
copia archivos "${MAX_HORAS_ARCHIVOS:-48}"; ver
base="$(dirname "$(ruta resumen.json)")"
callado bajar-notas restic restore "$ID" --target "$R" --include "$base/resumen.json" --include "$base/huellas.z" \
  || falla "no se pudieron bajar las notas de la copia de archivos"
quiere="$(jq -r '"\(.archivos) \(.bytes)"' "$R$base/resumen.json")"
hay="$(jq -r -s --arg p "$base/buckets/" '[.[] | select(.type == "file" and (.path | startswith($p))) | .size // 0] | "\(length) \(add // 0)"' "$TRABAJO/lista.json")"
[ "$quiere" = "$hay" ] || falla "archivos: al respaldar habia (cantidad bytes) $quiere y en la copia hay $hay"
[ "$(tr -cd '\0' < "$R$base/huellas.z" | wc -c)" = "${quiere%% *}" ] || falla "archivos: la lista de huellas no cuadra"
paso "archivos: ${quiere%% *} archivos y ${quiere##* } bytes, igual que al respaldar"

# Muestra al azar. Los nombres con tabulador, salto de línea o parecidos no
# entran: rclone no los puede pedir de uno en uno. Se dice cuántos son.
{ grep -zvP '[[:cntrl:]]' "$R$base/huellas.z" || true; } > "$TRABAJO/normales.z"
raros=$(( ${quiere%% *} - $(tr -cd '\0' < "$TRABAJO/normales.z" | wc -c) ))
[ "$raros" -eq 0 ] || paso "$raros archivo(s) con caracteres invisibles en el nombre: estan en la copia, pero no entran en la muestra"
< "$TRABAJO/normales.z" shuf -z -n "${MUESTRA:-40}" > "$TRABAJO/muestra.z"
tr '\0' '\n' < "$TRABAJO/muestra.z" | sed -E 's/^[0-9a-f]{64} [ *]\.\///' > "$TRABAJO/muestra.txt"
sed -E -e 's/[][*?\\]/\\&/g' -e 's/\$/$$/g' -e "s#^#$base/buckets/#" "$TRABAJO/muestra.txt" > "$TRABAJO/incluir.txt"
callado bajar-muestra restic restore "$ID" --target "$R" --include-file "$TRABAJO/incluir.txt" \
  || falla "no se pudo bajar la muestra de archivos"
while IFS= read -r -d '' linea; do    # linea = huella, espacio, asterisco, ./nombre
  [ "$(cd "$R$base/buckets" && sha256sum -z -b -- "${linea:66}" 2>>"$REGISTRO/muestra.txt" | tr -d '\0')" = "$linea" ] \
    || falla "hay archivos de la muestra que no son iguales a los que se guardaron"
done < "$TRABAJO/muestra.z"

remoto ORIGEN S3
callado bajar-vivos rclone copy ORIGEN: "$TRABAJO/vivos" --files-from-raw "$TRABAJO/muestra.txt" --log-level ERROR \
  || falla "no se pudo bajar la muestra de Storage"
rclone lsjson -R --files-only --no-mimetype ORIGEN: 2>"$REGISTRO/fechas.txt" \
  | jq -r --arg f "$(date -u -d "$FECHA" +%Y-%m-%dT%H:%M:%S)" '.[] | select(.ModTime[0:19] >= $f) | .Path' > "$TRABAJO/cambiados.txt"
iguales=0; aparte=0
while IFS= read -r f; do
  if cmp -s "$R$base/buckets/$f" "$TRABAJO/vivos/$f"; then iguales=$((iguales + 1))
  elif [ ! -e "$TRABAJO/vivos/$f" ] || grep -qxF -- "$f" "$TRABAJO/cambiados.txt"; then aparte=$((aparte + 1))
  else falla "un archivo de la muestra no es igual al que hay en Storage y nadie lo cambio despues"; fi
done < "$TRABAJO/muestra.txt"
paso "muestra: $iguales iguales byte a byte a Storage, $aparte borrados o cambiados despues de la copia"
[ "$iguales" -gt 0 ] || falla "ningun archivo de la muestra se pudo comparar con Storage"
