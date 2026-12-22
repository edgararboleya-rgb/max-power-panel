#!/usr/bin/env bash
# ver-copias.sh — la lista de copias: número, tipo y fecha. No enseña datos.
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
SIN_AVISO=si; AVISO_URL=''; empezar "Copias guardadas"
usar_restic
restic snapshots --host respaldo --json 2>"$REGISTRO/copias.txt" \
  | jq -r 'sort_by(.time) | .[] | "\(.short_id)  \(.tags[0])  \(.time[0:16]) UTC"'
