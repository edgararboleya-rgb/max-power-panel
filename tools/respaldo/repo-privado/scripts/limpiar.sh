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
# Esa lista da por bueno lo que nombra y lo que no: por eso antes de escribirla se
# revisa todo (comun.sh), y también que la copia más nueva de cada tipo sea de ahora:
# quien robe la llave de Backblaze puede esconder las últimas justo en este momento.
# Si algo no cuadra no se escribe.
#
# La casilla "primera limpieza" acepta SOLO lo que deja un percance de verdad y el dueño
# puede ver por sí mismo: un hueco entre dos copias que siguen a la vista y que ya sacó su
# ALERTA, copias que volvieron a verse, que la lista sea vieja (las tres, solo si en el bucket
# no hay nada escondido ni tapado de después de la última lista: un hueco de verdad no deja
# copias debajo), y que no haya lista si de verdad es la primera limpieza (en el bucket no
# hay nada escondido ni tapado, de ninguna fecha). Lo que haría más corta la historia que
# se ve (que falten copias, que no haya nada antes de una fecha, un hueco sin su aviso, que
# no esté la lista en un almacén que no es nuevo, que la copia más nueva sea vieja) no lo
# acepta: quien robe la llave puede prepararlo justo antes de que el dueño la marque. Eso
# solo lo acepta quien le ayude, corriendo este guion a mano con ACEPTAR_FALTAN=si además
# de PRIMERA_LIMPIEZA=si, después de mirar qué se pierde.
# Siempre que algo se acepta, se dice qué fue y cuál es la copia más vieja que se ve.
otra="Corre este trabajo otra vez; si se repite, RESTAURAR.md, parte E."
revisar_copias "$(date +%s)" || falla "$PORQUE. $otra"
aviso="$AVISO"; no="$NO_CASILLA"; acepta="$ACEPTA"; desde="$DESDE"; sin_lista=''
if [ -z "$LISTA" ]; then
  sin_lista="no esta la lista que deja cada limpieza"
  case "$aviso" in *"$sin_lista"*) ;; *) aviso="$sin_lista${aviso:+; ademas, $aviso}" ;; esac
fi
vieja="$(ultima_vieja "$(date +%s)")"
casilla=''; [ "${PRIMERA_LIMPIEZA:-no}" != si ] || casilla=", y para esto la casilla no sirve: antes tiene que correr bien ese respaldo"
[ -z "$vieja" ] || falla "ALERTA: ${aviso:+$aviso; ademas, }$vieja. No se limpio nada$casilla. Ver RESTAURAR.md, parte E."
if [ -z "$aviso" ]; then
  [ "${PRIMERA_LIMPIEZA:-no}" != si ] || paso "la casilla estaba marcada y no hizo falta: no habia nada que aceptar"
elif [ "${PRIMERA_LIMPIEZA:-no}" != si ]; then
  # La pista del estreno, solo si lo único que se ve mal es que todavía no hay lista.
  [ "$aviso" = "$sin_lista" ] || sin_lista=''
  falla "ALERTA: $aviso. No se limpio nada. Ver RESTAURAR.md, parte E.${sin_lista:+ (Si estas poniendo el respaldo en marcha hoy: PASOS-EDGAR.md, parte 8.)}"
else
  if [ "${ACEPTAR_FALTAN:-no}" = si ]; then
    paso "ACEPTADO A MANO (ACEPTAR_FALTAN=si), por quien ayuda al dueño: $aviso"
  else
    mirar="No se limpio nada: no se pudo mirar si en el bucket hay copias o listas escondidas:"
    if [ -n "$sin_lista" ] && [ "$FALTAN" -eq 0 ]; then
      n="$(escondido)" || falla "ALERTA: $aviso. $mirar $(cat "$TRABAJO/sin-mirar.txt"). $otra"
      if [ "$n" -eq 0 ]; then acepta="que esta es la primera limpieza (se miro que en el bucket no hay ninguna copia ni lista escondida ni tapada)${acepta:+; $acepta}"
      else no="$sin_lista, y esta no es la primera limpieza: debajo, en el bucket, hay $n copias o listas escondidas o tapadas${no:+; $no}"; fi
    elif [ -z "$no" ]; then
      # Lo que se va a aceptar es de después de la última lista. Si de ese tiempo hay algo
      # escondido o tapado, no es solo que un trabajo no corriera: alguien lo escondió.
      n="$(escondido "$desde")" || falla "ALERTA: $aviso. $mirar $(cat "$TRABAJO/sin-mirar.txt"). $otra"
      d="$(date -u -d "@$desde" +%FT%H:%M)"
      if [ "$n" -eq 0 ]; then acepta="$acepta (se miro que en el bucket no hay nada escondido ni tapado de despues del $d UTC)"
      else no="debajo, en el bucket, hay $n copias o listas escondidas o tapadas, subidas despues del $d UTC: no es solo que un trabajo no corriera"; fi
    fi
    [ -z "$no" ] || falla "ALERTA: $aviso. No se limpio nada, y para esto la casilla no sirve ($no). Ver RESTAURAR.md, parte E."
    paso "Con la casilla se acepto SOLO esto: $acepta."
  fi
  paso "La copia mas vieja que se ve: $MAS_VIEJAS. Comparala con la de tu papel antes de seguir (RESTAURAR.md, parte E)."
fi
suyas='.[] | select((.tags // []) - ["base", "archivos"] != (.tags // [])) | .id'
jq -r "$suyas" "$TRABAJO/copias.json" | LC_ALL=C sort > "$TRABAJO/hoy.txt"

# Primero se decide cuáles sobran, sin tocar nada.
: > "$TRABAJO/sobran.txt"; : > "$TRABAJO/miradas.txt"
for t in base archivos; do
  restic forget --dry-run --json --host respaldo --tag "$t" --group-by host,tags --retry-lock 15m \
    --keep-within 7d --keep-within-daily 30d --keep-within-monthly 1y >"$TRABAJO/decidir.json" 2>"$REGISTRO/decidir-$t.txt" \
    || falla "no se pudo leer la lista de copias para decidir cuales sobran. $otra"
  jq -r '.[].remove // [] | .[].id' "$TRABAJO/decidir.json" >> "$TRABAJO/sobran.txt"
  jq -r '.[] | (.keep // [], .remove // []) | .[].id' "$TRABAJO/decidir.json" >> "$TRABAJO/miradas.txt"
done
# Tiene que haber decidido sobre las mismas copias que se revisaron. Si no, quien esconda y
# enseñe entre medias haría que la limpieza quitara la única que queda de un día.
LC_ALL=C sort "$TRABAJO/miradas.txt" | cmp -s - "$TRABAJO/hoy.txt" \
  || falla "ALERTA: la lista de copias cambio mientras corria la limpieza. No se limpio nada. Ver RESTAURAR.md, parte E."
mkdir -p "$TRABAJO/limpieza"
LC_ALL=C sort "$TRABAJO/sobran.txt" | LC_ALL=C comm -23 "$TRABAJO/hoy.txt" - > "$TRABAJO/limpieza/lista.txt"
guardar limpieza "$TRABAJO/limpieza" || falla "no se pudo guardar la lista de copias. No se limpio nada. $otra"

mapfile -t sobran < "$TRABAJO/sobran.txt"
# Un bulto escondido o tapado se nota aquí: "liberar" y "revisar" los leen o los cuentan.
roto() { # roto PASO: ¿fue internet, o de verdad no está algo que hace falta?
  if grep -vF '<lock/' "$REGISTRO/$1.txt" | grep -qE 'not found in repository|no such file|does not exist|no matching ID'; then
    falla "ALERTA: a alguna copia le falta un pedazo, o alguien la escondio mientras corria la limpieza. Ver RESTAURAR.md, parte E."
  fi
  falla "puede ser internet, o que alguien escondio o tapo un bulto de las copias. $otra"
}
[ "${#sobran[@]}" -eq 0 ] || callado olvidar restic forget --retry-lock 15m "${sobran[@]}" || roto olvidar
callado olvidar-limpieza restic forget --host respaldo --tag limpieza --group-by host,tags --keep-last 8 --retry-lock 15m || roto olvidar-limpieza
callado liberar restic prune --retry-lock 15m || roto liberar
paso "copias viejas fuera y espacio liberado"

# Cada semana se lee entera una cuarta parte: en 4 semanas, todo.
parte=$(( $(date +%s) / 604800 % 4 + 1 ))
callado revisar restic check --read-data-subset="$parte/4" --retry-lock 15m || roto revisar
paso "almacen revisado (parte $parte de 4 leida byte a byte)"

# "liberar" y "revisar" solo saben de las copias que ven en ese momento: si alguien escondió una
# un rato, "liberar" quitó lo suyo. Se recorren por su número todas las de la lista, y al final
# se mira otra vez que se vean ellas y la lista.
mapfile -t quedan < "$TRABAJO/limpieza/lista.txt"
[ "${#quedan[@]}" -eq 0 ] || callado recorrer restic stats --no-lock --mode raw-data "${quedan[@]}" || roto recorrer
revisar_copias "$(date +%s)" "$COPIA" || falla "$PORQUE. $otra"
[ -z "$AVISO" ] || falla "ALERTA: $AVISO, y al empezar esta limpieza si estaban. Ver RESTAURAR.md, parte E."

paso "quedan ${#quedan[@]} copias"
# RESTAURAR.md, parte E: a esta hora el almacén acababa de pasar todas las revisiones.
paso "hora buena para un rescate: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
