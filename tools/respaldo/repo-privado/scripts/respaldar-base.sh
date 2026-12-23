#!/usr/bin/env bash
# respaldar-base.sh — copia de la base entera (cada 6 horas).
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
empezar "Respaldo de la base"
usar_restic
# Sale del número que restic le puso al azar a este almacén (ver volcar.sh).
MARCA="$(restic cat config --no-lock 2>"$REGISTRO/marca.txt" | jq -re .id | sha256sum | cut -c1-40)" || falla "no se pudo leer el almacen"
export MARCA
usar_bd BD

export SALIDA="$TRABAJO/base"
mkdir -p "$SALIDA"
v="$(pg_dump --version | grep -oE '[0-9]+' | head -n 1)"
[ "$v" -ge 17 ] || falla "hace falta pg_dump 17 y hay $v"

paso "tomando la foto y sacando el volcado"
cd "$SALIDA"
callado volcado sql -v esq_estructura="$ESQ_ESTRUCTURA" -v esq_datos="$ESQ_DATOS" \
  -v tablas_fuera="$TABLAS_FUERA" -f "$RAIZ/sql/respaldo.sql"

# Todo lo que está en la base tiene que estar en el volcado.
LC_ALL=C comm -23 <(LC_ALL=C sort faltan.txt | sed '/^$/d') tablas.txt > "$REGISTRO/fuera.txt"
[ ! -s "$REGISTRO/fuera.txt" ] || falla "$(wc -l < "$REGISTRO/fuera.txt") tabla(s) de la base no entraron en el volcado"
rm -f faltan.txt
tablas="$(wc -l < tablas.txt)"
[ "$(grep -c '^tabla' conteos.tsv)" -eq "$tablas" ] || falla "faltan cuentas de filas"
filas="$(awk -F'\t' '$1=="tabla"{s+=$3} END{print s+0}' conteos.tsv)"
[ "$filas" -gt 0 ] || falla "la base salio vacia: no se guarda como copia buena"
sha256sum -- * > SHA256SUMS
paso "volcado: $tablas tablas, $filas filas, $(du -sm . | cut -f1) MB"
unset PGPASSWORD
cd "$TRABAJO"

# Quien marca "primera vez" crea el almacén y también dice que no hay copia anterior.
PRIMERA_VEZ="${CREAR_ALMACEN:-no}" guardar_y_mirar base "$SALIDA"
