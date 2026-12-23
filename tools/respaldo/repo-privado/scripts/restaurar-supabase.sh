#!/usr/bin/env bash
# =====================================================================
# restaurar-supabase.sh — devuelve TODO (base y archivos) a un proyecto de
# Supabase nuevo y vacío. Sirve para el ensayo mensual y para el día malo.
#
# Escribe en el proyecto DESTINO_*. Se niega si el destino es el proyecto
# que se respalda, o si ya tiene tablas. Con SOLO_ARCHIVOS=si se salta la
# base: es para seguir cuando la base ya entró bien y fallaron los archivos.
# =====================================================================
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
SIN_AVISO=si; empezar "Restauracion entera"
exige DESTINO_SERVIDOR DESTINO_USUARIO DESTINO_CLAVE BD_USUARIO S3_PUNTO DESTINO_S3_PUNTO
[ "${CONFIRMO:-}" = RESTAURAR ] || falla "falta escribir RESTAURAR para confirmar"
[ "${DESTINO_USUARIO#*.}" != "${BD_USUARIO#*.}" ] || falla "el destino es el MISMO proyecto que se respalda. No se toco nada."
punto() { local p="${1#https://}"; printf '%s' "${p%%.*}"; }
[ "$(punto "$DESTINO_S3_PUNTO")" != "$(punto "$S3_PUNTO")" ] || falla "los archivos de destino son del MISMO proyecto que se respalda. No se toco nada."
SOLO_ARCHIVOS="${SOLO_ARCHIVOS:-no}"
usar_restic
usar_bd DESTINO

tablas="$(sql -Atc "select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relkind in ('r','v','m','p')")"
if [ "$SOLO_ARCHIVOS" = si ]; then
  [ "$tablas" -gt 0 ] || falla "el proyecto de destino no tiene la base todavia: corre sin marcar 'Solo los archivos'. No se toco nada."
else
  [ "$tablas" = 0 ] || falla "el proyecto de destino ya tiene tablas. Tiene que ser uno nuevo y vacio. No se toco nada."
  # La casilla "Enable RLS on new tables automatically" deja esto puesto.
  [ "$(sql -Atc "select count(*) from pg_event_trigger e join pg_proc p on p.oid = e.evtfoid join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public'")" = 0 ] \
    || falla "el proyecto nuevo se creo con la casilla 'Enable RLS on new tables automatically' y lo restaurado no quedaria igual. No se toco nada. Ver RESTAURAR.md, parte G."
  [ "$(sql -Atc "select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')")" = 0 ] \
    || falla "el proyecto de destino ya tiene funciones propias. Tiene que ser uno nuevo y vacio. No se toco nada."
fi

for t in base archivos; do
  pedida="COPIA_${t^^}"; id="${!pedida:-}"
  [ -n "$id" ] || id="$(ultima "$t")"
  [ -n "$id" ] || falla "no hay copia de tipo '$t'"
  paso "bajando la copia '$t' ${id:0:8}${id#"${id%% *}"}"
  bajar_copia "${id%% *}" "$TRABAJO/r-$t" || falla "no se pudo bajar la copia '$t'"
done
B="$(nota "$TRABAJO/r-base" SHA256SUMS)"; A="$(nota "$TRABAJO/r-archivos" resumen.json)"
[ -n "$B" ] && [ -n "$A" ] || falla "la copia pedida no es del tipo que toca (base o archivos)"
B="$(dirname "$B")"; A="$(dirname "$A")/buckets"
cd "$B"
callado huellas sha256sum -c --quiet SHA256SUMS || falla "los archivos de la copia no son los que se guardaron"

if [ "$SOLO_ARCHIVOS" != si ]; then
  sql -Atc "select extname from pg_extension" | LC_ALL=C sort > "$TRABAJO/ext.txt"
  sin="$(cut -f1 extensiones.tsv | LC_ALL=C sort | LC_ALL=C comm -23 - "$TRABAJO/ext.txt" | paste -sd' ')"
  [ -z "$sin" ] || paso "extensiones que el proyecto nuevo todavia no tiene (se intentan encender solas): $sin"

  # La forma que documenta Supabase: todo en una transacción; o entra entero o nada.
  paso "restaurando la base (roles, estructura y datos)"
  callado cargar sql --single-transaction -f roles.sql -f "$RAIZ/sql/sin-permisos-automaticos.sql" -f esquema.sql \
    -c 'SET session_replication_role = replica' -f datos.sql \
    || falla "la base no se pudo restaurar; el destino quedo como estaba"

  # Reglas y triggers puestos sobre auth y storage. Los que Supabase ya trae
  # puestos dan "ya existe" (42710) y está bien.
  psql -X -q -v VERBOSITY=sqlstate -f personalizado.sql >"$REGISTRO/personalizado.txt" 2>&1 || true
  malos="$(grep -a 'ERROR' "$REGISTRO/personalizado.txt" | grep -vc 42710 || true)"
  [ "$malos" -eq 0 ] || falla "$malos regla(s) sobre auth/storage no se pudieron poner"
  callado vistas sql -f "$RAIZ/sql/llenar-vistas.sql" || falla "no se pudieron rellenar las vistas materializadas"
  "$RAIZ/scripts/comparar.sh" "$B"
fi

SEGUIR="La base ya esta bien: arregla esto y corre otra vez marcando 'Solo los archivos'."
# Ojo: la tabla storage.objects ya volvió con la base, así que Supabase "ve"
# los archivos aunque todavía no estén. Por eso --ignore-times: súbelos todos.
paso "subiendo los archivos"
remoto DESTINO DESTINO_S3
callado subir rclone copy "$A" DESTINO: --ignore-times --transfers 8 --log-level ERROR || falla "no subieron todos los archivos. $SEGUIR"

# Al subir, Supabase reescribe la ficha de cada archivo: se pierde de quién era
# y el tipo que tenía. Las fichas buenas están en datos.sql; aquí se leen de ahí.
{ echo 'set session_replication_role = replica;'
  echo 'create temp table ficha (like storage.objects);'
  awk 'dentro { print; if ($0 == "\\.") exit; next }
       otra { if ($0 == "\\.") otra = 0; next }
       /^COPY .* FROM stdin;$/ {
         if (index($0, "COPY \"storage\".\"objects\" (") == 1) { dentro = 1; print "COPY pg_temp.ficha" substr($0, 25) } else otra = 1 }' datos.sql
} > "$TRABAJO/fichas.sql"
callado tipos sql -At -F $'\t' -o "$TRABAJO/tipos.tsv" -f "$TRABAJO/fichas.sql" -f "$RAIZ/sql/tipos-distintos.sql" || falla "no se pudieron leer las fichas de los archivos. $SEGUIR"
if [ -s "$TRABAJO/tipos.tsv" ]; then
  cut -f1 "$TRABAJO/tipos.tsv" | LC_ALL=C sort -u > "$TRABAJO/tipos.txt"
  while IFS= read -r tipo; do
    awk -F'\t' -v t="$tipo" '$1 == t { print $2 }' "$TRABAJO/tipos.tsv" > "$TRABAJO/de-ese-tipo.txt"
    callado subir-tipo rclone copy "$A" DESTINO: --files-from-raw "$TRABAJO/de-ese-tipo.txt" --ignore-times \
      --header-upload "Content-Type: $tipo" --log-level ERROR || falla "no subieron todos los archivos. $SEGUIR"
  done < "$TRABAJO/tipos.txt"
fi
callado comprobar rclone check "$A" DESTINO: --one-way --download --log-level ERROR || falla "hay archivos que no quedaron iguales. $SEGUIR"
paso "archivos restaurados e iguales byte a byte: $(find "$A" -type f | wc -l)"
callado fichas sql -At -o "$TRABAJO/fichas.txt" -f "$TRABAJO/fichas.sql" -f "$RAIZ/sql/devolver-fichas.sql" \
  || falla "los archivos subieron, pero no se pudo devolver a cada uno su dueño. $SEGUIR"
paso "fichas devueltas (dueño, fechas y tipo): $(cat "$TRABAJO/fichas.txt")"

if [ "$(sql -Atc "select to_regprocedure('public.fn_verificar_cadena()') is not null")" = t ]; then
  if sql -At -F ': ' -c "select control, case when ok then 'bien' else 'MAL' end from public.fn_verificar_cadena()" > "$TRABAJO/cadena.txt" 2>"$REGISTRO/cadena.txt"; then
    echo "  fn_verificar_cadena():"; sed 's/^/    /' "$TRABAJO/cadena.txt"
    ! grep -q 'MAL$' "$TRABAJO/cadena.txt" || falla "fn_verificar_cadena() encontro algo mal"
  else echo "  fn_verificar_cadena() no se dejo correr desde aqui; correla en el SQL Editor del proyecto nuevo"; fi
fi
echo "  FALTA A MANO (RESTAURAR.md):"
echo "    trabajos programados (cron.sql): $(grep -c 'select cron.schedule' cron.sql || true)"
echo "    secretos del Vault por volver a poner: $(grep -c . vault-nombres.txt || true)"
