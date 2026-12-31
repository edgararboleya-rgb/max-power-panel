-- =====================================================================
-- funciona.sql — SOLO BANCO LOCAL. ¿La copia restaurada se deja USAR y
-- siguen puestos los candados? Lo corre ensayo.sh sobre una copia de la
-- restaurada (escribe: postea un asiento), conectado como el usuario del
-- SQL Editor. Cada prueba empieza con una línea «== nombre»; ensayo.sh lee
-- lo que sale debajo (el resultado o el error) y lo compara con lo esperado.
-- Las pruebas que DEBEN ser rechazadas terminan con un error: es lo bueno.
-- =====================================================================
\set ON_ERROR_STOP off
\pset format unaligned
\pset tuples_only on
\set dueno  '{"sub":"00000000-0000-4000-a000-000000000001","role":"authenticated","aal":"aal2"}'
\set equipo '{"sub":"00000000-0000-4000-a000-000000000002","role":"authenticated","aal":"aal2"}'
-- un asiento de octubre (mes cerrado) y uno de diciembre (mes abierto), fijos para todas las pruebas
select id as a_oct from asientos where periodo = '2026-10' order by cadena_pos limit 1 \gset
select id as a_dic from asientos where periodo = '2026-12' order by cadena_pos limit 1 \gset
select count(*) as n_antes, max(cadena_pos) as pos_antes from asientos \gset

\echo == el dueño entra y ve su libro
begin;
select set_config('request.jwt.claims', :'dueno', true) is not null as x \gset
set local role authenticated;
select 'es_dueno=' || es_dueno() || ' asientos=' || (select count(*) from asientos) || ' lineas=' || (select count(*) from asiento_lineas);
rollback;

\echo == el dueño postea un asiento nuevo por la puerta normal
begin;
select set_config('request.jwt.claims', :'dueno', true) is not null as x \gset
set local role authenticated;
select 'numero=' || (fn_postear(jsonb_build_object('fecha', '2026-12-15', 'descripcion', 'ZZ asiento nuevo en la copia restaurada',
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6500', 'monto', '12.34'),
                                     jsonb_build_object('cuenta', '1010', 'monto', '-12.34'))))->>'numero');
commit;

\echo == el asiento nuevo sigue la numeración y la cadena
select 'asientos=' || count(*) - :n_antes || ' de más; posición ' || max(cadena_pos) - :pos_antes || ' después de la última; enlaza='
    || (select n.hash_anterior = v.hash from asientos n, asientos v where n.cadena_pos = :pos_antes + 1 and v.cadena_pos = :pos_antes)
  from asientos;

\echo == el dueño clasifica el cargo del banco que estaba pendiente
begin;
select set_config('request.jwt.claims', :'dueno', true) is not null as x \gset
set local role authenticated;
select id as mov from movimientos_banco where estado = 'pendiente' order by fecha, id limit 1 \gset
select fn_banco_clasificar(:'mov'::uuid, '[{"cuenta": "6130"}]'::jsonb, 'cp5: cargo sin ticket') is not null as x \gset
select 'movimiento=' || estado || ' con_asiento=' || (asiento_id is not null) from movimientos_banco where id = :'mov'::uuid;
commit;

\echo == una numeración automática (identidad) no repite número
begin;
insert into hitos (proyecto_id, titulo, monto, estado, orden, es_deposito)
values ('cp5-obra-a', 'ZZ Milestone de la copia', 1.00, 'pendiente', 9, false)
returning 'hito nuevo con id ' || case when id > 0 then 'positivo y libre' else 'raro' end;
rollback;

\echo == la revisión del cierre de diciembre corre
begin;
select set_config('request.jwt.claims', :'dueno', true) is not null as x \gset
set local role authenticated;
select 'controles=' || count(*) from fn_cierre_revisar('2026-12');
rollback;

\echo == CANDADO el dueño no puede cambiar un asiento posteado
begin;
select set_config('request.jwt.claims', :'dueno', true) is not null as x \gset
set local role authenticated;
update asientos set descripcion = 'cambiado' where id = :'a_dic'::uuid returning 'SE DEJÓ CAMBIAR';
rollback;

\echo == CANDADO el SQL Editor no puede cambiar un asiento posteado
update asientos set descripcion = 'cambiado por el editor' where id = :'a_dic'::uuid returning 'SE DEJÓ CAMBIAR';

\echo == CANDADO el SQL Editor no puede cambiar un centavo de una línea
update asiento_lineas set monto = monto + 0.01 where asiento_id = :'a_dic'::uuid and orden = 1 returning 'SE DEJÓ CAMBIAR';

\echo == CANDADO el SQL Editor no puede borrar una línea
delete from asiento_lineas where asiento_id = :'a_dic'::uuid and orden = 1 returning 'SE DEJÓ BORRAR';

\echo == CANDADO el SQL Editor no puede vaciar el libro
truncate asiento_lineas;

\echo == CANDADO el dueño no puede postear en un mes cerrado
begin;
select set_config('request.jwt.claims', :'dueno', true) is not null as x \gset
set local role authenticated;
select 'SE DEJÓ: ' || (fn_postear(jsonb_build_object('fecha', '2026-10-15', 'descripcion', 'ZZ en mes cerrado',
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6500', 'monto', '1.00'),
                                     jsonb_build_object('cuenta', '1010', 'monto', '-1.00'))))->>'numero');
rollback;

\echo == CANDADO el SQL Editor no puede meter un asiento directo en un mes cerrado
begin;
insert into asiento_lineas (asiento_id, orden, cuenta, monto) values
  ('00000000-0000-4000-b000-00000000c0f5', 1, '6500', 1.00), ('00000000-0000-4000-b000-00000000c0f5', 2, '1010', -1.00);
insert into asientos (id, fecha_contable, camino, descripcion)
values ('00000000-0000-4000-b000-00000000c0f5', '2026-10-15', 'mano', 'ZZ directo en mes cerrado') returning 'SE DEJÓ: ' || numero;
commit;

\echo == CANDADO un mes cerrado no se reabre a mano
update periodos set estado = 'abierto', cerrado_el = null, cerrado_por = null, cerrado_rol = null, cerrado_conexion = null, cadena_al_cerrar = null
 where periodo = '2026-11' returning 'SE DEJÓ REABRIR';

\echo == CANDADO quien no ha entrado (anon) no lee el libro
begin;
select set_config('request.jwt.claims', '{"role":"anon"}', true) is not null as x \gset
set local role anon;
select 'anon ve ' || count(*) || ' asientos' from asientos;
rollback;

\echo == CANDADO quien no ha entrado (anon) no puede postear
begin;
select set_config('request.jwt.claims', '{"role":"anon"}', true) is not null as x \gset
set local role anon;
select 'SE DEJÓ: ' || (fn_postear(jsonb_build_object('fecha', '2026-12-15', 'descripcion', 'ZZ anon',
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6500', 'monto', '1.00'),
                                     jsonb_build_object('cuenta', '1010', 'monto', '-1.00'))))->>'numero');
rollback;

\echo == CANDADO alguien del equipo (no dueño) no ve ningún asiento
begin;
select set_config('request.jwt.claims', :'equipo', true) is not null as x \gset
set local role authenticated;
select 'el equipo ve ' || count(*) || ' asientos y ' || (select count(*) from asiento_lineas) || ' líneas' from asientos;
rollback;

\echo == CANDADO alguien del equipo (no dueño) no puede postear
begin;
select set_config('request.jwt.claims', :'equipo', true) is not null as x \gset
set local role authenticated;
select 'SE DEJÓ: ' || (fn_postear(jsonb_build_object('fecha', '2026-12-15', 'descripcion', 'ZZ equipo',
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6500', 'monto', '1.00'),
                                     jsonb_build_object('cuenta', '1010', 'monto', '-1.00'))))->>'numero');
rollback;

\echo == después de todo, la cadena verifica con la función de la app
select string_agg(control || '=' || ok, ' ' order by control) from fn_verificar_cadena();
\echo == fin
