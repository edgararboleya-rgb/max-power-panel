#!/usr/bin/env bash
# "date" de mentira: con AHORA_FALSO (segundos) hace como si fuera esa hora.
[ -n "${AHORA_FALSO:-}" ] || exec /usr/bin/date "$@"
args=(); tiene=no
while [ $# -gt 0 ]; do
  if [ "$1" = -d ]; then
    tiene=si
    if [[ "$2" == *ago ]]; then args+=(-d "@$(/usr/bin/date -d "$(/usr/bin/date -u -d "@$AHORA_FALSO" '+%F %T UTC') $2" +%s)"); else args+=(-d "$2"); fi
    shift 2
  else args+=("$1"); shift; fi
done
[ "$tiene" = si ] || args=(-d "@$AHORA_FALSO" "${args[@]}")
exec /usr/bin/date "${args[@]}"
