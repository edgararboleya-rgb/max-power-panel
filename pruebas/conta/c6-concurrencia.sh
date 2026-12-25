#!/usr/bin/env bash
# =====================================================================
# c6-concurrencia.sh — lo que c6-pruebas.sql no puede probar: dos
# sesiones A LA VEZ con el banco. c6-pruebas corre en una sola sesión;
# aquí se abren varias de verdad, y cada una confirma.
#
#   ./c6-concurrencia.sh [nombre_bd]      (por defecto c6_concurrencia)
#
# Crea su base con c1 + c2 + c3 + c4 + c6, la tarjeta ····2013 y las
# reglas de los tickets, y:
#   1. EL MISMO ARCHIVO EN DOS SESIONES a la vez (Edgar lo sube dos veces,
#      o desde dos pantallas): la segunda espera a la primera (el candado
#      del archivo, su sha256) y la ve: «ya estaba». Un archivo, sus
#      movimientos una vez.
#   2. DOS ARCHIVOS QUE SE SOLAPAN a la vez (el de la semana y el del
#      mes): el candado de la cuenta los pone en fila; lo repetido entra
#      una vez y el segundo lo cuenta.
#   3. EL MISMO MOVIMIENTO RESUELTO EN DOS SESIONES a la vez (dos
#      pestañas): la segunda espera (el candado del casado) y ya lo
#      encuentra casado (MX008). Un casado vivo, un asiento.
#   4. DOS «CASAR» A LA VEZ: se ponen en fila; ninguna línea del libro
#      queda casada dos veces.
#   5. IMPORTAR Y CASAR MIENTRAS LA APP SUBE TICKETS: cuatro «teléfonos»
#      suben un ticket cada 0,25 s (el dueño, como la app, con la tarjeta
#      ····2013; el puente en immediate y rollback: sin rastro; subidos el
#      15-oct, como en c3-concurrencia: el reloj del banco es de antes del
#      corte, y un recibo subido antes del corte no entra al libro)
#      mientras se importa un estado de cuenta de 400 movimientos y se casa
#      dos veces: ninguna subida cortada ni esperando 8 s, cada ticket con
#      su asiento, nadie muerto por un bloqueo mortal (40P01).
#   6. VOLVER A PEGAR c6 CON LA BANDEJA LEYENDO: el pegado se rinde pronto
#      (55P03, su lock_timeout de medio segundo) en vez de hacer esperar a
#      la app; nadie muere por 40P01; sin nadie leyendo, entra.
#   7. (20-dic-2026, C-F43) EL CARGO CON SU GASTO DE OPERACIONES SIN FOTO,
#      Y LA FOTO DE ESE GASTO, A LA VEZ. La regla de ese gasto es de la
#      Bandeja nueva: para esta escena se pegan encima Vault (el simulacro),
#      c7, s1, p1, c8 y c17. Cinco gastos anotados sin foto y sus cinco
#      cargos de la tarjeta, y en dos sesiones de verdad:
#      a) la puerta registra el cargo con su gasto ({"recibo": N}) y, con
#         esa transacción abierta, el teléfono le pone la foto (📷): la foto
#         espera, entra, y el gasto queda UNA vez (el asiento del banco);
#      b) al revés: la foto primero, y la puerta con esa transacción
#         abierta: la puerta espera, ve que el recibo ya entró por su puente
#         y se niega (MX008); el gasto, UNA vez (el del recibo);
#      c) se deshace el registro y, a la vez, llega la foto: la foto espera
#         y el recibo entra por su puente; UNA vez;
#      d) la foto primero y deshacer con esa transacción abierta: deshacer
#         espera, reversa y el recibo entra por su puente; UNA vez.
#      e) (23-dic-2026, revisión) la foto primero y, con esa transacción
#         abierta, el «Así es» DE LA BANDEJA (fn_bandeja_hacer, lo que toca
#         Edgar en la tarjeta): espera, la puerta se niega por dentro, y la
#         Bandeja NO devuelve el freno de la puerta tal cual (con el número
#         interno del gasto y «míralo en su tarjeta de la Bandeja», que es
#         donde Edgar ya está): contesta «cambio» y nombra el gasto por su
#         día y su obra; el gasto, UNA vez (el del recibo). Es el único
#         camino por el que esos frenos llegan a la pantalla: en una sola
#         sesión la Bandeja ya los ve al validar.
#      En las cinco: nadie muere por un bloqueo mortal (40P01), y los
#      cuadres de la Bandeja «nada entró solo fuera de lo permitido» y
#      «ningún gasto de Operaciones está dos veces en el libro», en verde.
#   8. (23-dic-2026, C-F44) EL GASTO DE OPERACIONES SIN FOTO CUYO CARGO YA
#      ESTABA REGISTRADO A MANO: se UNE a ese registro sin mover el libro
#      (la puerta, fn_banco_casar_con con {"recibo": N, "une": …}). Cargos
#      de la tarjeta registrados a mano y, después, sus gastos anotados sin
#      foto; en dos sesiones de verdad:
#      a) EL MISMO GASTO, A DOS CARGOS iguales ya registrados, a la vez
#         (dos pantallas): la segunda espera (el candado del casado y la
#         fila del recibo), encuentra el gasto ya unido y se niega (MX008).
#         UN enlace vivo, nunca dos; el libro, sin un asiento más;
#      b) EL MISMO PAR, DOS VECES a la vez (la tarea de la rutina y la
#         pantalla): la segunda espera y contesta «ya estaba» (no cuenta
#         como unido otra vez). UN enlace;
#      c) se une y, con esa transacción abierta, el teléfono le pone la
#         foto al gasto: la foto espera, y el gasto NO entra otra vez por
#         su puente: UNA vez en el libro (el registro del cargo);
#      d) al revés: la foto primero (el gasto entra por su puente: nada
#         los había unido todavía) y unir con esa transacción abierta: la
#         puerta espera, ve que el gasto ya entró al libro y se niega
#         (MX008): no deja un enlace sobre un gasto que ya tiene su asiento.
#         Ese gasto quedó dos veces (la foto llegó antes de unirlos), y el
#         banco lo dice como siempre (su cuadre «ningún ticket después de
#         clasificar»); con «Llegó su recibo» queda una;
#      e) se une y, con esa transacción abierta, se deshace en Banco el
#         registro del cargo: deshacer espera, reversa, y el gasto vuelve
#         a esperar su foto (no queda unido a un asiento anulado).
#      En las cinco: nadie muere por un bloqueo mortal (40P01), y los
#      cuadres de c3 (el de los enlaces, y nada nuevo en rojo) y los de la
#      Bandeja «nada entró solo fuera de lo permitido», «ningún gasto de
#      Operaciones está dos veces en el libro» y el de los gastos unidos a
#      un cargo ya registrado, en verde.
#   9. (24-dic-2026, C-F47) EL CARGO QUE ES LA SUMA DE DOS GASTOS de
#      Operaciones (la misma factura, de dos obras), Y LA FOTO DE UNO DE
#      ELLOS, A LA VEZ: el dinero queda una vez, o la Bandeja lo dice. En
#      dos sesiones de verdad:
#      a) el «Así es» (fn_bandeja_hacer con los dos: un asiento, una línea
#         por gasto) y, con esa transacción abierta, el teléfono le pone la
#         foto a uno: la foto espera, y no entra otra vez por su puente;
#      b) al revés: la foto primero (ese gasto entra por su puente) y el
#         «Así es» con esa transacción abierta: espera, lo ve en el libro y
#         registra solo lo que falta; el cargo casa con los dos;
#      c) el dueño registra el cargo A MANO, sin sus gastos, y llega la foto
#         de uno: espera, y NO entra: queda en la bandeja de los puentes
#         (en_suma) y la Bandeja avisa (su cuadre 67). Con la otra foto y
#         «Sí, son esos gastos», entran los dos y el cargo casa con ellos;
#      d) al revés: la foto primero (sola no suma nada: entra) y el registro
#         a mano con esa transacción abierta. Es el único orden en que un
#         gasto queda dos veces, y la Bandeja lo dice en rojo (su cuadre
#         27); con «Sí, son esos gastos» queda una.
#      En las cuatro: nadie muere por un bloqueo mortal (40P01) ni por otro
#      error, y el cuadre de los enlaces de c3, en verde.
# Y comprueba: fn_banco_verificar y fn_verificar_cadena en verde.
#
# Salida: 0 todo bien · 1 algo falla · 2 no se pudo cargar. Borra su base
# al terminar (con CONSERVAR=1 la deja, y sus archivos de salida).
# =====================================================================
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOCS="$DIR/../../docs/conta"
BD="${1:-c6_concurrencia}"
TMP="$(mktemp -d)"
chmod 755 "$TMP"
if [ "${CONSERVAR:-0}" = "1" ]; then
  trap 'touch "$TMP/fin" 2>/dev/null; echo "(La base $BD y $TMP quedan: ./correr.sh --borrar $BD; rm -rf $TMP)"' EXIT
else
  trap 'touch "$TMP/fin" 2>/dev/null; "$DIR/correr.sh" --borrar "$BD" >/dev/null 2>&1; rm -rf "$TMP"' EXIT
fi

ed() { PGPASSWORD=editor_sql psql -X -q -At -v VERBOSITY=verbose -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -d "$BD" "$@"; }
# (escena 7) el superusuario del banco, como en correr.sh: solo para el simulacro de Vault que pide c7
if [ -n "${BANCO_SU:-}" ]; then read -r -a PSQL_SU <<< "$BANCO_SU"
elif [ "$(id -u)" = "0" ]; then PSQL_SU=(runuser -u postgres -- psql)
else PSQL_SU=(psql -U postgres); fi
su_psql() { env -u PGHOST "${PSQL_SU[@]}" -X -q -v ON_ERROR_STOP=1 -p "${PGPORT:-5432}" "$@"; }

malos=0
revisa() {  # revisa <descripción> <esperado> <obtenido>
  if [ "$2" = "$3" ]; then echo "ok   $1 ($3)"; else echo "FALLA: $1: esperaba «$2», salió «$3»"; malos=1; fi
}

cat > "$TMP/montar.sql" <<'SQL'
-- La tarjeta, las reglas de los tickets y los estados de cuenta de este
-- script (conc.qfx(desde, hasta): los movimientos C<n> de ese tramo).
do $$
begin
  perform fn_tarjeta_alta('2013', '2100-2013', 'Amex Gold');
  perform fn_mapeo_categoria('material', '5100');
  perform fn_mapeo_metodo_pago('credito', 'tarjeta');
  perform fn_mapeo_tipo_proyecto('residencial', '4010');
  perform fn_mapeo_tipo_proyecto('comercial', '4020');
  perform fn_mapeo_tipo_proyecto('servicio', '4030');
end $$;
create schema if not exists conc;
grant usage on schema conc to authenticated;
create or replace function conc.qfx(p_cuenta text, p_desde int, p_hasta int) returns text
language sql immutable as $f$
  select concat_ws(E'\r\n', 'OFXHEADER:100', 'DATA:OFXSGML', 'VERSION:102', '', '<OFX>',
    case when p_cuenta = '1010'
         then '<BANKMSGSRSV1><STMTTRNRS><STMTRS><CURDEF>USD<BANKACCTFROM><BANKID>ZZ0000001<ACCTID>000000004392<ACCTTYPE>CHECKING</BANKACCTFROM>'
         else '<CREDITCARDMSGSRSV1><CCSTMTTRNRS><CCSTMTRS><CURDEF>USD<CCACCTFROM><ACCTID>372700000002013</CCACCTFROM>' end,
    '<BANKTRANLIST><DTSTART>20261001<DTEND>20261031',
    (select string_agg(format('<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>%s<TRNAMT>-%s<FITID>C%s<NAME>CONC %s</STMTTRN>',
                              to_char(date '2026-10-01' + (g % 28), 'YYYYMMDD'), (10 + g) || '.' || lpad((g % 100)::text, 2, '0'), g, g),
                       E'\r\n' order by g)
       from generate_series(p_desde, p_hasta) g),
    '</BANKTRANLIST>',
    case when p_cuenta = '1010' then '</STMTRS></STMTTRNRS></BANKMSGSRSV1>' else '</CCSTMTRS></CCSTMTTRNRS></CREDITCARDMSGSRSV1>' end,
    '</OFX>')
$f$;
grant execute on function conc.qfx(text, int, int) to authenticated;
SQL

echo "== Base $BD: c1 + c2 + c3 + c4 + c6 y lo de este script"
"$DIR/correr.sh" "$BD" "$DIR/03-storage-simulacro.sql" "$DOCS/c1-plan-de-cuentas.sql" "$DOCS/c2-libro.sql" "$DOCS/c3-puentes.sql" \
  "$DOCS/c4-estados.sql" "$DOCS/c6-banco.sql" "$TMP/montar.sql" > "$TMP/carga.out" 2>&1 \
  || { tail -n 30 "$TMP/carga.out"; echo "FALLÓ la carga" >&2; exit 2; }

DUENO="$(ed -c "select id from perfiles where rol = 'dueno' order by creado limit 1")"
OBRA="$(ed -c "select id from proyectos order by id limit 1")"
# Como la app por PostgREST: el dueño, con el rol authenticated, los ajustes
# de ese rol (el jit = off de c4) y el tope de la API (8 s).
APP="select set_config('request.jwt.claims', '{\"sub\":\"$DUENO\",\"role\":\"authenticated\"}', true); select count(set_config(k.k, k.v, true)) from (select split_part(c, '=', 1) as k, lower(substr(c, strpos(c, '=') + 1)) as v from pg_roles r, unnest(r.rolconfig) c where r.rolname = 'authenticated') k join pg_settings ps on ps.name = k.k and ps.context = 'user'; set local role authenticated; set local statement_timeout = '8s';"

echo "== 1. El mismo archivo en dos sesiones a la vez"
ed -c "begin; $APP select 'nuevas=' || (fn_banco_importar_ofx(conc.qfx('1010', 1, 20), '1010', 'a.qfx')->>'filas_nuevas'); select pg_sleep(2); commit;" \
  > "$TMP/1a.out" 2>&1 &
sleep 0.5
inicio=$(date +%s.%N)
ed -c "begin; $APP select 'ya_estaba=' || (fn_banco_importar_ofx(conc.qfx('1010', 1, 20), '1010', 'b.qfx')->>'ya_estaba'); commit;" > "$TMP/1b.out" 2>&1
fin=$(date +%s.%N)
wait
revisa "la primera metió los 20" "nuevas=20" "$(grep '^nuevas=' "$TMP/1a.out")"
revisa "la segunda esperó a la primera" "t" "$(python3 -c "print('t' if $fin - $inicio > 1.0 else 'f')")"
revisa "y la vio: ya estaba" "ya_estaba=true" "$(grep '^ya_estaba=' "$TMP/1b.out")"
revisa "un archivo, 20 movimientos" "1/20" "$(ed -c "select count(*) from archivos_banco")/$(ed -c "select count(*) from movimientos_banco")"

echo "== 2. Dos archivos que se solapan, a la vez"
ed -c "begin; $APP select 'nuevas=' || (fn_banco_importar_ofx(conc.qfx('1010', 21, 40), '1010', 'semana.qfx')->>'filas_nuevas'); select pg_sleep(2); commit;" \
  > "$TMP/2a.out" 2>&1 &
sleep 0.5
ed -c "begin; $APP select 'nuevas=' || (x->>'filas_nuevas') || ' repetidas=' || (x->>'filas_repetidas') from (select fn_banco_importar_ofx(conc.qfx('1010', 31, 50), '1010', 'mes.qfx') as x) y; commit;" \
  > "$TMP/2b.out" 2>&1
wait
revisa "el primero metió los 20 suyos" "nuevas=20" "$(grep '^nuevas=' "$TMP/2a.out")"
revisa "el segundo esperó y contó los 10 repetidos" "nuevas=10 repetidas=10" "$(grep '^nuevas=' "$TMP/2b.out")"
revisa "cada movimiento una vez" "50" "$(ed -c "select count(*) from movimientos_banco")"

echo "== 3. El mismo movimiento resuelto en dos sesiones a la vez"
M="$(ed -c "select id from movimientos_banco where id_externo = 'C7'")"
ed -c "begin; $APP select 'primera=' || (fn_banco_clasificar('$M', '[{\"cuenta\": \"6130\"}]', 'c6-concurrencia')->>'estado'); select pg_sleep(2); commit;" \
  > "$TMP/3a.out" 2>&1 &
sleep 0.5
ed -c "begin; $APP select 'segunda=' || (fn_banco_clasificar('$M', '[{\"cuenta\": \"6130\"}]', 'c6-concurrencia')->>'estado'); commit;" \
  > "$TMP/3b.out" 2>&1
wait
revisa "la primera lo casó" "primera=casado" "$(grep '^primera=' "$TMP/3a.out")"
revisa "la segunda esperó y lo encontró casado (MX008)" "MX008" "$(grep -o 'MX008' "$TMP/3b.out" | head -n 1)"
revisa "un casado vivo y un asiento de ese movimiento" "1/1" \
  "$(ed -c "select count(*) from banco_casados where movimiento_id = '$M' and deshecho_el is null")/$(ed -c "select count(*) from asientos where origen_tabla = 'movimientos_banco' and origen_id = '$M'")"

echo "== 4. Dos «casar» a la vez (con líneas del libro que casan con los movimientos)"
ed -v ON_ERROR_STOP=1 -c "select count(fn_postear(jsonb_build_object('fecha', (date '2026-10-01' + (g % 28))::text,
                            'descripcion', 'c6-concurrencia: gasto ' || g,
                            'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6130', 'monto', ((10 + g) || '.' || lpad((g % 100)::text, 2, '0'))),
                                                        jsonb_build_object('cuenta', '1010', 'monto', '-' || ((10 + g) || '.' || lpad((g % 100)::text, 2, '0')))))))
                          from generate_series(1, 50) g where g <> 7" > /dev/null 2>&1
ed -c "begin; $APP select 'a=' || (fn_banco_casar_todo('1010', null)->>'casados'); commit;" > "$TMP/4a.out" 2>&1 &
ed -c "begin; $APP select 'b=' || (fn_banco_casar_todo(null, null)->>'casados'); commit;" > "$TMP/4b.out" 2>&1 &
wait
revisa "entre los dos casaron los 49 (en fila)" "49" \
  "$(( $(grep -o '^a=[0-9]*' "$TMP/4a.out" | cut -d= -f2) + $(grep -o '^b=[0-9]*' "$TMP/4b.out" | cut -d= -f2) ))"
revisa "ninguna línea del libro casada dos veces" "0" \
  "$(ed -c "select count(*) from (select asiento_id, orden from banco_casado_lineas where vigente group by 1, 2 having count(*) > 1) x")"
revisa "ningún movimiento con dos casados vivos" "0" \
  "$(ed -c "select count(*) from (select movimiento_id from banco_casados where deshecho_el is null group by 1 having count(*) > 1) x")"

echo "== 5. Importar y casar mientras cuatro teléfonos suben tickets (uno cada 0,25 s cada uno)"
rm -f "$TMP/fin"; : > "$TMP/telefono.log"
pids=""
for tel in 1 2 3 4; do
  (
    i=0
    while [ ! -f "$TMP/fin" ]; do
      i=$((i + 1)); t0=$(date +%s.%N); n=$((9000000 + tel * 100000 + i))
      r="$(ed -c "begin; $APP set constraints trg_puente_recibos_despues immediate;
            insert into recibos (id, proyecto_id, ruta, total, proveedor, estado, autor_id, creado, fecha, categoria, metodo_pago,
                                 ultimos4, num_recibo) overriding system value
            values (-$n, '$OBRA', 'recibos/telefono/$n.jpg', 12.34, 'Home Depot', 'leido', '$DUENO',
                    timestamptz '2026-10-15 12:00-04', date '2026-10-15', 'material', 'credito', '2013', 'TEL-$n');
            select 'asientos=' || count(*) from asientos where origen_tabla = 'recibos' and origen_id = '-$n'; rollback;" 2>&1 \
           | grep -v '^{"sub' | tr '\n' ' ')"
      t1=$(date +%s.%N)
      echo "$(python3 -c "print(round($t1 - $t0, 2))") s teléfono $tel subida $i → $r" >> "$TMP/telefono.log"
      sleep 0.25
    done
  ) &
  pids="$pids $!"
done
sleep 1
t0=$(date +%s.%N)
ed -c "begin; $APP select 'nuevas=' || (fn_banco_importar_ofx(conc.qfx('2100-2013', 1, 400), null, 'amex-grande.qfx')->>'filas_nuevas'); commit;" > "$TMP/5a.out" 2>&1
ed -c "begin; $APP select 'casados=' || (fn_banco_casar_todo(null, null)->>'casados'); commit;" > "$TMP/5b.out" 2>&1
ed -c "begin; $APP select 'casados=' || (fn_banco_casar_todo('2100-2013', null)->>'casados'); commit;" > "$TMP/5c.out" 2>&1
t1=$(date +%s.%N)
sleep 1
touch "$TMP/fin"; wait $pids
echo "     importar y casar dos veces: $(python3 -c "print(round($t1 - $t0, 1))") s · $(wc -l < "$TMP/telefono.log") subidas, la más lenta $(sort -rn "$TMP/telefono.log" | head -n 1 | cut -d' ' -f1) s"
revisa "el estado de cuenta entró entero" "nuevas=400" "$(grep '^nuevas=' "$TMP/5a.out")"
revisa "ningún error al importar ni al casar" "0" "$(cat "$TMP/5a.out" "$TMP/5b.out" "$TMP/5c.out" | grep -ciE 'error|40P01')"
revisa "ninguna subida cortada ni muerta (error, 40P01)" "0" "$(grep -ciE 'error|cancel|40P01' "$TMP/telefono.log")"
revisa "ninguna subida esperó 8 s o más" "0" "$(awk '$1 >= 8' "$TMP/telefono.log" | wc -l)"
revisa "cada subida con su asiento" "0" "$(grep -vc 'asientos=1' "$TMP/telefono.log")"

echo "== 6. Volver a pegar c6 con la bandeja leyendo"
ed -c "begin; $APP select 'bandeja=' || count(*) from v_banco_bandeja; select pg_sleep(4); commit;" > "$TMP/6a.out" 2>&1 &
sleep 0.5
( i=$(date +%s.%N); ed -1 -v ON_ERROR_STOP=1 -f "$DOCS/c6-banco.sql" > "$TMP/6b.out" 2>&1; rc=$?
  f=$(date +%s.%N); echo "$rc $(python3 -c "print('t' if $f - $i < 3 else 'f')")" > "$TMP/6b.rc" ) &
sleep 0.5
ed -c "begin; $APP select 'movimientos=' || count(*) from v_banco_movimientos where cuenta = '1010'; commit;" > "$TMP/6c.out" 2>&1
wait
read rc6 pronto < "$TMP/6b.rc"
revisa "el pegado se rindió pronto (55P03) o entró sin hacer esperar" "t" \
  "$( { [ "$rc6" -ne 0 ] && grep -q '55P03' "$TMP/6b.out" && [ "$pronto" = "t" ]; } || [ "$rc6" -eq 0 ] && echo t || echo f)"
revisa "nadie murió por un bloqueo mortal (40P01)" "0" "$(cat "$TMP/6a.out" "$TMP/6b.out" "$TMP/6c.out" | grep -c '40P01')"
revisa "las dos lecturas terminaron bien" "t:t" \
  "$(grep -q '^bandeja=' "$TMP/6a.out" && echo t || echo f):$(grep -q '^movimientos=' "$TMP/6c.out" && echo t || echo f)"
ed -1 -v ON_ERROR_STOP=1 -f "$DOCS/c6-banco.sql" > "$TMP/6d.out" 2>&1
revisa "sin nadie leyendo, el pegado entra (y su resumen, todo en true)" "0:0" "$?:$(grep -c '| f  |' "$TMP/6d.out")"

echo "== 7. (C-F43) El cargo con su gasto de Operaciones sin foto, y la foto de ese gasto, a la vez"
# La regla (fn_bandeja_sin_foto) es de la Bandeja nueva: c17, con lo que pide
su_psql -d "$BD" -f "$DIR/../seguridad/00-vault-shim.sql" > "$TMP/7-vault.out" 2>&1 \
  || { tail -n 5 "$TMP/7-vault.out"; echo "FALLÓ el simulacro de Vault" >&2; exit 2; }
for f in c7-plaid s1-mfa p1-stripe c8-contador c17-bandeja; do
  ed -1 -v ON_ERROR_STOP=1 -f "$DOCS/$f.sql" > "$TMP/7-$f.out" 2>&1 || { tail -n 8 "$TMP/7-$f.out"; echo "FALLÓ pegar $f.sql" >&2; exit 2; }
done
# Cinco gastos anotados SIN FOTO (como la app: el dueño), y sus cinco cargos de la tarjeta ····2013
ed -v ON_ERROR_STOP=1 -c "begin; $APP
  insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, num_recibo)
  overriding system value
  select -9700000 - g, '$OBRA', null, 9012 + g + (2 + g) / 100.0, 'Home Depot', 'c6-concurrencia: anotado sin foto', 'sin_foto', '$DUENO',
         timestamptz '2026-10-15 12:00-04', date '2026-10-15', 'material', 'credito', '2013', 'SF-' || g
    from generate_series(1, 5) g;
  commit;" > "$TMP/7-recibos.out" 2>&1 || { tail -n 5 "$TMP/7-recibos.out"; echo "FALLÓ anotar los gastos" >&2; exit 2; }
# (C-F50, 24-dic: el banco nombra a la tienda, que es la del gasto; un recibo ya casa solo —d), abajo— únicamente con un cargo que la nombra)
ed -c "begin; $APP select 'nuevas=' || (fn_banco_importar_ofx(replace(conc.qfx('2100-2013', 9003, 9007), '<NAME>CONC ', '<NAME>HOME DEPOT '), null, 'amex-sin-foto.qfx')->>'filas_nuevas'); commit;" > "$TMP/7-importar.out" 2>&1
ed -c "begin; $APP select 'casados=' || (fn_banco_casar_todo('2100-2013', null)->>'casados'); commit;" > "$TMP/7-casar.out" 2>&1
revisa "los cinco cargos entraron y los cinco gastos esperan su foto" "nuevas=5 5" \
  "$(grep '^nuevas=' "$TMP/7-importar.out") $(ed -c "select count(*) from puente_documentos where tabla = 'recibos' and documento_id in ('-9700001', '-9700002', '-9700003', '-9700004', '-9700005') and estado = 'pendiente' and codigo = 'sin_foto'")"
mov7() { ed -c "select id from movimientos_banco where id_externo = 'C$1' and cuenta = '2100-2013'"; }
# «cuántas veces está vivo ese gasto en el libro / cuántos asientos vivos propios tiene el recibo / qué dice c3 / cómo está el cargo»
como7() {  # como7 <recibo> <monto> <movimiento>
  ed -c "select (select count(*) from asiento_lineas l join asientos a on a.id = l.asiento_id
                  where l.cuenta = '5100' and l.monto = $2 and a.camino not in ('reverso', 'reverso_automatico')
                    and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
                || '/' || (select count(*) from asientos a
                            where a.origen_tabla = 'recibos' and a.origen_id = '$1' and a.camino not in ('reverso', 'reverso_automatico')
                              and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
                || '/' || (select d.estado || coalesce(':' || d.codigo, '') from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '$1')
                || '/' || (select m.estado || coalesce(':' || m.casado_clase, '') from movimientos_banco m where m.id = '$3')"
}
foto7() { echo "update recibos set ruta = 'recibos/conc/$1.jpg', estado = 'leido' where id = -$1; select 'foto=puesta';"; }
puerta7() { echo "select 'puerta=' || (fn_banco_clasificar('$1', '[{\"recibo\": -$2}]')->>'estado');"; }
# (en dos sentencias: la segunda lee el movimiento como quedó)
deshacer7() { echo "select count(*) from (select fn_banco_descasar('$1', 'c6-concurrencia: no era ese gasto')) x; select 'deshecho=' || m.estado from movimientos_banco m where m.id = '$1';"; }
tarda7() { python3 -c "print('t' if $2 - $1 > 1.0 else 'f')"; }

# a) la puerta, y la foto con esa transacción abierta
M="$(mov7 9003)"
ed -c "begin; $APP $(puerta7 "$M" 9700001) select pg_sleep(2); commit;" > "$TMP/7a1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(foto7 9700001) commit;" > "$TMP/7a2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "a) la puerta registró el cargo con su gasto" "puerta=casado" "$(grep '^puerta=' "$TMP/7a1.out")"
revisa "a) la foto esperó a la puerta, y entró" "t foto=puesta" "$(tarda7 "$i" "$f") $(grep '^foto=' "$TMP/7a2.out")"
revisa "a) el gasto, UNA vez: el asiento del banco; el recibo, sin asiento propio, enlazado" "1/0/no_aplica:en_banco/casado:clasificado" "$(como7 -9700001 9013.03 "$M")"

# b) la foto, y la puerta con esa transacción abierta
M="$(mov7 9004)"
ed -c "begin; $APP $(foto7 9700002) select pg_sleep(2); commit;" > "$TMP/7b1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(puerta7 "$M" 9700002) commit;" > "$TMP/7b2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "b) la foto entró" "foto=puesta" "$(grep '^foto=' "$TMP/7b1.out")"
revisa "b) la puerta esperó a la foto, y se negó (MX008)" "t MX008" "$(tarda7 "$i" "$f") $(grep -o 'MX008' "$TMP/7b2.out" | head -n 1)"
revisa "b) el gasto, UNA vez: el del recibo, por su puente; el cargo sigue pendiente" "1/1/contabilizado/pendiente" "$(como7 -9700002 9014.04 "$M")"

# c) deshacer, y la foto con esa transacción abierta
M="$(mov7 9005)"
ed -c "begin; $APP $(puerta7 "$M" 9700003) commit;" > "$TMP/7c0.out" 2>&1
ed -c "begin; $APP $(deshacer7 "$M") select pg_sleep(2); commit;" > "$TMP/7c1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(foto7 9700003) commit;" > "$TMP/7c2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "c) registrado, y deshecho: el cargo vuelve a pendiente" "puerta=casado deshecho=pendiente" "$(grep '^puerta=' "$TMP/7c0.out") $(grep '^deshecho=' "$TMP/7c1.out")"
revisa "c) la foto esperó a que se deshiciera, y entró" "t foto=puesta" "$(tarda7 "$i" "$f") $(grep '^foto=' "$TMP/7c2.out")"
revisa "c) el gasto, UNA vez: el del recibo, por su puente" "1/1/contabilizado/pendiente" "$(como7 -9700003 9015.05 "$M")"

# d) la foto, y deshacer con esa transacción abierta
M="$(mov7 9006)"
ed -c "begin; $APP $(puerta7 "$M" 9700004) commit;" > "$TMP/7d0.out" 2>&1
ed -c "begin; $APP $(foto7 9700004) select pg_sleep(2); commit;" > "$TMP/7d1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(deshacer7 "$M") commit;" > "$TMP/7d2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "d) registrado, y la foto entró sin otro asiento" "puerta=casado foto=puesta" "$(grep '^puerta=' "$TMP/7d0.out") $(grep '^foto=' "$TMP/7d1.out")"
revisa "d) deshacer esperó a la foto, y deshizo" "t 1" "$(tarda7 "$i" "$f") $(grep -c '^deshecho=' "$TMP/7d2.out")"
revisa "d) el gasto, UNA vez: el del recibo, por su puente, y el cargo casado con él" "1/1/contabilizado/casado:recibo" "$(como7 -9700004 9016.06 "$M")"

# e) (23-dic, revisión) la foto, y el «Así es» de la Bandeja (fn_bandeja_hacer) con esa transacción abierta
M="$(mov7 9007)"
hacer7() { echo "select 'hacer=' || coalesce(r->>'hecho', '?') || '/' || coalesce(r->>'cambio', 'sin cambio') || '/' || coalesce(r->>'por_que', '') from (select fn_bandeja_hacer('$1', 'gasto', '{\"recibo\": -$2}', '{\"fuente\": \"recomendacion\"}') as r) x;"; }
ed -c "begin; $APP $(foto7 9700005) select pg_sleep(2); commit;" > "$TMP/7e1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(hacer7 "$M" 9700005) commit;" > "$TMP/7e2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "e) la foto entró" "foto=puesta" "$(grep '^foto=' "$TMP/7e1.out")"
revisa "e) el «Así es» de la Bandeja esperó a la foto, no registró nada y lo dijo con «cambio»" "t hacer=false/true" \
  "$(tarda7 "$i" "$f") $(grep -o '^hacer=[a-z?]*/[a-z ]*' "$TMP/7e2.out")"
revisa "e) …en llano: el gasto por su día y su obra, sin su número interno ni «míralo en su tarjeta de la Bandeja»" "t" \
  "$(grep '^hacer=' "$TMP/7e2.out" | python3 -c "
import re, sys
s = sys.stdin.read()
ok = re.search(r'El gasto que anotaste en Operaciones \(el del 15 oct, obra [^)]+\) cambió, o ya no cuadra con este cargo\. No registré nada\.', s)
print('t' if ok and '9700005' not in s and 'tarjeta de la Bandeja' not in s else 'f')")"
revisa "e) el gasto, UNA vez: el del recibo, por su puente; el cargo sigue pendiente" "1/1/contabilizado/pendiente" "$(como7 -9700005 9017.07 "$M")"

revisa "7) nadie murió por un bloqueo mortal ni por otro error (solo el MX008 de b)" "0:1" \
  "$(cat "$TMP"/7[abcde][0-9].out | grep -c '40P01'):$(cat "$TMP"/7[abcde][0-9].out | grep -c 'ERROR')"
revisa "7) los cuadres de la Bandeja (20 y 25), en verde" "2" \
  "$(ed -c "begin; $APP select count(*) from fn_bandeja_control() k where k.orden in (20, 25) and k.ok; commit;" 2>&1 | tail -n 1)"

echo "== 8. (C-F44) El gasto de Operaciones sin foto y su cargo YA REGISTRADO: unirlos, a la vez"
# Siete cargos de la tarjeta ····2013 (los dos primeros, iguales), REGISTRADOS A MANO a la cuenta y la obra que dirá su gasto…
cat > "$TMP/8-montar.sql" <<'SQL'
create or replace function conc.qfx8() returns text language sql immutable as $f$
  select concat_ws(E'\r\n', 'OFXHEADER:100', 'DATA:OFXSGML', 'VERSION:102', '', '<OFX>',
    '<CREDITCARDMSGSRSV1><CCSTMTTRNRS><CCSTMTRS><CURDEF>USD<CCACCTFROM><ACCTID>372700000002013</CCACCTFROM>',
    '<BANKTRANLIST><DTSTART>20261001<DTEND>20261031',
    (select string_agg(format('<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20261016<TRNAMT>-%s<FITID>C98%s<NAME>CONC UNIR %s</STMTTRN>',
                              case when g <= 2 then '8801.08' else (8800 + g) || '.0' || g end, lpad(g::text, 2, '0'), g), E'\r\n' order by g)
       from generate_series(1, 7) g),
    '</BANKTRANLIST>', '</CCSTMTRS></CCSTMTTRNRS></CREDITCARDMSGSRSV1>', '</OFX>')
$f$;
grant execute on function conc.qfx8() to authenticated;
SQL
ed -v ON_ERROR_STOP=1 -f "$TMP/8-montar.sql" > "$TMP/8-montar.out" 2>&1 || { tail -n 5 "$TMP/8-montar.out"; echo "FALLÓ montar la escena 8" >&2; exit 2; }
ed -c "begin; $APP select 'nuevas=' || (fn_banco_importar_ofx(conc.qfx8(), null, 'amex-unir.qfx')->>'filas_nuevas'); commit;" > "$TMP/8-importar.out" 2>&1
ed -c "begin; $APP select 'casados=' || (fn_banco_casar_todo('2100-2013', null)->>'casados'); commit;" > "$TMP/8-casar.out" 2>&1
mov8() { ed -c "select id from movimientos_banco where id_externo = 'C98$1' and cuenta = '2100-2013'"; }
for g in 01 02 03 04 05 06 07; do
  ed -c "begin; $APP select 'a_mano=' || (fn_banco_clasificar('$(mov8 $g)', '[{\"cuenta\": \"5100\", \"proyecto_id\": \"$OBRA\"}]', 'c6-concurrencia: registrado a mano antes de anotarse el gasto')->>'estado'); commit;" >> "$TMP/8-a-mano.out" 2>&1
done
# …y DESPUÉS sus gastos, anotados sin foto (como la app: el dueño): el -9800001 vale para los dos primeros cargos
ed -v ON_ERROR_STOP=1 -c "begin; $APP
  insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, num_recibo)
  overriding system value
  select -9800000 - g, '$OBRA', null, case when g = 1 then 8801.08 else 8801 + g + (1 + g) / 100.0 end, 'Home Depot', 'c6-concurrencia: anotado sin foto, con su cargo ya registrado',
         'sin_foto', '$DUENO', timestamptz '2026-10-15 12:00-04', date '2026-10-15', 'material', 'credito', '2013', 'UN-' || g
    from generate_series(1, 6) g;
  commit;" > "$TMP/8-recibos.out" 2>&1 || { tail -n 5 "$TMP/8-recibos.out"; echo "FALLÓ anotar los gastos de la escena 8" >&2; exit 2; }
revisa "los siete cargos entraron y se registraron a mano; los seis gastos esperan su foto" "nuevas=7 7 6" \
  "$(grep '^nuevas=' "$TMP/8-importar.out") $(grep -c '^a_mano=casado' "$TMP/8-a-mano.out") $(ed -c "select count(*) from puente_documentos where tabla = 'recibos' and documento_id::bigint between -9800006 and -9800001 and estado = 'pendiente' and codigo = 'sin_foto'")"
N8="$(ed -c "select count(*) from asientos")"
ROJOS8="$(ed -c "select coalesce(string_agg(control, '; ' order by control), 'ninguno') from fn_puentes_verificar() where not ok")"
une8() { echo "select 'une=' || coalesce(r->'unido'->>'ya', '?') from (select fn_banco_casar_con('$1', '{\"recibo\": -$2, \"une\": \"$3\"}', null) as r) x;"; }
# «enlaces del gasto que VALEN (la fila sin soltar, con su asiento vivo) / veces que ese monto está vivo en el libro / asientos vivos
# propios del recibo / qué dice c3 / cómo está el cargo»
vale8="u.origen <> 'no' and u.suelto_el is null and not exists (select 1 from asientos z where z.reversa_a = u.asiento_id and z.camino = 'reverso')"
como8() {  # como8 <recibo> <monto> <movimiento>
  echo "$(ed -c "select count(*) from puente_en_banco u where u.recibo_id = $1 and $vale8")/$(como7 "$1" "$2" "$3")"
}

# a) el mismo gasto, a dos cargos iguales ya registrados
M1="$(mov8 01)"; M2="$(mov8 02)"
ed -c "begin; $APP $(une8 "$M1" 9800001 toque) select pg_sleep(2); commit;" > "$TMP/8a1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(une8 "$M2" 9800001 toque) commit;" > "$TMP/8a2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "a) la primera sesión unió el gasto a su cargo" "une=false" "$(grep '^une=' "$TMP/8a1.out")"
revisa "a) la segunda esperó, encontró el gasto ya unido al otro cargo y se negó (MX008)" "t MX008 0" \
  "$(tarda7 "$i" "$f") $(grep -o 'MX008' "$TMP/8a2.out" | head -n 1) $(grep -c '^une=' "$TMP/8a2.out")"
revisa "a) UN enlace vivo (con el primer cargo); el gasto, sin asiento propio; los dos cargos siguen registrados (cada uno, su asiento)" \
  "1/2/0/no_aplica:en_banco/casado:clasificado $M1 casado" \
  "$(como8 -9800001 8801.08 "$M1") $(ed -c "select string_agg(distinct u.movimiento_id::text, ',') from puente_en_banco u where u.recibo_id = -9800001 and $vale8") $(ed -c "select estado from movimientos_banco where id = '$M2'")"

# b) el mismo par, dos veces a la vez (la rutina y la pantalla)
M="$(mov8 03)"
ed -c "begin; $APP $(une8 "$M" 9800002 solo) select pg_sleep(2); commit;" > "$TMP/8b1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(une8 "$M" 9800002 toque) commit;" > "$TMP/8b2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "b) la rutina los unió; la pantalla esperó y contesta «ya estaba»" "une=false t une=true" "$(grep '^une=' "$TMP/8b1.out") $(tarda7 "$i" "$f") $(grep '^une=' "$TMP/8b2.out")"
revisa "b) UN enlace vivo; el gasto, UNA vez en el libro (el registro del cargo)" "1/1/0/no_aplica:en_banco/casado:clasificado" "$(como8 -9800002 8803.03 "$M")"

# c) unir, y la foto con esa transacción abierta
M="$(mov8 04)"
ed -c "begin; $APP $(une8 "$M" 9800003 toque) select pg_sleep(2); commit;" > "$TMP/8c1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(foto7 9800003) commit;" > "$TMP/8c2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "c) unido; la foto esperó, y entró" "une=false t foto=puesta" "$(grep '^une=' "$TMP/8c1.out") $(tarda7 "$i" "$f") $(grep '^foto=' "$TMP/8c2.out")"
revisa "c) el gasto, UNA vez: el registro del cargo; con su foto, el recibo NO entra otra vez por su puente" "1/1/0/no_aplica:en_banco/casado:clasificado" "$(como8 -9800003 8804.04 "$M")"

# d) la foto, y unir con esa transacción abierta
M="$(mov8 05)"
ed -c "begin; $APP $(foto7 9800004) select pg_sleep(2); commit;" > "$TMP/8d1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(une8 "$M" 9800004 toque) commit;" > "$TMP/8d2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "d) la foto entró (nada los había unido: el recibo entra por su puente)" "foto=puesta" "$(grep '^foto=' "$TMP/8d1.out")"
revisa "d) unir esperó a la foto, y se negó (MX008): el gasto ya tiene su asiento" "t MX008 0" "$(tarda7 "$i" "$f") $(grep -o 'MX008' "$TMP/8d2.out" | head -n 1) $(grep -c '^une=' "$TMP/8d2.out")"
revisa "d) ningún enlace sobre un gasto que ya entró al libro: quedó dos veces (la foto llegó antes de unirlos)…" "0/2/1/contabilizado/casado:clasificado" "$(como8 -9800004 8805.05 "$M")"
revisa "d) …y el banco se lo dice a su dueño, como siempre: el cuadre «ningún ticket después de clasificar», en rojo con ese cargo" "1" \
  "$(ed -c "select count(*) from fn_banco_verificar() v where not v.ok and v.control like '%ningún ticket después de clasificar' and v.detalle::text like '%' || '$M' || '%'")"
# («Llegó su recibo», lo de siempre: el dueño lo cambia por su recibo, y el registro a mano queda anulado)
ed -c "begin; $APP select 'llego=' || (r->>'clase') || '/' || (r->>'deshecho') from (select fn_banco_casar_con('$M', '{\"recibo\": -9800004}', null) as r) x; commit;" > "$TMP/8d3.out" 2>&1
revisa "d) …con «Llegó su recibo» queda UNA vez: el del recibo, y el cargo casado con él" "llego=recibo/clasificado 0/1/1/contabilizado/casado:recibo" "$(grep '^llego=' "$TMP/8d3.out") $(como8 -9800004 8805.05 "$M")"

# e) unir, y deshacer en Banco el registro del cargo con esa transacción abierta
M="$(mov8 06)"
ed -c "begin; $APP $(une8 "$M" 9800005 toque) select pg_sleep(2); commit;" > "$TMP/8e1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(deshacer7 "$M") commit;" > "$TMP/8e2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "e) unido; deshacer esperó, y deshizo" "une=false t deshecho=pendiente" "$(grep '^une=' "$TMP/8e1.out") $(tarda7 "$i" "$f") $(grep '^deshecho=' "$TMP/8e2.out")"
revisa "e) el gasto no queda unido a un asiento anulado (su fila ya no vale): vuelve a esperar su foto, y no está en el libro" "0/0/0/pendiente:sin_foto/pendiente" "$(como8 -9800005 8806.06 "$M")"

revisa "8) nadie murió por un bloqueo mortal ni por otro error (solo los MX008 de a y d)" "0:2" \
  "$(cat "$TMP"/8[abcde][0-9].out | grep -c '40P01'):$(cat "$TMP"/8[abcde][0-9].out | grep -c 'ERROR')"
revisa "8) el libro solo creció en lo que debía: el asiento del recibo de d), el reverso de su registro a mano y el reverso de e)" "3" "$(( $(ed -c "select count(*) from asientos") - N8 ))"
revisa "8) los puentes (c3): el cuadre de los enlaces en verde, y nada nuevo en rojo" "t $ROJOS8" \
  "$(ed -c "select ok from fn_puentes_verificar() where control = 'enlaces'") $(ed -c "select coalesce(string_agg(control, '; ' order by control), 'ninguno') from fn_puentes_verificar() where not ok")"
revisa "8) los cuadres de la Bandeja (20, 25 y 26), en verde" "3" \
  "$(ed -c "begin; $APP select count(*) from fn_bandeja_control() k where k.orden in (20, 25, 26) and k.ok; commit;" 2>&1 | tail -n 1)"

echo "== 9. (C-F47) El cargo que es la suma de dos gastos, y la foto de uno de ellos, a la vez"
# Cuatro cargos de la tarjeta ····2013. Los dos gastos de cada uno (la misma factura, dos obras) se anotan justo antes de su caso
OBRA2="$(ed -c "select id from proyectos where id <> '$OBRA' and nullif(btrim(tipo), '') is not null order by id limit 1")"
cat > "$TMP/9-montar.sql" <<'SQL'
create or replace function conc.qfx9() returns text language sql immutable as $f$
  select concat_ws(E'\r\n', 'OFXHEADER:100', 'DATA:OFXSGML', 'VERSION:102', '', '<OFX>',
    '<CREDITCARDMSGSRSV1><CCSTMTTRNRS><CCSTMTRS><CURDEF>USD<CCACCTFROM><ACCTID>372700000002013</CCACCTFROM>',
    '<BANKTRANLIST><DTSTART>20261001<DTEND>20261031',
    (select string_agg(format('<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20261016<TRNAMT>-%s<FITID>C99%s<NAME>ZZTIENDA ALFA 0042 OCALA FL</STMTTRN>',
                              10200.35 + (g - 1) * 2.01, lpad(g::text, 2, '0')), E'\r\n' order by g)
       from generate_series(1, 4) g),
    '</BANKTRANLIST>', '</CCSTMTRS></CCSTMTTRNRS></CREDITCARDMSGSRSV1>', '</OFX>')
$f$;
grant execute on function conc.qfx9() to authenticated;
SQL
ed -v ON_ERROR_STOP=1 -f "$TMP/9-montar.sql" > "$TMP/9-montar.out" 2>&1 || { tail -n 5 "$TMP/9-montar.out"; echo "FALLÓ montar la escena 9" >&2; exit 2; }
ed -c "begin; $APP select 'nuevas=' || (fn_banco_importar_ofx(conc.qfx9(), null, 'amex-suma.qfx')->>'filas_nuevas'); commit;" > "$TMP/9-importar.out" 2>&1
ed -c "begin; $APP select 'casados=' || (fn_banco_casar_todo('2100-2013', null)->>'casados'); commit;" > "$TMP/9-casar.out" 2>&1
mov9() { ed -c "select id from movimientos_banco where id_externo = 'C990$1' and cuenta = '2100-2013'"; }
gastos9() {  # gastos9 <n>: los dos gastos del cargo n (el -981n01 y el -981n02), anotados sin foto (como la app: el dueño)
  ed -v ON_ERROR_STOP=1 -c "begin; $APP
    insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, num_recibo)
    overriding system value
    values (-981${1}01, '$OBRA', null, 5120.10 + $1 - 1, 'Zztienda Alfa', 'c6-concurrencia: anotado sin foto', 'sin_foto', '$DUENO',
            timestamptz '2026-10-15 12:00-04', date '2026-10-15', 'material', 'credito', '2013', 'SUMA-$1'),
           (-981${1}02, '$OBRA2', null, 5080.25 + ($1 - 1) * 1.01, 'Zztienda Alfa', 'c6-concurrencia: anotado sin foto', 'sin_foto', '$DUENO',
            timestamptz '2026-10-15 12:00-04', date '2026-10-15', 'material', 'credito', '2013', 'SUMA-$1');
    commit;" > "$TMP/9-gastos-$1.out" 2>&1 || { tail -n 5 "$TMP/9-gastos-$1.out"; echo "FALLÓ anotar los gastos de la escena 9" >&2; exit 2; }
}
toque9() { echo "select 'toque=' || coalesce(r->>'hecho', '?') || '/' || coalesce(r->>'cambio', '-') from (select fn_bandeja_hacer('$1', 'gasto', '{\"recibo\": -981${2}01, \"recibos\": [-981${2}01, -981${2}02]}', '{\"fuente\": \"recomendacion\"}') as r) x;"; }
mano9() { echo "select 'a_mano=' || (fn_banco_clasificar('$1', '[{\"cuenta\": \"5100\", \"proyecto_id\": \"$OBRA\"}]', 'c6-concurrencia: a mano, sin sus gastos')->>'estado');"; }
son9() { echo "select 'son=' || (r->>'clase') from (select fn_banco_casar_con('$1', '{\"lineas\": [{\"recibo\": -981${2}01}, {\"recibo\": -981${2}02}]}', 'c6-concurrencia: son esos gastos') as r) x;"; }
# «el gasto vivo en el libro, del cargo y de sus dos gastos juntos / qué dice c3 de cada gasto / cómo está el cargo»
como9() {  # como9 <n> <movimiento>
  ed -c "select (select coalesce(sum(l.monto), 0) from asiento_lineas l join asientos a on a.id = l.asiento_id
                  where l.cuenta = '5100' and a.camino not in ('reverso', 'reverso_automatico')
                    and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino in ('reverso', 'reverso_automatico'))
                    and (a.origen_tabla = 'movimientos_banco' and a.origen_id = '$2' or a.origen_tabla = 'recibos' and a.origen_id in ('-981${1}01', '-981${1}02')))
                || '/' || (select string_agg(d.estado || coalesce(':' || d.codigo, ''), ',' order by d.documento_id::bigint desc)
                             from puente_documentos d where d.tabla = 'recibos' and d.documento_id in ('-981${1}01', '-981${1}02'))
                || '/' || (select m.estado || coalesce(':' || m.casado_clase, '') from movimientos_banco m where m.id = '$2')"
}
# los dos cuadres de la Bandeja que miran esto: 27 (ningún cargo registrado a mano está además en sus gastos sueltos) y 67 (ningún gasto espera por la suma)
cuadres9() {
  ed -c "begin; $APP select 'k=' || string_agg(k.orden || ':' || k.ok, ',' order by k.orden) from fn_bandeja_control() k where k.orden in (27, 67); commit;" 2>&1 \
    | grep -E '^k=|ERROR' | head -n 1
}
revisa "los cuatro cargos entraron y esperan" "nuevas=4 4" \
  "$(grep '^nuevas=' "$TMP/9-importar.out") $(ed -c "select count(*) from movimientos_banco where id_externo like 'C990_' and cuenta = '2100-2013' and estado = 'pendiente'")"
N9="$(ed -c "select count(*) from asientos")"

# a) «Así es» (el cargo con sus dos gastos), y la foto de uno con esa transacción abierta
gastos9 1; M="$(mov9 1)"
ed -c "begin; $APP $(toque9 "$M" 1) select pg_sleep(2); commit;" > "$TMP/9a1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(foto7 981102) commit;" > "$TMP/9a2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "a) el toque registró el cargo con sus dos gastos; la foto esperó, y entró" "toque=true/- t foto=puesta" \
  "$(grep '^toque=' "$TMP/9a1.out") $(tarda7 "$i" "$f") $(grep '^foto=' "$TMP/9a2.out")"
revisa "a) el dinero, UNA vez; los dos gastos, enlazados: el de la foto NO entra otra vez por su puente" \
  "10200.35/no_aplica:en_banco,no_aplica:en_banco/casado:clasificado k=27:true,67:true" "$(como9 1 "$M") $(cuadres9)"

# b) la foto de uno (entra por su puente), y el «Así es» con esa transacción abierta
gastos9 2; M="$(mov9 2)"
ed -c "begin; $APP $(foto7 981202) select pg_sleep(2); commit;" > "$TMP/9b1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(toque9 "$M" 2) commit;" > "$TMP/9b2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "b) la foto entró; el toque la esperó, y registró el cargo con los dos" "foto=puesta t toque=true/-" \
  "$(grep '^foto=' "$TMP/9b1.out") $(tarda7 "$i" "$f") $(grep '^toque=' "$TMP/9b2.out")"
revisa "b) el dinero, UNA vez, aunque uno ya hubiera entrado con su foto" "10202.36 casado:clasificado k=27:true,67:true" \
  "$(como9 2 "$M" | awk -F/ '{print $1 " " $3}') $(cuadres9)"

# c) el cargo registrado A MANO, sin sus gastos, y la foto de uno con esa transacción abierta
gastos9 3; M="$(mov9 3)"
ed -c "begin; $APP $(mano9 "$M") select pg_sleep(2); commit;" > "$TMP/9c1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(foto7 981302) commit;" > "$TMP/9c2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "c) registrado a mano; la foto esperó, y entró" "a_mano=casado t foto=puesta" \
  "$(grep '^a_mano=' "$TMP/9c1.out") $(tarda7 "$i" "$f") $(grep '^foto=' "$TMP/9c2.out")"
revisa "c) el dinero, UNA vez: ese recibo espera (con el otro suma el cargo) y la Bandeja lo avisa" \
  "10204.37/pendiente:sin_foto,pendiente:en_suma/casado:clasificado k=27:true,67:false" "$(como9 3 "$M") $(cuadres9)"
ed -c "begin; $APP $(foto7 981301) $(son9 "$M" 3) commit;" > "$TMP/9c3.out" 2>&1
revisa "c) …llega la otra foto y el dueño dice «Sí, son esos gastos»: entran los dos, UNA vez, y el cargo casa con ellos" \
  "son=recibo 10204.37/contabilizado,contabilizado/casado:recibo k=27:true,67:true" "$(grep '^son=' "$TMP/9c3.out") $(como9 3 "$M") $(cuadres9)"

# d) la foto de uno (entra por su puente: todavía no había nada con qué sumarla), y registrar a mano con esa transacción abierta
gastos9 4; M="$(mov9 4)"
ed -c "begin; $APP $(foto7 981402) select pg_sleep(2); commit;" > "$TMP/9d1.out" 2>&1 &
sleep 0.5
i=$(date +%s.%N); ed -c "begin; $APP $(mano9 "$M") commit;" > "$TMP/9d2.out" 2>&1; f=$(date +%s.%N)
wait
revisa "d) la foto entró; el registro a mano la esperó, y entró (el dueño dio su motivo)" "foto=puesta t a_mano=casado" \
  "$(grep '^foto=' "$TMP/9d1.out") $(tarda7 "$i" "$f") $(grep '^a_mano=' "$TMP/9d2.out")"
revisa "d) ese gasto quedó dos veces (15289.66 = 10206.38 + 5083.28)… y la Bandeja lo dice: el cuadre 27, en rojo" \
  "15289.66/pendiente:sin_foto,contabilizado/casado:clasificado k=27:false,67:true" "$(como9 4 "$M") $(cuadres9)"
ed -c "begin; $APP $(foto7 981401) $(son9 "$M" 4) commit;" > "$TMP/9d3.out" 2>&1
revisa "d) …con la otra foto y «Sí, son esos gastos» queda UNA vez, y el cuadre, en verde" \
  "son=recibo 10206.38/contabilizado,contabilizado/casado:recibo k=27:true,67:true" "$(grep '^son=' "$TMP/9d3.out") $(como9 4 "$M") $(cuadres9)"

revisa "9) nadie murió por un bloqueo mortal, ni por ningún otro error" "0:0" \
  "$(cat "$TMP"/9[abcd][0-9].out | grep -c '40P01'):$(cat "$TMP"/9[abcd][0-9].out | grep -c 'ERROR')"
revisa "9) el libro solo creció en lo que debía: a) 1; b) 2; c) y d), cada uno, su registro a mano, su reverso y los dos recibos" "11" \
  "$(( $(ed -c "select count(*) from asientos") - N9 ))"
revisa "9) los puentes (c3): el cuadre de los enlaces en verde, y nada nuevo en rojo" "t $ROJOS8" \
  "$(ed -c "select ok from fn_puentes_verificar() where control = 'enlaces'") $(ed -c "select coalesce(string_agg(control, '; ' order by control), 'ninguno') from fn_puentes_verificar() where not ok")"

revisa "fn_banco_verificar: nada en rojo" "ninguno" "$(ed -c "select coalesce(string_agg(control, ', '), 'ninguno') from fn_banco_verificar() where not ok")"
revisa "el libro sigue sano (fn_verificar_cadena)" "ninguno" "$(ed -c "select coalesce(string_agg(control, ', '), 'ninguno') from fn_verificar_cadena() where not ok")"

[ $malos -eq 0 ] && echo "CONCURRENCIA c6 ok" || echo "CONCURRENCIA c6 FALLA"
exit $malos
