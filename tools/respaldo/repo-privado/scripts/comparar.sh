#!/usr/bin/env bash
# comparar.sh CARPETA — cuenta la base restaurada y la compara con la cuenta
# que se guardó al respaldar. Cualquier diferencia es una falla.
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
: "${TRABAJO:?}" "${REGISTRO:?}"
# secuencias NOMBRE_DE_SALIDA: por dónde va cada numeración.
callado secuencias sql -v esq_estructura="$ESQ_ESTRUCTURA" -o "$TRABAJO/secuencias.tsv" -f "$RAIZ/sql/secuencias.sql" \
  || falla "no se pudieron leer las numeraciones restauradas"
# Se anotaron justo antes del volcado: la restaurada va igual o más adelante,
# nunca atrás (repetiría números).
atras="$(awk -F'\t' 'NR==FNR { a[$1] = $2; next }
  !($1 in a) || ($3 > 0 ? a[$1] + 0 < $2 + 0 : a[$1] + 0 > $2 + 0) { print "    numeracion " $1 ": al respaldar iba por " $2 ", restaurada " (($1 in a) ? a[$1] : "no esta") }' \
  "$TRABAJO/secuencias.tsv" "$1/secuencias.tsv")"
[ -z "$atras" ] || { head -n 20 <<<"$atras" >&2; falla "lo restaurado NO es igual: hay numeraciones atrasadas"; }

callado contar sql -v esq_estructura="$ESQ_ESTRUCTURA" -o "$TRABAJO/ahora.tsv" -f "$1/conteos.sql" \
  || falla "no se pudo contar la base restaurada"
if ! diff <(LC_ALL=C sort "$1/conteos.tsv") <(LC_ALL=C sort "$TRABAJO/ahora.tsv") >/dev/null; then
  awk -F'\t' 'NR==FNR { a[$1 FS $2] = $3 FS $4; next }
    { k = $1 FS $2; if (!(k in a)) print "    sobra " $1 " " $2
      else { split(a[k], v, FS)
        if (v[1] != $3) print "    " $1 " " $2 ": en la copia " v[1] ", restaurado " $3
        else if (v[2] != $4) print "    " $1 " " $2 ": cambio el contenido"
        delete a[k] } }
    END { for (k in a) { split(k, w, FS); print "    falta " w[1] " " w[2] } }' "$1/conteos.tsv" "$TRABAJO/ahora.tsv" \
    | sed -n '1,40p' | cut -c1-300 >&2
  falla "lo restaurado NO es igual a lo que habia al respaldar"
fi
paso "base restaurada IGUAL: $(grep -c '^tabla' "$1/conteos.tsv") tablas, $(awk -F'\t' '$1=="tabla"{s+=$3} END{print s+0}' "$1/conteos.tsv") filas"
