#!/usr/bin/env bash
# ver-copias.sh — la lista de copias: número, tipo y fecha. No enseña datos.
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
SIN_AVISO=si; AVISO_URL=''; empezar "Copias guardadas"
SOLO_MIRAR=si usar_restic
restic snapshots --no-lock --host respaldo --json 2>"$REGISTRO/copias.txt" \
  | jq -r 'sort_by(.time) | (.[] | "\(.short_id)  \(.tags[0])  \(.time[0:16]) UTC"),
    "La mas vieja: " + ([("base", "archivos") as $t | $t + " " + ([.[] | select(.tags[0] == $t)][0].time // "ninguna")[0:10]] | join(", "))'
