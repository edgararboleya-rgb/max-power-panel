#!/usr/bin/env bash
# =====================================================================
# restaurar-supabase.sh — devuelve TODO (base y archivos) a un proyecto de
# Supabase nuevo y vacío. Sirve para el ensayo mensual y para el día malo.
#
# Escribe en el proyecto DESTINO_*. Se niega si el destino es el proyecto
# que se respalda, o si ya tiene tablas.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
SIN_AVISO=si; empezar "Restauracion entera"
exige DESTINO_SERVIDOR DESTINO_USUARIO DESTINO_CLAVE BD_USUARIO S3_PUNTO DESTINO_S3_PUNTO
[ "${CONFIRMO:-}" = RESTAURAR ] || falla "falta escribir RESTAURAR para confirmar"
[ "${DESTINO_USUARIO#*.}" != "${BD_USUARIO#*.}" ] || falla "el destino es el MISMO proyecto que se respalda. No se toco nada."
punto() { local p="${1#https://}"; printf '%s' "${p%%.*}"; }
[ "$(punto "$DESTINO_S3_PUNTO")" != "$(punto "$S3_PUNTO")" ] || falla "los archivos de destino son del MISMO proyecto que se respalda. No se toco nada."
usar_restic
usar_bd DESTINO

[ "$(sql -Atc "select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relkind in ('r','v','m','p')")" = 0 ] \
  || falla "el proyecto de destino ya tiene tablas. Tiene que ser uno nuevo y vacio. No se toco nada."

R="$TRABAJO/r"
for t in base archivos; do
  pedida="COPIA_${t^^}"; id="${!pedida:-}"
  [ -n "$id" ] || id="$(ultima "$t")"
  [ -n "$id" ] || falla "no hay copia de tipo '$t'"
  paso "bajando la copia '$t' ${id:0:8}${id#"${id%% *}"}"
  callado "bajar-$t" restic restore "${id%% *}" --target "$R" --verify || falla "no se pudo bajar la copia '$t'"
done
B="$(dirname "$(find "$R" -name SHA256SUMS -print -quit)")"
A="$(dirname "$(find "$R" -name resumen.json -print -quit)")/buckets"
cd "$B"
callado huellas sha256sum -c --quiet SHA256SUMS || falla "los archivos de la copia no son los que se guardaron"

# La forma que documenta Supabase: todo en una transacción; o entra entero o nada.
paso "restaurando la base (roles, estructura y datos)"
callado cargar sql --single-transaction -f roles.sql -f esquema.sql \
  -c 'SET session_replication_role = replica' -f datos.sql \
  || falla "la base no se pudo restaurar; el destino quedo como estaba"

# Reglas y triggers puestos sobre auth y storage. Los que Supabase ya trae
# puestos dan "ya existe" (42710) y está bien.
psql -X -q -v VERBOSITY=sqlstate -f personalizado.sql >"$REGISTRO/personalizado.txt" 2>&1 || true
malos="$(grep -a 'ERROR' "$REGISTRO/personalizado.txt" | grep -vc 42710 || true)"
[ "$malos" -eq 0 ] || falla "$malos regla(s) sobre auth/storage no se pudieron poner"
"$RAIZ/scripts/comparar.sh" "$B"

# Ojo: la tabla storage.objects ya volvió con la base, así que Supabase "ve"
# los archivos aunque todavía no estén. Por eso --ignore-times: súbelos todos.
paso "subiendo los archivos"
remoto DESTINO DESTINO_S3
callado subir rclone copy "$A" DESTINO: --ignore-times --transfers 8 --log-level ERROR || falla "no subieron todos los archivos"
callado comprobar rclone check "$A" DESTINO: --one-way --download --log-level ERROR || falla "hay archivos que no quedaron iguales"
paso "archivos restaurados e iguales byte a byte: $(find "$A" -type f | wc -l)"

if [ "$(sql -Atc "select to_regprocedure('public.fn_verificar_cadena()') is not null")" = t ]; then
  if sql -At -F ': ' -c "select control, case when ok then 'bien' else 'MAL' end from public.fn_verificar_cadena()" > "$TRABAJO/cadena.txt" 2>"$REGISTRO/cadena.txt"; then
    echo "  fn_verificar_cadena():"; sed 's/^/    /' "$TRABAJO/cadena.txt"
    ! grep -q 'MAL$' "$TRABAJO/cadena.txt" || falla "fn_verificar_cadena() encontro algo mal"
  else echo "  fn_verificar_cadena() no se dejo correr desde aqui; correla en el SQL Editor del proyecto nuevo"; fi
fi
echo "  FALTA A MANO (RESTAURAR.md):"
echo "    trabajos programados (cron.sql): $(grep -c 'select cron.schedule' cron.sql || true)"
echo "    secretos del Vault por volver a poner: $(grep -c . vault-nombres.txt || true)"
