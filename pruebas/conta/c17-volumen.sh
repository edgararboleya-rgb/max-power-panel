#!/usr/bin/env bash
# =====================================================================
# c17-volumen.sh — lo que c17-pruebas.sql no puede ver con los pocos
# movimientos de una prueba: que la Bandeja nueva CONTESTA con la Bandeja
# LLENA, como la de Edgar el día que la estrene (unos 380 pendientes de
# unos 110 comercios) y con más del doble (unos 1,000), sin que ninguna
# llamada se acerque al corte de la API.
# (21-nov-2026, tercera vuelta de c17: la segunda revisión midió que leer
# la Bandeja tardaba 1.7 s en el banco con 377 pendientes —el doble del
# tope de la casa— y que los relojes de leer, decidir un grupo, deshacer
# una tanda y la rutina eran iguales o mayores que el corte de 8 s.)
#
#   ./c17-volumen.sh <plantilla> [nombre_bd]   (por defecto c17_volumen)
#
# <plantilla>: una base del banco con la cadena ya pegada (c1 … c16; la de
# la casa, g16a con las capas del árbol encima). Se CLONA (la plantilla no
# se toca) y a la copia se le pega c8-contador.sql (5-dic) y c17-bandeja.sql, la semilla de la fase
# 19 (f19-semilla.sql: una Bandeja con treinta movimientos) y, encima, EL
# VOLUMEN: cargos de 27 comercios corrientes (uno con 34 cargos, otro con
# 22…), 80 comercios de un solo cargo, Zelle a personas, depósitos de
# clientes, de un procesador de tarjetas, cheques y cajero. Primero hasta
# unos 400 pendientes; después, hasta unos 1,000.
#
# COMO EN PRODUCCIÓN. La instancia de Supabase va unas diez veces más
# despacio que este banco y la API corta cada llamada a los 8 s. A la
# velocidad del banco eso es 0,8 s por llamada, y los relojes de c17 a la
# décima parte: el de leer (2.5 s) en 250 ms y los de decidir un grupo,
# deshacer una tanda y la rutina (3 s) en 300 ms. Cada cosa se pide como el
# dueño por la API (su rol, los ajustes de ese rol, el corte de 8 s), y
# como la pide la pantalla: otra vez lo que «falta» o «sigue».
#
# LO QUE COMPRUEBA, con 400 y con 1,000 pendientes:
#   1. LEER POR PARTES: la primera llamada (el reloj de producción) trae
#      TODAS las tarjetas (las que no dio tiempo, «pensando») y lo que
#      falta; se pide con {ids} hasta que no falte nada. Cada llamada, no
#      más de 0,8 s; cada tarjeta se recomienda UNA vez; con 400, en seis
#      llamadas o menos (con 1,000, en catorce). EL NÚMERO DE LLAMADAS
#      DEPENDE DE LA CARGA DE LA MÁQUINA (sexta vuelta, 6b): cada llamada
#      recomienda lo que le cabe en su reloj (250 ms aquí), así que con la
#      máquina ocupada caben menos tarjetas por llamada y hacen falta más
#      llamadas. Con el mismo código, en este banco, 1,000 pendientes
#      pidieron 8, 9, 11 y 13 llamadas según la corrida (y 400, 4): con el
#      margen de antes (4 y 10) el «TODO BIEN» dependía de la corrida. Lo
#      que se exige de verdad es lo de arriba (ninguna llamada pasa de
#      0,8 s, cada tarjeta una vez y nada queda por pedir); el número de
#      llamadas va con margen (6 y 14) y solo caza un retroceso grande. El
#      tiempo entre todas las llamadas se informa.
#   2. LEER CON EL RELOJ DE FÁBRICA (como lo llama la pantalla): se informa
#      lo que tarda y cuánto recomienda; nunca más de 4 s en el banco.
#   3. DECIDIR EL GRUPO MÁS GRANDE («es mío» para todos sus cargos) con su
#      reloj de producción: cada llamada no más de 0,8 s, «sigue» hasta
#      terminar, todo en UNA tanda; y DESHACER esa tanda igual.
#   4. LA RUTINA QUE REGISTRA SOLA con una regla «que entre solo» en el
#      comercio de gasolina con más cargos: los que ya esperaban cuando se
#      puso la regla NO entran solos (cuarta vuelta); los 25 que llegan
#      después, sí: cada llamada no más de 0,8 s hasta que dice «completo».
#      (14-dic, C-F31) Y «APLICAR A LOS QUE ESPERAN» en esa regla: los que
#      ya esperaban entran con el toque de Edgar, llamada a llamada con su
#      tanda y desde donde se quedó; cada uno contestado (registrado, o
#      dicho por qué no), en una sola tanda, y ninguna llamada de más de
#      0,8 s.
#   5. EL CONTROL de la capa: no más de 0,8 s y ningún cuadre en rojo.
# Lo de 3 y 4 se deshace (cada medición va en una transacción que no se
# confirma): la Bandeja sigue llena para la medición siguiente.
#   (14-dic, C-F29, segunda revisión) Y LA BANDEJA DE UN CIERRE: sobre la
#   de 1,000, la cuadrilla en UNA sola obra cada día del mes (menos el
#   domingo), uno de cada tres cargos de las tiendas y de la gasolina ya
#   registrado (por la Bandeja, y por el camino de antes), y la propuesta de
#   la IA de antes con una cuenta de obra en lo que no la lleva (gasolina,
#   peajes, el seguro, las plataformas, las compras a plazos, el teléfono).
#   Así cada compra de una tienda mira si puede llevar la obra de ese día.
#   La revisión del 14-dic midió que mirarlo en cada tarjeta llevaba la
#   primera lectura al doble (la que recomienda entero el grupo más grande)
#   y por encima del tope. Se exige lo mismo que en 1 (ninguna llamada de
#   leer pasa de 0,8 s, cada tarjeta una vez, nada queda por pedir) y que
#   las tiendas sigan con su obra de ese día (nueve de cada diez o más: una
#   compra que se repite al centavo cada mes se queda) y lo de la IA de
#   antes que no lleva obra, ninguna (APPLE.COM/BILL, que no se reconoce
#   por el nombre ni aquí se repite por el mismo monto, se informa aparte:
#   ninguna regla lo distingue de un proveedor nuevo).
#   6. Al final, c17-pruebas.sql ENTERO sobre esa Bandeja de 1,000: nada en
#      rojo (las pruebas valen en una base en uso).
#   (23-dic, cierre de C-F43) CON GASTOS DE OPERACIONES SIN FOTO. La regla
#   del gasto sin foto (c17, fn_bandeja_sin_foto) se calculaba entera —todos
#   los cargos contra todos los gastos— en cada tarjeta. Esta semilla no
#   traía ninguno, y con ninguno la regla sale por lo barato: el «TODO BIEN»
#   no lo veía (la segunda revisión midió, con 30 gastos así, la primera
#   lectura por encima del tope y la Bandeja entera cuatro veces más lenta).
#   Ahora, después de la primera carga, entran 31 gastos anotados sin foto
#   (inventados: «ZZ …», montos de 2,500 a 3,200 que el volumen no usa) y 25
#   cargos para ellos: seis que cuadran solos, nueve que cuadran y se
#   preguntan (dos gastos, dos cargos, fechado después, sin respaldo, la
#   regla sin confirmar, un Zelle, otro recibo esperando, otro cargo ya
#   registrado a mano), nueve a los que un gasto se les parece y no se une
#   (otro total, otra tarjeta, en efectivo, sin obra, sin cuenta, anulado,
#   una parte) y seis gastos sueltos repartidos por el mes. Todo lo de
#   arriba se mide CON ellos (los mismos topes), y además:
#     · las tarjetas de esos cargos salen con lo suyo en la lectura;
#     · la regla calculada una vez para todos (lo que la lectura enseña)
#       dice, cargo a cargo, lo mismo que mirada de uno en uno (lo que se
#       registra);
#     · la rutina registra sola los que cuadran solos (aparte de los 25 de
#       la regla del comercio de gasolina).
#   (23-dic, revisión de la entrega única) SON SEIS, NI UNO MENOS. El banco
#   «nombra» al comercio solo si es el mismo nombre, entero: dos proveedores
#   de esta semilla (U3 y U5) estaban anotados sin el «ZZ» con que los
#   escribe el banco y dejaron de cuadrar solos. Se anotan como los escribe
#   el banco, y se exigen los seis (antes, «4 o más»: con dos menos el guion
#   seguía diciendo «ok»).
#   (23-dic, C-F44) Y CON GASTOS CUYO CARGO YA ESTABA REGISTRADO. La regla
#   nueva (c17, fn_bandeja_en_banco) mira cada gasto de Operaciones sin foto
#   que espera contra los cargos YA registrados, en la lectura entera y en
#   cada pasada de la rutina. La semilla de los gastos sin foto trae ahora
#   diez cargos más, REGISTRADOS A MANO antes de anotarse su gasto (montos
#   de 2,800 a 2,900), y sus once gastos: tres pares ya UNIDOS (por el
#   toque del dueño), tres que dicen lo mismo y la rutina une sola, tres
#   que se preguntan (otra obra, otro CO, y dos gastos para un cargo: un
#   aviso por gasto) y el que ya se dijo «son dos compras», que no se
#   pregunta más. Todo lo
#   de arriba se mide CON ellos (los mismos topes: 6 y 14 llamadas, 0,8 s
#   cada una), y además:
#     · la lectura entera trae los renglones de los pares unidos y los
#       avisos de los que se preguntan;
#     · la regla nueva, sola, cabe en el reloj de leer;
#     · la rutina une sola los tres que dicen lo mismo, sin un asiento más.
#
#   (24-dic, C-F47) EL CARGO QUE ES LA SUMA DE VARIOS GASTOS, con lo que más
#   trabajo le da a la regla nueva (c17, fn_bandeja_suma). Dos montajes, cada
#   uno en su copia de la base (la de la semilla de la fase 19, antes del
#   volumen: ${bd}_lleno, que se borra), para no cambiar nada de lo de arriba:
#     a) OCHO GASTOS POR TIENDA Y DÍA: el grupo lleno (ocho es lo más que la
#        regla prueba juntos). Seis tiendas, y uno de cada diez cargos es la
#        suma de tres de esos gastos. Primero diez días (480 gastos y 150
#        cargos), con los topes de la casa: la regla y el lote de la lectura,
#        no más de 0,8 s, y ninguna llamada de leer por partes tampoco.
#        Después, EL EXTREMO: noventa días (4.320 gastos y 1.000 cargos,
#        muy lejos de lo real): la regla para todos, no más de 2 s; el lote
#        y abrir la Bandeja con el reloj de fábrica, no más de 4 s; un cargo
#        o un recibo solos (lo que se mira al registrar), 0,8 s. Caza el
#        fallo que tuvo el prototipo (el planificador cruzaba todos los
#        gastos con todos: 10,5 s la regla y 12,7 s abrir la Bandeja; aquí,
#        sin el «enable_nestloop = off» de la regla, pasa del minuto). Y en
#        los dos salen TODAS las sumas puestas.
#        NO se exige que leer por partes termine: con 48 gastos sin foto al
#        día, el lote apenas cabe en el reloj de leer, cada llamada
#        recomienda muy poco y hacen falta decenas. Con la capa de antes
#        pasa igual; se informa.
#     b) EL MISMO NÚMERO DE FACTURA EN MUCHOS RECIBOS: una tienda que pone el
#        número de cuenta del cliente en todos (750 recibos, cinco al día) y
#        veinte con su pedido abierto (diez recibos cada una, ocho de hace
#        más de cincuenta días). Con más de veinte, ese número no junta nada
#        y manda el día; con diez, junta solo los dos de esta semana.
#        Ochenta cargos, suma de dos gastos cada uno (dieciséis, ya
#        registrados a mano): salen los ochenta; la regla dice lo mismo para
#        todos a la vez, cargo a cargo y recibo a recibo; y ninguna llamada
#        pasa de 0,8 s, tampoco guardar la foto de uno de esos gastos (la
#        de una parte de un cargo ya registrado a mano espera la respuesta;
#        la de otro gasto entra al libro).
#   Los tiempos de la regla, del lote y de abrir la Bandeja se toman tres
#   veces y vale el mejor: con la máquina ocupada cambian mucho con el mismo
#   código (abrir la Bandeja del extremo con 1.500 cargos, de 2,7 a 4,3 s;
#   por eso el extremo lleva 1.000). Lo que no conteste en dos minutos se
#   corta y sale en rojo.
#   SOLO_SUMA=1 ./c17-volumen.sh <plantilla> [bd]: solo estos dos montajes.
#
# Salida: 0 todo bien · 1 algo falla · 2 no se pudo cargar. Borra su base
# al terminar (con CONSERVAR=1 la deja). Marcas de comercios corrientes y
# nombres inventados («ZZ …»); nada de producción.
# =====================================================================
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOCS="$DIR/../../docs/conta"
[ $# -ge 1 ] || { sed -n '13,13p' "$0" | sed 's/^# \{0,1\}//'; exit 64; }
PLANTILLA="$1"
BD="${2:-c17_volumen}"
for x in "$PLANTILLA" "$BD"; do
  [[ "$x" =~ ^[a-z][a-z0-9_]{0,62}$ ]] || { echo "Nombre de base inválido: '$x'" >&2; exit 64; }
done
case "$BD" in postgres|template0|template1|"$PLANTILLA") echo "No se toca la base '$BD'." >&2; exit 64;; esac
# (24-dic, C-F47) la copia de los montajes de la suma de varios gastos
BD_PRINCIPAL="$BD"
BD_SUMA="${BD:0:56}_lleno"
[ "$BD_SUMA" != "$PLANTILLA" ] || { echo "No se toca la base '$BD_SUMA'." >&2; exit 64; }

# Como en producción, a la velocidad del banco
PROD_LLAMADA_MS=800
PROD_RELOJ_LEER=250
PROD_RELOJ_HACER=300

if [ -n "${BANCO_SU:-}" ]; then
  read -r -a PSQL_SU <<< "$BANCO_SU"
elif [ "$(id -u)" = "0" ]; then
  PSQL_SU=(runuser -u postgres -- psql)
else
  PSQL_SU=(psql -U postgres)
fi
su_psql() { env -u PGHOST "${PSQL_SU[@]}" -X -q -v ON_ERROR_STOP=1 -p "${PGPORT:-5432}" "$@"; }
ed() { PGPASSWORD=editor_sql psql -X -q -At -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -d "$BD" "$@"; }

TMP="$(mktemp -d)"
chmod 755 "$TMP"
if [ "${CONSERVAR:-0}" = "1" ]; then
  trap 'echo "(Las bases $BD_PRINCIPAL y $BD_SUMA, y $TMP, quedan: borrarlas a mano)"' EXIT
else
  trap 'for b in "$BD_PRINCIPAL" "$BD_SUMA"; do su_psql -d postgres -c "drop database if exists \"$b\" with (force)" >/dev/null 2>&1; done; rm -rf "$TMP"' EXIT
fi

malos=0
revisa() {  # revisa <descripción> <esperado> <obtenido>
  if [ "$2" = "$3" ]; then echo "ok   $1 ($3)"; else echo "FALLA: $1: esperaba «$2», salió «$3»"; malos=1; fi
}

echo "== La copia de $PLANTILLA: $BD"
su_psql -d postgres -c "drop database if exists \"$BD\" with (force)" > "$TMP/clon.out" 2>&1 \
  && su_psql -d postgres -c "create database \"$BD\" template \"$PLANTILLA\" owner editor_sql" >> "$TMP/clon.out" 2>&1 \
  && su_psql -d postgres -c "grant create on database \"$BD\" to editor_sql" >> "$TMP/clon.out" 2>&1 \
  || { tail -n 5 "$TMP/clon.out"; echo "FALLÓ la copia (¿alguien está conectado a $PLANTILLA?)" >&2; exit 2; }

echo "== c8-contador.sql (5-dic, C-F3: trae el candado que c17 mira en su cuadre 45), c17-bandeja.sql y la semilla de la fase 19"
PGPASSWORD=editor_sql psql -X -q -1 -v ON_ERROR_STOP=1 -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -d "$BD" \
  -f "$DOCS/c8-contador.sql" > "$TMP/pegado-c8.out" 2>&1 \
  || { tail -n 12 "$TMP/pegado-c8.out"; echo "FALLÓ el pegado de c8" >&2; exit 2; }
PGPASSWORD=editor_sql psql -X -q -1 -v ON_ERROR_STOP=1 -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -d "$BD" \
  -f "$DOCS/c17-bandeja.sql" > "$TMP/pegado.out" 2>&1 \
  || { tail -n 12 "$TMP/pegado.out"; echo "FALLÓ el pegado de c17" >&2; exit 2; }
ed -v ON_ERROR_STOP=1 -f "$DIR/f19-semilla.sql" > "$TMP/semilla.out" 2>&1 \
  || { tail -n 12 "$TMP/semilla.out"; echo "FALLÓ la semilla" >&2; exit 2; }

# EL VOLUMEN. volumen <ronda> <veces>: los comercios grandes con «veces» por
# sus cargos de fábrica (1 = la Bandeja de Edgar; después, más), los de un
# solo cargo, y lo demás. Cada movimiento entra como lo trae Plaid, en
# nombre del dueño, y pasa por «Casar» (queda pendiente en la Bandeja).
cat > "$TMP/volumen.sql" <<'SQL'
\set ON_ERROR_STOP 1
select set_config('vol.ronda', :'ronda', false) is not null as ronda;
select set_config('vol.veces', :'veces', false) is not null as veces;
do $$
declare
  c_ronda text := current_setting('vol.ronda');
  c_veces numeric := current_setting('vol.veces')::numeric;
  v_d     text := (select id::text from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1);
  v_tarj  text := coalesce((select t.cuenta from tarjetas t where coalesce(t.activa, true) order by t.cuenta limit 1), '1010');
  v_hoy   date := fn_fecha_miami(now());
  v_ini   date := date_trunc('month', fn_fecha_miami(now()))::date;
  r record; k int := 0; v_mov uuid; v_f date;
begin
  create temp table if not exists _com (n serial, texto text, cuantos int, base numeric, tarjeta boolean) on commit drop;
  truncate _com;
  insert into _com (texto, cuantos, base, tarjeta) values
    ('THE HOME DEPOT #6341 OCALA FL', 34, 180, true), ('LOWES #00907 OCALA FL', 22, 95, true), ('CITY ELECTRIC SUPPLY OCALA', 18, 410, true),
    ('WAWA 5234 OCALA FL', 16, 58, true), ('SHELL OIL 57444 OCALA FL', 12, 61, true), ('RACETRAC 2399 OCALA FL', 9, 47, true),
    ('AMAZON MKTPLACE PMTS AMZN.COM/BILL WA', 14, 73, true), ('SUNPASS*ACC12345678 888-865-5352 FL', 10, 20, true), ('DOORDASH*ZZ TACOS', 11, 29, false),
    ('PUBLIX #1234 OCALA FL', 9, 64, false), ('MCDONALDS F10293 OCALA FL', 8, 13, false), ('CHICK-FIL-A #03321 OCALA FL', 6, 17, false),
    ('KLARNA 8J2 PAYMENT', 6, 45, false), ('AFFIRM INC AFFIRM PAY', 5, 88, false), ('AFTERPAY US INC', 4, 31, false), ('NETFLIX.COM', 3, 15.49, false),
    ('GOOGLE *YOUTUBEPREMIUM', 3, 13.99, false), ('MICROSOFT*XBOX GAME PASS', 3, 16.99, false), ('APPLE.COM/BILL 866-712-7753 CA', 5, 9.99, false),
    ('VERIZON WIRELESS AUTOPAY', 3, 212, false), ('GEICO *AUTO 800-841-3000', 3, 388, false), ('ZZ COUNTY BOCC PERMITS', 6, 250, false),
    ('CITY OF ZZ BLDG PERMIT', 4, 125, false), ('ZZ ELECTRIC WHOLESALE SUPPLY OF CENTRAL FLORIDA LLC 0042', 8, 322, true),
    ('SQ *ZZ FERRETERIA Y SUMINISTROS DEL CENTRO', 7, 54, true), ('TST* ZZ RESTAURANTE LA ESQUINA DEL SABOR OCALA', 5, 41, false),
    ('WALMART SUPERCENTER #0697 OCALA FL', 6, 77, false);
  perform set_config('request.jwt.claims', json_build_object('sub', v_d, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  perform set_config('request.jwt.claim.sub', v_d, true);
  -- (un movimiento: la fecha, dentro del mes abierto; montos distintos, para que ninguno parezca el duplicado de otro)
  for r in
    select row_number() over () as k, x.texto, x.monto, x.cuenta from (
      select c.texto, -round((c.base * (0.6 + ((c.n * 31 + g * 13) % 90) / 100.0) + g * 0.01 + c_ronda::int * 0.03)::numeric, 2) as monto,
             case when c.tarjeta then v_tarj else '1010' end as cuenta
        from _com c cross join lateral generate_series(1, ceil(c.cuantos * c_veces)::int) g
      union all
      select 'ZZ COMERCIO ' || (array['TALLER', 'PINTURAS', 'ALQUILER DE EQUIPO', 'CAFETERIA', 'PAPELERIA', 'NEUMATICOS', 'SEGUROS', 'SOFTWARE'])[1 + g % 8]
             || ' ' || c_ronda || lpad(g::text, 3, '0') || ' OCALA FL',
             -round((20 + (g * 17) % 400 + ((g * 31) % 100) / 100.0 + c_ronda::int * 0.03)::numeric, 2), case when g % 3 = 0 then '1010' else v_tarj end
        from generate_series(1, ceil(80 * c_veces)::int) g
      union all
      select 'ZELLE PAYMENT TO ZZ PERSONA ' || (array['UNO', 'DOS', 'TRES', 'CUATRO'])[1 + g % 4] || ' JPM' || c_ronda || g, -(300 + g * 50 + g * 0.07)::numeric(14,2), '1010'
        from generate_series(1, ceil(12 * c_veces)::int) g
      union all
      select 'ZELLE PAYMENT FROM ZZ CLIENTE ' || (array['ALFA', 'BETA', 'GAMMA', 'DELTA', 'OMEGA'])[1 + g % 5] || ' LLC ' || c_ronda || g, (900 + g * 137.25)::numeric(14,2), '1010'
        from generate_series(1, ceil(10 * c_veces)::int) g
      union all
      select 'INTUIT 77788899 DEPOSIT', (2100 + g * 311.4 + c_ronda::int * 0.13)::numeric(14,2), '1010' from generate_series(1, ceil(6 * c_veces)::int) g
      union all
      select 'REMOTE ONLINE DEPOSIT # ' || c_ronda || g, (1500 + g * 420 + c_ronda::int * 0.17)::numeric(14,2), '1010' from generate_series(1, ceil(4 * c_veces)::int) g
      union all
      select 'ATM CASH DEPOSIT 1234 ZZ MAIN ST', (400 * g + c_ronda::int * 0.19)::numeric(14,2), '1010' from generate_series(1, ceil(3 * c_veces)::int) g) x
  loop
    v_f := greatest(v_hoy - 2 - ((r.k * 7) % 25)::int, v_ini);
    perform fn_banco_importar_filas(jsonb_build_object(
      'origen', 'plaid', 'cuenta', r.cuenta, 'nombre', 'Plaid · c17-volumen · ' || c_ronda || '-' || r.k,
      'filas', jsonb_build_array(jsonb_build_object(
                 'id', 'ZZV17-' || c_ronda || '-' || r.k, 'fecha', v_f::text, 'plaid_monto', (-r.monto)::text, 'descripcion', r.texto,
                 'tipo', case when r.monto > 0 then 'CREDIT' else 'DEBIT' end, 'pendiente', false))));
    select m.id into v_mov from movimientos_banco m where m.id_externo = 'ZZV17-' || c_ronda || '-' || r.k order by m.importado_el desc limit 1;
    perform fn_banco_casar(v_mov);
    k := k + 1;
  end loop;
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
  raise notice 'CARGA % movimientos más', k;
end $$;
select 'PENDIENTES ' || count(*) from movimientos_banco where estado = 'pendiente';
SQL
carga() {  # carga <ronda> <veces>
  ed -v ON_ERROR_STOP=1 -v ronda="$1" -v veces="$2" -f "$TMP/volumen.sql" > "$TMP/volumen$1.out" 2>&1 \
    || { tail -n 12 "$TMP/volumen$1.out"; echo "FALLÓ la carga del volumen" >&2; exit 2; }
  ed -c "analyze" > /dev/null 2>&1
  PEND="$(sed -n 's/^PENDIENTES //p' "$TMP/volumen$1.out")"
  echo "     ($PEND pendientes en la Bandeja)"
}

# (23-dic, cierre de C-F43) LOS GASTOS DE OPERACIONES SIN FOTO y sus cargos (ver arriba). Todo inventado. Cada cargo entra como lo
# trae Plaid y pasa por «Casar»; cada gasto, como lo deja Operaciones (estado sin_foto, sin ruta) y pasa por el puente de c3. El
# cargo que llega ANTES de anotar el gasto queda «sin ticket»; el que llega después, «su ticket espera».
cat > "$TMP/sinfoto.sql" <<'SQL'
\set ON_ERROR_STOP 1
do $$
declare
  v_d    text := (select id::text from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1);
  v_tarj text := (select t.cuenta from tarjetas t where coalesce(t.activa, true) order by t.cuenta limit 1);
  v_u4   text := (select t.ultimos4 from tarjetas t where coalesce(t.activa, true) order by t.cuenta limit 1);
  v_u4o  text := (select t.ultimos4 from tarjetas t where coalesce(t.activa, true) order by t.cuenta offset 1 limit 1);
  v_hoy  date := fn_fecha_miami(now());
  v_ini  date := date_trunc('month', fn_fecha_miami(now()))::date;
  v_oa   text := (select p.id from proyectos p where p.estado = 'ejecucion' order by p.id limit 1);
  v_ob   text := (select p.id from proyectos p where p.estado = 'ejecucion' order by p.id offset 1 limit 1);
  r record; v_mov uuid; v_f date; k int := 0; n int := 0; j record; v_r jsonb; v_un int := 0; v_no int := 0;
begin
  if v_tarj is null or v_u4o is null or v_ob is null then
    raise exception 'c17-volumen: la semilla de la fase 19 debía dejar dos tarjetas y dos obras en marcha';
  end if;
  -- LOS CARGOS (inventados; montos que el volumen no usa: de 2,500 a 2,800). caso, antes (el cargo llega ANTES de anotar el gasto: el
  -- banco lo deja «sin ticket»; si no, «su ticket espera»), días atrás, monto, cuenta (T: la tarjeta; B: el banco), lo que escribe el banco
  create temp table _sfc (caso text, antes boolean, dias int, monto numeric, cta text, texto text) on commit drop;
  insert into _sfc values
    ('U1', false,  3, 2511.37, 'T', 'ZZ PLOMERIA DELTA 0031 OCALA FL'),
    ('U2', true,   4, 2523.10, 'T', 'ZZ VIDRIOS Y ESPEJOS 7781 OCALA FL'),
    ('U3', false,  6, 2534.89, 'B', 'ZZ MADERAS ZZQUIROGA 0033 OCALA FL'),
    ('U4', false,  8, 2546.02, 'T', 'AplPay ZZ CERRAJERIA PUERTO OCALA FL'),
    ('U5', true,  11, 2557.75, 'T', 'SQ *ZZ TORNILLOS ZZSOL OCALA FL'),
    ('U6', false, 15, 2568.40, 'T', 'ZZ PINTURAS LAGO 0032 OCALA FL'),
    ('D1', false,  5, 2601.15, 'T', 'ZZ FERRE NORTE 0040 OCALA FL'),
    ('D2', false,  7, 2612.48, 'T', 'ZZ ELECTRICOS RIO 0041 OCALA FL'),
    ('D2', false,  6, 2612.48, 'B', 'ZZ ELECTRICOS RIO 0041 OCALA FL'),
    ('D3', false,  9, 2623.77, 'T', 'ZZ VIDRIERIA NORTE 0036 OCALA FL'),
    ('D4', true,  10, 2634.05, 'T', 'POS DEBIT 0034 ZZ FERRE OCALA FL'),
    ('D5', false, 12, 2645.60, 'T', 'ZZ HERRAMIENTAS VEGA 0044 OCALA FL'),
    ('D6', false, 13, 2656.20, 'B', 'ZELLE PAYMENT TO ZZ PERSONA CINCO JPM99SF'),
    ('D7', false, 14, 2667.31, 'T', 'ZZ ACABADOS PINO 0045 OCALA FL'),
    ('D8', false, 16, 2678.44, 'T', 'ZZ TEJAS DEL ESTE 0046 OCALA FL'),
    ('C1', false,  3, 2701.00, 'T', 'ZZ AZULEJOS MAR 0050 OCALA FL'),
    ('C2', false,  5, 2712.33, 'T', 'ZZ COMERCIO UNO 0051 OCALA FL'),
    ('C3', true,   8, 2723.90, 'T', 'ZZ COMERCIO DOS 0052 OCALA FL'),
    ('C4', false, 10, 2734.12, 'T', 'ZZ COMERCIO TRES 0053 OCALA FL'),
    ('C5', false, 13, 2745.67, 'T', 'ZZ COMERCIO CUATRO 0054 OCALA FL'),
    ('C6', false, 17, 2756.08, 'T', 'ZZ COMERCIO CINCO 0055 OCALA FL'),
    ('C7', true,  18, 2767.49, 'T', 'ZZ COMERCIO SEIS 0056 OCALA FL'),
    ('C8', false, 19, 2778.83, 'T', 'ZZ CONCRETOS BAHIA 0057 OCALA FL'),
    ('C9', false, 20, 2789.26, 'B', 'ZZ COMERCIO SIETE 0058 OCALA FL'),
    -- (23-dic, C-F44) LOS QUE SE REGISTRAN A MANO antes de anotarse su gasto (a «Material» y la obra que se dice abajo)
    ('J0', true,   4, 2811.14, 'T', 'ZZ YESOS LIMA 0060 OCALA FL'),
    ('J1', true,   6, 2822.25, 'T', 'ZZ CABLES NORTE 0061 OCALA FL'),
    ('J2', true,   9, 2833.36, 'T', 'ZZ GRIFERIA SUR 0062 OCALA FL'),
    ('J3', true,   5, 2844.47, 'T', 'ZZ LADRILLOS VEGA 0063 OCALA FL'),
    ('J4', true,   7, 2855.58, 'T', 'ZZ PUERTAS ROBLE 0064 OCALA FL'),
    ('J5', true,  11, 2866.69, 'T', 'ZZ AISLANTES RIO 0065 OCALA FL'),
    ('J6', true,   8, 2877.71, 'T', 'ZZ CANALETAS MAR 0066 OCALA FL'),
    ('J7', true,  12, 2888.82, 'T', 'ZZ TUBOS DELTA 0067 OCALA FL'),
    ('J8', true,  13, 2899.93, 'T', 'ZZ LAMPARAS SOL 0068 OCALA FL'),
    ('J9', true,  14, 2805.04, 'T', 'ZZ ESCALERAS PINO 0069 OCALA FL');
  -- (C-F44) con qué obra y qué CO se registra a mano cada uno de esos
  create temp table _sfj (caso text primary key, obra text, co text, mov uuid) on commit drop;
  insert into _sfj (caso, obra, co) values ('J0', 'A', null), ('J1', 'B', 'CO-1'), ('J2', 'A', null), ('J3', 'B', null), ('J4', 'A', 'CO-2'),
    ('J5', 'B', null), ('J6', 'B', null), ('J7', 'A', 'CO-1'), ('J8', 'A', null), ('J9', 'B', null);
  -- LOS GASTOS ANOTADOS EN OPERACIONES SIN FOTO (inventados). caso, más (días después del cargo), total (nulo: el del cargo), proveedor,
  -- forma de pago, últimos 4 (T: los de la tarjeta; O: los de la otra tarjeta), obra (A, B o ninguna), CO, categoría, estado, ruta
  create temp table _sfr (n serial, caso text, mas int, total numeric, prov text, metodo text, u4 text, obra text, co text, cat text,
                          estado text, ruta text, dias int) on commit drop;
  insert into _sfr (caso, mas, total, prov, metodo, u4, obra, co, cat, estado, ruta, dias) values
    -- los que cuadran solos: el banco NOMBRA al comercio del gasto (24-dic: desde ese día los últimos 4 ya no bastan, y el U2, que
    -- entraba solo por su tarjeta con otro texto del banco, dice su comercio; el del U5 iba cortado en la letra veinte, y así se pregunta)
    ('U1', 0, null, 'ZZ Plomeria Delta', 'credito', null, 'A', 'CO-2', 'material', 'sin_foto', null, null),
    ('U2', 0, null, 'ZZ Vidrios y Espejos', 'credito', 'T', 'B', null, 'material', 'sin_foto', null, null),
    ('U3', 0, null, 'ZZ Maderas ZZQuiroga', 'debito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('U4', 0, null, 'ZZ Cerrajeria Puerto', 'credito', 'T', 'B', 'CO-1', 'material', 'sin_foto', null, null),
    ('U5', 0, null, 'ZZ Tornillos ZZSol', null, null, 'A', null, 'material', 'sin_foto', null, null),
    ('U6', 0, null, 'ZZ Pinturas Lago', 'credito', null, 'B', null, 'material', 'sin_foto', null, null),
    -- los que cuadran y se preguntan: dos gastos, dos cargos, fechado después, nada lo confirma, la regla sin confirmar, un Zelle,
    -- otro recibo (con su foto) por ese monto esperando un dato, y otro cargo de ese monto ya registrado a mano
    ('D1', 0, null, 'ZZ Ferre Norte', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('D1', 0, null, 'ZZ Ferre Norte', 'credito', null, 'B', 'CO-1', 'material', 'sin_foto', null, null),
    ('D2', 0, null, 'ZZ Electricos Rio', null, null, 'A', null, 'material', 'sin_foto', null, null),
    ('D3', 1, null, 'ZZ Vidrieria Norte', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('D4', 0, null, 'ZZ Tornilleria Luna', 'credito', null, 'B', null, 'material', 'sin_foto', null, null),
    ('D5', 0, null, 'ZZ Herramientas Vega', 'credito', null, 'A', null, 'herramienta', 'sin_foto', null, null),
    ('D6', 0, null, 'ZZ Persona Cinco', 'zelle', null, 'B', null, 'material', 'sin_foto', null, null),
    ('D7', 0, null, 'ZZ Acabados Pino', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('D7', 0, null, 'ZZ Acabados Pino', 'credito', null, 'A', null, 'combustible', 'leido', 'zzv17/sin-foto-d7.jpg', null),
    ('D8', 0, null, 'ZZ Tejas del Este', null, null, 'B', null, 'material', 'sin_foto', null, null),
    -- los que se le parecen y no se unen: otro total, otra tarjeta, una tarjeta sin dar de alta, en efectivo, sin obra, sin cuenta,
    -- anulado, un gasto mayor del mismo comercio, y con tarjeta contra un cargo del banco
    ('C1', 0, 2755.02, 'ZZ Azulejos Mar', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('C2', 0, null, 'ZZ Comercio Uno', 'credito', 'O', 'A', null, 'material', 'sin_foto', null, null),
    ('C3', 0, null, 'ZZ Comercio Dos', 'credito', '4417', 'B', null, 'material', 'sin_foto', null, null),
    ('C4', 0, null, 'ZZ Comercio Tres', 'efectivo', null, 'A', null, 'material', 'sin_foto', null, null),
    ('C5', 0, null, 'ZZ Comercio Cuatro', 'credito', null, null, null, 'material', 'sin_foto', null, null),
    ('C6', 0, null, 'ZZ Comercio Cinco', 'credito', null, 'B', null, 'otro', 'sin_foto', null, null),
    ('C7', 0, null, 'ZZ Comercio Seis', 'credito', null, 'A', null, 'material', 'anulado', null, null),
    ('C8', 0, 8336.49, 'ZZ Concretos Bahia', 'credito', null, 'B', null, 'material', 'sin_foto', null, null),
    ('C9', 0, null, 'ZZ Comercio Siete', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    -- y los que no tienen cargo todavía (repartidos por el mes: casi cada tarjeta tiene alguno en sus días)
    -- (23-dic, C-F44) los de los cargos YA REGISTRADOS a mano: tres que se unen en la semilla (J0–J2), tres que dicen lo mismo y esperan a
    -- la rutina (J3–J5), y los que se preguntan: otra obra (J6), otro CO (J7), dos gastos para un cargo (J8) y el que se dirá «son dos
    -- compras» (J9)
    ('J0', 0, null, 'ZZ Yesos Lima', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('J1', 0, null, 'ZZ Cables Norte', 'credito', 'T', 'B', 'CO-1', 'material', 'sin_foto', null, null),
    ('J2', 0, null, 'ZZ Griferia Sur', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('J3', 0, null, 'ZZ Ladrillos Vega', 'credito', null, 'B', null, 'material', 'sin_foto', null, null),
    ('J4', 0, null, 'ZZ Puertas Roble', 'credito', 'T', 'A', 'CO-2', 'material', 'sin_foto', null, null),
    ('J5', 0, null, 'ZZ Aislantes Rio', 'credito', null, 'B', null, 'material', 'sin_foto', null, null),
    ('J6', 0, null, 'ZZ Canaletas Mar', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('J7', 0, null, 'ZZ Tubos Delta', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('J8', 0, null, 'ZZ Lamparas Sol', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('J8', 0, null, 'ZZ Lamparas Sol', 'credito', null, 'A', null, 'material', 'sin_foto', null, null),
    ('J9', 0, null, 'ZZ Escaleras Pino', 'credito', null, 'B', null, 'material', 'sin_foto', null, null),
    (null, 0, 3101.11, 'ZZ Suelto Uno', 'credito', null, 'A', null, 'material', 'sin_foto', null, 2),
    (null, 0, 3102.22, 'ZZ Suelto Dos', 'debito', null, 'B', null, 'material', 'sin_foto', null, 6),
    (null, 0, 3103.33, 'ZZ Suelto Tres', null, null, 'A', 'CO-1', 'material', 'sin_foto', null, 10),
    (null, 0, 3104.44, 'ZZ Suelto Cuatro', 'credito', 'T', 'B', null, 'material', 'sin_foto', null, 14),
    (null, 0, 3105.55, 'ZZ Suelto Cinco', 'credito', null, 'A', null, 'herramienta', 'sin_foto', null, 18),
    (null, 0, 3106.66, 'ZZ Suelto Seis', 'credito', null, 'B', null, 'material', 'sin_foto', null, 22);

  -- 1) los cargos que llegan ANTES que su gasto, y el otro cargo de D8 (del banco), que se registra a mano antes de anotar el gasto
  -- 2) los gastos   3) los demás cargos (que ya encuentran su gasto esperando)
  for r in select 1 as paso, c.*, row_number() over (order by c.caso, c.cta) as k from _sfc c where c.antes
           union all select 1, 'D8x', true, 15, 2678.44, 'B', 'ZZ TEJAS DEL ESTE 0046 OCALA FL', 90
           union all select 2, null, null, null, null, null, null, 0
           union all select 3, c.*, 100 + row_number() over (order by c.caso, c.cta) from _sfc c where not c.antes
           order by 1, 8
  loop
    if r.paso = 2 then
      perform set_config('request.jwt.claims', '', true);
      perform set_config('request.jwt.claim.sub', '', true);
      insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, co)
      overriding system value
      select -9172000 - g.n, case g.obra when 'A' then v_oa when 'B' then v_ob end, g.ruta,
             coalesce(g.total, (select c.monto from _sfc c where c.caso = g.caso order by c.cta desc limit 1)), g.prov,
             'c17-volumen: anotado sin foto (' || coalesce(g.caso, 'suelto') || ')', g.estado, v_d::uuid, (f.f + time '12:00') at time zone 'America/New_York',
             f.f, g.cat, g.metodo, case g.u4 when 'T' then v_u4 when 'O' then v_u4o else g.u4 end, g.co
        from _sfr g
       cross join lateral (select greatest(v_hoy - 2 - coalesce(g.dias, (select c.dias from _sfc c where c.caso = g.caso order by c.cta desc limit 1)), v_ini)
                                  + g.mas as f) f;
      perform fn_puente_recibo(-9172000 - g.n, 'correr') from _sfr g;
      get diagnostics n = row_count;
      -- (23-dic, C-F44) tres pares quedan UNIDOS desde la semilla (el dueño, por la Bandeja: el libro no se mueve), y de otro queda
      -- dicho «son dos compras»
      perform set_config('request.jwt.claims', json_build_object('sub', v_d, 'role', 'authenticated', 'aal', 'aal2')::text, true);
      perform set_config('request.jwt.claim.sub', v_d, true);
      for j in select x.caso, x.mov, -9172000 - g.n as rid from _sfj x join _sfr g on g.caso = x.caso where x.caso in ('J0', 'J1', 'J2', 'J9') order by 1 loop
        v_r := fn_bandeja_unir(j.mov, j.rid, case when j.caso = 'J9' then '{"no": true, "motivo": "c17-volumen: son dos compras"}'::jsonb else '{"une": true}'::jsonb end);
        if v_r->>'hecho' is distinct from 'true' then
          raise exception 'c17-volumen: la semilla no pudo contestar el par %: %', j.caso, v_r;
        end if;
        if j.caso = 'J9' then v_no := v_no + 1; else v_un := v_un + 1; end if;
      end loop;
      perform set_config('request.jwt.claims', '', true);
      perform set_config('request.jwt.claim.sub', '', true);
      continue;
    end if;
    perform set_config('request.jwt.claims', json_build_object('sub', v_d, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', v_d, true);
    v_f := greatest(v_hoy - 2 - r.dias, v_ini);
    perform fn_banco_importar_filas(jsonb_build_object(
      'origen', 'plaid', 'cuenta', case r.cta when 'T' then v_tarj else '1010' end, 'nombre', 'Plaid · c17-volumen · sin-foto-' || r.k,
      'filas', jsonb_build_array(jsonb_build_object(
                 'id', 'ZZV17-SF-' || r.k, 'fecha', v_f::text, 'plaid_monto', r.monto::text, 'descripcion', r.texto,
                 'tipo', 'DEBIT', 'pendiente', false))));
    select m.id into v_mov from movimientos_banco m where m.id_externo = 'ZZV17-SF-' || r.k order by m.importado_el desc limit 1;
    perform fn_banco_casar(v_mov);
    if r.caso = 'D8x' then
      perform fn_banco_clasificar(v_mov, '[{"cuenta": "6500"}]'::jsonb, 'c17-volumen: registrado a mano, sin unir');
    end if;
    -- (23-dic, C-F44) los que se registran a mano antes de anotarse su gasto. El J6 se registra a la OTRA obra que dirá su gasto, y el
    -- J7 sin el CO que dirá el suyo
    if r.caso like 'J_' then
      perform fn_banco_clasificar(v_mov, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                'cuenta', '5100', 'proyecto_id', case x.obra when 'A' then v_oa else v_ob end, 'co', x.co))),
              'c17-volumen: registrado a mano antes de anotarse el gasto')
         from _sfj x where x.caso = r.caso;
      update _sfj set mov = v_mov where caso = r.caso;
    end if;
    k := k + 1;
  end loop;
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
  raise notice 'SINFOTO % cargos y % gastos', k, n;
  raise notice 'UNIDOS % pares unidos y % dicho «son dos compras»', v_un, v_no;
end $$;
select 'SINFOTO_PEND ' || count(*) from movimientos_banco where estado = 'pendiente' and id_externo like 'ZZV17-SF-%';
SQL
siembra_sin_foto() {
  ed -v ON_ERROR_STOP=1 -f "$TMP/sinfoto.sql" > "$TMP/sinfoto.out" 2>&1 \
    || { tail -n 12 "$TMP/sinfoto.out"; echo "FALLÓ la carga de los gastos sin foto" >&2; exit 2; }
  ed -c "analyze" > /dev/null 2>&1
  PEND="$(ed -c "select count(*) from movimientos_banco where estado = 'pendiente'")"
  echo "     ($(sed -n 's/^.*SINFOTO \([0-9].*\)$/\1/p' "$TMP/sinfoto.out" | head -n 1) anotados en Operaciones sin foto; $PEND pendientes en la Bandeja)"
  echo "     (C-F44: diez de esos cargos, registrados a mano antes de anotarse su gasto; $(sed -n 's/^.*UNIDOS \([0-9].*\)$/\1/p' "$TMP/sinfoto.out" | head -n 1))"
}

DUENO="$(ed -c "select id from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1")"
# Como el dueño por la API: su rol, los ajustes de ese rol (jit = off) y el corte de 8 s.
APP="select set_config('request.jwt.claims', '{\"sub\":\"$DUENO\",\"role\":\"authenticated\",\"aal\":\"aal2\"}', true) is null; select set_config('request.jwt.claim.sub', '$DUENO', true) is null; select count(set_config(k.k, k.v, true)) is null from (select split_part(c, '=', 1) as k, lower(substr(c, strpos(c, '=') + 1)) as v from pg_roles r, unnest(r.rolconfig) c where r.rolname = 'authenticated') k join pg_settings ps on ps.name = k.k and ps.context = 'user'; set local role authenticated; set local statement_timeout = '8s';"

# pide <archivo de salida> <sql>: una transacción como el dueño por la API, que NO se confirma; deja las líneas «R …» y los avisos.
pide() { ed -c "begin; $APP" -c "$2" -c "rollback;" > "$1" 2>&1; }
dato() { sed -n "s/^.*R $2=\([^ ]*\).*$/\1/p" "$1" | head -n 1; }

# LEER POR PARTES, como la pantalla: una llamada tras otra con lo que «falta». Cada llamada se mide en la base (el bucle entero va
# sin corte: lo que se exige es que NINGUNA llamada pase de 0,8 s, la décima parte del corte de la API).
cat > "$TMP/leer.sql" <<'SQL'
do $$
declare
  c_ms constant int := current_setting('vol.ms')::int;
  l jsonb; v_ids jsonb; v_vistas jsonb := '{}'::jsonb; t0 timestamptz; v_ms int; v_peor int := 0; v_tot int := 0; v_k int := 0; v_dobles int := 0;
  v_todas int; v_prim int; v_pens int; v_grupos int; v_bytes int; v_sf int := 0; v_un int; v_av int;
begin
  t0 := clock_timestamp();
  l := fn_bandeja_leer(jsonb_build_object('ms', c_ms));
  v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
  v_peor := v_ms; v_tot := v_ms; v_k := 1;
  select count(*), count(*) filter (where not (t.value ? 'pensando')), count(*) filter (where t.value ? 'pensando') into v_todas, v_prim, v_pens
    from jsonb_each(l->'tarjetas') t;
  v_grupos := jsonb_array_length(l->'grupos');
  v_bytes := length(l::text);
  select count(*) into v_sf from jsonb_each(l->'tarjetas') t where t.value->'rec'->>'sin_foto' = 'true';
  -- (23-dic, C-F44) los renglones de los gastos unidos a un cargo ya registrado (y los dichos «son dos compras») y los avisos
  select count(*) into v_un from jsonb_array_elements(coalesce(l->'solos', '[]'::jsonb) || coalesce(l->'recientes', '[]'::jsonb)) t where t ? 'union';
  v_av := jsonb_array_length(coalesce(l->'en_banco'->'avisos', '[]'::jsonb));
  select coalesce(jsonb_object_agg(t.key, 1), '{}'::jsonb) into v_vistas from jsonb_each(l->'tarjetas') t where not (t.value ? 'pensando');
  v_ids := l->'faltan';
  while jsonb_array_length(v_ids) > 0 and v_k < 40 loop
    t0 := clock_timestamp();
    l := fn_bandeja_leer(jsonb_build_object('ids', v_ids, 'ms', c_ms));
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
    v_k := v_k + 1; v_tot := v_tot + v_ms; v_peor := greatest(v_peor, v_ms);
    select v_dobles + count(*) into v_dobles from jsonb_each(l->'tarjetas') t where v_vistas ? t.key;
    select v_sf + count(*) into v_sf from jsonb_each(l->'tarjetas') t where t.value->'rec'->>'sin_foto' = 'true' and not (v_vistas ? t.key);
    select v_vistas || coalesce(jsonb_object_agg(t.key, 1), '{}'::jsonb) into v_vistas from jsonb_each(l->'tarjetas') t;
    v_ids := l->'faltan';
  end loop;
  raise notice 'R llamadas=% R peor=% R total=% R tarjetas=% R primera=% R pensando=% R recomendadas=% R dobles=% R faltan=% R grupos=% R bytes=% R sin_foto=% R uniones=% R avisos=%',
    v_k, v_peor, v_tot, v_todas, v_prim, v_pens, (select count(*) from jsonb_object_keys(v_vistas)), v_dobles, jsonb_array_length(v_ids), v_grupos, v_bytes, v_sf, v_un, v_av;
end $$;
SQL

# (23-dic, cierre de C-F43) LA REGLA DEL GASTO SIN FOTO: calculada UNA vez para todos los cargos (lo que la lectura enseña) y mirada
# de uno en uno (lo que la validación y la puerta del banco miran al registrar) dice lo mismo, cargo a cargo. Y lo que tarda cada forma.
cat > "$TMP/regla.sql" <<'SQL'
do $$
declare
  l jsonb; d jsonb; s jsonb; v_ids uuid[]; r record; n int := 0; v_con int := 0; v_mal int := 0; t0 timestamptz; v_lote int; v_uno numeric;
  e jsonb; v_eb int;
begin
  select array_agg(mb.id) into v_ids from movimientos_banco mb where mb.estado = 'pendiente';
  t0 := clock_timestamp();
  l := fn_bandeja_sin_foto_lote(null);
  d := fn_bandeja_sin_foto_de(v_ids, l);
  v_lote := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
  t0 := clock_timestamp();
  for r in select mb.id from movimientos_banco mb where mb.estado = 'pendiente' loop
    n := n + 1;
    if d ? r.id::text then v_con := v_con + 1; end if;
    if coalesce(d->(r.id::text), jsonb_build_object('estrictos', '[]'::jsonb, 'unico', false, 'cerca', '[]'::jsonb)) is distinct from fn_bandeja_sin_foto(r.id) then
      v_mal := v_mal + 1;
    end if;
  end loop;
  v_uno := round((extract(epoch from clock_timestamp() - t0) * 1000 / greatest(n, 1))::numeric, 1);
  s := fn_bandeja_sin_foto(null);
  -- (23-dic, C-F44) la regla del gasto cuyo cargo YA estaba registrado: lo que une sola y lo que pregunta, y lo que tarda
  t0 := clock_timestamp();
  e := fn_bandeja_en_banco('{}'::jsonb);
  v_eb := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
  raise notice 'R pendientes=% R con_algo=% R distintos=% R cuadran=% R unicos=% R lote_ms=% R uno_ms=% R eb_ms=% R eb_unir=% R eb_avisos=% R eb_por=%', n, v_con, v_mal, jsonb_array_length(s),
    (select count(*) from jsonb_array_elements(s) t where (t->>'unico')::boolean), v_lote, v_uno, v_eb,
    jsonb_array_length(coalesce(e->'unir', '[]'::jsonb)), jsonb_array_length(coalesce(e->'avisos', '[]'::jsonb)),
    (select coalesce(string_agg(t->>'por', ',' order by t->>'por'), '-') from jsonb_array_elements(coalesce(e->'avisos', '[]'::jsonb)) t);
end $$;
SQL

# DECIDIR EL GRUPO MÁS GRANDE y DESHACER su tanda, con su reloj de producción.
cat > "$TMP/grupo.sql" <<'SQL'
do $$
declare
  c_ms constant int := current_setting('vol.ms')::int;
  l jsonb; g jsonb; r jsonb; d jsonb; v_movs jsonb; v_tanda text; t0 timestamptz; v_ms int; v_peor int := 0; v_k int := 0; v_reg int := 0;
  v_peor2 int := 0; v_k2 int := 0; v_des int := 0; v_n int; v_qd int := 0;
begin
  l := fn_bandeja_leer('{"ms": 4000}');
  select y into g from jsonb_array_elements(l->'grupos') y where y->>'clase' = 'comercio' order by (y->>'n')::int desc limit 1;
  v_movs := g->'movimientos'; v_n := (g->>'n')::int;
  loop
    t0 := clock_timestamp();
    r := fn_bandeja_grupo(g->>'clave', 'personal', '{}', jsonb_strip_nulls(jsonb_build_object('recordar', false, 'ms', c_ms, 'movimientos', v_movs, 'tanda', v_tanda)));
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
    v_k := v_k + 1; v_peor := greatest(v_peor, v_ms); v_reg := v_reg + (r->>'hechos')::int; v_tanda := r->>'tanda';
    v_qd := v_qd + jsonb_array_length(coalesce(r->'quedan', '[]'::jsonb));
    -- (como la pantalla: de lo que enseñó, quita lo ya contestado)
    select coalesce(jsonb_agg(e), '[]'::jsonb) into v_movs from jsonb_array_elements_text(v_movs) e
     where not exists (select 1 from jsonb_array_elements(coalesce(r->'registrados', '[]'::jsonb) || coalesce(r->'quedan', '[]'::jsonb)) x where x->>'movimiento_id' = e);
    exit when not coalesce((r->>'sigue')::boolean, false) or v_k >= 60;
  end loop;
  loop
    t0 := clock_timestamp();
    d := fn_bandeja_deshacer_tanda(v_tanda::uuid, 'c17-volumen: se deshace', jsonb_build_object('ms', c_ms));
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
    v_k2 := v_k2 + 1; v_peor2 := greatest(v_peor2, v_ms); v_des := v_des + (d->>'deshechos')::int;
    exit when not coalesce((d->>'sigue')::boolean, false) or v_k2 >= 60;
  end loop;
  raise notice 'R grupo=% R n=% R llamadas=% R peor=% R registrados=% R quedan=% R contestados=% R tandas=% R llamadas2=% R peor2=% R deshechos=%',
    replace(g->>'clave', ' ', '_'), v_n, v_k, v_peor, v_reg, v_qd, v_reg + v_qd,
    (select count(distinct h.tanda) from bandeja_hechos h where h.tanda = v_tanda::uuid), v_k2, v_peor2, v_des;
end $$;
SQL

# LA RUTINA QUE REGISTRA SOLA: una regla «que entre solo» en el comercio de gasolina con más cargos.
# (Cuarta vuelta) «Que lo SIGUIENTE entre solo» es lo que el banco trae DESPUÉS de poner la regla: los demás cargos de ese
# comercio que ya esperaban en la Bandeja NO entran solos (se mide: 0); después llegan 25 cargos más de ese comercio, como los
# trae Plaid, y esos sí: la rutina se mide con ellos, con la Bandeja llena.
cat > "$TMP/solo.sql" <<'SQL'
do $$
declare
  c_ms constant int := current_setting('vol.ms')::int;
  l jsonb; g jsonb; r jsonb; s jsonb; t0 timestamptz; v_ms int; v_peor int := 0; v_k int := 0; v_reg int := 0; v_uno uuid;
  v_antes int; v_desc text; v_cta text; v_mov uuid; i int; v_sfu int; v_sfr int;
  e jsonb; p jsonb; v_esp int; v_k3 int := 0; v_peor3 int := 0; v_reg3 int := 0; v_q3 int := 0; v_tanda text;
  v_unir int; v_unidos int; v_as0 int; v_as1 int; v_ms0 int;
begin
  l := fn_bandeja_leer('{"ms": 4000}');
  select y into g from jsonb_array_elements(l->'grupos') y
   where y->>'clase' = 'comercio' and y->'rec'->>'accion' = 'gasto' and y->'rec'->'datos'->>'cuenta' = '6300' order by (y->>'n')::int desc limit 1;
  v_uno := (g->'movimientos'->>0)::uuid;
  r := fn_bandeja_hacer(v_uno, 'gasto', '{"cuenta": "6300"}', '{"recordar": true, "solo": true, "fuente": "mas"}');
  -- los que ya esperaban: ninguno entra solo. (23-dic, C-F43) Menos los que cuadran solos con su gasto de Operaciones sin foto, que no
  -- piden ninguna regla de comercio: esos entran en esta pasada, y se cuentan aparte
  select count(*) into v_sfu from jsonb_array_elements(fn_bandeja_sin_foto(null)) t where (t->>'unico')::boolean;
  -- (23-dic, C-F44) y los gastos que dicen lo mismo que su cargo ya registrado se UNEN en esa pasada, sin un asiento más (los
  -- asientos que aparecen son los de los cargos que SÍ se registran: uno por cada «registrado»)
  v_unir := jsonb_array_length(coalesce(fn_bandeja_en_banco('{}'::jsonb)->'unir', '[]'::jsonb));
  select count(*) into v_as0 from asientos;
  t0 := clock_timestamp();
  s := fn_bandeja_solo(jsonb_build_object('ms', 4000));
  v_ms0 := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
  select count(*) into v_as1 from asientos;
  v_unidos := jsonb_array_length(coalesce(s->'unidos', '[]'::jsonb));
  v_as1 := v_as1 - v_as0 - jsonb_array_length(s->'registrados');
  select count(*) filter (where t.value->>'sin_foto' is distinct from 'true'), count(*) filter (where t.value->>'sin_foto' = 'true')
    into v_antes, v_sfr from jsonb_array_elements(s->'registrados') t;
  -- y llegan 25 más de ese comercio
  select mb.descripcion, mb.cuenta into v_desc, v_cta from movimientos_banco mb where mb.id = v_uno;
  for i in 1 .. 25 loop
    perform fn_banco_importar_filas(jsonb_build_object(
      'origen', 'plaid', 'cuenta', v_cta, 'nombre', 'Plaid · c17-volumen · solo-' || i,
      'filas', jsonb_build_array(jsonb_build_object(
                 'id', 'ZZV17-SOLO-' || i, 'fecha', greatest(fn_fecha_miami(now()) - 1, date_trunc('month', fn_fecha_miami(now()))::date)::text,
                 'plaid_monto', (20 + i * 1.37)::numeric(14,2)::text, 'descripcion', v_desc, 'tipo', 'DEBIT', 'pendiente', false))));
    select m.id into v_mov from movimientos_banco m where m.id_externo = 'ZZV17-SOLO-' || i order by m.importado_el desc limit 1;
    perform fn_banco_casar(v_mov);
  end loop;
  loop
    t0 := clock_timestamp();
    s := fn_bandeja_solo(jsonb_build_object('ms', c_ms));
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
    v_k := v_k + 1; v_peor := greatest(v_peor, v_ms); v_reg := v_reg + jsonb_array_length(s->'registrados');
    exit when coalesce((s->>'completo')::boolean, true) or v_k >= 60;
  end loop;
  -- (14-dic, C-F31) Y «APLICAR A LOS QUE ESPERAN» EN ESA MISMA REGLA: los que ya esperaban cuando se puso entran ahora, con el
  -- toque de Edgar, llamada a llamada como la pantalla (con su tanda y desde donde se quedó), cada una con el reloj de producción
  v_esp := (select count(*) from movimientos_banco mb where mb.estado = 'pendiente' and mb.monto < 0
              and fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave' = g->>'clave');
  p := jsonb_build_object('clave', g->>'clave', 'ya_esperaban', true, 'corrio', 'pantalla', 'ms', c_ms);
  loop
    t0 := clock_timestamp();
    e := fn_bandeja_solo(p);
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
    v_k3 := v_k3 + 1; v_peor3 := greatest(v_peor3, v_ms); v_reg3 := v_reg3 + (e->>'hechos')::int;
    v_q3 := v_q3 + jsonb_array_length(coalesce(e->'quedan', '[]'::jsonb)); v_tanda := e->>'tanda';
    exit when not (e ? 'sigue') or v_k3 >= 60;
    p := p || jsonb_build_object('tanda', e->>'tanda', 'tras', e->'sigue');
  end loop;
  raise notice 'R eb_unir=% R eb_unidos=% R eb_asientos=% R eb_quedan=% R primera_ms=%', v_unir, v_unidos, v_as1,
               jsonb_array_length(coalesce(fn_bandeja_en_banco('{}'::jsonb)->'unir', '[]'::jsonb)), v_ms0;
  raise notice 'R grupo=% R n=% R llamadas=% R peor=% R registrados=% R completo=% R antes=% R sf_unicos=% R sf_solos=% R esp_esperaban=% R esp_llamadas=% R esp_peor=% R esp_registrados=% R esp_contestados=% R esp_tandas=%',
               replace(g->>'clave', ' ', '_'), (g->>'n')::int, v_k, v_peor, v_reg, s->>'completo', v_antes, v_sfu, v_sfr,
               v_esp, v_k3, v_peor3, v_reg3, v_reg3 + v_q3, (select count(distinct h.tanda) from bandeja_hechos h where h.tanda = v_tanda::uuid and not h.solo);
end $$;
SQL

mide_todo() {  # mide_todo <cuántos, para decirlo> <llamadas de leer que se admiten>
  local f="$TMP/m$1"
  echo "== $1. Leer por partes, con el reloj de producción ($PROD_RELOJ_LEER ms; cada llamada, no más de $PROD_LLAMADA_MS ms)"
  pide "$f-leer.out" "set local vol.ms = '$PROD_RELOJ_LEER'; set local statement_timeout = 0; $(cat "$TMP/leer.sql")"
  if [ -z "$(dato "$f-leer.out" llamadas)" ]; then echo "FALLA: leer no terminó: $(grep -m1 -iE 'error|cancel' "$f-leer.out" | cut -c1-200)"; malos=1; else
    echo "     ($(dato "$f-leer.out" tarjetas) tarjetas y $(dato "$f-leer.out" grupos) grupos; la primera llamada recomienda $(dato "$f-leer.out" primera) y deja $(dato "$f-leer.out" pensando) «pensando»; $(dato "$f-leer.out" llamadas) llamadas, la peor de $(dato "$f-leer.out" peor) ms, $(dato "$f-leer.out" total) ms entre todas; $(dato "$f-leer.out" bytes) letras la primera respuesta)"
    [ "$(dato "$f-leer.out" peor)" -le "$PROD_LLAMADA_MS" ] && echo "ok   ninguna llamada de leer pasa de $PROD_LLAMADA_MS ms ($(dato "$f-leer.out" peor))" \
      || { echo "FALLA: una llamada de leer tardó $(dato "$f-leer.out" peor) ms (tope $PROD_LLAMADA_MS)"; malos=1; }
    [ "$(dato "$f-leer.out" llamadas)" -le "$2" ] && echo "ok   la Bandeja entera, en $2 llamadas o menos ($(dato "$f-leer.out" llamadas))" \
      || { echo "FALLA: la Bandeja entera pidió $(dato "$f-leer.out" llamadas) llamadas (se admiten $2; el número depende de la carga de la máquina: si ninguna llamada pasó de $PROD_LLAMADA_MS ms, córrelo otra vez con la máquina libre antes de darlo por un retroceso)"; malos=1; }
    revisa "cada tarjeta se recomienda una vez: todas, ninguna dos veces, nada queda por pedir" \
      "$(dato "$f-leer.out" tarjetas) recomendadas, 0 dos veces, faltan 0" \
      "$(dato "$f-leer.out" recomendadas) recomendadas, $(dato "$f-leer.out" dobles) dos veces, faltan $(dato "$f-leer.out" faltan)"
    # (23-dic, C-F43) los cargos de los gastos sin foto: quince que cuadran y los que llevan su aviso de «se parece»
    [ "$(dato "$f-leer.out" sin_foto)" -ge 15 ] && echo "ok   las tarjetas de los cargos con un gasto de Operaciones sin foto salen con lo suyo ($(dato "$f-leer.out" sin_foto))" \
      || { echo "FALLA: solo $(dato "$f-leer.out" sin_foto) tarjetas salieron con su gasto de Operaciones sin foto (se esperan 15 o más: ¿entró la semilla de los gastos sin foto?)"; malos=1; }
    # (23-dic, C-F44) los gastos cuyo cargo ya estaba registrado: los renglones de los cuatro contestados en la semilla (tres unidos
    # y el «son dos compras») y los cuatro avisos (otra obra, otro CO, y los dos gastos de un mismo cargo), en la lectura entera
    revisa "la lectura entera trae los renglones de los gastos unidos a su cargo ya registrado y los avisos de los que se preguntan" \
      "4 renglones, 4 avisos" "$(dato "$f-leer.out" uniones) renglones, $(dato "$f-leer.out" avisos) avisos"
  fi
  echo "== $1. La regla del gasto sin foto: una vez para todos (lo que la lectura enseña) y de uno en uno (lo que se registra)"
  pide "$f-regla.out" "set local statement_timeout = 0; $(cat "$TMP/regla.sql")"
  if [ -z "$(dato "$f-regla.out" pendientes)" ]; then echo "FALLA: la regla no terminó: $(grep -m1 -iE 'error|cancel' "$f-regla.out" | cut -c1-200)"; malos=1; else
    echo "     ($(dato "$f-regla.out" cuadran) cargos cuadran con un gasto sin foto, $(dato "$f-regla.out" unicos) de ellos solos; $(dato "$f-regla.out" con_algo) tarjetas con algo que decir; para todos a la vez, $(dato "$f-regla.out" lote_ms) ms; de uno en uno, $(dato "$f-regla.out" uno_ms) ms cada cargo)"
    revisa "la regla calculada una vez para todos dice lo mismo que mirada cargo a cargo" \
      "$(dato "$f-regla.out" pendientes) cargos y depósitos, 0 distintos" "$(dato "$f-regla.out" pendientes) cargos y depósitos, $(dato "$f-regla.out" distintos) distintos"
    [ "$(dato "$f-regla.out" cuadran)" -ge 12 ] && [ "$(dato "$f-regla.out" unicos)" = 6 ] && [ "$(dato "$f-regla.out" con_algo)" -ge 20 ] \
      && echo "ok   la semilla de los gastos sin foto está: cuadran $(dato "$f-regla.out" cuadran), solos $(dato "$f-regla.out" unicos), con algo que decir $(dato "$f-regla.out" con_algo)" \
      || { echo "FALLA: la semilla de los gastos sin foto no hace lo que dice: cuadran $(dato "$f-regla.out" cuadran) (12 o más), solos $(dato "$f-regla.out" unicos) (los seis de la semilla), con algo que decir $(dato "$f-regla.out" con_algo) (20 o más)"; malos=1; }
    [ "$(dato "$f-regla.out" lote_ms)" -le "$PROD_RELOJ_LEER" ] && echo "ok   la regla para todos a la vez cabe en el reloj de leer ($(dato "$f-regla.out" lote_ms) ms de $PROD_RELOJ_LEER)" \
      || { echo "FALLA: la regla para todos a la vez tardó $(dato "$f-regla.out" lote_ms) ms: no cabe en el reloj de leer ($PROD_RELOJ_LEER ms), y va en cada llamada"; malos=1; }
    # (23-dic, C-F44) la regla del gasto cuyo cargo YA estaba registrado: va en la lectura entera y en cada pasada de la rutina
    echo "     (C-F44: la regla del gasto cuyo cargo ya estaba registrado, $(dato "$f-regla.out" eb_ms) ms: uniría sola $(dato "$f-regla.out" eb_unir) y pregunta $(dato "$f-regla.out" eb_avisos): $(dato "$f-regla.out" eb_por))"
    revisa "la regla del gasto cuyo cargo ya estaba registrado: los tres que dicen lo mismo se unen solos; los demás se preguntan, cada uno por lo suyo" \
      "3 solos; dos_gastos,dos_gastos,otra_obra,otro_co" "$(dato "$f-regla.out" eb_unir) solos; $(dato "$f-regla.out" eb_por)"
    [ -n "$(dato "$f-regla.out" eb_ms)" ] && [ "$(dato "$f-regla.out" eb_ms)" -le "$PROD_RELOJ_LEER" ] && echo "ok   esa regla cabe en el reloj de leer ($(dato "$f-regla.out" eb_ms) ms de $PROD_RELOJ_LEER)" \
      || { echo "FALLA: la regla del gasto cuyo cargo ya estaba registrado tardó $(dato "$f-regla.out" eb_ms) ms: no cabe en el reloj de leer ($PROD_RELOJ_LEER ms), y va en la lectura entera y en cada pasada de la rutina"; malos=1; }
  fi
  echo "== $1. Leer con el reloj de fábrica, como lo llama la pantalla (se informa; nunca más de 4 s en el banco)"
  local t0 t1 ms
  t0=$(date +%s%N)
  pide "$f-fabrica.out" "select 'R recomendadas=' || (select count(*) from jsonb_each(l->'tarjetas') t where not (t.value ? 'pensando')) || ' R faltan=' || jsonb_array_length(l->'faltan') from (select fn_bandeja_leer('{}') as l offset 0) x"
  t1=$(date +%s%N); ms=$(( (t1 - t0) / 1000000 ))
  echo "     ($ms ms: recomienda $(dato "$f-fabrica.out" recomendadas) y deja $(dato "$f-fabrica.out" faltan) para la llamada siguiente)"
  [ -n "$(dato "$f-fabrica.out" recomendadas)" ] && [ "$ms" -le 4000 ] && echo "ok   leer con el reloj de fábrica contesta ($ms ms)" \
    || { echo "FALLA: leer con el reloj de fábrica: $ms ms $(grep -m1 -iE 'error|cancel' "$f-fabrica.out" | cut -c1-160)"; malos=1; }

  echo "== $1. Decidir el grupo más grande y deshacer su tanda, con su reloj de producción ($PROD_RELOJ_HACER ms)"
  pide "$f-grupo.out" "set local vol.ms = '$PROD_RELOJ_HACER'; set local statement_timeout = 0; $(cat "$TMP/grupo.sql")"
  if [ -z "$(dato "$f-grupo.out" llamadas)" ]; then echo "FALLA: el grupo no terminó: $(grep -m1 -iE 'error|cancel' "$f-grupo.out" | cut -c1-200)"; malos=1; else
    echo "     ($(dato "$f-grupo.out" grupo | tr '_' ' '), $(dato "$f-grupo.out" n) cargos: $(dato "$f-grupo.out" llamadas) llamadas para decidirlo, la peor de $(dato "$f-grupo.out" peor) ms; $(dato "$f-grupo.out" llamadas2) para deshacerlo, la peor de $(dato "$f-grupo.out" peor2) ms)"
    revisa "el grupo entero queda contestado (registrado, o dicho por qué no) en una sola tanda, y lo registrado se deshace entero" \
      "$(dato "$f-grupo.out" n) contestados, 1 tanda, $(dato "$f-grupo.out" registrados) deshechos" \
      "$(dato "$f-grupo.out" contestados) contestados, $(dato "$f-grupo.out" tandas) tanda, $(dato "$f-grupo.out" deshechos) deshechos"
    [ "$(dato "$f-grupo.out" registrados)" -ge 20 ] && echo "ok   se registraron $(dato "$f-grupo.out" registrados) de $(dato "$f-grupo.out" n) (los demás: $(dato "$f-grupo.out" quedan), con su porqué)" \
      || { echo "FALLA: del grupo de $(dato "$f-grupo.out" n) solo se registraron $(dato "$f-grupo.out" registrados)"; malos=1; }
    [ "$(dato "$f-grupo.out" peor)" -le "$PROD_LLAMADA_MS" ] && [ "$(dato "$f-grupo.out" peor2)" -le "$PROD_LLAMADA_MS" ] \
      && echo "ok   ninguna llamada de decidir ni de deshacer pasa de $PROD_LLAMADA_MS ms ($(dato "$f-grupo.out" peor) y $(dato "$f-grupo.out" peor2))" \
      || { echo "FALLA: decidir o deshacer el grupo: una llamada de $(dato "$f-grupo.out" peor) / $(dato "$f-grupo.out" peor2) ms (tope $PROD_LLAMADA_MS)"; malos=1; }
  fi

  echo "== $1. La rutina que registra sola, con una regla en el comercio de gasolina con más cargos ($PROD_RELOJ_HACER ms)"
  pide "$f-solo.out" "set local vol.ms = '$PROD_RELOJ_HACER'; set local statement_timeout = 0; $(cat "$TMP/solo.sql")"
  if [ -z "$(dato "$f-solo.out" llamadas)" ]; then echo "FALLA: la rutina no terminó: $(grep -m1 -iE 'error|cancel' "$f-solo.out" | cut -c1-200)"; malos=1; else
    echo "     ($(dato "$f-solo.out" grupo | tr '_' ' '), $(dato "$f-solo.out" n) cargos que ya esperaban y 25 que llegan después: $(dato "$f-solo.out" llamadas) llamadas, la peor de $(dato "$f-solo.out" peor) ms; entraron solos $(dato "$f-solo.out" registrados))"
    revisa "los cargos de ese comercio que ya esperaban cuando se puso la regla NO entran solos" "0" "$(dato "$f-solo.out" antes)"
    # (23-dic, C-F43) y los que cuadran solos con su gasto de Operaciones sin foto, sí: todos, en esa primera pasada
    [ "$(dato "$f-solo.out" sf_unicos)" = 6 ] && [ "$(dato "$f-solo.out" sf_solos)" = "$(dato "$f-solo.out" sf_unicos)" ] \
      && echo "ok   los cargos que cuadran solos con su gasto de Operaciones sin foto entran solos ($(dato "$f-solo.out" sf_solos) de $(dato "$f-solo.out" sf_unicos))" \
      || { echo "FALLA: de los $(dato "$f-solo.out" sf_unicos) cargos que cuadran solos con su gasto sin foto (se esperan los seis de la semilla) entraron $(dato "$f-solo.out" sf_solos)"; malos=1; }
    # (23-dic, C-F44) y los gastos que dicen lo mismo que su cargo ya registrado se unen en esa pasada, sin un asiento más
    revisa "la rutina une sola los gastos que dicen lo mismo que su cargo ya registrado: los tres, sin un asiento de más, y no queda ninguno por unir" \
      "3 de 3, 0 asientos de más, quedan 0" "$(dato "$f-solo.out" eb_unidos) de $(dato "$f-solo.out" eb_unir), $(dato "$f-solo.out" eb_asientos) asientos de más, quedan $(dato "$f-solo.out" eb_quedan)"
    echo "     (esa pasada —la que registra los que cuadran solos y une esos tres, con el reloj de fábrica—: $(dato "$f-solo.out" primera_ms) ms)"
    revisa "la rutina termina («completo»)" "true" "$(dato "$f-solo.out" completo)"
    revisa "y registra los 25 que llegaron después" "25" "$(dato "$f-solo.out" registrados)"
    [ "$(dato "$f-solo.out" registrados)" -ge 1 ] && [ "$(dato "$f-solo.out" peor)" -le "$PROD_LLAMADA_MS" ] \
      && echo "ok   ninguna llamada de la rutina pasa de $PROD_LLAMADA_MS ms ($(dato "$f-solo.out" peor))" \
      || { echo "FALLA: la rutina: $(dato "$f-solo.out" registrados) registrados, una llamada de $(dato "$f-solo.out" peor) ms (tope $PROD_LLAMADA_MS)"; malos=1; }
    # (14-dic, C-F31) «aplicar a los que esperan» en esa regla
    echo "     (aplicar la regla a los $(dato "$f-solo.out" esp_esperaban) que ya esperaban: $(dato "$f-solo.out" esp_llamadas) llamadas, la peor de $(dato "$f-solo.out" esp_peor) ms; entraron $(dato "$f-solo.out" esp_registrados))"
    revisa "aplicar la regla a los que esperan: cada uno contestado (registrado, o dicho por qué no), en una sola tanda" \
      "$(dato "$f-solo.out" esp_esperaban) contestados, 1 tanda" "$(dato "$f-solo.out" esp_contestados) contestados, $(dato "$f-solo.out" esp_tandas) tanda"
    [ "$(dato "$f-solo.out" esp_registrados)" -ge 1 ] && [ "$(dato "$f-solo.out" esp_peor)" -le "$PROD_LLAMADA_MS" ] \
      && echo "ok   ninguna llamada de aplicar la regla pasa de $PROD_LLAMADA_MS ms ($(dato "$f-solo.out" esp_peor))" \
      || { echo "FALLA: aplicar la regla: $(dato "$f-solo.out" esp_registrados) registrados, una llamada de $(dato "$f-solo.out" esp_peor) ms (tope $PROD_LLAMADA_MS)"; malos=1; }
  fi

  echo "== $1. El control de la capa"
  t0=$(date +%s%N)
  pide "$f-control.out" "select 'R rojos=' || count(*) filter (where not ok and nivel = 'cuadre') || ' R filas=' || count(*) from fn_bandeja_control()"
  t1=$(date +%s%N); ms=$(( (t1 - t0) / 1000000 ))
  revisa "ningún cuadre de la Bandeja en rojo" "0" "$(dato "$f-control.out" rojos)"
  [ "$ms" -le "$PROD_LLAMADA_MS" ] && echo "ok   el control contesta en $ms ms" || { echo "FALLA: el control tardó $ms ms (tope $PROD_LLAMADA_MS)"; malos=1; }
}

# (24-dic, C-F47) EL CARGO QUE ES LA SUMA DE VARIOS GASTOS (ver arriba): dos montajes, cada uno en su copia de la base de la semilla
cat > "$TMP/lleno-obras.sql" <<'SQL'
\set ON_ERROR_STOP 1
insert into proyectos (id, tipo, nombre, cliente, estado) values
  ('zzv17-lleno-a', 'residencial', 'ZZ VOLUMEN Lleno A', 'ZZ Volumen Cliente LLC', 'ejecucion'),
  ('zzv17-lleno-b', 'residencial', 'ZZ VOLUMEN Lleno B', 'ZZ Volumen Cliente LLC', 'ejecucion'),
  ('zzv17-lleno-c', 'residencial', 'ZZ VOLUMEN Lleno C', 'ZZ Volumen Cliente LLC', 'ejecucion') on conflict (id) do nothing;
insert into cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
values ('2100-9916', 'c17-volumen: tarjeta de los grupos', 'c17-volumen card', 'pasivo', 'haber', true, 'prohibida', 'prohibida') on conflict (codigo) do nothing;
select fn_tarjeta_alta('9916', '2100-9916', 'c17-volumen: tarjeta de los grupos') is not null as tarjeta;
select count(*) as mapeos from (select fn_mapeo_categoria('material', '5100') union all select fn_mapeo_metodo_pago('credito', 'tarjeta')) z;
SQL
cat > "$TMP/lleno.sql" <<'SQL'
\set ON_ERROR_STOP 1
select set_config('vol.d0', :'d0', false) is not null as a, set_config('vol.d1', :'d1', false) is not null as b,
       set_config('vol.c0', :'c0', false) is not null as c, set_config('vol.c1', :'c1', false) is not null as d;
do $$
declare
  c_d0 int := current_setting('vol.d0')::int; c_d1 int := current_setting('vol.d1')::int;   -- los días de gastos (0 es ayer)
  c_c0 int := current_setting('vol.c0')::int; c_c1 int := current_setting('vol.c1')::int;   -- los cargos
  v_d text := (select id::text from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1);
  v_hoy date := fn_fecha_miami(now()) - 1; v_n int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', v_d, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  perform set_config('request.jwt.claim.sub', v_d, true);
  -- ocho gastos sin foto por tienda y día, en seis tiendas y tres obras (los montos, revueltos: en progresión saldrían sumas por todas partes)
  insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, num_recibo)
  overriding system value
  select -171000000 - ((d * 6 + t) * 8 + k), 'zzv17-lleno-' || (array['a', 'b', 'c'])[1 + (d + t + k) % 3], null,
         round((20 + (('x' || substr(md5('gasto ' || ((d * 6 + t) * 8 + k)), 1, 7))::bit(28)::int % 48000) / 100.0)::numeric, 2),
         'ZZ Grupo ' || (array['Alamo', 'Bruma', 'Cobre', 'Duna', 'Espiga', 'Fresno'])[1 + t] || ' Supply', 'c17-volumen: grupo lleno', 'sin_foto',
         v_d::uuid, (v_hoy - d + time '12:00') at time zone 'America/New_York', v_hoy - d, 'material', 'credito', null, null
    from generate_series(c_d0, c_d1) d cross join generate_series(0, 5) t cross join generate_series(0, 7) k;
  get diagnostics v_n = row_count;
  -- los cargos de esas tiendas: cuarenta al día; uno de cada diez es la suma de tres gastos de un grupo
  for i in 0 .. (c_c1 - c_c0) / 500 loop
    perform fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '2100-9916', 'nombre', 'Plaid · c17-volumen · grupos ' || c_c0 || '-' || i, 'filas',
      (select jsonb_agg(jsonb_build_object('id', 'ZZV17-LL-' || g, 'fecha', x.f::text, 'plaid_monto', coalesce(case when g % 10 = 0 then
                 (select sum(r.total) from recibos r where r.id in (-171000000 - ((x.dd * 6 + x.t) * 8 + 1), -171000000 - ((x.dd * 6 + x.t) * 8 + 4), -171000000 - ((x.dd * 6 + x.t) * 8 + 6))) end,
                 round((25 + (('x' || substr(md5('cargo ' || g), 1, 7))::bit(28)::int % 90000) / 100.0)::numeric, 2))::text,
               'descripcion', 'ZZ GRUPO ' || (array['ALAMO', 'BRUMA', 'COBRE', 'DUNA', 'ESPIGA', 'FRESNO'])[1 + x.t] || ' SUPPLY 0042 OCALA FL', 'tipo', 'DEBIT', 'pendiente', false))
         from generate_series(c_c0 + i * 500, least(c_c0 + i * 500 + 499, c_c1)) g
        cross join lateral (select least(g / 40, c_d1) as dd, (g / 10) % 6 as t, v_hoy - least(g / 40, c_d1) as f) x)));
  end loop;
  raise notice 'LLENO % gastos y % cargos más', v_n, c_c1 - c_c0 + 1;
end $$;
SQL
cat > "$TMP/lleno-mide.sql" <<'SQL'
do $$
declare
  t0 timestamptz; v_ms int; v_t int; v_c int; v_r int; v_l int; v_f int; v_n int; v_p int; v_uno uuid; v_rec bigint; v_ln int; v_rc int; v_su int;
begin
  -- (siete preguntas antes de medir: desde la sexta de la misma sesión, la base puede cambiar de plan)
  for i in 1 .. 7 loop perform * from fn_bandeja_suma((select array[m.id] from movimientos_banco m where m.id_externo = 'ZZV17-LL-10')); end loop;
  for i in 1 .. 3 loop
    t0 := clock_timestamp();
    select count(*), count(distinct s.movimiento) filter (where m.id_externo ~ '^ZZV17-LL-.*0$') into v_n, v_p
      from fn_bandeja_suma(null, null, false) s join movimientos_banco m on m.id = s.movimiento;
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_t := least(v_ms, v_t);
    select s.movimiento, (s.partes->0->>'recibo')::bigint into v_uno, v_rec from fn_bandeja_suma(null, null, false) s join movimientos_banco m on m.id = s.movimiento
     where m.id_externo = 'ZZV17-LL-10' limit 1;
    t0 := clock_timestamp(); perform * from fn_bandeja_suma(array[v_uno]);
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_c := least(v_ms, v_c);
    t0 := clock_timestamp(); perform * from fn_bandeja_suma(null, v_rec);
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_r := least(v_ms, v_r);
    t0 := clock_timestamp(); v_ln := (select count(*) from jsonb_object_keys(fn_bandeja_sin_foto_lote(null)->'sumas'));
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_l := least(v_ms, v_l);
    t0 := clock_timestamp();
    select count(*) filter (where not t.value ? 'pensando') into v_rc from jsonb_each(fn_bandeja_leer('{}')->'tarjetas') t;
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_f := least(v_ms, v_f);
  end loop;
  raise notice 'R todos_ms=% R sumas=% R plantados=% R cargo_ms=% R recibo_ms=% R lote_ms=% R lote=% R fabrica_ms=% R recomendadas=%', v_t, v_n, v_p, v_c, v_r, v_l, v_ln, v_f, v_rc;
end $$;
SQL
cat > "$TMP/numero.sql" <<'SQL'
\set ON_ERROR_STOP 1
do $$
declare
  v_d text := (select id::text from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1);
  v_hoy date := fn_fecha_miami(now()) - 1; v_n int; r record;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', v_d, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  perform set_config('request.jwt.claim.sub', v_d, true);
  insert into recibos (id, proyecto_id, ruta, total, proveedor, notas, estado, autor_id, creado, fecha, categoria, metodo_pago, ultimos4, num_recibo)
  overriding system value
  -- (a) la tienda que pone el número de cuenta del cliente en todos sus recibos: cinco al día, 150 días (750 recibos con el mismo «número»)
  select -172000000 - (d * 5 + k), 'zzv17-lleno-' || (array['a', 'b', 'c'])[1 + (d + k) % 3], null,
         round((20 + (('x' || substr(md5('cuenta ' || (d * 5 + k)), 1, 7))::bit(28)::int % 48000) / 100.0)::numeric, 2), 'ZZ Cuenta Unica Supply',
         'c17-volumen: el mismo numero', 'sin_foto', v_d::uuid, (v_hoy - d + time '12:00') at time zone 'America/New_York', v_hoy - d, 'material', 'credito', null, 'ACCT 5601'
    from generate_series(0, 149) d cross join generate_series(0, 4) k
  union all
  -- (b) veinte tiendas con su número de pedido abierto: ocho recibos de hace más de cincuenta días y dos de esta semana
  select -172100000 - (t * 10 + k), 'zzv17-lleno-' || (array['a', 'b', 'c'])[1 + (t + k) % 3], null,
         round((600 + (('x' || substr(md5('pedido ' || (t * 10 + k)), 1, 7))::bit(28)::int % 40000) / 100.0)::numeric, 2),
         'ZZ Pedido ' || (array['Arce', 'Boj', 'Cedro', 'Drago', 'Encina', 'Fresa', 'Granado', 'Haya', 'Iroko', 'Jara', 'Kaki', 'Laurel', 'Mango', 'Nogal', 'Olmo', 'Pino', 'Quejigo', 'Roble', 'Sauce', 'Tejo'])[1 + t] || ' Supply',
         'c17-volumen: el mismo numero', 'sin_foto', v_d::uuid, (x.f + time '12:00') at time zone 'America/New_York', x.f, 'material', 'credito', null, 'PO 77' || lpad(t::text, 2, '0')
    from generate_series(0, 19) t cross join generate_series(0, 9) k
   cross join lateral (select v_hoy - case when k < 8 then 55 + k * 3 else t % 5 + (k - 8) end as f) x;
  get diagnostics v_n = row_count;
  -- (c) sus cargos: 60 de la tienda (a), cada uno la suma de dos recibos de un día; 20 de las (b), cada uno la suma de los dos de esta semana
  perform fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', '2100-9916', 'nombre', 'Plaid · c17-volumen · mismo numero', 'filas',
    (select jsonb_agg(z.fila) from (
       select jsonb_build_object('id', 'ZZV17-NU-A' || lpad(g::text, 2, '0'), 'fecha', (v_hoy - g)::text, 'plaid_monto', (select sum(r2.total) from recibos r2 where r2.id in (-172000000 - (g * 5 + g % 5), -172000000 - (g * 5 + (g + 2) % 5)))::text,
                                 'descripcion', 'ZZ CUENTA UNICA SUPPLY 0042 OCALA FL', 'tipo', 'DEBIT', 'pendiente', false) as fila from generate_series(0, 59) g
       union all
       select jsonb_build_object('id', 'ZZV17-NU-B' || lpad(t::text, 2, '0'), 'fecha', (v_hoy - t % 5)::text, 'plaid_monto', (select sum(r2.total) from recibos r2 where r2.id in (-172100000 - (t * 10 + 8), -172100000 - (t * 10 + 9)))::text,
                                 'descripcion', upper((select r2.proveedor from recibos r2 where r2.id = -172100000 - (t * 10 + 8))) || ' 0042 OCALA FL', 'tipo', 'DEBIT', 'pendiente', false) from generate_series(0, 19) t) z)));
  -- y uno de cada cinco, ya registrado a mano (con su porqué, en Banco), como un gasto suelto
  for r in select m.id from movimientos_banco m where m.id_externo like 'ZZV17-NU-%' and right(m.id_externo, 1)::int % 5 = 0 order by m.id_externo loop
    perform fn_banco_clasificar(r.id, '[{"cuenta": "5100", "proyecto_id": "zzv17-lleno-a"}]'::jsonb, 'c17-volumen: registrado a mano');
  end loop;
  raise notice 'NUMERO % gastos y 80 cargos (16 ya registrados a mano)', v_n;
end $$;
SQL
cat > "$TMP/numero-mide.sql" <<'SQL'
do $$
declare
  t0 timestamptz; v_ms int; v_p int; v_r int; v_c int; v_u int; v_e int; v_np int; v_nr int; v_f int; v_d int; v_av int; v_mc int; v_mr int; v_nq int;
begin
  -- (siete preguntas antes de medir: desde la sexta de la misma sesión, la base puede cambiar de plan)
  for i in 1 .. 7 loop perform * from fn_bandeja_suma((select array[m.id] from movimientos_banco m where m.id_externo = 'ZZV17-NU-A01')); end loop;
  for i in 1 .. 3 loop
    drop table if exists _p; drop table if exists _r;
    t0 := clock_timestamp(); create temp table _p on commit drop as select s.* from fn_bandeja_suma(null, null, false) s;
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_p := least(v_ms, v_p);
    t0 := clock_timestamp(); create temp table _r on commit drop as select s.* from fn_bandeja_suma(null, null, true) s;
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_r := least(v_ms, v_r);
    t0 := clock_timestamp(); perform * from fn_bandeja_suma((select array[m.id] from movimientos_banco m where m.id_externo = 'ZZV17-NU-A01'));
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_c := least(v_ms, v_c);
    t0 := clock_timestamp(); perform * from fn_bandeja_suma(null, -172000000);
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_u := least(v_ms, v_u);
    -- (los avisos de los que ya se registraron a mano: van en la lectura entera y en cada pasada de la rutina)
    t0 := clock_timestamp(); v_av := (select count(*) from jsonb_array_elements(fn_bandeja_en_banco('{}'::jsonb)->'avisos') x where x->>'por' = 'suma');
    v_ms := (extract(epoch from clock_timestamp() - t0) * 1000)::int; v_e := least(v_ms, v_e);
  end loop;
  create temp table _t on commit drop as select z.*, m.id_externo from (select * from _p union all select * from _r) z join movimientos_banco m on m.id = z.movimiento;
  select count(distinct id_externo) filter (where registrado is null and id_externo like 'ZZV17-NU-%'), count(distinct id_externo) filter (where registrado is not null and id_externo like 'ZZV17-NU-%'),
         count(distinct id_externo) filter (where id_externo like 'ZZV17-NU-B%' and clase = 'factura'), count(distinct id_externo) filter (where id_externo like 'ZZV17-NU-A%' and clase = 'dia')
    into v_np, v_nr, v_f, v_d from _t;
  -- las tres maneras de preguntar: cargo a cargo, y recibo a recibo (los de las sumas y cuarenta que no están en ninguna)
  create temp table _c on commit drop as select s.* from movimientos_banco m cross join lateral fn_bandeja_suma(array[m.id]) s where m.id_externo like 'ZZV17-NU-%';
  select count(*) into v_mc from (
    (select movimiento, partes::text, clase, entera, lejos, otro, entero::text from _t where id_externo like 'ZZV17-NU-%' except select movimiento, partes::text, clase, entera, lejos, otro, entero::text from _c)
    union all (select movimiento, partes::text, clase, entera, lejos, otro, entero::text from _c except select movimiento, partes::text, clase, entera, lejos, otro, entero::text from _t)) z;
  create temp table _q on commit drop as select distinct (y->>'recibo')::bigint as id from _t cross join lateral jsonb_array_elements(_t.partes) y where _t.id_externo like 'ZZV17-NU-%';
  insert into _q select r.id from recibos r where r.id between -172199999 and -172000000 and not exists (select 1 from _q where _q.id = r.id) order by md5(r.id::text) limit 40;
  create temp table _z on commit drop as select q.id as por, s.movimiento, s.partes from _q q cross join lateral fn_bandeja_suma(null, q.id) s;
  select count(*) into v_mr from (
    (select _t.movimiento, _t.partes::text, (y->>'recibo')::bigint from _t cross join lateral jsonb_array_elements(_t.partes) y where _t.id_externo like 'ZZV17-NU-%' except select movimiento, partes::text, por from _z)
    union all (select movimiento, partes::text, por from _z except select _t.movimiento, _t.partes::text, (y->>'recibo')::bigint from _t cross join lateral jsonb_array_elements(_t.partes) y)) z;
  select count(*) into v_nq from _q;
  raise notice 'R pend_ms=% R reg_ms=% R cargo_ms=% R recibo_ms=% R avisos_ms=% R pend=% R reg=% R factura=% R dia=% R avisos=% R mal_cargo=% R mal_recibo=% R recibos=%',
    v_p, v_r, v_c, v_u, v_e, v_np, v_nr, v_f, v_d, v_av, v_mc, v_mr, v_nq;
end $$;
SQL
cat > "$TMP/numero-foto.sql" <<'SQL'
do $$
declare
  t0 timestamptz; v_a int; v_b int; v_ea text; v_eb text;
begin
  -- como al guardar en la app: la foto llega y el puente de c3 decide en el mismo guardado
  t0 := clock_timestamp();
  update recibos set ruta = 'recibos/c17-volumen/numero-250.jpg', estado = 'leido', ultimos4 = '9916' where id = -172000250;
  set constraints trg_puente_recibos_despues immediate;
  v_a := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
  set constraints trg_puente_recibos_despues deferred;
  t0 := clock_timestamp();
  update recibos set ruta = 'recibos/c17-volumen/numero-253.jpg', estado = 'leido', ultimos4 = '9916' where id = -172000253;
  set constraints trg_puente_recibos_despues immediate;
  v_b := (extract(epoch from clock_timestamp() - t0) * 1000)::int;
  select d.estado || '/' || coalesce(d.codigo, '-') into v_ea from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-172000250';
  select d.estado || '/' || coalesce(d.codigo, '-') into v_eb from puente_documentos d where d.tabla = 'recibos' and d.documento_id = '-172000253';
  raise notice 'R foto_ms=% R foto=% R otra_ms=% R otra=%', v_a, v_ea, v_b, v_eb;
end $$;
SQL
tope() {  # tope <descripción> <tope en ms> <lo que tardó>
  if [ -n "$3" ] && [ "$3" -le "$2" ]; then echo "ok   $1 ($3 ms de $2)"; else echo "FALLA: $1: tardó «$3» ms (tope $2)"; malos=1; fi
}
copia_suma() {  # la copia limpia, con las obras y la tarjeta de estos montajes
  su_psql -d postgres -c "drop database if exists \"$BD_SUMA\" with (force)" > "$TMP/clon-suma.out" 2>&1 \
    && su_psql -d postgres -c "create database \"$BD_SUMA\" template \"$BD_PRINCIPAL\" owner editor_sql" >> "$TMP/clon-suma.out" 2>&1 \
    && su_psql -d postgres -c "grant create on database \"$BD_SUMA\" to editor_sql" >> "$TMP/clon-suma.out" 2>&1 \
    || { tail -n 5 "$TMP/clon-suma.out"; echo "FALLÓ la copia $BD_SUMA" >&2; exit 2; }
  ed -f "$TMP/lleno-obras.sql" > "$TMP/lleno-obras.out" 2>&1 || { tail -n 12 "$TMP/lleno-obras.out"; echo "FALLÓ la carga de las obras de C-F47" >&2; exit 2; }
}
casa() {  # y «Casar otra vez», como el dueño, hasta que diga que terminó (en cada toque se corta sola a los 5 s)
  ed -c "analyze" > /dev/null 2>&1
  local k
  for k in 1 2 3 4 5 6 7 8 9 10; do
    ed -c "begin; $APP" -c "select 'R completo=' || (fn_banco_casar_todo()->>'completo')" -c "commit;" > "$TMP/casa.out" 2>&1
    [ "$(dato "$TMP/casa.out" completo)" = "false" ] || break
  done
  [ "$(dato "$TMP/casa.out" completo)" = "true" ] || { tail -n 5 "$TMP/casa.out"; echo "FALLÓ «Casar otra vez» en los montajes de la suma" >&2; exit 2; }
  ed -c "analyze" > /dev/null 2>&1
}
llena() {  # llena <primer día> <último día> <primer cargo> <último cargo>
  ed -v d0="$1" -v d1="$2" -v c0="$3" -v c1="$4" -f "$TMP/lleno.sql" > "$TMP/lleno$2.out" 2>&1 \
    || { tail -n 12 "$TMP/lleno$2.out"; echo "FALLÓ la carga de los grupos llenos" >&2; exit 2; }
  casa
}
mide_lleno() {  # mide_lleno <nombre> <las sumas puestas> <tope de la regla> <tope del lote> <tope de abrir la Bandeja>
  local f="$TMP/$1"
  pide "$f.out" "set local statement_timeout = '120s'; $(cat "$TMP/lleno-mide.sql")"
  if [ -z "$(dato "$f.out" todos_ms)" ]; then echo "FALLA: la regla de la suma no contestó: $(grep -m1 -iE 'error|cancel' "$f.out" | cut -c1-200)"; malos=1; return; fi
  echo "     ($(dato "$f.out" sumas) sumas encontradas; el lote trae $(dato "$f.out" lote) cargos con su suma; abrir la Bandeja con el reloj de fábrica recomienda $(dato "$f.out" recomendadas))"
  revisa "los cargos que son la suma de tres gastos de un grupo lleno salen todos" "$2" "$(dato "$f.out" plantados)"
  tope "la regla de la suma, para todos los cargos a la vez" "$3" "$(dato "$f.out" todos_ms)"
  tope "la regla para un cargo solo (al registrarlo)" "$PROD_LLAMADA_MS" "$(dato "$f.out" cargo_ms)"
  tope "la regla para un recibo solo (al guardar su foto)" "$PROD_LLAMADA_MS" "$(dato "$f.out" recibo_ms)"
  tope "el lote de la lectura (los gastos sin foto y las sumas)" "$4" "$(dato "$f.out" lote_ms)"
  tope "abrir la Bandeja con el reloj de fábrica" "$5" "$(dato "$f.out" fabrica_ms)"
}
montajes_suma() {
  local BD="$BD_SUMA" f
  echo "== (C-F47) Ocho gastos por tienda y día: diez días, 480 gastos y 150 cargos"
  copia_suma
  llena 0 9 1 150
  mide_lleno lleno-diez 15 "$PROD_LLAMADA_MS" "$PROD_LLAMADA_MS" 4000
  f="$TMP/lleno-leer"
  pide "$f.out" "set local vol.ms = '$PROD_RELOJ_LEER'; set local statement_timeout = 0; $(cat "$TMP/leer.sql")"
  if [ -z "$(dato "$f.out" llamadas)" ]; then echo "FALLA: leer no terminó: $(grep -m1 -iE 'error|cancel' "$f.out" | cut -c1-200)"; malos=1; else
    tope "con los grupos llenos, leer por partes: la llamada más lenta" "$PROD_LLAMADA_MS" "$(dato "$f.out" peor)"
    revisa "y ninguna tarjeta se recomienda dos veces" "0" "$(dato "$f.out" dobles)"
    echo "     (se informa: en $(dato "$f.out" llamadas) llamadas recomienda $(dato "$f.out" recomendadas) de $(dato "$f.out" tarjetas) y quedan $(dato "$f.out" faltan); el lote apenas cabe en el reloj de leer, y con la capa de antes también)"
  fi
  echo "== (C-F47) El extremo: noventa días, 4.320 gastos y 1.000 cargos"
  llena 10 89 151 1000
  mide_lleno lleno-extremo 100 2000 4000 4000
  echo "== (C-F47) El mismo número de factura en muchos recibos: 950 gastos y 80 cargos"
  copia_suma
  ed -f "$TMP/numero.sql" > "$TMP/numero.out" 2>&1 || { tail -n 12 "$TMP/numero.out"; echo "FALLÓ la carga del mismo número de factura" >&2; exit 2; }
  casa
  f="$TMP/numero-mide"
  pide "$f.out" "set local statement_timeout = '120s'; $(cat "$TMP/numero-mide.sql")"
  if [ -z "$(dato "$f.out" pend_ms)" ]; then echo "FALLA: la regla de la suma no contestó: $(grep -m1 -iE 'error|cancel' "$f.out" | cut -c1-200)"; malos=1; else
    revisa "salen las ochenta sumas: por la factura cuando el número junta pocos recibos, y por el día cuando lo llevan todos" \
      "64 por registrar y 16 registradas a mano; 20 por la factura y 60 por el día" \
      "$(dato "$f.out" pend) por registrar y $(dato "$f.out" reg) registradas a mano; $(dato "$f.out" factura) por la factura y $(dato "$f.out" dia) por el día"
    revisa "la regla dice lo mismo para todos a la vez, cargo a cargo y recibo a recibo" "$(dato "$f.out" recibos) recibos mirados, 0 y 0 distintas" \
      "$(dato "$f.out" recibos) recibos mirados, $(dato "$f.out" mal_cargo) y $(dato "$f.out" mal_recibo) distintas"
    revisa "la Bandeja pregunta por las dieciséis registradas a mano" "16" "$(dato "$f.out" avisos)"
    tope "la regla para los cargos por registrar" "$PROD_LLAMADA_MS" "$(dato "$f.out" pend_ms)"
    tope "la regla para los ya registrados a mano" "$PROD_LLAMADA_MS" "$(dato "$f.out" reg_ms)"
    tope "la regla para un cargo solo" "$PROD_LLAMADA_MS" "$(dato "$f.out" cargo_ms)"
    tope "la regla para un recibo solo" "$PROD_LLAMADA_MS" "$(dato "$f.out" recibo_ms)"
    tope "los avisos de lo ya registrado a mano" "$PROD_LLAMADA_MS" "$(dato "$f.out" avisos_ms)"
  fi
  f="$TMP/numero-foto"
  pide "$f.out" "$(cat "$TMP/numero-foto.sql")"
  revisa "la foto de una parte de un cargo registrado a mano espera la respuesta; la de un gasto que no es de ninguno entra al libro" \
    "pendiente/en_suma y contabilizado/-" "$(dato "$f.out" foto) y $(dato "$f.out" otra)$(grep -m1 -iE 'error|cancel' "$f.out" | cut -c1-160)"
  tope "guardar la foto de esa parte" "$PROD_LLAMADA_MS" "$(dato "$f.out" foto_ms)"
  tope "guardar la foto del otro gasto" "$PROD_LLAMADA_MS" "$(dato "$f.out" otra_ms)"
  [ "${CONSERVAR:-0}" = "1" ] || su_psql -d postgres -c "drop database if exists \"$BD_SUMA\" with (force)" > /dev/null 2>&1
}
montajes_suma
if [ "${SOLO_SUMA:-0}" = "1" ]; then
  [ "$malos" = 0 ] && echo "TODO BIEN (solo los montajes de la suma: SOLO_SUMA=1)" || echo "ALGO FALLA"
  exit "$malos"
fi

echo "== El volumen: la Bandeja de Edgar (unos 400 pendientes)"
carga 1 1
echo "== Y los gastos de Operaciones sin foto, con sus cargos (23-dic, cierre de C-F43)"
siembra_sin_foto
mide_todo "Con $PEND" 6

echo "== El volumen: más del doble (unos 1,000 pendientes)"
carga 2 1.7
mide_todo "Con $PEND" 14

# (14-dic, C-F29, segunda revisión) LA BANDEJA DE UN CIERRE (ver arriba)
cat > "$TMP/cierre.sql" <<'SQL'
\set ON_ERROR_STOP 1
insert into proyectos (id, tipo, nombre, cliente, estado)
values ('zzv17-obra', 'residencial', 'ZZ VOLUMEN Obra', 'ZZ Volumen Cliente LLC', 'ejecucion') on conflict (id) do nothing;
-- la cuadrilla, en esa obra cada día del mes menos el domingo
insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas) overriding system value
select -9170000 - (g::date - date_trunc('month', fn_fecha_miami(now()))::date), g::date,
       (select id from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1), 'zzv17-obra', 7.5, 'c17-volumen'
  from generate_series(date_trunc('month', fn_fecha_miami(now()))::date, fn_fecha_miami(now()), interval '1 day') g
 where extract(dow from g) <> 0;
-- lo ya registrado: uno de cada tres cargos de las tiendas y de la gasolina (las tiendas, a la obra de ese día), como el dueño:
-- por la Bandeja, y uno de cada tres de esos por el camino de antes (la pantalla del banco)
do $$
declare
  v_d text := (select id::text from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1);
  x record; r jsonb; v_b int := 0; v_a int := 0; v_f int := 0; v_l jsonb;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', v_d, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  perform set_config('request.jwt.claim.sub', v_d, true);
  execute 'set local role authenticated';
  for x in select mb.id, mb.descripcion, row_number() over (order by mb.fecha, mb.id) as k
             from movimientos_banco mb
            where mb.estado = 'pendiente' and mb.id_externo like 'ZZV17-%' and mb.monto < 0
              and mb.descripcion ~ '^(THE HOME DEPOT|LOWES|CITY ELECTRIC|ZZ ELECTRIC WHOLESALE|SHELL|RACETRAC|WAWA)' loop
    continue when x.k % 3 <> 0;
    v_l := case when x.descripcion ~ '^(SHELL|RACETRAC|WAWA)' then '[{"cuenta": "6300"}]'::jsonb
                else '[{"cuenta": "5100", "proyecto_id": "zzv17-obra"}]'::jsonb end;
    begin
      if x.k % 9 = 0 then
        perform fn_banco_clasificar(x.id, v_l, 'c17-volumen: lo de antes');
        v_a := v_a + 1;
      else
        r := fn_bandeja_hacer(x.id, 'gasto', v_l->0, '{}'::jsonb);
        if coalesce((r->>'hecho')::boolean, false) then v_b := v_b + 1; else v_f := v_f + 1; end if;
      end if;
    exception when others then
      v_f := v_f + 1;
    end;
  end loop;
  raise notice 'CIERRE % por la Bandeja, % por el camino de antes, % no entraron; % pendientes', v_b, v_a, v_f,
    (select count(*) from movimientos_banco where estado = 'pendiente');
end $$;
-- la IA de antes: una cuenta de obra en lo que no la lleva (como la vio Edgar en el cierre de octubre y noviembre), en lo que sigue
-- esperando (después de registrar: así ninguna queda abierta por un registro, que es otra cosa —el aviso 90—)
insert into contador_propuestas (movimiento_id, fuente, propuesta, estado)
select mb.id, 'edgar', jsonb_build_object('lineas', jsonb_build_array(jsonb_build_object('cuenta', '5300')), 'motivo', 'c17-volumen', 'confianza', 0.9),
       'pendiente'
  from movimientos_banco mb
 where mb.estado = 'pendiente' and mb.id_externo like 'ZZV17-%' and mb.monto < 0
   and mb.descripcion ~ '^(SHELL|RACETRAC|WAWA|SUNPASS|GEICO|NETFLIX|KLARNA|AFFIRM|AFTERPAY|VERIZON|GOOGLE|MICROSOFT|APPLE)'
   and not exists (select 1 from contador_propuestas q where q.movimiento_id = mb.id and q.estado = 'pendiente');
SQL
# lo que propone, con la Bandeja de un cierre: las tiendas siguen con su obra de ese día; lo de la IA de antes que no la lleva, no
cat > "$TMP/cierre-mide.sql" <<'SQL'
do $$
declare
  l jsonb; v_t int; v_td int; v_i int; v_id int; v_a int; v_ad int;
begin
  l := fn_bandeja_leer('{"ms": 4000}');
  -- (las compras de un día con la cuadrilla en una sola obra: el domingo no trabaja)
  select count(*), count(*) filter (where t.value ? 'obra_dia') into v_t, v_td
    from jsonb_each(l->'tarjetas') t join movimientos_banco mb on mb.id::text = t.key
   where mb.descripcion ~ '^(THE HOME DEPOT|LOWES|CITY ELECTRIC|ZZ ELECTRIC WHOLESALE)' and mb.monto < 0
     and fn_bandeja_obra_del_dia(coalesce(mb.fecha_transaccion, mb.fecha)) is not null;
  select count(*) filter (where mb.descripcion !~ '^APPLE'), count(*) filter (where mb.descripcion !~ '^APPLE' and (t.value->'rec'->'datos' ? 'proyecto_id' or t.value ? 'obra_dia')),
         count(*) filter (where mb.descripcion ~ '^APPLE'), count(*) filter (where mb.descripcion ~ '^APPLE' and (t.value->'rec'->'datos' ? 'proyecto_id' or t.value ? 'obra_dia'))
    into v_i, v_id, v_a, v_ad
    from jsonb_each(l->'tarjetas') t join movimientos_banco mb on mb.id::text = t.key
   where exists (select 1 from contador_propuestas q where q.movimiento_id = mb.id and q.propuesta->>'motivo' = 'c17-volumen')
     and fn_bandeja_obra_del_dia(coalesce(mb.fecha_transaccion, mb.fecha)) is not null;
  raise notice 'R tiendas=% R tiendas_dia=% R ia=% R ia_obra=% R apple=% R apple_obra=% R faltan=%', v_t, v_td, v_i, v_id, v_a, v_ad, jsonb_array_length(l->'faltan');
end $$;
SQL
echo "== La Bandeja de un cierre: la cuadrilla en una sola obra cada día del mes y lo de antes ya registrado (C-F29, segunda revisión)"
ed -v ON_ERROR_STOP=1 -f "$TMP/cierre.sql" > "$TMP/cierre.out" 2>&1 \
  || { tail -n 12 "$TMP/cierre.out"; echo "FALLÓ la carga del cierre" >&2; exit 2; }
ed -c "analyze" > /dev/null 2>&1
echo "     ($(sed -n 's/^.*CIERRE //p' "$TMP/cierre.out"))"
f="$TMP/mcierre"
pide "$f-leer.out" "set local vol.ms = '$PROD_RELOJ_LEER'; set local statement_timeout = 0; $(cat "$TMP/leer.sql")"
if [ -z "$(dato "$f-leer.out" llamadas)" ]; then echo "FALLA: leer no terminó: $(grep -m1 -iE 'error|cancel' "$f-leer.out" | cut -c1-200)"; malos=1; else
  echo "     ($(dato "$f-leer.out" tarjetas) tarjetas y $(dato "$f-leer.out" grupos) grupos, $(dato "$f-leer.out" sin_foto) con su gasto de Operaciones sin foto; la primera llamada recomienda $(dato "$f-leer.out" primera); $(dato "$f-leer.out" llamadas) llamadas, la peor de $(dato "$f-leer.out" peor) ms, $(dato "$f-leer.out" total) ms entre todas)"
  [ "$(dato "$f-leer.out" peor)" -le "$PROD_LLAMADA_MS" ] && echo "ok   con la Bandeja de un cierre, ninguna llamada de leer pasa de $PROD_LLAMADA_MS ms ($(dato "$f-leer.out" peor))" \
    || { echo "FALLA: con la Bandeja de un cierre, una llamada de leer tardó $(dato "$f-leer.out" peor) ms (tope $PROD_LLAMADA_MS)"; malos=1; }
  revisa "con la Bandeja de un cierre, cada tarjeta se recomienda una vez: todas, ninguna dos veces, nada queda por pedir" \
    "$(dato "$f-leer.out" tarjetas) recomendadas, 0 dos veces, faltan 0" \
    "$(dato "$f-leer.out" recomendadas) recomendadas, $(dato "$f-leer.out" dobles) dos veces, faltan $(dato "$f-leer.out" faltan)"
fi
pide "$f-obra.out" "$(cat "$TMP/cierre-mide.sql")"
echo "     (en los días con la cuadrilla: de $(dato "$f-obra.out" tiendas) compras de las tiendas, $(dato "$f-obra.out" tiendas_dia) con la obra de ese día; de $(dato "$f-obra.out" ia) cargos con la cuenta de obra de la IA de antes, $(dato "$f-obra.out" ia_obra) con una obra)"
# (se informa: un comercio que la app no conoce —APPLE.COM/BILL, con un monto distinto cada vez en este volumen— con la cuenta de obra de
# la IA de antes sí lleva la obra de ese día; ninguna regla lo distingue de un proveedor nuevo)
echo "     (se informa: APPLE.COM/BILL, que no se reconoce por el nombre ni se repite por el mismo monto aquí, con la cuenta de obra de la IA de antes: $(dato "$f-obra.out" apple_obra) de $(dato "$f-obra.out" apple) con la obra de ese día)"
[ -n "$(dato "$f-obra.out" tiendas)" ] && [ "$(dato "$f-obra.out" tiendas)" -gt 0 ] \
  && [ $(( $(dato "$f-obra.out" tiendas_dia) * 10 )) -ge $(( $(dato "$f-obra.out" tiendas) * 9 )) ] \
  && echo "ok   las tiendas siguen con su obra de ese día ($(dato "$f-obra.out" tiendas_dia) de $(dato "$f-obra.out" tiendas))" \
  || { echo "FALLA: las tiendas con su obra de ese día: $(dato "$f-obra.out" tiendas_dia) de $(dato "$f-obra.out" tiendas) $(grep -m1 -iE 'error' "$f-obra.out" | cut -c1-160)"; malos=1; }
revisa "lo que la IA de antes proponía con una cuenta de obra y no la lleva (gasolina, peajes, el seguro, el teléfono, las plataformas, las compras a plazos): ninguno con una obra" \
  "0" "$(dato "$f-obra.out" ia_obra)"

echo "== c17-pruebas.sql entero sobre esa Bandeja"
t0=$(date +%s)
PGPASSWORD=editor_sql psql -X -q -1 -v ON_ERROR_STOP=1 -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U editor_sql -d "$BD" \
  -c '\o /dev/null' -f "$DOCS/c17-pruebas.sql" -c '\o' \
  -c "select 'R total=' || count(*) || ' R ok=' || count(*) filter (where ok) || ' R fallan=' || count(*) filter (where not ok) || ' R omitidas=' || count(*) filter (where ok is null) || ' R cuales=' || coalesce(string_agg(n::text, ',' order by n) filter (where ok is not true), '-') from _pruebas" \
  > "$TMP/pruebas.out" 2>&1 || { tail -n 8 "$TMP/pruebas.out"; echo "FALLA: c17-pruebas.sql no corrió entero"; malos=1; }
t1=$(date +%s)
echo "     ($(dato "$TMP/pruebas.out" total) pruebas en $((t1 - t0)) s: $(dato "$TMP/pruebas.out" ok) bien, $(dato "$TMP/pruebas.out" fallan) fallan, $(dato "$TMP/pruebas.out" omitidas) omitidas: $(dato "$TMP/pruebas.out" cuales))"
revisa "c17-pruebas.sql sobre la Bandeja llena: nada en rojo" "0" "$(dato "$TMP/pruebas.out" fallan)"

[ "$malos" = 0 ] && echo "TODO BIEN" || echo "ALGO FALLA"
exit "$malos"
