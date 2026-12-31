-- =====================================================================
-- c8-pruebas.sql — el contador (la IA que propone y nunca postea) se
-- prueba a sí mismo (c8-contador.sql). 31-oct-2026 (v4: la 7b, la obra
-- propuesta con las pistas de la base, pruebas 26 a 30; por la tarde, lo que
-- destapó la verificación: la obra que se cierra después de proponerla y la
-- obra de la línea, 31 y 32; y la 7c: la fase y los materiales en las pistas,
-- la confianza calibrada y «fuerte», «¿De qué obra?» en la bandeja, la
-- rutina, la alarma 74 y el marcador del mes, 33 a 38).
-- 5-dic-2026 (C-F3: la 39, el candado del prestamista en la puerta de c8).
-- 2-ene-2027 (C-F63: la 40, las propuestas que ya no hacen falta se cierran
-- solas; lo de dos sesiones a la vez, en pruebas/conta/c8-concurrencia.sh).
--
-- CÓMO SE CORRE. En el SQL Editor de Supabase: DESPUÉS de c8-contador.sql,
-- pegar este archivo entero → Run. Sale la tabla _pruebas: 40 filas, todas
-- con ok = true. Si el editor se cansa antes del final, la corrida sigue en
-- el servidor y se lee después en pruebas.c8_resultado (ver el final).
-- En el banco de pruebas (Postgres 17 en el puerto 5433, con la cadena
-- c1..c7, s1, p1 y c8-contador.sql):
--   PGPASSWORD=editor_sql psql -h 127.0.0.1 -p 5433 -U editor_sql -d <bd> -1 \
--     -f docs/conta/c8-pruebas.sql
--
-- Cada prueba escribe dentro de una subtransacción y lo deshace (MXT00):
-- nada queda (ni los cargos que siembra, ni sus asientos, ni el gasto que
-- anota); la 24 lo comprueba. Los cargos son inventados (ids c8-…, montos
-- redondos) y entran por la cuenta del banco de la empresa (1010) como los
-- trae Plaid, en nombre del dueño; la IA no se llama nunca: lo que
-- contestaría se le da a la base tal cual (fn_contador_propuesta_guardar),
-- que es lo que la función de borde hace. Ningún dato real.
--
-- VALEN CON LA BANDEJA REAL CARGADA (en producción esperan cientos de
-- cargos sin ticket —WAWA, HOME DEPOT, SHELL… de verdad— y Edgar tiene sus
-- reglas): todo comercio de prueba empieza por «C8 PRUEBA» («C8 PRUEBA
-- WAWA 5234 BELLEVIEW FL»; pg_temp.c8_cargo lo exige), que ningún cargo
-- real lleva, y los patrones que las pruebas dictan también («^C8 PRUEBA
-- WAWA»): ninguna regla de las pruebas casa con un cargo real ni al revés,
-- y lo que se cuenta es solo lo sembrado (por movimiento_id, nunca «todo
-- lo de este comercio»). El marcador va DELANTE y con el dígito en la
-- primera palabra a propósito: fn_contador_nombre_comercio corta el nombre
-- en la primera palabra con número a partir de la segunda («WAWA 5234» →
-- «WAWA») y la primera la conserva, así que la regla que la base aprende
-- sale «C8 PRUEBA WAWA» → «^C8 PRUEBA WAWA», tan inconfundible como el
-- cargo (con «PRUEBA C8» delante saldría «PRUEBA» y casaría con todos los
-- cargos de prueba). Las reglas reales de Edgar que casarían con un cargo
-- sembrado (una sin «^», como «SHELL») se aparcan al sembrarlo
-- (pg_temp.c8_cargo), las de esos comercios también (pg_temp.c8_sin_reglas)
-- y, en la 6, lo que ya espera se aparca igual (pg_temp.c8_aparcar: la
-- ráfaga trae 20 —hasta 100— y los sembrados son los más nuevos); todo
-- dentro de la prueba, se deshace. Ninguna prueba depende de que la
-- bandeja esté vacía ni de que Edgar no tenga reglas o propuestas.
--
-- LO QUE ENSEÑÓ PRODUCCIÓN EL 31-OCT (24/25): fn_contador_reglas_aplicar
-- aplica TODAS las reglas activas a TODO lo que espera, y la 23 medía los
-- deltas globales de v_contador_estado. Edgar había aprobado esa mañana y
-- la base había aprendido 7 reglas (^SAM S CLUB, ^SUNPASS, ^GOOGLE
-- WORKSPACE…) que todavía no se habían aplicado a los 183 cargos que
-- esperaban: la prueba las aplicó y midió «espera -24, pendientes +24
-- (regla +23, ia +1)» en vez de -2/+2. Desde entonces, TODA prueba que llame
-- a fn_contador_reglas_aplicar aparca antes todas las reglas reales
-- (pg_temp.c8_solo_mis_reglas: las de antes de esta transacción, creada_el
-- < now(); las que la prueba dicta o aprende nacen con el now() de la
-- transacción y siguen), y lo que se cuenta sigue siendo lo sembrado.
--
-- LA OBRA (7b) y sus pistas van por fecha y por comercio: las horas de la
-- cuadrilla y los materiales reales de estos días (en producción, siempre
-- hay) se quitan dentro de la prueba (pg_temp.c8_sin_pistas, se deshace), y
-- los comercios de las pruebas que miran la obra son inventados («C8 PRUEBA
-- ZANCUDO …»): un ticket real de Home Depot a una obra bastaría para que un
-- «C8 PRUEBA THE HOME DEPOT» trajera una candidata. Las 26 a 32 van antes
-- de la 24 y la 25 en el archivo: así «nada queda» y «el cierre» las cubren.
--
-- Lo que mira, una prueba cada una:
-- la instalación (las cuatro tablas cerradas, la configuración con el dueño,
-- dónde se anota el gasto, las vistas) y quién puede llamar qué (la función
-- de borde como postgres sí; service_role, el dueño, el equipo y anon por
-- la API, no); el catálogo (nada SECURITY DEFINER ni en la API, cada
-- función con su comentario, ningún trigger, ningún prefijo sellado) y las
-- vistas por rol; las cuentas permitidas (nunca 6000, nunca un banco) y el
-- porqué de cada una que no; lo que espera y su contexto (el límite, el
-- orden —la ráfaga son los primeros de lo que espera—, sin datos
-- personales, las obras activas, los ejemplos); las
-- reglas antes que la IA (la más específica gana, el empate no decide, la
-- cuenta del banco, una rechazada no se repite, una rota no se aplica, las
-- partes con su redondeo); el tope (el propio, el de la app, el
-- interruptor; una ráfaga no se abre); las ráfagas (solo Opus y Fable, sus
-- centavos al precio de claude-opus-5-5 y su fila en el gasto del mes); lo
-- que contesta la IA (válido, inválido en todas sus formas, la pendiente
-- anterior caduca); aprobar (el asiento vivo de c6 en nombre del dueño,
-- su descripción y su procedencia, la regla aprendida limpia de números y
-- ciudades, el siguiente del mismo comercio por regla sin IA); la obra
-- (sin ella MX008 «elige la obra», con ella en la línea); clasificar
-- (editada, de Edgar sin propuesta, sin recordar, los errores de c6 tal
-- cual); rechazar; las reglas que dicta Edgar (alta con todos sus frenos y
-- baja con su motivo); el nombre del comercio y lo que se tapa (el correo
-- también en la forma normalizada de c6, «JPEREZ MAIL COM»; un hash o un
-- uuid enteros, nunca; el sello prompt_version, prefijo_hash y
-- reglas_version íntegro en «entrada»); una sola ráfaga a la vez (MX008 con
-- otra en marcha; una abierta hace más de cinco minutos se da por perdida
-- con su error); el control en rojo cuando toca (60 a 63 y 70 a 73, cada
-- uno provocado y vuelto a verde); la suplantación; las vistas del estado y
-- de la bandeja; LA OBRA PROPUESTA (7b, 26 a 30): las pistas (sin nada,
-- «sin pistas»; con horas, la candidata es la obra con más horas y el
-- motivo las cita; los tickets del comercio y lo elegido antes suman; los
-- materiales suman; basta una vez y media la segunda, con menos confianza;
-- si se contradicen no hay candidata; a la IA sin puntos
-- y sin nada personal; solo obras activas), la IA que propone obra (válida
-- → la línea la lleva, pide_obra false, la bandeja y el estado la enseñan;
-- inactiva o inventada → sin obra, pide_obra y la nota; una forma mala →
-- 22023; sobre cuentas sin obra → sin obra; null → como siempre), la regla
-- con la candidata (y sin ella, pide_obra; una cuenta sin obra o una regla
-- con su obra no la toman), aprobar (sin obra de Edgar con la propuesta,
-- con otra editada, con la misma aprobada, «Según yo» con otra editada, por
-- regla con la candidata, dos líneas solo a la que la admite, el siguiente
-- del comercio por la regla aprendida con la candidata) y el cuadre 64 con
-- propuestas_con_obra; LA OBRA QUE SE CIERRA DESPUÉS DE
-- PROPONERLA (31): el 64 la nombra (la propuesta y la de la línea), y ni «Así
-- es» sin obra, ni con esa misma, ni «Según yo» con ella la dejan entrar
-- (MX008 «ya no está activa» con la pista «elige la obra»; nada en el libro),
-- con otra activa sí (editada); LA OBRA DE LA LÍNEA (32): la línea que ya
-- trae la suya manda sobre la obra propuesta (y la nota lo dice así), una
-- obra inactiva puesta directo en la línea se quita con nota sin perder la
-- propuesta (y una válida en «obra» ocupa el hueco), una inventada en la
-- línea sigue sin guardarse; LA 7c (33 a 38): la fase y hasta 8 materiales
-- de cada obra en las pistas (tapados, sin precio ni autor), la confianza
-- CALIBRADA de la candidata caso por caso (0,45 horas; 0,70 única obra; 0,60
-- / 0,80 / 0,90 por lo que Edgar eligió; 0,65 tickets exclusivos) con el
-- motivo que cita primero la pista que decide y «fuerte» solo desde 0,80 (la
-- regla toma la candidata solo si es fuerte: la 28, rehecha), obras_top y
-- obra_fuerte en la bandeja, la rutina (fn_contador_programado: 42501 por la
-- API, nulo apagada / sin candidatos / bloqueada, MX009 sin funcion_url, sin
-- secreto o sin pg_net, y con pg_net la llamada con el secreto a un localhost
-- que no escucha), fn_contador_rutina_marcar con la alarma 74 en rojo y en
-- verde, y el marcador del mes (acertadas, cambiadas y elegidas); EL
-- CANDADO DEL PRESTAMISTA (39, C-F3): fn_contador_clasificar pregunta a la
-- Bandeja nueva antes de tocar nada (fn_bandeja_freno_c8, si existe: aquí,
-- una de mentira que se deshace, para que la prueba valga con c17 y sin
-- ella): sin ella todo entra como siempre; con ella, lo que frena no entra
-- por «Así es» ni por «Según yo» con su motivo (MX008 con su texto; el
-- movimiento sigue pendiente, la propuesta también, ninguna regla
-- aprendida) y lo que no frena entra igual; LAS PROPUESTAS QUE YA NO HACEN
-- FALTA (40, C-F63): la rutina deja caducada, con su nota en llano, la
-- propuesta de un cargo que ya no espera (casado con su gasto, contestado a
-- mano o ignorado; y la aprobada cuyo registro se deshizo después), también
-- apagada o con el contador apagado; no toca la del cargo que sigue
-- esperando, ni la aprobada viva, ni la que Edgar rechazó; mal configurada
-- (MX009) no deja nada a medias; el cuadre 64 deja de contar la del cargo
-- que ya no espera, y nada más cambia; y (la
-- 25) que al final c2 (fn_verificar_cadena), c3, c6 (fn_banco_control) y
-- c4 (fn_estados_control, salvo lo que ya estaba en rojo ANTES de empezar,
-- que la prueba dice: en el banco, «cuadre: apertura en el libro», que no
-- tiene apertura) siguen en verde y el control de c8 sin cuadres en rojo.
-- Última sentencia: select * from _pruebas order by n;
-- =====================================================================
create temp table if not exists _pruebas(n int, prueba text, esperado text, obtenido text, ok boolean);
truncate _pruebas;

-- Lo común: quién es quién, la cuenta del banco, las obras y las fechas.
create temp table if not exists _c8 (k text primary key, v text);
truncate _c8;
insert into _c8
select 'dueno', id::text from perfiles where rol = 'dueno' and coalesce(activo, true) order by creado limit 1;
insert into _c8
select 'equipo', id::text from perfiles where rol <> 'dueno' and coalesce(activo, true) order by creado limit 1;
-- las obras activas (las que la IA ve), la primera de ellas y otra
insert into _c8
select 'obra', p.id from proyectos p where p.estado in ('aprobado', 'ejecucion', 'pausa') order by p.nombre, p.id limit 1;
insert into _c8
select 'obra2', p.id from proyectos p
 where p.estado in ('aprobado', 'ejecucion', 'pausa') and p.id <> (select v from _c8 where k = 'obra') order by p.nombre, p.id limit 1;
-- la cuenta del banco de la empresa (la de Plaid y de Chase: 1010) y una
-- tarjeta (una 2100-xxxx activa), para las reglas que valen solo en una
insert into _c8 values ('banco', '1010');
insert into _c8
select 'tarjeta', c.codigo from cuentas c where c.codigo like '2100-%' and c.imputable and c.activa order by c.codigo limit 1;
-- hoy (Miami) y el día de los cargos de prueba (del mes de hoy)
insert into _c8 values ('hoy', fn_fecha_miami(now())::text);
insert into _c8 values ('d', greatest(fn_fecha_miami(now()) - 3, date_trunc('month', fn_fecha_miami(now()))::date)::text);
grant select on _c8 to public;  -- las pruebas cambian de rol (service_role, el dueño, anon) y siguen leyendo lo común

-- El control de c4 sin tope por reloj (como en c4-pruebas y p1-pruebas).
do $$
begin
  perform set_config('c4.control_tope', '0', false);
end $$;

create or replace function pg_temp.c8(k text) returns text language sql as $$ select v from _c8 where k = $1 $$;

-- ser la función de borde (como postgres: sin sesión) / la misma en nombre
-- del dueño (sin cambiar de rol, como la sincronización de Plaid) /
-- service_role / anon / el dueño o el equipo por la API (en aal2)
create or replace function pg_temp.c8_ser(quien text) returns void language plpgsql as $$
begin
  execute 'reset role';
  if quien = 'servicio' then
    perform set_config('request.jwt.claims', '', true);
    perform set_config('request.jwt.claim.sub', '', true);
  elsif quien = 'como_dueno' then
    perform set_config('request.jwt.claims', json_build_object('sub', pg_temp.c8('dueno'), 'role', 'authenticated')::text, true);
    perform set_config('request.jwt.claim.sub', pg_temp.c8('dueno'), true);
  elsif quien in ('service_role', 'anon') then
    perform set_config('request.jwt.claims', json_build_object('role', quien)::text, true);
    perform set_config('request.jwt.claim.sub', '', true);
    execute format('set local role %I', quien);
  else
    perform set_config('request.jwt.claims', json_build_object('sub', pg_temp.c8(quien), 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', coalesce(pg_temp.c8(quien), ''), true);
    execute 'set local role authenticated';
  end if;
end $$;

-- Lo de cada prueba, dentro de su subtransacción: el candado del casado
-- primero (el orden de la app, como c6-pruebas y p1-pruebas) y la función
-- de borde como quien llama.
create or replace function pg_temp.c8_montar() returns void language plpgsql as $$
begin
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  perform pg_temp.c8_ser('servicio');
end $$;

-- Un cargo del banco como lo trae Plaid (en nombre del dueño, como la
-- sincronización de la mañana), y «Casar» para que la bandeja lo mire (sin
-- ticket ni asiento que lo explique, queda «sin_ticket»). p_monto en
-- positivo = lo que salió. La descripción empieza por «C8 PRUEBA» (ver la
-- cabecera: ningún cargo real lo lleva, y la regla que la base aprende de
-- él sale «C8 PRUEBA <comercio>»). Devuelve el movimiento.
create or replace function pg_temp.c8_cargo(p_id text, p_fecha date, p_monto numeric, p_desc text, p_cuenta text default null)
returns uuid language plpgsql as $$
declare
  v_claims text := current_setting('request.jwt.claims', true);
  v_sub    text := current_setting('request.jwt.claim.sub', true);
  v_cta    text := coalesce(p_cuenta, pg_temp.c8('banco'));
  v_mov    uuid;
  v_dn     text;
begin
  if p_desc !~ '^C8 PRUEBA ' then
    raise exception 'c8-pruebas: el comercio de un cargo de prueba empieza por «C8 PRUEBA » (%), para que ningún cargo ni regla reales casen con él', p_desc;
  end if;
  perform set_config('request.jwt.claims', json_build_object('sub', pg_temp.c8('dueno'), 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', pg_temp.c8('dueno'), true);
  perform fn_banco_importar_filas(jsonb_build_object(
    'origen', 'plaid', 'cuenta', v_cta, 'nombre', 'Plaid · c8-pruebas · ' || p_id,
    'filas', jsonb_build_array(jsonb_build_object(
               'id', p_id, 'fecha', p_fecha::text, 'plaid_monto', p_monto::text, 'descripcion', p_desc, 'tipo', 'DEBIT',
               'pendiente', false))));
  perform fn_banco_casar_todo(v_cta);
  perform set_config('request.jwt.claims', coalesce(v_claims, ''), true);
  perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  select m.id, m.desc_norm into v_mov, v_dn from movimientos_banco m where m.id_externo = p_id order by m.importado_el desc limit 1;
  -- Las reglas REALES de Edgar que casarían con este cargo (una sin «^»,
  -- como «SHELL», casa con «C8 PRUEBA SHELL OIL …»), aparcadas: se deshace
  -- con la prueba. Solo las de antes de esta transacción: las que la
  -- prueba dicta o aprende nacen con creada_el = now(), el de la
  -- transacción, y esas sí tienen que casar.
  update contador_reglas r
     set activa = false
   where r.activa and r.creada_el < now()
     and case when fn_contador_regex_valida(r.patron) is null then v_dn ~* r.patron else false end;
  return v_mov;
end $$;
-- El movimiento de un id de Plaid; su propuesta pendiente; la última
create or replace function pg_temp.c8_mov(p_id text) returns uuid language sql as $$
  select m.id from movimientos_banco m where m.id_externo = p_id order by m.importado_el desc limit 1
$$;
create or replace function pg_temp.c8_prop(p_id text) returns uuid language sql as $$
  select p.id from contador_propuestas p where p.movimiento_id = pg_temp.c8_mov(p_id) and p.estado = 'pendiente'
$$;
create or replace function pg_temp.c8_ultima(p_id text) returns contador_propuestas language sql as $$
  select p from contador_propuestas p where p.movimiento_id = pg_temp.c8_mov(p_id) order by p.creado_el desc, p.id desc limit 1
$$;
-- «Des-casar» en nombre del dueño (la bandeja)
create or replace function pg_temp.c8_descasar(p_mov uuid, p_motivo text) returns void language plpgsql as $$
declare
  v_claims text := current_setting('request.jwt.claims', true);
  v_sub    text := current_setting('request.jwt.claim.sub', true);
begin
  perform set_config('request.jwt.claims', json_build_object('sub', pg_temp.c8('dueno'), 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', pg_temp.c8('dueno'), true);
  perform fn_banco_descasar(p_mov, p_motivo);
  perform set_config('request.jwt.claims', coalesce(v_claims, ''), true);
  perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
end $$;
-- Las reglas que Edgar ya tenga para un comercio de prueba, aparcadas
-- (dentro de la prueba, se deshace): así lo que la prueba aprende o dicta
-- es la única regla que casa (una regla real sin «^», como «WAWA», casaría
-- también con «C8 PRUEBA WAWA …»)
create or replace function pg_temp.c8_sin_reglas(p_regex text) returns void language sql as $$
  update contador_reglas set activa = false where activa and patron ~* p_regex
$$;
-- TODAS las reglas reales de Edgar, aparcadas (dentro de la prueba, se
-- deshace): las de antes de esta transacción (creada_el < now()); las que
-- la prueba dicta o aprende nacen con el now() de la transacción y siguen
-- activas. Lo que enseñó producción el 31-oct (ver la cabecera):
-- fn_contador_reglas_aplicar aplica todas las reglas activas a todo lo que
-- espera, y con 7 reglas aprendidas ese día sin aplicar a 183 cargos la 23
-- midió «regla +23». Toda prueba que llame a fn_contador_reglas_aplicar la
-- llama antes. Devuelve cuántas aparcó.
create or replace function pg_temp.c8_solo_mis_reglas() returns int language plpgsql as $$
declare
  v_n int;
begin
  update contador_reglas set activa = false where activa and creada_el < now();
  get diagnostics v_n = row_count;
  return v_n;
end $$;
-- Las PISTAS REALES de la obra (7b), fuera (dentro de la prueba, se
-- deshace): las horas de la cuadrilla y los materiales de los últimos 60
-- días (las ventanas de fn_contador_pistas_obra miran hasta 30 días atrás
-- de un cargo de estos días). Los tickets y lo aprobado antes no hace
-- falta: van por el comercio, y ningún comercio real es «C8 PRUEBA
-- ZANCUDO …». Así una prueba que siembra horas, o que espera «sin pistas»,
-- no depende de lo que la cuadrilla reportó esta semana de verdad.
create or replace function pg_temp.c8_sin_pistas() returns void language sql as $$
  delete from horas where fecha > current_date - 60;
  delete from materiales where creado > now() - interval '60 days';
$$;
-- Horas de la cuadrilla en una obra un día, como las reporta el equipo (a
-- nombre de alguien, con su nota): la pista que más pesa
-- (7c: con su fase, si se dice)
create or replace function pg_temp.c8_horas(p_id bigint, p_fecha date, p_obra text, p_horas numeric, p_nota text default null, p_fase text default null)
returns void language sql as $$
  insert into horas (id, fecha, usuario_id, proyecto_id, horas, notas, fase) overriding system value
  values (p_id, p_fecha, coalesce(pg_temp.c8('equipo'), pg_temp.c8('dueno'))::uuid, p_obra, p_horas, p_nota, p_fase)
$$;
-- Un ticket del equipo «por leer» (foto, obra y proveedor; sin total: así
-- ni el puente lo postea ni el banco lo casa con el cargo) con su fecha: la
-- pista «compras anteriores de este comercio a esa obra»
create or replace function pg_temp.c8_recibo(p_id bigint, p_fecha date, p_obra text, p_proveedor text, p_estado text default 'por_leer')
returns void language sql as $$
  insert into recibos (id, proyecto_id, ruta, proveedor, estado, autor_id, fecha, creado) overriding system value
  values (p_id, p_obra, 'recibos/c8-pruebas/' || p_id || '.jpg', p_proveedor, p_estado, pg_temp.c8('dueno')::uuid, p_fecha,
          (p_fecha::text || ' 12:00 America/New_York')::timestamptz)
$$;
-- Una fila de la lista de materiales de una obra, apuntada tal día (7c: con
-- su descripción, si está comprada y su precio, si se dicen)
create or replace function pg_temp.c8_material(p_id bigint, p_fecha date, p_obra text, p_desc text default null, p_estado text default 'falta',
                                                p_precio numeric default null)
returns void language sql as $$
  insert into materiales (id, proyecto_id, descripcion, estado, autor_id, creado, precio) overriding system value
  values (p_id, p_obra, coalesce(p_desc, 'C8 PRUEBA MATERIAL ' || p_id), p_estado, pg_temp.c8('dueno')::uuid,
          (p_fecha::text || ' 12:00 America/New_York')::timestamptz, p_precio)
$$;
-- La candidata de las pistas de un movimiento en una línea (7c): su
-- confianza, FUERTE o débil, y su motivo; «ninguna» si no la hay
create or replace function pg_temp.c8_cand(p_mov uuid) returns text language sql as $$
  select case when jsonb_typeof(z.p->'candidata') = 'object'
              then format('%s %s «%s»', z.p->'candidata'->>'confianza',
                          case when (z.p->'candidata'->>'fuerte')::boolean then 'FUERTE' else 'débil' end, z.p->'candidata'->>'motivo')
              else 'ninguna' end
    from (select fn_contador_pistas_obra(p_mov) as p) z
$$;
-- Los nombres y los ids de las dos obras, tapados (<A>, <B>, <a>, <b>): lo
-- esperado no depende de cómo se llamen las obras de Edgar. El nombre más
-- largo primero, por si uno contiene al otro.
create or replace function pg_temp.c8_obras_tapar(p text) returns text language plpgsql as $$
declare
  v  text := p;
  na text := coalesce((select nombre from proyectos where id = pg_temp.c8('obra')), '§sin obra§');
  nb text := coalesce((select nombre from proyectos where id = pg_temp.c8('obra2')), '§sin obra2§');
begin
  if length(nb) > length(na) then
    v := replace(replace(v, nb, '<B>'), na, '<A>');
  else
    v := replace(replace(v, na, '<A>'), nb, '<B>');
  end if;
  return replace(replace(v, coalesce(pg_temp.c8('obra'), '§'), '<a>'), coalesce(pg_temp.c8('obra2'), '§'), '<b>');
end $$;
-- Lo que ya espera en la bandeja REAL, aparcado (una propuesta pendiente
-- «de Edgar» por movimiento, salvo los que se dicen; dentro de la prueba,
-- se deshace): en producción esperan cientos de cargos más viejos que los
-- sembrados y la ráfaga trae 20 (hasta 100: contador_config_rafaga), así
-- que los sembrados no entrarían en fn_contador_pendientes; aparcado lo
-- demás, lo que la IA recibiría es solo lo sembrado y se mira de cerca.
-- Devuelve cuántos aparcó.
create or replace function pg_temp.c8_aparcar(p_salvo uuid[]) returns int language plpgsql as $$
declare
  v_n int;
begin
  insert into contador_propuestas (movimiento_id, fuente, propuesta, estado)
  select c.movimiento_id, 'edgar',
         '{"lineas": [{"cuenta": "6300"}], "motivo": "c8-pruebas: aparcado mientras dura la prueba", "confianza": 1}', 'pendiente'
    from fn_contador_candidatos() c
   where not (c.movimiento_id = any (p_salvo));
  get diagnostics v_n = row_count;
  return v_n;
end $$;
-- El contador encendido y lejos de los topes (dentro de la prueba, se
-- deshace): lo que mira la prueba es lo suyo, no el gasto real del mes
create or replace function pg_temp.c8_al_dia() returns void language sql as $$
  update contador_config set activa = true, tope_mes_centavos = 1000000 where id = 1;
  update asistente_ajustes set valor = '1000000' where clave = 'tope_mes_centavos';
$$;
-- Una ráfaga abierta con la configuración de hoy, por el dueño. La base no
-- abre una ráfaga mientras otra siga abierta (MX008 «ya hay una ráfaga en
-- marcha»): la función de borde siempre cierra la suya; aquí, la que una
-- prueba dejó abierta se cierra antes, sin uso (0 centavos, sin error), como
-- haría la función.
create or replace function pg_temp.c8_lote(p_n int default 1) returns uuid language plpgsql as $$
declare
  v uuid;
begin
  perform fn_contador_lote_cerrar(l.id, '{}'::jsonb) from contador_lotes l where l.cerrado_el is null;
  select fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, c.modelo, c.effort, 'pv-c8-pruebas', 'ph-c8-pruebas', p_n) into v
    from contador_config c where c.id = 1;
  return v;
end $$;
-- Lo que la IA contestaría, dado a la base tal cual (lo que hace la función
-- de borde por cada respuesta). p_obra (7b): la obra propuesta
-- ({proyecto_id, confianza, motivo}), o 'null'::jsonb para mandar «obra:
-- null» tal cual; sin p_obra no va la clave.
create or replace function pg_temp.c8_ia(p_mov uuid, p_lote uuid, p_lineas jsonb, p_motivo text, p_conf numeric, p_flags jsonb default null,
                                          p_alt jsonb default null, p_obra jsonb default null)
returns jsonb language sql as $$
  select fn_contador_propuesta_guardar(p_mov, p_lote,
           jsonb_build_object('movimiento', jsonb_build_object('desc_norm', m.desc_norm, 'monto', m.monto, 'fecha', m.fecha),
                              'reglas_version', 'x', 'prefijo_hash', 'ph-c8-pruebas'),
           jsonb_build_object('id', 'msg_c8', 'stop_reason', 'end_turn'),
           jsonb_strip_nulls(jsonb_build_object('lineas', p_lineas, 'motivo', p_motivo, 'confianza', p_conf, 'flags', p_flags,
                                                'alternativas', p_alt))
             || case when p_obra is null then '{}'::jsonb else jsonb_build_object('obra', p_obra) end,
           c.modelo, c.effort, 'pv-c8-pruebas')
    from movimientos_banco m cross join contador_config c where m.id = p_mov and c.id = 1
$$;
-- Las líneas de un asiento, en una cadena: cuenta monto [obra]
create or replace function pg_temp.c8_lineas(p_asiento uuid) returns text language sql as $$
  select string_agg(concat_ws(' ', l.cuenta, l.monto::text, case when l.proyecto_id is not null then 'obra:' || l.proyecto_id end), ' | '
                    order by l.orden)
    from asiento_lineas l where l.asiento_id = p_asiento
$$;
-- El control de c8: las filas en rojo de un nivel, o una fila
create or replace function pg_temp.c8_rojos(p_nivel text default 'cuadre') returns text language sql as $$
  select coalesce(string_agg(c.orden::text, ' ' order by c.orden), 'ninguno') from v_contador_control c where c.nivel = p_nivel and not c.ok
$$;
create or replace function pg_temp.c8_fila(p_orden int) returns text language sql as $$
  select case when c.ok then 'verde' else 'rojo' end from v_contador_control c where c.orden = p_orden
$$;
-- Lo que hay en las tablas que c8 toca (la 24 lo compara)
create or replace function pg_temp.c8_conteos() returns text language sql as $$
  select format('config %s · reglas %s · lotes %s · propuestas %s · uso %s · movimientos %s · archivos %s · asientos %s · cuentas %s · '
                'perfiles %s · ajustes %s',
                (select count(*) from contador_config), (select count(*) from contador_reglas), (select count(*) from contador_lotes),
                (select count(*) from contador_propuestas),
                (select count(*) from asistente_costo_mes), (select count(*) from movimientos_banco), (select count(*) from archivos_banco),
                (select count(*) from asientos), (select count(*) from cuentas), (select count(*) from perfiles),
                (select count(*) from asistente_ajustes))
$$;

-- La foto de antes: lo que ya estaba en rojo en c2, c3, c4 y c6, y los
-- conteos.
insert into _c8 values ('conteos', pg_temp.c8_conteos());
insert into _c8 select 'rojos_c2', coalesce(string_agg(control, ', ' order by control), '') from fn_verificar_cadena() where not ok;
insert into _c8 select 'rojos_c3', coalesce(string_agg(control, ', ' order by control), '') from fn_puentes_verificar() where not ok;
insert into _c8 select 'rojos_c4', coalesce(string_agg(vista, ', ' order by vista), '') from fn_estados_control('hoy') where not ok;
insert into _c8 select 'rojos_c6', coalesce(string_agg(vista, ', ' order by vista), '') from fn_banco_control('hoy') where not ok;


-- =====================================================================
-- La instalación y quién puede qué
-- =====================================================================

-- 1. Instalación: las 4 tablas con RLS y su única policy, la configuración
--    (modelo, esfuerzo, topes, el dueño activo), dónde se anota el gasto
--    (la vista de la app sobre asistente_uso, o una tabla), los ajustes de
--    la app, los índices únicos parciales, las 5 vistas con
--    security_invoker; nada falta (fn_contador_precondiciones nulo) y el
--    final del pegado dice sus 12 filas; y (7c) la rutina: su secreto en
--    Vault, funcion_url copiada de la de Plaid y activa.
do $$
declare
  v_obt text; v_t int; v_cfg text; v_k char; v_uso text; v_aj text; v_idx int; v_v int; v_pre text; v_peg int; v_rut text;
begin
  begin
    perform pg_temp.c8_montar();
    select count(*) into v_t
      from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
       and c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas')
       and c.relrowsecurity
       and (select count(*) from pg_policy p where p.polrelid = c.oid) = 1
       and exists (select 1 from pg_policy p where p.polrelid = c.oid and p.polname = c.relname || '_dueno' and p.polcmd = 'r');
    select format('%s · %s · %s · hasta %s · tope %s · dueño %s', c.modelo, c.effort, case when c.activa then 'activa' else 'apagada' end,
                  c.max_por_rafaga, c.tope_mes_centavos,
                  case when exists (select 1 from perfiles p where p.id = c.dueno and p.rol = 'dueno' and coalesce(p.activo, true))
                       then 'activo' else 'MAL' end)
      into v_cfg from contador_config c where c.id = 1;
    select r.relkind into v_k from pg_class r where r.oid = to_regclass('public.asistente_costo_mes');
    v_uso := case when v_k = 'v' and (select r.relkind from pg_class r where r.oid = to_regclass('public.asistente_uso')) = 'r'
                    then 'vista sobre asistente_uso'
                  when v_k = 'r' then 'tabla' else 'MAL ' || coalesce(v_k::text, 'nada') end;
    select string_agg(a.clave || '=' || coalesce(nullif(a.valor ~ '^[0-9]+$', false)::text, 'MAL'), ' ' order by a.clave) into v_aj
      from asistente_ajustes a where a.clave in ('tope_mes_centavos', 'aviso_pct');
    select count(*) into v_idx from pg_indexes i
     where i.schemaname = 'public' and i.indexname in ('contador_reglas_patron_unico', 'contador_propuestas_una_pendiente')
       and i.indexdef ~* 'unique' and i.indexdef ~* 'where';
    select count(*) into v_v from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
       and c.relname in ('v_contador_cuentas', 'v_contador_reglas', 'v_contador_bandeja', 'v_contador_control', 'v_contador_estado')
       and coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o where o.option_name = 'security_invoker'), false);
    v_pre := coalesce(fn_contador_precondiciones(), 'nada falta');
    select count(*) into v_peg from fn_contador_pegado();
    -- (7c) la rutina: el secreto en Vault (su valor no se mira), la URL copiada de la de Plaid, activa
    select format('secreto %s · funcion_url %s · rutina %s', (select count(*) from vault.secrets s where s.name = 'contador_rutina_secreto'),
                  case when c.funcion_url ~ '/contador$' then 'de la de plaid' else coalesce(c.funcion_url, 'vacía') end,
                  case when c.rutina_activa then 'activa' else 'apagada' end)
      into v_rut from contador_config c where c.id = 1;
    v_obt := format('tablas %s | %s | gasto: %s | ajustes %s | índices %s | vistas %s | %s | pegado %s filas | %s', v_t, v_cfg, v_uso, v_aj, v_idx,
                    v_v, v_pre, v_peg, v_rut);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (1, 'instalación: 4 tablas cerradas, la configuración con su dueño, dónde se anota el gasto, los ajustes, los índices, las vistas, nada falta; la rutina con su secreto y su URL (7c)',
    'tablas 4 | claude-opus-5-5 · low · activa · hasta 20 · tope 3000 · dueño activo | gasto: vista sobre asistente_uso | ajustes aviso_pct=true tope_mes_centavos=true | índices 2 | vistas 5 | nada falta | pegado 12 filas | secreto 1 · funcion_url de la de plaid · rutina activa',
    v_obt,
    v_obt in ('tablas 4 | claude-opus-5-5 · low · activa · hasta 20 · tope 3000 · dueño activo | gasto: vista sobre asistente_uso | ajustes aviso_pct=true tope_mes_centavos=true | índices 2 | vistas 5 | nada falta | pegado 12 filas | secreto 1 · funcion_url de la de plaid · rutina activa',
              'tablas 4 | claude-opus-5-5 · low · activa · hasta 20 · tope 3000 · dueño activo | gasto: tabla | ajustes aviso_pct=true tope_mes_centavos=true | índices 2 | vistas 5 | nada falta | pegado 12 filas | secreto 1 · funcion_url de la de plaid · rutina activa'));
end $$;

-- 2. Nadie de la API llama a c8 (ni el dueño: lo pide por la función de
--    borde); la función de borde (como postgres) sí
do $$
declare
  v_obt text; v_q text; v_c text; v_e text[]; v_res text[] := '{}'; v_srv text[] := '{}';
  c_llamadas constant text[] := array[
    'select fn_contador_tope()',
    'select fn_contador_pendientes(5)',
    'select fn_contador_reglas_aplicar(null)',
    'select fn_contador_lote_abrir(null, ''claude-opus-5-5'', ''low'', null, null, 1)',
    'select fn_contador_propuesta_guardar(gen_random_uuid(), gen_random_uuid(), null, null, ''{}''::jsonb, ''claude-opus-5-5'', ''low'', null)',
    'select fn_contador_lote_cerrar(gen_random_uuid(), ''{}''::jsonb)',
    'select fn_contador_clasificar(gen_random_uuid(), null, ''[]''::jsonb, null)',
    'select fn_contador_aprobar(gen_random_uuid(), null)',
    'select fn_contador_rechazar(gen_random_uuid(), null, ''x'')',
    'select fn_contador_caducar(gen_random_uuid(), null, ''x'')',
    'select fn_contador_regla_alta(null, ''x'', ''^X'', ''[]''::jsonb)',
    'select fn_contador_regla_baja(gen_random_uuid(), null, ''x'')',
    'select * from fn_contador_control()',
    'select fn_contador_resumen()',
    'select * from fn_contador_pegado()',
    'select fn_contador_nombre_comercio(''X'')',
    'select fn_contador_pistas_obra(gen_random_uuid())',
    'select fn_contador_mismo_comercio(''X'', ''X'')',
    'select fn_contador_programado()',
    'select fn_contador_rutina_marcar(true, null)',
    'select fn_contador_rutina_dueno()',
    'select fn_contador_obra_fuerte(0.9)'];
begin
  begin
    foreach v_q in array array['service_role', 'anon', 'dueno', 'equipo'] loop
      v_e := '{}';
      if v_q = 'equipo' and pg_temp.c8('equipo') is null then
        v_res := v_res || 'equipo: sin perfil (como si 42501)'::text;
        continue;
      end if;
      perform pg_temp.c8_ser(v_q);
      foreach v_c in array c_llamadas loop
        begin
          execute v_c;
          v_e := v_e || 'entró'::text;
        exception when others then
          v_e := v_e || sqlstate::text;
        end;
      end loop;
      execute 'reset role';
      v_res := v_res || format('%s: %s', v_q, case when v_e <@ array['42501'] then 'todas 42501' else array_to_string(v_e, ' ') end);
    end loop;
    perform pg_temp.c8_ser('servicio');
    foreach v_c in array array['select fn_contador_tope()', 'select fn_contador_pendientes(5)', 'select * from fn_contador_control()',
                               'select fn_contador_resumen()', 'select * from fn_contador_pegado()'] loop
      begin
        execute v_c;
        v_srv := v_srv || 'entra'::text;
      exception when others then
        v_srv := v_srv || sqlstate::text;
      end;
    end loop;
    v_obt := array_to_string(v_res, ' | ') || ' | servicio: ' || case when v_srv <@ array['entra'] then 'entra' else array_to_string(v_srv, ' ') end;
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (2, 'service_role, anon, el dueño y el equipo por la API: 42501 en todo c8; la función de borde (postgres) entra',
    'service_role: todas 42501 | anon: todas 42501 | dueno: todas 42501 | equipo: todas 42501 | servicio: entra', v_obt,
    v_obt in ('service_role: todas 42501 | anon: todas 42501 | dueno: todas 42501 | equipo: todas 42501 | servicio: entra',
              'service_role: todas 42501 | anon: todas 42501 | dueno: todas 42501 | equipo: sin perfil (como si 42501) | servicio: entra'));
end $$;

-- 3. El catálogo: ninguna fn_contador_* SECURITY DEFINER ni en la API, cada
--    una con su comentario, nada que la API escriba en ia_*, las vistas
--    con security_invoker, ningún trigger de c8 y ningún prefijo sellado
--    (fn_banco_%, fn_puente_%, fn_estados_%, fn_stripe_%, fn_plaid_%) con
--    un comentario de c8
do $$
declare
  v_obt text; v_n int; v_def int; v_api int; v_com int; v_esc int; v_inv int; v_trg int; v_sel int;
begin
  begin
    select count(*), count(*) filter (where p.prosecdef),
           count(*) filter (where has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')
                                  or has_function_privilege('service_role', p.oid, 'execute') or has_function_privilege('public', p.oid, 'execute')),
           count(*) filter (where coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c8:%')
      into v_n, v_def, v_api, v_com
      from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_contador\_%';
    select count(*) into v_esc from pg_class c
     cross join (values ('anon'), ('authenticated'), ('service_role')) r(r)
     cross join (values ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) q(q)
     where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas')
       and has_table_privilege(r.r, c.oid, q.q);
    select count(*) into v_inv from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind = 'v' and c.relname like 'v\_contador\_%'
       and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o where o.option_name = 'security_invoker'), false);
    select count(*) into v_trg from pg_trigger t join pg_class c on c.oid = t.tgrelid join pg_proc f on f.oid = t.tgfoid
     where not t.tgisinternal
       and (c.relname in ('contador_config', 'contador_reglas', 'contador_lotes', 'contador_propuestas') or f.proname like 'fn\_contador\_%' or t.tgname like '%fn\_contador\_%');
    select count(*) into v_sel from pg_proc p
     where p.pronamespace = 'public'::regnamespace
       and (p.proname like 'fn\_banco\_%' or p.proname like 'fn\_puente\_%' or p.proname like 'fn\_estados\_%' or p.proname like 'fn\_stripe\_%'
            or p.proname like 'fn\_plaid\_%')
       and coalesce(obj_description(p.oid, 'pg_proc'), '') like 'c8%';
    v_obt := format('funciones %s | definer %s | en la API %s | sin comentario c8 %s | la API escribe %s | vistas sin invoker %s | triggers %s | '
                    'prefijos sellados %s', case when v_n >= 30 then '30 o más' else v_n::text end, v_def, v_api, v_com, v_esc, v_inv, v_trg, v_sel);
  exception when others then
    v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (3, 'catálogo: nada SECURITY DEFINER ni en la API, cada función comentada, la API no escribe, vistas security_invoker, sin triggers ni prefijos sellados',
    'funciones 30 o más | definer 0 | en la API 0 | sin comentario c8 0 | la API escribe 0 | vistas sin invoker 0 | triggers 0 | prefijos sellados 0',
    v_obt,
    v_obt = 'funciones 30 o más | definer 0 | en la API 0 | sin comentario c8 0 | la API escribe 0 | vistas sin invoker 0 | triggers 0 | prefijos sellados 0');
end $$;

-- 4. Las vistas por rol: el dueño las lee (el estado, una fila); el equipo
--    no ve nada (RLS: ni la configuración, ni reglas, ni propuestas, ni el
--    control, que nace de la configuración); anon, ni entrar
do $$
declare
  v_obt text; v_d text; v_e text; v_a text; v_v text; v_n bigint; v_l text[] := '{}';
begin
  begin
    perform pg_temp.c8_ser('dueno');
    select count(*)::text into v_d from v_contador_estado;
    foreach v_v in array array['v_contador_control', 'v_contador_bandeja', 'v_contador_reglas', 'v_contador_cuentas'] loop
      execute format('select count(*) from public.%I', v_v) into v_n;
    end loop;
    v_d := v_d || format(', control %s filas', (select count(*) from v_contador_control));
    execute 'reset role';
    if pg_temp.c8('equipo') is not null then
      perform pg_temp.c8_ser('equipo');
      foreach v_v in array array['v_contador_estado', 'v_contador_control', 'v_contador_bandeja', 'v_contador_reglas'] loop
        execute format('select count(*) from public.%I', v_v) into v_n;
        v_l := v_l || v_n::text;
      end loop;
      v_e := array_to_string(v_l, ' ');
      execute 'reset role';
    else
      v_e := '0 0 0 0';
    end if;
    perform pg_temp.c8_ser('anon');
    begin
      select count(*)::text into v_a from v_contador_estado;
    exception when others then
      v_a := sqlstate;
    end;
    v_obt := format('dueño: estado %s, las demás se leen | equipo: %s | anon: %s', v_d, v_e, v_a);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (4, 'las vistas: el dueño sí (el control con sus 13 filas), el equipo 0 filas, anon nada',
    'dueño: estado 1, control 13 filas, las demás se leen | equipo: 0 0 0 0 | anon: 42501', v_obt,
    v_obt = 'dueño: estado 1, control 13 filas, las demás se leen | equipo: 0 0 0 0 | anon: 42501');
end $$;

-- 5. Las cuentas permitidas (v_contador_cuentas): costo, gasto, otro gasto,
--    activo que no es banco, pasivo que no es 2010 ni tarjeta, 3200 y
--    1130; nunca 6000, un banco, la caja, lo que se cobra, las de Stripe,
--    2010, una tarjeta, la mano de obra, un ingreso, el resto del
--    patrimonio; y fn_contador_cuenta_permitida dice el porqué en llano
do $$
declare
  v_obt text; v_si text; v_no text; v_pq text[] := '{}'; v_x text;
begin
  begin
    select string_agg(x, ' ' order by x) into v_si
      from unnest(array['5100', '5200', '6300', '6500', '7100', '1130', '1510', '2300', '3200', '9000']) x
     where exists (select 1 from v_contador_cuentas v where v.codigo = x);
    select coalesce(string_agg(x, ' ' order by x), 'ninguna') into v_no
      from unnest(array['1010', '1050', '1110', '1120', '1020', '1140', '2010', pg_temp.c8('tarjeta'), '5000', '5010', '6000', '6005', '6950',
                        '3000', '3900', '4010', '4900', '2100']) x
     where exists (select 1 from v_contador_cuentas v where v.codigo = x);
    foreach v_x in array array['6000', '1010', '4010', '2010', '3900', '5000', '9999', ''] loop
      v_pq := v_pq || coalesce(fn_contador_cuenta_permitida(v_x), 'permitida');
    end loop;
    v_obt := format('sí: %s | de las que no, se cuela: %s | 6000 %s | 1010 %s | 4010 %s | 2010 %s | 3900 %s | 5000 %s | 9999 %s | vacía %s | 6300 %s',
                    v_si, v_no,
                    case when v_pq[1] ~ 'sueldo' then 'sueldo' else v_pq[1] end,
                    case when v_pq[2] ~ 'banco' then 'banco' else v_pq[2] end,
                    case when v_pq[3] ~ 'ingreso' then 'ingreso' else v_pq[3] end,
                    case when v_pq[4] ~ 'proveedores' then 'proveedores' else v_pq[4] end,
                    case when v_pq[5] ~ 'patrimonio' then 'patrimonio' else v_pq[5] end,
                    case when v_pq[6] ~ 'mano de obra' then 'mano de obra' else v_pq[6] end,
                    case when v_pq[7] ~ 'no existe' then 'no existe' else v_pq[7] end,
                    case when v_pq[8] ~ 'falta' then 'falta' else v_pq[8] end,
                    coalesce(fn_contador_cuenta_permitida('6300'), 'permitida'));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (5, 'las cuentas permitidas: costo, gasto, activo que no es banco, pasivo, 3200 y 1130; nunca 6000, bancos, 2010, tarjetas, mano de obra, ingresos; el porqué en llano',
    'sí: 1130 1510 2300 3200 5100 5200 6300 6500 7100 9000 | de las que no, se cuela: ninguna | 6000 sueldo | 1010 banco | 4010 ingreso | 2010 proveedores | 3900 patrimonio | 5000 mano de obra | 9999 no existe | vacía falta | 6300 permitida',
    v_obt,
    v_obt = 'sí: 1130 1510 2300 3200 5100 5200 6300 6500 7100 9000 | de las que no, se cuela: ninguna | 6000 sueldo | 1010 banco | 4010 ingreso | 2010 proveedores | 3900 patrimonio | 5000 mano de obra | 9999 no existe | vacía falta | 6300 permitida');
end $$;


-- =====================================================================
-- Lo que espera, el contexto y las reglas
-- =====================================================================

-- 6. Lo que espera y su contexto: tres cargos sembrados salen «sin_ticket»
--    y son candidatos; con la bandeja real entera, la ráfaga son los
--    primeros de lo que espera, los más viejos primero, hasta el límite
--    (nunca más que max_por_rafaga); aparcado lo demás, los tres en su
--    orden y con sus campos; el contexto trae las cuentas permitidas
--    (nunca 6000 ni un banco), las obras activas, la versión de las reglas
--    y los ejemplos; lo que se le da no lleva correos ni teléfonos; un
--    cargo con propuesta pendiente ya no espera
do $$
declare
  v_obt text; v_m1 uuid; v_m2 uuid; v_m3 uuid; v_p jsonb; v_a text; v_b text; v_c text; v_d text; v_l uuid; v_n int;
begin
  begin
    perform pg_temp.c8_montar();
    v_m1 := pg_temp.c8_cargo('c8-t6-1', pg_temp.c8('d')::date, 87.43, 'C8 PRUEBA THE HOME DEPOT 6341 OCALA FL');
    v_m2 := pg_temp.c8_cargo('c8-t6-2', pg_temp.c8('d')::date + 1, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_m3 := pg_temp.c8_cargo('c8-t6-3', pg_temp.c8('d')::date + 2, 19.99, 'C8 PRUEBA NETFLIX.COM 866-579-7172 CA juan@mail.com');
    v_a := format('bandeja: %s', (select string_agg(b.motivo, ' ' order by b.fecha) from v_banco_bandeja b where b.movimiento_id in (v_m1, v_m2, v_m3)));
    -- (el tamaño de la ráfaga de fábrica, explícito: «límite 99 → 20» no
    -- depende de lo que Edgar tenga puesto; se deshace)
    update contador_config set max_por_rafaga = 20 where id = 1;
    v_p := fn_contador_pendientes(2);
    v_b := format('límite 2 → %s movimientos de %s', jsonb_array_length(v_p->'movimientos'),
                  case when (v_p->>'total')::int >= 3 then '3 o más' else v_p->>'total' end);
    -- con la bandeja real entera (en producción, cientos de cargos más
    -- viejos que los tres sembrados): los más viejos primero, y la ráfaga
    -- son exactamente los primeros de lo que espera, hasta el límite
    v_p := fn_contador_pendientes(20);
    v_n := least(20, (v_p->>'total')::int);
    v_b := v_b || format(' | orden %s, la ráfaga %s | límite 99 → %s',
                         case when (select coalesce(bool_and(z.f <= z.sig), true)
                                      from (select (x->>'fecha')::date as f, lead((x->>'fecha')::date) over (order by o) as sig
                                              from jsonb_array_elements(v_p->'movimientos') with ordinality as t(x, o)) z) then 'bien' else 'MAL' end,
                         case when jsonb_array_length(v_p->'movimientos') = v_n
                                   and (select array_agg((x->>'movimiento_id')::uuid order by o)
                                          from jsonb_array_elements(v_p->'movimientos') with ordinality as t(x, o))
                                       = (select array_agg(c.movimiento_id order by c.fecha, c.importado_el, c.movimiento_id)
                                            from (select * from fn_contador_candidatos() limit v_n) c)
                              then 'los primeros que esperan' else 'OTROS' end,
                         (fn_contador_pendientes(99)->>'limite'));
    -- aparcado lo demás (se deshace), lo que la IA recibiría es solo lo
    -- sembrado: los tres, en su orden, y los campos de un movimiento
    perform pg_temp.c8_aparcar(array[v_m1, v_m2, v_m3]);
    v_p := fn_contador_pendientes(20);
    v_b := v_b || format(' | aparcado lo demás: %s movimientos, los tres %s | movimiento con {%s}', jsonb_array_length(v_p->'movimientos'),
                         case when (select string_agg(case when (x->>'movimiento_id')::uuid = v_m1 then '1' when (x->>'movimiento_id')::uuid = v_m2 then '2'
                                                           else '3' end, '' order by o)
                                      from jsonb_array_elements(v_p->'movimientos') with ordinality as t(x, o)
                                     where (x->>'movimiento_id')::uuid in (v_m1, v_m2, v_m3)) = '123' then 'en su orden' else 'DESORDENADOS' end,
                         (select string_agg(k, ',' order by k) from jsonb_array_elements(v_p->'movimientos') x
                           cross join lateral jsonb_object_keys(x) k where (x->>'movimiento_id')::uuid = v_m1));
    v_c := format('cuentas %s (6000 %s, 1010 %s, 5100 %s con regla_obra %s) · obras %s (%s) · reglas_version %s · ejemplos %s',
                  jsonb_array_length(v_p->'contexto'->'cuentas'),
                  case when v_p->'contexto'->'cuentas' @> '[{"codigo": "6000"}]' then 'SÍ' else 'no' end,
                  case when v_p->'contexto'->'cuentas' @> '[{"codigo": "1010"}]' then 'SÍ' else 'no' end,
                  case when v_p->'contexto'->'cuentas' @> '[{"codigo": "5100"}]' then 'sí' else 'NO' end,
                  (select x->>'regla_obra' from jsonb_array_elements(v_p->'contexto'->'cuentas') x where x->>'codigo' = '5100'),
                  jsonb_array_length(v_p->'contexto'->'proyectos'),
                  case when jsonb_array_length(v_p->'contexto'->'proyectos') = (select count(*) from proyectos p where p.estado in ('aprobado', 'ejecucion', 'pausa'))
                            and v_p->'contexto'->'proyectos' @> jsonb_build_array(jsonb_build_object('id', pg_temp.c8('obra')))
                       then 'las activas' else 'OTRAS' end,
                  case when length(v_p->'contexto'->>'reglas_version') = 32 then 'md5' else 'MAL' end,
                  case when jsonb_typeof(v_p->'contexto'->'ejemplos') = 'array' and jsonb_array_length(v_p->'contexto'->'ejemplos') <= 30
                       then 'lista de 30 o menos' else 'MAL' end);
    -- lo que se le da: sin correo ni teléfono (el de Netflix: en la
    -- descripción tal cual se tapan los dos; en desc_norm c6 ya deshizo el
    -- correo —«JUAN MAIL COM», que la máscara de la cruda no reconoce— y c8
    -- lo vuelve a tapar por la descripción cruda, y el teléfono también), y
    -- con el número de la tienda
    v_d := format('netflix: %s | home depot: %s',
                  (select case when x->>'descripcion' ~ '\[correo\]' and x->>'descripcion' ~ '\[teléfono\]' and x->>'descripcion' !~ 'juan@|866'
                                    and x->>'desc_norm' = 'C8 PRUEBA NETFLIX COM [teléfono] CA [correo]'
                               then 'sin correo ni teléfono (también en desc_norm)' else x->>'descripcion' || ' / ' || (x->>'desc_norm') end
                     from jsonb_array_elements(v_p->'movimientos') x where (x->>'movimiento_id')::uuid = v_m3),
                  (select case when x->>'desc_norm' = 'C8 PRUEBA THE HOME DEPOT 6341 OCALA FL' then 'con su número de tienda' else x->>'desc_norm' end
                     from jsonb_array_elements(v_p->'movimientos') x where (x->>'movimiento_id')::uuid = v_m1));
    -- con una propuesta pendiente, ya no espera
    v_l := pg_temp.c8_lote(1);
    perform pg_temp.c8_ia(v_m2, v_l, '[{"cuenta": "6300"}]', 'WAWA es una gasolinera: combustible', 0.9);
    v_d := v_d || format(' | con propuesta: %s', case when exists (select 1 from fn_contador_candidatos() c where c.movimiento_id = v_m2)
                                                     then 'SIGUE' else 'ya no espera' end);
    v_obt := format('%s | %s | %s | %s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (6, 'lo que espera y su contexto: sin_ticket, los más viejos primero hasta el límite, cuentas (nunca 6000 ni bancos), obras, reglas_version, ejemplos, sin datos personales',
    'bandeja: sin_ticket sin_ticket sin_ticket | límite 2 → 2 movimientos de 3 o más | orden bien, la ráfaga los primeros que esperan | límite 99 → 20 | aparcado lo demás: 3 movimientos, los tres en su orden | movimiento con {cuenta,cuenta_nombre,desc_norm,descripcion,dias,fecha,monto,motivo,movimiento_id,pistas_obra,tipo_banco} | cuentas <n> (6000 no, 1010 no, 5100 sí con regla_obra obligatoria) · obras <n> (las activas) · reglas_version md5 · ejemplos lista de 30 o menos | netflix: sin correo ni teléfono (también en desc_norm) | home depot: con su número de tienda | con propuesta: ya no espera',
    v_obt,
    v_obt ~ ('^bandeja: sin_ticket sin_ticket sin_ticket \| límite 2 → 2 movimientos de 3 o más \| orden bien, la ráfaga los primeros que esperan \| límite 99 → 20 \| '
             'aparcado lo demás: 3 movimientos, los tres en su orden \| '
             'movimiento con \{cuenta,cuenta_nombre,desc_norm,descripcion,dias,fecha,monto,motivo,movimiento_id,pistas_obra,tipo_banco\} \| '
             'cuentas [0-9]+ \(6000 no, 1010 no, 5100 sí con regla_obra obligatoria\) · obras [0-9]+ \(las activas\) · reglas_version md5 · '
             'ejemplos lista de 30 o menos \| netflix: sin correo ni teléfono \(también en desc_norm\) \| home depot: con su número de tienda \| '
             'con propuesta: ya no espera$'));
end $$;

-- 7. Las reglas antes que la IA: la que casa deja su propuesta (confianza 1,
--    «Regla: …», regla_id, veces y última vez); la más específica gana; un
--    empate no decide; la de una cuenta del banco no vale en otra; una
--    rechazada no se repite para ese movimiento (pasa a la IA); una regla
--    cuya cuenta ya no se puede proponer no se aplica y se nombra
do $$
declare
  v_obt text; v_m1 uuid; v_m2 uuid; v_m3 uuid; v_m4 uuid; v_r jsonb; v_a text; v_b text; v_c text; v_d text; v_e text; v_corta uuid; v_larga uuid;
  v_w1 uuid; v_w2 uuid; v_bis uuid; v_pr contador_propuestas;
begin
  begin
    perform pg_temp.c8_montar();
    -- (las reglas reales de Edgar, aparcadas: lo que casa es solo lo de la
    -- prueba, y fn_contador_reglas_aplicar no deja propuestas reales)
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_reglas('SHELL|WAWA|CES|NFPA');
    v_m1 := pg_temp.c8_cargo('c8-t7-1', pg_temp.c8('d')::date, 45.00, 'C8 PRUEBA SHELL OIL 57544 OCALA FL');
    v_m2 := pg_temp.c8_cargo('c8-t7-2', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_m3 := pg_temp.c8_cargo('c8-t7-3', pg_temp.c8('d')::date + 1, 171.98, 'C8 PRUEBA CES 1040 TAMPA FL');
    v_m4 := pg_temp.c8_cargo('c8-t7-4', pg_temp.c8('d')::date + 1, 13.99, 'C8 PRUEBA NFPA NATL FIRE PROTE MA');
    v_corta := (fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Shell (corta)', '^C8 PRUEBA SHELL', '[{"cuenta": "6350"}]')->>'id')::uuid;
    v_larga := (fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Shell (larga)', '^C8 PRUEBA SHELL OIL', '[{"cuenta": "6300"}]')->>'id')::uuid;
    v_w1 := (fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Wawa uno', '^C8 PRUEBA WAWA', '[{"cuenta": "6300"}]')->>'id')::uuid;
    v_w2 := (fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Wawa dos', '^C8 PRUEBA WAW.', '[{"cuenta": "6350"}]')->>'id')::uuid;
    -- CES: solo en la tarjeta, no en el banco
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'CES (tarjeta)', '^C8 PRUEBA CES ', '[{"cuenta": "5100"}]', pg_temp.c8('tarjeta'));
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'NFPA', '^C8 PRUEBA NFPA', '[{"cuenta": "6800"}]');
    v_r := fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_pr := pg_temp.c8_ultima('c8-t7-1');
    v_a := format('propuestas %s | shell: %s por %s, confianza %s, «%s», pide_obra %s',
                  (select count(*) from contador_propuestas q where q.movimiento_id in (v_m1, v_m2, v_m3, v_m4) and q.estado = 'pendiente'), v_pr.estado,
                  case when v_pr.regla_id = v_larga then 'la larga' when v_pr.regla_id = v_corta then 'LA CORTA' else 'otra' end,
                  v_pr.propuesta->>'confianza', v_pr.propuesta->>'motivo', coalesce(v_pr.propuesta->'flags'->>'pide_obra', 'no'));
    v_b := format('wawa (empate): %s | ces en el banco: %s | nfpa: %s',
                  case when pg_temp.c8_prop('c8-t7-2') is null then 'ninguna' else 'PROPUSO' end,
                  case when pg_temp.c8_prop('c8-t7-3') is null then 'ninguna' else 'PROPUSO' end,
                  coalesce((select p.propuesta->>'motivo' from contador_propuestas p where p.id = pg_temp.c8_prop('c8-t7-4')), 'NINGUNA'));
    v_c := format('veces: larga %s, corta %s, última vez %s',
                  (select r.veces from contador_reglas r where r.id = v_larga), (select r.veces from contador_reglas r where r.id = v_corta),
                  case when (select r.ultima_vez is not null from contador_reglas r where r.id = v_larga) then 'puesta' else 'MAL' end);
    -- otra vez: nada nuevo (ya tienen propuesta pendiente)
    v_r := fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_c := v_c || format(' | otra vez: %s nuevas', (select count(*) from contador_propuestas q where q.movimiento_id in (v_m1, v_m2, v_m3, v_m4)) - 2);
    -- rechazada: no se repite, y el movimiento vuelve a esperar (a la IA)
    perform fn_contador_rechazar(pg_temp.c8_prop('c8-t7-1'), pg_temp.c8('dueno')::uuid, 'c8-pruebas: no es eso');
    v_r := fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_d := format('rechazada: %s nuevas, shell %s', (select count(*) from contador_propuestas q where q.movimiento_id in (v_m1, v_m2, v_m3, v_m4)) - 2,
                  case when pg_temp.c8_prop('c8-t7-1') is null and exists (select 1 from fn_contador_candidatos() c where c.movimiento_id = v_m1)
                       then 'espera a la IA' else 'MAL' end);
    -- el empate se rompe dando de baja una: la otra propone
    perform fn_contador_regla_baja(v_w2, pg_temp.c8('dueno')::uuid, 'c8-pruebas: sobraba');
    v_r := fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_d := v_d || format(' | sin empate: wawa %s', coalesce((select p.propuesta->>'motivo' from contador_propuestas p where p.id = pg_temp.c8_prop('c8-t7-2')), 'NINGUNA'));
    -- una regla rota (su cuenta ya no se propone): no se aplica, y se nombra
    perform fn_contador_rechazar(pg_temp.c8_prop('c8-t7-4'), pg_temp.c8('dueno')::uuid, 'c8-pruebas: para volver a probar');
    update cuentas set activa = false where codigo = '6800';
    v_bis := (fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'NFPA bis', '^C8 PRUEBA NFPA NATL', '[{"cuenta": "6350"}]')->>'id')::uuid;
    update contador_reglas set lineas = '[{"cuenta": "6800"}]' where id = v_bis;
    v_r := fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    -- (reglas_rotas nombra la de la prueba; una regla real de Edgar que
    -- estuviera rota saldría también ahí, y el cuadre 62 la diría)
    v_e := format('rota: %s, nfpa %s', case when v_r->'reglas_rotas' ? 'NFPA bis' then 'nombra «NFPA bis»' else v_r->>'reglas_rotas' end,
                  case when pg_temp.c8_prop('c8-t7-4') is null then 'sin propuesta' else 'PROPUSO' end);
    v_obt := format('%s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (7, 'las reglas antes que la IA: casa (confianza 1), la más específica gana, el empate no decide, la cuenta del banco, una rechazada no se repite, una rota no se aplica',
    'propuestas 2 | shell: pendiente por la larga, confianza 1, «Regla: Shell (larga)», pide_obra no | wawa (empate): ninguna | ces en el banco: ninguna | nfpa: Regla: NFPA | veces: larga 1, corta 0, última vez puesta | otra vez: 0 nuevas | rechazada: 0 nuevas, shell espera a la IA | sin empate: wawa Regla: Wawa uno | rota: nombra «NFPA bis», nfpa sin propuesta',
    v_obt,
    v_obt = 'propuestas 2 | shell: pendiente por la larga, confianza 1, «Regla: Shell (larga)», pide_obra no | wawa (empate): ninguna | ces en el banco: ninguna | nfpa: Regla: NFPA | veces: larga 1, corta 0, última vez puesta | otra vez: 0 nuevas | rechazada: 0 nuevas, shell espera a la IA | sin empate: wawa Regla: Wawa uno | rota: nombra «NFPA bis», nfpa sin propuesta');
end $$;

-- 8. Las partes: una regla de dos líneas (la cuota del préstamo: capital e
--    interés, mitad y mitad) deja una propuesta con el monto de cada parte
--    (la última absorbe el redondeo) y, aprobada, su asiento de c6 lleva las
--    dos líneas al centavo; la regla aprendida de una aprobación con dos
--    líneas guarda sus partes
do $$
declare
  v_obt text; v_m uuid; v_pr contador_propuestas; v_r jsonb; v_a text; v_b text; v_c text; v_m2 uuid;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_reglas('ALLY|FORD');
    v_m := pg_temp.c8_cargo('c8-t8-1', pg_temp.c8('d')::date, 333.33, 'C8 PRUEBA ALLY PAYMENT 112233 PPD');
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Ally (camioneta)', '^C8 PRUEBA ALLY PAYMENT',
                                   '[{"cuenta": "2540", "parte": "0.5"}, {"cuenta": "7100", "parte": "0.5"}]');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_pr := pg_temp.c8_ultima('c8-t8-1');
    v_a := format('propuesta: %s', (select string_agg((x->>'cuenta') || ' ' || (x->>'monto'), ' + ') from jsonb_array_elements(v_pr.propuesta->'lineas') x));
    v_r := fn_contador_aprobar(v_pr.id, pg_temp.c8('dueno')::uuid, null, false);
    v_b := format('%s, asiento: %s', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid));
    -- aprendida de una aprobación con dos líneas (otro comercio): las partes
    v_m2 := pg_temp.c8_cargo('c8-t8-2', pg_temp.c8('d')::date, 100.00, 'C8 PRUEBA FORD CREDIT 998877 PPD');
    v_r := fn_contador_clasificar(v_m2, pg_temp.c8('dueno')::uuid, '[{"cuenta": "2520", "monto": "80.00"}, {"cuenta": "7100", "monto": "20.00"}]',
                                  'c8-pruebas: la cuota del camión', true);
    v_c := format('aprendida: %s → %s', v_r->'regla'->>'nombre',
                  (select string_agg((x->>'cuenta') || ' ' || (x->>'parte'), ' + ') from jsonb_array_elements(
                     (select r.lineas from contador_reglas r where r.id = (v_r->'regla'->>'regla')::uuid)) x));
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (8, 'las partes: la regla de dos líneas reparte el monto (la última absorbe el redondeo), su asiento lleva las dos; la aprendida guarda sus partes',
    'propuesta: 2540 166.67 + 7100 166.66 | aprobada, asiento: 1010 -333.33 | 2540 166.67 | 7100 166.66 | aprendida: C8 PRUEBA FORD CREDIT → 2520 0.8000 + 7100 0.2000',
    v_obt,
    v_obt = 'propuesta: 2540 166.67 + 7100 166.66 | aprobada, asiento: 1010 -333.33 | 2540 166.67 | 7100 166.66 | aprendida: C8 PRUEBA FORD CREDIT → 2520 0.8000 + 7100 0.2000');
end $$;

-- 9. El tope de gasto (la tercera regla): con el gasto del contador en su
--    tope, bloqueado (y dice por qué); con el de TODA la IA en el tope de la
--    app, bloqueado; con el contador apagado, bloqueado; y una ráfaga no se
--    abre (MX008) sin gastar un token. Al día, no bloqueado (y el estado
--    lo dice igual).
do $$
declare
  v_obt text; v_t jsonb; v_a text; v_b text; v_c text; v_d text; v_e text; v_k char;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_al_dia();
    v_t := fn_contador_tope();
    v_a := format('al día: bloqueado %s, mes %s, estado %s', v_t->>'bloqueado', case when v_t->>'mes' = to_char(pg_temp.c8('hoy')::date, 'YYYY-MM') then 'el de hoy' else 'OTRO' end,
                  (select case when not e.bloqueado then 'no bloqueado' else 'MAL' end from v_contador_estado e));
    -- el propio: el contador ya gastó más que su tope
    update contador_config set tope_mes_centavos = 1 where id = 1;
    select r.relkind into v_k from pg_class r where r.oid = to_regclass('public.asistente_costo_mes');
    if v_k = 'v' then
      insert into asistente_uso (usuario_id, rol, modelo, entrada, salida, vueltas, accion, costo_centavos, resultado)
      values (pg_temp.c8('dueno')::uuid, 'dueno', 'claude-opus-5-5', 1000, 100, 1, 'contador_categorizar', 5, 'c8-pruebas');
    else
      insert into asistente_costo_mes (mes, accion, llamadas, centavos) values (to_char(pg_temp.c8('hoy')::date, 'YYYY-MM'), 'contador_categorizar', 1, 5)
      on conflict (mes, accion) do update set centavos = asistente_costo_mes.centavos + 5;
    end if;
    v_t := fn_contador_tope();
    v_b := format('propio: bloqueado %s, %s, estado %s', v_t->>'bloqueado',
                  case when v_t->>'motivo' ~ 'contador de este mes.*su tope' then 'dice su tope' else v_t->>'motivo' end,
                  (select e.bloqueado_motivo from v_contador_estado e));
    begin
      perform pg_temp.c8_lote(1);
      v_c := 'la ráfaga ENTRÓ';
    exception when others then
      v_c := format('ráfaga: %s %s', sqlstate, case when sqlerrm ~ '^No se abre la ráfaga' then 'no se abre' else sqlerrm end);
    end;
    update contador_config set tope_mes_centavos = 1000000 where id = 1;
    -- el de la app: toda la IA del mes contra asistente_ajustes
    update asistente_ajustes set valor = '1' where clave = 'tope_mes_centavos';
    v_t := fn_contador_tope();
    v_d := format('app: bloqueado %s, %s, estado %s', v_t->>'bloqueado',
                  case when v_t->>'motivo' ~ 'tope de la app' then 'dice el de la app' else v_t->>'motivo' end,
                  (select e.bloqueado_motivo from v_contador_estado e));
    update asistente_ajustes set valor = '1000000' where clave = 'tope_mes_centavos';
    -- apagado
    update contador_config set activa = false where id = 1;
    v_t := fn_contador_tope();
    v_e := format('apagado: bloqueado %s, %s, estado %s', v_t->>'bloqueado',
                  case when v_t->>'motivo' ~ 'apagado' then 'dice apagado' else v_t->>'motivo' end,
                  (select e.bloqueado_motivo from v_contador_estado e));
    update contador_config set activa = true where id = 1;
    v_t := fn_contador_tope();
    v_e := v_e || format(' | otra vez al día: bloqueado %s', v_t->>'bloqueado');
    v_obt := format('%s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (9, 'el tope: el propio del contador, el de la app y el interruptor bloquean (y dicen por qué); la ráfaga no se abre',
    'al día: bloqueado false, mes el de hoy, estado no bloqueado | propio: bloqueado true, dice su tope, estado tope del contador | ráfaga: MX008 no se abre | app: bloqueado true, dice el de la app, estado tope de la app | apagado: bloqueado true, dice apagado, estado apagado | otra vez al día: bloqueado false',
    v_obt,
    v_obt = 'al día: bloqueado false, mes el de hoy, estado no bloqueado | propio: bloqueado true, dice su tope, estado tope del contador | ráfaga: MX008 no se abre | app: bloqueado true, dice el de la app, estado tope de la app | apagado: bloqueado true, dice apagado, estado apagado | otra vez al día: bloqueado false');
end $$;

-- 10. Las ráfagas (lotes): solo Opus y Fable (ni Haiku ni Sonnet), el
--     esfuerzo conocido, hasta max_por_rafaga; cerrar calcula los centavos
--     al precio de claude-opus-5-5 (entrada 400, caché creado 500, caché
--     leído 20, salida 2000 por millón), anota el gasto del mes donde la
--     app lo lee (asistente_costo_mes sube, con su fila en asistente_uso) y
--     guarda en contador_config la versión del prompt, el prefijo y la hora; una
--     ráfaga no se cierra dos veces; un uso que no es entero no entra; con
--     una ráfaga en marcha no se abre otra (MX008)
do $$
declare
  v_obt text; v_x text; v_a text[] := '{}'; v_l uuid; v_r jsonb; v_antes bigint; v_antes_n bigint; v_b text; v_c text; v_d text; v_k char;
  v_mes text := to_char(pg_temp.c8('hoy')::date, 'YYYY-MM');
begin
  begin
    perform pg_temp.c8_montar();
    foreach v_x in array array['claude-haiku-4-5', 'claude-sonnet-5-5', 'gpt-5', 'claude-opus-5-5-sonnet', 'claude-fable-5-1'] loop
      begin
        v_l := fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, v_x, 'low', null, null, 1);
        v_a := v_a || 'entra'::text;
        -- (la base no abre otra mientras esta siga abierta: se cierra sin uso)
        perform fn_contador_lote_cerrar(v_l, '{}'::jsonb);
      exception when others then
        v_a := v_a || sqlstate::text;
      end;
    end loop;
    begin
      perform fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, 'claude-opus-5-5', 'turbo', null, null, 1);
      v_a := v_a || 'entra'::text;
    exception when others then v_a := v_a || sqlstate::text;
    end;
    begin
      perform fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, 'claude-opus-5-5', 'low', null, null, 21);
      v_a := v_a || 'entra'::text;
    exception when others then v_a := v_a || sqlstate::text;
    end;
    select coalesce(sum(x.centavos), 0), coalesce(sum(x.llamadas), 0) into v_antes, v_antes_n
      from asistente_costo_mes x where x.mes = v_mes and x.accion = 'contador_categorizar';
    v_l := fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, 'claude-opus-5-5', 'low', 'pv-c8-pruebas', 'ph-c8-pruebas', 3);
    v_r := fn_contador_lote_cerrar(v_l, '{"input": 1000000, "output": 100000, "cache_creacion": 200000, "cache_lectura": 3000000}');
    select r.relkind into v_k from pg_class r where r.oid = to_regclass('public.asistente_costo_mes');
    v_b := format('centavos %s (= 400 + 100 + 60 + 200) | gasto del mes: +%s centavos, +%s llamada(s), anotado en %s', v_r->>'centavos',
                  (select coalesce(sum(x.centavos), 0) from asistente_costo_mes x where x.mes = v_mes and x.accion = 'contador_categorizar') - v_antes,
                  (select coalesce(sum(x.llamadas), 0) from asistente_costo_mes x where x.mes = v_mes and x.accion = 'contador_categorizar') - v_antes_n,
                  v_r->>'anotado_en');
    if v_k = 'v' then
      v_b := v_b || format(' | asistente_uso: %s', (select format('%s · %s · %s · entrada %s · salida %s · leído %s · escrito %s · vueltas %s · %s · %s',
                                                                   u.accion, u.modelo, u.rol, u.entrada, u.salida, u.cache_lectura, u.cache_escritura,
                                                                   u.vueltas, u.costo_centavos, case when u.usuario_id = pg_temp.c8('dueno')::uuid then 'del dueño' else 'MAL' end)
                                                      from asistente_uso u order by u.id desc limit 1));
    else
      v_b := v_b || ' | asistente_uso: (asistente_costo_mes es una tabla aquí)';
    end if;
    v_c := format('contador_config: %s', (select format('pv %s · ph %s · ráfaga %s · error %s', c.prompt_version, c.prefijo_hash,
                                                   case when c.ultima_rafaga_el is not null then 'puesta' else 'MAL' end, coalesce(c.ultimo_error, 'ninguno'))
                                      from contador_config c where c.id = 1));
    begin
      perform fn_contador_lote_cerrar(v_l, '{"input": 1}');
      v_d := 'cerró DOS VECES';
    exception when others then v_d := format('dos veces: %s', sqlstate);
    end;
    v_l := fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, 'claude-opus-5-5', 'low', null, null, 1);
    -- (con esta abierta, otra no entra: dos «Proponer» a la vez pagarían dos veces)
    begin
      perform fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, 'claude-opus-5-5', 'low', null, null, 1);
      v_d := v_d || ' | dos a la vez: ENTRÓ';
    exception when others then
      v_d := v_d || format(' | dos a la vez: %s (%s)', sqlstate, case when sqlerrm ~ '^Ya hay una ráfaga en marcha .*espera' then 'en marcha' else sqlerrm end);
    end;
    begin
      perform fn_contador_lote_cerrar(v_l, '{"input": "mil"}');
      v_d := v_d || ' | uso mal: ENTRÓ';
    exception when others then v_d := v_d || format(' | uso mal: %s', sqlstate);
    end;
    v_r := fn_contador_lote_cerrar(v_l, '{}');
    v_d := v_d || format(' | sin uso: %s centavos', v_r->>'centavos');
    v_obt := format('modelos: %s | %s | %s | %s', array_to_string(v_a, ' '), v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (10, 'las ráfagas: solo Opus y Fable, el esfuerzo, hasta max_por_rafaga; cerrar calcula los centavos, anota el gasto del mes y guarda en contador_config; no se cierra dos veces; una sola a la vez',
    'modelos: 22023 22023 22023 22023 entra 22023 22023 | centavos 760 (= 400 + 100 + 60 + 200) | gasto del mes: +760 centavos, +1 llamada(s), anotado en asistente_uso | asistente_uso: contador_categorizar · claude-opus-5-5 · dueno · entrada 1000000 · salida 100000 · leído 3000000 · escrito 200000 · vueltas 3 · 760 · del dueño | contador_config: pv pv-c8-pruebas · ph ph-c8-pruebas · ráfaga puesta · error ninguno | dos veces: MX008 | dos a la vez: MX008 (en marcha) | uso mal: 22023 | sin uso: 0 centavos',
    v_obt,
    v_obt in ('modelos: 22023 22023 22023 22023 entra 22023 22023 | centavos 760 (= 400 + 100 + 60 + 200) | gasto del mes: +760 centavos, +1 llamada(s), anotado en asistente_uso | asistente_uso: contador_categorizar · claude-opus-5-5 · dueno · entrada 1000000 · salida 100000 · leído 3000000 · escrito 200000 · vueltas 3 · 760 · del dueño | contador_config: pv pv-c8-pruebas · ph ph-c8-pruebas · ráfaga puesta · error ninguno | dos veces: MX008 | dos a la vez: MX008 (en marcha) | uso mal: 22023 | sin uso: 0 centavos',
              'modelos: 22023 22023 22023 22023 entra 22023 22023 | centavos 760 (= 400 + 100 + 60 + 200) | gasto del mes: +760 centavos, +3 llamada(s), anotado en asistente_costo_mes | asistente_uso: (asistente_costo_mes es una tabla aquí) | contador_config: pv pv-c8-pruebas · ph ph-c8-pruebas · ráfaga puesta · error ninguno | dos veces: MX008 | dos a la vez: MX008 (en marcha) | uso mal: 22023 | sin uso: 0 centavos'));
end $$;


-- =====================================================================
-- Lo que contesta la IA, y lo que hace Edgar con ello
-- =====================================================================

-- 11. Una respuesta válida se guarda: pendiente, fuente «ia», de su ráfaga
--     y con su modelo, esfuerzo y versión del prompt; la propuesta
--     normalizada (la confianza a 3 decimales, el motivo recortado, los
--     flags conocidos y pide_obra puesto por la base según las cuentas, no
--     por la IA); las alternativas a cuentas que no se proponen se quitan
--     (y se dice cuántas); lo que se le dio (entrada) queda congelado sin
--     correos ni teléfonos, y con el sello de la trazabilidad (prompt_version,
--     prefijo_hash, reglas_version) entero aunque traiga tiras de ocho
--     dígitos o más dentro del hex; lo que contestó (salida) tal cual
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_r jsonb; p contador_propuestas; v_a text; v_b text; v_c text;
begin
  begin
    perform pg_temp.c8_montar();
    v_m := pg_temp.c8_cargo('c8-t11-1', pg_temp.c8('d')::date, 87.43, 'C8 PRUEBA THE HOME DEPOT 6341 OCALA FL');
    v_l := pg_temp.c8_lote(1);
    v_r := fn_contador_propuesta_guardar(v_m, v_l,
             jsonb_build_object('movimiento', jsonb_build_object('desc_norm', 'THE HOME DEPOT 6341 OCALA FL', 'memo', 'tel 352-555-1234 juan@mail.com'),
                                'proyectos', jsonb_build_array(pg_temp.c8('obra')), 'reglas_version', '9b808f0013a56fdb9b7f8bf12345678b',
                                'prefijo_hash', 'bf5998663c555f49375d52ee71fd08779266e39e1d9072e95809f711410a6ec6',
                                'prompt_version', '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff'),
             '{"id": "msg_01", "stop_reason": "end_turn", "content": [{"type": "text", "text": "{...}"}]}'::jsonb,
             jsonb_build_object('lineas', '[{"cuenta": "5100"}]'::jsonb, 'motivo', '  Home Depot es material de obra: va a 5100 y pide la obra  ',
                                'confianza', 0.91234, 'flags', '{"pide_obra": false, "capitalizable": false, "use_tax": true}'::jsonb,
                                'alternativas', '[{"cuenta": "6400", "motivo": "herramienta menor"}, {"cuenta": "6000", "motivo": "no vale"}, {"cuenta": "1010", "motivo": "tampoco"}]'::jsonb),
             'claude-opus-5-5', 'low', 'pv-c8-pruebas');
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_a := format('%s %s de la ráfaga %s, %s/%s/%s, pide_obra %s, alternativas fuera %s', p.estado, p.fuente,
                  case when p.lote_id = v_l then 'sí' else 'NO' end, p.modelo, p.effort, p.prompt_version, v_r->>'pide_obra', v_r->>'alternativas_fuera');
    v_b := format('propuesta: %s', p.propuesta::text);
    v_c := format('entrada: %s | salida: %s',
                  case when p.entrada::text !~ '352|juan|número' and p.entrada->'movimiento'->>'memo' = 'tel [teléfono] [correo]'
                            and p.entrada->>'reglas_version' = '9b808f0013a56fdb9b7f8bf12345678b'
                            and p.entrada->>'prefijo_hash' = 'bf5998663c555f49375d52ee71fd08779266e39e1d9072e95809f711410a6ec6'
                            and p.entrada->>'prompt_version' = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff'
                       then 'sin teléfono ni correo, con su sello entero' else p.entrada::text end,
                  case when p.salida->>'stop_reason' = 'end_turn' then 'tal cual' else 'MAL' end);
    v_c := v_c || format(' | bandeja: %s', (select format('%s · %s · %s · %s · pide_obra %s', b.fuente, b.resumen, b.confianza, b.flags::text, b.pide_obra::text)
                                              from v_contador_bandeja b where b.propuesta_id = p.id));
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (11, 'una respuesta válida se guarda: pendiente, de su ráfaga, normalizada, pide_obra lo pone la base, alternativas filtradas, entrada sin datos personales y con su sello entero, salida tal cual',
    'pendiente ia de la ráfaga sí, claude-opus-5-5/low/pv-c8-pruebas, pide_obra true, alternativas fuera 2 | propuesta: {"flags": {"use_tax": true, "pide_obra": true, "capitalizable": false}, "lineas": [{"cuenta": "5100"}], "motivo": "Home Depot es material de obra: va a 5100 y pide la obra", "confianza": 0.912, "alternativas": [{"cuenta": "6400", "motivo": "herramienta menor"}]} | entrada: sin teléfono ni correo, con su sello entero | salida: tal cual | bandeja: ia · 5100 Material · 0.912 · {"use_tax": true, "pide_obra": true, "capitalizable": false} · pide_obra true',
    v_obt,
    v_obt = 'pendiente ia de la ráfaga sí, claude-opus-5-5/low/pv-c8-pruebas, pide_obra true, alternativas fuera 2 | propuesta: {"flags": {"use_tax": true, "pide_obra": true, "capitalizable": false}, "lineas": [{"cuenta": "5100"}], "motivo": "Home Depot es material de obra: va a 5100 y pide la obra", "confianza": 0.912, "alternativas": [{"cuenta": "6400", "motivo": "herramienta menor"}]} | entrada: sin teléfono ni correo, con su sello entero | salida: tal cual | bandeja: ia · 5100 Material · 0.912 · {"use_tax": true, "pide_obra": true, "capitalizable": false} · pide_obra true');
end $$;

-- 12. Lo que no vale NO se guarda, y se dice por qué: una cuenta que no
--     se propone (6000, un banco, inexistente), 6 líneas, sin motivo, la
--     confianza fuera de 0..1, flags desconocidos, una obra que no existe,
--     una obra en una cuenta que no la lleva, montos que no suman, claves
--     que no se conocen, un movimiento que ya no está pendiente; nada queda
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_n0 bigint; v_res text[] := '{}'; v_r jsonb; v_casos jsonb; v_c jsonb;
begin
  begin
    perform pg_temp.c8_montar();
    v_m := pg_temp.c8_cargo('c8-t12-1', pg_temp.c8('d')::date, 100.00, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_l := pg_temp.c8_lote(1);
    v_n0 := (select count(*) from contador_propuestas);
    v_casos := jsonb_build_array(
      '{"lineas": [{"cuenta": "6000"}], "motivo": "sueldo", "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "1010"}], "motivo": "banco", "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "9999"}], "motivo": "no existe", "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "6300", "monto": "20"}, {"cuenta": "6300", "monto": "20"}, {"cuenta": "6300", "monto": "20"}, {"cuenta": "6300", "monto": "20"}, {"cuenta": "6300", "monto": "10"}, {"cuenta": "6300", "monto": "10"}], "motivo": "seis líneas", "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "6300"}], "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "6300"}], "motivo": "mucha confianza", "confianza": 1.5}'::jsonb,
      '{"lineas": [{"cuenta": "6300"}], "motivo": "flags raros", "confianza": 0.5, "flags": {"postear": true}}'::jsonb,
      '{"lineas": [{"cuenta": "5100", "proyecto_id": "obra-que-no-existe"}], "motivo": "obra inventada", "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "6300", "proyecto_id": "OBRA"}], "motivo": "obra donde no va", "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "6300", "monto": "60.00"}, {"cuenta": "6350", "monto": "30.00"}], "motivo": "no suman", "confianza": 0.5}'::jsonb,
      '{"lineas": [{"cuenta": "6300"}], "motivo": "clave rara", "confianza": 0.5, "postear": true}'::jsonb,
      '{"lineas": [{"cuenta": "6300", "asiento": "x"}], "motivo": "clave rara en la línea", "confianza": 0.5}'::jsonb,
      '{"lineas": [], "motivo": "sin líneas", "confianza": 0.5}'::jsonb);
    for v_c in select value from jsonb_array_elements(v_casos) loop
      v_c := replace(v_c::text, '"OBRA"', to_jsonb(pg_temp.c8('obra'))::text)::jsonb;
      v_r := fn_contador_propuesta_guardar(v_m, v_l, '{}'::jsonb, '{}'::jsonb, v_c, 'claude-opus-5-5', 'low', 'pv');
      v_res := v_res || coalesce(v_r->>'codigo', 'GUARDÓ');
    end loop;
    -- un modelo que no es Opus ni Fable, aunque la propuesta valga: no se guarda nada (22023)
    begin
      perform fn_contador_propuesta_guardar(v_m, v_l, '{}'::jsonb, '{}'::jsonb, '{"lineas": [{"cuenta": "6300"}], "motivo": "combustible", "confianza": 0.5}',
                                            'claude-sonnet-5-5', 'low', 'pv');
      v_res := v_res || 'GUARDÓ'::text;
    exception when others then v_res := v_res || sqlstate::text;
    end;
    -- un movimiento que ya no está pendiente (se clasificó)
    perform fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6300"}]', 'c8-pruebas', false);
    v_r := fn_contador_propuesta_guardar(v_m, v_l, '{}'::jsonb, '{}'::jsonb, '{"lineas": [{"cuenta": "6300"}], "motivo": "combustible", "confianza": 0.5}',
                                         'claude-opus-5-5', 'low', 'pv');
    v_res := v_res || (coalesce(v_r->>'codigo', 'GUARDÓ') || case when v_r->>'error' ~ 'ya no está pendiente' then ' (ya no está pendiente)' else '' end);
    v_obt := array_to_string(v_res, ' ') || format(' | guardadas %s (la de Edgar al clasificar)', (select count(*) from contador_propuestas) - v_n0);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (12, 'lo que no vale no se guarda y dice por qué: cuentas prohibidas, 6 líneas, sin motivo, confianza, flags, obras, montos, claves, modelo, movimiento ya clasificado',
    'MX004 MX004 MX004 22023 22023 22023 22023 MX006 MX006 MX001 22023 22023 22023 22023 MX008 (ya no está pendiente) | guardadas 1 (la de Edgar al clasificar)',
    v_obt,
    v_obt = 'MX004 MX004 MX004 22023 22023 22023 22023 MX006 MX006 MX001 22023 22023 22023 22023 MX008 (ya no está pendiente) | guardadas 1 (la de Edgar al clasificar)');
end $$;

-- 13. La pendiente anterior del mismo movimiento caduca cuando la IA propone
--     otra vez (con su nota), y solo hay una pendiente por movimiento (el
--     índice lo exige)
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_r1 jsonb; v_r2 jsonb; v_e text;
begin
  begin
    perform pg_temp.c8_montar();
    v_m := pg_temp.c8_cargo('c8-t13-1', pg_temp.c8('d')::date, 100.00, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_l := pg_temp.c8_lote(2);
    v_r1 := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'combustible', 0.8);
    v_r2 := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6350"}]', 'comida', 0.6);
    v_obt := format('primera %s, segunda %s, caducó %s | pendientes del movimiento %s | nota «%s»',
                    (select p.estado from contador_propuestas p where p.id = (v_r1->>'propuesta')::uuid),
                    (select p.estado from contador_propuestas p where p.id = (v_r2->>'propuesta')::uuid),
                    case when (v_r2->>'caducada')::uuid = (v_r1->>'propuesta')::uuid then 'la primera' else 'OTRA' end,
                    (select count(*) from contador_propuestas p where p.movimiento_id = v_m and p.estado = 'pendiente'),
                    (select regexp_replace(p.nota, '\(ráfaga [0-9a-f-]+\)', '(ráfaga …)') from contador_propuestas p where p.id = (v_r1->>'propuesta')::uuid));
    begin
      insert into contador_propuestas (movimiento_id, fuente, propuesta, estado)
      values (v_m, 'edgar', '{"lineas": [{"cuenta": "6300"}], "motivo": "x", "confianza": 1}', 'pendiente');
      v_e := 'ENTRÓ';
    exception when others then v_e := sqlstate;
    end;
    v_obt := v_obt || format(' | otra pendiente a mano: %s', v_e);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (13, 'la IA propone otra vez: la pendiente anterior caduca con su nota; una sola pendiente por movimiento',
    'primera caducada, segunda pendiente, caducó la primera | pendientes del movimiento 1 | nota «la IA propuso otra vez (ráfaga …)» | otra pendiente a mano: 23505',
    v_obt,
    v_obt = 'primera caducada, segunda pendiente, caducó la primera | pendientes del movimiento 1 | nota «la IA propuso otra vez (ráfaga …)» | otra pendiente a mano: 23505');
end $$;

-- 14. «ASÍ ES»: aprobar una propuesta de la IA sin obra deja su asiento
--     vivo por fn_banco_clasificar (c6) EN NOMBRE DEL DUEÑO (usuario_id el
--     dueño, rol_bd el de la base, camino puente, origen el movimiento),
--     con «Propuesta de la IA #<id> aprobada por Edgar: <motivo>» en la
--     descripción y en la procedencia; la propuesta queda aprobada con sus
--     líneas finales, quién, cuándo y el asiento; el movimiento sale de la
--     bandeja; la regla aprendida es limpia (C8 PRUEBA WAWA, «^C8 PRUEBA
--     WAWA»: sin el número de tienda ni la ciudad; origen aprobación) y el
--     siguiente cargo del mismo comercio sale por regla,
--     sin IA; aprobar dos veces, MX008
do $$
declare
  v_obt text; v_m uuid; v_m2 uuid; v_l uuid; v_r jsonb; p contador_propuestas; a asientos; v_a text; v_b text; v_c text; v_d text; v_e text;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_reglas('WAWA');
    v_m := pg_temp.c8_cargo('c8-t14-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_l := pg_temp.c8_lote(1);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'WAWA es una gasolinera: combustible del vehículo', 0.92);
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid);
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    select * into a from asientos where id = p.asiento_id;
    v_a := format('%s | asiento %s: %s | %s', v_r->>'estado', case when a.id is not null then 'vivo' else 'NO' end, pg_temp.c8_lineas(a.id),
                  format('usuario %s · rol_bd %s · camino %s · origen %s/%s · reversado %s',
                         case when a.usuario_id = pg_temp.c8('dueno')::uuid then 'el dueño' else 'OTRO' end,
                         case when a.rol_bd = fn_rol_llamante() then 'el de la base' else a.rol_bd end, a.camino, a.origen_tabla,
                         case when a.origen_id = v_m::text then 'el movimiento' else 'OTRO' end,
                         (exists (select 1 from asientos r where r.reversa_a = a.id))::text));
    v_b := format('descripción «%s» | procedencia %s',
                  regexp_replace(a.descripcion, p.id::text, '<id>'),
                  case when a.procedencia->>'motivo_edgar' = format('Propuesta de la IA #%s aprobada por Edgar: %s', p.id, 'WAWA es una gasolinera: combustible del vehículo')
                       then 'con el mismo motivo' else coalesce(a.procedencia->>'motivo_edgar', 'SIN motivo') end);
    v_c := format('propuesta: líneas finales %s, aprobada por %s %s, asiento %s | movimiento %s, %s en la bandeja', p.lineas_finales::text,
                  case when p.aprobado_por = pg_temp.c8('dueno')::uuid then 'el dueño' else 'OTRO' end,
                  case when p.aprobado_el is not null then 'hoy' else 'SIN fecha' end,
                  case when p.asiento_id = (select m.asiento_id from movimientos_banco m where m.id = v_m) then 'el del movimiento' else 'OTRO' end,
                  (select m.estado || '/' || m.casado_clase from movimientos_banco m where m.id = v_m),
                  case when exists (select 1 from v_banco_bandeja b where b.movimiento_id = v_m) then 'SIGUE' else 'ya no' end);
    v_d := format('regla: %s', (select format('%s · %s · %s · %s · pide_obra %s', r.nombre, r.patron, r.lineas::text, r.origen, r.pide_obra::text)
                                  from contador_reglas r where r.id = (v_r->'regla'->>'regla')::uuid));
    -- el siguiente WAWA: por regla, sin IA
    v_m2 := pg_temp.c8_cargo('c8-t14-2', pg_temp.c8('d')::date + 1, 48.10, 'C8 PRUEBA WAWA 5112 OCALA FL');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_d := v_d || format(' | el siguiente WAWA: %s', (select format('%s «%s» confianza %s', q.fuente, q.propuesta->>'motivo', q.propuesta->>'confianza')
                                                      from contador_propuestas q where q.id = pg_temp.c8_prop('c8-t14-2')));
    begin
      perform fn_contador_aprobar(p.id, pg_temp.c8('dueno')::uuid);
      v_e := 'aprobó DOS VECES';
    exception when others then v_e := format('dos veces: %s', sqlstate);
    end;
    v_obt := format('%s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (14, 'aprobar: el asiento vivo de c6 en nombre del dueño con «Propuesta de la IA #… aprobada por Edgar», la propuesta aprobada, el movimiento fuera de la bandeja, la regla aprendida limpia y el siguiente del comercio por regla',
    'aprobada | asiento vivo: 1010 -61.20 | 6300 61.20 | usuario el dueño · rol_bd el de la base · camino puente · origen movimientos_banco/el movimiento · reversado false | descripción «Propuesta de la IA #<id> aprobada por Edgar: WAWA es una gasolinera: combustible del vehículo: C8 PRUEBA WAWA 5234 BELLEVIEW FL» | procedencia con el mismo motivo | propuesta: líneas finales [{"cuenta": "6300"}], aprobada por el dueño hoy, asiento el del movimiento | movimiento casado/clasificado, ya no en la bandeja | regla: C8 PRUEBA WAWA · ^C8 PRUEBA WAWA · [{"cuenta": "6300"}] · aprobacion · pide_obra false | el siguiente WAWA: regla «Regla: C8 PRUEBA WAWA» confianza 1 | dos veces: MX008',
    v_obt,
    v_obt = 'aprobada | asiento vivo: 1010 -61.20 | 6300 61.20 | usuario el dueño · rol_bd el de la base · camino puente · origen movimientos_banco/el movimiento · reversado false | descripción «Propuesta de la IA #<id> aprobada por Edgar: WAWA es una gasolinera: combustible del vehículo: C8 PRUEBA WAWA 5234 BELLEVIEW FL» | procedencia con el mismo motivo | propuesta: líneas finales [{"cuenta": "6300"}], aprobada por el dueño hoy, asiento el del movimiento | movimiento casado/clasificado, ya no en la bandeja | regla: C8 PRUEBA WAWA · ^C8 PRUEBA WAWA · [{"cuenta": "6300"}] · aprobacion · pide_obra false | el siguiente WAWA: regla «Regla: C8 PRUEBA WAWA» confianza 1 | dos veces: MX008');
end $$;

-- 15. LA OBRA: una propuesta a 5100 (pide obra) no se aprueba sin ella
--     (MX008 «elige la obra», y nada entra al libro); con la obra, la línea
--     la lleva, queda «aprobada» (la obra se puso donde faltaba), su asiento
--     la lleva; la regla aprendida va sin obra y con pide_obra; el siguiente
--     cargo del comercio sale por regla y las pistas traen como candidata la
--     obra que Edgar eligió la última vez para ese comercio (veces_elegida
--     1, y es la única obra con pistas: 7c, confianza 0,70, DÉBIL), así que
--     la propuesta PIDE OBRA (la regla solo toma una candidata fuerte) y,
--     como Edgar la completa con otra, queda «aprobada» con la suya;
--     clasificar a mano a 5100 sin obra,
--     MX008 también; una obra que no existe, 22023. (El comercio es un supply
--     inventado y las pistas reales se quitan: así la única pista es lo que
--     la propia prueba aprobó.)
do $$
declare
  v_obt text; v_m uuid; v_m2 uuid; v_l uuid; v_r jsonb; v_pid uuid; v_a text; v_b text; v_c text; v_d text; v_n0 bigint; v_hint text;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_pistas();
    v_m := pg_temp.c8_cargo('c8-t15-1', pg_temp.c8('d')::date, 87.43, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_l := pg_temp.c8_lote(1);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'Zancudo Supply: material de obra', 0.9);
    v_pid := (v_r->>'propuesta')::uuid;
    v_n0 := (select count(*) from asientos);
    begin
      perform fn_contador_aprobar(v_pid, pg_temp.c8('dueno')::uuid);
      v_a := 'aprobó SIN OBRA';
    exception when others then
      get stacked diagnostics v_hint = pg_exception_hint;
      v_a := format('sin obra: %s %s, pista «%s»', sqlstate, case when sqlerrm ~ '^Elige la obra' then 'elige la obra' else sqlerrm end, v_hint);
    end;
    v_a := v_a || format(', asientos nuevos %s, propuesta %s', (select count(*) from asientos) - v_n0, (select q.estado from contador_propuestas q where q.id = v_pid));
    begin
      perform fn_contador_aprobar(v_pid, pg_temp.c8('dueno')::uuid, 'obra-que-no-existe');
      v_a := v_a || ' | obra inventada: ENTRÓ';
    exception when others then v_a := v_a || format(' | obra inventada: %s', sqlstate);
    end;
    v_r := fn_contador_aprobar(v_pid, pg_temp.c8('dueno')::uuid, pg_temp.c8('obra'));
    v_b := format('con obra: %s, líneas finales %s, asiento %s', v_r->>'estado',
                  replace((select q.lineas_finales::text from contador_propuestas q where q.id = v_pid), pg_temp.c8('obra'), '<obra>'),
                  replace(pg_temp.c8_lineas((v_r->>'asiento_id')::uuid), pg_temp.c8('obra'), '<obra>'));
    v_c := format('regla: %s', (select format('%s · %s · %s · pide_obra %s', r.nombre, r.patron, r.lineas::text, r.pide_obra::text)
                                  from contador_reglas r where r.id = (v_r->'regla'->>'regla')::uuid));
    v_m2 := pg_temp.c8_cargo('c8-t15-2', pg_temp.c8('d')::date + 1, 120.00, 'C8 PRUEBA ZANCUDO SUPPLY 2051 BELLEVIEW FL');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    -- (7c: la pista está —Edgar acaba de elegir la obra para este comercio,
    -- una vez, y es la única obra con pistas— y las pistas la traen como
    -- candidata con 0,70: débil; la regla no la toma y la propuesta pide
    -- obra, para que Edgar la elija en un toque entre las obras de las pistas)
    v_c := v_c || format(' | el siguiente: %s', (select format('%s «%s» %s', q.fuente, q.propuesta->>'motivo',
                                                               case when q.propuesta->'flags'->>'pide_obra' = 'true'
                                                                    then format('pide_obra (candidata %s conf %s %s «%s»)',
                                                                                case when q.pistas->'candidata'->>'proyecto_id' = pg_temp.c8('obra') then '<obra>'
                                                                                     else coalesce(q.pistas->'candidata'->>'proyecto_id', 'ninguna') end,
                                                                                q.pistas->'candidata'->>'confianza',
                                                                                case when (q.pistas->'candidata'->>'fuerte')::boolean then 'FUERTE' else 'débil' end,
                                                                                replace(q.pistas->'candidata'->>'motivo', (select p.nombre from proyectos p where p.id = pg_temp.c8('obra')), '<obra>'))
                                                                    when q.propuesta->'obra'->>'proyecto_id' = pg_temp.c8('obra')
                                                                    then format('CON la obra (conf %s)', q.propuesta->'obra'->>'confianza')
                                                                    else 'MAL ' || q.propuesta::text end)
                                                 from contador_propuestas q where q.id = pg_temp.c8_prop('c8-t15-2')));
    begin
      perform fn_contador_clasificar(v_m2, pg_temp.c8('dueno')::uuid, '[{"cuenta": "5100"}]', null, false);
      v_d := 'a mano sin obra: ENTRÓ';
    exception when others then v_d := format('a mano sin obra: %s', sqlstate);
    end;
    v_r := fn_contador_aprobar(pg_temp.c8_prop('c8-t15-2'), pg_temp.c8('dueno')::uuid, pg_temp.c8('obra2'));
    -- (la propuesta pedía obra y Edgar la completa con la suya: aprobada)
    v_d := v_d || format(' | el siguiente con otra obra: %s, %s', v_r->>'estado',
                         replace(pg_temp.c8_lineas((v_r->>'asiento_id')::uuid), pg_temp.c8('obra2'), '<obra2>'));
    v_obt := format('%s | %s | %s | %s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (15, 'la obra: sin ella MX008 «elige la obra» (nada entra); con ella la línea la lleva y queda aprobada; la regla sin obra y con pide_obra; el siguiente por regla con una sola elección (la única obra: 0,70, débil: 7c) pide obra con la candidata en las pistas, y con la obra de Edgar queda aprobada',
    'sin obra: MX008 elige la obra, pista «elige la obra», asientos nuevos 0, propuesta pendiente | obra inventada: 22023 | con obra: aprobada, líneas finales [{"cuenta": "5100", "proyecto_id": "<obra>"}], asiento 1010 -87.43 | 5100 87.43 obra:<obra> | regla: C8 PRUEBA ZANCUDO SUPPLY · ^C8 PRUEBA ZANCUDO SUPPLY · [{"cuenta": "5100"}] · pide_obra true | el siguiente: regla «Regla: C8 PRUEBA ZANCUDO SUPPLY» pide_obra (candidata <obra> conf 0.70 débil «<obra> es la única obra con pistas esos días; Edgar eligió esa obra la última vez con C8 PRUEBA ZANCUDO SUPPLY») | a mano sin obra: MX008 | el siguiente con otra obra: aprobada, 1010 -120.00 | 5100 120.00 obra:<obra2>',
    v_obt,
    v_obt = 'sin obra: MX008 elige la obra, pista «elige la obra», asientos nuevos 0, propuesta pendiente | obra inventada: 22023 | con obra: aprobada, líneas finales [{"cuenta": "5100", "proyecto_id": "<obra>"}], asiento 1010 -87.43 | 5100 87.43 obra:<obra> | regla: C8 PRUEBA ZANCUDO SUPPLY · ^C8 PRUEBA ZANCUDO SUPPLY · [{"cuenta": "5100"}] · pide_obra true | el siguiente: regla «Regla: C8 PRUEBA ZANCUDO SUPPLY» pide_obra (candidata <obra> conf 0.70 débil «<obra> es la única obra con pistas esos días; Edgar eligió esa obra la última vez con C8 PRUEBA ZANCUDO SUPPLY») | a mano sin obra: MX008 | el siguiente con otra obra: aprobada, 1010 -120.00 | 5100 120.00 obra:<obra2>');
end $$;

-- 16. «SEGÚN YO» (clasificar): con una propuesta de la IA a 6300, Edgar
--     dice 6400: queda «editada», con sus líneas finales, su motivo detrás
--     del de la IA en la descripción del asiento, y la regla aprende lo de
--     Edgar; sin propuesta delante, se inserta una fuente «edgar» ya
--     aprobada (el rastro es uno); con recordar = false no se crea regla;
--     los errores de c6 pasan tal cual (un movimiento ya casado: MX008 de
--     fn_banco_tomar); una línea con una cuenta prohibida ni llega a c6
do $$
declare
  v_obt text; v_m uuid; v_m2 uuid; v_l uuid; v_r jsonb; p contador_propuestas; a asientos; v_a text; v_b text; v_c text; v_d text; v_n0 bigint;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_reglas('WAWA|SHELL');
    v_m := pg_temp.c8_cargo('c8-t16-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_l := pg_temp.c8_lote(1);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'WAWA es una gasolinera: combustible', 0.9);
    v_r := fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6400"}]', 'fue hielo y guantes para la cuadrilla', true);
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    select * into a from asientos where id = p.asiento_id;
    v_a := format('%s %s, finales %s, asiento %s | «%s» | regla %s', v_r->>'estado', p.fuente, p.lineas_finales::text, pg_temp.c8_lineas(a.id),
                  regexp_replace(a.descripcion, p.id::text, '<id>'),
                  (select format('%s → %s', r.nombre, r.lineas::text) from contador_reglas r where r.id = (v_r->'regla'->>'regla')::uuid));
    -- sin propuesta delante, y sin recordar
    v_m2 := pg_temp.c8_cargo('c8-t16-2', pg_temp.c8('d')::date, 45.00, 'C8 PRUEBA SHELL OIL 57544 OCALA FL');
    v_n0 := (select count(*) from contador_reglas);
    v_r := fn_contador_clasificar(v_m2, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6300"}]', null, false);
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    select * into a from asientos where id = p.asiento_id;
    v_b := format('sin propuesta: %s %s, «%s», reglas nuevas %s', p.fuente, p.estado, a.descripcion, (select count(*) from contador_reglas) - v_n0);
    -- el error de c6, tal cual
    begin
      perform fn_contador_clasificar(v_m2, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6300"}]', null, false);
      v_c := 'otra vez: ENTRÓ';
    exception when others then
      v_c := format('otra vez: %s %s', sqlstate, case when sqlerrm ~ 'ya está casado' and sqlerrm ~ 'fn_banco_descasar' then '«ya está casado… fn_banco_descasar» (c6)' else sqlerrm end);
    end;
    begin
      perform fn_contador_clasificar(v_m2, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6000"}]', null, false);
      v_d := 'a 6000: ENTRÓ';
    exception when others then v_d := format('a 6000: %s %s', sqlstate, case when sqlerrm ~ 'sueldo' then '«es sueldo»' else sqlerrm end);
    end;
    v_obt := format('%s | %s | %s | %s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (16, 'clasificar: con propuesta distinta queda editada (y la regla aprende lo de Edgar); sin propuesta, una de Edgar aprobada; sin recordar no hay regla; los errores de c6 pasan tal cual',
    'editada ia, finales [{"cuenta": "6400"}], asiento 1010 -61.20 | 6400 61.20 | «Propuesta de la IA #<id> editada por Edgar: WAWA es una gasolinera: combustible · Edgar: fue hielo y guantes para la cuadrilla: C8 PRUEBA WAWA 5234 BELLEVIEW FL» | regla C8 PRUEBA WAWA → [{"cuenta": "6400"}] | sin propuesta: edgar aprobada, «Clasificado por Edgar desde la bandeja (fase 7): C8 PRUEBA SHELL OIL 57544 OCALA FL», reglas nuevas 0 | otra vez: MX008 «ya está casado… fn_banco_descasar» (c6) | a 6000: MX004 «es sueldo»',
    v_obt,
    v_obt = 'editada ia, finales [{"cuenta": "6400"}], asiento 1010 -61.20 | 6400 61.20 | «Propuesta de la IA #<id> editada por Edgar: WAWA es una gasolinera: combustible · Edgar: fue hielo y guantes para la cuadrilla: C8 PRUEBA WAWA 5234 BELLEVIEW FL» | regla C8 PRUEBA WAWA → [{"cuenta": "6400"}] | sin propuesta: edgar aprobada, «Clasificado por Edgar desde la bandeja (fase 7): C8 PRUEBA SHELL OIL 57544 OCALA FL», reglas nuevas 0 | otra vez: MX008 «ya está casado… fn_banco_descasar» (c6) | a 6000: MX004 «es sueldo»');
end $$;

-- 17. «NO ES ESO» (rechazar): la propuesta queda rechazada con el motivo de
--     Edgar (o uno de fábrica), quién y cuándo; nada entra al libro; el
--     movimiento sigue en la bandeja y vuelve a esperar propuesta; una
--     rechazada no se aprueba ni se rechaza otra vez (MX008); la IA sí
--     puede proponer otra cosa después
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_r jsonb; p contador_propuestas; v_a text; v_b text; v_c text; v_n0 bigint;
begin
  begin
    perform pg_temp.c8_montar();
    v_m := pg_temp.c8_cargo('c8-t17-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_l := pg_temp.c8_lote(1);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6350"}]', 'una comida', 0.4);
    v_n0 := (select count(*) from asientos);
    v_r := fn_contador_rechazar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, '  no fue comida, fue gasolina ');
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_a := format('%s «%s» por %s %s, asientos nuevos %s | movimiento %s, en la bandeja %s, espera propuesta %s', p.estado, p.motivo_edgar,
                  case when p.aprobado_por = pg_temp.c8('dueno')::uuid then 'el dueño' else 'OTRO' end,
                  case when p.aprobado_el is not null then 'hoy' else 'SIN fecha' end, (select count(*) from asientos) - v_n0,
                  (select m.estado from movimientos_banco m where m.id = v_m),
                  (exists (select 1 from v_banco_bandeja b where b.movimiento_id = v_m))::text,
                  (exists (select 1 from fn_contador_candidatos() c where c.movimiento_id = v_m))::text);
    begin
      perform fn_contador_aprobar(p.id, pg_temp.c8('dueno')::uuid);
      v_b := 'aprobar la rechazada: ENTRÓ';
    exception when others then v_b := format('aprobar la rechazada: %s', sqlstate);
    end;
    begin
      perform fn_contador_rechazar(p.id, pg_temp.c8('dueno')::uuid, 'otra vez');
      v_b := v_b || ' | rechazar otra vez: ENTRÓ';
    exception when others then v_b := v_b || format(' | rechazar otra vez: %s', sqlstate);
    end;
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'combustible', 0.9);
    v_r := fn_contador_rechazar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, null);
    v_c := format('la IA propone otra: %s | sin motivo: «%s»', (select q.estado from contador_propuestas q where q.id = (v_r->>'propuesta')::uuid),
                  v_r->>'motivo_edgar');
    v_c := v_c || format(' | bandeja de la IA: %s %s', (select b.estado from v_contador_bandeja b where b.movimiento_id = v_m),
                         (select count(*) from v_contador_bandeja b where b.movimiento_id = v_m));
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (17, 'rechazar: rechazada con el motivo de Edgar, nada en el libro, el movimiento sigue y vuelve a esperar; no se aprueba ni se rechaza dos veces; la IA puede proponer otra',
    'rechazada «no fue comida, fue gasolina» por el dueño hoy, asientos nuevos 0 | movimiento pendiente, en la bandeja true, espera propuesta true | aprobar la rechazada: MX008 | rechazar otra vez: MX008 | la IA propone otra: rechazada | sin motivo: «No es eso (Edgar, desde la bandeja)» | bandeja de la IA: rechazada 1',
    v_obt,
    v_obt = 'rechazada «no fue comida, fue gasolina» por el dueño hoy, asientos nuevos 0 | movimiento pendiente, en la bandeja true, espera propuesta true | aprobar la rechazada: MX008 | rechazar otra vez: MX008 | la IA propone otra: rechazada | sin motivo: «No es eso (Edgar, desde la bandeja)» | bandeja de la IA: rechazada 1');
end $$;


-- =====================================================================
-- Las reglas que dicta Edgar, y lo que la base sabe sacar sola
-- =====================================================================

-- 18. El alta de una regla: válida (con cuántos casan ahora, en su cuenta
--     del banco o en todas); y todos sus frenos: patrón inválido o que casa
--     con todo, cuenta que no se propone, partes que no suman 1 (o sin
--     parte con varias líneas), repetida, cuenta del banco que no lo es,
--     nombre corto, obra que no existe, obra en cuenta que no la lleva;
--     v_contador_reglas la enseña con sus cuentas en texto
do $$
declare
  v_obt text; v_m uuid; v_r jsonb; v_res text[] := '{}'; v_q text; v_a text; v_b text; v_id uuid;
begin
  begin
    perform pg_temp.c8_montar();
    v_m := pg_temp.c8_cargo('c8-t18-1', pg_temp.c8('d')::date, 171.98, 'C8 PRUEBA CES 1040 TAMPA FL');
    v_r := fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, ' CES (supply) ', '^C8 PRUEBA CES ', '[{"cuenta": "5100"}]');
    v_a := format('válida: «%s» %s casan_ahora %s, pide_obra %s', v_r->>'nombre', v_r->>'origen', v_r->>'casan_ahora', v_r->>'pide_obra');
    v_id := (v_r->>'id')::uuid;
    v_r := fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'CES en la tarjeta', '^C8 PRUEBA CES 1040', '[{"cuenta": "5100"}]', pg_temp.c8('tarjeta'));
    v_a := v_a || format(' | en la tarjeta: casan_ahora %s', v_r->>'casan_ahora');
    foreach v_q in array array[
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'mal', '(', '[{"cuenta": "5100"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'todo', '.*', '[{"cuenta": "5100"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'sueldo', '^GUSTO', '[{"cuenta": "6000"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'partes', '^ALLY', '[{"cuenta": "2540", "parte": "0.5"}, {"cuenta": "7100", "parte": "0.6"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'sin parte', '^ALLY', '[{"cuenta": "2540"}, {"cuenta": "7100"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'repetida', '^C8 PRUEBA CES ', '[{"cuenta": "5500"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'banco raro', '^X', '[{"cuenta": "5100"}]', '6300')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'X', '^X', '[{"cuenta": "5100"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'obra rara', '^X', '[{"cuenta": "5100", "proyecto_id": "obra-que-no-existe"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'obra donde no', '^X', '[{"cuenta": "6300", "proyecto_id": "OBRA"}]')$q$,
      $q$select fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'seis', '^X', '[{"cuenta": "5100"}, {"cuenta": "5100"}, {"cuenta": "5100"}, {"cuenta": "5100"}, {"cuenta": "5100"}, {"cuenta": "5100"}]')$q$] loop
      begin
        execute replace(v_q, '"OBRA"', '"' || pg_temp.c8('obra') || '"');
        v_res := v_res || 'ENTRÓ'::text;
      exception when others then v_res := v_res || sqlstate::text;
      end;
    end loop;
    v_b := format('vista: %s', (select format('%s → %s · activa %s · pendientes %s', v.nombre, v.cuentas_texto, v.activa::text, v.pendientes)
                                  from v_contador_reglas v where v.id = v_id));   -- (por su id: Edgar podría tener una regla con ese nombre)
    v_obt := format('%s | frenos: %s | %s', v_a, array_to_string(v_res, ' '), v_b);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (18, 'el alta de una regla: válida (y cuántos casan ahora, en su cuenta o en todas) y todos sus frenos; la vista la enseña',
    'válida: «CES (supply)» edgar casan_ahora 1, pide_obra true | en la tarjeta: casan_ahora 0 | frenos: 22023 22023 MX004 MX001 22023 MX008 MX004 22023 MX006 MX006 22023 | vista: CES (supply) → 5100 Material · activa true · pendientes 0',
    v_obt,
    v_obt = 'válida: «CES (supply)» edgar casan_ahora 1, pide_obra true | en la tarjeta: casan_ahora 0 | frenos: 22023 22023 MX004 MX001 22023 MX008 MX004 22023 MX006 MX006 22023 | vista: CES (supply) → 5100 Material · activa true · pendientes 0');
end $$;

-- 19. La baja de una regla: con su motivo (queda en las notas), activa =
--     false, sus propuestas pendientes caducan (con su nota) y nada se
--     borra; sin motivo, 22023; dos veces, MX008; el patrón queda libre
--     para otra regla
do $$
declare
  v_obt text; v_m uuid; v_rid uuid; v_r jsonb; v_a text; v_b text; v_c text;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_reglas('WAWA');
    v_m := pg_temp.c8_cargo('c8-t19-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_rid := (fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Wawa', '^C8 PRUEBA WAWA', '[{"cuenta": "6300"}]')->>'id')::uuid;
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    -- (la propuesta del movimiento sembrado, nunca «la de la regla»: en
    -- producción una regla que casara con cargos reales tendría varias, y
    -- una subconsulta escalar se caería con 21000)
    v_a := format('antes: propuesta %s', (select q.estado from contador_propuestas q where q.regla_id = v_rid and q.movimiento_id = v_m));
    begin
      perform fn_contador_regla_baja(v_rid, pg_temp.c8('dueno')::uuid, '');
      v_a := v_a || ' | sin motivo: ENTRÓ';
    exception when others then v_a := v_a || format(' | sin motivo: %s', sqlstate);
    end;
    v_r := fn_contador_regla_baja(v_rid, pg_temp.c8('dueno')::uuid, 'ya no compro ahí');
    v_b := format('baja: activa %s, caducadas %s, notas «%s», propuesta %s, «%s»', v_r->>'activa', v_r->>'propuestas_caducadas',
                  regexp_replace(v_r->>'notas', '[0-9]{4}-[0-9]{2}-[0-9]{2}', '<fecha>', 'g'),
                  (select q.estado from contador_propuestas q where q.regla_id = v_rid and q.movimiento_id = v_m),
                  (select regexp_replace(q.nota, '[0-9]{4}-[0-9]{2}-[0-9]{2}', '<fecha>') from contador_propuestas q
                    where q.regla_id = v_rid and q.movimiento_id = v_m));
    begin
      perform fn_contador_regla_baja(v_rid, pg_temp.c8('dueno')::uuid, 'otra vez');
      v_c := 'dos veces: ENTRÓ';
    exception when others then v_c := format('dos veces: %s', sqlstate);
    end;
    v_c := v_c || format(' | reglas %s (ninguna borrada) | el patrón libre: %s',
                         (select count(*) from contador_reglas r where r.id = v_rid),
                         (fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Wawa otra vez', '^C8 PRUEBA WAWA', '[{"cuenta": "6350"}]')->>'activa'));
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (19, 'la baja de una regla: con su motivo en las notas, sus pendientes caducan, nada se borra; sin motivo 22023; dos veces MX008; el patrón queda libre',
    'antes: propuesta pendiente | sin motivo: 22023 | baja: activa false, caducadas 1, notas «la dictó Edgar el <fecha>' || E'\n' || 'baja el <fecha>: ya no compro ahí», propuesta caducada, «<fecha>: la regla «Wawa» se dio de baja (ya no compro ahí)» | dos veces: MX008 | reglas 1 (ninguna borrada) | el patrón libre: true',
    v_obt,
    v_obt = 'antes: propuesta pendiente | sin motivo: 22023 | baja: activa false, caducadas 1, notas «la dictó Edgar el <fecha>' || E'\n' || 'baja el <fecha>: ya no compro ahí», propuesta caducada, «<fecha>: la regla «Wawa» se dio de baja (ya no compro ahí)» | dos veces: MX008 | reglas 1 (ninguna borrada) | el patrón libre: true');
end $$;

-- 20. Lo que la base saca sola: el comercio de una descripción del banco
--     (sin números, sin la forma de pago delante, sin la ciudad ni el
--     estado del final; un cheque, un número o una palabra del banco solos
--     no son un comercio), el escape de un texto para un patrón, si un
--     patrón vale, y lo que se tapa antes de dárselo a la IA: el correo tal
--     cual y en la forma normalizada de c6, el teléfono, la cuenta; un hash
--     o un uuid enteros se dejan; desc_norm con su descripción cruda tapa el
--     correo de cualquier dominio
do $$
declare
  v_obt text; v_a text; v_b text; v_c text;
begin
  begin
    select string_agg(coalesce(fn_contador_nombre_comercio(x), '∅'), ' · ' order by o) into v_a
      from unnest(array['THE HOME DEPOT 6341 OCALA FL', 'WAWA 5234 BELLEVIEW FL', '7 ELEVEN 34271 OCALA FL', 'TST FIREHOUSE SUBS OCALA FL',
                        'SQ JOES ELECTRIC SUPPLY OCALA FL', 'POS DEBIT WAWA 5234 BELLEVIEW FL', 'AMAZON MKTPL 2K3J9 AMZN COM BILL WA',
                        'NETFLIX COM 866 579 7172 CA', 'CHECK 1043', '1043', 'ZELLE', 'IRS USATAXPYMT 220261029 EDGAR', 'ZELLE PAYMENT TO JUAN PEREZ JPM99ABC',
                        'MIAMI', '', 'AB']) with ordinality as t(x, o);
    v_b := format('escape %s | patrón: «(» %s · «.*» %s · «^WAWA» %s | tapa: %s',
                  fn_contador_regex_escapar('A.B (C) $5*'),
                  case when fn_contador_regex_valida('(') ~ 'no es una expresión regular válida' then 'no vale' else coalesce(fn_contador_regex_valida('('), 'VALE') end,
                  case when fn_contador_regex_valida('.*') ~ 'casa con un texto vacío' then 'casa con todo' else coalesce(fn_contador_regex_valida('.*'), 'VALE') end,
                  coalesce(fn_contador_regex_valida('^WAWA'), 'vale'),
                  fn_contador_sin_datos('juan@mail.com tel 352-555-1234 o (352) 555 1234 acct 12345678 tienda 6341 fecha 10/15 ref 2K3J9'));
    -- lo que NO se tapa (un hash o un uuid enteros: el sello de la
    -- trazabilidad, aunque traigan ocho dígitos seguidos), el correo como lo
    -- deja c6 («JPEREZ MAIL COM»), y desc_norm por fn_contador_sin_datos_norm
    -- con su descripción cruda: el correo de un dominio cualquiera, el
    -- teléfono y la cuenta en su forma normalizada, y nada más
    v_c := format('hash %s · uuid %s · normalizado %s | desc_norm: zelle «%s» · dominio propio «%s» · sin correo «%s»',
                  case when fn_contador_sin_datos('bf5998663c555f49375d52ee71fd08779266e39e1d9072e95809f711410a6ec6')
                            = 'bf5998663c555f49375d52ee71fd08779266e39e1d9072e95809f711410a6ec6' then 'entero' else 'TOCADO' end,
                  case when fn_contador_sin_datos('12345678-1234-4123-8123-123456789012') = '12345678-1234-4123-8123-123456789012' then 'entero' else 'TOCADO' end,
                  fn_contador_sin_datos('ZELLE A JUAN JPEREZ GMAIL COM Y ANA MARIA HOTMAIL NET'),
                  fn_contador_sin_datos_norm('ZELLE PAYMENT TO JUAN PEREZ JPEREZ MAIL COM 305 555 1234 ACCT 1234567890',
                                             'ZELLE PAYMENT TO JUAN PEREZ JPEREZ@MAIL.COM 305-555-1234 ACCT 1234567890'),
                  fn_contador_sin_datos_norm('PAGO A JUAN PEREZELECTRIC COM REF 44', 'Pago a juan@perezelectric.com ref 44', null),
                  fn_contador_sin_datos_norm('WAWA 5234 BELLEVIEW FL', 'WAWA 5234 BELLEVIEW FL', 'nota sin correo'));
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
  exception when others then
    v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (20, 'el comercio de una descripción del banco, el escape y la validez de un patrón, y lo que se tapa (correos tal cual y normalizados, teléfonos, números de cuenta; nunca un hash ni un uuid)',
    'THE HOME DEPOT · WAWA · 7 ELEVEN · TST FIREHOUSE SUBS · SQ JOES ELECTRIC SUPPLY · WAWA · AMAZON MKTPL · NETFLIX · ∅ · ∅ · ∅ · IRS USATAXPYMT · ZELLE PAYMENT TO JUAN PEREZ · ∅ · ∅ · ∅ | escape A\.B \(C\) \$5\* | patrón: «(» no vale · «.*» casa con todo · «^WAWA» vale | tapa: [correo] tel [teléfono] o [teléfono] acct [número] tienda 6341 fecha 10/15 ref 2K3J9 | hash entero · uuid entero · normalizado ZELLE A JUAN [correo] Y ANA [correo] | desc_norm: zelle «ZELLE PAYMENT TO JUAN PEREZ [correo] [teléfono] ACCT [número]» · dominio propio «PAGO A [correo] REF 44» · sin correo «WAWA 5234 BELLEVIEW FL»',
    v_obt,
    v_obt = 'THE HOME DEPOT · WAWA · 7 ELEVEN · TST FIREHOUSE SUBS · SQ JOES ELECTRIC SUPPLY · WAWA · AMAZON MKTPL · NETFLIX · ∅ · ∅ · ∅ · IRS USATAXPYMT · ZELLE PAYMENT TO JUAN PEREZ · ∅ · ∅ · ∅ | escape A\.B \(C\) \$5\* | patrón: «(» no vale · «.*» casa con todo · «^WAWA» vale | tapa: [correo] tel [teléfono] o [teléfono] acct [número] tienda 6341 fecha 10/15 ref 2K3J9 | hash entero · uuid entero · normalizado ZELLE A JUAN [correo] Y ANA [correo] | desc_norm: zelle «ZELLE PAYMENT TO JUAN PEREZ [correo] [teléfono] ACCT [número]» · dominio propio «PAGO A [correo] REF 44» · sin correo «WAWA 5234 BELLEVIEW FL»');
end $$;


-- =====================================================================
-- El control, la suplantación y las vistas
-- =====================================================================

-- 21. EL CONTROL en rojo cuando toca, y de vuelta a verde: 60 (una
--     aprobada cuyo asiento se des-casa a mano → rojo; Edgar la cierra con
--     fn_contador_caducar → verde; caducar con el asiento vivo o una
--     pendiente, MX008), 61 (un asiento que dice «Propuesta de la IA #…»
--     sin su propuesta aprobada), 62 (la cuenta de una regla activa se
--     desactiva), 63 (una fn_contador_* ejecutable por la API; una tabla
--     sin RLS), 70 (el gasto sobre el tope), 71 (una pendiente de 8 días),
--     72 (una ráfaga con error; una que se quedó abierta más de cinco
--     minutos —la función se cortó—, que la base da por perdida con su
--     error al abrir la siguiente), 73 (sin ráfaga nunca y cargos de hace
--     más de dos días; tras una ráfaga, verde)
do $$
declare
  v_obt text; v_m uuid; v_mv uuid; v_l uuid; v_r jsonb; v_pid uuid; v_a text; v_b text; v_c text; v_d text; v_e text; v_f text; v_g text; v_h text;
  v_antes text;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_al_dia();
    perform pg_temp.c8_sin_reglas('WAWA|SHELL|NFPA|NETFLIX|LOWES');
    -- (las propuestas pendientes REALES de más de siete días, como de hoy
    -- —se deshace—: la 71 se mira con lo que la prueba siembra, no con lo
    -- que Edgar tenga esperando)
    update contador_propuestas set creado_el = now() where estado = 'pendiente' and creado_el < now() - interval '7 days';
    v_antes := pg_temp.c8_rojos('cuadre');
    -- 73 primero: sin ráfaga nunca y un cargo de hace 3 días sin propuesta
    update contador_config set ultima_rafaga_el = null, ultimo_error = null, ultimo_error_el = null where id = 1;
    v_mv := pg_temp.c8_cargo('c8-t21-0', pg_temp.c8('hoy')::date - 3, 33.00, 'C8 PRUEBA LOWES 1077 OCALA FL');
    v_h := format('73 sin ráfaga: %s', pg_temp.c8_fila(73));
    -- 60: aprobar y des-casar a mano
    v_m := pg_temp.c8_cargo('c8-t21-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_l := pg_temp.c8_lote(1);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'combustible', 0.9);
    v_pid := (v_r->>'propuesta')::uuid;
    begin
      perform fn_contador_caducar(v_pid, pg_temp.c8('dueno')::uuid, 'c8-pruebas');
      v_a := 'caducar la pendiente: ENTRÓ';
    exception when others then v_a := format('caducar la pendiente: %s', sqlstate);
    end;
    perform fn_contador_aprobar(v_pid, pg_temp.c8('dueno')::uuid, null, false);
    perform fn_contador_lote_cerrar(v_l, '{"input": 1000, "output": 100}');
    v_h := v_h || format(' | tras la ráfaga: %s', pg_temp.c8_fila(73));
    begin
      perform fn_contador_caducar(v_pid, pg_temp.c8('dueno')::uuid, 'c8-pruebas');
      v_a := v_a || ' | caducar con el asiento vivo: ENTRÓ';
    exception when others then v_a := v_a || format(' | caducar con el asiento vivo: %s', sqlstate);
    end;
    v_a := v_a || format(' | 60 aprobada: %s', pg_temp.c8_fila(60));
    perform pg_temp.c8_descasar(v_m, 'c8-pruebas: estaba mal');
    v_a := v_a || format(' → des-casada: %s (%s)', pg_temp.c8_fila(60),
                         case when (select c.detalle from v_contador_control c where c.orden = 60) ~ 'está reversado.*fn_contador_caducar' then 'dice el asiento reversado y qué hacer' else 'MAL' end);
    perform fn_contador_caducar(v_pid, pg_temp.c8('dueno')::uuid, 'estaba mal: era otra cosa');
    v_a := v_a || format(' → caducada: %s, movimiento %s', pg_temp.c8_fila(60),
                         case when exists (select 1 from fn_contador_candidatos() c where c.movimiento_id = v_m) then 'vuelve a esperar' else 'MAL' end);
    -- 61: el asiento dice «Propuesta de la IA #…» y la propuesta ya no está aprobada
    v_r := fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6300"}]', null, false);
    v_r := pg_temp.c8_ia(pg_temp.c8_cargo('c8-t21-2', pg_temp.c8('d')::date, 45.00, 'C8 PRUEBA SHELL OIL 57544 OCALA FL'), pg_temp.c8_lote(1), '[{"cuenta": "6300"}]', 'combustible', 0.9);
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, null, false);
    v_b := format('61 aprobada: %s', pg_temp.c8_fila(61));
    update contador_propuestas set estado = 'rechazada', asiento_id = null where id = (v_r->>'propuesta')::uuid;
    v_b := v_b || format(' → sin su aprobada: %s', pg_temp.c8_fila(61));
    update contador_propuestas set estado = 'aprobada', asiento_id = (v_r->>'asiento_id')::uuid where id = (v_r->>'propuesta')::uuid;
    v_b := v_b || format(' → otra vez: %s', pg_temp.c8_fila(61));
    -- 62: la cuenta de una regla activa se desactiva
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'NFPA', '^C8 PRUEBA NFPA', '[{"cuenta": "6800"}]');
    v_c := format('62: %s', pg_temp.c8_fila(62));
    update cuentas set activa = false where codigo = '6800';
    v_c := v_c || format(' → cuenta inactiva: %s (%s)', pg_temp.c8_fila(62),
                         case when (select c.detalle from v_contador_control c where c.orden = 62) ~ 'NFPA → 6800' then 'nombra la regla' else 'MAL' end);
    update cuentas set activa = true where codigo = '6800';
    v_c := v_c || format(' → otra vez: %s', pg_temp.c8_fila(62));
    -- 63: una función en la API; una tabla sin RLS
    v_d := format('63: %s', pg_temp.c8_fila(63));
    execute 'grant execute on function public.fn_contador_tope() to anon';
    v_d := v_d || format(' → fn en la API: %s', pg_temp.c8_fila(63));
    execute 'revoke execute on function public.fn_contador_tope() from anon';
    execute 'alter table public.contador_reglas disable row level security';
    v_d := v_d || format(' → sin RLS: %s', pg_temp.c8_fila(63));
    execute 'alter table public.contador_reglas enable row level security';
    v_d := v_d || format(' → otra vez: %s', pg_temp.c8_fila(63));
    -- 70: el tope
    v_e := format('70: %s', pg_temp.c8_fila(70));
    update contador_config set tope_mes_centavos = 0 where id = 1;
    v_e := v_e || format(' → tope 0: %s (%s)', pg_temp.c8_fila(70),
                         case when (select c.detalle from v_contador_control c where c.orden = 70) ~ '\$[0-9,]+\.[0-9]{2}' then 'en dólares' else 'MAL' end);
    update contador_config set tope_mes_centavos = 1000000 where id = 1;
    -- 71: una pendiente de 8 días
    v_r := pg_temp.c8_ia(pg_temp.c8_cargo('c8-t21-3', pg_temp.c8('d')::date, 19.99, 'C8 PRUEBA NETFLIX COM CA'), pg_temp.c8_lote(1), '[{"cuenta": "6500"}]', 'software', 0.7);
    v_f := format('71: %s', pg_temp.c8_fila(71));
    update contador_propuestas set creado_el = now() - interval '8 days' where id = (v_r->>'propuesta')::uuid;
    v_f := v_f || format(' → 8 días: %s', pg_temp.c8_fila(71));
    -- 72: una ráfaga con error
    v_g := format('72: %s', pg_temp.c8_fila(72));
    perform fn_contador_lote_cerrar(pg_temp.c8_lote(1), '{"input": 10}', 'Anthropic contestó 529 dos veces');
    v_g := v_g || format(' → con error: %s (%s)', pg_temp.c8_fila(72),
                         case when (select c.detalle from v_contador_control c where c.orden = 72) ~ '529' then 'dice el error' else 'MAL' end);
    -- (otra ráfaga, más tarde, sin error: en la prueba el reloj no avanza,
    -- se finge que el error fue hace un minuto)
    update contador_config set ultimo_error_el = ultimo_error_el - interval '1 minute' where id = 1;
    perform fn_contador_lote_cerrar(pg_temp.c8_lote(1), '{"input": 10}');
    v_g := v_g || format(' → la siguiente sin error: %s', pg_temp.c8_fila(72));
    -- (una ráfaga que se quedó abierta más de cinco minutos: la función se
    -- cortó sin cerrarla; al abrir la siguiente —aquí a mano, no por el
    -- ayudante, que cierra las abiertas— la base la da por perdida, cerrada
    -- con su error y sin uso, y la nueva entra; una ráfaga limpia después
    -- vuelve a poner la alarma en verde)
    v_l := pg_temp.c8_lote(1);
    update contador_lotes set creado_el = now() - interval '6 minutes' where id = v_l;
    v_g := v_g || format(' → una abierta hace 6 min: %s (%s)', pg_temp.c8_fila(72),
                         case when (select c.detalle from v_contador_control c where c.orden = 72) ~ 'abierta.*sin cerrar.*se cortó' then 'dice que se cortó' else 'MAL' end);
    perform fn_contador_lote_abrir(pg_temp.c8('dueno')::uuid, 'claude-opus-5-5', 'low', null, null, 1);
    v_g := v_g || format(' → al abrir otra: %s, %s',
                         (select case when l.cerrado_el is not null and l.error ~ 'se cortó sin cerrar' and l.centavos = 0 then 'la perdida cerrada con su error'
                                      else format('MAL (%s %s)', l.cerrado_el, l.error) end
                            from contador_lotes l where l.id = v_l),
                         pg_temp.c8_fila(72));
    update contador_config set ultimo_error_el = ultimo_error_el - interval '1 minute' where id = 1;
    perform fn_contador_lote_cerrar((select l.id from contador_lotes l where l.cerrado_el is null), '{"input": 10}');
    v_g := v_g || format(' → la siguiente limpia: %s', pg_temp.c8_fila(72));
    v_obt := format('%s | %s | %s | %s | %s | %s | %s | %s | cuadres rojos nuevos: %s', v_h, v_a, v_b, v_c, v_d, v_e, v_f, v_g,
                    case when pg_temp.c8_rojos('cuadre') = v_antes then 'ninguno' else pg_temp.c8_rojos('cuadre') end);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (21, 'el control en rojo cuando toca y de vuelta a verde: 60 (des-casar, caducar), 61, 62, 63, 70, 71, 72 y 73',
    '73 sin ráfaga: rojo | tras la ráfaga: verde | caducar la pendiente: MX008 | caducar con el asiento vivo: MX008 | 60 aprobada: verde → des-casada: rojo (dice el asiento reversado y qué hacer) → caducada: verde, movimiento vuelve a esperar | 61 aprobada: verde → sin su aprobada: rojo → otra vez: verde | 62: verde → cuenta inactiva: rojo (nombra la regla) → otra vez: verde | 63: verde → fn en la API: rojo → sin RLS: rojo → otra vez: verde | 70: verde → tope 0: rojo (en dólares) | 71: verde → 8 días: rojo | 72: verde → con error: rojo (dice el error) → la siguiente sin error: verde → una abierta hace 6 min: rojo (dice que se cortó) → al abrir otra: la perdida cerrada con su error, rojo → la siguiente limpia: verde | cuadres rojos nuevos: ninguno',
    v_obt,
    v_obt = '73 sin ráfaga: rojo | tras la ráfaga: verde | caducar la pendiente: MX008 | caducar con el asiento vivo: MX008 | 60 aprobada: verde → des-casada: rojo (dice el asiento reversado y qué hacer) → caducada: verde, movimiento vuelve a esperar | 61 aprobada: verde → sin su aprobada: rojo → otra vez: verde | 62: verde → cuenta inactiva: rojo (nombra la regla) → otra vez: verde | 63: verde → fn en la API: rojo → sin RLS: rojo → otra vez: verde | 70: verde → tope 0: rojo (en dólares) | 71: verde → 8 días: rojo | 72: verde → con error: rojo (dice el error) → la siguiente sin error: verde → una abierta hace 6 min: rojo (dice que se cortó) → al abrir otra: la perdida cerrada con su error, rojo → la siguiente limpia: verde | cuadres rojos nuevos: ninguno');
end $$;

-- 22. La suplantación: la función de borde llega sin sesión; al clasificar,
--     c6 ve al dueño (el asiento lo dice) y al terminar la sesión vuelve a
--     estar vacía; otro dueño activo que pide algo pasa a ser el de la
--     configuración; si el dueño deja de serlo, nada se clasifica (42501)
--     y nada entra
do $$
declare
  v_obt text; v_m uuid; v_r jsonb; v_a text; v_b text; v_c text; v_n0 bigint; v_otro uuid;
begin
  begin
    perform pg_temp.c8_montar();
    -- (llama dos veces a fn_contador_reglas_aplicar: las reglas reales,
    -- aparcadas antes, como toda prueba que la llama —ver la cabecera—)
    perform pg_temp.c8_solo_mis_reglas();
    v_m := pg_temp.c8_cargo('c8-t22-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    perform pg_temp.c8_ser('servicio');
    v_r := fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6300"}]', null, false);
    v_a := format('asiento de %s | después, la sesión: claims «%s», sub «%s»',
                  case when (select a.usuario_id from asientos a where a.id = (v_r->>'asiento_id')::uuid) = pg_temp.c8('dueno')::uuid then 'el dueño' else 'OTRO' end,
                  coalesce(current_setting('request.jwt.claims', true), ''), coalesce(current_setting('request.jwt.claim.sub', true), ''));
    -- otro dueño activo pide algo: pasa a ser el de la configuración (el
    -- del equipo, hecho dueño dentro de la prueba: perfiles.id es de auth)
    if pg_temp.c8('equipo') is not null then
      v_otro := pg_temp.c8('equipo')::uuid;
      update perfiles set rol = 'dueno' where id = v_otro;
      perform fn_contador_reglas_aplicar(v_otro);
      v_b := format('otro dueño: config.dueno %s', case when (select c.dueno from contador_config c where c.id = 1) = v_otro then 'es el otro' else 'MAL' end);
      perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
      update perfiles set rol = 'campo' where id = v_otro;
    else
      v_b := 'otro dueño: config.dueno es el otro';
    end if;
    -- el dueño deja de serlo (el cargo se siembra antes: sembrar es de c6,
    -- y c6 también exige al dueño)
    v_m := pg_temp.c8_cargo('c8-t22-2', pg_temp.c8('d')::date, 45.00, 'C8 PRUEBA SHELL OIL 57544 OCALA FL', null);
    update perfiles set activo = false where id = pg_temp.c8('dueno')::uuid;
    v_n0 := (select count(*) from asientos);
    begin
      perform fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6300"}]', null, false);
      v_c := 'ya no dueño: ENTRÓ';
    exception when others then v_c := format('ya no dueño: %s', sqlstate);
    end;
    v_c := v_c || format(', asientos nuevos %s, sesión «%s»', (select count(*) from asientos) - v_n0, coalesce(current_setting('request.jwt.claims', true), ''));
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (22, 'la suplantación: c6 ve al dueño y la sesión vuelve vacía; otro dueño pasa a ser el de la configuración; un dueño que ya no lo es, 42501 y nada entra',
    'asiento de el dueño | después, la sesión: claims «», sub «» | otro dueño: config.dueno es el otro | ya no dueño: 42501, asientos nuevos 0, sesión «»',
    v_obt,
    v_obt = 'asiento de el dueño | después, la sesión: claims «», sub «» | otro dueño: config.dueno es el otro | ya no dueño: 42501, asientos nuevos 0, sesión «»');
end $$;

-- 23. Las vistas de la pantalla: v_contador_estado cuenta lo que espera sin
--     propuesta, las pendientes (por regla y por IA), las reglas activas,
--     el gasto del mes y si está bloqueado; v_contador_bandeja da por
--     movimiento su propuesta viva (o la última) con las líneas resueltas
--     (nombre de cuenta y de obra), el motivo, la confianza, los flags, la
--     fuente y el asiento vivo; fn_contador_resumen junta todo sin secretos
do $$
declare
  v_obt text; v_m1 uuid; v_m2 uuid; v_m3 uuid; v_l uuid; v_r jsonb; e v_contador_estado; v_a text; v_b text; v_c text; v_e0 v_contador_estado;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_al_dia();
    -- (TODAS las reglas reales aparcadas, no solo las de estos comercios:
    -- esta prueba mide deltas globales, y en producción las 7 reglas que la
    -- base aprendió esa mañana, sin aplicar aún a 183 cargos, dieron «regla
    -- +23»; ver la cabecera)
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_reglas('WAWA|HOME DEPOT|SHELL');
    v_m1 := pg_temp.c8_cargo('c8-t23-1', pg_temp.c8('d')::date, 87.43, 'C8 PRUEBA THE HOME DEPOT 6341 OCALA FL');
    v_m2 := pg_temp.c8_cargo('c8-t23-2', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_m3 := pg_temp.c8_cargo('c8-t23-3', pg_temp.c8('d')::date + 1, 45.00, 'C8 PRUEBA SHELL OIL 57544 OCALA FL');
    -- la foto, con los tres sembrados ya esperando (sembrar pasa por
    -- «Casar», que vuelve a mirar toda la cuenta: lo real que cambie ahí no
    -- cuenta); de aquí en adelante solo se mueve lo de la prueba: dos
    -- reciben propuesta (espera -2) y el Shell sigue esperando
    select * into v_e0 from v_contador_estado;
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Wawa', '^C8 PRUEBA WAWA', '[{"cuenta": "6300"}]');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_l := pg_temp.c8_lote(1);
    v_r := pg_temp.c8_ia(v_m1, v_l, jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', pg_temp.c8('obra'))),
                         'Home Depot: material para la obra de la visita de ese día', 0.85, '{"use_tax": true}');
    perform fn_contador_lote_cerrar(v_l, '{"input": 1000000, "output": 100000}');
    select * into e from v_contador_estado;
    v_a := format('estado: espera %s, pendientes +%s (regla +%s, ia +%s), reglas +%s, gasto del mes +%s centavos, bloqueado %s, cuadres rojos %s',
                  e.pendientes_sin_propuesta - v_e0.pendientes_sin_propuesta, e.propuestas_pendientes - v_e0.propuestas_pendientes,
                  e.propuestas_por_regla - v_e0.propuestas_por_regla, e.propuestas_por_ia - v_e0.propuestas_por_ia,
                  e.reglas_activas - v_e0.reglas_activas, e.centavos_mes_contador - v_e0.centavos_mes_contador, e.bloqueado::text, e.cuadres_rojos);
    v_b := format('bandeja: %s', (select string_agg(format('%s · %s · %s · %s · %s · %s · %s', b.fuente, b.estado, b.resumen,
                                                           replace(b.lineas::text, pg_temp.c8('obra'), '<obra>'), b.confianza,
                                                           coalesce(b.regla_nombre, '-'), b.flags::text), ' || ' order by b.movimiento_id = v_m1 desc)
                                    from v_contador_bandeja b where b.movimiento_id in (v_m1, v_m2)));
    v_b := replace(v_b, (select p.nombre from proyectos p where p.id = pg_temp.c8('obra')), '<nombre de la obra>');
    v_b := v_b || format(' | shell en la bandeja de la IA: %s', (select count(*) from v_contador_bandeja b where b.movimiento_id = v_m3));
    v_r := fn_contador_resumen();
    v_c := format('resumen: %s', (select string_agg(k, ',' order by k) from jsonb_object_keys(v_r) k));
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (23, 'las vistas: v_contador_estado cuenta lo que espera, las pendientes por fuente, las reglas y el gasto; v_contador_bandeja resuelve cuentas y obras; fn_contador_resumen',
    'estado: espera -2, pendientes +2 (regla +1, ia +1), reglas +1, gasto del mes +600 centavos, bloqueado false, cuadres rojos 0 | bandeja: ia · pendiente · 5100 Material · [{"obra": "<nombre de la obra>", "tipo": "costo", "cuenta": "5100", "pide_obra": false, "proyecto_id": "<obra>", "cuenta_nombre": "Material"}] · 0.850 · - · {"use_tax": true} || regla · pendiente · 6300 Vehículos — combustible y mantenimiento · [{"tipo": "gasto", "cuenta": "6300", "pide_obra": false, "cuenta_nombre": "Vehículos — combustible y mantenimiento"}] · 1 · Wawa · {} | shell en la bandeja de la IA: 0 | resumen: config,control_rojo,estado,tope',
    v_obt,
    v_obt = 'estado: espera -2, pendientes +2 (regla +1, ia +1), reglas +1, gasto del mes +600 centavos, bloqueado false, cuadres rojos 0 | bandeja: ia · pendiente · 5100 Material · [{"obra": "<nombre de la obra>", "tipo": "costo", "cuenta": "5100", "pide_obra": false, "proyecto_id": "<obra>", "cuenta_nombre": "Material"}] · 0.850 · - · {"use_tax": true} || regla · pendiente · 6300 Vehículos — combustible y mantenimiento · [{"tipo": "gasto", "cuenta": "6300", "pide_obra": false, "cuenta_nombre": "Vehículos — combustible y mantenimiento"}] · 1 · Wawa · {} | shell en la bandeja de la IA: 0 | resumen: config,control_rojo,estado,tope');
end $$;


-- =====================================================================
-- La obra propuesta con las pistas de la base (7b). Las 26 a 32 van aquí,
-- antes de la 24 y la 25, que cierran: así «nada queda» y «el cierre» las
-- cubren también. Comercios inventados («C8 PRUEBA ZANCUDO …») que ningún
-- ticket real nombra, y las pistas reales de estos días fuera
-- (pg_temp.c8_sin_pistas): lo que se mide es solo lo sembrado.
-- =====================================================================

-- 26. LAS PISTAS (fn_contador_pistas_obra): sin horas, tickets ni
--     materiales, obras [] y candidata null («sin pistas»); con horas
--     sembradas, la candidata es la obra con más horas (22 h cerca; 7c:
--     con horas en dos obras la confianza es la de base, 0,45, y el motivo
--     las cita); los tickets del mismo comercio (no los anulados, ni los de
--     hace más de 180 días, ni los de otro comercio) y lo que Edgar eligió
--     antes para ese comercio suman a su obra (y la candidata sigue en
--     0,45: lo elegido fue a la otra); los materiales recientes suman (los
--     de hace 20 días no); basta una vez y media la segunda; cuando se
--     contradicen, no hay candidata; a la IA (fn_contador_pendientes) va sin
--     los puntos, con «candidata: null» a la vista, con el comercio y con la
--     fase y los materiales de cada obra (7c), y nada personal (ni
--     usuario_id, ni la nota de las horas, ni la foto del ticket); solo las
--     obras activas (y con una sola obra con pistas, 0,70)
do $$
declare
  v_obt text; v_m uuid; v_m0 uuid; v_p jsonb; v_mov jsonb; v_a text; v_b text; v_c text; v_d text; v_e text; v_f text; v_txt text;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_pistas();
    v_m := pg_temp.c8_cargo('c8-t26-1', v_dia, 171.98, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    v_p := fn_contador_pistas_obra(v_m);
    v_a := format('sin nada: obras %s, candidata %s, resumen «%s»', jsonb_array_length(v_p->'obras'), coalesce(v_p->>'candidata', 'null'), v_p->>'resumen');
    -- horas: 22 h en la obra A alrededor del cargo (8 la víspera, 8 ese día,
    -- 6 al día siguiente; 16 de ellas en los 30 días anteriores) y 3 h en B
    -- diez días antes
    perform pg_temp.c8_horas(-8260001, v_dia - 1, v_oa, 8, 'C8 PRUEBA NOTA SECRETA');
    perform pg_temp.c8_horas(-8260002, v_dia, v_oa, 8);
    perform pg_temp.c8_horas(-8260003, v_dia + 1, v_oa, 6);
    perform pg_temp.c8_horas(-8260004, v_dia - 10, v_ob, 3);
    v_p := fn_contador_pistas_obra(v_m);
    v_b := format('horas: obras %s, primera %s (cerca %s, mes %s, puntos %s), segunda %s (mes %s, puntos %s), candidata %s conf %s «%s»',
                  jsonb_array_length(v_p->'obras'), v_p->'obras'->0->>'nombre', v_p->'obras'->0->>'horas_cerca', v_p->'obras'->0->>'horas_mes',
                  v_p->'obras'->0->>'puntos', v_p->'obras'->1->>'nombre', v_p->'obras'->1->>'horas_mes', v_p->'obras'->1->>'puntos',
                  v_p->'candidata'->>'nombre', v_p->'candidata'->>'confianza', v_p->'candidata'->>'motivo');
    -- tickets del comercio a B: dos que cuentan (de hace 20 y 100 días, uno
    -- escrito en minúsculas y con el número de tienda), uno anulado, uno de
    -- hace 181 días y uno de otro comercio
    perform pg_temp.c8_recibo(-8260001, v_dia - 20, v_ob, 'C8 PRUEBA ZANCUDO ELECTRIC');
    perform pg_temp.c8_recibo(-8260002, v_dia - 100, v_ob, 'c8 prueba zancudo electric 1040');
    perform pg_temp.c8_recibo(-8260003, v_dia - 5, v_ob, 'C8 PRUEBA ZANCUDO ELECTRIC', 'anulado');
    perform pg_temp.c8_recibo(-8260004, v_dia - 181, v_ob, 'C8 PRUEBA ZANCUDO ELECTRIC');
    perform pg_temp.c8_recibo(-8260005, v_dia - 7, v_ob, 'C8 PRUEBA OTRO SUPPLY');
    -- y lo que Edgar eligió antes para este comercio: otro cargo del mismo
    -- comercio clasificado a 5100 con B
    v_m0 := pg_temp.c8_cargo('c8-t26-0', v_dia, 99.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    perform fn_contador_clasificar(v_m0, pg_temp.c8('dueno')::uuid, jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_ob)),
                                   'c8-pruebas', false);
    v_p := fn_contador_pistas_obra(v_m);
    v_c := format('tickets y elegida: %s recibos %s, elegida %s, puntos %s; candidata %s conf %s', v_p->'obras'->1->>'nombre',
                  v_p->'obras'->1->>'recibos_proveedor', v_p->'obras'->1->>'veces_elegida', v_p->'obras'->1->>'puntos',
                  v_p->'candidata'->>'nombre', v_p->'candidata'->>'confianza');
    -- materiales de la lista de A: tres de hace dos días y uno de hace veinte (fuera)
    perform pg_temp.c8_material(-8260001, v_dia - 2, v_oa);
    perform pg_temp.c8_material(-8260002, v_dia - 2, v_oa);
    perform pg_temp.c8_material(-8260003, v_dia - 2, v_oa);
    perform pg_temp.c8_material(-8260004, v_dia - 20, v_oa);
    v_p := fn_contador_pistas_obra(v_m);
    v_d := format('materiales: %s %s, puntos %s, conf %s «%s»', v_p->'obras'->0->>'nombre', v_p->'obras'->0->>'materiales_recientes',
                  v_p->'obras'->0->>'puntos', v_p->'candidata'->>'confianza', v_p->'candidata'->>'motivo');
    -- B con 4 h ese día (31.4 puntos): A (50.2) ya no la dobla, pero llega a la vez y media → sigue siendo la candidata,
    -- con la confianza más baja (0.59): la cuadrilla se reparte entre obras la misma semana y exigir el doble dejaba
    -- sin candidata compras claras
    perform pg_temp.c8_horas(-8260006, v_dia, v_ob, 4);
    v_p := fn_contador_pistas_obra(v_m);
    v_d := v_d || format(' | una vez y media: puntos %s y %s, candidata %s conf %s', v_p->'obras'->0->>'puntos', v_p->'obras'->1->>'puntos',
                         coalesce(v_p->'candidata'->>'nombre', 'null'), v_p->'candidata'->>'confianza');
    -- B con 8 h más ese día (49.0 puntos): las pistas se contradicen (la segunda pasa de dos tercios) → sin candidata
    perform pg_temp.c8_horas(-8260005, v_dia, v_ob, 8);
    v_p := fn_contador_pistas_obra(v_m);
    v_e := format('se contradicen: puntos %s y %s, candidata %s, resumen «%s»', v_p->'obras'->0->>'puntos', v_p->'obras'->1->>'puntos',
                  coalesce(v_p->>'candidata', 'null'), v_p->>'resumen');
    -- a la IA (fn_contador_pendientes; aparcado lo demás, se deshace): las
    -- pistas van sin los puntos y con «candidata: null» a la vista; nada
    -- personal en lo que se le da
    perform pg_temp.c8_aparcar(array[v_m]);
    select x into v_mov from jsonb_array_elements(fn_contador_pendientes(20)->'movimientos') x where (x->>'movimiento_id')::uuid = v_m;
    v_txt := v_p::text || ' ' || v_mov::text;
    v_f := format('a la IA: pistas_obra {%s}, obra {%s}, personal: %s',
                  (select string_agg(k, ',' order by k) from jsonb_object_keys(v_mov->'pistas_obra') k),
                  (select string_agg(k, ',' order by k) from jsonb_object_keys(v_mov->'pistas_obra'->'obras'->0) k),
                  case when v_txt !~ coalesce(pg_temp.c8('equipo'), pg_temp.c8('dueno')) and v_txt !~ 'NOTA SECRETA' and v_txt !~ 'recibos/c8-pruebas'
                            and v_txt !~ '"(usuario_id|notas|ruta|autor_id|cliente|cliente_email|cliente_tel)"'
                       then 'nada' else 'ALGO: ' || v_txt end);
    -- solo las obras activas: B completada desaparece y A vuelve a ser la candidata
    update proyectos set estado = 'completado' where id = v_ob;
    v_p := fn_contador_pistas_obra(v_m);
    v_f := v_f || format(' | solo activas: obras %s, candidata %s conf %s', jsonb_array_length(v_p->'obras'), v_p->'candidata'->>'nombre',
                         v_p->'candidata'->>'confianza');
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e, v_f));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (26, 'las pistas de la obra: sin nada «sin pistas»; con horas la candidata es la obra con más horas (0,45: 7c); tickets y lo elegido suman; materiales suman; basta una vez y media la segunda; si se contradicen no hay candidata; a la IA sin puntos, con el comercio, la fase y los materiales, y nada personal; solo activas (la única, 0,70)',
    'sin nada: obras 0, candidata null, resumen «sin pistas» | horas: obras 2, primera <A> (cerca 22, mes 16, puntos 47.2), segunda <B> (mes 3, puntos 0.6), candidata <A> conf 0.45 «la cuadrilla reportó 22 h en <A> esos días» | tickets y elegida: <B> recibos 2, elegida 1, puntos 22.6; candidata <A> conf 0.45 | materiales: <A> 3, puntos 50.2, conf 0.45 «la cuadrilla reportó 22 h en <A> esos días; hay 3 materiales de su lista apuntados estos días» | una vez y media: puntos 50.2 y 31.4, candidata <A> conf 0.45 | se contradicen: puntos 50.2 y 49.0, candidata null, resumen «<A>: 22 h esos días, 16 h en 30 días, 3 materiales recientes · <B>: 12 h esos días, 15 h en 30 días, 2 tickets de C8 PRUEBA ZANCUDO ELECTRIC, elegida 1 vez» | a la IA: pistas_obra {candidata,comercio,obras,resumen}, obra {fase,horas_cerca,horas_mes,materiales,materiales_recientes,nombre,proyecto_id,recibos_proveedor,veces_elegida}, personal: nada | solo activas: obras 1, candidata <A> conf 0.70',
    v_obt,
    v_obt = 'sin nada: obras 0, candidata null, resumen «sin pistas» | horas: obras 2, primera <A> (cerca 22, mes 16, puntos 47.2), segunda <B> (mes 3, puntos 0.6), candidata <A> conf 0.45 «la cuadrilla reportó 22 h en <A> esos días» | tickets y elegida: <B> recibos 2, elegida 1, puntos 22.6; candidata <A> conf 0.45 | materiales: <A> 3, puntos 50.2, conf 0.45 «la cuadrilla reportó 22 h en <A> esos días; hay 3 materiales de su lista apuntados estos días» | una vez y media: puntos 50.2 y 31.4, candidata <A> conf 0.45 | se contradicen: puntos 50.2 y 49.0, candidata null, resumen «<A>: 22 h esos días, 16 h en 30 días, 3 materiales recientes · <B>: 12 h esos días, 15 h en 30 días, 2 tickets de C8 PRUEBA ZANCUDO ELECTRIC, elegida 1 vez» | a la IA: pistas_obra {candidata,comercio,obras,resumen}, obra {fase,horas_cerca,horas_mes,materiales,materiales_recientes,nombre,proyecto_id,recibos_proveedor,veces_elegida}, personal: nada | solo activas: obras 1, candidata <A> conf 0.70');
end $$;

-- 27. LA IA PROPONE OBRA (fn_contador_propuesta_guardar): válida → la línea
--     lleva la obra, pide_obra false, flags.obra_propuesta, propuesta.obra
--     con su confianza y su motivo, la bandeja la enseña (id, nombre,
--     confianza, motivo, el resumen de las pistas) y el estado la cuenta;
--     una obra que no está activa o que no existe → sin obra, pide_obra y
--     la nota lo dice; una forma que no es {proyecto_id, confianza, motivo}
--     → 22023 y nada se guarda; sobre cuentas que no llevan obra → sin
--     obra, con nota; «obra: null» → como siempre
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_r jsonb; p contador_propuestas; v_a text; v_b text; v_c text; v_d text; v_e text; v_f text; v_g text;
  v_e0 v_contador_estado; v_res text[] := '{}'; v_x jsonb;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_pistas();
    select * into v_e0 from v_contador_estado;
    v_m := pg_temp.c8_cargo('c8-t27-1', v_dia, 87.43, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_l := pg_temp.c8_lote(8);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'Zancudo Supply: material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.82, 'motivo', 'la cuadrilla reportó 22 h en esa obra esos días'));
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_a := format('válida: pide_obra %s, obra %s (fuerte %s), línea %s, flags %s, propuesta.obra %s, nota %s', v_r->>'pide_obra',
                  case when v_r->>'obra' = v_oa then 'la propuesta' else coalesce(v_r->>'obra', '-') end, v_r->>'obra_fuerte',
                  case when p.propuesta->'lineas'->0->>'proyecto_id' = v_oa then 'con la obra' else 'SIN OBRA' end,
                  (p.propuesta->'flags')::text, (p.propuesta->'obra')::text, coalesce(p.nota, '-'));
    select format('bandeja: obra %s «%s» %s «%s», pistas «%s», pide_obra %s, línea %s', b.obra_propuesta_id, b.obra_propuesta, b.obra_confianza,
                  b.obra_motivo, b.pistas_resumen, b.pide_obra::text, b.lineas->0->>'obra')
      into v_b from v_contador_bandeja b where b.propuesta_id = p.id;
    v_b := v_b || format(' | estado: con obra +%s', (select e.propuestas_con_obra from v_contador_estado e) - v_e0.propuestas_con_obra);
    -- una obra que no está activa (B, completada dentro de la prueba)
    update proyectos set estado = 'completado' where id = v_ob;
    v_m := pg_temp.c8_cargo('c8-t27-2', v_dia, 50.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material', 0.7, null, null,
                         jsonb_build_object('proyecto_id', v_ob, 'confianza', 0.7, 'motivo', 'por las horas'));
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_c := format('inactiva: obra %s, pide_obra %s, flags %s, propuesta.obra %s, nota «%s», bandeja obra %s', coalesce(v_r->>'obra', '-'), v_r->>'pide_obra',
                  (p.propuesta->'flags')::text, coalesce((p.propuesta->'obra')::text, '-'), p.nota,
                  coalesce((select b.obra_propuesta_id from v_contador_bandeja b where b.propuesta_id = p.id), '-'));
    -- una que no existe
    v_m := pg_temp.c8_cargo('c8-t27-3', v_dia, 51.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material', 0.7, null, null,
                         '{"proyecto_id": "obra-que-no-existe", "confianza": 0.7, "motivo": "por las horas"}');
    v_d := format('inventada: obra %s, pide_obra %s, nota «%s»', coalesce(v_r->>'obra', '-'), v_r->>'pide_obra', v_r->>'obra_nota');
    -- la forma: un texto, la confianza fuera de 0..1, sin motivo, una clave de más
    v_m := pg_temp.c8_cargo('c8-t27-4', v_dia, 52.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    foreach v_x in array array['"texto"'::jsonb, jsonb_build_object('proyecto_id', v_oa, 'confianza', 1.5, 'motivo', 'por las horas'),
                               jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.5),
                               jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.5, 'motivo', 'ok ok', 'extra', 1)] loop
      v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material', 0.7, null, null, v_x);
      v_res := v_res || coalesce(v_r->>'codigo', 'GUARDÓ');
    end loop;
    v_e := format('forma: %s, guardadas %s', array_to_string(v_res, ' '), (select count(*) from contador_propuestas q where q.movimiento_id = v_m));
    -- sobre una cuenta que no lleva obra
    v_m := pg_temp.c8_cargo('c8-t27-5', v_dia, 53.00, 'C8 PRUEBA ZANCUDO GAS 5234 BELLEVIEW FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'combustible', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.6, 'motivo', 'por las horas'));
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_f := format('prohibida: obra %s, flags %s, nota «%s»', coalesce(v_r->>'obra', '-'), (p.propuesta->'flags')::text, p.nota);
    -- «obra: null», explícita: como siempre
    v_m := pg_temp.c8_cargo('c8-t27-6', v_dia, 54.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material', 0.7, null, null, 'null'::jsonb);
    v_g := format('null: pide_obra %s, obra %s, nota %s', v_r->>'pide_obra', coalesce(v_r->>'obra', '-'), coalesce(v_r->>'obra_nota', '-'));
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e, v_f, v_g));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (27, 'la IA propone obra: válida → la línea la lleva, pide_obra false, obra_fuerte (0,82: 7c), la bandeja y el estado la enseñan; inactiva o inventada → sin obra, pide_obra y nota; forma mala → 22023; cuenta sin obra → sin obra; null → como siempre',
    'válida: pide_obra false, obra la propuesta (fuerte true), línea con la obra, flags {"obra_fuerte": true, "obra_propuesta": true}, propuesta.obra {"motivo": "la cuadrilla reportó 22 h en esa obra esos días", "confianza": 0.820, "proyecto_id": "<a>"}, nota - | bandeja: obra <a> «<A>» 0.820 «la cuadrilla reportó 22 h en esa obra esos días», pistas «sin pistas», pide_obra false, línea <A> | estado: con obra +1 | inactiva: obra -, pide_obra true, flags {"pide_obra": true}, propuesta.obra -, nota «la IA propuso la obra «<b>» (<B>), que no está activa (está completado): la propuesta se guarda sin obra», bandeja obra - | inventada: obra -, pide_obra true, nota «la IA propuso la obra «obra-que-no-existe», que no existe: la propuesta se guarda sin obra» | forma: 22023 22023 22023 22023, guardadas 0 | prohibida: obra -, flags {}, nota «la IA propuso la obra «<a>», pero ninguna cuenta de la propuesta lleva obra: se guarda sin obra» | null: pide_obra true, obra -, nota -',
    v_obt,
    v_obt = 'válida: pide_obra false, obra la propuesta (fuerte true), línea con la obra, flags {"obra_fuerte": true, "obra_propuesta": true}, propuesta.obra {"motivo": "la cuadrilla reportó 22 h en esa obra esos días", "confianza": 0.820, "proyecto_id": "<a>"}, nota - | bandeja: obra <a> «<A>» 0.820 «la cuadrilla reportó 22 h en esa obra esos días», pistas «sin pistas», pide_obra false, línea <A> | estado: con obra +1 | inactiva: obra -, pide_obra true, flags {"pide_obra": true}, propuesta.obra -, nota «la IA propuso la obra «<b>» (<B>), que no está activa (está completado): la propuesta se guarda sin obra», bandeja obra - | inventada: obra -, pide_obra true, nota «la IA propuso la obra «obra-que-no-existe», que no existe: la propuesta se guarda sin obra» | forma: 22023 22023 22023 22023, guardadas 0 | prohibida: obra -, flags {}, nota «la IA propuso la obra «<a>», pero ninguna cuenta de la propuesta lleva obra: se guarda sin obra» | null: pide_obra true, obra -, nota -');
end $$;

-- 28. REGLA + CANDIDATA (fn_contador_reglas_aplicar; 7c: SOLO UNA CANDIDATA
--     FUERTE): sin pistas, la regla que pide obra deja pide_obra como siempre
--     (y «sin pistas» guardado); con 16 h de la cuadrilla en A y nada más, la
--     candidata es DÉBIL (la única obra con pistas: 0,70 < 0,80) y la
--     propuesta por regla sigue pidiendo obra, con las pistas y su candidata
--     guardadas (la pantalla enseña «¿De qué obra?» con ellas); cuando Edgar
--     ya eligió A dos veces con ese comercio, la candidata es FUERTE (0,80) y
--     el siguiente cargo sale por regla CON la obra (la línea la lleva, flags
--     obra_propuesta y obra_fuerte, propuesta.obra con su confianza y el
--     motivo que cita primero lo elegido, el resumen de las pistas en
--     «entrada» y en «pistas», la bandeja la enseña con obra_fuerte), y las
--     que ya esperaban no cambian; una regla a una cuenta que no lleva obra
--     no la trae aunque haya pistas; una regla con su propia obra manda
--     sobre las pistas
do $$
declare
  v_obt text; v_m1 uuid; v_m2 uuid; v_m3 uuid; v_m4 uuid; v_m5 uuid; p contador_propuestas; v_a text; v_b text; v_c text; v_d text; v_e text;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_pistas();
    v_m1 := pg_temp.c8_cargo('c8-t28-1', v_dia, 171.98, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Zancudo (supply)', '^C8 PRUEBA ZANCUDO ELECTRIC', '[{"cuenta": "5100"}]');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    p := pg_temp.c8_ultima('c8-t28-1');
    v_a := format('sin pistas: %s flags %s, obra %s, pistas «%s»', p.fuente, (p.propuesta->'flags')::text, coalesce((p.propuesta->'obra')::text, '-'),
                  p.pistas->>'resumen');
    -- 16 h en A (8 la víspera, 8 ese día) y nada más: la candidata es la
    -- única obra con pistas, 0,70, débil → la regla no la toma, pide obra
    perform pg_temp.c8_horas(-8280001, v_dia - 1, v_oa, 8);
    perform pg_temp.c8_horas(-8280002, v_dia, v_oa, 8);
    v_m2 := pg_temp.c8_cargo('c8-t28-2', v_dia, 88.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    p := pg_temp.c8_ultima('c8-t28-2');
    v_b := format('con horas (débil): %s flags %s, obra %s, candidata %s conf %s fuerte %s «%s», bandeja pide_obra %s obra_fuerte %s', p.fuente,
                  (p.propuesta->'flags')::text, coalesce((p.propuesta->'obra')::text, '-'), p.pistas->'candidata'->>'nombre',
                  p.pistas->'candidata'->>'confianza', p.pistas->'candidata'->>'fuerte', p.pistas->'candidata'->>'motivo',
                  (select b.pide_obra::text from v_contador_bandeja b where b.propuesta_id = p.id),
                  (select b.obra_fuerte::text from v_contador_bandeja b where b.propuesta_id = p.id));
    -- Edgar eligió A dos veces con este comercio (dos cargos clasificados a
    -- mano, sin recordar): la candidata pasa a fuerte y la regla la toma
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t28-2b', v_dia, 41.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_oa)), 'c8-pruebas', false);
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t28-2c', v_dia, 42.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_oa)), 'c8-pruebas', false);
    v_m3 := pg_temp.c8_cargo('c8-t28-3', v_dia, 89.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    p := pg_temp.c8_ultima('c8-t28-3');
    v_c := format('elegida 2 veces (fuerte): %s «%s», línea %s, flags %s, obra %s, entrada «%s», pistas «%s»', p.fuente, p.propuesta->>'motivo',
                  p.propuesta->'lineas'->0->>'proyecto_id', (p.propuesta->'flags')::text, (p.propuesta->'obra')::text, p.entrada->>'pistas_resumen',
                  p.pistas->>'resumen');
    select format(' | bandeja: obra «%s» %s «%s», pide_obra %s, obra_fuerte %s', b.obra_propuesta, b.obra_confianza, b.obra_motivo, b.pide_obra::text,
                  b.obra_fuerte::text) into v_d
      from v_contador_bandeja b where b.propuesta_id = p.id;
    v_c := v_c || v_d;
    v_d := format('las que ya esperaban: %s', (select string_agg(format('%s flags %s obra %s', q.estado, (q.propuesta->'flags')::text,
                                                                           coalesce((q.propuesta->'obra')::text, '-')), ' / ' order by q.creado_el, q.id)
                                                   from contador_propuestas q where q.movimiento_id in (v_m1, v_m2)));
    -- una regla a 6300 (no lleva obra): nada de obra aunque haya pistas; y
    -- una regla con su propia obra (B): manda sobre las pistas (que dicen A)
    v_m4 := pg_temp.c8_cargo('c8-t28-4', v_dia, 53.00, 'C8 PRUEBA ZANCUDO GAS 5234 BELLEVIEW FL');
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Zancudo gas', '^C8 PRUEBA ZANCUDO GAS', '[{"cuenta": "6300"}]');
    v_m5 := pg_temp.c8_cargo('c8-t28-5', v_dia, 77.00, 'C8 PRUEBA ZANCUDO SUBS 77 OCALA FL');
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Zancudo subs', '^C8 PRUEBA ZANCUDO SUBS',
                                   jsonb_build_array(jsonb_build_object('cuenta', '5200', 'proyecto_id', v_ob)));
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    p := pg_temp.c8_ultima('c8-t28-4');
    v_e := format('cuenta sin obra: flags %s, obra %s', (p.propuesta->'flags')::text, coalesce((p.propuesta->'obra')::text, '-'));
    p := pg_temp.c8_ultima('c8-t28-5');
    v_e := v_e || format(' | la regla con su obra: línea %s, flags %s, obra %s', p.propuesta->'lineas'->0->>'proyecto_id', (p.propuesta->'flags')::text,
                         coalesce((p.propuesta->'obra')::text, '-'));
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (28, 'regla + candidata (7c): sin pistas pide_obra; con solo horas la candidata es débil y la propuesta por regla pide obra con las pistas guardadas; elegida dos veces es fuerte y la propuesta lleva la obra (confianza, motivo, entrada, bandeja con obra_fuerte); las que esperaban no cambian; una cuenta sin obra o una regla con su obra no toman la candidata',
    'sin pistas: regla flags {"pide_obra": true}, obra -, pistas «sin pistas» | con horas (débil): regla flags {"pide_obra": true}, obra -, candidata <A> conf 0.70 fuerte false «<A> es la única obra con pistas esos días; la cuadrilla reportó 16 h allí esos días», bandeja pide_obra true obra_fuerte false | elegida 2 veces (fuerte): regla «Regla: Zancudo (supply)», línea <a>, flags {"obra_fuerte": true, "obra_propuesta": true}, obra {"motivo": "Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días", "confianza": 0.80, "proyecto_id": "<a>"}, entrada «<A>: 16 h esos días, 16 h en 30 días, elegida 2 veces», pistas «<A>: 16 h esos días, 16 h en 30 días, elegida 2 veces» | bandeja: obra «<A>» 0.80 «Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días», pide_obra false, obra_fuerte true | las que ya esperaban: pendiente flags {"pide_obra": true} obra - / pendiente flags {"pide_obra": true} obra - | cuenta sin obra: flags {}, obra - | la regla con su obra: línea <b>, flags {}, obra -',
    v_obt,
    v_obt = 'sin pistas: regla flags {"pide_obra": true}, obra -, pistas «sin pistas» | con horas (débil): regla flags {"pide_obra": true}, obra -, candidata <A> conf 0.70 fuerte false «<A> es la única obra con pistas esos días; la cuadrilla reportó 16 h allí esos días», bandeja pide_obra true obra_fuerte false | elegida 2 veces (fuerte): regla «Regla: Zancudo (supply)», línea <a>, flags {"obra_fuerte": true, "obra_propuesta": true}, obra {"motivo": "Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días", "confianza": 0.80, "proyecto_id": "<a>"}, entrada «<A>: 16 h esos días, 16 h en 30 días, elegida 2 veces», pistas «<A>: 16 h esos días, 16 h en 30 días, elegida 2 veces» | bandeja: obra «<A>» 0.80 «Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días», pide_obra false, obra_fuerte true | las que ya esperaban: pendiente flags {"pide_obra": true} obra - / pendiente flags {"pide_obra": true} obra - | cuenta sin obra: flags {}, obra - | la regla con su obra: línea <b>, flags {}, obra -');
end $$;

-- 29. APROBAR CON LA OBRA PROPUESTA: «Así es» sin obra de Edgar aprueba con
--     la obra propuesta (aprobada; el asiento la lleva; la regla aprendida
--     va sin obra y con pide_obra); con otra obra, la de Edgar manda y la
--     propuesta queda editada (el asiento con la suya); con la misma,
--     aprobada; «Según yo» con otra obra, editada; una propuesta por regla
--     con la candidata DÉBIL (7c: solo las horas, la única obra, 0,70) pide
--     obra —«Así es» sin obra, MX008— y con la obra de Edgar queda aprobada;
--     con dos líneas, la obra de Edgar va solo a la que la admite (6300
--     nunca); y el siguiente cargo del comercio sale por la regla aprendida
--     CON la candidata, FUERTE porque Edgar eligió esa obra dos veces con
--     ese comercio (0,80; el motivo lo cita primero, y después las horas).
--     Los otros comercios de la prueba son distintos y sin recordar: lo que
--     se eligió para ellos no cuenta para el supply.
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_r jsonb; p contador_propuestas; v_a text; v_b text; v_c text; v_d text; v_e text; v_f text; v_g text;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_pistas();
    perform pg_temp.c8_horas(-8290001, v_dia - 1, v_oa, 8);
    perform pg_temp.c8_horas(-8290002, v_dia, v_oa, 8);
    v_l := pg_temp.c8_lote(8);
    -- 1. sin obra de Edgar: con la propuesta; la regla aprendida, sin obra
    v_m := pg_temp.c8_cargo('c8-t29-1', v_dia, 87.43, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid);
    v_a := format('sin obra de Edgar: %s, asiento %s, finales %s, regla %s → %s pide_obra %s', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid),
                  (select q.lineas_finales::text from contador_propuestas q where q.id = (v_r->>'propuesta')::uuid), v_r->'regla'->>'nombre',
                  (select g.lineas::text from contador_reglas g where g.id = (v_r->'regla'->>'regla')::uuid),
                  (select g.pide_obra::text from contador_reglas g where g.id = (v_r->'regla'->>'regla')::uuid));
    -- 2. con otra obra (B): la de Edgar manda, editada
    v_m := pg_temp.c8_cargo('c8-t29-2', v_dia, 87.43, 'C8 PRUEBA ZANCUDO HARDWARE 11 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, v_ob, false);
    v_b := format('con otra obra: %s, asiento %s', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid));
    -- 3. con la misma: aprobada (otro monto: el mismo comercio, monto y día
    -- que el cargo del paso 1 sería un «posible duplicado» para c6)
    v_m := pg_temp.c8_cargo('c8-t29-3', v_dia, 65.10, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, v_oa, false);
    v_c := format('con la misma: %s', v_r->>'estado');
    -- 4. «Según yo» con otra obra: editada
    v_m := pg_temp.c8_cargo('c8-t29-4', v_dia, 40.00, 'C8 PRUEBA ZANCUDO TOOLS 22 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_r := fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_ob)),
                                  'fue para la otra obra', false);
    v_d := format('según yo con otra: %s, asiento %s', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid));
    -- 5. por regla con la candidata débil (7c: las horas solas, la única obra con pistas, 0,70): pide obra; con la de Edgar, aprobada
    v_m := pg_temp.c8_cargo('c8-t29-5', v_dia, 171.98, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Zancudo (supply)', '^C8 PRUEBA ZANCUDO ELECTRIC', '[{"cuenta": "5100"}]');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    begin
      perform fn_contador_aprobar(pg_temp.c8_prop('c8-t29-5'), pg_temp.c8('dueno')::uuid, null, false);
      v_e := 'por regla con candidata débil: ENTRÓ sin obra';
    exception when others then v_e := format('por regla con candidata débil: sin obra %s', sqlstate);
    end;
    v_r := fn_contador_aprobar(pg_temp.c8_prop('c8-t29-5'), pg_temp.c8('dueno')::uuid, v_oa, false);
    v_e := v_e || format(', con la obra de Edgar %s %s, asiento %s', v_r->>'fuente', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid));
    -- 6. dos líneas (5100 y 6300) con la obra A propuesta; Edgar elige B: solo a la que la admite
    v_m := pg_temp.c8_cargo('c8-t29-6', v_dia, 100.00, 'C8 PRUEBA ZANCUDO MIXTO 33 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100", "monto": "60.00"}, {"cuenta": "6300", "monto": "40.00"}]', 'material y gasolina', 0.8, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_f := format('dos líneas: la IA %s', (select string_agg(coalesce(x->>'proyecto_id', '-'), '/' order by o)
                                             from jsonb_array_elements((select q.propuesta->'lineas' from contador_propuestas q where q.id = (v_r->>'propuesta')::uuid))
                                                  with ordinality t(x, o)));
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, v_ob, false);
    v_f := v_f || format(', con B %s, asiento %s', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid));
    -- 7. el siguiente del comercio: por la regla aprendida en 1, con la candidata FUERTE (dos veces elegida con ese comercio: 0,80; y 16 h)
    v_m := pg_temp.c8_cargo('c8-t29-7', v_dia, 33.00, 'C8 PRUEBA ZANCUDO SUPPLY 2051 BELLEVIEW FL');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    p := pg_temp.c8_ultima('c8-t29-7');
    v_g := format('el siguiente del comercio: %s «%s», línea %s, flags %s, obra conf %s «%s»', p.fuente, p.propuesta->>'motivo',
                  p.propuesta->'lineas'->0->>'proyecto_id', (p.propuesta->'flags')::text, p.propuesta->'obra'->>'confianza', p.propuesta->'obra'->>'motivo');
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e, v_f, v_g));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (29, 'aprobar con la obra propuesta: sin obra de Edgar aprobada con ella (la regla aprendida sin obra); con otra, editada; con la misma, aprobada; según yo con otra, editada; por regla con candidata débil pide obra y con la de Edgar aprobada (7c); dos líneas solo a la que admite; el siguiente del comercio por la regla aprendida con la candidata fuerte (elegida 2 veces)',
    'sin obra de Edgar: aprobada, asiento 1010 -87.43 | 5100 87.43 obra:<a>, finales [{"cuenta": "5100", "proyecto_id": "<a>"}], regla C8 PRUEBA ZANCUDO SUPPLY → [{"cuenta": "5100"}] pide_obra true | con otra obra: editada, asiento 1010 -87.43 | 5100 87.43 obra:<b> | con la misma: aprobada | según yo con otra: editada, asiento 1010 -40.00 | 5100 40.00 obra:<b> | por regla con candidata débil: sin obra MX008, con la obra de Edgar regla aprobada, asiento 1010 -171.98 | 5100 171.98 obra:<a> | dos líneas: la IA <a>/-, con B editada, asiento 1010 -100.00 | 5100 60.00 obra:<b> | 6300 40.00 | el siguiente del comercio: regla «Regla: C8 PRUEBA ZANCUDO SUPPLY», línea <a>, flags {"obra_fuerte": true, "obra_propuesta": true}, obra conf 0.80 «Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO SUPPLY; la cuadrilla reportó 16 h allí esos días»',
    v_obt,
    v_obt = 'sin obra de Edgar: aprobada, asiento 1010 -87.43 | 5100 87.43 obra:<a>, finales [{"cuenta": "5100", "proyecto_id": "<a>"}], regla C8 PRUEBA ZANCUDO SUPPLY → [{"cuenta": "5100"}] pide_obra true | con otra obra: editada, asiento 1010 -87.43 | 5100 87.43 obra:<b> | con la misma: aprobada | según yo con otra: editada, asiento 1010 -40.00 | 5100 40.00 obra:<b> | por regla con candidata débil: sin obra MX008, con la obra de Edgar regla aprobada, asiento 1010 -171.98 | 5100 171.98 obra:<a> | dos líneas: la IA <a>/-, con B editada, asiento 1010 -100.00 | 5100 60.00 obra:<b> | 6300 40.00 | el siguiente del comercio: regla «Regla: C8 PRUEBA ZANCUDO SUPPLY», línea <a>, flags {"obra_fuerte": true, "obra_propuesta": true}, obra conf 0.80 «Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO SUPPLY; la cuadrilla reportó 16 h allí esos días»');
end $$;

-- 30. EL CUADRE 64 y el estado: una propuesta pendiente con obra propuesta
--     cuenta en propuestas_con_obra y el 64 está en verde; si esa obra deja
--     de estar activa, rojo (nombra la obra y dice qué hacer); otra vez
--     activa, verde; rechazada la propuesta, ya no cuenta; ningún cuadre
--     nuevo en rojo
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_r jsonb; v_a text; v_b text; v_c text; v_antes text; v_e0 v_contador_estado; v_est text; v_det text;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_pistas();
    v_antes := pg_temp.c8_rojos('cuadre');
    select * into v_e0 from v_contador_estado;
    v_m := pg_temp.c8_cargo('c8-t30-1', v_dia, 87.43, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_l := pg_temp.c8_lote(1);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_a := format('con obra pendiente: 64 %s, con obra +%s', pg_temp.c8_fila(64),
                  (select e.propuestas_con_obra from v_contador_estado e) - v_e0.propuestas_con_obra);
    select p.estado into v_est from proyectos p where p.id = v_oa;
    update proyectos set estado = 'completado' where id = v_oa;
    select c.detalle into v_det from v_contador_control c where c.orden = 64;
    v_b := format('obra completada: 64 %s (%s)', pg_temp.c8_fila(64),
                  case when position('la obra propuesta «' || (select p.nombre from proyectos p where p.id = v_oa) || '» está completado' in coalesce(v_det, '')) > 0
                            and v_det ~ 'recházala' then 'nombra la obra y dice qué hacer' else coalesce(v_det, 'SIN detalle') end);
    update proyectos set estado = v_est where id = v_oa;
    v_b := v_b || format(' → otra vez activa: %s', pg_temp.c8_fila(64));
    perform fn_contador_rechazar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, 'c8-pruebas');
    v_c := format('rechazada: con obra +%s, 64 %s | cuadres rojos nuevos: %s',
                  (select e.propuestas_con_obra from v_contador_estado e) - v_e0.propuestas_con_obra, pg_temp.c8_fila(64),
                  case when pg_temp.c8_rojos('cuadre') = v_antes then 'ninguno' else pg_temp.c8_rojos('cuadre') end);
    v_obt := format('%s | %s | %s', v_a, v_b, v_c);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (30, 'el cuadre 64 y propuestas_con_obra: una pendiente con obra cuenta y el 64 está en verde; la obra completada lo pone en rojo (nombra la obra); otra vez activa, verde; rechazada, ya no cuenta',
    'con obra pendiente: 64 verde, con obra +1 | obra completada: 64 rojo (nombra la obra y dice qué hacer) → otra vez activa: verde | rechazada: con obra +0, 64 verde | cuadres rojos nuevos: ninguno',
    v_obt,
    v_obt = 'con obra pendiente: 64 verde, con obra +1 | obra completada: 64 rojo (nombra la obra y dice qué hacer) → otra vez activa: verde | rechazada: con obra +0, 64 verde | cuadres rojos nuevos: ninguno');
end $$;

-- 31. LA OBRA QUE SE CIERRA DESPUÉS DE PROPONERLA (lo que destapó la
--     verificación del 31-oct: la bandeja se pinta con la obra activa y
--     preseleccionada, alguien la completa en la app y Edgar toca «Así es»; la
--     base dejaba entrar el costo en la obra cerrada). La IA propone la obra A
--     (activa) y la línea la lleva; A se completa: el cuadre 64 en rojo,
--     nombrando la obra propuesta; «Así es» sin obra de Edgar → MX008 «ya no
--     está activa» con la pista «elige la obra», nada entra y la propuesta
--     sigue pendiente; «Así es» con esa misma A (lo que manda una bandeja
--     abierta hace rato) → MX008; «Según yo» con A en la línea → MX008 con la
--     misma pista; con B (activa) → editada, el asiento con B y el 64 en
--     verde. Y la obra que viene SOLO en la línea (una regla con su propia
--     obra, sin «obra»): el 64 la ve («la obra de la línea 5200»), aprobarla
--     sin otra obra → MX008, con B → editada; nada nuevo en rojo al terminar.
do $$
declare
  v_obt text; v_m uuid; v_m2 uuid; v_l uuid; v_r jsonb; v_pid uuid; v_a text; v_b text; v_c text; v_d text; v_n0 bigint; v_hint text;
  v_antes text; v_est text; v_det text;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_pistas();
    v_antes := pg_temp.c8_rojos('cuadre');
    select pj.estado into v_est from proyectos pj where pj.id = v_oa;
    v_m := pg_temp.c8_cargo('c8-t31-1', v_dia, 87.43, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_l := pg_temp.c8_lote(2);
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_pid := (v_r->>'propuesta')::uuid;
    -- la obra se completa DESPUÉS de proponerla
    update proyectos set estado = 'completado' where id = v_oa;
    select c.detalle into v_det from v_contador_control c where c.orden = 64;
    v_a := format('A completada: 64 %s (%s)', pg_temp.c8_fila(64),
                  case when position('la obra propuesta «' || (select pj.nombre from proyectos pj where pj.id = v_oa) || '» está completado' in coalesce(v_det, '')) > 0
                       then 'nombra la obra propuesta' else coalesce(v_det, 'SIN detalle') end);
    v_n0 := (select count(*) from asientos);
    begin
      perform fn_contador_aprobar(v_pid, pg_temp.c8('dueno')::uuid);
      v_b := 'así es sin obra de Edgar: ENTRÓ';
    exception when others then
      get stacked diagnostics v_hint = pg_exception_hint;
      v_b := format('así es sin obra de Edgar: %s %s, pista «%s»', sqlstate,
                    case when sqlerrm ~ '^La obra propuesta «.*» ya no está activa \(está completado\): elige otra' then 'ya no está activa' else sqlerrm end, v_hint);
    end;
    begin
      perform fn_contador_aprobar(v_pid, pg_temp.c8('dueno')::uuid, v_oa);
      v_b := v_b || ' | con la misma A: ENTRÓ';
    exception when others then
      v_b := v_b || format(' | con la misma A: %s %s', sqlstate, case when sqlerrm ~ '^La obra «.*» ya no está activa' then 'ya no está activa' else sqlerrm end);
    end;
    begin
      perform fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_oa)), 'según yo', false);
      v_b := v_b || ' | según yo con A: ENTRÓ';
    exception when others then
      get stacked diagnostics v_hint = pg_exception_hint;
      v_b := v_b || format(' | según yo con A: %s %s, pista «%s»', sqlstate,
                           case when sqlerrm ~ '^Línea 1: la obra «.*» ya no está activa' then 'ya no está activa' else sqlerrm end, v_hint);
    end;
    v_b := v_b || format(' | asientos nuevos %s, propuesta %s, movimiento %s', (select count(*) from asientos) - v_n0,
                         (select q.estado from contador_propuestas q where q.id = v_pid), (select mv.estado from movimientos_banco mv where mv.id = v_m));
    -- con B, que sí está activa: la de Edgar manda, editada, y el 64 vuelve a verde
    v_r := fn_contador_aprobar(v_pid, pg_temp.c8('dueno')::uuid, v_ob, false);
    v_c := format('con B: %s, asiento %s, 64 %s', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid), pg_temp.c8_fila(64));
    -- la obra que viene SOLO en la línea: una regla con su propia obra (A,
    -- dictada cuando estaba activa), que se completa después
    update proyectos set estado = v_est where id = v_oa;
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Zancudo subs', '^C8 PRUEBA ZANCUDO SUBS',
                                   jsonb_build_array(jsonb_build_object('cuenta', '5200', 'proyecto_id', v_oa)));
    v_m2 := pg_temp.c8_cargo('c8-t31-2', v_dia, 77.00, 'C8 PRUEBA ZANCUDO SUBS 77 OCALA FL');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    v_d := format('por regla con su obra: 64 %s', pg_temp.c8_fila(64));
    update proyectos set estado = 'completado' where id = v_oa;
    select c.detalle into v_det from v_contador_control c where c.orden = 64;
    v_d := v_d || format(' → A completada: %s (%s)', pg_temp.c8_fila(64),
                         case when position('la obra de la línea 5200 «' || (select pj.nombre from proyectos pj where pj.id = v_oa) || '» está completado' in coalesce(v_det, '')) > 0
                              then 'nombra la obra de la línea' else coalesce(v_det, 'SIN detalle') end);
    begin
      perform fn_contador_aprobar(pg_temp.c8_prop('c8-t31-2'), pg_temp.c8('dueno')::uuid, null, false);
      v_d := v_d || ' | aprobar: ENTRÓ';
    exception when others then v_d := v_d || format(' | aprobar: %s', sqlstate);
    end;
    v_r := fn_contador_aprobar(pg_temp.c8_prop('c8-t31-2'), pg_temp.c8('dueno')::uuid, v_ob, false);
    v_d := v_d || format(' | con B: %s, asiento %s', v_r->>'estado', pg_temp.c8_lineas((v_r->>'asiento_id')::uuid));
    update proyectos set estado = v_est where id = v_oa;
    v_d := v_d || format(' | cuadres rojos nuevos: %s', case when pg_temp.c8_rojos('cuadre') = v_antes then 'ninguno' else pg_temp.c8_rojos('cuadre') end);
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s | %s', v_a, v_b, v_c, v_d));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (31, 'la obra que se cierra después de proponerla: el 64 la nombra (la propuesta y la de la línea); «Así es» sin obra, con esa misma o «Según yo» con ella → MX008 «ya no está activa» con la pista «elige la obra», nada entra; con otra activa, editada',
    'A completada: 64 rojo (nombra la obra propuesta) | así es sin obra de Edgar: MX008 ya no está activa, pista «elige la obra» | con la misma A: MX008 ya no está activa | según yo con A: MX008 ya no está activa, pista «elige la obra» | asientos nuevos 0, propuesta pendiente, movimiento pendiente | con B: editada, asiento 1010 -87.43 | 5100 87.43 obra:<b>, 64 verde | por regla con su obra: 64 verde → A completada: rojo (nombra la obra de la línea) | aprobar: MX008 | con B: editada, asiento 1010 -77.00 | 5200 77.00 obra:<b> | cuadres rojos nuevos: ninguno',
    v_obt,
    v_obt = 'A completada: 64 rojo (nombra la obra propuesta) | así es sin obra de Edgar: MX008 ya no está activa, pista «elige la obra» | con la misma A: MX008 ya no está activa | según yo con A: MX008 ya no está activa, pista «elige la obra» | asientos nuevos 0, propuesta pendiente, movimiento pendiente | con B: editada, asiento 1010 -87.43 | 5100 87.43 obra:<b>, 64 verde | por regla con su obra: 64 verde → A completada: rojo (nombra la obra de la línea) | aprobar: MX008 | con B: editada, asiento 1010 -77.00 | 5200 77.00 obra:<b> | cuadres rojos nuevos: ninguno');
end $$;

-- 32. LA OBRA DE LA LÍNEA (31-oct): si la IA pone la obra A en la línea (la
--     vio en la descripción) y propone B en «obra», la línea manda: se guarda
--     con A, sin propuesta.obra, flags {} y la nota dice que la línea ya traía
--     la suya (antes decía, falso, que ninguna cuenta llevaba obra); si pone
--     DIRECTO en la línea una obra que no está activa (la copió de un ejemplo
--     viejo, o se cerró en medio), la propuesta no se pierde: se guarda sin
--     esa obra, con pide_obra y la nota; si además propone en «obra» una
--     válida, esa ocupa el hueco (una sola nota, y obra_fuerte si llega a
--     0,80: 7c); una obra que no existe en la línea sigue sin guardarse
--     (MX006); la bandeja enseña la línea con su obra y sin obra propuesta
do $$
declare
  v_obt text; v_m uuid; v_l uuid; v_r jsonb; p contador_propuestas; v_a text; v_b text; v_c text; v_d text; v_est text;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_pistas();
    v_l := pg_temp.c8_lote(4);
    -- 1. la línea trae A y la IA propone B: la línea manda
    v_m := pg_temp.c8_cargo('c8-t32-1', v_dia, 87.43, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_oa)), 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_ob, 'confianza', 0.8, 'motivo', 'por las horas'));
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_a := format('línea A + obra B: línea %s, obra %s, flags %s, propuesta.obra %s, nota «%s», bandeja: línea %s, obra propuesta %s',
                  p.propuesta->'lineas'->0->>'proyecto_id', coalesce(v_r->>'obra', '-'), (p.propuesta->'flags')::text, coalesce((p.propuesta->'obra')::text, '-'), p.nota,
                  (select b.lineas->0->>'obra' from v_contador_bandeja b where b.propuesta_id = p.id),
                  coalesce((select b.obra_propuesta_id from v_contador_bandeja b where b.propuesta_id = p.id), '-'));
    -- 2. B se completa y la IA la pone DIRECTO en la línea: fuera de la línea, con nota, y pide_obra
    select pj.estado into v_est from proyectos pj where pj.id = v_ob;
    update proyectos set estado = 'completado' where id = v_ob;
    v_m := pg_temp.c8_cargo('c8-t32-2', v_dia, 50.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_ob)), 'material', 0.7);
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_b := format('línea con B cerrada: guardada %s, línea %s, pide_obra %s, flags %s, nota «%s»',
                  case when v_r ? 'propuesta' then 'sí' else 'NO (' || (v_r->>'error') || ')' end,
                  coalesce(p.propuesta->'lineas'->0->>'proyecto_id', '-'), v_r->>'pide_obra', (p.propuesta->'flags')::text, p.nota);
    -- 3. la línea con B cerrada y además la obra A, válida, en «obra»: A ocupa el hueco
    v_m := pg_temp.c8_cargo('c8-t32-3', v_dia, 51.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_ob)), 'material', 0.7, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    select * into p from contador_propuestas where id = (v_r->>'propuesta')::uuid;
    v_c := format('línea con B cerrada + obra A: línea %s, obra %s, flags %s, nota «%s»', p.propuesta->'lineas'->0->>'proyecto_id',
                  case when v_r->>'obra' = v_oa then 'A' else coalesce(v_r->>'obra', '-') end, (p.propuesta->'flags')::text, p.nota);
    -- 4. una obra que no existe en la línea: no se guarda (MX006)
    v_m := pg_temp.c8_cargo('c8-t32-4', v_dia, 52.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100", "proyecto_id": "obra-que-no-existe"}]', 'material', 0.7);
    v_d := format('línea con obra inventada: %s, guardadas %s', coalesce(v_r->>'codigo', 'GUARDÓ'),
                  (select count(*) from contador_propuestas q where q.movimiento_id = v_m));
    update proyectos set estado = v_est where id = v_ob;
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s | %s', v_a, v_b, v_c, v_d));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (32, 'la obra de la línea: la línea que ya trae la suya manda sobre la obra propuesta (y la nota lo dice); una obra inactiva puesta en la línea se quita con nota sin perder la propuesta (una válida en «obra» ocupa el hueco); una inventada en la línea, MX006',
    'línea A + obra B: línea <a>, obra -, flags {}, propuesta.obra -, nota «la IA propuso la obra «<b>», pero la línea ya trae su propia obra, «<a>» (<A>): se guarda con la de la línea», bandeja: línea <A>, obra propuesta - | línea con B cerrada: guardada sí, línea -, pide_obra true, flags {"pide_obra": true}, nota «la IA puso en la línea 5100 la obra «<b>» (<B>), que no está activa (está completado): se guarda sin ella» | línea con B cerrada + obra A: línea <a>, obra A, flags {"obra_fuerte": true, "obra_propuesta": true}, nota «la IA puso en la línea 5100 la obra «<b>» (<B>), que no está activa (está completado): se guarda sin ella» | línea con obra inventada: MX006, guardadas 0',
    v_obt,
    v_obt = 'línea A + obra B: línea <a>, obra -, flags {}, propuesta.obra -, nota «la IA propuso la obra «<b>», pero la línea ya trae su propia obra, «<a>» (<A>): se guarda con la de la línea», bandeja: línea <A>, obra propuesta - | línea con B cerrada: guardada sí, línea -, pide_obra true, flags {"pide_obra": true}, nota «la IA puso en la línea 5100 la obra «<b>» (<B>), que no está activa (está completado): se guarda sin ella» | línea con B cerrada + obra A: línea <a>, obra A, flags {"obra_fuerte": true, "obra_propuesta": true}, nota «la IA puso en la línea 5100 la obra «<b>» (<B>), que no está activa (está completado): se guarda sin ella» | línea con obra inventada: MX006, guardadas 0');
end $$;


-- =====================================================================
-- La 7c: la fase y los materiales en las pistas, la confianza calibrada,
-- «¿De qué obra?» en la bandeja, la rutina, la alarma 74 y el marcador del
-- mes. Como las de la 7b: comercios inventados, las pistas reales fuera, y
-- antes de la 24 y la 25.
-- =====================================================================

-- 33. (7c) LA FASE Y LOS MATERIALES EN LAS PISTAS: cada obra lleva su fase
--     (la más frecuente de las horas de esa obra de 7 días antes a 7 después:
--     dos partes de Rough-in contra una de Trim-out, y una de Panel de hace
--     10 días no cuenta; sin horas con fase, la de la ficha del proyecto; sin
--     ninguna, nula) y hasta 8 descripciones de su lista de materiales de 14
--     días antes a 1 después (las compradas primero, después las más nuevas;
--     sin repetir; 60 letras como mucho; el teléfono tapado; la de hace 20
--     días no); nunca el precio, ni quién las apuntó, ni el ticket, ni la
--     nota de las horas; y a la IA (fn_contador_pendientes) van las dos con
--     cada obra, sin los puntos
do $$
declare
  v_obt text; v_m uuid; v_p jsonb; v_mov jsonb; v_a text; v_b text; v_c text; v_d text; v_oa_j jsonb; v_ob_j jsonb; v_txt text; v_fase text;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_pistas();
    v_m := pg_temp.c8_cargo('c8-t33-1', v_dia, 171.98, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    -- la fase de A: dos partes de Rough-in y una de Trim-out cerca del cargo,
    -- y una de Panel hace 10 días (fuera de los ±7, aunque cuente en el mes)
    perform pg_temp.c8_horas(-8330001, v_dia - 1, v_oa, 8, 'C8 PRUEBA NOTA SECRETA', 'Rough-in');
    perform pg_temp.c8_horas(-8330002, v_dia, v_oa, 8, null, 'Rough-in');
    perform pg_temp.c8_horas(-8330003, v_dia + 1, v_oa, 6, null, 'Trim-out');
    perform pg_temp.c8_horas(-8330004, v_dia - 10, v_oa, 8, null, 'Panel / Servicio');
    -- B sin horas: la fase de su ficha (trim, puesta aquí; se deshace), y un
    -- material para que tenga alguna pista
    select pj.fase into v_fase from proyectos pj where pj.id = v_ob;
    update proyectos set fase = 'trim' where id = v_ob;
    perform pg_temp.c8_material(-8330021, v_dia - 1, v_ob, 'C8 PRUEBA MATERIAL DE B');
    -- la lista de A: 11 filas en la ventana (dos compradas con su precio, una
    -- repetida en minúsculas, una de más de 60 letras, una con teléfono, una
    -- de mañana) y una de hace 20 días (fuera)
    perform pg_temp.c8_material(-8330001, v_dia - 1, v_oa, 'Breakers Homeline 20A 1P', 'comprado', 12.50);
    perform pg_temp.c8_material(-8330002, v_dia - 2, v_oa, 'MC 12/2, rollo de 250 ft', 'comprado', 89.00);
    perform pg_temp.c8_material(-8330003, v_dia - 3, v_oa, 'Receptáculo NEMA 5-20R Leviton llamar 352-555-1234');
    perform pg_temp.c8_material(-8330004, v_dia - 4, v_oa, 'receptáculo nema 5-20r leviton llamar 352-555-1234');
    perform pg_temp.c8_material(-8330005, v_dia - 5, v_oa, 'Caja 4x4 metálica con tapa ciega y tornillos galvanizados para montaje en superficie');
    perform pg_temp.c8_material(-8330006, v_dia - 6, v_oa, 'Conduit EMT 3/4 x 10 ft');
    perform pg_temp.c8_material(-8330007, v_dia - 7, v_oa, 'Grapas EMT 3/4');
    perform pg_temp.c8_material(-8330008, v_dia - 8, v_oa, 'Cinta Super 33+');
    perform pg_temp.c8_material(-8330009, v_dia - 9, v_oa, 'Wire nuts rojos (100)');
    perform pg_temp.c8_material(-8330010, v_dia - 10, v_oa, 'Tornillería');
    perform pg_temp.c8_material(-8330011, v_dia - 20, v_oa, 'Panel Homeline 200A');
    perform pg_temp.c8_material(-8330012, v_dia + 1, v_oa, 'Cable THHN 10 AWG negro');
    v_p := fn_contador_pistas_obra(v_m);
    select o into v_oa_j from jsonb_array_elements(v_p->'obras') o where o->>'proyecto_id' = v_oa;
    select o into v_ob_j from jsonb_array_elements(v_p->'obras') o where o->>'proyecto_id' = v_ob;
    v_a := format('fase: A %s · B de la ficha %s', v_oa_j->>'fase', v_ob_j->>'fase');
    update proyectos set fase = null where id = v_ob;
    v_p := fn_contador_pistas_obra(v_m);
    select o into v_ob_j from jsonb_array_elements(v_p->'obras') o where o->>'proyecto_id' = v_ob;
    v_a := v_a || format(' · B sin nada %s', coalesce(v_ob_j->>'fase', 'null'));
    update proyectos set fase = v_fase where id = v_ob;
    v_b := format('materiales A: %s de %s recientes: %s', jsonb_array_length(v_oa_j->'materiales'), v_oa_j->>'materiales_recientes',
                  (select string_agg(case when length(x) >= 60 then 'largo:' || length(x) else x end, ' | ' order by n)
                     from jsonb_array_elements_text(v_oa_j->'materiales') with ordinality t(x, n)));
    -- nada personal en todo lo que sale: ni el precio, ni el teléfono, ni la
    -- nota de las horas, ni quién lo apuntó, ni el ticket
    v_txt := v_p::text;
    v_c := format('personal: %s', case when v_txt !~ '12\.5|89\.0|352-555|352 555|5551234|NOTA SECRETA' and v_txt !~ pg_temp.c8('dueno')
                                            and v_txt !~ coalesce(pg_temp.c8('equipo'), pg_temp.c8('dueno'))
                                            and v_txt !~ '"(usuario_id|notas|ruta|autor_id|precio|recibo_id|cantidad)"'
                                       then 'nada' else 'ALGO: ' || v_txt end);
    -- a la IA: cada obra con su fase y sus materiales, sin los puntos
    perform pg_temp.c8_aparcar(array[v_m]);
    select x into v_mov from jsonb_array_elements(fn_contador_pendientes(20)->'movimientos') x where (x->>'movimiento_id')::uuid = v_m;
    select o into v_oa_j from jsonb_array_elements(v_mov->'pistas_obra'->'obras') o where o->>'proyecto_id' = v_oa;
    v_d := format('a la IA: obra {%s}, fase %s, materiales %s', (select string_agg(k, ',' order by k) from jsonb_object_keys(v_oa_j) k),
                  v_oa_j->>'fase', jsonb_array_length(v_oa_j->'materiales'));
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s | %s', v_a, v_b, v_c, v_d));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (33, 'la fase y los materiales en las pistas (7c): la fase más frecuente de las horas de ±7 días (si no, la de la ficha; si no, nula); hasta 8 materiales, comprados primero, sin repetir, 60 letras, tapados; nada personal; a la IA con cada obra',
    'fase: A Rough-in · B de la ficha trim · B sin nada null | materiales A: 8 de 11 recientes: Breakers Homeline 20A 1P | MC 12/2, rollo de 250 ft | Cable THHN 10 AWG negro | Receptáculo NEMA 5-20R Leviton llamar [teléfono] | largo:60 | Conduit EMT 3/4 x 10 ft | Grapas EMT 3/4 | Cinta Super 33+ | personal: nada | a la IA: obra {fase,horas_cerca,horas_mes,materiales,materiales_recientes,nombre,proyecto_id,recibos_proveedor,veces_elegida}, fase Rough-in, materiales 8',
    v_obt,
    v_obt = 'fase: A Rough-in · B de la ficha trim · B sin nada null | materiales A: 8 de 11 recientes: Breakers Homeline 20A 1P | MC 12/2, rollo de 250 ft | Cable THHN 10 AWG negro | Receptáculo NEMA 5-20R Leviton llamar [teléfono] | largo:60 | Conduit EMT 3/4 x 10 ft | Grapas EMT 3/4 | Cinta Super 33+ | personal: nada | a la IA: obra {fase,horas_cerca,horas_mes,materiales,materiales_recientes,nombre,proyecto_id,recibos_proveedor,veces_elegida}, fase Rough-in, materiales 8');
end $$;

-- 34. (7c) LA CONFIANZA CALIBRADA de la candidata, caso por caso, con el
--     motivo citando primero la pista que la da y «FUERTE» solo desde 0,80:
--     con horas en dos obras (A 16 h, B 2 h), 0,45 (débil); A la única obra
--     con pistas, 0,70; Edgar eligió A una vez con ese comercio (y ninguna
--     otra), 0,60; si también eligió B una vez, 0,45 otra vez; A dos veces
--     contra B una (el doble), 0,80 FUERTE; tres veces, 0,90 FUERTE; B dos
--     veces (3 contra 2: ya no es el doble), 0,45; con otro comercio, 3
--     tickets suyos a A y ninguno a B, 0,65; uno a B, 0,45. El máximo que
--     aplique manda (la única obra, 0,70, por encima de elegida una vez)
do $$
declare
  v_obt text; v_m uuid; v_m2 uuid; v_r text[] := '{}';
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_pistas();
    v_m := pg_temp.c8_cargo('c8-t34-1', v_dia, 171.98, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    perform pg_temp.c8_horas(-8340001, v_dia - 1, v_oa, 8);
    perform pg_temp.c8_horas(-8340002, v_dia, v_oa, 8);
    perform pg_temp.c8_horas(-8340003, v_dia, v_ob, 2);
    v_r := v_r || ('a horas en dos obras: ' || pg_temp.c8_cand(v_m));
    delete from horas where id = -8340003;
    v_r := v_r || ('b la única obra: ' || pg_temp.c8_cand(v_m));
    perform pg_temp.c8_horas(-8340003, v_dia, v_ob, 2);
    -- lo que Edgar eligió con este comercio: otros cargos del mismo
    -- comercio, clasificados a mano (sin recordar), a A o a B
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t34-2', v_dia, 11.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_oa)), 'c8-pruebas', false);
    v_r := v_r || ('c elegida 1 vez: ' || pg_temp.c8_cand(v_m));
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t34-3', v_dia, 12.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_ob)), 'c8-pruebas', false);
    v_r := v_r || ('d A 1 y B 1: ' || pg_temp.c8_cand(v_m));
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t34-4', v_dia, 13.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_oa)), 'c8-pruebas', false);
    v_r := v_r || ('e A 2 y B 1: ' || pg_temp.c8_cand(v_m));
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t34-5', v_dia, 14.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_oa)), 'c8-pruebas', false);
    v_r := v_r || ('f A 3 y B 1: ' || pg_temp.c8_cand(v_m));
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t34-6', v_dia, 15.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_ob)), 'c8-pruebas', false);
    v_r := v_r || ('g A 3 y B 2: ' || pg_temp.c8_cand(v_m));
    -- otro comercio: 3 tickets suyos a A (uno en minúsculas y con el número
    -- de tienda) y ninguno a B; después uno a B
    v_m2 := pg_temp.c8_cargo('c8-t34-7', v_dia, 66.00, 'C8 PRUEBA ZANCUDO HARDWARE 11 OCALA FL');
    perform pg_temp.c8_recibo(-8340001, v_dia - 5, v_oa, 'C8 PRUEBA ZANCUDO HARDWARE');
    perform pg_temp.c8_recibo(-8340002, v_dia - 15, v_oa, 'C8 PRUEBA ZANCUDO HARDWARE');
    perform pg_temp.c8_recibo(-8340003, v_dia - 25, v_oa, 'c8 prueba zancudo hardware 11');
    v_r := v_r || ('h 3 tickets solo a A: ' || pg_temp.c8_cand(v_m2));
    perform pg_temp.c8_recibo(-8340004, v_dia - 2, v_ob, 'C8 PRUEBA ZANCUDO HARDWARE');
    v_r := v_r || ('i y uno a B: ' || pg_temp.c8_cand(v_m2));
    v_obt := pg_temp.c8_obras_tapar(array_to_string(v_r, ' | '));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (34, 'la confianza calibrada (7c): 0,45 con horas; 0,70 la única obra; 0,60 elegida una vez (y ninguna otra); 0,80 y 0,90 elegida dos y tres veces al doble de la otra (fuerte); 0,65 tres tickets solo a esa obra; el motivo cita primero la pista que decide',
    'a horas en dos obras: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días» | b la única obra: 0.70 débil «<A> es la única obra con pistas esos días; la cuadrilla reportó 16 h allí esos días» | c elegida 1 vez: 0.60 débil «Edgar eligió <A> la última vez con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días» | d A 1 y B 1: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días; Edgar eligió esa obra la última vez con C8 PRUEBA ZANCUDO ELECTRIC» | e A 2 y B 1: 0.80 FUERTE «Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días» | f A 3 y B 1: 0.90 FUERTE «Edgar eligió <A> 3 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días» | g A 3 y B 2: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días; Edgar eligió esa obra 3 veces con C8 PRUEBA ZANCUDO ELECTRIC» | h 3 tickets solo a A: 0.65 débil «las 3 compras anteriores de C8 PRUEBA ZANCUDO HARDWARE fueron todas a <A>; la cuadrilla reportó 16 h allí esos días» | i y uno a B: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días; 3 compras anteriores de C8 PRUEBA ZANCUDO HARDWARE fueron a esa obra»',
    v_obt,
    v_obt = 'a horas en dos obras: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días» | b la única obra: 0.70 débil «<A> es la única obra con pistas esos días; la cuadrilla reportó 16 h allí esos días» | c elegida 1 vez: 0.60 débil «Edgar eligió <A> la última vez con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días» | d A 1 y B 1: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días; Edgar eligió esa obra la última vez con C8 PRUEBA ZANCUDO ELECTRIC» | e A 2 y B 1: 0.80 FUERTE «Edgar eligió <A> 2 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días» | f A 3 y B 1: 0.90 FUERTE «Edgar eligió <A> 3 veces con C8 PRUEBA ZANCUDO ELECTRIC; la cuadrilla reportó 16 h allí esos días» | g A 3 y B 2: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días; Edgar eligió esa obra 3 veces con C8 PRUEBA ZANCUDO ELECTRIC» | h 3 tickets solo a A: 0.65 débil «las 3 compras anteriores de C8 PRUEBA ZANCUDO HARDWARE fueron todas a <A>; la cuadrilla reportó 16 h allí esos días» | i y uno a B: 0.45 débil «la cuadrilla reportó 16 h en <A> esos días; 3 compras anteriores de C8 PRUEBA ZANCUDO HARDWARE fueron a esa obra»');
end $$;

-- 35. (7c) «¿DE QUÉ OBRA?» EN LA BANDEJA: obras_top trae como mucho tres
--     obras de las pistas, por puntos, cada una con su pista en llano y corta
--     («21 h esos días · 2 tickets de …», «8 h esos días · la elegiste 1 vez
--     con …», «4 h esos días · 3 materiales apuntados»; con cuatro obras con
--     pistas —dos de la prueba, que se deshacen—, la cuarta no va); y
--     obra_fuerte dice si la obra propuesta viene con confianza ≥ 0,80 (la IA
--     con 0,60 → false; con 0,85 → true, y guardar lo dice; una propuesta de
--     la 7b, sin el flag y sin el comercio en sus pistas → false y «tickets de
--     este comercio»); sin pistas, obras_top es null
do $$
declare
  v_obt text; v_m uuid; v_m2 uuid; v_m3 uuid; v_l uuid; v_r jsonb; v_a text; v_b text; v_c text; v_d text;
  v_oc text := 'c8-prueba-obra-c'; v_od text := 'c8-prueba-obra-d';
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_sin_pistas();
    v_l := pg_temp.c8_lote(3);
    -- sin pistas (antes de sembrar nada; un comercio sin tickets): obras_top null
    v_m3 := pg_temp.c8_cargo('c8-t35-3', v_dia, 33.00, 'C8 PRUEBA ZANCUDO GAS 5234 BELLEVIEW FL');
    v_r := pg_temp.c8_ia(v_m3, v_l, '[{"cuenta": "6300"}]', 'combustible', 0.9);
    select format('sin pistas: obras_top %s, obra_fuerte %s', coalesce(b.obras_top::text, 'null'), b.obra_fuerte::text)
      into v_c from v_contador_bandeja b where b.propuesta_id = (v_r->>'propuesta')::uuid;
    -- dos obras más, de la prueba (activas; se deshacen): con A y B, cuatro con pistas
    insert into proyectos (id, tipo, nombre, estado)
    values (v_oc, 'residencial', 'C8 PRUEBA OBRA C', 'ejecucion'), (v_od, 'residencial', 'C8 PRUEBA OBRA D', 'ejecucion');
    v_m := pg_temp.c8_cargo('c8-t35-1', v_dia, 171.98, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    -- A: 21 h y 2 tickets del comercio (58.2); B: 8 h y elegida 1 vez (27.6); C: 4 h y 3 materiales (11.8); D: 1 h (2.2)
    perform pg_temp.c8_horas(-8350001, v_dia - 1, v_oa, 10);
    perform pg_temp.c8_horas(-8350002, v_dia, v_oa, 11);
    perform pg_temp.c8_recibo(-8350001, v_dia - 5, v_oa, 'C8 PRUEBA ZANCUDO ELECTRIC');
    perform pg_temp.c8_recibo(-8350002, v_dia - 9, v_oa, 'C8 PRUEBA ZANCUDO ELECTRIC');
    perform pg_temp.c8_horas(-8350003, v_dia, v_ob, 8);
    perform fn_contador_clasificar(pg_temp.c8_cargo('c8-t35-0', v_dia, 11.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL'), pg_temp.c8('dueno')::uuid,
                                   jsonb_build_array(jsonb_build_object('cuenta', '5100', 'proyecto_id', v_ob)), 'c8-pruebas', false);
    perform pg_temp.c8_horas(-8350004, v_dia, v_oc, 4);
    perform pg_temp.c8_material(-8350001, v_dia - 1, v_oc);
    perform pg_temp.c8_material(-8350002, v_dia - 1, v_oc);
    perform pg_temp.c8_material(-8350003, v_dia - 1, v_oc);
    perform pg_temp.c8_horas(-8350005, v_dia, v_od, 1);
    -- la IA propone A con 0,60: débil
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.6, 'motivo', 'por las horas'));
    select format('débil: obra_fuerte %s, obras_top %s: %s', b.obra_fuerte::text, jsonb_array_length(b.obras_top),
                  (select string_agg(format('%s «%s»', x->>'nombre', x->>'pista'), ' / ' order by n)
                     from jsonb_array_elements(b.obras_top) with ordinality t(x, n)))
      into v_a from v_contador_bandeja b where b.propuesta_id = (v_r->>'propuesta')::uuid;
    -- con 0,85: fuerte
    v_m2 := pg_temp.c8_cargo('c8-t35-2', v_dia, 88.00, 'C8 PRUEBA ZANCUDO ELECTRIC 1040 TAMPA FL');
    v_r := pg_temp.c8_ia(v_m2, v_l, '[{"cuenta": "5100"}]', 'material de obra', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.85, 'motivo', 'la lista de materiales de esa obra pide breakers'));
    select format('fuerte: obra_fuerte %s, flags %s, guardar dijo obra_fuerte %s', b.obra_fuerte::text, b.flags::text, v_r->>'obra_fuerte')
      into v_b from v_contador_bandeja b where b.propuesta_id = (v_r->>'propuesta')::uuid;
    -- una propuesta de la 7b (sin el flag en sus flags, y sus pistas sin el
    -- comercio): débil, y «tickets de este comercio»
    update contador_propuestas
       set propuesta = propuesta || jsonb_build_object('flags', (propuesta->'flags') - 'obra_fuerte'), pistas = pistas - 'comercio'
     where id = (v_r->>'propuesta')::uuid;
    select format(' | de la 7b: obra_fuerte %s, primera «%s»', b.obra_fuerte::text, b.obras_top->0->>'pista')
      into v_d from v_contador_bandeja b where b.propuesta_id = (v_r->>'propuesta')::uuid;
    v_b := v_b || v_d;
    v_obt := pg_temp.c8_obras_tapar(format('%s | %s | %s', v_a, v_b, v_c));
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (35, '«¿De qué obra?» en la bandeja (7c): obras_top con tres obras como mucho, por puntos, cada una con su pista en llano; obra_fuerte solo con la obra propuesta a 0,80 o más (y una propuesta de la 7b, sin el flag, débil); sin pistas, null',
    'débil: obra_fuerte false, obras_top 3: <A> «21 h esos días · 2 tickets de C8 PRUEBA ZANCUDO ELECTRIC» / <B> «8 h esos días · la elegiste 1 vez con C8 PRUEBA ZANCUDO ELECTRIC» / C8 PRUEBA OBRA C «4 h esos días · 3 materiales apuntados» | fuerte: obra_fuerte true, flags {"obra_fuerte": true, "obra_propuesta": true}, guardar dijo obra_fuerte true | de la 7b: obra_fuerte false, primera «21 h esos días · 2 tickets de este comercio» | sin pistas: obras_top null, obra_fuerte false',
    v_obt,
    v_obt = 'débil: obra_fuerte false, obras_top 3: <A> «21 h esos días · 2 tickets de C8 PRUEBA ZANCUDO ELECTRIC» / <B> «8 h esos días · la elegiste 1 vez con C8 PRUEBA ZANCUDO ELECTRIC» / C8 PRUEBA OBRA C «4 h esos días · 3 materiales apuntados» | fuerte: obra_fuerte true, flags {"obra_fuerte": true, "obra_propuesta": true}, guardar dijo obra_fuerte true | de la 7b: obra_fuerte false, primera «21 h esos días · 2 tickets de este comercio» | sin pistas: obras_top null, obra_fuerte false');
end $$;

-- 36. (7c) LA RUTINA (fn_contador_programado): el dueño por la API, 42501;
--     con rutina_activa en false, nulo sin llamar; con el contador apagado
--     (bloqueado), nulo; sin candidatos (todo aparcado), nulo; al día y sin
--     funcion_url, MX009 que lo dice; con todo, donde hay pg_net (en el
--     banco, el stub que apunta la llamada; en producción, el de verdad —a un
--     localhost que no escucha, dentro de la prueba, que se deshace—)
--     devuelve el id y la llamada va a funcion_url con {accion: proponer_todo,
--     origen: rutina} y la cabecera x-mxp-rutina igual al secreto de Vault;
--     donde no hay pg_net, MX009 que lo dice; y sin el secreto, MX009
do $$
declare
  v_obt text; v_m uuid; v_a text; v_b text; v_c text; v_d text; v_id bigint; v_antes int; v_desp int; v_ok text; v_hay_net boolean; v_ll boolean;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_al_dia();
    -- (la rutina real, como esté: se deshace)
    update contador_config set rutina_activa = true where id = 1;
    perform pg_temp.c8_ser('dueno');
    begin
      perform fn_contador_programado();
      v_a := 'por la API: ENTRÓ';
    exception when others then v_a := format('por la API: %s', sqlstate);
    end;
    perform pg_temp.c8_ser('servicio');
    v_m := pg_temp.c8_cargo('c8-t36-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    update contador_config set rutina_activa = false where id = 1;
    v_a := v_a || format(' | apagada: %s', coalesce(fn_contador_programado()::text, 'nada'));
    update contador_config set rutina_activa = true, activa = false where id = 1;
    v_a := v_a || format(' | bloqueado: %s', coalesce(fn_contador_programado()::text, 'nada'));
    update contador_config set activa = true where id = 1;
    perform pg_temp.c8_aparcar('{}'::uuid[]);
    v_a := v_a || format(' | sin candidatos: %s', coalesce(fn_contador_programado()::text, 'nada'));
    -- (el sembrado vuelve a esperar: su aparcado, fuera)
    delete from contador_propuestas where movimiento_id = v_m and estado = 'pendiente' and fuente = 'edgar';
    update contador_config set funcion_url = null where id = 1;
    begin
      perform fn_contador_programado();
      v_b := 'sin funcion_url: ENTRÓ';
    exception when others then
      v_b := format('sin funcion_url: %s%s', sqlstate, case when sqlerrm ~ 'funcion_url' then ' (dice funcion_url)' else ' ' || sqlerrm end);
    end;
    update contador_config set funcion_url = 'http://127.0.0.1:9/contador' where id = 1;
    v_hay_net := exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'net' and p.proname = 'http_post');
    v_ll := to_regclass('net._llamadas') is not null;
    begin
      if v_ll then execute 'select count(*) from net._llamadas' into v_antes; end if;
      v_id := fn_contador_programado();
      if v_ll then
        execute 'select count(*) from net._llamadas' into v_desp;
        execute $q$ select case when l.url = 'http://127.0.0.1:9/contador' and l.body->>'accion' = 'proponer_todo' and l.body->>'origen' = 'rutina'
                                     and l.headers->>'Content-Type' = 'application/json'
                                     and l.headers->>'x-mxp-rutina' = (select s.decrypted_secret from vault.decrypted_secrets s where s.name = 'contador_rutina_secreto')
                                then 'url, acción, origen y secreto bien' else 'MAL: ' || l.url || ' ' || l.body::text end
                      from net._llamadas l order by l.id desc limit 1 $q$ into v_ok;
        v_c := format('con pg_net: id %s, %s llamada(s), %s', case when v_id is not null then 'sí' else 'NO' end, v_desp - v_antes, v_ok);
      else
        v_c := format('con pg_net: id %s (sin net._llamadas no se mira la llamada)', case when v_id is not null then 'sí' else 'NO' end);
      end if;
    exception when others then
      v_c := format('%s: %s%s', case when v_hay_net then 'con pg_net' else 'sin pg_net' end, sqlstate,
                    case when sqlerrm ~ 'pg_net' then ' (dice pg_net)' else ' ' || sqlerrm end);
    end;
    delete from vault.secrets where name = 'contador_rutina_secreto';
    begin
      perform fn_contador_programado();
      v_d := 'sin secreto: ENTRÓ';
    exception when others then
      v_d := format('sin secreto: %s%s', sqlstate, case when sqlerrm ~ 'secreto' then ' (dice el secreto)' else ' ' || sqlerrm end);
    end;
    v_obt := format('%s | %s | %s | %s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (36, 'la rutina (7c, fn_contador_programado): 42501 por la API; nulo apagada, bloqueada o sin candidatos; MX009 sin funcion_url, sin pg_net o sin secreto; con pg_net, el id y la llamada con proponer_todo y el secreto',
    'por la API: 42501 | apagada: nada | bloqueado: nada | sin candidatos: nada | sin funcion_url: MX009 (dice funcion_url) | con pg_net: id sí, 1 llamada(s), url, acción, origen y secreto bien | sin secreto: MX009 (dice el secreto)',
    v_obt,
    v_obt in ('por la API: 42501 | apagada: nada | bloqueado: nada | sin candidatos: nada | sin funcion_url: MX009 (dice funcion_url) | con pg_net: id sí, 1 llamada(s), url, acción, origen y secreto bien | sin secreto: MX009 (dice el secreto)',
              'por la API: 42501 | apagada: nada | bloqueado: nada | sin candidatos: nada | sin funcion_url: MX009 (dice funcion_url) | con pg_net: id sí (sin net._llamadas no se mira la llamada) | sin secreto: MX009 (dice el secreto)',
              'por la API: 42501 | apagada: nada | bloqueado: nada | sin candidatos: nada | sin funcion_url: MX009 (dice funcion_url) | sin pg_net: MX009 (dice pg_net) | sin secreto: MX009 (dice el secreto)'));
end $$;

-- 37. (7c) fn_contador_rutina_marcar Y LA ALARMA 74: recién instalada
--     (rutina_desde ahora, nunca corrió), verde («no ha corrido todavía»); la
--     función de borde marca un error → rojo y lo dice (y el error queda
--     recortado); marca que fue bien → verde, el error se limpia y
--     rutina_ultima_el queda puesta (v_contador_estado lo enseña); la última
--     corrida hace 40 horas con cargos esperando → rojo («no corre desde»);
--     con la rutina apagada, verde (no se vigila); activa, nunca corrió y la
--     instalación hace 40 horas con cargos esperando → rojo («no ha corrido
--     nunca»); instalada ahora, verde; ningún cuadre nuevo en rojo
do $$
declare
  v_obt text; v_m uuid; v_r jsonb; v_a text; v_b text; v_c text; v_d text; v_antes text; e v_contador_estado;
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_al_dia();
    v_antes := pg_temp.c8_rojos('cuadre');
    v_m := pg_temp.c8_cargo('c8-t37-1', pg_temp.c8('d')::date, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    update contador_config set rutina_activa = true, rutina_ultima_el = null, rutina_ultimo_error = null, rutina_desde = now() where id = 1;
    v_a := format('recién instalada: 74 %s (%s)', pg_temp.c8_fila(74),
                  case when (select c.detalle from v_contador_control c where c.orden = 74) ~ 'no ha corrido todavía \(corre a las \d{1,2}:\d\d de la mañana, tras el banco, y a las \d{1,2} de la tarde, hora de Miami\)$' then 'no ha corrido todavía'
                       else (select c.detalle from v_contador_control c where c.orden = 74) end);
    v_r := fn_contador_rutina_marcar(false, '  Anthropic contestó 529 dos veces ');
    v_a := v_a || format(' → con error: 74 %s (%s), marcar dijo «%s»', pg_temp.c8_fila(74),
                         case when (select c.detalle from v_contador_control c where c.orden = 74) ~ 'terminó con error: Anthropic contestó 529' then 'dice el error'
                              else (select c.detalle from v_contador_control c where c.orden = 74) end,
                         v_r->>'rutina_ultimo_error');
    v_r := fn_contador_rutina_marcar(true);
    select * into e from v_contador_estado;
    v_b := format('fue bien: 74 %s, error %s, última %s | estado: activa %s, última %s, error %s', pg_temp.c8_fila(74),
                  coalesce(v_r->>'rutina_ultimo_error', 'ninguno'), case when (v_r->>'rutina_ultima_el') is not null then 'puesta' else 'MAL' end,
                  e.rutina_activa::text, case when e.rutina_ultima_el is not null then 'puesta' else 'MAL' end, coalesce(e.rutina_ultimo_error, 'ninguno'));
    update contador_config set rutina_ultima_el = now() - interval '40 hours' where id = 1;
    v_c := format('hace 40 h con cargos: 74 %s (%s)', pg_temp.c8_fila(74),
                  case when (select c.detalle from v_contador_control c where c.orden = 74) ~ 'no corre desde' then 'dice no corre desde'
                       else (select c.detalle from v_contador_control c where c.orden = 74) end);
    update contador_config set rutina_activa = false where id = 1;
    v_c := v_c || format(' → apagada: %s', pg_temp.c8_fila(74));
    update contador_config set rutina_activa = true, rutina_ultima_el = null, rutina_desde = now() - interval '40 hours' where id = 1;
    v_d := format('nunca corrió, instalada hace 40 h: 74 %s (%s)', pg_temp.c8_fila(74),
                  case when (select c.detalle from v_contador_control c where c.orden = 74) ~ 'no ha corrido nunca' then 'dice nunca'
                       else (select c.detalle from v_contador_control c where c.orden = 74) end);
    update contador_config set rutina_desde = now() where id = 1;
    v_d := v_d || format(' → instalada ahora: %s | cuadres rojos nuevos: %s', pg_temp.c8_fila(74),
                         case when pg_temp.c8_rojos('cuadre') = v_antes then 'ninguno' else pg_temp.c8_rojos('cuadre') end);
    v_obt := format('%s | %s | %s | %s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (37, 'fn_contador_rutina_marcar y la alarma 74 (7c): verde recién instalada; rojo con error (y lo dice); verde cuando fue bien; rojo a las 36 h sin correr con cargos esperando o nunca desde la instalación; verde apagada; el estado lo enseña',
    'recién instalada: 74 verde (no ha corrido todavía) → con error: 74 rojo (dice el error), marcar dijo «Anthropic contestó 529 dos veces» | fue bien: 74 verde, error ninguno, última puesta | estado: activa true, última puesta, error ninguno | hace 40 h con cargos: 74 rojo (dice no corre desde) → apagada: verde | nunca corrió, instalada hace 40 h: 74 rojo (dice nunca) → instalada ahora: verde | cuadres rojos nuevos: ninguno',
    v_obt,
    v_obt = 'recién instalada: 74 verde (no ha corrido todavía) → con error: 74 rojo (dice el error), marcar dijo «Anthropic contestó 529 dos veces» | fue bien: 74 verde, error ninguno, última puesta | estado: activa true, última puesta, error ninguno | hace 40 h con cargos: 74 rojo (dice no corre desde) → apagada: verde | nunca corrió, instalada hace 40 h: 74 rojo (dice nunca) → instalada ahora: verde | cuadres rojos nuevos: ninguno');
end $$;

-- 38. (7c) EL MARCADOR HONESTO DEL MES (v_contador_estado): una propuesta de
--     la IA aprobada tal cual → cuenta acertada; una donde Edgar cambió la
--     cuenta («Según yo» 6400 por 6300) → cuenta cambiada; una con obra
--     propuesta aprobada con esa obra → obra acertada (y cuenta acertada);
--     una con obra propuesta aprobada con otra → obra cambiada (y cuenta
--     acertada: solo cambió la obra); una sin obra propuesta que Edgar
--     completó con la obra → obra elegida (y cuenta acertada: queda
--     «aprobada»); una por regla aprobada → cuenta acertada; lo que Edgar
--     clasifica sin propuesta delante no cuenta (fuente edgar). Deltas
--     contra el marcador de antes: en producción ya hay de este mes.
do $$
declare
  v_obt text; v_l uuid; v_r jsonb; v_e0 v_contador_estado; e v_contador_estado; v_m uuid;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_ob text := pg_temp.c8('obra2');
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_reglas('WAWA|SHELL|ZANCUDO');
    perform pg_temp.c8_sin_pistas();
    select * into v_e0 from v_contador_estado;
    v_l := pg_temp.c8_lote(8);
    -- 1. aprobada tal cual
    v_m := pg_temp.c8_cargo('c8-t38-1', v_dia, 61.20, 'C8 PRUEBA WAWA 5234 BELLEVIEW FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'combustible', 0.9);
    perform fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, null, false);
    -- 2. la cuenta cambiada
    v_m := pg_temp.c8_cargo('c8-t38-2', v_dia, 45.00, 'C8 PRUEBA SHELL OIL 57544 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'combustible', 0.9);
    perform fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6400"}]', 'fue hielo', false);
    -- 3. la obra acertada
    v_m := pg_temp.c8_cargo('c8-t38-3', v_dia, 87.43, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.85, 'motivo', 'por lo elegido'));
    perform fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, null, false);
    -- 4. la obra cambiada (la cuenta, la misma)
    v_m := pg_temp.c8_cargo('c8-t38-4', v_dia, 65.10, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material', 0.9, null, null,
                         jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.85, 'motivo', 'por lo elegido'));
    perform fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, v_ob, false);
    -- 5. la obra elegida (la IA no la propuso: pide obra, y Edgar la pone)
    v_m := pg_temp.c8_cargo('c8-t38-5', v_dia, 40.00, 'C8 PRUEBA ZANCUDO SUPPLY 6341 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "5100"}]', 'material', 0.9);
    perform fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, v_oa, false);
    -- 6. por regla, aprobada
    v_m := pg_temp.c8_cargo('c8-t38-6', v_dia, 19.99, 'C8 PRUEBA ZANCUDO GAS 5234 BELLEVIEW FL');
    perform fn_contador_regla_alta(pg_temp.c8('dueno')::uuid, 'Zancudo gas', '^C8 PRUEBA ZANCUDO GAS', '[{"cuenta": "6300"}]');
    perform fn_contador_reglas_aplicar(pg_temp.c8('dueno')::uuid);
    perform fn_contador_aprobar(pg_temp.c8_prop('c8-t38-6'), pg_temp.c8('dueno')::uuid, null, false);
    -- 7. Edgar sin propuesta delante: no cuenta
    v_m := pg_temp.c8_cargo('c8-t38-7', v_dia, 22.50, 'C8 PRUEBA ZANCUDO SUBS 77 OCALA FL');
    perform fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "6350"}]', null, false);
    select * into e from v_contador_estado;
    v_obt := format('cuenta: acertadas +%s, cambiadas +%s | obra: acertadas +%s, cambiadas +%s, elegidas +%s',
                    e.cuenta_acertadas_mes - v_e0.cuenta_acertadas_mes, e.cuenta_cambiadas_mes - v_e0.cuenta_cambiadas_mes,
                    e.obra_acertadas_mes - v_e0.obra_acertadas_mes, e.obra_cambiadas_mes - v_e0.obra_cambiadas_mes,
                    e.obra_elegidas_mes - v_e0.obra_elegidas_mes);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (38, 'el marcador del mes (7c): aprobada → cuenta acertada; con la cuenta cambiada → cambiada; con su obra → obra acertada; con otra obra → obra cambiada; sin obra propuesta y Edgar la pone → elegida; por regla aprobada cuenta; lo de Edgar sin propuesta no',
    'cuenta: acertadas +5, cambiadas +1 | obra: acertadas +1, cambiadas +1, elegidas +1',
    v_obt,
    v_obt = 'cuenta: acertadas +5, cambiadas +1 | obra: acertadas +1, cambiadas +1, elegidas +1');
end $$;

-- 39. (C-F3, 5-dic) EL CANDADO DEL PRESTAMISTA EN LA PUERTA DE c8. Antes de
--     tocar nada, fn_contador_clasificar (por donde pasan «Así es» y «Según
--     yo») pregunta a la Bandeja nueva: fn_bandeja_freno_c8(movimiento,
--     líneas), de c17, que se pega después. La llama por su nombre y solo si
--     existe. Aquí la función es DE MENTIRA (frena lo que lleva «ZZFRENO» y
--     dice la cuenta que recibió) y se deshace con la prueba: así vale con
--     c17 pegada y sin ella. Lo de verdad (quién es un prestamista y el
--     texto para Edgar) lo prueba c17-pruebas.sql, la 87.
--       a. sin la función (c8 sola): todo entra como siempre;
--       b. con ella, «Así es» en lo que frena: MX008 con SU texto y las
--          líneas ya validadas; el movimiento sigue pendiente y sin asiento,
--          la propuesta sigue pendiente y no se aprende ninguna regla;
--       c. «Según yo» con su motivo escrito: tampoco (por esta puerta un
--          motivo no levanta ese freno: se escribe antes de leerlo);
--       d. lo que la función no frena entra como siempre, y aprende su regla.
do $$
declare
  v_obt text; v_m uuid; v_m2 uuid; v_m3 uuid; v_l uuid; v_r jsonb; v_p uuid; v_a text; v_b text; v_c text; v_d text;
  c_esp constant text := 'sin la función: aprobada | «Así es»: MX008 «c8-pruebas: freno de prueba (6300)», pendiente y sin asiento, propuesta pendiente, 0 reglas | '
                         '«Según yo» con su motivo: MX008 «c8-pruebas: freno de prueba (3200)», pendiente y sin asiento, propuesta pendiente, 0 reglas | '
                         'lo que no frena: aprobada, con su regla';
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_reglas('ZZFRENO|ZZLIBRE|ZZSOLA');
    -- a. sin la función (si c17 está pegada, se quita dentro de la prueba: se deshace)
    drop function if exists public.fn_bandeja_freno_c8(uuid, jsonb);
    v_m3 := pg_temp.c8_cargo('c8-t39-0', pg_temp.c8('d')::date, 12.39, 'C8 PRUEBA ZZSOLA ZZFRENO 7 OCALA FL');
    v_l := pg_temp.c8_lote(3);
    v_r := pg_temp.c8_ia(v_m3, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 39, sin la función', 0.9);
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, null, false);
    v_a := 'sin la función: ' || coalesce(v_r->>'estado', 'nulo');
    -- la función de mentira: frena lo que lleva «ZZFRENO» y dice la primera cuenta que recibió
    create function public.fn_bandeja_freno_c8(p_movimiento uuid, p_lineas jsonb) returns text
    language sql stable set search_path = public, pg_temp as $f$
      select 'c8-pruebas: freno de prueba (' || coalesce(p_lineas->0->>'cuenta', 'sin líneas') || ')'
        from movimientos_banco m where m.id = p_movimiento and m.desc_norm ~ 'ZZFRENO'
    $f$;
    v_m := pg_temp.c8_cargo('c8-t39-1', pg_temp.c8('d')::date, 412.39, 'C8 PRUEBA ZZFRENO 31 OCALA FL');
    v_m2 := pg_temp.c8_cargo('c8-t39-2', pg_temp.c8('d')::date, 21.39, 'C8 PRUEBA ZZLIBRE 12 OCALA FL');
    v_r := pg_temp.c8_ia(v_m, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 39, lo que frena', 0.95);
    v_p := (v_r->>'propuesta')::uuid;
    -- b. «Así es»
    begin
      perform fn_contador_aprobar(v_p, pg_temp.c8('dueno')::uuid, null, true);
      v_b := 'ENTRÓ';
    exception when others then v_b := format('%s «%s»', sqlstate, sqlerrm);
    end;
    v_b := format('«Así es»: %s, %s, propuesta %s, %s reglas', v_b,
                  (select case when m.estado = 'pendiente' and m.asiento_id is null then 'pendiente y sin asiento' else m.estado || ' CON ASIENTO' end
                     from movimientos_banco m where m.id = v_m),
                  (select q.estado from contador_propuestas q where q.id = v_p),
                  (select count(*) from contador_reglas r where r.patron ~ 'ZZFRENO'));
    -- c. «Según yo», con su motivo escrito
    begin
      perform fn_contador_clasificar(v_m, pg_temp.c8('dueno')::uuid, '[{"cuenta": "3200"}]', 'c8-pruebas: es mío, de verdad', true, null);
      v_c := 'ENTRÓ';
    exception when others then v_c := format('%s «%s»', sqlstate, sqlerrm);
    end;
    v_c := format('«Según yo» con su motivo: %s, %s, propuesta %s, %s reglas', v_c,
                  (select case when m.estado = 'pendiente' and m.asiento_id is null then 'pendiente y sin asiento' else m.estado || ' CON ASIENTO' end
                     from movimientos_banco m where m.id = v_m),
                  (select q.estado from contador_propuestas q where q.id = v_p),
                  (select count(*) from contador_reglas r where r.patron ~ 'ZZFRENO'));
    -- d. lo que la función no frena
    v_r := pg_temp.c8_ia(v_m2, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 39, lo que no frena', 0.95);
    v_r := fn_contador_aprobar((v_r->>'propuesta')::uuid, pg_temp.c8('dueno')::uuid, null, true);
    v_d := format('lo que no frena: %s, %s', v_r->>'estado',
                  case when exists (select 1 from contador_reglas r where r.patron ~ 'ZZLIBRE') and (select m.asiento_id is not null from movimientos_banco m where m.id = v_m2)
                       then 'con su regla' else 'SIN su regla o sin asiento' end);
    v_obt := format('%s | %s | %s | %s', v_a, v_b, v_c, v_d);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (39, '(C-F3) el candado del prestamista en la puerta de c8: fn_contador_clasificar pregunta a la Bandeja nueva (fn_bandeja_freno_c8, aquí de mentira) antes de tocar nada: sin ella todo entra como siempre; lo que frena no entra por «Así es» ni por «Según yo» con su motivo (MX008 con su texto, el movimiento y la propuesta siguen pendientes, ninguna regla aprendida); lo que no frena entra igual',
    c_esp, v_obt, v_obt = c_esp);
end $$;


-- 40. (C-F63, 2-ene-2027) LAS PROPUESTAS QUE YA NO HACEN FALTA SE CIERRAN
--     SOLAS. Un cargo con su propuesta esperando se resuelve por otro camino
--     y la propuesta se quedaba «pendiente» para siempre (y el cuadre 64 la
--     contaba el día que su obra se terminaba, sin tarjeta donde resolverla).
--     Desde hoy la rutina (fn_contador_programado), lo primero que hace, la
--     deja «caducada» con su nota en llano. Cargos inventados «C8 PRUEBA
--     ZANCUDO …», por las puertas de verdad de c6 en nombre del dueño:
--       a. LA RUTINA MAL CONFIGURADA (encendida, con un cargo esperando a la
--          IA y sin funcion_url): MX009 como siempre, y NADA a medias: el
--          error deshace también el cierre;
--       b. APAGADA (rutina_activa = false): no llama a nadie y cierra:
--          · el cargo que casó con su gasto ya en el libro (la puerta con la
--            que la Bandeja cruza un cargo con su gasto: fn_banco_casar_con);
--          · el que el dueño contestó a mano en Banco (fn_banco_clasificar);
--          · el que quedó ignorado (fn_banco_ignorar): su nota lo dice así, y
--            conserva detrás la nota que ya traía;
--          · EL CASO HERMANO: la aprobada cuyo registro se deshizo después
--            («des-casar») y cuyo cargo quedó ignorado, o se contestó a mano;
--       c. LO QUE NO TOCA: la del cargo que sigue esperando; la aprobada con
--          su asiento vivo; la que Edgar rechazó (de un cargo ya ignorado); y
--          la aprobada cuyo registro se deshizo y cuyo cargo VUELVE A ESPERAR
--          (esa la resuelve su tarjeta: al contestarla por la puerta de c8,
--          se cierra sola, como siempre);
--       d. no firma por Edgar (ni aprobado_por, ni motivo_edgar, ni asiento:
--          como estaban), no cuenta como un rechazo, y la segunda pasada no
--          cambia nada;
--       e. EL CUADRE 64, con la obra propuesta ya terminada: mientras los dos
--          cargos esperan cuenta las dos; ignorado uno, solo la del que
--          espera (antes de que la rutina pase y después); y el 60 deja de
--          contar a las dos hermanas (queda la del cargo que volvió a esperar);
--       f. CON EL CONTADOR APAGADO y la rutina encendida, también cierra;
--       g. si el cargo ignorado VUELVE a la Bandeja, la propuesta sigue
--          caducada con su nota y el cargo vuelve a ser candidato para la IA;
--       h. NADA MÁS CAMBIA: ninguna otra propuesta, ningún movimiento, ningún
--          asiento, ni las reglas, ni las ráfagas, ni la configuración.
--     Dos sesiones a la vez (un rechazo a medias y la rutina; el
--     interbloqueo que tenía el UPDATE directo) no caben en una sola sesión:
--     pruebas/conta/c8-concurrencia.sh.
create or replace function pg_temp.c8_banco(p_sql text) returns text language plpgsql as $$
declare
  v_claims text := current_setting('request.jwt.claims', true);
  v_sub    text := current_setting('request.jwt.claim.sub', true);
  v        text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', pg_temp.c8('dueno'), 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', pg_temp.c8('dueno'), true);
  execute p_sql into v;
  perform set_config('request.jwt.claims', coalesce(v_claims, ''), true);
  perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  return v;
end $$;
-- cómo quedó la última propuesta de un cargo de la 40: su estado y su nota (con la fecha de hoy tapada)
create or replace function pg_temp.c8_t40(p_id text) returns text language sql as $$
  select q.estado || coalesce(' «' || replace(q.nota, pg_temp.c8('hoy'), 'HOY') || '»', '') from pg_temp.c8_ultima(p_id) q
$$;
do $$
declare
  v_obt text; v_l uuid; v_r jsonb; v_x text; v_as uuid; v_est text; v_ll boolean; v_antes bigint := 0; v_desp bigint := 0; v_id bigint;
  v_a text; v_b text; v_c text; v_d text; v_e text; v_f text; v_g text; v_h text;
  v_mG uuid; v_mH uuid; v_mI uuid; v_mW uuid; v_mS1 uuid; v_mS2 uuid; v_mV uuid; v_mL uuid; v_mR uuid; v_mC uuid;
  v_pV uuid; v_pS1 uuid; v_pS2 uuid;
  v_mias uuid[]; v_otras uuid[]; v_f0 text; v_f1 text; v_f2 text; v_m0 text; v_m1 text; v_firma0 text; v_firma1 text;
  v_640 bigint; v_641 bigint; v_642 bigint; v_643 bigint; v_600 bigint; v_601 bigint; v_602 bigint; v_603 bigint; v_rech0 bigint;
  v_dia date := pg_temp.c8('d')::date; v_oa text := pg_temp.c8('obra'); v_du uuid := pg_temp.c8('dueno')::uuid;
  c_reg constant text := 'este cargo ya quedó registrado por otro camino; la propuesta ya no hace falta';
  c_ign constant text := 'este cargo quedó como ignorado en Banco (no se registra); la propuesta ya no hace falta';
  c_des constant text := 'lo que se registró con esta propuesta se deshizo después, y ';
  c_esp constant text :=
       'mal configurada: MX009 (dice funcion_url), cerradas 0 | '
    || 'apagada: nada, sin llamar a nadie | '
    || 'casado con su gasto: caducada «HOY: ' || c_reg || '» | '
    || 'contestado a mano: caducada «HOY: ' || c_reg || '» | '
    || 'ignorado: caducada «HOY: ' || c_ign || ' (su nota de antes: c8-pruebas: una nota de antes)» | '
    || 'aprobada, deshecha e ignorado: caducada «HOY: ' || c_des || c_ign || '» | '
    || 'aprobada, deshecha y contestado a mano: caducada «HOY: ' || c_des || c_reg || '» | '
    || 'no toca: la que espera pendiente, la aprobada viva aprobada, la rechazada rechazada, la deshecha que vuelve a esperar aprobada | '
    || 'sin firmar por Edgar: sí; rechazadas +0; segunda pasada: nada cambia | '
    || 'el 64 con la obra terminada: +2 esperando los dos, +1 ignorado uno, +1 después de la pasada; el 60: +3 antes, +1 después, +0 al contestar su tarjeta (caducada) | '
    || 'con el contador apagado: nada, caducada «HOY: ' || c_ign || '» | '
    || 'el cargo vuelve a la Bandeja: pendiente, propuesta caducada, candidato otra vez | '
    || 'nada más cambió: las demás propuestas igual, los movimientos igual, asientos +0, reglas +0, ráfagas +0';
begin
  begin
    perform pg_temp.c8_montar();
    perform pg_temp.c8_al_dia();
    perform pg_temp.c8_solo_mis_reglas();
    perform pg_temp.c8_sin_pistas();
    -- (lo REAL que la rutina cerraría —en producción puede haberlo: propuestas de cargos que ya no esperan— se cierra antes de
    -- empezar, aquí dentro, con la rutina apagada: así todo lo que se mide después es de esta prueba. Se deshace con ella)
    update contador_config set rutina_activa = false where id = 1;
    perform fn_contador_programado();
    -- (el 64 y el 60 de antes, con la obra A terminada: lo real que ya contaran no es de esta prueba)
    select p.estado into v_est from proyectos p where p.id = v_oa;
    update proyectos set estado = 'completado' where id = v_oa;
    select c.filas into v_640 from v_contador_control c where c.orden = 64;
    update proyectos set estado = v_est where id = v_oa;
    select c.filas into v_600 from v_contador_control c where c.orden = 60;
    -- LA ESCENA: diez cargos; nueve con su propuesta de la IA, uno sin ella (el que espera a la IA)
    v_mG  := pg_temp.c8_cargo('c8-t40-g',  v_dia, 40.11, 'C8 PRUEBA ZANCUDO GASTO 4011 OCALA FL');
    v_mH  := pg_temp.c8_cargo('c8-t40-h',  v_dia, 40.12, 'C8 PRUEBA ZANCUDO MANO 4012 OCALA FL');
    v_mI  := pg_temp.c8_cargo('c8-t40-i',  v_dia, 40.13, 'C8 PRUEBA ZANCUDO IGNORA 4013 OCALA FL');
    v_mW  := pg_temp.c8_cargo('c8-t40-w',  v_dia, 40.14, 'C8 PRUEBA ZANCUDO ESPERA 4014 OCALA FL');
    v_mS1 := pg_temp.c8_cargo('c8-t40-s1', v_dia, 40.15, 'C8 PRUEBA ZANCUDO HERMANA 4015 OCALA FL');
    v_mS2 := pg_temp.c8_cargo('c8-t40-s2', v_dia, 40.16, 'C8 PRUEBA ZANCUDO HERMANA 4016 OCALA FL');
    v_mV  := pg_temp.c8_cargo('c8-t40-v',  v_dia, 40.17, 'C8 PRUEBA ZANCUDO VUELVE 4017 OCALA FL');
    v_mL  := pg_temp.c8_cargo('c8-t40-l',  v_dia, 40.18, 'C8 PRUEBA ZANCUDO VIVA 4018 OCALA FL');
    v_mR  := pg_temp.c8_cargo('c8-t40-r',  v_dia, 40.19, 'C8 PRUEBA ZANCUDO RECHAZA 4019 OCALA FL');
    v_mC  := pg_temp.c8_cargo('c8-t40-c',  v_dia, 40.22, 'C8 PRUEBA ZANCUDO CANDIDATO 4022 OCALA FL');
    v_l := pg_temp.c8_lote(9);
    perform pg_temp.c8_ia(v_mG, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 40', 0.9);
    perform pg_temp.c8_ia(v_mH, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 40', 0.9);
    perform pg_temp.c8_ia(v_mI, v_l, '[{"cuenta": "5100"}]', 'c8-pruebas: la 40', 0.9, null, null,
                          jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    perform pg_temp.c8_ia(v_mW, v_l, '[{"cuenta": "5100"}]', 'c8-pruebas: la 40', 0.9, null, null,
                          jsonb_build_object('proyecto_id', v_oa, 'confianza', 0.8, 'motivo', 'por las horas'));
    v_pS1 := (pg_temp.c8_ia(v_mS1, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 40', 0.9)->>'propuesta')::uuid;
    v_pS2 := (pg_temp.c8_ia(v_mS2, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 40', 0.9)->>'propuesta')::uuid;
    v_pV  := (pg_temp.c8_ia(v_mV,  v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 40', 0.9)->>'propuesta')::uuid;
    perform pg_temp.c8_ia(v_mL, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 40', 0.9);
    perform pg_temp.c8_ia(v_mR, v_l, '[{"cuenta": "6300"}]', 'c8-pruebas: la 40', 0.9);
    -- (la nota que ya traía una: la que deja la base cuando la obra que la IA propuso no valía)
    update contador_propuestas set nota = 'c8-pruebas: una nota de antes' where id = pg_temp.c8_prop('c8-t40-i');
    -- el 64 con la obra A terminada, los dos cargos (el I y el W) esperando
    update proyectos set estado = 'completado' where id = v_oa;
    select c.filas into v_641 from v_contador_control c where c.orden = 64;
    -- LO QUE PASA DESPUÉS, POR OTRO CAMINO (c6, en nombre del dueño)
    --  · G: su gasto entra al libro por su lado y el cargo se cruza con él
    v_as := (pg_temp.c8_banco(format($q$ select fn_postear(%L::jsonb)->>'id' $q$,
              jsonb_build_object('fecha', v_dia::text, 'descripcion', 'C8 PRUEBA: el gasto del cargo G, por su lado',
                                 'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6300', 'monto', '40.11'),
                                                             jsonb_build_object('cuenta', pg_temp.c8('banco'), 'monto', '-40.11'))))))::uuid;
    if (select m.estado from movimientos_banco m where m.id = v_mG) = 'pendiente' then
      perform pg_temp.c8_banco(format('select fn_banco_casar_con(%L, %L::jsonb, %L)::text', v_mG, jsonb_build_object('asiento', v_as), 'c8-pruebas: es su gasto'));
    end if;
    --  · H: el dueño lo contesta a mano en Banco
    perform pg_temp.c8_banco(format('select fn_banco_clasificar(%L, %L::jsonb, %L)::text', v_mH, '[{"cuenta": "6300"}]', 'c8-pruebas: a mano'));
    --  · I: queda ignorado
    perform pg_temp.c8_banco(format('select fn_banco_ignorar(%L, %L)::text', v_mI, 'c8-pruebas: no es de la empresa'));
    --  · S1, S2 y V: aprobadas («Así es»), y su registro se deshace en Banco; S1 queda ignorado, S2 se contesta a mano, V vuelve a esperar
    perform fn_contador_aprobar(v_pS1, v_du, null, false);
    perform fn_contador_aprobar(v_pS2, v_du, null, false);
    perform fn_contador_aprobar(v_pV,  v_du, null, false);
    perform pg_temp.c8_descasar(v_mS1, 'c8-pruebas: estaba mal');
    perform pg_temp.c8_descasar(v_mS2, 'c8-pruebas: estaba mal');
    perform pg_temp.c8_descasar(v_mV,  'c8-pruebas: estaba mal');
    perform pg_temp.c8_banco(format('select fn_banco_ignorar(%L, %L)::text', v_mS1, 'c8-pruebas: no es de la empresa'));
    perform pg_temp.c8_banco(format('select fn_banco_clasificar(%L, %L::jsonb, %L)::text', v_mS2, '[{"cuenta": "6300"}]', 'c8-pruebas: a mano, otra vez'));
    --  · L: aprobada, y así se queda (su asiento vivo)
    perform fn_contador_aprobar(pg_temp.c8_prop('c8-t40-l'), v_du, null, false);
    --  · R: Edgar la rechaza, y después el cargo queda ignorado
    perform fn_contador_rechazar(pg_temp.c8_prop('c8-t40-r'), v_du, 'c8-pruebas: no es eso');
    perform pg_temp.c8_banco(format('select fn_banco_ignorar(%L, %L)::text', v_mR, 'c8-pruebas: no es de la empresa'));
    -- (cómo quedó la escena: si un cargo no quedó como se pensaba, la prueba lo dice aquí y no más abajo)
    select string_agg(x.k || ' ' || x.e, ', ' order by x.o) into v_x
      from (select t.o, t.k, (select m.estado from movimientos_banco m where m.id = t.m) as e
              from unnest(array['G','H','I','W','S1','S2','V','L','R','C'], array[v_mG, v_mH, v_mI, v_mW, v_mS1, v_mS2, v_mV, v_mL, v_mR, v_mC])
                   with ordinality as t(k, m, o)) x;
    if v_x <> 'G casado, H casado, I ignorado, W pendiente, S1 ignorado, S2 casado, V pendiente, L casado, R ignorado, C pendiente' then
      raise exception 'c8-pruebas: la escena de la 40 no quedó como se pensaba: %', v_x;
    end if;
    -- el 64 con el cargo I ya ignorado (la rutina todavía no pasó) y el 60 con las tres deshechas
    select c.filas into v_642 from v_contador_control c where c.orden = 64;
    select c.filas into v_601 from v_contador_control c where c.orden = 60;
    select e.rechazadas_total into v_rech0 from v_contador_estado e;
    -- las fotos de antes: mis propuestas, y TODAS LAS DEMÁS (ninguna tiene por qué cambiar: lo real que la rutina cerraría ya
    -- se cerró arriba)
    v_mias := array(select p.id from contador_propuestas p join movimientos_banco m on m.id = p.movimiento_id where m.id_externo like 'c8-t40-%');
    v_otras := array(select p.id from contador_propuestas p where not (p.id = any (v_mias)));
    select md5(coalesce(string_agg(md5(p::text), '' order by p.id), '')) into v_f0 from contador_propuestas p where p.id = any (v_otras);
    select md5(coalesce(string_agg(md5(m::text), '' order by m.id), '')) || format(' · %s asientos · %s líneas · %s reglas (%s) · %s ráfagas (%s)',
             (select count(*) from asientos), (select count(*) from asiento_lineas),
             (select count(*) from contador_reglas), (select md5(coalesce(string_agg(md5(r::text), '' order by r.id), '')) from contador_reglas r),
             (select count(*) from contador_lotes), (select md5(coalesce(string_agg(md5(t::text), '' order by t.id), '')) from contador_lotes t))
      into v_m0 from movimientos_banco m;
    select md5(coalesce(string_agg(concat_ws('|', p.id, p.aprobado_por, p.aprobado_el, p.motivo_edgar, p.asiento_id, p.lineas_finales, p.propuesta, p.fuente,
                                             p.creado_el), ';' order by p.id), '')) into v_firma0
      from contador_propuestas p where p.id = any (v_mias);
    v_ll := to_regclass('net._llamadas') is not null;
    -- a. LA RUTINA MAL CONFIGURADA: encendida, con el cargo C esperando a la IA y sin funcion_url
    update contador_config set rutina_activa = true, funcion_url = null where id = 1;
    begin
      perform fn_contador_programado();
      v_a := 'mal configurada: ENTRÓ';
    exception when others then
      v_a := format('mal configurada: %s%s', sqlstate, case when sqlerrm ~ 'funcion_url' then ' (dice funcion_url)' else ' ' || sqlerrm end);
    end;
    v_a := v_a || format(', cerradas %s', (select count(*) from contador_propuestas p where p.id = any (v_mias) and p.estado = 'caducada'));
    -- b. APAGADA: no llama a nadie, y cierra
    update contador_config set rutina_activa = false where id = 1;
    if v_ll then execute 'select count(*) from net._llamadas' into v_antes; end if;
    v_id := fn_contador_programado();
    if v_ll then execute 'select count(*) from net._llamadas' into v_desp; end if;
    v_b := format('apagada: %s, %s', coalesce(v_id::text, 'nada'), case when v_desp = v_antes then 'sin llamar a nadie' else 'LLAMÓ' end);
    v_b := v_b || format(' | casado con su gasto: %s | contestado a mano: %s | ignorado: %s | aprobada, deshecha e ignorado: %s | aprobada, deshecha y contestado a mano: %s',
                         pg_temp.c8_t40('c8-t40-g'), pg_temp.c8_t40('c8-t40-h'), pg_temp.c8_t40('c8-t40-i'),
                         (select q.estado || ' «' || replace(q.nota, pg_temp.c8('hoy'), 'HOY') || '»' from contador_propuestas q where q.id = v_pS1),
                         (select q.estado || ' «' || replace(q.nota, pg_temp.c8('hoy'), 'HOY') || '»' from contador_propuestas q where q.id = v_pS2));
    -- c. LO QUE NO TOCA
    v_c := format('no toca: la que espera %s, la aprobada viva %s, la rechazada %s, la deshecha que vuelve a esperar %s',
                  pg_temp.c8_t40('c8-t40-w'), pg_temp.c8_t40('c8-t40-l'),
                  (select q.estado from pg_temp.c8_ultima('c8-t40-r') q), (select q.estado from contador_propuestas q where q.id = v_pV));
    -- d. sin firmar por Edgar, sin contar como rechazo, y la segunda pasada no cambia nada
    select md5(coalesce(string_agg(concat_ws('|', p.id, p.aprobado_por, p.aprobado_el, p.motivo_edgar, p.asiento_id, p.lineas_finales, p.propuesta, p.fuente,
                                             p.creado_el), ';' order by p.id), '')) into v_firma1
      from contador_propuestas p where p.id = any (v_mias);
    select md5(coalesce(string_agg(md5(p::text), '' order by p.id), '')) into v_f1 from contador_propuestas p;
    perform fn_contador_programado();
    select md5(coalesce(string_agg(md5(p::text), '' order by p.id), '')) into v_f2 from contador_propuestas p;
    v_d := format('sin firmar por Edgar: %s; rechazadas +%s; segunda pasada: %s', case when v_firma1 = v_firma0 then 'sí' else 'NO' end,
                  (select e.rechazadas_total from v_contador_estado e) - v_rech0, case when v_f2 = v_f1 then 'nada cambia' else 'CAMBIA' end);
    -- h. (se mira ya, antes de tocar nada más) NADA MÁS CAMBIÓ con las dos pasadas
    select md5(coalesce(string_agg(md5(p::text), '' order by p.id), '')) into v_f1 from contador_propuestas p where p.id = any (v_otras);
    select md5(coalesce(string_agg(md5(m::text), '' order by m.id), '')) || format(' · %s asientos · %s líneas · %s reglas (%s) · %s ráfagas (%s)',
             (select count(*) from asientos), (select count(*) from asiento_lineas),
             (select count(*) from contador_reglas), (select md5(coalesce(string_agg(md5(r::text), '' order by r.id), '')) from contador_reglas r),
             (select count(*) from contador_lotes), (select md5(coalesce(string_agg(md5(t::text), '' order by t.id), '')) from contador_lotes t))
      into v_m1 from movimientos_banco m;
    v_h := case when v_f1 = v_f0 and v_m1 = v_m0 then 'nada más cambió: las demás propuestas igual, los movimientos igual, asientos +0, reglas +0, ráfagas +0'
                else format('ALGO MÁS CAMBIÓ: las demás propuestas %s; lo demás antes «%s» y después «%s»', case when v_f1 = v_f0 then 'igual' else 'DISTINTAS' end, v_m0, v_m1) end;
    -- e. EL 64 Y EL 60, después de la pasada; y la deshecha que volvió a esperar se resuelve en su tarjeta (la puerta de c8)
    select c.filas into v_643 from v_contador_control c where c.orden = 64;
    select c.filas into v_602 from v_contador_control c where c.orden = 60;
    update proyectos set estado = v_est where id = v_oa;
    perform fn_contador_clasificar(v_mV, v_du, '[{"cuenta": "6300"}]', 'c8-pruebas: ahora sí', false, null);
    select c.filas into v_603 from v_contador_control c where c.orden = 60;
    v_e := format('el 64 con la obra terminada: +%s esperando los dos, +%s ignorado uno, +%s después de la pasada; el 60: +%s antes, +%s después, +%s al contestar su tarjeta (%s)',
                  v_641 - v_640, v_642 - v_640, v_643 - v_640, v_601 - v_600, v_602 - v_600, v_603 - v_600,
                  (select q.estado from contador_propuestas q where q.id = v_pV));
    -- f. CON EL CONTADOR APAGADO y la rutina encendida (y sin funcion_url: no llega a pedirla): también cierra. El cargo W, que
    --    esperaba con su propuesta, ahora queda ignorado
    perform pg_temp.c8_banco(format('select fn_banco_ignorar(%L, %L)::text', v_mW, 'c8-pruebas: no es de la empresa'));
    update contador_config set rutina_activa = true, activa = false where id = 1;
    v_f := format('con el contador apagado: %s, %s', coalesce(fn_contador_programado()::text, 'nada'), pg_temp.c8_t40('c8-t40-w'));
    update contador_config set activa = true, rutina_activa = false where id = 1;
    -- g. EL CARGO IGNORADO VUELVE A LA BANDEJA: la propuesta sigue caducada y el cargo es candidato otra vez
    perform pg_temp.c8_descasar(v_mI, 'c8-pruebas: sí era de la empresa');
    v_g := format('el cargo vuelve a la Bandeja: %s, propuesta %s, %s', (select m.estado from movimientos_banco m where m.id = v_mI),
                  (select q.estado from pg_temp.c8_ultima('c8-t40-i') q),
                  case when exists (select 1 from fn_contador_candidatos() c where c.movimiento_id = v_mI) then 'candidato otra vez' else 'NO es candidato' end);
    v_obt := format('%s | %s | %s | %s | %s | %s | %s | %s', v_a, v_b, v_c, v_d, v_e, v_f, v_g, v_h);
    raise exception using errcode = 'MXT00';
  exception
    when sqlstate 'MXT00' then null;
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (40, '(C-F63) las propuestas que ya no hacen falta se cierran solas: la rutina deja caducada, con su nota en llano, la de un cargo que ya no espera (casado con su gasto, contestado a mano, ignorado; y la aprobada cuyo registro se deshizo), también apagada o con el contador apagado; no toca la del que sigue esperando, ni la aprobada viva, ni la rechazada; mal configurada (MX009) no deja nada a medias; el 64 deja de contarla; nada más cambia',
    c_esp, v_obt, v_obt = c_esp);
end $$;


-- =====================================================================
-- El final
-- =====================================================================

-- 24. Nada queda: las tablas de c8, el gasto, el banco, los asientos, las
--     cuentas, los perfiles y los ajustes, igual que al empezar
do $$
declare
  v_obt text;
begin
  v_obt := case when pg_temp.c8_conteos() = pg_temp.c8('conteos') then 'igual que al empezar'
                else 'antes: ' || pg_temp.c8('conteos') || ' · ahora: ' || pg_temp.c8_conteos() end;
  insert into _pruebas values (24, 'nada queda al deshacer', 'igual que al empezar', v_obt, v_obt = 'igual que al empezar');
end $$;

-- 25. Con c8 puesto, c2 (la cadena y «permisos»), c3 (los puentes), c6 (el
--     banco, con «protecciones del banco») y c4 (los estados: salvo lo que
--     ya estaba en rojo antes de las pruebas, que se dice) siguen en verde;
--     el control de c8 sin cuadres en rojo; nada de c8 en la API ni
--     SECURITY DEFINER
do $$
declare
  v_obt text; v_c2 text; v_c3 text; v_c6 text; v_c4 text; v_c8 text; v_api text;
begin
  begin
    select coalesce(string_agg(control, ', ' order by control), 'verde') into v_c2 from fn_verificar_cadena() where not ok;
    select coalesce(string_agg(control, ', ' order by control), 'verde') into v_c3 from fn_puentes_verificar() where not ok;
    select coalesce(string_agg(vista, ', ' order by vista), 'verde') into v_c6 from fn_banco_control('hoy') where not ok;
    select coalesce(string_agg(vista, ', ' order by vista), 'verde') into v_c4 from fn_estados_control('hoy')
     where not ok and not (vista = any (string_to_array(pg_temp.c8('rojos_c4'), ', ')));
    v_c8 := pg_temp.c8_rojos('cuadre');
    select coalesce(string_agg(p.proname, ', '), 'ninguna') into v_api
      from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_contador\_%'
       and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')
            or has_function_privilege('service_role', p.oid, 'execute'));
    v_obt := format('c2 %s | c3 %s | c6 %s | c4 %s | c8 cuadres en rojo: %s | c8 en la API o definer: %s', v_c2, v_c3, v_c6, v_c4, v_c8, v_api);
  exception
    when others then v_obt := 'error ' || sqlstate || ': ' || sqlerrm;
  end;
  insert into _pruebas values (25, 'el cierre: c2, c3, c6 y c4 en verde con c8 puesto; el control de c8 sin cuadres en rojo; nada en la API',
    'c2 verde | c3 verde | c6 verde | c4 verde | c8 cuadres en rojo: ninguno | c8 en la API o definer: ninguna',
    v_obt || case when pg_temp.c8('rojos_c4') <> '' then ' (ya en rojo antes, en c4: ' || pg_temp.c8('rojos_c4') || ')' else '' end,
    v_obt = 'c2 verde | c3 verde | c6 verde | c4 verde | c8 cuadres en rojo: ninguno | c8 en la API o definer: ninguna');
end $$;


-- Lo que se puso para la sesión, como estaba
reset c4.control_tope;

-- =====================================================================
-- EL RESULTADO TAMBIÉN QUEDA EN UNA TABLA DE VERDAD (como c2, c3, c4, c6 y
-- p1): si el SQL Editor deja de esperar, la corrida sigue en el servidor
-- hasta el final y se lee después con
--   select * from pruebas.c8_resultado order by n;
-- Fuera de la API: PostgREST no expone el esquema pruebas, y ni anon, ni
-- authenticated ni service_role pueden usarlo. Guarda solo la última
-- corrida, con su hora. No es parte del libro y se borra, cuando ya no haga
-- falta, con «drop schema pruebas cascade».
-- =====================================================================
create schema if not exists pruebas;
revoke all on schema pruebas from public, anon, authenticated, service_role;
create unlogged table if not exists pruebas.c8_resultado
  (n int, prueba text, esperado text, obtenido text, ok boolean, corrida timestamptz not null default now());
revoke all on pruebas.c8_resultado from public, anon, authenticated, service_role;
truncate pruebas.c8_resultado;
insert into pruebas.c8_resultado (n, prueba, esperado, obtenido, ok)
select n, prueba, esperado, obtenido, ok from _pruebas;

select * from _pruebas order by n;
