#!/usr/bin/env bash
# =====================================================================
# limpiar.sh — cada domingo: mira que nadie haya borrado copias, quita las
# que ya cumplieron su tiempo, libera espacio y revisa el almacén.
#
# Cuánto se guarda:  todas las de los últimos 7 días
#                    una por día, 30 días
#                    una por mes, 12 meses
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
empezar "Limpieza y revision de las copias"
"$RAIZ/scripts/revisar-llave-b2.sh"
EXCLUSIVO=si usar_restic

# Este trabajo es el único que borra copias. ANTES de borrar deja guardada la
# lista de las que van a quedar; si a la semana falta una, la borró otro. (Si la
# dejara al final y se cortara a medias, a la semana se acusaría a sí mismo.)
restic snapshots --host respaldo --json 2>"$REGISTRO/ids.txt" \
  | jq -r '.[] | select(.tags - ["base", "archivos"] != .tags) | .id' | LC_ALL=C sort > "$TRABAJO/hoy.txt"
marca="$(ultima limpieza)"
if [ -n "$marca" ]; then
  restic dump "${marca%% *}" "$(restic ls --no-lock --json "${marca%% *}" 2>/dev/null | jq -r 'select(.name=="lista.txt") | .path')" \
    > "$TRABAJO/lista-anterior.txt" 2>"$REGISTRO/lista.txt" || falla "no se pudo leer la lista de copias de la semana pasada"
  perdidas="$(LC_ALL=C comm -23 "$TRABAJO/lista-anterior.txt" "$TRABAJO/hoy.txt" | wc -l)"
  [ "$perdidas" -eq 0 ] || [ "${PRIMERA_LIMPIEZA:-no}" != si ] || { paso "faltaban $perdidas copias y se acepto a mano"; perdidas=0; }
  [ "$perdidas" -eq 0 ] || falla "ALERTA: faltan $perdidas copias que la semana pasada estaban y nadie debia borrar. No se limpio nada. Ver RESTAURAR.md, 'Si alguien borro las copias'."
else
  viejas="$(restic snapshots --host respaldo --json 2>/dev/null | jq '[.[] | select((.time[0:19] + "Z" | fromdate) < (now - 15*86400))] | length')"
  [ "$viejas" -eq 0 ] || [ "${PRIMERA_LIMPIEZA:-no}" = si ] \
    || falla "ALERTA: hay copias de hace mas de 15 dias y no esta la lista de la limpieza anterior. No se limpio nada."
fi

# Primero se decide cuáles sobran, sin tocar nada.
: > "$TRABAJO/sobran.txt"
for t in base archivos; do
  restic forget --dry-run --json --host respaldo --tag "$t" --group-by host,tags --retry-lock 15m \
    --keep-within 7d --keep-within-daily 30d --keep-within-monthly 1y 2>"$REGISTRO/decidir-$t.txt" \
    | jq -r '.[].remove // [] | .[].id' >> "$TRABAJO/sobran.txt" || falla "no se pudo decidir que copias sobran"
done
mkdir -p "$TRABAJO/limpieza"
LC_ALL=C sort "$TRABAJO/sobran.txt" | LC_ALL=C comm -23 "$TRABAJO/hoy.txt" - > "$TRABAJO/limpieza/lista.txt"
guardar limpieza "$TRABAJO/limpieza"

mapfile -t sobran < "$TRABAJO/sobran.txt"
[ "${#sobran[@]}" -eq 0 ] || callado olvidar restic forget --retry-lock 15m "${sobran[@]}"
callado olvidar-limpieza restic forget --host respaldo --tag limpieza --group-by host,tags --keep-last 8 --retry-lock 15m
callado liberar restic prune --retry-lock 15m
paso "copias viejas fuera y espacio liberado"

# Cada semana se lee entera una cuarta parte: en 4 semanas, todo.
parte=$(( $(date +%s) / 604800 % 4 + 1 ))
callado revisar restic check --read-data-subset="$parte/4" --retry-lock 15m
paso "almacen revisado (parte $parte de 4 leida byte a byte)"

paso "quedan $(wc -l < "$TRABAJO/limpieza/lista.txt") copias"
