-- =====================================================================
-- Arreglo del 18-dic-2026 (C-F32): LO QUE COBRA LA PROPIA TARJETA NO ESPERA
-- UN RECIBO. Para la base que ya tiene pegado el lote del 14-dic (la
-- Bandeja de la marca 2026121404). Se pega ENTERO en el SQL Editor y se
-- ejecuta (Run) de una vez. Pegarlo dos veces no cambia nada (la segunda
-- dice «ya tenía»).
--
-- POR QUÉ. Los intereses de la tarjeta, su anualidad (o la renovación), el
-- recargo por pagar tarde o la comisión por comprar fuera los cobra la
-- propia tarjeta: no tienen ni tendrán recibo, y no van a ninguna obra. El
-- banco reconoce algunos; los demás se quedaban en la Bandeja «esperando su
-- recibo», como la compra de una tienda (en la Bandeja de hoy, la
-- renovación de la anualidad de una tarjeta).
--
-- QUÉ HACE: lo mismo que deja la c17-bandeja.sql de hoy (marca 2026121801),
-- sin volver a pegarla entera.
--   · La Bandeja reconoce esos cargos por lo que escribe el banco, mirado
--     ENTERO: solo si todo el texto es de los que usa una tarjeta para esto
--     («INTEREST CHARGE ON PURCHASES», «RENEWAL MEMBERSHIP FEE», «LATE
--     FEE», «FOREIGN TRANSACTION FEE»…). Si trae el nombre de un comercio
--     (la cuota anual de un club, de una tienda), NO: eso lo cobra el
--     comercio y sigue como siempre.
--   · Su tarjeta te propone el gasto, sin obra y sin pedir recibo: los
--     intereses a «Intereses» (7100) y lo demás a «Cargos del banco y de la
--     tarjeta» (6130), las cuentas que el banco ya usa para eso. Tú lo
--     confirmas con «Así es»; si hay varios, salen juntos en un grupo
--     («Intereses de la tarjeta», «Cargos de la tarjeta o del banco»).
--   · Solo en un cargo: nunca en un depósito. Lo que el banco ya reconocía
--     sigue igual. Y si tú ya dijiste otra cosa de ellos, manda lo tuyo.
--   · NADA SE REGISTRA SOLO: son propuestas con su «Así es».
--
-- LO QUE NO TOCA: el libro (al pegarlo no se registra nada), ningún
-- movimiento del banco, lo que recuerdas, lo ya contestado, ninguna tabla
-- ni permiso. Cambia dos funciones de la Bandeja (de quién es un movimiento
-- y la recomendación), añade una (la que reconoce esos cargos) y la marca
-- pasa a 2026121801.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL enseña filas «ok:»;
-- si algo no sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: nada que tocar. Al abrir la Bandeja, esos cargos ya traen su
-- propuesta (no hace falta «Casar otra vez»).
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver bigint;
  v_h   text;
  v_x   text;
  v_f   text := '';
  v_mal text := '';
  v_nue int := 0;
  v_vie int := 0;
  -- función (con sus argumentos), su huella en la Bandeja de la marca 2026121404 («-»: es nueva, no estaba) y la de hoy
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', '5f521f6543d23c892a01f26d7658e61b', 'a82ddc60dccb623bcd80ef3eb7be9143'],
    array['fn_bandeja_emisor(text)', '-', 'bf7fb333792c99efe56155962fc2debd'],
    array['fn_bandeja_contraparte(text,text,numeric,text,text)', '5b864426ac8312ae583d744bdc08bcfe', '002c4407ad879079e0cf0da4d05e55f1'],
    array['fn_bandeja_recomendar(uuid,jsonb)', 'bb25e097d9a3b6c6365127862be10193', '32370246eb36fdc233bfca3bf82b8c80']];
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_leer(jsonb)') is null
     or to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)') is null or to_regclass('public.bandeja_config') is null
     or to_regclass('public.bandeja_hechos') is null or to_regclass('public.bandeja_memoria') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: esta base no tiene la Bandeja nueva (c17-bandeja.sql) pegada.';
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026121404 and v_ver is distinct from 2026121801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: es '
                       'para la Bandeja de la marca 2026121404, y esta base tiene la de la %s. %s', v_ver,
                       case when v_ver > 2026121801 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026121404
                            then 'Falta pegar antes el lote del 14-dic (sus archivos de la Bandeja; el último, 2026-12-14-bandeja-cobros.sql, deja la marca 2026121404). Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  -- (lo que las funciones de hoy llaman, y las columnas que leen)
  foreach v_x in array array['fn_banco_clasificar', 'fn_banco_dice_nomina', 'fn_bandeja_comercio', 'fn_bandeja_sugerida', 'fn_bandeja_dia',
                             'fn_bandeja_elige', 'fn_bandeja_exigir_dueno', 'fn_bandeja_facturas', 'fn_bandeja_grande', 'fn_bandeja_memoria_vale',
                             'fn_bandeja_num', 'fn_bandeja_obra_cabe', 'fn_bandeja_obra_del_dia', 'fn_bandeja_obra_dia_no', 'fn_bandeja_opcion_cero',
                             'fn_bandeja_opcion_huella', 'fn_bandeja_opcion_pide', 'fn_bandeja_opcion_texto', 'fn_bandeja_prestamista',
                             'fn_bandeja_tarifa', 'fn_bandeja_usd', 'fn_bandeja_validar', 'fn_bandeja_cuenta_prov', 'fn_bandeja_cobro_de',
                             'fn_desde_editor', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('movimientos_banco', 'propuesta'), ('movimientos_banco', 'desc_norm'), ('bandeja_hechos', 'deshecho_el'), ('cuentas', 'regla_obra'), ('banco_descriptores', 'cuenta'), ('tarjetas', 'ultimos4'))
         as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
                       'Falta pegar antes el lote del 14-dic; si ya está pegado, avisa.', v_f);
  end if;
  -- (las huellas de lo que este arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if v_h is null and c_esperado[v_i][2] = '-' then
      v_vie := v_vie + 1;   -- (una función nueva de este arreglo: antes no estaba)
    elsif v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s no es la de la marca 2026121404 ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja; y no quedó a medias)
  if (v_ver = 2026121801 and v_vie > 0) or (v_ver = 2026121404 and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: la Bandeja dice que es de la marca %s, pero sus funciones no '
                       'son las de esa marca. Pega la c17-bandeja.sql de hoy, entera.', v_ver);
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: los permisos de la Bandeja no están como los deja su archivo '
                       '(%s). Eso va antes: pega la c17-bandeja.sql de hoy, entera.', left(v_x, 400));
  end if;
  perform set_config('mx_f32.ya', case when v_ver = 2026121801 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  perform set_config('mx_f32.foto_sql', $q$
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(m.id::text || m.estado || coalesce(m.asiento_id::text, '') || coalesce(m.casado_clase, ''), ',' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(max(a.creado_el)::text, '') from public.asientos a),
      (select count(*) || ':' || coalesce(md5(string_agg(b.id::text || coalesce(b.deshecho_el::text, ''), ',' order by b.id)), '')
         from public.bandeja_hechos b),
      (select count(*) || ':' || coalesce(md5(string_agg(b.clave || b.accion || b.datos::text || b.solo::text || b.activa::text, ',' order by b.clave)), '')
         from public.bandeja_memoria b),
      (select count(*) || ':' || coalesce(md5(string_agg(d.id::text || d.estado, ',' order by d.id)), '') from public.bandeja_dimelo d),
      (select count(*) || ':' || coalesce(md5(string_agg(k.id::text || k.estado, ',' order by k.id)), '') from public.contador_propuestas k),
      (select md5(g::text) from public.bandeja_config g where g.id = 1)))$q$, true);
  execute current_setting('mx_f32.foto_sql') into v_x;
  perform set_config('mx_f32.foto', v_x, true);
  perform set_config('mx_f32.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca; la función que reconoce lo que cobra la propia tarjeta; de
--     quién es un movimiento (esos cargos, en sus dos contrapartes); y la
--     recomendación (su gasto sin obra, a la cuenta que el banco ya usa).
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026121801::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

create or replace function public.fn_bandeja_emisor(p_desc_norm text) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  c_voc constant text[] := array[
    'INTEREST', 'CHARGE', 'CHARGES', 'CHARGED', 'FINANCE', 'FEE', 'FEES',
    'ON', 'FOR', 'OF', 'TO', 'THE', 'AND',
    'PURCHASE', 'PURCHASES', 'PURCH', 'PAY', 'OVER', 'TIME', 'STANDARD', 'MINIMUM', 'PLAN', 'PROMOTIONAL', 'DEFERRED', 'BILLED',
    'CASH', 'ADVANCE', 'ADVANCES', 'BALANCE', 'BALANCES', 'TRANSFER', 'TRANSFERS',
    'ANNUAL', 'YEARLY', 'RENEWAL', 'MEMBERSHIP', 'CARD', 'CARDMEMBER', 'ACCOUNT',
    'LATE', 'PAYMENT', 'PAST', 'DUE', 'PENALTY', 'RETURNED', 'OVERLIMIT', 'LIMIT',
    'FOREIGN', 'TRANSACTION', 'TRANSACTIONS', 'INTERNATIONAL', 'INTL', 'CURRENCY', 'CONVERSION'];
  c_cual constant text[] := array['ANNUAL', 'YEARLY', 'RENEWAL', 'MEMBERSHIP', 'LATE', 'PAST', 'PENALTY', 'RETURNED', 'OVERLIMIT', 'LIMIT',
                                  'FOREIGN', 'INTERNATIONAL', 'INTL', 'CURRENCY', 'ADVANCE', 'ADVANCES', 'TRANSFER', 'TRANSFERS'];
  v     text := upper(btrim(coalesce(p_desc_norm, '')));
  w     text[];
  x     text;
  v_q   boolean := false;
  v_int boolean;
  v_fee boolean;
begin
  if v = '' or length(v) > 90
     or not (position('FEE' in v) > 0 or position('INTEREST' in v) > 0 or position('CHARGE' in v) > 0) then
    return null;
  end if;
  w := array_remove(string_to_array(translate(v, '#&*.,;:/\-_()[]''"+=!?@$%', '                          '), ' '), '');
  if w is null or cardinality(w) = 0 or cardinality(w) > 12 then
    return null;
  end if;
  foreach x in array w loop
    continue when translate(x, '0123456789', '') = '';
    if not (x = any (c_voc)) then
      return null;
    end if;
    v_q := v_q or x = any (c_cual);
  end loop;
  v_int := ('INTEREST' = any (w) or 'FINANCE' = any (w)) and w && array['CHARGE', 'CHARGES', 'CHARGED'];
  v_fee := w && array['FEE', 'FEES'] or ('LATE' = any (w) and w && array['CHARGE', 'CHARGES']);
  return case when v_int and not (w && array['FEE', 'FEES']) then 'interes'
              when v_fee and v_q and not ('INTEREST' = any (w)) and not ('FINANCE' = any (w)) then 'cargo' end;
end $$;
revoke execute on function public.fn_bandeja_emisor(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_emisor(text) to authenticated;
comment on function public.fn_bandeja_emisor(text) is 'c17: si un cargo lo cobra el propio emisor de la tarjeta o el banco, por su descripción normalizada ENTERA (todas sus palabras son de las de un emisor; con el nombre de un comercio, no): «interes» (intereses), «cargo» (la anualidad o su renovación, un recargo, una comisión) o nulo. No lleva recibo ni obra.';

create or replace function public.fn_bandeja_contraparte(p_desc_norm text, p_memo text, p_monto numeric, p_tipo text, p_cheque text)
returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_proc constant text := '(?:^| )(INTUIT|QBPAYMENTS|QUICKBOOKS|QB PAYMENTS|STRIPE|SQUARE|SQ|PAYPAL|CLOVER|BANKCARD|MERCHANT|WORLDPAY)(?: |$)';
  v    text := upper(btrim(coalesce(p_desc_norm, '')));
  e    text;    -- con un espacio a cada lado: «( |^)X( |$)» es « X »
  t    text;    -- y además sin # ni &: el borde de una palabra es un espacio
  m    text[];
  r    text[] := '{}';
  x    text;
  v_n  text;
  sg   jsonb;
begin
  e := ' ' || v || ' ';
  t := translate(e, '#&', '  ');
  if coalesce(p_tipo, '') = 'CHECK' or nullif(btrim(coalesce(p_cheque, '')), '') is not null
     or split_part(v, ' ', 1) in ('CHECK', 'CHEQUE', 'CHK') then
    return jsonb_build_object('clase', 'cheque', 'nombre', 'Cheque' || coalesce(' ' || nullif(btrim(p_cheque), ''), ''));
  end if;
  -- (18-dic, C-F32) lo que cobra el propio emisor de la tarjeta (o el banco): antes que nada más, porque sus palabras («CASH
  -- ADVANCE FEE», «BALANCE TRANSFER FEE», «LATE PAYMENT FEE») son también las de un cajero, un traspaso o un pago
  if p_monto < 0 then
    x := fn_bandeja_emisor(v);
    if x is not null then
      return jsonb_build_object('clase', 'comercio', 'emisor', x,
                                'clave', 'C:EMISOR ' || case x when 'interes' then 'INTERESES' else 'CARGOS' end,
                                'nombre', case x when 'interes' then 'Intereses de la tarjeta' else 'Cargos de la tarjeta o del banco' end);
    end if;
  end if;
  if coalesce(p_tipo, '') = 'ATM' or position(' ATM ' in e) > 0 or position('CASH WITHDRAWAL' in v) > 0 or position('CASH DEPOSIT' in v) > 0 then
    return jsonb_build_object('clase', 'cajero', 'nombre', case when p_monto > 0 then 'Depósito de efectivo' else 'Retiro de cajero' end);
  end if;
  if position('ZELLE' in v) > 0 or position('VENMO' in v) > 0 or position('CASH' in v) > 0 then
    m := regexp_match(v, '(?:^| )(?:ZELLE|VENMO|CASH ?APP)(?: (?:PAYMENT|TRANSFER|INSTANT|PMT))* (?:TO|FROM) (.+)$');
    if m is not null or position(' ZELLE ' in e) > 0 or position(' VENMO ' in e) > 0 then
      if m is not null then
        foreach x in array string_to_array(m[1], ' ') loop
          continue when x = '';
          exit when translate(x, '0123456789', '') <> x or x in ('CONF', 'CONFIRMATION', 'REF', 'ID', 'MEMO', 'JPM', 'BAC', 'WFCT', 'ON', 'FOR', 'VIA');
          r := r || x;
          exit when cardinality(r) >= 4;
        end loop;
      end if;
      v_n := nullif(array_to_string(r, ' '), '');
      return jsonb_strip_nulls(jsonb_build_object(
        'clase', case when p_monto < 0 then 'zelle_a' else 'zelle_de' end,
        'clave', case when v_n is not null then 'Z' || case when p_monto < 0 then '>' else '<' end || ':' || v_n end,
        -- (el nombre como se escribe: «Zz Alfa Holdings Llc» no; las siglas —LLC, INC, lo que no lleva vocales— se quedan en mayúsculas)
        'nombre', coalesce((select string_agg(case when z.w in ('LLC', 'INC', 'CORP', 'LLP', 'PLLC', 'LP', 'PA', 'USA', 'DBA')
                                                        or translate(z.w, 'AEIOUY', '') = z.w then z.w else initcap(z.w) end,
                                              ' ' order by z.i)
                              from unnest(r) with ordinality as z(w, i)), 'Zelle')));
    end if;
    m := null;
  end if;
  if fn_banco_dice_nomina(v, p_memo) then
    return jsonb_build_object('clase', 'nomina', 'nombre', 'Nómina');
  end if;
  if coalesce(p_tipo, '') = 'XFER'
     or position('ONLINE TRANSFER' in v) > 0 or position('TRANSFER TO' in v) > 0 or position('TRANSFER FROM' in v) > 0
     or position(' XFER ' in e) > 0 or position(' AMEX ' in e) > 0 or position('AMERICAN EXPRESS' in v) > 0
     or position('CREDIT CARD' in v) > 0 or position('CREDIT CRD' in v) > 0
     or position('CARDMEMBER SERV' in v) > 0 or position('CARD MEMBER SERV' in v) > 0 then
    return jsonb_build_object('clase', 'transferencia', 'nombre', 'Entre cuentas');
  end if;
  -- («AUTOPAY» y «THANK YOU»: el abono que recibe la tarjeta, o un cargo que nombra una tarjeta. El cobro automático de un comercio, no)
  if (position('THANK YOU' in v) > 0 or position('AUTOPAY' in v) > 0)
     and (p_monto > 0
          or position('CHASE CARD' in v) > 0 or position('CAPITAL ONE' in v) > 0 or position('CITI CARD' in v) > 0
          or position('CITICARD' in v) > 0 or position(' DISCOVER ' in t) > 0 or position('BARCLAY' in v) > 0
          or position('EPAYMENT' in v) > 0 or position(' CARD ' in t) > 0
          or exists (select 1 from tarjetas tj
                      where coalesce(tj.activa, true) and nullif(btrim(coalesce(tj.ultimos4, '')), '') is not null
                        and position(' ' || tj.ultimos4 || ' ' in t) > 0)) then
    return jsonb_build_object('clase', 'transferencia', 'nombre', 'Entre cuentas');
  end if;
  if position('INTUIT' in v) > 0 or position('QBPAYMENTS' in v) > 0 or position('QUICKBOOKS' in v) > 0 or position('QB PAYMENTS' in v) > 0
     or position('STRIPE' in v) > 0 or position('SQUARE' in v) > 0 or position(' SQ ' in e) > 0 or position('PAYPAL' in v) > 0
     or position('CLOVER' in v) > 0 or position('BANKCARD' in v) > 0 or position('MERCHANT' in v) > 0 or position('WORLDPAY' in v) > 0 then
    m := regexp_match(v, c_proc);
  end if;
  if m is not null then
    x := case when m[1] in ('INTUIT', 'QBPAYMENTS', 'QUICKBOOKS', 'QB PAYMENTS') then 'INTUIT'
              when m[1] in ('SQUARE', 'SQ') then 'SQUARE'
              when m[1] in ('BANKCARD', 'MERCHANT') then 'TARJETAS' else m[1] end;
    v_n := case x when 'INTUIT' then 'Intuit Payments (QuickBooks)' when 'TARJETAS' then 'Cobros con tarjeta' else initcap(x) end;
  end if;
  if p_monto > 0 then
    if m is not null then
      return jsonb_build_object('clase', 'procesador', 'clave', 'P:' || x, 'nombre', v_n, 'proc', x);
    end if;
    -- quién paga: detrás de la marca del banco, si la hay; el nombre del canal no es de nadie
    m := regexp_match(v, '^(?:.* )?(?:BNF|B O|ORIGINATOR|REMITTER|ORDERING CUSTOMER) (.+)$');
    if m is null then
      m := regexp_match(v, '^(?:.* )?(?:RECD FROM|RECEIVED FROM|DEPOSIT FROM|PAYMENT FROM|CREDIT FROM) (.+)$');
    end if;
    if m is not null then
      v_n := fn_bandeja_comercio(regexp_replace(m[1], ' (REF|TRN|ID|SRF|OBI|RFB|IMAD|OMAD|BBI|SSN|ORIG ID|CO ENTRY|SEC|DESC|IND ID|IND NAME)( .*)?$', ''));
    elsif v ~ '^(REAL TIME (PAYMENT|TRANSFER)|RTP|FEDWIRE|FED WIRE|INCOMING (WIRE|DOMESTIC)|WIRE (TRANSFER|TYPE|IN|FROM)|DOMESTIC WIRE|INTERNATIONAL WIRE|CHIPS|BOOK TRANSFER|FUNDS TRANSFER|ACH CREDIT|ELECTRONIC DEPOSIT)( |$)' then
      v_n := null;
    else
      v_n := fn_bandeja_comercio(v);
    end if;
    return jsonb_strip_nulls(jsonb_build_object('clase', 'deposito', 'clave', 'D:' || v_n, 'nombre', coalesce(v_n, 'Depósito')));
  end if;
  -- lo que el procesador COBRA por los cobros con tarjeta: su propia clave
  if m is not null and (position(' FEE' in t) > 0 or position('DISCOUNT' in v) > 0 or position('PROCESSING' in v) > 0 or position(' MERCH' in t) > 0) then
    return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || x || ' COMISIONES', 'nombre', v_n || ' · comisiones de tarjeta', 'comision', true);
  end if;
  v_n := fn_bandeja_comercio(v);
  if v_n is null then
    return jsonb_build_object('clase', 'otro', 'nombre', 'Sin nombre');
  end if;
  -- un ayuntamiento o un condado: la clave lleva QUÉ cobra, si la descripción lo dice (un permiso, o la luz y el agua)
  if position(' CITY OF ' in t) > 0 or position(' COUNTY ' in t) > 0 or position(' TOWN OF ' in t) > 0 or position(' VILLAGE OF ' in t) > 0 then
    sg := fn_bandeja_sugerida(v);
    if sg->>'cuenta' = '5400' then
      return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || v_n || ' PERMISOS', 'nombre', v_n || ' · permisos');
    elsif sg->>'cuenta' = '6110' then
      return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || v_n || ' SERVICIOS', 'nombre', v_n || ' · luz y agua');
    end if;
  end if;
  return jsonb_build_object('clase', 'comercio', 'clave', 'C:' || v_n, 'nombre', v_n);
end $$;
revoke execute on function public.fn_bandeja_contraparte(text, text, numeric, text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_contraparte(text, text, numeric, text, text) to authenticated;
comment on function public.fn_bandeja_contraparte(text, text, numeric, text, text) is 'c17: la contraparte de un movimiento del banco: {clase (cheque, cajero, zelle_a, zelle_de, nomina, transferencia, procesador, deposito, comercio, otro), clave (el grupo; nula si no dice quién: el canal de un pago no es de nadie; la de un ayuntamiento o un condado lleva qué cobra: PERMISOS o SERVICIOS; lo que cobra el propio emisor de la tarjeta, EMISOR INTERESES o EMISOR CARGOS, con `emisor`), nombre}.';

create or replace function public.fn_bandeja_recomendar(p_movimiento uuid, p_ctx jsonb default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  mem     bandeja_memoria;
  q       record;
  h       record;
  c       jsonb;
  ops     jsonb;
  v_fact  jsonb;
  v_suyas jsonb;
  cb      jsonb;
  pr      jsonb;
  ob      jsonb;
  sg      jsonb;
  v       jsonb;
  v_mot   text;
  v_acc   text;
  v_dat   jsonb := '{}'::jsonb;
  v_por   text;
  v_fte   text;
  v_dia   date;
  v_proc  text;
  v_cli   text;
  v_n     int;
  v_k     int;
  v_cta   text;
  v_tope  numeric;
  v_ia    uuid;
  v_oia   text;
  v_firme boolean := false;
  v_cero  text;
  v_unica boolean;
  v_varias boolean;
  v_otra  text;
  v_of    date;
  v_neto  boolean := false;
  v_netok boolean := false;
  v_cf    date;
  v_cm    numeric;
  v_obno  text;
  v_cabe  text;
  v_cabia boolean := false;
  v_caia  text;
  v_gran  jsonb;
  v_gtxt  text;
  v_pnom  text;
  v_pdebe numeric;
  v_qb    jsonb;
  v_qbi   int;
  v_pagi  int;
  v_pagk  int := 0;
  v_suyo  boolean := false;
  v_emi   text;
  c_tr    constant text[] := array['transferencia_otro_lado', 'cobro_que_lo_nombra', 'otro_lado_clasificado'];
  -- (14-dic, integración) los motivos de c6 de un depósito que puede ser el cobro de un cliente
  c_dep   constant text[] := array['deposito_sin_cobro', 'deposito_parcial', 'deposito_sin_factura', 'deposito_cobro', 'deposito_cobros',
                                   'deposito_otro_cobro', 'varios_candidatos'];
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' then
    return null;
  end if;
  -- (fn_bandeja_leer ya calculó la contraparte de cada movimiento y qué pendientes pueden ser de un prestamista: no se repite)
  c := coalesce(p_ctx->'c', fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque));
  v_mot := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  ops := case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones' else '[]'::jsonb end;
  v_n := jsonb_array_length(ops);
  v_dia := coalesce(m.fecha_transaccion, m.fecha);
  v_proc := case when c->>'clase' = 'procesador' then c->>'proc' end;
  -- (14-dic, integración, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS (lo dice c6: propuesta.pago_qb, clase «pago»). QuickBooks Payments
  -- manda el pago ENTERO de una factura (o de dos o tres juntas) y su comisión llega aparte, en otro cargo: no es el depósito de un
  -- procesador que junta cobros con tarjeta ya descontada su comisión. Ni sus tarifas (fn_bandeja_tarifa), ni su aviso
  v_qb := case when m.monto > 0 and m.propuesta->'pago_qb'->>'clase' = 'pago' then m.propuesta->'pago_qb' end;
  if v_qb is not null then
    v_proc := null;
  end if;
  -- (14-dic, integración, C-F33) QUIÉN PAGA POR UN CLIENTE: c6 puso primero lo del cliente de un pagador que Edgar ya dijo, por el
  -- monto EXACTO, y lo marcó «pagador». Cuántas opciones así hay, y la primera
  if m.monto > 0 and coalesce(m.propuesta->'pagador'->>'exacta', '') = 'true' then
    select min(t.n)::int - 1, count(*) into v_pagi, v_pagk
      from jsonb_array_elements(ops) with ordinality as t(o, n)
     where coalesce(t.o->>'pagador', '') = 'true';
  end if;
  -- (cuarta vuelta) la opción 0 de c6: ¿la única de su puerta sin porqué, una de varias, o «con su motivo»?
  v_cero := case when v_n > 0 then fn_bandeja_opcion_cero(ops) end;
  v_unica := coalesce(v_cero = 'unica', false);
  v_varias := coalesce(v_cero = 'varias', false);
  -- (quinta vuelta) EL COBRO ANOTADO «DEPOSITADO NETO DE SU COMISIÓN» ES UNA SUPOSICIÓN DE c6, NO UNA CERTEZA. Para c6 vale con que
  -- al depósito le falte hasta un 3.5 % más 0.30 respecto de un cobro anotado sin depositar de los últimos 30 días: no mira quién
  -- deposita ni si el cobro fue con tarjeta. La cuarta vuelta lo recomendaba arriba, con su «Así es»: con un cheque anotado a mano y
  -- el Zelle de OTRA persona por un poco menos, un toque casaba ese Zelle con el cobro del cheque y mandaba la diferencia a
  -- comisiones (y el cheque, al llegar, ya no tenía con qué casar). Ahora se recomienda solo si lo deposita un PROCESADOR DE
  -- TARJETAS y lo que falta es lo que ese procesador se queda por un cobro así (una de sus tarifas: fn_bandeja_tarifa); si no, la
  -- tarjeta sigue su orden de siempre (lo recordado, las facturas) y, si nada lo explica, PREGUNTA (el aviso de abajo)
  v_neto := m.monto > 0 and v_mot = 'deposito_otro_cobro' and ops->0->>'llamar' = 'fn_banco_casar_con'
            and coalesce(ops->0->'args'->'p_con' ? 'comision', false);
  if v_neto then
    select k.fecha, k.monto into v_cf, v_cm from cobros k where k.id::text = ops->0->'args'->'p_con'->>'cobro';
    v_netok := v_proc is not null and v_cm is not null and fn_bandeja_tarifa(v_proc, array[v_cm], v_cm - m.monto) is not null;
  end if;
  -- Lo que se contesta en otra parte, o en «Más opciones»: se dice en llano.
  if m.posible_duplicado_de is not null and m.duplicado is null then
    return jsonb_build_object('fuente', 'banco',
      'aviso', 'Se parece a otro movimiento que ya está. Dime primero si es el mismo o es otro: está en «Más opciones».');
  end if;
  -- (14-dic, integración, C-F33: varias cosas del libro por este monto, pero una sola es del cliente del pagador que Edgar dijo: esa
  -- se recomienda, abajo)
  if v_mot in ('nomina', 'ticket_en_bandeja', 'otro_total', 'quitada', 'devolucion', 'partida_apertura', 'partidas')
     or (v_mot = 'varios_candidatos' and v_n <> 1 and not (v_pagk = 1 and ops->v_pagi->>'llamar' = 'fn_banco_casar_con')) then
    return jsonb_build_object('fuente', 'banco', 'aviso', case v_mot
      when 'nomina' then 'Es de la nómina (Gusto): se casa desde Contabilidad → Nómina, no aquí.'
      when 'ticket_en_bandeja' then 'Ya subiste el recibo de esta compra, pero le falta un dato para entrar al libro. Cuando lo termines, este cargo se casa solo con él y con su obra.'
      when 'otro_total' then 'Hay un recibo que se le parece, pero con otro total. Corrige el total del recibo en la app y este cargo se casa solo con él.'
      when 'quitada' then 'El banco quitó este movimiento. Mira qué hacer con él en «Más opciones».'
      when 'devolucion' then 'Parece un cheque o un depósito que el banco devolvió. Dime de cuál es en «Más opciones».'
      when 'varios_candidatos' then 'Coincide con varias cosas que ya están en el libro. Elige cuál en «Más opciones».'
      else 'Puede ser algo que venía de QuickBooks, de antes del 1 de octubre. Míralo en «Más opciones».' end);
  end if;
  select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa;
  pr := case when p_ctx ? 'prest' and not (p_ctx->'prest' ? m.id::text) then null else fn_bandeja_prestamista(m.desc_norm) end;
  if m.monto > 0 then
    if v_mot = any (c_tr) and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot = any (c_tr) and v_varias then
      return fn_bandeja_elige(m.id);
    elsif coalesce((pr->>'otra_forma')::boolean, false) then
      -- (6b) LO QUE EL BANCO ESCRIBE DE UNA TERCERA FORMA de un prestamista que ya tiene algo dado de alta: tampoco el depósito
      -- se recomienda (antes salía «Es dinero de un préstamo de …» con su «Así es», e iba a la cuenta de un préstamo): se avisa
      return jsonb_build_object('fuente', 'app', 'pill', 'No lo contestes',
        'aviso', format('%s tiene %s y el banco escribe este depósito de otra forma: no lo contestes y avisa a quien te lleva la app. '
                        'No es el pago de un cliente.', pr->>'prestamista', pr->>'tiene'));
    elsif pr is not null then
      -- UN PRÉSTAMO NO ES UN COBRO: antes que cualquier factura (si c6 lo tomaba por el pago de una, lo dirá al tocar «Así es»)
      v_acc := 'prestamo'; v_dat := pr - 'conocido' - 'por'; v_fte := 'app';
      v_por := case when pr->>'por' = 'linea'
                    then format('El banco lo escribe como lo de tu línea de crédito de %s, que ya está dada de alta.', pr->>'prestamista')
                    else format('El banco dice que lo deposita %s, un prestamista%s.', pr->>'prestamista',
                                case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) end;
    elsif v_qb is not null and v_mot = any (c_dep) then
      -- (14-dic, integración, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS, con lo que c6 encontró entre las facturas que QuickBooks marcó
      -- pagadas esos días (sus opciones van marcadas «pago_qb»): UNA factura (o UNA suma de dos o tres) por este monto, esa; VARIAS,
      -- se pregunta cuál, con el número de cada factura y el día en que QuickBooks la marcó pagada; NINGUNA, lo que dice c6 (mirarlo
      -- en QuickBooks), sin proponer un anticipo ni hablar de comisiones; un cobro YA ANOTADO por este monto, ese (casarlo: otro
      -- cobro metería el mismo dinero dos veces). Si un cobro anotado de OTRO monto sigue libre, la opción de QuickBooks pide su nota
      -- (la puerta del banco la exige): la recomendación la pide también (pide_motivo)
      select min(t.n)::int - 1 into v_qbi
        from jsonb_array_elements(ops) with ordinality as t(o, n)
       where coalesce(t.o->>'pago_qb', '') = 'true';
      if v_qb->>'resultado' in ('unica', 'suma') and v_qbi is not null then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', v_qbi); v_fte := 'banco'; v_suyo := true;
        select case when count(*) = 0 then null
                    when count(*) = 1
                    then format('QuickBooks marcó pagada la factura %s el %s, justo por este monto: este depósito es ese pago (QuickBooks '
                                'Payments lo manda entero; su comisión llega aparte, en otro cargo).', min(x.f), min(x.d))
                    else format('QuickBooks marcó pagadas las facturas %s (%s), y juntas suman justo este depósito: QuickBooks a veces junta '
                                'varios pagos en uno.', string_agg(x.f, ' y ' order by x.k), string_agg('el ' || x.d, ', ' order by x.k)) end
          into v_por
          from (select '#' || (f->>'num') as f, fn_bandeja_dia((f->>'pagada_el')::date) as d, k
                  from jsonb_array_elements(coalesce(v_qb->'facturas', '[]'::jsonb)) with ordinality as t(f, k)
                 where (f->>'id') in (select e->>'factura_id'
                                        from jsonb_array_elements(coalesce(ops->v_qbi->'args'->'p_aplicaciones', '[]'::jsonb)) e)) x;
        if v_por is not null and fn_bandeja_opcion_pide(ops->v_qbi) && array['p_motivo', 'p_notas'] then
          v_por := v_por || ' Hay además un cobro anotado de otro monto que sigue sin su depósito: por eso te pido una nota que diga por '
                            'qué este dinero no es ese cobro.';
        end if;
      elsif v_qb->>'resultado' in ('varias', 'sumas') and v_qbi is not null then
        return jsonb_build_object(
          'fuente', 'banco', 'pill', 'Pago de QuickBooks',
          'aviso', case when v_qb->>'resultado' = 'varias'
                        then format('Es un pago en línea de QuickBooks (%s), y QuickBooks marcó pagadas varias facturas por este mismo monto '
                                    'esos días. ¿Cuál cobró? En QuickBooks, ese pago dice qué factura es.', fn_bandeja_usd(m.monto))
                        else format('Es un pago en línea de QuickBooks (%s). Ninguna factura sola es de este monto, pero hay varias '
                                    'combinaciones de facturas que QuickBooks marcó pagadas esos días y que juntas lo suman. ¿Cuál es? En '
                                    'QuickBooks, ese pago dice qué facturas cobró.', fn_bandeja_usd(m.monto)) end,
          'elige', (select jsonb_agg(jsonb_build_object(
                             'opcion', (t.n - 1)::int, 'huella', fn_bandeja_opcion_huella(t.o), 'texto', fn_bandeja_opcion_texto(t.o, m.monto, m.id),
                             -- (el botón: el número de cada factura y el día en que QuickBooks la marcó pagada)
                             'boton', coalesce((select string_agg(format('#%s (pagada el %s)', f->>'num', fn_bandeja_dia((f->>'pagada_el')::date)),
                                                                  ' + ' order by k)
                                                  from jsonb_array_elements(coalesce(v_qb->'facturas', '[]'::jsonb)) with ordinality as w(f, k)
                                                 where (f->>'id') in (select e->>'factura_id'
                                                                        from jsonb_array_elements(coalesce(t.o->'args'->'p_aplicaciones', '[]'::jsonb)) e)
                                                   -- (en una suma, cada factura una vez)
                                                   and k = (select min(k2) from jsonb_array_elements(v_qb->'facturas') with ordinality as w2(f2, k2)
                                                             where f2->>'id' = f->>'id')),
                                               t.o->>'texto'))
                           order by t.n)
                      from jsonb_array_elements(ops) with ordinality as t(o, n)
                     where coalesce(t.o->>'pago_qb', '') = 'true'));
      elsif v_qb->>'resultado' = 'cobro' and ops->0->>'llamar' = 'fn_banco_casar_con' and v_varias then
        return fn_bandeja_elige(m.id);
      elsif v_qb->>'resultado' = 'cobro' and ops->0->>'llamar' = 'fn_banco_casar_con' and v_unica then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco'; v_suyo := true;
        v_por := 'Es un pago en línea de QuickBooks, y ya hay un cobro anotado por este mismo monto (o algo en el libro) que lo explica: es '
                 'este dinero. Registrar otro cobro lo metería dos veces.';
      else
        return jsonb_build_object('fuente', 'banco', 'pill', 'Pago de QuickBooks',
          'aviso', coalesce(nullif(m.propuesta->>'texto', ''),
                            'Es un pago en línea de QuickBooks: mira en QuickBooks qué factura cobró y elígela en «Más opciones».'));
      end if;
    elsif v_pagk = 1 and v_mot = any (c_dep || array['otro_lado_nombrado'])
          -- (si lo suyo es una factura y además hay un cobro ya anotado por este mismo monto —de otro—, hay dos lecturas: se pregunta,
          -- como siempre, abajo)
          and not (ops->v_pagi->>'llamar' = 'fn_banco_cobrar'
                   and exists (select 1 from jsonb_array_elements(ops) with ordinality as t(o, n)
                                where t.n - 1 <> v_pagi and t.o->>'llamar' = 'fn_banco_casar_con'
                                  and not coalesce(t.o->'args'->'p_con' ? 'corrige', false)
                                  and not coalesce(t.o->'args'->'p_con' ? 'comision', false))) then
      -- (14-dic, integración, C-F33) LO DEL CLIENTE DE UN PAGADOR QUE EDGAR YA DIJO, POR EL MONTO EXACTO (c6 lo puso primero en su
      -- bloque y lo marcó «pagador»): se recomienda, aunque otra factura abierta tenga el mismo monto (antes, «varias»: nada). Sigue
      -- siendo una recomendación con su «Así es»: nada se registra solo. Con dos opciones suyas, no (se pregunta, como antes)
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', v_pagi); v_fte := 'banco'; v_suyo := true;
      select format('Me dijiste que %s paga por %s: es lo suyo por este monto exacto.',
                    string_agg(distinct '«' || (x->>'pagador') || '»', ' / '), string_agg(distinct x->>'cliente', ' o '))
        into v_por
        from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'pagador'->'alias') = 'array' then m.propuesta->'pagador'->'alias'
                                       else '[]'::jsonb end) x;
    elsif v_mot in ('transferencia_un_lado', 'interes') and (v_unica or v_varias) then
      -- (cuarta vuelta) EL PAGO QUE LLEGA A UNA TARJETA: si hace poco se registró un pago por ese mismo monto como el de OTRA
      -- tarjeta y sigue sin llegar a ella, puede ser este mismo dinero (Edgar se equivocó de tarjeta): otra transferencia sacaría
      -- el dinero del banco dos veces. No se recomienda: se avisa
      if v_mot = 'transferencia_un_lado' and exists (select 1 from tarjetas t where t.cuenta = m.cuenta) then
        select k.nombre, x.fecha into v_otra, v_of
          from movimientos_banco x
          join asiento_lineas l on l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta and l.cuenta <> m.cuenta
          join tarjetas t on t.cuenta = l.cuenta
          join cuentas k on k.codigo = l.cuenta
         where x.estado = 'en_transito' and x.monto = -m.monto and x.cuenta <> m.cuenta
           and x.fecha between m.fecha - 10 and m.fecha + 3
         order by x.fecha desc limit 1;
        if found then
          return jsonb_build_object('fuente', 'banco', 'pill', 'Pago de la tarjeta',
            'aviso', format('Es un pago a esta tarjeta por %s. Ojo: el %s registraste un pago por ese mismo monto como el de tu tarjeta %s, y '
                            'sigue sin llegar a esa tarjeta: puede ser este mismo dinero. Si te equivocaste de tarjeta, deshaz aquel en «Lo '
                            'que contestaste estos días» y este se casa solo. Si de verdad son dos pagos, elígelo en «Más opciones».',
                            fn_bandeja_usd(m.monto), fn_bandeja_dia(v_of), v_otra));
        end if;
      end if;
      if v_varias then
        return fn_bandeja_elige(m.id);
      end if;
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot = 'abono_tarjeta' then
      -- (cuarta vuelta) UN ABONO EN LA TARJETA QUE NO DICE QUE ES UN PAGO: la devolución de una compra. Si c6 encontró su recibo
      -- (una opción que la clasifica contra la cuenta y la obra de aquel gasto), esa; si encontró varias, se pregunta cuál. Si no
      -- (solo ofrece «fue un pago a la tarjeta», CON SU MOTIVO: nunca se recomienda), se propone la devolución por el nombre del
      -- comercio, pidiendo la obra, o se pregunta. Antes se afirmaba «Es el pago de esta tarjeta», y con un porqué cualquiera
      -- el dinero salía del banco del libro sin haber salido
      if v_unica and ops->0->>'llamar' = 'fn_banco_clasificar' then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
      elsif v_varias and ops->0->>'llamar' = 'fn_banco_clasificar' then
        return fn_bandeja_elige(m.id);
      else
        sg := fn_bandeja_sugerida(m.desc_norm);
        if sg->>'accion' = 'gasto' then
          v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', sg->>'cuenta'); v_fte := 'nombre';
          v_por := format('Un abono en la tarjeta que no dice que es un pago suele ser la devolución de una compra; por el nombre del '
                          'comercio (%s), de «%s».', c->>'nombre', fn_bandeja_cuenta_llana(sg->>'cuenta'));
        elsif sg->>'accion' = 'personal' then
          v_acc := 'personal'; v_dat := '{}'::jsonb; v_fte := 'nombre';
          v_por := format('Un abono en la tarjeta que no dice que es un pago suele ser una devolución; por el nombre del comercio (%s), de '
                          'algo tuyo.', c->>'nombre');
        else
          return jsonb_build_object('fuente', 'banco', 'pill', 'Devolución de una compra',
            'aviso', 'Es un abono en la tarjeta que no dice que es un pago: suele ser la devolución de una compra. Dime abajo de qué era '
                     '(y de qué obra), o elígelo en «Más opciones» («La devolución de una compra»). Si de verdad fue un pago a la '
                     'tarjeta, también está ahí.');
        end if;
      end if;
    elsif v_mot = 'aporte_edgar' then
      -- DINERO DEL PROPIO EDGAR: nunca el cobro de un cliente, aunque una factura tenga ese mismo monto
      v_acc := 'aporte'; v_dat := jsonb_build_object('tipo', 'prestamo_accionista'); v_fte := 'banco';
      v_por := 'El banco dice que este dinero lo mandaste tú: es dinero tuyo a la empresa, no el pago de un cliente.';
    elsif v_mot in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro') and (v_unica or v_varias) and ops->0->>'llamar' = 'fn_banco_casar_con'
          and (not v_neto or v_netok) then
      -- UN COBRO QUE YA ESTABA ANOTADO y espera su depósito (por ese monto, o neto de la comisión del procesador: c6 ya lo
      -- calculó): es lo que ya está en el libro. Pero si además una factura por cobrar tiene ese mismo monto, hay dos lecturas
      -- (casarlo con el cobro, o cobrar esa otra factura: el dinero quedaría dos veces): no se recomienda ninguna
      v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
      cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
      if cb is not null then
        return jsonb_build_object('fuente', 'banco',
          'aviso', 'Este depósito puede ser el de un cobro que ya estaba anotado por ese monto, o el pago de otra factura por cobrar '
                   'con ese mismo monto. Elige cuál en «Más opciones», o dímelo abajo: si se registran los dos, el dinero queda dos veces.');
      end if;
      if v_varias then
        return fn_bandeja_elige(m.id);
      end if;
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif mem.clave is not null then
      v_fte := 'memoria'; v_por := 'Ya me lo dijiste antes: ' || mem.texto || '.';
      if mem.accion = 'cobro' then
        v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
        -- SUS facturas: las de la obra recordada y las de las demás obras de ese mismo cliente
        v_cli := (select nullif(lower(btrim(p.cliente)), '') from proyectos p where p.id = mem.datos->>'proyecto_id');
        select coalesce(jsonb_agg(x), '[]'::jsonb) into v_suyas
          from jsonb_array_elements(v_fact) x
         where x->>'proyecto_id' = mem.datos->>'proyecto_id' or (v_cli is not null and lower(btrim(x->>'cliente')) = v_cli);
        cb := fn_bandeja_cobro_de(v_suyas, m.monto, m.fecha, v_proc);
        if coalesce(cb, '{}'::jsonb) ? 'facturas' then
          v_acc := 'cobro'; v_dat := jsonb_strip_nulls(jsonb_build_object('facturas', cb->'facturas', 'comision', cb->'comision'));
        else
          -- UN PAGO A CUENTA: no cuadra con una factura entera. Si de las suyas hay UNA sola por cobrar, y por más que el
          -- depósito, es una parte de ella
          select count(*), min(x->>'id') filter (where (x->>'saldo')::numeric > m.monto) into v_k, v_cta
            from jsonb_array_elements(v_suyas) x where (x->>'saldo')::numeric > 0 and (x->>'fecha')::date <= m.fecha;
          if v_k = 1 and v_cta is not null then
            v_acc := 'cobro'; v_dat := jsonb_build_object('facturas', jsonb_build_array(jsonb_build_object('id', v_cta::bigint, 'monto', m.monto)));
            v_por := v_por || ' No cuadra con una factura entera: va como una parte de la única que tiene por cobrar.';
          else
            -- ni entera ni a cuenta de las SUYAS. Si cuadra justo con la factura de OTRO cliente se propone esa, diciéndolo (no con
            -- la razón de lo recordado: antes salía «Ya me lo dijiste: paga la obra X» delante de la factura de otra obra); si
            -- no, se pregunta: un «anticipo» supuesto dejaría la factura entera por cobrar
            cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
            if coalesce(cb, '{}'::jsonb) ? 'facturas' and not (cb ? 'comision') then
              v_acc := 'cobro'; v_fte := 'app';
              v_dat := jsonb_build_object('facturas', cb->'facturas');
              v_por := format('Me dijiste que %s, pero este depósito no cuadra con ninguna factura suya: cuadra justo con %s, que es de '
                              'otra obra. Míralo bien antes de tocar.', mem.texto,
                              case when jsonb_array_length(cb->'facturas') = 1 then 'esta factura' else 'estas facturas' end);
            else
              return jsonb_build_object('fuente', 'memoria',
                'aviso', format('Ya me dijiste esto: %s. Pero este depósito no cuadra con ninguna factura suya por cobrar. Dime abajo qué es: '
                                'el pago de una factura, una parte de ella o un anticipo.', mem.texto));
            end if;
          end if;
        end if;
      else
        v_acc := mem.accion; v_dat := mem.datos;
      end if;
    elsif c->>'clase' <> 'cajero' then
      v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
      cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
      if coalesce(cb, '{}'::jsonb) ? 'facturas' then
        v_acc := 'cobro'; v_fte := 'app';
        v_dat := jsonb_strip_nulls(jsonb_build_object('facturas', cb->'facturas', 'comision', cb->'comision'));
        v_por := case when (cb->>'marcadas')::int = jsonb_array_length(cb->'facturas')
                      then case when jsonb_array_length(cb->'facturas') = 1 then 'La marcaste cobrada en Proyectos y su saldo es justo este depósito'
                                else 'Las marcaste cobradas en Proyectos y juntas suman este depósito' end
                      else case when jsonb_array_length(cb->'facturas') = 1 then 'Es la única factura por cobrar con ese monto'
                                else 'Son las únicas facturas por cobrar que juntas suman este depósito' end end
                 || case when cb ? 'comision'
                           then format(', menos la comisión de la tarjeta (el %s %%%s de cada factura).', cb->'tarifa'->>'pct',
                                       case when coalesce((cb->'tarifa'->>'fijo')::numeric, 0) > 0
                                            then ' más ' || fn_bandeja_usd((cb->'tarifa'->>'fijo')::numeric) else '' end)
                         else '.' end;
      elsif v_n = 1 and v_unica and not v_neto
            and v_mot in ('deposito_cobro', 'deposito_otro_cobro', 'deposito_sin_cobro', 'reembolso_proveedor', 'varios_candidatos') then
        -- (la única opción de c6, si no pide un porqué: el cobro que ya estaba anotado, la retención de una factura, el reembolso de
        -- un proveedor)
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
      elsif c->>'clase' = 'procesador' and not v_neto and v_qb is null then
        -- (cuarta vuelta) EL DEPÓSITO DE UN PROCESADOR DE TARJETAS sin facturas que cuadren: se dice lo que es y cómo contestarlo
        -- (antes, «Todavía no sé qué es este depósito», sin decir ni de quién era)
        return jsonb_build_object('fuente', 'app', 'pill', 'Cobros con tarjeta',
          'aviso', format('Es un depósito de %s: lo que tus clientes pagaron con tarjeta, junto y con la comisión ya descontada. %s '
                          'Márcalas en «Más opciones» («El pago de una factura»), o dímelo abajo.', c->>'nombre',
                          case when cb ? 'varias' then 'Hay varias combinaciones de facturas que podrían ser las que paga, y no adivino.'
                               else 'No encuentro qué facturas paga.' end));
      end if;
    end if;
  else
    if pr->>'por' = 'linea' then
      -- (sexta vuelta) EL PAGO DE UNA LÍNEA DE CRÉDITO dada de alta, antes que nada: lo que el banco escribe como lo de la línea
      -- es de la línea (si c6 lo tomara por la cuota de un préstamo a plazo del mismo prestamista, sus opciones siguen en «Más
      -- opciones»). Pide los intereses de ese pago; lo demás baja la deuda
      v_acc := 'prestamo'; v_dat := pr - 'conocido' - 'por'; v_fte := 'app';
      v_por := format('El banco lo escribe como lo de tu línea de crédito de %s, que ya está dada de alta.', pr->>'prestamista');
    elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado', 'interes_tarjeta', 'cargo_banco', 'cuota_prestamo',
                 'cobro_que_lo_nombra', 'otro_lado_clasificado') and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado', 'interes_tarjeta', 'cargo_banco', 'cuota_prestamo',
                    'cobro_que_lo_nombra', 'otro_lado_clasificado') and v_varias then
      -- (el pago de la tarjeta desde el banco, con dos tarjetas dadas de alta: ¿de cuál?)
      return fn_bandeja_elige(m.id);
    elsif v_mot in ('pago_proveedor', 'deuda_propia', 'varios_candidatos') and v_n = 1 and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif coalesce((c->>'comision')::boolean, false) and abs(m.monto) <= 500 then
      -- LO QUE COBRA EL PROCESADOR por los pagos con tarjeta (antes que lo recordado: no es la suscripción de QuickBooks)
      v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', '6130'); v_fte := 'app';
      v_por := 'Es lo que cobra el procesador de tarjetas por los pagos de tus clientes.';
    elsif coalesce((pr->>'otra_forma')::boolean, false) then
      -- (6b) y el CARGO de esa tercera forma: el mismo aviso (antes, «Parece la cuota de un préstamo de … que todavía no está
      -- dado de alta», de un prestamista que sí tiene lo suyo dado de alta; y el control mandaba a darlo de alta)
      return jsonb_build_object('fuente', 'app', 'pill', 'No lo contestes',
        'aviso', format('%s tiene %s y el banco escribe este cargo de otra forma: no lo contestes y avisa a quien te lleva la app. '
                        'No es un gasto entero.', pr->>'prestamista', pr->>'tiene'));
    elsif pr is not null then
      -- (cuarta vuelta: ANTES que lo recordado) LO QUE SALE HACIA UN PRESTAMISTA es la cuota de un préstamo. Si c6 la reconoce,
      -- salió arriba; si no (el préstamo no está dado de alta, o el banco lo escribe distinto), se avisa: nunca «es un gasto»
      return jsonb_strip_nulls(jsonb_build_object('fuente', 'app', 'pill', 'Cuota de un préstamo',
        'sin_alta', case when not coalesce((pr->>'conocido')::boolean, false) then pr->>'prestamista' end,
        'aviso', case when (pr->>'conocido')::boolean
                      then format('Parece un pago a %s, un préstamo que ya tienes dado de alta, pero el banco lo escribe distinto de como quedó '
                                  'apuntado: por eso no se reparte solo entre lo que baja la deuda y los intereses. Dímelo abajo, o míralo '
                                  'en «Más opciones». No es un gasto entero.', pr->>'prestamista')
                      else format('Parece la cuota de un préstamo de %s que todavía no está dado de alta en Contabilidad. No es un gasto '
                                  'entero: una parte baja la deuda y otra son intereses, y hasta que el préstamo se dé de alta (una vez, '
                                  'con su contrato: pídeselo a quien te lleva la app) no se puede repartir. Mientras tanto, este cargo '
                                  'espera aquí.', pr->>'prestamista') end));
    elsif mem.clave is not null
          -- (lo recordado vale para lo que el banco describe como entonces: el permiso y la luz de una misma ciudad no son lo mismo)
          and fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                      mem.sugerida, m.desc_norm) then
      v_acc := mem.accion; v_dat := mem.datos - 'obra'; v_fte := 'memoria';
      v_por := 'Ya me lo dijiste antes: ' || mem.texto || '.';
      if mem.solo then
        select g.solo_tope into v_tope from bandeja_config g where g.id = 1 and g.solo;
        v_por := v_por || case when v_tope is not null and abs(m.monto) > v_tope
                                 then format(' No entró solo porque pasa de %s.', fn_bandeja_usd(v_tope))
                               when exists (select 1 from bandeja_hechos h2 where h2.movimiento_id = m.id and h2.deshecho_el is not null)
                                 then ' No entró solo porque ya lo deshiciste una vez.'
                               when mem.solo_desde is not null and m.importado_el <= mem.solo_desde
                                 then ' No entró solo porque ya esperaba aquí cuando me dijiste que lo siguiente entrara solo.'
                               else '' end;
      end if;
    elsif c->>'emisor' in ('interes', 'cargo') and c->>'clase' = 'comercio'
          and v_mot in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta') then
      -- (18-dic, C-F32) LO QUE COBRA EL PROPIO EMISOR de la tarjeta (o el banco) y c6 no reconoció por su descriptor (la renovación
      -- de la anualidad, un recargo): no tiene ni tendrá recibo, ni obra. Se propone su gasto, a la cuenta que el banco ya usa para
      -- eso (la de su descriptor: los intereses de la tarjeta, o los cargos del banco y de la tarjeta). Después de lo recordado (lo
      -- que Edgar haya dicho de ellos manda) y antes de la IA de antes. Es una recomendación: con su «Así es»
      v_cta := coalesce((select d.cuenta from banco_descriptores d
                          where d.clave = case c->>'emisor' when 'interes' then 'interes_tarjeta' else 'cargo_banco' end),
                        case c->>'emisor' when 'interes' then '7100' else '6130' end);
      v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', v_cta); v_fte := 'app'; v_emi := c->>'emisor';
      v_por := case v_emi when 'interes' then 'Son intereses que cobra la propia tarjeta: no tienen recibo ni van a una obra.'
                          else 'Lo cobra la propia tarjeta (o el banco): la anualidad, un recargo o una comisión suya. No tiene recibo ni va a '
                               'una obra.' end;
    else
      select p.id, p.propuesta, p.fuente into q
        from contador_propuestas p
       where p.movimiento_id = m.id and p.estado = 'pendiente'
       order by p.creado_el desc limit 1;
      if found and jsonb_typeof(q.propuesta->'lineas') = 'array' and jsonb_array_length(q.propuesta->'lineas') = 1 then
        -- LA PROPUESTA PENDIENTE DE LA IA DE ANTES (c8), dicha como las demás: «es tuyo» si va a tu retiro, o el gasto de su
        -- categoría (con la obra que traía, si era firme). El porqué es fijo: el motivo libre de c8 trae códigos de cuenta y jerga.
        -- Se aprueba por SU camino (la función de borde: ella la registra, aprende su regla y cuenta el acierto) y la Bandeja
        -- anota el registro (fn_bandeja_anotar): por eso lleva propuesta_ia
        v_cta := q.propuesta->'lineas'->0->>'cuenta';
        v_ia := q.id; v_fte := 'ia';
        if v_cta = '3200' then
          v_acc := 'personal';
        else
          v_acc := 'gasto';
          -- (la obra de la propuesta se preselecciona SOLO si es firme —flags.obra_fuerte, lo mismo que mira la tarjeta de c8— y
          -- sigue en marcha. Una floja, o una que ya se cerró, SE PIDE: sin la obra de Edgar, la puerta de c8 registraría la
          -- que trae la línea, que no es la que esta tarjeta enseña)
          v_oia := nullif(q.propuesta->'lineas'->0->>'proyecto_id', '');
          v_firme := v_oia is not null and coalesce((q.propuesta->'flags'->>'obra_fuerte')::boolean, false)
                     and (select k.regla_obra from cuentas k where k.codigo = v_cta) in ('obligatoria', 'opcional')
                     and exists (select 1 from proyectos pj where pj.id = v_oia and pj.estado in ('aprobado', 'ejecucion', 'pausa'));
          -- (14-dic, C-F30) ni la obra firme de la IA de antes si el cargo no cabe en ella (el tope de sensatez): se pide, y se dice por qué
          if v_firme and m.monto < 0 then
            v_caia := fn_bandeja_obra_cabe(v_oia, m.monto, v_cta, p_ctx->'topes');
            if v_caia is not null then
              v_firme := false;
            end if;
          end if;
          v_dat := jsonb_strip_nulls(jsonb_build_object('cuenta', v_cta, 'proyecto_id', case when v_firme then v_oia end));
        end if;
        v_por := case q.fuente when 'regla' then 'Por una regla que la app ya aprendió de ti.'
                               when 'edgar' then 'Ya lo habías dicho tú.'
                               else 'Lo propone la IA, por el comercio y por lo que ya contestaste otras veces.' end
                 || case when v_dat ? 'proyecto_id' then ' La obra la propone ella: mírala.' else '' end;
      elsif found and jsonb_typeof(q.propuesta->'lineas') = 'array' and jsonb_array_length(q.propuesta->'lineas') > 1 then
        return jsonb_build_object('fuente', 'ia',
          'aviso', format('La IA propone repartirlo entre %s. Míralo en «Más opciones» (ahí está su «Así es»), o dímelo abajo.',
                          (select string_agg('«' || fn_bandeja_cuenta_llana(l->>'cuenta') || '»', ' y ' order by n)
                             from jsonb_array_elements(q.propuesta->'lineas') with ordinality as t(l, n))));
      else
        -- lo que sugiere la descripción ENTERA del banco (no el nombre ya recortado)
        sg := fn_bandeja_sugerida(m.desc_norm);
        if sg is not null and c->>'clase' = 'comercio' then
          v_acc := sg->>'accion'; v_dat := case when v_acc = 'gasto' then jsonb_build_object('cuenta', sg->>'cuenta') else '{}'::jsonb end;
          v_fte := 'nombre'; v_por := format('Por el nombre del comercio (%s).', c->>'nombre');
        end if;
      end if;
    end if;
  end if;
  if v_acc is null and v_neto then
    -- (quinta vuelta) nada más lo explica: se PREGUNTA, diciendo el cobro anotado que podría ser y cuánto le falta
    return jsonb_build_object('fuente', 'banco', 'pill', '¿Cobro que anotaste?',
      'aviso', case when v_proc is not null
        then format('Este depósito de %s (%s) puede ser el del cobro de %s que anotaste el %s, pero los %s que le faltan no cuadran con lo '
                    'que %s suele quedarse por un cobro así. Si es ese cobro, elígelo en «Más opciones»; si no, dime abajo qué es.',
                    c->>'nombre', fn_bandeja_usd(m.monto), fn_bandeja_usd(v_cm), fn_bandeja_dia(v_cf), fn_bandeja_usd(v_cm - m.monto),
                    c->>'nombre')
        else format('Este depósito (%s) puede ser el del cobro de %s que anotaste el %s: le faltarían %s. Así llega un pago con tarjeta, '
                    'cuando el procesador se queda su comisión; pero este depósito no viene de un procesador de tarjetas, así que puede '
                    'ser otra cosa. Si es ese cobro, elígelo en «Más opciones»; si no, dime abajo qué es.',
                    fn_bandeja_usd(m.monto), fn_bandeja_usd(v_cm), fn_bandeja_dia(v_cf), fn_bandeja_usd(v_cm - m.monto)) end);
  end if;
  if v_acc is null then
    return null;
  end if;
  -- la obra de un gasto de obra: la del día de la cuadrilla, o la de la visita que vio c6 (en una compra: de una devolución no
  -- se supone la obra por el día en que llegó el abono; se pide)
  if m.monto < 0 and v_acc in ('gasto', 'contratista') and not (v_dat ? 'proyecto_id')
     and (v_acc = 'contratista' or (select k.regla_obra from cuentas k where k.codigo = v_dat->>'cuenta') = 'obligatoria') then
    ob := coalesce(fn_bandeja_obra_del_dia(v_dia),
                   case when m.propuesta->'obra' ? 'proyecto_id'
                        then jsonb_build_object('proyecto_id', m.propuesta->'obra'->>'proyecto_id', 'nombre', m.propuesta->'obra'->>'nombre',
                                                'por', 'ese día hubo una visita a esa obra') end);
    -- (14-dic, C-F29) SOLO EN LO QUE PUEDE LLEVARLA: la hipoteca, la cuota de un prestamista, un seguro, una suscripción, lo
    -- personal, un peaje o la gasolina no van a la obra donde estuvo la cuadrilla aunque la cuenta que sale pida obra (la de la
    -- IA de antes, la de lo recordado o la del nombre). Entonces la obra se pide, y el porqué dice por qué no se propone
    -- (segunda revisión: con lo que leer la Bandeja ya miró de todas sus tarjetas —mes— y de esa contraparte para todo su grupo —hist—)
    if ob is not null then
      v_obno := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c)
                                             || case when p_ctx ? 'prest' then jsonb_build_object('prest', p_ctx->'prest') else '{}'::jsonb end
                                             || case when p_ctx ? 'hist' then jsonb_build_object('hist', p_ctx->'hist') else '{}'::jsonb end
                                             || case when p_ctx ? 'mes' then jsonb_build_object('mes', p_ctx->'mes') else '{}'::jsonb end);
      if v_obno is not null then
        ob := null;
      end if;
    end if;
    -- (14-dic, C-F30) Y SOLO SI EL CARGO CABE EN ESA OBRA (el tope de sensatez: fn_bandeja_obra_cabe): un cargo de miles no va a una
    -- visita de servicio de unos cientos. Entonces la obra se pide, el porqué lo dice y la tarjeta ofrece las salidas (grande)
    -- (revisión: con la cuenta a la que iría; el pago a un subcontratista va a 5200, y su presupuesto de material no cuenta)
    if ob is not null then
      v_cabe := fn_bandeja_obra_cabe(ob->>'proyecto_id', m.monto, case when v_acc = 'contratista' then '5200' else v_dat->>'cuenta' end,
                                     p_ctx->'topes');
      if v_cabe is not null then
        ob := null;
      end if;
    end if;
    if ob is not null then
      v_dat := v_dat || jsonb_build_object('proyecto_id', ob->>'proyecto_id');
    end if;
  end if;
  -- (la obra firme de la IA de antes que no cabía, si no se propone otra en su lugar)
  if v_cabe is null and ob is null and v_caia is not null then
    v_cabe := v_caia;
    v_cabia := true;
  end if;
  if v_cabe is not null then
    v_obno := v_cabe;
    -- (revisión del 14-dic) LAS SALIDAS SON DE UNA COMPRA (un gasto): repartirla entre obras y, si es material (51xx), la bodega. El
    -- pago a un subcontratista no se reparte ni se va a la bodega (perdería su obra y su nombre para el 1099): su obra se pide
    if v_acc = 'gasto' then
      v_gran := fn_bandeja_grande(m.id);
      if coalesce(v_dat->>'cuenta', '') not like '51%' then
        v_gran := v_gran - 'bodega';
      end if;
      v_gtxt := concat_ws(' ',
                  case when coalesce(v_dat->>'cuenta', '') like '51%' then 'Si es material para varias obras' else 'Si es de varias obras' end
                  -- (la tarjeta de una propuesta de la IA de antes se aprueba por su puerta, de una línea: repartirlo está en «Más opciones»)
                  || case when v_ia is not null
                          then format(', repártelo entre ellas (en «Más opciones», elige «%s» y toca «Repartir entre obras»)',
                                      fn_bandeja_cuenta_llana(v_dat->>'cuenta'))
                          else ', repártelo entre ellas («Repartir entre obras»)' end
                  || case when v_gran ? 'bodega' then '; si es para tenerlo en la bodega, ponlo como «Material en bodega».' else '.' end,
                  case when v_gran ? 'proveedor'
                       then format('Y si con él pagaste recibos de %s que ya subiste a su cuenta (le debes %s), es el pago de su cuenta: está en '
                                   '«Lo que dice el banco».', v_gran->>'proveedor', fn_bandeja_usd(fn_bandeja_num(v_gran->>'debe'))) end);
    end if;
  end if;
  -- (14-dic, C-F30) LO QUE YA ESTÁ EN EL LIBRO POR SUS RECIBOS: si c6 dice que ese proveedor tiene recibos subidos a su cuenta sin
  -- pagar (una opción de pagarle), un gasto lo avisa: si este cargo paga alguno, como gasto ese material quedaría dos veces (y el pago
  -- a un subcontratista, ese trabajo)
  if m.monto < 0 and v_acc in ('gasto', 'contratista') and v_gran is null
     and exists (select 1 from jsonb_array_elements(ops) o where o->>'llamar' = 'fn_banco_pagar_proveedor') then
    select x.nombre, x.debe into v_pnom, v_pdebe from fn_bandeja_cuenta_prov(ops) x;
  end if;
  v := fn_bandeja_validar(m.id, v_acc, v_dat);
  if not coalesce((v->>'ok')::boolean, false) and not coalesce((v->>'pide_obra')::boolean, false) then
    if v_ia is not null then
      -- (la IA de antes propuso algo que la tarjeta nueva no sabe decir: una cuenta que no es de gasto)
      return jsonb_build_object('fuente', 'ia', 'aviso', 'La IA tiene una propuesta para este cargo: mírala en «Más opciones» (ahí está su «Así es»), o dímelo abajo.');
    end if;
    return null;   -- lo recordado ya no vale (la cuenta, la persona o el préstamo cambiaron): se pregunta
  end if;
  -- (cuarta vuelta) LO QUE EDGAR ACABA DE DESHACER NO SE LE RECOMIENDA OTRA VEZ. Quien deshace para corregir encontraba, en la
  -- tarjeta que volvía, la misma respuesta con su «Así es» grande («Ya me lo dijiste antes…»). Si lo que saldría aquí (de lo
  -- recordado, del nombre, de la IA de antes o de las facturas) es lo mismo que él deshizo de ESTE movimiento, se pregunta
  -- (sexta vuelta: lo de una línea de crédito dada de alta SÍ se propone otra vez: se deshace para corregir sus intereses)
  if v_fte in ('memoria', 'nombre', 'ia', 'app') and not (v_dat ? 'linea') then
    select hh.texto into h
      from bandeja_hechos hh
     where hh.movimiento_id = m.id and hh.deshecho_el is not null and hh.accion = v_acc
       and coalesce(hh.datos->>'cuenta', '') = coalesce(v->'datos'->>'cuenta', v_dat->>'cuenta', '')
       and (v_acc <> 'cobro'
            or (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(hh.datos->'facturas', '[]'::jsonb)) x)
               = (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(v_dat->'facturas', '[]'::jsonb)) x))
     order by hh.deshecho_el desc limit 1;
    if found then
      return jsonb_build_object('fuente', v_fte, 'deshecha', true,
        'aviso', format('Lo habías registrado así: «%s» Como lo deshiciste, no te lo propongo otra vez: dime qué es de verdad aquí abajo, '
                        'o elígelo en «Más opciones».', h.texto));
    end if;
  elsif v_acc = 'banco' and (v_suyo or (v->'datos'->>'llamar' = 'fn_banco_casar_con' and coalesce(ops->0->'args'->'p_con' ? 'cobro', false))) then
    -- (quinta vuelta) y EL DEPÓSITO CASADO CON UN COBRO ANOTADO que Edgar deshizo («no era ese depósito»): la tarjeta que volvía
    -- le proponía otra vez lo mismo (lo que viene del banco no entraba en «no te lo propongo otra vez»). La misma opción (su huella)
    -- deshecha en este movimiento ya no se recomienda: sigue en «Más opciones», si de verdad era. (14-dic, integración: también lo
    -- del cliente de un pagador y el pago en línea de QuickBooks)
    select hh.texto into h
      from bandeja_hechos hh
     where hh.movimiento_id = m.id and hh.deshecho_el is not null and hh.accion = 'banco' and hh.datos->>'huella' = v->'datos'->>'huella'
     order by hh.deshecho_el desc limit 1;
    if found then
      return jsonb_build_object('fuente', 'banco', 'deshecha', true,
        'aviso', format('Lo habías registrado así: «%s» Como lo deshiciste, no te lo propongo otra vez: dime qué es de verdad aquí abajo, '
                        'o elígelo en «Más opciones».', h.texto));
    end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'accion', v_acc, 'datos', case when (v->>'ok')::boolean then v->'datos' else v_dat end, 'texto', v->>'texto',
    'porque', nullif(concat_ws(' ', v_por, case when ob is not null then 'La obra: ' || (ob->>'por') || '.'
                                                when v_obno is not null and v_cabia then 'No te propongo la obra que proponía la IA: ' || v_obno || '.'
                                                when v_obno is not null then 'No te propongo la obra de ese día: ' || v_obno || '.' end,
                                 v_gtxt,
                                 case when v_pnom is not null
                                      then format('Ojo: %s tiene recibos a su cuenta sin pagar (le debes %s). Si este cargo paga alguno, es el '
                                                  'pago de su cuenta, en «Lo que dice el banco»: %s quedaría dos veces.',
                                                  v_pnom, fn_bandeja_usd(v_pdebe),
                                                  case when v_acc = 'contratista' then 'como pago a un subcontratista, ese trabajo'
                                                       else 'como gasto, ese material' end) end), ''),
    -- (la obra floja de una propuesta de c8, sin otra que poner en su lugar: hay que elegirla)
    'fuente', v_fte, 'pide_obra', case when v_oia is not null and not v_firme and not (v_dat ? 'proyecto_id') then to_jsonb(true)
                                       else v->'pide_obra' end,
    -- (14-dic, C-F29) por qué no se propuso la obra de ese día, habiéndola: la tarjeta no la enseña, y en su grupo «la del día de
    -- cada uno» la deja (se queda y pide su obra)
    'obra_no', v_obno,
    -- (14-dic, C-F30) el cargo no cabe en la obra que se iba a proponer: las salidas que la tarjeta ofrece (repartir entre obras, la
    -- bodega, el pago de la cuenta del proveedor); y el proveedor con recibos a su cuenta sin pagar, en un gasto que no es «grande»
    'grande', v_gran,
    'proveedor', case when v_pnom is not null then jsonb_build_object('nombre', v_pnom, 'debe', v_pdebe) end,
    'propuesta_ia', v_ia,
    -- (18-dic, C-F32) lo cobra el propio emisor de la tarjeta («interes» o «cargo»): no hay recibo que pedir
    'emisor', v_emi,
    'pide_motivo', case when v_acc in ('aporte', 'otro_ingreso') or (v_acc = 'personal' and m.monto > 0)
                             or (v_acc = 'banco' and v->'datos'->'pide' ?| array['p_motivo', 'p_notas', 'p_partidas.motivo']) then true end,
    'pide', case when v_acc = 'banco' then (select nullif(jsonb_agg(e), '[]'::jsonb) from jsonb_array_elements_text(coalesce(v->'datos'->'pide', '[]'::jsonb)) e
                                             where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo'))
                 -- (sexta vuelta) el pago de una línea de crédito pide sus intereses
                 when v_acc = 'prestamo' then v->'datos'->'pide' end));
end $$;
revoke execute on function public.fn_bandeja_recomendar(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_recomendar(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_recomendar(uuid, jsonb) is 'c17: LA recomendación de un movimiento pendiente (una o ninguna): {accion de la lista cerrada, datos, texto llano, porque, fuente (banco, app, memoria, ia, nombre), pide_obra, pide_motivo, pide, propuesta_ia (la propuesta pendiente de c8 de la que sale: se aprueba por su camino)}, o {aviso}, o {aviso, elige} (c6 ofrece varias opciones igual de válidas: se pregunta cuál), o nulo. La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué; un depósito de un prestamista se propone como préstamo antes de mirar facturas, y lo que sale hacia uno se avisa (es su cuota) antes que lo recordado; dinero del propio Edgar, nunca como el cobro de un cliente; un cobro ya anotado que espera su depósito, antes que cualquier factura; un pagador recordado sin factura que cuadre, se pregunta; lo recordado de un comercio no vale si la descripción de ahora sugiere otra cosa; lo que Edgar deshizo de ese movimiento no se le propone otra vez; y la obra de ese día (la de las horas de la cuadrilla o la de la visita) solo en un cargo que puede llevarla (si no, obra_no dice por qué y la obra se pide); lo del cliente de un pagador que Edgar ya dijo, por el monto exacto, se recomienda aunque otra factura tenga ese monto (C-F33); y un pago en línea de QuickBooks, con lo que c6 encontró entre lo que QuickBooks marcó pagado (una, se recomienda; varias, se pregunta; ninguna, se dice), sin las tarifas ni el aviso de un procesador (C-F36). No escribe nada.';

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE (solo lee). Si algo no sale como se
--     espera, para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_f32.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_l     jsonb;
  v_n     int;
  v_q     int;
  v_b     bigint;
  v_t     text;
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', 'a82ddc60dccb623bcd80ef3eb7be9143'],
    array['fn_bandeja_emisor(text)', 'bf7fb333792c99efe56155962fc2debd'],
    array['fn_bandeja_contraparte(text,text,numeric,text,text)', '002c4407ad879079e0cf0da4d05e55f1'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '32370246eb36fdc233bfca3bf82b8c80']];
begin
  if public.fn_bandeja_version() is distinct from 2026121801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026121801.',
                       public.fn_bandeja_version());
  end if;
  for v_i in 1 .. array_length(c_hoy, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_hoy[v_i][1]);
    if v_h is distinct from c_hoy[v_i][2] then
      v_mal := v_mal || format('%s%s', case when v_mal = '' then '' else ', ' end, c_hoy[v_i][1]);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: no quedó como debe (%s). Pega el archivo entero, sin cortar, y '
                       'ejecútalo de una vez.', v_mal);
  end if;
  -- los permisos: lo de la Bandeja es del dueño por la API (como siempre), nunca de anon ni de service_role; ninguna SECURITY
  -- DEFINER; y cada función de la Bandeja lleva su comentario
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and ((p.proname like 'fn\_bandeja\_%'
           and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute')
                or coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c17: %'))
          or (p.oid = any (select to_regprocedure('public.' || c_hoy[i][1]) from generate_subscripts(c_hoy, 1) i)
              and not has_function_privilege('authenticated', p.oid, 'execute')));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026121801): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026121801' end::text;
  -- LA BANDEJA SE LEE como siempre (una lectura corta: las primeras tarjetas, sin registrar nada)
  v_l := public.fn_bandeja_leer('{"max": 3, "ms": 1500}');
  if v_l is null or (v_l->>'version')::bigint is distinct from 2026121801 or jsonb_typeof(v_l->'tarjetas') is distinct from 'object' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: la Bandeja no se pudo leer después de pegarlo. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la Bandeja se lee como siempre (%s movimientos esperando)', (select count(*) from jsonb_object_keys(v_l->'tarjetas')))::text;
  -- LO QUE COBRA LA PROPIA TARJETA, entre los cargos que esperan (sin registrar nada)
  select count(*) filter (where public.fn_bandeja_emisor(mb.desc_norm) = 'interes'),
         count(*) filter (where public.fn_bandeja_emisor(mb.desc_norm) = 'cargo')
    into v_n, v_q
    from public.movimientos_banco mb
   where mb.estado = 'pendiente' and mb.monto < 0
     and coalesce(mb.propuesta->>'motivo', 'sin_propuesta') in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta');
  select string_agg(d.clave || ' → ' || coalesce(d.cuenta, 'sin cuenta'), ', ' order by d.clave) into v_t
    from public.banco_descriptores d where d.clave in ('interes_tarjeta', 'cargo_banco');
  if exists (select 1 from public.movimientos_banco mb
              where mb.estado = 'pendiente' and mb.monto > 0
                and public.fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque) ? 'emisor') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: un depósito salió como un cargo de la tarjeta. Avisa.';
  end if;
  v_filas := v_filas || (case when v_n + v_q = 0
    then 'ok: ahora ningún cargo que espera es de los que cobra la propia tarjeta (intereses, anualidad, recargos); cuando llegue uno, su tarjeta propondrá su gasto sin obra y sin pedir recibo'
    else format('ok: de los cargos que esperan, %s %s de los que cobra la propia tarjeta (%s de intereses y %s de anualidad, recargos o comisiones): su tarjeta ya propone su gasto sin obra y sin pedir recibo, con su «Así es» (nada se registra solo)',
                v_n + v_q, case when v_n + v_q = 1 then 'es' else 'son' end, v_n, v_q) end)::text;
  v_filas := v_filas || format('ok: las cuentas a las que se proponen son las que el banco ya usa para eso (%s)', coalesce(v_t, 'intereses 7100, cargos 6130'))::text;
  -- nada de lo guardado cambió
  execute current_setting('mx_f32.foto_sql') into v_x;
  if current_setting('mx_f32.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un '
                'asiento, lo que recuerdas). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: los movimientos del banco, los asientos, lo ya contestado, lo que recuerdas y las propuestas de la IA siguen como estaban'::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_f32.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que cobra la propia tarjeta no espera un recibo») NO se aplicó, no se tocó nada: algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; '
                       'después: %s).', coalesce(nullif(current_setting('mx_f32.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  v_filas := v_filas || 'ok: listo. No hay que tocar nada más: al abrir la Bandeja, esos cargos ya traen su propuesta'::text;
  perform set_config('mx_f32.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_f32.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
