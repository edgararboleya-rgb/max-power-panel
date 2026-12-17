-- =====================================================================
-- Arreglo del 18-dic-2026 (C-F33, decirlo): DECIR QUIÉN PAGA POR UN CLIENTE
-- REHACE YA SUS DEMÁS DEPÓSITOS. Para la base que ya tiene pegado el lote
-- del 14-dic (el banco de la marca 2026121406). Se pega ENTERO en el SQL
-- Editor y se ejecuta (Run) de una vez. Pegarlo dos veces no cambia nada:
-- la segunda vez dice «ya tenía».
--
-- POR QUÉ. Cuando dices en la tarjeta de un depósito «este pagador es este
-- cliente», ese depósito trae al momento la factura de su cliente. Pero los
-- OTROS depósitos de ese pagador que ya esperaban seguían como estaban
-- hasta que tocabas «Casar otra vez».
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026121801),
-- sin volver a pegarla entera.
--   1. Al decirlo, los demás depósitos de ese pagador que esperan en el
--      banco rehacen su propuesta en ese mismo momento: lo de su cliente
--      por el monto exacto va primero, y la tarjeta lo dice. Ya no hace
--      falta «Casar otra vez» para ellos.
--   2. NO SE CASA NI SE REGISTRA NADA por decirlo: solo cambia lo que se te
--      propone. Para eso el motor del casado tiene un modo nuevo, «solo
--      proponer», que no casa nada; lo usa únicamente esto. Lo que casa
--      solo (el cruce exacto con el libro, las reglas fijas) sigue casando
--      cuando toca: al importar, al abrir un movimiento o con «Casar otra
--      vez», como siempre.
--   3. Con tope: hasta 12 depósitos y 2.5 segundos por vez. Si quedan más,
--      lo dice («quedan»), y con «Casar otra vez» lo traen.
--   4. Quitarlo («ya no») sigue como estaba.
--   5. La marca del banco sube a 2026121801 y sus huellas (y las del libro,
--      si hiciera falta) se sellan otra vez.
--   No toca ningún movimiento, asiento, factura ni cobro: lo guardado queda
--   como estaba. Cambia dos funciones del banco (el motor del casado y la de
--   decir quién paga) y la marca. Ninguna función nueva.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026121406 (o ya de la 2026121801, si se pega otra vez), sus
-- huellas y las del libro como las dejó su último pegado, y sus
-- protecciones en verde. Si no, se para con un error («NO se aplicó, no se
-- tocó nada»), y dice qué pegar antes. AL FINAL lo comprueba en la base
-- (pide al motor, en «solo proponer», la propuesta de los depósitos que
-- esperan, mira que no casó ni registró nada, y lo deshace al momento: no
-- queda nada) y enseña filas que empiezan por «ok:»; si algo no sale como
-- se espera, se para con un error y no queda nada hecho.
--
-- DESPUÉS: en Contabilidad → Bandeja, tocar «Casar otra vez» una vez (con
-- la marca nueva del banco, lo que espera se propone otra vez). La pantalla
-- de hoy sigue valiendo tal cual; la nueva, cuando se publique, dice
-- cuántos depósitos más lo traen.
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver   bigint;
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_nuevas int;
begin
  if to_regprocedure('public.fn_banco_version()') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026121406 and v_ver is distinct from 2026121801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: es para el banco de la marca 2026121406 (el de diciembre con el '
                       'lote del 14-dic entero), y esta base tiene el de la %s. %s', v_ver,
                       case when v_ver > 2026121801 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026121406
                            then 'Falta pegar antes los arreglos del banco del 14-dic (el último, 2026-12-14-pago-en-linea.sql, deja la '
                                 'marca 2026121406), y después este (o la c6-banco.sql de hoy, entera o en sus tres partes).'
                            else 'Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).' end);
  end if;
  if to_regprocedure('public.fn_banco_casar(uuid)') is null
     or to_regprocedure('public.fn_banco_casar_interno(text,date,uuid,boolean)') is null
     or to_regprocedure('public.fn_banco_pagador_alta(uuid,text,text)') is null
     or to_regprocedure('public.fn_banco_pagador_baja(uuid,text)') is null or to_regprocedure('public.fn_banco_sanar()') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: la base dice que tiene el banco de la marca %s, pero le falta algo de él '
                       '(una función que ese banco trae). Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).', v_ver);
  end if;
  if to_regprocedure('public.fn_banco_proponer_base(public.movimientos_banco,jsonb,jsonb,jsonb,jsonb)') is null
     or to_regprocedure('public.fn_banco_proponer(public.movimientos_banco,jsonb,jsonb,jsonb,jsonb)') is null
     or to_regprocedure('public.fn_banco_pagador_proponer(public.movimientos_banco,jsonb,jsonb)') is null
     or to_regprocedure('public.fn_banco_pagador_de(text)') is null
     or to_regprocedure('public.fn_banco_otro_lado(public.movimientos_banco)') is null
     or to_regprocedure('public.fn_banco_contexto_facturas()') is null or to_regprocedure('public.fn_banco_firma()') is null
     or to_regprocedure('public.fn_banco_contexto(boolean)') is null or to_regprocedure('public.fn_banco_procesador(text)') is null
     or to_regprocedure('public.fn_banco_opcion_motivo(jsonb)') is null or to_regprocedure('public.fn_banco_tipo_cuenta(text)') is null
     or to_regprocedure('public.fn_banco_norm(text)') is null or to_regprocedure('public.fn_puente_cuenta_mal(text)') is null
     or to_regprocedure('public.fn_banco_marca(text)') is null or to_regprocedure('public.fn_banco_guarda()') is null
     or to_regprocedure('public.fn_banco_huellas()') is null or to_regprocedure('public.fn_banco_huellas_calcular()') is null
     or to_regprocedure('public.fn_banco_huellas_sellar()') is null or to_regprocedure('public.fn_banco_control(text,text[])') is null
     or to_regprocedure('public.fn_libro_huellas()') is null or to_regprocedure('public.fn_libro_huellas_calcular()') is null
     or to_regprocedure('public.fn_libro_huellas_sellar(text)') is null or to_regprocedure('public.fn_verificar_cadena()') is null
     or to_regprocedure('public.es_dueno()') is null or to_regclass('public.movimientos_banco') is null
     or to_regclass('public.banco_pagadores') is null or to_regclass('public.facturas') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: la base dice que tiene el banco de la marca %s, pero le falta algo de él '
                       '(una función o una tabla que ese banco trae). Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).', v_ver);
  end if;
  if (select count(*) from information_schema.columns c
       where c.table_schema = 'public' and c.table_name = 'facturas' and c.column_name in ('pagada', 'cobrada_el', 'metodo_cobro')) <> 3 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: a la tabla de facturas le falta pagada, cobrada_el o metodo_cobro. Avisa.';
  end if;
  -- (la 2026121406 sin nada de este arreglo, o la 2026121801 con todo)
  v_nuevas := (select count(*) from pg_proc p
                where p.pronamespace = 'public'::regnamespace and p.proname in ('fn_banco_casar_interno', 'fn_banco_pagador_alta')
                  and position('mx_banco.solo_proponer' in p.prosrc) > 0);
  if (v_ver = 2026121406 and v_nuevas <> 0) or (v_ver = 2026121801 and v_nuevas <> 2) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: la marca del banco es %s pero %s de las dos funciones de este '
                       'arreglo: no es lo que deja ninguno de sus archivos. Pega la c6-banco.sql de hoy, entera.', v_ver,
                       case when v_nuevas = 0 then 'no tiene ninguna' else format('ya tiene %s', v_nuevas) end);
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
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: algo del banco cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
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
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: algo del libro cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: las protecciones del libro no están en verde, y eso va antes. '
                       'Avisa antes de pegar nada (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y que nada de lo guardado cambió)
  perform set_config('mx_f33a.antes', v_ver::text, true);
  perform set_config('mx_f33a.foto', (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, m.posible_duplicado_de, m.duplicado, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', f.id, f.monto, f.pagada, f.cobrado, f.cobrada_el, f.metodo_cobro, f.estado)), '' order by f.id)), '') from public.facturas f),
            (select count(*) || ':' || count(*) filter (where c.estado = 'vigente') from public.cobros c),
            (select count(*) from public.aplicaciones_cobro),
            (select count(*) || ':' || coalesce(md5(string_agg(concat_ws('~', c.id, c.estado, c.saldo_statement, c.diferencia, c.hash_partidas), '' order by c.id)), '') from public.conciliaciones c),
            (select count(*) from public.banco_pagadores),
            (select count(*) from public.cuentas)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LAS FUNCIONES: las de la c6-banco.sql de hoy (sus secciones 4 y 5),
--     tal cual, con sus mismos argumentos y permisos: el motor del casado
--     (con el modo «solo proponer») y decir quién paga por un cliente.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_casar_interno(p_cuenta text, p_desde date, p_mov uuid, p_proponer boolean default true)
returns jsonb
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
declare
  v_inicio  timestamptz := clock_timestamp();
  v_tope_ms int := least(4000, coalesce(case when current_setting('mx_banco.tope_ms', true) ~ '^[0-9]{1,7}$'
                                             then current_setting('mx_banco.tope_ms', true)::int end, 4000));
  v_tope_a  interval := make_interval(secs => v_tope_ms / 1000.0);
  v_tope_p  interval := make_interval(secs => v_tope_ms / 1000.0 + 1);
  v_tope_r  interval := make_interval(secs => v_tope_ms * 0.375 / 1000.0);
  v_hechas  int := 0;
  v_corte   date := fn_puente_corte();
  v_cuentas text[];
  v_cuentas_l text[];
  v_tipos   jsonb;
  v_pat_tr  text;
  v_pat_pt  text;
  v_pat_pr  text;
  v_pat_cd  text;
  v_u4      jsonb;
  v_aper    boolean;
  v_fmontos numeric[];
  v_uno     uuid[] := '{}';
  v_lcand   text[] := '{}';
  v_min     date;
  v_max     date;
  v_ronda   int := 0;
  v_hechos  int;
  v_completo boolean := true;
  v_sin_rehacer int := 0;
  v_sin_propuesta int := 0;
  r         record;
  m         movimientos_banco;
  m2        movimientos_banco;
  v_res     jsonb;
  v_clase   text;
  v_n_papel int := 0;
  v_n_cruce int := 0;
  v_n_grupo int := 0;
  v_n_cobros int := 0;
  v_n_aper  int := 0;
  v_n_trans int := 0;
  v_n_regla int := 0;
  v_n_llego int := 0;
  v_cands   jsonb := '{}'::jsonb;
  v_obras   jsonb := '{}'::jsonb;
  v_ctx     jsonb;
  v_mira    jsonb;
  v_otros   jsonb;
  v_prop    jsonb;
  v_antes   int;
  v_firma   jsonb;
  v_fmov    text;
  v_contras jsonb := '{}'::jsonb;
  v_aper_mov jsonb := '{}'::jsonb;
  v_rec     text;
  v_llego   jsonb := '{}'::jsonb;
  v_rep     text;
  v_rep_op  jsonb;
  v_fuerza  boolean;
  v_trf     jsonb;
  v_conc    text;
  -- (18-dic-2026, C-F33 alta) SOLO PROPONER: con un movimiento y el ajuste
  -- de la transacción mx_banco.solo_proponer en '1', el motor no casa nada
  -- (se salta lo rehecho y las rondas) y rehace la propuesta de ese
  -- movimiento solo si cambió su firma. Solo quita: nunca hace más
  v_solo_p  boolean := p_mov is not null and coalesce(current_setting('mx_banco.solo_proponer', true), '') = '1';
begin
  -- Un casado a la vez en todo el banco (ver arriba, los candados).
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  -- Primero, los casados cuyo papel se rehízo (fn_banco_sanar), y las
  -- partidas de la apertura que la tarjeta trajo antes del corte
  -- (fn_banco_apertura_previas: no esperan a que haya algo pendiente).
  if not v_solo_p then
    perform fn_banco_sanar();
  end if;
  if p_mov is null then
    v_n_aper := fn_banco_apertura_previas(p_cuenta);
  end if;
  select count(*) into v_antes
    from movimientos_banco x
   where x.estado = 'pendiente' and x.fecha >= v_corte
     and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta) and (p_desde is null or x.fecha >= p_desde);

  <<motor>>
  begin
    exit motor when v_antes = 0;
    -- Todas las cuentas con algo pendiente (una transferencia mira el otro
    -- estado de cuenta), el tipo de cada cuenta propia, y los descriptores
    -- de las transferencias.
    select array_agg(distinct x.cuenta) into v_cuentas
      from movimientos_banco x where x.estado = 'pendiente' and x.fecha >= v_corte;
    -- (Ronda 4d) Lo pendiente que un papel de c3 ya nombra (el cobro o la
    -- devolución que la app registró con su movimiento): solo R- lo casa,
    -- con su papel, y si EL CRITERIO lo frena, se propone. Ninguna otra
    -- regla lo junta con otra cosa: el asiento de ese papel ya tiene su
    -- dinero en el libro (casarlo con un pase lo pondría dos veces). Se
    -- pregunta en cada regla, movimiento por movimiento, por los índices de
    -- movimiento_id de cobros y devoluciones (sacarlo antes de todo lo
    -- pendiente costaba de 2 a 3 ms en cada «Casar» con un año de banco).
    -- Lo que casa con líneas del libro (R1, R2, los grupos, la apertura y
    -- las propuestas) mira solo las cuentas del alcance: una línea de una
    -- cuenta solo casa con un movimiento de esa misma cuenta, y lo mutuo de
    -- una línea se mira contra lo pendiente de SU cuenta (todo, no solo el
    -- alcance). Sin esto, casar una cuenta (o abrir un movimiento) recorría
    -- en cada ronda las líneas libres y lo pendiente de TODAS las cuentas:
    -- con un año de banco, un segundo por llamada aunque la cuenta tuviera
    -- tres movimientos.
    v_cuentas_l := case when p_mov is not null then array(select x.cuenta from movimientos_banco x where x.id = p_mov)
                        when p_cuenta is not null then array[p_cuenta]
                        else v_cuentas end;
    select coalesce(jsonb_object_agg(c.codigo, fn_banco_tipo_cuenta(c.codigo)), '{}'::jsonb) into v_tipos
      from cuentas c
     -- (solo las que pueden serlo, un banco 10xx o una tarjeta dada de alta,
     -- pasan por la función: «case» decide el orden)
     where case when left(c.codigo, 2) = '10' or exists (select 1 from tarjetas t where t.cuenta = c.codigo)
                then fn_banco_es_propia(c.codigo) else false end;
    select d.patron into v_pat_tr from banco_descriptores d where d.clave = 'transferencia';
    select d.patron into v_pat_pt from banco_descriptores d where d.clave = 'pago_tarjeta';
    select d.patron into v_pat_pr from banco_descriptores d where d.clave = 'pago_recibido';
    select d.patron into v_pat_cd from banco_descriptores d where d.clave = 'cheque_devuelto';
    -- Los 4 últimos de cada tarjeta de la empresa, por su cuenta: el pago de
    -- una tarjeta que el banco describe con ellos («PAYMENT TO CARD ENDING
    -- 2013») también dice a qué tarjeta va.
    select coalesce(jsonb_object_agg(x.cuenta, x.u4), '{}'::jsonb) into v_u4
      from (select t.cuenta, jsonb_agg(distinct t.ultimos4) as u4 from tarjetas t where t.ultimos4 ~ '^[0-9]{4}$' group by t.cuenta) x;
    -- ¿Hay partidas de la apertura todavía sin llegar en estas cuentas? (Casi
    -- siempre no: solo octubre y noviembre de 2026.)
    v_aper := exists (select 1 from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                       where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null
                         and pa.resuelta_por_movimiento is null and c.cuenta = any (v_cuentas_l));

    <<rondas>>
    loop
      -- (18-dic-2026, C-F33 alta: solo proponer no casa nada)
      exit rondas when v_solo_p;
      v_ronda := v_ronda + 1;
      v_hechos := 0;

      -- R- · El papel ya nombra al movimiento (un cobro o una devolución
      -- registrados con su movimiento_id).
      for r in
        select distinct on (mm.id) mm.id as mov, x0.clase, x0.ref, x0.asiento,
               (select jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by l.orden)
                  from asiento_lineas l
                 where l.asiento_id = x0.asiento and l.cuenta = mm.cuenta
                   and not exists (select 1 from banco_casado_lineas cl
                                    where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)) as lineas,
               (select coalesce(sum(l.monto), 0)
                  from asiento_lineas l
                 where l.asiento_id = x0.asiento and l.cuenta = mm.cuenta
                   and not exists (select 1 from banco_casado_lineas cl
                                    where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)) as suma,
               mm.monto
          from (select 1 as o, 'cobro'::text as clase, c.id::text as ref, c.contabilizado_en as asiento, c.movimiento_id as mid
                  from cobros c where c.movimiento_id is not null and c.estado = 'vigente' and c.contabilizado_en is not null
                union all
                select 2, 'devolucion', d.id::text, d.contabilizado_en, d.movimiento_id
                  from cobros_devoluciones d where d.movimiento_id is not null and d.contabilizado_en is not null) x0
          join movimientos_banco mm on mm.id::text = x0.mid
         where mm.estado = 'pendiente' and mm.fecha >= v_corte
           and (p_mov is null or mm.id = p_mov) and (p_cuenta is null or mm.cuenta = p_cuenta) and (p_desde is null or mm.fecha >= p_desde)
           and (mm.posible_duplicado_de is null or mm.duplicado = 'no_es_el_mismo')
         order by mm.id, x0.o
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        -- (Ronda 4d) EL CRITERIO, también aquí: el cobro que la app (c3,
        -- fn_cobro_registrar con su movimiento) dice que es este depósito no
        -- casa solo si el banco dice que viene de una cuenta de la empresa o
        -- de la personal de Edgar (solo un depósito que dice transferencia
        -- puede nombrarlas): se propone, con su motivo. Antes casaba solo
        -- («R2 el cobro dice este movimiento») y el pase de Chase quedaba
        -- como el cobro de la factura #1103.
        if r.clase = 'cobro' then
          select * into m from movimientos_banco where id = r.mov;
          if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false) then
            continue when fn_banco_criterio_libro(m, r.asiento, 'cobro')->>'contradice' is not null;
          end if;
        end if;
        if r.lineas is not null and r.suma = r.monto then
          perform fn_banco_casar_lineas(r.mov, r.clase, r.ref, r.asiento, r.lineas,
                                        case r.clase when 'cobro' then 'R2 el cobro dice este movimiento'
                                                     else 'R9 la devolución dice este movimiento' end, true, false);
          v_n_papel := v_n_papel + 1;
          v_hechos := v_hechos + 1;
        end if;
      end loop;

      -- (El reloj, ANTES de cada regla: una consulta que ya empezó no se
      -- corta, y con la bandeja atrasada cada una cuenta.)
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- R1 / R2 · El cruce exacto y MUTUO con una línea del libro, en su
      -- ventana (fn_banco_ventana, 'fuerte').
      for r in
        with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                   and (p_desde is null or f.fecha >= p_desde)) as al,
                             v_tipos->>f.cuenta as tipo
                        from fn_banco_pool(v_cuentas_l) f),
             lin as (select * from fn_banco_lineas_libres(v_cuentas_l, (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 60
                                                                          from pool x))),
             cand as (select p.id as mov, p.fecha, p.al, l.asiento_id, l.orden, l.origen_tabla, l.origen_id, l.tr, l.fdoc,
                             fn_banco_ventana(p.fecha, p.ftx, p.cheque, l.fdoc, l.monto, l.tr, p.tipo, v_tipos->>l.tr_otra, l.texto) as v,
                             coalesce(p.cheque ~ '^[0-9]+$' and ltrim(p.cheque, '0') <> ''
                                      and coalesce(l.texto, '') ~* ('(^|[^0-9])0*' || ltrim(p.cheque, '0') || '([^0-9]|$)'), false) as num
                        from pool p
                        join lin l on l.cuenta = p.cuenta and l.monto = p.monto and l.fdoc between p.fecha - 60 and p.fecha + 10
                       where not (l.origen_tabla = 'cobros'
                                  and exists (select 1 from cobros c
                                               where c.id = (case when l.origen_tabla = 'cobros' then l.origen_id::uuid end)
                                                 and c.movimiento_id is not null and c.movimiento_id <> p.id::text))
                         and not (l.origen_tabla = 'cobros_devoluciones'
                                  and exists (select 1 from cobros_devoluciones d
                                               where d.id = (case when l.origen_tabla = 'cobros_devoluciones' then l.origen_id::uuid end)
                                                 and d.movimiento_id is not null and d.movimiento_id <> p.id::text))
                         and not (l.origen_tabla = 'prestamo_cuotas'
                                  and exists (select 1 from prestamo_cuotas q
                                               where q.id = (case when l.origen_tabla = 'prestamo_cuotas' then l.origen_id::uuid end)
                                                 and q.movimiento_id is not null and q.movimiento_id <> p.id))
                         -- (lo que Edgar des-casó no vuelve a casar solo: lo elige él)
                         and not exists (select 1 from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id
                                          where bc.movimiento_id = p.id and bc.deshecho_el is not null
                                            and bl.asiento_id = l.asiento_id and bl.orden = l.orden)),
             -- (Ronda 5) Las CUOTAS DE UN MISMO PRÉSTAMO registradas antes
             -- que el banco (una semanal: varias por el mismo monto a 7
             -- días, y la ventana fuerte de cada cargo, de 7 días antes a 3
             -- después, abarca dos): de cada movimiento, su cuota más
             -- cercana en fecha; de cada cuota, su cargo más cercano. Así el
             -- cargo del 19 casa solo con la cuota del 19. Antes ninguno
             -- casaba (dos candidatas cada uno: nm, nl ≠ 1) y la bandeja
             -- ofrecía primero la del 12.
             -- (Ronda 5b) La cercanía es un COSTE: un día de retraso del
             -- banco cuesta 1 (el prestamista cobra el día que toca y el
             -- banco lo postea después) y un día de adelanto 3 (raro: el
             -- vencimiento en fin de semana); un EMPATE (dos cargos a lo
             -- mismo de una cuota, dos cuotas de un cargo: rank, no
             -- row_number) no casa solo —los dos se quedan y nm o nl ≠ 1—; y
             -- a un período o más de la cuota (5 días en una semanal) no
             -- casa solo: es igual de probable que sea la cuota siguiente,
             -- todavía sin registrar. Antes el empate lo decidía el uuid y
             -- el cargo del día 7 casaba con la cuota del 9 y no con la del 2.
             cvq as (select c.*, q.prestamo_id as prestamo,
                            greatest(3, 25 * 12 / p.cuotas_al_anio) as dias,
                            case when c.fdoc <= c.fecha then (c.fecha - c.fdoc) else 3 * (c.fdoc - c.fecha) end as coste
                       from cand c
                       left join prestamo_cuotas q on c.origen_tabla = 'prestamo_cuotas'
                                                  and q.id = (case when c.origen_id ~ '^[0-9a-fA-F-]{36}$' then c.origen_id::uuid end)
                       left join prestamos p on p.id = q.prestamo_id
                      where c.v is not null),
             cv as (select x.* from (select c.*,
                                            rank() over (partition by c.mov, c.prestamo order by c.coste) as rq_m,
                                            rank() over (partition by c.asiento_id, c.orden order by c.coste) as rq_l
                                       from cvq c) x
                     where x.prestamo is null or (x.rq_m = 1 and x.rq_l = 1 and x.fecha - x.fdoc < x.dias)),
             cc as (select c.*, count(*) over (partition by c.mov) as nm, count(*) filter (where c.num) over (partition by c.mov) as nmn,
                           count(*) over (partition by c.asiento_id, c.orden) as nl,
                           count(*) filter (where c.num) over (partition by c.asiento_id, c.orden) as nln
                      from cv c)
        select cc.mov, cc.fecha, cc.asiento_id, cc.orden, cc.origen_tabla, cc.origen_id, cc.tr
          from cc
         where cc.al and cc.v = 'fuerte'
           and case when cc.nmn > 0 then cc.num and cc.nmn = 1 else cc.nm = 1 end
           and case when cc.nln > 0 then cc.num and cc.nln = 1 else cc.nl = 1 end
         order by cc.fecha, cc.mov
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        v_clase := fn_banco_clase_de(r.asiento_id);
        -- (ronda 4d: lo que un cobro o una devolución de c3 ya nombra, solo
        -- con su papel: ver arriba)
        continue when v_clase not in ('cobro', 'devolucion')
                      and (exists (select 1 from cobros c where c.movimiento_id = r.mov::text and c.estado = 'vigente')
                           or exists (select 1 from cobros_devoluciones d where d.movimiento_id = r.mov::text));
        -- (Ronda 4c) EL CRITERIO: la línea de una transferencia ya posteada
        -- casa sola solo si este movimiento y el que la posteó no se
        -- contradicen y los dos lo confirman (fn_banco_lados_linea); y un
        -- depósito que nombra una cuenta de la empresa por su número no casa
        -- solo con un cobro (no es el cobro de un cliente). Los dos se
        -- proponen. Antes, con «Desde 1010» pulsado en la reserva, el pase de
        -- Chase a la cuenta personal de Edgar casaba solo con esa línea, y la
        -- distribución quedaba como un pase 1010 → 1030.
        if v_clase = 'transferencia' then
          select * into m from movimientos_banco where id = r.mov;
          continue when not coalesce((fn_banco_lados_linea(m, r.asiento_id)->>'solas')::boolean, false);
        elsif v_clase = 'cobro' then
          -- (solo un depósito que dice transferencia puede nombrar una cuenta:
          -- los demás no se miran; ronda 4d: con EL CRITERIO contra el libro,
          -- también la cuenta personal de Edgar)
          select * into m from movimientos_banco where id = r.mov;
          if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false) then
            continue when fn_banco_criterio_libro(m, r.asiento_id, 'cobro')->>'contradice' is not null;
          end if;
        elsif v_clase = 'cuota_prestamo' then
          -- (Ronda 5b) La cuota registrada antes que el banco casa sola solo
          -- con el cargo de SU prestamista (el descriptor del préstamo, si lo
          -- tiene) y con EL CRITERIO (como lo demás del libro): un cargo de
          -- otro por el mismo monto en su ventana se propone, no casa. Antes
          -- casaba (un tercero contra una deuda no se contradice).
          select * into m from movimientos_banco where id = r.mov;
          continue when exists (select 1 from prestamo_cuotas qq join prestamos pp on pp.id = qq.prestamo_id
                                 where qq.id = (case when r.origen_id ~ '^[0-9a-fA-F-]{36}$' then r.origen_id::uuid end)
                                   and pp.descriptor is not null
                                   and not (btrim(coalesce(m.desc_norm, '') || ' ' || coalesce(fn_banco_norm(m.memo), '')) ~* pp.descriptor));
          continue when not coalesce((fn_banco_criterio_libro(m, r.asiento_id, v_clase)->>'solas')::boolean, false);
        elsif v_clase not in ('recibo', 'devolucion') then
          -- (Ronda 4d) UN ASIENTO ESCRITO A MANO (fn_postear desde el SQL
          -- Editor), la cuota ya registrada, lo que sea que ya estaba en el
          -- libro: casa solo solo si lo que dice el banco del otro lado y lo
          -- que dice el asiento no se contradicen y el banco lo confirma
          -- (fn_banco_criterio_libro). Lo coherente sigue igual: la cuenta
          -- personal de Edgar contra un asiento a 2900/3100/3200/1130, un
          -- tercero contra su cobro, el prestamista contra su deuda. Antes R1
          -- casaba solo cualquier asiento por el cruce exacto: el pase a mano
          -- 1010 → 1030 con el dinero que el banco decía venir de la cuenta
          -- personal de Edgar, el pago a mano de la Gold con el pago a una
          -- tarjeta ····5555 que nadie conocía, y las aportaciones a mano con
          -- el cheque de un cliente y con el pase desde la reserva.
          select * into m from movimientos_banco where id = r.mov;
          continue when not coalesce((fn_banco_criterio_libro(m, r.asiento_id, v_clase)->>'solas')::boolean, false);
        end if;
        if v_clase = 'transferencia' then
          -- (Si casarlo rehace el asiento dentro de una conciliación
          -- confirmada, no casa solo: se propone, con qué reabrir.)
          continue when fn_banco_transferencia_bloqueo(r.mov, r.asiento_id) is not null;
          perform fn_banco_casar_transferencia(r.mov, r.asiento_id, r.orden, 'R3 la otra mitad de la transferencia (en su ventana)',
                                               true);
        else
          perform fn_banco_casar_lineas(
            r.mov, v_clase,
            case when v_clase in ('recibo', 'cobro', 'devolucion', 'cuota_prestamo') then r.origen_id
                 else (select a.numero from asientos a where a.id = r.asiento_id) end,
            r.asiento_id, jsonb_build_array(jsonb_build_object('asiento_id', r.asiento_id, 'orden', r.orden)),
            case v_clase when 'recibo' then 'R1 tarjeta o débito = recibo (mismo monto, en la ventana de la compra)'
                         when 'cobro' then 'R2 depósito = cobro (mismo monto, fecha cercana)'
                         when 'devolucion' then 'R9 devolución = su línea del banco'
                         when 'cuota_prestamo' then 'R8 la cuota ya registrada'
                         else 'R1 cruce exacto con el libro (mismo monto, en su ventana)' end,
            true, false);
        end if;
        v_n_cruce := v_n_cruce + 1;
        v_hechos := v_hechos + 1;
      end loop;

      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- Lo que todavía tiene algo del libro en su ventana (fuerte o débil):
      -- no casa solo por ninguna otra regla (se propone); y las líneas que
      -- son candidatas de algún movimiento (no entran en un grupo).
      -- (Lo de las cuentas del alcance y, de las otras, solo lo que podría
      -- ser la otra mitad de una transferencia de ellas: el mismo dinero con
      -- el signo contrario, a días; R3 mira los dos lados. Lo de las otras
      -- cuentas se busca en la tabla por su monto, con las mismas columnas
      -- que fn_banco_pool: antes se leía TODO lo pendiente de todas las
      -- cuentas, con su expresión regular fila por fila, en cada ronda.)
      with alc as materialized (select f.*, v_tipos->>f.cuenta as tipo from fn_banco_pool(v_cuentas_l) f),
           pool as (select * from alc
                    union all
                    select mo.id, mo.cuenta, mo.fecha, mo.fecha_transaccion, mo.monto, mo.tipo_banco,
                           coalesce(nullif(ltrim(mo.cheque, '0'), ''),
                                    substring(regexp_replace(mo.desc_norm, '(^| )(TO|FROM) (CHK|CK) ', ' ', 'g') from '(?:^| )(?:CHECK|CHK|CHEQUE|CK)(?: NO)? ?#? ?0*([1-9][0-9]{0,9})(?: |$)')),
                           mo.desc_norm,
                           case when mo.memo is null then mo.desc_norm else btrim(mo.desc_norm || ' ' || fn_banco_norm(mo.memo)) end,
                           v_tipos->>mo.cuenta
                      from movimientos_banco mo
                     where mo.estado = 'pendiente' and mo.fecha >= v_corte and mo.cuenta = any (v_cuentas)
                       and not (mo.cuenta = any (v_cuentas_l))
                       and (mo.posible_duplicado_de is null or mo.duplicado = 'no_es_el_mismo')
                       and exists (select 1 from alc q where q.monto = -mo.monto and mo.fecha between q.fecha - 13 and q.fecha + 13)),
           lin as (select * from fn_banco_lineas_libres((select array_agg(distinct x.cuenta) from pool x),
                                                        (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 60 from pool x))),
           cv as (select p.id, l.asiento_id, l.orden
                    from pool p
                    join lin l on l.cuenta = p.cuenta and l.monto = p.monto and l.fdoc between p.fecha - 60 and p.fecha + 10
                   where fn_banco_ventana(p.fecha, p.ftx, p.cheque, l.fdoc, l.monto, l.tr, p.tipo, v_tipos->>l.tr_otra, l.texto)
                         is not null)
      select coalesce(array_agg(distinct cv.id), '{}'), coalesce(array_agg(distinct cv.asiento_id::text || ':' || cv.orden), '{}')
        into v_uno, v_lcand
        from cv;

      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- R1 · Un ticket repartido entre obras: la misma foto en varios
      -- recibos que suman el cargo (y solo esos, y solo ese cargo).
      for r in
        with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                   and (p_desde is null or f.fecha >= p_desde)) as al
                        from fn_banco_pool(v_cuentas_l) f),
             lin as (select * from fn_banco_lineas_libres(v_cuentas_l, (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 7
                                                                        from pool x))),
             grp as (select l.cuenta, btrim(rc.ruta) as ruta,
                            jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by rc.id) as lineas,
                            string_agg(rc.id::text, ',' order by rc.id) as refs, sum(l.monto) as total,
                            min(l.fdoc) as f1, max(l.fdoc) as f2, (array_agg(l.asiento_id order by rc.id))[1] as a1
                       from lin l
                       join recibos rc on l.origen_tabla = 'recibos'
                                      and rc.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
                      where nullif(btrim(rc.ruta), '') is not null
                      group by l.cuenta, btrim(rc.ruta)
                     having count(*) >= 2),
             gc as (select p.id as mov, p.fecha, p.al, g.* from pool p
                      join grp g on g.cuenta = p.cuenta and g.total = p.monto
                                and g.f1 >= (case when p.ftx is not null then least(p.ftx, p.fecha) - 3 else p.fecha - 7 end)
                                and g.f2 <= p.fecha + 3
                     where not exists (select 1 from unnest(v_uno) as u(id) where u.id = p.id)
                       and not exists (select 1 from banco_casados bc
                                        where bc.movimiento_id = p.id and bc.deshecho_el is not null and bc.clase = 'recibo'
                                          and bc.referencia = g.refs)),
             gcc as (select gc.*, count(*) over (partition by gc.mov) as nm, count(*) over (partition by gc.cuenta, gc.ruta) as ng from gc)
        select * from gcc where nm = 1 and ng = 1 and al order by fecha, mov
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        perform fn_banco_casar_lineas(r.mov, 'recibo', r.refs, r.a1, r.lineas,
                                      'R1 tarjeta o débito = ticket repartido entre obras (la misma foto)', true, false);
        v_n_grupo := v_n_grupo + 1;
        v_hechos := v_hechos + 1;
      end loop;

      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      -- R2 · Un depósito de VARIOS cobros ya registrados (los cheques que
      -- Edgar anotó uno por factura y depositó juntos): dos o tres cobros
      -- vigentes sin movimiento, de esa cuenta, fechados de 7 días antes a 3
      -- después, que suman el depósito al centavo. Solo si la suma es única
      -- (una sola combinación para ese depósito) y mutua (ninguno de esos
      -- cobros entra en la combinación de otro depósito ni casa solo con
      -- otro movimiento). Antes el depósito salía «sin cobro», los mensajes
      -- llevaban a registrar un anticipo y el mismo dinero entraba dos
      -- veces. (El movimiento queda escrito en el primer cobro: c3 deja uno
      -- por movimiento; los demás casan por sus líneas.)
      for r in
        with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                   and (p_desde is null or f.fecha >= p_desde)) as al
                        from fn_banco_pool(v_cuentas_l) f
                       where f.monto > 0 and v_tipos->>f.cuenta = 'banco'),
             cl as (select l.asiento_id, l.orden, l.cuenta, l.monto, l.fdoc, co.id as cobro,
                           row_number() over (order by l.fdoc, l.asiento_id, l.orden) as i
                      from fn_banco_lineas_libres(v_cuentas_l, (select min(x.fecha) - 7 from pool x)) l
                      join cobros co on co.id = (case when l.origen_id ~ '^[0-9a-fA-F-]{36}$' then l.origen_id::uuid end)
                     where l.origen_tabla = 'cobros' and l.monto > 0 and co.estado = 'vigente' and co.movimiento_id is null
                       and not exists (select 1 from unnest(v_lcand) as u(k) where u.k = l.asiento_id::text || ':' || l.orden)),
             dep as (select p.* from pool p where not exists (select 1 from unnest(v_uno) as u(id) where u.id = p.id)
                       and not exists (select 1 from cobros c where c.movimiento_id = p.id::text and c.estado = 'vigente')
                       and not exists (select 1 from cobros_devoluciones d where d.movimiento_id = p.id::text)
                       and not exists (select 1 from banco_casados bc
                                        where bc.movimiento_id = p.id and bc.deshecho_el is not null and bc.clase = 'cobro')),
             combos as (
               select d.id as mov, d.al, d.fecha, array[a.i, b.i] as ii
                 from dep d
                 join cl a on a.cuenta = d.cuenta and a.monto < d.monto and a.fdoc between d.fecha - 7 and d.fecha + 3
                 join cl b on b.cuenta = d.cuenta and b.i > a.i and b.monto = d.monto - a.monto and b.fdoc between d.fecha - 7 and d.fecha + 3
               union all
               select d.id, d.al, d.fecha, array[a.i, b.i, e.i]
                 from dep d
                 join cl a on a.cuenta = d.cuenta and a.monto < d.monto and a.fdoc between d.fecha - 7 and d.fecha + 3
                 join cl b on b.cuenta = d.cuenta and b.i > a.i and a.monto + b.monto < d.monto and b.fdoc between d.fecha - 7 and d.fecha + 3
                 join cl e on e.cuenta = d.cuenta and e.i > b.i and e.monto = d.monto - a.monto - b.monto
                          and e.fdoc between d.fecha - 7 and d.fecha + 3),
             nd as (select c.mov, count(*) as n from combos c group by c.mov),
             nli as (select x.i, count(distinct c.mov) as n from combos c cross join unnest(c.ii) as x(i) group by x.i)
        select c.mov, c.fecha,
               (select jsonb_agg(jsonb_build_object('asiento_id', cl.asiento_id, 'orden', cl.orden) order by cl.i)
                  from cl where cl.i = any (c.ii)) as lineas,
               (select cl.cobro from cl where cl.i = any (c.ii) order by cl.i limit 1) as primero,
               (select cl.asiento_id from cl where cl.i = any (c.ii) order by cl.i limit 1) as a1
          from combos c
          join nd on nd.mov = c.mov and nd.n = 1
         where c.al and not exists (select 1 from unnest(c.ii) as x(i) join nli on nli.i = x.i where nli.n > 1)
         order by c.fecha, c.mov
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        -- (ronda 4c: un depósito que nombra una cuenta de la empresa por su
        -- número no es el cobro de unos clientes: se propone)
        select * into m from movimientos_banco where id = r.mov;
        if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false) then
          continue when fn_banco_otro_lado(m)->>'clase' = 'propia';
        end if;
        perform fn_banco_casar_lineas(r.mov, 'cobro', r.primero::text, r.a1, r.lineas,
                                      'R2 depósito = varios cobros ya registrados que lo suman (únicos, fecha cercana)', true, false);
        v_n_cobros := v_n_cobros + 1;
        v_hechos := v_hechos + 1;
      end loop;

      -- Las partidas en tránsito de la era QuickBooks (la conciliación de
      -- apertura, confirmada), SOLO en el cruce exacto: el cheque por su
      -- número (CHECKNUM, o el de NAME: «CHECK 1043») y su monto; un depósito
      -- en tránsito (sin número) por su monto, en la primera semana después
      -- del corte (lo que tarda en acreditarse un depósito del 30) y solo si
      -- nada más lo explica: ni un cobro sin movimiento ni una factura
      -- abierta por ese monto. Antes eran 60 días a ciegas: el Zelle de un
      -- cliente del 20-oct se tomaba por el depósito del 30-sep que nunca
      -- llegó, su factura se quedaba abierta y la partida perdida desaparecía
      -- de la conciliación. Lo demás (el cheque sin su número, el depósito
      -- que el banco trae en dos, el que llega tarde, un cargo sin número)
      -- lo propone la bandeja (fn_banco_apertura_opciones) y lo decide Edgar.
      -- Solo si el movimiento no tiene nada del libro en su ventana, y solo
      -- una partida que no tiene todavía nada casado.
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      if v_aper then
        if v_fmontos is null then
          -- Lo que explica un depósito: un cobro sin movimiento o lo que
          -- falta por cobrar de una factura (su cuenta por cobrar, su
          -- retención o las dos).
          select coalesce(array_agg(distinct x.m), '{}') into v_fmontos
            from (select c.monto as m from cobros c where c.estado = 'vigente' and c.movimiento_id is null
                  union all
                  select f.s
                    from (select coalesce(sum(l.monto) filter (where l.cuenta = fn_puente_cuenta_de('cxc')), 0) as s1,
                                 coalesce(sum(l.monto) filter (where l.cuenta = fn_puente_cuenta_de('retencion_cxc')), 0) as s2
                            from asiento_lineas l
                            join facturas fa on fa.id = (case when l.partida_id ~ '^-?[0-9]{1,18}$' then l.partida_id::bigint end)
                           where l.partida_tabla = 'facturas'
                             and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
                             and coalesce(fa.estado, 'emitida') <> 'anulada'
                           group by fa.id) q
                   cross join lateral (values (q.s1), (q.s2), (q.s1 + q.s2)) as f(s)
                   where f.s > 0) x;
        end if;
        for r in
          with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                                     and (p_desde is null or f.fecha >= p_desde)) as al
                          from fn_banco_pool(v_cuentas_l) f),
               ap as (select pa.id, c.cuenta, pa.monto, nullif(ltrim(pa.cheque, '0'), '') as cheque
                        from conciliacion_partidas pa
                        join conciliaciones c on c.id = pa.conciliacion_id
                       where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null
                         and pa.clase <> 'error' and pa.resuelta_por_movimiento is null and c.cuenta = any (v_cuentas_l)
                         and not exists (select 1 from banco_casados bc
                                          where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = pa.id::text)),
               apc as (select p.id as mov, p.fecha, p.al, ap.id as partida
                         from pool p
                         join ap on ap.cuenta = p.cuenta and ap.monto = p.monto
                        where not exists (select 1 from unnest(v_uno) as u(id) where u.id = p.id)
                          and not exists (select 1 from cobros c where c.movimiento_id = p.id::text and c.estado = 'vigente')
                          and not exists (select 1 from cobros_devoluciones d where d.movimiento_id = p.id::text)
                          and not exists (select 1 from banco_casados bc
                                           where bc.movimiento_id = p.id and bc.deshecho_el is not null and bc.clase = 'apertura'
                                             and bc.referencia = ap.id::text)
                          and ((p.cheque is not null and ap.cheque is not null and p.cheque = ap.cheque)
                               or (p.cheque is null and ap.cheque is null and p.monto > 0 and p.fecha <= v_corte + 7
                                   and not (p.monto = any (v_fmontos))))),
               apcc as (select apc.*, count(*) over (partition by apc.mov) as nm, count(*) over (partition by apc.partida) as np from apc)
          select * from apcc where nm = 1 and np = 1 and al order by fecha, mov
        loop
          if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
             and clock_timestamp() - v_inicio > v_tope_a then
            v_completo := false;
            exit rondas;
          end if;
          -- (Ronda 4d) EL CRITERIO: la partida en tránsito de QuickBooks (el
          -- cheque de un cliente, el cheque a un proveedor) no es el dinero
          -- que el banco dice que viene de (o va a) una cuenta de la empresa o
          -- la personal de Edgar: no casa sola, se propone con su motivo.
          -- Antes, por su monto en la primera semana, el +3,200.00 «FROM CHK
          -- ...7781» de Edgar casaba solo con el depósito del 30-sep, y el
          -- cheque de verdad, al llegar, salía como un depósito nuevo.
          select * into m from movimientos_banco where id = r.mov;
          if coalesce(m.tipo_banco, '') = 'XFER' or coalesce(m.desc_norm ~* v_pat_tr, false)
             or (m.monto < 0 and coalesce(m.desc_norm ~* v_pat_pt, false)) then
            continue when fn_banco_criterio_libro(m, null, 'apertura')->>'contradice' is not null;
          end if;
          perform fn_banco_casar_lineas(r.mov, 'apertura', r.partida::text, null, '[]'::jsonb,
                                        'Apertura: la partida en tránsito del 30-sep (la conciliación de apertura)', true, false);
          v_n_aper := v_n_aper + 1;
          v_hechos := v_hechos + 1;
        end loop;
      end if;

      -- R3 · La transferencia con sus DOS lados pendientes: un asiento con
      -- la fecha del primero, origen el lado que sale, y los dos casados con
      -- él. Solo en su DIRECCIÓN y con el descriptor en la descripción del
      -- banco (NAME, no la nota: el MEMO lo escribe quien manda el dinero):
      -- de un banco a una tarjeta, el pago de la tarjeta, si el lado del
      -- banco nombra al emisor (pago_tarjeta) o los 4 últimos de ESA tarjeta,
      -- Y el lado de la tarjeta dice que es un pago (pago_recibido): un abono
      -- de un comercio en la tarjeta (una devolución) no es el pago. Antes
      -- bastaba AUTOPAY o THANK YOU en el banco y cualquier abono en la
      -- tarjeta: la luz de FPL en AUTOPAY casaba sola con una devolución de
      -- Lowe's como el pago de la Amex, y ni la luz ni la devolución llegaban
      -- nunca a resultados. De un banco a otro, la transferencia (XFER o
      -- transferencia). El lado que entra, del día en que sale a 10 días
      -- después (un ACH a otro banco tarda 3 a 5 días hábiles; en una
      -- tarjeta, desde 3 días antes). Una tarjeta que manda dinero a un banco
      -- (un adelanto de efectivo) no se supone nunca.
      -- EL TIEMPO: lo pendiente se lee de su tabla (con sus estadísticas: con
      -- la función de arriba el planificador creía que eran mil filas, y la
      -- parte filtrada una, y juntaba cada una con todas en un Nested Loop:
      -- 4 s por ronda con un año sin resolver, y la API cortaba cada
      -- «Casar»), solo lo que tiene el monto de algo del alcance (un
      -- movimiento, o una cuenta, no mira todo el banco), y los lados se
      -- juntan por su monto (Hash Join); lo que tiene algo del libro en su
      -- ventana se quita con un anti-join, no mirando un arreglo fila por fila.
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      for r in
        with uno as (select distinct u.id from unnest(v_uno) as u(id)),
             alc as (select distinct abs(mb.monto) as x
                       from movimientos_banco mb
                      where mb.estado = 'pendiente' and mb.fecha >= v_corte and mb.cuenta = any (v_cuentas)
                        and (p_mov is null or mb.id = p_mov) and (p_cuenta is null or mb.cuenta = p_cuenta)
                        and (p_desde is null or mb.fecha >= p_desde)),
             pool as materialized (
               select mb.id, mb.cuenta, mb.fecha, mb.monto, mb.tipo_banco, mb.desc_norm as dn, v_tipos->>mb.cuenta as tipo,
                      ((p_mov is null or mb.id = p_mov) and (p_cuenta is null or mb.cuenta = p_cuenta)
                       and (p_desde is null or mb.fecha >= p_desde)) as al
                 from movimientos_banco mb
                where mb.estado = 'pendiente' and mb.fecha >= v_corte and mb.cuenta = any (v_cuentas)
                  and (mb.posible_duplicado_de is null or mb.duplicado = 'no_es_el_mismo')
                  and abs(mb.monto) in (select alc.x from alc)
                  and not exists (select 1 from uno where uno.id = mb.id)
                  and not exists (select 1 from cobros c where c.movimiento_id = mb.id::text and c.estado = 'vigente')
                  and not exists (select 1 from cobros_devoluciones d where d.movimiento_id = mb.id::text)),
             sale as (select * from pool where pool.monto < 0 and pool.tipo = 'banco'),
             entra as (select * from pool where pool.monto > 0 and pool.tipo in ('banco', 'tarjeta')),
             tp as (select a.id as mov1, b.id as mov2, a.cuenta as c1, b.cuenta as c2, a.monto as monto1, b.monto as monto2,
                           least(a.fecha, b.fecha) as f, a.al as al1, b.al as al2
                      from sale a
                      join entra b on b.monto = -a.monto and b.cuenta <> a.cuenta
                                  and b.fecha between a.fecha - (case when b.tipo = 'tarjeta' then 7 else 0 end) and a.fecha + 10
                     where case when b.tipo = 'tarjeta'
                                then (coalesce(a.dn ~* v_pat_pt, false)
                                      or exists (select 1 from jsonb_array_elements_text(v_u4->b.cuenta) as u(u4)
                                                  where a.dn ~ ('(^| )' || u.u4 || '( |$)')))
                                     and coalesce(b.dn ~* v_pat_pr, false)
                                else coalesce(a.tipo_banco, '') = 'XFER' or coalesce(a.dn ~* v_pat_tr, false) end
                       and not exists (select 1 from banco_casados bc
                                        where bc.deshecho_el is not null and bc.clase = 'transferencia'
                                          and ((bc.movimiento_id = a.id and bc.referencia = b.id::text)
                                               or (bc.movimiento_id = b.id and bc.referencia = a.id::text)))
                       -- (ronda 4: si un lado nombra la otra cuenta —«TO CHK
                       -- ...7781»— y ese número es de OTRA cuenta de la empresa,
                       -- no son la misma transferencia. Ronda 4b: ni si es una
                       -- cuenta personal de Edgar dada de alta; y el pago de una
                       -- tarjeta que nombra OTRA tarjeta, tampoco.)
                       -- (Ronda 4c) EL CRITERIO de los dos lados (fn_banco_lados):
                       -- casan solos solo si ninguno contradice al otro —un
                       -- número que no se conoce, una personal, otra cuenta de la
                       -- empresa, alguien sin número— y los dos lo confirman (si
                       -- uno nombra un número, es el de la otra cuenta). Antes un
                       -- número que no se conocía pasaba: el pase de Chase a
                       -- ····7781 casaba solo con el depósito de la reserva que
                       -- decía venir de ····4392, y el pago de Chase a la tarjeta
                       -- personal ····5555 con el pago recibido en la Gold.
                       and coalesce((fn_banco_lados(fn_banco_otro_lado((select x from movimientos_banco x where x.id = a.id)), a.cuenta,
                                                    fn_banco_otro_lado((select x from movimientos_banco x where x.id = b.id)), b.cuenta)
                                     ->>'solas')::boolean, false)),
             tpc as (select tp.*, count(*) over (partition by tp.mov1) as n1, count(*) over (partition by tp.mov2) as n2 from tp)
        select * from tpc where tpc.n1 = 1 and tpc.n2 = 1 and (tpc.al1 or tpc.al2)
         order by tpc.f, tpc.mov1
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        select * into m from movimientos_banco where id = r.mov1;
        select * into m2 from movimientos_banco where id = r.mov2;
        -- (en esta ronda uno de los dos pudo casar ya con otra cosa)
        continue when m.estado <> 'pendiente' or m2.estado <> 'pendiente';
        -- La fecha del asiento, nunca dentro de una conciliación confirmada
        -- de sus cuentas (fn_banco_tr_fecha): el pago de fin de mes de la
        -- Amex (abonado el 30-oct, cobrado el 2-nov) no se mete en el Chase
        -- al 31-oct ya confirmado. Si ni así cabe, no casa solo: se propone.
        v_trf := fn_banco_tr_fecha(m.fecha, m.cuenta, m2.fecha, m2.cuenta, m.monto);
        continue when v_trf ? 'bloqueo';
        v_res := fn_banco_asiento('movimientos_banco', r.mov1::text, (v_trf->>'fecha')::date,
                   format('Transferencia entre cuentas propias: %s → %s (%s)', r.c1, r.c2, coalesce(m.descripcion, m2.descripcion, '')),
                   jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', r.c1, 'monto', r.monto1::text,
                                                                          'memo', left(m.descripcion, 200))),
                                     jsonb_strip_nulls(jsonb_build_object('cuenta', r.c2, 'monto', r.monto2::text,
                                                                          'memo', left(m2.descripcion, 200)))),
                   fn_banco_proc(m, 'fn_banco_casar', 'R3 transferencia (los dos lados)')
                   || jsonb_strip_nulls(jsonb_build_object('otro_lado', fn_banco_proc(m2, 'fn_banco_casar', 'R3')->'movimiento',
                                                           'fecha_nota', v_trf->>'nota', 'fecha_por', v_trf->'por')));
        perform fn_banco_casar_lineas(r.mov1, 'transferencia', r.mov2::text, (v_res->>'id')::uuid,
                                      jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                      'R3 transferencia (los dos lados, mismo dinero, en su dirección)', true, true);
        perform fn_banco_casar_lineas(r.mov2, 'transferencia', r.mov1::text, (v_res->>'id')::uuid,
                                      jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 2)),
                                      'R3 transferencia (los dos lados, mismo dinero, en su dirección)', true, false);
        v_n_trans := v_n_trans + 1;
        v_hechos := v_hechos + 1;
      end loop;

      -- R7 · Las reglas FIJAS: intereses del banco → 4910; cargos del banco o
      -- de la tarjeta → 6130 (las cuentas, de banco_descriptores). Solo con
      -- el tipo, el signo y el descriptor (en NAME) de acuerdo, y sin nada
      -- del libro en su ventana. Un cheque devuelto no es un cargo del banco
      -- aunque diga NSF («DEPOSITED ITEM RETURNED NSF»): es la devolución de
      -- un cobro (R9), salvo su comisión («RETURNED ITEM FEE»).
      if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
         and clock_timestamp() - v_inicio > v_tope_a then
        v_completo := false;
        exit rondas;
      end if;
      for r in
        with d as (select d.clave, d.patron, d.cuenta from banco_descriptores d
                    where d.clave in ('interes', 'cargo_banco') and d.cuenta is not null and d.patron is not null
                      and fn_puente_cuenta_mal(d.cuenta) is null
                      -- (ronda 4b: nunca solo al patrimonio del accionista)
                      and not fn_banco_es_accionista(d.cuenta))
        select mb.id, d.cuenta as destino, d.clave
          from movimientos_banco mb
          join d on (d.clave = 'interes' and v_tipos->>mb.cuenta = 'banco' and mb.monto > 0 and mb.tipo_banco = 'INT')
                 or (d.clave = 'cargo_banco' and v_tipos->>mb.cuenta is not null and mb.monto < 0 and mb.tipo_banco in ('FEE', 'SRVCHG'))
         where mb.estado = 'pendiente' and mb.fecha >= v_corte and mb.cuenta = any (v_cuentas)
           and (p_mov is null or mb.id = p_mov) and (p_cuenta is null or mb.cuenta = p_cuenta) and (p_desde is null or mb.fecha >= p_desde)
           and (mb.posible_duplicado_de is null or mb.duplicado = 'no_es_el_mismo')
           and mb.desc_norm ~* d.patron
           and not (d.clave = 'cargo_banco' and v_pat_cd is not null and mb.desc_norm ~* v_pat_cd
                    and mb.desc_norm !~ '(^| )(FEE|CHARGE)( |$)')
           and not exists (select 1 from unnest(v_uno) as u(id) where u.id = mb.id)
           -- (Ronda 4: lo que Edgar des-casó no vuelve a casar solo, como en
           -- las demás reglas: antes R7 lo volvía a casar en el acto —otro
           -- asiento, su reverso y otro igual en cada vuelta— y no había
           -- forma de casarlo con otra cosa ni de ignorarlo)
           and not exists (select 1 from banco_casados bc where bc.movimiento_id = mb.id and bc.deshecho_el is not null)
           -- (y cede ante una partida en tránsito de la apertura que es él:
           -- la comisión del wire del 30-sep que QuickBooks ya tiene sale a
           -- la bandeja para casarla con su partida, no otra vez a 6130)
           and case when v_aper then coalesce((fn_banco_apertura_opciones(mb)->>'fuertes')::int, 0) = 0 else true end
         order by mb.fecha, mb.id
      loop
        if v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + v_n_trans + v_n_regla > 0
           and clock_timestamp() - v_inicio > v_tope_a then
          v_completo := false;
          exit rondas;
        end if;
        select * into m from movimientos_banco where id = r.id;
        v_res := fn_banco_asiento('movimientos_banco', m.id::text, m.fecha,
                   format('%s: %s', case r.clave when 'interes' then 'Intereses del banco' else 'Cargo del banco' end,
                          coalesce(m.descripcion, m.memo, '')),
                   jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                          'memo', left(m.descripcion, 200))),
                                     jsonb_strip_nulls(jsonb_build_object('cuenta', r.destino, 'monto', (-m.monto)::text,
                                                                          'memo', left(m.descripcion, 200)))),
                   fn_banco_proc(m, 'fn_banco_casar', 'R7 regla fija ' || r.clave || ' → ' || r.destino));
        perform fn_banco_casar_lineas(m.id, 'regla', r.destino, (v_res->>'id')::uuid,
                                      jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                      'R7 regla fija: ' || case r.clave when 'interes' then 'intereses del banco → ' else 'cargo del banco → ' end
                                      || r.destino || ' (tipo ' || m.tipo_banco || ' y descriptor)', true, true);
        v_n_regla := v_n_regla + 1;
        v_hechos := v_hechos + 1;
      end loop;

      exit when v_hechos = 0 or v_ronda >= 4;
    end loop;

    -- Lo que queda, a la bandeja con su propuesta (si lo automático terminó:
    -- si no, la llamada siguiente las hace).
    exit motor when not (p_proponer and v_completo);
    with pool as (select f.*, ((p_mov is null or f.id = p_mov) and (p_cuenta is null or f.cuenta = p_cuenta)
                               and (p_desde is null or f.fecha >= p_desde)) as al,
                         v_tipos->>f.cuenta as tipo
                    from fn_banco_pool(v_cuentas_l) f),
         lin as (select * from fn_banco_lineas_libres(v_cuentas_l, (select min(least(x.fecha, coalesce(x.ftx, x.fecha))) - 60
                                                                      from pool x where x.al))),
         cand as (select p.id as mov, l.asiento_id, l.orden, l.numero, l.origen_tabla, l.origen_id, l.fdoc, l.tr,
                         fn_banco_ventana(p.fecha, p.ftx, p.cheque, l.fdoc, l.monto, l.tr, p.tipo, v_tipos->>l.tr_otra, l.texto) as v,
                         coalesce(p.cheque ~ '^[0-9]+$' and ltrim(p.cheque, '0') <> ''
                                  and coalesce(l.texto, '') ~* ('(^|[^0-9])0*' || ltrim(p.cheque, '0') || '([^0-9]|$)'), false) as num
                    from pool p
                    join lin l on l.cuenta = p.cuenta and l.monto = p.monto and l.fdoc between p.fecha - 60 and p.fecha + 10
                   where not (l.origen_tabla = 'cobros'
                              and exists (select 1 from cobros c
                                           where c.id = (case when l.origen_tabla = 'cobros' then l.origen_id::uuid end)
                                             and c.movimiento_id is not null and c.movimiento_id <> p.id::text))
                     and not (l.origen_tabla = 'prestamo_cuotas'
                              and exists (select 1 from prestamo_cuotas q
                                           where q.id = (case when l.origen_tabla = 'prestamo_cuotas' then l.origen_id::uuid end)
                                             and q.movimiento_id is not null and q.movimiento_id <> p.id))),
         -- (cuántos OTROS movimientos pendientes quieren la misma línea, y si
         -- Edgar ya la des-casó de este movimiento, con su motivo: la bandeja
         -- no dice «otro movimiento también podría» cuando no hay otro, y dice
         -- lo que Edgar deshizo)
         -- (ronda 5: de las cuotas de un mismo préstamo, solo la más cercana
         -- de cada movimiento y el movimiento más cercano de cada cuota,
         -- como en el casado solo de arriba)
         cvq as (select cand.*, p.al, p.fecha, q.prestamo_id as prestamo,
                        greatest(3, 25 * 12 / pr.cuotas_al_anio) as dias,
                        case when cand.fdoc <= p.fecha then (p.fecha - cand.fdoc) else 3 * (cand.fdoc - p.fecha) end as coste
                   from cand join pool p on p.id = cand.mov
                   left join prestamo_cuotas q on cand.origen_tabla = 'prestamo_cuotas'
                                              and q.id = (case when cand.origen_id ~ '^[0-9a-fA-F-]{36}$' then cand.origen_id::uuid end)
                   left join prestamos pr on pr.id = q.prestamo_id
                  where cand.v is not null),
         cv as (select x.mov, x.asiento_id, x.orden, x.numero, x.origen_tabla, x.origen_id, x.fdoc, x.tr, x.v, x.num, x.al,
                       count(*) over (partition by x.asiento_id, x.orden) - 1 as otros
                  from (select c.*,
                               rank() over (partition by c.mov, c.prestamo order by c.coste) as rq_m,
                               rank() over (partition by c.asiento_id, c.orden order by c.coste) as rq_l
                          from cvq c) x
                 where x.prestamo is null or (x.rq_m = 1 and x.rq_l = 1 and x.fecha - x.fdoc < x.dias)),
         -- (los TICKETS CON OTRO TOTAL de cada cargo sin nada que case: la
         -- línea libre de un recibo en su cuenta, en la ventana de la compra,
         -- que se le parece —la regla de fn_banco_otro_total, escrita aquí
         -- para todos de una vez— y que no casa con otro movimiento; las
         -- tres que más se le parecen van a su propuesta y a su firma. Las
         -- palabras del comercio de cada ticket se sacan UNA vez («as
         -- materialized»: sin él, el planificador las volvía a sacar en cada
         -- par ticket-cargo), y cada par se compara con números y con un
         -- cruce de listas. Con la función por par, 1.500 cargos con 300
         -- tickets libres tardaban 12 s en cada «Casar»; sacando las palabras
         -- en cada par, 1,5 s aunque no hubiera nada nuevo.)
         -- (los cargos que buscan su ticket, con el primer día en que pudo
         -- ser la compra; y las líneas libres de los recibos en sus cuentas
         -- y en sus días: las de otros meses no se juntan con nada)
         pc as materialized
               (select p.id, p.cuenta, p.monto, p.fecha, string_to_array(coalesce(p.dn, ''), ' ') as pal,
                       case when p.ftx is not null then least(p.ftx, p.fecha) - 3 else p.fecha - 7 end as desde
                  from pool p
                 where p.al and p.monto < 0 and p.id not in (select cv.mov from cv)),
         lr as materialized
               (select l.asiento_id, l.orden, l.numero, l.origen_id, l.fdoc, l.monto, l.cuenta,
                       coalesce((select array_agg(w.w) from regexp_split_to_table(fn_banco_norm(rc.proveedor), ' ') as w(w)
                                  where length(w.w) >= 4
                                    and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')),
                                '{}'::text[]) as pal
                  from lin l
                  left join recibos rc on rc.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
                 where exists (select 1 from pc)
                   and l.origen_tabla = 'recibos' and l.monto < 0
                   and l.cuenta = any ((select array_agg(distinct pc.cuenta) from pc)::text[])
                   and l.fdoc between (select min(pc.desde) from pc) and (select max(pc.fecha) + 3 from pc)
                   and (l.asiento_id, l.orden) not in (select cv.asiento_id, cv.orden from cv)),
         otr as (select o.mov, o.asiento_id, o.orden, o.numero, o.origen_id, o.fdoc, o.monto
                   from (select p.id as mov, l.asiento_id, l.orden, l.numero, l.origen_id, l.fdoc, l.monto,
                                row_number() over (partition by p.id order by abs(l.monto - p.monto), l.fdoc, l.numero) as n
                           from pc p
                           join lr l on l.cuenta = p.cuenta and l.monto <> p.monto and l.fdoc between p.desde and p.fecha + 3
                          where abs(l.monto - p.monto) <= 0.12 * greatest(abs(l.monto), abs(p.monto))
                             or l.pal && p.pal) o
                  where o.n <= 3),
         -- (Ronda 4) LOS TICKETS QUE ESPERAN EN LA BANDEJA DE LOS PUENTES (c3):
         -- subidos y leídos, sin asiento todavía (puente_documentos pendiente,
         -- espera o error: sin obra, su regla en borrador, sin los 4 últimos
         -- de la tarjeta…). Son pocos (la bandeja de c3, por su índice de
         -- estado). Los de cada cargo sin nada que case: en la ventana de la
         -- compra, por su monto, o uno del mismo comercio que se le parece (a
         -- 12 % o menos: el de otro total; no solo el comercio o solo el
         -- monto, como con las líneas de su cuenta, porque esta bandeja es
         -- de todas las cuentas), de su tarjeta o sin los 4 últimos de una
         -- tarjeta de OTRA cuenta, y no pagados en efectivo ni a la cuenta
         -- del proveedor (esos no pasan por el banco). Los tres que más se le
         -- parecen van a su propuesta y a su firma, con «bandeja»: un ticket
         -- que entra o sale de esa bandeja la rehace.
         rb as materialized
               (select rx.id, round(rx.total, 2) as total, coalesce(rx.fecha, fn_fecha_miami(rx.creado)) as f, rx.proveedor,
                       nullif(btrim(rx.ultimos4), '') as u4, pd.estado, pd.codigo, left(pd.motivo, 300) as motivo,
                       coalesce((select array_agg(w.w) from regexp_split_to_table(fn_banco_norm(rx.proveedor), ' ') as w(w)
                                  where length(w.w) >= 4
                                    and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')),
                                '{}'::text[]) as pal
                  from puente_documentos pd
                  join recibos rx on rx.id = (case when pd.documento_id ~ '^-?[0-9]{1,18}$' then pd.documento_id::bigint end)
                 where exists (select 1 from pc)
                   and pd.tabla = 'recibos' and pd.estado in ('pendiente', 'espera', 'error')
                   and rx.contabilizado_en is null and rx.estado is distinct from 'anulado'
                   and rx.total is not null and round(rx.total, 2) > 0
                   and coalesce(rx.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')),
         obd as (select o.mov, o.id, o.total, o.f, o.proveedor, o.estado, o.codigo, o.motivo
                   from (select p.id as mov, b.*,
                                row_number() over (partition by p.id order by abs(-b.total - p.monto), b.f, b.id) as n
                           from pc p
                           join rb b on b.f between p.desde and p.fecha + 3
                          where (-b.total = p.monto
                                 or (abs(-b.total - p.monto) <= 0.12 * greatest(b.total, abs(p.monto)) and b.pal && p.pal))
                            and not (b.u4 is not null
                                     and exists (select 1 from tarjetas t where t.ultimos4 = b.u4 and t.cuenta <> p.cuenta)
                                     and not exists (select 1 from tarjetas t where t.ultimos4 = b.u4 and t.cuenta = p.cuenta))) o
                  where o.n <= 3)
    select (select coalesce(jsonb_object_agg(y.mov, y.c), '{}'::jsonb)
              from (select z.mov, jsonb_agg(z.j order by z.o0, z.o1, z.o2, z.o3) as c
                      from (select o.mov, jsonb_build_object('asiento_id', o.asiento_id, 'orden', o.orden, 'recibo', o.origen_id,
                                                             'numero', o.numero, 'fecha', o.fdoc, 'monto', o.monto) as j,
                                   1 as o0, abs(o.monto - p.monto) as o1, o.fdoc as o2, o.numero as o3
                              from otr o join pool p on p.id = o.mov
                            union all
                            -- (ronda 4: los de la bandeja de los puentes, primero)
                            select b.mov, jsonb_strip_nulls(jsonb_build_object('bandeja', true, 'recibo', b.id::text, 'fecha', b.f,
                                                                               'monto', -b.total, 'proveedor', b.proveedor,
                                                                               'estado', b.estado, 'codigo', b.codigo,
                                                                               'motivo', b.motivo)),
                                   0, abs(-b.total - p.monto), b.f, b.id::text
                              from obd b join pool p on p.id = b.mov) z
                     group by z.mov) y),
           (select coalesce(jsonb_object_agg(x.mov, x.c), '{}'::jsonb)
             from (select cand.mov,
                          jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                            'asiento_id', cand.asiento_id, 'numero', cand.numero, 'fecha', cand.fdoc, 'origen_tabla', cand.origen_tabla,
                            'origen_id', cand.origen_id,
                            'debil', case when cand.v = 'debil' then true end, 'tr', case when cand.tr then true end,
                            'otros', case when cand.otros > 0 then cand.otros end,
                            'descasado', (select bc.deshecho_motivo from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id
                                           where bc.movimiento_id = cand.mov and bc.deshecho_el is not null
                                             and bl.asiento_id = cand.asiento_id and bl.orden = cand.orden
                                           order by bc.deshecho_el desc limit 1),
                            'papel', concat_ws(' ', case when cand.tr then 'transferencia'
                                                         else case cand.origen_tabla when 'recibos' then 'recibo' when 'cobros' then 'cobro'
                                                                                     when 'cobros_devoluciones' then 'devolución'
                                                                                     when 'movimientos_banco' then 'movimiento del banco'
                                                                                     when 'prestamo_cuotas' then 'cuota' else 'asiento' end end,
                                                    coalesce(case when cand.origen_tabla = 'recibos' then cand.origen_id end, cand.numero),
                                                    'del ' || cand.fdoc),
                            'lineas', jsonb_build_array(jsonb_build_object('asiento_id', cand.asiento_id, 'orden', cand.orden))))
                            order by cand.num desc, cand.v, cand.fdoc, cand.numero) as c
                     from cv as cand where cand.al group by cand.mov) x)
      into v_otros, v_cands;
    -- (Las obras con visita cada día, todas: fn_banco_obra_de elige la del
    -- día de la compra, o la única de los días antes del banco. Desde 10
    -- días antes: la fecha de la compra que trae la nota.)
    select min(coalesce(x.fecha_transaccion, x.fecha)) - 10, max(x.fecha) into v_min, v_max
      from movimientos_banco x
     where x.estado = 'pendiente' and x.fecha >= v_corte
       and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta) and (p_desde is null or x.fecha >= p_desde);
    if to_regclass('public.eventos') is not null then
      execute 'select coalesce(jsonb_object_agg(x.f::text, x.p), ''{}''::jsonb)
                 from (select e.fecha as f, jsonb_agg(distinct e.proyecto_id order by e.proyecto_id) as p
                         from public.eventos e
                        where e.fecha between $1 and $2 and e.proyecto_id is not null
                          and coalesce(e.estado, '''') <> ''cancelado''
                        group by e.fecha) x'
        into v_obras using v_min, v_max;
    end if;
    -- (El contexto, solo si algo necesita propuesta: al primero que la pide.
    -- Si todo casó solo, no se lee.)
    v_ctx := null;
    v_firma := fn_banco_firma();
    -- Lo PENDIENTE que cada propuesta mira, por movimiento: el otro lado de
    -- una transferencia (lo pendiente de otra cuenta por el mismo dinero con
    -- el signo contrario, a 10 días), y en las cuentas con partidas de la
    -- apertura, lo pendiente de la cuenta (las sumas). Así importar un mes
    -- nuevo no deja viejas todas las propuestas de antes (ver fn_banco_firma).
    -- (Ronda 4: y en lo que parece dinero entre cuentas propias, las
    -- conciliaciones —las que hay, cuándo se confirmó o reabrió la última—:
    -- su propuesta dice qué reabrir si su fecha dejaría una partida, y
    -- reabrirla la cambia.)
    select count(*) || ':' || coalesce(max(greatest(c.creada_el, c.confirmada_el, c.reabierta_el))::text, '') into v_conc
      from conciliaciones c;
    select coalesce(jsonb_object_agg(x.id, x.h), '{}'::jsonb) into v_contras
      from (select a.id, concat_ws(':', md5(string_agg(b.id::text, ',' order by b.id)),
                                   case when a.tr then v_conc end) as h
              from (select a0.*,
                           (coalesce(a0.tipo_banco, '') = 'XFER' or coalesce(a0.desc_norm ~* v_pat_tr, false)
                            or (v_tipos->>a0.cuenta = 'banco' and a0.monto < 0
                                and (coalesce(a0.desc_norm ~* v_pat_pt, false)
                                     or exists (select 1 from jsonb_each(v_u4) e cross join jsonb_array_elements_text(e.value) as u(u4)
                                                 where a0.desc_norm ~ ('(^| )' || u.u4 || '( |$)'))))
                            or (v_tipos->>a0.cuenta = 'tarjeta' and a0.monto > 0 and coalesce(a0.desc_norm ~* v_pat_pr, false))) as tr
                      from movimientos_banco a0
                     where a0.estado = 'pendiente' and a0.fecha >= v_corte
                       and (p_mov is null or a0.id = p_mov) and (p_cuenta is null or a0.cuenta = p_cuenta)
                       and (p_desde is null or a0.fecha >= p_desde)) a
              left join movimientos_banco b on b.estado = 'pendiente' and b.fecha >= v_corte and b.monto = -a.monto
                                           and b.cuenta <> a.cuenta and b.fecha between a.fecha - 10 and a.fecha + 10
             where b.id is not null or a.tr
             group by a.id, a.tr) x;
    if v_aper then
      select coalesce(jsonb_object_agg(x.cuenta, x.h), '{}'::jsonb) into v_aper_mov
        from (select mm.cuenta, count(*) || ':' || max(mm.importado_el)::text as h
                from movimientos_banco mm
               where mm.estado = 'pendiente' and mm.fecha >= v_corte and mm.cuenta = any (v_cuentas_l)
                 and mm.cuenta in (select c.cuenta from conciliaciones c join conciliacion_partidas pa on pa.conciliacion_id = c.id
                                    where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro'
                                      and pa.asiento_id is null and pa.resuelta_por_movimiento is null)
               group by mm.cuenta) x;
    end if;
    select count(*) || ':' || coalesce(max(rc.id), 0) into v_rec from recibos rc where rc.contabilizado_en is not null;
    for m in select * from movimientos_banco x
              where x.estado = 'pendiente' and x.fecha >= v_corte
                and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                and (p_desde is null or x.fecha >= p_desde)
                -- (18-dic-2026, C-F33 alta: en solo proponer, el pedido tampoco
                -- se rehace si su firma sigue al día)
                and ((p_mov is not null and not v_solo_p) or x.propuesta is null
                     or x.propuesta->>'firma' is distinct from
                        fn_banco_firma_mov(v_firma, v_tipos->>x.cuenta, x.monto, coalesce(x.desc_norm ~* v_pat_cd, false),
                                           v_cands->(x.id::text), fn_banco_obra_de(x, v_obras)::text,
                                           v_contras->>(x.id::text), v_aper_mov->>x.cuenta, v_rec, x.propuesta->'mira',
                                           v_otros->(x.id::text))
                     or ((x.propuesta->>'motivo') = 'posible_duplicado')
                        is distinct from (x.posible_duplicado_de is not null and x.duplicado is null))
              order by (x.propuesta is null) desc, x.fecha desc, x.importado_el desc, x.fila desc loop
      v_fuerza := m.propuesta is null or p_mov is not null;
      if v_hechas > 0 and clock_timestamp() - v_inicio > (case when v_fuerza then v_tope_p else v_tope_r end) then
        v_sin_rehacer := v_sin_rehacer + 1;
        if m.propuesta is null then
          v_sin_propuesta := v_sin_propuesta + 1;
        end if;
        continue;
      end if;
      if v_ctx is null then
        v_ctx := fn_banco_contexto(false);
      end if;
      -- (las facturas abiertas, al primer depósito del banco que las mira:
      -- un «Casar» de la tarjeta no las lee)
      if m.monto > 0 and v_tipos->>m.cuenta = 'banco' and not (v_ctx ? 'facturas') then
        v_ctx := v_ctx || jsonb_build_object('facturas', fn_banco_contexto_facturas());
      end if;
      -- (los proveedores que mira: van en la propuesta, y su firma lleva lo
      -- que se les debe a ellos, no la 2010 entera)
      v_mira := fn_banco_prov_mira(m, v_tipos->>m.cuenta, v_ctx);
      v_fmov := fn_banco_firma_mov(v_firma, v_tipos->>m.cuenta, m.monto, coalesce(m.desc_norm ~* v_pat_cd, false),
                                   v_cands->(m.id::text), fn_banco_obra_de(m, v_obras)::text,
                                   v_contras->>(m.id::text), v_aper_mov->>m.cuenta, v_rec, v_mira, v_otros->(m.id::text));
      v_prop := fn_banco_proponer(m, v_cands->(m.id::text), fn_banco_obra_de(m, v_obras), v_ctx,
                                  v_otros->(m.id::text))
                -- (ronda 4d: la marca de la versión que la hizo: v_banco_bandeja
                -- no enseña los botones de una propuesta de otra versión —los
                -- de antes del último pegado, que ya no valen— hasta «Casar»)
                || jsonb_build_object('version', fn_banco_version())
                || jsonb_build_object('firma', v_fmov,
                                      -- (ronda 4: la parte de su firma que no es del movimiento —lo que
                                      -- se cobra, los proveedores y lo que se les debe, los préstamos, los
                                      -- descriptores—: con ella fn_banco_clasificar sabe, sin rehacerla, si
                                      -- la guardada sigue siendo la de hoy)
                                      'firma_g', fn_banco_firma_mov(v_firma, v_tipos->>m.cuenta, m.monto,
                                                                    coalesce(m.desc_norm ~* v_pat_cd, false),
                                                                    null, null, null, null, null, v_mira, null))
                || case when v_mira is not null then jsonb_build_object('mira', v_mira) else '{}'::jsonb end;
      v_hechas := v_hechas + 1;
      if v_prop is distinct from m.propuesta or (v_prop->>'motivo') is distinct from m.estado_motivo then
        perform fn_banco_marca('movimiento:' || m.id);
        update movimientos_banco set propuesta = v_prop, estado_motivo = v_prop->>'motivo' where id = m.id;
        perform fn_banco_marca(null);
      end if;
    end loop;
  end motor;

  -- LLEGÓ SU TICKET: los cargos clasificados cuyo ticket entró después (ver
  -- fn_banco_tickets_llegados). Se dice en su propuesta (la bandeja los
  -- enseña aunque estén casados): cambiar la clasificación por el ticket, o
  -- decir que es otra compra. Y se quita donde ya no aplica.
  if p_proponer and v_completo then
    select coalesce(jsonb_object_agg(t.movimiento_id, t.c), '{}'::jsonb) into v_llego
      from (select t.movimiento_id,
                   jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                               'asiento_id', t.asiento_id, 'orden', t.orden, 'recibo', t.recibo, 'numero', t.numero, 'fecha', t.fdoc,
                               'otro_total', case when t.linea_monto <> t.monto and t.repartido is null then -t.linea_monto end,
                               -- (ronda 4: la parte de un ticket repartido entre obras)
                               'repartido', t.repartido, 'obras', t.obras,
                               'parte', case when t.repartido is not null then -t.linea_monto end))
                             order by (t.linea_monto <> t.monto and t.repartido is null), t.repartido nulls first, t.fdoc, t.numero) as c
              from fn_banco_tickets_llegados(case when p_cuenta is not null then array[p_cuenta] end, p_mov) t
             where p_desde is null or t.fecha >= p_desde
             group by t.movimiento_id) t;
    -- (Los de la lista, por su id; y los que ya decían «llegó su ticket»,
    -- por su cuenta y su fecha, sin repetir los de la lista. Con un «or»
    -- entre los dos, Postgres leía cada movimiento del banco y su propuesta
    -- en cada «Casar»: con un año de banco, de 3 a 4 ms por llamada; así,
    -- con la cuenta pedida, va por su índice. Los mismos movimientos.
    -- Ronda 4, grupo 4.)
    for m in select * from movimientos_banco x
              where x.id in (select k::uuid from jsonb_object_keys(v_llego) k)
             union all
             select * from movimientos_banco x
              where x.fecha >= v_corte
                and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                and (p_desde is null or x.fecha >= p_desde)
                and x.propuesta->>'motivo' = 'llego_su_ticket'
                and not (x.id in (select k::uuid from jsonb_object_keys(v_llego) k)) loop
      if v_llego ? m.id::text then
        -- (Ronda 4: el ticket REPARTIDO entre obras —la misma foto en varios
        -- recibos— cuyas partes suman el cargo se dice como tal, y su botón
        -- «Es su ticket (repartido)» va primero: cambia la clasificación por
        -- todas sus partes. Antes cada parte salía como un ticket de OTRO
        -- total, «Es su ticket» se negaba y el único botón dejaba el gasto
        -- dos veces.)
        select string_agg(g.txt, '; ' order by g.rep), jsonb_agg(g.op order by g.rep) into v_rep, v_rep_op
          from (select t->>'repartido' as rep,
                       format('repartido entre %s (la misma foto: %s, que suman %s)',
                              case when max((t->>'obras')::int) >= 2 then format('%s obras', max((t->>'obras')::int))
                                   else format('%s partes', count(*)) end,
                              string_agg(format('el recibo %s del %s por %s', t->>'recibo', t->>'fecha', t->>'parte'), ' y '
                                         order by t->>'fecha', (t->>'recibo')),
                              -m.monto) as txt,
                       jsonb_build_object(
                         'texto', format('Es su ticket (repartido entre %s): los recibos %s, la misma foto',
                                         case when max((t->>'obras')::int) >= 2 then format('%s obras', max((t->>'obras')::int))
                                              else format('%s partes', count(*)) end,
                                         replace(t->>'repartido', ',', ', ')),
                         'llamar', 'fn_banco_casar_con',
                         'args', jsonb_build_object('p_movimiento', m.id,
                                                    'p_con', jsonb_build_object('lineas', jsonb_agg(
                                                      jsonb_build_object('asiento_id', t->'asiento_id', 'orden', t->'orden')
                                                      order by t->>'fecha', (t->>'recibo'))))) as op
                  from jsonb_array_elements(v_llego->(m.id::text)) t
                 where t ? 'repartido'
                 group by t->>'repartido') g;
        v_prop := jsonb_build_object(
          'motivo', 'llego_su_ticket', 'regla', 'R1', 'version', fn_banco_version(),
          'texto', case when v_rep is not null
                        then format('Llegó su ticket, %s, DESPUÉS de clasificar este cargo: el gasto está dos veces en el libro (lo '
                                    'que clasificaste y el ticket). Si es su ticket, cámbialo: la clasificación se reversa y el cargo '
                                    'casa con sus partes, cada una en su obra. Si es otra compra del mismo monto, dilo con su motivo.',
                                    v_rep)
                        else 'Llegó el ticket de este cargo DESPUÉS de clasificarlo: el gasto está dos veces en el libro (lo que '
                             'clasificaste y el ticket). Si es su ticket, cámbialo: la clasificación se reversa y el cargo casa con el '
                             'ticket. Si es otra compra del mismo monto, dilo con su motivo.' end
                   -- (el de OTRO total: el banco nombra su comercio; no se cambia
                   -- hasta que su total sea el del banco)
                   -- (solo si hay alguno: antes, sin ninguno, la frase salía
                   -- vacía —«con OTRO total:  (el banco dice …)»— también en
                   -- el ticket del mismo monto)
                   || coalesce((select format(' Del mismo comercio, con OTRO total: %s (el banco dice %s): ¿se leyó sin el tax, o '
                                              'mal? Corrige su total en la app (✎) y aquí saldrá para cambiarlo.',
                                              string_agg(format('el recibo %s del %s por %s', t->>'recibo', t->>'fecha',
                                                                t->>'otro_total'), '; '), -m.monto)
                                  from jsonb_array_elements(v_llego->(m.id::text)) t where t ? 'otro_total'
                                having count(*) > 0), ''),
          'tickets', v_llego->(m.id::text),
          'opciones', coalesce(v_rep_op, '[]'::jsonb)
                      || coalesce((select jsonb_agg(jsonb_build_object(
                                'texto', format('Es su ticket: el recibo %s del %s (%s)', t->>'recibo', t->>'fecha', t->>'numero'),
                                'llamar', 'fn_banco_casar_con',
                                'args', jsonb_build_object('p_movimiento', m.id,
                                                           'p_con', jsonb_build_object('lineas', jsonb_build_array(
                                                             jsonb_build_object('asiento_id', t->'asiento_id', 'orden', t->'orden'))))))
                         from jsonb_array_elements(v_llego->(m.id::text)) t
                        where not (t ? 'otro_total') and not (t ? 'repartido')), '[]'::jsonb)
                      -- (con su motivo: la función lo pide, y el botón lo dice
                      -- como las demás opciones que lo piden —pide_motivo y el
                      -- nombre del argumento—; antes, pulsado con sus argumentos
                      -- tal cual, fallaba)
                      || jsonb_build_array(jsonb_build_object('texto', 'No es su ticket: es otra compra (con su motivo)',
                                                              'llamar', 'fn_banco_duplicado', 'pide_motivo', true,
                                                              'pide', jsonb_build_array('p_motivo'),
                                                              'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', false))))
          || case when m.propuesta ? 'descartados' then jsonb_build_object('descartados', m.propuesta->'descartados')
                  else '{}'::jsonb end
          -- (y lo que Edgar dijo de la apertura: ronda 4)
          || jsonb_strip_nulls(jsonb_build_object('apertura_no', m.propuesta->'apertura_no',
                                                  'apertura_no_motivo', m.propuesta->'apertura_no_motivo'));
        v_n_llego := v_n_llego + 1;
      else
        v_prop := nullif(jsonb_strip_nulls(jsonb_build_object('descartados', m.propuesta->'descartados',
                                                              'apertura_no', m.propuesta->'apertura_no',
                                                              'apertura_no_motivo', m.propuesta->'apertura_no_motivo')),
                         '{}'::jsonb);
      end if;
      if v_prop is distinct from m.propuesta then
        perform fn_banco_marca('movimiento:' || m.id);
        update movimientos_banco set propuesta = v_prop where id = m.id;
        perform fn_banco_marca(null);
      end if;
    end loop;
  end if;

  if v_antes = 0 then
    return jsonb_strip_nulls(jsonb_build_object('pendientes_antes', 0, 'casados', v_n_aper, 'pendientes', 0, 'por_motivo', '{}'::jsonb,
                                                'por_regla', case when v_n_aper > 0 then jsonb_build_object('apertura', v_n_aper) end,
                                                'propuestas', 0, 'completo', true,
                                                'llego_su_ticket', case when v_n_llego > 0 then v_n_llego end));
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'pendientes_antes', v_antes,
    'casados', v_n_papel + v_n_cruce + v_n_grupo + v_n_cobros + v_n_aper + 2 * v_n_trans + v_n_regla,
    'por_regla', jsonb_build_object('papel_con_su_movimiento', v_n_papel, 'cruce_exacto', v_n_cruce, 'ticket_repartido', v_n_grupo,
                                    'cobros_sumados', v_n_cobros, 'apertura', v_n_aper, 'transferencias', v_n_trans,
                                    'reglas_fijas', v_n_regla),
    'pendientes', (select count(*) from movimientos_banco x
                    where x.estado = 'pendiente' and x.fecha >= v_corte
                      and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                      and (p_desde is null or x.fecha >= p_desde)),
    'por_motivo', (select coalesce(jsonb_object_agg(y.motivo, y.n), '{}'::jsonb)
                     from (select coalesce(x.estado_motivo, 'sin_motivo') as motivo, count(*) as n
                             from movimientos_banco x
                            where x.estado = 'pendiente' and x.fecha >= v_corte
                              and (p_mov is null or x.id = p_mov) and (p_cuenta is null or x.cuenta = p_cuenta)
                              and (p_desde is null or x.fecha >= p_desde)
                            group by 1) y),
    'llego_su_ticket', case when v_n_llego > 0 then v_n_llego end,
    'propuestas', v_hechas,
    'completo', v_completo and v_sin_propuesta = 0,
    'propuestas_sin_rehacer', case when v_sin_rehacer > 0 then v_sin_rehacer end,
    'siguiente', case when not v_completo or v_sin_propuesta > 0
                      then 'Se acabó el tiempo de esta llamada (la API corta a los 8 s): lo casado queda. Vuelve a llamar a '
                           'fn_banco_casar_todo para seguir donde quedó.' end,
    'ms', round(extract(epoch from clock_timestamp() - v_inicio) * 1000)));
end $$;
revoke execute on function public.fn_banco_casar_interno(text, date, uuid, boolean) from public, anon, authenticated, service_role;

create or replace function public.fn_banco_pagador_alta(p_movimiento uuid, p_proyecto text, p_pagador text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  v_txt  text;
  v_pag  text;
  v_pj   proyectos;
  v_cli  text;
  v_mal  text;
  v_a    banco_pagadores;
  v_ya   boolean := false;
  v_id   uuid;
  v_r    jsonb;
  v_n    int := 0;
  v_k    int := 0;
  v_q    int := 0;
  v_ini  timestamptz := clock_timestamp();
begin
  -- (por la API, solo el dueño; el SQL Editor pasa. Con la sesión del
  -- equipo tampoco vería nada: la policy no lo deja leer ni escribir)
  if current_user in ('authenticated', 'anon') and not coalesce(es_dueno(), false) then
    raise exception using errcode = '42501', message = 'El banco lo ve y lo toca solo Edgar (el dueño).';
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  if not (m.monto > 0 and left(m.cuenta, 2) = '10') then
    raise exception using errcode = 'MX004',
      message = 'Quién paga por un cliente se dice desde un depósito en el banco (el dinero que llega), no desde un cargo ni desde una '
                'tarjeta.';
  end if;
  -- (el texto del depósito como lo mira la propuesta —su descripción y su
  -- nota—, y el nombre normalizado igual: mayúsculas, sin puntuación)
  v_txt := btrim(regexp_replace(upper(concat_ws(' ', m.desc_norm, m.memo)), '[^[:alnum:]#&]+', ' ', 'g'));
  v_pag := btrim(regexp_replace(upper(coalesce(nullif(btrim(p_pagador), ''), m.propuesta->'pagador_ofrece'->>'pagador', '')),
                                '[^[:alnum:]#&]+', ' ', 'g'));
  if v_pag = '' then
    raise exception using errcode = '22023',
      message = 'Di el nombre de quien paga, como lo escribe el banco en este depósito.';
  end if;
  select string_agg(w.w, ' ') into v_mal
    from regexp_split_to_table(v_pag, ' ') w(w)
   where position(' ' || w.w || ' ' in ' ' || v_txt || ' ') = 0;
  if v_mal is not null then
    raise exception using errcode = '22023',
      message = format('«%s» no sale así en este depósito (no dice «%s»): escribe el nombre como lo pone el banco.', v_pag, v_mal);
  end if;
  if length(v_pag) > 80 or fn_banco_pagador_de(v_pag) is null then
    raise exception using errcode = '22023',
      message = format('«%s» no es el nombre de quien paga: son palabras que el banco pone en cualquier depósito. Escribe el nombre de '
                       'la persona o la empresa, como sale en este.', v_pag);
  end if;
  select * into v_pj from proyectos where id = p_proyecto;
  if not found then
    raise exception using errcode = '22023', message = 'No existe esa obra.';
  end if;
  v_cli := coalesce(nullif(btrim(v_pj.cliente), ''), v_pj.nombre);
  select * into v_a from banco_pagadores a where a.pagador = v_pag and a.proyecto_id = v_pj.id and a.activa;
  v_ya := found;
  if not v_ya then
    perform set_config('mx_banco.escribe', 'pagador:' || v_pag || '|' || v_pj.id, true);
    insert into banco_pagadores (pagador, proyecto_id, cliente, movimiento_id)
    values (v_pag, v_pj.id, nullif(btrim(v_pj.cliente), ''), m.id)
    returning * into v_a;
    perform set_config('mx_banco.escribe', '', true);
  end if;
  -- (18-dic-2026, C-F33 alta) LOS DEMÁS DEPÓSITOS DE ESE PAGADOR QUE YA
  -- ESPERABAN: su propuesta se rehace ya, sin esperar a «Casar otra vez».
  -- Los pendientes del banco que lo nombran entero, palabra por palabra
  -- (como lo mira la propuesta), y cuya propuesta todavía no lo dice; del
  -- más nuevo al más viejo. Por fn_banco_casar (la de la app, del dueño)
  -- con el motor en «solo proponer»: no casa ni registra nada, y solo
  -- rehace la propuesta si cambió su firma. Con tope (12 depósitos, 2.5 s:
  -- la API corta a los 8 s); lo que no dio tiempo queda en «quedan», y
  -- llamarla otra vez («ya lo sabía») sigue con ellos. También si ya lo
  -- sabía: es lo que la hace repetible.
  perform set_config('mx_banco.solo_proponer', '1', true);
  for v_id in select x.id from movimientos_banco x
               where x.estado = 'pendiente' and x.monto > 0 and left(x.cuenta, 2) = '10' and x.id <> m.id
                 and not exists (select 1 from regexp_split_to_table(v_pag, ' ') w(w)
                                  where position(' ' || w.w || ' '
                                                 in ' ' || btrim(regexp_replace(upper(concat_ws(' ', x.desc_norm, x.memo)),
                                                                                '[^[:alnum:]#&]+', ' ', 'g')) || ' ') = 0)
                 and not coalesce(jsonb_typeof(x.propuesta->'pagador'->'alias') = 'array'
                                  and x.propuesta->'pagador'->'alias' @> jsonb_build_array(jsonb_build_object('id', v_a.id)), false)
               order by x.fecha desc, x.id loop
    if v_k >= 12 or (v_k > 0 and clock_timestamp() - v_ini > interval '2500 milliseconds') then
      v_q := v_q + 1;
      continue;
    end if;
    v_k := v_k + 1;
    v_r := fn_banco_casar(v_id);
    if coalesce((v_r->'casar'->>'propuestas')::int, 0) > 0 then
      v_n := v_n + 1;
    end if;
  end loop;
  perform set_config('mx_banco.solo_proponer', '', true);
  return jsonb_strip_nulls(jsonb_build_object(
    'id', v_a.id, 'pagador', v_a.pagador, 'proyecto_id', v_a.proyecto_id, 'cliente', v_cli, 'ya', v_ya, 'movimiento', m.id,
    'rehechas', v_n, 'quedan', case when v_q > 0 then v_q end,
    'aviso', case when v_ya then format('Ya lo sabía: «%s» paga por %s.', v_pag, v_cli)
                  else format('Lo recuerdo: lo que mande «%s» se mira primero contra lo de %s. No se registró ningún '
                              'cobro: el de este depósito lo confirmas tú.', v_pag, v_cli) end
             || case when v_n > 0
                     then format(' %s de «%s» que ya %s: no se registró nada.',
                                 case when v_n = 1 then 'Otro depósito' else v_n || ' depósitos más' end, v_pag,
                                 case when v_n = 1 then 'esperaba ya lo trae también' else 'esperaban ya lo traen también' end)
                     else '' end
             || case when v_q > 0
                     then format(' Quedan %s más de ese pagador por mirar: toca «Casar otra vez» y lo traerán.', v_q)
                     else '' end));
end $$;
revoke execute on function public.fn_banco_pagador_alta(uuid, text, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_pagador_alta(uuid, text, text) to authenticated;

-- ---------------------------------------------------------------------
-- 3 · LA MARCA y lo que un auditor lee: los de la c6-banco.sql de hoy (sus
--     secciones 0 y 13), tal cual.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026121801::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;

comment on function public.fn_banco_pagador_alta(uuid, text, text) is 'c6 (C-F33): «este pagador paga por el cliente de esta obra», desde un depósito del banco; el nombre, como lo escribe el banco en ese depósito (todas sus palabras, enteras). No es SECURITY DEFINER (el dueño, con sus permisos y su policy) y no registra nada: lo que mande después ese pagador va primero contra lo de su cliente por el monto exacto; y los demás depósitos suyos que ya esperaban rehacen ya su propuesta (el motor en «solo proponer»: nada se casa; hasta 12 y 2.5 s; devuelve rehechas y quedan).';
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';

-- ---------------------------------------------------------------------
-- 4 · EL SELLO de las huellas del banco y de las del libro, como al final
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
    perform set_config('mx_f33a.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql (arreglo C-F33 alta del 18-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     se para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_f33a.antes', true) = '2026121801';
  v_sello boolean := coalesce(current_setting('mx_f33a.sello', true), '') = 'si';
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_cta   text;
  v_n     int;
  v_q     int;
  v_ctx   jsonb;
  v_m     public.movimientos_banco;
  v_r     jsonb;
  v_res   text;
  v_esp   text;
  v_err   text;
  v_lee   text;
begin
  if public.fn_banco_version() is distinct from 2026121801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026121801.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la marca del banco 2026121801 (este arreglo ya estaba pegado): no se cambió nada'
                             else 'ok: la marca del banco pasó a 2026121801' end;
  -- las dos funciones, con sus permisos de siempre: el motor, sin llamar desde fuera; decirlo, solo con sesión (y por dentro, solo
  -- el dueño), sin ser SECURITY DEFINER
  if has_function_privilege('authenticated', 'public.fn_banco_casar_interno(text,date,uuid,boolean)', 'execute')
     or has_function_privilege('anon', 'public.fn_banco_casar_interno(text,date,uuid,boolean)', 'execute')
     or has_function_privilege('service_role', 'public.fn_banco_casar_interno(text,date,uuid,boolean)', 'execute')
     or (select p.prosecdef from pg_proc p where p.oid = 'public.fn_banco_casar_interno(text,date,uuid,boolean)'::regprocedure)
     or (select p.prosecdef from pg_proc p where p.oid = 'public.fn_banco_pagador_alta(uuid,text,text)'::regprocedure)
     or not has_function_privilege('authenticated', 'public.fn_banco_pagador_alta(uuid,text,text)', 'execute')
     or has_function_privilege('anon', 'public.fn_banco_pagador_alta(uuid,text,text)', 'execute')
     or has_function_privilege('service_role', 'public.fn_banco_pagador_alta(uuid,text,text)', 'execute')
     or (select count(*) from pg_proc p
          where p.pronamespace = 'public'::regnamespace and p.proname in ('fn_banco_casar_interno', 'fn_banco_pagador_alta')
            and position('mx_banco.solo_proponer' in p.prosrc) > 0) <> 2 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: las dos funciones no quedaron como deben (con sus permisos de siempre: '
                'el motor, sin llamar desde fuera; decir quién paga, solo con tu sesión). Avisa.';
  end if;
  v_filas := v_filas || 'ok: decir quién paga por un cliente sigue siendo solo tuyo (ni sin sesión ni el equipo), no es SECURITY DEFINER, y el motor del casado sigue sin poder llamarse desde fuera; ninguna función nueva'::text;
  -- EL MODO «SOLO PROPONER» NO CASA NADA: se le pide al motor, para cada depósito que espera, en ese modo, y se mira que ninguno
  -- cambió de estado ni tiene asiento nuevo; y todo eso se deshace (no queda ni la propuesta rehecha)
  begin
    select count(*), coalesce(md5(string_agg(m.id::text || m.estado || coalesce(m.asiento_id::text, ''), ',' order by m.id)), '') into v_n, v_res
      from public.movimientos_banco m;
    perform set_config('mx_banco.solo_proponer', '1', true);
    v_q := 0;
    for v_m in select * from public.movimientos_banco x
                where x.estado = 'pendiente' and x.monto > 0 and left(x.cuenta, 2) = '10' order by x.fecha desc, x.id limit 5 loop
      perform public.fn_banco_casar_interno(null, null, v_m.id, true);
      v_q := v_q + 1;
    end loop;
    perform set_config('mx_banco.solo_proponer', '', true);
    select coalesce(md5(string_agg(m.id::text || m.estado || coalesce(m.asiento_id::text, ''), ',' order by m.id)), '') into v_esp
      from public.movimientos_banco m;
    raise exception using errcode = 'MXT33';
  exception
    when sqlstate 'MXT33' then null;
    when lock_not_available then
      raise exception using errcode = 'MX000',
        message = 'El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: la app estaba usando el banco en ese momento. Vuelve a pegarlo en un '
                  'minuto.';
    when others then
      v_err := sqlstate || ': ' || left(sqlerrm, 300);
  end;
  perform set_config('mx_banco.solo_proponer', '', true);
  if v_err is not null or v_res is distinct from v_esp then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: el motor en «solo proponer» %s. Avisa.',
                       coalesce('falló (' || v_err || ')', 'casó o registró algo, y no debe'));
  end if;
  v_filas := v_filas || (case when v_q = 0
    then 'ok: ahora no espera ningún depósito en el banco con que probarlo; el modo «solo proponer» del motor está puesto y no casa ni registra nada'
    else format('ok: probado con %s (y deshecho al momento: no queda nada): rehacer su propuesta en «solo proponer» no casa ni registra nada',
                case when v_q = 1 then 'el depósito que espera' else 'los ' || v_q || ' depósitos más nuevos que esperan' end) end)::text;
  -- lo que ya dijiste de quién paga, y los depósitos suyos que esperan sin traerlo todavía (se dice; no se toca)
  select count(*) into v_n from public.banco_pagadores a where a.activa;
  select count(*) into v_q
    from public.movimientos_banco x
   where x.estado = 'pendiente' and x.monto > 0 and left(x.cuenta, 2) = '10'
     and exists (select 1 from public.banco_pagadores a
                  where a.activa
                    and not exists (select 1 from regexp_split_to_table(a.pagador, ' ') w(w)
                                     where position(' ' || w.w || ' '
                                                    in ' ' || btrim(regexp_replace(upper(concat_ws(' ', x.desc_norm, x.memo)),
                                                                                   '[^[:alnum:]#&]+', ' ', 'g')) || ' ') = 0)
                    and not coalesce(jsonb_typeof(x.propuesta->'pagador'->'alias') = 'array'
                                     and x.propuesta->'pagador'->'alias' @> jsonb_build_array(jsonb_build_object('id', a.id)), false));
  v_filas := v_filas || (case when v_n = 0
    then 'ok: todavía no has dicho de ningún pagador que paga por un cliente; cuando lo digas en un depósito, los demás depósitos suyos que esperen lo traerán al momento'
    else format('ok: has dicho %s que %s por un cliente; desde ahora, al decir otro, sus demás depósitos que esperan lo traen al momento%s',
                case when v_n = 1 then 'de 1 pagador' else 'de ' || v_n || ' pagadores' end, case when v_n = 1 then 'paga' else 'pagan' end,
                case when v_q > 0 then format(' (ahora hay %s de los ya dichos que %s sin traerlo: con «Casar otra vez» lo %s)', v_q,
                                              case when v_q = 1 then 'espera' else 'esperan' end, case when v_q = 1 then 'traerá' else 'traerán' end)
                     else '' end) end)::text;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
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
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  if v_ya is distinct from (not v_sello) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: lo que había en la base no era ni el banco de antes ni el de este '
                'arreglo, tal cual (sus huellas cambiaron de una forma que no se espera). Pega la c6-banco.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format(case when v_ya then 'ok: ya tenía las huellas del banco (%s) y las del libro (%s) selladas con esto, y sus protecciones siguen en verde'
                                    else 'ok: las huellas del banco (%s) y las del libro (%s), selladas con lo de hoy, y sus protecciones en verde' end,
                               (select count(*) from public.fn_banco_huellas()), (select count(*) from public.fn_libro_huellas()));
  if current_setting('mx_f33a.foto', true) is distinct from (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, m.posible_duplicado_de, m.duplicado, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', f.id, f.monto, f.pagada, f.cobrado, f.cobrada_el, f.metodo_cobro, f.estado)), '' order by f.id)), '') from public.facturas f),
            (select count(*) || ':' || count(*) filter (where c.estado = 'vigente') from public.cobros c),
            (select count(*) from public.aplicaciones_cobro),
            (select count(*) || ':' || coalesce(md5(string_agg(concat_ws('~', c.id, c.estado, c.saldo_statement, c.diferencia, c.hash_partidas), '' order by c.id)), '') from public.conciliaciones c),
            (select count(*) from public.banco_pagadores),
            (select count(*) from public.cuentas)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («decir quién paga rehace ya sus demás depósitos») NO se aplicó, no se tocó nada: los movimientos del banco, sus cargas, los asientos, las facturas, los '
                'cobros o las conciliaciones no quedaron como estaban (¿alguien usaba la app en ese momento?). Vuelve a pegarlo en un '
                'minuto; si se repite, avisa.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los movimientos del banco y sus propuestas, las cargas, los asientos, las facturas, los cobros, las conciliaciones, quién paga por un cliente y las cuentas siguen como estaban'::text;
  v_filas := v_filas || case when v_ya then 'ok: listo, ya estaba todo puesto. Si no tocaste «Casar otra vez» en Contabilidad → Bandeja después de pegarlo la primera vez, tócalo una vez'
                             else 'ok: listo. En Contabilidad → Bandeja toca «Casar otra vez» una vez (con la marca nueva del banco, lo que espera se propone otra vez). La pantalla de hoy sigue valiendo; cuando se publique la nueva, dirá cuántos depósitos más lo traen' end::text;
  perform set_config('mx_f33a.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_f33a.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
