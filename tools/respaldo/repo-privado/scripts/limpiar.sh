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
# lista de las que van a quedar; si después falta una, la borró otro. (Si la
# dejara al final y se cortara a medias, a la semana se acusaría a sí mismo.)
# Que no haya lista, o que sea vieja, también es una alerta: quien robe la llave
# de Backblaze puede esconder las listas junto con las copias. Y que haya pocas de
# la última semana: escribir una lista nueva sería dar por bueno lo que falta. Solo
# el dueño, con la casilla "primera limpieza", puede decir que así está bien.
otra="Corre este trabajo otra vez; si se repite, RESTAURAR.md, parte E."
faltan_copias || falla "$PORQUE. $otra"
aviso=''
if [ "$FALTAN" -gt 0 ]; then aviso="faltan $FALTAN copias que nadie debia borrar"
elif [ -z "$LISTA" ]; then aviso="no esta la lista que deja cada limpieza"
elif [ "$(date -d "$LISTA" +%s)" -lt "$(date -d '16 days ago' +%s)" ]; then aviso="la lista de la ultima limpieza es vieja, del ${LISTA:0:10}"
else aviso="$(pocas_copias "$(date +%s)")"
fi
if [ -n "$aviso" ]; then
  if [ "${PRIMERA_LIMPIEZA:-no}" != si ]; then
    [ "$FALTAN" -gt 0 ] || [ -n "$LISTA" ] || echo "(si esta es la primera limpieza de todas, corre este trabajo marcando su casilla)"
    falla "ALERTA: $aviso. No se limpio nada. Ver RESTAURAR.md, parte E."
  fi
  paso "$aviso: se acepto a mano"
fi
jq -r '.[] | select((.tags // []) - ["base", "archivos"] != (.tags // [])) | .id' "$TRABAJO/copias.json" | LC_ALL=C sort > "$TRABAJO/hoy.txt"

# Primero se decide cuáles sobran, sin tocar nada.
: > "$TRABAJO/sobran.txt"
for t in base archivos; do
  restic forget --dry-run --json --host respaldo --tag "$t" --group-by host,tags --retry-lock 15m \
    --keep-within 7d --keep-within-daily 30d --keep-within-monthly 1y 2>"$REGISTRO/decidir-$t.txt" \
    | jq -r '.[].remove // [] | .[].id' >> "$TRABAJO/sobran.txt" || falla "no se pudo leer la lista de copias para decidir cuales sobran. $otra"
done
mkdir -p "$TRABAJO/limpieza"
LC_ALL=C sort "$TRABAJO/sobran.txt" | LC_ALL=C comm -23 "$TRABAJO/hoy.txt" - > "$TRABAJO/limpieza/lista.txt"
guardar limpieza "$TRABAJO/limpieza" || falla "no se pudo guardar la lista de copias. No se limpio nada. $otra"

mapfile -t sobran < "$TRABAJO/sobran.txt"
# Un bulto escondido o tapado se nota aquí: "liberar" y "revisar" los leen o los cuentan.
roto="puede ser internet, o que alguien escondio o tapo un bulto de las copias. $otra"
[ "${#sobran[@]}" -eq 0 ] || callado olvidar restic forget --retry-lock 15m "${sobran[@]}" || falla "$roto"
callado olvidar-limpieza restic forget --host respaldo --tag limpieza --group-by host,tags --keep-last 8 --retry-lock 15m || falla "$roto"
callado liberar restic prune --retry-lock 15m || falla "$roto"
paso "copias viejas fuera y espacio liberado"

# Cada semana se lee entera una cuarta parte: en 4 semanas, todo.
parte=$(( $(date +%s) / 604800 % 4 + 1 ))
callado revisar restic check --read-data-subset="$parte/4" --retry-lock 15m || falla "$roto"
paso "almacen revisado (parte $parte de 4 leida byte a byte)"

paso "quedan $(wc -l < "$TRABAJO/limpieza/lista.txt") copias"
# RESTAURAR.md, parte E: a esta hora el almacén acababa de pasar todas las revisiones.
paso "hora buena para un rescate: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
