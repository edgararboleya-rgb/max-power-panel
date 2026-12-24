#!/usr/bin/env bash
# =====================================================================
# bajar-copia.sh clave — solo prueba que la contraseña que guardas abre las
# copias, y que en Backblaze se ve lo escondido y se puede traer de vuelta (de
# eso depende el rescate de RESTAURAR.md, parte E). No baja ninguna copia.
# bajar-copia.sh base|archivos [NUMERO] — baja una copia y la deja abierta
# en una carpeta, para sacar un archivo suelto. Se corre a mano, en un
# Codespace o en una computadora con restic. Pregunta las llaves (no se ven
# al pegarlas) y no las guarda. Sin NUMERO baja la última. La deja en
# ~/copia-base o ~/copia-archivos; con BAJAR_EN=/otro/disco/copia, allí.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
tipo="${1:-}"; id="${2:-}"
case "$tipo" in clave|base|archivos) ;; *) falla "uso: bajar-copia.sh clave   o   bajar-copia.sh base   o   bajar-copia.sh archivos" ;; esac
for v in B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE; do
  if [ -z "${!v:-}" ]; then
    read -rsp "Pega $v y toca Enter: " x; echo
    x="${x#"${x%%[![:space:]]*}"}"; x="${x%"${x##*[![:space:]]}"}"
    export "$v=$x"
  fi
done
AVISO_URL='' SIN_AVISO=si; export AVISO_URL SIN_AVISO
if [ "$tipo" != clave ]; then
  destino="${BAJAR_EN:-$HOME/copia}-$tipo"
  [ ! -e "$destino" ] || falla "ya existe la carpeta $destino. Borrala primero: rm -rf $(printf %q "$destino")"
  # Se trabaja al lado del destino: así todo va al disco que se elija.
  TRABAJO_EN="$destino.trabajo"; rm -rf "$TRABAJO_EN"
  # shellcheck disable=SC2034  # la usa comun.sh si no cabe
  OTRA_ORDEN="BAJAR_EN=DISCO/copia scripts/bajar-copia.sh $tipo${id:+ $id}"
fi
empezar "Bajar una copia"
if [ "$tipo" = clave ]; then
  SOLO_MIRAR=si usar_restic
  id="$(ultima base)" || exit 1; [ -n "$id" ] || falla "la contraseña abre, pero no hay ninguna copia de la base"
  restic ls --no-lock --json "${id%% *}" 2>"$REGISTRO/ver.txt" | jq -se 'any(.name == "datos.sql")' >/dev/null || falla "no se pudo leer la copia"
  paso "la contraseña que escribiste SI abre las copias (la ultima de la base es del ${id#* })"
  bucket; rc=0; probar_debajo || rc=$?
  [ "$rc" -ne 3 ] || falla "NO SIGAS: Backblaze no enseña lo escondido, o no deja traerlo de vuelta. RESTAURAR.md, parte G"
  [ "$rc" -eq 0 ] || { mostrar_error "$REGISTRO/bajar.txt"; falla "no se pudo mirar lo escondido en Backblaze. Corre esto otra vez; si se repite, NO SIGAS: RESTAURAR.md, parte G"; }
  paso "lo escondido SI se ve y SI se puede traer de vuelta (probado con $(cat "$TRABAJO/con.txt"))"
  exit 0
fi
usar_restic
[ -n "$id" ] || { id="$(ultima "$tipo")" || exit 1; id="${id%% *}"; }
[ -n "$id" ] || falla "no hay copia de tipo '$tipo'"
bajar_copia "$id" "$TRABAJO/r" || falla "no se pudo bajar la copia"
n=SHA256SUMS; [ "$tipo" = base ] || n=resumen.json
mv "$(dirname "$(nota "$TRABAJO/r" "$n")")" "$destino"
paso "copia ${id:0:8} abierta en $destino"
echo "Cuando termines, borrala: rm -rf $(printf %q "$destino")"
