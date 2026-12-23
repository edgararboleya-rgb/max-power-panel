#!/usr/bin/env bash
# ver-copias.sh — la lista de copias: número, tipo y fecha. No enseña datos.
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
SIN_AVISO=si; AVISO_URL=''; empezar "Copias guardadas"
SOLO_MIRAR=si usar_restic
copias="$(restic snapshots --no-lock --host respaldo --json 2>"$REGISTRO/copias.txt")" \
  || falla "no se pudo leer la lista de copias. Corre este trabajo otra vez; si se repite, RESTAURAR.md, parte E."
jq -r 'sort_by(.time) | (.[] | "\(.short_id)  \(.tags[0])  \(.time[0:16]) UTC"),
  "La mas vieja: " + ([("base", "archivos") as $t | $t + " " + ([.[] | select(.tags[0] == $t)][0]
    | if . == null then "ninguna" else "\(.time[0:10]) (\(.short_id))" end)] | join(", "))' <<<"$copias"
