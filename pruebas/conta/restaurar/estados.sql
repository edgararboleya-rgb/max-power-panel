-- =====================================================================
-- estados.sql — SOLO BANCO LOCAL. Lo corre ensayo.sh en la base de origen
-- y en la restaurada, conectado como el usuario del SQL Editor, y compara
-- las dos salidas línea a línea: los estados financieros y los controles de
-- cada capa tienen que decir LO MISMO en las dos. Solo lee.
-- De cada estado sale su nombre, cuántas filas y una huella de todo su
-- contenido; de cada control, cuántas filas, cuántas en verde y, en una
-- línea «rojo …» cada una, cuáles no.
-- =====================================================================
\set ON_ERROR_STOP on
\pset format unaligned
\pset tuples_only on
set timezone = 'UTC';
set datestyle = 'ISO, MDY';
set intervalstyle = 'postgres';
-- 1. Los estados, como los ve el dueño con la app abierta.
begin;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-a000-000000000001","role":"authenticated","aal":"aal2"}', true) is not null as dueno \gset
set local role authenticated;
select 'estado v_balanza|' || count(*) || '|' || md5(coalesce(string_agg(t::text, E'\n' order by t::text collate "C"), '')) from v_balanza t;
select 'estado v_balance_general|' || count(*) || '|' || md5(coalesce(string_agg(t::text, E'\n' order by t::text collate "C"), '')) from v_balance_general t;
select 'estado v_resultados|' || count(*) || '|' || md5(coalesce(string_agg(t::text, E'\n' order by t::text collate "C"), '')) from v_resultados t;
select 'estado v_mayor|' || count(*) || '|' || md5(coalesce(string_agg(t::text, E'\n' order by t::text collate "C"), '')) from v_mayor t;
select 'estado v_libro|' || count(*) || '|' || md5(coalesce(string_agg(t::text, E'\n' order by t::text collate "C"), '')) from v_libro t;
select 'estado v_cierres|' || count(*) || '|' || md5(coalesce(string_agg(t::text, E'\n' order by t::text collate "C"), '')) from v_cierres t;
select 'estado v_banco_saldos|' || count(*) || '|' || md5(coalesce(string_agg(t::text, E'\n' order by t::text collate "C"), '')) from v_banco_saldos t;
select 'estado fn_estado ' || p.periodo || '|' || md5(e::text)
  from periodos p, lateral fn_estado(p.periodo) e order by p.periodo collate "C";
-- el sello del mayor de cada mes cerrado, recalculado HOY, contra el que se guardó al cerrar
select 'estado sello del mayor ' || c.periodo || '|' || case when fn_cierre_hash_mayor(c.periodo) = c.hash_mayor then 'igual al guardado' else 'DISTINTO DEL GUARDADO' end
  from cierres c order by c.periodo collate "C";
select 'estado balanza del cierre ' || c.periodo || '|' || case when fn_cierre_balanza(c.periodo) = c.balanza then 'igual a la guardada' else 'DISTINTA DE LA GUARDADA' end
  from cierres c order by c.periodo collate "C";
rollback;
-- 2. Los controles de cada capa, desde el SQL Editor y con los ajustes de
--    sesión que trae cada servidor (los mismos con los que se sellaron sus
--    marcas: las del libro dependen del formato de fechas de la sesión).
reset timezone;
reset datestyle;
reset intervalstyle;
create or replace function pg_temp.control(p_nombre text, p_consulta text) returns setof text language plpgsql as $$
begin
  return query execute format($q$
    with r as (select n, coalesce(j->>'control', j->>'vista', j->>'que', j->>'orden', n::text) as nombre, (j->>'ok')::boolean as ok
                 from (select to_jsonb(t) as j, row_number() over () as n from (%s) t) s)
    select z.t from (
      select 0 as o, 0::bigint as n, %L || '|filas=' || count(*) || ' en_verde=' || count(*) filter (where ok) || ' en_rojo=' || count(*) filter (where not ok) as t from r
      union all
      select 1, n, %L || '|' || nombre from r where not ok) z
     order by z.o, z.n $q$, p_consulta, 'control ' || p_nombre, 'rojo ' || p_nombre);
exception when others then
  return next 'control ' || p_nombre || '|NO CORRE: ' || sqlstate || ' ' || left(sqlerrm, 160);
end $$;
select pg_temp.control('fn_verificar_cadena', 'select * from fn_verificar_cadena()');
select pg_temp.control('fn_banco_control', $$select * from fn_banco_control('2026-12', null)$$);
select pg_temp.control('fn_estados_control', $$select * from fn_estados_control('2026-12', null)$$);
select pg_temp.control('fn_bandeja_control', 'select * from fn_bandeja_control()');
select pg_temp.control('fn_cedula_control', $$select * from fn_cedula_control('2026-12')$$);
select pg_temp.control('fn_contador_control', 'select * from fn_contador_control()');
select pg_temp.control('fn_emision_control', 'select * from fn_emision_control()');
select pg_temp.control('fn_fiscal_control', 'select * from fn_fiscal_control()');
select pg_temp.control('fn_margen_control', 'select * from fn_margen_control()');
select pg_temp.control('fn_nomina_control', 'select * from fn_nomina_control()');
select pg_temp.control('fn_stripe_control', 'select * from fn_stripe_control()');
select pg_temp.control('fn_subs_control', 'select * from fn_subs_control(2026)');
select pg_temp.control('fn_wip_control', $$select * from fn_wip_control('2026-12')$$);
