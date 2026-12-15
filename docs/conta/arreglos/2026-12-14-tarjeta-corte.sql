-- =====================================================================
-- Arreglo C-D11 (14-dic-2026): LA TARJETA QUE CORTA A MITAD DE MES.
-- Para la base de Supabase, con el banco de la marca 2026121404 (el de
-- diciembre con los arreglos C-F35 y C-F33 del 14-dic). Se pega ENTERO en
-- el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos veces no cambia
-- nada: la segunda vez dice «ya tenía».
--
-- POR QUÉ. El cierre de cada mes pide cada cuenta conciliada al último día
-- del mes, y una tarjeta corta su statement a mitad de mes (el 21, el 22):
-- tú tienes el saldo del corte, no el del 31. Faltaba con qué llevarlo al
-- fin de mes.
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026121405),
-- sin volver a pegarla entera.
--   1. En Conciliar, «¿Corta a mitad de mes?»: el saldo al fin de mes es
--      el del statement del corte más lo que el banco ya trajo después
--      (Plaid, o el archivo de lo reciente). Se ve la lista y la suma
--      antes de usarlo; solo ver el cálculo no guarda nada.
--   2. Si lo usas, la conciliación del fin de mes queda con ese saldo y
--      con su porqué y su documento ya escritos, marcada PROVISIONAL.
--      Se confirma como cualquier otra.
--   3. No se calcula si lo importado no llega al fin de mes, si un cargo
--      de esas fechas puede estar dos veces y no lo has dicho, o si el
--      saldo del corte no es el del estado de cuenta del banco de ese día.
--   4. Si después llega un cargo de esas fechas que no estaba, la
--      conciliación lo dice y no se confirma hasta calcularlo otra vez.
--      Cuando llegue el statement siguiente, la conciliación dice si lo
--      confirma o no.
--   5. La marca del banco sube a 2026121405 y sus huellas (y las del
--      libro, si hiciera falta) se sellan otra vez. La vista de los
--      saldos de cada cuenta se rehace, como la rehace la c6-banco.sql
--      entera (lee cada conciliación entera, y llevan un dato más).
--   No toca ningún movimiento, asiento ni conciliación que ya esté: lo
--   guardado queda como estaba. Ninguna función nueva se puede llamar
--   desde fuera: «Cuadrar» sigue siendo la misma, con sus permisos.
--   NO DECIDE si un mes se puede cerrar con una conciliación provisional:
--   el cierre la cuenta como a cualquier otra confirmada al último día.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026121404 (o ya de la 2026121405, si se pega otra vez), sus
-- huellas y las del libro como las dejó su último pegado, y sus
-- protecciones en verde. Si no, se para con un error («NO se aplicó, no
-- se tocó nada»), y dice qué pegar antes. AL FINAL lo comprueba en la base
-- con una tarjeta de prueba que se deshace al momento (no queda nada) y
-- enseña filas que empiezan por «ok:»; si algo no sale como se espera, se
-- para con un error y no queda nada hecho.
--
-- DESPUÉS: publicar la app con la pantalla nueva (js/conta.js y
-- css/conta.css de esta entrega). Hasta publicarla, Conciliar sigue como
-- hoy (solo no sale «¿Corta a mitad de mes?").
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver bigint;
  v_hue text;
  v_ok  boolean;
  v_det text;
  v_col text;
  v_dep text;
begin
  if to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_conciliar(text,date,text)') is null
     or to_regprocedure('public.fn_conciliacion_recalcular(uuid)') is null
     or to_regprocedure('public.fn_banco_tipo_cuenta(text)') is null or to_regprocedure('public.fn_banco_saldo_texto(text,text)') is null
     or to_regprocedure('public.fn_banco_limpio(text)') is null or to_regprocedure('public.fn_puente_fecha_texto(text,text)') is null
     or to_regprocedure('public.fn_banco_marca(text)') is null or to_regprocedure('public.fn_banco_guarda()') is null
     or to_regprocedure('public.fn_banco_huellas()') is null or to_regprocedure('public.fn_banco_huellas_calcular()') is null
     or to_regprocedure('public.fn_banco_huellas_sellar()') is null or to_regprocedure('public.fn_banco_control(text,text[])') is null
     or to_regprocedure('public.fn_libro_huellas()') is null or to_regprocedure('public.fn_libro_huellas_calcular()') is null
     or to_regprocedure('public.fn_libro_huellas_sellar(text)') is null or to_regprocedure('public.fn_verificar_cadena()') is null
     or to_regprocedure('public.es_dueno()') is null or to_regclass('public.conciliaciones') is null
     or to_regclass('public.movimientos_banco_ids') is null or to_regclass('public.v_conciliacion') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-D11 NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026121404 and v_ver is distinct from 2026121405 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: es para el banco de la marca 2026121404 (el de diciembre con los '
                       'arreglos del 14-dic: el del mismo cargo por Plaid y por el estado de cuenta, y el de quién paga por un cliente), y '
                       'esta base tiene el de la %s. %s', v_ver,
                       case when v_ver > 2026121405 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver = 2026121403
                            then 'Antes va el arreglo docs/conta/arreglos/2026-12-14-pagador-cliente.sql, y después este (o la c6-banco.sql '
                                 'de hoy, entera o en sus tres partes, en vez de los dos).'
                            when v_ver = 2026120901
                            then 'Antes van los arreglos 2026-12-14-duplicados-csv-plaid.sql y 2026-12-14-pagador-cliente.sql, en ese orden, '
                                 'y después este (o la c6-banco.sql de hoy, entera o en sus tres partes).'
                            else 'Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).' end);
  end if;
  -- (la 2026121404 sin nada de este arreglo, o la 2026121405 con todo)
  select c.data_type into v_col from information_schema.columns c
   where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'desde_corte';
  if (v_ver = 2026121404 and (v_col is not null or to_regprocedure('public.fn_conciliacion_corte(text,date,jsonb)') is not null
                              or to_regprocedure('public.fn_conciliacion_corte_tramo(text,date,date)') is not null))
     or (v_ver = 2026121405 and (v_col is distinct from 'jsonb' or to_regprocedure('public.fn_conciliacion_corte(text,date,jsonb)') is null
                                 or to_regprocedure('public.fn_conciliacion_corte_tramo(text,date,date)') is null)) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: la marca del banco es %s pero la conciliación %s lo de este '
                       'arreglo: no es lo que deja ninguno de sus archivos. Pega la c6-banco.sql de hoy, entera.',
                       v_ver, case when v_col is not null then 'ya trae' else 'no trae' end);
  end if;
  -- (nada ajeno puede depender de v_conciliacion: este arreglo la rehace)
  select string_agg(distinct dv.relname, ', ') into v_dep
    from pg_depend d
    join pg_rewrite rw on rw.oid = d.objid
    join pg_class dv on dv.oid = rw.ev_class
   where d.classid = 'pg_rewrite'::regclass and d.refobjid = 'public.v_conciliacion'::regclass and dv.oid <> 'public.v_conciliacion'::regclass;
  if v_dep is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: hay vistas ajenas que leen v_conciliacion (%s) y este arreglo '
                       'la rehace. Avisa.', v_dep);
  end if;
  -- (las huellas del banco, como las selló su último pegado: este arreglo
  -- las vuelve a sellar, y encima de algo cambiado lo daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: algo del banco cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
                       '(o pega la c6-banco.sql de hoy, entera). Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (las huellas del libro, como las selló su último pegado)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: algo del libro cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: las protecciones del libro no están en verde, y eso va antes. '
                       'Avisa antes de pegar nada (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y que nada de lo guardado cambió)
  perform set_config('mx_cd11.antes', v_ver::text, true);
  perform set_config('mx_cd11.foto', (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, m.posible_duplicado_de, m.duplicado, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(concat_ws('~', c.id, c.estado, c.saldo_statement, c.saldo_motivo, c.saldo_documento, c.diferencia, c.hash_partidas, c.falta), '' order by c.id)), '') from public.conciliaciones c),
            (select count(*) from public.conciliacion_partidas),
            (select count(*) from public.cuentas),
            (select count(*) from public.tarjetas)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA COLUMNA, como en c6-banco.sql (su sección 1, 1.8), tal cual:
--   desde_corte  (14-dic-2026, C-D11) el saldo del statement SALIÓ DEL
--              CORTE (ver 3): el cálculo, guardado con la conciliación.
--              Nula en las de antes; una confirmada no se toca.
-- ---------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'desde_corte') then
    alter table public.conciliaciones add column desde_corte jsonb;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 3 · LAS FUNCIONES: las de la c6-banco.sql de hoy (su sección 6), tal
--     cual: las dos nuevas (internas: nadie de la API las ejecuta), la que
--     recalcula una conciliación y «Cuadrar» (fn_conciliar, con sus mismos
--     argumentos y permisos).
-- ---------------------------------------------------------------------
-- ---------------------------------------------------------------------
-- (14-dic-2026, C-D11) EL SALDO DE FIN DE MES DESDE EL CORTE. Una tarjeta
-- corta su statement a mitad de mes (el 21, el 22) y el cierre (c9) pide
-- la conciliación de cada cuenta al último día del mes: Edgar tiene el
-- saldo del corte, no el del 31. Con lo que el banco ya trajo después del
-- corte (Plaid, o el archivo de la actividad reciente), el del 31 sale
-- solo:
--     saldo al fin de mes = saldo del corte + lo que pasó después
-- (en una tarjeta, como lo dice el statement: lo que se debe; las compras
-- lo suben, los pagos y las devoluciones lo bajan). Lo pide la pantalla a
-- fn_conciliar con {"desde_corte": {…}} en vez del saldo, primero para
-- verlo (solo calcular) y después para usarlo; aquí solo se calcula, sin
-- escribir nada. Interna: sin grant a nadie de la API.

-- LO QUE CUENTA del tramo (después del corte y hasta la fecha): cada
-- movimiento de la cuenta, en el estado que esté —también lo ignorado
-- (algo personal): el banco lo cobró y está en su saldo—, salvo el que se
-- dijo «es el mismo» que otro (entró dos veces), el que el banco borró o
-- Plaid quitó (no fue) y los de un archivo retirado (eran de otra
-- cuenta). «dudoso»: un posible duplicado que nadie ha contestado (si es
-- el mismo, contaría dos veces). v_conciliacion lo repite en SQL llano
-- (una vista no llama a funciones del banco): si esto cambia, allí
-- también.
create or replace function public.fn_conciliacion_corte_tramo(p_cuenta text, p_corte date, p_fecha date)
returns table (id uuid, fecha date, monto numeric, descripcion text, estado text, dudoso boolean)
language sql
stable
set search_path = public, pg_temp
as $$
  select m.id, m.fecha, m.monto, coalesce(nullif(btrim(m.descripcion), ''), m.desc_norm), m.estado,
         (m.posible_duplicado_de is not null and m.duplicado is null)
    from movimientos_banco m
   where m.cuenta = p_cuenta and m.fecha > p_corte and m.fecha <= p_fecha
     and m.duplicado is distinct from 'es_el_mismo'
     and not exists (select 1 from archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null)
     and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.id_externo like 'quitada:%')
$$;
revoke execute on function public.fn_conciliacion_corte_tramo(text, date, date) from public, anon, authenticated, service_role;

-- fn_conciliacion_corte(cuenta, fecha, pide) — el cálculo. p_pide:
--   {"archivo": "<id>"}  el estado de cuenta del corte, con su saldo (de
--                        él salen la fecha del corte y su saldo);
--   {"corte": "AAAA-MM-DD", "saldo_corte": "1,234.56"}  escritos (el
--                        saldo como lo dice el statement);
--   {}                   el último estado de cuenta del banco (OFX) con
--                        saldo de los 45 días antes de la fecha;
-- y "documento" (opcional): dónde está el statement (si no, el nombre del
-- archivo, o «escrito a mano»). El corte va antes de la fecha y a 45 días
-- o menos (22023 si no; también un archivo que no es de la cuenta o sin
-- saldo, y un archivo con otro saldo escrito al lado).
-- NO SE PUEDE USAR («puede»: false, y «falta» dice qué, en llano):
--   · si lo importado de la cuenta no llega a la fecha: faltaría lo último;
--   · si un movimiento del tramo puede ser el mismo cargo que otro y nadie
--     lo ha dicho (la Bandeja lo pregunta);
--   · si el estado de cuenta del banco (OFX) del día del corte dice otro
--     saldo que el escrito; o el del banco del mismo día de la fecha dice
--     otro que el calculado (entonces vale ese: no hace falta el corte).
--   Un lote (Plaid, CSV) con saldo ese día que no dice lo mismo es solo un
--   aviso: el saldo de Plaid es el de hoy, con lo pendiente.
-- Devuelve: cuenta, tipo, fecha, corte, saldo_corte (como el statement),
-- archivo {id, nombre, formato}, movimientos [{id, fecha, monto (con el
-- signo del libro), descripcion, estado}], n, suma (del libro), efecto (lo
-- que mueve el saldo del statement), saldo_fin, huella, cubierto_hasta,
-- motivo y documento (lo que quedará escrito), puede, falta, avisos, y
-- archivos (los estados de cuenta con saldo de esos 45 días, para elegir:
-- los del banco primero).
create or replace function public.fn_conciliacion_corte(p_cuenta text, p_fecha date, p_pide jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_pide   jsonb := case when jsonb_typeof(p_pide) = 'object' then p_pide else '{}'::jsonb end;
  v_tipo   text := fn_banco_tipo_cuenta(p_cuenta);
  v_sg     int;
  v_arch   archivos_banco;
  v_aid    uuid;
  v_corte  date;
  v_sc     numeric;
  v_x      numeric;
  v_xd     date;
  v_archs  jsonb;
  v_movs   jsonb;
  v_n      int;
  v_suma   numeric;
  v_ndud   int;
  v_dud    text;
  v_hue    text;
  v_cub    date;
  v_efecto numeric;
  v_fin    numeric;
  v_falta  text[] := '{}';
  v_avisos text[] := '{}';
  v_otro   text;
  v_doc    text;
  v_mot    text;
begin
  if v_tipo is null then
    raise exception using errcode = 'MX004',
      message = format('%s no es un banco ni una tarjeta de la empresa: no tiene estado de cuenta.', coalesce(p_cuenta, 'nula'));
  end if;
  if p_fecha is null then
    raise exception using errcode = '22023', message = 'Falta la fecha de la conciliación (el último día del mes).';
  end if;
  -- (como lo dice el statement: en una tarjeta, lo que se debe, al revés
  -- que el libro)
  v_sg := case when v_tipo = 'tarjeta' then -1 else 1 end;
  -- Los estados de cuenta con su saldo de los 45 días antes, para elegir.
  select coalesce(jsonb_agg(x.j order by x.o), '[]'::jsonb) into v_archs
    from (select jsonb_build_object('id', a.id, 'nombre', coalesce(a.nombre, 'sin nombre'), 'formato', a.formato,
                                    'del_banco', a.formato in ('ofx_sgml', 'ofx_xml'), 'saldo_al', a.saldo_al,
                                    'saldo', (v_sg * a.saldo)::numeric(14,2)) as j,
                 row_number() over (order by a.saldo_al desc, (a.formato in ('ofx_sgml', 'ofx_xml')) desc, a.importado_el desc) as o
            from archivos_banco a
           where a.cuenta = p_cuenta and a.saldo is not null and a.saldo_al is not null and a.retirado_el is null
             and a.saldo_al < p_fecha and a.saldo_al >= p_fecha - 45
           order by 2
           limit 8) x;

  -- EL CORTE: del archivo elegido, escrito, o el último del banco.
  if fn_banco_limpio(v_pide->>'archivo') is not null then
    begin
      v_aid := (v_pide->>'archivo')::uuid;
    exception when others then
      v_aid := null;
    end;
    select * into v_arch from archivos_banco a where a.id = v_aid;
    if v_arch.id is null or v_arch.cuenta <> p_cuenta or v_arch.retirado_el is not null or v_arch.saldo is null
       or v_arch.saldo_al is null then
      raise exception using errcode = '22023',
        message = format('Ese archivo no es un estado de cuenta de %s con su saldo: elige uno de la lista, o escribe la fecha del corte y '
                         'su saldo.', p_cuenta);
    end if;
    v_corte := v_arch.saldo_al;
    v_sc := (v_sg * v_arch.saldo)::numeric(14,2);
    -- (lo escrito al lado, si lo hay, dice lo mismo)
    if fn_banco_limpio(v_pide->>'corte') is not null then
      v_xd := fn_puente_fecha_texto(v_pide->>'corte', 'La fecha del corte');
    end if;
    if fn_banco_limpio(v_pide->>'saldo_corte') is not null then
      v_x := fn_banco_saldo_texto(v_pide->>'saldo_corte', 'El saldo del corte');
    end if;
    if (v_xd is not null and v_xd <> v_corte) or (v_x is not null and v_x <> v_sc) then
      raise exception using errcode = '22023',
        message = format('El estado de cuenta «%s» corta el %s con %s; lo que escribiste dice otra cosa (%s, %s): usa uno de los dos.',
                         coalesce(v_arch.nombre, v_arch.id::text), v_corte, v_sc, coalesce(v_xd::text, 'sin fecha'),
                         coalesce(v_x::text, 'sin saldo'));
    end if;
  elsif fn_banco_limpio(v_pide->>'corte') is not null or fn_banco_limpio(v_pide->>'saldo_corte') is not null then
    if fn_banco_limpio(v_pide->>'corte') is null then
      raise exception using errcode = '22023', message = 'Falta la fecha del corte (la del statement).';
    end if;
    v_corte := fn_puente_fecha_texto(v_pide->>'corte', 'La fecha del corte');
    v_sc := fn_banco_saldo_texto(v_pide->>'saldo_corte', 'El saldo del corte');
    if v_sc is null then
      raise exception using errcode = '22023', message = 'Falta el saldo del corte, como lo dice el statement.';
    end if;
    v_sc := v_sc::numeric(14,2);
  else
    select * into v_arch from archivos_banco a
     where a.cuenta = p_cuenta and a.saldo is not null and a.saldo_al is not null and a.retirado_el is null
       and a.formato in ('ofx_sgml', 'ofx_xml') and a.saldo_al < p_fecha and a.saldo_al >= p_fecha - 45
     order by a.saldo_al desc, a.importado_el desc
     limit 1;
    if v_arch.id is not null then
      v_corte := v_arch.saldo_al;
      v_sc := (v_sg * v_arch.saldo)::numeric(14,2);
    end if;
  end if;
  if v_corte is null then
    return jsonb_build_object('cuenta', p_cuenta, 'tipo', v_tipo, 'fecha', p_fecha, 'puede', false, 'avisos', '[]'::jsonb,
                              'falta', 'el corte: elige el estado de cuenta del corte, o escribe su fecha y su saldo',
                              'archivos', v_archs);
  end if;
  if v_corte >= p_fecha then
    raise exception using errcode = '22023',
      message = format('El corte (%s) va antes de la fecha de la conciliación (%s): es el saldo de un statement que cortó antes.', v_corte,
                       p_fecha);
  end if;
  if v_corte < p_fecha - 45 then
    raise exception using errcode = '22023',
      message = format('El corte del %s queda a más de 45 días del %s: usa un statement que corte más cerca.', v_corte, p_fecha);
  end if;

  -- LO QUE PASÓ DESPUÉS: el tramo, con su suma.
  select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'fecha', t.fecha, 'monto', t.monto, 'descripcion', left(t.descripcion, 40),
                                               'estado', t.estado)
                            order by t.fecha, t.monto, t.id), '[]'::jsonb),
         count(*), coalesce(sum(t.monto), 0), count(*) filter (where t.dudoso),
         string_agg(format('el del %s por %s «%s»', t.fecha, t.monto, left(t.descripcion, 40)), '; ' order by t.fecha, t.id)
           filter (where t.dudoso),
         md5(coalesce(string_agg(t.id::text || ':' || t.monto, ',' order by t.id), ''))
    into v_movs, v_n, v_suma, v_ndud, v_dud, v_hue
    from fn_conciliacion_corte_tramo(p_cuenta, v_corte, p_fecha) t;
  v_efecto := (v_sg * v_suma)::numeric(14,2);
  v_fin := (v_sc + v_efecto)::numeric(14,2);

  -- LO QUE NO DEJA USARLO.
  -- (hasta dónde llega lo importado: el «hasta» de cada archivo vivo, o su
  -- saldo_al si es después, como v_banco_saldos)
  select max(greatest(a.hasta, a.saldo_al)) into v_cub from archivos_banco a where a.cuenta = p_cuenta and a.retirado_el is null;
  if v_cub is null or v_cub < p_fecha then
    v_falta := v_falta || format('lo importado de esta cuenta llega al %s: importa lo que pasó hasta el %s (Plaid, o el archivo de la '
                                 'actividad reciente) y calcula otra vez', coalesce(v_cub::text, 'ninguna fecha'), p_fecha);
  end if;
  if v_ndud > 0 then
    v_falta := v_falta || format('%s movimiento(s) de esas fechas pueden ser el mismo cargo que otro y nadie lo ha dicho (%s): contéstalo '
                                 'en la Bandeja y calcula otra vez', v_ndud, v_dud);
  end if;
  -- (el estado de cuenta del banco de ese día, si lo hay, manda)
  if v_arch.id is null or v_arch.formato not in ('ofx_sgml', 'ofx_xml') then
    select string_agg(format('«%s» dice %s', coalesce(a.nombre, a.id::text), (v_sg * a.saldo)::numeric(14,2)), '; ' order by a.importado_el)
      into v_otro
      from archivos_banco a
     where a.cuenta = p_cuenta and a.saldo_al = v_corte and a.saldo is not null and a.retirado_el is null
       and a.formato in ('ofx_sgml', 'ofx_xml') and v_sg * a.saldo <> v_sc;
    if v_otro is not null then
      v_falta := v_falta || format('el estado de cuenta del banco del %s no dice %s: %s. Elígelo de la lista, o corrige el saldo del corte',
                                   v_corte, v_sc, v_otro);
    end if;
  end if;
  v_otro := null;
  select string_agg(format('«%s» dice %s', coalesce(a.nombre, a.id::text), (v_sg * a.saldo)::numeric(14,2)), '; ' order by a.importado_el)
    into v_otro
    from archivos_banco a
   where a.cuenta = p_cuenta and a.saldo_al = p_fecha and a.saldo is not null and a.retirado_el is null
     and a.formato in ('ofx_sgml', 'ofx_xml') and v_sg * a.saldo <> v_fin;
  if v_otro is not null then
    v_falta := v_falta || format('el estado de cuenta del banco del mismo %s dice otro saldo (%s) que el calculado (%s): vale el del banco, y '
                                 'con él no hace falta el corte. Revisa lo importado de esas fechas', p_fecha, v_otro, v_fin);
  end if;
  v_otro := null;
  select string_agg(format('«%s» (%s) dice %s', coalesce(a.nombre, a.id::text), a.formato, (v_sg * a.saldo)::numeric(14,2)), '; '
                    order by a.importado_el)
    into v_otro
    from archivos_banco a
   where a.cuenta = p_cuenta and a.saldo_al = p_fecha and a.saldo is not null and a.retirado_el is null
     and a.formato not in ('ofx_sgml', 'ofx_xml') and v_sg * a.saldo <> v_fin;
  if v_otro is not null then
    v_avisos := v_avisos || format('Al %s, %s, y el corte más lo de después da %s. El saldo de un lote es el del día en que se bajó (con lo '
                                   'pendiente): si usas el calculado, la conciliación lo dice y vale el calculado, con su motivo.',
                                   p_fecha, v_otro, v_fin);
  end if;

  -- LO QUE QUEDA ESCRITO con el saldo (el motivo y el documento).
  v_mot := format('Saldo provisional desde el corte: el statement del %s dice %s%s; más lo que el banco trajo del %s al %s (%s '
                  'movimiento(s): %s) da %s al %s. Lo confirma el statement siguiente.',
                  v_corte, v_sc, case when v_tipo = 'tarjeta' then ' (lo que se debe)' else '' end, v_corte + 1, p_fecha, v_n,
                  case when v_efecto >= 0 then '+' else '' end || v_efecto, v_fin, p_fecha);
  v_doc := coalesce(left(fn_banco_limpio(v_pide->>'documento'), 300),
                    case when v_arch.id is not null
                         then format('«%s», el estado de cuenta del %s con su saldo', coalesce(v_arch.nombre, v_arch.id::text), v_corte)
                         else format('el statement del %s (su saldo, escrito a mano)', v_corte) end);
  return jsonb_build_object(
    'cuenta', p_cuenta, 'tipo', v_tipo, 'fecha', p_fecha, 'corte', v_corte, 'saldo_corte', v_sc,
    'archivo', case when v_arch.id is not null
                    then jsonb_build_object('id', v_arch.id, 'nombre', v_arch.nombre, 'formato', v_arch.formato) end,
    'movimientos', v_movs, 'n', v_n, 'suma', v_suma, 'efecto', v_efecto, 'saldo_fin', v_fin, 'huella', v_hue,
    'cubierto_hasta', v_cub, 'motivo', v_mot, 'documento', v_doc,
    'puede', cardinality(v_falta) = 0, 'falta', nullif(array_to_string(v_falta, '; '), ''),
    'avisos', to_jsonb(v_avisos), 'archivos', v_archs);
end $$;
revoke execute on function public.fn_conciliacion_corte(text, date, jsonb) from public, anon, authenticated, service_role;
-- RECALCULA una conciliación abierta y guarda sus partidas (conservando la
-- clase y el motivo que Edgar les puso), sus cifras y su diferencia; y
-- apunta en las partidas de conciliaciones anteriores las que el banco por
-- fin trajo (en cuál y con qué movimiento). Interna: la llaman
-- fn_conciliar y fn_conciliacion_confirmar.
create or replace function public.fn_conciliacion_recalcular(p_conciliacion uuid)
returns jsonb
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
declare
  c        conciliaciones;
  v_tipo   text;
  v_libros numeric;
  v_banco  numeric;
  v_dep    numeric;
  v_car    numeric;
  v_sb     numeric;
  v_nsb    int;
  v_ntr    int;
  v_nal    int;
  v_ndu    int;
  v_nnom   int;
  v_npm    int;
  v_npa    int;
  v_npt    int;
  v_hereda jsonb;
  v_prev   text;
  v_sdif   boolean := false;
  v_dif    numeric;
  v_ign    numeric;
  v_nign   int;
  v_arch   archivos_banco;
  v_viejas jsonb;
  r        record;
  v_avisos jsonb := '[]'::jsonb;
  v_ncas   int;
  v_nblq   int;
  v_ndap   int := 0;
  v_aptxt  text;
  v_ctxt   text;
  v_sarch  numeric;
  v_falta  text;
  v_nsal   int := 0;
  v_saltxt text;
  v_contra boolean := false;
  v_lotes  text;
  v_apdif  text;
  v_nbdj   int := 0;
  v_bdjtxt text;
  v_apest  text;
  v_apfal  text;
  v_apsin  text;
  v_ncri   int := 0;
  v_critxt text;
  v_cvie   boolean := false;
  v_ctxt2  text;
  v_cn     int;
  v_cs     numeric;
  v_ch     text;
begin
  select * into c from conciliaciones where id = p_conciliacion for update;
  v_tipo := fn_banco_tipo_cuenta(c.cuenta);
  v_libros := fn_banco_saldo_libros(c.cuenta, c.fecha_corte);
  -- El archivo con el saldo a esa misma fecha. (Ronda 4) El del estado de
  -- cuenta del BANCO (un OFX, su LEDGERBAL) si lo hay, el último que entró;
  -- si no, el último lote (Plaid, CSV o a mano). Un lote lo arma conta.js o
  -- lo escribe Edgar: frente a un OFX del mismo día no es «lo que dice el
  -- banco». Antes valía el último archivo, fuera el que fuera: un «lote a
  -- mano» de cero filas con el saldo tecleado se volvía «el archivo del
  -- banco» y la conciliación se confirmaba contra un saldo que el QFX
  -- desmentía, sin motivo ni documento.
  select * into v_arch from archivos_banco a
   where a.cuenta = c.cuenta and a.saldo_al = c.fecha_corte and a.saldo is not null and a.retirado_el is null
   order by (a.formato in ('ofx_sgml', 'ofx_xml')) desc, a.importado_el desc limit 1;
  -- Los de su mismo nivel ese día (los OFX si hay; si no, los lotes), como
  -- los dice el statement (en una tarjeta, lo que se debe): ¿dicen lo mismo
  -- entre sí, y lo mismo que el saldo escrito? (Un QFX retocado a mano,
  -- subido junto al de verdad, sale aquí.)
  select count(distinct a.saldo),
         string_agg(format('«%s» dice %s', coalesce(a.nombre, a.id::text), case when v_tipo = 'tarjeta' then -a.saldo else a.saldo end),
                    '; ' order by a.importado_el),
         coalesce(bool_or(c.saldo_statement is not null
                          and c.saldo_statement <> (case when v_tipo = 'tarjeta' then -a.saldo else a.saldo end)), false)
    into v_nsal, v_saltxt, v_contra
    from archivos_banco a
   where a.cuenta = c.cuenta and a.saldo_al = c.fecha_corte and a.saldo is not null and a.retirado_el is null
     and (a.formato in ('ofx_sgml', 'ofx_xml')) = (v_arch.formato in ('ofx_sgml', 'ofx_xml'));
  -- El saldo del banco: el que escribió Edgar (como lo dice el statement;
  -- en una tarjeta, lo que se debe), o el del archivo.
  v_banco := case when c.saldo_statement is not null
                  then case when v_tipo = 'tarjeta' then -c.saldo_statement else c.saldo_statement end
                  else v_arch.saldo end;
  -- El saldo escrito que NO dice lo mismo que el archivo del banco al mismo
  -- día: vale solo con su motivo y su documento (el PDF del statement,
  -- fn_conciliacion_saldo); sin ellos no se confirma. Antes valía el
  -- escrito y quedaba un aviso: tecleando el saldo de libros se «cuadraba»
  -- un mes que el banco no cuadraba (un cargo ignorado, un error de tecleo)
  -- y los controles seguían en verde. (Ronda 4: contra TODOS los archivos
  -- de su nivel ese día, no solo el último; y si esos archivos no dicen lo
  -- mismo entre sí, también pide su motivo y su documento, haya o no saldo
  -- escrito.)
  if v_arch.id is not null and (v_contra or v_nsal > 1) then
    v_sdif := nullif(btrim(coalesce(c.saldo_motivo, '')), '') is null or nullif(btrim(coalesce(c.saldo_documento, '')), '') is null;
    v_avisos := v_avisos || to_jsonb(
      case when v_nsal > 1
           then format('Los archivos del banco al %s no dicen lo mismo: %s. %s', c.fecha_corte, v_saltxt,
                       case when v_sdif
                            then 'Retira el que no es (fn_banco_archivo_retirar, desde el SQL Editor), o escribe el saldo del statement '
                                 '(fn_conciliar) y di por qué vale y con qué documento (fn_conciliacion_saldo): sin eso no se confirma.'
                            else format('Vale el que escribiste, %s: %s (%s).', c.saldo_statement, c.saldo_motivo, c.saldo_documento) end)
           else format('El statement dice %s y el archivo del banco al mismo día dice otra cosa (%s): no dicen lo mismo. %s',
                       c.saldo_statement, v_saltxt,
                       case when v_sdif
                            then 'Si te equivocaste al escribirlo, escríbelo otra vez; si vale el del statement, dile por qué y con qué '
                                 'documento (fn_conciliacion_saldo, desde el SQL Editor): sin eso no se confirma.'
                            else format('Vale el que escribiste: %s (%s).', c.saldo_motivo, c.saldo_documento) end) end);
  end if;
  -- (y el lote que, frente al OFX de ese día, dice otro saldo: no cuenta
  -- para el cruce —vale el del banco—, pero se dice)
  if v_arch.formato in ('ofx_sgml', 'ofx_xml') then
    select string_agg(format('«%s» (%s) dice %s', coalesce(a.nombre, a.id::text), a.formato,
                             case when v_tipo = 'tarjeta' then -a.saldo else a.saldo end), '; ' order by a.importado_el)
      into v_lotes
      from archivos_banco a
     where a.cuenta = c.cuenta and a.saldo_al = c.fecha_corte and a.saldo is not null and a.retirado_el is null
       and a.formato not in ('ofx_sgml', 'ofx_xml') and a.saldo <> v_arch.saldo;
    if v_lotes is not null then
      v_avisos := v_avisos || to_jsonb(format('Al %s, %s; vale el del estado de cuenta del banco (%s, %s): un lote no es lo que dice el '
                                              'banco.', c.fecha_corte, v_lotes, coalesce(v_arch.nombre, 'el OFX'),
                                              case when v_tipo = 'tarjeta' then -v_arch.saldo else v_arch.saldo end));
    end if;
  end if;

  -- Lo que Edgar ya dijo de cada partida (clase y motivo), por su llave.
  select coalesce(jsonb_object_agg(coalesce(p.asiento_id::text || ':' || p.orden, p.movimiento_id::text, p.apertura_partida_id::text,
                                            p.id::text),
                                   jsonb_build_object('clase', p.clase, 'motivo', p.motivo)), '{}'::jsonb)
    into v_viejas
    from conciliacion_partidas p where p.conciliacion_id = c.id and p.motivo is not null;
  -- Y lo que Edgar ya dijo de una partida de la APERTURA que sigue en
  -- tránsito en la última conciliación CONFIRMADA de la cuenta (el cheque
  -- viejo que el proveedor no cobra): su clase y su motivo pasan a esta, con
  -- la fecha en que se dijo, mientras siga igual (lo mismo por llegar) y no
  -- pasen 90 días desde que se dijo por primera vez; después, o si cambió,
  -- se vuelve a pedir. Antes cada mes pedía otra vez lo mismo, sin enseñar
  -- lo que se había dicho.
  if c.tipo = 'normal' then
    select coalesce(jsonb_object_agg(x.ap, jsonb_build_object('clase', x.clase, 'motivo', x.motivo, 'monto', x.monto,
                                                              'en', x.fecha_corte, 'desde', x.desde)), '{}'::jsonb)
      into v_hereda
      from (select distinct on (p.apertura_partida_id) p.apertura_partida_id::text as ap, p.clase, p.motivo, p.monto, pc.fecha_corte,
                   (select min(c2.fecha_corte) from conciliaciones c2 join conciliacion_partidas p2 on p2.conciliacion_id = c2.id
                     where c2.cuenta = c.cuenta and c2.estado = 'confirmada' and c2.tipo = 'normal'
                       and p2.apertura_partida_id = p.apertura_partida_id and p2.motivo = p.motivo) as desde
              from conciliacion_partidas p
              join conciliaciones pc on pc.id = p.conciliacion_id
             where pc.cuenta = c.cuenta and pc.estado = 'confirmada' and pc.tipo = 'normal' and pc.fecha_corte < c.fecha_corte
               and p.lado = 'libro' and p.apertura_partida_id is not null and nullif(btrim(coalesce(p.motivo, '')), '') is not null
             order by p.apertura_partida_id, pc.fecha_corte desc) x
     where c.fecha_corte - x.desde <= 90;
  end if;

  if c.tipo = 'normal' then
    -- Las partidas nuevas contra las que ya estaban: solo se toca lo que
    -- cambió (lo igual se queda como está, sin rastro de más; lo que ya no
    -- está se borra y lo nuevo entra, cada uno con su fila en el
    -- historial). Se comparan por la huella de la fila entera.
    perform fn_banco_marca('conciliacion:' || c.id);
    with items as (
      select i.*,
             -- (lo heredado de la conciliación confirmada anterior: solo una
             -- partida de la apertura que falta por lo mismo)
             case when i.lado = 'libro' and i.apertura_partida_id is not null
                       and not (v_viejas ? i.apertura_partida_id::text)
                       and (v_hereda->i.apertura_partida_id::text->>'monto')::numeric = i.monto
                  then v_hereda->i.apertura_partida_id::text end as h
        from fn_conciliacion_items(c.cuenta, c.fecha_corte) i),
    nuevo as (
      select c.id as conciliacion_id, i.lado,
             case when i.lado = 'libro' and i.clase <> 'posible_duplicado'
                       and v_viejas ? coalesce(i.asiento_id::text || ':' || i.orden, i.apertura_partida_id::text)
                  then v_viejas->coalesce(i.asiento_id::text || ':' || i.orden, i.apertura_partida_id::text)->>'clase'
                  when i.h is not null and i.clase <> 'posible_duplicado' then i.h->>'clase'
                  else i.clase end as clase,
             i.asiento_id, i.orden, i.movimiento_id, i.apertura_partida_id, i.fecha, i.monto::numeric(14,2) as monto, i.descripcion,
             i.cheque,
             coalesce(v_viejas->coalesce(i.asiento_id::text || ':' || i.orden, i.movimiento_id::text, i.apertura_partida_id::text)->>'motivo',
                      i.h->>'motivo') as motivo,
             (c.fecha_corte - i.fecha)::int as dias, (i.lado = 'libro' and c.fecha_corte - i.fecha > 30) as alarma,
             i.explicacion
             || case when i.h is not null
                     then format(' Su motivo lo dijiste en la conciliación del %s (y vale hasta el %s, 90 días desde que lo dijiste '
                                 'por primera vez, el %s); si cambió algo, dilo otra vez (fn_conciliacion_partida).', i.h->>'en',
                                 (i.h->>'desde')::date + 90, i.h->>'desde')
                     else '' end as explicacion,
             i.pareja
        from items i),
    nk as (select n.*, md5(row(n.lado, n.clase, n.asiento_id, n.orden, n.movimiento_id, n.apertura_partida_id, n.fecha, n.monto,
                               n.descripcion, n.cheque, n.motivo, n.dias, n.alarma, n.explicacion, n.pareja)::text) as k
             from nuevo n),
    vk as (select p.id, md5(row(p.lado, p.clase, p.asiento_id, p.orden, p.movimiento_id, p.apertura_partida_id, p.fecha, p.monto,
                                p.descripcion, p.cheque, p.motivo, p.dias, p.alarma, p.explicacion, p.pareja)::text) as k
             from conciliacion_partidas p where p.conciliacion_id = c.id),
    borra as (delete from conciliacion_partidas p
               using vk
               where p.id = vk.id and not exists (select 1 from nk where nk.k = vk.k)
              returning p.id)
    insert into conciliacion_partidas (conciliacion_id, lado, clase, asiento_id, orden, movimiento_id, apertura_partida_id, fecha,
                                       monto, descripcion, cheque, motivo, dias, alarma, explicacion, pareja)
    select nk.conciliacion_id, nk.lado, nk.clase, nk.asiento_id, nk.orden, nk.movimiento_id, nk.apertura_partida_id, nk.fecha,
           nk.monto, nk.descripcion, nk.cheque, nk.motivo, nk.dias, nk.alarma, nk.explicacion, nk.pareja
      from nk
     where not exists (select 1 from vk where vk.k = nk.k);
    perform fn_banco_marca(null);
  end if;

  -- (Lo que bloquea: lo del banco sin su línea, y los posibles duplicados;
  -- lo que el libro tiene después por un mes cerrado cuenta en la
  -- identidad pero no bloquea.)
  select coalesce(sum(p.monto) filter (where p.lado = 'libro' and p.monto > 0), 0),
         coalesce(-sum(p.monto) filter (where p.lado = 'libro' and p.monto < 0), 0),
         coalesce(sum(p.monto) filter (where p.lado = 'banco'), 0),
         count(*) filter (where p.lado = 'banco' and p.clase = 'sin_casar'), count(*) filter (where p.lado = 'libro'),
         count(*) filter (where p.lado = 'libro' and c.fecha_corte - p.fecha > 30),
         count(*) filter (where p.clase = 'posible_duplicado'),
         count(*) filter (where p.lado = 'banco' and p.clase = 'sin_casar'
                            and exists (select 1 from movimientos_banco mm where mm.id = p.movimiento_id and mm.estado_motivo = 'nomina'))
    into v_dep, v_car, v_sb, v_nsb, v_ntr, v_nal, v_ndu, v_nnom
    from conciliacion_partidas p where p.conciliacion_id = c.id;
  -- (Ronda 4: las partidas de la apertura que el banco ya trajo y se
  -- casaron con otra cosa. En la de apertura, de sus propias partidas; en
  -- las de cada mes, las que fn_conciliacion_items marcó como posible
  -- duplicado. Frenan, como n_dudosas, y «falta» dice cuáles.)
  if c.tipo = 'apertura' then
    -- (ronda 4d: en un orden fijo —el texto—, como el de las del mes: antes
    -- salían en el orden en que las leía la consulta y «falta» cambiaba de
    -- una vez a otra sin que nada cambiara)
    select count(*), string_agg(x.texto, '; ' order by x.texto, x.partida, x.movimiento) into v_ndap, v_aptxt
      from fn_banco_apertura_casadas(c.cuenta, c.id) x;
    v_ndu := v_ndu + v_ndap;
  else
    select count(*), string_agg(x.texto, '; ' order by p.fecha)
      into v_ndap, v_aptxt
      from conciliacion_partidas p
      join fn_banco_apertura_casadas(c.cuenta, null) x on x.partida = p.apertura_partida_id
     where p.conciliacion_id = c.id and p.clase = 'posible_duplicado';
  end if;
  v_dif := case when v_banco is null then null else v_libros - (v_banco + v_dep - v_car - v_sb) end;
  -- Lo que pide su motivo escrito antes de confirmar: el saldo de arriba, y
  -- cada partida de la conciliación de APERTURA que lleva más de 30 días
  -- sin llegar (¿el depósito del 30-sep que nunca llegó? ¿el cheque que se
  -- clasificó otra vez?): fn_conciliacion_partida. Antes era solo una
  -- alarma y la conciliación se confirmaba con los libros por encima del
  -- banco.
  -- Y (esta versión) el ticket de una compra con tarjeta o débito, o una
  -- transferencia, que lleva más de 10 días en libros sin su movimiento del
  -- banco: la tarjeta postea en 1 a 3 días y el emisor acredita en 1 a 3.
  -- Así se confirmaba el gasto dos veces (el cargo con otro total que se
  -- clasificó, y su ticket «en circulación» para siempre) o el pago de la
  -- tarjeta puesto dos veces (uno desde cada estado de cuenta). Se dice qué
  -- pasó o por qué sigue (fn_conciliacion_partida), como las de la apertura.
  select count(*) filter (where p.apertura_partida_id is not null and p.alarma),
         count(*) filter (where p.asiento_id is not null and p.clase <> 'posible_duplicado' and c.fecha_corte - p.fecha > 10
                            and exists (select 1 from asientos a
                                         where a.id = p.asiento_id
                                           and (a.origen_tabla in ('recibos', 'cobros', 'prestamo_cuotas')
                                                or (a.origen_tabla = 'movimientos_banco' and a.procedencia->>'regla' like 'R3%')))
                            and not exists (select 1 from banco_casado_lineas cl
                                             where cl.asiento_id = p.asiento_id and cl.orden = p.orden and cl.vigente))
    into v_npa, v_npt
    from conciliacion_partidas p
   where p.conciliacion_id = c.id and p.lado = 'libro' and nullif(btrim(coalesce(p.motivo, '')), '') is null;
  -- (Ronda 4d) EL CONTROL: lo casado de su tramo (desde el corte de la
  -- última confirmada de la cuenta, o desde el corte de la apertura) cuyo
  -- lado del banco y cuyo lado del libro se contradicen sin su motivo
  -- escrito (fn_banco_criterio_casados; fn_banco_control lo pone en rojo):
  -- no se confirma con eso dentro. Se des-casa (con su motivo) o, si es
  -- correcto, se escribe su motivo (fn_banco_casar_con con {"casado": …}).
  if c.tipo = 'normal' then
    select count(*),
           string_agg(format('el del %s por %s «%s» (movimiento %s, casado %s): %s', x.fecha, x.monto, coalesce(x.descripcion, ''),
                             x.movimiento_id, x.casado_id, x.contradice), '; ' order by x.fecha, x.movimiento_id)
      into v_ncri, v_critxt
      from fn_banco_criterio_casados(c.cuenta,
                                     coalesce((select max(cc.fecha_corte) + 1 from conciliaciones cc
                                                where cc.cuenta = c.cuenta and cc.tipo = 'normal' and cc.estado = 'confirmada'
                                                  and cc.fecha_corte < c.fecha_corte), fn_puente_corte()),
                                     c.fecha_corte) x;
  end if;
  -- (14-dic-2026, C-D11) EL SALDO QUE SALIÓ DEL CORTE, con otros
  -- movimientos de esas fechas que los de su cálculo (llegó un cargo que no
  -- estaba, se dijo «es el mismo», Plaid quitó uno): el saldo escrito ya no
  -- es el que da el corte. Se dice, con el de ahora, y no se confirma hasta
  -- calcularlo otra vez (fn_conciliar con {"desde_corte": …}).
  if c.tipo = 'normal' and c.desde_corte is not null
     and c.saldo_statement is not distinct from (c.desde_corte->>'saldo_fin')::numeric then
    select count(*), coalesce(sum(t.monto), 0), md5(coalesce(string_agg(t.id::text || ':' || t.monto, ',' order by t.id), ''))
      into v_cn, v_cs, v_ch
      from fn_conciliacion_corte_tramo(c.cuenta, (c.desde_corte->>'corte')::date, c.fecha_corte) t;
    if v_ch is distinct from c.desde_corte->>'huella' then
      v_cvie := true;
      v_ctxt2 := format('el saldo del statement de esta conciliación salió del corte del %s con %s movimiento(s) del banco, y ahora el banco '
                        'trae %s de esas fechas (con ellos serían %s, no %s): calcula otra vez el saldo desde el corte',
                        c.desde_corte->>'corte', c.desde_corte->>'n', v_cn,
                        ((c.desde_corte->>'saldo_corte')::numeric
                         + case when c.desde_corte->>'tipo' = 'tarjeta' then -v_cs else v_cs end)::numeric(14,2),
                        c.saldo_statement);
      v_avisos := v_avisos || to_jsonb(upper(left(v_ctxt2, 1)) || substr(v_ctxt2, 2) || '.');
    end if;
  end if;
  v_npm := (case when v_sdif then 1 else 0 end) + v_npa + v_npt + v_ncri + (case when v_cvie then 1 else 0 end);
  -- (La partida de la apertura que sigue en tránsito y que el banco sí trajo
  -- ANTES del corte —el statement de la tarjeta cortó antes del 30-sep y lo
  -- de entre su corte y el 30 llega fechado en septiembre, ignorado—: se
  -- nombra con su movimiento y cómo casarla, en «falta».)
  select string_agg(format('la partida de la apertura «%s» del %s por %s la trajo el banco el %s, antes del corte (está ignorado): '
                           'cásala con él: select fn_banco_casar_con(%L, %L);', coalesce(p.descripcion, 'sin descripción'), p.fecha,
                           p.monto, mm.fecha, mm.id, jsonb_build_object('partida_apertura', p.apertura_partida_id)), '; '
                    order by p.fecha)
    into v_prev
    from conciliacion_partidas p
    join lateral (select x.* from movimientos_banco x
                   where x.cuenta = c.cuenta and x.estado = 'ignorado' and x.fecha < fn_puente_corte() and x.monto = p.monto
                     and x.duplicado is null
                     and not exists (select 1 from archivos_banco a where a.id = x.archivo_id and a.retirado_el is not null)
                     and coalesce(x.fecha_transaccion, x.fecha) >= p.fecha - 3
                     and (p.cheque is null or fn_banco_cheque_num(x.cheque, x.descripcion) is null
                          or fn_banco_cheque_num(x.cheque, x.descripcion) = nullif(ltrim(p.cheque, '0'), ''))
                   order by x.fecha, x.id limit 1) mm on true
   where p.conciliacion_id = c.id and p.lado = 'libro' and p.apertura_partida_id is not null;
  -- Lo ignorado que mueve dinero no está en ninguna partida: si hay, se
  -- dice (la diferencia puede ser eso).
  if c.tipo = 'normal' then
    select count(*), coalesce(sum(m.monto), 0) into v_nign, v_ign
      from movimientos_banco m
     where m.cuenta = c.cuenta and m.estado = 'ignorado' and m.monto <> 0 and m.fecha between fn_puente_corte() and c.fecha_corte
       and m.duplicado is distinct from 'es_el_mismo'
       -- (los de un archivo retirado no son de esta cuenta: ronda 4)
       and not exists (select 1 from archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null);
    if v_nign > 0 and v_ign <> 0 then
      v_avisos := v_avisos || to_jsonb(format('%s movimiento(s) ignorado(s) mueven %s en esta cuenta: la diferencia puede ser eso '
                                              '(lo que es de la empresa no se ignora: se clasifica).', v_nign, v_ign));
    end if;
  end if;
  -- Lo del banco sin su línea que YA está casado (con un asiento posterior
  -- al corte): no se «casa o clasifica» otra vez; se dice qué hacer con
  -- cada uno (ronda 4: la transferencia fechada después del corte de la
  -- confirmada de la otra cuenta, ver fn_banco_tr_fecha; o un papel con la
  -- fecha posterior a la del banco).
  select count(*),
         string_agg(case when x.conc_cuenta is not null
                         then format('la transferencia %s se fechó el %s por la conciliación confirmada de %s al %s, pero este estado '
                                     'de cuenta ya la trae: reabre aquella (fn_conciliacion_reabrir, con su motivo), des-casa el '
                                     'movimiento %s (fn_banco_descasar) y vuelve a casarla', x.numero, x.fecha_contable, x.conc_cuenta,
                                     x.conc_corte, coalesce(x.dueno, x.mov))
                         else format('el del %s por %s está casado con %s del %s: si su papel lleva mal la fecha, des-cásalo, '
                                     'corrígela y vuelve a casarlo', x.fecha, x.monto, x.numero, x.fecha_contable) end,
                    '; ' order by x.fecha, x.mov)
    into v_ncas, v_ctxt
    from (select p.fecha, p.monto, mm.id::text as mov, a.numero, a.fecha_contable,
                 coalesce(a.procedencia->'fecha_por'->>'cuenta',
                          substring(a.procedencia->>'fecha_nota' from 'confirmada de ([^ ]+) al ')) as conc_cuenta,
                 coalesce(a.procedencia->'fecha_por'->>'fecha_corte',
                          substring(a.procedencia->>'fecha_nota' from 'confirmada de [^ ]+ al ([0-9-]{10})')) as conc_corte,
                 (select bc.movimiento_id::text from banco_casados bc
                   where bc.asiento_id = a.id and bc.posteado and bc.deshecho_el is null limit 1) as dueno
            from conciliacion_partidas p
            join movimientos_banco mm on mm.id = p.movimiento_id and mm.estado <> 'pendiente'
            left join asientos a on a.id = mm.asiento_id
           where p.conciliacion_id = c.id and p.lado = 'banco' and p.clase = 'sin_casar') x;
  -- (y lo pendiente cuya propuesta dice que no se casa hasta reabrir otra
  -- conciliación: fn_banco_tr_fecha)
  select count(*) into v_nblq
    from conciliacion_partidas p
    join movimientos_banco mm on mm.id = p.movimiento_id and mm.estado = 'pendiente' and mm.propuesta ? 'bloqueo'
   where p.conciliacion_id = c.id and p.lado = 'banco' and p.clase = 'sin_casar';
  -- (Ronda 4: y lo pendiente cuyo ticket YA está subido y espera en la
  -- bandeja de los puentes de c3 —sin obra, con su regla en borrador, sin
  -- los 4 últimos…—: no se clasifica, se resuelve allí y casa solo. Antes
  -- decía «cásalos o clasifícalos», y clasificarlo metía el gasto dos veces
  -- en cuanto el ticket entraba.)
  select count(*),
         string_agg(format('el cargo del %s por %s (%s)', mm.fecha, mm.monto,
                           (select string_agg(format('el recibo %s, %s', t->>'recibo', coalesce(t->>'codigo', t->>'estado')), '; '
                                              order by t->>'recibo')
                              from jsonb_array_elements(case when jsonb_typeof(mm.propuesta->'tickets_bandeja') = 'array'
                                                             then mm.propuesta->'tickets_bandeja' else '[]'::jsonb end) t)),
                    '; ' order by mm.fecha, mm.id)
    into v_nbdj, v_bdjtxt
    from conciliacion_partidas p
    join movimientos_banco mm on mm.id = p.movimiento_id and mm.estado = 'pendiente'
                             and mm.propuesta->>'motivo' = 'ticket_en_bandeja'
   where p.conciliacion_id = c.id and p.lado = 'banco' and p.clase = 'sin_casar';
  v_sarch := case when v_arch.id is null then null when v_tipo = 'tarjeta' then -v_arch.saldo else v_arch.saldo end;
  -- (Ronda 4) LA DIFERENCIA DE LA CONCILIACIÓN DE APERTURA, en palabras de
  -- la apertura (aquí no hay archivos del banco ni ignorados que la
  -- expliquen). Si la apertura puso en esta cuenta más de una cuenta de
  -- QuickBooks (fn_banco_apertura_filas) y una de ellas es el registro que
  -- concilió QuickBooks (su saldo es el del statement más lo que está en
  -- tránsito), las otras son justo la diferencia: se nombran, y si son los
  -- Undeposited Funds, se dice que son depósitos en tránsito, uno por
  -- depósito, que casan solos con su depósito de octubre. Antes decía «algo
  -- del banco no está (un archivo que falta, un saldo mal escrito, un
  -- ignorado que mueve dinero)» y Edgar se quedaba parado en el primer
  -- paso del banco sin una pista.
  if c.tipo = 'apertura' and coalesce(v_dif, 0) <> 0 then
    with f as (select * from fn_banco_apertura_filas(c.cuenta)),
         reg as (select f.* from f where f.saldo = v_libros - v_dif order by f.uf, f.cuenta_qb limit 1),
         otras as (select f.* from f where not exists (select 1 from reg where reg.cuenta_qb = f.cuenta_qb))
    select case
             when (select count(*) from reg) = 1 and exists (select 1 from otras)
             then format('la diferencia es %s, y es justo lo que la apertura puso en %s además del registro del banco en QuickBooks '
                         '(«%s», %s): %s. %s', v_dif, c.cuenta, (select reg.cuenta_qb from reg), (select reg.saldo from reg),
                         (select string_agg(format('«%s» por %s', o.cuenta_qb, o.saldo), ', ' order by o.cuenta_qb) from otras o),
                         case when (select bool_or(o.uf) from otras o)
                              then 'Los Undeposited Funds son cobros que QuickBooks tenía recibidos y sin depositar al 30-sep: la '
                                   'conciliación de QuickBooks del banco no los trae (allí son otra cuenta). Son depósitos en tránsito: '
                                   'añádelos a las partidas de fn_conciliacion_apertura, uno por depósito, con su fecha y su monto (su '
                                   'lista en QuickBooks al 30-sep), y en octubre casan solos con su depósito. Si alguno no se va a '
                                   'depositar nunca (un saldo viejo de QuickBooks), es un error de la apertura: su partida va con '
                                   'clase «error» y su motivo, y se corrige con un ajuste a la apertura'
                              else 'Esa cuenta de QuickBooks no es el registro del banco: si es dinero en camino a este banco, son '
                                   'partidas en tránsito (una por movimiento, con su fecha y su monto); si no es de este banco, su '
                                   'mapeo está mal (fn_apertura_mapeo_qb, y fn_apertura con su motivo, c4)' end)
             when exists (select 1 from f where f.uf)
             then format('la diferencia es %s. La apertura puso en %s también %s: los cobros que QuickBooks tenía recibidos y sin '
                         'depositar al 30-sep, que su conciliación del banco no trae. Si no están en las partidas, añádelos como '
                         'depósitos en tránsito, uno por depósito con su fecha y su monto; y revisa el saldo del statement y las '
                         'demás partidas', v_dif, c.cuenta,
                         (select string_agg(format('«%s» por %s', x.cuenta_qb, x.saldo), ', ' order by x.cuenta_qb) from f x where x.uf))
             else format('la diferencia es %s: el saldo del statement, las partidas en tránsito y lo que la apertura trae en %s (%s%s) '
                         'no dicen lo mismo. Revisa el saldo del statement al 30-sep o antes (en una tarjeta, el de su último corte), '
                         'que estén todas las partidas de la conciliación de QuickBooks de esa fecha (cheques y cargos sin cobrar, en '
                         'negativo; depósitos sin acreditar, en positivo) y lo que QuickBooks tenía en esa cuenta', v_dif, c.cuenta,
                         v_libros,
                         coalesce(': ' || (select string_agg(format('«%s» por %s', x.cuenta_qb, x.saldo), ', ' order by x.cuenta_qb)
                                             from f x), '')) end
      into v_apdif;
  end if;
  -- (Ronda 4b) LA DIFERENCIA DE UN MES SIN LA CONCILIACIÓN DE APERTURA
  -- CONFIRMADA: lo que QuickBooks tenía en tránsito al 30-sep (los cheques
  -- sin cobrar, los depósitos sin acreditar) entra en las del mes solo desde
  -- la de apertura confirmada; sin ella, es justo la diferencia. Se dice eso
  -- —cuál falta y qué le falta— antes que «algo del banco no está». Antes
  -- octubre decía «la diferencia es 1950.00: algo del banco no está (un
  -- archivo que falta…)» y Edgar buscaba en el banco lo que era de la
  -- apertura.
  if c.tipo = 'normal' and coalesce(v_dif, 0) <> 0 then
    v_apest := fn_banco_apertura_estado(c.cuenta);
    if v_apest = 'sin_conciliar' then
      select nullif(btrim(coalesce(a.falta, '')), '') into v_apfal
        from conciliaciones a
       where a.cuenta = c.cuenta and a.tipo = 'apertura' and a.estado = 'abierta'
       order by a.calculada_el desc nulls last
       limit 1;
      v_apsin := case when found
                      then format('la diferencia es %s, y la conciliación de apertura de %s (lo que QuickBooks tenía en tránsito al 30-sep) '
                                  'no está confirmada: sin ella, sus cheques y depósitos en tránsito no entran en esta. Confírmala '
                                  'antes (fn_conciliacion_confirmar)%s; después, si sigue la diferencia, algo del banco no está (un '
                                  'archivo que falta, un saldo mal escrito, un ignorado que mueve dinero)', v_dif, c.cuenta,
                                  coalesce('; le falta: ' || v_apfal, ''))
                      else format('la diferencia es %s, y falta la conciliación de apertura de %s (lo que QuickBooks tenía en tránsito '
                                  'al 30-sep: los cheques sin cobrar y los depósitos sin acreditar): sin ella, no entran en esta. Hazla '
                                  '(fn_conciliacion_apertura, con el saldo del statement al 30-sep y sus partidas en tránsito) y '
                                  'confírmala; después, si sigue la diferencia, algo del banco no está (un archivo que falta, un saldo '
                                  'mal escrito, un ignorado que mueve dinero)', v_dif, c.cuenta) end;
    elsif v_apest = 'sin_apertura' then
      v_apsin := format('la diferencia es %s, y falta la apertura (el saldo de QuickBooks al 30-sep: fn_apertura, c4) y la conciliación '
                        'de apertura de %s: sin ellas, el libro no tiene el saldo con que empezó la cuenta. Postéala y concíliala '
                        '(fn_conciliacion_apertura) antes; después, si sigue la diferencia, algo del banco no está (un archivo que '
                        'falta, un saldo mal escrito, un ignorado que mueve dinero)', v_dif, c.cuenta);
    end if;
  end if;
  -- LO QUE FALTA para confirmarla, en palabras (y guardado: v_conciliacion
  -- lo enseña, ronda 4).
  v_falta := case when v_banco is null then 'el saldo del statement (fn_conciliar con p_saldo_statement)'
                  -- (13-nov-2026, Fase 11b: decía «débito(s) de nómina sin su
                  -- journal: espera el journal de nómina (f11) o…»; y abajo,
                  -- «su journal, f11 o fn_banco_nomina»)
                  when v_nsb > 0 and v_nnom = v_nsb
                  then format('%s movimiento(s) de nómina (Gusto) sin casar: se casan desde Contabilidad → Nómina → Cargos de '
                              'Gusto, con lo que su nómina dejó por pagar; o, si es del proveedor anterior, regístralo desde el SQL '
                              'Editor con fn_banco_nomina (no se clasifica a mano)', v_nsb)
                  when v_nsb > 0
                  then concat_ws('; ',
                         case when v_nsb - v_ncas > 0
                              then format('%s movimiento(s) del banco sin su línea en el libro: cásalos o clasifícalos%s%s%s',
                                          v_nsb - v_ncas,
                                          case when v_nnom > 0
                                               then format(' (%s de nómina: se casan desde Contabilidad → Nómina → Cargos de '
                                                           'Gusto; el del proveedor anterior, con fn_banco_nomina)', v_nnom)
                                               else '' end,
                                          case when v_nblq > 0
                                               then format(' (%s espera que reabras otra conciliación antes: lo dice su propuesta)',
                                                           v_nblq)
                                               else '' end,
                                          -- (ronda 4: el ticket ya subido que espera en la
                                          -- bandeja de los puentes)
                                          case when v_nbdj > 0
                                               then format(' (%s con su ticket YA subido, que espera en la bandeja de los puentes: %s. '
                                                           'Resuélvelo allí —lo que dice su motivo— y casa solo; clasificarlo metería el '
                                                           'gasto dos veces)', v_nbdj, v_bdjtxt)
                                               else '' end) end,
                         case when v_ncas > 0
                              then format('%s movimiento(s) del banco ya casados con un asiento posterior al corte (el libro los '
                                          'tiene después que el banco): %s', v_ncas, v_ctxt) end)
                  when coalesce(v_ndu, 0) > 0
                  then concat_ws('; ',
                         case when v_ndu - v_ndap > 0
                              then format('%s posible(s) duplicado(s): el ticket de un cargo que se clasificó antes de que llegara (el '
                                          'gasto estaría dos veces). Cámbialo por el ticket (fn_banco_casar_con) o di que es otra '
                                          'compra (fn_banco_duplicado)', v_ndu - v_ndap) end,
                         case when v_ndap > 0
                              then format('%s partida(s) de la apertura que el banco ya trajo y están casadas con otra cosa (el '
                                          'dinero estaría dos veces: en QuickBooks y otra vez ahora): %s', v_ndap, v_aptxt) end)
                  -- (C-D11: el saldo que salió del corte, con otros movimientos)
                  when v_dif <> 0 and v_cvie then format('la diferencia es %s: %s', v_dif, v_ctxt2)
                  when v_dif <> 0 and v_prev is not null
                  then format('la diferencia es %s: %s', v_dif, v_prev)
                  -- (ronda 4: la de apertura, en palabras de la apertura; ver arriba)
                  when v_dif <> 0 and c.tipo = 'apertura' and v_apdif is not null then v_apdif
                  -- (ronda 4b: la de un mes sin la de apertura confirmada; ver arriba)
                  when v_dif <> 0 and v_apsin is not null then v_apsin
                  when v_dif <> 0 then format('la diferencia es %s: algo del banco no está (un archivo que falta, un saldo '
                                              'mal escrito, un ignorado que mueve dinero)', v_dif)
                  when coalesce(v_npm, 0) > 0
                  then concat_ws('; ',
                         case when v_sdif and v_nsal > 1
                              then format('los archivos del banco al %s no dicen lo mismo (%s): retira el que no es '
                                          '(fn_banco_archivo_retirar, desde el SQL Editor), o escribe el saldo del statement y di por qué '
                                          'vale y con qué documento (fn_conciliacion_saldo, desde el SQL Editor)', c.fecha_corte, v_saltxt)
                              when v_sdif then format('el saldo escrito (%s) no es el del archivo del banco a esa fecha (%s): '
                                                      'escríbelo otra vez, o di por qué vale y con qué documento '
                                                      '(fn_conciliacion_saldo, desde el SQL Editor)', c.saldo_statement,
                                                      v_saltxt) end,
                         case when v_npa > 0
                              then format('%s partida(s) de la conciliación de apertura llevan más de 30 días sin llegar: ¿cuál '
                                          'es su movimiento? (cásalo con ella: fn_banco_casar_con) o di por qué sigue en tránsito '
                                          '(fn_conciliacion_partida, con su motivo)%s', v_npa,
                                          coalesce('. Y ' || v_prev, '')) end,
                         case when v_npt > 0
                              then format('%s ticket(s), cobro(s), cuota(s) o transferencia(s) llevan más de 10 días en libros '
                                          'sin su movimiento del banco (una tarjeta postea en 1 a 3 días, un pago se acredita en 1 '
                                          'a 3, un cheque se deposita en días, el prestamista cobra el día que toca): ¿un cargo con '
                                          'otro total que se clasificó (el gasto dos veces), un cobro o una cuota que llegó por otro '
                                          'monto, una transferencia puesta dos veces? '
                                          'Corrígelo, o di por qué sigue en tránsito (fn_conciliacion_partida, con su motivo)',
                                          v_npt) end,
                         -- (C-D11)
                         case when v_cvie then v_ctxt2 end,
                         -- (ronda 4d: EL CONTROL)
                         case when v_ncri > 0
                              then format('%s movimiento(s) casado(s) donde lo que dice el banco del otro lado y lo que dice el libro '
                                          'se contradicen, sin su motivo escrito: %s. Si está mal casado, des-cásalo '
                                          '(fn_banco_descasar, con su motivo) y cásalo con lo que es; si es correcto, escribe su '
                                          'motivo: select fn_banco_casar_con(''<movimiento>'', ''{"casado": "<su casado>"}'', '
                                          '''<por qué es correcto>'')', v_ncri, v_critxt) end) end;
  perform fn_banco_marca('conciliacion:' || c.id);
  update conciliaciones
     set saldo_libros = v_libros, saldo_banco = v_banco, archivo_id = v_arch.id,
         saldo_archivo = v_sarch,
         depositos_transito = v_dep, cargos_circulacion = v_car, sin_casar_banco = v_sb, n_sin_casar = v_nsb, n_transito = v_ntr,
         n_alarmas = v_nal, n_dudosas = v_ndu, n_pide_motivo = v_npm, diferencia = v_dif, calculada_el = clock_timestamp(),
         falta = v_falta
   where id = c.id;
  perform fn_banco_marca(null);

  -- Las partidas de conciliaciones anteriores de esta cuenta que el banco
  -- ya trajo: en cuál y con qué movimiento.
  if c.tipo = 'normal' then
    for r in select p.id, (select bc.movimiento_id from banco_casado_lineas bl
                             join banco_casados bc on bc.id = bl.casado_id and bc.deshecho_el is null
                            where bl.asiento_id = p.asiento_id and bl.orden = p.orden and bl.vigente limit 1) as mov
               from conciliacion_partidas p
               join conciliaciones pc on pc.id = p.conciliacion_id
              where pc.cuenta = c.cuenta and pc.fecha_corte < c.fecha_corte and pc.id <> c.id and p.lado = 'libro'
                and p.resuelta_en is null and p.asiento_id is not null
                and not exists (select 1 from conciliacion_partidas q
                                 where q.conciliacion_id = c.id and q.asiento_id = p.asiento_id and q.orden = p.orden)
    loop
      if r.mov is not null then
        perform fn_banco_marca('resolver:' || r.id);
        update conciliacion_partidas set resuelta_en = c.id, resuelta_por_movimiento = r.mov where id = r.id;
        perform fn_banco_marca(null);
      end if;
    end loop;
    for r in select p.id from conciliacion_partidas p
               join conciliaciones pc on pc.id = p.conciliacion_id
              where pc.cuenta = c.cuenta and pc.tipo = 'apertura' and p.lado = 'libro' and p.resuelta_en is null
                and p.resuelta_por_movimiento is not null
                and exists (select 1 from movimientos_banco mm where mm.id = p.resuelta_por_movimiento and mm.fecha <= c.fecha_corte)
    loop
      perform fn_banco_marca('resolver:' || r.id);
      update conciliacion_partidas set resuelta_en = c.id where id = r.id;
      perform fn_banco_marca(null);
    end loop;
  end if;

  select * into c from conciliaciones where id = p_conciliacion;
  return jsonb_strip_nulls(jsonb_build_object(
    'conciliacion', c.id, 'cuenta', c.cuenta, 'fecha_corte', c.fecha_corte, 'tipo', c.tipo, 'estado', c.estado,
    'saldo_libros', c.saldo_libros, 'saldo_statement', c.saldo_statement, 'saldo_archivo', c.saldo_archivo,
    'saldo_banco', c.saldo_banco, 'depositos_transito', c.depositos_transito, 'cargos_circulacion', c.cargos_circulacion,
    'sin_casar_banco', c.sin_casar_banco, 'n_sin_casar', c.n_sin_casar, 'n_transito', c.n_transito, 'n_alarmas', c.n_alarmas,
    'n_dudosas', c.n_dudosas, 'n_pide_motivo', c.n_pide_motivo, 'diferencia', c.diferencia,
    'lista_para_confirmar', c.saldo_banco is not null and c.diferencia = 0 and c.n_sin_casar = 0 and coalesce(c.n_dudosas, 0) = 0
                            and coalesce(c.n_pide_motivo, 0) = 0,
    'falta', v_falta,
    'avisos', case when jsonb_array_length(v_avisos) > 0 then v_avisos end));
end $$;
revoke execute on function public.fn_conciliacion_recalcular(uuid) from public, anon, authenticated, service_role;
-- ---------------------------------------------------------------------
-- fn_conciliar(cuenta, fecha_corte, saldo_statement) — «Cuadrar el mes»:
-- crea (o recalcula, si está abierta) la conciliación de esa cuenta a esa
-- fecha, con sus partidas y su diferencia. p_saldo_statement: el saldo
-- final del statement COMO LO DICE (un banco: lo que hay; una tarjeta: lo
-- que se debe, en positivo); sin él, el que ya escribió antes, o el del
-- archivo que traiga el saldo a esa misma fecha. Una confirmada no se
-- recalcula (MX008): se reabre con su motivo. La de la apertura (30-sep)
-- es fn_conciliacion_apertura. Y no va DETRÁS de la última confirmada de
-- la cuenta (MX008, y dice cuál reabrir): cada conciliación empieza donde
-- termina la anterior confirmada. Antes una fecha mal escrita (el 15 por el
-- 31) creaba una abierta que no se podía quitar y se llevaba los casados
-- de la confirmada del mes; la que ya quedó así se anula con su motivo
-- (fn_conciliacion_anular, desde el SQL Editor).
--   _rpc('fn_conciliar', { p_cuenta: '1010', p_fecha_corte: '2026-10-31', p_saldo_statement: '25310.44' })
-- (14-dic-2026, C-D11) DESDE EL CORTE: en vez del saldo, p_saldo_statement
-- puede traer {"desde_corte": {…}} (como texto: la llamada es la misma) con
-- lo que pide fn_conciliacion_corte: el estado de cuenta del corte
-- ({"archivo": "<id>"}) o su fecha y su saldo escritos ({"corte",
-- "saldo_corte"}), y "documento" si se quiere decir dónde está. Con
-- "solo_calcular": true no escribe nada ni pide candados: devuelve el
-- cálculo (con «puede» y «falta», también si la conciliación de esa fecha
-- ya está confirmada o va detrás de una confirmada), para enseñarlo antes.
-- Sin él, lo usa: el saldo del statement es el calculado, con su motivo y
-- su documento escritos (saldo_motivo, saldo_documento: no se piden
-- aparte) y el cálculo en desde_corte (provisional, hasta el statement
-- siguiente); si no se puede usar, MX008 con lo que falta. Devuelve lo de
-- siempre más «desde_corte» (el cálculo). Escribir después otro saldo, a
-- secas, quita el motivo, el documento y desde_corte; el mismo, no.
--   _rpc('fn_conciliar', { p_cuenta: '2100-2013', p_fecha_corte: '2026-11-30',
--                          p_saldo_statement: JSON.stringify({ desde_corte: { archivo: '…' } }) })
-- ---------------------------------------------------------------------
create or replace function public.fn_conciliar(p_cuenta text, p_fecha_corte date, p_saldo_statement text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  c      conciliaciones;
  v_id   uuid;
  v_s    numeric;
  v_ult  date;
  v_pide jsonb;
  v_calc jsonb;
  v_nota jsonb;
begin
  perform fn_banco_exigir_dueno();
  p_cuenta := fn_banco_cuenta_resolver(p_cuenta);
  if fn_banco_tipo_cuenta(p_cuenta) is null then
    raise exception using errcode = 'MX004',
      message = format('%s no es un banco ni una tarjeta de la empresa: no tiene estado de cuenta que conciliar.', coalesce(p_cuenta, 'nula'));
  end if;
  if p_fecha_corte is null or p_fecha_corte < fn_puente_corte() then
    raise exception using errcode = 'MX002',
      message = format('La fecha de corte va desde el %s; la del 30-sep es la conciliación de apertura (fn_conciliacion_apertura).',
                       fn_puente_corte());
  end if;
  -- (C-D11) {"desde_corte": {…}} en vez del saldo: ver arriba.
  if left(btrim(coalesce(p_saldo_statement, '')), 1) = '{' then
    begin
      v_pide := p_saldo_statement::jsonb -> 'desde_corte';
    exception when others then
      v_pide := null;
    end;
    if v_pide is null or jsonb_typeof(v_pide) <> 'object' then
      raise exception using errcode = '22023',
        message = 'Lo que llegó en vez del saldo del statement no se entiende: escribe el saldo, o pide el saldo desde el corte con el '
                  'estado de cuenta del corte (o su fecha y su saldo).';
    end if;
    if coalesce(v_pide->>'solo_calcular', 'false') = 'true' then
      -- SOLO CALCULAR: sin candados ni escribir nada. Lo que no dejaría
      -- usarlo después (la de esa fecha ya confirmada, o una confirmada
      -- más adelante) va en «falta».
      v_calc := fn_conciliacion_corte(p_cuenta, p_fecha_corte, v_pide);
      select * into c from conciliaciones x where x.cuenta = p_cuenta and x.fecha_corte = p_fecha_corte;
      select max(cc.fecha_corte) into v_ult from conciliaciones cc
       where cc.cuenta = p_cuenta and cc.estado = 'confirmada' and cc.tipo = 'normal' and cc.fecha_corte > p_fecha_corte;
      if c.estado = 'confirmada' or c.tipo = 'apertura' or v_ult is not null then
        v_calc := v_calc || jsonb_build_object('puede', false, 'falta', concat_ws('; ', v_calc->>'falta',
                    case when c.tipo = 'apertura' then 'esa es la conciliación de apertura'
                         when c.estado = 'confirmada'
                         then format('la conciliación de %s al %s ya está confirmada: para cambiar su saldo, se reabre con su motivo',
                                     p_cuenta, p_fecha_corte)
                         else format('la de %s al %s ya está confirmada, después de esta fecha: una conciliación no va detrás de la última '
                                     'confirmada', p_cuenta, v_ult) end));
      end if;
      return v_calc || jsonb_build_object('solo_calcular', true, 'conciliacion', c.id, 'estado', c.estado);
    end if;
  elsif p_saldo_statement is not null then
    v_s := fn_banco_saldo_texto(p_saldo_statement, 'El saldo del statement');
  end if;
  -- El candado del casado (lo que se mira no cambia mientras se concilia),
  -- y los casados cuyo papel se rehízo, al día.
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  perform fn_banco_sanar();
  select * into c from conciliaciones where cuenta = p_cuenta and fecha_corte = p_fecha_corte for update;
  if found and c.estado = 'confirmada' then
    raise exception using errcode = 'MX008',
      message = format('La conciliación de %s al %s ya está confirmada: no se recalcula. Si hay que rehacerla, se reabre con su '
                       'motivo (fn_conciliacion_reabrir).', p_cuenta, p_fecha_corte);
  end if;
  select cc.fecha_corte into v_ult from conciliaciones cc
   where cc.cuenta = p_cuenta and cc.estado = 'confirmada' and cc.tipo = 'normal' and cc.fecha_corte > p_fecha_corte
   order by cc.fecha_corte desc limit 1;
  if v_ult is not null then
    raise exception using errcode = 'MX008',
      message = format('La conciliación de %s al %s ya está confirmada, después del %s: una conciliación no va detrás de la última '
                       'confirmada (cada una empieza donde termina la anterior, y sus casados son de aquella). Si hay que rehacer '
                       'ese tramo, reabre la del %s (fn_conciliacion_reabrir, con su motivo) y concíliala otra vez%s.', p_cuenta,
                       v_ult, p_fecha_corte, v_ult,
                       case when c.id is not null
                            then format('; si esta fecha fue un error de dedo, anula la abierta del %s (fn_conciliacion_anular, '
                                        'desde el SQL Editor, con su motivo)', p_fecha_corte)
                            else ' (esta fecha, ¿un error de dedo? no se creó nada)' end);
  end if;
  -- (c.id, no «found»: la consulta de la última confirmada lo cambia)
  if c.id is not null and c.tipo = 'apertura' then
    raise exception using errcode = 'MX008', message = 'Esa es la conciliación de apertura: se rehace con fn_conciliacion_apertura.';
  end if;
  -- (C-D11) Desde el corte: el saldo es el calculado, con su motivo, su
  -- documento y el cálculo (provisional). Lo que no deja usarlo, MX008.
  if v_pide is not null then
    v_calc := fn_conciliacion_corte(p_cuenta, p_fecha_corte, v_pide);
    if not coalesce((v_calc->>'puede')::boolean, false) then
      raise exception using errcode = 'MX008',
        message = format('El saldo desde el corte no se puede usar todavía. Lo que falta: %s.', coalesce(v_calc->>'falta', 'el corte'));
    end if;
    v_s := (v_calc->>'saldo_fin')::numeric;
    v_nota := jsonb_build_object('tipo', v_calc->'tipo', 'corte', v_calc->'corte', 'saldo_corte', v_calc->'saldo_corte',
                                 'archivo', v_calc->'archivo', 'movimientos',
                                 (select coalesce(jsonb_agg(m - 'estado' order by n), '[]'::jsonb)
                                    from jsonb_array_elements(v_calc->'movimientos') with ordinality as x(m, n)),
                                 'n', v_calc->'n', 'suma', v_calc->'suma', 'efecto', v_calc->'efecto', 'saldo_fin', v_calc->'saldo_fin',
                                 'huella', v_calc->'huella', 'calculado_el', clock_timestamp());
  end if;
  if c.id is null then
    v_id := gen_random_uuid();
    perform fn_banco_marca('conciliacion:' || v_id);
    insert into conciliaciones (id, cuenta, fecha_corte, tipo, saldo_statement, saldo_motivo, saldo_documento, desde_corte)
    values (v_id, p_cuenta, p_fecha_corte, 'normal', v_s, v_calc->>'motivo', v_calc->>'documento', v_nota);
    perform fn_banco_marca(null);
  else
    v_id := c.id;
    if v_nota is not null then
      perform fn_banco_marca('conciliacion:' || v_id);
      update conciliaciones set saldo_statement = v_s, saldo_motivo = v_calc->>'motivo', saldo_documento = v_calc->>'documento',
                                desde_corte = v_nota
       where id = v_id;
      perform fn_banco_marca(null);
    elsif v_s is not null and v_s is distinct from c.saldo_statement then
      -- (otro saldo: el motivo y el documento del anterior ya no valen;
      -- C-D11: y si salía del corte, ya no sale)
      perform fn_banco_marca('conciliacion:' || v_id);
      update conciliaciones set saldo_statement = v_s, saldo_motivo = null, saldo_documento = null, desde_corte = null where id = v_id;
      perform fn_banco_marca(null);
    end if;
  end if;
  return fn_conciliacion_recalcular(v_id)
         || case when v_calc is not null then jsonb_build_object('desde_corte', v_calc - 'archivos') else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_conciliar(text, date, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_conciliar(text, date, text) to authenticated;
-- ---------------------------------------------------------------------
-- 4 · LA VISTA de las conciliaciones: la de la c6-banco.sql de hoy (su
--     sección 9), tal cual, con sus permisos (solo authenticated la lee:
--     el dueño ve, el equipo 0 filas). Se borra y se vuelve a crear (lleva
--     columnas nuevas al final): nada ajeno la lee (lo miró la sección 1).
-- ---------------------------------------------------------------------
drop view if exists public.v_conciliacion;

-- ---------------------------------------------------------------------
-- 9.5 · v_conciliacion — una por conciliación: la identidad (libros =
-- banco + en tránsito − solo en el banco) con sus cifras, su estado, quién
-- la confirmó (o reabrió, y por qué) y si ya se puede confirmar.
-- (14-dic-2026, C-D11) Y al final: por qué vale el saldo escrito
-- (saldo_motivo, saldo_documento) y, si salió del corte (desde_corte), el
-- cálculo con lo que dice HOY:
--   estado  provisional  nada lo confirma todavía;
--           confirmado   el statement siguiente (el primer saldo del banco
--                        después de esta fecha: un estado de cuenta OFX, o
--                        el corte de una conciliación posterior hecha
--                        desde su corte) menos lo que el banco trajo de
--                        aquí a él da este mismo saldo;
--           no_cuadra    da otro (fin_segun_siguiente): falta o sobra algo
--                        del banco en esas fechas, o el corte no era ese;
--           cambio       el banco ya no trae lo mismo del corte a esta
--                        fecha que cuando se calculó (n_ahora, saldo_ahora):
--                        hay que calcularlo otra vez (abierta) o reabrirla
--                        (confirmada).
--   texto   lo mismo, en llano, para la pantalla.
-- Lo del tramo se cuenta como fn_conciliacion_corte_tramo, en SQL llano
-- (la vista no llama a funciones del banco): si una cambia, la otra
-- también. Una conciliación provisional se confirma como cualquier otra;
-- si un mes se puede cerrar con ella lo dice el cierre (c9), no esto.
-- ---------------------------------------------------------------------
create view public.v_conciliacion with (security_invoker = true) as
select c.id                         as conciliacion_id,
       c.cuenta,
       cu.nombre                    as cuenta_nombre,
       c.fecha_corte,
       lpad(extract(year from c.fecha_corte)::int::text, 4, '0') || '-'
         || lpad(extract(month from c.fecha_corte)::int::text, 2, '0') as periodo,
       c.tipo,
       c.estado,
       c.saldo_libros,
       c.saldo_statement,
       c.saldo_archivo,
       c.saldo_banco,
       c.depositos_transito,
       c.cargos_circulacion,
       c.sin_casar_banco,
       c.n_transito,
       c.n_sin_casar,
       c.n_alarmas,
       c.n_dudosas,
       c.n_pide_motivo,
       c.diferencia,
       -- (lo mismo que exige fn_conciliacion_confirmar: también lo que pide
       -- su motivo —el saldo escrito que no es el del archivo, la partida
       -- de la apertura de más de 30 días, el ticket o la transferencia de
       -- más de 10—. Antes la vista no lo miraba: «lista» y «(cuadra)», y
       -- Confirmar fallaba; ronda 4.)
       (c.estado = 'abierta' and c.saldo_banco is not null and c.diferencia = 0 and c.n_sin_casar = 0
        and coalesce(c.n_dudosas, 0) = 0 and coalesce(c.n_pide_motivo, 0) = 0) as lista_para_confirmar,
       format('Libros %s = banco %s + en libros y no en el banco (%s − %s) − en el banco y no en libros (%s) %s',
              c.saldo_libros, coalesce(c.saldo_banco::text, '¿?'), c.depositos_transito, c.cargos_circulacion, c.sin_casar_banco,
              case when c.diferencia is null then '(falta el saldo del statement)'
                   when c.diferencia = 0 and (c.n_sin_casar > 0 or coalesce(c.n_dudosas, 0) > 0) and c.estado = 'abierta'
                   then '(cuadra, pero falta casar lo de abajo)'
                   when c.diferencia = 0 and coalesce(c.n_pide_motivo, 0) > 0 and c.estado = 'abierta'
                   then '(cuadra, pero falta su motivo)'
                   when c.diferencia = 0 then '(cuadra)'
                   else '(diferencia ' || c.diferencia || ')' end) as identidad,
       -- (lo que falta para confirmarla, en palabras: el de su último
       -- cálculo, como lo dijo fn_conciliar)
       case when c.estado = 'abierta' then c.falta end as falta,
       c.archivo_id,
       ar.nombre                    as archivo,
       c.motivo,
       c.calculada_el,
       c.creada_por,
       c.creada_el,
       c.confirmada_por,
       c.confirmada_el,
       c.hash_partidas,
       c.reabierta_por,
       c.reabierta_el,
       c.reabierta_motivo,
       c.saldo_motivo,
       c.saldo_documento,
       case when dc.es then
         jsonb_build_object(
           'tipo', c.desde_corte->'tipo', 'corte', dc.corte, 'saldo_corte', dc.sc, 'archivo', c.desde_corte->'archivo', 'n', c.desde_corte->'n',
           'efecto', c.desde_corte->'efecto', 'saldo_fin', dc.fin, 'movimientos', c.desde_corte->'movimientos',
           'calculado_el', c.desde_corte->'calculado_el',
           'estado', ex.estado, 'n_ahora', ah.n, 'saldo_ahora', (dc.sc + dc.sg * ah.suma)::numeric(14,2),
           'siguiente_al', sg.fecha, 'siguiente_saldo', sg.saldo, 'siguiente_de', sg.de,
           'fin_segun_siguiente', (sg.saldo - dc.sg * ms.suma)::numeric(14,2),
           'texto', case ex.estado
             when 'cambio'
             then format('El banco ya no trae lo mismo del %s al %s que cuando se calculó: eran %s movimiento(s) y ahora son %s; con ellos el '
                         'saldo sería %s, no %s. %s', dc.corte + 1, c.fecha_corte, c.desde_corte->>'n', ah.n,
                         (dc.sc + dc.sg * ah.suma)::numeric(14,2), dc.fin,
                         case when c.estado = 'confirmada' then 'Reabre la conciliación con su motivo y calcula otra vez desde el corte.'
                              else 'Calcula otra vez desde el corte.' end)
             when 'provisional'
             then format('Provisional: es el saldo del statement del %s (%s) más %s movimiento(s) del banco hasta el %s. Lo confirma el '
                         'statement siguiente cuando llegue.', dc.corte, dc.sc, c.desde_corte->>'n', c.fecha_corte)
             when 'confirmado'
             then format('Confirmado: %s dice %s al %s, y quitando lo que el banco trajo del %s a ese día da %s al %s, lo mismo que este '
                         'saldo.', sg.de, sg.saldo, sg.fecha, c.fecha_corte + 1, (sg.saldo - dc.sg * ms.suma)::numeric(14,2), c.fecha_corte)
             else format('No cuadra: %s dice %s al %s; quitando lo que el banco trajo del %s a ese día, al %s serían %s, y este saldo dice %s '
                         '(diferencia %s). Falta o sobra algo del banco en esas fechas, o el saldo del corte no era ese. %s', sg.de,
                         sg.saldo, sg.fecha, c.fecha_corte + 1, c.fecha_corte, (sg.saldo - dc.sg * ms.suma)::numeric(14,2), dc.fin,
                         ((sg.saldo - dc.sg * ms.suma) - dc.fin)::numeric(14,2),
                         case when c.estado = 'confirmada' then 'Si este saldo no era, reabre la conciliación con su motivo y hazla otra vez.'
                              else 'Míralo antes de confirmarla.' end) end)
       end                          as desde_corte
  from public.conciliaciones c
  join public.cuentas cu on cu.codigo = c.cuenta
  left join public.archivos_banco ar on ar.id = c.archivo_id
  -- (C-D11) el saldo que salió del corte, si es el escrito
  cross join lateral (select c.desde_corte is not null and jsonb_typeof(c.desde_corte) = 'object'
                             and c.saldo_statement is not distinct from (c.desde_corte->>'saldo_fin')::numeric as es,
                             (c.desde_corte->>'corte')::date as corte, (c.desde_corte->>'saldo_corte')::numeric as sc,
                             (c.desde_corte->>'saldo_fin')::numeric as fin,
                             case when c.desde_corte->>'tipo' = 'tarjeta' then -1 else 1 end as sg) dc
  -- (lo del tramo hoy: lo que cuenta fn_conciliacion_corte_tramo)
  left join lateral (select count(*) as n, coalesce(sum(m.monto), 0) as suma,
                            md5(coalesce(string_agg(m.id::text || ':' || m.monto, ',' order by m.id), '')) as huella
                       from public.movimientos_banco m
                      where dc.es and m.cuenta = c.cuenta and m.fecha > dc.corte and m.fecha <= c.fecha_corte
                        and m.duplicado is distinct from 'es_el_mismo'
                        and not exists (select 1 from public.archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null)
                        and not exists (select 1 from public.movimientos_banco_ids i
                                         where i.movimiento_id = m.id and i.id_externo like 'quitada:%')) ah on dc.es
  -- (el statement siguiente: el primer saldo del banco después de esta
  -- fecha, del estado de cuenta del banco o del corte de una conciliación
  -- posterior hecha desde su corte)
  left join lateral (select x.fecha, x.saldo, x.de
                       from (select a.saldo_al as fecha, (dc.sg * a.saldo)::numeric(14,2) as saldo,
                                    format('el estado de cuenta «%s»', coalesce(a.nombre, a.id::text)) as de, 1 as o,
                                    a.importado_el as t
                               from public.archivos_banco a
                              where dc.es and a.cuenta = c.cuenta and a.saldo is not null and a.saldo_al > c.fecha_corte
                                and a.retirado_el is null and a.formato in ('ofx_sgml', 'ofx_xml')
                             union all
                             select (cc.desde_corte->>'corte')::date, (cc.desde_corte->>'saldo_corte')::numeric(14,2),
                                    format('el statement del %s (el de la conciliación del %s)', cc.desde_corte->>'corte', cc.fecha_corte),
                                    2, cc.creada_el
                               from public.conciliaciones cc
                              where dc.es and cc.cuenta = c.cuenta and cc.id <> c.id and jsonb_typeof(cc.desde_corte) = 'object'
                                and (cc.desde_corte->>'corte')::date > c.fecha_corte) x
                      order by x.fecha, x.o, x.t desc
                      limit 1) sg on dc.es
  -- (lo que el banco trajo de esta fecha al statement siguiente)
  left join lateral (select coalesce(sum(m.monto), 0) as suma
                       from public.movimientos_banco m
                      where m.cuenta = c.cuenta and m.fecha > c.fecha_corte and m.fecha <= sg.fecha
                        and m.duplicado is distinct from 'es_el_mismo'
                        and not exists (select 1 from public.archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null)
                        and not exists (select 1 from public.movimientos_banco_ids i
                                         where i.movimiento_id = m.id and i.id_externo like 'quitada:%')) ms on sg.fecha is not null
  cross join lateral (select case when not dc.es then null
                                  when ah.huella is distinct from c.desde_corte->>'huella' then 'cambio'
                                  when sg.fecha is null then 'provisional'
                                  when sg.saldo - dc.sg * ms.suma = dc.fin then 'confirmado'
                                  else 'no_cuadra' end as estado) ex;

do $$
declare
  v_cols text;
begin
  revoke all on public.v_conciliacion from public, anon, authenticated, service_role;
  select string_agg(quote_ident(a.attname), ', ' order by a.attnum) into v_cols
    from pg_attribute a
   where a.attrelid = 'public.v_conciliacion'::regclass and a.attnum > 0 and not a.attisdropped and a.attacl is not null
     and exists (select 1 from aclexplode(a.attacl) e left join pg_roles r on r.oid = e.grantee
                  where e.grantee = 0 or r.rolname in ('anon', 'authenticated', 'service_role'));
  if v_cols is not null then
    execute format('revoke all (%s) on public.v_conciliacion from public, anon, authenticated, service_role', v_cols);
  end if;
  grant select on public.v_conciliacion to authenticated;
end $$;

-- ---------------------------------------------------------------------
-- 4b · LA VISTA de los saldos (v_banco_saldos): la de la c6-banco.sql de
--      hoy (su sección 9.4), tal cual. Lee cada conciliación entera
--      (c.*): con la columna nueva de las conciliaciones (desde_corte), la
--      c6 entera la rehace, y este arreglo también. Sin borrarla: sus
--      columnas no cambian, y sus permisos y su comentario se quedan.
--      (Integración del 14-dic: la primera versión de este arreglo no la
--      rehacía y la base quedaba distinta de la que deja la c6 entera.)
-- ---------------------------------------------------------------------
create or replace view public.v_banco_saldos with (security_invoker = true) as
with k as (
  select coalesce((select m.cuenta from public.mapeo_metodo_pago m where m.forma = 'efectivo' and m.cuenta is not null
                    order by m.confirmado_el desc nulls last limit 1), '1050') as caja,
         coalesce((select max(p.hasta) + 1 from public.periodos p where p.tipo = 'apertura'), date '2026-10-01') as corte,
         public.fn_fecha_miami(now()) as hoy),
cu as (
  select c.codigo as cuenta, c.nombre, cx.activa,
         case when left(c.codigo, 2) = '10' and c.tipo = 'activo' then 'banco' else 'tarjeta' end as tipo
    from public.cuentas c
    cross join k
    -- (activa y saldo_normal, leídas de la fila entera y no por su nombre,
    -- como en c4: una vista que nombra una columna le fija el tipo, y las
    -- pruebas 24 y 66 de c2 las reescriben por debajo de sus triggers
    -- para ver que c2 lo delata)
    cross join lateral (select (jsonb_path_query_first(to_jsonb(c), 'strict $.activa') #>> '{}')::boolean as activa,
                               jsonb_path_query_first(to_jsonb(c), 'strict $.saldo_normal') #>> '{}' as saldo_normal) cx
   where c.imputable and c.codigo <> k.caja
     and (   (left(c.codigo, 2) = '10' and c.tipo = 'activo' and cx.saldo_normal = 'debe' and c.regla_obra = 'prohibida')
          or (c.tipo = 'pasivo' and cx.saldo_normal = 'haber' and exists (select 1 from public.tarjetas t where t.cuenta = c.codigo)))
     and (cx.activa or exists (select 1 from public.movimientos_banco m where m.cuenta = c.codigo)))
select cu.cuenta,
       cu.nombre                                                   as cuenta_nombre,
       cu.tipo,
       cu.activa,
       sl.saldo                                                    as saldo_libros,
       case when cu.tipo = 'tarjeta' then -sl.saldo else sl.saldo end as saldo_libros_como_banco,
       ua.id                                                       as ultimo_archivo_id,
       ua.nombre                                                   as ultimo_archivo,
       ua.importado_el                                             as ultimo_importado_el,
       ua.saldo                                                    as saldo_banco,
       case when cu.tipo = 'tarjeta' then -ua.saldo else ua.saldo end as saldo_banco_como_banco,
       ua.saldo_al                                                 as saldo_banco_al,
       case when ua.saldo_al is not null
            then (select coalesce(sum(l.monto), 0) from public.asiento_lineas l join public.asientos a on a.id = l.asiento_id
                   where l.cuenta = cu.cuenta and a.fecha_contable <= ua.saldo_al) end as saldo_libros_al,
       pe.n                                                        as pendientes,
       pe.monto                                                    as pendientes_monto,
       pe.mas_viejo                                                as pendiente_mas_viejo,
       (select count(*) from public.movimientos_banco m where m.cuenta = cu.cuenta and m.estado = 'en_transito') as en_transito,
       uc.id                                                       as ultima_conciliacion_id,
       uc.fecha_corte                                              as ultima_conciliacion,
       uc.estado                                                   as ultima_conciliacion_estado,
       uc.diferencia                                               as ultima_conciliacion_diferencia,
       ucc.fecha_corte                                             as ultima_confirmada,
       k.hoy - coalesce(ucc.fecha_corte, k.corte - 1)              as dias_sin_conciliar,
       (coalesce(k.hoy - pe.mas_viejo > 30, false) or k.hoy - coalesce(ucc.fecha_corte, k.corte - 1) > 45
        or ms.periodo is not null)                                 as alarma,
       concat_ws('; ',
                 case when k.hoy - pe.mas_viejo > 30
                      then format('hay movimientos pendientes desde el %s (más de 30 días)', pe.mas_viejo) end,
                 case when k.hoy - coalesce(ucc.fecha_corte, k.corte - 1) > 45
                      then format('sin conciliación confirmada desde el %s', coalesce(ucc.fecha_corte, k.corte - 1)) end,
                 -- (ronda 4: el mes terminado y sin cerrar al que le faltan los
                 -- movimientos del final)
                 case when ms.periodo is not null
                      then format('sus archivos llegan al %s y %s terminó el %s sin cerrarse: antes de cerrarlo importa lo de esta '
                                  'cuenta hasta el %s%s', cb.hasta, ms.periodo, ms.hasta, ms.hasta,
                                  case when cu.tipo = 'tarjeta'
                                       then ' (la actividad reciente de la tarjeta en QFX: su statement siguiente trae lo mismo y no '
                                            'se duplica)'
                                       else '' end) end) as alarma_texto,
       -- (Ronda 4) HASTA DÓNDE LLEGAN SUS ARCHIVOS (el «hasta» del último, sin
       -- los retirados) y el primer mes terminado y sin cerrar que no
       -- alcanzan (desde que la cuenta trae archivos). Una tarjeta corta su
       -- statement a mitad de mes (la Blue el 7, la Gold el 22): lo de
       -- después, hasta el 31, llega con el statement siguiente, y si el mes
       -- se cierra antes entra el mes siguiente como tardío. Antes nada lo
       -- decía y octubre se cerraba sin las compras del 23 al 31 de la Gold.
       cb.hasta                                                    as cubierto_hasta,
       ms.periodo                                                  as mes_sin_cubrir
  from cu
  cross join k
  cross join lateral (select coalesce(sum(l.monto), 0)::numeric(14,2) as saldo from public.asiento_lineas l
                       where l.cuenta = cu.cuenta) sl
  -- (el último saldo que dijo el banco: el día más reciente, y ese día el
  -- del estado de cuenta del banco —un OFX— antes que un lote; ronda 4)
  left join lateral (select a.* from public.archivos_banco a
                      where a.cuenta = cu.cuenta and a.saldo is not null and a.saldo_al is not null and a.retirado_el is null
                      order by a.saldo_al desc, (a.formato in ('ofx_sgml', 'ofx_xml')) desc, a.importado_el desc limit 1) ua on true
  cross join lateral (select count(*) as n, coalesce(sum(m.monto), 0) as monto, min(m.fecha) as mas_viejo
                        from public.movimientos_banco m where m.cuenta = cu.cuenta and m.estado = 'pendiente') pe
  left join lateral (select c.* from public.conciliaciones c where c.cuenta = cu.cuenta
                      order by c.fecha_corte desc limit 1) uc on true
  left join lateral (select c.* from public.conciliaciones c where c.cuenta = cu.cuenta and c.estado = 'confirmada'
                      order by c.fecha_corte desc limit 1) ucc on true
  -- (hasta dónde llegan: el «hasta» de cada archivo vivo, o su saldo_al si
  -- es después —el saldo de ese día ya cuenta todo lo de antes—)
  left join lateral (select max(greatest(a.hasta, a.saldo_al)) as hasta, min(coalesce(a.desde, a.hasta, a.saldo_al)) as desde
                       from public.archivos_banco a
                      where a.cuenta = cu.cuenta and a.retirado_el is null) cb on true
  -- (el estado del mes, leído de la fila entera y no por su nombre, como
  -- activa arriba: la prueba 38 de c6 lo pide, por las de c2)
  left join lateral (select p.periodo, p.hasta from public.periodos p
                      where p.tipo = 'mes' and (jsonb_path_query_first(to_jsonb(p), 'strict $.estado') #>> '{}') = 'abierto'
                        and p.desde >= k.corte and p.hasta < k.hoy
                        and cb.hasta is not null and p.hasta > cb.hasta and p.hasta >= coalesce(cb.desde, p.hasta)
                      order by p.desde limit 1) ms on cu.activa;

-- ---------------------------------------------------------------------
-- 5 · LA MARCA y lo que un auditor lee: los de la c6-banco.sql de hoy (sus
--     secciones 0 y 13), tal cual.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026121405::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;

comment on view public.v_conciliacion              is 'c6: cada conciliación con su identidad, sus cifras y su estado; y (C-D11) por qué vale su saldo escrito y, si salió del corte de una tarjeta, si el statement siguiente lo confirma (desde_corte).';
comment on function public.fn_conciliar(text, date, text)           is 'c6: la conciliación de una cuenta a su fecha de corte, con sus partidas y su diferencia. (C-D11) Con {"desde_corte": …} en vez del saldo: el saldo del corte más lo que el banco trajo después (solo calcular, o usarlo con su motivo y su documento, provisional).';
comment on function public.fn_conciliacion_corte(text, date, jsonb) is 'c6 (C-D11): el saldo a una fecha desde el corte de un statement: el saldo del corte más lo que el banco trajo después, con cada movimiento, lo que no deja usarlo y el motivo y el documento que quedan escritos. Solo calcula; lo usa fn_conciliar.';
comment on function public.fn_conciliacion_corte_tramo(text, date, date) is 'c6 (C-D11): los movimientos de una cuenta que cuentan después de un corte y hasta una fecha (sin los dichos «es el mismo», los quitados ni los de un archivo retirado; con lo ignorado).';
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';

-- ---------------------------------------------------------------------
-- 6 · EL SELLO de las huellas del banco y de las del libro, como al final
--     de c6-banco.sql. Solo si algo cambió: pegado otra vez, todo está ya
--     como queda, y no se vuelve a sellar (ni la hora del sello cambia).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    perform set_config('mx_cd11.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql (arreglo C-D11 del 14-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 7 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     se para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_cd11.antes', true) = '2026121405';
  v_sello boolean := coalesce(current_setting('mx_cd11.sello', true), '') = 'si';
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_fin   date := (date_trunc('month', current_date) - interval '1 day')::date;
  v_cta   text := '2100-9994';
  v_r     jsonb;
  v_c     jsonb;
  v_arch  uuid;
  v_id    uuid;
  v_res   text;
  v_err   text;
  v_semb  text;
  v_qfx   text;
  v_n0    bigint;
begin
  if public.fn_banco_version() is distinct from 2026121405 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026121405.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la marca del banco 2026121405 (este arreglo ya estaba pegado): no se cambió nada'
                             else 'ok: la marca del banco pasó a 2026121405' end;
  -- la columna, las funciones y quién las llama
  if (select c.data_type from information_schema.columns c
       where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'desde_corte') is distinct from 'jsonb'
     or exists (select 1 from public.conciliaciones c where c.desde_corte is not null and not v_ya)
     or has_function_privilege('authenticated', 'public.fn_conciliacion_corte(text,date,jsonb)', 'execute')
     or has_function_privilege('anon', 'public.fn_conciliacion_corte(text,date,jsonb)', 'execute')
     or has_function_privilege('service_role', 'public.fn_conciliacion_corte(text,date,jsonb)', 'execute')
     or has_function_privilege('authenticated', 'public.fn_conciliacion_corte_tramo(text,date,date)', 'execute')
     or has_function_privilege('anon', 'public.fn_conciliacion_corte_tramo(text,date,date)', 'execute')
     or has_function_privilege('service_role', 'public.fn_conciliacion_corte_tramo(text,date,date)', 'execute')
     or exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef
                   and p.proname in ('fn_conciliacion_corte', 'fn_conciliacion_corte_tramo', 'fn_conciliacion_recalcular'))
     or not has_function_privilege('authenticated', 'public.fn_conciliar(text,date,text)', 'execute')
     or has_function_privilege('anon', 'public.fn_conciliar(text,date,text)', 'execute')
     or has_function_privilege('service_role', 'public.fn_conciliar(text,date,text)', 'execute')
     or not (select p.prosecdef from pg_proc p where p.oid = 'public.fn_conciliar(text,date,text)'::regprocedure)
     or not has_table_privilege('authenticated', 'public.v_conciliacion', 'select')
     or has_table_privilege('anon', 'public.v_conciliacion', 'select') or has_table_privilege('service_role', 'public.v_conciliacion', 'select')
     or (select count(*) from information_schema.columns c
          where c.table_schema = 'public' and c.table_name = 'v_conciliacion'
            and c.column_name in ('saldo_motivo', 'saldo_documento', 'desde_corte')) <> 3 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-D11 NO se aplicó, no se tocó nada: la conciliación no quedó como se espera (su columna nueva, sus '
                'funciones internas sin llamar desde fuera, «Cuadrar» con sus permisos de siempre y la vista con lo nuevo). Avisa.';
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: las conciliaciones ya guardaban de dónde salió un saldo del corte; el cálculo sigue sin poder llamarlo nadie desde fuera, y «Cuadrar» sigue siendo la misma, con sus permisos de siempre'
    else 'ok: las conciliaciones guardan ahora de dónde salió un saldo del corte (vacío en las que ya había: ninguna cambió); el cálculo no lo puede llamar nadie desde fuera, y «Cuadrar» sigue siendo la misma, con sus permisos de siempre' end;
  -- LA PRUEBA, con una tarjeta de prueba (se crea y se deshace al
  -- momento: no queda nada): su statement corta el día 21 del mes pasado
  -- con 1,000.17 que se debían, y lo de después (dos compras y una
  -- devolución) llega en un archivo de lo reciente hasta el último día:
  --   · solo calcular: 1,270.93 al fin de mes, y no guarda nada;
  --   · usarlo: la conciliación del fin de mes con ese saldo, su porqué y
  --     su documento, provisional;
  --   · un cargo de esas fechas que llega después: pide calcularlo otra
  --     vez (y no se confirma), y la conciliación dice «cambió».
  -- Si la base no deja crear la tarjeta de prueba, se dice y no se para:
  -- lo demás ya está comprobado.
  begin
    begin
      insert into public.cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
      values (v_cta, 'ZZ PRUEBA ARREGLO tarjeta', 'ZZ test card', 'pasivo', 'haber', true, 'prohibida', 'prohibida');
      perform public.fn_tarjeta_alta('9994', v_cta, 'ZZ PRUEBA ARREGLO tarjeta');
    exception
      when lock_not_available then raise;
      when others then
        v_semb := sqlstate || ': ' || left(sqlerrm, 200);
        raise exception using errcode = 'MXT11';
    end;
    v_qfx := concat_ws(E'\r\n', 'OFXHEADER:100', 'DATA:OFXSGML', 'VERSION:102', 'SECURITY:NONE', 'ENCODING:USASCII', 'CHARSET:1252',
               'COMPRESSION:NONE', 'OLDFILEUID:NONE', 'NEWFILEUID:NONE', '', '<OFX>',
               '<SIGNONMSGSRSV1><SONRS><STATUS><CODE>0<SEVERITY>INFO</STATUS><DTSERVER>' || to_char(v_fin, 'YYYYMMDD') || '120000[0:GMT]'
                 || '<LANGUAGE>ENG</SONRS></SIGNONMSGSRSV1>',
               '<CREDITCARDMSGSRSV1><CCSTMTTRNRS><TRNUID>1<STATUS><CODE>0<SEVERITY>INFO</STATUS><CCSTMTRS><CURDEF>USD'
                 || '<CCACCTFROM><ACCTID>000000000009994</CCACCTFROM>', '<BANKTRANLIST>', '%s', '</BANKTRANLIST>', '%s',
               '</CCSTMTRS></CCSTMTTRNRS></CREDITCARDMSGSRSV1>', '</OFX>', '');
    v_r := public.fn_banco_importar_ofx(format(v_qfx,
             concat_ws(E'\r\n', '<DTSTART>' || to_char(v_fin - 50, 'YYYYMMDD') || '120000[0:GMT]',
                       '<DTEND>' || to_char(v_fin - 9, 'YYYYMMDD') || '120000[0:GMT]',
                       '<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>' || to_char(v_fin - 30, 'YYYYMMDD') || '120000[0:GMT]<TRNAMT>-1000.17<FITID>ZZD11ARR1<NAME>ZZ PRUEBA ARREGLO COMPRA</STMTTRN>'),
             '<LEDGERBAL><BALAMT>-1000.17<DTASOF>' || to_char(v_fin - 9, 'YYYYMMDD') || '120000[0:GMT]</LEDGERBAL>'),
           v_cta, 'ZZ-PRUEBA-ARREGLO-corte.qfx');
    v_arch := (v_r->>'archivo')::uuid;
    perform public.fn_banco_importar_ofx(format(v_qfx,
              concat_ws(E'\r\n', '<DTSTART>' || to_char(v_fin - 8, 'YYYYMMDD') || '120000[0:GMT]',
                        '<DTEND>' || to_char(v_fin, 'YYYYMMDD') || '120000[0:GMT]',
                        '<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>' || to_char(v_fin - 7, 'YYYYMMDD') || '120000[0:GMT]<TRNAMT>-250.00<FITID>ZZD11ARR2<NAME>ZZ PRUEBA ARREGLO MADERERA</STMTTRN>',
                        '<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>' || to_char(v_fin - 4, 'YYYYMMDD') || '120000[0:GMT]<TRNAMT>-33.10<FITID>ZZD11ARR3<NAME>ZZ PRUEBA ARREGLO PEAJE</STMTTRN>',
                        '<STMTTRN><TRNTYPE>CREDIT<DTPOSTED>' || to_char(v_fin - 2, 'YYYYMMDD') || '120000[0:GMT]<TRNAMT>12.34<FITID>ZZD11ARR4<NAME>ZZ PRUEBA ARREGLO DEVOLUCION</STMTTRN>'),
              ''), v_cta, 'ZZ-PRUEBA-ARREGLO-reciente.qfx');
    v_n0 := (select count(*) from public.conciliaciones c where c.cuenta = v_cta);
    v_c := public.fn_conciliar(v_cta, v_fin, jsonb_build_object('desde_corte', jsonb_build_object('solo_calcular', true))::text);
    v_res := format('calcular=%s+%s:%s=%s:%s:%s', v_c->>'saldo_corte', v_c->>'n', v_c->>'efecto', v_c->>'saldo_fin', v_c->>'puede',
                    (select count(*) from public.conciliaciones c where c.cuenta = v_cta) - v_n0);
    v_c := public.fn_conciliar(v_cta, v_fin, jsonb_build_object('desde_corte', jsonb_build_object('archivo', v_arch))::text);
    v_id := (v_c->>'conciliacion')::uuid;
    v_res := v_res || (select format(' usar=%s:%s:%s:%s', c.saldo_statement,
                                     case when c.saldo_motivo like 'Saldo provisional desde el corte:%' then 't' else 'f' end,
                                     case when c.saldo_documento like '%ZZ-PRUEBA-ARREGLO-corte.qfx%' then 't' else 'f' end,
                                     coalesce((select v.desde_corte->>'estado' from public.v_conciliacion v where v.conciliacion_id = c.id), '-'))
                         from public.conciliaciones c where c.id = v_id);
    perform public.fn_banco_importar_ofx(format(v_qfx,
              concat_ws(E'\r\n', '<DTSTART>' || to_char(v_fin - 1, 'YYYYMMDD') || '120000[0:GMT]',
                        '<DTEND>' || to_char(v_fin, 'YYYYMMDD') || '120000[0:GMT]',
                        '<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>' || to_char(v_fin - 1, 'YYYYMMDD') || '120000[0:GMT]<TRNAMT>-12.34<FITID>ZZD11ARR5<NAME>ZZ PRUEBA ARREGLO TARDE</STMTTRN>'),
              ''), v_cta, 'ZZ-PRUEBA-ARREGLO-tarde.qfx');
    v_c := public.fn_conciliar(v_cta, v_fin, null);
    v_res := v_res || format(' tarde=%s:%s:%s', coalesce(v_c->>'n_pide_motivo', '-'),
                             case when v_c->>'avisos' like '%calcula otra vez el saldo desde el corte%' then 't' else 'f' end,
                             coalesce((select v.desde_corte->>'estado' || ':' || (v.desde_corte->>'saldo_ahora')
                                         from public.v_conciliacion v where v.conciliacion_id = v_id), '-'));
    raise exception using errcode = 'MXT11';
  exception
    when sqlstate 'MXT11' then null;
    when lock_not_available then
      raise exception using errcode = 'MX000',
        message = 'El arreglo C-D11 NO se aplicó, no se tocó nada: la app estaba usando lo que hace falta para la prueba en ese momento. '
                  'Vuelve a pegarlo en un minuto.';
    when others then
      v_err := sqlstate || ': ' || left(sqlerrm, 300);
  end;
  if v_err is not null
     or (v_semb is null and v_res is distinct from 'calcular=1000.17+3:270.76=1270.93:true:0 usar=1270.93:t:t:provisional tarde=1:t:cambio:1283.27')
     or exists (select 1 from public.cuentas c where c.codigo = v_cta) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: la prueba no salió como se espera (%s). Avisa.',
                       coalesce(v_err, v_res, 'no salió nada'));
  end if;
  v_filas := v_filas || case when v_semb is null
    then 'ok: probado con una tarjeta de prueba que se deshizo al momento: con el statement del corte (1,000.17) y lo que llegó después (dos compras y una devolución), el saldo al fin de mes sale 1,270.93; solo calcularlo no guardó nada; usarlo dejó la conciliación con ese saldo, su porqué y su documento, provisional; y un cargo de esas fechas que llegó después pidió calcularlo otra vez. Nada se registró en el libro, y no quedó nada'
    else format('ok: la base no dejó crear la tarjeta de prueba (%s), así que la prueba con ella no se hizo; lo demás quedó comprobado en sus funciones y permisos', v_semb) end;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-D11 NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  if v_ya is distinct from (not v_sello) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-D11 NO se aplicó, no se tocó nada: lo que había en la base no era ni el banco de antes ni el de este '
                'arreglo, tal cual (sus huellas cambiaron de una forma que no se espera). Pega la c6-banco.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format(case when v_ya then 'ok: ya tenía las huellas del banco (%s) y las del libro (%s) selladas con esto, y sus protecciones siguen en verde'
                                    else 'ok: las huellas del banco (%s) y las del libro (%s), selladas con lo de hoy, y sus protecciones en verde' end,
                               (select count(*) from public.fn_banco_huellas()), (select count(*) from public.fn_libro_huellas()));
  if current_setting('mx_cd11.foto', true) is distinct from (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, m.posible_duplicado_de, m.duplicado, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(concat_ws('~', c.id, c.estado, c.saldo_statement, c.saldo_motivo, c.saldo_documento, c.diferencia, c.hash_partidas, c.falta), '' order by c.id)), '') from public.conciliaciones c),
            (select count(*) from public.conciliacion_partidas),
            (select count(*) from public.cuentas),
            (select count(*) from public.tarjetas)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-D11 NO se aplicó, no se tocó nada: los movimientos del banco, sus cargas, los asientos o las '
                'conciliaciones no quedaron como estaban (¿alguien usaba la app en ese momento?). Vuelve a pegarlo en un minuto; si se '
                'repite, avisa.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los movimientos del banco y sus propuestas, las cargas, los asientos, las conciliaciones y sus partidas, las cuentas y las tarjetas siguen como estaban'::text;
  v_filas := v_filas || case when v_ya then 'ok: listo, ya estaba todo puesto'
                             else 'ok: listo. Publica la app nueva: en Contabilidad → Conciliar sale «¿Corta a mitad de mes?» (el saldo del corte más lo que pasó después)' end;
  perform set_config('mx_cd11.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cd11.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
