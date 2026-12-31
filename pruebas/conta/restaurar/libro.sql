-- =====================================================================
-- libro.sql — EL LIBRO INVENTADO del ensayo de recuperación (C-P5).
-- Solo banco local; lo corre ensayo.sh con psql, CONECTADO como el usuario
-- que hace de SQL Editor (editor_sql), sobre una base con todas las capas.
-- Todo es inventado («ZZ …», cp5.invalid). Nada sale de producción.
--
-- Lo que deja, todo por las puertas normales de la app (ninguna tabla del
-- libro se escribe a mano):
--   · la apertura (30-sep-2026) y tres meses de asientos (oct, nov y dic),
--     algunos con eñes, acentos y comillas raras en el texto;
--   · un asiento reversado en diciembre y el bueno que lo sustituye;
--   · el banco de los tres meses importado y casado; en diciembre queda
--     un movimiento sin casar (pendiente);
--   · octubre y noviembre conciliados y con la conciliación confirmada;
--   · tres períodos CERRADOS con su cierre: la apertura, octubre y noviembre;
--   · dos facturas emitidas desde la app, una de ellas anulada.
-- =====================================================================
\set ON_ERROR_STOP on
\pset format unaligned
\pset tuples_only on
select set_config('cp5.dueno', '00000000-0000-4000-a000-000000000001', false) as dueno \gset
-- ser('dueno'): lo que sigue de la transacción va como el dueño con la app
-- abierta y el código del teléfono pasado. ser('editor'): como el SQL Editor.
create or replace function pg_temp.ser(quien text) returns void language plpgsql as $$
begin
  execute 'reset role';
  if quien = 'editor' then
    perform set_config('request.jwt.claims', '', true);
    perform set_config('request.jwt.claim.sub', '', true);
  else
    perform set_config('request.jwt.claims',
      json_build_object('sub', current_setting('cp5.dueno'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', current_setting('cp5.dueno'), true);
    execute 'set local role authenticated';
  end if;
end $$;

-- 1. La apertura, desde el SQL Editor (no toca el banco).
begin;
select pg_temp.ser('editor');
select 'apertura ' || (fn_postear(jsonb_build_object('tipo', 'apertura', 'fecha', '2026-09-30', 'descripcion', 'ZZ apertura inventada',
  'lineas', jsonb_build_array(jsonb_build_object('cuenta', '1600', 'monto', '1000.00'),
                              jsonb_build_object('cuenta', '3100', 'monto', '-1000.00'))))->>'numero');
commit;

-- 2. Tres meses de asientos, como el dueño: 40 gastos y una aportación por mes.
begin;
select pg_temp.ser('dueno');
select 'gastos ' || count(fn_postear(jsonb_build_object('fecha', (d0 + (g % 27))::text,
         'descripcion', 'ZZ gasto inventado ' || g || ' de ' || to_char(d0, 'YYYY-MM'),
         'lineas', jsonb_build_array(
            jsonb_build_object('cuenta', case g % 3 when 0 then '6500' else '6130' end, 'monto', (10 + g * 1.37)::numeric(14,2)::text,
                               'memo', case when g % 5 = 0 then 'ñandú «á» “comillas” O''Brien' end),
            jsonb_build_object('cuenta', '1010', 'monto', (-(10 + g * 1.37))::numeric(14,2)::text)))))
  from (values (date '2026-10-01'), (date '2026-11-01'), (date '2026-12-01')) m(d0), generate_series(1, 40) g;
select 'aportaciones ' || count(fn_postear(jsonb_build_object('fecha', (d0 + 1)::text,
         'descripcion', 'ZZ aportación inventada ' || to_char(d0, 'YYYY-MM'),
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '1010', 'monto', '5000.00'),
                                     jsonb_build_object('cuenta', '3100', 'monto', '-5000.00')))))
  from (values (date '2026-10-01'), (date '2026-11-01'), (date '2026-12-01')) m(d0);
commit;

-- 3. Un asiento de diciembre que estaba mal: se reversa con su motivo y se pone el bueno.
begin;
select pg_temp.ser('dueno');
select fn_postear(jsonb_build_object('fecha', '2026-12-20', 'descripcion', 'ZZ gasto inventado que estaba mal',
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6500', 'monto', '77.70'),
                                     jsonb_build_object('cuenta', '2010', 'monto', '-77.70'))))->>'id' as malo \gset
select 'reverso ' || (fn_reversar(:'malo'::uuid, 'cp5: el monto estaba mal')->>'numero');
select 'el bueno ' || (fn_postear(jsonb_build_object('fecha', '2026-12-20', 'descripcion', 'ZZ gasto inventado, ya bien',
         'lineas', jsonb_build_array(jsonb_build_object('cuenta', '6500', 'monto', '77.07'),
                                     jsonb_build_object('cuenta', '2010', 'monto', '-77.07'))))->>'numero');
commit;

-- 4. El banco: un archivo por mes con el saldo de los libros; se casa, se
--    resuelve lo que quede y, en los dos meses que se van a cerrar, se
--    concilia y se confirma. Diciembre lleva un cargo de más, que nadie
--    registró: se queda pendiente en la Bandeja.
do $$
declare
  p record; r record; v jsonb; m movimientos_banco; c conciliaciones; filas jsonb; saldo numeric;
begin
  for p in select * from periodos where periodo in ('2026-10', '2026-11', '2026-12') order by desde loop
    perform pg_temp.ser('dueno');
    select jsonb_agg(jsonb_build_object('id', 'ZZ' || a.numero, 'fecha', a.fecha_contable::text, 'monto', l.monto::text,
                                        'descripcion', 'ZZ MOV ' || a.numero) order by a.cadena_pos)
      into filas
      from asientos a join asiento_lineas l on l.asiento_id = a.id
     where l.cuenta = '1010' and a.periodo = p.periodo;
    select coalesce(sum(l.monto), 0) into saldo
      from asientos a join asiento_lineas l on l.asiento_id = a.id
     where l.cuenta = '1010' and a.fecha_contable <= p.hasta;
    if p.periodo = '2026-12' then
      filas := filas || jsonb_build_array(jsonb_build_object('id', 'ZZ-SIN-CASAR', 'fecha', '2026-12-28', 'monto', '-41.99',
                                                             'descripcion', 'ZZ CARGO QUE NADIE REGISTRO'));
      saldo := saldo - 41.99;
    end if;
    v := fn_banco_importar_filas(jsonb_build_object('origen', 'mano', 'cuenta', '1010', 'nombre', 'ZZ banco inventado ' || p.periodo,
           'hasta', p.hasta::text, 'saldo', saldo::text, 'saldo_al', p.hasta::text, 'filas', filas));
    v := fn_banco_casar_todo('1010');
    for r in select id from movimientos_banco where estado = 'pendiente' and fecha <= p.hasta and descripcion is distinct from 'ZZ CARGO QUE NADIE REGISTRO' order by fecha, id loop
      select * into m from movimientos_banco where id = r.id;
      if m.estado_motivo = 'varios_candidatos' then
        perform fn_banco_casar(r.id);
        select * into m from movimientos_banco where id = r.id;
      end if;
      if m.estado = 'pendiente' and m.estado_motivo = 'varios_candidatos' then
        perform fn_banco_casar_con(r.id, jsonb_build_object('lineas', m.propuesta->'candidatos'->0->'lineas'), 'cp5: la primera opción');
      end if;
    end loop;
    if p.periodo <> '2026-12' then
      v := fn_conciliar('1010', p.hasta);
      select * into c from conciliaciones where cuenta = '1010' and fecha_corte = p.hasta;
      if coalesce(c.n_pide_motivo, 0) > 0 then perform fn_conciliacion_saldo(c.id, 'cp5: saldo inventado', 'cp5'); end if;
      v := fn_conciliacion_confirmar(c.id);
      raise notice 'conciliación %: %', p.periodo, v->>'estado';
    end if;
  end loop;
  perform pg_temp.ser('editor');
end $$;

-- 5. Los tres cierres, cada uno en su transacción y en orden, como el dueño por la app.
begin; select pg_temp.ser('dueno'); select 'cierre apertura ' || left(fn_cierre_cerrar('2026-09-APERTURA', fn_cierre_confirmacion('2026-09-APERTURA'))->>'hash_mayor', 12); commit;
begin; select pg_temp.ser('dueno'); select 'cierre octubre ' || left(fn_cierre_cerrar('2026-10', fn_cierre_confirmacion('2026-10'))->>'hash_mayor', 12); commit;
begin; select pg_temp.ser('dueno'); select 'cierre noviembre ' || left(fn_cierre_cerrar('2026-11', fn_cierre_confirmacion('2026-11'))->>'hash_mayor', 12); commit;

-- 6. Facturación desde la app (c11): una obra inventada con dos hitos; una
--    factura emitida y otra emitida y anulada. Sin servicios de fuera.
begin;
select pg_temp.ser('editor');
select fn_mapeo_confirmar('tipo_proyecto', null) is not null as mapeo;
insert into proyectos (id, tipo, nombre, estado, cliente, direccion, cliente_email) values
  ('cp5-obra-a', 'servicio', 'ZZ Obra inventada', 'ejecucion', 'ZZ Cliente Inventado', '1 ZZ Test Rd, Testville, FL 00000', 'zz@cp5.invalid');
insert into finanzas_proyecto (proyecto_id, contrato) values ('cp5-obra-a', 10000.00);
insert into hitos (id, proyecto_id, titulo, condicion, monto, estado, orden, es_deposito) overriding system value values
  (-5550000001, 'cp5-obra-a', 'ZZ Milestone 1', 'Due upon rough-in', 3333.33, 'pendiente', 1, false),
  (-5550000002, 'cp5-obra-a', 'ZZ Milestone 2', null, 3333.33, 'pendiente', 2, false);
select fn_emision_config(jsonb_build_object('corte', '2026-12-01',
  'empresa', jsonb_build_object('nombre', 'ZZ Electric Inventada, Inc.', 'licencia', 'ZZ-0000', 'direccion', '100 ZZ Test Ave, Testville, FL 00000',
                                'telefono', '(000) 000-0000', 'correo', 'billing@cp5.invalid', 'web', 'cp5.invalid'),
  'como_pagar', 'Check payable to ZZ Electric Inventada, Inc.', 'terminos_dias', 0, 'terminos_texto', '', 'ach', true)) is not null as config;
commit;
begin;
select pg_temp.ser('dueno');
select (fn_emision_borrador(jsonb_build_object('forma', 'hito', 'hito_id', -5550000001))->'documento'->>'id') as d1 \gset
select 'factura emitida ' || (fn_emision_emitir(:'d1'::uuid, fn_emision_documento(:'d1'::uuid)->>'visto')->>'numero');
commit;
begin;
select pg_temp.ser('dueno');
select (fn_emision_borrador(jsonb_build_object('forma', 'hito', 'hito_id', -5550000002))->'documento'->>'id') as d2 \gset
select 'factura emitida ' || (fn_emision_emitir(:'d2'::uuid, fn_emision_documento(:'d2'::uuid)->>'visto')->>'numero');
commit;
begin;
select pg_temp.ser('dueno');
select fn_emision_anular(:'d2'::uuid, 'cp5: factura inventada anulada') is not null as anulada \gset
select 'factura anulada, con su nota de crédito ' || nota_credito from emision_documentos where id = :'d2'::uuid;
commit;

-- 7. Lo que quedó (lo lee ensayo.sh).
select 'LIBRO asientos=' || (select count(*) from asientos) || ' lineas=' || (select count(*) from asiento_lineas)
    || ' cerrados=' || (select count(*) from periodos where estado = 'cerrado')
    || ' cierres=' || (select count(*) from cierres)
    || ' conciliaciones_confirmadas=' || (select count(*) from conciliaciones where estado = 'confirmada')
    || ' banco_casados=' || (select count(*) from movimientos_banco where estado = 'casado')
    || ' banco_pendientes=' || (select count(*) from movimientos_banco where estado = 'pendiente')
    || ' reversos=' || (select count(*) from asientos where reversa_a is not null)
    || ' facturas_emitidas=' || (select count(*) from emision_documentos where emitido_el is not null)
    || ' facturas_anuladas=' || (select count(*) from emision_documentos where anulado_el is not null);
