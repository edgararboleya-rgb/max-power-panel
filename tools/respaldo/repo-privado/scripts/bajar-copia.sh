#!/usr/bin/env bash
# =====================================================================
# bajar-copia.sh base|archivos [NUMERO] — baja una copia y la deja abierta
# en una carpeta, para sacar un archivo suelto. Se corre a mano, en un
# Codespace o en una computadora con restic. Pregunta las llaves (no se ven
# al pegarlas) y no las guarda. Sin NUMERO baja la última.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
tipo="${1:-}"; id="${2:-}"
case "$tipo" in base|archivos) ;; *) falla "uso: bajar-copia.sh base   o   bajar-copia.sh archivos" ;; esac
for v in B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE; do
  if [ -z "${!v:-}" ]; then
    read -rsp "Pega $v y toca Enter: " x; echo
    x="${x#"${x%%[![:space:]]*}"}"; x="${x%"${x##*[![:space:]]}"}"
    export "$v=$x"
  fi
done
AVISO_URL='' SIN_AVISO=si; export AVISO_URL SIN_AVISO
empezar "Bajar una copia"
usar_restic
[ -n "$id" ] || { id="$(ultima "$tipo")"; id="${id%% *}"; }
[ -n "$id" ] || falla "no hay copia de tipo '$tipo'"
destino="${BAJAR_EN:-$HOME/copia}-$tipo"
[ ! -e "$destino" ] || falla "ya existe la carpeta $destino; borrala primero"
callado bajar restic restore "$id" --target "$TRABAJO/r" --verify || falla "no se pudo bajar la copia"
nota=SHA256SUMS; [ "$tipo" = base ] || nota=resumen.json
mv "$(dirname "$(find "$TRABAJO/r" -name "$nota" -print -quit)")" "$destino"
paso "copia ${id:0:8} abierta en $destino"
echo "Cuando termines, borrala: rm -rf $destino"
