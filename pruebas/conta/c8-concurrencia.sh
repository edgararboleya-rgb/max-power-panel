#!/usr/bin/env bash
# =====================================================================
# c8-concurrencia.sh — lo que c8-pruebas.sql no puede probar: dos
# sesiones A LA VEZ con la rutina del contador (fn_contador_programado),
# que desde el 2-ene-2027 (C-F63) cierra sola las propuestas de la IA de
# los cargos que ya no esperan en la Bandeja. c8-pruebas corre en una sola
# sesión; aquí se abren varias de verdad, y cada una confirma.
#
#   ./c8-concurrencia.sh [nombre_bd]      (por defecto c8_concurrencia)
#
# Crea su base con c1 + c2 + c3 + c4 + c6, el Vault simulado, c7, s1, p1 y
# c8 (la cadena de c8), con la rutina APAGADA (así no llama a la función de
# borde: solo cierra), y cargos inventados «C8 CONC …» con su propuesta:
#   1. EL INTERBLOQUEO, CON EL CIERRE ESCRITO COMO UN UPDATE DIRECTO (lo que
#      proponía el diseño; aquí, una copia de mentira de la rutina que solo
#      existe en esta base). Un archivo que cierra dos propuestas en una
#      transacción (la B, una pausa, la A) y, a mitad, la rutina: la rutina
#      toma la A y se queda esperando la B; el archivo pide la A: la base
#      mata a uno de los dos con «deadlock detected», en inglés. ESTA ESCENA
#      TIENE QUE SALIR ASÍ: enseña que la escena muerde. (Si el UPDATE toma
#      las filas en el otro orden no se cruzan: entonces se repite con el
#      archivo al revés, la A, una pausa, la B.)
#   2. LA MISMA ESCENA CON LA RUTINA DE VERDAD («for update of p skip
#      locked» y el cambio por id): nadie muere por un interbloqueo, la
#      rutina no espera (menos de 1 s dentro de la base, con el archivo
#      todavía a medias), cierra la A y deja la B para después; el archivo,
#      al llegar a la A, recibe MX008 «Esa propuesta ya está caducada.» en
#      español y se deshace entero (la B sigue pendiente); la pasada
#      siguiente de la rutina la cierra.
#   3. UN «NO ES ESO» DE LA PANTALLA A MEDIAS y la rutina: la rutina no
#      espera, cierra la otra propuesta que tocaba y no pisa el rechazo: esa
#      queda «rechazada» con el motivo de Edgar.
#   4. DOS RUTINAS A LA VEZ (la tarea de la base y alguien desde el SQL
#      Editor): ninguna espera ni falla; cada propuesta se cierra una vez.
#   5. EL CASO HERMANO, con Edgar cerrándola a la vez: una propuesta
#      aprobada cuyo registro se deshizo y cuyo cargo quedó ignorado; Edgar
#      la cierra con su motivo (fn_contador_caducar) en una transacción
#      abierta y la rutina pasa: no espera y no pisa su motivo.
#   6. EL CARGO QUE VUELVE A LA BANDEJA EN ESE INSTANTE (conocido, se deja
#      escrito): otra sesión le quita el «ignorado» en una transacción
#      abierta y la rutina pasa. La rutina no bloquea el cargo: cierra la
#      propuesta por lo que el cargo era en ese momento. Al confirmar la
#      otra sesión, el cargo espera otra vez con su propuesta caducada y
#      vuelve a ser candidato para la IA (una llamada más); nada en el libro.
# Y al final: ningún cuadre del contador en rojo, y nadie murió por un
# interbloqueo fuera de la escena 1.
#
# El archivo, la rutina y Edgar por la función de borde van como el SQL
# Editor (editor_sql, sin sesión: es quien puede llamar a c8); lo del banco,
# en nombre del dueño.
#
# Las escenas no van por reloj: la segunda sesión no empieza hasta que la
# base dice que la primera ya hizo lo suyo y está en su pausa (se mira en
# pg_stat_activity), y «no espera» se mide dentro de la base. La escena 1 se
# prueba con el archivo en los dos órdenes: un UPDATE directo no promete en
# cuál toma las filas, y el interbloqueo sale en uno de los dos.
#
# Salida: 0 todo bien · 1 algo falla · 2 no se pudo cargar. Borra su base
# al terminar (con CONSERVAR=1 la deja, y sus archivos de salida).
# =====================================================================
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOCS="$DIR/../../docs/conta"
BD="${1:-c8_concurrencia}"
TMP="$(mktemp -d)"
chmod 755 "$TMP"
if [ "${CONSERVAR:-0}" = "1" ]; then
  trap 'echo "(La base $BD y $TMP quedan: ./correr.sh --borrar $BD; rm -rf $TMP)"' EXIT
else
  trap '"$DIR/correr.sh" --borrar "$BD" >/dev/null 2>&1; rm -rf "$TMP"' EXIT
fi

ed() { PGPASSWORD=editor_sql psql -X -q -At -v VERBOSITY=verbose -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -d "$BD" "$@"; }
if [ -n "${BANCO_SU:-}" ]; then read -r -a PSQL_SU <<< "$BANCO_SU"
elif [ "$(id -u)" = "0" ]; then PSQL_SU=(runuser -u postgres -- psql)
else PSQL_SU=(psql -U postgres); fi
su_psql() { env -u PGHOST "${PSQL_SU[@]}" -X -q -v ON_ERROR_STOP=1 -p "${PGPORT:-5432}" "$@"; }

malos=0
revisa() {  # revisa <descripción> <esperado> <obtenido>
  if [ "$2" = "$3" ]; then echo "ok   $1 ($3)"; else echo "FALLA: $1: esperaba «$2», salió «$3»"; malos=1; fi
}

echo "== Base $BD: c1 + c2 + c3 + c4 + c6, el Vault simulado, c7, s1, p1 y c8"
"$DIR/correr.sh" "$BD" "$DIR/03-storage-simulacro.sql" "$DOCS/c1-plan-de-cuentas.sql" "$DOCS/c2-libro.sql" "$DOCS/c3-puentes.sql" \
  "$DOCS/c4-estados.sql" "$DOCS/c6-banco.sql" "$DIR/05-puentes-correr.sql" > "$TMP/carga.out" 2>&1 \
  || { tail -n 30 "$TMP/carga.out"; echo "FALLÓ la carga" >&2; exit 2; }
su_psql -d "$BD" -f "$DIR/../seguridad/00-vault-shim.sql" > "$TMP/vault.out" 2>&1 \
  || { tail -n 5 "$TMP/vault.out"; echo "FALLÓ el simulacro de Vault" >&2; exit 2; }
for f in c7-plaid s1-mfa p1-stripe c8-contador; do
  ed -1 -v ON_ERROR_STOP=1 -o /dev/null -f "$DOCS/$f.sql" > "$TMP/$f.out" 2>&1 \
    || { tail -n 5 "$TMP/$f.out"; echo "FALLÓ $f.sql" >&2; exit 2; }
done

DUENO="$(ed -c "select id from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1")"
DIA="$(ed -c "select greatest(fn_fecha_miami(now()) - 3, date_trunc('month', fn_fecha_miami(now()))::date)")"
# la rutina, apagada: no llama a la función de borde ni se para con MX009; lo único que hace es cerrar
ed -c "update contador_config set rutina_activa = false where id = 1" > /dev/null

# Lo del banco, en nombre del dueño (sin cambiar de rol: como la sincronización de Plaid y como c8-pruebas)
como_dueno="select set_config('request.jwt.claims', '{\"sub\":\"$DUENO\",\"role\":\"authenticated\"}', false), set_config('request.jwt.claim.sub', '$DUENO', false);"
# cargo <id> <monto>: un cargo inventado, como lo trae Plaid, que queda esperando «sin ticket»; devuelve el movimiento
cargo() {
  ed -v ON_ERROR_STOP=1 -c "$como_dueno" -c "select fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '1010', 'nombre', 'Plaid · c8-concurrencia · $1',
       'filas', jsonb_build_array(jsonb_build_object('id', '$1', 'fecha', '$DIA', 'plaid_monto', '$2', 'descripcion', 'C8 CONC ZANCUDO $1 OCALA FL',
                                                     'tipo', 'DEBIT', 'pendiente', false))))" -c "select fn_banco_casar_todo('1010')" > "$TMP/cargo-$1.out" 2>&1 \
    || { tail -n 5 "$TMP/cargo-$1.out"; echo "FALLÓ el cargo $1" >&2; exit 2; }
  ed -c "select id from movimientos_banco where id_externo = '$1' order by importado_el desc limit 1"
}
# propuesta <movimiento>: una propuesta pendiente para ese cargo (lo que deja una regla o la IA); devuelve su id
propuesta() {
  ed -v ON_ERROR_STOP=1 -c "insert into contador_propuestas (movimiento_id, fuente, propuesta, estado)
       values ('$1', 'edgar', '{\"lineas\": [{\"cuenta\": \"6300\"}], \"motivo\": \"c8-concurrencia\", \"confianza\": 1}', 'pendiente') returning id" | head -n 1
}
ignorar()    { ed -v ON_ERROR_STOP=1 -c "$como_dueno" -c "select fn_banco_ignorar('$1', 'c8-concurrencia: no es de la empresa')" > /dev/null; }
estado()     { ed -c "select p.estado || coalesce(' · ' || p.motivo_edgar, '') || coalesce(' · ' || regexp_replace(p.nota, '^\d{4}-\d\d-\d\d', 'FECHA'), '') from contador_propuestas p where p.id = '$1'"; }
# rutina <salida>: la rutina en su propia sesión, como la tarea de la base; dice lo que devuelve y si tuvo que esperar a alguien (lo
# que tardó DENTRO de la base, desde que empezó la orden: no cuenta lo que tarde psql en arrancar con la máquina ocupada)
rutina() {
  ed -c "select 'RUTINA ' || coalesce(x.r::text, 'nada') || case when clock_timestamp() - now() < interval '1 second' then ' sin esperar'
                                                                 else ' ESPERÓ ' || (clock_timestamp() - now())::text end
           from (select fn_contador_programado() as r offset 0) x" > "$1" 2>&1
}
# a_medias <texto>: espera (hasta 20 s) a que la otra sesión, la que lleva ese texto en su orden, haya hecho lo suyo y esté en su
# pausa, con la transacción abierta. Así la escena no depende de lo que tarde psql en arrancar con la máquina ocupada.
a_medias() {
  local i
  for i in $(seq 1 100); do
    [ "$(ed -c "select count(*) from pg_stat_activity where datname = current_database() and pid <> pg_backend_pid()
                   and wait_event = 'PgSleep' and position('$1' in query) > 0")" != "0" ] && return 0
    sleep 0.2
  done
  echo "FALLA: la otra sesión («$1») no llegó a su pausa en 20 s" >&2; malos=1; return 0
}
# huerfana <id> <monto>: un cargo con su propuesta pendiente que después se ignora en Banco; devuelve la propuesta
huerfana() { local m p; m="$(cargo "$1" "$2")" || exit 2; p="$(propuesta "$m")"; ignorar "$m"; echo "$p"; }
c_nota='FECHA: este cargo quedó como ignorado en Banco (no se registra); la propuesta ya no hace falta'

echo
echo "== 1. El interbloqueo, con el cierre escrito como un UPDATE directo (una copia de mentira de la rutina)"
ed -v ON_ERROR_STOP=1 > /dev/null <<'SQL' || { echo "FALLÓ la copia de mentira" >&2; exit 2; }
create function public.fn_contador_programado_llano() returns bigint language plpgsql set search_path = public, pg_temp as $$
begin
  perform fn_contador_exigir();
  update contador_propuestas p
     set estado = 'caducada', nota = 'c8-concurrencia: cerrada por la copia de mentira'
    from movimientos_banco m
   where m.id = p.movimiento_id and p.estado = 'pendiente' and m.estado <> 'pendiente';
  return null;
end $$;
revoke execute on function public.fn_contador_programado_llano() from public, anon, authenticated, service_role;
comment on function public.fn_contador_programado_llano() is 'c8-concurrencia.sh: una copia DE MENTIRA de la rutina con el cierre como un UPDATE directo, para enseñar el interbloqueo. Solo existe en la base de esta prueba.';
SQL
# el archivo que cierra dos propuestas en UNA transacción: una, una pausa, la otra
archivo() {  # archivo <salida> <primera> <segunda> <pausa>
  ed -v ON_ERROR_STOP=1 -c "begin; select 'RESULTADO ' || (fn_contador_rechazar('$2', '$DUENO', 'c8-concurrencia: el archivo')->>'estado'); select pg_sleep($4); select 'RESULTADO ' || (fn_contador_rechazar('$3', '$DUENO', 'c8-concurrencia: el archivo')->>'estado'); commit;" > "$1" 2>&1
}
# Un UPDATE directo no promete en qué orden toma las filas: el interbloqueo sale cuando toma primero la que el archivo deja para
# el final. Se prueba con el archivo en un orden y, si ahí no se cruzan, en el otro: en uno de los dos, la base mata a una sesión.
muertes=0; orden=""
for o in "b-a" "a-b"; do
  A="$(huerfana "c8-conc-1a-$o" 31.01)"; B="$(huerfana "c8-conc-1b-$o" 31.02)"
  if [ "$o" = "b-a" ]; then archivo "$TMP/1a-$o.out" "$B" "$A" 3 & else archivo "$TMP/1a-$o.out" "$A" "$B" 3 & fi
  a_medias "c8-concurrencia: el archivo"
  ed -c "select 'RUTINA ' || coalesce(fn_contador_programado_llano()::text, 'nada')" > "$TMP/1b-$o.out" 2>&1 &
  wait
  muertes="$(cat "$TMP/1a-$o.out" "$TMP/1b-$o.out" | grep -c '40P01')"; orden="$o"
  # (lo que la vuelta dejó a medias, fuera: cerradas por la rutina de verdad)
  ed -c "select fn_contador_programado()" > /dev/null
  [ "$muertes" != "0" ] && break
done
revisa "con el UPDATE directo, la base mata a una de las dos sesiones: «deadlock detected» (40P01)" "1" "$muertes"
revisa "y lo dice en inglés (es lo que vería quien pegara el archivo)" "sí" \
  "$(cat "$TMP/1a-$orden.out" "$TMP/1b-$orden.out" | grep -q 'deadlock detected' && echo sí || echo no)"
ed -c "drop function public.fn_contador_programado_llano()" > /dev/null

echo
echo "== 2. La misma escena con la rutina de verdad"
A="$(huerfana c8-conc-2a 32.01)"; B="$(huerfana c8-conc-2b 32.02)"
archivo "$TMP/2a.out" "$B" "$A" 3 &
a_medias "c8-concurrencia: el archivo"
rutina "$TMP/2b.out"
revisa "la rutina no espera al archivo (que sigue a medias)" "RUTINA nada sin esperar" "$(cat "$TMP/2b.out")"
revisa "a mitad: la rutina cerró la A y dejó la B, que el archivo tiene tomada" "caducada · $c_nota|pendiente" "$(estado "$A")|$(estado "$B")"
wait
revisa "nadie muere por un interbloqueo" "0" "$(cat "$TMP"/2a.out "$TMP"/2b.out | grep -c '40P01\|deadlock')"
revisa "el archivo, al llegar a la A, recibe MX008 en español y se deshace entero" "1|sí" \
  "$(grep -c 'MX008' "$TMP/2a.out")|$(grep -q 'Esa propuesta ya está caducada' "$TMP/2a.out" && echo sí || echo no)"
revisa "la B sigue pendiente (lo del archivo no entró) y la A, cerrada por la rutina" "caducada · $c_nota|pendiente" "$(estado "$A")|$(estado "$B")"
ed -c "select fn_contador_programado()" > /dev/null
revisa "la pasada siguiente de la rutina cierra la B" "caducada · $c_nota" "$(estado "$B")"

echo
echo "== 3. Un «No es eso» de la pantalla a medias, y la rutina"
A="$(huerfana c8-conc-3a 33.01)"; B="$(huerfana c8-conc-3b 33.02)"
ed -v ON_ERROR_STOP=1 -c "begin; select 'RESULTADO ' || (fn_contador_rechazar('$A', '$DUENO', 'c8-concurrencia: no es eso, es del taller')->>'estado'); select pg_sleep(3); commit;" > "$TMP/3a.out" 2>&1 &
a_medias "c8-concurrencia: no es eso"
rutina "$TMP/3b.out"
revisa "la rutina no espera al rechazo a medias y cierra la otra" "RUTINA nada sin esperar|caducada · $c_nota" "$(cat "$TMP/3b.out")|$(estado "$B")"
wait
revisa "ningún error en ninguna de las dos" "1|0" "$(grep -c 'RESULTADO rechazada' "$TMP/3a.out")|$(cat "$TMP"/3a.out "$TMP"/3b.out | grep -c 'ERROR')"
revisa "el rechazo de Edgar queda, con su motivo: la rutina no lo pisa (ni ahora ni en la pasada siguiente)" \
  "rechazada · c8-concurrencia: no es eso, es del taller" "$(ed -c "select fn_contador_programado()" > /dev/null; estado "$A")"

echo
echo "== 4. Dos rutinas a la vez"
A="$(huerfana c8-conc-4a 34.01)"; B="$(huerfana c8-conc-4b 34.02)"
ed -v ON_ERROR_STOP=1 -c "begin; select 'RUTINA ' || coalesce(fn_contador_programado()::text, 'nada'); select pg_sleep(3) as c8_conc_dos_rutinas; commit;" > "$TMP/4a.out" 2>&1 &
a_medias "c8_conc_dos_rutinas"
rutina "$TMP/4b.out"
wait
revisa "ninguna espera ni falla" "RUTINA nada sin esperar|2|0" "$(cat "$TMP/4b.out")|$(cat "$TMP"/4a.out "$TMP"/4b.out | grep -c 'RUTINA nada')|$(cat "$TMP"/4a.out "$TMP"/4b.out | grep -c 'ERROR')"
revisa "cada propuesta, cerrada una vez" "caducada · $c_nota|caducada · $c_nota" "$(estado "$A")|$(estado "$B")"

echo
echo "== 5. El caso hermano, con Edgar cerrándola a la vez"
M="$(cargo c8-conc-5a 35.01)" || exit 2
P="$(propuesta "$M")"
ed -v ON_ERROR_STOP=1 -c "select fn_contador_aprobar('$P', '$DUENO', null, false)" > "$TMP/5-aprobar.out" 2>&1 \
  || { tail -n 5 "$TMP/5-aprobar.out"; echo "FALLÓ aprobar" >&2; exit 2; }
ed -v ON_ERROR_STOP=1 -c "$como_dueno" -c "select fn_banco_descasar('$M', 'c8-concurrencia: estaba mal')" -c "select fn_banco_ignorar('$M', 'c8-concurrencia: no es de la empresa')" > "$TMP/5-banco.out" 2>&1 \
  || { tail -n 5 "$TMP/5-banco.out"; echo "FALLÓ des-casar e ignorar" >&2; exit 2; }
revisa "aprobada, su registro deshecho en Banco y el cargo ignorado: el cuadre 60 en rojo" "aprobada|rojo" \
  "$(estado "$P")|$(ed -c "select case when ok then 'verde' else 'rojo' end from v_contador_control where orden = 60")"
ed -v ON_ERROR_STOP=1 -c "begin; select 'RESULTADO ' || (fn_contador_caducar('$P', '$DUENO', 'c8-concurrencia: lo cierro yo')->>'estado'); select pg_sleep(3); commit;" > "$TMP/5a.out" 2>&1 &
a_medias "c8-concurrencia: lo cierro yo"
rutina "$TMP/5b.out"
wait
revisa "la rutina no espera a Edgar y ninguna falla" "RUTINA nada sin esperar|0" "$(cat "$TMP/5b.out")|$(cat "$TMP"/5a.out "$TMP"/5b.out | grep -c 'ERROR')"
revisa "queda cerrada con el motivo de Edgar (la rutina no lo pisa), y el 60 en verde" "caducada · FECHA, Edgar: c8-concurrencia: lo cierro yo|verde" \
  "$(ed -c "select fn_contador_programado()" > /dev/null; estado "$P")|$(ed -c "select case when ok then 'verde' else 'rojo' end from v_contador_control where orden = 60")"

echo
echo "== 6. El cargo que vuelve a la Bandeja en ese instante (conocido: se deja escrito)"
M="$(cargo c8-conc-6a 36.01)" || exit 2
P="$(propuesta "$M")"; ignorar "$M"
N0="$(ed -c "select count(*) from asientos")"
ed -v ON_ERROR_STOP=1 -c "begin; $como_dueno select 'RESULTADO ' || (fn_banco_descasar('$M', 'c8-concurrencia: sí era de la empresa')->>'estado'); select pg_sleep(3); commit;" > "$TMP/6a.out" 2>&1 &
a_medias "c8-concurrencia: sí era de la empresa"
rutina "$TMP/6b.out"
wait
revisa "la rutina no espera (no bloquea el cargo) y ninguna falla" "RUTINA nada sin esperar|0" "$(cat "$TMP/6b.out")|$(cat "$TMP"/6a.out "$TMP"/6b.out | grep -c 'ERROR')"
revisa "la propuesta se cerró por lo que el cargo era en ese momento; el cargo espera otra vez y vuelve a ser candidato para la IA; nada en el libro" \
  "caducada · $c_nota|pendiente|candidato|0 asientos" \
  "$(estado "$P")|$(ed -c "select estado from movimientos_banco where id = '$M'")|$(ed -c "select case when exists (select 1 from fn_contador_candidatos() c where c.movimiento_id = '$M') then 'candidato' else 'NO candidato' end")|$(( $(ed -c "select count(*) from asientos") - N0 )) asientos"

echo
echo "== Al final"
revisa "ningún cuadre del contador en rojo" "ninguno" \
  "$(ed -c "select coalesce(string_agg(orden::text, ' ' order by orden), 'ninguno') from v_contador_control where nivel = 'cuadre' and not ok")"
revisa "nadie murió por un interbloqueo fuera de la escena 1" "0" "$(cat "$TMP"/[2-6]?.out | grep -c '40P01\|deadlock')"

echo
if [ "$malos" = "0" ]; then echo "TODO BIEN"; else echo "ALGO FALLA"; fi
exit "$malos"
